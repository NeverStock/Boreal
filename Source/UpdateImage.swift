// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import CoreServices
import CryptoKit
import Security

// A matching GitHub digest detects an inconsistent transfer. It cannot
// authenticate the publisher. Never execute the package or bypass Gatekeeper.
struct UpdateImage {
    enum Failure:Error {case invalid}
    static func matches(_ bytes:Data,_ release:BorealRelease)->Bool {
        guard bytes.count==release.size else {return false}
        return SHA256.hash(data:bytes).map{String(format:"%02x",$0)}.joined()==release.sha256
    }
    static func store(_ bytes:Data,release:BorealRelease,in folder:URL)throws->URL {
        guard matches(bytes,release) else {throw Failure.invalid}
        var file=folder.appendingPathComponent(release.image.lastPathComponent)
        try bytes.write(to:file,options:.withoutOverwriting)
        do {
            var attributes=URLResourceValues()
            attributes.quarantineProperties=[
                kLSQuarantineTypeKey as String:kLSQuarantineTypeWebDownload as String,
                kLSQuarantineAgentNameKey as String:"Boreal",
                kLSQuarantineOriginURLKey as String:release.page,
                kLSQuarantineDataURLKey as String:release.image
            ]
            try file.setResourceValues(attributes)
            guard quarantined(file) else {throw Failure.invalid}
            return file
        } catch {try? FileManager.default.removeItem(at:file);throw error}
    }
    static func quarantined(_ url:URL)->Bool {
        url.path.withCString {getxattr($0,"com.apple.quarantine",nil,0,0,XATTR_NOFOLLOW)>0}
    }
    static func validate(_ file:URL,release:BorealRelease)throws {
        let values=try file.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey])
        guard values.isRegularFile==true,values.isSymbolicLink==false,values.fileSize==release.size,
              quarantined(file),try matches(Data(contentsOf:file,options:.mappedIfSafe),release) else {throw Failure.invalid}
    }
    private static func disk(_ args:[String])throws->Data {
        let command=Process(),pipe=Pipe()
        command.executableURL=URL(fileURLWithPath:"/usr/bin/hdiutil")
        command.arguments=args
        command.standardInput=FileHandle.nullDevice
        command.standardError=FileHandle.nullDevice
        command.standardOutput=pipe
        try command.run()
        let data=pipe.fileHandleForReading.readDataToEndOfFile()
        command.waitUntilExit()
        guard command.terminationStatus==0 else {throw Failure.invalid}
        return data
    }
    static func eject(_ mount:URL) { _=try? disk(["detach",mount.path]) }
    static func installer(_ file:URL,release:BorealRelease)throws->URL {
        try validate(file,release:release)
        let output=try disk(["attach","-readonly","-noautoopen","-plist",file.path])
        let info=try PropertyListSerialization.propertyList(from:output,format:nil) as? [String:Any]
        let entities=info?["system-entities"] as? [[String:Any]]
        let paths=entities?.compactMap{$0["mount-point"] as? String} ?? []
        guard paths.count==1,let path=paths.first,path.hasPrefix("/Volumes/") else {throw Failure.invalid}
        let mount=URL(fileURLWithPath:path,isDirectory:true)
        let app=mount.appendingPathComponent("Boreal Installer.app",isDirectory:true)
        var code:SecStaticCode?
        guard app.resolvingSymlinksInPath().path==app.path,
              (try? mount.resourceValues(forKeys:[.volumeIsReadOnlyKey]).volumeIsReadOnly)==true,
              let bundle=Bundle(url:app),bundle.bundleIdentifier=="local.boreal.installer",
              bundle.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String==release.version,
              SecStaticCodeCreateWithPath(app as CFURL,[],&code)==errSecSuccess,let code,
              SecStaticCodeCheckValidity(code,SecCSFlags(rawValue:kSecCSCheckAllArchitectures|kSecCSStrictValidate),nil)==errSecSuccess
        else {eject(mount);throw Failure.invalid}
        return app
    }
}
