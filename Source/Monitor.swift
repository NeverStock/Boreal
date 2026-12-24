// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import Combine
// Keep one before/after measurement for the user. A release is only counted
// when the service acknowledged it and both mode bytes then confirm automatic.
struct ReturnSample {
    private var pending:(time:Double, left:Int, right:Int, temperature:Int)?
    var awaiting:Bool {pending != nil}
    private(set) var description: ((Strings)->String)?
    mutating func record(_ reading:Reading, previous:Phase, now:Double) {
        guard !reading.closed, !reading.failure, !reading.testComplete, let s=reading.sample,
              reading.phase == .ready else {
            pending=nil
            return
        }
        let l=Int(s.left.rpm.rounded()), r=Int(s.right.rpm.rounded())
        if previous.manual && s.left.mode==1 && s.right.mode==1 {
            pending=(now,l,r,Int(max(s.cpu,s.gpu).rounded()))
            return
        }
        guard let p=pending, now-p.time>=2 else {return}
        pending=nil
        guard now-p.time<=6, s.left.mode==0, s.right.mode==0 else {return}
        let t=DateFormatter.localizedString(from:Date(),dateStyle:.none,timeStyle:.short)
        description = { tr in
            tr.returnEntry(t, p.temperature) + tr.returnSpeeds(p.left, l, p.right, r)
        }
    }
}

// Only coalesce ordinary presentations. This value cannot defer a sensor
// read or a fan decision. A skipped redraw advances the next poll if needed
// to keep two readings within a two-second display budget.
struct PresentationCadence {
    private var previous:(at:Double, sample:Snapshot)?
    mutating func reset() {previous=nil}

    mutating func deferFrame(_ r:Reading, at time:Double, threshold:Int,
                             unchanged:Bool, diagnostic:Throttling) -> Double? {
        guard unchanged, !r.failure, !r.closed, !r.testComplete, !r.moving,
              r.message==nil, r.phase == .ready || r.phase == .off,
              r.seconds==0, r.returning==nil, r.percent==nil,
              diagnostic.thermal == .nominal, diagnostic.state == .clear,
              diagnostic.diagnostic == .idle || diagnostic.diagnostic == nil,
              let s=r.sample, s.left.mode==0, s.right.mode==0,
              (0..<12).contains(s.socWatts), (0..<60).contains(s.cpu), (0..<60).contains(s.gpu),
              max(s.cpu,s.gpu)<Float(threshold-20),
              s.left.rpm.isFinite, s.right.rpm.isFinite else {reset();return nil}
        guard let last=previous, (0.75...1.25).contains(time-last.at),
              s.socWatts-last.sample.socWatts<4,
              s.cpu-last.sample.cpu<3, s.gpu-last.sample.gpu<3,
              abs(s.left.rpm-last.sample.left.rpm)<100, abs(s.right.rpm-last.sample.right.rpm)<100,
              (s.left.rpm==0)==(last.sample.left.rpm==0),
              (s.right.rpm==0)==(last.sample.right.rpm==0) else {
            previous=(time,s)
            return nil
        }
        // Never defer two samples in succession. Use the existing poll timer.
        reset()
        return min(1,1.96-(time-last.at))
    }
}

final class Monitor:ObservableObject {
    private var cadence=PresentationCadence()
    var rescheduleUpdates:((Bool)->Void)?
    var manualCheck:(()->Void)?
    var updateChecks = !UserDefaults.standard.bool(forKey:"disableReleaseChecks") {
        didSet {
            guard oldValue != updateChecks,!preview else {return}
            UserDefaults.standard.set(!updateChecks,forKey:"disableReleaseChecks")
            rescheduleUpdates?(updateChecks)
        }
    }
    func checkNow() {if !preview {manualCheck?()}}
    let sensorUpdates=SensorUpdates()
    // Publish one complete snapshot only while the panel can display it.
    // The status item is independent and receives only the changed callback.
    private func redraw() { if visible || preview {objectWillChange.send()} }
    var current:Snapshot?
    var telemetry:Telemetry?
    let throttle=ThrottleMonitor()
    var monitoring:Bool {!controlModel}
    private static let supportedHardware=compatible()
    var offersSetup:Bool {
        monitoring && Self.supportedHardware && !covered && telemetry?.fans?.count==2 &&
            telemetry?.fans?.allSatisfy{$0.rpm != nil}==true && cpu != nil && gpu != nil
    }
    var statusReading:String {
        if let cpu {return "\(Int(cpu.rounded()))°"}
        if let gpu {return "GPU \(Int(gpu.rounded()))°"}
        if let load=telemetry?.load {return "CPU "+tr.percent(Int(load.rounded()))}
        return "—"
    }
    var powerText:String {
        guard let w=watts else { return "—" }
        return tr.decimal(Double(w))+" "+tr.watt
    }
    var history=[Point]()
    var phase:Phase = .off
    private var advisory:Notice?
    private var releaseWarning:Notice?
    var note:Notice? {
        get {releaseWarning ?? advisory}
        set {
            if newValue == .releaseFailed || newValue == .restartMac {
                releaseWarning=newValue
                advisory=nil
            } else {advisory=newValue}
        }
    }
    var unconfirmedRelease:Bool {releaseWarning != nil}
    var covered=false
    var seconds=0
    // A presentation change must never restart monitoring or change a fan target.
    @Published var menuBarMode = MenuBarMode.saved {
        didSet {
            guard menuBarMode != oldValue, !preview else {return}
            UserDefaults.standard.set(menuBarMode.rawValue,forKey:MenuBarMode.key)
            updateStatus()
        }
    }
    @Published var showPower = UserDefaults.standard.bool(forKey:"showSoCPower") {
        didSet {
            guard showPower != oldValue, !preview else { return }
            UserDefaults.standard.set(showPower,forKey:"showSoCPower")
            updateStatus()
        }
    }
    @Published var login = LoginItem.enabled
    @Published var requested = false
    var percent:Int?
    var returning:Int?
    private var returnSample=ReturnSample()
    private(set) var lastReturn:String?
    @Published var curve=FanCurve.load(.standard) {
        didSet {
            guard oldValue != curve, !preview else {return}
            curve.save(.standard)
            requestRefresh()
        }
    }
    @Published var threshold=80 {
        didSet {
            if oldValue != threshold {
                UserDefaults.standard.set(threshold,forKey:"threshold")
                requestRefresh()
            }
        }
    }
    @Published var returnRule=ReturnRule(defaults:.standard) {
        didSet {
            if oldValue != returnRule {
                returnRule.save(to:.standard)
                requestRefresh()
            }
        }
    }
    var changed:(()->Void)?
    private let io=DispatchQueue(label:"local.boreal.sensor",qos:.utility)
    private let engine=Engine()
    private let preview=CommandLine.arguments.contains("--preview")
    private var timer:Timer?
    private var inFlight:PollTicket?
    private var panelVisible=false
    private var displayAsleep=false
    private var visible:Bool {panelVisible && !displayAsleep}
    private func updateStatus() {
        if !displayAsleep {changed?()}
    }
    private var began=false
    private var sleeping=false
    private var inactive=false
    private var observers=[NSObjectProtocol]()
    private var activity:NSObjectProtocol?
    private var failures=0
    private var testID:UUID?
    private var paused:Bool {sleeping || inactive}
    private var lastGood=Date.distantPast
    private var lastDelay=1.0
    private(set) var language:LanguageChoice
    private(set) var strings:Strings
    private var tr:Strings {strings}
    var languageChanged:(()->Void)?
    private var localeObserver:NSObjectProtocol?

    // This path only invalidates presentation. It never starts another poll
    // or interrupts an active control session, a countdown or a fan test.
    func setLanguage(_ choice:LanguageChoice, preferred:[String]=Locale.preferredLanguages) {
        let resolved=choice.resolve(preferred)
        guard choice != language || strings != resolved else {return}
        if choice != language && !preview {
            if choice == .system {UserDefaults.standard.removeObject(forKey:LanguageChoice.key)}
            else {UserDefaults.standard.set(choice.rawValue,forKey:LanguageChoice.key)}
        }
        objectWillChange.send()
        language=choice
        guard strings != resolved else {return}
        strings=resolved
        lastReturn=returnSample.description?(strings)
        languageChanged?()
        updateStatus()
    }
    init() {
        let choice=LanguageChoice.saved
        language=choice
        strings=choice.resolve()
        let saved=UserDefaults.standard.integer(forKey:"threshold")
        if CoolingPolicy.choices.contains(saved) {threshold=saved}
        requested = controlModel && !preview && UserDefaults.standard.bool(forKey:"coolingRequested")
        phase = requested ? .starting : .off
    }
    func setLogin(_ desired: Bool) {
        guard !preview else{return}
        do {try LoginItem.set(desired); login=LoginItem.enabled; note=nil}
        catch {login=LoginItem.enabled;note = .loginError}
    }
    func begin() {
        guard !began else {return}
        began=true
        updateDiagnostics()
        localeObserver=NotificationCenter.default.addObserver(
            forName:NSLocale.currentLocaleDidChangeNotification,object:nil,queue:.main
        ) { [weak self] _ in
            if let self, self.language == .system {self.setLanguage(.system)}
        }
        let c=NSWorkspace.shared.notificationCenter
        for event in [NSWorkspace.willSleepNotification,NSWorkspace.didWakeNotification,
                      NSWorkspace.screensDidSleepNotification,NSWorkspace.screensDidWakeNotification,
                      NSWorkspace.sessionDidResignActiveNotification,NSWorkspace.sessionDidBecomeActiveNotification] {
            observers.append(c.addObserver(forName:event,object:nil,queue:.main) { [weak self] _ in
                self?.lifecycle(event)
            })
        }
        requestRefresh()
    }
    private func reportReleaseFailure() {
        guard began else {return}
        redraw()
        note = .releaseFailed
        updateStatus()
    }
    private func releaseControl() {
        inFlight?.cancel()
        io.async { [weak self,engine] in
            guard !engine.suspend() else {return}
            DispatchQueue.main.async { [weak self] in self?.reportReleaseFailure() }
        }
    }
    func lifecycle(_ event:Notification.Name) {
        guard began else {return}
        // Display sleep alone is not system sleep. Keep sampling and cooling
        // even if a background task keeps this Mac awake with a dark screen.
        if event == NSWorkspace.screensDidSleepNotification {
            displayAsleep=true
            updateDiagnostics()
            return
        }
        if event == NSWorkspace.screensDidWakeNotification {
            displayAsleep=false
            updateDiagnostics()
            redraw()
            updateStatus()
            if visible && !paused && inFlight==nil && Date().timeIntervalSince(lastGood)>1 {
                requestRefresh()
            }
            return
        }
        redraw()
        if event == NSWorkspace.willSleepNotification {sleeping=true}
        if event == NSWorkspace.didWakeNotification {sleeping=false}
        if event == NSWorkspace.sessionDidResignActiveNotification {inactive=true}
        if event == NSWorkspace.sessionDidBecomeActiveNotification {inactive=false}
        updateDiagnostics()
        inFlight?.cancel()
        timer?.invalidate()
        timer=nil
        testID=nil
        seconds=0
        telemetry=nil
        current=nil
        percent=nil
        returning=nil
        returnSample=ReturnSample()
        lastReturn=nil
        history.removeAll(keepingCapacity:true)
        covered=paused
        phase=requested ? .starting : .off
        updateActivity()
        updateStatus()
        releaseControl()
        if !paused {requestRefresh()}
    }
    private func updateDiagnostics(occluded:Bool=false) {
        cadence.reset()
        throttle.setVisible(began && (visible || (preview && !displayAsleep)) && !paused,
                            occluded:occluded && began && !paused && !displayAsleep)
    }
    func visibility(_ flag:Bool, occluded:Bool=false) {
        guard flag != panelVisible else {
            if !flag && !occluded {updateDiagnostics()}
            return
        }
        panelVisible=flag
        updateDiagnostics(occluded:occluded)
        if visible {
            login=LoginItem.enabled
            if monitoring && telemetry != nil {redraw()}
            if Date().timeIntervalSince(lastGood)>1 {requestRefresh()}
        }
    }
    private func updateActivity() {
        let need=began && !paused && !covered && (requested || testID != nil) && failures<3
        if need && activity==nil {
            activity=ProcessInfo.processInfo.beginActivity(options:.userInitiatedAllowingIdleSystemSleep,reason:tr.activity)
        }
        if !need, let token=activity { ProcessInfo.processInfo.endActivity(token);activity=nil }
    }
    private func requestRefresh() {
        cadence.reset()
        guard began && !paused else{return}
        timer?.invalidate()
        inFlight?.cancel()
        failures=0
        updateActivity()
        poll(force:true)
    }
    private func poll(force:Bool=false) {
        guard began && !paused else{return}
        // When a refresh supersedes a slow read, its completion will poll
        // once with current settings. Do not enqueue more engine work.
        guard inFlight==nil else {return}
        let ticket=PollTicket()
        inFlight=ticket
        let allowProbe = !force && !visible && !preview && requested && phase == .ready
            && testID==nil && failures==0 && !returnSample.awaiting
        let settings=Settings(enabled:requested,threshold:threshold,rule:returnRule,testID:testID,curve:curve)
        io.async { [self] in
            let result=engine.read(settings,allowProbe:allowProbe,ticket:ticket)
            DispatchQueue.main.async { [self] in
                guard inFlight === ticket else {return}
                inFlight=nil
                guard began else {return}
                if ticket.cancelled || paused {
                    if result.message == .releaseFailed || result.message == .restartMac {
                        reportReleaseFailure()
                    }
                    if !paused {poll(force:true)}
                    return
                }
                apply(result)
            }
        }
    }
    private func apply(_ result:Reading) {
        let now=Date()
        if let watts=result.probeWatts {
            if visible { requestRefresh();return }
            // Keep the live value, but batch menu rendering with the full
            // reading. A spike or sensor error has already forced a full scan.
            current?.socWatts=watts
            // A late timer must not start another six-second interval.
            schedule(min(2,max(0.05,5.9-now.timeIntervalSince(lastGood))),probe:true)
            return
        }
        let previousStatus=(visible || preview) && !monitoring ? PanelStatus(self) : nil
        let awaitingReport=returnSample.awaiting
        returnSample.record(result,previous:phase,now:ProcessInfo.processInfo.systemUptime)
        if awaitingReport && !returnSample.awaiting {lastReturn=returnSample.description?(tr)}
        if result.returning != returning {returning=result.returning}
        telemetry=result.telemetry
        current=result.sample
        if visible && !paused && !preview {
            throttle.refresh(.init(temperature:cpu,load:telemetry?.load,invalid:result.failure || result.closed))
        } else if preview {
            throttle.refresh()
        }
        if result.percent != percent {percent=result.percent}
        if result.closed != covered {covered=result.closed}
        if result.failure || result.closed || result.testComplete {testID=nil}
        if seconds != result.seconds {seconds=result.seconds}
        let retry=requested && (result.failure || result.closed)
        let next:Phase=retry ? .starting : result.phase
        if next != phase {phase=next}
        // Ordinary notices cannot replace a failed handoff. Clear the
        // warning only after a new verified session, or on explicit re-arm
        // from two freshly confirmed automatic fan modes.
        if next.manual || (next == .ready && requested && !result.failure) {releaseWarning=nil}
        let oldFailures=failures
        failures=result.failure ? min(failures+1,6) : 0
        if let msg=result.message {note=msg}
        else if oldFailures>0 || next.manual {advisory=nil}
        if result.sample != nil || result.telemetry != nil {
            if now.timeIntervalSince(lastGood) > max(8,lastDelay*2.5) {history.removeAll(keepingCapacity:true)}
            lastGood=now
            history.append(Point(time:now,cpu:Double(cpu ?? .nan),gpu:Double(gpu ?? .nan)))
            while let first=history.first,now.timeIntervalSince(first.time)>60 || history.count>110 { history.removeFirst() }
        }
        let delay=Cadence.interval(result,visible:visible,enabled:requested,threshold:threshold,failures:failures)
        let stable=previousStatus.map {$0==PanelStatus(self)} ?? false
        updateActivity()
        if visible && !preview && !monitoring && delay==1 && !testing && !returnSample.awaiting && note==nil {
            if let budget=cadence.deferFrame(result,at:ProcessInfo.processInfo.systemUptime,
                                             threshold:threshold,unchanged:stable,diagnostic:throttle.reading) {
                schedule(min(delay,budget),coalesced:true)
                return
            }
        } else {cadence.reset()}
        if visible || preview {
            if stable {
                sensorUpdates.objectWillChange.send()
            } else {
                redraw()
            }
        }
        updateStatus()
        schedule(delay)
    }
    private func schedule(_ delay:Double,probe:Bool=false,coalesced:Bool=false) {
        lastDelay=delay
        let t=Timer(timeInterval:delay,repeats:false) { [weak self] _ in self?.poll() }
        t.tolerance=coalesced ? 0.01 : min(delay*0.14,probe ? 0.08 : 0.45)
        timer=t
        RunLoop.main.add(t,forMode:.common)
    }
    func arm(testOnly:Bool=false) {
        guard controlModel && !preview && canArm && phase == .off else{return}
        redraw()
        releaseWarning=nil
        if testOnly {testID=UUID()}
        else {requested=true;UserDefaults.standard.set(true,forKey:"coolingRequested")}
        phase = .starting
        note=nil
        requestRefresh()
    }
    func test() {
        guard controlModel && !preview && phase == .ready && canArm else{return}
        redraw()
        testID=UUID()
        seconds=10
        note=nil
        requestRefresh()
    }
    var testing:Bool { testID != nil }
    func cancelTest() {
        guard testing else {return}
        if !requested {stop();return}
        redraw()
        testID=nil
        seconds=0
        io.async { [engine] in engine.cancelTest() }
        requestRefresh()
    }
    func stop() {
        guard controlModel else {return}
        redraw()
        testID=nil
        requested=false
        UserDefaults.standard.set(false,forKey:"coolingRequested")
        seconds=0
        note=nil
        phase = .stopping
        releaseControl()
        if paused {phase = .off}
        requestRefresh()
    }
    func shutdown() {
        guard began else {return}
        let center=NSWorkspace.shared.notificationCenter
        for token in observers {center.removeObserver(token)}
        observers.removeAll()
        if let localeObserver {NotificationCenter.default.removeObserver(localeObserver);self.localeObserver=nil}
        began=false
        updateDiagnostics()
        inFlight?.cancel()
        timer?.invalidate()
        updateActivity()
        // Let the serial queue release its connection. A wedged driver must
        // not block application termination indefinitely. The privileged
        // worker independently handles client exit and lost heartbeats.
        let done=DispatchSemaphore(value:0)
        io.async { [engine] in
            if !engine.suspend() {NSLog("Boreal: unconfirmed fan handoff on exit")}
            done.signal()
        }
        if done.wait(timeout:.now()+2) == .timedOut {
            NSLog("Boreal: sensor queue timed out on exit")
        }
    }
}
