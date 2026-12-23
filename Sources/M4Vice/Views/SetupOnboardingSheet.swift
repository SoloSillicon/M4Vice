import M4ViceCore
import SwiftUI

struct SetupOnboardingSheet: View {
    enum SetupStep: Int, CaseIterable, Identifiable {
        case hardwareMatch = 0
        case pathsAndBackend = 1
        case safetyCheck = 2

        var id: Int { rawValue }

        var title: String {
            switch self {
            case .hardwareMatch: "Hardware Match"
            case .pathsAndBackend: "Paths & Backend"
            case .safetyCheck: "Safety Check"
            }
        }

        var systemImage: String {
            switch self {
            case .hardwareMatch: "cpu"
            case .pathsAndBackend: "folder.badge.gearshape"
            case .safetyCheck: "checkmark.shield"
            }
        }
    }

    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss
    @State private var currentStep: SetupStep = .hardwareMatch

    var body: some View {
        let theme = state.activeSeasonalTheme

        VStack(alignment: .leading, spacing: 18) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("M4Vice Setup")
                        .font(.title2.bold())
                        .foregroundStyle(Color.m4OffWhite)
                    Text("A quick 3-step check to match your Mac, verify paths, and protect your saves.")
                        .font(.callout)
                        .foregroundStyle(Color.m4OffWhite.opacity(0.68))
                }
                Spacer()
                Button("Close") {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }

            // Step indicator bar
            HStack(spacing: 10) {
                ForEach(SetupStep.allCases) { step in
                    let isActive = step == currentStep
                    let isDone = step.rawValue < currentStep.rawValue
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            currentStep = step
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: isDone ? "checkmark.circle.fill" : step.systemImage)
                                .font(.caption)
                                .foregroundStyle(isActive || isDone ? theme.accentToken.color : Color.m4OffWhite.opacity(0.45))
                            Text("\(step.rawValue + 1). \(step.title)")
                                .font(.caption.weight(isActive ? .semibold : .regular))
                                .foregroundStyle(isActive ? Color.m4OffWhite : Color.m4OffWhite.opacity(0.6))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                        .background(
                            (isActive ? Color.m4CoastalSlate.opacity(0.9) : Color.m4WarmCharcoal.opacity(0.6)),
                            in: RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius)
                                .stroke(isActive ? theme.accentToken.color.opacity(0.75) : theme.borderToken.color.opacity(0.45), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Step content
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch currentStep {
                    case .hardwareMatch:
                        hardwareMatchStep(theme: theme)
                    case .pathsAndBackend:
                        pathsAndBackendStep(theme: theme)
                    case .safetyCheck:
                        safetyCheckStep(theme: theme)
                    }
                }
                .padding(.vertical, 2)
            }

            // Footer navigation
            HStack {
                if currentStep != .hardwareMatch {
                    Button("Back") {
                        if let prev = SetupStep(rawValue: currentStep.rawValue - 1) {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                currentStep = prev
                            }
                        }
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()

                if currentStep != .safetyCheck {
                    Button("Next") {
                        if let next = SetupStep(rawValue: currentStep.rawValue + 1) {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                currentStep = next
                            }
                            if next == .pathsAndBackend {
                                state.runHealthCheck(showSheet: false)
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.m4SunsetCoral)
                } else {
                    Button("Finish Setup") {
                        state.completeSetup()
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.m4SunsetCoral)
                }
            }
        }
        .padding(22)
        .frame(width: 660, height: 560)
        .background(Color.m4MidnightTeal)
        .task {
            if !state.hasCompletedSetup {
                state.selectPreset(state.macProfile.recommendedPreset)
            }
            state.runHealthCheck(showSheet: false)
        }
    }

    // MARK: - Step 1: Hardware Match

    private func hardwareMatchStep(theme: SeasonalTheme) -> some View {
        let profile = state.macProfile

        return VStack(alignment: .leading, spacing: 14) {
            setupSection("Detected Mac Hardware", theme: theme) {
                HStack(spacing: 12) {
                    Image(systemName: profile.hasLimitedMemoryHeadroom ? "exclamationmark.triangle" : "laptopcomputer")
                        .font(.title2)
                        .foregroundStyle(profile.hasLimitedMemoryHeadroom ? Color.m4WarmCandlelight : theme.accentToken.color)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(profile.badgeText)
                            .font(.headline)
                            .foregroundStyle(Color.m4OffWhite)
                        if let physical = profile.physicalCores, let logical = profile.logicalCores {
                            Text("\(physical) physical / \(logical) logical cores\(profile.isTranslated ? " · Rosetta translated" : "")")
                                .font(.caption)
                                .foregroundStyle(Color.m4OffWhite.opacity(0.62))
                        }
                    }
                    Spacer()
                    Text("Recommended: \(profile.recommendedPreset.displayName)")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(theme.accentToken.color.opacity(0.18), in: Capsule())
                        .foregroundStyle(theme.accentToken.color)
                }
                Text(profile.reason)
                    .font(.caption)
                    .foregroundStyle(Color.m4OffWhite.opacity(0.75))
            }

            setupSection("Starting Preset (Pre-selected for This Mac)", theme: theme) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(PresetID.officialPresets, id: \.self) { id in
                        let selected = state.config.preset == id
                        Button {
                            state.selectPreset(id)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(id.displayName)
                                        .font(.callout.weight(selected ? .semibold : .regular))
                                        .foregroundStyle(Color.m4OffWhite)
                                    Text(id.compactSubtitle)
                                        .font(.caption2)
                                        .foregroundStyle(Color.m4OffWhite.opacity(0.6))
                                }
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(theme.accentToken.color)
                                }
                            }
                            .padding(11)
                            .m4Card(theme: theme, highlighted: selected)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Step 2: Paths & Backend (with inline Health Check)

    private func pathsAndBackendStep(theme: SeasonalTheme) -> some View {
        let checklist = state.onboardingChecklist

        return VStack(alignment: .leading, spacing: 14) {
            setupSection("Game Executable & WinMac Backend", theme: theme) {
                HStack(spacing: 10) {
                    Image(systemName: checklist.executableConfigured ? "checkmark.circle.fill" : "circle.dashed")
                        .foregroundStyle(checklist.executableConfigured ? theme.accentToken.color : Color.m4SunsetCoral)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Game Executable")
                            .font(.callout.weight(.medium))
                            .foregroundStyle(Color.m4OffWhite)
                        Text(PathDisplayFormatter.displayPath(state.config.gameExePath))
                            .font(.caption2.monospaced())
                            .foregroundStyle(Color.m4OffWhite.opacity(0.55))
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Spacer()
                    Button("Locate .exe…") {
                        state.chooseGameExecutable()
                        state.runHealthCheck(showSheet: false)
                    }
                    .controlSize(.small)
                }

                Divider().opacity(0.25)

                HStack(spacing: 10) {
                    Image(systemName: checklist.backendConfigured ? "checkmark.circle.fill" : "circle.dashed")
                        .foregroundStyle(checklist.backendConfigured ? theme.accentToken.color : Color.m4SunsetCoral)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("WinMac Backend")
                            .font(.callout.weight(.medium))
                            .foregroundStyle(Color.m4OffWhite)
                        Text("\(URL(fileURLWithPath: state.config.winMacRepoPath).lastPathComponent) · \(state.discovery.winMacCommit)")
                            .font(.caption2.monospaced())
                            .foregroundStyle(Color.m4OffWhite.opacity(0.55))
                    }
                    Spacer()
                    Menu("Switch Backend") {
                        ForEach(state.availableBackends) { backend in
                            Button(backend.name) {
                                state.selectBackend(backend.path)
                                state.runHealthCheck(showSheet: false)
                            }
                        }
                        Divider()
                        Button("Add Folder…") {
                            state.addBackendFolder()
                            state.runHealthCheck(showSheet: false)
                        }
                    }
                    .controlSize(.small)
                    .frame(width: 130)
                }
            }

            setupSection("Inline Health Check", theme: theme) {
                HealthCheckResultsView(
                    report: state.healthCheckReport,
                    isRunning: state.isRunningHealthCheck,
                    theme: theme,
                    onFixPresentFilter: { state.clearPresentFilterOverrideInSettingsIni() }
                )
                HStack {
                    Spacer()
                    Button("Re-run Check") {
                        state.runHealthCheck(showSheet: false)
                    }
                    .controlSize(.small)
                    .disabled(state.isRunningHealthCheck)
                }
            }
        }
    }

    // MARK: - Step 3: Safety Check

    private func safetyCheckStep(theme: SeasonalTheme) -> some View {
        @Bindable var bindable = state
        let checklist = state.onboardingChecklist

        return VStack(alignment: .leading, spacing: 14) {
            setupSection("Automatic Save Backups", theme: theme) {
                HStack(spacing: 10) {
                    Image(systemName: checklist.backupFolderReady ? "checkmark.circle.fill" : "circle.dashed")
                        .foregroundStyle(checklist.backupFolderReady ? theme.accentToken.color : Color.m4SunsetCoral)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(checklist.backupFolderReady ? "Backup folder is ready" : "Backup folder not initialized yet")
                            .font(.callout.weight(.medium))
                            .foregroundStyle(Color.m4OffWhite)
                        Text(PathDisplayFormatter.displayPath(SaveBackupManager.backupFolderURL.path))
                            .font(.caption2.monospaced())
                            .foregroundStyle(Color.m4OffWhite.opacity(0.55))
                    }
                    Spacer()
                    Button(checklist.backupFolderReady ? "Open Folder" : "Initialize") {
                        if checklist.backupFolderReady {
                            state.openBackupsFolder()
                        } else {
                            state.initializeBackupFolder()
                            state.runHealthCheck(showSheet: false)
                        }
                    }
                    .controlSize(.small)
                }

                Divider().opacity(0.25)

                Toggle(isOn: $bindable.config.autoBackupBeforeLaunch) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto-Backup Saves Before Launch")
                            .font(.callout)
                            .foregroundStyle(Color.m4OffWhite)
                        Text("Zips saves to ~/Documents/M4Vice-Backups/ (keeps last \(SaveBackupManager.maxAutoBackups) auto-backups).")
                            .font(.caption)
                            .foregroundStyle(Color.m4OffWhite.opacity(0.62))
                    }
                }
                .onChange(of: state.config.autoBackupBeforeLaunch) { _, _ in state.saveConfig() }
            }

            setupSection("Optional Preferences", theme: theme) {
                Toggle(isOn: Binding(
                    get: { state.enableBetterDisplayIntegration },
                    set: { state.setBetterDisplayIntegration($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("BetterDisplay Integration")
                            .font(.callout)
                            .foregroundStyle(Color.m4OffWhite)
                        Text(state.discovery.betterDisplayInstalled
                             ? "Optional 16:9 display mode switching & restore via CLI."
                             : "Optional — BetterDisplay CLI not detected. Never blocks launch.")
                            .font(.caption)
                            .foregroundStyle(Color.m4OffWhite.opacity(0.62))
                    }
                }

                Divider().opacity(0.2)

                Toggle(isOn: Binding(
                    get: { state.config.enableShaderStatus },
                    set: { newVal in
                        state.config.enableShaderStatus = newVal
                        state.config.hitchMS = newVal ? 100 : 0
                        state.saveConfig()
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Extra Telemetry & Hitch Logging")
                            .font(.callout)
                            .foregroundStyle(Color.m4OffWhite)
                        Text("Logs ~1 s FPS/shader samples and >100 ms hitches to bench-logs.")
                            .font(.caption)
                            .foregroundStyle(Color.m4OffWhite.opacity(0.62))
                    }
                }

                Divider().opacity(0.2)

                HStack {
                    Text("Click Finish Setup to save your preferences and mark setup complete.")
                        .font(.caption)
                        .foregroundStyle(Color.m4OffWhite.opacity(0.65))
                    Spacer()
                }
            }
        }
    }

    private func setupSection<Content: View>(_ title: String, theme: SeasonalTheme, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.accentToken.color)
                .textCase(.uppercase)
            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .m4Card(theme: theme)
        }
    }
}
