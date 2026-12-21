// SPDX-License-Identifier: GPL-3.0-only
import Foundation

@main struct TestInstaller {
    static func main() {
        do { try exercise() } catch {print("Setup test failed",error);exit(1)}
    }
    static func exercise() throws {
        guard Setup.folder.lastPathComponent=="Test Applications",
              Setup.folder.deletingLastPathComponent().lastPathComponent.hasPrefix("BorealTests."),
              Setup.system.lastPathComponent=="fixture-only" else {exit(1)}
        let unsupported=Inventory(eligible:false,userApp:false,systemApp:false,previous:false,version:nil)
        let supported=Inventory(eligible:true,userApp:false,systemApp:false,previous:false,version:nil)
        let legacy=Inventory(eligible:true,userApp:false,systemApp:true,previous:false,version:"2.13")
        precondition(unsupported.initial == .monitor && unsupported.allows(.monitor) && !unsupported.allows(.control))
        precondition(supported.initial == .monitor && supported.allows(.control) && !supported.allows(.remove))
        precondition(legacy.initial == .control && !legacy.allows(.monitor) && !legacy.allows(.rollback))
        print("PASS: inventory hides control on unsupported Macs and avoids duplicate user installs")
        let runner=try Setup()
        let initial=Inventory.detect()
        precondition(!initial.installed)
        let installed=try runner.perform(.monitor,inventory:initial)
        precondition(installed == .installed)
        let current=Inventory.detect()
        let expected=Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String
        precondition(expected?.isEmpty==false && current.userApp && !current.systemApp && current.version==expected)
        precondition(!Setup.exists(Setup.user.appendingPathComponent("Contents/Helpers")))
        precondition(!Setup.exists(Setup.user.appendingPathComponent("Contents/Library")))
        print("PASS: graphical installer engine installs the prebuilt app in an isolated directory with no service files")
        do {
            _=try runner.perform(.monitor,inventory:initial)
            fatalError("Accepted a stale destination")
        } catch SetupIssue.changed {}
        print("PASS: changed installation state rejected before overwriting")
        let old=try FileManager.default.attributesOfItem(atPath:Setup.user.path)[.systemFileNumber] as! NSNumber
        _=try runner.perform(.monitor,inventory:current)
        let updated=Inventory.detect()
        precondition(updated.canRollback)
        do {
            _=try runner.perform(.monitor,inventory:updated)
            fatalError("Overwrote an existing backup")
        } catch SetupIssue.backup {}
        _=try runner.perform(.rollback,inventory:updated)
        let restored=try FileManager.default.attributesOfItem(atPath:Setup.user.path)[.systemFileNumber] as! NSNumber
        precondition(old==restored)
        print("PASS: full user update preserves and restores the original installed directory")
    }
}
