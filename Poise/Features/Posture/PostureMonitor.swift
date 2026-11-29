import Foundation
import Observation

/// Connects motion samples, calibration and settings to the posture state and notifications.
@MainActor @Observable
final class PostureMonitor {
    private(set) var state: PostureState = .notCalibrated
    private(set) var deviation: Double = 0
    /// Seconds left in an active calibration, nil when idle.
    private(set) var calibrationCountdown: Int?

    let motion: HeadphoneMotionService
    let settings: SettingsStore

    @ObservationIgnored private var evaluator: PostureEvaluator
    @ObservationIgnored private var calibrationSamples: [(Double, Double)] = []
    @ObservationIgnored private let calibrationDuration = 3

    init(motion: HeadphoneMotionService, settings: SettingsStore) {
        self.motion = motion
        self.settings = settings
        evaluator = PostureEvaluator(threshold: settings.sensitivity.threshold, alertDelay: settings.alertDelay)
        state = settings.calibration == nil ? .notCalibrated : .good
        motion.onSample = { [weak self] p, r, t in self?.handle(pitch: p, roll: r, at: t) }
        motion.onLost = { [weak self] in
            guard let self else { return }
            evaluator.reset()
            deviation = 0
            calibrationCountdown = nil
            state = settings.calibration == nil ? .notCalibrated : .good
        }
    }

    var isCalibrating: Bool { calibrationCountdown != nil }

    /// Averages a few seconds of still head position and saves it as the neutral baseline.
    func calibrate() {
        guard motion.status == .tracking, !isCalibrating else { return }
        calibrationSamples = []
        calibrationCountdown = calibrationDuration
        Task {
            for left in stride(from: calibrationDuration - 1, through: 0, by: -1) {
                try? await Task.sleep(for: .seconds(1))
                guard calibrationCountdown != nil else { return } // cancelled (AirPods lost)
                calibrationCountdown = left
            }
            finishCalibration()
        }
    }

    private func finishCalibration() {
        calibrationCountdown = nil
        guard !calibrationSamples.isEmpty else { return }
        let n = Double(calibrationSamples.count)
        settings.calibration = CalibrationData(
            pitch: calibrationSamples.map(\.0).reduce(0, +) / n,
            roll: calibrationSamples.map(\.1).reduce(0, +) / n,
            date: Date()
        )
        evaluator.reset()
        state = .good
    }

    private func handle(pitch: Double, roll: Double, at time: Date) {
        if isCalibrating { calibrationSamples.append((pitch, roll)) }
        evaluator.threshold = settings.sensitivity.threshold
        evaluator.alertDelay = settings.alertDelay
        evaluator.cooldown = settings.cooldown
        let result = evaluator.update(pitch: pitch, roll: roll, baseline: isCalibrating ? nil : settings.calibration, now: time)
        deviation = evaluator.deviation
        if !isCalibrating { state = result.state }
        if result.notify, settings.notificationsEnabled {
            NotificationService.shared.sendPostureReminder()
        }
    }
}
