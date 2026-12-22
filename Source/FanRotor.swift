// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import QuartzCore

/// A single turn represents 80 real revolutions. At full speed this keeps the
/// five blades distinguishable. Only the centre symbol rotates with the tach.
struct RotorMotion {
    static let key="boreal.spin"
    static let scale=4800.0
    private(set) var rpm=0.0
    private var base=0.0
    private var start=0.0

    func angle(at now:Double)->Double {
        (base - max(0,now-start)*rpm/Self.scale*2*Double.pi).truncatingRemainder(dividingBy:2*Double.pi)
    }

    // Do not re-submit an animation for small tachometer fluctuations.
    mutating func update(_ layer:CALayer, rpm measured:Double, visible:Bool, now:Double,
                         frameRate:CAFrameRateRange = .init(minimum:24,maximum:30,preferred:30)) {
        let next=visible && measured.isFinite && measured>0 ? measured : 0
        if next==0 && rpm==0 {return}
        if next>0 && rpm>0 && abs(next-rpm)<20 && layer.animation(forKey:Self.key) != nil {return}
        base=angle(at:now)
        start=now
        rpm=next
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer {CATransaction.commit()}
        layer.transform=CATransform3DMakeRotation(base,0,0,1)
        if next==0 {
            layer.removeAnimation(forKey:Self.key)
            return
        }
        let turn=CABasicAnimation(keyPath:"transform.rotation.z")
        turn.fromValue=base
        turn.toValue=base-2*Double.pi
        turn.beginTime=now
        turn.duration=Self.scale/next
        turn.repeatCount = .infinity
        turn.timingFunction=CAMediaTimingFunction(name:.linear)
        turn.preferredFrameRateRange=frameRate
        layer.add(turn,forKey:Self.key)
    }
}

/// Core Animation composites a cached symbol. No per-frame state,
/// display link, extra timer or extra SMC sampling.
final class RotorView:NSView {
    private let blades=CALayer()
    private var motion=RotorMotion()
    private var rpm=0.0
    private var reduced=false
    private var tint:NSColor?
    var menuSymbol:NSImage? {
        didSet {redrawSymbol();needsLayout=true}
    }
    private var blocked=Set<Notification.Name>()
    private var tokens=[(NotificationCenter,NSObjectProtocol)]()
    override var isOpaque:Bool {false}
    override func hitTest(_ point:NSPoint)->NSView? {nil}

    override init(frame:NSRect) {
        super.init(frame:frame)
        wantsLayer=true
        blades.bounds=CGRect(x:0,y:0,width:28,height:28)
        layer?.addSublayer(blades)
        setAccessibilityElement(false)
    }
    required init?(coder:NSCoder) {nil}

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        var center=CGPoint(x:bounds.midX,y:bounds.midY)
        if menuSymbol != nil,let button=superview as? NSStatusBarButton,let cell=button.cell {
            center.x=cell.imageRect(forBounds:button.bounds).midX
        }
        blades.position=center
        CATransaction.commit()
    }
    func configure(rpm:Double,color:NSColor) {
        self.rpm=rpm
        if tint != color {
            tint=color
            redrawSymbol()
        }
        synchronize()
    }
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        redrawSymbol()
    }
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        redrawSymbol()
    }
    private func redrawSymbol() {
        guard let tint, let symbol=menuSymbol ?? NSImage(systemSymbolName:"fanblades.fill",accessibilityDescription:nil)?
            .withSymbolConfiguration(.init(pointSize:23,weight:.regular)) else {return}
        let scale=window?.backingScaleFactor ?? 2
        let side=28
        let rect=CGRect(x:0,y:0,width:side,height:side)
        let pixels=Int(CGFloat(side)*scale)
        guard let ctx=CGContext(data:nil,width:pixels,height:pixels,bitsPerComponent:8,bytesPerRow:0,
                                space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else {return}
        ctx.scaleBy(x:scale,y:scale)
        effectiveAppearance.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:false)
            let size=symbol.size
            symbol.draw(at:NSPoint(x:rect.midX-size.width/2,y:rect.midY-size.height/2),from:.zero,operation:.sourceOver,fraction:1)
            tint.setFill()
            rect.fill(using:.sourceIn)
            NSGraphicsContext.restoreGraphicsState()
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        blades.contentsScale=scale
        blades.contents=ctx.makeImage()
        CATransaction.commit()
    }

    private func synchronize() {
        let visible=window.map { $0.isVisible && !$0.isMiniaturized && $0.occlusionState.contains(.visible) } ?? false
        let inMenu=menuSymbol != nil
        let active=visible && !reduced && (inMenu || !NSApp.isHidden) && !isHiddenOrHasHiddenAncestor && blocked.isEmpty
        let now=blades.convertTime(CACurrentMediaTime(),from:nil)
        if inMenu {
            // Reduce visual speed and frame rate for the small, persistent icon.
            motion.update(blades,rpm:min(rpm,9600)/2,visible:active,now:now,
                          frameRate:.init(minimum:12,maximum:15,preferred:15))
        } else {
            motion.update(blades,rpm:rpm,visible:active,now:now)
        }
    }
    private func observe(_ center:NotificationCenter,_ target:AnyObject?,_ name:Notification.Name,
                         resume:Notification.Name?=nil) {
        let token=center.addObserver(forName:name,object:target,queue:.main) { [weak self] _ in
            guard let self else {return}
            if resume != nil || name==NSWindow.willCloseNotification {self.blocked.insert(name)}
            self.synchronize()
        }
        tokens.append((center,token))
        if let resume {
            let on=center.addObserver(forName:resume,object:target,queue:.main) { [weak self] _ in
                self?.blocked.remove(name)
                self?.synchronize()
            }
            tokens.append((center,on))
        }
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        detach()
        guard let window else {return}
        let nc=NotificationCenter.default
        observe(nc,window,NSWindow.didChangeOcclusionStateNotification)
        observe(nc,window,NSWindow.willCloseNotification)
        if menuSymbol == nil {
            observe(nc,window,NSWindow.willBeginSheetNotification,resume:NSWindow.didEndSheetNotification)
            observe(nc,window,NSWindow.willMiniaturizeNotification,resume:NSWindow.didDeminiaturizeNotification)
            observe(nc,NSApp,NSApplication.didHideNotification,resume:NSApplication.didUnhideNotification)
        }
        let ws=NSWorkspace.shared.notificationCenter
        reduced=NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let changed=ws.addObserver(forName:NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
                                   object:nil,queue:.main) { [weak self] _ in
            self?.reduced=NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            self?.synchronize()
        }
        tokens.append((ws,changed))
        observe(ws,nil,NSWorkspace.screensDidSleepNotification,resume:NSWorkspace.screensDidWakeNotification)
        observe(ws,nil,NSWorkspace.willSleepNotification,resume:NSWorkspace.didWakeNotification)
        observe(ws,nil,NSWorkspace.sessionDidResignActiveNotification,resume:NSWorkspace.sessionDidBecomeActiveNotification)
        redrawSymbol()
        synchronize()
    }
    override func viewDidHide() { super.viewDidHide(); synchronize() }
    override func viewDidUnhide() { super.viewDidUnhide(); synchronize() }
    func detach() {
        for (center,token) in tokens {center.removeObserver(token)}
        tokens.removeAll()
        blocked.removeAll()
        motion.update(blades,rpm:0,visible:false,now:blades.convertTime(CACurrentMediaTime(),from:nil))
    }
    deinit {for (center,token) in tokens {center.removeObserver(token)}}
}
