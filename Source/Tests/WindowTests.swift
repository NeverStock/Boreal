// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import Foundation

@main @MainActor enum WindowTests {
    static func spin(_ seconds:Double=0.08) {
        RunLoop.main.run(until:Date().addingTimeInterval(seconds))
    }
    static func connect(_ host:PanelHost)->(WindowLink,WindowLink) {
        let (owner,fd)=WindowLink.pair()!
        let peer=WindowLink(dup(fd.fileDescriptor))!
        try! fd.close()
        host.attach(owner,.panel)
        peer.receive={ data in
            guard let state=WindowLink.decode(WindowState.self,data) else {return false}
            return state.history.valid && (state.options?.valid ?? true) && state.control
        }
        return (owner,peer)
    }
    static func packet(_ n:UInt64,_ c:WindowCommand)->Request {
        Request(version:WindowLink.version,sequence:n,command:c)
    }
    static func presentation() {
        var sample=Snapshot()
        sample.cpu=42
        sample.gpu=39
        sample.socWatts=3
        sample.left.rpm=2310
        sample.right.rpm=2520
        let cold=Reading(sample:sample,phase:.ready)
        let nominal=Throttling(thermal:.nominal,diagnostic:.idle)
        var cadence=PresentationCadence()
        func result(_ r:Reading, time:Double=101.14, stable:Bool=true,
                    diagnostic:Throttling?=nil)->Double? {
            cadence.deferFrame(r,at:time,threshold:85,unchanged:stable,diagnostic:diagnostic ?? nominal)
        }
        func first() {
            cadence.reset()
            precondition(result(cold,time:100)==nil)
        }
        first()
        precondition(abs(result(cold)!-0.82)<0.001)
        precondition(result(cold,time:102)==nil)
        precondition(result(cold,time:103) != nil)
        first()
        precondition(result(cold,time:103)==nil)
        first()
        cadence.reset()
        precondition(result(cold)==nil)
        print("PASS: pair cold readings once, preserve first frame, resume after a gap or visibility reset")
        let changes:[(inout Reading)->Void]=[
            {$0.sample?.cpu=45},{$0.sample?.gpu=42},{$0.sample?.socWatts=7},
            {$0.sample?.socWatts = .nan},{$0.sample?.gpu = .nan},{$0.sample?.cpu = .nan},
            {$0.sample?.left.mode=1},{$0.sample?.right.mode=1},{$0.sample?.left.rpm=2410},
            {$0.sample?.right.rpm=0},{$0.sample?.left.rpm = .nan},{$0.sample=nil},
            {$0.phase = .running},{$0.phase = .ramp},{$0.phase = .starting},{$0.phase = .stopping},
            {$0.testComplete=true},{$0.seconds=3},{$0.moving=true},{$0.returning=2},
            {$0.closed=true},{$0.message = .releaseFailed},{$0.failure=true}
        ]
        for change in changes {
            first()
            var next=cold
            change(&next)
            precondition(result(next)==nil)
        }
        for diagnostic in [Throttling(thermal:.fair),Throttling(thermal:.serious),
                           Throttling(thermal:.nominal,speed:90),Throttling(thermal:.nominal,gpu:true),
                           Throttling(thermal:.nominal,diagnostic:.sampling),
                           Throttling(thermal:.nominal,diagnostic:.likely)] {
            first()
            precondition(result(cold,diagnostic:diagnostic)==nil)
        }
        first()
        precondition(result(cold,stable:false)==nil)
        for change in changes.prefix(3) {
            first()
            precondition(result(cold) != nil)
            var next=cold
            change(&next)
            precondition(result(next,time:101.97)==nil)
        }
        print("PASS: power and temperature rise, RPM change, throttle, fault, warning and countdown bypass pairing")
    }
    static func frames() {
        let m=Monitor()
        let host=PanelHost(m)
        let (a,b)=connect(host)
        var messages=[WindowState]()
        b.receive={ bytes in
            guard let s=WindowLink.decode(WindowState.self,bytes) else {return false}
            messages.append(s)
            return true
        }
        b.post(packet(1,.ready))
        b.post(packet(2,.visible(true,occluded:false)))
        spin()
        let first=messages.last!
        precondition(first.ack==2 && first.options?.valid==true)
        let options=first.options!
        messages.removeAll()
        host.changed();host.changed();spin()
        precondition(messages.isEmpty)
        m.history.append(Point(time:Date(),cpu:44,gpu:39))
        host.changed();host.changed();host.changed();spin()
        precondition(messages.count==1)
        let delta=messages[0]
        precondition(delta.options==nil && delta.history.points.count==1)
        precondition(delta.resolvedOptions(nil,acknowledged:2)==nil)
        precondition(delta.resolvedOptions(options,acknowledged:1)==nil)
        precondition(delta.resolvedOptions(options,acknowledged:2)==options)
        var forced=delta
        forced.action = .settings
        precondition(forced.resolvedOptions(options,acknowledged:2)==nil)
        let encoder=JSONEncoder()
        let parentSize=try! encoder.encode(first).count
        let deltaSize=try! encoder.encode(delta).count
        precondition(deltaSize<parentSize)
        b.post(packet(3,.preferences(true)))
        b.post(packet(4,.visible(false,occluded:false)))
        spin()
        precondition(messages.last?.ack==4 && messages.last?.options==options)
        messages.removeAll()
        m.history.append(Point(time:Date(),cpu:46,gpu:40))
        host.changed();spin()
        precondition(messages.isEmpty)
        m.note = .releaseFailed
        host.changed();spin()
        precondition(messages.count==1 && messages.last?.note == .releaseFailed)
        precondition(!a.closed)
        var checks=0
        m.manualCheck={checks+=1}
        b.post(packet(5,.checkNow))
        spin()
        precondition(checks==1 && m.note == .releaseFailed && !a.closed)
        let now=Date()
        precondition(UpdateSchedule.delay(next:nil,now:now)==45)
        precondition(UpdateSchedule.delay(next:now.addingTimeInterval(92000),now:now)==86400)
        precondition(UpdateSchedule.delay(next:now.addingTimeInterval(7200),now:now)==7200)
        precondition(UpdateSchedule.delay(next:now.addingTimeInterval(-30),now:now)==45)
        let name="Boreal.tests."+UUID().uuidString
        let defaults=UserDefaults(suiteName:name)!
        defer {defaults.removePersistentDomain(forName:name)}
        let updater=UpdateSchedule(defaults:defaults)
        updater.schedule(true)
        updater.recordAttempt()
        updater.schedule(false)
        let date=defaults.object(forKey:UpdateSchedule.key) as! Date
        precondition(abs(date.timeIntervalSinceNow-86400)<3)
        updater.shutdown()
        print("PASS: daily check survives restart, manual check leaves fan warning untouched")
        b.finish()
        print("PASS: compact frames require session options, duplicate refresh coalesces, hidden settings still receive alerts")
        let (out,input)=WindowLink.pair()!
        let peer=WindowLink(dup(input.fileDescriptor))!
        try! input.close()
        var decoded=[Int](),paints=0
        peer.receive={ bytes in
            guard let number=WindowLink.decode(Int.self,bytes) else {return false}
            decoded.append(number)
            return true
        }
        peer.receivedBatch={paints+=1}
        for i in 1...8 {out.post(i)}
        spin()
        precondition(decoded==Array(1...8) && paints==1)
        peer.finish();out.finish()
        print("PASS: apply every complete packet but render once for eight messages in one read")
    }
    static func main() {
        presentation()
        _=NSApplication.shared
        frames()
        var invalid=FanCurve()
        invalid.rate=100
        for bad:WindowCommand in [.threshold(84),.threshold(Int.max),.rule(enabled:true,gap:0),
                                  .rule(enabled:false,gap:31),.curve(invalid),.visible(true,occluded:true)] {
            precondition(!bad.valid(control:true))
        }
        for restricted:WindowCommand in [.arm,.stop,.test,.testOnly,.cancelTest,.curve(FanCurve()),
                                          .rule(enabled:true,gap:8),.threshold(85)] {
            precondition(!restricted.valid(control:false))
        }
        print("PASS: reject unsupported control, invalid settings and inconsistent visibility")
        let m=Monitor()
        m.begin()
        defer {m.shutdown()}
        spin(0.4)
        precondition(m.requested && m.phase == .ready)
        let host=PanelHost(m)
        var quit=false
        host.quit={quit=true}
        let initial=m.threshold
        for bad in [packet(1,.quit),Request(version:8,sequence:1,command:.ready),packet(2,.ready)] {
            let (a,b)=connect(host)
            b.post(bad)
            spin()
            precondition(a.closed && !quit)
        }
        for bad in [packet(1,.stop),packet(3,.quit),packet(2,.threshold(-5)),packet(2,.curve(invalid)),packet(2,.ready)] {
            let (a,b)=connect(host)
            b.post(packet(1,.ready));b.post(bad)
            spin()
            precondition(a.closed && !quit && m.requested && initial==m.threshold)
        }
        print("PASS: refuse missing handshake, stale, skipped, duplicate and malformed commands")
        for bad:[UInt8] in [[0,0],[255,255],[0,1,0x7b]] {
            let (a,b)=WindowLink.pair()!
            host.attach(a,.panel)
            try! b.write(contentsOf:Data(bad))
            spin()
            precondition(a.closed && !quit)
        }
        let (silent,other)=WindowLink.pair()!
        for _ in 0..<300 where !silent.closed {silent.post(String(repeating:"z",count:6000))}
        precondition(silent.closed)
        try! other.close()
        print("PASS: bounded input and nonblocking disconnect when peer stops reading")
        let (a,b)=connect(host)
        b.post(packet(1,.ready))
        b.post(packet(2,.visible(true,occluded:false)))
        b.post(packet(3,.threshold(75)))
        b.post(packet(4,.threshold(85)))
        b.post(packet(5,.rule(enabled:true,gap:9)))
        b.post(packet(6,.test))
        spin(0.35)
        precondition(!a.closed && m.threshold==85 && m.returnRule.gap==9 && m.testing)
        b.finish()
        spin()
        precondition(a.closed && m.testing && m.requested && !quit)
        let (next,ui)=connect(host)
        ui.post(packet(1,.ready))
        ui.post(packet(2,.cancelTest))
        ui.post(packet(3,.closed))
        spin(0.4)
        precondition(next.closed && !m.testing && m.requested && !quit)
        print("PASS: lost panel preserves fan test, next panel cancels test without stopping cooling")
        var points=[Point]()
        let t=Date()
        let all=(0...112).map{Point(time:t.addingTimeInterval(Double($0)),cpu:40,gpu:.nan)}
        var anchor:Date?
        for series in [Array(all[0..<110]),Array(all[1...110]),Array(all[1...110]),Array(all[6...112]),[]] {
            let update=HistoryUpdate(series,previous:anchor)
            update.apply(to:&points)
            precondition(series.map(\.time)==points.map(\.time))
            anchor=series.last?.time
        }
        let pair=HistoryUpdate(Array(all[2...111]),previous:all[109].time)
        precondition(pair.points.count==2)
        points=Array(all[0..<110])
        pair.apply(to:&points)
        precondition(points.map(\.time)==all[2...111].map(\.time))
        print("PASS: paired frame appends both chart points and trims the expired pair")
        print("PASS: initial chart history, incremental update, gap and sleep reset")
    }
}
