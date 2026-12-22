// SPDX-License-Identifier: GPL-3.0-only
import AppKit

// Own the status item only while it is displayed. In hidden mode even the
// first refresh after login must not create a button or format a reading.
@MainActor final class MenuBarItem {
    private(set) var item:NSStatusItem?
    private var mode:MenuBarMode = .hidden
    private var lastSymbol=""
    private var lastTitle=""
    private var lastTip=""
    private var rotor:RotorView?

    // Use a tachometer reading, never the requested speed or controller mode.
    static func fastestRPM(_ sample:Snapshot?,_ telemetry:Telemetry?)->Double {
        func valid(_ v:Float)->Float {v.isFinite && v>0 && v<=30000 ? v:0}
        if let sample {return Double(max(valid(sample.left.rpm),valid(sample.right.rpm)))}
        return Double(telemetry?.fans?.reduce(Float(0)) {max($0,$1.rpm ?? 0)} ?? 0)
    }

    func remove() {
        rotor?.removeFromSuperview()
        rotor=nil
        if let item {NSStatusBar.system.removeStatusItem(item)}
        item=nil
        mode = .hidden
        lastSymbol=""
        lastTitle=""
        lastTip=""
    }

    func render(_ monitor:Monitor, target:AnyObject, action:Selector) {
        let next=monitor.menuBarMode
        guard next != .hidden else {
            if item != nil {remove()}
            return
        }

        let iconOnly=next == .icon
        if mode != next {
            let length = iconOnly ? NSStatusItem.squareLength : NSStatusItem.variableLength
            if let item {item.length=length}
            else {
                let created=NSStatusBar.system.statusItem(withLength:length)
                created.button?.target=target
                created.button?.action=action
                created.button?.sendAction(on:[.leftMouseUp,.rightMouseUp])
                created.button?.font=NSFont.monospacedDigitSystemFont(ofSize:12,weight:.medium)
                item=created
            }
            mode=next
        }

        let rpm = monitor.unconfirmedRelease || monitor.covered ? 0 : Self.fastestRPM(monitor.current,monitor.telemetry)
        let symbol:String
        if monitor.unconfirmedRelease {symbol="exclamationmark.triangle.fill"}
        else if monitor.phase.manual {symbol="fanblades.fill"}
        else if monitor.phase.armed || rpm>0 {symbol="fanblades"}
        else {symbol="thermometer.medium"}
        let imageChanged=lastSymbol != symbol || (rpm>0) != (rotor != nil)
        if imageChanged,let button=item?.button {
            lastSymbol=symbol
            let image=NSImage(systemSymbolName:symbol,accessibilityDescription:"Boreal")
            if rpm>0,let image {
                // Reserve the native symbol's space. The button still draws the
                // readings and handles clicks. Only the fan layer rotates.
                let slot=NSImage(size:image.size,flipped:false) {_ in true}
                slot.isTemplate=true
                slot.accessibilityDescription="Boreal"
                button.image=slot
                if let rotor {rotor.menuSymbol=image}
                else {
                    let view=RotorView(frame:button.bounds)
                    view.autoresizingMask=[.width,.height]
                    view.menuSymbol=image
                    button.addSubview(view)
                    rotor=view
                }
            } else {
                rotor?.removeFromSuperview()
                rotor=nil
                button.image=image
            }
        }
        let tr=monitor.strings
        let title:String
        var tip="Boreal"
        if iconOnly {
            title=""
        } else {
            let reading=monitor.statusReading
            let power=monitor.powerText
            let includePower=monitor.showPower && (!monitor.monitoring || monitor.watts != nil)
            title=" "+reading+(includePower ? "  "+power : "")
            if monitor.monitoring {
                var parts=["Boreal"]
                if let cpu=monitor.cpu {parts.append("CPU \(tr.decimal(Double(cpu))) °C")}
                if let gpu=monitor.gpu {parts.append("GPU \(tr.decimal(Double(gpu))) °C")}
                if monitor.watts != nil {parts.append(tr.socPower+" "+power)}
                parts.append(monitor.monitorHint)
                tip=parts.joined(separator:"\n")
            } else {
                tip="Boreal\nCPU "+reading+"    "+tr.socPower+" "+power+tr.menuHint
            }
        }
        if monitor.unconfirmedRelease,let warning=monitor.note {
            tip="Boreal\n"+tr.notice(warning)
        }
        let titleChanged=lastTitle != title
        if titleChanged {
            item?.button?.title=title
            lastTitle=title
        }
        // AppKit may reset the position when a title is cleared.
        if imageChanged || titleChanged {
            let position:NSControl.ImagePosition = iconOnly ? .imageOnly : .imageLeading
            if item?.button?.imagePosition != position {item?.button?.imagePosition=position}
            rotor?.needsLayout=true
        }
        rotor?.configure(rpm:rpm,color:.labelColor)
        if lastTip != tip {
            item?.button?.toolTip=tip
            lastTip=tip
        }
    }
}
