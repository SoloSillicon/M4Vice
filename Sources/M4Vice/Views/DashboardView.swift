import M4ViceCore
import SwiftUI

struct DashboardView: View {
    @Environment(AppState.self) private var state
    @State private var showLabPresets = false
    @State private var showUtilities = false
    @State private var hoveredPreset: PresetID?
    @State private var confirmResetSafeDefaults = false

    var body: some View {
        let theme = state.activeSeasonalTheme

        ScrollView {
            VStack(alignment: .leading, spacing: M4ViceMetrics.sectionSpacing) {
                headerBar(theme: theme)
                primaryStatusRow(theme: theme)
                compactMemoryStrip(theme: theme)
                if state.isGameRunning || state.liveMetrics.realFPS != nil {
                    liveMetricsCard(theme: theme)
                }
                m4RecommendedSection(theme: theme)
                officialPresetsSection(theme: theme)
                quickActionsStrip(theme: theme)
                if showLabPresets {
                    labPresetsDisclosure(theme: theme)
                }
                if showUtilities {
                    utilitiesDisclosure(theme: theme)
                }
            }
            .padding(M4ViceMetrics.pagePadding)
        }
        .confirmationDialog(
            "Reset to Safe Defaults?",
            isPresented: $confirmResetSafeDefaults,
            titleVisibility: .visible
        ) {
            Button("Reset to \(state.macProfile.recommendedPreset.displayName)", role: .destructive) {
                state.resetToSafeDefaults()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This resets graphics sliders and flags back to \(state.macProfile.recommendedPreset.displayName), the verified recommended preset for this Mac. Your backups in ~/Documents/M4Vice-Backups/ and game saves will not be touched.")
        }
    }

    // MARK: - Hero Header

    private func headerBar(theme: SeasonalTheme) -> some View {
        ZStack(alignment: .leading) {
            heroBackdrop

            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("M4Vice")
                        .font(.largeTitle.bold())
                        .foregroundStyle(Color.m4OffWhite)
                    Text("\(state.macProfile.badgeText) · \(state.config.preset.displayName) · \(state.config.resolutionSummary)")
                        .font(.callout)
                        .foregroundStyle(Color.m4OffWhite.opacity(0.84))
                }
                Spacer()
                Button {
                    state.runHealthCheck(showSheet: true)
                } label: {
                    Label("Health Check", systemImage: "checkmark.shield")
                }
                .buttonStyle(.bordered)
                .help("Runs pre-flight checks on your game executable, backend runner, flag guardrails, and backup folder.")
                HStack(spacing: 6) {
                    Button {
                        state.openDryRunSheet()
                    } label: {
                        Label("Dry Run", systemImage: "terminal")
                    }
                    .buttonStyle(.bordered)
                    .help(M4ViceHelpCopy.dryRunBody)
                    InfoPopoverButton(title: M4ViceHelpCopy.dryRunTitle, message: M4ViceHelpCopy.dryRunBody)
                }
                Button {
                    state.launchGame(writeReceipt: true)
                } label: {
                    Label(state.isGameRunning ? "Running…" : "Launch GTA VI", systemImage: "play.fill")
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.m4SunsetCoral)
                .controlSize(.large)
                .disabled(state.isGameRunning || !state.onboardingChecklist.isReadyToLaunch)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 24)
        }
        .clipShape(RoundedRectangle(cornerRadius: M4ViceMetrics.cardRadius))
        .overlay(
            RoundedRectangle(cornerRadius: M4ViceMetrics.cardRadius)
                .stroke(theme.borderToken.color.opacity(0.75), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var heroBackdrop: some View {
        if let url = Bundle.main.url(forResource: "hero-banner", withExtension: "png"),
           let nsImage = NSImage(contentsOf: url) {
            Image(nsImage: nsImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(maxWidth: .infinity, minHeight: 118, maxHeight: 118)
                .clipped()
                .overlay(
                    LinearGradient(
                        colors: [
                            Color.m4MidnightTeal.opacity(0.92),
                            Color.m4MidnightTeal.opacity(0.68),
                            Color.m4CoastalSlate.opacity(0.42)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        } else {
            LinearGradient(
                colors: [Color.m4MidnightTeal, Color.m4CoastalSlate, Color.m4SunsetCoral.opacity(0.24)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(maxWidth: .infinity, minHeight: 118, maxHeight: 118)
        }
    }

    // MARK: - Executable & Backend

    private func primaryStatusRow(theme: SeasonalTheme) -> some View {
        let exeReady = state.discovery.gameExeExists
        let backendReady = state.discovery.playLoggedExists

        return HStack(spacing: 12) {
            // Game Executable Picker
            HStack(spacing: 10) {
                Image(systemName: exeReady ? "checkmark.circle.fill" : "circle.dashed")
                    .foregroundStyle(exeReady ? theme.accentToken.color : Color.m4SunsetCoral)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Game Executable")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.m4OffWhite.opacity(0.58))
                    Text(exeReady ? PathDisplayFormatter.displayPath(state.config.gameExePath) : "Not configured")
                        .font(.caption.monospaced())
                        .foregroundStyle(Color.m4OffWhite)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer(minLength: 6)
                Button("Choose…") { state.chooseGameExecutable() }
                    .controlSize(.small)
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .m4Card(theme: theme)

            // Active Backend Status & Switcher
            HStack(spacing: 10) {
                Image(systemName: backendReady ? "checkmark.circle.fill" : "circle.dashed")
                    .foregroundStyle(backendReady ? theme.accentToken.color : Color.m4SunsetCoral)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Active Backend")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.m4OffWhite.opacity(0.58))
                    if backendReady {
                        Text("\(URL(fileURLWithPath: state.config.winMacRepoPath).lastPathComponent) · \(state.discovery.winMacCommit)")
                            .font(.caption.monospaced())
                            .foregroundStyle(Color.m4OffWhite)
                            .lineLimit(1)
                    } else {
                        Text("Not configured")
                            .font(.caption)
                            .foregroundStyle(Color.m4SunsetCoral)
                    }
                }
                Spacer(minLength: 6)
                Menu("Switch") {
                    ForEach(state.availableBackends) { backend in
                        Button(backend.name) { state.selectBackend(backend.path) }
                    }
                    Divider()
                    Button("Add Folder…") { state.addBackendFolder() }
                }
                .controlSize(.small)
                .frame(width: 82)
                Button { state.refreshAll() } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .controlSize(.small)
                .help("Refresh backend status & memory")
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .m4Card(theme: theme)
        }
    }

    // MARK: - Always-Visible Compact Unified Memory & Thermals Strip

    private func compactMemoryStrip(theme: SeasonalTheme) -> some View {
        let mem = state.memory
        let risk = mem.isOverIdleRiskThreshold
        let swapLevel = SwapBadgeLevel.evaluate(swapUsedGB: mem.swapUsedGB, thermalState: mem.thermalStateLabel)
        let swapTint: Color = switch swapLevel {
        case .normal: theme.borderToken.color
        case .elevated: Color.m4WarmCandlelight
        case .warning: Color.m4SunsetCoral
        }
        let swapTextColor: Color = switch swapLevel {
        case .normal: Color.m4OffWhite.opacity(0.86)
        case .elevated: Color.m4WarmCandlelight
        case .warning: Color.m4SunsetCoral
        }
        let thermalSevere = mem.thermalStateLabel.lowercased() == "serious" || mem.thermalStateLabel.lowercased() == "critical"

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Label("Memory", systemImage: "memorychip")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.m4OffWhite.opacity(0.75))

                stripMetric("Used", String(format: "%.1f / %.0f GB", mem.usedGB, mem.totalGB), highlight: risk)
                stripMetric("Wired", String(format: "%.1f GB", mem.wiredGB))
                stripMetric("Compressed", String(format: "%.1f GB", mem.compressedGB))

                Spacer()

                HStack(spacing: 4) {
                    Text(String(format: "Swap %.2f GB", mem.swapUsedGB))
                        .font(.caption2.monospacedDigit().weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(swapTint.opacity(swapLevel == .normal ? 0.25 : 0.16), in: Capsule())
                        .overlay(Capsule().stroke(swapTint.opacity(swapLevel == .normal ? 0.7 : 0.85), lineWidth: 1))
                        .foregroundStyle(swapTextColor)
                        .help(M4ViceHelpCopy.swapBody)
                    InfoPopoverButton(title: M4ViceHelpCopy.swapTitle, message: M4ViceHelpCopy.swapBody)
                }

                Text("Thermal: \(mem.thermalStateLabel)")
                    .font(.caption2.weight(.medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.m4WarmCharcoal.opacity(0.8), in: Capsule())
                    .overlay(Capsule().stroke((thermalSevere ? Color.m4SunsetCoral : theme.borderToken.color).opacity(0.75), lineWidth: 1))
                    .foregroundStyle(thermalSevere ? Color.m4SunsetCoral : Color.m4OffWhite.opacity(0.82))

                if risk {
                    Button("Free RAM") { state.openHeavyAppsSheet() }
                        .controlSize(.small)
                        .buttonStyle(.bordered)
                }
            }

            ProgressView(value: min(mem.usedGB, mem.totalGB), total: max(mem.totalGB, 1.0))
                .tint(swapLevel == .warning || risk ? Color.m4SunsetCoral : (swapLevel == .elevated ? Color.m4WarmCandlelight : theme.accentToken.color))
                .scaleEffect(x: 1, y: 0.75, anchor: .center)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .m4Card(theme: theme, warm: true)
    }

    private func stripMetric(_ label: String, _ value: String, highlight: Bool = false) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.m4OffWhite.opacity(0.52))
            Text(value)
                .font(.caption.monospacedDigit().weight(.medium))
                .foregroundStyle(highlight ? Color.m4SunsetCoral : Color.m4OffWhite)
        }
    }

    // MARK: - Live Telemetry

    private func liveMetricsCard(theme: SeasonalTheme) -> some View {
        let m = state.liveMetrics
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Live Telemetry")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.accentToken.color)
                    .textCase(.uppercase)
                Spacer()
                Text(m.lastSource)
                    .font(.caption2.monospaced())
                    .foregroundStyle(Color.m4OffWhite.opacity(0.55))
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10)], alignment: .leading, spacing: 10) {
                metricTile("Real FPS", m.realFPS.map { String(format: "%.1f", $0) } ?? "--")
                metricTile(
                    "Est. Shown (FG)",
                    m.estimatedShownFPS.map { String(format: "%.1f", $0) } ?? "--",
                    infoTitle: M4ViceHelpCopy.estShownFGTitle,
                    infoMessage: M4ViceHelpCopy.estShownFGBody
                )
                metricTile("Frame Time", m.frameTimeMS.map { String(format: "%.1f ms", $0) } ?? "--")
                metricTile("Hitches >100 ms", "\(m.hitchCount)")
                metricTile("Shaders Left", m.shadersLeft.map(String.init) ?? "--", subtitle: m.shadersBuilt.map { "\($0) done" })
            }
        }
        .padding(14)
        .m4Card(theme: theme)
    }

    // MARK: - WinMac-M4 Recommended Presets (2-Column Grid)

    private func m4RecommendedSection(theme: SeasonalTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recommended for WinMac-M4 (54821e1)")
                    .font(.headline)
                    .foregroundStyle(Color.m4OffWhite)
                Spacer()
                Text("WINMAC_KEYMAP=auto · governor=0")
                    .font(.caption2.monospaced())
                    .foregroundStyle(Color.m4OffWhite.opacity(0.55))
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(PresetID.m4RecommendedPresets, id: \.self) { id in
                    recommendedPresetCard(id, theme: theme)
                }
            }
        }
    }

    private func recommendedPresetCard(_ id: PresetID, theme: SeasonalTheme) -> some View {
        let isSelected = state.config.preset == id
        let isHovered = hoveredPreset == id
        let cfg = LaunchConfig.preset(id)
        let badgeText = (id == .smoothCrisp) ? "Verified" : "Low Hitch"

        return Button {
            state.selectPreset(id)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(id.displayName)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color.m4OffWhite)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.callout)
                            .foregroundStyle(theme.accentToken.color)
                    }
                }
                Text(id.compactSubtitle)
                    .font(.caption2)
                    .foregroundStyle(Color.m4OffWhite.opacity(0.68))
                    .lineLimit(2)
                HStack(spacing: 6) {
                    pillTag("720p", accent: false, theme: theme)
                    pillTag(cfg.presentFilter.rawValue, accent: false, theme: theme)
                    pillTag(cfg.fixBlinkingTrees ? "cull=1" : "cull=0", accent: id == .smoothCrisp, theme: theme)
                    pillTag(String(format: "%.2f/%.2f/%.2f", cfg.drawScale, cfg.crowdDensity, cfg.trafficDensity), accent: false, theme: theme)
                    pillTag(badgeText, accent: id == .smoothCrisp, theme: theme)
                    Spacer(minLength: 0)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .m4Card(theme: theme, highlighted: isSelected)
        }
        .buttonStyle(.plain)
        .scaleEffect(isHovered ? 1.008 : 1.0)
        .animation(.easeInOut(duration: 0.16), value: isHovered)
        .animation(.easeInOut(duration: 0.18), value: isSelected)
        .onHover { hovering in
            hoveredPreset = hovering ? id : (hoveredPreset == id ? nil : hoveredPreset)
        }
    }

    // MARK: - 4 Official Presets

    private func officialPresetsSection(theme: SeasonalTheme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("Official Presets")
                    .font(.headline)
                    .foregroundStyle(Color.m4OffWhite)
                Spacer()
                Button("Reset to Safe Defaults") {
                    confirmResetSafeDefaults = true
                }
                .controlSize(.small)
                .buttonStyle(.bordered)
                .help("Resets sliders and flags to the recommended preset for this Mac without touching backups or game saves.")
                Button("Restore Baseline") { state.restoreBaseline() }
                    .controlSize(.small)
                    .buttonStyle(.bordered)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(PresetID.officialPresets, id: \.self) { id in
                    officialPresetCard(id, theme: theme)
                }
            }
        }
    }

    private func officialPresetCard(_ id: PresetID, theme: SeasonalTheme) -> some View {
        let isSelected = state.config.preset == id
        let isHovered = hoveredPreset == id
        let cfg = LaunchConfig.preset(id)
        let resPill = cfg.outputResolution == "1664x936" ? "936p" : "720p"
        let scalePill = cfg.presentFilter.rawValue

        return ZStack(alignment: .bottomTrailing) {
            Button {
                state.selectPreset(id)
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text(id.displayName)
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Color.m4OffWhite)
                        Spacer()
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.callout)
                                .foregroundStyle(theme.accentToken.color)
                        }
                    }

                    HStack(spacing: 6) {
                        pillTag(resPill, accent: false, theme: theme)
                        pillTag(scalePill, accent: false, theme: theme)
                        pillTag(id.isVerifiedReceipt ? "Verified" : "Draft", accent: id.isVerifiedReceipt, theme: theme)
                        Spacer()
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .m4Card(theme: theme, highlighted: isSelected)
            }
            .buttonStyle(.plain)

            if !id.isVerifiedReceipt {
                InfoPopoverButton(title: M4ViceHelpCopy.draftPresetTitle, message: M4ViceHelpCopy.draftPresetBody)
                    .padding(.trailing, 14)
                    .padding(.bottom, 16)
            }
        }
        .scaleEffect(isHovered ? 1.008 : 1.0)
        .animation(.easeInOut(duration: 0.16), value: isHovered)
        .animation(.easeInOut(duration: 0.18), value: isSelected)
        .onHover { hovering in
            hoveredPreset = hovering ? id : (hoveredPreset == id ? nil : hoveredPreset)
        }
    }

    private func pillTag(_ text: String, accent: Bool, theme: SeasonalTheme) -> some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(
                (accent ? theme.accentToken.color : Color.m4WarmCharcoal).opacity(accent ? 0.18 : 0.72),
                in: Capsule()
            )
            .overlay(
                Capsule().stroke(
                    (accent ? theme.accentToken.color : theme.borderToken.color).opacity(0.65),
                    lineWidth: 1
                )
            )
            .foregroundStyle(accent ? theme.accentToken.color : Color.m4OffWhite.opacity(0.75))
    }

    // MARK: - Above-the-Fold Quick Action Strip & Secondary Disclosures

    private func quickActionsStrip(theme: SeasonalTheme) -> some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    showLabPresets.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "flask")
                        .foregroundStyle(showLabPresets ? theme.accentToken.color : Color.m4OffWhite.opacity(0.7))
                    Text("Lab Presets (\(PresetID.labPresets.count))")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(Color.m4OffWhite)
                    Spacer()
                    Image(systemName: showLabPresets ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.m4OffWhite.opacity(0.55))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .m4Card(theme: theme, highlighted: showLabPresets, warm: !showLabPresets)
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    showUtilities.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "wrench.and.screwdriver")
                        .foregroundStyle(showUtilities ? theme.accentToken.color : Color.m4OffWhite.opacity(0.7))
                    Text("Receipts & Tools")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(Color.m4OffWhite)
                    Spacer()
                    Image(systemName: showUtilities ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.m4OffWhite.opacity(0.55))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .m4Card(theme: theme, highlighted: showUtilities, warm: !showUtilities)
            }
            .buttonStyle(.plain)
        }
    }

    private func labPresetsDisclosure(theme: SeasonalTheme) -> some View {
        DisclosureGroup("Lab Presets (\(PresetID.labPresets.count))", isExpanded: $showLabPresets) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(PresetID.labPresets, id: \.self) { id in
                    labPresetCard(id, theme: theme)
                }
            }
            .padding(.top, 10)
        }
        .font(.callout.weight(.medium))
        .foregroundStyle(Color.m4OffWhite.opacity(0.75))
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .m4Card(theme: theme, warm: true)
    }

    private func labPresetCard(_ id: PresetID, theme: SeasonalTheme) -> some View {
        let isSelected = state.config.preset == id
        return Button {
            state.selectPreset(id)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(id.displayName)
                        .font(.callout)
                        .foregroundStyle(Color.m4OffWhite)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.accentToken.color)
                    }
                }
                Text(id.compactSubtitle)
                    .font(.caption2)
                    .foregroundStyle(Color.m4OffWhite.opacity(0.58))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.m4CoastalSlate.opacity(isSelected ? 0.85 : 0.4),
                in: RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius)
                    .stroke(isSelected ? theme.accentToken.color.opacity(0.75) : theme.borderToken.color.opacity(0.45), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func utilitiesDisclosure(theme: SeasonalTheme) -> some View {
        @Bindable var bindable = state

        return DisclosureGroup("Receipts & Tools", isExpanded: $showUtilities) {
            VStack(alignment: .leading, spacing: 14) {
                // Run receipt notes + Baseline + Log
                VStack(alignment: .leading, spacing: 8) {
                    Text("Run Receipt Notes")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(Color.m4OffWhite)
                    HStack(spacing: 8) {
                        TextField("Scene, camera, visual observations…", text: $bindable.runNotes)
                            .textFieldStyle(.roundedBorder)
                        Button("Baseline + Log") { state.launchBaselineAndLog() }
                            .controlSize(.small)
                            .disabled(state.isGameRunning || !state.onboardingChecklist.isReadyToLaunch)
                        Button("Save Receipt") { state.writeRunReceiptNow() }
                            .controlSize(.small)
                        Button("Open Receipts") { state.openReceiptsFolder() }
                            .controlSize(.small)
                    }
                }

                // Strictly optional BetterDisplay controls
                if state.enableBetterDisplayIntegration && state.discovery.betterDisplayInstalled && state.displayError == nil {
                    Divider().opacity(0.25)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("BetterDisplay (Optional)")
                            .font(.callout.weight(.medium))
                            .foregroundStyle(Color.m4OffWhite)
                        Picker("Display Behavior", selection: $bindable.config.displaySwitchMode) {
                            ForEach(DisplaySwitchMode.allCases) { mode in Text(mode.label).tag(mode) }
                        }
                        .onChange(of: state.config.displaySwitchMode) { _, _ in state.saveConfig() }
                        if state.config.displaySwitchMode == .autoSwitch16By9 {
                            Picker("Target 16:9 Mode", selection: $bindable.config.targetDisplayModeNumber) {
                                ForEach(state.recommendedDisplayModes) { mode in Text(mode.shortLabel).tag(mode.number) }
                            }
                            .onChange(of: state.config.targetDisplayModeNumber) { _, _ in state.saveConfig() }
                        }
                        HStack(spacing: 8) {
                            Button("Restore 1512x982 (Mode 61)") { state.restoreNative1512x982() }
                                .controlSize(.small)
                            Button("Restore Pre-Launch") { state.restorePreLaunchDisplay() }
                                .controlSize(.small)
                                .disabled(state.savedPreLaunchModeNumber == nil)
                        }
                    }
                }

                Divider().opacity(0.25)

                Picker("While Playing", selection: $bindable.config.overheadMode) {
                    ForEach(LaunchOverheadMode.allCases) { mode in Text(mode.label).tag(mode) }
                }
                .onChange(of: state.config.overheadMode) { _, _ in state.saveConfig() }

                HStack(spacing: 10) {
                    Button { state.openHeavyAppsSheet() } label: {
                        Label("Heavy Background Apps", systemImage: "list.bullet.rectangle")
                    }
                    Button { state.copyDiagnosticSummary() } label: {
                        Label("Copy Diagnostic Summary", systemImage: "doc.on.clipboard")
                    }
                    Spacer()
                    Button(role: .destructive) { state.openForceStopSheet() } label: {
                        Label("Force Stop Stuck Game/Wine", systemImage: "stop.circle")
                    }
                }
                .controlSize(.small)
            }
            .padding(.top, 10)
        }
        .font(.callout.weight(.medium))
        .foregroundStyle(Color.m4OffWhite.opacity(0.75))
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .m4Card(theme: theme, warm: true)
    }

    private func metricTile(
        _ title: String,
        _ value: String,
        subtitle: String? = nil,
        infoTitle: String? = nil,
        infoMessage: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(Color.m4OffWhite.opacity(0.58))
                if let infoTitle, let infoMessage {
                    InfoPopoverButton(title: infoTitle, message: infoMessage)
                }
            }
            Text(value)
                .font(.callout.monospacedDigit().weight(.semibold))
                .foregroundStyle(Color.m4OffWhite)
            if let subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(Color.m4OffWhite.opacity(0.45))
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.m4WarmCharcoal.opacity(0.65), in: RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius))
    }
}
