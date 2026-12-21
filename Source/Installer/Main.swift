// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import SwiftUI

@main @MainActor
final class InstallerApp:NSObject,NSApplicationDelegate,NSWindowDelegate {
    private var window:NSWindow!
    private var wizard:Wizard!
    static func main() {
        guard getuid() != 0 && getuid()==geteuid() else {exit(1)}
        if Array(CommandLine.arguments.dropFirst())==["--inspect"] {
            do {try Setup().inspect();exit(0)} catch {print("Integrity check failed.",error);exit(1)}
        }
        let app=NSApplication.shared
        let delegate=InstallerApp()
        app.delegate=delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) {app.run()}
    }
    func applicationDidFinishLaunching(_ notification:Notification) {
        #if SETUP_PREVIEW
        let args=CommandLine.arguments
        let active=args.contains("--system")
        let inv=Inventory(eligible:!args.contains("--intel"),userApp:false,systemApp:active,previous:false,version:active ? "2.13":nil)
        let simulated=UserDefaults(suiteName:"local.boreal.test."+UUID().uuidString)!
        let tag=args.dropFirst().first ?? "en"
        wizard=Wizard(inv,defaults:simulated,preferred:[tag])
        if args.contains("--error") { wizard.problem = .backup }
        if args.contains("--permission") { wizard.outcome = .approvedLater }
        NSApp.appearance=NSAppearance(named:args.contains("--dark") ? .darkAqua:.aqua)
        #else
        wizard=Wizard(.detect())
        #endif
        let main=NSMenu(),item=NSMenuItem()
        main.addItem(item)
        let menu=NSMenu()
        let quit=menu.addItem(withTitle:wizard.t(.quitInstaller),action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        wizard.languageChanged = { [weak wizard,weak quit] in
            guard let wizard=wizard else {return}
            quit?.title=wizard.t(.quitInstaller)
        }
        #if !SETUP_PREVIEW
        NotificationCenter.default.addObserver(self,selector:#selector(checkLocale(_:)),
            name:NSLocale.currentLocaleDidChangeNotification,object:nil)
        #endif
        item.submenu=menu
        NSApp.mainMenu=main
        let host=NSHostingView(rootView:WizardView(model:wizard))
        window=NSWindow(contentRect:NSRect(x:0,y:0,width:540,height:wizard.inventory.systemApp || !wizard.inventory.eligible ? 394:420),
            styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
        window.title="Boreal Installer"
        window.isReleasedWhenClosed=false
        window.delegate=self
        window.contentView=host
        #if SETUP_PREVIEW
        window.setFrameOrigin(NSPoint(x:-10000,y:-10000))
        window.orderBack(nil)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
            guard let frame=host.superview else {exit(1)}
            frame.layoutSubtreeIfNeeded()
            guard let rep=frame.bitmapImageRepForCachingDisplay(in:frame.bounds) else {exit(1)}
            frame.cacheDisplay(in:frame.bounds,to:rep)
            try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:args.last!))
            NSApp.terminate(nil)
        }
        #else
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
        #endif
    }
    #if !SETUP_PREVIEW
    @objc private func checkLocale(_ notification:Notification) { wizard?.refreshLanguage() }
    func applicationDidBecomeActive(_ notification:Notification) { wizard?.refreshLanguage() }
    #endif
    func windowShouldClose(_ sender:NSWindow)->Bool { !wizard.busy }
    func applicationShouldTerminate(_ sender:NSApplication)->NSApplication.TerminateReply {
        wizard?.busy==true ? .terminateCancel:.terminateNow
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool {true}
}
