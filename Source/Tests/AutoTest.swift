// SPDX-License-Identifier: GPL-3.0-only
// Run the production temperature policy and IPC against a controller linked to
// fake SMC functions, advancing the policy clock without heating the computer.
import Foundation
@main enum AutoTest {
    static func main() throws {
        var l = Link()
        precondition(startLink(&l))
        defer { finishLink(&l) }
        let service = Process()
        service.executableURL = URL(fileURLWithPath:CommandLine.arguments[1])
        service.arguments = [String(cString:linkPath(&l)),String(getuid()),String(getpid())]
        service.standardError = FileHandle.nullDevice
        try service.run()
        for _ in 0..<300 {
            let result = checkLink(&l)
            if result == 1 { break }
            precondition(result==0)
            usleep(10000)
        }
        precondition(l.client >= 0)
        func step(_ cmd: UInt8, _ expected: UInt8) {
            precondition(command(&l, Int32(cmd)))
            for _ in 0..<400 {
                let status = response(&l)
                if status != 0 {
                    precondition(status == Int32(expected), "Unexpected status \(status)")
                    return
                }
                usleep(5000)
            }
            fatalError("Controller timed out")
        }
        var policy=CoolingPolicy()
        var rule=ReturnRule()
        func tick(_ cpu: Double, _ gpu: Double, _ now: Double, _ expected: UInt8) {
            let boost=policy.desired(peak:max(cpu,gpu), threshold:80,time:now,rule:rule)
            step(boost ? 77 : 65, expected)
        }
        tick(45,40,0,65)
        tick(79.9,55,1,65)
        tick(80,55,2,80)
        tick(83,55,3,77)
        tick(72,55,4,77)
        tick(71,55,13.9,77)
        tick(71,55,14,65)
        tick(50,81,15,80)
        tick(50,80,16,77)
        tick(50,68,18,77)
        tick(50,68,28,65)
        rule.enabled=false
        tick(55,45,29,65)
        tick(55,81,30,80)
        tick(50,40,31,77)
        tick(48,39,3600,77)
        rule=ReturnRule(gap:12)
        tick(69,50,3601,77)
        tick(69,50,3612,77)
        tick(68,50,3613,77)
        tick(68,50,3623,65)
        rule.enabled=false
        tick(83,50,3624,80)
        tick(45,40,4000,77)
        step(81,81)
        service.waitUntilExit()
        print("PASS: automatic CPU and GPU control, delayed hand-back and repeated cycles over IPC")
    }
}
