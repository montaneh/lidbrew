import Cocoa
import UserNotifications

func run(_ path: String, _ args: [String]) throws -> Process {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    try p.run()
    return p
}

func disabled() -> Bool? {
    let p = Process(), pipe = Pipe()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
    p.arguments = ["-g"]
    p.standardOutput = pipe
    do { try p.run() } catch { return nil }
    let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    p.waitUntilExit()
    for line in output.split(separator: "\n") {
        let pair = line.split(whereSeparator: { $0.isWhitespace })
        if pair.count == 2 && pair[0] == "SleepDisabled" { return pair[1] == "1" }
    }
    return nil
}

final class Keeper: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center:UNUserNotificationCenter, willPresent notification:UNNotification,
                                withCompletionHandler done:@escaping (UNNotificationPresentationOptions)->Void) {
        done([.banner,.list])
    }
    var lidSensor = CompletionPolicy.lidClosed
    var requestSleep: () throws -> Bool = {
        let sleep = try run("/usr/bin/pmset",["sleepnow"])
        sleep.waitUntilExit()
        return sleep.terminationStatus == 0
    }
    var panel: Panel?
    @objc func presentPanel() {
        if panel == nil { panel = Panel(self) }
        panel?.refresh()
        NSApp.activate(ignoringOtherApps: true)
        panel?.makeKeyAndOrderFront(nil)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if panel != nil { presentPanel() }
        return true
    }
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    let status = NSMenuItem()
    var tracking = true
    let monitor = Tasks()
    let sensors = Sensors()
    var temperature: Double?
    var settings: NSWindow?
    var completionPending = false
    var automaticBusy = false
    var seen = Set<String>()
    var auto: Bool { UserDefaults.standard.bool(forKey:"automatic") }
    var threshold: Int { UserDefaults.standard.integer(forKey:"threshold") }
    var tasks: Tasks?
    var reason: String?
    var unlimitedAC = true
    var timedAC: Bool { UserDefaults.standard.bool(forKey: "requireAC") }
    var requireAC: Bool { unlimited ? unlimitedAC : timedAC }
    var unlimited: Bool { duration == 0 }
    var openMarker: String?
    var protection: String? {
        if threshold > 0, let t = temperature, t >= Double(threshold) { return "温度达到设定上限" }
        return risk(ProcessInfo.processInfo.thermalState, Power.current(), requireAC) }

    var stopItem = NSMenuItem()
    var process: Process?
    var marker: String?
    var duration = 0
    var deadline: Date?
    var fallback = false
    var stopping = false
    var quitting = false
    var message = "待机 · 使用系统睡眠设置"

    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = NotificationCenter.default.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification,
                                              object: nil, queue: .main) { [weak self] _ in self?.tick() }
        UNUserNotificationCenter.current().delegate = self
        UserDefaults.standard.register(defaults:["threshold":85])
        monitor.roots = [Claude.home.appendingPathComponent(".codex/sessions"),Claude.events]
        monitor.onRecord = { Journal.shared.add($0) }
        menu.autoenablesItems = false
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(withTitle: "打开控制窗口", action: #selector(presentPanel), keyEquivalent: "").target = self
        menu.addItem(withTitle:"设置与任务历史…",action:#selector(showSettings),keyEquivalent:",").target = self
        menu.addItem(.separator())
        stopItem = menu.addItem(withTitle: "结束并恢复睡眠设置", action: #selector(stop), keyEquivalent: "s")
        stopItem.target = self
        menu.addItem(withTitle: "退出 LidBrew", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        tick()
        presentPanel()
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
    }

    func start(hours: Int, lid: Bool, automatic:Bool = false) {
        guard process == nil else { return }
        duration = hours * 3600
        if let problem = protection { message = "未启动 · " + problem; tick(); return }
        let watch = (tracking || automatic) ? monitor : nil
        if let watch {
            do { _ = try watch.finished(at:Date()) }
            catch { message = "读取任务失败，未启动"; tick(); return }
            watch.idleSince = nil
            watch.lastProgress = Date()
            seen = watch.identities
            if watch.count == 0 { message = "未发现 AI 任务。请先启动任务，或关闭跟踪。"; tick(); return }
        }
        let seconds = hours * 3600
        do {
            if lid {
                guard disabled() == false else { message = "无法确认系统允许睡眠，未更改"; tick(); return }
                if automatic && !Authorization.installed { message = "请先开启一次授权"; return }
                guard automatic || confirmLid(hours:hours, requireAC:requireAC, taskCount:watch?.count ?? 0) else { return }
                if let problem = protection { message = "未启动 · " + problem; tick(); return }
                let token = UUID().uuidString
                let path = "/private/tmp/LidBrew-" + token
                try FileManager.default.createDirectory(atPath:path,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
                marker = path
                if Authorization.installed {
                    process = try Authorization.launch(token,seconds:seconds,ac:requireAC)
                } else {
                    process = try Authorization.admin("/bin/bash -c " + Authorization.quote(guardScript) + " guard \(path) \(getpid()) \(seconds) \(requireAC ? 1 : 0)")
                }
            } else if unlimited {
                let path = "/private/tmp/LidBrew-" + UUID().uuidString
                try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false)
                openMarker = path
                process = try run("/bin/bash", ["-c",guardScript,"guard",path,String(getpid()),"0",requireAC ? "1" : "0","open"])
                deadline = .distantFuture
            } else {
                process = try run("/usr/bin/caffeinate", ["-i", "-t", String(seconds), "-w", String(getpid())])
                deadline = Date().addingTimeInterval(Double(seconds))
            }
            tasks = watch
        } catch { cleanup(); message = "启动失败 · " + error.localizedDescription }
        tick()
    }

    func cleanup() {
        if let path = marker ?? openMarker { _ = rmdir(path) }
        tasks = nil
        fallback = false
        reason = nil
        marker = nil
        openMarker = nil
        process = nil
        deadline = nil
        stopping = false
    }

    @objc func stop() {
        completionPending = false
        releaseWake()
    }

    func releaseWake() {
        stopping = true
        if let path = marker ?? openMarker { _ = rmdir(path) }
        else if process?.isRunning == true { process?.terminate() }
        tick()
    }

    func tick() {
        temperature = sensors.readings().filter { key,_ in
            let name = key.lowercased()
            return name.contains("tdie") || name.contains("cpu") || name.contains("gpu") || name.contains("soc")
        }.values.max()
        if process == nil && auto && !automaticBusy && !quitting && panel?.model.scanning != true && NSApp.modalWindow == nil {
            do {
                _ = try monitor.finished(at:Date())
                let current = monitor.identities
                let fresh = !current.subtracting(seen).isEmpty
                if fresh && unlimitedAC && Power.current()?.ac != true {
                    message = "检测到 AI 任务 · 自动守护需要接电"
                } else if fresh {
                    seen = current
                    automaticBusy = true
                    defer { automaticBusy = false }
                    let lid = UserDefaults.standard.bool(forKey:"autoLid")
                    start(hours:0,lid:lid,automatic:true)
                    return
                } else {
                    seen = current
                    if current.isEmpty && message.contains("自动守护需要接电") { message = "待机 · 自动守护" }
                }
            } catch { message = "无法读取 AI 任务，已暂停自动启动" }
        }
        if let p = process, !p.isRunning {
            let warning = marker != nil && disabled() != false
            message = warning ? "请检查睡眠设置" : (p.terminationStatus == 0 || stopping ? "已结束 · 使用系统睡眠设置" : "未启动或已中断 · 请检查授权和电量")
            if !warning, let reason { message = "已结束 · " + reason }
            let completed = completionPending && !quitting && p.terminationStatus == 0 && !warning && deadline != nil
            completionPending = false
            cleanup()
            if completed {
                do {
                    let restored = disabled() == false
                    let stillDone = try monitor.finished(at:Date())
                    if CompletionPolicy.sleep(completed:stillDone,restored:restored,active:monitor.count,closed:lidSensor()) {
                        message = try requestSleep() ? "已结束 · 已请求合盖睡眠" : "已恢复设置，睡眠请求失败"
                    } else if monitor.count > 0 {
                        seen = []
                        message = "检测到新任务，已取消睡眠"
                    } else { message = "任务已结束 · 已恢复睡眠设置" }
                } catch { message = "睡眠检查失败，未主动睡眠" }
            }
            if warning {
                let alert = NSAlert()
                alert.messageText = "无法确认睡眠已恢复"
                alert.informativeText = "请检查 pmset -g。若 SleepDisabled 为 1 且由本工具开启，请在终端执行 sudo pmset -a disablesleep 0"
                alert.runModal()
            }
            if quitting { NSApp.reply(toApplicationShouldTerminate: true); return }
        }
        if process != nil {
            if !stopping {
                completionPending = false
                reason = protection
                if reason == nil, let watch = tasks {
                    do {
                        let now = Date()
                        if try watch.finished(at: now) {
                            completionPending = true
                            reason = "AI 任务已结束"
                        }
                        else if unlimited && watch.stalled(at: now) { reason = "AI 任务已有 30 分钟无进展" }
                    } catch {
                        tasks = nil
                        if unlimited { reason = "无法继续跟踪 AI 任务" }
                        else { fallback = true }
                    }
                }
                if reason == nil, unlimited, let path = marker ?? openMarker, utimes(path,nil) != 0 {
                    reason = "无法更新安全监测状态"
                }
                if let tasks { seen = tasks.identities }
                if reason != nil {
                    releaseWake()
                    return
                }
            }
            if stopping { message = "正在结束，请完成或取消授权…" }
            else if marker != nil && disabled() != true { message = "等待授权或系统确认 · 请勿合盖" }
            else if unlimited {
                deadline = .distantFuture
                message = (marker == nil ? "开盖模式" : "合盖模式") + (requireAC ? " · 不限时 · 拔电即停" : " · 不限时 · 允许电池供电")
            }
            else {
                if deadline == nil { deadline = Date().addingTimeInterval(Double(duration)) }
                let mins = max(0, Int(ceil(deadline!.timeIntervalSinceNow / 60)))
                message = (marker == nil ? "开盖模式" : "合盖模式") + " · 剩余约 \(mins) 分钟"
            }
        }
        if !stopping, let watch = tasks {
            message += watch.count > 0 ? " · 跟踪 \(watch.count) 个任务" : " · 任务结束，等待 1 分钟"
        }
        if fallback { message += " · 跟踪中断，按时限结束" }
        let active = process != nil
        stopItem.isEnabled = active && !stopping
        stopItem.isHidden = !active
        status.title = message
        panel?.refresh()
        item.button?.title = temperature.map { " " + String(Int($0.rounded())) + "°" } ?? ""
        if item.button?.image == nil, let icon = Brew.logo.copy() as? NSImage {
            icon.size = NSSize(width:20,height:20)
            item.button?.image = icon
        }
        if active { item.button?.title += " •" }
        item.button?.toolTip = "LidBrew · " + message
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard process != nil else { return .terminateNow }
        stop()
        guard process != nil else { return .terminateNow }
        quitting = true
        return .terminateLater
    }
}

if CommandLine.arguments.dropFirst().first == "--lidbrew-event" {
    try? Claude.receive(FileHandle.standardInput.readDataToEndOfFile(),at:Claude.events)
    exit(0)
}
let app = NSApplication.shared
let keeper = Keeper()
app.delegate = keeper
app.setActivationPolicy(.accessory)
app.run()
