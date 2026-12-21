// SPDX-License-Identifier: GPL-3.0-only
import AppKit

@main enum PortableTests {
    static func checkHelperParent() {
        let parent="/Library/PrivilegedHelperTools"
        let folder:mode_t=S_IFDIR | 0o755
        var st=stat()
        st.st_mode=folder
        precondition(LoginItem.matchesNode(parent,folder,st))
        st.st_mode=folder | S_ISVTX
        precondition(LoginItem.matchesNode(parent,folder,st))
        precondition(!LoginItem.matchesNode(parent+"/local.boreal.cooling",folder,st))
        st.st_uid=501
        precondition(!LoginItem.matchesNode(parent,folder,st))
        st.st_uid=0
        st.st_gid=20
        precondition(!LoginItem.matchesNode(parent,folder,st))
        st.st_gid=0
        for mode:mode_t in [S_IFDIR | 0o1777, S_IFDIR | 0o775, S_IFLNK | 0o755, S_IFDIR | 0o2755] {
            st.st_mode=mode
            precondition(!LoginItem.matchesNode(parent,folder,st))
        }
        print("PASS: accept 0755 and 1755 only on the root-owned shared parent, reject unsafe modes and links")
    }
    static func checkThrottling() {
        var r=Throttling()
        precondition(r.state == .unavailable)
        r.apply(PowerLimits(speed:-1,scheduler:115,gpu:-1))
        precondition(r.state == .unavailable && r.speed==nil && r.scheduler==nil && r.gpu==nil)
        r.thermal = .nominal
        precondition(r.state == .clear)
        r.thermal = .fair
        precondition(r.state == .clear)
        r.apply(PowerLimits(speed:92,scheduler:100,gpu:0))
        precondition(r.state == .cpuLimit && r.speed==92 && r.gpu==false)
        r.apply(PowerLimits(speed:100,scheduler:60,gpu:-1))
        precondition(r.state == .cpuLimit && r.gpu==nil)
        r.apply(PowerLimits(speed:100,scheduler:100,gpu:1))
        precondition(r.state == .gpuLimit)
        r.thermal = .serious
        precondition(r.state == .thermal)
        r.thermal = .critical
        precondition(r.state == .thermal)
        r.thermal = .nominal
        r.apply(PowerLimits(speed:-1,scheduler:-1,gpu:0))
        precondition(r.state == .clear && r.speed==nil)
        print("PASS: no false positive from warmth, CPU ceilings, GPU cap, serious, critical and recovery")
        for tr in Strings.allCases {
            let labels=tr.throttle
            let terms=[labels.title,labels.active,labels.cpu,labels.clear,labels.speed,labels.scheduler,labels.gpu,labels.note]
            precondition(terms.allSatisfy{!$0.isEmpty})
            precondition(Throttling().title(tr)==tr.noData && r.title(tr)==labels.clear)
        }
        print("PASS: throttle status, per-channel details and limitations in all 16 languages")
    }
    static func checkCPU() {
        var policy=CPUEvidence()
        var reads=0, resets=0
        func tick(_ t:Double,_ load:Float=95,_ temp:Float?=60,_ pressure:ProcessInfo.ThermalState = .nominal,
                  event:Int?=nil,level:Double=1,activity:Double=0.97,low:Bool=false,missing:Bool=false,
                  cluster:Int?=nil)->CPUStatus {
            policy.update(time:t,load:load,temperature:temp,thermal:pressure,lowPower:low){reset in
                reads+=1
                if reset {resets+=1}
                if missing {return nil}
                if reset {return []}
                return (0..<3).map{CPUCluster(activity:activity,level:cluster==nil || cluster==$0 ? level:1,signal:event==$0 ? 0.025:0)}
            }
        }
        precondition(tick(0,105) == .unavailable && reads==0)
        precondition(tick(1,5,90,.serious) == .idle && reads==0)
        precondition(tick(2,29) == .idle && reads==0)
        precondition(tick(3,30) == .sampling && reads==1)
        precondition(tick(5,23) == .sampling && reads==1)
        precondition(tick(7) == .clear && reads==2)
        precondition(tick(8,95,80) == .clear && reads==2)
        precondition(tick(9,95,80) == .clear && reads==3)
        precondition(tick(10,19) == .idle && reads==3)
        precondition(tick(11) == .sampling && resets==2)
        precondition(tick(25) == .sampling && resets==3)
        precondition(tick(29,missing:true) == .unavailable)
        precondition(tick(30,.nan) == .unavailable)
        print("PASS: CPU high-load gate, hysteresis, hot and normal pacing, missing data and long gaps")

        policy=CPUEvidence()
        precondition(tick(0) == .sampling)
        precondition(tick(4,event:0) == .clear)
        precondition(tick(8,event:1) == .clear)
        precondition(tick(12,event:1) == .signal)
        precondition(tick(16,event:1,activity:0.2) == .clear)
        precondition(tick(20,event:1) == .clear)
        precondition(tick(24,event:1) == .signal)
        precondition(tick(25,10) == .idle)
        precondition(tick(26,event:1) == .sampling)
        precondition(tick(30,event:1) == .clear)
        print("PASS: CPU evidence stays per cluster, rejects brief and idle events, clears on recovery")

        for mode in 0..<6 {
            policy=CPUEvidence()
            _=tick(0);_=tick(4);_=tick(8)
            let pressure:ProcessInfo.ThermalState=mode==1 ? .nominal:.fair
            let load:Float=mode==2 ? 40:95
            let temp:Float=mode==3 ? 50:83
            let rank:Double=mode==4 ? 0.95:0.75
            precondition(tick(10,load,temp,pressure,level:rank,low:mode==5) == .clear)
            let expected:CPUStatus = mode==0 ? .likely : [1,3].contains(mode) ? .slowdown:.clear
            precondition(tick(12,load,temp,pressure,level:rank,low:mode==5) == expected)
            precondition(tick(14,95,84,.fair,level:1) == .clear)
        }
        func reference() {
            policy=CPUEvidence()
            _=tick(0);_=tick(4);_=tick(8)
        }
        reference()
        precondition(tick(10,99,101,level:0.72,cluster:0) == .clear)
        precondition(tick(12,99,101,level:0.72,cluster:1) == .clear)
        precondition(tick(14,99,101,level:0.72,cluster:1) == .slowdown)
        precondition(tick(16,99,101,level:0.72,cluster:1) == .slowdown)
        precondition(tick(18,99,101,level:0.72,cluster:1) == .slowdown)
        precondition(tick(20,99,101,level:0.72,cluster:1) == .likely)
        precondition(tick(22,99,93,level:0.83,cluster:1) == .likely)
        precondition(tick(24,99,89,level:0.83,cluster:1) == .slowdown)
        precondition(tick(26,99,92,level:0.9,cluster:1) == .slowdown)
        precondition(tick(28,99,100,level:0.96,cluster:1) == .clear)
        for temp:Float? in [nil, .nan, .infinity, 80, 94] {
            reference()
            for t in stride(from:12,through:32,by:4) {
                precondition(tick(Double(t),99,temp,level:0.6) == (t==12 ? .clear:.slowdown))
            }
        }
        for mode in 0..<5 {
            reference()
            for t in stride(from:10,through:24,by:2) {
                let sample=tick(Double(t),mode==1 ? 70:98,100,level:mode==0 ? 1:0.67,
                                activity:mode==2 ? 0.8:1,low:mode==3)
                if mode<4 {precondition(sample == .clear)}
                if mode==4 && t==24 {precondition(sample == .likely)}
            }
        }
        for low in [true,false] {
            reference()
            _=tick(10,98,98,level:0.7)
            precondition(tick(12,98,98,level:0.7) == .slowdown)
            let before=reads
            precondition(tick(13,low ? 98:52,98,low:low) == .clear && reads==before)
            precondition(tick(14,98,98,level:0.7) == .clear)
            precondition(tick(16,98,98,level:0.7) == .clear)
        }
        reference()
        _=tick(10,98,98,level:0.65)
        precondition(tick(12,98,98,level:0.65) == .slowdown)
        precondition(tick(14,98,98,missing:true) == .unavailable)
        for t in stride(from:16,through:28,by:2) {
            precondition(tick(Double(t),98,98,level:0.65) == .clear)
        }
        print("PASS: same-cluster yellow and orange, hysteresis, recovery, missing readings, short breaks and power mode")
        for mode in 0...7 {
            reference()
            _=tick(10,99,98,.fair,level:0.7)
            precondition(tick(12,99,98,.fair,level:0.7) == .likely)
            var continuity=CPUEvidence.Continuity()
            continuity.latest=policy.reference
            continuity.hide(at:13,temporary:mode != 1)
            let resume=continuity.take(at:mode==2 ? 17:14)
            precondition((resume == nil) == (mode==1 || mode==2))
            precondition(continuity.take(at:14)==nil)
            policy=CPUEvidence()
            let t:Double=mode==3 ? 23:19
            let first=policy.update(time:t,load:mode==4 ? 50:98,temperature:mode==5 ? 70:98,
                                    thermal:.fair,lowPower:mode==6,resume:resume) {reset in
                precondition(reset)
                return []
            }
            precondition(first == .sampling)
            let level:Double=mode==7 ? 1:0.7
            precondition(tick(t+2,99,98,.fair,level:level) == (mode==0 ? .sampling:.clear))
            precondition(tick(t+4,99,98,.fair,level:level) == (mode==0 ? .likely:.clear))
        }
        print("PASS: brief occlusion needs fresh observations, no carry after close, long gap, cooling, power or load changes")
        var r=Throttling()
        r.diagnostic = .signal
        precondition(r.cpuState == .clear)
        r.diagnostic = .slowdown
        precondition(r.state == .slowdown)
        r.diagnostic = .likely
        precondition(r.state == .likely)
        r.speed=75
        precondition(r.state == .cpuLimit)
        r.gpu=true
        precondition(r.state == .gpuLimit)
        r.thermal = .critical
        precondition(r.state == .thermal && r.cpuState == .cpuLimit)
        r.apply(PowerLimits(speed:-1,scheduler:-1,gpu:-1))
        precondition(r.cpuState == .likely && r.state == .thermal)
        for tr in Strings.allCases {
            let c=tr.cpuDiagnostic
            precondition([c.idle,c.title,c.sampling,c.signal,c.slowdown,c.likely,c.note].allSatisfy{!$0.isEmpty})
            var label=Throttling(thermal:.nominal)
            var titles=[label.title(tr)]
            label.diagnostic = .slowdown
            titles.append(label.title(tr))
            label.diagnostic = .likely
            titles.append(label.title(tr))
            label.apply(PowerLimits(speed:100,scheduler:90,gpu:0))
            titles.append(label.title(tr))
            precondition(titles==[tr.throttle.clear,c.slowdown,c.likely,tr.throttle.cpu] && Set(titles).count==4)
        }
        print("PASS: sustained P-state drop with pressure, low power and load exclusions, direct signal precedence, 16 locales")
    }
    @MainActor static func main() {
        _ = NSApplication.shared
        let plot=TraceView(frame:NSRect(x:0,y:0,width:380,height:140))
        plot.wantsLayer=true
        let now=Date()
        plot.update(history:[Point(time:now.addingTimeInterval(-1),cpu:40,gpu:.nan),
                             Point(time:now,cpu:45,gpu:.nan)],tr:.ru,limit:85)
        plot.updateLayer()
        precondition(plot.layer?.contents != nil)
        plot.clear()
        precondition(plot.layer?.contents==nil)
        print("PASS: chart handles missing GPU data and releases its backing image")
        checkCPU()
        checkHelperParent()
        checkThrottling()
        let m=Monitor()
        precondition(UserDefaults.standard.bool(forKey:"coolingRequested"))
        precondition(m.monitoring && !m.requested && m.phase == .off && !m.canArm)
        m.begin()
        precondition(m.throttle.reading.state == .unavailable)
        m.visibility(true)
        precondition(m.throttle.reading.thermal != nil)
        m.visibility(false)
        m.lifecycle(NSWorkspace.screensDidSleepNotification)
        m.visibility(true)
        precondition(m.throttle.reading.state == .unavailable)
        m.lifecycle(NSWorkspace.screensDidWakeNotification)
        precondition(m.throttle.reading.thermal != nil)
        RunLoop.main.run(until:Date().addingTimeInterval(1.6))
        precondition(m.current == nil && m.telemetry?.fans == nil && m.telemetry?.load != nil)
        precondition(m.statusReading.hasPrefix("CPU ") && m.watts == nil)
        print("PASS: no-controller fallback to system CPU load and thermal state")
        var s=Snapshot()
        s.left.mode=0;s.right.mode=0
        m.current=s
        m.arm();m.arm(testOnly:true);m.test();m.stop()
        precondition(!m.requested && !m.testing && !m.canArm && m.phase == .off)
        precondition(UserDefaults.standard.bool(forKey:"coolingRequested"))
        let engine=Engine()
        let forced=Settings(enabled:true,threshold:85,rule:m.returnRule,testID:UUID())
        let reading=engine.read(forced,allowProbe:true)
        precondition(reading.telemetry != nil && reading.sample==nil && reading.phase == .off)
        precondition(engine.suspend())
        precondition(Cadence.interval(reading,visible:false,enabled:true,threshold:85,failures:0)==5)
        precondition(Cadence.interval(reading,visible:true,enabled:true,threshold:85,failures:0)==1)
        print("PASS: imported preference, test request and forced control settings cannot reach IPC")
        m.lifecycle(NSWorkspace.willSleepNotification)
        precondition(m.throttle.reading.state == .unavailable)
        precondition(m.current==nil && m.telemetry==nil && m.covered)
        m.lifecycle(NSWorkspace.didWakeNotification)
        RunLoop.main.run(until:Date().addingTimeInterval(0.45))
        precondition(m.telemetry != nil && !m.covered && !m.requested)
        m.shutdown()
        RunLoop.main.run(until:Date().addingTimeInterval(0.06))
        precondition(m.throttle.reading.state == .unavailable)
        print("PASS: diagnostics clear on occlusion, sleep and shutdown, late reads discarded")
        print("PASS: monitoring-only sleep, wake, shutdown and adaptive polling")
        m.telemetry=Telemetry(cpu:50,gpu:41,fans:[FanDisplay(0,2000,1000,6000), FanDisplay(1,2200,1000,6000)])
        precondition(!m.offersSetup && !m.canArm && m.monitoring)
        precondition(Strings.allCases.count == 16 && Strings.allCases.allSatisfy{$0.setupGuide.contains("Boreal Installer")})
        print("PASS: unsupported two-fan model hides setup, all supported languages include the setup hint")
        for n in 0...16 {
            m.telemetry=Telemetry(cpu:41,gpu:nil,watts:nil,fans:(0..<n).map{FanDisplay($0,Float(1600+90*$0),1200,5600)})
            precondition(m.panelHeight<=666 && m.displays.count==n)
            precondition(m.gpu==nil && m.cpu==41 && m.watts==nil && !m.canArm)
            if n==0 {precondition(m.monitorHint == m.strings.fanless)}
        }
        precondition(FanDisplay(1,0,nil,nil).rpm==0)
        precondition(FanDisplay(1,.nan,1200,.infinity).rpm==nil)
        precondition(FanDisplay(0,2000,nil,0).maximum==nil)
        print("PASS: bounded layouts, partial data, unknown speed versus zero RPM")
    }
}
