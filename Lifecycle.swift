import Cocoa
import ServiceManagement
import SwiftUI
import Sparkle
import UserNotifications

enum Login {
    static var status: SMAppService.Status { SMAppService.mainApp.status }
    static func set(_ enabled: Bool) throws {
        let app = SMAppService.mainApp
        if enabled {
            if app.status == .notRegistered || app.status == .notFound { try app.register() }
            if app.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } else if app.status == .enabled || app.status == .requiresApproval {
            try app.unregister()
        }
    }
}

final class Updates: NSObject, SPUUpdaterDelegate {
    weak var keeper: Keeper?
    private var resume: (() -> Void)?
    lazy var controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
    func start(_ keeper: Keeper) {
        self.keeper = keeper
        controller.startUpdater()
    }
    func updater(_ updater: SPUUpdater, shouldPostponeRelaunchForUpdate item: SUAppcastItem,
                 untilInvokingBlock installHandler: @escaping () -> Void) -> Bool {
        postponeIfProtected(installHandler)
    }
    var awaitingRestart: Bool { resume != nil }
    func postponeIfProtected(_ installHandler: @escaping () -> Void) -> Bool {
        guard keeper?.process != nil else { return false }
        resume = installHandler
        return true
    }
    func resumeIfIdle() {
        guard let action = resume, keeper?.process == nil, keeper?.quitting == false else { return }
        resume = nil
        action()
    }
}

enum Removal {
    // Never remove a parent support directory or follow links into another app's files.
    static func removeEvents(_ root:URL) throws {
        let fm = FileManager.default
        guard fm.fileExists(atPath:root.path) else { return }
        for folder in [root,root.deletingLastPathComponent()] {
            guard try folder.resourceValues(forKeys:[.isSymbolicLinkKey]).isSymbolicLink != true else {
                throw CocoaError(.fileWriteNoPermission)
            }
        }
        for file in try fm.contentsOfDirectory(at:root,includingPropertiesForKeys:nil) {
            let stem = file.deletingPathExtension().lastPathComponent
            guard file.pathExtension == "jsonl",
                  let prefix = ["claude-","antigravity-"].first(where: { stem.hasPrefix($0) }),
                  UUID(uuidString:String(stem.dropFirst(prefix.count))) != nil,
                  try file.resourceValues(forKeys:[.isRegularFileKey]).isRegularFile == true else { continue }
            try fm.removeItem(at:file)
        }
        _ = rmdir(root.path)
        _ = rmdir(root.deletingLastPathComponent().path)
    }
    static func disconnect(claude:URL, antigravity:URL) throws {
        if FileManager.default.fileExists(atPath:claude.path),
           try Data(contentsOf:claude).range(of:Data("--lidbrew-event".utf8)) != nil {
            try Claude.update(false,at:claude)
        }
        if FileManager.default.fileExists(atPath:antigravity.path),
           try Data(contentsOf:antigravity).range(of:Data(Antigravity.key.utf8)) != nil {
            try Antigravity.update(false,at:antigravity)
        }
    }
}

extension Keeper {
    @objc func checkUpdates() { if welcome == nil && !removing { updates.controller.checkForUpdates(nil) } }

    func beginMonitoring() {
        welcome?.orderOut(nil)
        welcome = nil
        UserDefaults.standard.set(true,forKey:"didWelcome")
        updates.start(self)
        tick()
        presentPanel()
        let timer = Timer(timeInterval:2,repeats:true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer,forMode:.common)
    }

    func introduce() {
        let appURL = Bundle.main.bundleURL
        if (try? appURL.resourceValues(forKeys:[.volumeIsReadOnlyKey]).volumeIsReadOnly) == true || appURL.path.contains("/AppTranslocation/") {
            let alert = NSAlert()
            alert.messageText = L("请先安装 LidBrew","Install LidBrew first")
            alert.informativeText = L("将 LidBrew 拖入「应用程序」，然后从那里打开。","Drag LidBrew into Applications, then open it from there.")
            alert.addButton(withTitle:L("打开应用程序","Show Applications"))
            alert.addButton(withTitle:L("退出","Quit"))
            NSApp.activate(ignoringOtherApps:true)
            if alert.runModal() == .alertFirstButtonReturn {
                NSWorkspace.shared.open(URL(fileURLWithPath:"/Applications"))
            }
            NSApp.terminate(nil)
            return
        }
        let defaults = UserDefaults.standard
        if defaults.bool(forKey:"didWelcome") || defaults.object(forKey:"history") != nil || defaults.object(forKey:"codex") != nil {
            beginMonitoring()
            return
        }
        let window = NSWindow(contentRect:NSRect(x:0,y:0,width:460,height:565),styleMask:[.titled,.fullSizeContentView],backing:.buffered,defer:false)
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView:Welcome(keeper:self))
        window.center()
        welcome = window
        NSApp.activate(ignoringOtherApps:true)
        window.makeKeyAndOrderFront(nil)
    }

    func uninstall() {
        guard !removing, !updates.controller.updater.sessionInProgress else {
            powerError(L("请先完成更新。","Finish the update first."))
            return
        }
        let alert = NSAlert()
        alert.messageText = L("卸载 LidBrew？","Uninstall LidBrew?")
        alert.informativeText = L("将结束守护、撤销合盖授权、关闭登录启动、断开客户端并删除本地任务历史和偏好。应用将移至废纸篓。AI 客户端和对话不会被删除。","Stops protection, revokes lid access, removes login and client connections, and deletes local activity and preferences. Moves LidBrew to Trash. Your AI apps and chats stay intact.")
        alert.addButton(withTitle:L("取消","Cancel"))
        alert.addButton(withTitle:L("卸载","Uninstall")).hasDestructiveAction = true
        guard alert.runModal() == .alertSecondButtonReturn else { return }
        removing = true
        monitor.onRecord = nil
        monitor.desktop.onRecord = nil
        if process != nil { stop() }
        let until = Date().addingTimeInterval(20)
        Task { @MainActor in
            while process != nil && Date() < until { try? await Task.sleep(nanoseconds:250_000_000) }
            do {
                guard process == nil, disabled() == false else { throw CocoaError(.fileWriteNoPermission) }
                if Authorization.installed || FileManager.default.fileExists(atPath:Authorization.rule) {
                    try Authorization.configure(false)
                    UserDefaults.standard.set(false,forKey:"autoLid")
                }
                try Login.set(false)
                try Removal.disconnect(claude:Claude.config,antigravity:Antigravity.config)
                try Removal.removeEvents(Claude.events)
                let bundle = Bundle.main.bundleURL
                guard bundle.pathExtension == "app", let id = Bundle.main.bundleIdentifier else { throw CocoaError(.fileWriteUnknown) }
                try FileManager.default.trashItem(at:bundle,resultingItemURL:nil)
                UNUserNotificationCenter.current().removeAllDeliveredNotifications()
                UserDefaults.standard.removePersistentDomain(forName:id)
                UserDefaults.standard.synchronize()
                NSApp.terminate(nil)
            } catch {
                monitor.onRecord = { Journal.shared.add($0) }
                monitor.desktop.onRecord = { Journal.shared.add($0) }
                removing = false
                powerError(L("卸载未完成，请检查睡眠设置和文件权限后重试。","Uninstall incomplete. Check sleep settings and file permissions, then retry.") + "\n" + error.localizedDescription)
            }
        }
    }
}

struct LoginOption: View {
    @State private var status = Login.status
    @State private var failed = false
    var body: some View {
        Toggle(L("登录时启动","Open at login"),isOn:Binding(get:{status == .enabled},set:{ on in
            do { try Login.set(on); failed = false } catch { failed = true }
            status = Login.status
        }))
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)) { _ in status = Login.status }
        if status == .requiresApproval {
            Button(L("在系统设置中允许登录启动","Allow in System Settings")) { SMAppService.openSystemSettingsLoginItems() }
        }
        if failed { Text(L("请从「应用程序」打开后重试。","Open LidBrew from Applications and retry.")).font(.caption) }
    }
}

struct Welcome: View {
    let keeper:Keeper
    @AppStorage("automatic") var automatic = true
    @AppStorage("stayOnline") var stayOnline = true
    @AppStorage("interfaceLanguage") var language = "system"
    @State var plugged = true
    @State var lid = false
    var body: some View {
        VStack(spacing:16) {
            HStack {
                Button(L("退出","Quit")) { NSApp.terminate(nil) }
                Spacer()
                Button(AppLanguage.code == "zh-Hans" ? "English" : "简体中文") {
                    language = AppLanguage.code == "zh-Hans" ? "en" : "zh-Hans"
                }
            }.buttonStyle(.plain).foregroundStyle(.secondary)
            Brew.mark(88)
            Text(L("欢迎使用 LidBrew","Welcome to LidBrew")).font(.system(size:26,weight:.bold,design:.rounded))
            Text(automatic && stayOnline
                ? (plugged
                    ? L("充电时即使没有任务也保持唤醒。可以锁屏或熄屏，拔电后停止守护。","Stay awake on power even when idle. You can lock your Mac or turn off the display. Unplugging ends protection.")
                    : L("即使没有任务也保持唤醒。使用电池时，电量降至 20% 或过热就停止。","Stay awake even when idle on battery. Protection stops at 20% or if your Mac gets too hot."))
                : L("跟踪任务时保持唤醒，全部结束一分钟后恢复睡眠设置。","Stay awake during tracked tasks. Restore sleep settings one minute after the last one ends."))
                .multilineTextAlignment(.center).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            VStack(alignment:.leading,spacing:13) {
                Toggle(L("自动守护 AI 任务","Automatically track AI tasks"),isOn:$automatic)
                Toggle(L("随时在线","Stay online"),isOn:$stayOnline).disabled(!automatic)
                Toggle(L("仅充电时运行（本次启动）","Power adapter only this launch"),isOn:$plugged)
                Toggle(L("下一步设置自动合盖","Set up closed-lid access next"),isOn:$lid).disabled(!automatic)
                LoginOption()
            }.toggleStyle(BrewSwitch()).padding(18).frame(maxWidth:.infinity).soft()
            Text(lid && automatic ? L("下一步可选择管理员授权。合盖时请保持通风。","Review administrator access next. Keep vents clear.") : L("默认开盖使用。Codex 可直接识别，其他客户端请在设置中连接。","Keep the lid open. Codex is built in. Connect other apps in Settings."))
                .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button {
                keeper.unlimitedAC = plugged
                if lid && automatic { keeper.setupLid = true }
                keeper.beginMonitoring()
                if keeper.setupLid { keeper.showSettings() }
            } label: {
                Text(L("开始使用","Get started")).font(.system(size:15,weight:.semibold)).frame(maxWidth:.infinity)
            }.buttonStyle(WakeButton(running:false)).keyboardShortcut(.defaultAction)
        }.padding(28).frame(width:460,height:565).background(BrewSurface()).tint(Brew.green)
    }
}

struct UpdateOptions: View {
    let keeper: Keeper
    @State private var checks = false
    @State private var downloads = false
    var body: some View {
        Group {
            Toggle(L("自动检查更新","Check for updates automatically"),isOn:$checks)
                .onChange(of:checks) { _,value in
                    keeper.updates.controller.updater.automaticallyChecksForUpdates = value
                }
            Toggle(L("自动下载更新","Download updates automatically"),isOn:$downloads)
                .disabled(!checks)
                .onChange(of:downloads) { _,value in
                    keeper.updates.controller.updater.automaticallyDownloadsUpdates = value
                }
            HStack {
                Text("LidBrew " + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""))
                    .foregroundStyle(.secondary)
                Spacer()
                Button(L("检查更新…","Check for Updates…")) { keeper.checkUpdates() }
            }
        }.onAppear {
            checks = keeper.updates.controller.updater.automaticallyChecksForUpdates
            downloads = keeper.updates.controller.updater.automaticallyDownloadsUpdates
        }
    }
}
