// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import Darwin

// The parent creates a private socket pair. Only the panel's end is inherited
// by the child, as fd 0. No listening socket, filesystem name or discovery.
// Run exclusively on the main queue. A stuck peer must never stall a fan poll.
final class WindowLink {
    static let version=3
    static let limit=24*1024
    private let source:DispatchSourceRead
    private let fd:Int32
    private var pending=Data()
    private(set) var closed=false
    var receive:((Data)->Bool)?
    var disconnected:(()->Void)?
    // Coalesce rendering, never command processing or history application.
    var receivedBatch:(()->Void)?
    private lazy var encoder:JSONEncoder = {
        let e=JSONEncoder()
        e.nonConformingFloatEncodingStrategy = .convertToString(positiveInfinity:"+inf",negativeInfinity:"-inf",nan:"nan")
        return e
    }()

    static func pair()->(WindowLink,FileHandle)? {
        var ends=[Int32](repeating:-1,count:2)
        guard socketpair(AF_UNIX,SOCK_STREAM,0,&ends)==0 else {return nil}
        guard fcntl(ends[1],F_SETFD,FD_CLOEXEC)==0,let link=WindowLink(ends[0]) else {
            Darwin.close(ends[0]); Darwin.close(ends[1]); return nil
        }
        return (link,FileHandle(fileDescriptor:ends[1],closeOnDealloc:true))
    }
    init?(_ socket:Int32) {
        var addr=sockaddr_un()
        var len=socklen_t(MemoryLayout.size(ofValue:addr))
        let local=withUnsafeMutablePointer(to:&addr) { p in
            p.withMemoryRebound(to:sockaddr.self,capacity:1) {getpeername(socket,$0,&len)}
        }
        var yes:Int32=1,buffer:Int32=65536
        let bytes=socklen_t(MemoryLayout<Int32>.size)
        guard local==0,addr.sun_family==AF_UNIX,
              fcntl(socket,F_SETFD,FD_CLOEXEC)==0,fcntl(socket,F_SETFL,O_NONBLOCK)==0,
              setsockopt(socket,SOL_SOCKET,SO_NOSIGPIPE,&yes,bytes)==0,
              setsockopt(socket,SOL_SOCKET,SO_SNDBUF,&buffer,bytes)==0 else {return nil}
        fd=socket
        source=DispatchSource.makeReadSource(fileDescriptor:socket,queue:.main)
        source.setCancelHandler { Darwin.close(socket) }
        source.setEventHandler { [weak self] in self?.read() }
        source.resume()
    }
    func finish() {
        guard !closed else {return}
        closed=true
        shutdown(fd,SHUT_RDWR)
        source.cancel()
        receive=nil
        receivedBatch=nil
        let notify=disconnected
        disconnected=nil
        notify?()
    }
    deinit {source.cancel()}

    // Bound both retained input and work per dispatch. Never queue stale commands.
    private func read() {
        guard !closed else {return}
        let n=withUnsafeTemporaryAllocation(of:UInt8.self,capacity:8192) { bytes -> Int in
            let n=recv(fd,bytes.baseAddress,bytes.count,0)
            if n>0 {pending.append(bytes.baseAddress!,count:n)}
            return n
        }
        if n<0 && (errno==EAGAIN || errno==EINTR) {return}
        guard n>0 else {finish();return}
        var frames=0
        defer {if frames>0 && !closed {receivedBatch?()}}
        while pending.count>=2 && !closed {
            let i=pending.startIndex
            let size=Int(pending[i])*256+Int(pending[i+1])
            guard (1...Self.limit).contains(size),frames<64 else {finish();return}
            guard pending.count>=size+2 else {return}
            let payload=pending.subdata(in:(i+2)..<(i+size+2))
            pending.removeFirst(size+2)
            frames+=1
            guard receive?(payload)==true else {finish();return}
        }
    }
    static func decode<T:Decodable>(_ type:T.Type,_ data:Data)->T? {
        guard !data.isEmpty,data.count<=limit else {return nil}
        let decoder=JSONDecoder()
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(positiveInfinity:"+inf",negativeInfinity:"-inf",nan:"nan")
        return try? decoder.decode(T.self,from:data)
    }
    func post<T:Encodable>(_ message:T) {
        guard !closed else {return}
        guard let body=try? encoder.encode(message), (1...Self.limit).contains(body.count) else {
            finish(); return
        }
        var packet=Data([UInt8(body.count>>8),UInt8(body.count & 255)])
        packet.append(body)
        let n=packet.withUnsafeBytes {Darwin.send(fd,$0.baseAddress,$0.count,MSG_DONTWAIT)}
        // A short write/backpressure ends this session. The controller remains live.
        if n != packet.count {finish()}
    }
}

enum WindowAction:String,Codable {case panel,settings,toggle,warning}
enum WindowCommand:Codable {
    case ready,visible(Bool,occluded:Bool),preferences(Bool)
    case threshold(Int),rule(enabled:Bool,gap:Int),curve(FanCurve)
    case power(Bool),menu(MenuBarMode),login(Bool),language(LanguageChoice),appearance(AppTheme)
    case updateChecks(Bool),checkNow
    case arm,stop,test,testOnly,cancelTest,quit,closed

    func valid(control:Bool)->Bool {
        switch self {
        case .threshold(let x):return control && CoolingPolicy.choices.contains(x)
        case .rule(_,let gap):return control && ReturnRule.range.contains(gap)
        case .curve(let x):return control && x.valid
        case .arm,.stop,.test,.testOnly,.cancelTest:return control
        case .visible(let visible,let occluded):return !visible || !occluded
        case .ready,.updateChecks,.checkNow,.preferences,.power,.menu,.login,.language,.appearance,.quit,.closed:return true
        }
    }
}
struct Request:Codable {
    let version:Int
    let sequence:UInt64
    let command:WindowCommand
}

// A full options snapshot starts each connection and accompanies commands,
// acknowledgements and edits. Only routine frames on the same ordered stream
// can inherit it. There is no cache across connections or untrusted peers.
struct WindowOptions:Codable,Equatable {
    let login,showPower:Bool
    let threshold,gap:Int
    let automatic:Bool
    let language:LanguageChoice
    let strings:Strings
    let theme:AppTheme
    let menu:MenuBarMode
    let curve:FanCurve
    var updateChecks=true
    var valid:Bool {
        CoolingPolicy.choices.contains(threshold) && curve.valid && ReturnRule.range.contains(gap)
    }
}

struct WindowState:Codable,Equatable {
    let version:Int
    let ack:UInt64
    var action:WindowAction?
    var options:WindowOptions?
    let control,offersSetup,covered,requested,testing:Bool
    let seconds:Int
    let phase:Phase
    let returning,percent:Int?
    let note:Notice?
    let lastReturn:String?
    let cpu,gpu,watts,load:Float?
    let fans:[FanDisplay]?
    let leftMode,rightMode:Int32?
    let telemetry,hasSample:Bool
    let thermal:Int?
    let speed,scheduler:Int?
    let gpuLimit:Bool?
    let diagnostic:CPUStatus?
    var history:HistoryUpdate
    func resolvedOptions(_ previous:WindowOptions?,acknowledged:UInt64)->WindowOptions? {
        guard version==WindowLink.version,ack>=acknowledged,history.valid,(fans?.count ?? 0)<=16 else {return nil}
        if let options {return options.valid ? options:nil}
        guard action==nil,ack==acknowledged else {return nil}
        return previous
    }
}

// The first frame (also after a gap) includes the entire bounded 60 s history.
// Subsequent frames on this ordered channel usually contain zero, one or two points.
struct HistoryUpdate:Codable,Equatable {
    let count:Int
    let points:[Point]
    var valid:Bool {(0...110).contains(count) && points.count<=count}
    init(_ source:[Point],previous:Date?) {
        count=source.count
        if let previous,source.last?.time==previous {points=[]}
        else if let previous,count>=2,source[count-2].time==previous {points=[source[count-1]]}
        else if let previous,count>=3,source[count-3].time==previous {points=Array(source.suffix(2))}
        else {points=source}
    }
    func apply(to history:inout [Point]) {
        if points.count==count {history=points;return}
        history.append(contentsOf:points)
        if history.count>count {history.removeFirst(history.count-count)}
    }
}
