import Cocoa

final class Panel: NSWindow {
    let summary = NSTextField(wrappingLabelWithString: "")
    let duration = NSPopUpButton()
    var checks = [NSButton]()
    let startButton = NSButton()
    let stopButton = NSButton()
    weak var keeper: Keeper?
    init(_ app: Keeper) {
        super.init(contentRect: NSRect(x:0,y:0,width:430,height:326), styleMask:[.titled,.closable,.miniaturizable], backing:.buffered,defer:false)
        keeper = app
        title = "LidKeeper"
        isReleasedWhenClosed = false
        func add(_ view: NSView,_ y:Int,_ h:Int,_ x:Int = 24,_ w:Int = 382) {
            view.frame = NSRect(x:x,y:y,width:w,height:h)
            contentView?.addSubview(view)
        }
        summary.font = .systemFont(ofSize:16,weight:.semibold)
        add(summary,257,46)
        for (index,item) in app.options.enumerated() {
            let button = NSButton(checkboxWithTitle:item.title,target:self,action:#selector(change(_:)))
            button.tag = index
            checks.append(button)
            add(button,225-index*30,24)
        }
        add(NSTextField(labelWithString:"高温及低电量保护始终开启。请放在通风的桌面上。"),158,23)
        duration.addItems(withTitles:app.starts.map { ($0.tag > 0 ? "合盖运行" : "开盖运行") + " · 最长 \(abs($0.tag)) 小时" })
        add(duration,109,32)
        startButton.title = "开始运行"
        startButton.target = self
        startButton.action = #selector(beginSession)
        stopButton.title = "结束并恢复睡眠"
        stopButton.target = app
        stopButton.action = #selector(Keeper.stop)
        for button in [startButton,stopButton] { button.bezelStyle = .rounded }
        add(startButton,62,34,20,190)
        add(stopButton,62,34,215,190)
        add(NSButton(title:"退出 LidKeeper",target:NSApp,action:#selector(NSApplication.terminate(_:))),16,32,215,190)
        center()
    }
    @objc func change(_ button: NSButton) {
        guard let app = keeper else { return }
        app.toggle(app.options[button.tag])
        refresh()
    }
    @objc func beginSession() {
        guard let app = keeper else { return }
        app.start(app.starts[duration.indexOfSelectedItem])
    }
    func refresh() {
        guard let app = keeper else { return }
        summary.stringValue = app.message
        for button in checks {
            button.state = app.options[button.tag].state
            button.isEnabled = app.process == nil
        }
        duration.isEnabled = app.process == nil
        startButton.isEnabled = app.process == nil
        stopButton.isEnabled = app.stopItem.isEnabled
    }
}
