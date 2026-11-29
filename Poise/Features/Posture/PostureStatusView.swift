import SwiftUI

/// The main status card: a deviation gauge, the posture state, AirPods tracking and calibration.
struct PostureStatusView: View {
    let monitor: PostureMonitor

    private var motion: HeadphoneMotionService { monitor.motion }
    private var settings: SettingsStore { monitor.settings }
    private var tracking: Bool { motion.status == .tracking }
    private var measuring: Bool { tracking && settings.calibration != nil && !monitor.isCalibrating }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                DeviationGauge(
                    deviation: measuring ? monitor.deviation : 0,
                    threshold: settings.sensitivity.threshold,
                    poor: measuring && monitor.state == .poor
                ) { gaugeCenter }
                .frame(width: 104, height: 104)

                VStack(alignment: .leading, spacing: 4) {
                    Text(stateTitle)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(measuring && monitor.state == .poor ? Theme.pink : .primary)
                    Text(stateDetail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            Divider()

            VStack(spacing: 8) {
                infoRow("airpodspro", "AirPods", trackingText, warn: !tracking)
                infoRow("scope", "Neutral", calibrationText, warn: settings.calibration == nil)
                if let p = motion.pitch, let r = motion.roll {
                    infoRow("move.3d", "Pitch · Roll", String(format: "%.0f° · %.0f°", p, r), warn: false)
                }
            }
        }
        .padding(16)
        .glassEffect(.regular.tint(stateTint), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .animation(.easeOut(duration: 0.25), value: monitor.state)
    }

    @ViewBuilder private var gaugeCenter: some View {
        if let left = monitor.calibrationCountdown {
            Text("\(left + 1)").font(.system(size: 30, weight: .semibold, design: .rounded)).monospacedDigit()
        } else if measuring {
            VStack(spacing: 0) {
                Text("\(Int(monitor.deviation.rounded()))°")
                    .font(.system(size: 26, weight: .semibold, design: .rounded)).monospacedDigit()
                    .contentTransition(.numericText())
                Text("of \(Int(settings.sensitivity.threshold))°").font(.caption2).foregroundStyle(.secondary)
            }
        } else {
            Image(systemName: tracking ? "scope" : "airpodspro")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(.secondary)
        }
    }

    private func infoRow(_ icon: String, _ label: String, _ value: String, warn: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).frame(width: 18).foregroundStyle(Theme.lilac)
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit().foregroundStyle(warn ? Theme.pink : .primary)
        }
        .font(.callout)
    }

    private var stateTitle: String {
        if monitor.isCalibrating { return "Hold still" }
        guard tracking else { return "Not tracking" }
        switch monitor.state {
        case .notCalibrated: return "Not calibrated"
        case .good: return "Good"
        case .poor: return "Poor"
        }
    }

    private var stateDetail: String {
        if monitor.isCalibrating { return "Capturing your neutral position." }
        switch motion.status {
        case .unsupported: return "This Mac can't read headphone motion."
        case .denied: return "Allow Poise in Privacy & Security → Motion & Fitness."
        case .waiting: return "Put in compatible AirPods connected to this Mac."
        case .tracking: break
        }
        switch monitor.state {
        case .notCalibrated: return "Sit comfortably and calibrate."
        case .good: return "Close to your neutral position."
        case .poor: return "Sit back and lift your gaze."
        }
    }

    /// Faint brand tint on the glass card: pink while posture is poor.
    private var stateTint: Color {
        measuring && monitor.state == .poor ? Theme.pink.opacity(0.22) : Theme.violet.opacity(0.06)
    }

    private var trackingText: String {
        switch motion.status {
        case .tracking: "Tracking"
        case .waiting: "Not connected"
        case .denied: "Access denied"
        case .unsupported: "Not supported"
        }
    }

    private var calibrationText: String {
        guard let date = settings.calibration?.date else { return "Not calibrated" }
        return date.formatted(date: .omitted, time: .shortened)
    }
}

/// 270° arc showing deviation. The tick marks the allowed limit, which sits at two-thirds of the arc.
struct DeviationGauge<Center: View>: View {
    let deviation: Double
    let threshold: Double
    let poor: Bool
    @ViewBuilder let center: Center

    private let sweep = 0.75     // fraction of the circle the arc covers
    private let range = 1.5      // the arc shows 0 … 1.5 × limit

    var body: some View {
        let progress = min(deviation / (threshold * range), 1)
        let tick = 135 + 270 / range // degrees, clockwise from 3 o'clock
        ZStack {
            Circle().trim(from: 0, to: sweep)
                .stroke(.primary.opacity(0.12), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(135))
            Circle().trim(from: 0, to: sweep * progress)
                .stroke(poor ? Theme.pink : Theme.violet, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(135))
                .animation(.easeOut(duration: 0.3), value: progress)
            GeometryReader { geo in
                Capsule().fill(Theme.pink.opacity(0.9))
                    .frame(width: 2.5, height: 12)
                    .offset(y: -geo.size.width / 2)
                    .rotationEffect(.degrees(tick - 270))
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            center
        }
        .padding(4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Deviation \(Int(deviation)) degrees, limit \(Int(threshold)) degrees")
    }
}
