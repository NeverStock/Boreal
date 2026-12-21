// SPDX-License-Identifier: GPL-3.0-only
import Foundation
@main enum Tests {
    static func main() {
        for threshold in CoolingPolicy.choices {
            var p = CoolingPolicy()
            let t = Double(threshold)
            precondition(!p.desired(peak:t-0.1,threshold:threshold,time:0))
            precondition(p.desired(peak:t,threshold:threshold,time:1))
            precondition(p.desired(peak:t-1,threshold:threshold,time:5))
            precondition(p.desired(peak:t-8,threshold:threshold,time:7))
            precondition(p.desired(peak:t-8,threshold:threshold,time:16))
            precondition(p.desired(peak:t-7.9,threshold:threshold,time:16.5))
            precondition(p.desired(peak:t-9,threshold:threshold,time:17))
            precondition(p.desired(peak:t-8,threshold:threshold,time:26.9))
            precondition(!p.desired(peak:t-8,threshold:threshold,time:27))
            p.testEnd=40
            precondition(p.desired(peak:40,threshold:threshold,time:30))
            precondition(!p.desired(peak:40,threshold:threshold,time:40))
            precondition(p.desired(peak:95,threshold:threshold,time:42))
            precondition(!p.desired(peak:.nan,threshold:threshold,time:43))
            precondition(!p.desired(peak:105,threshold:0,time:44))
        }
        let suite = "local.boreal.test." + UUID().uuidString
        let defaults = UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        precondition(ReturnRule(defaults:defaults) == ReturnRule())
        defaults.set(90,forKey:"returnGap")
        precondition(ReturnRule(defaults:defaults).gap == 8)
        var rule = ReturnRule(enabled:false)
        rule.adjustTemperature(by:-2)
        rule.save(to:defaults)
        let restored = ReturnRule(defaults:defaults)
        precondition(!restored.enabled && restored.temperature(for:85) == 75 && restored.temperature(for:80) == 70)
        for _ in 0..<50 { rule.adjustTemperature(by:-1) }
        precondition(rule.gap == 30)
        for _ in 0..<50 { rule.adjustTemperature(by:1) }
        precondition(rule.gap == 1)
        var p = CoolingPolicy()
        let hold = ReturnRule(enabled:false)
        precondition(!p.desired(peak:55,threshold:85,time:0,rule:hold))
        p.testEnd = 11
        precondition(p.desired(peak:55,threshold:85,time:1,rule:hold))
        precondition(!p.desired(peak:55,threshold:85,time:11,rule:hold))
        precondition(p.desired(peak:85,threshold:85,time:12,rule:hold))
        precondition(p.desired(peak:39,threshold:85,time:5000,rule:hold))
        precondition(p.desired(peak:47,threshold:85,time:5001))
        precondition(p.desired(peak:47,threshold:85,time:5010,rule:hold))
        precondition(p.desired(peak:47,threshold:85,time:5020))
        precondition(p.desired(peak:47,threshold:85,time:5029.99))
        precondition(!p.desired(peak:47,threshold:85,time:5030))
        precondition(p.desired(peak:88,threshold:85,time:5031))
        let custom=ReturnRule(gap:15)
        precondition(p.desired(peak:75,threshold:85,time:5032))
        precondition(p.desired(peak:75,threshold:85,time:5043,rule:custom))
        precondition(p.desired(peak:70,threshold:85,time:5044,rule:custom))
        precondition(!p.desired(peak:70,threshold:85,time:5054,rule:custom))
        precondition(p.desired(peak:88,threshold:85,time:5055,rule:hold))
        precondition(!p.desired(peak:.nan,threshold:85,time:5056,rule:hold))
        precondition(!p.desired(peak:50,threshold:85,time:5057,rule:hold))
        var curve=FanCurve()
        precondition(curve.goal(84,85)==40 && curve.goal(87.5,85)==65 && curve.goal(90,85)==100)
        precondition(curve.goal(92,85)==100 && curve.goal(.nan,85)==100)
        for threshold in CoolingPolicy.choices {
            for span in 2...15 {
                curve.span=span
                let list=(500...1100).map{ curve.goal(Double($0)/10,threshold) }
                precondition(list==list.sorted() && list.first==40 && list.last==100)
                precondition(curve.full(threshold)<=90)
            }
        }
        let curveSuite="local.boreal.curve."+UUID().uuidString
        let preferences=UserDefaults(suiteName:curveSuite)!
        defer {preferences.removePersistentDomain(forName:curveSuite)}
        curve.middle=75
        curve.save(preferences)
        precondition(FanCurve.load(preferences)==curve)
        curve.smooth=false
        precondition(curve.goal(85,85)==100)
        curve.rate=0
        preferences.set(try! JSONEncoder().encode(curve),forKey:"fanCurveV1")
        precondition(FanCurve.load(preferences)==FanCurve())
        var waiting=FanRamp()
        for k in 0...8 {
            precondition(waiting.update(goal:75,current:0,now:Double(k)/2,rate:8,
                                        immediate:false,spinning:false)==30)
        }
        precondition(waiting.update(goal:75,current:30,now:4.5,rate:8,immediate:false,spinning:true)==34)
        precondition(waiting.update(goal:100,current:0,now:5,rate:8,immediate:true,spinning:false)==100)
        print("PASS: no hidden acceleration during tachometer delay, hot-start override")
        var ramp=FanRamp()
        for k in 0...12 {
            let next=ramp.update(goal:100,current:0,now:Double(k)/2,rate:8,immediate:false)
            precondition(next==30+4*k)
        }
        precondition(ramp.update(goal:40,current:0,now:7,rate:8,immediate:false)==73)
        precondition(ramp.update(goal:40,current:0,now:8,rate:8,immediate:true)==100)
        precondition(ramp.update(goal:40,current:0,now:708,rate:8,immediate:false)==95)
        print("PASS: monotonic curve, storage validation, ramp bounds, urgent override")
        print("PASS: saved preferences, independent test duration, adjustable release, latched mode, live edits and sensor failure")
        print("PASS: thresholds, hysteresis, release delay, test, invalid readings")
    }
}
