import SwiftUI
import UserNotifications

extension Keeper {
    @objc func showSettings() {
        if settings == nil {
            let window = NSWindow(contentRect:NSRect(x:0,y:0,width:488,height:620),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
            window.title = "LidBrew · 设置与任务历史"
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView:Preferences(keeper:self))
            window.center()
            settings = window
        }
        NSApp.activate(ignoringOtherApps:true)
        settings?.makeKeyAndOrderFront(nil)
    }
}

struct Preferences: View {
    let keeper:Keeper
    @ObservedObject var journal = Journal.shared
    @AppStorage("automatic") var automatic = false
    @AppStorage("autoLid") var autoLid = false
    @AppStorage("threshold") var threshold = 85
    @AppStorage("notify") var notify = false
    @AppStorage("claude") var claude = false
    @State var installed = Authorization.installed
    @State var feedback = ""
    @State var tab = 0
    @State var confirming = false
    @State var pending = false

    var body: some View {
        VStack(spacing:12) {
            HStack(spacing:9) {
                Brew.mark(44)
                Text("LidBrew").font(.system(size:19,weight:.bold,design:.rounded))
                Spacer()
                Picker("页面",selection:$tab) {
                    Text("设置").tag(0)
                    Text("任务历史").tag(1)
                }.labelsHidden().pickerStyle(.segmented).frame(width:195)
            }.padding(.horizontal,22)
            if tab == 0 {
                Form {
                    Section("自动守护") {
                        Toggle("AI 任务开始时自动保持唤醒",isOn:$automatic)
                        Toggle("自动守护时允许合盖",isOn:$autoLid).disabled(!installed || !automatic)
                        Text(!automatic ? "运行期间自动检测 Codex 和已连接的 Claude Code 任务。" : !installed ? "目前仅支持开盖。请先在下方完成合盖授权。" : "使用不限时模式的供电设置。任务结束 1 分钟后恢复睡眠。").font(.callout).foregroundStyle(.secondary)
                    }
                    Section("温度与通知") {
                        TimelineView(.periodic(from:Date(),by:3)) { _ in
                            LabeledContent("芯片传感器最高读数",value:keeper.temperature.map { String(format:"%.1f ℃",$0) } ?? "暂无读数")
                        }
                        Picker("停止保持唤醒的温度",selection:$threshold) {
                            ForEach(Array(stride(from:60,through:95,by:5)),id:\.self) { Text("\($0) ℃").tag($0) }
                        }
                        Toggle("任务结束通知",isOn:Binding(get:{notify},set:{ enabled in
                            if !enabled { notify = false; return }
                            UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound]) { ok,_ in
                                DispatchQueue.main.async {
                                    notify = ok
                                    feedback = ok ? "已开启任务通知" : "请在系统设置中允许 LidBrew 通知"
                                }
                            }
                        }))
                    }
                    Section("权限与连接") {
                        HStack {
                            Text("合盖一次授权")
                            Spacer()
                            Button(installed ? "撤销授权…" : "设置授权…") { confirming = true }
                        }
                        HStack {
                            Text("Claude Code")
                            Spacer()
                            Button(claude ? "断开" : "连接…") {
                                do {
                                    try Claude.update(!claude)
                                    claude.toggle()
                                    feedback = claude ? "已连接，请重启 Claude Code" : "已断开 Claude Code"
                                } catch { feedback = "无法更新 Claude 设置，请检查文件格式和权限" }
                            }
                        }
                        Text("连接将更新 Claude 设置。只记录会话标识、事件和时间。").font(.callout).foregroundStyle(.secondary)
                    }
                }.formStyle(.grouped).scrollContentBackground(.hidden).tint(Brew.green)
                .disabled(pending)
                if !feedback.isEmpty { Text(feedback).font(.callout).foregroundStyle(.secondary) }
            } else {
                if journal.rows.isEmpty {
                    Spacer()
                    VStack(spacing:12) {
                        Image(systemName:"clock.arrow.circlepath").font(.system(size:32)).foregroundStyle(Brew.green)
                        Text("还没有任务记录").font(.title3.bold())
                        Text("开启任务跟踪后，在这里查看已结束的任务和用时。").foregroundStyle(.secondary)
                    }.padding(26).soft()
                    Spacer()
                } else {
                    List(journal.rows) { row in
                        HStack {
                            VStack(alignment:.leading,spacing:4) {
                                Text(row.source + " · " + row.result).fontWeight(.medium)
                                Text(row.start.formatted(date:.abbreviated,time:.standard) + " – " + row.end.formatted(date:.omitted,time:.standard)).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(row.duration).monospacedDigit()
                        }.padding(.vertical,4)
                    }.scrollContentBackground(.hidden)
                }
                Text("本机保留最近 100 条，不记录对话内容。").foregroundStyle(.secondary)
            }
        }.padding(.vertical,15).frame(width:488,height:620)
        .background(BrewSurface())
        .alert(installed ? "撤销一次授权？" : "允许此账户免重复授权？",isPresented:$confirming) {
            Button("取消",role:.cancel) {}
            Button(installed ? "撤销" : "继续授权") {
                guard keeper.process == nil else { feedback = "请先结束当前运行"; return }
                pending = true
                let enable = !installed
                DispatchQueue.global().async {
                    let success = (try? Authorization.configure(enable)) != nil
                    DispatchQueue.main.async {
                        installed = Authorization.installed
                        if !installed { autoLid = false }
                        pending = false
                        feedback = success ? "合盖权限已更新" : "未完成授权，请检查系统权限"
                    }
                }
            }
        } message: {
            Text(installed ? "移除专用程序和 sudoers 规则，关闭自动合盖。" : "需管理员确认。安装专用守护程序和当前账户的 sudoers 规则。此账户下的程序可免密调用该守护程序控制防睡眠，不授予通用管理员权限。可以在这里撤销。")
        }
    }
}
