import SwiftUI
import Cocoa

struct LidConfirmation: View {
    let hours: Int
    let requireAC: Bool
    let taskCount: Int
    let logo: NSImage
    var switching = false
    let finish: (Bool) -> Void

    var taskText: String {
        if taskCount == 0 { return hours == 0 ? L("未跟踪任务，请手动结束", "Tracking off · Stop manually") : L("未跟踪任务，到时自动结束", "Tracking off · Stops at the time limit") }
        return L("任务结束 1 分钟后，合盖时睡眠", "Sleep if closed 1 min after tasks finish")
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
                    Text(L("开启合盖运行？", "Run with the lid closed?")).font(.system(size:21,weight:.semibold))
                    Text(switching ? L("本次守护的时限不变","Your current time limit stays the same.") : hours == 0 ? L("LidBrew  ·  不限时", "LidBrew  ·  Unlimited") : L("LidBrew  ·  最长 \(hours) 小时", "LidBrew  ·  Up to \(hours) hr"))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            VStack(spacing:13) {
                row(requireAC ? "powerplug" : "battery.75",
                    requireAC ? L("仅充电时运行", "Power adapter only") : L("拔电后继续运行", "Keep running on battery"),
                    requireAC ? L("断开电源时停止", "Stops when unplugged") : L("使用电池时，电量降至 20% 即停止", "Stops when battery charge reaches 20%"))
                Divider().padding(.leading,34)
                row("terminal",taskText, taskCount > 0
                    ? (hours == 0 ? L("跟踪中断或连续 30 分钟无进展也会停止", "Also stops if tracking fails or stalls for 30 min") : L("跟踪中断时按设定时长结束", "If tracking fails, the time limit still applies."))
                    : L("可在主窗口开启 AI 任务跟踪", "Enable task tracking in the main window."))
            }.padding(16).soft(16)
            HStack(alignment:.top, spacing:9) {
                Image(systemName:"exclamationmark.triangle.fill").foregroundStyle(.orange)
                Text(L("合盖前请锁屏，保持通风。过热时自动停止。\n装包前请先结束运行，确认已恢复睡眠设置。", "Lock your screen and keep vents clear. LidBrew stops if your Mac gets too hot. Before packing it, stop and confirm sleep settings are restored."))
                    .font(.system(size:12)).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
                Spacer(minLength:0)
            }
            HStack(spacing:12) {
                Button { finish(false) } label: { Text(L("取消", "Cancel")).frame(maxWidth:.infinity) }
                    .buttonStyle(WakeButton(running:true)).keyboardShortcut(.cancelAction)
                Button { finish(true) } label: { Text(Authorization.installed ? L("开始运行", "Start") : L("继续授权", "Continue")).frame(maxWidth:.infinity) }
                    .buttonStyle(WakeButton(running:false)).keyboardShortcut(.defaultAction)
            }.controlSize(.large).buttonBorderShape(.capsule)
        }.padding(24).frame(width:396)
        .background(BrewSurface())
    }
}

func confirmLid(hours:Int, requireAC:Bool, taskCount:Int, switching:Bool = false) -> Bool {
    let panel = NSPanel(contentRect:.zero,styleMask:[.titled,.fullSizeContentView],backing:.buffered,defer:false)
    panel.title = L("允许合盖运行？", "Allow closed-lid use?")
    panel.titleVisibility = .hidden
    panel.titlebarAppearsTransparent = true
    panel.isReleasedWhenClosed = false
    panel.isMovableByWindowBackground = true
    let logo = Brew.logo
    let view = NSHostingView(rootView:LidConfirmation(hours:hours,requireAC:requireAC,taskCount:taskCount,logo:logo,switching:switching) { ok in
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
