// SPDX-License-Identifier: GPL-3.0-only
import Foundation

struct ReturnRule: Equatable {
    static let range = 1...30
    static let defaultGap = 8
    static let delay = 10.0
    static let maxRecheck = 3.0
    var enabled: Bool
    private(set) var gap: Int

    init(enabled: Bool = true, gap: Int = defaultGap) {
        self.enabled = enabled
        self.gap = Self.range.contains(gap) ? gap : Self.defaultGap
    }
    init(defaults: UserDefaults) {
        self.init(enabled: defaults.object(forKey:"autoReturn") == nil || defaults.bool(forKey:"autoReturn"),
                  gap: defaults.integer(forKey:"returnGap"))
    }
    func save(to defaults: UserDefaults) {
        defaults.set(enabled,forKey:"autoReturn")
        defaults.set(gap,forKey:"returnGap")
    }
    func temperature(for threshold: Int) -> Int { threshold - gap }
    mutating func adjustTemperature(by delta: Int) {
        gap = min(Self.range.upperBound, max(Self.range.lowerBound,gap - delta))
    }
}

struct CoolingPolicy {
    static let choices = [75, 80, 85]
    var boost = false
    var coldSince: TimeInterval?
    var testEnd: TimeInterval?
    private var lastThreshold: Int?
    private var lastRule: ReturnRule?
    private var lowPower=Double.infinity
    private var previousPeak:Double?
    private var risingAt:Double?
    private(set) var checking=false

    mutating func desired(peak: Double, threshold: Int, time: TimeInterval,
                          rule: ReturnRule = ReturnRule(), precool:Bool=false,
                          watchPower:Double?=nil) -> Bool {
        guard peak.isFinite, (5...130).contains(peak), Self.choices.contains(threshold) else {
            self = Self()
            return false
        }
        checking=false
        if lastRule != rule || lastThreshold != threshold {
            coldSince = nil
            lastRule = rule
            lastThreshold = threshold
        }
        if let end = testEnd, time >= end { testEnd = nil }
        if peak >= Double(threshold) || precool {
            boost = true
            coldSince = nil
        } else if boost && rule.enabled && peak <= Double(rule.temperature(for:threshold)) {
            if coldSince == nil {
                coldSince=time
                lowPower = .infinity
                risingAt=nil
                previousPeak=nil
            }
            let valid=watchPower.flatMap { (0...500).contains($0) ? $0 : nil }
            if let w=valid {
                lowPower=min(lowPower,w)
                if let previousPeak, peak-previousPeak>=1.5 {risingAt=time}
            }
            previousPeak=peak
            if let start=coldSince, time-start>=ReturnRule.delay {
                // Die temperature can lead the power sensor by one sample.
                // Wait briefly for corroboration, never reset the 10 s clock
                // just because the power reading fluctuated.
                if let w=valid, time-start<ReturnRule.delay+ReturnRule.maxRecheck {
                    let returned=lowPower<=25 && w>=35 && w-lowPower>=15
                    let rising=lowPower<=25 && peak>=Double(rule.temperature(for:threshold)-12) &&
                        time-(risingAt ?? -Double.infinity)<=1.0
                    checking=returned || rising
                }
                if !checking {
                    coldSince=nil
                    boost=false
                }
            }
        } else {
            // With auto-return off, cooling remains latched only after actual cooling demand.
            coldSince = nil
        }
        return boost || testEnd != nil
    }
}

// The start temperature and automatic hand-back remain independent settings.
// Percentages refer to the hardware maximum of each fan.
enum Stabilization: String, Codable {
    case off, steady, early
}

struct FanCurve: Equatable, Codable {
    // Optional to read all previously saved v1 curves without resetting their points.
    var stabilization:Stabilization?
    var mode:Stabilization { smooth ? (stabilization ?? .early) : .off }
    func earlyThreshold(_ threshold:Int, _ rule:ReturnRule) -> Int {
        let offset=rule.enabled ? min(7,rule.gap-1) : 7
        return threshold-offset
    }
    var smooth=true
    var start=40
    var middle=65
    var span=5
    var rate=8
    static let rates=[5,8,12]
    var valid:Bool {
        (35...55).contains(start) && (60...90).contains(middle) &&
        (2...15).contains(span) && Self.rates.contains(rate)
    }
    static func load(_ defaults:UserDefaults) -> Self {
        guard let bytes=defaults.data(forKey:"fanCurveV1"),
              let value=try? JSONDecoder().decode(Self.self,from:bytes),
              value.valid else {return Self()}
        return value
    }
    func save(_ defaults:UserDefaults) {
        if valid, let data=try? JSONEncoder().encode(self) { defaults.set(data,forKey:"fanCurveV1") }
    }
    func full(_ threshold:Int)->Int { min(90,threshold+span) }
    func midpoint(_ threshold:Int)->Double { Double(threshold+full(threshold))/2 }
    func goal(_ peak:Double, _ threshold:Int) -> Double {
        guard smooth, valid, peak.isFinite, CoolingPolicy.choices.contains(threshold) else {return 100}
        let x=min(1,max(0,(peak-Double(threshold))/Double(full(threshold)-threshold)))
        return x<=0.5 ? Double(start)+2*x*Double(middle-start)
                      : Double(middle)+(2*x-1)*Double(100-middle)
    }
}

// Keep fractional progress when the GUI refreshes faster than the controller.
// The time cap prevents a long pause from becoming a single large RPM change.
struct FanRamp {
    private(set) var value:Double?
    private var previousTime:Double?
    mutating func update(goal:Double, current:Double, now:Double, rate:Int, immediate:Bool, spinning:Bool=true,
                         descent:Double=5) -> Int {
        let target=min(100,max(30,goal))
        // A stopped fan can take several seconds to start. Do not bank that
        // time as progress or let it catch up to a much higher setpoint.
        let old=value ?? (spinning ? min(100,max(30,current)) : 30)
        let dt=min(1,max(0,now-(previousTime ?? now)))
        previousTime=now
        let delta=target-old
        let step=delta>=0 ? Double(rate)*dt : min(descent,Double(rate)*0.65)*dt
        let next:Double
        if immediate {next=100}
        else if !spinning && delta>0 {next=old}
        else if abs(delta)<0.5 && target<100 {next=old}
        else {next=old+max(-step,min(step,delta))}
        value=next
        return Int(next.rounded())
    }
}

// Only the additional cooling demand is filtered. The raw curve, emergency
// trigger, and the independent system fan floor are never filtered away.
private struct ThermalBalance {
    private var last:Double?
    private var hotSince:Double?
    private var averageWatts:Double?
    private var temperature:Double?
    private var trim=0.0
    private var fallingSince:Double?
    private var dt=0.0

    mutating func observe(peak:Double, watts:Double, now:Double) -> Bool {
        if let last, now < last || now-last>4 {self=Self()}
        dt=max(0,now-(last ?? now))
        last=now
        let old=temperature ?? peak
        temperature=old+(peak-old)*(1-exp(-dt/3))
        if watts.isFinite && (0...500).contains(watts) {
            // Clip the input to the range useful for this fan profile, so a
            // very large sample cannot hold the filter high for a long time.
            let sample=min(65,watts)
            let prior=averageWatts ?? sample
            averageWatts=prior+(sample-prior)*(1-exp(-dt/5))
            if sample>=35 {
                if hotSince==nil {hotSince=now}
            } else {hotSince=nil}
        } else {
            averageWatts=nil
            hotSince=nil
        }
        guard let hotSince else {return false}
        return now-hotSince>=3
    }

    mutating func idle() {
        trim=0
        fallingSince=nil
    }

    mutating func demand(base:Double, peak:Double, threshold:Int, start:Int,
                         previous:Double?, spinning:Bool, now:Double) -> (goal:Double,descent:Double) {
        let watts=averageWatts ?? 0
        let error=(temperature ?? peak)-Double(threshold)
        let floor=Double(start)
        let normal=max(floor,min(82,40+1.5*(watts-30)))
        // A slow integral term learns the offset needed at this workload.
        // Ignore the first degree of error either way and stop integrating
        // into saturation. Do not accumulate while the fans are starting.
        let deviation=max(0,error-1)+min(0,error+1)
        // During a slow descent the actual command can be far above the
        // estimate. Do not mistake that temporary extra cooling for evidence
        // that even the estimated steady-state demand was too high.
        if spinning, let previous, (deviation<0 ? abs(previous-normal-trim)<3 : previous<99) {
            let step=min(0.55,max(-0.55,0.14*deviation))*dt
            trim=min(96-normal,max(max(-15,floor-normal),trim+step))
        }
        let cold=peak<Double(threshold-5) && (watts<28 || peak<Double(threshold-10))
        if cold {
            fallingSince=nil
            trim*=exp(-dt/4)
            return (base,5)
        }
        let estimate=min(96,normal+trim+1.35*max(0,error))
        let requested=max(base,estimate)
        guard let previous else {return (requested,0.8)}
        // A persistent fall is required. Small deviations do not restart the
        // ramp. A rising temperature always overrides the hold immediately.
        if requested<previous-2 {
            if fallingSince==nil {fallingSince=now}
            if now-(fallingSince ?? now)<4 {return (previous,0.8)}
        } else {
            fallingSince=nil
            if requested<100 && requested<previous+1.5 {return (max(base,previous),0.8)}
        }
        return (requested,0.8)
    }
}

// F0Tg/F1Tg reflect our own command in manual mode. Estimate the OS
// speed at hand-back without momentarily handing the fans back to probe it.
// Speeds are fractions of each fan maximum expressed in percentage points.
private struct Handoff {
    private var entry:Double?
    private var previous:Double?
    private var exposure=0.0
    private var prediction:Double?
    private var observation:(time:Double, forecast:Double, start:Double)?
    private var correction:(time:Double, amount:Double, start:Double)?

    mutating func idle(now:Double, actual:Double, peak:Double, threshold:Int) {
        if let prediction, let entry {
            observation=(now,prediction,entry)
        }
        self.entry=nil
        previous=nil
        prediction=nil
        exposure=0
        // Only use settled automatic RPM from the same uninterrupted session.
        guard let pending=observation, now-pending.time>=2 else {return}
        observation=nil
        guard now-pending.time<=6, peak<Double(threshold), (28...101).contains(actual) else {return}
        let error=min(12,max(-12,actual-pending.forecast))
        correction=(now,0.5*error,pending.start)
    }

    mutating func update(now:Double, actual:Double, peak:Double, watts:Double,
                         coldSince:Double?, base:Double, previousCommand:Double?) -> (Double,Double)? {
        if entry==nil {
            entry=min(100,max(30,actual))
            observation=nil
        }
        let start=entry ?? 30
        let dt=min(2,max(0,now-(previous ?? now)))
        previous=now
        guard let since=coldSince else {
            prediction=nil
            let heat=min(1,max(0,(peak-70)/15))
            let power=watts.isFinite ? min(1,max(0,(watts-22)/20)) : heat
            exposure=min(360,exposure+dt*heat*power)
            return nil
        }
        let last=previousCommand ?? start
        if prediction==nil {
            // Initial tuning from this Mac: at idle RPM short bursts often
            // leave the OS target unchanged. A warm start needs more margin.
            let grace=90*min(1,max(0,(48-start)/15))
            // Scale the estimated rise down after a cool start. At lower
            // entry speeds this Mac took longer to raise its automatic target.
            let rate=0.08+0.08*min(1,max(0,(start-38)/10))
            let rise=rate*max(0,exposure-grace)
            let estimate=max(start,min(82,start+rise))
            prediction=estimate
        }
        var forecast=prediction ?? start
        if let c=correction, (0...600).contains(now-c.time), abs(c.start-start)<8 {
            forecast+=c.amount
        }
        // Once below the return threshold the prediction can only brake the
        // descent. It can never request an increase or extend the 10s timer.
        let end=min(last,max(base,start,forecast))
        let remaining=max(1,ReturnRule.delay-1-(now-since))
        return (end,min(5,max(0.8,(last-end)/remaining)))
    }
}

struct FanDemand {
    var percent:Int
    var moving:Bool
    var returning:Int?
}

// This is also the entry point used by the closed-loop tests. All state
// belongs to one cooling session and lives on the existing sampling queue.
struct FanRegulator {
    private var policy=CoolingPolicy()
    private var ramp=FanRamp()
    private var balance=ThermalBalance()
    private var handoff=Handoff()
    private var lastCurve:FanCurve?
    private var lastThreshold:Int?
    private var entrySpeed=30.0
    private var resumedUntil=0.0
    var testEnd:Double? {
        get {policy.testEnd}
        set {policy.testEnd=newValue}
    }
    mutating func update(peak:Double, watts:Double, now:Double, threshold:Int, rule:ReturnRule,
                         curve:FanCurve, current:Double, spinning:Bool, thermalWarning:Bool,
                         testOnly:Bool=false) -> FanDemand? {
        guard (5...130).contains(peak), CoolingPolicy.choices.contains(threshold) else {
            self=Self()
            return nil
        }
        if curve != lastCurve || threshold != lastThreshold {
            balance=ThermalBalance()
            handoff=Handoff()
            lastCurve=curve
            lastThreshold=threshold
        }
        let stabilize=curve.mode != .off && !testOnly
        let loaded=stabilize && balance.observe(peak:peak,watts:watts,now:now)
        // The early trigger must be above the configured hand-back temperature.
        let early=loaded && curve.mode == .early && peak>=Double(curve.earlyThreshold(threshold,rule))
        let wasReturning=policy.coldSince != nil
        let active=policy.desired(peak:peak,threshold:threshold,time:now,rule:rule,precool:early,
                                  watchPower:stabilize && testEnd==nil ? watts : nil)
        let urgent=peak>=90 || thermalWarning
        guard testOnly ? testEnd != nil : (active || urgent) else {
            ramp=FanRamp()
            balance.idle()
            resumedUntil=0
            handoff.idle(now:now,actual:current,peak:peak,threshold:threshold)
            return nil
        }
        if ramp.value==nil {entrySpeed=current}
        let base=curve.goal(peak,threshold)
        var goal=base
        var descent=5.0
        let cooling=policy.boost
        if stabilize && cooling {
            (goal,descent)=balance.demand(base:goal,peak:peak,threshold:threshold,start:curve.start,
                                         previous:ramp.value,spinning:spinning,now:now)
        }
        if let end=testEnd, curve.smooth {
            let plateau=Double(min(curve.middle,30+curve.rate*3))
            goal=max(cooling ? goal : 30,end-now>1.8 ? plateau : 30)
        }
        var remaining:Int?
        if stabilize && cooling && rule.enabled && testEnd==nil {
            if let transition=handoff.update(now:now,actual:entrySpeed,peak:peak,watts:watts,
                                             coldSince:urgent ? nil : policy.coldSince,base:base,previousCommand:ramp.value),
               let since=policy.coldSince {
                (goal,descent)=transition
                if policy.checking {
                    remaining=0
                    goal=ramp.value ?? goal
                } else {
                    remaining=max(1,Int(ceil(ReturnRule.delay-(now-since))))
                }
            }
        } else if !rule.enabled || testOnly {
            handoff=Handoff()
        }
        // When heat interrupts the countdown, the power EMA may still
        // represent the previous idle period. Do not accelerate the descent
        // while the filter catches up. A higher goal still takes precedence.
        if stabilize && cooling && rule.enabled && testEnd==nil && policy.coldSince==nil &&
            (35...500).contains(watts) && peak>Double(rule.temperature(for:threshold)) {
            if wasReturning {resumedUntil=now+ReturnRule.maxRecheck}
            if now<resumedUntil, let last=ramp.value {goal=max(goal,last)}
        } else {resumedUntil=0}
        let percent=ramp.update(goal:goal,current:current,now:now,rate:curve.rate,
                                immediate:urgent || !curve.smooth,spinning:spinning,descent:descent)
        let moving=curve.smooth && !urgent && abs(Double(percent)-goal)>=1
        return FanDemand(percent:percent,moving:moving,returning:remaining)
    }
}
