// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import AppKit
@main enum InterruptTests {
    static func spin(_ seconds:Double) {
        RunLoop.main.run(until:Date().addingTimeInterval(seconds))
    }
    static func main() {
        for scenario:Int32 in [1,2,3,4] {
            resetFixture(scenario==4 ? 1:scenario)
            let m=Monitor()
            precondition(m.requested)
            m.begin()
            if scenario != 3 {
                for _ in 0..<200 where pendingRead()==0 {spin(0.005)}
                precondition(pendingRead()==1)
                for i in 0..<12 {m.threshold=i.isMultiple(of:2) ? 75:85}
            } else {
                for _ in 0..<200 where commands()==0 {spin(0.005)}
                precondition(commands()>0)
            }
            if scenario==2 {m.lifecycle(NSWorkspace.willSleepNotification)}
            else if scenario != 4 {m.stop()}
            unblockRead()
            spin(0.38)
            let escalated=m.note == .releaseFailed || m.note == .restartMac
            print("scenario",scenario,"samples",samples(),"commands",commands(),"phase",m.phase,"alert",escalated)
            #if !BASELINE
            if scenario==3 {precondition(escalated && m.phase == .off)}
            else if scenario==4 {precondition(samples()==2 && commands()==1 && m.threshold==85)}
            else {precondition(commands()==0 && samples()<=2)}
            #endif
            m.shutdown()
        }
        print("PASS: slow sensor and handshake cancellation, refresh coalescing, failed handoff warning")
        resetFixture(0)
        let m=Monitor()
        var updates=0
        m.changed={updates+=1}
        m.begin()
        spin(0.2)
        let c=NSWorkspace.shared.notificationCenter
        c.post(name:NSWorkspace.screensDidSleepNotification,object:nil)
        let initial=updates, active=commands()
        spin(1.3)
        precondition(m.requested && m.phase.manual && commands()>active)
        precondition(updates==initial && !m.covered)
        c.post(name:NSWorkspace.screensDidWakeNotification,object:nil)
        precondition(updates>initial && m.requested && m.phase.manual)
        m.shutdown()
        let total=updates
        c.post(name:NSWorkspace.didWakeNotification,object:nil)
        precondition(total==updates)
        print("PASS: screen sleep pauses rendering only, wake refreshes menu, shutdown removes observers")
    }
}
