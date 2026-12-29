import Cocoa
import Combine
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
    guard p.terminationStatus == 0 else { return nil }
    for line in output.split(separator: "\n") {
        let pair = line.split(whereSeparator: { $0.isWhitespace })
        if pair.count == 2 && pair[0] == "SleepDisabled" {
            guard pair[1] == "0" || pair[1] == "1" else { return nil }
            return pair[1] == "1"
        }
    }
    return nil
}

enum CloseAction: String, CaseIterable {
    case ask, background, quit
    static let key = "lastWindowCloseAction"
    var title: String {
        switch self {
        case .ask: return L("每次询问","Ask Every Time")
        case .background: return L("在后台继续守护","Keep Running in Background")
        case .quit: return L("停止守护并退出","Stop Protection and Quit")
        }
    }
}

final class Keeper: NSObject, ObservableObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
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
    var requestDisplaySleep: () throws -> Bool = {
        let command = try run("/usr/bin/pmset", ["displaysleepnow"])
        command.waitUntilExit()
        return command.terminationStatus == 0
    }
    var readSleepDisabled = disabled
    var readPower = Power.current
    var readThermalState = { ProcessInfo.processInfo.thermalState }
    private(set) var lidConfirmed = false
    private(set) var sleepNeedsCheck = true
    private var manualSleepUntil: Date?
    private var sleepItem = NSMenuItem()
    var powerError: (String) -> Void = { title in
        let alert = NSAlert()
        alert.messageText = title
        alert.runModal()
    }

    @objc func displaySleepNow() {
        guard (try? requestDisplaySleep()) == true else {
            powerError(L("无法关闭显示器，守护设置未变。","Could not turn off the display. Protection is unchanged."))
            return
        }
    }

    @objc func sleepNow() {
        guard !stopping, !quitting, panel?.model.scanning != true,
              process == nil || deadline != nil else { return }
        pauseOnline()
        completionPending = false
        if process != nil {
            manualSleepUntil = Date().addingTimeInterval(15)
            releaseWake()
        } else {
            submitManualSleep()
        }
    }

    private func submitManualSleep() {
        guard readSleepDisabled() == false else {
            powerError(L("无法确认系统已允许睡眠，未请求睡眠。","Could not verify sleep settings. Sleep was not requested."))
            return
        }
        seen = monitor.identities
        guard (try? requestSleep()) == true else {
            powerError(L("Mac 未接受睡眠请求，请检查系统睡眠设置。","Sleep request failed. Check system sleep settings."))
            return
        }
        message = L("已请求睡眠","Sleep requested")
    }

    var welcome:NSWindow?
    @Published var setupLid = false
    @Published var configuringLid = false
    @Published var lidInstalled = Authorization.installed
    var removing = false
    let updates = Updates()
    var panel: Panel?
    func showDock() {
        if NSApp.activationPolicy() != .regular { NSApp.setActivationPolicy(.regular) }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard !quitting, !removing else { return true }
        let other: NSWindow? = sender === panel ? settings : panel
        if other?.isVisible == true || other?.isMiniaturized == true { return true }
        guard sender.attachedSheet == nil else { return false }
        let defaults = UserDefaults.standard
        switch CloseAction(rawValue: defaults.string(forKey: CloseAction.key) ?? "") ?? .ask {
        case .background: return true
        case .quit:
            DispatchQueue.main.async { NSApp.terminate(nil) }
            return false
        case .ask: break
        }

        let alert = NSAlert()
        alert.messageText = L("关闭窗口后，继续守护吗？", "Keep protection on?")
        alert.informativeText = L(
            "后台运行时会隐藏 Dock 图标。从菜单栏的咖啡杯重新打开窗口，图标就会恢复。",
            "Running in the background hides the Dock icon. Reopen LidBrew from the menu bar coffee cup to bring it back.")
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = L("记住我的选择","Remember my choice")
        alert.addButton(withTitle:CloseAction.background.title).keyEquivalent = "\r"
        alert.addButton(withTitle:CloseAction.quit.title).hasDestructiveAction = true
        alert.addButton(withTitle:L("取消","Cancel")).keyEquivalent = "\u{1b}"
        alert.beginSheetModal(for:sender) { [weak self] response in
            let action: CloseAction
            switch response {
            case .alertFirstButtonReturn: action = .background
            case .alertSecondButtonReturn: action = .quit
            default: return
            }
            if alert.suppressionButton?.state == .on {
                defaults.set(action.rawValue, forKey: CloseAction.key)
            }
            if action == .background { self?.menuBarOnly() }
            else { NSApp.terminate(nil) }
        }
        return false
    }
    func windowWillClose(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.quitting, self.welcome == nil,
                  self.panel?.isVisible != true, self.settings?.isVisible != true,
                  self.panel?.isMiniaturized != true, self.settings?.isMiniaturized != true else { return }
            NSApp.setActivationPolicy(.accessory)
        }
    }
    @objc func menuBarOnly() {
        guard welcome == nil, NSApp.modalWindow == nil else { return }
        settings?.close()
        panel?.close()
    }
    func buildAppMenu() {
        let bar = NSMenu()
        let actions = NSMenu(title:"LidBrew")
        let root = NSMenuItem()
        bar.addItem(root)
        root.submenu = actions
        actions.addItem(withTitle:L("设置与任务历史…","Settings & History…"),action:#selector(showSettings),keyEquivalent:",").target = self
        actions.addItem(withTitle:L("关闭窗口","Close Window"),action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
        actions.addItem(withTitle:L("仅在菜单栏运行","Keep in Menu Bar Only"),action:#selector(menuBarOnly),keyEquivalent:"").target = self
        actions.addItem(.separator())
        actions.addItem(withTitle:L("退出 LidBrew","Quit LidBrew"),action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        NSApp.mainMenu = bar
    }
    @objc func presentPanel() {
        showDock()
        if let welcome { welcome.makeKeyAndOrderFront(nil); return }
        if panel == nil { panel = Panel(self) }
        panel?.refresh()
        NSApp.activate(ignoringOtherApps: true)
        panel?.makeKeyAndOrderFront(nil)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        presentPanel()
        return true
    }
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    let status = NSMenuItem()
    let taskSources = NSMenuItem()
    var tracking = true
    let monitor = Tasks()
    let sensors = Sensors()
    var temperature: Double?
    var settings: NSWindow?
    var completionPending = false
    var automaticBusy = false
    var seen = Set<String>()
    var auto: Bool { UserDefaults.standard.object(forKey:"automatic") as? Bool ?? true }
    var autoLid: Bool { lidInstalled && UserDefaults.standard.bool(forKey:"autoLid") }
    var stayOnline: Bool { auto && (UserDefaults.standard.object(forKey:"stayOnline") as? Bool ?? true) }
    private(set) var onlineActive = false
    private(set) var onlinePaused = false
    private var lastAC: Bool?
    private(set) var changingPower = false
    // Do not undo Stop, Sleep Now or a safety cutoff on the next poll.
    private func pauseOnline() {
        if stayOnline && (!unlimitedAC || readPower()?.ac != false) { onlinePaused = true }
    }
    func setStayOnline(_ value: Bool) {
        UserDefaults.standard.set(value, forKey:"stayOnline")
        onlinePaused = false
        tick()
    }
    func setAutomaticPower(_ adapterOnly: Bool) {
        guard auto, !stopping, !quitting, !removing, !changingLid, !configuringLid, unlimitedAC != adapterOnly,
              process == nil || automaticSession else { return }
        if !adapterOnly, let problem = protection(requiresAC:false) {
            powerError(problem)
            return
        }
        // The watchdog's adapter-only flag is fixed at launch. Re-arm it on AC
        // before unplugging rather than weakening its independent battery cutoff.
        let rearm = automaticSession && process != nil && readPower()?.ac == true
        if rearm && marker != nil && lidSensor() != false {
            powerError(L("请先开盖，再更改供电设置。","Open the lid before changing power settings."))
            return
        }
        unlimitedAC = adapterOnly
        onlinePaused = false
        if rearm {
            changingPower = true
            _ = try? run("/usr/bin/caffeinate", ["-i","-t","12","-w",String(getpid())])
            releaseWake()
        } else {
            tick()
        }
    }
    var automaticSession = false
    var detected:Int?
    var threshold: Int { UserDefaults.standard.integer(forKey:"threshold") }
    var tasks: Tasks?
    private(set) var taskBreakdown = ""
    var reason: String?
    var unlimitedAC = true
    var timedAC: Bool { UserDefaults.standard.bool(forKey: "requireAC") }
    var requireAC: Bool { unlimited ? unlimitedAC : timedAC }
    var unlimited: Bool { duration == 0 }
    var openMarker: String?
    func protection(requiresAC: Bool) -> String? {
        if threshold > 0, let t = temperature, t >= Double(threshold) { return L("温度达到设定上限", "Temperature limit reached") }
        return risk(readThermalState(), readPower(), requiresAC)
    }

    var stopItem = NSMenuItem()
    var process: Process?
    // The open-lid worker lives for the whole session. Switching the optional
    // lid helper never restarts task tracking, the idle grace period or the timer.
    var launchLid = Authorization.launch
    private(set) var lidProcess: Process?
    private(set) var releasingLid = false
    private var lidWasConfirmed = false
    private var awaitingManualStart = false
    private(set) var lidFailed = false
    var changingLid: Bool { releasingLid || (lidProcess != nil && !lidWasConfirmed) }
    var marker: String?
    var duration = 0
    var deadline: Date?
    var fallback = false
    var stopping = false
    var quitting = false
    var message = L("待机 · 使用系统睡眠设置", "Idle · Normal sleep settings")

    func refreshLanguage() {
        buildAppMenu()
        if process == nil { message = L("待机 · 使用系统睡眠设置","Idle · Normal sleep settings") }
        for entry in menu.items {
            switch entry.action {
            case #selector(presentPanel): entry.title = L("打开控制窗口","Open LidBrew")
            case #selector(showSettings): entry.title = L("设置与任务历史…","Settings & History…")
            case #selector(displaySleepNow): entry.title = L("立即熄屏","Turn Display Off Now")
            case #selector(sleepNow): entry.title = L("立即睡眠","Sleep Now")
            case #selector(checkUpdates): entry.title = L("检查更新…","Check for Updates…")
            case #selector(stop): entry.title = L("结束并恢复睡眠设置","Stop and restore sleep settings")
            case #selector(NSApplication.terminate(_:)): entry.title = L("退出 LidBrew","Quit LidBrew")
            default: break
            }
        }
        settings?.title = L("LidBrew · 设置与任务历史","LidBrew · Settings & History")
        tick()
    }

    func registerDefaults() {
        // A saved opt-out takes precedence, including after an upgrade.
        UserDefaults.standard.register(defaults:["threshold":85,"automatic":true,"stayOnline":true,"autoLid":lidInstalled])
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = NotificationCenter.default.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification,
                                              object: nil, queue: .main) { [weak self] _ in self?.tick() }
        UNUserNotificationCenter.current().delegate = self
        registerDefaults()
        monitor.roots = [Claude.home.appendingPathComponent(".codex/sessions"),Claude.events]
        monitor.desktop.onRecord = { Journal.shared.add($0) }
        monitor.onRecord = { Journal.shared.add($0) }
        menu.autoenablesItems = false
        status.isEnabled = false
        menu.addItem(status)
        taskSources.isHidden = true
        taskSources.isEnabled = false
        menu.addItem(taskSources)
        menu.addItem(withTitle: L("打开控制窗口", "Open LidBrew"), action: #selector(presentPanel), keyEquivalent: "").target = self
        menu.addItem(withTitle:L("设置与任务历史…", "Settings & History…"),action:#selector(showSettings),keyEquivalent:",").target = self
        menu.addItem(.separator())
        let displayItem = menu.addItem(withTitle:L("立即熄屏","Turn Display Off Now"),action:#selector(displaySleepNow),keyEquivalent:"")
        displayItem.target = self
        displayItem.image = NSImage(systemSymbolName:"display",accessibilityDescription:nil)
        sleepItem = menu.addItem(withTitle:L("立即睡眠","Sleep Now"),action:#selector(sleepNow),keyEquivalent:"")
        sleepItem.target = self
        sleepItem.image = NSImage(systemSymbolName:"moon.fill",accessibilityDescription:nil)
        menu.addItem(.separator())
        stopItem = menu.addItem(withTitle: L("结束并恢复睡眠设置", "Stop and restore sleep settings"), action: #selector(stop), keyEquivalent: "s")
        stopItem.target = self
        menu.addItem(withTitle:L("检查更新…","Check for Updates…"),action:#selector(checkUpdates),keyEquivalent:"").target = self
        menu.addItem(withTitle: L("退出 LidBrew", "Quit LidBrew"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        buildAppMenu()
        item.menu = menu
        introduce()
    }

    func finishLidAuthorization(enabling: Bool, success: Bool, installed: Bool) {
        lidInstalled = installed
        configuringLid = false
        setupLid = false
        if !installed || (enabling && !success) {
            UserDefaults.standard.set(false, forKey:"autoLid")
        } else if enabling && success {
            UserDefaults.standard.set(true, forKey:"autoLid")
            if process != nil && lidProcess == nil { changeLid(true) }
        }
        tick()
    }

    func setAutomaticLid(_ enabled: Bool) {
        guard !setupLid, !configuringLid, !quitting, !removing else { return }
        if enabled && !lidInstalled {
            setupLid = true
            showSettings()
            return
        }
        if process != nil && automaticSession && (enabled || lidProcess != nil) {
            changeLid(enabled)
        } else {
            if automaticSession && !enabled { lidFailed = false }
            UserDefaults.standard.set(enabled, forKey:"autoLid")
            tick()
        }
    }

    // The main switch always controls the active session, even if the user
    // has selected a different mode for the next one.
    func setSessionLid(_ enabled: Bool) {
        if automaticSession { setAutomaticLid(enabled) }
        else { changeLid(enabled) }
    }

    private func changeLid(_ enabled: Bool) {
        guard let active = process, active.isRunning, !stopping, !quitting, !removing,
              !changingLid, !configuringLid, !setupLid, enabled != (lidProcess != nil) else { return }
        guard lidSensor() == false else {
            powerError(L("请先开盖，再切换合盖守护。","Open the lid before changing closed-lid protection."))
            return
        }
        if enabled {
            if !lidInstalled {
                guard !automaticSession,
                      confirmLid(hours:duration / 3600, requireAC:requireAC, taskCount:tasks?.count ?? 0, switching:true)
                else { return }
            }
            // The timer continues during a manual confirmation dialog.
            guard process === active, active.isRunning, !stopping, !quitting,
                  lidSensor() == false, (deadline ?? .distantPast) > Date() else { return }
            if let problem = protection(requiresAC:requireAC) { tick(); powerError(problem); return }
            guard readSleepDisabled() == false else {
                powerError(L("无法确认系统允许睡眠，未开启合盖守护。","Could not verify sleep settings. Keep the lid open."))
                return
            }
            attachLid(to:active)
        } else {
            if let marker, rmdir(marker) != 0 && errno != ENOENT {
                powerError(L("关闭合盖守护失败，请点「结束唤醒」并检查睡眠设置。","Couldn’t turn off closed-lid protection. Choose Stop and check sleep settings."))
                return
            }
            releasingLid = true
            lidConfirmed = false
            if automaticSession { UserDefaults.standard.set(false,forKey:"autoLid") }
        }
        tick()
    }

    private func attachLid(to active:Process) {
        let token = UUID().uuidString
        let path = "/private/tmp/LidBrew-" + token
        lidFailed = false
        do {
            try FileManager.default.createDirectory(atPath:path,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
            marker = path
            lidProcess = try launchLid(token, active.processIdentifier, duration, requireAC, !lidInstalled)
        } catch {
            if marker != nil { _ = rmdir(path) }
            marker = nil
            lidFailed = true
        }
    }

    func start(hours: Int, lid: Bool, automatic:Bool = false, online:Bool = false) {
        guard process == nil, !removing, !configuringLid, !setupLid, welcome == nil else { return }
        duration = hours * 3600
        if let problem = protection(requiresAC:requireAC) { message = L("未启动 · ", "Not started · ") + problem; tick(); return }
        let watch = (tracking || automatic) ? monitor : nil
        if let watch {
            do { _ = try watch.finished(at:Date()) }
            catch { message = L("读取任务失败，未启动", "Couldn’t read tasks. Session not started."); tick(); return }
            watch.idleSince = nil
            watch.lastProgress = Date()
            seen = watch.identities
            if !online && watch.count == 0 { message = L("未检测到任务。想立即唤醒 Mac，请关闭「跟踪 AI 任务」。", "No tasks detected. Turn off Track AI tasks to start now."); tick(); return }
        }
        let seconds = hours * 3600
        do {
            if lid {
                guard readSleepDisabled() == false else {
                    sleepNeedsCheck = true
                    message = L("无法确认系统允许睡眠，未更改", "Couldn’t verify sleep settings. No changes made.")
                    tick()
                    return
                }
                if automatic && !lidInstalled { message = L("请先开启一次授权", "Set up one-time authorization first."); return }
                guard automatic || confirmLid(hours:hours, requireAC:requireAC, taskCount:watch?.count ?? 0) else { return }
                if let problem = protection(requiresAC:requireAC) { message = L("未启动 · ", "Not started · ") + problem; tick(); return }
            }
            if unlimited {
                let path = "/private/tmp/LidBrew-" + UUID().uuidString
                try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false)
                openMarker = path
                process = try run("/bin/bash", ["-c",guardScript,"guard",path,String(getpid()),"0",requireAC ? "1" : "0","open"])
                deadline = .distantFuture
            } else {
                process = try run("/usr/bin/caffeinate", ["-i", "-t", String(seconds), "-w", String(getpid())])
                deadline = Date().addingTimeInterval(Double(seconds))
            }
            automaticSession = automatic
            onlineActive = online
            tasks = watch
            awaitingManualStart = lid && !automatic
            if lid, let process { attachLid(to:process) }
        } catch { cleanup(); message = L("启动失败 · ", "Couldn’t start · ") + error.localizedDescription }
        tick()
    }

    func cleanup() {
        lidConfirmed = false
        for path in [marker,openMarker].compactMap({$0}) { _ = rmdir(path) }
        lidProcess = nil
        releasingLid = false
        lidWasConfirmed = false
        awaitingManualStart = false
        lidFailed = false
        automaticSession = false
        onlineActive = false
        changingPower = false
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
        changingPower = false
        pauseOnline()
        manualSleepUntil = nil
        completionPending = false
        releaseWake()
    }

    func releaseWake() {
        stopping = true
        if let marker { _ = rmdir(marker) }
        if let openMarker { _ = rmdir(openMarker) }
        else if process?.isRunning == true { process?.terminate() }
        tick()
    }

    func tick() {
        guard welcome == nil else { return }
        let ac = readPower()?.ac
        if !stayOnline || (ac == true && lastAC == false) { onlinePaused = false }
        if let ac { lastAC = ac }
        let online = stayOnline && !onlinePaused && (ac == true || (ac == false && !unlimitedAC))
        if process == nil && sleepNeedsCheck { sleepNeedsCheck = readSleepDisabled() != false }
        if !removing { monitor.desktop.poll() }
        temperature = sensors.readings().filter { key,_ in
            let name = key.lowercased()
            return name.contains("tdie") || name.contains("cpu") || name.contains("gpu") || name.contains("soc")
        }.values.max()
        if process == nil && !removing && !setupLid && !configuringLid && (auto || tracking) && !automaticBusy && !quitting && panel?.model.scanning != true && NSApp.modalWindow == nil {
            do {
                _ = try monitor.finished(at:Date())
                detected = monitor.count
                let current = monitor.identities
                let fresh = !current.subtracting(seen).isEmpty
                if !auto {
                    seen = []
                } else if fresh && unlimitedAC && ac != true {
                    message = L("检测到 AI 任务 · 自动守护需要充电", "AI task detected · Plug in for automatic mode")
                } else if fresh || online {
                    seen = current
                    automaticBusy = true
                    defer { automaticBusy = false }
                    start(hours:0,lid:autoLid,automatic:true,online:online)
                    if online && process == nil { pauseOnline() }
                    return
                } else {
                    seen = current
                    if current.isEmpty && message.contains(L("自动守护需要充电", "Plug in for automatic mode")) { message = L("待机 · 自动守护", "Idle · Automatic mode") }
                }
            } catch { detected = nil; message = L("无法读取 AI 任务，请检查跟踪设置", "Cannot read AI tasks. Check tracking settings.") }
        }
        // Wait for the helper's restore trap before sleep, quit, power re-arm
        // or another lease. The open worker can exit first (including timeout).
        if process?.isRunning == false && lidProcess?.isRunning == true && !stopping {
            pauseOnline()
            releaseWake()
            return
        }
        if let p = process, !p.isRunning, lidProcess?.isRunning != true {
            if onlineActive && !stopping { pauseOnline() }
            let warning = marker != nil && readSleepDisabled() != false
            if marker != nil { sleepNeedsCheck = warning }
            message = warning ? L("请检查睡眠设置", "Check sleep settings") : (p.terminationStatus == 0 || stopping ? L("已结束 · 使用系统睡眠设置", "Stopped · Normal sleep settings") : L("未启动或已中断 · 请检查授权和电量", "Session interrupted. Check power and permissions."))
            if !warning && !stopping && unlimited {
                message = L("守护已中断，请检查供电和睡眠设置", "Protection interrupted. Check power and sleep settings.")
            }
            if !warning, let reason { message = L("已结束 · ", "Stopped · ") + reason }
            let endedNormally = p.terminationStatus == 0 || (!unlimited && stopping
                && p.terminationReason == .uncaughtSignal && p.terminationStatus == SIGTERM)
            let completed = completionPending && !online && !quitting && endedNormally
                && (lidProcess?.terminationStatus ?? 0) == 0 && !warning && deadline != nil
            completionPending = false
            let requested = manualSleepUntil
            let rearm = changingPower && !warning && !quitting
            manualSleepUntil = nil
            cleanup()
            if rearm { seen = []; tick(); return }
            if let limit = requested, !quitting, !warning {
                if Date() <= limit { submitManualSleep() }
                else { powerError(L("恢复睡眠设置耗时过长，请重新选择立即睡眠。","Restoring sleep took too long. Choose Sleep Now again.")) }
            } else if completed {
                do {
                    let restored = readSleepDisabled() == false
                    sleepNeedsCheck = !restored
                    let stillDone = try monitor.finished(at:Date())
                    if CompletionPolicy.sleep(completed:stillDone && monitor.desktop.canConfirmIdle,restored:restored,active:monitor.count,closed:lidSensor()) {
                        message = try requestSleep() ? L("已结束 · 已请求合盖睡眠", "Stopped · Sleep requested with lid closed") : L("已恢复设置，睡眠请求失败", "Sleep settings restored, but the sleep request failed.")
                    } else if monitor.count > 0 {
                        seen = []
                        message = L("检测到新任务，已取消睡眠", "New task detected. Sleep canceled.")
                    } else { message = L("任务已结束 · 已恢复睡眠设置", "Tasks ended · Sleep settings restored") }
                } catch { message = L("睡眠检查失败，未主动睡眠", "Couldn’t verify conditions. Sleep not requested.") }
            }
            if warning {
                let alert = NSAlert()
                alert.messageText = L("无法确认睡眠已恢复", "Couldn’t verify that sleep was restored")
                alert.informativeText = L("请检查 pmset -g。若 SleepDisabled 为 1 且由本工具开启，请在终端执行 sudo pmset -a disablesleep 0", "Run pmset -g. If LidBrew left SleepDisabled at 1, run sudo pmset -a disablesleep 0 in Terminal.")
                alert.runModal()
            }
            if quitting { NSApp.reply(toApplicationShouldTerminate: true); return }
        }
        if process != nil {
            if !stopping, let worker = lidProcess, !worker.isRunning {
                // Cancelled approval or failed startup must not remove open-lid
                // protection. An unexpected exit after activation is a safety stop.
                if readSleepDisabled() != false || (lidWasConfirmed && !releasingLid) {
                    reason = L("合盖守护意外中断", "Closed-lid protection interrupted")
                    pauseOnline()
                    releaseWake()
                    return
                }
                lidFailed = !releasingLid
                if let marker { _ = rmdir(marker) }
                marker = nil
                lidProcess = nil
                releasingLid = false
                lidWasConfirmed = false
                lidConfirmed = false
            }
            // Canceling an initial manual start must not silently start an
            // unlimited open session. Only a live switch has a session to keep.
            if !stopping && awaitingManualStart && lidFailed {
                reason = L("合盖授权未完成","Closed-lid approval was not completed")
                releaseWake()
                return
            }
            if !stopping {
                completionPending = false
                let wasOnline = onlineActive
                onlineActive = automaticSession && online
                reason = protection(requiresAC:requireAC)
                if !unlimited, let deadline, Date() >= deadline { reason = L("已到时间上限","Time limit reached") }
                if reason == nil, let watch = tasks {
                    do {
                        let now = Date()
                        let finished = try watch.finished(at: now)
                        if onlineActive {
                            // Standby has no task completion deadline.
                            watch.idleSince = nil
                            // Don't defer an approved update indefinitely during open-lid standby.
                            if updates.awaitingRestart, watch.count == 0, !watch.sessions.contains(where: \.pending),
                               watch.desktop.canConfirmIdle, lidSensor() == false {
                                reason = L("准备安装更新", "Preparing to update")
                            }
                        } else if wasOnline && watch.count == 0 {
                            reason = L("随时在线已结束", "Stay online ended")
                        } else if finished {
                            completionPending = true
                            reason = L("AI 任务已结束", "AI tasks ended")
                        }
                        if unlimited && watch.stalled(at: now) { reason = L("AI 任务已有 30 分钟无进展", "No AI progress for 30 minutes") }
                    } catch {
                        tasks = nil
                        if unlimited { reason = L("无法继续跟踪 AI 任务", "AI task tracking unavailable") }
                        else { fallback = true }
                    }
                }
                if reason == nil, unlimited {
                    for path in [openMarker, releasingLid ? nil : marker].compactMap({$0}) where utimes(path,nil) != 0 {
                        reason = L("无法更新安全监测状态", "Couldn’t update the safety monitor")
                    }
                }
                if let tasks { seen = tasks.identities }
                if reason != nil {
                    if wasOnline || onlineActive { pauseOnline() }
                    releaseWake()
                    return
                }
            }
            // A deadline records when protection started, not whether it still holds.
            lidConfirmed = !stopping && !releasingLid && marker != nil && process?.isRunning == true
                && lidProcess?.isRunning == true && readSleepDisabled() == true
            if lidConfirmed && !lidWasConfirmed {
                lidWasConfirmed = true
                awaitingManualStart = false
                if automaticSession { UserDefaults.standard.set(true,forKey:"autoLid") }
            }
            if changingPower { message = L("正在切换供电设置，请保持开盖…", "Changing power settings. Keep the lid open…") }
            else if stopping { message = L("正在结束，请完成或取消授权…", "Stopping · Approve or cancel the pending prompt") }
            else if releasingLid { message = L("正在关闭合盖守护，请保持开盖…","Turning off closed-lid protection. Keep the lid open…") }
            else if lidFailed { message = L("合盖守护未开启，仅开盖运行","Closed-lid protection failed. Keep the lid open.") }
            else if marker != nil && !lidConfirmed { message = L("等待授权或系统确认 · 请勿合盖", "Waiting for approval · Keep the lid open") }
            else if onlineActive {
                deadline = .distantFuture
                message = ac == false ? L("随时在线 · 电量降至 20% 时停止","Stay online · Stops at 20%") : L("随时在线 · 充电时保持唤醒", "Stay online · Awake on power")
            }
            else if unlimited {
                deadline = .distantFuture
                message = (marker == nil ? L("开盖模式", "Open lid") : L("合盖模式", "Closed-lid mode")) + (requireAC ? L(" · 不限时 · 拔电即停", " · Unlimited · Stops when unplugged") : L(" · 不限时 · 允许电池供电", " · Unlimited · Battery allowed"))
            }
            else {
                if deadline == nil { deadline = Date().addingTimeInterval(Double(duration)) }
                let mins = max(0, Int(ceil(deadline!.timeIntervalSinceNow / 60)))
                message = (marker == nil ? L("开盖模式", "Open lid") : L("合盖模式", "Closed-lid mode")) + L(" · 剩余约 \(mins) 分钟", " · About \(mins) min left")
            }
        }
        if !stopping, let watch = tasks, !onlineActive || watch.count > 0 {
            message += watch.count > 0 ? L(" · 跟踪 \(watch.count) 个任务", " · Tasks: \(watch.count)") : L(" · 任务结束，等待 1 分钟", " · Tasks ended · Waiting 1 min")
        }
        if fallback { message += L(" · 跟踪中断，按时限结束", " · Tracking lost · Timer active") }
        if process != nil || (!auto && !tracking) { detected = nil }
        if process == nil && !removing { updates.resumeIfIdle() }
        let active = process != nil
        sleepItem.isEnabled = !stopping && (!active || deadline != nil) && panel?.model.scanning != true
        sleepItem.toolTip = L("结束守护并让 Mac 睡眠，本地任务可能暂停。","Stop protection and sleep. Local tasks may pause.")
        stopItem.isEnabled = active && !stopping
        stopItem.isHidden = !active
        taskBreakdown = stopping ? "" : tasks?.breakdown(recent:Journal.shared.rows.first, at:Date()) ?? ""
        taskSources.title = taskBreakdown
        taskSources.isHidden = taskBreakdown.isEmpty
        panel?.refresh()
        let advice = panel?.model.guidance(automatic:auto,autoLid:autoLid)
        status.title = advice?.state.title ?? message
        let sources = taskBreakdown.isEmpty ? "" : "\n" + taskBreakdown
        status.toolTip = message + sources
        item.button?.title = temperature.map { " " + String(Int($0.rounded())) + "°" } ?? ""
        if item.button?.image == nil, let icon = Brew.logo.copy() as? NSImage {
            icon.size = NSSize(width:20,height:20)
            item.button?.image = icon
        }
        if active { item.button?.title += " •" }
        item.button?.toolTip = "LidBrew · " + status.title + (advice == nil ? "" : "\n" + message) + sources
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard process != nil else { return .terminateNow }
        stop()
        guard process != nil else { return .terminateNow }
        quitting = true
        return .terminateLater
    }
}

if CommandLine.arguments.dropFirst().first == "--lidbrew-antigravity" {
    try? Antigravity.receive(FileHandle.standardInput.readDataToEndOfFile(),at:Claude.events)
    print("{}")
    exit(0)
}
if CommandLine.arguments.dropFirst().first == "--lidbrew-event" {
    try? Claude.receive(FileHandle.standardInput.readDataToEndOfFile(),at:Claude.events)
    exit(0)
}
let app = NSApplication.shared
let keeper = Keeper()
app.delegate = keeper
app.setActivationPolicy(.regular)
app.run()
