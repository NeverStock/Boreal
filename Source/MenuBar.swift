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

    func render(_ monitor:Monitor, target:AnyObject, action:Selector) {
        let next=monitor.menuBarMode
        guard next != .hidden else {
            if let item {
                NSStatusBar.system.removeStatusItem(item)
                self.item=nil
                mode = .hidden
                lastSymbol=""
                lastTitle=""
                lastTip=""
            }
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

        let symbol = monitor.unconfirmedRelease ? "exclamationmark.triangle.fill" : monitor.phase.manual ? "fanblades.fill" : (monitor.phase.armed ? "fanblades" : "thermometer.medium")
        let imageChanged=lastSymbol != symbol
        if imageChanged {
            lastSymbol=symbol
            item?.button?.image=NSImage(systemSymbolName:symbol,accessibilityDescription:"Boreal")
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
        }
        if lastTip != tip {
            item?.button?.toolTip=tip
            lastTip=tip
        }
    }
}
