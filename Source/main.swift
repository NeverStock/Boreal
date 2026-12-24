// SPDX-License-Identifier: GPL-3.0-only
import Cocoa


@MainActor final class Delegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate, NSToolbarDelegate {
    private var window: NSWindow!
    private var preferences:NSWindow?
    private var sheet:NSWindow?
    private let modelID=NSToolbarItem.Identifier("Boreal.Model")
    private let settingsID=NSToolbarItem.Identifier("Boreal.Settings")
    #if BOREAL_PANEL
    private var channel:WindowLink?
    private var serial:UInt64=0
    private var ack:UInt64=0
    private var options:WindowOptions?
    private var renderPending=false
    private var lastVisibility:(Bool,Bool)?
    private var closing=false
    #else
    private let updates=UpdateSchedule()
    private lazy var host=PanelHost(monitor)
    private let menuBar = MenuBarItem()
    private var reportedHiddenWarning = false
    #endif
    private let monitor = Monitor()
    private var tr:Strings {monitor.strings}
    private let quick = NSMenu()
    private let preview = CommandLine.arguments.contains("--preview")
    func applicationDidFinishLaunching(_ notification: Notification) {
        #if BOREAL_PANEL
        guard let channel=WindowLink(STDIN_FILENO) else {exit(64)}
        self.channel=channel
        monitor.languageChanged = { [weak self] in self?.updateLanguage() }
        monitor.send = { [weak self] in self?.send($0) }
        channel.disconnected={ NSApp.terminate(nil) }
        channel.receivedBatch={ [weak self] in
            guard let self,self.renderPending else {return}
            self.renderPending=false
            self.refreshForms()
        }
        channel.receive={ [weak self] data in
            guard let self,let state=WindowLink.decode(WindowState.self,data),state.ack<=self.serial,
                  let options=state.resolvedOptions(self.options,acknowledged:self.ack) else {return false}
            self.options=options
            self.ack=state.ack
            self.monitor.accept(state,options:options,pending:self.serial>1 && state.ack<self.serial)
            // Apply every packet. Paint the last complete state in this read
            // unless a command, warning or thermal limit needs immediate UI.
            let alert:Bool
            switch self.monitor.throttle.reading.state {
            case .cpuLimit,.gpuLimit,.thermal,.likely,.slowdown:alert=true
            default:alert=false
            }
            self.renderPending = !alert && state.note==nil && state.action==nil && state.options==nil
            if !self.renderPending {self.refreshForms()}
            if let action=state.action {self.display(action)}
            return true
        }
        installMainMenu()
        send(.ready)
        #else
        if !preview, let bundle = Bundle.main.bundleIdentifier,
           let other = NSRunningApplication.runningApplications(withBundleIdentifier: bundle)
            .first(where: {$0.processIdentifier != getpid() && $0.executableURL?.lastPathComponent=="Boreal"}) {
            other.activate(options: [])
            NSApp.terminate(nil)
            return
        }
        AppTheme.saved.apply()
        installMainMenu()
        monitor.languageChanged = { [weak self] in self?.updateLanguage() }
        if !preview {
            host.fallback = { [weak self] in self?.display($0) }
            host.quit = {NSApp.terminate(nil)}
            monitor.throttle.changed = { [weak self] in self?.host.changed(); self?.refreshForms() }
            updates.check={ [weak self] in self?.requestUpdate(false) }
            monitor.manualCheck={ [weak self] in self?.requestUpdate(true) }
            monitor.rescheduleUpdates={ [weak self] in self?.updates.schedule($0) }
            updates.schedule(monitor.updateChecks)
            quick.delegate=self
            monitor.changed = { [weak self] in self?.refresh() }
            refresh()
        }
        monitor.begin()
        if preview {
            monitor.changed = { [weak self] in self?.refreshForms() }
            makePanel()
            window.setFrameOrigin(NSPoint(x:-10000,y:-10000))
            window.orderBack(nil)
            DispatchQueue.main.asyncAfter(deadline:.now()+2.2) { [self] in
                guard let view=window.contentView?.superview else {quit();return}
                print("Boreal preview:",view.bounds)
                if let rep=view.bitmapImageRepForCachingDisplay(in:view.bounds) {
                    view.cacheDisplay(in:view.bounds,to:rep)
                    let bytes=rep.representation(using:.png,properties:[:])
                    try? bytes?.write(to:URL(fileURLWithPath:CommandLine.arguments.last!))
                }
                quit()
            }
        } else if !CommandLine.arguments.contains("--login") {
            show()
        }
        #endif
    }
    #if BOREAL_PANEL
    private func send(_ value:WindowCommand) {
        guard !closing else {return}
        serial+=1
        channel?.post(Request(version:WindowLink.version,sequence:serial,command:value))
    }
    #endif
    private func updateLanguage() {
        installMainMenu()
        preferences?.title=tr.appSettings
        window?.toolbar?.items.filter {$0.itemIdentifier==settingsID}.forEach(configureSettings)
    }
    private func installMainMenu() {
        let main = NSMenu()
        let top = main.addItem(withTitle:"Boreal",action:nil,keyEquivalent:"")
        let appMenu = NSMenu()
        appMenu.addItem(withTitle:tr.open,action:#selector(show),keyEquivalent:"1").target=self
        appMenu.addItem(withTitle:tr.settings+"…",action:#selector(showSettings),keyEquivalent:",").target=self
        appMenu.addItem(withTitle:tr.updates.check,action:#selector(checkNow),keyEquivalent:"").target=self
        appMenu.addItem(withTitle:tr.close,action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle:tr.quit,action:#selector(quit),keyEquivalent:"q").target=self
        top.submenu=appMenu
        NSApp.mainMenu=main
    }
    func toolbarDefaultItemIdentifiers(_ toolbar:NSToolbar)->[NSToolbarItem.Identifier] {
        [modelID,.flexibleSpace,settingsID]
    }
    func toolbarAllowedItemIdentifiers(_ toolbar:NSToolbar)->[NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }
    private func configureSettings(_ item:NSToolbarItem) {
        item.label=tr.settings
        item.toolTip=tr.appSettings+" (⌘,)"
        item.image=NSImage(systemSymbolName:"gearshape",accessibilityDescription:tr.settings)
        item.target=self
        item.action=#selector(showSettings)
    }
    func toolbar(_ toolbar:NSToolbar,itemForItemIdentifier id:NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag:Bool)->NSToolbarItem? {
        if id==modelID {
            let caption=MacCaption.current
            let field=NSTextField(labelWithString:caption.title)
            field.font = .systemFont(ofSize:NSFont.smallSystemFontSize)
            field.textColor = .secondaryLabelColor
            field.toolTip=caption.detail
            field.sizeToFit()
            let item=NSToolbarItem(itemIdentifier:id)
            item.label=caption.title
            item.toolTip=caption.detail
            item.view=field
            item.isBordered=false
            return item
        }
        guard id==settingsID else {return nil}
        let item=NSToolbarItem(itemIdentifier:id)
        configureSettings(item)
        return item
    }
    private func form(_ w:NSWindow?)->NativeForm? {(w?.contentView as? FormViewport)?.form}
    private func refreshForms() {
        (form(window) as? Panel)?.sync()
        (form(preferences) as? Preferences)?.sync()
        if let editor=form(sheet) as? CurveEditor {
            if monitor.monitoring || monitor.testing || monitor.unconfirmedRelease {endEditor()}
            else {editor.sync()}
        }
    }
    private func mount(_ content:NativeForm,in w:NSWindow) {
        w.isReleasedWhenClosed=false
        w.contentView=FormViewport(content)
        w.delegate=self
        content.heightChanged={ [weak self,weak w] _ in
            if let w {self?.resize(w)}
        }
        resize(w)
    }
    private func showEditor() {
        guard let window,sheet==nil,!monitor.monitoring,!monitor.testing,!monitor.unconfirmedRelease else {return}
        let editor=CurveEditor(monitor)
        let w=NSWindow(contentRect:editor.frame,styleMask:[.titled,.fullSizeContentView],backing:.buffered,defer:false)
        w.titleVisibility = .hidden
        w.titlebarAppearsTransparent=true
        editor.finish={ [weak self] in self?.endEditor() }
        sheet=w
        mount(editor,in:w)
        window.beginSheet(w,completionHandler:nil)
    }
    private func endEditor() {
        guard let w=sheet else {return}
        sheet=nil
        (form(w) as? CurveEditor)?.finish=nil
        w.delegate=nil
        w.sheetParent?.endSheet(w)
        w.orderOut(nil)
        w.contentView=nil
        (form(window) as? Panel)?.sync()
    }
    private func openPreferences() {
        if preferences==nil {
            let view=Preferences(monitor)
            let w=NSWindow(contentRect:view.frame,styleMask:[.titled,.closable],backing:.buffered,defer:false)
            w.title=tr.appSettings
            preferences=w
            mount(view,in:w)
            w.center()
            #if BOREAL_PANEL
            send(.preferences(true))
            #endif
        }
        NSApp.activate(ignoringOtherApps:true)
        preferences?.makeKeyAndOrderFront(nil)
    }
    private func makePanel() {
        let curve=preview && CommandLine.arguments.contains("--curve") && !monitor.monitoring
        let content:NativeForm
        if curve {content=CurveEditor(monitor)}
        else {
            let panel=Panel(monitor)
            panel.editCurve={ [weak self] in self?.showEditor() }
            content=panel
        }
        let w=NSWindow(contentRect:content.frame,styleMask:[.titled,.closable,.miniaturizable],
                       backing:.buffered,defer:false)
        window=w
        w.title=curve ? tr.curve:"Boreal"
        w.isReleasedWhenClosed=false
        if !curve {
            let toolbar=NSToolbar(identifier:"Boreal")
            toolbar.delegate=self
            toolbar.displayMode = .iconOnly
            w.toolbarStyle = .unified
            w.toolbar=toolbar
        }
        mount(content,in:w)
        w.center()
    }
    private func resize(_ w:NSWindow) {
        guard let view=w.contentView as? FormViewport else {return}
        var f=w.frame
        let visible=w.screen?.visibleFrame ?? NSScreen.main?.visibleFrame
        let chrome=f.height-view.frame.height
        var available=visible?.height ?? .greatestFiniteMagnitude
        if w===sheet,let window,let visible {
            available=min(available,max(240,window.frame.maxY-visible.minY-55))
        }
        let height=min(ceil(view.form.frame.height)+chrome,available)
        view.fitContent(height-chrome)
        guard abs(f.height-height)>0.5 else {return}
        f.origin.y+=f.height-height
        f.size.height=height
        if let visible,!preview {f.origin.y=max(f.origin.y,visible.minY)}
        w.setFrame(f,display:true,animate:false)
    }
    func windowDidChangeScreen(_ notification:Notification) {
        if let w=notification.object as? NSWindow {resize(w)}
    }
    func windowWillClose(_ notification:Notification) {
        guard let closing=notification.object as? NSWindow else {return}
        if closing===sheet {endEditor();return}
        if closing===preferences {
            preferences=nil
            #if BOREAL_PANEL
            send(.preferences(false))
            #endif
        }
        else if closing===window {
            #if BOREAL_PANEL
            lastVisibility=nil
            send(.visible(false,occluded:false))
            #else
            monitor.visibility(false)
            #endif
            endEditor()
            (form(closing) as? Panel)?.detach()
            window=nil
            closing.toolbar?.delegate=nil
            closing.toolbar=nil
        }
        closing.delegate=nil
        closing.contentView=nil
        #if BOREAL_PANEL
        if window==nil && preferences==nil && !self.closing {
            send(.closed)
            self.closing=true
            // Wait for EOF so edits queued just before closing reach the owner.
            DispatchQueue.main.asyncAfter(deadline:.now()+1) {NSApp.terminate(nil)}
        }
        #endif
    }
    func windowDidChangeOcclusionState(_ notification:Notification) {
        guard let w=notification.object as? NSWindow,w===window,!preview else {return}
        let open=w.isVisible && !w.isMiniaturized
        #if BOREAL_PANEL
        let visible=open && w.occlusionState.contains(.visible)
        let value=(visible,open && !visible)
        if let lastVisibility,lastVisibility==value {return}
        lastVisibility=value
        send(.visible(value.0,occluded:value.1))
        #else
        monitor.visibility(open && w.occlusionState.contains(.visible),occluded:open)
        #endif
    }
    #if !BOREAL_PANEL
    @objc private func togglePower() {monitor.showPower.toggle()}
    func refresh() {
        refreshForms()
        menuBar.render(monitor,target:self,action:#selector(toggle))
        host.changed()

        // A failed handoff must remain visible even without a status item.
        // Bring the panel forward once per incident, without activating the app.
        if !monitor.unconfirmedRelease {
            reportedHiddenWarning=false
        } else if monitor.menuBarMode == .hidden && !monitor.covered && !reportedHiddenWarning {
            reportedHiddenWarning=true
            present(.warning)
        }
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(withTitle:tr.open,action:#selector(show),keyEquivalent:"").target=self
        if monitor.menuBarMode == .readings && (controlModel || monitor.watts != nil || monitor.showPower) {
            let powerItem=menu.addItem(withTitle:tr.showPower,action:#selector(togglePower),keyEquivalent:"")
            powerItem.target=self
            powerItem.state=monitor.showPower ? .on : .off
        }
        if controlModel {
            if monitor.testing {
                menu.addItem(withTitle:tr.endTest,action:#selector(endTest),keyEquivalent:"").target=self
            }
            if monitor.requested {
                menu.addItem(withTitle:tr.disableCooling,action:#selector(disarm),keyEquivalent:"").target=self
            } else if monitor.phase == .off && !monitor.testing {
                let start=menu.addItem(withTitle:tr.enableCooling,action:#selector(arm),keyEquivalent:"")
                start.target=self
                start.isEnabled=monitor.canArm
            }
        }
        menu.addItem(.separator())
        menu.addItem(withTitle:tr.settings+"…",action:#selector(showSettings),keyEquivalent:",").target=self
        menu.addItem(withTitle:tr.updates.check,action:#selector(checkNow),keyEquivalent:"").target=self
        menu.addItem(withTitle:tr.quit,action:#selector(quit),keyEquivalent:"q").target=self
    }
    private func requestUpdate(_ manual:Bool) {
        guard manual || (!monitor.unconfirmedRelease && !monitor.testing) else {return}
        guard let url=host.panelURL,updates.start(executable:url,manual:manual,language:tr,theme:AppTheme.saved) else {
            if manual {
                let alert=NSAlert()
                alert.messageText=tr.updates.failure
                alert.runModal()
            }
            return
        }
    }
    @objc func toggle() {
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            if let button = menuBar.item?.button { quick.popUp(positioning:nil,at:NSPoint(x:0,y:button.bounds.height+4),in:button) }
        } else {present(.toggle)}
    }
    @objc func arm() { if monitor.canArm {monitor.arm()} }
    @objc func endTest() {monitor.cancelTest()}
    @objc func disarm() { monitor.stop() }
    #endif
    @objc private func checkNow() {monitor.checkNow()}
    @objc func show() {present(.panel)}
    @objc private func showSettings() {present(.settings)}
    private func present(_ action:WindowAction) {
        #if BOREAL_PANEL
        display(action)
        #else
        if preview || window != nil || preferences != nil {display(action)}
        else {host.present(action)}
        #endif
    }
    private func display(_ action:WindowAction) {
        if action == .settings {openPreferences();return}
        if action == .toggle && window?.isKeyWindow == true && window?.isVisible == true {
            hidePanel()
            return
        }
        if window == nil { makePanel() }
        if window.isMiniaturized { window.deminiaturize(nil) }
        if action == .warning {window.orderFront(nil);return}
        NSApp.activate(ignoringOtherApps:true)
        window.makeKeyAndOrderFront(nil)
    }
    @objc func hidePanel() { window?.close() }
    @objc func quit() {
        #if BOREAL_PANEL
        send(.quit)
        #else
        NSApp.terminate(nil)
        #endif
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        show()
        return true
    }
    func applicationWillTerminate(_ notification: Notification) {
        #if BOREAL_PANEL
        channel?.disconnected=nil
        channel?.finish()
        #else
        updates.shutdown()
        host.detach()
        menuBar.remove()
        monitor.shutdown()
        #endif
    }
}

// Maintenance modes do not start the UI and never request manual fan control.
if geteuid()==0 || geteuid() != getuid() {exit(1)}
#if BOREAL_PANEL
guard getppid()>1 else {exit(64)}
if CommandLine.arguments.dropFirst()==["--updates"] {
    MainActor.assumeIsolated {UpdateWindow.run()}
    exit(0)
}
guard CommandLine.arguments.dropFirst()==["--panel"] else {exit(64)}
#else
let action=CommandLine.arguments.dropFirst().first
let maintenance=["--register-service","--unregister-service","--service-status","--show-settings",
                 "--verify-service","--enable-login","--disable-login","--check-hardware"]
if CommandLine.arguments.dropFirst().contains(where:maintenance.contains) && CommandLine.arguments.count != 2 {
    exit(64)
}
if action == "--check-hardware" {
    guard LoginItem.checkHardware() else {print("Monitoring only. Control profile unavailable or fans busy.");exit(1)}
    print("Verified fan profile in automatic mode. No control commands issued.")
    exit(0)
}
if let action=action,
   ["--register-service", "--unregister-service", "--service-status", "--show-settings"].contains(action) {
    exit(LoginItem.manage(action))
}
if action == "--verify-service" {
    guard controlModel else {exit(1)}
    var l=Link(fd:-1)
    let status=openSession(&l)
    let release=releaseSession(&l)
    print("service=\(status) release=\(release)")
    exit(status==65 && release==81 ? 0:1)
}
if action == "--enable-login" {
    do {try LoginItem.set(true);exit(0)}
    catch {print("Login item error",error);exit(1)}
}
if action == "--disable-login" {
    do {try LoginItem.set(false);exit(0)} catch {exit(1)}
}
#endif
let app=NSApplication.shared
let delegate=MainActor.assumeIsolated {Delegate()}
app.delegate=delegate
app.setActivationPolicy(.accessory)
app.run()
