import Foundation

/// Pure posture logic: smoothing, sustained-deviation detection and alert throttling.
/// Kept free of CoreMotion and UI so it can be unit tested.
struct PostureEvaluator {
    var threshold: Double            // degrees of combined pitch/roll deviation
    var alertDelay: TimeInterval     // how long deviation must last before notifying
    var grace: TimeInterval = 2      // how long deviation must last before showing "poor"
    var cooldown: TimeInterval = 300 // minimum time between notifications (user setting)
    var smoothing: TimeInterval = 0.8 // EMA time constant

    private(set) var deviation: Double = 0
    private var smoothed: (pitch: Double, roll: Double)?
    private var lastSample: Date?
    private var overSince: Date?
    private var alertedThisEpisode = false
    private var lastAlert: Date?

    init(threshold: Double, alertDelay: TimeInterval) {
        self.threshold = threshold
        self.alertDelay = alertDelay
    }

    /// Feeds one sample. Returns the posture state and whether a notification should be sent now.
    mutating func update(pitch: Double, roll: Double, baseline: CalibrationData?, now: Date) -> (state: PostureState, notify: Bool) {
        let dt = lastSample.map { now.timeIntervalSince($0) } ?? .infinity
        lastSample = now
        if let s = smoothed, dt < 2 {
            let a = 1 - exp(-dt / smoothing)
            smoothed = (s.pitch + a * (pitch - s.pitch), s.roll + a * (roll - s.roll))
        } else {
            smoothed = (pitch, roll) // first sample or after a dropout
        }

        guard let baseline, let s = smoothed else {
            reset()
            return (.notCalibrated, false)
        }

        deviation = hypot(s.pitch - baseline.pitch, s.roll - baseline.roll)

        // Hysteresis: go "over" above the threshold, come back only below 80% of it.
        if overSince == nil, deviation > threshold {
            overSince = now
        } else if overSince != nil, deviation < threshold * 0.8 {
            overSince = nil
            alertedThisEpisode = false
        }

        guard let since = overSince else { return (.good, false) }
        let held = now.timeIntervalSince(since)
        let state: PostureState = held >= grace ? .poor : .good

        var notify = false
        if held >= alertDelay, !alertedThisEpisode,
           lastAlert.map({ now.timeIntervalSince($0) >= cooldown }) ?? true {
            notify = true
            alertedThisEpisode = true
            lastAlert = now
        }
        return (state, notify)
    }

    /// Clears an in-progress deviation (e.g. after recalibrating or losing the AirPods).
    mutating func reset() {
        overSince = nil
        alertedThisEpisode = false
        deviation = 0
    }
}
