#!/bin/bash
# Run the production state machine with synthetic events and a harmless sleep spy.
set -eu
cd "$(dirname "$0")"
mkdir -p build/integration
sed '/^if CommandLine.arguments/,$d' main.swift > build/integration/main.swift
cat >> build/integration/main.swift <<'SWIFT'
let app = NSApplication.shared
let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
defer { try? FileManager.default.removeItem(at:dir) }
let keeper = Keeper()
precondition(keeper.auto)
UserDefaults.standard.set(false,forKey:"automatic")
defer {UserDefaults.standard.removeObject(forKey:"automatic")}
precondition(!keeper.auto)
keeper.unlimitedAC = false
keeper.monitor.roots = [dir]
var calls = 0
keeper.requestSleep = { calls += 1; return true }
let id = UUID().uuidString
func emit(_ event:String) throws {
    try Claude.receive(try JSONSerialization.data(withJSONObject:["session_id":id,"hook_event_name":event]),at:dir)
}
precondition(disabled() == false)
precondition(!UserDefaults.standard.bool(forKey:"autoLid"))
try emit("UserPromptSubmit")
keeper.tick()
precondition(keeper.process == nil && keeper.detected == 1)
keeper.start(hours:1,lid:false)
precondition(keeper.process != nil && !keeper.automaticSession)
let manualProcess = keeper.process
UserDefaults.standard.set(true,forKey:"automatic")
keeper.tick()
precondition(keeper.auto && keeper.process === manualProcess && !keeper.automaticSession)
keeper.stop()
keeper.process?.waitUntilExit()
keeper.tick()
try emit("Stop")
keeper.tick()
UserDefaults.standard.removeObject(forKey:"automatic")
precondition(keeper.auto)
for lid in [false,true] {
    keeper.lidSensor = { lid }
    try emit("UserPromptSubmit")
    keeper.tick()
    precondition(keeper.process?.isRunning == true && keeper.tasks?.count == 1)
    let automaticProcess = keeper.process
    UserDefaults.standard.set(false,forKey:"automatic")
    keeper.tick()
    precondition(!keeper.auto && keeper.process === automaticProcess && keeper.automaticSession)
    UserDefaults.standard.set(true,forKey:"automatic")
    try emit("Stop")
    keeper.tick()
    precondition(keeper.monitor.idleSince != nil && !keeper.stopping)
    keeper.monitor.idleSince = Date().addingTimeInterval(-62)
    keeper.tick()
    keeper.process?.waitUntilExit()
    keeper.tick()
    precondition(keeper.process == nil && calls == (lid ? 1 : 0))
}
try emit("UserPromptSubmit")
keeper.tick()
keeper.stop()
keeper.process?.waitUntilExit()
keeper.tick()
keeper.tick()
precondition(keeper.process == nil && calls == 1)
var displayCalls = 0
var powerErrors = 0
keeper.requestDisplaySleep = { displayCalls += 1; return true }
keeper.powerError = { _ in powerErrors += 1 }
keeper.displaySleepNow()
precondition(displayCalls == 1 && keeper.process == nil && calls == 1)
keeper.sleepAllowed = { false }
keeper.sleepNow()
precondition(calls == 1 && powerErrors == 1)
keeper.sleepAllowed = { true }
keeper.sleepNow()
precondition(calls == 2)
keeper.start(hours:1,lid:false)
let guardedProcess = keeper.process
precondition(guardedProcess?.isRunning == true)
keeper.displaySleepNow()
precondition(displayCalls == 2 && keeper.process === guardedProcess && guardedProcess?.isRunning == true)
keeper.requestSleep = {
    precondition(keeper.process == nil && guardedProcess?.isRunning == false)
    calls += 1
    return true
}
keeper.sleepNow()
guardedProcess?.waitUntilExit()
keeper.tick()
keeper.tick()
precondition(keeper.process == nil && calls == 3)
keeper.requestDisplaySleep = { false }
keeper.requestSleep = { false }
keeper.displaySleepNow()
keeper.sleepNow()
precondition(powerErrors == 3)
print("Display-only, manual sleep, cleanup ordering and failure checks passed")
let tmp = dir.appendingPathComponent("cleanup")
try FileManager.default.createDirectory(at:tmp,withIntermediateDirectories:true)
let c = tmp.appendingPathComponent("claude.json"), a = tmp.appendingPathComponent("hooks.json")
let unrelated = Data(#"{"existing":true}"#.utf8)
try unrelated.write(to:c)
try unrelated.write(to:a)
try Claude.update(true,at:c)
try Antigravity.update(true,at:a)
try Removal.disconnect(claude:c,antigravity:a)
for file in [a,c] {
    let json = try String(contentsOf:file,encoding:.utf8)
    precondition(json.contains("existing") && !json.contains("--lidbrew-"))
}
let events = tmp.appendingPathComponent("Events")
try Claude.append(id:UUID().uuidString,source:"claude",type:"task_started",at:events)
try unrelated.write(to:events.appendingPathComponent("other.jsonl"))
try Removal.removeEvents(events)
let remaining = try FileManager.default.contentsOfDirectory(atPath:events.path)
precondition(remaining == ["other.jsonl"])
print("Scoped uninstall cleanup passed")
try Authorization.program.write(to:dir.appendingPathComponent("guard"),atomically:true,encoding:.utf8)
let syntax = try run("/bin/bash",["-n",dir.appendingPathComponent("guard").path])
syntax.waitUntilExit()
precondition(syntax.terminationStatus == 0)
print("Auto-start, open/closed finish, manual stop and helper syntax passed")
SWIFT
swiftc -target "$(uname -m)-apple-macosx14.0" -F build/deps -framework Sparkle -Xlinker -rpath -Xlinker "$PWD/build/deps" Lifecycle.swift Panel.swift Confirmation.swift Protection.swift Clients.swift Temperature.swift Integration.swift Authorization.swift Settings.swift build/integration/main.swift build/Guard.swift -o build/integration/flow
build/integration/flow -autoLid NO -threshold 95
