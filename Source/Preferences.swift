// SPDX-License-Identifier: GPL-3.0-only
import AppKit

final class Preferences:NativeForm {
    private let m:Monitor
    private var tr:Strings {m.strings}
    private struct Options:Equatable {
        let tr:Strings
        let language:LanguageChoice
        let theme:AppTheme
        let menu:MenuBarMode
        let login,failed,power,updateChecks,showSwitch:Bool
    }
    private var displayed:Options?
    init(_ monitor:Monitor) {
        m=monitor
        super.init(frame:NSRect(x:0,y:0,width:460,height:370))
        sync()
    }
    required init?(coder:NSCoder){nil}

    private func picker<T:Equatable>(_ title:String,_ options:[T],_ current:T,_ name:(T)->String,
                                     _ action:Selector,_ y:CGFloat,separate:Bool=false) {
        let menu=NSPopUpButton(frame:.zero,pullsDown:false)
        for (i,value) in options.enumerated() {
            if i==1 && separate {menu.menu?.addItem(.separator())}
            let item=NSMenuItem(title:name(value),action:nil,keyEquivalent:"")
            item.tag=i
            menu.menu?.addItem(item)
        }
        menu.selectItem(withTag:options.firstIndex(of:current) ?? 0)
        menu.isBordered=false
        menu.alignment = .right
        menu.setAccessibilityLabel(title)
        menu.target=self
        menu.action=action
        let width=min(230,max(125,min(menu.fittingSize.width+5,369-measure(title))))
        label(title,32,y+10,379-width)
        place(menu,433-width,y+5,width,27)
    }

    func sync() {
        #if BOREAL_PANEL
        let theme=m.theme
        #else
        let theme=AppTheme.saved
        #endif
        let key=Options(tr:tr,language:m.language,theme:theme,menu:m.menuBarMode,login:m.login,
            failed:m.note == .loginError,power:m.showPower,updateChecks:m.updateChecks,
            showSwitch:m.menuBarMode == .readings && (!m.monitoring || m.watts != nil || m.showPower))
        guard displayed != key else {return}
        displayed=key
        clearRows()
        let first=card(20,20,420,74)
        label(tr.launchAtLogin,32,31,344)
        toggle(tr.launchAtLogin,#selector(login(_:)),390,28,m.login,small:true)
        var y:CGFloat=57
        if key.failed {y=prose(tr.notice(.loginError),32,y,396).frame.maxY+9}
        divider(32,y,396)
        picker(tr.menuBar,MenuBarMode.allCases,key.menu,{$0.title(tr)},#selector(menuMode(_:)),y)
        y+=37
        if key.showSwitch {
            divider(32,y,396)
            label(tr.showPower,32,y+10,344)
            toggle(tr.showPower,#selector(power(_:)),390,y+8,key.power,small:true)
            y+=37
        }
        first.setFrameSize(NSSize(width:420,height:y-20))
        y=prose(key.menu == .hidden ? tr.hiddenMenuHint:tr.closeHint,30,y+8,400).frame.maxY+28
        card(20,y,420,74)
        picker(tr.language,LanguageChoice.allCases,m.language,{$0.title(tr)},#selector(language(_:)),y,separate:true)
        divider(32,y+37,396)
        picker(tr.appearance,AppTheme.allCases,theme,{$0.title(tr)},#selector(appearanceChoice(_:)),y+37)
        y+=90
        card(20,y,420,74)
        label(tr.updates.daily,32,y+10,344)
        toggle(tr.updates.daily,#selector(checks(_:)),390,y+8,key.updateChecks,small:true)
        divider(32,y+37,396)
        let buttonWidth=min(307,max(105,measure(tr.updates.check)+34))
        label("GitHub",32,y+47,88,12,.regular,true)
        push(tr.updates.check,#selector(checkNow),433-buttonWidth,y+42,buttonWidth)
        y+=94
        divider(0,y,460)
        let version=Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? ""
        label("Boreal "+version,20,y+21,152,12,.regular,true)
        let width=min(255,max(110,measure(tr.quit)+32))
        push(tr.quit,#selector(quit),445-width,y+15,width)
        fit(y+57)
    }
    @objc private func checks(_ sender:NSSwitch) {m.updateChecks=sender.state == .on;sync()}
    @objc private func checkNow() {m.checkNow()}
    @objc private func login(_ s:NSSwitch) {
        m.setLogin(s.state == .on)
        s.state=m.login ? .on:.off
        sync()
    }
    @objc private func power(_ s:NSSwitch) {m.showPower=s.state == .on;sync()}
    @objc private func menuMode(_ s:NSPopUpButton) {
        guard MenuBarMode.allCases.indices.contains(s.selectedTag()) else {return}
        m.menuBarMode=MenuBarMode.allCases[s.selectedTag()]
        sync()
    }
    @objc private func language(_ s:NSPopUpButton) {
        guard LanguageChoice.allCases.indices.contains(s.selectedTag()) else {return}
        m.setLanguage(LanguageChoice.allCases[s.selectedTag()])
        sync()
    }
    @objc private func appearanceChoice(_ s:NSPopUpButton) {
        guard !CommandLine.arguments.contains("--preview"),AppTheme.allCases.indices.contains(s.selectedTag()) else {return}
        let value=AppTheme.allCases[s.selectedTag()]
        #if BOREAL_PANEL
        m.send(.appearance(value))
        #else
        UserDefaults.standard.set(value.rawValue,forKey:"appearance")
        #endif
        value.apply()
    }
    @objc private func quit() {
        #if BOREAL_PANEL
        m.send(.quit)
        #else
        NSApp.terminate(nil)
        #endif
    }
}
