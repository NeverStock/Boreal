// SPDX-License-Identifier: GPL-3.0-only
import Foundation

struct Reading {
    var sample: Snapshot?
    var telemetry:Telemetry?
    var phase: Phase = .off
    var closed = false
    var seconds = 0
    var message: Notice?
    var failure = false
    var testComplete = false
    var percent:Int?
    var moving = false
    var returning:Int?
    var probeWatts:Float?
}

struct Settings {
    var enabled: Bool
    var threshold: Int
    var rule: ReturnRule
    var testID: UUID?
    var curve=FanCurve()
    var testOnly: Bool { testID != nil && !enabled }
}

enum Cadence {
    static func interval(_ r:Reading, visible: Bool, enabled:Bool, threshold:Int, failures:Int) -> Double {
        if r.closed { return 8 }
        if r.telemetry != nil && !r.failure {return visible ? 1 : 5}
        if failures>0 { return [1,2,5,10,30][min(4,failures-1)] }
        guard let s=r.sample else { return 2 }
        if r.moving || r.seconds>0 || r.returning==0 { return 0.5 }
        if r.phase.manual { return 1 }
        if enabled {
            let gap=Double(threshold) - Double(max(s.cpu,s.gpu))
            if gap<=6 { return 0.65 }
            if gap<=20 || visible { return 1 }
            return 2
        }
        return visible ? 1 : 5
    }
}

// Written on the main thread and checked on the serial sensor queue.
// No lock is held across sensor I/O or IPC. Only explicit refreshes
// invalidate a reading. Ordinary timer ticks cannot overlap.
final class PollTicket {
    private let lock=NSLock()
    private var invalid=false
    var cancelled:Bool {lock.withLock {invalid}}
    func cancel() {lock.withLock {invalid=true}}
}

// Confined to one serial queue. The privileged connection exists only for a
// short availability check or while Boreal actively owns the fans.
final class Engine {
    private var portable:PortableReader?
    private var board=Device()
    private var lid:UInt32=0
    deinit { if lid != 0 {releaseLid(&lid)} }
    private var link=Link(fd:-1)
    private var regulator=FanRegulator()
    private var verified=false
    private var test:UUID?
    private var passed=false
    private var idle:(at:Double, watts:Float, ceiling:Float, checks:Int)?

    // Cancel only the temporary test demand. Keep real cooling and its history.
    func cancelTest() {
        test=nil
        regulator.testEnd=nil
        passed=false
    }
    @discardableResult func suspend() -> Bool {
        portable=nil
        if !controlModel {return true}
        let ok = releaseSession(&link)==81
        smc_close(&board)
        releaseLid(&lid)
        verified=false
        regulator=FanRegulator()
        idle=nil
        test=nil
        passed=false
        return ok
    }
    private func fault(_ code:Int32, _ s:Snapshot?) -> Reading {
        var reason:Notice
        switch code {
        case -2: reason = .serviceUnavailable
        case 66: reason = .otherController
        case 68: reason = .unknownBuild
        case 82: reason = .releaseFailed
        case 69: reason = .speedFailed
        case -3: reason = .stale
        default: reason = .disconnected
        }
        if !suspend() {reason = .restartMac}
        return Reading(sample:s,message:reason,failure:true)
    }
    func read(_ settings:Settings, allowProbe:Bool=false, ticket:PollTicket?=nil) -> Reading {
        if ticket?.cancelled == true {return Reading()}
        if !controlModel {
            if portable==nil {portable=PortableReader()}
            return Reading(telemetry:portable?.read())
        }
        let start=ProcessInfo.processInfo.systemUptime
        if lidClosedCached(&lid) {
            if !suspend() {return fault(82,nil)}
            return Reading(closed:true)
        }
        // No fast path while the app owns a fan. Explicit refresh, foreground,
        // failure recovery, changes to settings and every test run a full scan.
        if allowProbe, settings.enabled, settings.testID==nil, test==nil, verified,
           board.port != 0, link.fd<0, var q=idle, q.checks<2,
           start>=q.at, start-q.at<5.7,
           ProcessInfo.processInfo.thermalState == .nominal, serviceAvailable() {
            var watts:Float=0
            if coolProbe(board,q.watts,q.ceiling,&watts),
               ProcessInfo.processInfo.systemUptime-q.at < 5.9 {
                q.checks+=1
                idle=q
                return Reading(phase:.ready,probeWatts:watts)
            }
        }
        idle=nil
        var s=Snapshot()
        guard (board.port != 0 || smc_open(&board)), sample(board,&s),
              ProcessInfo.processInfo.systemUptime - start < 1.8 else { return fault(-3,nil) }
        if ticket?.cancelled == true {return Reading()}
        var result=Reading(sample:s)
        guard settings.enabled || settings.testOnly else {
            if link.fd>=0 || verified || test != nil {
                if !suspend() { return fault(82,s) }
            }
            return result
        }
        if link.fd<0 && (s.left.mode != 0 || s.right.mode != 0) {return fault(66,s)}
        if !verified {
            let status=openSession(&link)
            if status != 65 {return fault(status,s)}
            verified=true
        } else if link.fd<0 && !serviceAvailable() {return fault(-2,s)}
        // A stop or a sleep notification may have arrived during the handshake.
        if ticket?.cancelled == true {return Reading()}
        if settings.testID != nil && settings.testID != test {
            test=settings.testID
            regulator.testEnd=ProcessInfo.processInfo.systemUptime + 10
            passed=false
        }
        let now=ProcessInfo.processInfo.systemUptime
        let peak=Double(max(s.cpu,s.gpu))
        let heat=ProcessInfo.processInfo.thermalState
        let current=100*Double(max(s.left.rpm/s.left.max,s.right.rpm/s.right.max))
        let spinning=s.left.rpm>=0.9*s.left.min && s.right.rpm>=0.9*s.right.min
        let demand=regulator.update(peak:peak,watts:Double(s.socWatts),now:now,threshold:settings.threshold,
                                    rule:settings.rule,curve:settings.curve,current:current,spinning:spinning,
                                    thermalWarning:heat == .serious || heat == .critical,testOnly:settings.testOnly)
        if let demand {
            let percent=demand.percent
            // launchd may take time to start the service. Recheck freshness
            // after the handshake, before sending a manual target.
            if ticket?.cancelled == true {return Reading()}
            if link.fd<0 {
                let status=openSession(&link)
                if status != 65 {return fault(status,s)}
            }
            guard ProcessInfo.processInfo.systemUptime-start < 1.8 else {return fault(-3,nil)}
            if ticket?.cancelled == true {return Reading()}
            let reply=boostSession(&link, Int32(percent))
            guard reply==80 || reply==77 else { return fault(reply,s) }
            result.percent=percent
            result.moving=demand.moving
            result.returning=demand.returning
            result.phase = reply==77 ? .running : .ramp
            if let end=regulator.testEnd, reply==77 && (!settings.curve.smooth || (end-now>1.8 && !result.moving)) {
                passed=true
            }
        } else {
            if releaseSession(&link) != 81 { return fault(82,s) }
            result.phase=settings.enabled ? .ready : .off
            let limit=min(58.0,Double(settings.threshold-22))
            if settings.enabled, settings.testID==nil, test==nil, heat == .nominal,
               s.left.mode==0, s.right.mode==0, peak<limit,
               s.socWatts.isFinite, (0..<10).contains(s.socWatts) {
                idle=(now,s.socWatts,Float(min(limit,peak+5)),0)
            }
        }
        if let until=regulator.testEnd {
            result.seconds=max(0,Int(ceil(until-now)))
        } else if test != nil {
            result.testComplete=true
            result.message=passed ? (demand != nil ? .testPassedActive : .testPassed) : .testFailed
            test=nil
            if settings.testOnly { suspend() }
        }
        return result
    }
}
