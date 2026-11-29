import AppKit
import SwiftUI

/// The menu bar popover.
struct MenuBarView: View {
    @Bindable var settings: SettingsStore
    let monitor: PostureMonitor

    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    private let controlWidth: CGFloat = 168

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            PostureStatusView(monitor: monitor)
            calibrateButton
            settingsCard
            footer
        }
        .padding(16)
        .frame(width: 340)
        .background(Theme.ink)
        .tint(Theme.violet)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 0) {
                Text("Poise").font(.headline)
                Text("Stay naturally aligned.").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            let on = monitor.motion.status == .tracking
            HStack(spacing: 5) {
                Circle().fill(on ? Theme.lilac : Color.secondary).frame(width: 6, height: 6)
                Text(on ? "Tracking" : "Paused")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(on ? Theme.lilac : .secondary)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background((on ? Theme.violet : Color.secondary).opacity(0.14), in: Capsule())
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
        if settings.calibration == nil { button.buttonStyle(.borderedProminent) } else { button.buttonStyle(.bordered) }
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
                .pickerStyle(.menu).fixedSize()
            }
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
        .padding(.horizontal, 14)
        .background(Theme.graphite, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.smoke))
    }

    private func row<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack {
            Text(title).font(.callout)
            Spacer()
            control()
        }
        .frame(minHeight: 40)
    }

    private var separator: some View { Divider().overlay(Theme.smoke) }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Poise \(version)")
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
        s < 60 ? "\(Int(s)) s" : "\(Int(s / 60)) min"
    }
}
