// SPDX-License-Identifier: GPL-3.0-only
import Foundation

// A synthetic thermal plant with an explicit fan delay, a first order heat
// sink and a faster die-to-sink component. Parameters illustrate several
// possible loads; this is not a calibration of the computer or a safety test.
@main enum Stability {
    struct Run {
        var speeds=[Double]()
        var peaks=[Double]()
        var bursts=0
        var releases=0
        var total:Double {zip(speeds,speeds.dropFirst()).reduce(0){$0+abs($1.0-$1.1)}}
        var span:Double {speeds.max()!-speeds.min()!}
        var mean:Double {speeds.reduce(0,+)/Double(speeds.count)}
        var report:String {
            String(format:"%.1f..%.1f C, speed %.0f..%.0f %% (mean %.1f), travel %.1f pp, 100%% x%d, returns %d",
                   peaks.min()!,peaks.max()!,speeds.min()!,speeds.max()!,mean,total,bursts,releases)
        }
    }
    static func model(_ mode:Stabilization, lag:Double, gain:Double, tau:Double, watts:Double,
                      jitter:Double, missing:Bool=false, bias:Double=0) -> Run {
        let step=0.5
        var history=[Double](repeating:32,count:max(1,Int(lag/step)))
        var index=0, last=32, rpm=32.0, sink=79.0, result=Run()
        var controller=FanRegulator()
        let curve=FanCurve(stabilization:mode)
        for i in 0..<720 {
            let t=Double(i)*step
            let noise=jitter*(0.6*sin(t*0.47)+0.4*sin(t*0.13)+0.15*cos(t*1.28))
            let power=watts+noise
            let equilibrium=87+bias+0.57*(power-47)-gain*(history[index]-70)
            sink+=(equilibrium-sink)*(1-exp(-step/tau))
            let peak=sink+0.34*noise+0.2*sin(t*1.6)
            let request=controller.update(peak:peak,watts:missing ? .nan : power,now:t,
                                          threshold:85,rule:ReturnRule(),curve:curve,current:rpm,
                                          spinning:true,thermalWarning:false)
            let target=request?.percent ?? 32
            rpm+=(Double(target)-rpm)*(1-exp(-step/0.55))
            history[index]=rpm
            index=(index+1)%history.count
            if t>=60 {
                if request==nil && last != 32 {result.releases+=1}
                if target==100 && last<100 {result.bursts+=1}
                result.speeds.append(Double(target))
                result.peaks.append(peak)
            }
            last=target
        }
        return result
    }
    static func transitions() {
        var c=FanRegulator(), curve=FanCurve()
        var rule=ReturnRule()
        func tick(_ t:Double,_ peak:Double,_ watts:Double=50,warning:Bool=false,spinning:Bool=true,
                  test:Bool=false) -> Int? {
            c.update(peak:peak,watts:watts,now:t,threshold:85,rule:rule,curve:curve,current:32,
                     spinning:spinning,thermalWarning:warning,testOnly:test)?.percent
        }
        let old=Data(#"{"start":45,"middle":70,"rate":5,"span":4,"smooth":true}"#.utf8)
        var restored=try! JSONDecoder().decode(FanCurve.self,from:old)
        precondition(restored.mode == .early && restored.start==45 && restored.middle==70 && restored.rate==5 && restored.span==4)
        restored.stabilization = .off
        let saved=try! JSONEncoder().encode(restored)
        precondition((try! JSONDecoder().decode(FanCurve.self,from:saved)) == restored)
        for t in CoolingPolicy.choices {
            for gap in ReturnRule.range {
                let policy=ReturnRule(gap:gap)
                let onset=curve.earlyThreshold(t,policy)
                precondition(onset>policy.temperature(for:t) && onset<=t)
            }
        }
        precondition(tick(0,81)==nil && tick(2.9,81)==nil && tick(3,81,25)==nil)
        precondition(tick(4,80)==nil && tick(6,80)==nil && tick(7,77.9)==nil)
        precondition(tick(7.5,78)==32)
        for n in 8...20 {_ = tick(Double(n),85)}
        let steady=tick(21,85)!
        precondition((67...73).contains(steady))
        precondition(tick(22,90)==100)
        for n in 23...26 {precondition(tick(Double(n),83)==100)}
        let falling=tick(27,83)!
        precondition(falling==99)
        for n in 28...36 {_ = tick(Double(n),83)}
        precondition((91...93).contains(tick(37,83)!))
        precondition(tick(38,80,warning:true,spinning:false)==100)
        for n in 39...48 {precondition(tick(Double(n),77,8) != nil)}
        precondition(tick(49,77,8)==nil)
        c=FanRegulator()
        for n in 0...20 {precondition(tick(Double(n),81,.nan)==nil)}
        precondition(tick(21,85,.nan) != nil && tick(22,90,.nan)==100)
        precondition(tick(23,.nan)==nil && tick(24,75)==nil)
        curve.stabilization = .steady
        for n in 0...25 {precondition(tick(Double(n),84)==nil)}
        precondition(tick(26,85) != nil)
        rule.enabled=false
        for n in 27...60 {precondition(tick(Double(n),45,3) != nil)}
        precondition(tick(61,45,3)==40)
        rule.enabled=true
        curve.stabilization = .early
        c=FanRegulator()
        for n in 0...20 {precondition(tick(Double(n),60,60)==nil)}
        precondition(tick(21,82,.infinity)==nil)
        c.testEnd=32
        for n in 22...31 {precondition(tick(Double(n),82,test:true) != nil)}
        precondition(tick(32,82,test:true)==nil)
        c=FanRegulator()
        curve.stabilization = .off
        precondition(tick(1,90)==100 && tick(2,82)==95)
        curve.smooth=false
        precondition(tick(3,85)==100)
        print("PASS: v2.3 settings, hysteresis, early start, hold, descent, emergency, sensor loss, tests and hand-back")
    }
    static func main() {
        transitions()
        for lag in [2.0,5,8] {
            for power in [35.0,38,41,45,50,55] {
                for bias in [-8.0,-4.0,0.0,4.0] {
                    let old=model(.off,lag:lag,gain:0.24,tau:14,watts:power,jitter:3,bias:bias)
                    let new=model(.early,lag:lag,gain:0.24,tau:14,watts:power,jitter:3,bias:bias)
                    precondition(new.releases==0 && new.total <= max(200,old.total))
                }
            }
        }
        print("PASS: 72 combinations of thermal delay, power and temperature offset")
        for (lag,gain,tau,power,jitter,bias,missing) in [
            (4.0,0.20,11.0,50.0,4.0,0.0,false),
            (6,0.25,12,50,0,0,false),
            (3,0.20,12,45,4,0,false),
            (7,0.30,18,42,2,0,false),
            (5,0.23,14,48,3,0,true),
            (5,0.26,10,50,2,-4,false),
            (4,0.2,12,60,2,4,false)
        ] {
            print("\(power)W, delay \(lag)s, jitter \(jitter), bias \(bias), missing power \(missing)")
            var reference=Run()
            for mode in [Stabilization.off,.steady,.early] {
                let r=model(mode,lag:lag,gain:gain,tau:tau,watts:power,jitter:jitter,missing:missing,bias:bias)
                print("   \(mode): \(r.report)")
                if mode == .off {reference=r;continue}
                precondition(r.releases==0)
                if bias==4 {
                    precondition(r.speeds.min()==100)
                } else {
                    precondition(r.total<reference.total*0.4)
                    precondition(r.peaks.max()!<90)
                    if power==50 && jitter==4 {
                        precondition(reference.bursts>0 && r.bursts==0 && r.span<reference.span/2)
                    }
                }
            }
        }
    }
}
