// SPDX-License-Identifier: GPL-3.0-only
import AppKit

// Runs as BorealPanel --updates. This process has no hardware, helper or
// panel command channel. The owner can only request a check or dismiss it.
final class UpdateWindow:NativeForm,NSWindowDelegate {
    private enum Stage {case checking,current,available,downloading,ready,opening,failed}
    private var stage=Stage.checking
    private let channel:WindowLink
    private var shell:NSWindow?
    private var transfer:ReleaseNetwork?
    private var release:BorealRelease?
    private var file:URL?
    private var tr:Strings = .en
    private var manual=false
    private var started=false
    private var finishing=false
    private var progress:NSProgressIndicator?
    private let current=Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? ""

    static func run() {
        guard let link=WindowLink(STDIN_FILENO) else {exit(64)}
        let app=NSApplication.shared
        app.setActivationPolicy(.accessory)
        let controller=UpdateWindow(link)
        withExtendedLifetime(controller) {app.run()}
    }
    private init(_ link:WindowLink) {
        channel=link
        super.init(frame:NSRect(x:0,y:0,width:492,height:150))
        link.disconnected={ [weak self] in self?.finish() }
        link.receive={ [weak self] data in
            guard let self,data.count<=512,let command=WindowLink.decode(UpdateRequest.self,data) else {return false}
            self.receive(command)
            return true
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+5) { [weak self] in
            if self?.started==false {self?.finish()}
        }
    }
    required init?(coder:NSCoder) {nil}
    private func receive(_ request:UpdateRequest) {
        switch request {
        case .cancelAutomatic:
            if !manual {finish()}
        case let .check(explicit,language,theme):
            tr=language
            theme.apply()
            manual=manual || explicit
            if started {if manual {display(stage)};return}
            started=true
            if manual {display(.checking)}
            let network=ReleaseNetwork()
            transfer=network
            network.result={ [weak self] data in
                guard let self else {return}
                self.transfer=nil
                do {
                    guard let data else {throw URLError(.badServerResponse)}
                    self.release=try BorealRelease.newer(data,than:self.current)
                    if self.release != nil {self.display(.available)}
                    else if self.manual {self.display(.current)}
                    else {self.finish()}
                } catch {
                    if self.manual {self.display(.failed)} else {self.finish()}
                }
            }
            network.start()
        }
    }
    private func display(_ next:Stage) {
        guard !finishing else {return}
        stage=next
        clearRows()
        progress=nil
        let l=tr.updates,d=tr.updateDownload
        let title:String
        switch stage {
        case .checking:title=l.checking
        case .current:title=l.current
        case .available:title=l.available
        case .downloading:title=d.download+"…"
        case .ready:title=d.ready
        case .opening:title=d.install+"…"
        case .failed:title=release==nil ? l.failure:d.failed
        }
        let icon=NSImageView()
        icon.image=Bundle.main.image(forResource:"Boreal") ?? NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        place(icon,20,16,56,56)
        label(title,88,23,382,17,.semibold)
        label("Boreal "+current+(release.map{" → "+$0.version} ?? ""),88,49,382,13,.regular,true)
        var y:CGFloat=86
        if stage == .available,let release,!release.notes.isEmpty {
            let scroll=NSTextView.scrollableTextView()
            let view=scroll.documentView as! NSTextView
            view.isEditable=false
            view.font = .systemFont(ofSize:13)
            view.textContainerInset=NSSize(width:8,height:10)
            view.string=release.notes
            view.isAutomaticLinkDetectionEnabled=false
            view.textColor = .labelColor
            scroll.hasVerticalScroller=true
            scroll.borderType = .bezelBorder
            place(scroll,22,y,448,174)
            y+=188
        }
        if stage == .checking || stage == .downloading || stage == .opening {
            let bar=NSProgressIndicator()
            bar.minValue=0
            bar.maxValue=1
            bar.isIndeterminate=stage != .downloading
            if bar.isIndeterminate {bar.startAnimation(nil)}
            place(bar,22,y,448,12)
            progress=bar
            y+=28
        }
        if stage == .ready,let release {
            let hash=label("SHA-256  "+release.sha256,23,y,448,10,.regular,true)
            hash.isSelectable=true
            y+=26
        }
        if stage == .available || stage == .ready {
            y=prose(d.caution,23,y,446).frame.maxY+18
        }
        divider(0,y,492)
        y+=15
        if stage == .available || stage == .failed || stage == .ready {
            push(l.page,#selector(site),17,y,min(175,measure(l.page)+28))
        }
        var right:CGFloat=475
        func button(_ name:String,_ selector:Selector)->NSButton {
            let width=max(82,measure(name)+30)
            right-=width
            let b=push(name,selector,right,y,width)
            right-=5
            return b
        }
        if let release,stage == .available {
            let size=ByteCountFormatter.string(fromByteCount:Int64(release.size),countStyle:.file)
            button(d.download+" ("+size+")",#selector(download)).keyEquivalent="\r"
        }
        if stage == .ready { _=button(d.install,#selector(openInstaller)) }
        let cancel=button(stage == .available || stage == .ready ? l.later:
            (stage == .checking || stage == .downloading ? tr.cancel:tr.close),#selector(finish))
        cancel.keyEquivalent="\u{1b}"
        cancel.isEnabled=stage != .opening
        fit(y+41)
        let first=shell==nil
        if first {
            let w=NSWindow(contentRect:bounds,styleMask:[.titled,.closable],backing:.buffered,defer:false)
            w.isReleasedWhenClosed=false
            w.delegate=self
            w.contentView=self
            w.title="Boreal"
            shell=w
        }
        guard let shell else {return}
        shell.standardWindowButton(.closeButton)?.isEnabled=stage != .opening
        shell.setContentSize(frame.size)
        if first {shell.center()}
        if manual {NSApp.activate(ignoringOtherApps:true);shell.makeKeyAndOrderFront(nil)}
        else {shell.orderFront(nil)}
    }
    @objc private func site() {
        NSWorkspace.shared.open(release?.page ?? URL(string:BorealRelease.root+"/latest")!)
    }
    @objc private func download() {
        guard stage == .available,let release else {return}
        manual=true
        display(.downloading)
        let network=ReleaseNetwork(image:release)
        transfer=network
        network.progress={ [weak self] fraction in self?.progress?.doubleValue=fraction }
        network.result={ [weak self] bytes in
            guard let self else {return}
            self.transfer=nil
            do {
                guard let bytes else {throw URLError(.badServerResponse)}
                let folder=FileManager.default.temporaryDirectory.appendingPathComponent("Boreal-"+UUID().uuidString)
                try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
                do {self.file=try UpdateImage.store(bytes,release:release,in:folder)}
                catch {try? FileManager.default.removeItem(at:folder);throw error}
                self.display(.ready)
            } catch {self.display(.failed)}
        }
        network.start()
    }
    @objc private func openInstaller() {
        guard stage == .ready,let release,let file else {return}
        display(.opening)
        DispatchQueue.global(qos:.userInitiated).async {
            let app=try? UpdateImage.installer(file,release:release)
            DispatchQueue.main.async {
                guard let app else {self.display(.failed);return}
                guard !self.finishing else {UpdateImage.eject(app.deletingLastPathComponent());return}
                NSWorkspace.shared.openApplication(at:app,configuration:.init()) { running,_ in
                    DispatchQueue.main.async {
                        if running != nil {self.finish()}
                        else {UpdateImage.eject(app.deletingLastPathComponent());self.display(.failed)}
                    }
                }
            }
        }
    }
    func windowWillClose(_ notification:Notification) {finish()}
    @objc private func finish() {
        guard !finishing else {return}
        finishing=true
        transfer?.cancel()
        channel.disconnected=nil
        channel.finish()
        if let file {try? FileManager.default.removeItem(at:file.deletingLastPathComponent())}
        NSApp.terminate(nil)
    }
}
