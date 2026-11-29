import AppKit
import CoreMotion

let log = FileHandle(forWritingAtPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/tmp/poise-poc.log")
    ?? { FileManager.default.createFile(atPath: "/tmp/poise-poc.log", contents: nil); return FileHandle(forWritingAtPath: "/tmp/poise-poc.log")! }()
func out(_ s: String) { let l = "\(Date().timeIntervalSince1970) \(s)\n"; log.write(l.data(using: .utf8)!); print(l, terminator: "") }

final class D: NSObject, CMHeadphoneMotionManagerDelegate {
    func headphoneMotionManagerDidConnect(_ m: CMHeadphoneMotionManager) { out("CONNECT") }
    func headphoneMotionManagerDidDisconnect(_ m: CMHeadphoneMotionManager) { out("DISCONNECT") }
}
let m = CMHeadphoneMotionManager(); let d = D(); m.delegate = d
out("auth=\(CMHeadphoneMotionManager.authorizationStatus().rawValue) available=\(m.isDeviceMotionAvailable)")
var n = 0
m.startDeviceMotionUpdates(to: .main) { mo, err in
    if let err { out("ERR \(err)"); return }
    guard let a = mo?.attitude else { return }
    n += 1
    if n % 5 == 0 { out(String(format: "pitch=%.1f roll=%.1f yaw=%.1f", a.pitch*180/Double.pi, a.roll*180/Double.pi, a.yaw*180/Double.pi)) }
}
DispatchQueue.main.asyncAfter(deadline: .now() + 90) { out("done samples=\(n) auth=\(CMHeadphoneMotionManager.authorizationStatus().rawValue)"); exit(0) }
NSApplication.shared.setActivationPolicy(.accessory)
NSApplication.shared.run()
