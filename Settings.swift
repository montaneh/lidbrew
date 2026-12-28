import SwiftUI
import UserNotifications

extension Keeper {
    @objc func showSettings() {
        if settings == nil {
            let window = NSWindow(contentRect:NSRect(x:0,y:0,width:488,height:550),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
            window.title = "Taskpresso · 设置与任务历史"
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
            Picker("页面",selection:$tab) {
                Text("自动守护").tag(0)
                Text("任务历史").tag(1)
            }.labelsHidden().pickerStyle(.segmented).frame(width:260)
            if tab == 0 {
                Form {
                    Section {
                        Toggle("检测到 AI 任务时自动保持唤醒",isOn:$automatic)
                        Toggle("自动守护时允许合盖",isOn:$autoLid).disabled(!installed || !automatic)
                        Text("应用运行期间检测 Codex 和已接入的 Claude Code。自动使用不限时模式及主窗口的不限时供电偏好。全部结束 60 秒后，合盖请求睡眠，开盖恢复设置。").font(.callout).foregroundStyle(.secondary)
                    }
                    Section {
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
                                    feedback = ok ? "已开启任务通知" : "请在系统设置中允许 Taskpresso 通知"
                                }
                            }
                        }))
                    }
                    Section {
                        HStack {
                            Text("合盖一次授权")
                            Spacer()
                            Button(installed ? "撤销授权…" : "设置授权…") { confirming = true }
                        }
                        HStack {
                            Text("Claude Code 事件接入")
                            Spacer()
                            Button(claude ? "断开" : "连接…") {
                                do {
                                    try Claude.update(!claude)
                                    claude.toggle()
                                    feedback = claude ? "已添加本地 hooks，请重启 Claude Code" : "已移除 Taskpresso 的 hooks"
                                } catch { feedback = "无法更新 Claude 设置，请检查文件格式和权限" }
                            }
                        }
                        Text("连接会更新 ~/.claude/settings.json。只保存会话标识、事件和时间，不保存提示词。").font(.callout).foregroundStyle(.secondary)
                    }
                }.formStyle(.grouped)
                .disabled(pending)
                if !feedback.isEmpty { Text(feedback).font(.callout).foregroundStyle(.secondary) }
            } else {
                if journal.rows.isEmpty {
                    ContentUnavailableView("暂无任务记录",systemImage:"clock",description:Text("跟踪期间结束的任务会显示在这里。"))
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
                    }
                }
                Text("本机保留最近 100 条，不记录对话内容。").foregroundStyle(.secondary)
            }
        }.padding(.vertical,15).frame(width:488,height:550)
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
