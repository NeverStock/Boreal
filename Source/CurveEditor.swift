// SPDX-License-Identifier: GPL-3.0-only
import AppKit

private final class CurvePlot:NSView {
    let tr:Strings,curve:FanCurve,threshold:Int,maximum:Double
    init(_ strings:Strings,_ value:FanCurve,_ limit:Int,_ rpm:Double) {
        tr=strings;curve=value;threshold=limit;maximum=rpm
        super.init(frame:.zero)
        wantsLayer=true
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
        let temps=[Double(limit),value.midpoint(limit),Double(value.full(limit))]
        let speeds=value.smooth ? [value.start,value.middle,100]:[100,100,100]
        setAccessibilityLabel(tr.baseCurve+speeds.indices.map{tr.curvePoint(tr.degrees(temps[$0]),speeds[$0])}.joined(separator:", "))
    }
    required init?(coder:NSCoder){nil}
    override var wantsUpdateLayer:Bool {true}
    override func viewDidChangeEffectiveAppearance(){super.viewDidChangeEffectiveAppearance();needsDisplay=true}
    override func viewDidChangeBackingProperties(){super.viewDidChangeBackingProperties();needsDisplay=true}
    override func updateLayer(){
        layer?.contentsScale=window?.backingScaleFactor ?? 1
        layer?.contents=bitmap()
    }
    func bitmap()->CGImage? {
        let values=curve.smooth ? [curve.start,curve.middle,100] : [100,100,100]
        let temps=[Double(threshold),curve.midpoint(threshold),Double(curve.full(threshold))]
        return ChartSurface.bitmap(bounds.size,scale:window?.backingScaleFactor ?? 1,appearance:effectiveAppearance) {ctx,size in
            let width=size.width-88, height=size.height-55
            func pos(_ index:Int,_ value:Int)->CGPoint {
                CGPoint(x:44+CGFloat(index)*width/2,y:26+height*(1-CGFloat(value)/100))
            }
            for row in [0,25,50,75,100] {
                let line=CGMutablePath()
                line.move(to:pos(0,row));line.addLine(to:pos(2,row))
                ctx.stroke(line,hairline,dash:[3,4])
            }
            let path=CGMutablePath()
            path.move(to:pos(0,values[0]))
            for i in 1...2 {path.addLine(to:pos(i,values[i]))}
            let fill=path.mutableCopy()!
            fill.addLine(to:pos(2,0));fill.addLine(to:pos(0,0));fill.closeSubpath()
            ctx.gradient(fill,colors:[blue.opacity(0.13),blue.opacity(0.005)],from:pos(1,100),to:pos(1,0))
            ctx.stroke(path,blue,width:2)
            for i in 0..<3 {
                let p=pos(i,values[i])
                let tint=blue
                let guide=CGMutablePath()
                guide.move(to:p);guide.addLine(to:pos(i,0))
                ctx.stroke(guide,tint.opacity(0.38),dash:[3,4])
                ctx.fill(CGPath(ellipseIn:CGRect(x:p.x-6,y:p.y-6,width:12,height:12),transform:nil),tint)
                ctx.fill(CGPath(ellipseIn:CGRect(x:p.x-3,y:p.y-3,width:6,height:6),transform:nil),NSColor.controlBackgroundColor)
                let rpm=Int((Double(values[i])*maximum/100).rounded())
                let value=maximum>0 ? tr.rpm(rpm) : tr.percent(values[i])
                ctx.label(value,at:CGPoint(x:p.x,y:p.y-18),tint:NSColor.labelColor,size:13)
                ctx.label(tr.degrees(temps[i]),at:CGPoint(x:p.x,y:size.height-9),tint:dim,size:12)
            }
        }
    }
}

// Edits live only for the lifetime of the sheet. The owner checks the command
// again before saving. A new sensor frame must not overwrite an active draft.
final class CurveEditor:NativeForm {
    private let m:Monitor
    private var draft:FanCurve
    private var tr:Strings {m.strings}
    private var maximum:Double {
        let rpm=Double(m.current?.left.max ?? 0)
        return (1...100000).contains(rpm) ? rpm:0
    }
    private struct Context:Equatable {
        let tr:Strings,limit:Int,rule:ReturnRule,rpm:Double
    }
    private var context:Context?
    var finish:(()->Void)?
    private let modes:[Stabilization]=[.off,.steady,.early]
    init(_ monitor:Monitor) {
        m=monitor
        draft=m.curve
        super.init(frame:NSRect(x:0,y:0,width:466,height:616))
        sync()
    }
    required init?(coder:NSCoder){nil}
    func sync() {
        let key=Context(tr:tr,limit:m.threshold,rule:m.returnRule,rpm:maximum)
        if context != key {context=key;build()}
    }
    private func row(_ title:String,_ value:Int,_ range:ClosedRange<Int>,_ y:CGFloat,_ tag:Int) {
        label(title,32,y+11,300)
        label(tag==2 ? tr.degrees(Double(value)):tr.percent(value),339,y+11,58,13,.regular,false,number:true,right:true)
        let control=stepper(tag==2 ? tr.maxTemperature:tr.fanSpeed+title,value,range,tag==2 ? 1:5,
                            #selector(adjust(_:)),405,y+5)
        control.tag=tag
    }
    private var detail:String {
        switch draft.mode {
        case .off:return tr.offDetail
        case .steady:return tr.steadyDetail(m.threshold)
        case .early:return tr.earlyDetail(draft.earlyThreshold(m.threshold,m.returnRule))
        }
    }
    private func build() {
        guard CoolingPolicy.choices.contains(m.threshold) else {return}
        clearRows()
        label(tr.curve,20,19,426,15,.semibold)
        _=segments(tr.curve,[tr.smooth,tr.instant],draft.smooth ? 0:1,#selector(changeMode(_:)),17,48,432)
        card(20,88,426,171)
        label(maximum>0 ? tr.speedRPM:tr.speedPercent,32,100,213,13,.semibold)
        label(tr.temperatureSource,250,101,184,12,.regular,true,right:true)
        place(CurvePlot(tr,draft,m.threshold,maximum),32,128,402,119)
        var y:CGFloat=274
        if draft.smooth {
            card(20,y,426,117)
            row(tr.baseSpeed(m.threshold),draft.start,35...55,y,0)
            divider(32,y+39,402)
            row(tr.middleSpeed(tr.degrees(draft.midpoint(m.threshold))),draft.middle,60...90,y+39,1)
            divider(32,y+78,402)
            row(tr.maximumAt,draft.full(m.threshold),(m.threshold+2)...90,y+78,2)
            y+=131
            label(tr.rate,20,y,252,13,.semibold)
            if maximum>0 {
                label(tr.rateValue(Int((maximum*Double(draft.rate)/100).rounded())),274,y+1,172,12,.regular,true,right:true)
            }
            _=segments(tr.rate,[tr.gentle,tr.normal,tr.fast],FanCurve.rates.firstIndex(of:draft.rate) ?? 1,
                       #selector(changeRate(_:)),17,y+20,432)
            y+=62
            label(tr.stabilization,20,y,426,13,.semibold)
            _=segments(tr.stabilization,[tr.off,tr.fromThreshold,tr.inAdvance],modes.firstIndex(of:draft.mode) ?? 0,
                       #selector(stabilize(_:)),17,y+20,432)
            y=prose(detail,20,y+53,426).frame.maxY
        } else {
            symbol("exclamationmark.triangle",20,y,amber)
            label(tr.fullSpeed,42,y,404,13,.semibold)
            y=prose(tr.fullWarning(m.threshold),20,y+25,426,secondary:false,size:13).frame.maxY
            let rule=m.returnRule.enabled ? tr.fullHandoff(m.returnRule.temperature(for:m.threshold)):tr.fullManual
            y=prose(rule,20,y+9,426,secondary:false,size:13).frame.maxY
            y=prose(tr.savedCurve,20,y+9,426).frame.maxY
        }
        y+=18
        let apply=min(123,max(86,measure(tr.apply)+30))
        let cancel=min(123,max(86,measure(tr.cancel)+30))
        push(tr.reset,#selector(reset),15,y,min(164,max(96,measure(tr.reset)+30))).toolTip=tr.resetHint
        push(tr.cancel,#selector(self.cancel),447-apply-cancel,y,cancel).keyEquivalent="\u{1b}"
        push(tr.apply,#selector(self.apply),451-apply,y,apply).keyEquivalent="\r"
        fit(y+44)
    }
    @objc private func adjust(_ sender:NSStepper) {
        switch sender.tag {
        case 0:draft.start=sender.integerValue
        case 1:draft.middle=sender.integerValue
        case 2:draft.span=sender.integerValue-m.threshold
        default:return
        }
        build()
    }
    @objc private func changeMode(_ sender:NSSegmentedControl) {
        draft.smooth=sender.selectedSegment==0
        build()
    }
    @objc private func changeRate(_ sender:NSSegmentedControl) {
        guard FanCurve.rates.indices.contains(sender.selectedSegment) else {return}
        draft.rate=FanCurve.rates[sender.selectedSegment]
        build()
    }
    @objc private func stabilize(_ sender:NSSegmentedControl) {
        guard modes.indices.contains(sender.selectedSegment) else {return}
        draft.stabilization=modes[sender.selectedSegment]
        build()
    }
    @objc private func reset() {draft=FanCurve();build()}
    @objc private func cancel() {finish?()}
    @objc private func apply() {
        guard !m.monitoring,!m.testing,!m.unconfirmedRelease,draft.valid,
              CoolingPolicy.choices.contains(m.threshold),finish != nil else {return}
        m.curve=draft
        finish?()
    }
}
