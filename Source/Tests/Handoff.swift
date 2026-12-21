// SPDX-License-Identifier: GPL-3.0-only
import Foundation

@main enum HandoffTests {
    static func main() {
        var c=FanRegulator(), rule=ReturnRule(), curve=FanCurve()
        var time=0.0
        func tick(_ t:Double,_ w:Double,_ actual:Double=50,_ warning:Bool=false) -> FanDemand? {
            defer {time+=0.5}
            return c.update(peak:t,watts:w,now:time,threshold:85,rule:rule,curve:curve,
                            current:actual,spinning:true,thermalWarning:warning)
        }
        func cycle(start:Double, end:Double, seconds:Int=66, heat:Double=88.6) -> Int {
            for i in 0..<(2*seconds) {
                _=tick(i==0 ? 90.2 : heat,50,start)
            }
            var last=100
            for i in 0..<20 {
                let r=tick(max(60,76-Double(i)),4)!
                precondition(r.returning==10-i/2)
                precondition(r.percent<=last)
                if i>0 {precondition(last-r.percent<=3)}
                last=r.percent
            }
            for _ in 0..<8 {precondition(tick(62,3,end)==nil)}
            return last
        }
        let warm=cycle(start:49.2,end:59)
        precondition((59...61).contains(warm))
        print("PASS: warm return, monotonic speed, no early release, ends at \(warm)%")
        c=FanRegulator()
        let cold=cycle(start:32,end:32,heat:85)
        precondition(cold==40)
        print("PASS: cold start and fall to 60 C, automatic speed already near the minimum")
        c=FanRegulator()
        // An emergency at the start of the countdown must not cause the
        // controller to exceed 5 percentage points per second to catch up.
        for _ in 0..<6 {precondition(tick(91,56,32)?.percent==100)}
        for i in 1...20 {
            let p=tick(61,2,96)!
            precondition(Double(p.percent)>=100-Double(i)*2.5-0.5)
        }
        precondition(tick(60,2,50)==nil)
        print("PASS: cold hand-back cannot bypass the speed limit after maximum cooling")
        c=FanRegulator()
        let first=cycle(start:49,end:70)
        let adjusted=cycle(start:49,end:70)
        precondition(adjusted>first && adjusted-first<=6)
        time+=601
        precondition(cycle(start:49,end:70)==first)
        precondition(cycle(start:32,end:32,heat:85)==cold)
        print("PASS: bounded adaptation to measured OS speed, expiry and different starting speeds")
        c=FanRegulator()
        precondition(tick(85,50,32)?.percent==32)
        for _ in 0..<10 {precondition(tick(61,4,32)?.percent==32)}
        precondition(tick(84,50,32)?.returning==nil)
        precondition(tick(90,4,32)?.percent==100)
        for _ in 0..<6 {_ = tick(62,5)}
        precondition(tick(62,5,40,true)?.percent==100)
        precondition(tick(91,50)?.percent==100)
        precondition(tick(62,4)?.returning==10)
        precondition(tick(.nan,4)==nil && tick(60,4)==nil)
        print("PASS: brief spike before spin-up, return interrupted by heat, macOS warning, sensor failure")
        c=FanRegulator()
        rule=ReturnRule(enabled:false)
        _=tick(90,45)
        for _ in 0..<50 {precondition(tick(59,4)?.returning==nil)}
        precondition(tick(59,4)?.percent==40)
        rule=ReturnRule(gap:15)
        precondition(tick(72,4)?.returning==nil)
        precondition(tick(70,4)?.returning==10)
        rule=ReturnRule(gap:10)
        precondition(tick(69,4)?.returning==10)
        curve.stabilization = .off
        precondition(tick(64,4)?.returning==nil)
        print("PASS: disabled return, live return threshold edits, legacy mode")
        c=FanRegulator()
        curve=FanCurve()
        rule=ReturnRule()
        for _ in 0..<80 {_=tick(86,50)}
        for _ in 0..<20 {_=tick(64.6,4)}
        let waiting=tick(66.5,4)!
        precondition(waiting.returning==0)
        for _ in 0..<3 {
            let r=tick(74,49)!
            precondition(r.returning==0 && r.percent==waiting.percent)
        }
        let rising=tick(78.3,50)!
        precondition(rising.returning==nil && rising.percent>=waiting.percent)
        precondition(tick(90,45)?.percent==100)
        print("PASS: renewed load at 10 seconds, retained control, no command dip or delayed emergency")
        for _ in 0..<20 {_=tick(64,4)}
        for _ in 0..<6 {precondition(tick(65,50)?.returning==0)}
        precondition(tick(64,50)==nil)
        for w in [Double.nan,4.0,501.0] {
            _=tick(86,48)
            for _ in 0..<20 {_=tick(62,3)}
            precondition(tick(62,w)==nil)
        }
        _=tick(88,50)
        for _ in 0..<20 {_=tick(60,3)}
        precondition(tick(60,44)?.returning==0)
        precondition(tick(60,5)==nil)
        _=tick(88,50)
        for _ in 0..<20 {_=tick(68,3)}
        precondition(tick(70,3)?.returning==0)
        precondition(tick(70,3)?.returning==0)
        precondition(tick(70,3)?.returning==0)
        precondition(tick(70,3)==nil)
        print("PASS: hard 13 second deadline, missing power, isolated spike, transient temperature rise")
    }
}
