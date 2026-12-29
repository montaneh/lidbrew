import Cocoa

enum Antigravity {
    static let config = Claude.home.appendingPathComponent(".gemini/config/hooks.json")
    static let key = "lidbrew-local-tracking"
    static let phases = ["PreInvocation","PostInvocation","Stop"]
    static func receive(_ data:Data, at root:URL) throws {
        guard let input = try JSONSerialization.jsonObject(with:data) as? Claude.Object,
              let id = input["conversationId"] as? String, UUID(uuidString:id) != nil,
              let phase = input["hookEventName"] as? String, phases.contains(phase) else { return }
        let kind = phase == "Stop" ? "task_complete" : phase == "PreInvocation" ? "task_started" : "function_call_output"
        try Claude.append(id:id,source:"antigravity",type:kind,at:root)
    }
    static func update(_ enable:Bool, at url:URL = config) throws {
        let fm = FileManager.default
        let exists = fm.fileExists(atPath:url.path)
        let old = exists ? try Data(contentsOf:url) : Data("{}".utf8)
        guard var settings = try JSONSerialization.jsonObject(with:old) as? Claude.Object else { throw CocoaError(.fileReadCorruptFile) }
        if let prior = settings[key] {
            guard let entry = prior as? Claude.Object,
                  let ops = entry["PreInvocation"] as? [Claude.Object],
                  let cmd = ops.first?["command"] as? String, cmd.hasSuffix(" --lidbrew-antigravity") else { throw CocoaError(.fileWriteFileExists) }
        }
        if enable {
            let executable = Bundle.main.executableURL!.path.replacingOccurrences(of:"'",with:"'\\''")
            let action = [["type":"command","command":"'\(executable)' --lidbrew-antigravity"]]
            settings[key] = Dictionary(uniqueKeysWithValues:phases.map{ ($0,action) })
        } else { settings.removeValue(forKey:key) }
        try fm.createDirectory(at:url.deletingLastPathComponent(),withIntermediateDirectories:true)
        let updated = try JSONSerialization.data(withJSONObject:settings,options:[.prettyPrinted,.sortedKeys,.withoutEscapingSlashes])
        if exists {
            guard try Data(contentsOf:url) == old, try url.resourceValues(forKeys:[.isSymbolicLinkKey]).isSymbolicLink != true else { throw CocoaError(.fileWriteUnknown) }
        }
        try updated.write(to:url,options:.atomic)
        guard try Data(contentsOf:url) == updated else { throw CocoaError(.fileWriteUnknown) }
    }
}

enum DesktopClient:String, CaseIterable {
    case grok = "com.anysphere.sand"
    case gemini = "com.google.GeminiMacOS"
    case doubao = "com.bot.pc.doubao"
    var name:String {
        switch self {
        case .grok: return "Grok Bot"
        case .gemini: return "Gemini"
        case .doubao: return "Doubao"
        }
    }
    var title:String { self == .doubao ? L("豆包","Doubao") : name }
    var key:String { "monitor." + rawValue }
    var enabled:Bool { UserDefaults.standard.bool(forKey:key) }
}

enum Signal:Equatable {
    case busy, idle, unavailable, closed
}

struct DesktopActivity {
    var started:Date?
    var idleSamples = 0
    var uncertain = false
    mutating func update(_ signal:Signal,now:Date,source:String) -> Record? {
        switch signal {
        case .busy:
            if started == nil { started = now }
            uncertain = false
            idleSamples = 0
        case .unavailable:
            idleSamples = 0
            uncertain = started != nil
        case .idle,.closed:
            guard let start = started else { return nil }
            idleSamples += 1
            if idleSamples >= 3 {
                self = DesktopActivity()
                return Record(source:source,start:start,end:now,result:signal == .closed ? "任务中止" : "任务完成")
            }
        }
        return nil
    }
}

final class DesktopMonitor:ObservableObject {
    @Published var states = [DesktopClient:Signal]()
    var activities = [DesktopClient:DesktopActivity]()
    var onRecord:((Record)->Void)?
    private let events = ClientEvents()
    private var scanning = false
    private var sampled = Date.distantPast
    var active:[DesktopClient] { DesktopClient.allCases.filter { activities[$0]?.started != nil } }
    var identities:Set<String> {
        Set(active.map { $0.rawValue + String(activities[$0]!.started!.timeIntervalSince1970) })
    }
    var canConfirmIdle:Bool { DesktopClient.allCases.filter(\.enabled).allSatisfy { (states[$0] == .idle || states[$0] == .closed) && Date().timeIntervalSince(sampled) < 10 } }
    var hasCurrentReadings:Bool {
        DesktopClient.allCases.filter(\.enabled).allSatisfy {
            states[$0] != nil && states[$0] != .unavailable && Date().timeIntervalSince(sampled) < 10
        }
    }
    var pending:Bool { !active.isEmpty && (Date().timeIntervalSince(sampled) > 10 || activities.values.contains(where:{$0.uncertain})) }
    func poll() {
        let enabled = DesktopClient.allCases.filter(\.enabled)
        for c in DesktopClient.allCases where !enabled.contains(c) {
            activities.removeValue(forKey:c)
            if states[c] != nil { states.removeValue(forKey:c) }
        }
        guard !scanning, !enabled.isEmpty else { return }
        scanning = true
        DispatchQueue.global(qos:.utility).async {
            let results = enabled.map { client -> (DesktopClient,Signal) in
                let running = !NSRunningApplication.runningApplications(withBundleIdentifier:client.rawValue).isEmpty
                return (client,running ? self.events.read(client) : .closed)
            }
            DispatchQueue.main.async {
                let now = Date()
                for (client,signal) in results where client.enabled {
                    if let record = self.activities[client,default:DesktopActivity()].update(signal,now:now,source:client.name) { self.onRecord?(record) }
                    if self.states[client] != signal { self.states[client] = signal }
                }
                self.sampled = now
                self.scanning = false
            }
        }
    }
}

// Local event tracking stays independent of the WindowServer and display lock.
// Only lifecycle metadata is retained in memory. Never log the source lines.
final class ClientEvents {
    struct Stream {
        var gemini = 0
        var doubao = Set<String>()
        var recognized = false
        mutating func consume(_ line:String, client:DesktopClient) {
            if client == .gemini {
                guard line.contains("[Stream]") else { return }
                if line.contains("[RobinProcessQueryStreamer.swift "), line.contains("[Stream] SEND#1: initialRequest") {
                    gemini += 1
                    recognized = true
                } else if line.contains("[ChatQueryHandler.swift "), line.contains("Loop exited normally after ") {
                    gemini = max(0,gemini-1)
                    recognized = true
                }
            } else if client == .doubao {
                let start = line.contains("\"eventName\":\"on_message_session_start\"")
                guard start || line.contains("\"eventName\":\"on_message_session_end\""),
                      let key = line.range(of:"\"chat_session_id\":\""),
                      let end = line[key.upperBound...].firstIndex(of:"\"") else { return }
                let id = String(line[key.upperBound..<end])
                guard !id.isEmpty, id.count < 256 else { return }
                recognized = true
                if start { doubao.insert(id) } else { doubao.remove(id) }
            }
        }
        var signal:Signal { !recognized ? .unavailable : (gemini > 0 || !doubao.isEmpty ? .busy : .idle) }
    }
    struct Snapshot:Decodable {
        struct Value:Decodable { let entries:[Entry] }
        struct Entry:Decodable {
            let kind:String
            let role:String?
            let requestId:String?
            let timestampMs:Double?
            let isStreaming:Bool?
            struct Message:Decodable { let type:String? }
            let message:Message?
        }
        let value:Value
        func pending(since:Double) -> Set<String> {
            var requests = Set<String>()
            for item in value.entries {
                guard let id = item.requestId, !id.isEmpty, let time = item.timestampMs, time >= since else { continue }
                if item.kind == "message" && item.role == "user" { requests.insert(id) }
                if item.kind == "send-message" && item.message?.type == "text" && item.isStreaming != true { requests.remove(id) }
            }
            return requests
        }
    }
    private let home:URL
    private let since:Date
    private let cutoff:String
    private var streams = [DesktopClient:Stream]()
    private var offsets = [URL:UInt64]()
    private var versions = [URL:Date]()
    private var requests = [URL:Set<String>]()
    init(home:URL = Claude.home, now:Date = Date()) {
        self.home = home
        since = now.addingTimeInterval(-1800)
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier:"en_US_POSIX")
        fmt.dateFormat = "yyyyMMdd-HHmmss"
        cutoff = fmt.string(from:since)
    }
    private func files(_ path:String) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at:home.appendingPathComponent(path),includingPropertiesForKeys:[.contentModificationDateKey,.fileSizeKey,.isRegularFileKey,.isSymbolicLinkKey],options:.skipsHiddenFiles).filter {
            let r = try $0.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey])
            return r.isRegularFile == true && r.isSymbolicLink != true
        }
    }
    private func grok() throws -> Signal {
        let urls = try files("Library/Application Support/Grok Bot/sand-client-persistence").filter{$0.pathExtension == "kblob"}
        for url in urls {
            let info = try url.resourceValues(forKeys:[.contentModificationDateKey,.fileSizeKey])
            guard let date = info.contentModificationDate, versions[url] != date else { continue }
            guard (info.fileSize ?? 0) <= 32*1024*1024 else { return .unavailable }
            let data = try Data(contentsOf:url)
            guard let first = data.firstIndex(of:123), data.range(of:Data("\"entries\":[".utf8)) != nil,
                  data.range(of:Data("\"isStreaming\"".utf8)) != nil else {
                if requests[url] != nil { return .unavailable }
                versions[url] = date
                continue
            }
            let snapshot = try JSONDecoder().decode(Snapshot.self,from:data[first...])
            requests[url] = snapshot.pending(since:since.timeIntervalSince1970*1000)
            versions[url] = date
        }
        guard !requests.isEmpty, Set(requests.keys).isSubset(of:Set(urls)) else { return .unavailable }
        return requests.values.contains { !$0.isEmpty } ? .busy : .idle
    }
    private func log(_ client:DesktopClient) throws -> Signal {
        let google = client == .gemini
        let path = google ? "Library/Caches/com.google.GeminiMacOS/Logs" : "Library/Application Support/Doubao/sdk_storage/log"
        let prefix = google ? "diagnostic" : "saman_frontend_"
        let logs = try files(path).filter{$0.lastPathComponent.hasPrefix(prefix) && $0.pathExtension == "log"}.sorted{$0.lastPathComponent < $1.lastPathComponent}
        guard !logs.isEmpty else { return .unavailable }
        var stream = streams[client] ?? Stream()
        for url in logs.suffix(2) {
            let file = try FileHandle(forReadingFrom:url)
            defer { try? file.close() }
            let end = try file.seekToEnd()
            let offset = offsets[url] ?? 0
            guard end >= offset, end-offset <= 64*1024*1024 else { return .unavailable }
            if end == offset { continue }
            try file.seek(toOffset:offset)
            let data = try file.read(upToCount:Int(end-offset)) ?? Data()
            guard let last = data.lastIndex(of:10) else { return .unavailable }
            let token = Data((google ? "[Stream]" : "on_message_session_").utf8)
            for line in data[..<last].split(separator:10) where line.range(of:token) != nil {
                let text = String(decoding:line,as:UTF8.self)
                if offset == 0 {
                    let stamp:String
                    if google { stamp = String(text.prefix(15)) }
                    else {
                        guard let slash = text.prefix(48).firstIndex(of:"/") else { continue }
                        let day = url.lastPathComponent.dropFirst(prefix.count).prefix(9).replacingOccurrences(of:".",with:"")
                        stamp = day + "-" + text[text.index(after:slash)...].prefix(6)
                    }
                    if stamp < cutoff {
                        if text.contains("Loop exited normally after ") || text.contains("on_message_session_end") { stream.recognized = true }
                        continue
                    }
                }
                stream.consume(text,client:client)
            }
            offsets[url] = offset + UInt64(last+1)
            streams[client] = stream
            if offsets[url] != end { return .unavailable }
        }
        return stream.signal
    }
    func read(_ client:DesktopClient) -> Signal {
        do { return try client == .grok ? grok() : log(client) }
        catch { return .unavailable }
    }
}
