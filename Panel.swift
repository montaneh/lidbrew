import SwiftUI
import Cocoa

enum LidState {
    case ready, wait, rest

    var title: String {
        switch self {
        case .ready: return L("可以合盖了", "Safe to close the lid")
        case .wait: return L("请暂时不要合盖", "Keep the lid open")
        case .rest: return L("暂无任务，可以合盖休息", "No tasks. Safe to close.")
        }
    }
    var icon: String {
        switch self {
        case .ready: return "checkmark.circle.fill"
        case .wait: return "exclamationmark.triangle.fill"
        case .rest: return "moon.fill"
        }
    }
    var color: Color {
        switch self {
        case .ready: return .green
        case .wait: return .orange
        case .rest: return .secondary
        }
    }
}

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
    @Published var onlineActive = false
    @Published var onlinePaused = false
    @Published var changingPower = false
    @Published var autoRequiresPower = true
    @Published var grace: Date?
    @Published var fallback = false
    @Published var progress = 0.0
    @Published var now = Date()
    @Published var scanning = false
    @Published var lidConfirmed = false
    @Published var changingLid = false
    @Published var lidFailed = false
    @Published var lidInstalled = Authorization.installed
    @Published var authorizing = false
    @Published var sleepNeedsCheck = true
    @Published var uncertainTasks = false
    func refresh(_ app: Keeper) {
        temperature = app.temperature
        power = app.readPower()
        running = app.process != nil
        stopping = app.stopping
        lidConfirmed = app.lidConfirmed && app.process?.isRunning == true && app.lidProcess?.isRunning == true
        changingLid = app.changingLid
        lidFailed = app.lidFailed
        lidInstalled = app.lidInstalled
        authorizing = app.setupLid || app.configuringLid
        sleepNeedsCheck = app.sleepNeedsCheck
        uncertainTasks = app.monitor.sessions.contains(where: \.pending)
            || !app.monitor.desktop.hasCurrentReadings || app.monitor.desktop.pending
        end = app.deadline
        tracking = app.tracking
        plugged = (running ? app.unlimited : unlimited) ? app.unlimitedAC : app.timedAC
        count = app.tasks?.count
        detected = app.detected
        automaticSession = app.automaticSession
        onlineActive = app.onlineActive
        onlinePaused = app.onlinePaused
        changingPower = app.changingPower
        autoRequiresPower = app.unlimitedAC
        clients = Set(app.monitor.sessions.filter { !$0.active.isEmpty }.map(\.source) + app.monitor.desktop.active.map(\.title)).sorted().joined(separator:" · ")
        grace = onlineActive ? nil : app.tasks?.idleSince?.addingTimeInterval(60)
        fallback = app.fallback
        now = Date()
        if running {
            if !automaticSession { manualSelection = nil }
            else if manualSelection == nil { manualSelection = (hours,lid) }
            lid = app.marker != nil && !app.releasingLid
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
    func guidance(automatic:Bool, autoLid:Bool) -> (state:LidState, detail:String) {
        if changingPower { return (.wait, L("正在切换供电设置，请保持开盖。","Changing power settings. Keep the lid open.")) }
        if stopping { return (.wait, L("正在恢复睡眠设置，请稍候。", "Restoring sleep settings. Please wait.")) }
        if scanning { return (.wait, L("正在检查运行条件…", "Checking your settings…")) }
        if authorizing { return (.wait, L("请完成系统授权，暂时保持开盖。","Finish authorization with the lid open.")) }
        if changingLid { return (.wait, lid
            ? L("正在确认合盖守护，请保持开盖。","Checking closed-lid protection. Keep the lid open.")
            : L("正在关闭合盖守护，开盖运行不受影响。","Turning off closed-lid protection. Keep the lid open.")) }
        if running {
            if lidFailed { return (.wait, L("合盖守护未开启。请保持开盖，可以熄屏。","Closed-lid protection failed. Leave the lid open.")) }
            guard let end, end > now else {
                return (.wait, end == nil
                    ? L("正在确认合盖权限，请完成系统授权。", "Waiting for approval. Check for a system prompt.")
                    : L("守护时间已到，正在恢复睡眠设置。", "Time’s up. Restoring sleep settings."))
            }
            if lid && !lidConfirmed {
                return (.wait, L("暂时无法确认合盖守护是否生效。", "Closed-lid protection isn’t confirmed."))
            }
            if onlineActive {
                return lid
                    ? (.ready, L("Mac 保持唤醒，可以锁屏或熄屏。", "Your Mac stays awake. You can lock it or turn off the display."))
                    : (.wait, L("合盖守护已关闭。可以锁屏或熄屏。", "Closed-lid protection is off. You can lock or turn off the display."))
            }
            if fallback || (count != nil && uncertainTasks) {
                return (.wait, L("暂时无法确认任务状态，请检查客户端。", "Can’t verify task status. Check your AI apps."))
            }
            if count == 0 {
                guard grace != nil else { return (.wait, L("正在确认任务是否结束…", "Checking whether tasks have ended…")) }
                return (.rest, L("任务已结束。若有新任务，守护会继续。", "Tasks finished. New work cancels the countdown."))
            }
            guard lid else {
                return (.wait, L("合盖守护已关闭。\n可以熄屏，睡眠会暂停本地任务。", "Closed-lid protection is off. You can turn off the display. Sleep pauses local work."))
            }
            if automatic != automaticSession {
                return (.ready, L("本次守护仍有效。新模式将在结束后生效。", "Protection is active. The new mode applies next time."))
            }
            return (.ready, timing(end))
        }
        if sleepNeedsCheck { return (.wait, L("尚未确认 Mac 已恢复正常睡眠。", "Normal sleep settings aren’t confirmed yet.")) }
        if !automatic && !tracking {
            return (.wait, L("任务跟踪已关闭。如需合盖运行，请先手动启动。", "Tracking is off. Start protection before closing the lid."))
        }
        guard let detected, !uncertainTasks else {
            return (.wait, L("暂时无法确认任务状态，请检查客户端。", "Can’t verify task status. Check your AI apps."))
        }
        let needsPower = (automatic ? autoRequiresPower : plugged) && power?.ac == false
        if detected == 0 {
            if needsPower {
                return (.rest, L("下次守护前，请给 Mac 充电或关闭「仅充电时运行」。", "Plug in or turn off “Power adapter only” for your next task."))
            }
            if !automatic { return (.rest, L("下次有任务时，请点「手动启动」。", "For your next task, choose Start manually.")) }
            return (.rest, autoLid && lidInstalled
                ? L("Mac 可以正常睡眠。下次检测到任务时自动守护。", "Your Mac can sleep. Protection starts with your next task.")
                : L("下次任务将仅在开盖时受保护。", "Your next task will need the lid open."))
        }
        if needsPower {
            return (.wait, L("请给 Mac 充电，或关闭「仅充电时运行」。", "Plug in or turn off “Power adapter only”."))
        }
        if automatic {
            return (.wait, L("有 \(detected) 个任务未受保护。切换到手动守护，点「手动启动」。", "Tasks detected: \(detected). Switch to Manual and start protection."))
        }
        return (.wait, lid
            ? L("检测到 \(detected) 个任务，请点「手动启动」。", "Tasks detected: \(detected). Choose Start manually.")
            : L("请开启「合盖后继续运行」，再点「手动启动」。", "Enable closed-lid use, then choose Start manually."))
    }

    private func timing(_ end:Date) -> String {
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
    @AppStorage("stayOnline") var stayOnline = true
    @Environment(\.colorScheme) var scheme
    var accent:Color { scheme == .dark ? .mint : Color(red:0.13,green:0.52,blue:0.48) }
    var blocked:Bool { !model.running && (automatic ? model.autoRequiresPower : model.plugged) && model.power?.ac == false }
    func option(_ icon:String,_ title:String,_ hint:String,_ value:Binding<Bool>,height:CGFloat = 61) -> some View {
        Toggle(isOn:value) {
            HStack(spacing:12) {
                Image(systemName:icon).font(.system(size:16,weight:.medium)).foregroundStyle(accent)
                    .frame(width:34,height:34).background(Brew.green.opacity(0.09),in:Circle())
                VStack(alignment:.leading,spacing:4) {
                    Text(title).font(.system(size:14,weight:.medium))
                    Text(hint).font(.system(size:12)).foregroundStyle(.secondary)
                }
            }
        }.toggleStyle(BrewSwitch()).frame(height:height)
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
                    model.keeper?.setStayOnline(true)
                }.disabled(model.running || model.scanning)
                Divider()
                Button(L("仅在菜单栏运行", "Keep in Menu Bar Only")) { model.keeper?.menuBarOnly() }
                Button(L("退出 LidBrew", "Quit LidBrew")) { NSApp.terminate(nil) }.keyboardShortcut("q")
            } label: { Image(systemName:"ellipsis").frame(width:26,height:30) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().accessibilityLabel(L("更多操作", "More options"))
        }
    }
    var hero:some View {
        let advice = model.guidance(automatic:automatic,autoLid:autoLid)
        let compact = model.running && model.automaticSession && automatic
        let diameter:CGFloat = compact ? 116 : 140
        return HStack(spacing:12) {
            VStack(alignment:.leading,spacing:9) {
                HStack(spacing:6) {
                    Text(model.running ? (model.stopping ? L("正在结束", "Stopping") : model.end == nil ? L("准备中", "Starting") : model.onlineActive ? L("随时在线","Stay online") : (model.automaticSession ? L("自动守护中","Automatic") : L("手动守护中","Manual"))) : automatic ? L("自动守护", "Auto") : L("手动模式", "Manual"))
                    if let power = model.power {
                        Text("·")
                        Text(power.ac ? L("充电器供电", "Plugged in") : L("电池 ", "Battery ") + (power.percent.map{"\($0)%"} ?? L("供电", "power")))
                    }
                }.font(.system(size:12,weight:.medium)).foregroundStyle(.secondary)
                HStack(spacing:7) {
                    Image(systemName:advice.state.icon).font(.system(size:21,weight:.medium))
                        .foregroundStyle(advice.state.color).accessibilityHidden(true)
                    Text(advice.state.title)
                        .font(.system(size:27,weight:.semibold)).minimumScaleFactor(0.72).lineLimit(1)
                        .accessibilityAddTraits(.isHeader)
                }
                Text(advice.detail).font(.system(size:13)).foregroundStyle(.secondary)
                    .fixedSize(horizontal:false,vertical:true).lineSpacing(3)
            }.frame(maxWidth:.infinity,alignment:.leading)
            ZStack {
                Frost(radius:74)
                Circle().stroke(advice.state.color.opacity(0.46),style:StrokeStyle(lineWidth:4,dash:[1,5])).padding(6)
                if model.running && !model.unlimited {
                    Circle().trim(from:0,to:model.progress).stroke(accent,style:StrokeStyle(lineWidth:4,lineCap:.round)).rotationEffect(.degrees(-90)).padding(6)
                }
                Brew.mark(diameter * 0.8)
            }.frame(width:diameter,height:diameter)
        }.frame(height:compact ? 128 : 148)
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
    var onlineHint:String {
        if model.onlinePaused { return L("已暂停，重新开启即可恢复","Paused. Toggle off and on to resume.") }
        if !stayOnline { return L("关闭时，仅在有任务时保持唤醒","Off. Stay awake only during tasks.") }
        if model.autoRequiresPower && model.power?.ac == false {
            return L("正在使用电池，充电后自动待命","On battery. Standby starts on power.")
        }
        return L("即使没有 AI 任务也保持唤醒","Stay awake even without AI tasks")
    }
    var onlineOption:some View {
        option("bolt.circle",L("随时在线","Stay online"),onlineHint,
               Binding(get:{ stayOnline },set:{ model.keeper?.setStayOnline($0) }),
               height:model.running ? 50 : 61)
            .disabled(model.scanning || model.stopping)
    }
    var automaticPower:some View {
        option("powerplug",L("仅充电时运行","Power adapter only"),
               model.autoRequiresPower
                ? L("关闭后可使用电池，电量降至 20% 时停止","Turn off to run on battery down to 20%")
                : L("允许使用电池，电量降至 20% 时停止","Battery allowed. Stops at 20%."),
               Binding(get:{model.autoRequiresPower},set:{model.keeper?.setAutomaticPower($0)}),
               height:model.running ? 50 : 61)
            .disabled(model.scanning || model.stopping || model.changingLid || model.authorizing || (model.running && model.end == nil))
    }
    var lidOption:some View {
        let isAuto = model.running ? model.automaticSession : automatic
        let on = model.running || !isAuto ? model.lid : autoLid && model.lidInstalled
        let hint: String
        if model.authorizing {
            hint = L("请完成管理员授权","Finish administrator approval")
        } else if model.changingLid {
            hint = on ? L("正在开启，请保持开盖","Turning on. Keep the lid open.") : L("正在关闭，开盖守护继续","Turning off. Open-lid protection continues.")
        } else if model.lidFailed {
            hint = L("开启失败，点此重试","Couldn’t turn on. Click to retry.")
        } else if model.running && model.lidConfirmed {
            hint = L("合盖守护已生效","Closed-lid protection is active")
        } else if isAuto && !model.lidInstalled {
            hint = L("开启时需一次管理员授权","Turn on to authorize once as an administrator")
        } else if on {
            hint = !model.lidInstalled ? L("启动时需要管理员授权","Administrator approval needed at start")
                : L("看到「可以合盖了」后再合盖","Wait for the all-clear before closing")
        } else {
            hint = L("合盖后 Mac 仍会睡眠","Closing the lid puts your Mac to sleep")
        }
        return option("laptopcomputer",L("合盖后继续运行","Keep awake with lid closed"),hint,
                      Binding(get:{ on },set:{ enabled in
                          if model.running { model.keeper?.setSessionLid(enabled) }
                          else if automatic { model.keeper?.setAutomaticLid(enabled) }
                          else { model.lid = enabled }
                      }),height:model.running ? 50 : 61)
            .disabled(model.scanning || model.stopping || model.changingLid || model.authorizing)
    }
    var automaticOptions:some View {
        VStack(spacing:0) {
            lidOption
            Divider().padding(.leading,46)
            onlineOption
            Divider().padding(.leading,46)
            automaticPower
            Divider().padding(.leading,46)
            HStack(spacing:12) {
                Image(systemName:"terminal").foregroundStyle(accent).frame(width:34,height:34).background(Brew.green.opacity(0.09),in:Circle())
                VStack(alignment:.leading,spacing:4) {
                    Text(L("自动跟踪 AI 任务","Automatic task tracking")).font(.system(size:14,weight:.medium))
                    Text(stayOnline && !model.onlinePaused ? L("随时在线时，任务结束后继续待命","Stay online keeps your Mac awake after tasks") : L("全部结束 1 分钟后恢复睡眠设置","Restore sleep settings 1 min after tasks finish")).font(.system(size:12)).foregroundStyle(.secondary)
                }
                Spacer()
            }.frame(height:61)
        }.padding(.horizontal,17).padding(.vertical,3).soft()
    }
    var choices:some View {
        VStack(spacing:13) {
            duration
            VStack(spacing:0) {
                lidOption
                Divider().padding(.leading,46)
                option("terminal",L("跟踪 AI 任务", "Track AI tasks"),model.tracking ? L("全部结束 1 分钟后，合盖睡眠，开盖恢复", "One minute after tasks finish, sleep if closed") : model.unlimited ? L("需手动结束保持唤醒", "Stop manually when you’re done") : L("到达时间上限后停止", "Stops at the time limit"),Binding(get:{model.tracking},set:{model.option("codex",$0)}))
                Divider().padding(.leading,46)
                option("powerplug",L("仅充电时运行", "Power adapter only"),model.plugged ? L("拔掉电源后停止", "Stops when unplugged") : L("电池供电时，电量降至 20% 即停止", "Stops at 20% when running on battery"),Binding(get:{model.plugged},set:{model.option("requireAC",$0)}))
            }.padding(.horizontal,17).padding(.vertical,3).soft()
        }.disabled(model.scanning)
    }
    var sessionHint:String {
        switch model.guidance(automatic:automatic,autoLid:autoLid).state {
        case .ready: return L("合盖前请锁屏，保持通风", "Lock the screen and keep the vents clear.")
        case .wait: return L("请保持开盖，以免任务中断", "Keep the lid open to avoid interrupting work.")
        case .rest: return L("装包前请确认 Mac 已睡眠", "Check that your Mac is asleep before packing.")
        }
    }
    var session:some View {
        VStack(alignment:.leading,spacing:7) {
            VStack(spacing:0) {
                lidOption
                if automatic && model.automaticSession {
                    Divider().padding(.leading,46)
                    onlineOption
                    Divider().padding(.leading,46)
                    automaticPower
                }
            }
            Divider()
            if model.onlineActive {
                if model.stopping || model.end == nil || (model.lid && !model.lidConfirmed) {
                    Text(model.changingPower ? L("正在切换供电设置…","Changing power settings…") : model.stopping ? L("正在结束唤醒…","Stopping…") : L("正在确认守护状态…","Checking protection…")).font(.title)
                } else if let n = model.count, n > 0 {
                    Text(L("正在跟踪 \(n) 个 AI 任务", "Active AI tasks: \(n)")).font(.title)
                    if !model.clients.isEmpty { Text(model.clients).font(.callout).foregroundStyle(.secondary).lineLimit(1) }
                    Text(L("任务结束后，Mac 仍会保持唤醒。","Your Mac stays awake after tasks finish."))
                } else {
                    Text(L("Mac 正在待命","Your Mac is standing by")).font(.title)
                    Text(L("保持网络连接和 Codex 运行，方便从手机连接。","Keep Codex open and your Mac connected to the internet for phone access."))
                }
            } else if let grace = model.grace {
                Text(L("\(max(0,Int(ceil(grace.timeIntervalSince(model.now))))) 秒后结束唤醒", "Stopping in \(max(0,Int(ceil(grace.timeIntervalSince(model.now)))))s")).font(.title).monospacedDigit()
                Text(L("合盖时请求睡眠，开盖时恢复正常设置。", "Your Mac will sleep only if the lid is closed."))
            } else if let n = model.count {
                Text(L("正在跟踪 \(n) 个 AI 任务", "Active AI tasks: \(n)")).font(.title)
                if !model.clients.isEmpty { Text(model.clients).font(.callout).foregroundStyle(.secondary).lineLimit(1).help(model.clients) }
                Text(L("全部结束 1 分钟后，合盖睡眠，开盖恢复设置。", "One minute after all tasks finish, your Mac will sleep if the lid is closed."))
            } else {
                Text(model.fallback ? L("跟踪中断，按时限结束", "Tracking lost · Stops at the time limit") : model.unlimited ? L("手动结束", "Stop manually") : L("按时限结束", "Stops at the time limit")).font(.title)
            }
            Divider()
            if !automatic || !model.automaticSession {
                Label(model.plugged ? L("拔电后停止", "Stops when unplugged") : L("电池供电降至 20% 时停止", "Stops at 20% on battery"),systemImage:"bolt")
            }
            Label(sessionHint,systemImage:"laptopcomputer")
        }.frame(maxWidth:.infinity,minHeight:222,alignment:.leading).padding(.horizontal,17).padding(.vertical,7).soft()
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
                Label(L("运行时请勿装包，装包前请确认 Mac 已睡眠", "Keep your Mac out of its bag until it’s asleep."),systemImage:"shield").foregroundStyle(.secondary).font(.callout)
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
        }.padding(.horizontal,24).padding(.top,4).padding(.bottom,22).frame(width:464,height:604)
        .background(BrewSurface())
        .environment(\.locale,language == "system" ? AppLanguage.locale : Locale(identifier:language))
        .onChange(of:automatic) { _,_ in
            guard let app = model.keeper else { return }
            if !model.running { app.message = L("待机","Idle") }
            app.tick()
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
        super.init(contentRect:NSRect(x:0,y:0,width:464,height:604),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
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
