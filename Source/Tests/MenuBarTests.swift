// SPDX-License-Identifier: GPL-3.0-only
import AppKit

// The command-line test has its own preferences and a mock controller.
@main enum MenuBarTests {
    @MainActor static func main() {
        _=NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        let defaults=UserDefaults.standard
        let key=MenuBarMode.key
        let powerKey="showSoCPower"
        let saved=defaults.object(forKey:key), power=defaults.object(forKey:powerKey)
        defer {
            defaults.set(saved,forKey:key)
            defaults.set(power,forKey:powerKey)
        }
        defaults.removeObject(forKey:key)
        precondition(Monitor().menuBarMode == .readings)
        defaults.set("unknown",forKey:key)
        precondition(Monitor().menuBarMode == .readings)
        defaults.set("hidden",forKey:key)
        defaults.set(true,forKey:powerKey)
        for tr in Strings.allCases {
            precondition(!tr.menuBar.isEmpty && tr.hiddenMenuHint.contains("Boreal") && tr.hiddenMenuHint.contains("⌘Q"))
            precondition(Set(MenuBarMode.allCases.map {$0.title(tr)}).count==3)
        }
        print("PASS: menu defaults, unknown setting recovery and all 16 languages")
        let m=Monitor()
        let menu=MenuBarItem()
        @MainActor func render() {menu.render(m,target:NSApp!,action:#selector(NSApplication.unhide(_:)))}
        m.changed=render
        defer {m.changed=nil}
        render()
        precondition(menu.item==nil && m.showPower && m.menuBarMode == .hidden)
        m.begin()
        func spin() {RunLoop.main.run(until:Date().addingTimeInterval(0.28))}
        spin()
        precondition(menu.item==nil && m.requested && m.phase == .ready && m.current != nil)
        m.lifecycle(NSWorkspace.willSleepNotification)
        m.lifecycle(NSWorkspace.didWakeNotification)
        spin()
        precondition(menu.item==nil && m.requested && m.phase == .ready && m.current != nil)
        print("PASS: hidden launch, sleep and wake continue monitoring without a status item")
        let threshold=m.threshold, history=m.history.count, curve=m.curve
        m.menuBarMode = .readings
        let first=menu.item!
        let title=first.button!.title
        precondition(title.contains("50°") && title.contains(m.powerText))
        m.menuBarMode = .icon
        precondition(first===menu.item && first.button!.title.isEmpty && first.button!.toolTip=="Boreal")
        precondition(first.button!.image != nil && first.button!.imagePosition == .imageOnly)
        precondition(Monitor().menuBarMode == .icon)
        m.menuBarMode = .hidden
        precondition(menu.item==nil && Monitor().menuBarMode == .hidden)
        m.menuBarMode = .readings
        precondition(menu.item !== first && menu.item?.button?.title==title && m.showPower)
        m.showPower=false
        m.menuBarMode = .hidden
        m.menuBarMode = .icon
        m.menuBarMode = .readings
        precondition(menu.item?.button?.title==" 50°" && !Monitor().showPower)
        precondition(m.requested && m.threshold==threshold && m.curve==curve && m.history.count==history)
        print("PASS: live remove, icon without readings, restore title, independent power setting")
        let button=menu.item!.button!
        func rotor()->RotorView? {button.subviews.compactMap{$0 as? RotorView}.first}
        let snapshot=m.current!
        let phase=m.phase
        precondition(rotor() != nil && rotor()!.hitTest(.zero)==nil)
        let stableTitle=button.title
        m.current!.left.rpm=0
        m.current!.right.rpm=0
        m.phase = .running
        render()
        precondition(rotor()==nil && button.image != nil && button.title==stableTitle)
        m.phase = .off
        m.current!.right.rpm=3150
        render()
        precondition(MenuBarItem.fastestRPM(m.current,nil)==3150 && rotor() != nil)
        m.current!.left.rpm=4700
        precondition(MenuBarItem.fastestRPM(m.current,nil)==4700)
        m.current!.left.rpm = .nan
        m.current!.right.rpm = .infinity
        render()
        precondition(rotor()==nil && button.title==stableTitle)
        m.current=nil
        render()
        precondition(rotor()==nil)
        var portable=Telemetry()
        precondition(MenuBarItem.fastestRPM(nil,portable)==0)
        portable.fans=[]
        precondition(MenuBarItem.fastestRPM(nil,portable)==0)
        portable.fans=[FanDisplay(0,1200,nil,nil)]
        precondition(MenuBarItem.fastestRPM(nil,portable)==1200)
        portable.fans?.append(contentsOf:[FanDisplay(1,nil,nil,nil),FanDisplay(2,3500,nil,nil)])
        precondition(MenuBarItem.fastestRPM(nil,portable)==3500)
        m.current=snapshot
        m.phase=phase
        m.covered=true
        render()
        precondition(rotor()==nil)
        m.covered=false
        render()
        precondition(rotor() != nil)
        m.menuBarMode = .icon
        precondition(rotor() != nil && button.title.isEmpty)
        m.menuBarMode = .readings
        precondition(rotor() != nil && button.title==stableTitle)
        print("PASS: menu rotation follows measured RPM under automatic and manual cooling, including fanless and missing data")
        m.note = .releaseFailed
        m.menuBarMode = .icon
        precondition(rotor()==nil && button.image != nil)
        precondition(menu.item?.button?.toolTip?.contains(m.strings.notice(.releaseFailed))==true)
        m.menuBarMode = .hidden
        precondition(menu.item==nil && m.unconfirmedRelease)
        m.shutdown()
        print("PASS: warnings survive menu changes and do not recreate a hidden status item")
    }
}
