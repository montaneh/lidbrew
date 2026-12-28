import Foundation
import IOKit
import UserNotifications

enum Claude {
    static let home = FileManager.default.homeDirectoryForCurrentUser
    static let events = home.appendingPathComponent("Library/Application Support/LidBrew/Events")
    static let config = home.appendingPathComponent(".claude/settings.json")
    static let kinds = ["UserPromptSubmit","PostToolUse","Stop","StopFailure","Interrupt","SessionEnd"]
    static var command: String {
        let exe = Bundle.main.executableURL!.path.replacingOccurrences(of:"'",with:"'\\''")
        return "'\(exe)' --lidbrew-event"
    }
    static func receive(_ data:Data, at root:URL) throws {
        guard let json = try JSONSerialization.jsonObject(with:data) as? [String:Any],
              let id = json["session_id"] as? String, UUID(uuidString:id) != nil,
              let kind = json["hook_event_name"] as? String, kinds.contains(kind) else { return }
        let type = kind == "UserPromptSubmit" ? "task_started" : kind == "PostToolUse" ? "function_call_output" : kind == "Stop" ? "task_complete" : "turn_aborted"
        try append(id:id,source:"claude",type:type,at:root)
    }
    static func append(id:String,source:String,type:String,at root:URL) throws {
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        let url = root.appendingPathComponent("\(source)-\(id).jsonl")
        let row:[String:Any] = ["type":"event_msg","payload":["type":type,"turn_id":id],"time":Date().timeIntervalSince1970]
        var bytes = try JSONSerialization.data(withJSONObject:row)
        bytes.append(10)
        let fd = open(url.path,O_CREAT|O_APPEND|O_WRONLY|O_NOFOLLOW,0o600)
        guard fd >= 0 else { throw CocoaError(.fileWriteUnknown) }
        defer { close(fd) }
        try FileHandle(fileDescriptor:fd,closeOnDealloc:false).write(contentsOf:bytes)
    }
    typealias Object = [String:Any]
    static func update(_ enable:Bool, at file:URL = config) throws {
        let fm = FileManager.default
        let exists = fm.fileExists(atPath:file.path)
        let old = exists ? try Data(contentsOf:file) : Data("{}".utf8)
        guard var settings = try JSONSerialization.jsonObject(with:old) as? Object,
              var hooks = (settings["hooks"] ?? Object()) as? Object else { throw CocoaError(.fileReadCorruptFile) }
        for kind in kinds {
            guard var rules = (hooks[kind] ?? [Object]()) as? [Object] else { throw CocoaError(.fileReadCorruptFile) }
            rules.removeAll { rule in
                guard let group = rule["hooks"] as? [Object], group.count == 1,
                      let cmd = group[0]["command"] as? String else { return false }
                return cmd == command || cmd.hasSuffix("/LidBrew' --lidbrew-event")
            }
            if enable { rules.append(["hooks":[["type":"command","command":command,"timeout":5]]]) }
            hooks[kind] = rules.isEmpty ? nil : rules
        }
        settings["hooks"] = hooks
        try fm.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true)
        let new = try JSONSerialization.data(withJSONObject:settings,options:[.prettyPrinted,.sortedKeys,.withoutEscapingSlashes])
        if exists {
            guard try Data(contentsOf:file) == old, try file.resourceValues(forKeys:[.isSymbolicLinkKey]).isSymbolicLink != true else { throw CocoaError(.fileWriteUnknown) }
        }
        try new.write(to:file,options:.atomic)
    }
}

enum CompletionPolicy {
    static func sleep(completed:Bool, restored:Bool, active:Int, closed:Bool?) -> Bool {
        completed && restored && active == 0 && closed == true
    }
    static func lidClosed() -> Bool? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("IOPMrootDomain"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        return IORegistryEntryCreateCFProperty(service,"AppleClamshellState" as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() as? Bool
    }
}

struct Record: Codable, Identifiable {
    var id = UUID()
    let source:String
    let start:Date
    let end:Date
    let result:String
    var localizedResult:String {
        if result == "界面已空闲" { return L("界面已空闲","UI idle") }
        return result == "任务完成" ? L("任务完成","Completed") : L("任务中止","Interrupted")
    }
    var duration:String {
        let s = max(0,Int(end.timeIntervalSince(start)))
        return String(format:"%02d:%02d:%02d",s/3600,s/60%60,s%60)
    }
}
final class Journal: ObservableObject {
    static let shared = Journal()
    @Published var rows:[Record] = (UserDefaults.standard.data(forKey:"history").flatMap { try? JSONDecoder().decode([Record].self,from:$0) }) ?? []
    func add(_ record:Record) {
        rows = Array(([record]+rows).prefix(100))
        UserDefaults.standard.set(try? JSONEncoder().encode(rows),forKey:"history")
        if UserDefaults.standard.bool(forKey:"notify") {
            let content = UNMutableNotificationContent()
            content.title = "\(record.source) · \(record.localizedResult)"
            content.body = L("运行时长 \(record.duration)", "Duration: \(record.duration)")
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier:record.id.uuidString,content:content,trigger:nil))
        }
    }
}

enum AppLanguage {
    static var code:String {
        let choice = UserDefaults.standard.string(forKey:"interfaceLanguage") ?? "system"
        if choice == "en" || choice == "zh-Hans" { return choice }
        return Locale.preferredLanguages.first?.hasPrefix("zh") == true ? "zh-Hans" : "en"
    }
    static var locale:Locale { Locale(identifier:code) }
    static func time(_ date:Date, day:Bool = false, seconds:Bool = false) -> String {
        date.formatted(Date.FormatStyle(date:day ? .abbreviated : .omitted,time:seconds ? .standard : .shortened,locale:locale))
    }
}
func L(_ zh:String, _ en:String) -> String {
    AppLanguage.code == "zh-Hans" ? zh : en
}
