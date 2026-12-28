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
    static let labels:Set<String> = [
        "stop generating","stop response","stop generating response","stop responding","stop generation","stop task","stop agent","stop streaming","stop thinking","stop running","stop answer","stop reply","interrupt agent","cancel generation",
        "停止生成","停止回答","停止回复","停止响应","停止回覆","停止輸出","停止输出","停止思考","停止推理","停止任务","停止运行","停止本次回答","终止生成","停止回應","停止產生","停止作答","停止执行","中断生成"
    ]
    static func doubaoGenerating(_ classes:[String]) -> Bool {
        classes.contains { $0.hasPrefix("to-bottom-button-") } &&
        classes.contains { $0.hasPrefix("loading-") }
    }
    static func isStop(_ label:String) -> Bool {
        var s = label.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        for suffix in [" (esc)"," (escape)","（esc）","-button","_button","button"] where s.hasSuffix(suffix) { s.removeLast(suffix.count) }
        s = s.replacingOccurrences(of:"-",with:" ").replacingOccurrences(of:"_",with:" ")
        return labels.contains(s) || ["stopresponse","stopgenerating","stopstreaming","stopgeneration","stopanswer"].contains(s)
    }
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
                return Record(source:source,start:start,end:now,result:signal == .closed ? "任务中止" : "界面已空闲")
            }
        }
        return nil
    }
}

enum DesktopProbe {
    static func attribute(_ e:AXUIElement,_ key:String) -> CFTypeRef? {
        var x:CFTypeRef?
        guard AXUIElementCopyAttributeValue(e,key as CFString,&x) == .success else { return nil }
        return x
    }
    // Inspect control metadata only. Never request AXValue, selected text, or screenshots.
    static func read(_ client:DesktopClient) -> Signal {
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier:client.rawValue)
        if apps.isEmpty { return .closed }
        guard AXIsProcessTrusted() else { return .unavailable }
        let end = ProcessInfo.processInfo.systemUptime + 1.5
        var readable = false
        for app in apps {
            let root = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(root,0.15)
            guard let windows = attribute(root,"AXWindows") as? [AXUIElement], !windows.isEmpty else { return .unavailable }
            for window in windows {
                var todo = [window], visited = 0
                var composer = false, stop = false
                while let e = todo.popLast() {
                    visited += 1
                    if visited > 2400 || ProcessInfo.processInfo.systemUptime > end { return .unavailable }
                    var pair:CFArray?
                    guard AXUIElementCopyMultipleAttributeValues(e,["AXRole","AXChildren"] as CFArray,[],&pair) == .success,
                          let data = pair as? [Any], data.count == 2, let role = data[0] as? String else { return .unavailable }
                    if ["AXTextArea","AXTextField","AXComboBox"].contains(role) { composer = true }
                    // Doubao exposes its reply spinner on the conversation scroll control.
                    if client == .doubao && role == "AXGroup",
                       let classes = attribute(e,"AXDOMClassList") as? [String],
                       Signal.doubaoGenerating(classes) { return .busy }
                    if role == "AXButton" {
                        for key in ["AXDescription","AXTitle","AXHelp","AXIdentifier"] {
                            guard let text = attribute(e,key) as? String, text.count < 64 else { continue }
                            let normalized = text.lowercased()
                            if Signal.isStop(text) { return .busy }
                            if ["stop","停止","stop-button","stop_button"].contains(normalized) { stop = true }
                            if ["send","send message","发送","发送消息","submit"].contains(normalized) { composer = true }
                        }
                    }
                    if let children = data[1] as? [AXUIElement] { todo.append(contentsOf:children) }
                }
                if stop && composer { return .busy }
                if composer { readable = true }
            }
        }
        return readable ? .idle : .unavailable
    }
}

final class DesktopMonitor:ObservableObject {
    @Published var states = [DesktopClient:Signal]()
    var activities = [DesktopClient:DesktopActivity]()
    var onRecord:((Record)->Void)?
    private var scanning = false
    private var sampled = Date.distantPast
    var active:[DesktopClient] { DesktopClient.allCases.filter { activities[$0]?.started != nil } }
    var identities:Set<String> {
        Set(active.map { $0.rawValue + String(activities[$0]!.started!.timeIntervalSince1970) })
    }
    var canConfirmIdle:Bool { DesktopClient.allCases.filter(\.enabled).allSatisfy { (states[$0] == .idle || states[$0] == .closed) && Date().timeIntervalSince(sampled) < 10 } }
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
            let results = enabled.map { ($0,DesktopProbe.read($0)) }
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
