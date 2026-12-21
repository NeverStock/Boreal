// SPDX-License-Identifier: GPL-3.0-only
import Combine
import AppKit
import Foundation

// Uses Monitor's real notifications and sampling path with a mock connection
// and a temporary per-test UserDefaults domain. No real power-state changes.
@main enum LifeCycle {
    static func spin(_ seconds:Double) {
        RunLoop.main.run(until:Date().addingTimeInterval(seconds))
    }
    static func main() {
        var recent=ReturnSample(), fanSample=Snapshot()
        fanSample.cpu=65.7
        fanSample.gpu=64.1
        fanSample.left.mode=1
        fanSample.right.mode=1
        fanSample.left.rpm=4700
        fanSample.right.rpm=4699
        recent.record(Reading(sample:fanSample,phase:.ready),previous:.running,now:0)
        fanSample.left.mode=0
        fanSample.right.mode=0
        fanSample.left.rpm=4272
        fanSample.right.rpm=4613
        recent.record(Reading(sample:fanSample,phase:.ready),previous:.ready,now:1)
        precondition(recent.description==nil)
        recent.record(Reading(sample:fanSample,phase:.ready),previous:.ready,now:2.2)
        precondition(recent.description?(.ru).contains("4700 → 4272")==true)
        precondition(recent.description?(.ru).contains("4699 → 4613")==true)
        print("PASS: actual before/after RPM shown only after both automatic mode flags")
        precondition(recent.description?(.en).contains("Right   4699 → 4613 RPM")==true)
        precondition(LanguageChoice.system.resolve(["sv-SE","ru-AM","en-GB"]) == .ru)
        precondition(LanguageChoice.system.resolve(["EN_ca","ru"]) == .en)
        precondition(LanguageChoice.system.resolve(["zh-Hant","de-AT"]) == .zhHant)
        precondition(LanguageChoice.system.resolve([]) == .en)
        precondition(LanguageChoice.ru.resolve(["en"]) == .ru)
        precondition(LanguageChoice.en.resolve(["ru"]) == .en)
        precondition(Strings.tr.percent(75)=="%75" && Strings.en.percent(75)=="75%" && Strings.ru.percent(75)=="75 %")
        let automatic=LanguageChoice.system
        precondition(automatic.resolve(["fr-CA","en-US"]) == .fr)
        precondition(automatic.resolve(["zh-Hant-CN"]) == .zhHant)
        precondition(automatic.resolve(["zh-Hans-TW"]) == .zhHans)
        precondition(automatic.resolve(["zh_HK"]) == .zhHant)
        precondition(automatic.resolve(["zh-MO"]) == .zhHant)
        precondition(automatic.resolve(["zh-TW"]) == .zhHant)
        precondition(automatic.resolve(["zh-SG"]) == .zhHans)
        precondition(automatic.resolve(["zh-CN"]) == .zhHans)
        precondition(automatic.resolve(["pt-BR","it"]) == .pt)
        precondition(automatic.resolve(["ar","hy-AM","ru"]) == .hy)
        precondition(automatic.resolve(["sv","fi"]) == .en)
        let languages=LanguageChoice.allCases.dropFirst()
        precondition(languages.count==16 && Strings.allCases.count==16)
        precondition(Set(languages.map{$0.title(.ru)}).count==16)
        for choice in languages {
            let tr=choice.resolve(["nl-NL"])
            precondition(tr.rawValue==choice.rawValue)
            precondition(automatic.resolve(["fi",choice.rawValue]) == tr)
            precondition(tr.returnTime(11).contains("11") && tr.earlyStart(78).contains("78"))
            precondition(tr.earlyDetail(79).contains("90") && tr.earlyDetail(79).contains("35"))
            precondition(tr.fullHandoff(77).contains("77") && tr.fullWarning(85).contains("85"))
            precondition(tr.page(7,12).contains("12"))
            precondition(recent.description?(tr).contains("4700 → 4272")==true)
            for msg in Notice.allCases { precondition(!tr.notice(msg).isEmpty) }
        }
        print("PASS: 16 languages, region and script priority, notices, cooling limits and reports")
        for notice in Notice.allCases {
            precondition(Strings.en.notice(notice) != Strings.ru.notice(notice))
            precondition(!Strings.en.notice(notice).isEmpty && !Strings.ru.notice(notice).isEmpty)
        }
        precondition(Strings.ru.degrees(87.5)=="87,5 °C" && Strings.en.degrees(87.5)=="87.5 °C")
        precondition(Strings.ru.rpm(2170)=="2\u{202F}170" && Strings.en.rpm(2170)=="2,170")
        precondition(Strings.en.returnTime(7)=="Handoff in 7 s")
        print("PASS: language preference order, fallback, overrides, units, history and service notices")
        UserDefaults.standard.removeObject(forKey:LanguageChoice.key)
        let m=Monitor()
        precondition(m.requested)
        var display=Snapshot()
        display.socWatts=12.25
        m.current=display
        precondition(m.watts==12.25 && m.powerText.contains(m.strings.watt))
        for choice in languages {
            m.setLanguage(choice)
            let restored=Monitor()
            precondition(restored.language==choice && restored.strings==m.strings)
            precondition(restored.requested && restored.curve==m.curve && restored.threshold==m.threshold)
            precondition(m.powerText.hasSuffix(" "+m.strings.watt))
        }
        m.setLanguage(.system)
        print("PASS: round-trip of all 16 overrides without changing the cooling settings")
        var updates=0
        m.languageChanged={updates+=1}
        m.setLanguage(.ru)
        precondition(m.powerText=="12,2 Вт" && Monitor().language == .ru)
        m.setLanguage(.en)
        precondition(m.powerText=="12.2 W" && Monitor().language == .en)
        m.setLanguage(.system,preferred:["fi","ru"])
        precondition(m.strings == .ru && Monitor().language == .system && updates>=2)
        precondition(UserDefaults.standard.object(forKey:LanguageChoice.key)==nil)
        m.setLanguage(.system)
        m.languageChanged=nil
        print("PASS: persistent language selection and return to the automatic setting")
        display.socWatts = .nan
        m.current=display
        precondition(m.watts==nil && m.powerText=="—")
        print("PASS: live power formatting and no stale value after missing sample")
        var redraws=0,readings=0
        let samples=m.sensorUpdates.objectWillChange.sink {readings+=1}
        let observe=m.objectWillChange.sink {redraws+=1}
        m.begin()
        spin(0.7)
        precondition(m.phase == .ready)
        precondition(redraws==0 && readings==0 && m.history.count==1)
        m.visibility(true)
        let initial=redraws
        spin(2.2)
        precondition(readings>0 && redraws==initial && m.history.count>=2)
        samples.cancel()
        m.visibility(false)
        observe.cancel()
        print("PASS: hidden sampling leaves the window idle, ordinary readings update only the live sections")
        let c=NSWorkspace.shared.notificationCenter
        func send(_ name:Notification.Name){ c.post(name:name,object:nil) }
        send(NSWorkspace.willSleepNotification)
        spin(0.4)
        precondition(m.current==nil && m.requested && m.covered)
        send(NSWorkspace.didWakeNotification)
        spin(0.8)
        precondition(m.phase == .ready && m.requested && !m.covered)
        send(NSWorkspace.sessionDidResignActiveNotification)
        send(NSWorkspace.willSleepNotification)
        send(NSWorkspace.didWakeNotification)
        spin(0.4)
        precondition(m.current==nil && m.covered)
        send(NSWorkspace.sessionDidBecomeActiveNotification)
        spin(0.8)
        precondition(m.phase == .ready)
        var s=Snapshot()
        s.cpu=44
        var r=Reading(sample:s,phase:.ready)
        func period(_ active:Bool,_ visible:Bool=false)->Double {
            Cadence.interval(r,visible:visible,enabled:active,threshold:85,failures:0)
        }
        precondition(period(true)==2 && period(true,true)==1 && period(false)==5)
        s.cpu=67; r.sample=s
        precondition(period(true)==1)
        s.gpu=80;r.sample=s
        precondition(period(true)==0.65)
        r.phase = .running
        precondition(period(true)==1)
        r.moving=true
        precondition(period(true)==0.5)
        m.test()
        spin(0.3)
        precondition(m.requested && m.testing && m.seconds>0)
        let seconds=m.seconds, points=m.history.count, threshold=m.threshold, curve=m.curve
        m.setLanguage(m.strings == .en ? .ru : .en)
        precondition(m.requested && m.testing && m.seconds==seconds && m.history.count==points)
        precondition(m.threshold==threshold && m.curve==curve)
        m.setLanguage(.system)
        print("PASS: live language change preserves cooling, active test, timeline and fan curve")
        m.cancelTest()
        spin(0.4)
        precondition(m.requested && !m.testing && m.seconds==0 && m.phase == .ready)
        print("PASS: cancelling a fan test leaves automatic cooling enabled")
        m.stop()
        spin(0.3)
        precondition(!m.requested && m.phase == .off)
        m.arm(testOnly:true)
        spin(0.3)
        precondition(!m.requested && m.testing)
        m.cancelTest()
        spin(0.3)
        precondition(!m.testing && !m.requested && m.phase == .off)
        print("PASS: test from monitor-only mode cancels to monitor-only mode")
        m.shutdown()
        let engine=Engine()
        var options=Settings(enabled:true,threshold:85,rule:ReturnRule(),testID:nil)
        func read(_ gpu:Int) -> Reading {
            setenv("MOCK_GPU",String(gpu),1)
            return engine.read(options)
        }
        func probe() -> Reading {engine.read(options,allowProbe:true)}
        setenv("MOCK_WATTS","4",1)
        precondition(read(45).sample != nil)
        if ProcessInfo.processInfo.thermalState == .nominal {
            precondition(probe().probeWatts==4 && probe().probeWatts==4)
            precondition(probe().sample != nil)
            setenv("MOCK_PROBE_FAIL","1",1)
            precondition(probe().sample != nil)
            unsetenv("MOCK_PROBE_FAIL")
            setenv("MOCK_WATTS","8",1)
            precondition(probe().sample?.socWatts==8)
            setenv("MOCK_WATTS","50",1)
            precondition(probe().sample?.socWatts==50)
            precondition(probe().sample?.socWatts==50)
            setenv("MOCK_WATTS","4",1)
            precondition(read(45).sample != nil)
            setenv("MOCK_GPU","90",1)
            precondition(probe().percent==100)
            setenv("MOCK_GPU","45",1)
            precondition(probe().sample != nil)
            precondition(engine.suspend())
            precondition(probe().sample != nil)
            precondition(read(45).sample != nil)
            print("PASS: two probes at most, same-tick full scan on errors/load/heat, no probes in manual mode or on wake")
        }
        setenv("MOCK_SLOW","1",1)
        let stale=read(90)
        precondition(stale.failure && stale.percent==nil)
        unsetenv("MOCK_SLOW")
        unsetenv("MOCK_WATTS")
        print("PASS: slow service start rejects stale readings before issuing a target")
        options.testID=UUID()
        precondition(read(90).percent==100)
        engine.cancelTest()
        options.testID=nil
        let urgent=read(90)
        precondition(urgent.percent==100 && urgent.seconds==0 && !urgent.testComplete)
        precondition(engine.suspend())
        print("PASS: cancelling a test preserves actual heat demand and emergency maximum")
        precondition(read(72).phase == .ready)
        setenv("MOCK_WATTS","50",1)
        precondition(read(78).phase == .ready)
        spin(1.6)
        precondition(read(79).phase == .ready)
        spin(1.6)
        precondition(read(79).phase.manual)
        precondition(engine.suspend())
        precondition(read(79).phase == .ready)
        unsetenv("MOCK_WATTS")
        print("PASS: active early cooling via simulated PHPC and GPU, power history reset after suspension")
        setenv("MOCK_SPINUP","1",1)
        let stationary=read(86)
        if ProcessInfo.processInfo.thermalState.rawValue < ProcessInfo.ThermalState.serious.rawValue {
            precondition(stationary.percent==30)
            spin(0.55)
            precondition(read(88).percent==30)
        }
        precondition(read(91).percent==100)
        precondition(engine.suspend())
        unsetenv("MOCK_SPINUP")
        let cold=read(85)
        if ProcessInfo.processInfo.thermalState.rawValue < ProcessInfo.ThermalState.serious.rawValue {
            precondition(cold.moving && cold.percent==31)
            spin(0.55)
            let warm=read(89)
            precondition((34...39).contains(warm.percent ?? -1))
        }
        precondition(read(90).percent==100)
        precondition(engine.suspend())
        options.curve.smooth=false
        precondition(read(85).percent==100)
        options.enabled=false
        precondition(read(85).phase == .off)
        unsetenv("MOCK_GPU")
        print("PASS: actual engine with simulated GPU heat, ramp, emergency, immediate and stop")
        print("PASS: login restoration, sleep, wake, inactive session, adaptive timing")
    }
}
