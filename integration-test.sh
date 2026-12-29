#!/bin/bash
# Run the production state machine with synthetic events and a harmless sleep spy.
set -eu
cd "$(dirname "$0")"
mkdir -p build/integration
sed -e '/^if CommandLine.arguments/,$d' -e 's/var launchLid = Authorization.launch/var launchLid = fakeLid/' \
    -e 's/confirmLid(/simulateConfirmation(/g' main.swift > build/integration/main.swift
if grep -q 'Authorization.launch' build/integration/main.swift; then exit 1; fi
cat >> build/integration/main.swift <<'SWIFT'
let app = NSApplication.shared
func simulateConfirmation(hours:Int,requireAC:Bool,taskCount:Int,switching:Bool = false) -> Bool { true }
let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
defer { try? FileManager.default.removeItem(at:dir) }
let keeper = Keeper()
// Tests must never use the installed helper, even on a pre-authorized Mac.
UserDefaults.standard.set(false,forKey:"autoLid")
defer { UserDefaults.standard.removeObject(forKey:"autoLid") }
UserDefaults.standard.removeObject(forKey:"stayOnline")
precondition(keeper.auto && keeper.stayOnline)
defer { UserDefaults.standard.removeObject(forKey:"stayOnline") }
UserDefaults.standard.set(false,forKey:"stayOnline")
precondition(!keeper.stayOnline)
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
// The installed copy may already be guarding live work. Do not change its power settings.
keeper.readSleepDisabled = { false }
precondition(!UserDefaults.standard.bool(forKey:"autoLid"))
let display = Display()
func state(_ automatic:Bool = false) -> LidState {
    display.guidance(automatic:automatic,autoLid:true).state
}
precondition(state() == .wait)
keeper.tick()
display.refresh(keeper)
precondition(state() == .rest && state(true) == .rest)
display.tracking = false
precondition(state() == .wait)
display.tracking = true
display.detected = nil
precondition(state() == .wait)
display.detected = 0
display.uncertainTasks = true
precondition(state() == .wait)
display.uncertainTasks = false
display.scanning = true
precondition(state() == .wait)
display.scanning = false
display.sleepNeedsCheck = true
precondition(state() == .wait)
try emit("UserPromptSubmit")
keeper.tick()
precondition(keeper.process == nil && keeper.detected == 1)
display.refresh(keeper)
precondition(state() == .wait && state(true) == .wait)
display.power = Power(ac:false,percent:75)
display.autoRequiresPower = true
precondition(state(true) == .wait)
keeper.start(hours:1,lid:false)
precondition(keeper.process != nil && !keeper.automaticSession)
display.refresh(keeper)
precondition(state() == .wait)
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
    display.refresh(keeper)
    precondition(state(true) == .rest)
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
keeper.readSleepDisabled = { true }
keeper.sleepNow()
precondition(calls == 1 && powerErrors == 1)
keeper.readSleepDisabled = { false }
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

// Test AC transitions with an isolated event log and no hardware sleep requests.
try emit("Stop")
let online = Keeper()
online.monitor.roots = [dir]
online.lidSensor = { true }
online.readSleepDisabled = { false }
online.requestSleep = { calls += 1; return true }
var source: Power? = Power(ac:false,percent:80)
online.readPower = { source }
var thermal: ProcessInfo.ThermalState = .nominal
online.readThermalState = { thermal }
let adapter = Power(ac:true,percent:80)
let battery = Power(ac:false,percent:80)
func settle() {
    precondition(online.stopping || online.process == nil)
    online.process?.waitUntilExit()
    online.tick()
    online.tick()
    precondition(online.process == nil)
}
precondition(!online.stayOnline)
UserDefaults.standard.removeObject(forKey:"stayOnline")
precondition(online.stayOnline)
precondition(online.unlimitedAC)
online.tick()
precondition(online.process == nil)
source = adapter
online.tick()
let lease = online.process
precondition(lease?.isRunning == true && online.onlineActive)
online.monitor.idleSince = Date().addingTimeInterval(-120)
online.monitor.lastProgress = Date().addingTimeInterval(-3600)
online.tick()
display.refresh(online)
precondition(display.grace == nil && state(true) == .wait && !online.stopping)
display.lid = true
display.lidConfirmed = true
precondition(state(true) == .ready)
display.lidConfirmed = false
precondition(state(true) == .wait)
try emit("UserPromptSubmit")
online.tick()
precondition(online.tasks?.count == 1 && online.process === lease && !online.stopping)
display.refresh(online)
precondition(display.clients == "Claude Code ×1" && online.taskSources.title == display.clients)
precondition(!online.taskSources.isHidden && online.item.button?.toolTip?.contains(display.clients) == true)
try emit("Stop")
online.tick()
precondition(online.tasks?.count == 0 && online.monitor.idleSince == nil && !online.completionPending)
display.refresh(online)
precondition(display.clients.isEmpty && online.taskSources.isHidden)
precondition(online.item.button?.toolTip?.contains("Claude Code") == false)
source = battery
online.tick()
settle()
precondition(calls == 3 && !online.onlineActive && online.stayOnline)

// The existing power switch controls idle standby too, with no extra setting.
online.setAutomaticPower(false)
precondition(online.onlineActive && !online.requireAC && online.process?.isRunning == true)
source = Power(ac:false,percent:21)
online.monitor.idleSince = Date().addingTimeInterval(-120)
online.tick()
precondition(!online.stopping && online.monitor.idleSince == nil)
source = Power(ac:false,percent:20)
online.tick()
settle()
precondition(calls == 3 && online.onlinePaused)
source = battery
online.tick()
precondition(online.process == nil)
source = adapter
online.tick()
precondition(online.onlineActive)
for only in [true,false] {
    let old = online.process
    online.setAutomaticPower(only)
    old?.waitUntilExit()
    online.tick()
    precondition(online.process !== old && online.process?.isRunning == true && online.requireAC == only)
    precondition(!online.changingPower && online.onlineActive)
}
let continuous = online.process
source = battery
online.tick()
precondition(online.process === continuous && online.onlineActive && !online.stopping)
online.stop()
settle()
precondition(online.onlinePaused && !online.unlimitedAC)
online.setStayOnline(false)
// An active task retains the same process, even across a canceled countdown.
try emit("UserPromptSubmit")
online.tick()
let onBattery = online.process
precondition(onBattery != nil && !online.onlineActive)
try emit("Stop")
online.tick()
precondition(online.monitor.idleSince != nil)
source = adapter
online.monitor.idleSince = Date().addingTimeInterval(-61)
online.setStayOnline(true)
precondition(online.onlineActive && online.monitor.idleSince == nil && !online.stopping)
try emit("UserPromptSubmit")
online.tick()
online.setStayOnline(false)
precondition(!Keeper().stayOnline)
precondition(!online.onlineActive && online.process === onBattery && !online.stopping)
online.setStayOnline(true)
source = battery
online.tick()
precondition(online.onlineActive && online.process === onBattery && !online.stopping)
online.setStayOnline(false)
precondition(!online.onlineActive && online.process === onBattery && !online.stopping)
try emit("Stop")
online.tick()
precondition(online.monitor.idleSince != nil)
online.monitor.idleSince = Date().addingTimeInterval(-61)
online.tick()
settle()
precondition(calls == 4)

source = adapter
online.setStayOnline(true)
online.stop()
settle()
precondition(online.onlinePaused && calls == 4)
online.setStayOnline(false)
online.setStayOnline(true)
online.sleepNow()
settle()
precondition(online.onlinePaused && calls == 5)
source = battery
online.tick()
source = adapter
online.tick()
precondition(online.onlineActive)
thermal = .serious
online.tick()
settle()
thermal = .nominal
online.tick()
precondition(online.process == nil && online.onlinePaused)
online.setStayOnline(false)
online.setStayOnline(true)
try emit("UserPromptSubmit")
online.tick()
source = Power(ac:false,percent:20)
online.tick()
settle()
precondition(calls == 5 && !online.onlineActive)
source = adapter
online.unlimitedAC = true
online.tick()
precondition(online.onlineActive)
source = battery
online.tick()
settle()
try emit("Stop")
online.tick()
online.unlimitedAC = false
source = adapter
online.tick()
source = nil
online.tick()
settle()
precondition(online.onlinePaused)
source = adapter
online.setStayOnline(false)
online.setStayOnline(true)
online.updates.keeper = online
var installs = 0
precondition(online.updates.postponeIfProtected { installs += 1 })
online.tick()
precondition(!online.stopping && installs == 0) // lid closed
try emit("UserPromptSubmit")
online.lidSensor = { false }
online.tick()
precondition(!online.stopping && installs == 0) // still working
try emit("Stop")
online.tick()
settle()
precondition(installs == 1 && !online.updates.awaitingRestart)
online.setStayOnline(false)
online.setStayOnline(true)
online.requestDisplaySleep = { displayCalls += 1; return true }
online.displaySleepNow()
precondition(displayCalls == 3 && online.onlineActive && !online.stopping)
UserDefaults.standard.set(false,forKey:"automatic")
online.tick()
settle()
precondition(!online.stayOnline && calls == 5)
online.setStayOnline(false)
UserDefaults.standard.removeObject(forKey:"automatic")
print("Stay online: AC and battery standby, power switch, 21/20% cutoff, task handoff, countdown, stop, sleep, thermal, battery and manual override passed")

// Use an independent child that only watches the lease directory. No sudo,
// AppleScript or system sleep settings are used in these transitions.
func fakeLid(_ token:String,_ owner:pid_t,_ seconds:Int,_ ac:Bool,_ oneShot:Bool) throws -> Process {
    precondition(!oneShot)
    return try run("/bin/bash",["-c",
        #"while [ -d "$1" ] && kill -0 "$2" 2>/dev/null && [ "$SECONDS" -lt 60 ]; do /bin/sleep 0.05; done"#,
        "mock","/private/tmp/LidBrew-"+token,String(owner)])
}
func finishWorkers(_ k:Keeper) {
    k.process?.waitUntilExit()
    k.lidProcess?.waitUntilExit()
    k.tick()
    precondition(k.process == nil && k.lidProcess == nil)
}
// The mock helper restores sleep when its lease is removed. releaseWake()
// can re-enter tick() after both workers exit, before the calling test resumes.
func mockLidActive(_ keeper:Keeper) -> Bool {
    guard let path = keeper.marker else { return false }
    return FileManager.default.fileExists(atPath:path)
}
let live = Keeper()
live.lidInstalled = false
live.monitor.roots = [dir]
live.unlimitedAC = false
live.lidSensor = { false }
live.readPower = { battery }
live.readThermalState = { .nominal }
live.readSleepDisabled = { false }
live.launchLid = fakeLid
live.powerError = { _ in powerErrors += 1 }
live.requestSleep = { calls += 1; return true }
UserDefaults.standard.removeObject(forKey:"autoLid")
live.registerDefaults()
precondition(!live.autoLid)
live.lidInstalled = true
live.registerDefaults()
precondition(live.autoLid)
live.setAutomaticLid(false)
live.registerDefaults()
precondition(!live.autoLid)
live.lidInstalled = false
try emit("UserPromptSubmit")
live.tick()
let original = live.process
let progress = live.monitor.lastProgress
precondition(original?.isRunning == true && live.tasks?.count == 1 && live.lidProcess == nil)
live.finishLidAuthorization(enabling:true,success:false,installed:false)
precondition(!live.autoLid && live.lidProcess == nil && live.process === original)
live.finishLidAuthorization(enabling:true,success:true,installed:true)
precondition(live.autoLid && live.changingLid && !live.lidConfirmed && live.process === original)
display.refresh(live)
precondition(state(true) == .wait)
live.readSleepDisabled = { mockLidActive(live) }
live.tick()
display.refresh(live)
precondition(live.lidConfirmed && state(true) == .ready && !live.changingLid)
for value:Bool? in [true,nil] {
    live.lidSensor = { value }
    let errors = powerErrors
    live.setSessionLid(false)
    precondition(live.lidConfirmed && live.autoLid && powerErrors == errors + 1)
}
live.lidSensor = { false }
live.readSleepDisabled = { false }
live.setSessionLid(false)
precondition(!live.lidConfirmed && !live.autoLid)
live.lidProcess?.waitUntilExit()
live.tick()
precondition(live.process === original && live.marker == nil && live.tasks?.count == 1)
precondition(live.monitor.lastProgress == progress)
live.launchLid = { _,_,_,_,_ in throw CocoaError(.userCancelled) }
live.setAutomaticLid(true)
precondition(live.process === original && live.lidFailed && !live.autoLid && live.marker == nil)
live.launchLid = { _,_,_,_,_ in try run("/usr/bin/false",[]) }
live.setSessionLid(true)
live.lidProcess?.waitUntilExit()
live.tick()
precondition(live.process === original && live.lidFailed && !live.lidConfirmed && live.marker == nil)
live.launchLid = fakeLid
try emit("Stop")
live.tick()
let grace = live.monitor.idleSince
live.setSessionLid(true)
live.readSleepDisabled = { mockLidActive(live) }
live.tick()
precondition(live.process === original && live.autoLid && live.lidConfirmed && grace != nil && live.monitor.idleSince == grace)
live.lidSensor = { true }
live.monitor.idleSince = Date().addingTimeInterval(-62)
live.tick()
live.readSleepDisabled = { false }
finishWorkers(live)
precondition(calls == 6)
live.finishLidAuthorization(enabling:false,success:true,installed:false)
precondition(!live.autoLid && !UserDefaults.standard.bool(forKey:"autoLid"))
live.lidSensor = { false }
live.finishLidAuthorization(enabling:true,success:true,installed:true)
live.setStayOnline(true)
precondition(live.onlineActive && live.lidProcess?.isRunning == true && !live.lidConfirmed)
live.readSleepDisabled = { mockLidActive(live) }
live.tick()
precondition(live.lidConfirmed)
live.readSleepDisabled = { false }
live.setSessionLid(false)
live.lidProcess?.waitUntilExit()
live.tick()
precondition(!live.autoLid && live.onlineActive && live.lidProcess == nil)
live.stop()
finishWorkers(live)
live.setStayOnline(false)
print("One-time grants, opt-out, revocation, live task continuity, failure, countdown and lid checks passed")

let declined = Keeper()
declined.lidInstalled = false
declined.tracking = false
declined.readSleepDisabled = { false }
declined.readPower = { adapter }
declined.launchLid = { _,_,_,_,oneShot in
    precondition(oneShot)
    return try run("/usr/bin/false",[])
}
declined.start(hours:0,lid:true)
declined.lidProcess?.waitUntilExit()
declined.tick()
precondition(declined.stopping || declined.process == nil)
finishWorkers(declined)
print("Canceled initial manual approval leaves no open-lid worker running")

// Simulate the helper and changes in pmset while retaining the original deadline.
let simulated = Keeper()
simulated.monitor.roots = [dir]
simulated.unlimitedAC = false
simulated.lidSensor = { false }
simulated.readPower = { adapter }
simulated.readSleepDisabled = { false }
simulated.tracking = false
simulated.lidInstalled = true
simulated.launchLid = fakeLid
simulated.start(hours:1,lid:false)
let worker = simulated.process
let end = simulated.deadline
simulated.setSessionLid(true)
func sample(_ disabled:Bool?) -> LidState {
    simulated.readSleepDisabled = { disabled }
    simulated.tick()
    display.refresh(simulated)
    return state()
}
precondition(sample(false) == .wait) // waiting for approval
precondition(sample(true) == .ready) // intentionally untracked manual session
precondition(sample(nil) == .wait && simulated.deadline != nil)
precondition(sample(false) == .wait)
precondition(sample(true) == .ready)
display.count = 1
precondition(state() == .ready && state(true) == .ready)
display.uncertainTasks = true
precondition(state() == .wait)
display.uncertainTasks = false
display.fallback = true
precondition(state() == .wait)
display.fallback = false
display.end = display.now
precondition(state() == .wait)
simulated.readSleepDisabled = { false }
simulated.setSessionLid(false)
simulated.lidProcess?.waitUntilExit()
precondition(sample(false) == .wait && simulated.process === worker && end == simulated.deadline)
simulated.setSessionLid(true)
precondition(sample(true) == .ready && end == simulated.deadline)
simulated.deadline = Date().addingTimeInterval(-1)
simulated.readSleepDisabled = { false }
simulated.tick()
finishWorkers(simulated)
for cutoff in ["battery", "thermal", "stalled", "stop", "sleep", "interrupted"] {
    live.lidSensor = { false }
    live.readSleepDisabled = { false }
    live.readPower = { battery }
    live.readThermalState = { .nominal }
    live.lidInstalled = true
    live.setAutomaticLid(false)
    live.setStayOnline(true)
    precondition(live.onlineActive && live.lidProcess == nil)
    live.setSessionLid(true)
    live.readSleepDisabled = { mockLidActive(live) }
    live.tick()
    precondition(live.lidConfirmed && live.onlineActive)
    let sleeps = calls
    switch cutoff {
    case "battery": live.readPower = { Power(ac:false,percent:20) }
    case "thermal": live.readThermalState = { .serious }
    case "stalled":
        try emit("UserPromptSubmit")
        live.tick()
        live.monitor.lastProgress = Date().addingTimeInterval(-1801)
    case "stop": live.stop()
    case "sleep": live.sleepNow()
    default:
        live.lidProcess?.terminate()
        live.lidProcess?.waitUntilExit()
    }
    live.readSleepDisabled = { false }
    live.tick()
    precondition(live.stopping || live.process == nil)
    finishWorkers(live)
    precondition(calls == sleeps + (cutoff == "sleep" ? 1 : 0) && live.onlinePaused)
    if cutoff == "stalled" { try emit("Stop") }
    live.setStayOnline(false)
}
print("Live manual time limit, standby, battery, heat, stalled tasks, stop, sleep and helper exit passed")
print("Ready, wait, idle, countdown and lost lid protection checks passed")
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
# Keep the unprivileged open-lid helper on simulated AC, regardless of host power.
# test.sh covers physical-source checks separately with its own pmset mock.
sed 's|/usr/bin/pmset|/bin/echo AC Power|g; s|/bin/sleep 3|/bin/sleep 0.2|g' build/Guard.swift > build/integration/Guard.swift
swiftc -target "$(uname -m)-apple-macosx14.0" -F build/deps -framework Sparkle -Xlinker -rpath -Xlinker "$PWD/build/deps" Lifecycle.swift Panel.swift Confirmation.swift Protection.swift Clients.swift Temperature.swift Integration.swift Authorization.swift Settings.swift build/integration/main.swift build/integration/Guard.swift -o build/integration/flow
build/integration/flow -threshold 95
