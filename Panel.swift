import SwiftUI
import Cocoa

final class Display: ObservableObject {
    weak var keeper: Keeper?
    @Published var running = false
    @Published var stopping = false
    @Published var lid = true
    @Published var hours = 0
    var unlimited: Bool { hours == 0 }
    @Published var tracking = true
    @Published var plugged = true
    @Published var note = ""
    @Published var end: Date?
    @Published var count: Int?
    @Published var grace: Date?
    @Published var fallback = false
    @Published var progress = 0.0
    @Published var now = Date()
    @Published var scanning = false
    func refresh(_ app: Keeper) {
        running = app.process != nil
        stopping = app.stopping
        end = app.deadline
        tracking = app.tracking
        plugged = (running ? app.unlimited : unlimited) ? app.unlimitedAC : app.timedAC
        count = app.tasks?.count
        grace = app.tasks?.idleSince?.addingTimeInterval(60)
        fallback = app.fallback
        now = Date()
        if running {
            lid = app.marker != nil
            hours = app.duration / 3600
            progress = max(0,min(1,(end?.timeIntervalSince(now) ?? 0)/Double(max(1,app.duration))))
            note = ""
        } else {
            note = app.message.hasPrefix("待机") ? "" : app.message
        }
    }
    func perform() {
        guard let app = keeper, !scanning else { return }
        if running { app.stop(); return }
        scanning = true
        let selected = (hours,lid)
        DispatchQueue.main.async {
            defer { self.scanning = false }
            app.start(hours: selected.0, lid: selected.1)
        }
    }
    func option(_ key:String, _ value:Bool) {
        guard let app = keeper else { return }
        guard !running else { return }
        if key == "codex" { app.tracking = value }
        else if unlimited { app.unlimitedAC = value }
        else { UserDefaults.standard.set(value, forKey:key) }
        app.message = "待机"
        refresh(app)
    }
    var title: String {
        if stopping { return "正在恢复睡眠设置" }
        if scanning { return "正在准备" }
        if !running { return "保持 Mac 唤醒" }
        if end == nil { return "等待授权，请勿合盖" }
        if grace != nil { return "任务已结束" }
        return lid ? "可以合盖了" : "请保持开盖"
    }
    var detail: String {
        if stopping { return "请稍候，若有授权窗口请先取消。" }
        if scanning { return "正在检查运行条件…" }
        if !running { return lid ? "屏幕熄灭后，任务也能继续运行。" : "屏幕可以熄灭，合盖后 Mac 仍会睡眠。" }
        guard let end else { return "请在系统窗口中完成管理员授权。" }
        if unlimited { return plugged ? "∞  不限时 · 拔掉电源后停止" : "∞  不限时 · 电池供电降至 20% 时停止" }
        let minutes = max(0,Int(ceil(end.timeIntervalSince(now)/60)))
        let left = minutes >= 60 ? "\(minutes / 60) 小时" + (minutes % 60 == 0 ? "" : " \(minutes % 60) 分钟") : "\(minutes) 分钟"
        return "剩余 " + left + " · " + end.formatted(date:.omitted,time:.shortened) + " 结束"
    }
}

struct WakeButton: ButtonStyle {
    let running: Bool
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration:Configuration) -> some View {
        configuration.label.frame(height:42)
            .foregroundStyle(running ? Color.primary : .white)
            .background(running ? Color.primary.opacity(0.09) : Color(nsColor:.systemBlue),in:Capsule())
            .opacity(enabled ? (configuration.isPressed ? 0.7 : 1) : 0.55)
            .contentShape(Capsule())
    }
}

struct Controls: View {
    @ObservedObject var model: Display
    @Environment(\.colorScheme) var scheme
    var tint: Color { model.running ? .teal : .blue }
    func row(_ icon:String,_ name:String,_ hint:String,_ value:Binding<Bool>) -> some View {
        Toggle(isOn:value) {
            HStack(spacing:12) {
                Image(systemName:icon).font(.system(size:17)).frame(width:23).foregroundStyle(tint)
                VStack(alignment:.leading,spacing:3) {
                    Text(name).fontWeight(.medium)
                    Text(hint).font(.system(size:12)).foregroundStyle(.secondary)
                }
                Spacer()
            }
        }.toggleStyle(.switch).tint(.blue).controlSize(.regular).frame(height:55)
    }
    var body: some View {
        VStack(spacing:0) {
            ZStack {
                Circle().fill(tint.opacity(0.11))
                Circle().stroke(tint.opacity(0.15),lineWidth:3)
                if model.running && !model.unlimited {
                    Circle().trim(from:0,to:model.progress).stroke(tint,style:StrokeStyle(lineWidth:3,lineCap:.round)).rotationEffect(.degrees(-90))
                }
                Image("Taskpresso").resizable().scaledToFit()
                    .frame(width:model.running ? 70 : 84,height:model.running ? 70 : 84)
                    .shadow(color:.black.opacity(0.10),radius:2,y:2)
            }.frame(width:78,height:78).accessibilityHidden(true)
            Text(model.title).font(.system(size:25,weight:.semibold)).padding(.top,15)
            Text(model.detail).foregroundStyle(.secondary).padding(.top,6)
            Spacer(minLength:14)
            if model.running {
                VStack(alignment:.leading,spacing:18) {
                    Label(model.lid ? "合盖运行 · 请保持通风，勿放入包中" : "开盖运行 · 允许屏幕熄灭",systemImage:"laptopcomputer")
                    if let grace = model.grace {
                        Label("约 \(max(0,Int(ceil(grace.timeIntervalSince(model.now))))) 秒后，合盖睡眠或开盖恢复设置",systemImage:"moon")
                    } else if let count = model.count {
                        Label("正在跟踪 \(count) 个 AI 任务",systemImage:"terminal")
                        Text(model.unlimited ? "全部结束 1 分钟后合盖睡眠，开盖恢复设置。" : "全部结束 1 分钟后，合盖睡眠，开盖恢复设置。").font(.callout).foregroundStyle(.secondary)
                    } else {
                        Label(model.unlimited ? "未跟踪任务，请手动结束" : (model.fallback ? "跟踪中断，按时限结束" : "按设定时长结束"),systemImage:"clock")
                    }
                    if model.plugged { Label("断开电源后结束",systemImage:"powerplug") }
                }.labelStyle(.titleAndIcon).frame(maxWidth:.infinity,alignment:.leading).padding(20).background(.background.opacity(0.65),in:RoundedRectangle(cornerRadius:18))
            } else {
                HStack {
                    Text("时间上限").fontWeight(.medium)
                    Spacer()
                    Picker("时间上限",selection:$model.hours) {
                        ForEach([1,4,8,12],id:\.self) { Text("\($0) 小时").tag($0) }
                        Text("∞").tag(0).accessibilityLabel("不限时")
                    }.labelsHidden().pickerStyle(.segmented).frame(width:304)
                }.padding(.bottom,15)
                VStack(spacing:0) {
                    row("laptopcomputer","合盖后继续运行","需管理员授权，合盖时请保持通风",$model.lid)
                    Divider().padding(.leading,35)
                    row("terminal","跟踪 AI 任务",model.unlimited ? "完成 1 分钟后，合盖睡眠，开盖恢复" : "全部结束 1 分钟后，合盖时睡眠",Binding(get:{ model.tracking },set:{ model.option("codex",$0) }))
                    Divider().padding(.leading,35)
                    row("powerplug","仅接电时运行",model.plugged ? "拔掉电源后停止" : "拔电后继续运行，电量降至 20% 时停止",Binding(get:{ model.plugged },set:{ model.option("requireAC",$0) }))
                }.padding(.horizontal,15).padding(.vertical,3).background(.background.opacity(0.75),in:RoundedRectangle(cornerRadius:18))
            }
            Spacer(minLength:12)
            if !model.note.isEmpty {
                Text(model.note).font(.callout).multilineTextAlignment(.center).foregroundStyle(model.note.hasPrefix("已结束") ? Color.secondary : .orange).fixedSize(horizontal:false,vertical:true)
            } else {
                Label(model.unlimited ? "过热时停止 · 放入包中前请先结束运行" : "系统过热或使用电池且电量 ≤ 20% 时停止",systemImage:"shield.checkered").font(.callout).foregroundStyle(.secondary)
            }
            Button(action:model.perform) {
                Text(model.running ? "结束并恢复睡眠设置" : "保持唤醒").font(.headline).frame(maxWidth:.infinity).frame(height:28)
            }.buttonStyle(WakeButton(running:model.running))
                .disabled(model.stopping || model.scanning).padding(.top,14)
        }.padding(.horizontal,26).padding(.bottom,24).padding(.top,12)
        .frame(width:426,height:520)
        .onChange(of:model.hours) { _,_ in
            if !model.running { if let app = model.keeper { app.message = "待机"; model.refresh(app) } }
        }
        .overlay(alignment:.topTrailing) {
            Menu {
                Button("设置与任务历史…") { model.keeper?.showSettings() }.keyboardShortcut(",")
                Button("恢复推荐组合") {
                    model.lid = true
                    model.hours = 0
                    model.keeper?.unlimitedAC = true
                    model.option("codex",true)
                }.disabled(model.running || model.scanning)
                Divider()
                Button("退出 Taskpresso") { NSApp.terminate(nil) }.keyboardShortcut("q")
            } label: { Image(systemName:"ellipsis.circle").font(.title2) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel("更多操作").padding(16)
        }
        .background(RadialGradient(colors:[tint.opacity(scheme == .dark ? 0.22 : 0.12),.clear],center:.top,startRadius:0,endRadius:300))
        .background(Color(nsColor:.windowBackgroundColor))
    }
}

final class Panel: NSWindow {
    let model = Display()
    init(_ app:Keeper) {
        super.init(contentRect:NSRect(x:0,y:0,width:426,height:520),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
        title = "Taskpresso"
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        model.keeper = app
        contentView = NSHostingView(rootView:Controls(model:model))
        center()
    }
    func refresh() { if let app = model.keeper { model.refresh(app) } }
}
