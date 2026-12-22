// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import QuartzCore

/// This standalone test target supplies both Reduce Motion settings without
/// changing the user's accessibility preferences or relying on the CI image.
/// Keep the real notification names but post only to a local test center.
final class NSWorkspace {
    static let shared = NSWorkspace()
    let notificationCenter = NotificationCenter()
    var accessibilityDisplayShouldReduceMotion = false
    static let accessibilityDisplayOptionsDidChangeNotification = AppKit.NSWorkspace.accessibilityDisplayOptionsDidChangeNotification
    static let screensDidSleepNotification = AppKit.NSWorkspace.screensDidSleepNotification
    static let screensDidWakeNotification = AppKit.NSWorkspace.screensDidWakeNotification
    static let willSleepNotification = AppKit.NSWorkspace.willSleepNotification
    static let didWakeNotification = AppKit.NSWorkspace.didWakeNotification
    static let sessionDidResignActiveNotification = AppKit.NSWorkspace.sessionDidResignActiveNotification
    static let sessionDidBecomeActiveNotification = AppKit.NSWorkspace.sessionDidBecomeActiveNotification
}

/// Mock the state of a borderless, never ordered-on-screen test window.
/// The production NSView, notification subscriptions and animation layers
/// are used unmodified. No sensors, controller or real power changes.
@MainActor final class TestWindow:NSWindow {
    var shown=false
    var covered=false
    var mini=false
    override var isVisible:Bool {shown}
    override var isMiniaturized:Bool {mini}
    override var occlusionState:NSWindow.OcclusionState {covered ? [] : [.visible]}
}

@main enum DisplayChecks {
    @MainActor static func main() {
        _=NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        func require(_ ok:Bool,_ message:String) {
            if !ok {print("FAIL: "+message);exit(1)}
        }
        let mac=MacCaption.current
        print("Detected:",mac.title,mac.detail)
        if mac.detail.contains("Mac17,9") {require(mac.title=="MacBook Pro M5 Pro","model and chip on this Mac")}
        require(MacCaption(product:"MacBook Air (13-inch, M4)",chip:"Apple M4",model:"Mac16,12").title=="MacBook Air M4","Air")
        require(MacCaption(product:"Mac mini",chip:"Apple M4 Pro",model:nil).title=="Mac mini M4 Pro","mini")
        require(MacCaption(product:nil,chip:nil,model:"Mac99,1").title=="Mac99,1","model identifier fallback")
        require(MacCaption(product:"MacBook Pro M4",chip:"Apple M4",model:nil).title=="MacBook Pro M4","no duplicate chip")
        require(MacCaption(product:nil,chip:nil,model:nil).title=="Mac","no invented model")
        require(MacCaption(product:nil,chip:"Intel(R) Core(TM) i7",model:"MacBookPro16,1").title=="MacBook Pro Intel","Intel fallback")
        print("PASS: hardware caption, distinct machines, missing details and deduplication")

        let w=TestWindow(contentRect:NSRect(x:0,y:0,width:100,height:80),styleMask:[.borderless],backing:.buffered,defer:false)
        w.contentView!.wantsLayer=true
        var motion=RotorMotion()
        let layer=CALayer()
        w.contentView!.layer!.addSublayer(layer)
        let now=CACurrentMediaTime()
        func animation(_ target:CALayer)->CABasicAnimation? {target.animation(forKey:RotorMotion.key) as? CABasicAnimation}
        motion.update(layer,rpm:2400,visible:true,now:now)
        require(animation(layer)?.duration==2,"2400 RPM period")
        let phase=motion.angle(at:now+0.50)
        motion.update(layer,rpm:4800,visible:true,now:now+0.50)
        require(animation(layer)?.duration==1 && abs(phase + .pi/2)<0.0001,"4800 RPM period")
        require(abs((animation(layer)?.fromValue as? Double ?? 1)-phase)<0.0001,"phase is continuous")
        motion.update(layer,rpm:4807,visible:true,now:now+0.6)
        require(animation(layer)?.duration==1,"small RPM jitter leaves animation intact")
        motion.update(layer,rpm:7826,visible:true,now:now+0.7)
        require(abs((animation(layer)?.duration ?? 0)*7826-4800)<0.01,"maximum")
        motion.update(layer,rpm:7826,visible:false,now:now+0.8)
        require(animation(layer)==nil && motion.angle(at:now+1)==motion.angle(at:now+20),"pause freezes angle")
        for v in [0,-1,Double.nan,Double.infinity] {
            motion.update(layer,rpm:2400,visible:true,now:now+1)
            motion.update(layer,rpm:v,visible:true,now:now+2)
            require(animation(layer)==nil,"stopped or invalid RPM")
        }
        print("PASS: speed, no phase jump, jitter threshold, stop, lost data and maximum")
        let l=RotorView(frame:NSRect(x:0,y:0,width:28,height:28))
        let r=RotorView(frame:NSRect(x:30,y:0,width:28,height:28))
        w.contentView!.addSubview(l)
        w.contentView!.addSubview(r)
        l.configure(rpm:2400,color:.green)
        r.configure(rpm:4800,color:.blue)
        let ll=l.layer!.sublayers!.first!,rr=r.layer!.sublayers!.first!
        func running()->Bool {animation(ll)?.duration==2 && animation(rr)?.duration==1}
        func stopped()->Bool {animation(ll)==nil && animation(rr)==nil}
        let nc=NotificationCenter.default
        func event(_ name:Notification.Name) {nc.post(name:name,object:w)}
        require(stopped(),"no animation before window opens")
        w.shown=true
        event(NSWindow.didChangeOcclusionStateNotification)
        print("Host Reduce Motion:", AppKit.NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              "hidden:", NSApp.isHidden, l.isHiddenOrHasHiddenAncestor, r.isHiddenOrHasHiddenAncestor)
        require(running(),"independent speeds")
        let ws=NSWorkspace.shared.notificationCenter
        for reduced in [true,false] {
            NSWorkspace.shared.accessibilityDisplayShouldReduceMotion=reduced
            ws.post(name:NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,object:nil)
            require(reduced ? stopped() : running(),"live Reduce Motion change")
        }
        print("PASS: Reduce Motion stops both layers and restores independent speeds")
        event(NSWindow.willBeginSheetNotification)
        require(stopped(),"curve sheet")
        event(NSWindow.didEndSheetNotification)
        require(running(),"curve sheet dismissed")
        r.configure(rpm:0,color:.blue)
        require(animation(rr)==nil && animation(ll)?.duration==2,"one stopped fan")
        r.configure(rpm:4800,color:.blue)
        w.covered=true
        event(NSWindow.didChangeOcclusionStateNotification)
        require(stopped(),"covered window")
        w.covered=false
        event(NSWindow.didChangeOcclusionStateNotification)
        require(running(),"uncovered window")
        event(NSWindow.willMiniaturizeNotification)
        require(stopped(),"minimize")
        w.mini=true
        event(NSWindow.didChangeOcclusionStateNotification)
        require(stopped(),"minimized")
        w.mini=false
        event(NSWindow.didDeminiaturizeNotification)
        require(running(),"restore")
        print("PASS: two native layers, one idle fan, occlusion, minimize and restore")
        let status=RotorView(frame:NSRect(x:0,y:30,width:22,height:22))
        status.menuSymbol=NSImage(systemSymbolName:"fanblades",accessibilityDescription:nil)!
        w.contentView!.addSubview(status)
        let blades=status.layer!.sublayers!.first!
        status.configure(rpm:2400,color:.labelColor)
        require(animation(blades)?.duration==4 && blades.contents != nil,"small status rotor")
        status.configure(rpm:4800,color:.labelColor)
        require(animation(blades)?.duration==2,"tachometer drives visual speed")
        let initial=animation(blades)!.beginTime
        status.configure(rpm:4810,color:.labelColor)
        require(animation(blades)?.beginTime==initial,"ignore status tachometer jitter")
        for reduced in [true,false] {
            NSWorkspace.shared.accessibilityDisplayShouldReduceMotion=reduced
            ws.post(name:NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,object:nil)
            require((animation(blades)==nil)==reduced,"status respects Reduce Motion")
        }
        w.covered=true
        event(NSWindow.didChangeOcclusionStateNotification)
        require(animation(blades)==nil,"hidden status item")
        w.covered=false
        event(NSWindow.didChangeOcclusionStateNotification)
        require(animation(blades) != nil,"visible status item")
        print("PASS: status rotor speed, jitter, visibility and live Reduce Motion")
        ws.post(name:NSWorkspace.screensDidSleepNotification,object:nil)
        require(stopped() && animation(blades)==nil,"display sleep")
        ws.post(name:NSWorkspace.willSleepNotification,object:nil)
        ws.post(name:NSWorkspace.screensDidWakeNotification,object:nil)
        require(stopped(),"display wakes during system sleep")
        ws.post(name:NSWorkspace.didWakeNotification,object:nil)
        require(running() && animation(blades) != nil,"awake")
        ws.post(name:NSWorkspace.sessionDidResignActiveNotification,object:nil)
        require(stopped() && animation(blades)==nil,"inactive user")
        ws.post(name:NSWorkspace.sessionDidBecomeActiveNotification,object:nil)
        require(running() && animation(blades) != nil,"active user")
        status.removeFromSuperview()
        require(animation(blades)==nil,"status detached")
        event(NSWindow.willCloseNotification)
        require(stopped(),"window close")
        l.removeFromSuperview()
        r.removeFromSuperview()
        event(NSWindow.didChangeOcclusionStateNotification)
        require(stopped(),"detached")
        print("PASS: display and system sleep, session changes, close and detach")
    }
}
