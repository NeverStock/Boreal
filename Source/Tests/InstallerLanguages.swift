// SPDX-License-Identifier: GPL-3.0-only
import Foundation

@main @MainActor enum InstallerLanguages {
    static func main() throws {
        precondition(CommandLine.arguments.count==3)
        let resources=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
        let codes=Set(Strings.allCases.map(\.rawValue))
        precondition(codes.count==16 && Set(LanguageChoice.allCases.filter{$0 != .system}.map(\.rawValue))==codes)
        let fm=FileManager.default
        let dirs=try fm.contentsOfDirectory(atPath:resources.path).filter{$0.hasSuffix(".lproj")}
        precondition(Set(dirs)==Set(codes.map{$0+".lproj"}))
        for path in [resources.deletingLastPathComponent().appendingPathComponent("Info.plist"),
                     URL(fileURLWithPath:CommandLine.arguments[2])] {
            let info=try PropertyListSerialization.propertyList(from:Data(contentsOf:path),format:nil) as! [String:Any]
            precondition(Set(info["CFBundleLocalizations"] as! [String])==codes)
        }
        print("PASS: app, installer metadata and bundled catalogs agree on 16 locales")
        let uid="local.boreal.localization-test."+UUID().uuidString
        let defaults=UserDefaults(suiteName:uid)!
        defer {defaults.removePersistentDomain(forName:uid)}
        let fresh=Inventory(eligible:true,userApp:false,systemApp:false,previous:false,version:nil)
        let wizard=Wizard(fresh,defaults:defaults,root:resources,preferred:["zz-ZZ","ru-RU","en"])
        precondition(wizard.language == .system && wizard.catalog.language == .ru)
        let checks:[([String],Strings)]=[
            ([],.en),(["vi-VN","sv-SE"],.en),(["ar","de-LU","uk"],.de),
            (["pt_BR"],.pt),(["hy-AM"],.hy),(["hi-IN"],.hi),(["en-US","ru"],.en),
            (["zh-TW"],.zhHant),(["zh-HK"],.zhHant),(["zh_MO"],.zhHant),
            (["zh-Hant-CN"],.zhHant),(["zh-Hans-HK"],.zhHans),(["zh-SG"],.zhHans),
            (["zh"],.zhHans),(["zh-CN-u-rg-twzzzz"],.zhHans)
        ]
        for (list,expected) in checks {
            wizard.refreshLanguage(list)
            precondition(wizard.catalog.language==expected)
        }
        print("PASS: preferred order, region, script, automatic refresh and English fallback")
        let reference=SetupCatalog.read(.en,from:resources)!
        var titles=Set<String>()
        var updates=0
        wizard.languageChanged={updates+=1}
        wizard.selection = .control
        wizard.progress = .probe
        for lang in Strings.allCases {
            let choice=LanguageChoice(rawValue:lang.rawValue)!
            precondition(LanguageChoice.system.resolve([lang.rawValue])==lang)
            guard let table=SetupCatalog.read(lang,from:resources) else {fatalError("Missing or invalid table \(lang)")}
            precondition(table.count==SetupText.allCases.count && table.count==56)
            if lang != .en {precondition(table != reference)}
            wizard.selectLanguage(choice,preferred:["vi"])
            titles.insert(wizard.endonym)
            precondition(wizard.language==choice && wizard.catalog.language==lang)
            precondition(wizard.selection == .control && wizard.progress == .probe)
            precondition(wizard.description==table["probe"])
            for key in SetupText.allCases {precondition(wizard.t(key)==table[key.rawValue])}
            wizard.refreshLanguage(["zh-Hant","en-US"])
            precondition(wizard.catalog.language==lang)
            let reopened=Wizard(fresh,defaults:defaults,root:resources,preferred:["vi"])
            precondition(reopened.language==choice && reopened.catalog.language==lang)
            precondition(reopened.primary==table["install"])
            for issue in [SetupIssue.failed,.running,.incompatible,.damaged,.changed,.backup,.mismatch,.canceled,.registration,.session] {
                reopened.problem=issue
                precondition(!reopened.description.isEmpty && reopened.primary==table["back"])
            }
            reopened.problem=nil
            for result in [Outcome.approvedLater,.installed,.removed,.trashApp,.rolledBack] {
                reopened.outcome=result
                precondition(!reopened.description.isEmpty && !reopened.primary.isEmpty)
            }
        }
        precondition(titles.count==16 && updates==16)
        print("PASS: 896 installer entries, 16 language names, progress, success and error screens")
        wizard.selectLanguage(.system,preferred:["es-MX"])
        precondition(defaults.string(forKey:LanguageChoice.key)==nil && wizard.catalog.language == .es)
        let next=Wizard(fresh,defaults:defaults,root:resources,preferred:["ja-JP"])
        precondition(next.language == .system && next.catalog.language == .ja)
        defaults.set("invalid",forKey:LanguageChoice.key)
        let reset=Wizard(fresh,defaults:defaults,root:resources,preferred:["uk-UA"])
        precondition(reset.language == .system && reset.catalog.language == .uk)
        print("PASS: manual selection persists across launches, survives locale changes and resets to macOS")
    }
}
