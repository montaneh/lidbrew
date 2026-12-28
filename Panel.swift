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
    @Published var clients = ""
    @Published var count: Int?
    @Published var detected:Int?
    private var manualSelection:(Int,Bool)?
    @Published var automaticSession = false
    @Published var autoRequiresPower = true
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
        detected = app.detected
        automaticSession = app.automaticSession
        autoRequiresPower = app.unlimitedAC
        clients = Set(app.monitor.sessions.filter { !$0.active.isEmpty }.map(\.source) + app.monitor.desktop.active.map(\.title)).sorted().joined(separator:" · ")
        grace = app.tasks?.idleSince?.addingTimeInterval(60)
        fallback = app.fallback
        now = Date()
        if running {
            if !automaticSession { manualSelection = nil }
            else if manualSelection == nil { manualSelection = (hours,lid) }
            lid = app.marker != nil
            hours = app.duration / 3600
            progress = max(0,min(1,(end?.timeIntervalSince(now) ?? 0)/Double(max(1,app.duration))))
            note = ""
        } else {
            if let prior = manualSelection {
                manualSelection = nil
                hours = prior.0
                lid = prior.1
                plugged = unlimited ? app.unlimitedAC : app.timedAC
            }
            note = app.message.hasPrefix(L("待机", "Idle")) ? "" : app.message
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
        app.message = L("待机", "Idle")
        refresh(app)
    }
    var title: String {
        if stopping { return L("正在恢复睡眠设置", "Restoring sleep") }
        if scanning { return L("正在准备", "Getting ready") }
        if !running { return L("让 Mac 保持清醒", "Keep Mac awake") }
        if end == nil { return L("等待授权，请勿合盖", "Waiting for approval") }
        if grace != nil { return L("任务已结束", "Tasks finished") }
        return lid ? L("可以合盖了", "Safe to close the lid") : L("请保持开盖", "Keep the lid open")
    }
    var detail: String {
        if stopping { return L("请稍候，若有授权窗口请先取消。", "Cancel any pending authorization prompt.") }
        if scanning { return L("正在检查运行条件…", "Checking your settings…") }
        if !running { return lid ? L("屏幕熄灭后，任务也能继续运行。", "Tasks keep running with the display off.") : L("屏幕可以熄灭，合盖后 Mac 仍会睡眠。", "The display can turn off. Closing the lid still puts your Mac to sleep.") }
        guard let end else { return L("请在系统窗口中完成管理员授权。", "Approve the system prompt before closing the lid.") }
        if grace != nil { return L("若有新任务，守护将继续。","New tasks will keep your Mac awake.") }
        if unlimited { return plugged ? L("∞  不限时 · 拔掉电源后停止", "Unlimited · Stops when unplugged") : L("∞  不限时 · 电池供电降至 20% 时停止", "Unlimited · Stops at 20% on battery") }
        let minutes = max(0,Int(ceil(end.timeIntervalSince(now)/60)))
        let left = minutes >= 60 ? L("\(minutes / 60) 小时", "\(minutes / 60)h") + (minutes % 60 == 0 ? "" : L(" \(minutes % 60) 分钟", " \(minutes % 60)m")) : L("\(minutes) 分钟", "\(minutes)m")
        return L("剩余 " + left + " · " + AppLanguage.time(end) + " 结束", left + " left · Ends " + AppLanguage.time(end))
    }
}


enum Brew {
    static let logo = Bundle.main.url(forResource:"LidBrew",withExtension:"png").flatMap(NSImage.init(contentsOf:)) ?? NSApp.applicationIconImage!
    static let green = Color(red:0.32,green:0.78,blue:0.68)
    static let ink = Color(red:0.15,green:0.20,blue:0.24)
    static let mint = Color(red:0.58,green:0.90,blue:0.79)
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
            (dark ? Color(red:0.095,green:0.125,blue:0.123) : Color(red:0.969,green:0.968,blue:0.956))
            RadialGradient(colors:[Color(red:0.53,green:0.95,blue:0.84).opacity(dark ? 0.32 : 0.55),.clear],center:UnitPoint(x:0.82,y:0.17),startRadius:3,endRadius:236)
            RadialGradient(colors:[Color.orange.opacity(dark ? 0.10 : 0.16),.clear],center:UnitPoint(x:0.02,y:0.92),startRadius:0,endRadius:210)
            if !dark {
                RadialGradient(colors:[Color(red:0.54,green:0.88,blue:0.85).opacity(0.53),.clear],center:UnitPoint(x:0.04,y:0.65),startRadius:12,endRadius:175)
                RadialGradient(colors:[Color(red:1,green:0.74,blue:0.61).opacity(0.38),.clear],center:UnitPoint(x:0.96,y:0.56),startRadius:0,endRadius:148)
            }
        }.ignoresSafeArea()
    }
}
struct Frost: View {
    var radius:CGFloat
    var mint = false
    @Environment(\.colorScheme) var scheme
    @Environment(\.accessibilityReduceTransparency) var opaque
    var body:some View {
        let shape = RoundedRectangle(cornerRadius:radius,style:.continuous)
        let light = scheme == .light
        let base = light ? Color.white : Color(nsColor:.windowBackgroundColor)
        let edge = LinearGradient(colors:[.white.opacity(0.98),.white.opacity(0.22),.white.opacity(0.8)],startPoint:.topLeading,endPoint:.bottomTrailing)
        ZStack {
            if !opaque { shape.fill(.ultraThinMaterial).opacity(light ? 0.25 : 0.88) }
            shape.fill(base.opacity(opaque ? 1 : light ? 0.40 : 0.28))
            if mint {
                shape.fill(LinearGradient(colors:[Color(red:0.69,green:0.96,blue:0.85),Color(red:0.47,green:0.86,blue:0.80)],startPoint:.leading,endPoint:.trailing))
            }
            shape.fill(LinearGradient(colors:[.white.opacity(mint ? 0.46 : light ? 0.35 : 0.06),.clear,.black.opacity(mint ? 0.035 : 0.01)],startPoint:.top,endPoint:.bottom))
            shape.strokeBorder(edge,lineWidth:1.2).opacity(light || mint ? 1 : 0.33)
            shape.strokeBorder(.white.opacity(light || mint ? 0.75 : 0.1),lineWidth:2.5).blur(radius:2).clipShape(shape)
        }
        .shadow(color:(mint ? Brew.green : Brew.ink).opacity(mint ? 0.24 : 0.085),radius:mint ? 6 : 12,y:mint ? 4 : 7)
        .shadow(color:.white.opacity(light ? 0.75 : 0),radius:3,x:-2,y:-2)
        .allowsHitTesting(false)
    }
}
extension View {
    func soft(_ radius:CGFloat = 20) -> some View { background(Frost(radius:radius)) }
}

struct WakeButton: ButtonStyle {
    let running: Bool
    @Environment(\.isEnabled) var enabled
    @Environment(\.colorScheme) var scheme
    func makeBody(configuration:Configuration) -> some View {
        configuration.label.frame(height:44)
            .foregroundStyle(running ? Color.primary : Brew.ink)
            .background(Frost(radius:22,mint:!running))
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
                    .overlay(Capsule().strokeBorder(.white.opacity(0.48)))
                    .overlay(Capsule().fill(LinearGradient(colors:[.white.opacity(0.28),.clear],startPoint:.top,endPoint:.bottom)))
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
    @AppStorage("interfaceLanguage") var language = "system"
    @AppStorage("automatic") var automatic = true
    @AppStorage("autoLid") var autoLid = false
    @Environment(\.colorScheme) var scheme
    var accent:Color { scheme == .dark ? .mint : Color(red:0.13,green:0.52,blue:0.48) }
    var blocked:Bool { !model.running && (automatic ? model.autoRequiresPower : model.plugged) && model.power?.ac == false }
    var summary:String {
        if model.running && model.end != nil && !model.stopping && automatic != model.automaticSession {
            return L("本次守护继续运行，新模式将在结束后生效。","This session continues. The new mode applies when it ends.")
        }
        if model.running || model.scanning { return model.detail }
        if blocked { return L("请接电，或关闭下方「仅接电运行」", "Plug in or turn off “Power adapter only” below.") }
        if automatic {
            if let n = model.detected, n > 0 {
                return L("已检测到 \(n) 个任务。切换到手动守护可立即启动。","\(n) task(s) detected. Switch to Manual to start now.")
            }
            return autoLid && Authorization.installed
                ? L("检测到任务时自动保持唤醒。请等到「可以合盖了」再合盖。","Protection starts with a task. Wait for the all-clear before closing the lid.")
                : L("检测到 AI 任务时自动保持唤醒。请保持开盖。","AI tasks keep your Mac awake automatically. Keep the lid open.")
        }
        if let n = model.detected, n > 0, model.tracking {
            return L("已检测到 \(n) 个 AI 任务，可手动启动。","\(n) AI task(s) detected. Start manually to keep your Mac awake.")
        }
        if !model.tracking { return L("手动启动后无需 AI 任务，按所选时限保持唤醒。","Start manually without an AI task, using the selected time limit.") }
        return L("等待 AI 任务。关闭跟踪可立即启动。","Start manually when a task is detected, or turn off tracking to start now.")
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
                    .help(L("芯片传感器最高温度（℃）", "Highest chip sensor reading (°C)"))
            }
            Button { model.keeper?.showSettings() } label: {
                Image(systemName:"slider.horizontal.3").frame(width:32,height:32).soft(16)
            }.buttonStyle(.plain).keyboardShortcut(",").help(L("设置与任务历史", "Settings & History")).accessibilityLabel(L("设置与任务历史", "Settings & History"))
            Menu {
                Button { model.keeper?.displaySleepNow() } label: {
                    Label(L("立即熄屏","Turn Display Off Now"),systemImage:"display")
                }
                Button { model.keeper?.sleepNow() } label: {
                    Label(L("立即睡眠","Sleep Now"),systemImage:"moon.fill")
                }.disabled(model.stopping || model.scanning || (model.running && model.end == nil))
                 .help(L("结束守护并让 Mac 睡眠，本地任务可能暂停。","Stop protection and sleep. Local tasks may pause."))
                Divider()
                Button(L("设置与任务历史…", "Settings & History…")) { model.keeper?.showSettings() }
                Button(language == "zh-Hans" || AppLanguage.code == "zh-Hans" ? "English" : "简体中文") {
                    language = AppLanguage.code == "zh-Hans" ? "en" : "zh-Hans"
                    model.keeper?.refreshLanguage()
                }
                Button(L("恢复推荐组合", "Restore recommended settings")) {
                    automatic = true
                    model.lid = true
                    model.hours = 0
                    model.keeper?.unlimitedAC = true
                    model.option("codex",true)
                }.disabled(model.running || model.scanning)
                Divider()
                Button(L("仅在菜单栏运行", "Keep in Menu Bar Only")) { model.keeper?.menuBarOnly() }
                Button(L("退出 LidBrew", "Quit LidBrew")) { NSApp.terminate(nil) }.keyboardShortcut("q")
            } label: { Image(systemName:"ellipsis").frame(width:26,height:30) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().accessibilityLabel(L("更多操作", "More options"))
        }
    }
    var hero:some View {
        HStack(spacing:0) {
            VStack(alignment:.leading,spacing:9) {
                HStack(spacing:6) {
                    Circle().fill(model.running && model.end != nil ? Brew.green : Color.orange).frame(width:7,height:7)
                    Text(model.running ? (model.stopping ? L("正在结束", "Stopping") : model.end == nil ? L("准备中", "Starting") : (model.automaticSession ? L("自动守护中","Automatic") : L("手动守护中","Manual"))) : automatic ? L("自动守护", "Auto") : L("手动模式", "Manual"))
                    if let power = model.power {
                        Text("·")
                        Text(power.ac ? L("已接电", "Plugged in") : L("电池 ", "Battery ") + (power.percent.map{"\($0)%"} ?? L("供电", "power")))
                    }
                }.font(.system(size:12,weight:.medium)).foregroundStyle(.secondary)
                Text(model.running && model.end == nil && !model.stopping ? L("请先授权", "Approve to start") : model.title)
                    .font(.system(size:29,weight:.semibold)).minimumScaleFactor(0.7).lineLimit(1)
                Text(summary).font(.system(size:13)).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true).lineSpacing(3)
            }.frame(maxWidth:.infinity,alignment:.leading)
            ZStack {
                Frost(radius:74)
                Circle().stroke(accent.opacity(0.45),style:StrokeStyle(lineWidth:4,dash:[1,5])).padding(6)
                if model.running && !model.unlimited {
                    Circle().trim(from:0,to:model.progress).stroke(accent,style:StrokeStyle(lineWidth:4,lineCap:.round)).rotationEffect(.degrees(-90)).padding(6)
                }
                Brew.mark(119)
            }.frame(width:148,height:148)
        }.frame(height:148)
    }
    var duration:some View {
        HStack(spacing:10) {
            Text(L("时间上限", "Time limit")).fontWeight(.medium)
            HStack(spacing:1) {
                ForEach([1,4,8,12,0],id:\.self) { h in
                    Button { model.hours = h } label: {
                        Text(h == 0 ? L("不限时", "Unlimited") : L("\(h) 小时", "\(h) hr")).font(.system(size:12,weight:h == model.hours ? .semibold : .regular))
                            .frame(maxWidth:.infinity).frame(height:31)
                            .foregroundStyle(model.hours == h ? Brew.ink : .primary)
                            .background { if h == model.hours { Frost(radius:16,mint:true) } }
                    }.buttonStyle(.plain).accessibilityAddTraits(h == model.hours ? .isSelected : [])
                }
            }.padding(4).soft(20)
        }
    }
    var modePicker:some View {
        Picker(L("守护模式","Protection mode"),selection:$automatic) {
            Text(L("自动守护","Automatic")).tag(true)
            Text(L("手动守护","Manual")).tag(false)
        }.pickerStyle(.segmented).labelsHidden().controlSize(.large)
            .disabled(model.scanning || model.stopping)
            .padding(.bottom,12)
    }
    var automaticOptions:some View {
        VStack(spacing:0) {
            HStack(spacing:12) {
                Image(systemName:"terminal").foregroundStyle(accent).frame(width:34,height:34).background(Brew.green.opacity(0.09),in:Circle())
                VStack(alignment:.leading,spacing:4) {
                    Text(L("自动跟踪 AI 任务","Automatic task tracking")).font(.system(size:14,weight:.medium))
                    Text(L("全部结束 1 分钟后恢复睡眠设置","Restore sleep settings 1 min after tasks finish")).font(.system(size:12)).foregroundStyle(.secondary)
                }
                Spacer()
            }.frame(height:61)
            Divider().padding(.leading,46)
            option("laptopcomputer",L("合盖后继续运行","Keep awake with lid closed"),
                   !Authorization.installed ? L("请先在设置中完成一次授权","Set up one-time authorization in Settings") :
                    autoLid ? L("请等待「可以合盖了」提示","Wait for the all-clear before closing") : L("合盖后 Mac 仍会睡眠","Closing the lid puts your Mac to sleep"),
                   $autoLid).disabled(!Authorization.installed)
            Divider().padding(.leading,46)
            option("powerplug",L("仅接电运行","Power adapter only"),
                   model.autoRequiresPower ? L("拔掉电源后停止","Stops when unplugged") : L("电池供电时，电量降至 20% 即停止","Stops at 20% when running on battery"),
                   Binding(get:{model.autoRequiresPower},set:{ value in
                       model.keeper?.unlimitedAC = value
                       model.autoRequiresPower = value
                   }))
        }.padding(.horizontal,17).padding(.vertical,3).soft()
    }
    var choices:some View {
        VStack(spacing:13) {
            duration
            VStack(spacing:0) {
                option("laptopcomputer",L("合盖后继续运行", "Keep awake with lid closed"),model.lid ? (Authorization.installed ? L("已授权，可在启动后合盖", "Authorized. Wait for the all-clear before closing.") : L("启动时需要管理员授权", "Requires administrator approval to start")) : L("合盖后 Mac 仍会睡眠", "Closing the lid puts your Mac to sleep"),$model.lid)
                Divider().padding(.leading,46)
                option("terminal",L("跟踪 AI 任务", "Track AI tasks"),model.tracking ? L("全部结束 1 分钟后，合盖睡眠，开盖恢复", "One minute after tasks finish, sleep if closed") : model.unlimited ? L("需手动结束保持唤醒", "Stop manually when you’re done") : L("到达时间上限后停止", "Stops at the time limit"),Binding(get:{model.tracking},set:{model.option("codex",$0)}))
                Divider().padding(.leading,46)
                option("powerplug",L("仅接电运行", "Power adapter only"),model.plugged ? L("拔掉电源后停止", "Stops when unplugged") : L("电池供电时，电量降至 20% 即停止", "Stops at 20% when running on battery"),Binding(get:{model.plugged},set:{model.option("requireAC",$0)}))
            }.padding(.horizontal,17).padding(.vertical,3).soft()
        }.disabled(model.scanning)
    }
    var session:some View {
        VStack(alignment:.leading,spacing:15) {
            Label(L("当前任务", "Current session"),systemImage:"terminal").foregroundStyle(.secondary)
            if let grace = model.grace {
                Text(L("\(max(0,Int(ceil(grace.timeIntervalSince(model.now))))) 秒后结束唤醒", "Stopping in \(max(0,Int(ceil(grace.timeIntervalSince(model.now)))))s")).font(.title).monospacedDigit()
                Text(L("合盖时请求睡眠，开盖时恢复正常设置。", "Your Mac will sleep only if the lid is closed."))
            } else if let n = model.count {
                Text(L("正在跟踪 \(n) 个 AI 任务", "Active AI tasks: \(n)")).font(.title)
                if !model.clients.isEmpty { Text(model.clients).font(.callout).foregroundStyle(.secondary).lineLimit(2) }
                Text(L("全部结束 1 分钟后，合盖睡眠，开盖恢复设置。", "One minute after all tasks finish, your Mac will sleep if the lid is closed."))
            } else {
                Text(model.fallback ? L("跟踪中断，按时限结束", "Tracking lost · Stops at the time limit") : model.unlimited ? L("手动结束", "Stop manually") : L("按时限结束", "Stops at the time limit")).font(.title)
            }
            Divider()
            Label(model.plugged ? L("拔电后停止", "Stops when unplugged") : L("电池供电降至 20% 时停止", "Stops at 20% on battery"),systemImage:"bolt")
            Label(model.lid ? L("合盖前请锁屏，保持通风", "Lock the screen and keep the vents clear.") : L("允许屏幕熄灭，请勿合盖", "The display can turn off. Keep the lid open."),systemImage:"laptopcomputer")
        }.frame(maxWidth:.infinity,minHeight:202,alignment:.leading).padding(20).soft()
    }
    var body:some View {
        VStack(spacing:0) {
            header
            hero
            modePicker
            if model.running { session } else if automatic { automaticOptions } else { choices }
            Spacer(minLength:4)
            if !model.note.isEmpty && !blocked {
                Text(model.note).lineLimit(2).multilineTextAlignment(.center).font(.callout)
            } else {
                Label(L("过热时自动停止，装包前请先结束运行", "Stops if too hot. Stop before packing your Mac."),systemImage:"shield").foregroundStyle(.secondary).font(.callout)
            }
            if automatic && !model.running {
                Button { model.keeper?.showSettings() } label: {
                    Label(L("守护设置与客户端","Settings & Apps"),systemImage:"slider.horizontal.3")
                        .font(.system(size:15,weight:.semibold)).frame(maxWidth:.infinity)
                }.buttonStyle(WakeButton(running:false)).padding(.top,14)
            } else {
            Button(action:model.perform) {
                Label(model.running ? L("结束唤醒", "Stop") : model.scanning ? L("正在准备…", "Preparing…") : L("手动启动", "Start manually"),systemImage:model.running ? "stop.fill" : "cup.and.saucer.fill")
                    .font(.system(size:15,weight:.semibold)).frame(maxWidth:.infinity)
            }.buttonStyle(WakeButton(running:false)).disabled(model.stopping || model.scanning || blocked).padding(.top,14)
            }
        }.padding(.horizontal,24).padding(.top,4).padding(.bottom,22).frame(width:464,height:577)
        .background(BrewSurface())
        .environment(\.locale,language == "system" ? AppLanguage.locale : Locale(identifier:language))
        .onChange(of:automatic) { _,_ in
            guard !model.running, let app = model.keeper else { return }
            app.message = L("待机","Idle")
            model.refresh(app)
        }
        .onChange(of:model.lid) { _,_ in
            if !model.running { model.note = ""; model.keeper?.message = L("待机", "Idle") }
        }
        .onChange(of:model.hours) { _,_ in
            if !model.running, let app = model.keeper { app.message = L("待机", "Idle"); model.refresh(app) }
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
        delegate = app
        model.keeper = app
        contentView = NSHostingView(rootView:Controls(model:model))
        center()
    }
    func refresh() { if let app = model.keeper { model.refresh(app) } }
}
