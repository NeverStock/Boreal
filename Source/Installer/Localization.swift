// SPDX-License-Identifier: GPL-3.0-only
import Foundation

enum SetupText:String, CaseIterable {
    case checkAgain, done, finder, open, back, checkService, proceed, update, install
    case controlTitle, controlConfirm, removeTitle, removeConfirm, restoreTitle, restoreConfirm, cancel
    case running, incompatible, damaged, changed, backup, mismatch, canceled, registration, session, failed
    case approval, removed, trashApp, rolledBack, connected, installed
    case authorizing, probe, installing, activating, removing, verifying
    case serviceHeading, options, installHeading, monitor, monitorDetail, control, controlDetail
    case unsupported, quitFirst, incomplete, working, approvalTitle, loginItems, actions, rollback, remove, close, quitInstaller
}

// Resolve a table explicitly so a manual choice takes effect immediately,
// without modifying AppleLanguages or overriding another app's preferences.
struct SetupCatalog {
    let language:Strings
    let messages:[String:String]
    static func read(_ lang:Strings,from root:URL) -> [String:String]? {
        let file=root.appendingPathComponent("\(lang.rawValue).lproj/Installer.strings")
        guard let data=try? Data(contentsOf:file),
              let table=try? PropertyListSerialization.propertyList(from:data,format:nil) as? [String:String],
              Set(table.keys)==Set(SetupText.allCases.map(\.rawValue)),
              table.values.allSatisfy({!$0.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty}) else {return nil}
        return table
    }
    init(_ lang:Strings,from root:URL) {
        if let table=Self.read(lang,from:root) {
            language=lang
            messages=table
        } else {
            language = .en
            messages=Self.read(.en,from:root) ?? [:]
        }
    }
    subscript(_ key:SetupText) -> String {messages[key.rawValue] ?? key.rawValue}
}
