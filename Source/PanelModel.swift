// SPDX-License-Identifier: GPL-3.0-only
// Presentation only. This target links neither the sensor reader nor the
// service client. The menu process owns preferences and acknowledges edits.
import AppKit

final class Monitor {
    let throttle=ThrottleMonitor()
    var send:(WindowCommand)->Void={_ in}
    var languageChanged:(()->Void)?
    private var receiving=false
    var monitoring=true,covered=false,requested=false,testing=false,login=false
    var current:Snapshot?
    var telemetry:Telemetry?
    var history=[Point]()
    var phase:Phase = .off
    var seconds=0
    var returning:Int?,percent:Int?
    var lastReturn:String?
    var note:Notice?
    var unconfirmedRelease:Bool {note == .releaseFailed || note == .restartMac}
    var language:LanguageChoice = .system
    var strings:Strings = .en
    var theme:AppTheme = .system
    var offersSetup=false
    var threshold=80 {didSet {if !receiving && oldValue != threshold {send(.threshold(threshold))}}}
    var returnRule=ReturnRule() {
        didSet {if !receiving && oldValue != returnRule {send(.rule(enabled:returnRule.enabled,gap:returnRule.gap))}}
    }
    var curve=FanCurve() {didSet {if !receiving && oldValue != curve {send(.curve(curve))}}}
    var menuBarMode:MenuBarMode = .readings {didSet {if !receiving && oldValue != menuBarMode {send(.menu(menuBarMode))}}}
    var updateChecks=true {didSet {if !receiving && oldValue != updateChecks {send(.updateChecks(updateChecks))}}}
    func checkNow() {send(.checkNow)}
    var showPower=false {didSet {if !receiving && oldValue != showPower {send(.power(showPower))}}}

    func setLanguage(_ value:LanguageChoice) {send(.language(value))}
    func setLogin(_ value:Bool) {send(.login(value))}
    func arm(testOnly:Bool=false) {send(testOnly ? .testOnly:.arm)}
    func test() {send(.test)}
    func cancelTest() {send(.cancelTest)}
    func stop() {send(.stop)}
    func accept(_ s:WindowState,options:WindowOptions,pending:Bool) {
        receiving=true
        defer {receiving=false}
        monitoring = !s.control
        offersSetup=s.offersSetup
        requested=s.requested
        covered=s.covered
        testing=s.testing
        login=options.login
        phase=s.phase
        seconds=s.seconds
        returning=s.returning
        percent=s.percent
        note=s.note
        lastReturn=s.lastReturn
        language=options.language
        if strings != options.strings {strings=options.strings; languageChanged?()}
        if !pending {
            if threshold != options.threshold {threshold=options.threshold}
            let rule=ReturnRule(enabled:options.automatic,gap:options.gap)
            if returnRule != rule {returnRule=rule}
            if curve != options.curve {curve=options.curve}
            if menuBarMode != options.menu {menuBarMode=options.menu}
            updateChecks=options.updateChecks
            if showPower != options.showPower {showPower=options.showPower}
            if theme != options.theme {theme=options.theme;theme.apply()}
        }
        current=nil
        telemetry=nil
        if s.control && s.hasSample,let fans=s.fans,fans.count==2 {
            var snapshot=Snapshot()
            snapshot.cpu=s.cpu ?? .nan
            snapshot.gpu=s.gpu ?? .nan
            snapshot.socWatts=s.watts ?? .nan
            func display(_ f:FanDisplay,_ mode:Int32?)->Fan {
                Fan(rpm:f.rpm ?? .nan,target:0,min:f.minimum ?? 0,max:f.maximum ?? 0,mode:mode ?? -1)
            }
            snapshot.left=display(fans[0],s.leftMode)
            snapshot.right=display(fans[1],s.rightMode)
            current=snapshot
        } else if !s.control && s.telemetry {
            telemetry=Telemetry(cpu:s.cpu,gpu:s.gpu,watts:s.watts,fans:s.fans,load:s.load)
        }
        let reading=Throttling(thermal:s.thermal.flatMap(ProcessInfo.ThermalState.init(rawValue:)),
            speed:s.speed,scheduler:s.scheduler,gpu:s.gpuLimit,diagnostic:s.diagnostic)
        if reading != throttle.reading {throttle.reading=reading}
        let fresh = !s.history.points.isEmpty || history.count != s.history.count
        if fresh {s.history.apply(to:&history)}
    }
}
