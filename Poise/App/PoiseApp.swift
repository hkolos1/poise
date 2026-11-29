import AppKit
import SwiftUI

@main
struct PoiseApp: App {
    @State private var settings: SettingsStore
    @State private var monitor: PostureMonitor

    init() {
        let settings = SettingsStore()
        let motion = HeadphoneMotionService()
        _settings = State(initialValue: settings)
        _monitor = State(initialValue: PostureMonitor(motion: motion, settings: settings))
        NotificationService.shared.setUp()
        if settings.notificationsEnabled { NotificationService.shared.requestAuthorization() }
        motion.start()
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(settings: settings, monitor: monitor)
        } label: {
            Image(nsImage: Self.menuBarImage(poor: monitor.state == .poor && monitor.motion.status == .tracking))
                .task { settings.applyAppearance() }
        }
        .menuBarExtraStyle(.window)
    }

    /// Seated figure: template (system colour) normally, brand pink when posture is poor.
    private static func menuBarImage(poor: Bool) -> NSImage {
        let base = NSImage(systemSymbolName: "figure.seated.side.right", accessibilityDescription: "Poise")!
        guard poor else { base.isTemplate = true; return base }
        let pink = base.withSymbolConfiguration(.init(paletteColors: [Theme.pinkNSColor])) ?? base
        pink.isTemplate = false
        return pink
    }
}
