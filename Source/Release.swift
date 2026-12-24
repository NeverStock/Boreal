// SPDX-License-Identifier: GPL-3.0-only
import Foundation

struct BorealVersion:Comparable {
    private let parts:[UInt32]

    init?(_ text:String) {
        guard text.utf8.count<=32 else {return nil}
        let numbers=text.split(separator:".",omittingEmptySubsequences:false).compactMap{UInt32($0)}
        guard (2...3).contains(numbers.count),numbers.map(String.init).joined(separator:".")==text else {return nil}
        parts=numbers.count==2 ? numbers+[0]:numbers
    }
    static func < (lhs:Self,rhs:Self)->Bool {lhs.parts.lexicographicallyPrecedes(rhs.parts)}
}

struct BorealRelease:Equatable {
    static let feed=URL(string:"https://api.github.com/repos/NeverStock/Boreal/releases/latest")!
    static let root="https://github.com/NeverStock/Boreal/releases"
    static let feedLimit=512*1024
    static let imageLimit=64*1024*1024
    let version:String
    let size:Int
    let sha256:String
    let notes:String
    var page:URL {URL(string:Self.root+"/tag/v"+version)!}
    var image:URL {Self.imageURL(version)}
    private static func imageURL(_ version:String)->URL {
        URL(string:root+"/download/v"+version+"/Boreal-"+version+".dmg")!
    }

    private struct Entry:Decodable {
        let tag_name:String
        let draft,prerelease:Bool
        let assets:[Asset]
        let body:String?
        struct Asset:Decodable {
            let name,state,browser_download_url:String
            let size:Int
            let digest:String?
        }
    }
    static func newer(_ data:Data,than current:String)throws->Self? {
        guard data.count<=feedLimit else {throw URLError(.dataLengthExceedsMaximum)}
        let entry=try JSONDecoder().decode(Entry.self,from:data)
        guard !entry.draft,!entry.prerelease else {return nil}
        let version=String(entry.tag_name.dropFirst())
        guard entry.tag_name.first=="v",let remote=BorealVersion(version),let local=BorealVersion(current) else {
            throw URLError(.cannotParseResponse)
        }
        guard remote>local else {return nil}
        let wanted=imageURL(version)
        let candidates=entry.assets.filter{$0.name==wanted.lastPathComponent}
        guard candidates.count==1,let asset=candidates.first,asset.state=="uploaded",
              asset.browser_download_url==wanted.absoluteString,(1...imageLimit).contains(asset.size),
              let hash=asset.digest,hash.hasPrefix("sha256:"),hash.utf8.count==71,
              hash.dropFirst(7).allSatisfy({$0.isASCII && $0.isHexDigit}) else {throw URLError(.badServerResponse)}
        return Self(version:version,size:asset.size,sha256:String(hash.dropFirst(7)).lowercased(),notes:summary(entry.body))
    }

    // Render only the changelog as plain text. No HTML, clickable links or remote images.
    static func summary(_ body:String?)->String {
        var result=[String](),inside=false
        for line in (body ?? "").prefix(16000).split(whereSeparator:\.isNewline) {
            let text=line.trimmingCharacters(in:.whitespaces)
            if text.hasPrefix("#") {
                if inside {break}
                let title=text.drop(while:{$0=="#" || $0==" "}).lowercased()
                inside=["what changed","new in ","what’s new","what's new","highlights","changes","changelog","что нового"].contains(where:title.hasPrefix)
            } else if inside && !text.contains("<") && !text.contains("](") {
                let clean=text.replacingOccurrences(of:"**",with:"").replacingOccurrences(of:"\u{60}",with:"")
                let safe=clean.unicodeScalars.filter{!CharacterSet.controlCharacters.contains($0)}
                if !safe.isEmpty {result.append(String(safe.prefix(500)))}
                if result.count>=8 {break}
            }
        }
        return result.joined(separator:"\n\n")
    }
}
