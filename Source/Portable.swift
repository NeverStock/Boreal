// SPDX-License-Identifier: GPL-3.0-only
import Foundation

#if !BOREAL_PANEL
// Only a native, previously verified board can reach the original control code.
// The helper independently enforces its own model and live fan checks.
#if BOREAL_TESTS
let controlModel = compatible() // Stub.c or NoControl.c only, never shipped.
#else
let controlModel = LoginItem.authorized
#endif

#endif

struct FanDisplay:Identifiable,Equatable,Codable {
    let id:Int
    let rpm:Float?
    let minimum:Float?
    let maximum:Float?
    init(_ index:Int,_ speed:Float?,_ lo:Float?,_ hi:Float?) {
        id=index
        rpm=speed.flatMap{$0.isFinite && (0...30000).contains($0) ? $0:nil}
        minimum=lo.flatMap{$0.isFinite && $0>=0 ? $0:nil}
        maximum=hi.flatMap{$0.isFinite && $0>0 ? $0:nil}
    }
    init(_ index:Int,_ fan:Fan) {self.init(index,fan.rpm,fan.min,fan.max)}
    func details(_ tr:Strings)->String {
        var lines=[String]()
        if let minimum {lines.append(tr.minRPM(Int(minimum)))}
        if let maximum {lines.append(tr.maxRPM(Int(maximum)))}
        if rpm==nil {lines.append(tr.speedUnavailable)}
        return lines.joined(separator:"\n")
    }
}

struct Telemetry {
    var cpu:Float?
    var gpu:Float?
    var watts:Float?
    var fans:[FanDisplay]? // [] is known fanless, nil is indeterminate.
    var load:Float?
    var thermal = ProcessInfo.processInfo.thermalState
    var temperatureAvailable:Bool {cpu != nil || gpu != nil}
    func thermalText(_ tr:Strings)->String {
        thermal.caption(tr)
    }
}

extension ProcessInfo.ThermalState {
    func caption(_ tr:Strings)->String {
        switch self {
        case .nominal:return tr.nominal
        case .fair:return tr.fair
        case .serious:return tr.serious
        case .critical:return tr.critical
        @unknown default:return tr.unknown
        }
    }
}

#if !BOREAL_PANEL
// This object is owned by the serial sensor queue. Never feeds the regulator.
final class PortableReader {
    private var reader:OpaquePointer?
    private var previous=[UInt32](repeating:0,count:4)
    private var buffer=[Tachometer](repeating:Tachometer(),count:16)
    private var retryAt=0.0
    private var rescanAt=0.0
    private var noValues=0
    private static let silicon:Bool = {
        var flag:Int32=0
        var size=MemoryLayout.size(ofValue:flag)
        return sysctlbyname("hw.optional.arm64",&flag,&size,nil,0)==0 && flag==1
    }()
    deinit {surveyClose(reader)}
    func read()->Telemetry {
        let t=ProcessInfo.processInfo.systemUptime
        if reader==nil && t>=retryAt {
            reader=surveyOpen(Self.silicon)
            retryAt=t+60
            rescanAt=t+300
        }
        let m=surveyRead(reader,&buffer,16)
        let fans:[FanDisplay]? = m.fans<0 ? nil : buffer.prefix(Int(m.fans)).map{
            FanDisplay(Int($0.index),$0.rpm,$0.minimum,$0.maximum)
        }
        let load=systemLoad(&previous)
        let output=Telemetry(cpu:m.cpu.isFinite ? m.cpu:nil,gpu:m.gpu.isFinite ? m.gpu:nil,
                             watts:m.watts.isFinite ? m.watts:nil,fans:fans,load:load.isFinite ? load:nil)
        let empty = !output.temperatureAvailable && output.watts==nil && !(fans?.contains{$0.rpm != nil} ?? false)
        noValues=empty ? min(noValues+1,3) : 0
        if reader != nil && t>=rescanAt && (noValues>=3 || fans==nil || fans?.contains(where:{$0.rpm==nil})==true) {
            surveyClose(reader)
            reader=nil
            retryAt=t+1
        }
        return output
    }
}
#endif
