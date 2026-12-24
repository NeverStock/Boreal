// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import SwiftUI

@MainActor final class Wizard:ObservableObject {
    @Published var inventory:Inventory
    @Published var selection:Operation
    @Published private(set) var language:LanguageChoice
    private(set) var catalog:SetupCatalog
    var languageChanged:(()->Void)?
    private let defaults:UserDefaults
    private let root:URL
    static let version=Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "2.30"
    @Published var progress:Stage?
    @Published var outcome:Outcome?
    @Published var problem:SetupIssue?
    var busy:Bool {progress != nil}
    init(_ state:Inventory, defaults:UserDefaults = .standard,
         root:URL=Bundle.main.resourceURL!, preferred:[String]=Locale.preferredLanguages) {
        self.defaults=defaults
        self.root=root
        let choice=LanguageChoice(rawValue:defaults.string(forKey:LanguageChoice.key) ?? "") ?? .system
        language=choice
        catalog=SetupCatalog(choice.resolve(preferred),from:root)
        inventory=state
        selection=state.initial
    }
    var endonym:String { LanguageChoice(rawValue:catalog.language.rawValue)?.title(catalog.language) ?? "English" }
    func selectLanguage(_ choice:LanguageChoice, preferred:[String]=Locale.preferredLanguages) {
        let resolved=choice.resolve(preferred)
        guard choice != language || catalog.language != resolved else {return}
        if language != choice {
            if choice == .system {defaults.removeObject(forKey:LanguageChoice.key)}
            else {defaults.set(choice.rawValue,forKey:LanguageChoice.key)}
        }
        catalog=SetupCatalog(resolved,from:root)
        language=choice
        languageChanged?()
    }
    func refreshLanguage(_ preferred:[String]=Locale.preferredLanguages) {
        if language == .system {selectLanguage(.system,preferred:preferred)}
    }
    func t(_ key:SetupText)->String {catalog[key]}
    var primary:String {
        if let result=outcome {
            switch result {
            case .approvedLater:return t(.checkAgain)
            case .removed:return t(.done)
            case .trashApp:return t(.finder)
            default:return t(.open)
            }
        }
        if problem != nil {return t(.back)}
        if inventory.systemApp && inventory.version==Self.version {return t(.checkService)}
        if selection == .control && !inventory.systemApp {return t(.proceed)}
        return inventory.installed ? t(.update):t(.install)
    }
    func choose(_ action:Operation) {
        guard !busy else {return}
        if action == .control || action == .remove || action == .rollback {
            let alert=NSAlert()
            switch action {
            case .control:
                alert.messageText=t(.controlTitle)
                alert.informativeText=t(.controlConfirm)
            case .remove:
                alert.messageText=t(.removeTitle)
                alert.informativeText=t(.removeConfirm)
            default:
                alert.messageText=t(.restoreTitle)
                alert.informativeText=t(.restoreConfirm)
            }
            alert.addButton(withTitle:t(.proceed))
            alert.addButton(withTitle:t(.cancel))
            guard alert.runModal() == .alertFirstButtonReturn else {return}
        }
        start(action)
    }
    func start(_ action:Operation) {
        let state=inventory
        progress = .verifying
        outcome=nil
        problem=nil
        DispatchQueue.global(qos:.userInitiated).async {
            do {
                let runner=try Setup { status in
                    DispatchQueue.main.async {self.progress=status}
                }
                let result=try runner.perform(action,inventory:state)
                DispatchQueue.main.async {self.finish(result,nil)}
            } catch {
                let issue=error as? SetupIssue ?? .failed
                DispatchQueue.main.async {self.finish(nil,issue)}
            }
        }
    }
    func finish(_ result:Outcome?,_ error:SetupIssue?) {
        progress=nil
        outcome=result
        problem=error
        inventory=Inventory.detect()
        if !inventory.allows(selection) {selection=inventory.initial}
        NSApp.activate(ignoringOtherApps:true)
    }
    func next() {
        if busy {return}
        switch outcome {
        case .approvedLater:start(.control)
        case .removed:NSApp.terminate(nil)
        case .trashApp:NSWorkspace.shared.activateFileViewerSelecting([Setup.system])
        case .installed,.rolledBack:
            let url=inventory.systemApp ? Setup.system:Setup.user
            NSWorkspace.shared.openApplication(at:url,configuration:NSWorkspace.OpenConfiguration()) {app,_ in
                DispatchQueue.main.async {
                    if app != nil {NSApp.terminate(nil)} else {self.finish(nil,.failed)}
                }
            }
        case nil:
            if problem != nil {
                problem=nil
                inventory=Inventory.detect()
                selection=inventory.initial
            } else { choose(selection) }
        }
    }
    var description:String {
        switch problem {
        case .running:return t(.running)
        case .incompatible:return t(.incompatible)
        case .damaged:return t(.damaged)
        case .changed:return t(.changed)
        case .backup:return t(.backup)
        case .mismatch:return t(.mismatch)
        case .canceled:return t(.canceled)
        case .registration:return t(.registration)
        case .session:return t(.session)
        case .failed:return t(.failed)
        case nil:break
        }
        switch outcome {
        case .approvedLater:return t(.approval)
        case .removed:return t(.removed)
        case .trashApp:return t(.trashApp)
        case .rolledBack:return t(.rolledBack)
        case .installed:
            return inventory.systemApp ? t(.connected):
            t(.installed)
        case nil:break
        }
        switch progress {
        case .authorizing:return t(.authorizing)
        case .probe:return t(.probe)
        case .installing:return t(.installing)
        case .activating:return t(.activating)
        case .removing:return t(.removing)
        default:return t(.verifying)
        }
    }
}

struct WizardView:View {
    @ObservedObject var model:Wizard
    private var i:Inventory {model.inventory}
    private var choosing:Bool {!model.busy && model.problem==nil && model.outcome==nil}
    private func t(_ key:SetupText)->String {model.t(key)}
    private var languages:some View {
        let tr=model.catalog.language
        return Menu {
            Picker(tr.language,selection:Binding(get:{model.language},set:{model.selectLanguage($0)})) {
                Text(tr.system).tag(LanguageChoice.system)
                Divider()
                ForEach(LanguageChoice.allCases.filter{$0 != .system},id:\.self) { choice in
                    Text(verbatim:choice.title(tr)).tag(choice)
                }
            }.pickerStyle(.inline).labelsHidden()
        } label: {
            HStack(spacing:6) {
                Image(systemName:"globe")
                Text(verbatim:model.endonym).lineLimit(1)
            }
        }.menuStyle(.borderlessButton).fixedSize()
         .accessibilityLabel(tr.language)
         .accessibilityValue(model.language == .system ? tr.system+", "+model.endonym : model.endonym)
         .help(model.language == .system ? tr.system+" ("+model.endonym+")":tr.language)
    }
    private func option(_ title:SetupText,_ detail:SetupText)->some View {
        VStack(alignment:.leading,spacing:4) {
            Text(t(title)).font(.headline)
            Text(t(detail)).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
        }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,5)
    }

    var body:some View {
        VStack(spacing:0) {
            HStack(spacing:14) {
                Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:58,height:58)
                VStack(alignment:.leading,spacing:4) {
                    Text("Boreal").font(.title.weight(.semibold))
                    Text(i.version.map{$0==Wizard.version ? Wizard.version:"\($0) → \(Wizard.version)"} ?? Wizard.version)
                        .font(.body).foregroundStyle(.secondary)
                }
                Spacer()
                languages
            }.padding(.bottom,18)
            if choosing {
                VStack(alignment:.leading,spacing:10) {
                    let heading=i.systemApp ? t(.serviceHeading) : i.installed ? t(.options):t(.installHeading)
                    Text(heading).font(.title3.weight(.semibold))
                    GroupBox {
                        if i.eligible && !i.systemApp {
                            Picker(heading,selection:$model.selection) {
                                option(.monitor,.monitorDetail).tag(Operation.monitor)
                                option(.control,.controlDetail).tag(Operation.control)
                            }.pickerStyle(.radioGroup).labelsHidden().padding(8)
                        } else if !i.systemApp {
                            option(.monitor,.monitorDetail).padding(8)
                        } else if i.eligible {
                            option(.control,.controlDetail).padding(8)
                        }
                    }
                    if !i.eligible {
                        Label(t(.unsupported),systemImage:"info.circle")
                            .fixedSize(horizontal:false,vertical:true).font(.system(size:13)).foregroundStyle(.secondary)
                    } else if i.systemApp {
                        Label(t(.quitFirst),systemImage:"info.circle")
                            .font(.system(size:13)).foregroundStyle(.secondary).padding(.top,6)
                    }
                }.frame(maxWidth:.infinity,alignment:.leading)
                Spacer(minLength:8)
                Label(model.selection == .control ? "/Applications/Boreal.app":"~/Applications/Boreal.app",systemImage:"folder")
                   .font(.system(size:12)).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.leading)
            } else {
                Spacer()
                VStack(spacing:14) {
                    if model.busy {ProgressView().controlSize(.large)}
                    else {
                        Image(systemName:model.problem != nil ? "exclamationmark.triangle.fill" :
                            model.outcome == .approvedLater ? "lock.shield":"checkmark.circle.fill")
                            .font(.system(size:42)).foregroundStyle(model.problem==nil ? Color.accentColor:Color.orange)
                    }
                    Text(model.problem != nil ? t(.incomplete) :
                         model.busy ? t(.working) :
                         model.outcome == .approvedLater ? t(.approvalTitle):t(.done))
                         .font(.system(size:21,weight:.semibold))
                    Text(model.description).multilineTextAlignment(.center).font(.system(size:14)).foregroundStyle(.secondary)
                        .frame(maxWidth:390).fixedSize(horizontal:false,vertical:true)
                    if model.outcome == .approvedLater || model.problem == .registration {
                        Button(t(.loginItems)) {
                            if let url=URL(string:"x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {NSWorkspace.shared.open(url)}
                        }
                    }
                }
                Spacer()
            }
            Divider().padding(.top,21).padding(.bottom,15)
            HStack(spacing:12) {
                if i.installed && choosing {
                    Menu(t(.actions)) {
                        if i.canRollback {Button(t(.rollback)) {model.choose(.rollback)}}
                        Button(t(.remove)) {model.choose(.remove)}.disabled(!i.allows(.remove))
                    }.fixedSize()
                }
                Spacer()
                if !model.busy {
                    Button(model.outcome==nil ? t(.cancel):t(.close)) {NSApp.terminate(nil)}
                         .keyboardShortcut(.cancelAction).controlSize(.large)
                    if model.outcome != .removed {
                        Button(model.primary) {model.next()}.keyboardShortcut(.defaultAction)
                            .controlSize(.large)
                            .disabled(choosing && !i.allows(model.selection))
                    }
                }
            }.frame(height:34)
        }.environment(\.locale,Locale(identifier:model.catalog.language.rawValue)).padding(.horizontal,24).padding(.vertical,20)
        .frame(width:540,height:i.systemApp || !i.eligible ? 394:420)
    }
}
