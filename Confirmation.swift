import SwiftUI
import Cocoa

struct LidConfirmation: View {
    let hours: Int
    let requireAC: Bool
    let taskCount: Int
    let logo: NSImage
    let finish: (Bool) -> Void

    var taskText: String {
        if taskCount == 0 { return hours == 0 ? "未跟踪任务，请手动结束" : "未跟踪任务，到时自动结束" }
        return taskCount == 1 ? "Codex 任务结束 1 分钟后停止" : "\(taskCount) 个任务全部结束 1 分钟后停止"
    }

    func row(_ symbol: String, _ title: String, _ description: String) -> some View {
        HStack(alignment:.top,spacing:12) {
            Image(systemName:symbol).font(.system(size:16,weight:.medium))
                .frame(width:22,height:19).foregroundStyle(.secondary)
            VStack(alignment:.leading,spacing:4) {
                Text(title).font(.system(size:14,weight:.medium))
                Text(description).font(.system(size:12)).foregroundStyle(.secondary)
                    .fixedSize(horizontal:false,vertical:true)
            }
            Spacer(minLength:0)
        }
    }

    var body: some View {
        VStack(spacing:18) {
            HStack(spacing:14) {
                Image(nsImage:logo).resizable().scaledToFit().frame(width:82,height:82)
                    .shadow(color:.black.opacity(0.10),radius:3,y:2).accessibilityHidden(true)
                VStack(alignment:.leading,spacing:6) {
                    Text("允许合盖运行？").font(.system(size:21,weight:.semibold))
                    Text(hours == 0 ? "保持唤醒 · 不限时" : "保持唤醒 · 最长 \(hours) 小时")
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            VStack(spacing:13) {
                row(requireAC ? "powerplug" : "battery.75",
                    requireAC ? "仅接电时运行" : "拔电后继续运行",
                    requireAC ? "断开电源时停止" : "使用电池时，电量降至 20% 即停止")
                Divider().padding(.leading,34)
                row("terminal",taskText, taskCount > 0
                    ? (hours == 0 ? "跟踪中断或连续 30 分钟无进展也会停止" : "跟踪中断时按设定时长结束")
                    : "可在主窗口开启 Codex 任务跟踪")
            }.padding(16).background(.background.opacity(0.74),in:RoundedRectangle(cornerRadius:16))
            HStack(alignment:.top, spacing:9) {
                Image(systemName:"exclamationmark.triangle.fill").foregroundStyle(.orange)
                Text("合盖前请锁屏，保持通风。过热时自动停止。\n装包前请先结束运行，确认已恢复睡眠设置。")
                    .font(.system(size:12)).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
                Spacer(minLength:0)
            }
            HStack(spacing:12) {
                Button { finish(false) } label: { Text("取消").frame(maxWidth:.infinity) }
                    .buttonStyle(WakeButton(running:true)).keyboardShortcut(.cancelAction)
                Button { finish(true) } label: { Text("继续授权").frame(maxWidth:.infinity) }
                    .buttonStyle(WakeButton(running:false)).keyboardShortcut(.defaultAction)
            }.controlSize(.large).buttonBorderShape(.capsule)
        }.padding(24).frame(width:396)
        .background(RadialGradient(colors:[Color.orange.opacity(0.14),.clear],center:.topLeading,startRadius:0,endRadius:280))
        .background(Color(nsColor:.windowBackgroundColor))
    }
}

func confirmLid(hours:Int, requireAC:Bool, taskCount:Int) -> Bool {
    let panel = NSPanel(contentRect:.zero,styleMask:[.titled,.fullSizeContentView],backing:.buffered,defer:false)
    panel.title = "允许合盖运行？"
    panel.titleVisibility = .hidden
    panel.titlebarAppearsTransparent = true
    panel.isReleasedWhenClosed = false
    panel.isMovableByWindowBackground = true
    let logo = Bundle.main.url(forResource:"Taskpresso",withExtension:"png").flatMap { NSImage(contentsOf:$0) } ?? NSApp.applicationIconImage!
    let view = NSHostingView(rootView:LidConfirmation(hours:hours,requireAC:requireAC,taskCount:taskCount,logo:logo) { ok in
        NSApp.stopModal(withCode:ok ? .OK : .cancel)
    })
    view.safeAreaRegions = []
    panel.contentView = view
    panel.setContentSize(view.fittingSize)
    panel.center()
    NSApp.activate(ignoringOtherApps:true)
    defer { panel.orderOut(nil) }
    return NSApp.runModal(for:panel) == .OK
}
