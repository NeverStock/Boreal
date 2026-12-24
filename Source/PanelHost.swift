// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import Combine

// One peer per window session. The process that owns the login item, hardware
// queue and service connection stays alive across all panel launches.
@MainActor final class PanelHost {
    private let monitor:Monitor
    private var peer:WindowLink?
    private var process:Process?
    private var acknowledged:UInt64=0
    private var waiting=false
    private var visible=false
    private var preferences=false
    private var lastSent:Date?
    private var sent:WindowState?
    private var queued=false
    private var appearance=AppTheme.saved
    private var burst=0
    private var since=0.0
    private var startup:DispatchWorkItem?
    var fallback:((WindowAction)->Void)?
    var quit:(()->Void)?
    init(_ monitor:Monitor) {self.monitor=monitor}

    var panelURL:URL? {
        guard let exe=Bundle.main.executableURL else {return nil}
        let url=exe.deletingLastPathComponent().appendingPathComponent("BorealPanel")
        return validPanel(url.path) ? url:nil
    }
    private func start(_ action:WindowAction)->Bool {
        guard let url=panelURL,let (channel,input)=WindowLink.pair() else {return false}
        let child=Process()
        child.executableURL=url
        child.arguments=["--panel"]
        child.standardInput=input
        child.standardOutput=FileHandle.nullDevice
        child.standardError=FileHandle.nullDevice
        defer {try? input.close()}
        do {try child.run()} catch {channel.finish();return false}
        process=child
        attach(channel,action)
        return true
    }
    func attach(_ channel:WindowLink,_ action:WindowAction) {
        precondition(peer==nil)
        lastSent=nil
        sent=nil
        appearance=AppTheme.saved
        peer=channel
        acknowledged=0
        burst=0
        since=ProcessInfo.processInfo.systemUptime
        waiting=true
        channel.receive={ [weak self,weak channel] data in
            guard let self,let channel,self.peer===channel else {return false}
            return self.accept(data)
        }
        channel.disconnected={ [weak self,weak channel] in
            guard let self,let channel,self.peer===channel else {return}
            let failed=self.waiting
            self.detach()
            if failed {self.fallback?(action)}
        }
        // If a broken UI cannot start, the built-in preview renderer is still
        // available for controls and warnings. No restart loop.
        let timeout=DispatchWorkItem { [weak self,weak channel] in
            guard let self,let channel,self.peer===channel,self.waiting else {return}
            channel.finish()
        }
        startup=timeout
        DispatchQueue.main.asyncAfter(deadline:.now()+6,execute:timeout)
    }
    private func validPanel(_ path:String)->Bool {
        var st=stat()
        guard lstat(path,&st)==0,st.st_mode & S_IFMT == S_IFREG,st.st_nlink==1,
              st.st_mode & 0o7022==0,st.st_mode & 0o100 != 0 else {return false}
        // LoginItem.provisioned also verifies every enclosing directory before
        // enabling control. User-writable installations remain monitor-only.
        #if !BOREAL_TESTS
        if !monitor.monitoring {return st.st_uid==0 && st.st_gid==0 && st.st_mode & 0o777==0o755}
        #endif
        return st.st_uid==0 || st.st_uid==getuid()
    }
    func present(_ action:WindowAction) {
        if peer == nil && !start(action) {fallback?(action);return}
        publish(action)
    }
    func changed() {
        guard visible || preferences,let channel=peer,!queued else {return}
        queued=true
        DispatchQueue.main.async { [weak self,weak channel] in
            guard let self,let channel,self.peer===channel else {return}
            self.queued=false
            if self.visible || self.preferences {self.publish(nil)}
        }
    }
    private func publish(_ action:WindowAction?) {
        guard let peer else {return}
        let m=monitor,r=m.throttle.reading
        let options=WindowOptions(login:m.login,showPower:m.showPower,threshold:m.threshold,gap:m.returnRule.gap,
            automatic:m.returnRule.enabled,language:m.language,strings:m.strings,theme:appearance,
            menu:m.menuBarMode,curve:m.curve,updateChecks:m.updateChecks)
        // Preferences only need settings, sensor availability and notices.
        // Leave lastSent untouched so a revealed panel gets the full gap.
        if !visible,preferences,action==nil,let sent,sent.ack==acknowledged,
           sent.options==options,sent.control == !m.monitoring,sent.note==m.note,
           m.note==nil,(sent.watts==nil)==(m.watts==nil) {return}
        var message=WindowState(version:WindowLink.version,ack:acknowledged,action:action,options:options,
            control:!m.monitoring,offersSetup:m.offersSetup,covered:m.covered,requested:m.requested,
            testing:m.testing,seconds:m.seconds,phase:m.phase,returning:m.returning,
            percent:m.percent,note:m.note,lastReturn:m.lastReturn,
            cpu:m.cpu,gpu:m.gpu,watts:m.watts,load:m.telemetry?.load,
            fans:m.monitoring ? m.telemetry?.fans:m.displays,
            leftMode:m.current?.left.mode,rightMode:m.current?.right.mode,
            telemetry:m.telemetry != nil,hasSample:m.current != nil,thermal:r.thermal?.rawValue,
            speed:r.speed,scheduler:r.scheduler,gpuLimit:r.gpu,diagnostic:r.diagnostic,
            history:HistoryUpdate(m.history,previous:lastSent))
        // A command can publish synchronously before an already queued change.
        // Only drop identical ordinary frames, including the history position.
        if action==nil,let sent,message==sent {return}
        let reuse=action==nil && sent?.ack==acknowledged && sent?.options==options
        lastSent=m.history.last?.time
        sent=message
        sent?.action=nil
        sent?.history=HistoryUpdate(m.history,previous:lastSent)
        if reuse {message.options=nil}
        peer.post(message)
    }
    private func accept(_ data:Data)->Bool {
        let now=ProcessInfo.processInfo.systemUptime
        if now-since>=1 {since=now;burst=0}
        burst+=1
        guard burst<=64, data.count<=1024,let request=WindowLink.decode(Request.self,data),
              request.version==WindowLink.version,request.sequence==acknowledged+1,
              request.command.valid(control:!monitor.monitoring) else {return false}
        if waiting {
            guard case .ready=request.command else {return false}
            startup?.cancel();startup=nil;waiting=false
        } else if case .ready=request.command {return false}
        acknowledged=request.sequence
        switch request.command {
        case .ready:return true
        case .preferences(let open):preferences=open
        case .visible(let flag,let occluded):
            visible=flag
            monitor.visibility(flag,occluded:occluded)
        case .threshold(let value):monitor.threshold=value
        case .curve(let value):monitor.curve=value
        case .rule(let on,let gap):monitor.returnRule=ReturnRule(enabled:on,gap:gap)
        case .menu(let value):monitor.menuBarMode=value
        case .power(let value):monitor.showPower=value
        case .login(let value):monitor.setLogin(value)
        case .updateChecks(let value):monitor.updateChecks=value
        case .checkNow:monitor.checkNow()
        case .language(let choice):monitor.setLanguage(choice)
        case .appearance(let value):
            appearance=value
            UserDefaults.standard.set(value.rawValue,forKey:"appearance")
            value.apply()
        case .arm:monitor.arm()
        case .stop:monitor.stop()
        case .test:monitor.test()
        case .testOnly:monitor.arm(testOnly:true)
        case .cancelTest:monitor.cancelTest()
        case .quit:quit?();return true
        case .closed:detach();return true
        }
        publish(nil)
        return true
    }
    func detach() {
        startup?.cancel();startup=nil
        let channel=peer,child=process
        peer=nil; process=nil
        visible=false;preferences=false;waiting=false;queued=false;lastSent=nil;sent=nil
        channel?.finish()
        monitor.visibility(false)
        if let child {
            // Give the panel time to finish normally after EOF. Signal only
            // the Process we launched if its event loop is no longer responsive.
            DispatchQueue.main.asyncAfter(deadline:.now()+1) {
                if child.isRunning {child.terminate()}
            }
        }
    }
}
