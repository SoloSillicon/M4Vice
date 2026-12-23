import M4ViceCore
import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var state
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var bindable = state

        let theme = state.activeSeasonalTheme

        NavigationSplitView {
            List(AppState.SidebarTab.allCases, selection: $bindable.selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.systemImage)
                    .tag(tab)
            }
            .scrollContentBackground(.hidden)
            .background(Color.m4WarmCharcoal)
            .navigationSplitViewColumnWidth(min: 215, ideal: 230, max: 270)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Divider().overlay(theme.borderToken.color.opacity(0.6))
                    HStack(spacing: 7) {
                        Circle()
                            .fill(state.isGameRunning ? theme.accentToken.color : Color.m4OffWhite.opacity(0.4))
                            .frame(width: 7, height: 7)
                            .fixedSize()
                        Text(state.isGameRunning ? "Running · \(state.macProfile.badgeText)" : state.macProfile.badgeText)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.m4OffWhite.opacity(0.88))
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    if case .updateAvailable(let version, _) = state.updateStatus {
                        Button {
                            state.openAvailableUpdateURL()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.down.circle.fill")
                                    .font(.system(size: 11))
                                Text("Update \(version)")
                                    .font(.system(size: 11, weight: .semibold))
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .foregroundStyle(Color.m4MidnightTeal)
                            .background(theme.accentToken.color, in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                        .help("Open release \(version) on GitHub")
                    }
                    HStack(spacing: 8) {
                        Text(state.discovery.winMacCommit)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(Color.m4OffWhite.opacity(0.58))
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Spacer(minLength: 6)
                        Button("Setup") {
                            state.showingSetupSheet = true
                        }
                        .buttonStyle(.borderless)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(theme.accentToken.color)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.m4WarmCharcoal)
            }
        } detail: {
            VStack(spacing: 0) {
                if let banner = state.statusBanner {
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundStyle(theme.accentToken.color)
                        Text(banner)
                            .font(.callout)
                            .foregroundStyle(Color.m4OffWhite)
                        Spacer()
                        Button("Dismiss") { state.statusBanner = nil }
                            .buttonStyle(.borderless)
                            .font(.caption)
                            .foregroundStyle(Color.m4OffWhite.opacity(0.7))
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(Color.m4CoastalSlate.opacity(0.85))
                    Divider().overlay(theme.borderToken.color.opacity(0.5))
                }

                Group {
                    switch state.selectedTab {
                    case .dashboard: DashboardView()
                    case .graphics: GraphicsPresetsView()
                    case .benchmarks: BenchmarkLogsView()
                    case .backups: BackupsView()
                    case .advanced: AdvancedView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.m4MidnightTeal)
            .overlay(alignment: .top) {
                HolidaySnowfallOverlay(
                    isActive: SnowfallMode.isActive(
                        mode: state.snowfallMode,
                        theme: state.activeSeasonalTheme,
                        reduceMotion: reduceMotion,
                        lowPowerMode: state.memory.isLowPowerMode
                    )
                )
            }
        }
        .sheet(isPresented: $bindable.showingSetupSheet, onDismiss: {
            if state.onboardingChecklist.isReadyToLaunch && !state.hasCompletedSetup {
                state.completeSetup()
            }
        }) {
            SetupOnboardingSheet()
        }
        .sheet(isPresented: $bindable.showingDryRunSheet) {
            if let plan = state.dryRunPlan {
                DryRunSheet(plan: plan)
            }
        }
        .sheet(isPresented: $bindable.showingHealthCheckSheet) {
            HealthCheckSheet()
        }
        .sheet(isPresented: $bindable.showingHeavyAppsSheet) {
            HeavyAppsSheet()
        }
        .sheet(isPresented: $bindable.showingForceStopSheet) {
            ForceStopSheet()
        }
        .alert("M4Vice", isPresented: Binding(
            get: { state.alertMessage != nil },
            set: { if !$0 { state.alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) { state.alertMessage = nil }
        } message: {
            Text(state.alertMessage ?? "")
        }
    }
}
