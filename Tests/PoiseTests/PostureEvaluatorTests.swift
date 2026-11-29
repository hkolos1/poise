import Foundation
import Testing
@testable import Poise

private let t0 = Date(timeIntervalSinceReferenceDate: 0)
private let base = CalibrationData(pitch: -20, roll: 0, date: t0)

/// Feeds samples at 10 Hz for `seconds`, returning the last result and how many notifications fired.
private func run(_ e: inout PostureEvaluator, pitch: Double, from start: Double, seconds: Double) -> (PostureState, Int) {
    var last: PostureState = .good, count = 0
    for i in 0..<Int(seconds * 10) {
        let r = e.update(pitch: pitch, roll: 0, baseline: base, now: t0 + start + Double(i) / 10)
        last = r.state; if r.notify { count += 1 }
    }
    return (last, count)
}

@Test func notCalibratedWithoutBaseline() {
    var e = PostureEvaluator(threshold: 10, alertDelay: 5)
    #expect(e.update(pitch: 0, roll: 0, baseline: nil, now: t0).state == .notCalibrated)
}

@Test func smallMovementStaysGood() {
    var e = PostureEvaluator(threshold: 10, alertDelay: 5)
    let (state, n) = run(&e, pitch: -26, from: 0, seconds: 30) // 6° off
    #expect(state == .good && n == 0)
}

@Test func briefDeviationIsIgnored() {
    var e = PostureEvaluator(threshold: 10, alertDelay: 5)
    _ = run(&e, pitch: -20, from: 0, seconds: 2)
    let (_, n) = run(&e, pitch: -40, from: 2, seconds: 1.5) // quick nod
    let (state, n2) = run(&e, pitch: -20, from: 3.5, seconds: 5)
    #expect(n + n2 == 0 && state == .good)
}

@Test func sustainedDeviationAlertsOnceThenCoolsDown() {
    var e = PostureEvaluator(threshold: 10, alertDelay: 5)
    _ = run(&e, pitch: -20, from: 0, seconds: 1)
    let (state, n) = run(&e, pitch: -40, from: 1, seconds: 60) // slouch for a minute
    #expect(state == .poor && n == 1)
    _ = run(&e, pitch: -20, from: 61, seconds: 5)           // fix posture
    let (_, again) = run(&e, pitch: -40, from: 66, seconds: 30) // slouch again within cooldown
    #expect(again == 0)
    _ = run(&e, pitch: -20, from: 96, seconds: 5)
    let (_, later) = run(&e, pitch: -40, from: 400, seconds: 30) // after cooldown
    #expect(later == 1)
}
