// SPDX-License-Identifier: GPL-3.0-only
import AppKit

// Independent of the sensor loop. The check can be requested even when the
// menu bar item is hidden or the main window has never been opened.
enum UpdateRequest:Codable {
    case check(manual:Bool,language:Strings,theme:AppTheme)
    case cancelAutomatic
}

#if !BOREAL_PANEL
@MainActor final class UpdateSchedule {
    static let day:TimeInterval=24*60*60
    static let key="nextReleaseCheck"
    private let defaults:UserDefaults
    private var timer:Timer?
    private var channel:WindowLink?
    private var child:Process?
    private var enabled=false
    var check:(()->Void)?
    init(defaults:UserDefaults = .standard) {self.defaults=defaults}

    static func delay(next:Date?,now:Date)->TimeInterval {
        guard let next else {return 45}
        return min(day,max(45,next.timeIntervalSince(now)))
    }
    func schedule(_ on:Bool) {
        enabled=on
        timer?.invalidate()
        timer=nil
        guard on else {channel?.post(UpdateRequest.cancelAutomatic);return}
        let delay=Self.delay(next:defaults.object(forKey:Self.key) as? Date,now:Date())
        let timer=Timer(timeInterval:delay,repeats:false) { [weak self] _ in
            MainActor.assumeIsolated {self?.due()}
        }
        timer.tolerance=min(delay/5,600)
        RunLoop.main.add(timer,forMode:.common)
        self.timer=timer
    }
    private func due() {
        guard enabled else {return}
        // Skip a day rather than repeat a prompt or retry rapidly offline.
        recordAttempt()
        if channel==nil {check?()}
    }
    func recordAttempt() {
        defaults.set(Date().addingTimeInterval(Self.day),forKey:Self.key)
        if enabled {schedule(true)}
    }
    func start(executable:URL,manual:Bool,language:Strings,theme:AppTheme)->Bool {
        let request=UpdateRequest.check(manual:manual,language:language,theme:theme)
        if let channel,!channel.closed {
            if manual {channel.post(request)}
            return !channel.closed
        }
        guard let (link,input)=WindowLink.pair() else {return false}
        defer {try? input.close()}
        let p=Process()
        p.executableURL=executable
        p.arguments=["--updates"]
        p.standardInput=input
        p.standardOutput=FileHandle.nullDevice
        p.standardError=FileHandle.nullDevice
        do {try p.run()} catch {link.finish();return false}
        child=p
        channel=link
        // No messages or commands are accepted from the network process.
        link.receive={_ in false}
        link.disconnected={ [weak self,weak link] in
            guard let self,self.channel===link else {return}
            self.channel=nil
            self.child=nil
        }
        link.post(request)
        if manual {recordAttempt()}
        return !link.closed
    }
    func shutdown() {
        timer?.invalidate()
        timer=nil
        enabled=false
        check=nil
        channel?.finish()
    }
}
#endif
