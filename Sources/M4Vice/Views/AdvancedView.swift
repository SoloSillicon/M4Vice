import M4ViceCore
import SwiftUI

struct AdvancedView: View {
    @Environment(AppState.self) private var state
    @State private var showBlockedFlags = false

    var body: some View {
        @Bindable var bindable = state
        let theme = state.activeSeasonalTheme

        ScrollView {
            VStack(alignment: .leading, spacing: M4ViceMetrics.sectionSpacing) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Advanced Settings & Guardrails")
                        .font(.largeTitle.bold())
                        .foregroundStyle(Color.m4OffWhite)
                    Text("Tested on Apple M4 (16 GB) with adaptive presets and guardrails for other Apple Silicon Macs.")
                        .font(.callout)
                        .foregroundStyle(Color.m4OffWhite.opacity(0.65))
                }

                // MARK: - Group 1: Compatibility
                groupHeader("Compatibility", systemImage: "cpu", theme: theme)

                GroupBox("WinMac Backend Selector (Side-by-Side)") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Picker("Active Backend", selection: Binding(
                                get: { state.config.winMacRepoPath },
                                set: { state.selectBackend($0) }
                            )) {
                                ForEach(state.availableBackends) { backend in
                                    Text("\(backend.name) — \(PathDisplayFormatter.displayPath(backend.path))").tag(backend.path)
                                }
                            }
                            Button("Add Folder…") {
                                state.addBackendFolder()
                            }
                        }
                        Text("Commit/tag: \(state.discovery.winMacCommit) · \(state.discovery.supportedFlags.count) verified flags · Saves source: \(state.discovery.usesUpstreamSharedSaves ? "~/Library/Application Support/WinMac/Saves" : "Wine prefix data/7952987A/saves")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(6)
                }

                GroupBox("Optional Integrations & Setup") {
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Enable BetterDisplay CLI Integration (optional)", isOn: Binding(
                            get: { state.enableBetterDisplayIntegration },
                            set: { state.setBetterDisplayIntegration($0) }
                        ))

                        HStack {
                            Text("Hardware: \(state.macProfile.badgeText)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Open Setup Checklist…") {
                                state.showingSetupSheet = true
                            }
                            .controlSize(.small)
                        }
                    }
                    .padding(6)
                }

                GroupBox("Verified Local Paths (Read-Only WinMac)") {
                    VStack(alignment: .leading, spacing: 6) {
                        pathRow("WinMac Repo", state.config.winMacRepoPath, ok: state.discovery.playLoggedExists)
                        pathRow("Game Exe", state.config.gameExePath, ok: state.discovery.gameExeExists)
                        pathRow("Saves Folder", state.config.savesPath, ok: state.discovery.savesExists)
                        pathRow("settings.ini", state.config.settingsIniPath, ok: state.discovery.settingsIniExists)
                        pathRow("BetterDisplay", DiscoveredCapabilities.betterDisplayCLIPath, ok: state.discovery.betterDisplayInstalled)
                    }
                    .padding(6)
                }

                GroupBox("Updates") {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 8) {
                                Text("M4Vice v\(state.currentAppVersion)")
                                    .font(.callout.weight(.semibold))
                                    .foregroundStyle(Color.m4OffWhite)
                                Text(state.updateStatus.summaryText)
                                    .font(.caption)
                                    .foregroundStyle(updateStatusColor(theme: theme))
                            }
                            Text(lastCheckedText)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if case .updateAvailable(_, _) = state.updateStatus {
                            Button("Open Release") {
                                state.openAvailableUpdateURL()
                            }
                            .controlSize(.small)
                        }
                        Button {
                            state.checkForUpdatesManually()
                        } label: {
                            if state.isCheckingForUpdates {
                                HStack(spacing: 5) {
                                    ProgressView().controlSize(.small)
                                    Text("Checking…")
                                }
                            } else {
                                Text("Check for Updates")
                            }
                        }
                        .controlSize(.small)
                        .disabled(state.isCheckingForUpdates)
                    }
                    .padding(6)
                }

                // MARK: - Group 2: Flags
                groupHeader("Flags", systemImage: "flag", theme: theme)

                GroupBox("Experimental Controls (OFF by default)") {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle("Unlock Experimental / High-Load Flags", isOn: $bindable.config.allowExperimentalFlags)
                            .onChange(of: state.config.allowExperimentalFlags) { _, _ in state.saveConfig() }

                        Group {
                            Picker("Console Profile (WINMAC_CONSOLE)", selection: $bindable.config.consoleProfile) {
                                ForEach(ConsoleProfile.allCases) { p in
                                    Text(p.label).tag(p)
                                }
                            }
                            .onChange(of: state.config.consoleProfile) { _, _ in state.markCustom() }

                            Picker("Lighting / Rays (RAYS)", selection: $bindable.config.raysMode) {
                                ForEach(RaysMode.allCases) { r in
                                    Text(r.label).tag(r)
                                }
                            }
                            .onChange(of: state.config.raysMode) { _, _ in state.markCustom() }
                        }
                        .disabled(!state.config.allowExperimentalFlags)

                        Text("When the unlock toggle is OFF, M4Vice strictly enforces WINMAC_CONSOLE=series-s and RAYS=0.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(6)
                }

                GroupBox("Fork & Local Patch Options") {
                    VStack(alignment: .leading, spacing: 12) {
                        if state.discovery.supports("WINMAC_SKIP_COMPUTE_HASHES") {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("WINMAC_SKIP_COMPUTE_HASHES (comma-separated shader hash prefixes)")
                                    .font(.callout)
                                TextField("e.g. a1b2c3d4, e5f67890", text: $bindable.config.skipComputeHashes)
                                    .font(.caption.monospaced())
                                    .textFieldStyle(.roundedBorder)
                                    .onChange(of: state.config.skipComputeHashes) { _, _ in state.markCustom() }
                            }
                        }

                        if state.discovery.supports("PIXELRUSH_SHADER_STATUS") {
                            Toggle("Enable PIXELRUSH_SHADER_STATUS=1 (recommended for ~1s live FPS & shader queue telemetry)", isOn: $bindable.config.enableShaderStatus)
                                .onChange(of: state.config.enableShaderStatus) { _, _ in state.saveConfig() }
                        }

                        if state.discovery.supports("PIXELRUSH_BINARY_ARCHIVE") {
                            Toggle("Enable PIXELRUSH_BINARY_ARCHIVE=1 (OFF by default — avoids mesh archive lock hangs)", isOn: $bindable.config.enableBinaryArchive)
                                .onChange(of: state.config.enableBinaryArchive) { _, _ in state.saveConfig() }
                        }

                        if state.discovery.supports("WINMAC_METAL_CANONICAL_SPANS") {
                            Toggle("Canonical Spans (Experimental — can cause black squares on water)", isOn: $bindable.config.upstreamCanonicalSpans)
                                .disabled(!state.config.allowExperimentalFlags)
                                .onChange(of: state.config.upstreamCanonicalSpans) { _, _ in state.markCustom() }
                        }
                    }
                    .padding(6)
                }

                let unavailableItems = DiscoveredCapabilities.unavailableFlags(
                    supportedFlags: state.discovery.supportedFlags,
                    commitLabel: state.discovery.winMacCommit
                )
                let blockedCount = unavailableItems.filter(\.isHardBlocked).count
                let unavailableCount = unavailableItems.count - blockedCount

                GroupBox("Blocked & Unavailable Flags (\(state.discovery.winMacCommit))") {
                    DisclosureGroup(
                        "\(blockedCount) blocked · \(unavailableCount) unavailable on this build",
                        isExpanded: $showBlockedFlags
                    ) {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(unavailableItems) { item in
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: item.isHardBlocked ? "xmark.octagon.fill" : "exclamationmark.circle")
                                        .foregroundStyle(item.isHardBlocked ? .red : .secondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.name)
                                            .font(.caption.monospaced().bold())
                                        Text(item.reason)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(item.category)
                                        .font(.caption2)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background((item.isHardBlocked ? Color.red : Color.secondary).opacity(0.2), in: Capsule())
                                }
                                .padding(.vertical, 2)
                            }
                        }
                        .padding(.top, 8)
                    }
                    .font(.callout.weight(.medium))
                    .padding(6)
                }
            }
            .padding(M4ViceMetrics.pagePadding)
        }
        // MARK: - Group 3: Appearance (Pinned bottom-left)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Divider().overlay(theme.borderToken.color.opacity(0.6))
                HStack(alignment: .center, spacing: 14) {
                    Label("Appearance", systemImage: "paintpalette")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.accentToken.color)
                        .lineLimit(1)

                    Picker("Seasonal Theme", selection: Binding(
                        get: { state.seasonalThemePreference },
                        set: { state.setSeasonalThemePreference($0) }
                    )) {
                        ForEach(SeasonalThemePreference.allCases) { pref in
                            Text(pref.label).tag(pref)
                        }
                    }
                    .frame(maxWidth: 250)

                    Picker("Snowfall", selection: Binding(
                        get: { state.snowfallMode },
                        set: { state.setSnowfallMode($0) }
                    )) {
                        ForEach(SnowfallMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .frame(maxWidth: 150)
                    .help("Off by default; auto-disabled under Reduce Motion or Low Power Mode.")

                    Spacer()
                }
                .padding(.horizontal, M4ViceMetrics.pagePadding)
                .padding(.vertical, 10)
            }
            .background(Color.m4WarmCharcoal.opacity(0.96))
        }
    }

    private var lastCheckedText: String {
        guard let date = state.lastUpdateCheckDate else {
            return "Last checked: Never (checks silently once every 24 hours on launch)"
        }
        return "Last checked: \(date.formatted(date: .abbreviated, time: .shortened))"
    }

    private func updateStatusColor(theme: SeasonalTheme) -> Color {
        switch state.updateStatus {
        case .updateAvailable: theme.accentToken.color
        case .upToDate: Color.m4OffWhite.opacity(0.75)
        case .unavailable: Color.m4WarmCandlelight
        case .idle, .checking: Color.m4OffWhite.opacity(0.55)
        }
    }

    private func groupHeader(_ title: String, systemImage: String, theme: SeasonalTheme) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .foregroundStyle(theme.accentToken.color)
            .textCase(.uppercase)
            .padding(.top, 4)
    }

    private func pathRow(_ label: String, _ path: String, ok: Bool) -> some View {
        HStack {
            Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(ok ? Color.m4OffWhite.opacity(0.8) : Color.m4SunsetCoral)
            Text(label)
                .font(.caption.bold())
                .frame(width: 96, alignment: .leading)
            Text(PathDisplayFormatter.displayPath(path))
                .font(.caption.monospaced())
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
}
