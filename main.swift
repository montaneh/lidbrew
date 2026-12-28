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
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    let status = NSMenuItem()
    var starts = [NSMenuItem]()
    var stopItem = NSMenuItem()
    var process: Process?
    var marker: String?
    var duration = 0
    var deadline: Date?
    var stopping = false
    var quitting = false
    var message = "待机 · 使用系统睡眠设置"

    func applicationDidFinishLaunching(_ notification: Notification) {
        menu.autoenablesItems = false
        status.isEnabled = false
        menu.addItem(status)
        for lid in [true, false] {
            menu.addItem(.separator())
            let label = menu.addItem(withTitle: lid ? "合盖运行 · 需管理员授权" : "开盖运行 · 允许屏幕熄灭", action: nil, keyEquivalent: "")
            label.isEnabled = false
            for hours in [1, 4, 8, 12] {
                let button = menu.addItem(withTitle: "保持唤醒 \(hours) 小时", action: #selector(start(_:)), keyEquivalent: "")
                button.target = self
                button.tag = hours * (lid ? 1 : -1)
                starts.append(button)
            }
        }
        menu.addItem(.separator())
        stopItem = menu.addItem(withTitle: "结束并恢复睡眠设置", action: #selector(stop), keyEquivalent: "s")
        stopItem.target = self
        menu.addItem(withTitle: "退出 LidKeeper", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        tick()
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
    }

    @objc func start(_ sender: NSMenuItem) {
        guard process == nil else { return }
        let seconds = abs(sender.tag) * 3600
        duration = seconds
        do {
            if sender.tag > 0 {
                guard disabled() == false else { message = "无法确认系统允许睡眠，未更改"; tick(); return }
                let alert = NSAlert()
                alert.messageText = "合盖运行 \(sender.tag) 小时？"
                alert.informativeText = "将暂时关闭全系统睡眠。请接电、保持通风，切勿放入包中。电池供电降至 20% 时结束。授权后等菜单显示「合盖模式」再合盖。请先手动锁屏。"
                alert.addButton(withTitle: "继续授权")
                alert.addButton(withTitle: "取消")
                NSApp.activate(ignoringOtherApps: true)
                guard alert.runModal() == .alertFirstButtonReturn else { return }
                let path = "/private/tmp/LidKeeper-" + UUID().uuidString
                try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false)
                marker = path
                let script = guardScript.replacingOccurrences(of: "'", with: "'\\''")
                let command = "/bin/bash -c '\(script)' guard \(path) \(getpid()) \(seconds)"
                let apple = "on run argv\n do shell script (item 1 of argv) with administrator privileges\nend run"
                process = try run("/usr/bin/osascript", ["-e", apple, command])
            } else {
                process = try run("/usr/bin/caffeinate", ["-i", "-t", String(seconds), "-w", String(getpid())])
                deadline = Date().addingTimeInterval(Double(seconds))
            }
        } catch { cleanup(); message = "启动失败 · " + error.localizedDescription }
        tick()
    }

    func cleanup() {
        if let path = marker { _ = rmdir(path) }
        marker = nil
        process = nil
        deadline = nil
        stopping = false
    }

    @objc func stop() {
        stopping = true
        if let path = marker { _ = rmdir(path) }
        else if process?.isRunning == true { process?.terminate() }
        tick()
    }

    func tick() {
        if let p = process, !p.isRunning {
            let warning = marker != nil && disabled() != false
            message = warning ? "请检查睡眠设置" : (p.terminationStatus == 0 || stopping ? "已结束 · 使用系统睡眠设置" : "未启动或已中断 · 请检查授权和电量")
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
            if stopping { message = "正在结束，请完成或取消授权…" }
            else if marker != nil && disabled() != true { message = "等待授权或系统确认 · 请勿合盖" }
            else {
                if deadline == nil { deadline = Date().addingTimeInterval(Double(duration)) }
                let mins = max(0, Int(ceil(deadline!.timeIntervalSinceNow / 60)))
                message = (marker == nil ? "开盖模式" : "合盖模式") + " · 剩余约 \(mins) 分钟"
            }
        }
        let active = process != nil
        starts.forEach { $0.isEnabled = !active }
        stopItem.isEnabled = active && !stopping
        status.title = message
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
