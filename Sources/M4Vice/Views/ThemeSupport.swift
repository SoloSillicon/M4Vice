import M4ViceCore
import SwiftUI

extension ThemeColorToken {
    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: 1.0)
    }
}

extension Color {
    static let m4MidnightTeal = M4VicePalette.midnightTeal.color
    static let m4CoastalSlate = M4VicePalette.coastalSlate.color
    static let m4SunsetCoral = M4VicePalette.sunsetCoral.color
    static let m4WarmCharcoal = M4VicePalette.warmCharcoal.color
    static let m4OffWhite = M4VicePalette.offWhite.color

    static let m4PineSpruce = M4VicePalette.pineSpruce.color
    static let m4MutedCranberry = M4VicePalette.mutedCranberry.color
    static let m4WarmCandlelight = M4VicePalette.warmCandlelight.color
}

enum M4ViceMetrics {
    static let cardRadius: CGFloat = 12
    static let tileRadius: CGFloat = 8
    static let sectionSpacing: CGFloat = 18
    static let pagePadding: CGFloat = 24
}

extension View {
    func m4Card(theme: SeasonalTheme, highlighted: Bool = false, warm: Bool = false) -> some View {
        self
            .background(
                (warm ? Color.m4WarmCharcoal.opacity(0.75) : Color.m4CoastalSlate.opacity(highlighted ? 0.9 : 0.56)),
                in: RoundedRectangle(cornerRadius: M4ViceMetrics.cardRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: M4ViceMetrics.cardRadius)
                    .stroke(
                        highlighted ? theme.accentToken.color.opacity(0.85) : theme.borderToken.color.opacity(0.6),
                        lineWidth: highlighted ? 1.5 : 1
                    )
            )
    }
}

enum M4ViceHelpCopy {
    static let dryRunTitle = "Dry Run"
    static let dryRunBody = "Previews the exact launch settings and command before starting the game. Nothing runs or changes until you click Launch."

    static let estShownFGTitle = "Est. Shown (FG)"
    static let estShownFGBody = "Estimated frame rate after frame generation adds extra frames between real ones. Higher looks smoother, while Real FPS shows how fast the game itself runs."

    static let swapTitle = "Swap Memory"
    static let swapBody = "Shows how much overflow memory macOS moved to your SSD. Under 4 GB is normal; amber or coral means closing background apps can help prevent stutters."

    static let drawScaleTitle = "Draw Scale"
    static let drawScaleBody = "Controls how far away objects, trees, and details are drawn. Lowering it keeps busy city scenes smoother."

    static let metalFXFGTitle = "MetalFX Frame Generation"
    static let metalFXFGBody = "Creates extra in-between frames to make motion look smoother. Turn it off if you prefer the most direct, unprocessed controller feel."

    static let draftPresetTitle = "Draft Preset"
    static let draftPresetBody = "Uses sensible starting settings that have not yet been timed in a saved benchmark run. Safe to try, though results may vary by scene."
}

struct InfoPopoverButton: View {
    let title: String
    let message: String
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Image(systemName: "info.circle")
                .font(.caption)
                .foregroundStyle(Color.m4OffWhite.opacity(0.62))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(message)
        .accessibilityLabel("About \(title)")
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Color.m4OffWhite)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(Color.m4OffWhite.opacity(0.84))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(width: 260, alignment: .leading)
            .background(Color.m4WarmCharcoal)
        }
    }
}

struct HealthCheckResultsView: View {
    let report: HealthCheckReport?
    let isRunning: Bool
    let theme: SeasonalTheme
    var onFixPresentFilter: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if isRunning && report == nil {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Running pre-flight checks…")
                        .font(.callout)
                        .foregroundStyle(Color.m4OffWhite.opacity(0.75))
                }
                .padding(.vertical, 6)
            } else if let report {
                ForEach(report.items) { item in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: icon(for: item.status))
                            .foregroundStyle(color(for: item.status))
                            .font(.callout)
                            .padding(.top, 1)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(item.title)
                                    .font(.callout.weight(.semibold))
                                    .foregroundStyle(Color.m4OffWhite)
                                Text(item.status.rawValue)
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1)
                                    .background(color(for: item.status).opacity(0.18), in: Capsule())
                                    .foregroundStyle(color(for: item.status))
                            }
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(Color.m4OffWhite.opacity(0.72))
                            if let fix = item.fixSuggestion {
                                Text("Fix: \(fix)")
                                    .font(.caption)
                                    .foregroundStyle(item.status == .fail ? Color.m4SunsetCoral : Color.m4WarmCandlelight)
                            }
                            if item.id == "settings-ini-override", item.status == .warning, let onFixPresentFilter {
                                Button("Set present_filter = default") {
                                    onFixPresentFilter()
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                                .padding(.top, 2)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .background(Color.m4WarmCharcoal.opacity(0.65), in: RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius))
                    .overlay(
                        RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius)
                            .stroke(color(for: item.status).opacity(item.status == .pass ? 0.35 : 0.65), lineWidth: 1)
                    )
                }
            } else {
                Text("No health check has run yet.")
                    .font(.caption)
                    .foregroundStyle(Color.m4OffWhite.opacity(0.6))
            }
        }
    }

    private func icon(for status: HealthCheckStatus) -> String {
        switch status {
        case .pass: "checkmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .fail: "xmark.octagon.fill"
        }
    }

    private func color(for status: HealthCheckStatus) -> Color {
        switch status {
        case .pass: theme.accentToken.color
        case .warning: Color.m4WarmCandlelight
        case .fail: Color.m4SunsetCoral
        }
    }
}

struct HealthCheckSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let theme = state.activeSeasonalTheme

        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Pre-Flight Health Check")
                        .font(.title2.bold())
                        .foregroundStyle(Color.m4OffWhite)
                    Text("Verifies your game executable, backend runner, flag guardrails, and backup folder.")
                        .font(.callout)
                        .foregroundStyle(Color.m4OffWhite.opacity(0.68))
                }
                Spacer()
                if let report = state.healthCheckReport {
                    Text(report.overallStatus.rawValue)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(statusColor(report.overallStatus, theme: theme).opacity(0.2), in: Capsule())
                        .foregroundStyle(statusColor(report.overallStatus, theme: theme))
                }
            }

            HealthCheckResultsView(
                report: state.healthCheckReport,
                isRunning: state.isRunningHealthCheck,
                theme: theme,
                onFixPresentFilter: { state.clearPresentFilterOverrideInSettingsIni() }
            )

            HStack {
                if let checked = state.healthCheckReport?.checkedAt {
                    Text("Checked \(checked.formatted(date: .omitted, time: .standard))")
                        .font(.caption2)
                        .foregroundStyle(Color.m4OffWhite.opacity(0.5))
                }
                Spacer()
                Button("Re-run Check") {
                    state.runHealthCheck(showSheet: false)
                }
                .disabled(state.isRunningHealthCheck)
                Button("Close") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.m4SunsetCoral)
            }
        }
        .padding(20)
        .frame(width: 540)
        .background(Color.m4MidnightTeal)
        .task {
            if state.healthCheckReport == nil {
                state.runHealthCheck(showSheet: false)
            }
        }
    }

    private func statusColor(_ status: HealthCheckStatus, theme: SeasonalTheme) -> Color {
        switch status {
        case .pass: theme.accentToken.color
        case .warning: Color.m4WarmCandlelight
        case .fail: Color.m4SunsetCoral
        }
    }
}
