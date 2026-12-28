import Foundation
@main struct Checks {
    static func main() throws {
        let ac = Power(ac: true, percent: 15)
        let battery = Power(ac: false, percent: 80)
        precondition(risk(.nominal, ac, true) == nil)
        precondition(risk(.fair, battery, false) == nil)
        precondition(risk(.fair, battery, true) != nil)
        precondition(risk(.nominal, Power(ac: false, percent: 20), false) != nil)
        for level in [ProcessInfo.ThermalState.serious, .critical] {
            precondition(risk(level, ac, false) != nil)
        }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: dir) }
        func event(_ name: String, _ turn: String) -> String {
            "{\"type\":\"event_msg\",\"payload\":{\"type\":\"\(name)\",\"turn_id\":\"\(turn)\"}}\n"
        }
        let file = dir.appendingPathComponent("rollout-test.jsonl")
        var log = event("task_started","a") + event("task_started","b")
        try log.write(to: file, atomically: true, encoding: .utf8)
        let tasks = Tasks()
        tasks.scan(root: dir)
        precondition(tasks.count == 2)
        let start = Date()
        func check(_ seconds: Double, _ expected: Bool) throws {
            try log.write(to: file, atomically: true, encoding: .utf8)
            let result = try tasks.finished(at: start.addingTimeInterval(seconds))
            precondition(result == expected)
        }
        log += event("task_complete","a")
        try check(0,false)
        try check(120,false)
        log += event("turn_aborted","b").dropLast()
        try check(180,false)
        precondition(tasks.count == 1)
        log += "\n"
        try check(181,false)
        try check(240,false)
        log += event("task_started","c")
        try check(241,false)
        log += event("task_complete","c")
        try check(242,false)
        try check(302,true)
        log += event("task_started","d")
        try check(310,false)
        precondition(!tasks.stalled(at:start.addingTimeInterval(2109)))
        log += event("token_count","d")
        try check(2110,false)
        precondition(tasks.stalled(at:start.addingTimeInterval(2110)))
        log += event("function_call_output","d")
        try check(2111,false)
        precondition(!tasks.stalled(at:start.addingTimeInterval(2111)))
        print("Protection checks passed")
        if CommandLine.arguments.contains("--live") {
            let live = Tasks()
            live.scan(root: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex/sessions"))
            print("Active turns",live.count)
        }
    }
}
