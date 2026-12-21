// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import ServiceManagement

// Both jobs belong to the same signed app. A one-shot login agent lets the
// user independently disable automatic launch without quitting a running GUI.
enum LoginItem {
    static let systemPath="/Applications/Boreal.app"
    static let userPath=FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Applications/Boreal.app").path
    static let system=Bundle.main.bundlePath == systemPath
    static let installed=system || Bundle.main.bundlePath == userPath
    static let agent:SMAppService = {
        if system && compatible(), #available(macOS 27.2, *) {
            return SMAppService.agent(plistName:"local.boreal.cooling.start.plist")
        }
        return SMAppService.mainApp
    }()
    static let daemon = SMAppService.daemon(plistName:"local.boreal.cooling.fans.plist")

    private static let helperParent="/Library/PrivilegedHelperTools"
    static func matchesNode(_ path:String, _ mode:mode_t, _ info:stat) -> Bool {
        guard info.st_uid==0, info.st_gid==0 else {return false}
        // macOS also creates the shared parent with the sticky bit set.
        // Do not relax the mode of Boreal's own files or directories.
        if path==helperParent && mode == (S_IFDIR | 0o755) && info.st_mode == (mode | S_ISVTX) {
            return true
        }
        return info.st_mode == mode && (mode & S_IFMT != S_IFREG || info.st_nlink==1)
    }
    private static func protectedNode(_ path:String, _ mode:mode_t) -> Bool {
        var info=stat()
        return lstat(path,&info)==0 && matchesNode(path,mode,info)
    }
    static let provisioned:Bool = {
        guard compatible(),system,Bundle.main.bundleIdentifier=="local.boreal.cooling",
              getuid() != 0, getuid()==geteuid() else {return false}
        let tools=helperParent
        let store=tools+"/local.boreal.cooling"
        let folders=[systemPath,systemPath+"/Contents",systemPath+"/Contents/Helpers",
                     systemPath+"/Contents/MacOS",tools,store]
        return folders.allSatisfy{protectedNode($0,S_IFDIR|0o755)} &&
            protectedNode(systemPath+"/Contents/MacOS/Boreal",S_IFREG|0o755) &&
            protectedNode(systemPath+"/Contents/Helpers/BorealControl",S_IFREG|0o755) &&
            protectedNode(store+"/BorealControl",S_IFREG|0o755) &&
            protectedNode(store+"/client",S_IFREG|0o600)
    }()
    // No lookup of a system daemon on a user install or an unverified model.
    // The privileged side still authenticates the client and checks each write.
    static let authorized:Bool = {
        guard provisioned,daemon.status == .enabled else {return false}
        #if !BOREAL_TESTS
        allowVerifiedService()
        #endif
        return true
    }()
    static func checkHardware() -> Bool {
        guard compatible(),!clamshellClosed() else {return false}
        var device=Device()
        guard smc_open(&device) else {return false}
        defer {smc_close(&device)}
        var s=Snapshot()
        return sample(device,&s) && s.left.mode==0 && s.right.mode==0
    }
    static var enabled: Bool { installed && agent.status == .enabled }
    static func set(_ value: Bool) throws {
        guard installed else { throw CocoaError(.fileNoSuchFile) }
        if value {
            if agent.status == .notRegistered || agent.status == .notFound { try agent.register() }
            guard agent.status == .enabled else { throw CocoaError(.fileWriteNoPermission) }
        } else if agent.status == .enabled || agent.status == .requiresApproval {
            try agent.unregister()
        }
    }
    static func manage(_ action:String) -> Int32 {
        guard provisioned else {
            guard action=="--service-status" else {return 1}
            print("fans=unavailable login=\(installed ? agent.status.rawValue : -1)")
            return 0
        }
        if action=="--register-service" && !checkHardware() {return 1}
        do {
            switch action {
            case "--register-service":
                if daemon.status == .notRegistered || daemon.status == .notFound {
                    do { try daemon.register() }
                    catch { if daemon.status != .requiresApproval { throw error } }
                }
            case "--unregister-service":
                if daemon.status == .enabled || daemon.status == .requiresApproval {
                    try daemon.unregister()
                }
            case "--show-settings":
                SMAppService.openSystemSettingsLoginItems()
            default: break
            }
            print("fans=\(daemon.status.rawValue) login=\(agent.status.rawValue)")
            if action == "--register-service" && daemon.status != .enabled {
                if daemon.status == .requiresApproval {
                    print(LanguageChoice.saved.resolve().background)
                    return 2
                }
                return 1
            }
            return 0
        } catch { print(error as NSError); return 1 }
    }
}
