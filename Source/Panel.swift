// SPDX-License-Identifier: GPL-3.0-only
import AppKit

// The window follows the app's appearance, including a live change of system theme.
enum AppTheme: String, CaseIterable, Codable {
    case system, light, dark
    func title(_ tr:Strings)->String {
        switch self {case .system:return tr.system; case .light:return tr.light; case .dark:return tr.dark}
    }
    static var saved:Self { Self(rawValue:UserDefaults.standard.string(forKey:"appearance") ?? "") ?? .system }
    func apply() {
        switch self {
        case .system: NSApp.appearance=nil
        case .light: NSApp.appearance=NSAppearance(named:.aqua)
        case .dark: NSApp.appearance=NSAppearance(named:.darkAqua)
        }
    }
}

// Use semantic colors so the plots match the window, including in increased contrast.
let hairline=NSColor.separatorColor
let dim=NSColor(name:nil) { appearance in
    let strong=NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    return appearance.bestMatch(from:[.aqua,.darkAqua]) == .darkAqua ?
        NSColor(white:strong ? 0.89:0.68,alpha:1):NSColor(white:strong ? 0.22:0.46,alpha:1)
}
let mint=NSColor.systemMint
let blue=NSColor.systemBlue
let amber=NSColor.systemOrange

// Draw axes into the same backing image as the lines.
private struct Axes {
    let size:CGSize
    let tr:Strings
    let limit:Int?
    let high,low:Double

    func draw(_ ctx:ChartPainter) {
        let w=size.width-37, h=size.height-27
        func y(_ t:Double)->CGFloat {7+h*(high-t)/(high-low)}
        func line(_ a:CGPoint,_ b:CGPoint,_ color:NSColor,_ dash:[CGFloat]=[]) {
            let p=CGMutablePath();p.move(to:a);p.addLine(to:b)
            ctx.stroke(p,color,width:0.85,dash:dash)
        }
        func label(_ str:String,_ p:CGPoint,_ color:NSColor,_ anchor:LabelAnchor) {
            ctx.label(str,at:p,tint:color,anchor:anchor)
        }
        let ticks=[low,50.0,high]+(limit.map{[Double($0)]} ?? [])
        for t in ticks {
            let isLimit=limit.map{Double($0)==t} ?? false
            let c=isLimit ? amber : dim
            line(CGPoint(x:4,y:y(t)),CGPoint(x:w+4,y:y(t)),isLimit ? c.opacity(0.75) : hairline.opacity(0.8),isLimit ? [4,4]:[])
            label("\(Int(t))°",CGPoint(x:size.width,y:y(t)),c,.trailing)
        }
        for j in 0...4 {
            let v=4+w*CGFloat(j)/4
            line(CGPoint(x:v,y:7),CGPoint(x:v,y:7+h),hairline.opacity(0.60),[2,4])
            let str=j==4 ? tr.now : tr.secondsAgo(60-15*j)
            label(str,CGPoint(x:v-(j==0 ? 4:0),y:size.height-5.5),dim,j==0 ? .leading : (j==4 ? .trailing:.center))
        }
    }
}

final class TraceView:NSView {
    override var isFlipped:Bool {true}
    private var tr:Strings = .en
    private var history=[Point]()
    private var limit:Int?
    private var high=105.0, low=20.0
    private var tracking:NSTrackingArea?
    private var pointer:CGFloat?
    private var plotDirty=true
    // Only present while the pointer has a sample. The graph bitmap is
    // unchanged when crossing from one sample to another.
    private var cursor:CALayer?
    private var tooltip:CALayer?
    private func invalidatePlot() {
        plotDirty=true
        needsDisplay=true
    }
    private func removeCursor() {
        cursor?.removeFromSuperlayer()
        tooltip?.removeFromSuperlayer()
        cursor=nil
        tooltip=nil
    }
    private var latest:Date {history.last?.time ?? .distantPast}

    func update(history:[Point],tr:Strings,limit:Int?) {
        // The monitor appends a fresh timestamp for every sample and clears
        // history on sleep. An unrelated control change needs no new plot.
        guard self.tr != tr || self.limit != limit || self.history.count != history.count ||
              self.history.last?.time != history.last?.time else {return}
        self.history=history
        self.tr=tr
        self.limit=limit
        var peak=0.0
        low=20
        for p in history {
            if p.cpu.isFinite {peak=max(peak,p.cpu);low=min(low,p.cpu)}
            if p.gpu.isFinite {peak=max(peak,p.gpu);low=min(low,p.gpu)}
        }
        high=max(105,ceil((peak+3)/5)*5)
        invalidatePlot()
    }
    func clear() {
        history=[]
        releaseImages()
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window==nil {releaseImages()} else {invalidatePlot()}
    }
    override func setFrameSize(_ newSize:NSSize) {
        let changed=frame.size != newSize
        super.setFrameSize(newSize)
        if changed {invalidatePlot()}
    }
    private func releaseImages() {
        removeCursor()
        plotDirty=true
        layer?.contents=nil
        pointer=nil
    }
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        invalidatePlot()
    }
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        invalidatePlot()
    }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if tracking==nil {
            let area=NSTrackingArea(rect:.zero,options:[.inVisibleRect,.mouseMoved,.mouseEnteredAndExited,.activeInActiveApp],owner:self,userInfo:nil)
            addTrackingArea(area)
            tracking=area
        }
    }
    private func x(_ point:Point)->CGFloat {
        4+(bounds.width-37)*max(0,min(1,1+point.time.timeIntervalSince(latest)/60))
    }
    private var hoveredIndex:Int? {
        guard let pointer, bounds.width>37 else {return nil}
        let time=latest.addingTimeInterval(60*((pointer-4)/(bounds.width-37)-1))
        var l=0,r=history.count
        while l<r {
            let mid=(l+r)/2
            if history[mid].time<time {l=mid+1} else {r=mid}
        }
        if l>0 && (l==history.count || abs(x(history[l-1])-pointer)<=abs(x(history[l])-pointer)) {l-=1}
        return l<history.count && abs(x(history[l])-pointer)<18 ? l : nil
    }
    func selectPoint(at position:CGFloat?) {
        let old=hoveredIndex
        pointer=position
        if old != hoveredIndex {needsDisplay=true}
    }
    override func mouseMoved(with event:NSEvent) {selectPoint(at:convert(event.locationInWindow,from:nil).x)}
    override func mouseEntered(with event:NSEvent) {mouseMoved(with:event)}
    override func mouseExited(with event:NSEvent) {selectPoint(at:nil)}

    override var wantsUpdateLayer:Bool {true}
    override func updateLayer() {
        guard let layer else {return}
        let scale=window?.backingScaleFactor ?? 1
        let focus=hoveredIndex.map{history[$0]}
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer {CATransaction.commit()}
        if plotDirty || (cursor != nil) != (focus != nil) || layer.contents==nil {
            layer.contentsScale=scale
            layer.contents=ChartSurface.bitmap(bounds.size,scale:scale,appearance:effectiveAppearance) { painter,_ in
                self.drawPlot(painter,markLatest:focus==nil)
            }
            plotDirty=false
        }
        guard let p=focus,layer.contents != nil else {removeCursor();return}
        let w=bounds.width-37,h=bounds.height-27
        let tx=x(p)
        let strip=cursor ?? CALayer(),text=tooltip ?? CALayer()
        if cursor==nil {
            layer.addSublayer(strip)
            layer.addSublayer(text)
            cursor=strip
            tooltip=text
        }
        strip.contentsScale=scale
        text.contentsScale=scale
        strip.frame=CGRect(x:tx-7,y:0,width:14,height:bounds.height)
        text.frame=CGRect(x:tx>w/2 ? tx-157:tx+9,y:0,width:148,height:26)
        strip.contents=ChartSurface.bitmap(strip.bounds.size,scale:scale,appearance:effectiveAppearance,overlay:true) { ctx,_ in
            let line=CGMutablePath()
            line.move(to:CGPoint(x:7,y:7))
            line.addLine(to:CGPoint(x:7,y:h+7))
            ctx.stroke(line,dim,width:0.85)
            for (value,color) in [(p.gpu,blue),(p.cpu,mint)] where value.isFinite {
                let y=7+h*(high-value)/(high-low)
                marker(ctx,at:CGPoint(x:7,y:y),color:color)
            }
        }
        text.contents=ChartSurface.bitmap(text.bounds.size,scale:scale,appearance:effectiveAppearance,overlay:true) { ctx,size in
            ctx.fill(CGPath(roundedRect:CGRect(origin:.zero,size:size),cornerWidth:7,cornerHeight:7,transform:nil),NSColor.controlBackgroundColor)
            ctx.label(p.cpu.isFinite ? "CPU \(tr.decimal(p.cpu))°" : "CPU —",at:CGPoint(x:8,y:13),tint:mint,anchor:.leading)
            ctx.label(p.gpu.isFinite ? "GPU \(tr.decimal(p.gpu))°" : "GPU —",at:CGPoint(x:140,y:13),tint:blue,anchor:.trailing)
        }
    }
    private func marker(_ ctx:ChartPainter,at q:CGPoint,color:NSColor) {
        ctx.fill(CGPath(ellipseIn:CGRect(x:q.x-6,y:q.y-6,width:12,height:12),transform:nil),color.opacity(0.18))
        ctx.fill(CGPath(ellipseIn:CGRect(x:q.x-3,y:q.y-3,width:6,height:6),transform:nil),color)
    }
    private func drawPlot(_ ctx:ChartPainter,markLatest:Bool) {
        let size=bounds.size
        Axes(size:size,tr:tr,limit:limit,high:high,low:low).draw(ctx)
        let w=size.width-37, h=size.height-27
        let tr=self.tr,history=self.history,high=self.high,low=self.low
        func y(_ t:Double)->CGFloat {7+h*(high-t)/(high-low)}
        func label(_ str:String,_ p:CGPoint,_ color:NSColor,_ anchor:LabelAnchor) {
            ctx.label(str,at:p,tint:color,anchor:anchor)
        }
        if history.count<2 {
            label(history.isEmpty ? tr.noSamples : tr.collecting,CGPoint(x:w/2,y:7+h*0.46),dim,.center)
        }
        guard let last=history.last else {return}
        func plot(_ color:NSColor,_ key:KeyPath<Point,Double>) {
            var i=history.startIndex
            while i<history.endIndex {
                guard history[i][keyPath:key].isFinite else {i+=1; continue}
                let path=CGMutablePath()
                let first=i
                var top=h+7
                while i<history.endIndex && history[i][keyPath:key].isFinite {
                    let p=history[i]
                    let q=CGPoint(x:x(p),y:y(p[keyPath:key]))
                    top=min(top,q.y)
                    if i==first {path.move(to:q)} else {path.addLine(to:q)}
                    i+=1
                }
                if i-first>1 {
                    let area=path.mutableCopy()!
                    area.addLine(to:CGPoint(x:x(history[i-1]),y:h+7))
                    area.addLine(to:CGPoint(x:x(history[first]),y:h+7));area.closeSubpath()
                    ctx.gradient(area,colors:[color.opacity(0.12),color.opacity(0.005)],
                                                     from:CGPoint(x:0,y:top),to:CGPoint(x:0,y:h+7))
                    ctx.stroke(path,color,width:2)
                }
            }
            guard markLatest,last[keyPath:key].isFinite else {return}
            marker(ctx,at:CGPoint(x:x(last),y:y(last[keyPath:key])),color:color)
        }
        plot(blue,\.gpu);plot(mint,\.cpu)

    }
}

extension Monitor {
    var panelHeight:CGFloat {
        guard monitoring else {return 594}
        let n=telemetry?.fans?.count ?? 0
        let rows=min(3,(n+1)/2)
        let bank:CGFloat=n==0 ? 0 : 89+CGFloat(rows-1)*54+(n>6 ? 29:0)
        return 247+bank+(telemetry?.temperatureAvailable==true ? 122:0)
    }
}

// The displayed temperature doubles as the edit baseline. Keep drafts local
// until editing ends, even if the panel receives another sensor reading.
@MainActor final class ReturnTemperatureField:NSTextField, NSTextFieldDelegate {
    private var threshold=0
    private var saved=0
    var commit:((ReturnTemperatureField,Int)->Void)?

    init(_ tr:Strings) {
        super.init(frame:.zero)
        delegate=self
        isBezeled=true
        bezelStyle = .roundedBezel
        isEditable=true
        isSelectable=true
        alignment = .center
        font = .monospacedDigitSystemFont(ofSize:13,weight:.regular)
        usesSingleLineMode=true
        setAccessibilityLabel(tr.releaseTemperature+" (°C)")
    }
    required init?(coder:NSCoder) {nil}

    func sync(threshold:Int,temperature:Int) {
        guard self.threshold != threshold || saved != temperature else {return}
        cancelDraft()
        if self.threshold != threshold {
            let range="\(threshold-ReturnRule.range.upperBound)–\(threshold-ReturnRule.range.lowerBound)"
            placeholderString=range
            toolTip=range+" °C"
            setAccessibilityHelp(toolTip)
        }
        self.threshold=threshold
        saved=temperature
        stringValue=String(temperature)
    }
    func cancelDraft() {
        if currentEditor() != nil {_=abortEditing()}
        textColor = .labelColor
        stringValue=String(saved)
    }

    private func temperature(_ text:String)->Int? {
        let digits=text.trimmingCharacters(in:.whitespacesAndNewlines).unicodeScalars
        guard digits.count==2 else {return nil}
        var value=0
        for digit in digits {
            guard digit.properties.numericType == .decimal,
                  let n=Character(digit).wholeNumberValue else {return nil}
            value=value*10+n
        }
        return ReturnRule.range.contains(threshold-value) ? value:nil
    }
    func controlTextDidChange(_ notification:Notification) {
        let text=currentEditor()?.string ?? stringValue
        textColor = text.count>=2 && temperature(text)==nil ? .systemRed:.labelColor
    }
    func controlTextDidEndEditing(_ notification:Notification) {
        let movement=notification.userInfo?["NSTextMovement"] as? Int
        let value=temperature(stringValue)
        textColor = .labelColor
        guard movement != NSTextMovement.cancel.rawValue,let value,value != saved else {
            stringValue=String(saved)
            return
        }
        stringValue=String(value)
        commit?(self,value)
    }
    func control(_ control:NSControl,textView:NSTextView,doCommandBy command:Selector)->Bool {
        guard command == #selector(NSResponder.cancelOperation(_:)) else {return false}
        cancelDraft()
        return true
    }
    override func mouseDown(with event:NSEvent) {
        if currentEditor()==nil && event.clickCount==1 {selectText(nil)}
        else {super.mouseDown(with:event)}
    }
    // This menu bar app has no Edit menu to route the standard shortcuts.
    override func performKeyEquivalent(with event:NSEvent)->Bool {
        if let editor=currentEditor(),event.modifierFlags.intersection([.command,.option,.shift,.control]) == .command {
            switch event.charactersIgnoringModifiers {
            case "a":editor.selectAll(nil)
            case "x":editor.cut(nil)
            case "c":editor.copy(nil)
            case "v":editor.paste(nil)
            default:return super.performKeyEquivalent(with:event)
            }
            return true
        }
        return super.performKeyEquivalent(with:event)
    }
}

// Only a change to the set of visible rows requires a new layout. A sensor
// frame updates the existing numbers, the graph and the two animation layers.
@MainActor final class Panel:NativeForm,NSPopoverDelegate {
    private enum Metric:Equatable {case cpu,gpu,power,load}
    private struct Layout:Equatable {
        let tr:Strings
        let control:Bool
        let metrics:[Metric]
        let count,page:Int
        let report:Bool
        let warning:Bool
        let monitorHint:String
        let handoff:Bool
        let mode:Stabilization
        let test:Bool
    }
    private struct FanRow {
        let rotor:RotorView
        let reading,unit:NSTextField
        let bar:NSProgressIndicator
    }
    private struct NumberRow {
        let value,unit:NSTextField
        let prefix:Bool
        let width:CGFloat
    }
    private let m:Monitor
    private var tr:Strings {m.strings}
    private var shape:Layout?
    private weak var liveHint:NSTextField?
    private var numbers=[NumberRow]()
    private var rows=[FanRow]()
    private let trace=TraceView(frame:.zero)
    private var page=0
    private var pressure:NSTextField?
    private var load:NSTextField?
    private var statusButton:NSButton?
    private var throttleIcon:NSImageView?
    private var throttleValue:NSTextField?
    private var throttleButton:NSButton?
    private var testButton:NSButton?
    private var curveButton:NSButton?
    private var requestSwitch:NSSwitch?
    private var thresholdControl:NSSegmentedControl?
    private var returnInput:ReturnTemperatureField?

    // Keep the initial focus on the panel. A click or Tab starts editing.
    override var acceptsFirstResponder:Bool {true}
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.initialFirstResponder=self
    }
    override func mouseDown(with event:NSEvent) {
        if returnInput?.currentEditor() != nil {window?.makeFirstResponder(self)}
        super.mouseDown(with:event)
    }

    private var lastThrottle:Throttling?
    private var lastStatus:String?
    private var popover:NSPopover?
    private var detail:Selector?
    var editCurve:(()->Void)?

    init(_ monitor:Monitor) {
        m=monitor
        super.init(frame:NSRect(x:0,y:0,width:480,height:monitor.panelHeight))
        trace.wantsLayer=true
        sync()
    }
    required init?(coder:NSCoder) {nil}

    func detach() {
        returnInput?.cancelDraft()
        returnInput=nil
        dismiss()
        editCurve=nil
        trace.clear()
        for row in rows {row.rotor.detach()}
    }

    private func metrics()->[Metric] {
        if !m.monitoring {return [.cpu,.gpu,.power]}
        var result=[Metric]()
        if m.cpu != nil {result.append(.cpu)}
        if m.gpu != nil {result.append(.gpu)}
        if result.isEmpty {result.append(.load)}
        if m.watts != nil {result.append(.power)}
        return result
    }

    func sync() {
        let fans=m.displays
        let list=metrics()
        page=min(page,max(0,(fans.count-1)/6))
        let key=Layout(tr:tr,control:!m.monitoring,metrics:list,count:fans.count,page:page,
            report:m.lastReturn != nil,warning:m.unconfirmedRelease,
            monitorHint:m.monitoring ? m.monitorHint:"",handoff:m.returnRule.enabled,mode:m.curve.mode,test:m.testing)
        if shape != key {
            shape=key
            rebuild(key)
        } else if let field=liveHint {
            // A changing countdown is text, not a new set of controls.
            // Keep the chart, rotors and input focus while the line count fits.
            let text=ruleHint
            if field.stringValue != text {
                field.update(text)
                if field.wrappedHeight != field.frame.height {rebuild(key)}
            }
        }
        for (i,type) in list.enumerated() {
            let v:Float?
            switch type {
            case .cpu:v=m.cpu
            case .gpu:v=m.gpu
            case .power:v=m.watts
            case .load:v=m.telemetry?.load
            }
            let row=numbers[i], text=v.map{tr.decimal(Double($0))} ?? "—"
            if row.value.stringValue != text {
                row.value.update(text)
                let width=min(row.width,ceil((text as NSString).size(withAttributes:[.font:row.value.font!]).width)+6)
                row.value.setFrameSize(.init(width:width,height:32))
                if !row.prefix {row.unit.setFrameOrigin(.init(x:row.value.frame.maxX,y:54))}
            }
        }
        trace.update(history:m.history,tr:tr,limit:m.monitoring ? nil:m.threshold)
        trace.setAccessibilityLabel(tr.chart+(m.monitoring ? "":tr.chartThreshold(m.threshold)))
        for (i,row) in rows.enumerated() {
            let f=fans[page*6+i]
            let value=f.rpm.map{tr.rpm(Int($0.rounded()))} ?? "—"
            if row.reading.stringValue != value {
                row.reading.update(value)
                let x=row.reading.frame.minX+min(61,ceil(row.reading.intrinsicContentSize.width))+4
                row.unit.setFrameOrigin(.init(x:x,y:row.unit.frame.minY))
            }
            row.rotor.configure(rpm:Double(f.rpm ?? 0),color:dim)
            row.bar.isHidden=f.maximum==nil || f.rpm==nil
            if let maxSpeed=f.maximum,let speed=f.rpm {
                let percent=min(1,Double(speed)/Double(maxSpeed))
                if abs(row.bar.doubleValue-percent)>0.003 {row.bar.doubleValue=percent}
            }
            let tip=f.details(tr)
            if row.reading.toolTip != tip {row.reading.toolTip=tip}
        }
        if m.monitoring {
            pressure?.update(m.telemetry?.thermalText(tr) ?? "—")
            load?.update(m.telemetry?.load.map{"CPU "+tr.percent(Int($0.rounded()))} ?? "")
        } else {
            let allowed=m.canArm && (m.phase == .off || m.phase == .ready)
            testButton?.isEnabled=m.testing || allowed
            testButton?.toolTip=m.testing ? tr.stopTest : (allowed ? tr.startTest : tr.testRequirements)
            requestSwitch?.isEnabled=m.requested || (m.phase == .off && m.canArm)
            if (requestSwitch?.state == .on) != m.requested {requestSwitch?.state=m.requested ? .on:.off}
            let selected=CoolingPolicy.choices.firstIndex(of:m.threshold) ?? -1
            if thresholdControl?.selectedSegment != selected {thresholdControl?.selectedSegment=selected}
            if curveButton?.title != curveLabel+"…" {curveButton?.title=curveLabel+"…"}
            returnInput?.sync(threshold:m.threshold,temperature:m.returnRule.temperature(for:m.threshold))
        }
        refreshStatus()
    }
    private var state: String {
        if m.unconfirmedRelease {return tr.waiting}
        if m.covered {return tr.paused}
        if m.monitoring {return tr.monitoring}
        if m.external {return tr.manual}
        if m.phase == .starting {return m.note==nil ? tr.connecting : tr.waiting}
        if m.phase == .stopping {return tr.stopping}
        if m.current == nil {return tr.noData}
        if m.seconds>0 {return tr.testTime(m.seconds)}
        if let remaining=m.returning {return remaining==0 ? tr.loadCheck : tr.returnTime(remaining)}
        if m.phase.manual {return m.percent.map {tr.target($0)} ?? tr.cooling}
        return tr.macControl
    }
    private var statusDetail:String {
        if m.monitoring {
            return m.monitorHint+tr.compatibility
        }
        if let note=m.note {return tr.notice(note)}
        if m.covered {return tr.suspended}
        if m.external {return tr.external}
        if m.phase == .starting {return tr.checking}
        if m.phase == .stopping {return tr.releasing}
        if m.current == nil {return tr.waitingSensors}
        if m.seconds>0 {return tr.testing(m.seconds)}
        if m.returning==0 {return tr.checkingLoad}
        if let remaining=m.returning {return tr.coolingDown(remaining)}
        if m.phase.manual {
            if m.percent==100 {return tr.atMax}
            if !m.returnRule.enabled {return tr.turnOffToRelease}
            return tr.adjusting
        }
        return m.requested ? tr.watching : tr.observing
    }
    private var curveLabel:String {
        switch m.curve.mode {
        case .early:return tr.early
        case .steady:return tr.stabilization
        case .off:return m.curve.smooth ? tr.smooth : tr.instant
        }
    }
    private var ruleHint:String {
        if m.note != nil || m.covered || m.external || m.current==nil || m.phase.manual || m.phase == .starting || m.phase == .stopping {
            return statusDetail
        }
        if !m.requested {return tr.monitorOnly}
        if m.curve.mode != .off && m.watts==nil {return tr.noPower}
        let early=m.curve.earlyThreshold(m.threshold,m.returnRule)
        if m.curve.mode == .early && early<m.threshold {
            return tr.earlyStart(early)
        }
        if !m.curve.smooth {return tr.fullStart(m.threshold)}
        return tr.normalStart(m.threshold)
    }
    private func rebuild(_ key:Layout) {
        returnInput?.cancelDraft()
        returnInput=nil
        dismiss()
        for row in rows {row.rotor.detach()}
        clearRows()
        rows.removeAll(keepingCapacity:true)
        numbers.removeAll(keepingCapacity:true)
        lastThrottle=nil
        lastStatus=nil
        curveButton=nil
        load=nil
        let showPlot=key.metrics.contains(.cpu) || key.metrics.contains(.gpu)
        let top:CGFloat=showPlot ? 230:108
        card(16,16,448,top)
        let width=434/CGFloat(key.metrics.count)
        for (i,type) in key.metrics.enumerated() {
            let item:(String,String,NSColor,String)
            switch type {
            case .cpu:item=(tr.cpu,"cpu",mint,"°C")
            case .gpu:item=(tr.gpu,"display",blue,"°C")
            case .power:item=(tr.socPower,"bolt.fill",.systemPurple,tr.watt)
            case .load:item=(tr.cpuLoad,"cpu",mint,"%")
            }
            let x=28+round(CGFloat(i)*width)
            symbol(item.1,x,29,item.2)
            let name=label(item.0,x+19,28,width-28,12,.medium,true)
            let prefix=type == .load && tr == .tr
            let unitWidth=measure(item.3,15)+5
            let space=width-unitWidth-14
            let number=label("",x+(prefix ? unitWidth:0),47,space,22,.medium,false,number:true)
            let unit=label(item.3,x,54,unitWidth,15,.regular,true)
            if type == .power {
                name.toolTip=tr.powerDetail
                number.toolTip=tr.powerDetail
            }
            numbers.append(NumberRow(value:number,unit:unit,prefix:prefix,width:space))
        }
        if showPlot {
            place(trace,28,84,424,110)
            trace.setAccessibilityElement(true)
            trace.setAccessibilityRole(.image)
        }
        let y=top-11
        divider(28,y-13,424)
        throttleIcon=symbol("speedometer",28,y+1,dim)
        let title=label(tr.throttle.title,49,y-2,184)
        let start=min(237,ceil(title.intrinsicContentSize.width)+56)
        throttleValue=label("",start,y-2,431-start,13,.regular,true,right:true)
        symbol("info.circle",438,y+1,dim)
        let tap=NSButton(title:"",target:self,action:#selector(showThrottle))
        tap.isBordered=false
        tap.setAccessibilityLabel(tr.throttle.title)
        tap.toolTip=tr.statusDetails
        throttleButton=place(tap,26,y-6,428,26)
        var next=top+28
        if key.count>0 || key.control {next=bank(key,at:next)+12}
        next=key.control ? controls(key,at:next):systemCard(key,at:next)
        fit(next+16)
    }

    private func status(_ x:CGFloat,_ y:CGFloat,_ width:CGFloat) {
        let b=NSButton(title:"",target:self,action:#selector(showStatus))
        b.isBordered=false
        b.alignment=m.monitoring ? .left:.right
        b.image=NSImage(systemSymbolName:"info.circle",accessibilityDescription:nil)
        b.imagePosition = .imageTrailing
        b.contentTintColor=dim
        b.font = .monospacedDigitSystemFont(ofSize:13,weight:.regular)
        b.setAccessibilityHelp(tr.statusDetails)
        statusButton=place(b,x,y,width,22)
    }
    private func bank(_ key:Layout,at y:CGFloat)->CGFloat {
        let many=key.count>6
        let pages=(key.count+5)/6
        let n=min(6,key.count-page*6)
        let height:CGFloat=(key.control ? 92:59)+CGFloat(max(0,(min(key.count,6)-1)/2))*50+(many ? 30:0)
        card(16,y,448,height)
        if key.control {
            let test=m.testing ? tr.stop:tr.tenSecondTest
            let size=min(147,max(91,measure(test,11)+40))
            testButton=push(test,#selector(testFans),456-size,y+9,size,icon:m.testing ? "stop.fill":"play.fill")
            let title=min(111,measure(tr.fans,13,.semibold)+2)
            label(tr.fans,28,y+13,title,13,.semibold)
            if key.report {
                let b=push("",#selector(showReport(_:)),30+title,y+9,24,icon:"clock.arrow.circlepath")
                b.imagePosition = .imageOnly
                b.isBordered=false
                b.setAccessibilityLabel(tr.lastReturn)
                b.toolTip=m.lastReturn
            }
            let x=title+(key.report ? 59:35)
            status(x,y+10,449-x-size)
        }
        for i in 0..<n {
            let x:CGFloat=key.count==1 ? 146 : (i%2==0 ? 34:256)
            let top=y+CGFloat(i/2)*50+(key.control ? 43:12)
            let rotor=place(RotorView(frame:.zero),x,top+5,28,28)
            let caption=key.count==1 ? tr.fan:key.count==2 ? (i==0 ? tr.left:tr.right):tr.fanNumber(page*6+i+1)
            label(caption,x+40,top,143,12,.regular,true)
            let rpm=label("",x+40,top+17,61,15,.medium,false,number:true)
            let unit=label(tr.rpmUnit,x+85,top+19,49,12,.regular,true)
            let bar=NSProgressIndicator()
            bar.isIndeterminate=false
            bar.controlSize = .small
            bar.style = .bar
            bar.maxValue=1
            bar.setAccessibilityElement(false)
            place(bar,x+137,top+11,53,14)
            rows.append(FanRow(rotor:rotor,reading:rpm,unit:unit,bar:bar))
        }
        if many {
            let text=tr.page(page+1,pages), size=min(220,measure(text)+12)
            let left=240-size/2
            label(text,left,y+height-33,size,13,.regular,true).alignment = .center
            for (direction,x) in [(-1,left-34),(1,left+size+4)] {
                let previous=direction<0
                let b=push("",#selector(turnPage(_:)),x,y+height-38,30,icon:previous ? "chevron.left":"chevron.right")
                b.imagePosition = .imageOnly
                b.tag=direction
                b.isEnabled=previous ? page>0:page+1<pages
                b.setAccessibilityLabel(previous ? tr.previousFans:tr.nextFans)
            }
        }
        return y+height
    }

    private func systemCard(_ key:Layout,at y:CGFloat)->CGFloat {
        let background=card(16,y,448,86)
        status(27,y+9,min(420,measure(state)+33))
        symbol("thermometer.medium",28,y+38,dim)
        let width=min(178,measure(tr.thermal)+4)
        label(tr.thermal,48,y+37,width).toolTip=tr.thermalHint
        pressure=label("",54+width,y+37,311-width,13,.regular,true)
        pressure?.toolTip=tr.thermalHint
        if m.telemetry?.temperatureAvailable==true {
            load=label("",366,y+37,86,13,.regular,false,number:true,right:true)
        }
        let caption=prose(key.monitorHint,28,y+61,424)
        background.setFrameSize(NSSize(width:448,height:max(86,caption.frame.maxY-y+11)))
        return background.frame.maxY
    }
    private func controls(_ key:Layout,at y:CGFloat)->CGFloat {
        let background=card(16,y,448,202)
        label(tr.autoCooling,28,y+12,357,13,.semibold)
        let hint=prose(ruleHint,28,y+31,357,secondary:!m.unconfirmedRelease)
        liveHint=hint
        let h=max(56,hint.frame.maxY-y+10)
        requestSwitch=toggle(tr.autoCooling,#selector(enable(_:)),395,y+floor((h-26)/2),m.requested)
        requestSwitch?.toolTip=tr.autoHint
        let first=y+h
        divider(28,first,424)
        label(tr.threshold,28,first+14,219)
        let options=CoolingPolicy.choices.map{"\($0) °C"}
        thresholdControl=segments(tr.threshold,options,0,#selector(changeThreshold(_:)),256,first+8,202)
        thresholdControl?.toolTip=tr.thresholdHint
        divider(28,first+45,424)
        let width=min(222,max(116,measure(curveLabel+"…")+28))
        label(tr.curve,28,first+59,416-width)
        if m.unconfirmedRelease {
            label(curveLabel,452-width,first+59,width,13,.regular,true,right:true)
        } else {
            curveButton=push(curveLabel+"…",#selector(edit),456-width,first+54,width)
            curveButton?.toolTip=tr.curveHint
            curveButton?.isEnabled = !m.testing
        }
        let last=first+90
        divider(28,last,424)
        let left:CGFloat=key.handoff ? 266:355
        label(tr.handoff,28,last+10,left).toolTip=tr.handoffHint
        let message=key.handoff ? (m.curve.mode == .off ? tr.afterTen:tr.afterCheck):tr.untilOff
        let caption=prose(message,28,last+29,left)
        let height=max(56,caption.frame.maxY-last+10)
        let mid=last+floor(height/2)
        if key.handoff {
            let field=ReturnTemperatureField(tr)
            field.commit={ [weak self] field,temperature in
                guard let self,self.returnInput===field,!self.m.monitoring,self.m.returnRule.enabled,
                      ReturnRule.range.contains(self.m.threshold-temperature) else {return}
                let current=self.m.returnRule.temperature(for:self.m.threshold)
                self.m.returnRule.adjustTemperature(by:temperature-current)
                self.sync()
            }
            returnInput=place(field,305,mid-12,59,24)
            label("°C",368,mid-8,21)
        }
        toggle(tr.autoReturn,#selector(automatic(_:)),395,mid-13,key.handoff).toolTip=tr.handoffHint
        let end=last+height
        background.setFrameSize(NSSize(width:448,height:end-y))
        return end
    }

    @objc private func turnPage(_ sender:NSButton) {
        page=max(0,page+sender.tag)
        sync()
    }
    @objc private func testFans() {
        guard !m.monitoring else {return}
        if m.testing {m.cancelTest()}
        else if m.canArm {
            if m.phase == .off {m.arm(testOnly:true)}
            else if m.phase == .ready {m.test()}
        }
    }
    @objc private func enable(_ sender:NSSwitch) {
        guard !m.monitoring else {return}
        if sender.state == .off {m.stop()}
        else if m.phase == .off && m.canArm {m.arm()}
        else {sync()}
    }
    @objc private func edit() {
        guard !m.monitoring,!m.testing,!m.unconfirmedRelease else {return}
        editCurve?()
    }
    @objc private func changeThreshold(_ sender:NSSegmentedControl) {
        guard !m.monitoring,CoolingPolicy.choices.indices.contains(sender.selectedSegment) else {return}
        m.threshold=CoolingPolicy.choices[sender.selectedSegment]
        sync()
    }
    @objc private func automatic(_ sender:NSSwitch) {
        guard !m.monitoring else {return}
        m.returnRule.enabled=sender.state == .on
        sync()
    }

    private func refreshStatus() {
        let reading=m.throttle.reading
        if lastThrottle != reading {
            lastThrottle=reading
            let tint:NSColor
            switch reading.state {
            case .unavailable,.sampling:tint=dim
            case .clear:tint = .systemGreen
            case .slowdown:tint = .systemYellow
            case .likely:tint=amber
            case .cpuLimit,.gpuLimit,.thermal:tint = .systemRed
            }
            throttleIcon?.contentTintColor=tint
            throttleValue?.update(reading.title(tr))
            throttleButton?.setAccessibilityValue(reading.title(tr))
            if detail == #selector(showThrottle) {updateDetail()}
        }
        let text=state
        if lastStatus != text || statusButton?.toolTip != statusDetail {
            lastStatus=text
            let visible=(m.unconfirmedRelease || m.external ? "⚠︎ ":"")+text
            if let b=statusButton {
                b.title=visible
                b.font = .monospacedDigitSystemFont(ofSize:measure(visible)+22>b.frame.width ? 11:13,weight:.regular)
                b.toolTip=statusDetail
                b.contentTintColor=m.unconfirmedRelease || m.external ? amber:dim
                b.setAccessibilityLabel(text)
            }
            if detail == #selector(showStatus) {updateDetail()}
        }
    }
    @objc private func showThrottle() {show(#selector(showThrottle),at:throttleButton)}
    @objc private func showStatus() {show(#selector(showStatus),at:statusButton)}
    @objc private func showReport(_ b:NSButton) {show(#selector(showReport(_:)),at:b)}
    func popoverDidClose(_ notification:Notification) {
        if let closed=notification.object as? NSPopover,closed===popover {
            popover=nil
            detail=nil
        }
    }
    private func dismiss() {
        popover?.delegate=nil
        popover?.close()
        popover=nil
        detail=nil
    }
    private func show(_ type:Selector,at anchor:NSView?) {
        guard let anchor,anchor.window != nil else {return}
        let already=detail==type && popover?.isShown==true
        dismiss()
        if already {return}
        let p=NSPopover()
        p.delegate=self
        p.behavior = .transient
        detail=type
        popover=p
        updateDetail()
        p.show(relativeTo:anchor.bounds,of:anchor,preferredEdge:.maxY)
    }
    private func updateDetail() {
        guard let p=popover else {return}
        let v=NativeForm(frame:NSRect(x:0,y:0,width:380,height:50))
        if detail == #selector(showThrottle) {
            let r=m.throttle.reading,t=tr.throttle
            var y:CGFloat=16
            func pair(_ name:String,_ value:String?,head:Bool=false) {
                let width=min(222,max(125,measure(name)+4))
                let a=v.prose(name,16,y,width,secondary:!head,size:13)
                let b=v.prose(value ?? tr.noData,26+width,y,338-width,secondary:value==nil,size:13)
                b.alignment = .right
                y=max(a.frame.maxY,b.frame.maxY)+11
            }
            pair(t.title,r.title(tr),head:true)
            v.divider(16,y,348)
            y+=12
            pair(tr.thermal,r.thermal?.caption(tr))
            if r.cpuState == .cpuLimit {pair(tr.cpuDiagnostic.title,t.cpu)}
            else if let diagnostic=r.diagnostic {pair(tr.cpuDiagnostic.title,diagnostic.text(tr))}
            if r.diagnostic==nil || r.speed != nil || r.scheduler != nil {
                pair(t.speed,r.speed.map(tr.percent))
                pair(t.scheduler,r.scheduler.map(tr.percent))
            }
            pair(t.gpu,r.gpu.map{$0 ? t.active:t.clear})
            v.divider(16,y,348)
            let note=r.diagnostic==nil || r.cpuState == .cpuLimit ? t.note:tr.cpuDiagnostic.note
            v.fit(v.prose(note,16,y+12,348).frame.maxY+16)
        } else {
            let report=detail == #selector(showReport(_:))
            v.setFrameSize(.init(width:report ? 328:282,height:60))
            let width=v.bounds.width-32
            v.label(report ? tr.lastReturn:state,16,16,width,13,.semibold)
            v.fit(v.prose(report ? (m.lastReturn ?? tr.noData):statusDetail,16,42,width,
                          secondary:false,size:13).frame.maxY+16)
        }
        let controller=p.contentViewController ?? NSViewController()
        controller.view=v
        if p.contentViewController==nil {p.contentViewController=controller}
        p.contentSize=v.frame.size
    }
}
