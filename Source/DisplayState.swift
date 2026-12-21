// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import Combine
struct Point:Codable,Equatable {
    let time:Date
    let cpu:Double
    let gpu:Double
}

enum Phase:String,Codable {
    case off, starting, ready, ramp, running, stopping
    var armed: Bool { self == .ready || self == .ramp || self == .running }
    var manual: Bool { self == .running || self == .ramp }
}

enum MenuBarMode: String, CaseIterable, Codable {
    case readings, icon, hidden

    static let key = "menuBarMode"
    static var saved: Self {
        Self(rawValue: UserDefaults.standard.string(forKey:key) ?? "") ?? .readings
    }
    func title(_ tr:Strings) -> String {
        switch self {
        case .readings: return tr.menuBarReadings
        case .icon: return tr.menuBarIcon
        case .hidden: return tr.menuBarHidden
        }
    }
}

// Ordinary samples update only the live rows. Changes to controls, warnings,
// sensor availability and countdowns still invalidate the entire panel.
final class SensorUpdates:ObservableObject {
    let objectWillChange=ObservableObjectPublisher()
}

struct PanelStatus:Equatable {
    let phase:Phase
    let seconds:Int
    let returning,percent:Int?
    let testing,available,canArm,external,covered,hasPower:Bool
    let maximum:Float?
    let note:Notice?
    let report:String?
    init(_ m:Monitor) {
        phase=m.phase
        seconds=m.seconds
        returning=m.returning
        percent=m.percent
        testing=m.testing
        available=m.current != nil
        canArm=m.canArm
        external=m.external
        covered=m.covered
        hasPower=m.watts != nil
        maximum=m.current?.left.max
        note=m.note
        report=m.lastReturn
    }
}

extension Monitor {
    var cpu:Float? {monitoring ? telemetry?.cpu : current?.cpu}
    var gpu:Float? {monitoring ? telemetry?.gpu : current?.gpu}
    var displays:[FanDisplay] {
        if monitoring {return telemetry?.fans ?? []}
        guard let current else {return [FanDisplay(0,nil,nil,nil),FanDisplay(1,nil,nil,nil)]}
        return [FanDisplay(0,current.left),FanDisplay(1,current.right)]
    }
    var watts:Float? {
        if monitoring {return telemetry?.watts}
        guard let w=current?.socWatts, w.isFinite, w>=0 else { return nil }
        return w
    }
    var canArm:Bool {
        guard !monitoring,let s=current else {return false}
        return !covered && s.left.mode==0 && s.right.mode==0 && !testing
    }
    var external:Bool {
        guard let s=current,phase == .off else {return false}
        return s.left.mode != 0 || s.right.mode != 0
    }
    var monitorHint:String {
        if covered {return strings.monitoringPaused}
        if offersSetup {return strings.setupGuide}
        if telemetry==nil {return strings.readingSensors}
        if telemetry?.fans?.isEmpty==true {return strings.fanless}
        if telemetry?.fans==nil {return strings.fansUnavailable}
        return telemetry?.fans?.count==1 ? strings.oneAutomatic : strings.multipleAutomatic
    }
}
