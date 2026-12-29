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
        let big = dir.appendingPathComponent("large.jsonl")
        let huge = String(repeating:"x",count:9*1024*1024)
        try (event("task_started","a") + huge + "\n" + event("task_complete","a") + event("task_started","b")).write(to:big,atomically:true,encoding:.utf8)
        var reader = Session(url:big)
        try reader.poll()
        precondition(reader.active == ["b"] && !reader.pending)
        let file = dir.appendingPathComponent("rollout-test.jsonl")
        var log = event("task_started","a") + event("task_started","b")
        try log.write(to: file, atomically: true, encoding: .utf8)
        let tasks = Tasks()
        tasks.scan(root: dir)
        precondition(tasks.count == 2)
        let start = Date()
        precondition(tasks.breakdown(recent:nil, at:start) == "Codex ×2")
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
        for closed: Bool? in [true,false,nil] {
            for done in [true,false] {
                for restored in [true,false] {
                    for count in [0,1,2] {
                        let actual = CompletionPolicy.sleep(completed:done,restored:restored,active:count,closed:closed)
                        precondition(actual == (done && restored && count == 0 && closed == true))
                    }
                }
            }
        }
        let root = dir.appendingPathComponent("mixed")
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        let mixed = Tasks()
        mixed.roots = [root]
        var records = [Record]()
        mixed.onRecord = { records.append($0) }
        let id = UUID().uuidString
        func hook(_ kind:String) throws {
            let data = try JSONSerialization.data(withJSONObject:["session_id":id,"hook_event_name":kind,"prompt":"PRIVATE"])
            try Claude.receive(data,at:root)
        }
        func poll(_ t:Double, _ expected:Int,_ ready:Bool = false) throws {
            let result = try mixed.finished(at:start.addingTimeInterval(t))
            precondition(mixed.count == expected && ready == result)
        }
        try poll(0,0)
        try hook("UserPromptSubmit")
        try poll(1,1)
        let second = root.appendingPathComponent("rollout-new.jsonl")
        try event("task_started","nested").write(to:second,atomically:true,encoding:.utf8)
        try poll(3,2)
        try hook("Stop")
        try poll(4,1)
        try (event("task_started","nested")+event("task_complete","nested")).write(to:second,atomically:true,encoding:.utf8)
        try poll(5,0)
        try hook("UserPromptSubmit")
        try poll(64,1)
        try hook("Interrupt")
        try poll(66,0)
        try poll(125,0)
        try poll(126,0,true)
        precondition(records.count == 3 && records.last?.result == "任务中止")
        let saved = try String(contentsOf:root.appendingPathComponent("claude-\(id).jsonl"),encoding:.utf8)
        precondition(!saved.contains("PRIVATE"))
        let settings = dir.appendingPathComponent("settings.json")
        try #"{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"existing"}]}]},"other":1}"#.write(to:settings,atomically:true,encoding:.utf8)
        try Claude.update(true,at:settings)
        try Claude.update(true,at:settings)
        let rules = try String(contentsOf:settings,encoding:.utf8)
        precondition(rules.components(separatedBy:"--lidbrew-event").count == Claude.kinds.count+1)
        try Claude.update(false,at:settings)
        let removed = try String(contentsOf:settings,encoding:.utf8)
        precondition(removed.contains("existing") && removed.contains("other") && !removed.contains("--lidbrew-event"))
        print("Mixed sessions, hook privacy, settings and 36 sleep decisions passed")
        let configURL = dir.appendingPathComponent("hooks.json")
        try Data(#"{"other":{"keep":true}}"#.utf8).write(to:configURL)
        try Antigravity.update(true,at:configURL)
        try Antigravity.update(true,at:configURL)
        let connected = try String(contentsOf:configURL,encoding:.utf8)
        precondition(Antigravity.phases.allSatisfy { connected.contains($0) })
        try Antigravity.update(false,at:configURL)
        let cleaned = try String(contentsOf:configURL,encoding:.utf8)
        precondition(cleaned.contains("other") && !cleaned.contains(Antigravity.key))
        let ag = Tasks(), agID = UUID().uuidString
        ag.roots = [dir.appendingPathComponent("ag")]
        func emitHook(_ phase:String) throws {
            try Antigravity.receive(JSONSerialization.data(withJSONObject:["conversationId":agID,"hookEventName":phase,"prompt":"private prompt"]),at:ag.roots[0])
            _ = try ag.finished(at:Date())
        }
        try emitHook("PreInvocation")
        let originalIDs = ag.identities
        try emitHook("PostInvocation")
        try emitHook("PreInvocation")
        precondition(ag.count == 1 && ag.identities == originalIDs)
        let agSaved = try String(contentsOf:ag.sessions[0].url,encoding:.utf8)
        precondition(!agSaved.contains("private prompt"))
        try emitHook("Stop")
        precondition(ag.count == 0)
        var google = ClientEvents.Stream()
        let gemStart = "[RobinProcessQueryStreamer.swift openTurn] [Stream] SEND#1: initialRequest"
        let gemEnd = "[ChatQueryHandler.swift processStreamResponses] [Stream] Loop exited normally after 100 responses"
        google.consume(gemStart,client:.gemini)
        google.consume(gemStart,client:.gemini)
        google.consume(gemEnd,client:.gemini)
        precondition(google.signal == .busy)
        google.consume(gemEnd,client:.gemini)
        precondition(google.signal == .idle)
        var bean = ClientEvents.Stream()
        for id in ["one","two","one"] {
            bean.consume(#"{"eventName":"on_message_session_start","chat_session_id":"\#(id)"}"#,client:.doubao)
        }
        bean.consume(#"{"eventName":"on_message_session_end","chat_session_id":"two"}"#,client:.doubao)
        precondition(bean.signal == .busy)
        bean.consume(#"{"eventName":"on_message_session_end","chat_session_id":"one"}"#,client:.doubao)
        precondition(bean.signal == .idle)
        let question = #"{"kind":"message","role":"user","requestId":"a","timestampMs":1000}"#
        let answer = #"{"kind":"send-message","message":{"type":"text"},"requestId":"a","timestampMs":2000}"#
        for (items,busy) in [(question,true),(question+","+answer,false)] {
            let json = #"{"value":{"entries":[\#(items)]}}"#
            let snapshot = try JSONDecoder().decode(ClientEvents.Snapshot.self,from:Data(json.utf8))
            precondition(!snapshot.pending(since:0).isEmpty == busy)
        }
        // A short Grok request overlaps one long Codex turn. Include the
        // existing three idle samples and a second reply for the same request.
        let overlap = Tasks()
        overlap.sessions = [reader]
        var recent:Record?
        func replay(_ entries:String, _ seconds:Double, _ total:Int, _ detail:String) throws {
            let data = Data(#"{"value":{"entries":[\#(entries)]}}"#.utf8)
            let snapshot = try JSONDecoder().decode(ClientEvents.Snapshot.self,from:data)
            let now = start.addingTimeInterval(seconds)
            let signal:Signal = snapshot.pending(since:0).isEmpty ? .idle : .busy
            if let end = overlap.desktop.activities[.grok,default:DesktopActivity()].update(signal,now:now,source:"Grok Bot") {
                recent = end
            }
            precondition(overlap.count == total && overlap.breakdown(recent:recent,at:now) == detail)
            precondition(overlap.sessions[0].active == ["b"])
        }
        let both = "Codex ×1 · Grok Bot ×1"
        let replied = question + "," + answer
        try replay("",0,1,"Codex ×1")
        try replay(question,2,2,both)
        try replay(question,4,2,both)
        try replay(replied,12,2,both)
        try replay(replied,14,2,both)
        try replay(replied,16,1,"Codex ×1 · " + L("Grok Bot 刚结束","Grok Bot just ended"))
        try replay(replied + "," + answer,18,1,"Codex ×1 · " + L("Grok Bot 刚结束","Grok Bot just ended"))
        precondition(overlap.breakdown(recent:recent,at:start.addingTimeInterval(31)) == "Codex ×1")
        let next = question.replacingOccurrences(of:"\"a\"",with:"\"b\"")
        try replay(replied + "," + next,22,2,both)
        overlap.sessions = []
        precondition(overlap.breakdown(recent:recent,at:start.addingTimeInterval(23)) == "Grok Bot ×1")
        overlap.desktop.activities.removeAll()
        precondition(overlap.count == 0 && overlap.breakdown(recent:recent,at:start.addingTimeInterval(17)).isEmpty)
        print("Codex + Grok Bot overlap, reply confirmation, history hint and expiry passed")
        var activity = DesktopActivity()
        for signal:Signal in [.busy,.idle,.idle,.unavailable,.idle,.idle] {
            precondition(activity.update(signal,now:start,source:"Gemini") == nil)
        }
        ag.desktop.activities[.gemini] = activity
        precondition(ag.count == 1 && ag.desktop.pending)
        precondition(activity.update(.idle,now:start,source:"Gemini") != nil)
        print("Antigravity and desktop signal checks passed")
        print("Protection checks passed")
        if CommandLine.arguments.contains("--live") {
            let live = Tasks()
            live.scan(root: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex/sessions"))
            print("Active turns",live.count)
        }
    }
}
