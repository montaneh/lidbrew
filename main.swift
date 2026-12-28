import Cocoa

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

final class Keeper: NSObject, NSApplicationDelegate {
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
    var tasks: Tasks?
    var reason: String?
    var unlimitedAC = true
    var timedAC: Bool { UserDefaults.standard.bool(forKey: "requireAC") }
    var requireAC: Bool { unlimited ? unlimitedAC : timedAC }
    var unlimited: Bool { duration == 0 }
    var openMarker: String?
    var protection: String? { risk(ProcessInfo.processInfo.thermalState, Power.current(), requireAC) }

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
        menu.autoenablesItems = false
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(withTitle: "打开控制窗口", action: #selector(presentPanel), keyEquivalent: "").target = self
        menu.addItem(.separator())
        stopItem = menu.addItem(withTitle: "结束并恢复睡眠设置", action: #selector(stop), keyEquivalent: "s")
        stopItem.target = self
        menu.addItem(withTitle: "退出 LidKeeper", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        tick()
        presentPanel()
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
    }

    func start(hours: Int, lid: Bool) {
        guard process == nil else { return }
        duration = hours * 3600
        if let problem = protection { message = "未启动 · " + problem; tick(); return }
        let watch = tracking ? Tasks() : nil
        if let watch {
            watch.scan(root: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex/sessions"))
            if watch.count == 0 { message = "未发现 Codex 任务。请先启动任务，或关闭跟踪。"; tick(); return }
        }
        let seconds = hours * 3600
        do {
            if lid {
                guard disabled() == false else { message = "无法确认系统允许睡眠，未更改"; tick(); return }
                let alert = NSAlert()
                alert.messageText = unlimited ? "合盖运行，不设时限？" : "合盖运行 \(hours) 小时？"
                alert.informativeText = "将暂时关闭全系统睡眠。请接电、保持通风，切勿放入包中。电池供电降至 20% 时结束。授权后等窗口显示「可以合盖了」再合盖。请先手动锁屏。"
                if unlimited {
                    alert.informativeText = (requireAC ? "仅接电时保持唤醒，拔电即停。" : "拔电后继续运行，电池供电降至 20% 时停止。") + "系统过热时停止。装包前请先结束并确认睡眠已恢复。请锁屏并保持通风。" + (tracking ? "跟踪异常或 30 分钟无进展也会停止。" : "未跟踪任务，需手动结束。")
                }
                alert.addButton(withTitle: "继续授权")
                alert.addButton(withTitle: "取消")
                NSApp.activate(ignoringOtherApps: true)
                guard alert.runModal() == .alertFirstButtonReturn else { return }
                if let problem = protection { message = "未启动 · " + problem; tick(); return }
                let path = "/private/tmp/LidKeeper-" + UUID().uuidString
                try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false)
                marker = path
                let script = guardScript.replacingOccurrences(of: "'", with: "'\\''")
                let command = "/bin/bash -c '\(script)' guard \(path) \(getpid()) \(seconds) \(requireAC ? 1 : 0)"
                let apple = "on run argv\n do shell script (item 1 of argv) with administrator privileges\nend run"
                process = try run("/usr/bin/osascript", ["-e", apple, command])
            } else if unlimited {
                let path = "/private/tmp/LidKeeper-" + UUID().uuidString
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
        stopping = true
        if let path = marker ?? openMarker { _ = rmdir(path) }
        else if process?.isRunning == true { process?.terminate() }
        tick()
    }

    func tick() {
        if let p = process, !p.isRunning {
            let warning = marker != nil && disabled() != false
            message = warning ? "请检查睡眠设置" : (p.terminationStatus == 0 || stopping ? "已结束 · 使用系统睡眠设置" : "未启动或已中断 · 请检查授权和电量")
            if !warning, let reason { message = "已结束 · " + reason }
            cleanup()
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
                reason = protection
                if reason == nil, let watch = tasks {
                    do {
                        let now = Date()
                        if try watch.finished(at: now) { reason = "Codex 任务已结束" }
                        else if unlimited && watch.stalled(at: now) { reason = "Codex 已有 30 分钟无进展" }
                    } catch {
                        tasks = nil
                        if unlimited { reason = "无法继续跟踪 Codex" }
                        else { fallback = true }
                    }
                }
                if reason == nil, unlimited, let path = marker ?? openMarker, utimes(path,nil) != 0 {
                    reason = "无法更新安全监测状态"
                }
                if reason != nil { stop(); return }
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
        item.button?.image = NSImage(systemSymbolName: active ? "cup.and.saucer.fill" : "cup.and.saucer", accessibilityDescription: "LidKeeper")
        item.button?.toolTip = "LidKeeper · " + message
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard process != nil else { return .terminateNow }
        stop()
        guard process != nil else { return .terminateNow }
        quitting = true
        return .terminateLater
    }
}

let app = NSApplication.shared
let keeper = Keeper()
app.delegate = keeper
app.setActivationPolicy(.accessory)
app.run()
