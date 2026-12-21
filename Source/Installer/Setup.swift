// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import CryptoKit
import Darwin

enum Operation { case monitor, control, rollback, remove }
enum Stage { case verifying, installing, probe, authorizing, activating, removing }
enum Outcome { case installed, approvedLater, removed, trashApp, rolledBack }
enum SetupIssue:Error {
    case damaged, running, incompatible, changed, failed, canceled, backup, mismatch, registration, session
}

struct Inventory {
    let eligible:Bool
    let userApp:Bool
    let systemApp:Bool
    let previous:Bool
    let version:String?
    var installed:Bool { userApp || systemApp }
    var initial:Operation {systemApp ? .control : .monitor}
    var canRollback:Bool { userApp && !systemApp && previous }
    func allows(_ op:Operation) -> Bool {
        switch op {
        case .monitor:return !systemApp
        case .control:return eligible
        case .rollback:return canRollback
        case .remove:return installed && (!systemApp || (eligible && !userApp))
        }
    }
    static func detect() -> Inventory {
        let user=Setup.exists(Setup.user)
        let system=Setup.exists(Setup.system)
        let path=(system ? Setup.system:Setup.user).appendingPathComponent("Contents/Info.plist")
        let v=(try? Data(contentsOf:path)).flatMap{try? PropertyListSerialization.propertyList(from:$0,format:nil) as? [String:Any]}
        let version=(v?["CFBundleIdentifier"] as? String)=="local.boreal.cooling" ? v?["CFBundleShortVersionString"] as? String:nil
        return Inventory(eligible:Setup.compatible,userApp:user,systemApp:system,
                         previous:Setup.exists(Setup.folder.appendingPathComponent(".Boreal.previous")),version:version)
    }
}

final class Setup {
    static let folder=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")
    static let user=folder.appendingPathComponent("Boreal.app")
    static let system=URL(fileURLWithPath:"/Applications/Boreal.app",isDirectory:true)
    static let store=URL(fileURLWithPath:"/Library/PrivilegedHelperTools/local.boreal.cooling")
    static let compatible:Bool = {
        #if arch(arm64)
        var n=64, bytes=[CChar](repeating:0,count:64)
        return sysctlbyname("hw.model",&bytes,&n,nil,0)==0 && String(cString:bytes)=="Mac17,9"
        #else
        return false
        #endif
    }()
    static func exists(_ url:URL) -> Bool {
        var st=stat()
        return lstat(url.path,&st)==0 || errno != ENOENT
    }
    private let resources:URL
    private let files:URL
    private let manifest:[String:String]
    private let stage:(Stage)->Void
    private let fm=FileManager.default
    init(progress:@escaping(Stage)->Void={_ in}) throws {
        guard getuid() != 0,getuid()==geteuid(),let dir=Bundle.main.resourceURL,
              let data=try? Data(contentsOf:dir.appendingPathComponent("Payload.plist")),
              let hashes=try? PropertyListSerialization.propertyList(from:data,format:nil) as? [String:String]
              else {throw SetupIssue.damaged}
        resources=dir
        files=Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/BorealFiles")
        manifest=hashes
        stage=progress
    }
    private func verify(_ file:URL,_ key:String) throws {
        var st=stat()
        guard lstat(file.path,&st)==0, st.st_mode & S_IFMT == S_IFREG,
              st.st_size>0,st.st_size<64*1024*1024,let expected=manifest[key],
              let data=try? Data(contentsOf:file,options:.mappedIfSafe),
              SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined()==expected else {throw SetupIssue.damaged}
    }
    // Execute fixed system tools or verified payloads, without a command interpreter for arguments.
    @discardableResult
    private func run(_ path:String,_ args:[String],allow:[Int32]=[0],failure:SetupIssue = .failed) throws -> (Int32,String) {
        let proc=Process(),pipe=Pipe()
        proc.executableURL=URL(fileURLWithPath:path)
        proc.arguments=args
        proc.standardInput=FileHandle.nullDevice
        proc.standardOutput=pipe
        proc.standardError=pipe
        proc.environment=["PATH":"/usr/bin:/bin:/usr/sbin:/sbin","HOME":fm.homeDirectoryForCurrentUser.path,
                          "TMPDIR":fm.temporaryDirectory.path,"LC_ALL":"C"]
        do {try proc.run()} catch {throw failure}
        let text=String(decoding:pipe.fileHandleForReading.readDataToEndOfFile(),as:UTF8.self)
        proc.waitUntilExit()
        guard proc.terminationReason == .exit,allow.contains(proc.terminationStatus) else {
            if text.contains("Quit Boreal") {throw SetupIssue.running}
            if text.contains("backup") || text.contains("Rollback copy") {throw SetupIssue.backup}
            throw failure
        }
        return (proc.terminationStatus,text)
    }
    private func ensureConsole() throws {
        var st=stat()
        guard getuid()>=501,stat("/dev/console",&st)==0,st.st_uid==getuid() else {throw SetupIssue.session}
    }
    private func verifyInstaller() throws {
        try run("/usr/bin/codesign",["--verify","--deep","--strict","--all-architectures",
            "-R=identifier \"local.boreal.installer\"",Bundle.main.bundlePath],failure:.damaged)
        try verify(files,"Files")
        for name in ["Boreal.zip","Control.pkg","Remove.pkg","activate.sh","guards.sh"] {
            try verify(resources.appendingPathComponent(name),name)
        }
    }
    private func withApp<T>(_ body:(URL)throws->T) throws -> T {
        let temp=fm.temporaryDirectory.appendingPathComponent("Boreal-\(UUID().uuidString)",isDirectory:true)
        try fm.createDirectory(at:temp,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
        defer {try? fm.removeItem(at:temp)}
        let file=resources.appendingPathComponent("Boreal.zip")
        try run("/usr/bin/ditto",["-x","-k",file.path,temp.path],failure:.damaged)
        let base=temp.appendingPathComponent("Boreal.app")
        try run(files.path,["--prepare",base.path,Self.folder.path],failure:.damaged)
        try verify(base.appendingPathComponent("Contents/MacOS/Boreal"),"GUI")
        try verify(base.appendingPathComponent("Contents/MacOS/BorealPanel"),"Panel")
        return try body(base)
    }
    func inspect() throws {
        try verifyInstaller()
        try withApp {_ in print("Verified universal app, installer, file manager, scripts and optional packages.")}
    }
    private func service(_ args:[String]=[],allow:[Int32]=[0]) throws -> Int32 {
        try run("/bin/bash",[resources.appendingPathComponent("activate.sh").path]+args,
                allow:allow,failure:.registration).0
    }
    private func checkSystem() throws {
        let digest=manifest["Digest"] ?? ""
        guard digest.count==40,digest.allSatisfy(\.isHexDigit) else {throw SetupIssue.damaged}
        try verify(Self.system.appendingPathComponent("Contents/MacOS/Boreal"),"SystemGUI")
        try verify(Self.system.appendingPathComponent("Contents/MacOS/BorealPanel"),"Panel")
        try verify(Self.system.appendingPathComponent("Contents/Helpers/BorealControl"),"Worker")
        try run("/usr/bin/codesign",["--verify","--strict","--architecture","arm64",
            "-R=identifier \"local.boreal.cooling\" and cdhash H\"\(digest)\"",Self.system.path],failure:.mismatch)
        _=try service(["--check-only"])
    }
    private func package(_ name:String) throws {
        try ensureConsole()
        let file=resources.appendingPathComponent(name)
        try verify(file,name)
        stage(.authorizing)
        try run("/usr/bin/open",["-W","-n","-a","/System/Library/CoreServices/Installer.app",file.path],failure:.canceled)
        try ensureConsole()
    }
    func perform(_ op:Operation,inventory:Inventory) throws -> Outcome {
        stage(.verifying)
        try ensureConsole()
        let current=Inventory.detect()
        guard current.allows(op),current.userApp==inventory.userApp,current.systemApp==inventory.systemApp,
              current.version==inventory.version else {throw SetupIssue.changed}
        try verifyInstaller()
        guard try run("/usr/bin/pgrep",["-x","Boreal|BorealPanel|BorealControl"],allow:[0,1]).0==1 else {throw SetupIssue.running}
        if op == .remove && current.systemApp {
            guard (try? checkSystem()) != nil else {throw SetupIssue.mismatch}
            stage(.removing)
            _=try service(["--unregister"])
            try package("Remove.pkg")
            guard !Self.exists(Self.store) else {throw SetupIssue.canceled}
            return .trashApp
        }
        if op == .rollback || op == .remove {
            stage(op == .remove ? .removing:.installing)
            try run(files.path,[op == .remove ? "--remove":"--rollback",Self.user.path,Self.folder.path])
            return op == .remove ? .removed:.rolledBack
        }
        return try withApp {base in
            func userAction(_ command:String) throws {
                try run(files.path,[command,base.path,Self.folder.path])
            }
            if op == .monitor {
                guard !current.systemApp else {throw SetupIssue.changed}
                if current.userApp && current.previous {throw SetupIssue.backup}
                stage(.installing)
                try userAction(current.userApp ? "--update":"--install")
                return .installed
            }
            guard op == .control,Self.compatible else {throw SetupIssue.incompatible}
            stage(.probe)
            try run(base.appendingPathComponent("Contents/MacOS/Boreal").path,
                    ["--check-hardware"],failure:.incompatible)
            if current.userApp {try userAction("--check-migration")}
            if !current.systemApp || (try? checkSystem()) == nil {
                try package("Control.pkg")
                do {try checkSystem()} catch {throw SetupIssue.canceled}
            }
            stage(.activating)
            try ensureConsole()
            var login=false
            if current.userApp {
                let old=Self.user.appendingPathComponent("Contents/MacOS/Boreal").path
                login=try run(old,["--service-status"]).1.contains(" login=1")
                if login {try run(old,["--disable-login"])}
                do {try userAction("--retire")} catch {
                    if login {_=try? run(old,["--enable-login"])}
                    throw error
                }
            }
            let result=try service(allow:[0,2])
            if login {try run(Self.system.appendingPathComponent("Contents/MacOS/Boreal").path,["--enable-login"])}
            return result==2 ? .approvedLater:.installed
        }
    }
}
