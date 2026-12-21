// SPDX-License-Identifier: GPL-3.0-only
import AppKit

// No persistent process. Launch Services starts the UI in this user's session.
let app = URL(fileURLWithPath: "/Applications/Boreal.app", isDirectory: true)
guard getuid() != 0, Bundle(url: app)?.bundleIdentifier == "local.boreal.cooling" else { exit(1) }
if NSRunningApplication.runningApplications(withBundleIdentifier:"local.boreal.cooling")
    .contains(where: { $0.bundleURL?.standardizedFileURL == app }) { exit(0) }
let config = NSWorkspace.OpenConfiguration()
config.activates = false
config.addsToRecentItems = false
config.arguments = ["--login"]
NSWorkspace.shared.openApplication(at:app,configuration:config) { running,error in
    exit(running != nil && error == nil ? 0 : 1)
}
DispatchQueue.main.asyncAfter(deadline:.now()+30) { exit(1) }
RunLoop.main.run()
