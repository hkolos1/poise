import AppKit
import SwiftUI

/// The menu bar popover.
struct MenuBarView: View {
    @Bindable var settings: SettingsStore
    let monitor: PostureMonitor

    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    private let controlWidth: CGFloat = 180

    var body: some View {
        // No background of its own: the menu bar window is system Liquid Glass; cards and buttons add glass on top.
        GlassEffectContainer(spacing: 14) {
            VStack(alignment: .leading, spacing: 14) {
                header
                PostureStatusView(monitor: monitor)
                calibrateButton
                settingsCard
                footer
            }
        }
        .padding(16)
        .frame(width: 340)
        .tint(Theme.violet)
    }

    /// App icon with a status dot, name, and a live status line in place of a separate badge.
    private var header: some View {
        let status = monitor.motion.status
        let on = status == .tracking
        return HStack(spacing: 11) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().frame(width: 34, height: 34)
                .overlay(alignment: .bottomTrailing) {
                    Circle()
                        .fill(on ? Theme.lilac : Color.gray)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Color(nsColor: .windowBackgroundColor), lineWidth: 2))
                        .offset(x: 1, y: 1)
                }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Poise").font(.headline)
                Text(Self.statusLine(status))
                    .font(.caption)
                    .foregroundStyle(on ? Theme.lilac : .secondary)
                    .contentTransition(.opacity)
            }
            Spacer()
        }
        .animation(.easeOut(duration: 0.2), value: on)
    }

    private static func statusLine(_ status: HeadphoneMotionService.Status) -> String {
        switch status {
        case .tracking: "Tracking head motion"
        case .waiting: "Waiting for AirPods"
        case .denied: "Motion access needed"
        case .unsupported: "Not supported on this Mac"
        }
    }

    @ViewBuilder private var calibrateButton: some View {
        let title = monitor.isCalibrating ? "Calibrating…" : settings.calibration == nil ? "Calibrate" : "Recalibrate"
        let button = Button { monitor.calibrate() } label: {
            Label(title, systemImage: "scope").frame(maxWidth: .infinity)
        }
        .controlSize(.large)
        .disabled(monitor.motion.status != .tracking || monitor.isCalibrating)
        // Prominent only when calibration is the next step.
        if settings.calibration == nil { button.buttonStyle(.glassProminent) } else { button.buttonStyle(.glass) }
    }

    private var settingsCard: some View {
        VStack(spacing: 0) {
            row("Sensitivity") {
                Picker("Sensitivity", selection: $settings.sensitivity) {
                    ForEach(SettingsStore.Sensitivity.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented).frame(width: controlWidth)
            }
            separator
            row("Alert after") {
                Picker("Alert after", selection: $settings.alertDelay) {
                    ForEach(SettingsStore.alertDelays, id: \.self) { Text(Self.duration($0)).tag($0) }
                }
                .pickerStyle(.segmented).frame(width: controlWidth)
            }
            separator
            row("Remind again") {
                Picker("Remind again", selection: $settings.cooldown) {
                    ForEach(SettingsStore.cooldowns, id: \.self) { Text(Self.duration($0)).tag($0) }
                }
                .pickerStyle(.segmented).frame(width: controlWidth)
            }
            .help("Minimum time between two posture notifications")
            separator
            row("Notifications") {
                Toggle("Notifications", isOn: $settings.notificationsEnabled)
                    .onChange(of: settings.notificationsEnabled) { _, on in
                        if on { NotificationService.shared.requestAuthorization() }
                    }
            }
            separator
            row("Launch at login") {
                Toggle("Launch at login", isOn: Binding(get: { settings.launchAtLogin }, set: { settings.setLaunchAtLogin($0) }))
            }
            if let note = settings.launchAtLoginNote {
                Text(note).font(.caption).foregroundStyle(Theme.pink)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 8)
            }
            separator
            row("Appearance") {
                Picker("Appearance", selection: $settings.appearance) {
                    ForEach(SettingsStore.Appearance.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented).frame(width: controlWidth)
            }
        }
        .labelsHidden()
        .toggleStyle(.switch)
        .controlSize(.small)
        .padding(.horizontal, 16)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func row<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack {
            Text(title).font(.callout)
            Spacer()
            control()
        }
        .frame(minHeight: 40)
    }

    private var separator: some View { Divider() }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Poise \(version) · Stay naturally aligned.")
                Spacer()
                Button("Quit Poise") { NSApp.terminate(nil) }
                    .buttonStyle(.borderless)
                    .keyboardShortcut("q")
            }
            Text("Estimates head position from your AirPods. Not a medical device.")
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 2)
    }

    private static func duration(_ s: TimeInterval) -> String {
        s < 60 ? "\(Int(s))s" : "\(Int(s / 60))m"
    }
}

