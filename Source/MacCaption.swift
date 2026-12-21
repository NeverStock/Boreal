// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import IOKit

/// Presentation only. The hardware compatibility guard stays in Board.c.
struct MacCaption {
    let title:String
    let detail:String

    // Load the three local identifiers once, on first display of the panel.
    static let current:MacCaption = {
        let node=IORegistryEntryFromPath(kIOMainPortDefault,"IODeviceTree:/product")
        defer { if node != 0 { IOObjectRelease(node) } }
        func field(_ key:String) -> String? {
            guard node != 0, let raw=IORegistryEntryCreateCFProperty(node,key as CFString,kCFAllocatorDefault,0)?.takeRetainedValue() else {return nil}
            if let bytes=raw as? Data {return String(bytes:bytes.prefix(while:{$0 != 0}),encoding:.utf8)}
            return raw as? String
        }
        func sys(_ key:String)->String? {
            var size=0
            guard sysctlbyname(key,nil,&size,nil,0)==0, (1...1024).contains(size) else {return nil}
            var bytes=[UInt8](repeating:0,count:size)
            guard sysctlbyname(key,&bytes,&size,nil,0)==0 else {return nil}
            return String(bytes:bytes.prefix(while:{$0 != 0}),encoding:.utf8)
        }
        return MacCaption(product:field("product-name") ?? field("product-description"),
                          chip:field("product-soc-name") ?? sys("machdep.cpu.brand_string"),
                          model:sys("hw.model"))
    }()

    init(product:String?,chip:String?,model:String?) {
        func clean(_ s:String?)->String {
            (s ?? "").split(whereSeparator:{$0.isWhitespace}).joined(separator:" ")
        }
        let name=clean(product)
        let id=clean(model)
        let cpu=clean(chip)
        let shortChip=cpu.hasPrefix("Apple ") ? String(cpu.dropFirst(6)) : cpu
        var family=clean(name.components(separatedBy:"(").first)
        if family.isEmpty || family==id {
            for (prefix,label) in [("MacBookPro","MacBook Pro"),("MacBookAir","MacBook Air"),("MacBook","MacBook"),
                                   ("Macmini","Mac mini"),("iMacPro","iMac Pro"),("iMac","iMac"),("MacPro","Mac Pro")] {
                if id.hasPrefix(prefix) {family=label;break}
            }
        }
        let base=family.isEmpty ? (id.isEmpty ? "Mac" : id) : family
        let chipTitle=cpu.contains("Intel") ? "Intel" : shortChip
        title=chipTitle.isEmpty || base.hasSuffix(chipTitle) ? base : "\(base) \(chipTitle)"
        var lines=[name.isEmpty ? title : name]
        if !cpu.isEmpty && !lines[0].contains(shortChip) {lines.append(cpu)}
        if !id.isEmpty && !lines[0].contains(id) {lines.append(id)}
        detail=lines.joined(separator:"\n")
    }
}
