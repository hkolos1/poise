import CoreMotion
import Foundation
import Observation

/// Wraps CMHeadphoneMotionManager. Reports tracking only while real samples are arriving.
@MainActor @Observable
final class HeadphoneMotionService: NSObject {
    enum Status: Equatable {
        case unsupported   // this Mac cannot provide headphone motion
        case denied        // Motion & Fitness access refused
        case waiting       // no compatible AirPods sending data right now
        case tracking
    }

    private(set) var status: Status = .waiting
    /// Latest attitude in degrees; nil while not tracking.
    private(set) var pitch: Double?
    private(set) var roll: Double?

    /// Called on the main actor for every sample (degrees).
    @ObservationIgnored var onSample: ((_ pitch: Double, _ roll: Double, _ time: Date) -> Void)?
    /// Called when tracking stops (AirPods removed or disconnected).
    @ObservationIgnored var onLost: (() -> Void)?

    @ObservationIgnored private let manager = CMHeadphoneMotionManager()
    @ObservationIgnored private var lastSample: Date?
    @ObservationIgnored private var watchdog: Timer?

    /// Samples older than this mean the AirPods are gone. One-bud removal causes ~1.5 s gaps, so allow some slack.
    private let staleAfter: TimeInterval = 3

    func start() {
        guard manager.isDeviceMotionAvailable else { status = .unsupported; return }
        if isDenied { status = .denied; return }
        manager.delegate = self
        beginUpdates()
        watchdog = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkStale() }
        }
    }

    private var isDenied: Bool {
        let s = CMHeadphoneMotionManager.authorizationStatus()
        return s == .denied || s == .restricted
    }

    private func beginUpdates() {
        manager.stopDeviceMotionUpdates()
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            MainActor.assumeIsolated {
                guard let self else { return }
                if error != nil {
                    if self.isDenied { self.markLost(as: .denied) }
                    return
                }
                guard let a = motion?.attitude else { return }
                let now = Date()
                self.lastSample = now
                self.status = .tracking
                self.pitch = a.pitch * 180 / .pi
                self.roll = a.roll * 180 / .pi
                self.onSample?(self.pitch!, self.roll!, now)
            }
        }
    }

    private func checkStale() {
        if isDenied { markLost(as: .denied); return }
        guard status == .tracking, let last = lastSample, Date().timeIntervalSince(last) > staleAfter else { return }
        markLost(as: .waiting)
    }

    private func markLost(as newStatus: Status) {
        let wasTracking = status == .tracking
        status = newStatus
        pitch = nil
        roll = nil
        if wasTracking { onLost?() }
    }
}

extension HeadphoneMotionService: CMHeadphoneMotionManagerDelegate {
    nonisolated func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) {
        // Updates usually resume by themselves; restart if they don't arrive shortly.
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            if self.status != .tracking, !self.isDenied { self.beginUpdates() }
        }
    }

    nonisolated func headphoneMotionManagerDidDisconnect(_ manager: CMHeadphoneMotionManager) {
        // Ignored on purpose: one-bud removal fires disconnect/connect blips. The stale-sample watchdog decides.
    }
}
