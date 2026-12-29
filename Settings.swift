import SwiftUI
import UserNotifications

extension Keeper {
    @objc func showSettings() {
        showDock()
        if let welcome { welcome.makeKeyAndOrderFront(nil); return }
        if settings == nil {
            let window = NSWindow(contentRect:NSRect(x:0,y:0,width:488,height:662),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
            window.title = L("LidBrew · 设置与任务历史", "LidBrew · Settings & History")
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView:Preferences(keeper:self))
            window.center()
            window.delegate = self
            settings = window
        }
        NSApp.activate(ignoringOtherApps:true)
        settings?.makeKeyAndOrderFront(nil)
    }
}

struct Preferences: View {
    @ObservedObject var keeper:Keeper
    @ObservedObject var journal = Journal.shared
    @AppStorage(CloseAction.key) var closeAction = CloseAction.ask
    @AppStorage("automatic") var automatic = true
    @AppStorage("autoLid") var autoLid = false
    @AppStorage("threshold") var threshold = 85
    @AppStorage("notify") var notify = false
    @AppStorage("claude") var claude = false
    @AppStorage("interfaceLanguage") var language = "system"
    var installed:Bool { keeper.lidInstalled }
    @State var feedback = ""
    @State var tab = 0
    @State var confirming = false

    var body: some View {
        VStack(spacing:12) {
            HStack(spacing:9) {
                Brew.mark(44)
                Text("LidBrew").font(.system(size:19,weight:.bold,design:.rounded))
                Spacer()
                Picker(L("页面", "View"),selection:$tab) {
                    Text(L("设置", "Settings")).tag(0)
                    Text(L("客户端","Apps")).tag(2)
                    Text(L("任务历史", "History")).tag(1)
                }.labelsHidden().pickerStyle(.segmented).frame(width:264)
            }.padding(.horizontal,22)
            if tab == 0 {
                HStack {
                    Label("Language · 语言",systemImage:"globe")
                    Spacer()
                    Picker("Language · 语言",selection:$language) {
                        Text(L("跟随系统","System")).tag("system")
                        Text("English").tag("en")
                        Text("简体中文").tag("zh-Hans")
                    }.labelsHidden().pickerStyle(.segmented).frame(width:238)
                }.padding(.horizontal,24)
                Form {
                    Section(L("启动与更新","Startup & updates")) {
                        LoginOption()
                        Picker(L("关闭最后一个窗口时","When closing the last window"),selection:$closeAction) {
                            ForEach(CloseAction.allCases,id: \.self) { action in
                                Text(action.title).tag(action)
                            }
                        }.pickerStyle(.menu)
                        UpdateOptions(keeper:keeper)
                    }
                    Section(L("自动守护", "Automatic mode")) {
                        Toggle(L("AI 任务开始时自动保持唤醒", "Keep awake automatically when AI tasks start"),isOn:$automatic)
                        Toggle(L("自动守护时允许合盖", "Allow closed-lid use in automatic mode"),
                               isOn:Binding(get:{ installed && autoLid },set:keeper.setAutomaticLid)).disabled(!automatic)
                        Text(!automatic ? L("运行期间自动检测 Codex 和已接入的 AI 任务。", "Detect Codex and connected AI tasks while LidBrew is running.") : !installed ? L("开启合盖守护需一次管理员授权。授权后默认开启，可随时在主界面关闭。", "Authorize once to enable closed-lid protection. You can turn it off in the main window.") : L("充电时默认保持唤醒。如需任务结束后睡眠，请在主界面关闭「随时在线」。", "By default your Mac stays awake on power. Turn off Stay online in the main window to allow sleep after tasks finish.")).font(.callout).foregroundStyle(.secondary)
                    }
                    Section(L("温度与通知", "Temperature & notifications")) {
                        #if arch(arm64)
                        TimelineView(.periodic(from:Date(),by:3)) { _ in
                            LabeledContent(L("芯片传感器最高读数", "Hottest chip sensor"),value:keeper.temperature.map { String(format:"%.1f ℃",$0) } ?? L("暂无读数", "Unavailable"))
                        }
                        Picker(L("停止保持唤醒的温度", "Stop keeping awake at"),selection:$threshold) {
                            ForEach(Array(stride(from:60,through:95,by:5)),id:\.self) { Text("\($0) ℃").tag($0) }
                        }
                        #else
                        Text(L("Intel Mac 使用系统过热保护，不显示芯片温度。","Intel Macs use system thermal protection without a chip temperature reading.")).foregroundStyle(.secondary)
                        #endif
                        Toggle(L("任务结束通知", "Notify when a task ends"),isOn:Binding(get:{notify},set:{ enabled in
                            if !enabled { notify = false; return }
                            UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound]) { ok,_ in
                                DispatchQueue.main.async {
                                    notify = ok
                                    feedback = ok ? L("已开启任务通知", "Task notifications enabled") : L("请在系统设置中允许 LidBrew 通知", "Allow LidBrew notifications in System Settings.")
                                }
                            }
                        }))
                    }
                    Section(L("权限与连接", "Permissions & connections")) {
                        HStack {
                            Text(L("合盖一次授权", "One-time lid authorization"))
                            Spacer()
                            Button(installed ? L("撤销授权…", "Revoke…") : L("设置授权…", "Set up…")) { confirming = true }
                        }
                        HStack {
                            Text("Claude Code")
                            Spacer()
                            Button(claude ? L("断开", "Disconnect") : L("连接…", "Connect…")) {
                                do {
                                    try Claude.update(!claude)
                                    claude.toggle()
                                    feedback = claude ? L("已连接，请重启 Claude Code", "Connected. Restart Claude Code.") : L("已断开 Claude Code", "Claude Code disconnected")
                                } catch { feedback = L("无法更新 Claude 设置，请检查文件格式和权限", "Couldn’t update Claude settings. Check file format and permissions.") }
                            }
                        }
                        Text(L("连接将更新 Claude 设置。只记录会话标识、事件和时间。", "Updates Claude settings. Stores only session IDs, events and times.")).font(.callout).foregroundStyle(.secondary)
                    }
                    Section {
                        Button(L("卸载 LidBrew…","Uninstall LidBrew…"),role:.destructive) { keeper.uninstall() }
                    }
                }.formStyle(.grouped).scrollContentBackground(.hidden).tint(Brew.green)
                .disabled(keeper.configuringLid)
                if !feedback.isEmpty { Text(feedback).font(.callout).foregroundStyle(.secondary) }
            } else if tab == 2 {
                ClientSettings(keeper:keeper,monitor:keeper.monitor.desktop)
            } else {
                if journal.rows.isEmpty {
                    Spacer()
                    VStack(spacing:12) {
                        Image(systemName:"clock.arrow.circlepath").font(.system(size:32)).foregroundStyle(Brew.green)
                        Text(L("还没有任务记录", "No tasks yet")).font(.title3.bold())
                        Text(L("开启任务跟踪后，在这里查看已结束的任务和用时。", "Enable task tracking to see finished tasks and durations here.")).foregroundStyle(.secondary)
                    }.padding(26).soft()
                    Spacer()
                } else {
                    List(journal.rows) { row in
                        HStack {
                            VStack(alignment:.leading,spacing:4) {
                                Text(row.source + " · " + row.localizedResult).fontWeight(.medium)
                                Text(AppLanguage.time(row.start,day:true,seconds:true) + " – " + AppLanguage.time(row.end,seconds:true)).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(row.duration).monospacedDigit()
                        }.padding(.vertical,4)
                    }.scrollContentBackground(.hidden)
                }
                Text(L("本机保留最近 100 条，不记录对话内容。", "Last 100 tasks on this Mac. Conversations are not saved.")).foregroundStyle(.secondary)
            }
        }.padding(.vertical,15).frame(width:488,height:662)
        .background(BrewSurface())
        .environment(\.locale,AppLanguage.locale)
        .onChange(of:keeper.setupLid,initial:true) { _, requested in
            if requested {
                tab = 0
                if installed { keeper.finishLidAuthorization(enabling:true,success:true,installed:true) }
                else { confirming = true }
            }
        }
        .onChange(of:language) { _,_ in feedback = ""; keeper.refreshLanguage() }
        .alert(installed ? L("撤销一次授权？", "Revoke one-time authorization?") : L("允许此账户免重复授权？", "Allow future sessions without a password?"),isPresented:$confirming) {
            Button(L("取消", "Cancel"),role:.cancel) { keeper.setupLid = false; keeper.tick() }
            Button(installed ? L("撤销", "Revoke") : L("继续授权", "Continue")) {
                guard keeper.lidProcess == nil, !keeper.stopping, !keeper.configuringLid, !keeper.removing else {
                    keeper.setupLid = false
                    feedback = L("请先在主界面关闭合盖守护，再更改授权。","Turn off closed-lid protection before changing authorization.")
                    return
                }
                keeper.configuringLid = true
                keeper.panel?.refresh()
                let enable = !installed
                DispatchQueue.global().async {
                    let success = (try? Authorization.configure(enable)) != nil
                    DispatchQueue.main.async {
                        let returnToPanel = keeper.setupLid && success
                        keeper.finishLidAuthorization(enabling:enable,success:success,installed:Authorization.installed)
                        if returnToPanel && !keeper.quitting { keeper.presentPanel() }
                        feedback = success ? (enable
                            ? L("已授权。请等主界面显示「可以合盖了」再合盖。","Authorized. Wait for “Safe to close the lid” in the main window.")
                            : L("已撤销合盖授权","Closed-lid access revoked")) : L("授权未更改，请检查系统权限", "Authorization unchanged. Check system permissions.")
                    }
                }
            }
        } message: {
            Text(installed ? L("移除专用程序和 sudoers 规则，关闭自动合盖。", "Remove the helper and sudoers rule and turn off automatic closed-lid use.") : L("授权后默认开启合盖守护，可在主界面关闭。合盖时请保持通风，装包前先结束守护。\n\n将安装专用程序和当前账户的 sudoers 规则。此账户下的程序可免密调用它控制防睡眠，不授予通用管理员权限。可在这里撤销。", "Authorization turns on closed-lid protection. You can turn it off in the main window. Keep vents clear and stop before packing.\n\nA helper and a sudoers rule let apps under this account control sleep without a password. This grants no general administrator access. Revoke here at any time."))
        }
    }
}

struct ClientSettings: View {
    let keeper:Keeper
    @ObservedObject var monitor:DesktopMonitor
    @AppStorage("antigravity") var connected = false
    @State var note = ""
    func status(_ client:DesktopClient) -> String {
        if !client.enabled { return L("未开启","Off") }
        switch monitor.states[client] {
        case .busy: return L("生成中","Generating")
        case .idle:
            return L("等待任务","Waiting for tasks")
        case .closed: return L("未运行","Not running")
        case .unavailable: return L("未读到任务事件，请检查客户端","No task events available. Check the app.")
        case nil: return L("检测中…","Checking…")
        }
    }
    var body:some View {
        TimelineView(.periodic(from:.now,by:2)) { _ in
            Form {
                Section(L("任务事件","Task events")) {
                    LabeledContent("Codex",value:L("内置","Built in"))
                    LabeledContent("Antigravity") {
                        Button(connected ? L("断开","Disconnect") : L("连接","Connect")) {
                            do {
                                try Antigravity.update(!connected)
                                connected.toggle()
                                note = L("请重启 Antigravity 后再发起任务。","Restart Antigravity before your next task.")
                            } catch { note = L("无法更新配置，请检查文件格式和权限。","Check file format and permissions.") }
                        }
                    }.disabled(keeper.process != nil)
                    Text(L("连接会更新 ~/.gemini/config/hooks.json。Claude Code 请在「设置」中连接。","Updates ~/.gemini/config/hooks.json. Connect Claude Code in Settings.")).foregroundStyle(.secondary)
                    if !note.isEmpty { Text(note) }
                }
                Section(L("桌面应用 · 实验功能","Desktop apps · Experimental")) {
                    ForEach(DesktopClient.allCases,id:\.rawValue) { client in
                        Toggle(isOn:Binding(get:{ client.enabled },set:{ UserDefaults.standard.set($0,forKey:client.key); monitor.poll() })) {
                            VStack(alignment:.leading) {
                                Text(client.title)
                                Text(status(client)).font(.caption).foregroundStyle(.secondary)
                            }
                        }.toggleStyle(.switch).disabled(keeper.process != nil)
                    }
                    Text(L("熄屏后继续跟踪。开启后读取本机诊断日志或消息缓存，仅用状态、时间和标识匹配任务，不保存正文。每个客户端计为一项。","Tracks while the display is off. Reads local diagnostics or message caches for status, time and IDs. No chat text is saved. Counts one activity per app.")).foregroundStyle(.secondary)
                }
                if keeper.process != nil { Text(L("结束守护后可修改连接。","Stop protection to change connections.")) }
            }.formStyle(.grouped).scrollContentBackground(.hidden).tint(Brew.green)
        }
    }
}
