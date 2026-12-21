// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import QuartzCore

/// Mock only the state of a borderless, never ordered-on-screen test window.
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
        require(running(),"independent speeds")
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
        let ws=NSWorkspace.shared.notificationCenter
        ws.post(name:NSWorkspace.screensDidSleepNotification,object:nil)
        require(stopped(),"display sleep")
        ws.post(name:NSWorkspace.willSleepNotification,object:nil)
        ws.post(name:NSWorkspace.screensDidWakeNotification,object:nil)
        require(stopped(),"display wakes during system sleep")
        ws.post(name:NSWorkspace.didWakeNotification,object:nil)
        require(running(),"awake")
        ws.post(name:NSWorkspace.sessionDidResignActiveNotification,object:nil)
        require(stopped(),"inactive user")
        ws.post(name:NSWorkspace.sessionDidBecomeActiveNotification,object:nil)
        require(running(),"active user")
        event(NSWindow.willCloseNotification)
        require(stopped(),"window close")
        l.removeFromSuperview()
        r.removeFromSuperview()
        event(NSWindow.didChangeOcclusionStateNotification)
        require(stopped(),"detached")
        print("PASS: display and system sleep, session changes, close and detach")
    }
}
