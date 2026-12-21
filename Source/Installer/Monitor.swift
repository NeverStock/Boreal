// SPDX-License-Identifier: GPL-3.0-only
// Runs as the user. Never request or accept administrator privileges.
import AppKit
import Darwin
import Foundation

enum Failure: Error { case problem(String) }
func require(_ condition: Bool, _ reason: String) throws {
    if !condition { throw Failure.problem(reason) }
}

let manager = FileManager.default
let appID = "local.boreal.cooling"
let appName = "Boreal.app"
let uid = getuid()

func entry(_ url: URL) throws -> stat? {
    var st = stat()
    if lstat(url.path, &st) == 0 { return st }
    if errno == ENOENT {return nil}
    throw Failure.problem("Cannot inspect \(url.lastPathComponent).")
}

func userDirectory(_ url: URL) throws {
    guard let st = try entry(url) else {throw Failure.problem("Directory not found.")}
    try require(st.st_uid == uid && (st.st_mode & S_IFMT) == S_IFDIR &&
        st.st_mode & 0o022 == 0, "Choose a private directory you own, without links.")
}

func signature(_ url: URL) throws {
    let check = Process()
    check.executableURL = URL(fileURLWithPath:"/usr/bin/codesign")
    check.arguments = ["--verify", "--strict", "--deep", "--all-architectures",
                       "-R=identifier \"\(appID)\"", url.path]
    try check.run()
    check.waitUntilExit()
    try require(check.terminationStatus == 0, "Bundle signature or identifier check failed.")
}

// Check an exact layout, not just the plist. No helper, plugin or login agent.
func verify(_ root: URL) throws -> Int {
    var expected = Set(["", "Contents", "Contents/Info.plist", "Contents/MacOS",
        "Contents/MacOS/Boreal", "Contents/Resources", "Contents/Resources/Boreal.icns",
        "Contents/Resources/LICENSE", "Contents/_CodeSignature", "Contents/_CodeSignature/CodeResources"])
    // Permit migration and rollback of single-executable releases only.
    let panel="Contents/MacOS/BorealPanel"
    let hasPanel=try entry(root.appendingPathComponent(panel)) != nil
    if hasPanel {expected.insert(panel)}
    let directories:Set<String> = ["", "Contents", "Contents/MacOS", "Contents/Resources", "Contents/_CodeSignature"]
    for name in expected.sorted() {
        let url = name.isEmpty ? root : root.appendingPathComponent(name)
        guard let st = try entry(url) else {throw Failure.problem("Missing \(name).")}
        try require(st.st_uid == uid && st.st_mode & 0o7022 == 0, "Unsafe permissions or owner on \(name).")
        if directories.contains(name) {
            try require(st.st_mode & S_IFMT == S_IFDIR, "Expected folder at \(name).")
            for child in try manager.contentsOfDirectory(atPath:url.path) {
                try require(expected.contains(name.isEmpty ? child : name+"/"+child),
                            "Unexpected bundle entry. Build a fresh copy.")
            }
        } else {
            try require(st.st_mode & S_IFMT == S_IFREG && st.st_nlink == 1, "Expected a single regular file at \(name).")
            if name.hasPrefix("Contents/MacOS/") {try require(st.st_mode & 0o100 != 0,"Missing executable bit.")}
        }
    }
    try signature(root)
    let raw = try Data(contentsOf:root.appendingPathComponent("Contents/Info.plist"))
    guard let info = try PropertyListSerialization.propertyList(from:raw,format:nil) as? [String:Any],
          info["CFBundleIdentifier"] as? String == appID,
          info["CFBundleExecutable"] as? String == "Boreal",
          let v = info["CFBundleVersion"] as? String, let build = Int(v), build>0 else {
        throw Failure.problem("Invalid Boreal product.")
    }
    try require(hasPanel == (build>=31),"Window executable does not match the build.")
    return build
}

func moveAtomically(_ a: URL, _ b: URL, _ swap: Bool) throws {
    let flags = UInt32(swap ? RENAME_SWAP : RENAME_EXCL)
    try require(renamex_np(a.path,b.path,flags)==0, "Atomic move failed. Check permissions and free space.")
}

func run() throws {
    let args = Array(CommandLine.arguments.dropFirst())
    try require(uid != 0 && geteuid() == uid && args.count==3, "Use install.sh as your regular user.")
    let action=args[0]
    let source=URL(fileURLWithPath:args[1],isDirectory:true).standardizedFileURL
    let folder=URL(fileURLWithPath:args[2],isDirectory:true).standardizedFileURL
    let target=folder.appendingPathComponent(appName,isDirectory:true)
    let migrated=folder.appendingPathComponent(".Boreal.before-control",isDirectory:true)
    let backup=folder.appendingPathComponent(".Boreal.previous",isDirectory:true)
    if action=="--prepare" {
        print("Verified Boreal, build \(try verify(source)). No installation performed.")
        return
    }
    let migration=action=="--check-migration" || action=="--retire"
    try require(migration || ["--install","--update","--rollback","--remove"].contains(action),"Unknown operation.")
    #if INSTALLER_FIXTURE
    let testRoot=folder.deletingLastPathComponent()
    try require(testRoot.lastPathComponent.hasPrefix("BorealTests.") &&
                ["/private/tmp","/tmp"].contains(testRoot.deletingLastPathComponent().path) &&
                ["Test Applications","other"].contains(folder.lastPathComponent),"Missing private test fixture.")
    #else
    let home=manager.homeDirectoryForCurrentUser.appendingPathComponent("Applications")
    try require(folder.path==home.path,"Unexpected application directory.")
    let system=try entry(URL(fileURLWithPath:"/Applications/Boreal.app"))
    if action=="--retire" {
        try require(system?.st_uid==0 && system?.st_mode == (S_IFDIR | 0o755),"Missing protected installation.")
    } else if !migration && action != "--remove" {
        try require(system==nil,"Boreal already exists in /Applications. Use the system update option.")
    }
    #endif
    let copying=action=="--install" || action=="--update"
    let version=copying ? try verify(source) : 0
    if try entry(folder)==nil && action=="--install" {
        try manager.createDirectory(at:folder,withIntermediateDirectories:false,attributes:[.posixPermissions:0o755])
    }
    try userDirectory(folder)
    try require(folder.resolvingSymlinksInPath().path==folder.standardizedFileURL.path,"Linked destination refused.")
    #if !INSTALLER_FIXTURE
    let running=NSRunningApplication.runningApplications(withBundleIdentifier:appID)
    try require(running.isEmpty, "Quit Boreal first (⌘Q).")
    #endif
    let existing=try entry(target) != nil
    try require(existing == (action != "--install"), existing ? "Already installed. Use --update." : "No managed installation here.")
    let old=existing ? try verify(target) : 0

    if migration {
        try require(try entry(migrated)==nil,"Preserve the existing .Boreal.before-control backup elsewhere first.")
        try require(old <= (try verify(source)),"Refusing to migrate to an older app.")
        if action=="--retire" {
            try moveAtomically(target,migrated,false)
            print("Saved the previous user installation as .Boreal.before-control.")
        }
        return
    }
    if action=="--remove" {
        // A recoverable move, never recursive removal of an installed bundle.
        try manager.trashItem(at:target,resultingItemURL:nil)
        print("Boreal moved to Trash. Preferences and any rollback copy are preserved.")
        return
    }
    if action=="--rollback" {
        _=try verify(backup)
        try moveAtomically(backup,target,true)
        print("Rolled back. The replaced version is now the rollback copy.")
        return
    }
    try require(version>=old,"Refusing a downgrade. Use --rollback to restore a saved copy.")
    if existing {try require(try entry(backup)==nil,"Rollback copy exists. Move .Boreal.previous to a safe location first.")}
    let stage=folder.appendingPathComponent(".Boreal-\(UUID().uuidString)",isDirectory:true)
    try manager.createDirectory(at:stage,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
    let candidate=stage.appendingPathComponent(appName,isDirectory:true)
    var keep=false
    defer { if !keep {try? manager.removeItem(at:stage)} }
    try manager.copyItem(at:source,to:candidate)
    try require(try verify(candidate)==version,"Build changed while copying.")
    guard let staged = try entry(candidate) else {throw Failure.problem("Staged copy missing.")}
    // Preserve any previous bundle until post-copy checks pass.
    try moveAtomically(candidate,target,existing)
    do {
        try require(try verify(target)==version,"Installed copy failed validation.")
        if existing {try moveAtomically(candidate,backup,false)}
    } catch {
        do {
            guard let placed = try entry(target), placed.st_dev == staged.st_dev,
                  placed.st_ino == staged.st_ino else {throw Failure.problem("Destination changed.")}
            // For a new installation the stage is empty. For an update it
            // contains the previous bundle, so swap the two back in place.
            try moveAtomically(target,candidate,existing)
        }
        catch {
            keep=true
            throw Failure.problem("Could not restore automatically. Inspect \(stage.path) before retrying.")
        }
        throw error
    }
    print("Installed \(target.path) (build \(version)). Login settings were left unchanged.")
}

do {try run()} catch {
    let message:String
    if case Failure.problem(let detail)=error {message=detail} else {message=error.localizedDescription}
    FileHandle.standardError.write(Data(("Boreal: "+message+"\n").utf8))
    exit(1)
}
