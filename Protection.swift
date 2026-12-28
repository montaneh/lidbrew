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
    if thermal == .serious || thermal == .critical { return "系统温度过高" }
    guard let power else { return "无法读取供电状态" }
    if !power.ac {
        if requireAC { return "需要接通电源" }
        guard let level = power.percent else { return "无法读取电量" }
        if level <= 20 { return "电量已降至 20% 或以下" }
    }
    return nil
}

struct Session {
    let url: URL
    var offset: UInt64 = 0
    var active = Set<String>()
    mutating func poll() throws {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let end = try file.seekToEnd()
        guard end >= offset else { throw CocoaError(.fileReadCorruptFile) }
        if end == offset { return }
        try file.seek(toOffset: offset)
        while offset < end {
            let data = try file.read(upToCount: Int(min(end - offset, 8*1024*1024))) ?? Data()
            guard let last = data.lastIndex(of: 10) else {
                if data.count >= 8*1024*1024 { throw CocoaError(.fileReadTooLarge) }
                return
            }
            for line in data[..<last].split(separator: 10) {
                guard ["task_started", "task_complete", "turn_aborted"].contains(where: { line.range(of: Data($0.utf8)) != nil }),
                      let event = try JSONSerialization.jsonObject(with: line) as? [String:Any],
                      event["type"] as? String == "event_msg",
                      let payload = event["payload"] as? [String:Any],
                      let turn = payload["turn_id"] as? String else { continue }
                switch payload["type"] as? String {
                case "task_started": active.insert(turn)
                case "task_complete", "turn_aborted": active.remove(turn)
                default: break
                }
            }
            offset += UInt64(last + 1)
        }
    }
}

final class Tasks {
    var sessions: [Session] = []
    var idleSince: Date?
    var count: Int { sessions.reduce(0) { $0 + $1.active.count } }
    func scan(root: URL) {
        guard let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey]) else { return }
        for case let url as URL in files where url.pathExtension == "jsonl" && url.lastPathComponent.hasPrefix("rollout-") {
            guard let modified = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
                  modified.timeIntervalSinceNow > -86400 else { continue }
            var session = Session(url: url)
            do { try session.poll() } catch { continue }
            if !session.active.isEmpty { sessions.append(session) }
        }
    }
    func finished(at now: Date) throws -> Bool {
        for index in sessions.indices { try sessions[index].poll() }
        if count > 0 { idleSince = nil; return false }
        if idleSince == nil { idleSince = now }
        return now.timeIntervalSince(idleSince!) >= 60
    }
}
