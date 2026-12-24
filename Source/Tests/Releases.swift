// SPDX-License-Identifier: GPL-3.0-only
import Foundation

@main enum ReleaseTests {
    static func main() throws {
        precondition(BorealVersion("2.30")!>BorealVersion("2.9")!)
        precondition(BorealVersion("2.30")==BorealVersion("2.30.0"))
        precondition(BorealVersion("2.30.1")!>BorealVersion("2.30")!)
        for bad in ["","2","2.030","2.0b1","2.30-rc1","2..30","2.30.","2.30.0.0","2.+30","2.30/","2.３"] {
            precondition(BorealVersion(bad)==nil)
        }
        print("PASS: numeric releases, patch versions and invalid version syntax")
        let hash="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        let url="https://github.com/NeverStock/Boreal/releases/download/v2.30/Boreal-2.30.dmg"
        let asset:[String:Any]=["name":"Boreal-2.30.dmg","size":3,"state":"uploaded","digest":"sha256:"+hash,"browser_download_url":url]
        let entry:[String:Any]=["tag_name":"v2.30","draft":false,"prerelease":false,"assets":[asset],
            "body":"## New in 2.30\n- **Daily checks**\n[Skip](https://example.org)\n## Install\nSkip this"]
        func decode(_ changes:[String:Any]=[:],_ version:String="2.29")throws->BorealRelease? {
            let data=try JSONSerialization.data(withJSONObject:entry.merging(changes){_,b in b})
            return try BorealRelease.newer(data,than:version)
        }
        let release=try decode()!
        precondition(release.notes=="- Daily checks" && release.image.absoluteString==url)
        for version in ["2.30","2.30.0","2.31","3.0"] {let r=try decode([:],version);precondition(r==nil)}
        for key in ["draft","prerelease"] {let r=try decode([key:true]);precondition(r==nil)}
        for tag in ["v2.30.1-beta","v2.30.1/../","2.30","v2.30\n"] {
            precondition((try? decode(["tag_name":tag]))==nil)
        }
        print("PASS: release notes, draft, prerelease, malformed tag, equal and older versions")
        for (key,bad) in [("name","Different.dmg" as Any),("size",0),("size",BorealRelease.imageLimit+1),
                          ("state","new"),("digest","sha256:xyz"),("digest","md5:"+hash),("browser_download_url",url+"?other")] {
            var changed=asset;changed[key]=bad
            precondition((try? decode(["assets":[changed]]))==nil)
        }
        precondition((try? decode(["assets":[asset,asset]]))==nil)
        precondition((try? decode(["assets":[]]))==nil)
        let path="/github-production-release-asset/1505671826/fixture"
        let host="release-assets.githubusercontent.com"
        precondition(ReleaseNetwork.assetRedirect(URL(string:"https://"+host+path)!))
        for invalid in ["https://github.com"+path,"http://"+host+path,"https://"+host+".example.org"+path,
                        "https://"+host+":88"+path,"https://user@"+host+path,"https://"+host+"/other"] {
            precondition(!ReleaseNetwork.assetRedirect(URL(string:invalid)!))
        }
        print("PASS: single matching upload, byte limits, repo-specific HTTPS asset redirects")
        let original=Data("abc".utf8)
        precondition(UpdateImage.matches(original,release))
        precondition(!UpdateImage.matches(Data("def".utf8),release))
        precondition(!UpdateImage.matches(Data("ab".utf8),release))
        let temp=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:temp,withIntermediateDirectories:false)
        defer {try? FileManager.default.removeItem(at:temp)}
        let file=try UpdateImage.store(original,release:release,in:temp)
        try UpdateImage.validate(file,release:release)
        precondition((try? UpdateImage.store(original,release:release,in:temp))==nil)
        try Data("xyz".utf8).write(to:file)
        do {try UpdateImage.validate(file,release:release);preconditionFailure()} catch {}
        print("PASS: verify size and digest, retain quarantine, refuse overwrite and detect a changed image")
    }
}
