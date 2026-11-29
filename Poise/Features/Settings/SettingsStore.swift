import AppKit
import Foundation
import Observation
import ServiceManagement

/// User preferences and the calibration baseline, persisted in UserDefaults. No motion history is stored.
@MainActor @Observable
final class SettingsStore {
    enum Sensitivity: String, CaseIterable, Identifiable {
        case low, medium, high
        var id: Self { self }
        var title: String { rawValue.capitalized }
        /// Allowed combined pitch/roll deviation in degrees.
        var threshold: Double {
            switch self { case .low: 18; case .medium: 12; case .high: 7 }
        }
    }

    enum Appearance: String, CaseIterable, Identifiable {
        case system, light, dark
        var id: Self { self }
        var title: String { rawValue.capitalized }
        var nsAppearance: NSAppearance? {
            switch self {
            case .system: nil
            case .light: NSAppearance(named: .aqua)
            case .dark: NSAppearance(named: .darkAqua)
            }
        }
    }

    static let alertDelays: [TimeInterval] = [15, 30, 60, 120]
    /// Minimum time between two notifications.
    static let cooldowns: [TimeInterval] = [60, 300, 900, 1800]

    @ObservationIgnored private let defaults = UserDefaults.standard

    var sensitivity: Sensitivity { didSet { defaults.set(sensitivity.rawValue, forKey: "sensitivity") } }
    var alertDelay: TimeInterval { didSet { defaults.set(alertDelay, forKey: "alertDelay") } }
    var cooldown: TimeInterval { didSet { defaults.set(cooldown, forKey: "cooldown") } }
    var notificationsEnabled: Bool { didSet { defaults.set(notificationsEnabled, forKey: "notificationsEnabled") } }
    var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: "appearance"); applyAppearance() }
    }
    var calibration: CalibrationData? {
        didSet {
            if let calibration { defaults.set(try? JSONEncoder().encode(calibration), forKey: "calibration") }
            else { defaults.removeObject(forKey: "calibration") }
        }
    }
    private(set) var launchAtLogin = SMAppService.mainApp.status == .enabled
    private(set) var launchAtLoginNote: String?

    init() {
        sensitivity = Sensitivity(rawValue: defaults.string(forKey: "sensitivity") ?? "") ?? .medium
        let storedDelay = defaults.object(forKey: "alertDelay") as? TimeInterval ?? 30
        alertDelay = Self.alertDelays.contains(storedDelay) ? storedDelay : 30
        let storedCooldown = defaults.object(forKey: "cooldown") as? TimeInterval ?? 300
        cooldown = Self.cooldowns.contains(storedCooldown) ? storedCooldown : 300
        notificationsEnabled = defaults.object(forKey: "notificationsEnabled") as? Bool ?? true
        appearance = Appearance(rawValue: defaults.string(forKey: "appearance") ?? "") ?? .system
        calibration = defaults.data(forKey: "calibration").flatMap { try? JSONDecoder().decode(CalibrationData.self, from: $0) }
    }

    func applyAppearance() {
        NSApp?.appearance = appearance.nsAppearance
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            launchAtLoginNote = nil
        } catch {
            launchAtLoginNote = "Couldn't change login item: \(error.localizedDescription)"
        }
        let status = SMAppService.mainApp.status
        launchAtLogin = status == .enabled
        if status == .requiresApproval {
            launchAtLoginNote = "Approve Poise in System Settings → General → Login Items."
        }
    }
}
