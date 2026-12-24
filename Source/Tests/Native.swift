// SPDX-License-Identifier: GPL-3.0-only
import AppKit

@main
@MainActor struct NativeTests {
    static func control<T:NSControl>(_ view:NSView,_ name:String)->T {
        view.subviews.compactMap{$0 as? T}.first{$0.action==NSSelectorFromString(name)}!
    }
    static func invoke(_ view:NSView,_ name:String) {
        let c:NSControl=control(view,name)
        precondition(NSApp.sendAction(c.action!,to:c.target,from:c))
    }
    static func chart() {
        let view=TraceView(frame:NSRect(x:0,y:0,width:424,height:110))
        view.wantsLayer=true
        let first=Date()
        var data=(0...60).map {Point(time:first.addingTimeInterval(Double($0)),cpu:42,gpu:53)}
        view.update(history:data,tr:.ru,limit:85)
        view.selectPoint(at:4)
        view.updateLayer()
        let graph=view.layer!.contents as! CGImage
        let overlays=view.layer!.sublayers!
        precondition(overlays.count==2 && overlays.allSatisfy{$0.contents != nil})
        for i in 1...60 {
            view.selectPoint(at:4+CGFloat(i)*387/60)
            view.updateLayer()
            precondition(graph === (view.layer!.contents as! CGImage))
        }
        precondition(overlays[1].frame.maxX<391)
        data.append(Point(time:first.addingTimeInterval(61),cpu:55,gpu:.nan))
        view.update(history:data,tr:.ru,limit:85)
        view.updateLayer()
        precondition(graph !== (view.layer!.contents as! CGImage))
        view.selectPoint(at:nil)
        view.updateLayer()
        precondition((view.layer?.sublayers ?? []).isEmpty)
        view.selectPoint(at:380)
        view.updateLayer()
        view.clear()
        precondition(view.layer?.contents==nil && (view.layer?.sublayers ?? []).isEmpty)
        print("PASS: 60 hover changes keep the chart bitmap, new readings redraw, exit and clear release overlays")
    }
    static func returnField() {
        let model=Monitor()
        model.monitoring=false
        model.current=Snapshot()
        let panel=Panel(model)
        let win=NSWindow(contentRect:panel.bounds,styleMask:[.titled,.closable],backing:.buffered,defer:false)
        win.isReleasedWhenClosed=false
        win.contentView=panel
        win.setFrameOrigin(.init(x:-10000,y:-10000))
        win.orderBack(nil)
        defer {panel.detach();win.close()}
        var changes=[ReturnRule]()
        model.send={ command in
            if case .rule(let enabled,let gap)=command {
                changes.append(ReturnRule(enabled:enabled,gap:gap))
            }
        }
        func input()->ReturnTemperatureField {
            panel.subviews.compactMap{$0 as? ReturnTemperatureField}.first!
        }
        for tr in Strings.allCases {
            model.strings=tr
            for threshold in CoolingPolicy.choices {
                model.threshold=threshold
                panel.sync()
                let field=input()
                let toggle:NSSwitch=control(panel,"automatic:")
                precondition(field.placeholderString=="\(threshold-30)–\(threshold-1)")
                precondition(field.stringValue==String(threshold-model.returnRule.gap))
                precondition(field.frame.maxX<toggle.frame.minX && field.isEditable)
                panel.sync()
                precondition(input()===field)
            }
        }
        precondition(changes.isEmpty)
        model.strings = .ru
        model.threshold=85
        panel.sync()
        func type(_ text:String)->NSTextView {
            let field=input()
            field.selectText(nil)
            let editor=field.currentEditor() as! NSTextView
            editor.selectAll(nil)
            editor.insertText(text,replacementRange:editor.selectedRange())
            return editor
        }
        func enter(_ text:String) {
            let editor=type(text)
            editor.doCommand(by:#selector(NSResponder.insertNewline(_:)))
        }
        precondition(input().stringValue=="77")
        let edit=type("6")
        for t in (1...9).reversed() {
            model.returning=t
            panel.sync()
            precondition(edit.string=="6" && input().currentEditor()===edit && changes.isEmpty)
        }
        model.returning=nil
        edit.insertText("9",replacementRange:edit.selectedRange())
        precondition(changes.isEmpty)
        edit.doCommand(by:#selector(NSResponder.insertNewline(_:)))
        precondition(changes==[ReturnRule(gap:16)] && input().stringValue=="69")
        for text in ["", "7", "69", "-7", "7a", "70.1", "70,0", "77 °C", "54", "85", "7000"] {
            enter(text)
            precondition(input().stringValue=="69" && changes.count==1)
        }
        let esc=type("82")
        esc.doCommand(by:#selector(NSResponder.cancelOperation(_:)))
        precondition(input().stringValue=="69" && changes.count==1)
        enter("55")
        precondition(input().stringValue=="55" && changes.last==ReturnRule(gap:30))
        _=type("84")
        precondition(win.makeFirstResponder(nil))
        precondition(changes.last==ReturnRule(gap:1) && changes.count==3)
        enter(" ７７ ")
        precondition(input().stringValue=="77" && changes.last==ReturnRule(gap:8))
        _=type("65")
        let threshold:NSSegmentedControl=control(panel,"changeThreshold:")
        threshold.selectedSegment=0
        invoke(panel,"changeThreshold:")
        precondition(input().stringValue=="67" && model.returnRule.gap==8)
        let previous=input()
        _=type("59")
        let toggle:NSSwitch=control(panel,"automatic:")
        toggle.state = .off
        invoke(panel,"automatic:")
        precondition(!panel.subviews.contains{$0 is ReturnTemperatureField || $0 is NSStepper || $0 is NSPopUpButton})
        precondition(changes.last==ReturnRule(enabled:false,gap:8))
        let again:NSSwitch=control(panel,"automatic:")
        again.state = .on
        invoke(panel,"automatic:")
        precondition(input().stringValue=="67" && changes.count==6)
        previous.commit?(previous,54)
        precondition(changes.count==6 && input().stringValue=="67")
        print("PASS: typed handoff, commit, Escape, focus loss, invalid input, bounds and all locales, no stale changes")
    }
    static func main() {
        _=NSApplication.shared
        chart()
        returnField()
        let model=Monitor()
        var sent=[WindowCommand]()
        model.send={sent.append($0)}
        let panel=Panel(model)
        for tr in Strings.allCases {
            model.strings=tr
            for count in [0,1,2,3,6,7,16] {
                model.telemetry=Telemetry(cpu:101.7,gpu:52.8,watts:25.8,
                    fans:(0..<count).map{FanDisplay($0,1448,1000,5400)},load:54)
                panel.sync()
                precondition(panel.subviews.filter{$0 is RotorView}.count==min(6,count))
                precondition(!panel.subviews.contains{$0 is NSSwitch || $0 is NSStepper || $0 is NSPopUpButton || $0 is ReturnTemperatureField})
                let rows=panel.subviews.compactMap{$0 as? NSTextField}
                let cpu=rows.first{$0.stringValue==tr.decimal(Double(model.cpu!))}!
                precondition(cpu.frame.width>=ceil((cpu.stringValue as NSString).size(withAttributes:[.font:cpu.font!]).width)+4)
                panel.sync()
                precondition(cpu.superview===panel)
                if count>6 {
                    let next=panel.subviews.compactMap{$0 as? NSButton}.first{$0.tag==1 && $0.action==NSSelectorFromString("turnPage:")}!
                    precondition(NSApp.sendAction(next.action!,to:next.target,from:next))
                    precondition(panel.subviews.filter{$0 is RotorView}.count==min(6,count-6))
                    let prev=panel.subviews.compactMap{$0 as? NSButton}.first{$0.tag == -1 && $0.action==next.action}!
                    precondition(NSApp.sendAction(prev.action!,to:prev.target,from:prev))
                }
            }
            model.telemetry=Telemetry(load:55)
            panel.sync()
            precondition(!panel.subviews.contains{$0 is RotorView || $0 is TraceView})
            let viewport=FormViewport(panel)
            viewport.fitContent(160)
            precondition(panel.enclosingScrollView != nil)
            viewport.fitContent(panel.frame.height)
            precondition(panel.superview===viewport)
            let prefs=Preferences(model)
            precondition(prefs.subviews.compactMap{$0 as? NSPopUpButton}.count==3)
            let language:NSPopUpButton=control(prefs,"language:")
            precondition(language.numberOfItems==LanguageChoice.allCases.count+1)
        }
        precondition(sent.isEmpty)
        print("PASS: native monitoring, multi-fan paging, live labels and short screens across all localizations")
        model.monitoring=false
        model.current=Snapshot()
        model.current?.cpu=72.3
        model.current?.left.max=7826
        model.strings = .ru
        panel.sync()
        model.phase = .running
        model.returning=9
        panel.sync()
        let first=panel.subviews.compactMap{$0 as? RotorView}.first!
        let line=panel.subviews.compactMap{$0 as? NSTextField}.first{$0.stringValue==model.strings.coolingDown(9)}!
        for t in (1...8).reversed() {
            model.returning=t
            panel.sync()
            precondition(line.stringValue==model.strings.coolingDown(t))
            precondition(first.superview===panel && line.superview===panel)
        }
        model.returning=nil
        model.phase = .off
        panel.sync()
        print("PASS: countdown updates the existing caption without rebuilding the panel or restarting rotors")
        let threshold:NSSegmentedControl=control(panel,"changeThreshold:")
        threshold.selectedSegment=2
        invoke(panel,"changeThreshold:")
        precondition(model.threshold==85 && sent.count==1)
        let toggle:NSSwitch=control(panel,"automatic:")
        toggle.state = .off
        invoke(panel,"automatic:")
        precondition(!model.returnRule.enabled && sent.count==2)
        precondition(!panel.subviews.contains{$0 is NSStepper})
        var openings=0
        panel.editCurve={openings+=1}
        invoke(panel,"edit")
        model.testing=true
        invoke(panel,"edit")
        model.testing=false
        model.note = .releaseFailed
        invoke(panel,"edit")
        precondition(openings==1)
        panel.sync()
        precondition(!panel.subviews.compactMap{$0 as? NSButton}.contains{$0.action==NSSelectorFromString("edit")})
        model.note=nil
        panel.sync()
        let draft=CurveEditor(model)
        var finished=0
        draft.finish={finished+=1}
        let start:NSStepper=control(draft,"adjust:")
        start.integerValue=55
        invoke(draft,"adjust:")
        let speed:NSSegmentedControl=control(draft,"changeRate:")
        speed.selectedSegment=2
        invoke(draft,"changeRate:")
        precondition(model.curve==FanCurve() && sent.count==2)
        model.testing=true
        invoke(draft,"apply")
        model.testing=false
        model.monitoring=true
        invoke(draft,"apply")
        model.monitoring=false
        model.note = .releaseFailed
        invoke(draft,"apply")
        model.note=nil
        precondition(finished==0 && sent.count==2)
        invoke(draft,"apply")
        precondition(model.curve.start==55 && model.curve.rate==12 && finished==1 && sent.count==3)
        invoke(draft,"reset")
        invoke(draft,"cancel")
        precondition(model.curve.start==55 && finished==2 && sent.count==3)
        print("PASS: threshold, manual return, draft isolation, cancellation and blocked curve commands")
        for _ in 0..<20 {
            weak var released:Preferences?
            autoreleasepool {
                let prefs=Preferences(model)
                released=prefs
                let before=sent.count
                let checks:NSSwitch=control(prefs,"checks:")
                checks.state = .off
                invoke(prefs,"checks:")
                invoke(prefs,"checkNow")
                precondition(!model.updateChecks && sent.count==before+2)
                guard case .checkNow=sent.last! else {preconditionFailure()}
                let on:NSSwitch=control(prefs,"checks:")
                on.state = .on
                invoke(prefs,"checks:")
                let viewport=FormViewport(prefs)
                let menu:NSPopUpButton=control(prefs,"menuMode:")
                menu.selectItem(withTag:2)
                invoke(prefs,"menuMode:")
                precondition(model.menuBarMode == .hidden && prefs.superview===viewport)
                model.menuBarMode = .readings
                prefs.sync()
                let power:NSSwitch=control(prefs,"power:")
                power.state = .on
                invoke(prefs,"power:")
                precondition(model.showPower)
            }
            precondition(released==nil)
        }
        panel.detach()
        print("PASS: menu controls and 20 complete releases of the preferences view hierarchy")
    }
}
