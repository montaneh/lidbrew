import Foundation
import IOKit.ps

struct Power {
    let ac: Bool
    let percent: Int?
    static func current() -> Power? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let source = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?,
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        var level: Int?
        for item in list {
            guard let data = IOPSGetPowerSourceDescription(info, item)?.takeUnretainedValue() as? [String:Any],
                  data["Type"] as? String == "InternalBattery",
                  let n = data["Current Capacity"] as? Int, let max = data["Max Capacity"] as? Int, max > 0 else { continue }
            level = n * 100 / max
        }
        return Power(ac: source == "AC Power", percent: level)
    }
}

func risk(_ thermal: ProcessInfo.ThermalState, _ power: Power?, _ requireAC: Bool) -> String? {
    if thermal == .serious || thermal == .critical { return L("系统温度过高", "Mac is too hot") }
    guard let power else { return L("无法读取供电状态", "Power source unavailable") }
    if !power.ac {
        if requireAC { return L("请给 Mac 充电", "Connect a power adapter") }
        guard let level = power.percent else { return L("无法读取电量", "Battery level unavailable") }
        if level <= 20 { return L("电量已降至 20% 或以下", "Battery at or below 20%") }
    }
    return nil
}

struct Session {
    let url: URL
    var source:String { url.lastPathComponent.hasPrefix("antigravity-") ? "Antigravity" : url.lastPathComponent.hasPrefix("claude-") ? "Claude Code" : "Codex" }
    var progressEvents = 0
    var offset: UInt64 = 0
    var began = [String:Date]()
    var completed = [Record]()
    var pending = false
    var active = Set<String>()
    static let format:ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime,.withFractionalSeconds]
        return f
    }()
    private static let events = ["task_started","task_complete","turn_aborted","function_call_output","agent_message","custom_tool_call_output"]
    private static let signals = events.map { Data($0.utf8) }
    private static let lifecycle = Array(signals.prefix(3))
    mutating func poll(trackProgress: Bool = false) throws {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let end = try file.seekToEnd()
        guard end >= offset else { throw CocoaError(.fileReadCorruptFile) }
        pending = false
        if end == offset { return }
        while offset < end {
            // Re-read the trailing partial line, even across multi-MB image events.
            try file.seek(toOffset: offset)
            var data = Data()
            repeat {
                let remaining = Int(end - offset) - data.count
                let chunk = try file.read(upToCount:min(remaining, 8*1024*1024)) ?? Data()
                if chunk.isEmpty { pending = true; return }
                data.append(chunk)
                if chunk.contains(10) { break }
                guard data.count < 64*1024*1024 else { throw CocoaError(.fileReadTooLarge) }
            } while true
            guard let last = data.lastIndex(of:10) else { pending = true; return }
            for line in data[..<last].split(separator: 10) {
                let types = trackProgress ? Self.signals : Self.lifecycle
                guard types.contains(where: { line.range(of: $0) != nil }),
                      let event = try JSONSerialization.jsonObject(with: line) as? [String:Any],
                      let payload = event["payload"] as? [String:Any],
                      let kind = payload["type"] as? String else { continue }
                if trackProgress && Self.events.contains(kind) { progressEvents += 1 }
                guard event["type"] as? String == "event_msg",
                      let turn = payload["turn_id"] as? String else { continue }
                guard Self.events.prefix(3).contains(kind) else { continue }
                let date = (event["time"] as? Double).map(Date.init(timeIntervalSince1970:))
                    ?? (event["timestamp"] as? String).flatMap { Self.format.date(from:$0) } ?? Date()
                switch kind {
                case "task_started":
                    guard active.insert(turn).inserted else { continue }
                    began[turn] = date
                case "task_complete", "turn_aborted":
                    if active.remove(turn) != nil, let start = began.removeValue(forKey:turn) {
                        completed.append(Record(source:source,start:start,end:date,result:kind == "task_complete" ? "任务完成" : "任务中止"))
                    }
                default: break
                }
            }
            offset += UInt64(last + 1)
        }
    }
}

final class Tasks {
    let desktop = DesktopMonitor()
    var sessions: [Session] = []
    var lastProgress = Date()
    func stalled(at now: Date) -> Bool {
        count > 0 && now.timeIntervalSince(lastProgress) >= 1800
    }
    var idleSince: Date?
    var count: Int { sessions.reduce(desktop.active.count) { $0 + $1.active.count } }
    // Match count: one per active turn, one per busy desktop app. Never delay
    // protection for short requests or count the recent history hint as work.
    func breakdown(recent: Record?, at now: Date) -> String {
        var counts = [String:Int]()
        for session in sessions where !session.active.isEmpty {
            counts[session.source, default:0] += session.active.count
        }
        for client in desktop.active { counts[client.name, default:0] += 1 }
        guard !counts.isEmpty else { return "" }
        func title(_ name:String) -> String {
            DesktopClient.allCases.first { $0.name == name }?.title ?? name
        }
        var parts = counts.sorted { $0.key < $1.key }.map { "\(title($0.key)) ×\($0.value)" }
        if let recent, counts[recent.source] == nil, (0..<15).contains(now.timeIntervalSince(recent.end)) {
            let name = title(recent.source)
            parts.append(L("\(name) 刚结束", "\(name) just ended"))
        }
        return parts.joined(separator:" · ")
    }
    var roots = [URL]()
    var onRecord: ((Record)->Void)?
    private var observed = Date()
    private var initial = true
    var identities: Set<String> {
        desktop.identities.union(sessions.flatMap { session in session.active.map { session.url.lastPathComponent + $0 + String(session.began[$0]?.timeIntervalSince1970 ?? 0) } })
    }
    func scan(root:URL) {
        roots = [root]
        _ = try? finished(at:Date())
    }
    func finished(at now: Date) throws -> Bool {
        let fm = FileManager.default
        var known = Set(sessions.map(\.url))
        for root in roots where fm.fileExists(atPath:root.path) {
            var failed = false
            guard let files = fm.enumerator(at:root,includingPropertiesForKeys:[.contentModificationDateKey],options:[.skipsHiddenFiles],errorHandler:{ _,_ in failed = true; return false }) else { throw CocoaError(.fileReadUnknown) }
            for case let url as URL in files where url.pathExtension == "jsonl" && (url.lastPathComponent.hasPrefix("rollout-") || url.lastPathComponent.hasPrefix("antigravity-") || url.lastPathComponent.hasPrefix("claude-")) && !known.contains(url) {
                guard let modified = try url.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate,
                      modified.timeIntervalSinceNow > -86400 else { continue }
                sessions.append(Session(url:url))
                known.insert(url)
            }
            if failed { throw CocoaError(.fileReadUnknown) }
        }
        sessions.removeAll { $0.active.isEmpty && !fm.fileExists(atPath:$0.url.path) }
        for index in sessions.indices {
            let before = sessions[index].progressEvents
            try sessions[index].poll(trackProgress:!initial)
            if sessions[index].progressEvents != before { lastProgress = now }
            for record in sessions[index].completed where !initial && record.end >= observed {
                onRecord?(record)
            }
            sessions[index].completed.removeAll()
        }
        initial = false
        if let latest = desktop.activities.values.compactMap(\.started).max() { lastProgress = max(lastProgress,latest) }
        if count > 0 || sessions.contains(where:{ $0.pending }) { idleSince = nil; return false }
        if idleSince == nil { idleSince = now }
        return now.timeIntervalSince(idleSince!) >= 60
    }
}
