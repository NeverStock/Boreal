// SPDX-License-Identifier: GPL-3.0-only
import Foundation

// Shared by the installer and the main app. UserDefaults is scoped to each bundle.
enum LanguageChoice: String, CaseIterable, Codable {
    case system, de, en, es, fr, it, pl, pt, tr, ru, uk, hy, hi
    case zhHans = "zh-Hans", zhHant = "zh-Hant", ja, ko

    static let key = "interfaceLanguage"
    static var saved: Self {
        Self(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .system
    }

    // Preserve the order chosen in macOS. An explicit script overrides the region.
    func resolve(_ preferred: [String] = Locale.preferredLanguages) -> Strings {
        if let explicit = Strings(rawValue: rawValue) { return explicit }
        for tag in preferred {
            let parts = tag.lowercased().split { $0 == "-" || $0 == "_" }
            guard let code = parts.first else { continue }
            if code == "zh" {
                let subtags = parts.dropFirst().prefix { $0.count > 1 }
                if subtags.contains("hant") { return .zhHant }
                if subtags.contains("hans") { return .zhHans }
                return subtags.contains { ["tw", "hk", "mo"].contains($0) } ? .zhHant : .zhHans
            }
            if let language = Strings(rawValue: String(code)) { return language }
        }
        return .en
    }

    func title(_ tr: Strings) -> String {
        switch self {
        case .system: return tr.system
        case .de: return "Deutsch"
        case .en: return "English"
        case .es: return "Español"
        case .fr: return "Français"
        case .it: return "Italiano"
        case .pl: return "Polski"
        case .pt: return "Português"
        case .tr: return "Türkçe"
        case .ru: return "Русский"
        case .uk: return "Українська"
        case .hy: return "Հայերեն"
        case .hi: return "हिन्दी"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .ja: return "日本語"
        case .ko: return "한국어"
        }
    }
}

enum Strings: String, CaseIterable, Codable {
    case de, en, es, fr, it, pl, pt, tr, ru, uk, hy, hi
    case zhHans = "zh-Hans", zhHant = "zh-Hant", ja, ko

    var system: String {
        switch self {
        case .en: return "System"
        case .ru: return "Как в macOS"
        case .de: return "System"
        case .es: return "Sistema"
        case .fr: return "Système"
        case .it: return "Sistema"
        case .pl: return "Systemowy"
        case .pt: return "Sistema"
        case .tr: return "Sistem"
        case .uk: return "Як у macOS"
        case .hy: return "Համակարգի"
        case .hi: return "सिस्टम के अनुसार"
        case .zhHans: return "跟随系统"
        case .zhHant: return "跟隨系統"
        case .ja: return "システムに従う"
        case .ko: return "시스템 설정"
        }
    }
    var language: String {
        switch self {
        case .en: return "Language"
        case .ru: return "Язык"
        case .de: return "Sprache"
        case .es: return "Idioma"
        case .fr: return "Langue"
        case .it: return "Lingua"
        case .pl: return "Język"
        case .pt: return "Idioma"
        case .tr: return "Dil"
        case .uk: return "Мова"
        case .hy: return "Լեզու"
        case .hi: return "भाषा"
        case .zhHans: return "语言"
        case .zhHant: return "語言"
        case .ja: return "言語"
        case .ko: return "언어"
        }
    }
}
