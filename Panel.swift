import SwiftUI
import Cocoa

final class Display: ObservableObject {
    weak var keeper: Keeper?
    @Published var temperature:Double?
    @Published var power:Power?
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
        temperature = app.temperature
        power = Power.current()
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
        if !running { return "让 Mac 保持清醒" }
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


enum Brew {
    static let logo = Bundle.main.url(forResource:"LidBrew",withExtension:"png").flatMap(NSImage.init(contentsOf:)) ?? NSApp.applicationIconImage!
    static let green = Color(red:0.17,green:0.52,blue:0.42)
    static let ink = Color(red:0.09,green:0.15,blue:0.14)
    static func mark(_ size:CGFloat) -> some View {
        Image(nsImage:logo).resizable().interpolation(.high).scaledToFit().frame(width:size,height:size)
            .shadow(color:.black.opacity(0.14),radius:size*0.045,y:size*0.035).accessibilityLabel("LidBrew")
    }
}
struct BrewSurface: View {
    @Environment(\.colorScheme) var scheme
    var body:some View {
        let dark = scheme == .dark
        ZStack {
            (dark ? Color(red:0.095,green:0.125,blue:0.123) : Color(red:0.958,green:0.956,blue:0.939))
            RadialGradient(colors:[Color(red:0.40,green:0.83,blue:0.71).opacity(dark ? 0.28 : 0.5),.clear],center:UnitPoint(x:0.82,y:0.17),startRadius:3,endRadius:236)
            RadialGradient(colors:[Color.orange.opacity(dark ? 0.10 : 0.16),.clear],center:UnitPoint(x:0.02,y:0.92),startRadius:0,endRadius:210)
        }.ignoresSafeArea()
    }
}
extension View {
    func soft(_ radius:CGFloat = 20) -> some View {
        let shape = RoundedRectangle(cornerRadius:radius,style:.continuous)
        return background(.thinMaterial,in:shape)
            .overlay(shape.stroke(.white.opacity(0.4),lineWidth:0.8).allowsHitTesting(false))
            .shadow(color:Brew.ink.opacity(0.055),radius:9,y:4)
    }
}

struct WakeButton: ButtonStyle {
    let running: Bool
    @Environment(\.isEnabled) var enabled
    @Environment(\.colorScheme) var scheme
    func makeBody(configuration:Configuration) -> some View {
        let dark = scheme == .dark
        configuration.label.frame(height:44)
            .foregroundStyle(running ? Color.primary : dark ? Brew.ink : .white)
            .background(running ? Color.primary.opacity(0.08) : dark ? Color(red:0.69,green:0.93,blue:0.83) : Brew.ink,in:Capsule())
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.55)
            .contentShape(Capsule())
    }
}

struct BrewSwitch: ToggleStyle {
    func makeBody(configuration:Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Spacer(minLength:6)
                Capsule().fill(configuration.isOn ? Brew.green : Color.secondary.opacity(0.29))
                    .frame(width:38,height:23)
                    .overlay(alignment:configuration.isOn ? .trailing : .leading) {
                        Circle().fill(.white).frame(width:19,height:19).shadow(color:.black.opacity(0.15),radius:1,y:1).padding(2)
                    }
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn:configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}

struct Controls: View {
    @ObservedObject var model: Display
    @AppStorage("automatic") var automatic = false
    @Environment(\.colorScheme) var scheme
    var accent:Color { scheme == .dark ? .mint : Color(red:0.09,green:0.37,blue:0.29) }
    var blocked:Bool { !model.running && model.plugged && model.power?.ac == false }
    var summary:String {
        if model.running || model.scanning { return model.detail }
        if blocked { return "请接电，或关闭下方「仅接电运行」" }
        if model.tracking { return "先启动 AI 任务，再点「开始运行」" }
        return model.lid ? "启动后，合上屏幕也能继续工作" : "允许屏幕熄灭，使用时请保持开盖"
    }
    func option(_ icon:String,_ title:String,_ hint:String,_ value:Binding<Bool>) -> some View {
        Toggle(isOn:value) {
            HStack(spacing:12) {
                Image(systemName:icon).font(.system(size:16,weight:.medium)).foregroundStyle(accent)
                    .frame(width:34,height:34).background(Brew.green.opacity(0.09),in:Circle())
                VStack(alignment:.leading,spacing:4) {
                    Text(title).font(.system(size:14,weight:.medium))
                    Text(hint).font(.system(size:12)).foregroundStyle(.secondary)
                }
            }
        }.toggleStyle(BrewSwitch()).frame(height:61)
    }
    var header:some View {
        HStack(spacing:12) {
            Text("LidBrew").font(.system(size:21,weight:.bold,design:.rounded)).tracking(-0.6)
            Spacer()
            if let t = model.temperature {
                Label(String(format:"%.0f°",t),systemImage:"thermometer.medium").font(.system(size:12,weight:.medium)).monospacedDigit()
                    .help("芯片传感器最高温度（℃）")
            }
            Button { model.keeper?.showSettings() } label: {
                Image(systemName:"slider.horizontal.3").frame(width:32,height:32).soft(16)
            }.buttonStyle(.plain).keyboardShortcut(",").help("设置与任务历史").accessibilityLabel("设置与任务历史")
            Menu {
                Button("设置与任务历史…") { model.keeper?.showSettings() }
                Button("恢复推荐组合") {
                    model.lid = true
                    model.hours = 0
                    model.keeper?.unlimitedAC = true
                    model.option("codex",true)
                }.disabled(model.running || model.scanning)
                Divider()
                Button("退出 LidBrew") { NSApp.terminate(nil) }.keyboardShortcut("q")
            } label: { Image(systemName:"ellipsis").frame(width:26,height:30) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().accessibilityLabel("更多操作")
        }
    }
    var hero:some View {
        HStack(spacing:0) {
            VStack(alignment:.leading,spacing:9) {
                HStack(spacing:6) {
                    Circle().fill(model.running && model.end != nil ? Brew.green : Color.orange).frame(width:7,height:7)
                    Text(model.running ? (model.stopping ? "正在结束" : model.end == nil ? "准备中" : "唤醒中") : automatic ? "自动守护" : "待机")
                    if let power = model.power {
                        Text("·")
                        Text(power.ac ? "已接电" : "电池 " + (power.percent.map{"\($0)%"} ?? "供电"))
                    }
                }.font(.system(size:12,weight:.medium)).foregroundStyle(.secondary)
                Text(model.running && model.end == nil && !model.stopping ? "请先授权" : model.title)
                    .font(.system(size:29,weight:.semibold)).minimumScaleFactor(0.7).lineLimit(1)
                Text(summary).font(.system(size:13)).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true).lineSpacing(3)
            }.frame(maxWidth:.infinity,alignment:.leading)
            ZStack {
                Circle().fill(.white.opacity(0.13)).overlay(Circle().stroke(.white.opacity(0.5)))
                Circle().stroke(accent.opacity(0.45),style:StrokeStyle(lineWidth:4,dash:[1,5])).padding(6)
                if model.running && !model.unlimited {
                    Circle().trim(from:0,to:model.progress).stroke(accent,style:StrokeStyle(lineWidth:4,lineCap:.round)).rotationEffect(.degrees(-90)).padding(6)
                }
                Brew.mark(119)
            }.frame(width:148,height:148)
        }.frame(height:163)
    }
    var duration:some View {
        HStack(spacing:10) {
            Text("时间上限").fontWeight(.medium)
            HStack(spacing:1) {
                ForEach([1,4,8,12,0],id:\.self) { h in
                    Button { model.hours = h } label: {
                        Text(h == 0 ? "不限时" : "\(h) 小时").font(.system(size:12,weight:h == model.hours ? .semibold : .regular))
                            .frame(maxWidth:.infinity).frame(height:31)
                            .foregroundStyle(model.hours == h ? Color.white : .primary)
                            .background(h == model.hours ? Brew.green : Color.clear,in:Capsule())
                    }.buttonStyle(.plain).accessibilityAddTraits(h == model.hours ? .isSelected : [])
                }
            }.padding(4).background(Color.primary.opacity(0.055),in:Capsule())
        }
    }
    var choices:some View {
        VStack(spacing:13) {
            duration
            VStack(spacing:0) {
                option("laptopcomputer","合盖后继续运行",model.lid ? (Authorization.installed ? "已授权，可在启动后合盖" : "启动时需要管理员授权") : "合盖后 Mac 仍会睡眠",$model.lid)
                Divider().padding(.leading,46)
                option("terminal","跟踪 AI 任务",model.tracking ? "全部结束 1 分钟后，合盖睡眠，开盖恢复" : model.unlimited ? "需手动结束保持唤醒" : "到达时间上限后停止",Binding(get:{model.tracking},set:{model.option("codex",$0)}))
                Divider().padding(.leading,46)
                option("powerplug","仅接电运行",model.plugged ? "拔掉电源后停止" : "电池供电时，电量降至 20% 即停止",Binding(get:{model.plugged},set:{model.option("requireAC",$0)}))
            }.padding(.horizontal,17).padding(.vertical,3).soft()
        }.disabled(model.scanning)
    }
    var session:some View {
        VStack(alignment:.leading,spacing:15) {
            Label("当前任务",systemImage:"terminal").foregroundStyle(.secondary)
            if let grace = model.grace {
                Text("\(max(0,Int(ceil(grace.timeIntervalSince(model.now))))) 秒后结束唤醒").font(.title).monospacedDigit()
                Text("合盖时请求睡眠，开盖时恢复正常设置。")
            } else if let n = model.count {
                Text("正在跟踪 \(n) 个 AI 任务").font(.title)
                Text("全部结束 1 分钟后，合盖睡眠，开盖恢复设置。")
            } else {
                Text(model.fallback ? "跟踪中断，按时限结束" : model.unlimited ? "手动结束" : "按时限结束").font(.title)
            }
            Divider()
            Label(model.plugged ? "拔电后停止" : "电池供电降至 20% 时停止",systemImage:"bolt")
            Label(model.lid ? "合盖前请锁屏，保持通风" : "允许屏幕熄灭，请勿合盖",systemImage:"laptopcomputer")
        }.frame(maxWidth:.infinity,minHeight:202,alignment:.leading).padding(20).soft()
    }
    var body:some View {
        VStack(spacing:0) {
            header
            hero
            if model.running { session } else { choices }
            Spacer(minLength:4)
            if !model.note.isEmpty && !blocked {
                Text(model.note).lineLimit(2).multilineTextAlignment(.center).font(.callout)
            } else {
                Label("过热时自动停止，装包前请先结束运行",systemImage:"shield").foregroundStyle(.secondary).font(.callout)
            }
            Button(action:model.perform) {
                Label(model.running ? "结束唤醒" : model.scanning ? "正在准备…" : "开始运行",systemImage:model.running ? "stop.fill" : "cup.and.saucer.fill")
                    .font(.system(size:15,weight:.semibold)).frame(maxWidth:.infinity)
            }.buttonStyle(WakeButton(running:false)).disabled(model.stopping || model.scanning || blocked).padding(.top,14)
        }.padding(.horizontal,24).padding(.top,4).padding(.bottom,22).frame(width:464,height:577)
        .background(BrewSurface())
        .onChange(of:model.lid) { _,_ in
            if !model.running { model.note = ""; model.keeper?.message = "待机" }
        }
        .onChange(of:model.hours) { _,_ in
            if !model.running, let app = model.keeper { app.message = "待机"; model.refresh(app) }
        }
    }
}

final class Panel: NSWindow {
    let model = Display()
    init(_ app:Keeper) {
        super.init(contentRect:NSRect(x:0,y:0,width:464,height:577),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
        title = "LidBrew"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        model.keeper = app
        contentView = NSHostingView(rootView:Controls(model:model))
        center()
    }
    func refresh() { if let app = model.keeper { model.refresh(app) } }
}
