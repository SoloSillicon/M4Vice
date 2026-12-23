import M4ViceCore
import SwiftUI

struct GraphicsPresetsView: View {
    @Environment(AppState.self) private var state
    @State private var showAdvancedMode = false
    @State private var showSixteenGBSetDetails = false
    @State private var showUnavailableFlags = false
    @State private var showLabPresets = false

    var body: some View {
        @Bindable var bindable = state
        let theme = state.activeSeasonalTheme

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Header
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Graphics & Presets")
                            .font(.largeTitle.bold())
                            .foregroundStyle(Color.m4OffWhite)
                        Text("\(URL(fileURLWithPath: state.config.winMacRepoPath).lastPathComponent) · \(state.discovery.winMacCommit) · \(state.discovery.supportedFlags.count) verified flags")
                            .font(.callout)
                            .foregroundStyle(Color.m4OffWhite.opacity(0.62))
                    }
                    Spacer()
                    Toggle("Advanced Mode", isOn: $showAdvancedMode.animation(.easeInOut(duration: 0.2)))
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .foregroundStyle(Color.m4OffWhite)
                    Button("Restore Baseline") {
                        state.restoreBaseline()
                    }
                    .controlSize(.small)
                    HStack(spacing: 6) {
                        Button {
                            state.openDryRunSheet()
                        } label: {
                            Label("Dry Run", systemImage: "terminal")
                        }
                        .controlSize(.small)
                        .help(M4ViceHelpCopy.dryRunBody)
                        InfoPopoverButton(title: M4ViceHelpCopy.dryRunTitle, message: M4ViceHelpCopy.dryRunBody)
                    }
                }

                // "For This Mac" Recommendation Banner
                forThisMacBanner(theme: theme)

                // Official Presets (4)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Official Presets")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.accentToken.color)
                        .textCase(.uppercase)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(PresetID.officialPresets, id: \.self) { id in
                            let selected = state.config.preset == id
                            ZStack(alignment: .trailing) {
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
                                            Image(systemName: "checkmark")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(theme.accentToken.color)
                                                .padding(.trailing, id.isVerifiedReceipt ? 0 : 20)
                                        }
                                    }
                                    .padding(12)
                                    .m4Card(theme: theme, highlighted: selected)
                                }
                                .buttonStyle(.plain)

                                if !id.isVerifiedReceipt {
                                    InfoPopoverButton(title: M4ViceHelpCopy.draftPresetTitle, message: M4ViceHelpCopy.draftPresetBody)
                                        .padding(.trailing, 10)
                                }
                            }
                        }
                    }
                }

                // 4 ESSENTIAL CONTROLS (always shown)
                GroupBox("Essentials") {
                    VStack(alignment: .leading, spacing: 14) {
                        // 1. Output Resolution
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Output Resolution")
                                .font(.callout.weight(.medium))
                                .foregroundStyle(Color.m4OffWhite)
                            Picker("Output Resolution", selection: Binding(
                                get: { state.config.outputResolution },
                                set: { newVal in
                                    state.config.outputResolution = newVal
                                    if state.config.resolutionMode == .titleDefault {
                                        state.config.resolutionMode = .upstreamOutput
                                    }
                                    state.markCustom()
                                }
                            )) {
                                ForEach(LaunchConfig.commonResolutions, id: \.self) { res in
                                    Text(res).tag(res)
                                }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }

                        Divider().opacity(0.25)

                        // 2. Draw / Render Scale
                        sliderRow(
                            "Draw Scale (WINMAC_DRAW_SCALE)",
                            value: $bindable.config.drawScale,
                            range: 0.2...1.5,
                            step: 0.05,
                            format: "%.2f",
                            infoTitle: M4ViceHelpCopy.drawScaleTitle,
                            infoMessage: M4ViceHelpCopy.drawScaleBody
                        )

                        Divider().opacity(0.25)

                        // 3. MetalFX / Upscaling Mode
                        Picker("Upscaling Mode (WINMAC_FIDELITYFX_METALFX)", selection: $bindable.config.upscaler) {
                            ForEach(UpscalerMode.allCases) { mode in
                                Text(mode.label).tag(mode)
                            }
                        }
                        .onChange(of: state.config.upscaler) { _, _ in state.markCustom() }

                        Divider().opacity(0.25)

                        // 4. Frame Generation
                        HStack(spacing: 6) {
                            Toggle("MetalFX Frame Generation (WINMAC_METALFX_FG)", isOn: $bindable.config.frameGeneration)
                                .onChange(of: state.config.frameGeneration) { _, _ in state.markCustom() }
                                .help(M4ViceHelpCopy.metalFXFGBody)
                            InfoPopoverButton(title: M4ViceHelpCopy.metalFXFGTitle, message: M4ViceHelpCopy.metalFXFGBody)
                            Spacer()
                        }
                    }
                    .padding(8)
                }

                // ADVANCED MODE (explicit opt-in toggle)
                if showAdvancedMode {
                    VStack(alignment: .leading, spacing: 16) {
                        // Lab Presets & Quick Comparisons
                        GroupBox("Lab Presets & Quick Comparisons") {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 8) {
                                    quickSharpnessButton("Linear · 720p", res: "1280x720", filter: .linear)
                                    quickSharpnessButton("MetalFX · 720p", res: "1280x720", filter: .metalfx)
                                    quickSharpnessButton("Linear · 936p", res: "1664x936", filter: .linear)
                                    quickSharpnessButton("MetalFX · 936p", res: "1664x936", filter: .metalfx)
                                }
                                DisclosureGroup("Lab Presets (\(PresetID.labPresets.count))", isExpanded: $showLabPresets) {
                                    HStack(spacing: 10) {
                                        Menu("Select Lab Preset…") {
                                            ForEach(PresetID.labPresets) { p in
                                                Button("\(p.displayName) — \(p.compactSubtitle)") {
                                                    state.selectPreset(p)
                                                }
                                            }
                                        }
                                        .frame(maxWidth: 280, alignment: .leading)
                                        if !state.config.preset.isOfficial && state.config.preset != .custom {
                                            Text("Active: \(state.config.preset.displayName)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                    .padding(.top, 6)
                                }
                            }
                            .padding(6)
                        }

                        // Core & Resolution Modes
                        GroupBox("Core, Resolution Mode & Fork Options") {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Toggle("Use 16 GB Memory Set (WINMAC_SET=16gb · governor=0 guard)", isOn: $bindable.config.useSixteenGBSet)
                                        .onChange(of: state.config.useSixteenGBSet) { _, _ in state.markCustom() }
                                    Spacer()
                                    Button("View 8 flags") { showSixteenGBSetDetails.toggle() }
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)
                                        .popover(isPresented: $showSixteenGBSetDetails) {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Text("tools/macos/sets/16gb.txt")
                                                    .font(.headline.monospaced())
                                                ForEach(DiscoveredCapabilities.sixteenGBSetSummary, id: \.key) { item in
                                                    HStack(alignment: .top) {
                                                        Text("\(item.key)=\(item.value)")
                                                            .font(.caption.monospaced())
                                                            .frame(width: 220, alignment: .leading)
                                                        Text(item.note)
                                                            .font(.caption)
                                                            .foregroundStyle(.secondary)
                                                    }
                                                }
                                            }
                                            .padding(14)
                                            .frame(width: 500)
                                        }
                                }

                                Picker("Resolution Mode", selection: $bindable.config.resolutionMode) {
                                    ForEach(ResolutionMode.allCases) { mode in
                                        Text(mode.label).tag(mode)
                                    }
                                }
                                .onChange(of: state.config.resolutionMode) { _, newValue in
                                    if newValue == .forkOutputSize && state.config.graphicsPreset == .none {
                                        state.config.graphicsPreset = .inspect
                                    }
                                    state.markCustom()
                                }

                                if state.discovery.supports("WINMAC_GRAPHICS_PRESET") {
                                    Picker("Fork Graphics Preset (WINMAC_GRAPHICS_PRESET)", selection: $bindable.config.graphicsPreset) {
                                        ForEach(GraphicsPresetTier.allCases) { tier in
                                            Text(tier.label).tag(tier)
                                        }
                                    }
                                    .onChange(of: state.config.graphicsPreset) { _, _ in state.markCustom() }
                                }

                                if state.discovery.supports("WINMAC_RENDER_SCALE") {
                                    Toggle("Custom Internal Render Scale (WINMAC_RENDER_SCALE)", isOn: $bindable.config.useRenderScale)
                                        .onChange(of: state.config.useRenderScale) { _, _ in state.markCustom() }
                                    if state.config.useRenderScale {
                                        sliderRow("Render Scale", value: $bindable.config.renderScale, range: 0.25...1.0, step: 0.01, format: "%.2fx")
                                    }
                                }

                                Picker("Window Scaling (WINMAC_METAL_PRESENT_FILTER)", selection: $bindable.config.presentFilter) {
                                    ForEach(PresentFilter.allCases) { filter in
                                        Text(filter.label).tag(filter)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .onChange(of: state.config.presentFilter) { _, _ in state.markCustom() }

                                Toggle("FG Motion Clean-up (WINMAC_METALFX_FG_CLEAN=1)", isOn: $bindable.config.frameGenerationClean)
                                    .onChange(of: state.config.frameGenerationClean) { _, _ in state.markCustom() }
                                Toggle("Retina Drawable (WINMAC_METAL_RETINA=1; OFF saves pixels)", isOn: $bindable.config.metalRetina)
                                    .onChange(of: state.config.metalRetina) { _, _ in state.markCustom() }

                                HStack {
                                    Toggle("Built-in FPS Counter (WINMAC_METAL_FPS_OVERLAY)", isOn: $bindable.config.fpsOverlay)
                                        .onChange(of: state.config.fpsOverlay) { _, _ in state.markCustom() }
                                    Spacer()
                                    Stepper("HUD Scale: \(state.config.hudScale)", value: $bindable.config.hudScale, in: 1...6)
                                        .frame(width: 150)
                                        .onChange(of: state.config.hudScale) { _, _ in state.markCustom() }
                                }

                                HStack {
                                    Text("Hitch Threshold (WINMAC_METAL_HITCH_MS)")
                                    Spacer()
                                    Stepper("\(state.config.hitchMS) ms", value: $bindable.config.hitchMS, in: 0...500, step: 25)
                                        .frame(width: 160)
                                        .onChange(of: state.config.hitchMS) { _, _ in state.markCustom() }
                                }
                            }
                            .padding(6)
                        }

                        // World Detail, Memory & Input
                        GroupBox("World Detail, Memory & Input") {
                            VStack(alignment: .leading, spacing: 12) {
                                sliderRow("Crowd Density (WINMAC_CROWD_DENSITY)", value: $bindable.config.crowdDensity, range: 0.0...1.5, step: 0.05, format: "%.2f")
                                sliderRow("Traffic Density (WINMAC_TRAFFIC_DENSITY)", value: $bindable.config.trafficDensity, range: 0.0...1.5, step: 0.05, format: "%.2f")
                                Divider()
                                Toggle("Residency Detach (WINMAC_METAL_RESIDENCY_DETACH)", isOn: $bindable.config.residencyDetach)
                                    .onChange(of: state.config.residencyDetach) { _, _ in state.markCustom() }
                                Toggle("Evict Unused Render Targets (WINMAC_METAL_TARGET_EVICT)", isOn: $bindable.config.targetEvict)
                                    .onChange(of: state.config.targetEvict) { _, _ in state.markCustom() }
                                Toggle("Alias Pool Memory Sharing (WINMAC_METAL_ALIAS_SHARE)", isOn: $bindable.config.aliasShare)
                                    .onChange(of: state.config.aliasShare) { _, _ in state.markCustom() }
                                Stepper("Texture Mip Drop (WINMAC_METAL_TEX_MIP_DROP): \(state.config.texMipDrop)", value: $bindable.config.texMipDrop, in: 0...3)
                                    .onChange(of: state.config.texMipDrop) { _, _ in state.markCustom() }

                                if state.discovery.supports("WINMAC_SKIP_PROBE_RESOLVE") {
                                    Toggle("Skip Screen-Probe Resolve (WINMAC_SKIP_PROBE_RESOLVE=1)", isOn: $bindable.config.skipProbeResolve)
                                        .onChange(of: state.config.skipProbeResolve) { _, _ in state.markCustom() }
                                }

                                Divider()
                                Picker("Mouse Look Speed", selection: $bindable.config.mouseSpeed) {
                                    ForEach(MouseSpeedOption.allCases) { opt in Text(opt.label).tag(opt) }
                                }
                                .onChange(of: state.config.mouseSpeed) { _, _ in state.saveConfig() }

                                if state.discovery.supports("WINMAC_KEYMAP") {
                                    Picker("Control Layout / Keymap (WINMAC_KEYMAP)", selection: $bindable.config.keymapLayout) {
                                        ForEach(KeymapLayout.allCases) { layout in Text(layout.label).tag(layout) }
                                    }
                                    .onChange(of: state.config.keymapLayout) { _, _ in state.saveConfig() }
                                }

                                if state.discovery.supports("WINMAC_PROMPTS") {
                                    Picker("Button Prompts (WINMAC_PROMPTS)", selection: $bindable.config.buttonPromptStyle) {
                                        ForEach(ButtonPromptStyle.allCases) { style in Text(style.label).tag(style) }
                                    }
                                    .onChange(of: state.config.buttonPromptStyle) { _, _ in state.saveConfig() }
                                }

                                Toggle("Auto-Press Enter at Start Screens (WINMAC_KEYS)", isOn: $bindable.config.autoEnterKeys)
                                    .onChange(of: state.config.autoEnterKeys) { _, _ in state.markCustom() }
                            }
                            .padding(6)
                        }

                        // Upstream A/B & Post-FX Flags
                        GroupBox("Bridge A/B & Backend Flags (\(state.discovery.winMacCommit))") {
                            VStack(alignment: .leading, spacing: 10) {
                                if state.discovery.supports("WINMAC_METALFX_FG_HITCH_SKIP") {
                                    Toggle("A/B: MetalFX FG Hitch Skip (WINMAC_METALFX_FG_HITCH_SKIP=1)", isOn: $bindable.config.upstreamFGHitchSkip)
                                        .onChange(of: state.config.upstreamFGHitchSkip) { _, _ in state.markCustom() }
                                }
                                if state.discovery.supports("WINMAC_METAL_TEX_HEAP_CACHE") {
                                    Toggle("A/B: Texture Heap Cache (WINMAC_METAL_TEX_HEAP_CACHE=1)", isOn: $bindable.config.upstreamTexHeapCache)
                                        .onChange(of: state.config.upstreamTexHeapCache) { _, _ in state.markCustom() }
                                }
                                if state.discovery.supports("WINMAC_WAIT_FOR_CULL") {
                                    Toggle("A/B: Wait For Cull (WINMAC_WAIT_FOR_CULL=1)", isOn: $bindable.config.fixBlinkingTrees)
                                        .onChange(of: state.config.fixBlinkingTrees) { _, _ in state.markCustom() }
                                }
                                if state.discovery.supports("WINMAC_DEPTH_OF_FIELD") || state.discovery.supports("WINMAC_HEAT_HAZE") {
                                    Toggle("Disable Depth of Field & Heat Haze (next launch)", isOn: $bindable.config.disableDoFAndHeatHaze)
                                        .onChange(of: state.config.disableDoFAndHeatHaze) { _, _ in state.markCustom() }
                                }
                                if state.discovery.supports("WINMAC_METAL_ASPECT_16_9") {
                                    Toggle("Native 16:9 Fit (WINMAC_METAL_ASPECT_16_9, OFF emits =0)", isOn: $bindable.config.upstreamMetalAspect16By9)
                                        .onChange(of: state.config.upstreamMetalAspect16By9) { _, _ in state.markCustom() }
                                }
                                if state.discovery.supports("WINMAC_WIRE_OVERLAY") {
                                    Toggle("Wire Overlay (WINMAC_WIRE_OVERLAY, OFF emits =0)", isOn: $bindable.config.upstreamWireOverlay)
                                        .onChange(of: state.config.upstreamWireOverlay) { _, _ in state.markCustom() }
                                }
                                if state.discovery.supports("WINMAC_METAL_TARGET_EVICT_ANY") {
                                    Toggle("Target Evict Any (WINMAC_METAL_TARGET_EVICT_ANY, OFF emits =0)", isOn: $bindable.config.upstreamTargetEvictAny)
                                        .onChange(of: state.config.upstreamTargetEvictAny) { _, _ in state.markCustom() }
                                }
                            }
                            .padding(6)
                        }

                        // settings.ini Sync Card
                        GroupBox("settings.ini Precedence Sync") {
                            HStack {
                                Text(PathDisplayFormatter.displayPath(state.config.settingsIniPath))
                                    .font(.caption.monospaced())
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Spacer()
                                Button("Change…") { state.chooseSettingsIni() }
                                    .controlSize(.small)
                                Button("Apply Now") { state.applySettingsIniNow() }
                                    .buttonStyle(.borderedProminent)
                                    .controlSize(.small)
                                    .disabled(state.isGameRunning)
                            }
                            .padding(6)
                        }

                        // Unavailable Flags
                        let missing = DiscoveredCapabilities.unavailableFlags(
                            supportedFlags: state.discovery.supportedFlags,
                            commitLabel: state.discovery.winMacCommit
                        )
                        DisclosureGroup("Unavailable in \(state.discovery.winMacCommit)", isExpanded: $showUnavailableFlags) {
                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(missing) { cap in
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: cap.isHardBlocked ? "hand.raised.fill" : "minus.circle")
                                            .foregroundStyle(cap.isHardBlocked ? Color.m4SunsetCoral : .secondary)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(cap.name).font(.caption.monospaced().bold())
                                            Text(cap.reason).font(.caption2).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                            .padding(.top, 6)
                        }
                        .padding(12)
                        .m4Card(theme: theme, warm: true)
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(M4ViceMetrics.pagePadding)
        }
    }

    private func forThisMacBanner(theme: SeasonalTheme) -> some View {
        let profile = state.macProfile
        let iconName = profile.hasLimitedMemoryHeadroom ? "exclamationmark.triangle" : "laptopcomputer"
        let iconColor = profile.hasLimitedMemoryHeadroom ? Color.m4WarmCandlelight : theme.accentToken.color
        return HStack(spacing: 12) {
            Image(systemName: iconName)
                .foregroundStyle(iconColor)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("For This Mac · \(profile.badgeText)")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Color.m4OffWhite)
                    Text(profile.tierLabel)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background((profile.hasLimitedMemoryHeadroom ? Color.m4WarmCandlelight : theme.accentToken.color).opacity(0.16), in: Capsule())
                        .foregroundStyle(profile.hasLimitedMemoryHeadroom ? Color.m4WarmCandlelight : theme.accentToken.color)
                }
                Text("Recommended: \(profile.recommendedPreset.displayName) — \(profile.reason)")
                    .font(.caption)
                    .foregroundStyle(Color.m4OffWhite.opacity(0.72))
            }
            Spacer()
            Button("Apply for This Mac") {
                state.applyRecommendedForThisMac()
            }
            .buttonStyle(.bordered)
            .tint(theme.accentToken.color)
            .controlSize(.small)
            if state.config.preset != .calmTrees {
                Button("Use M4 Mac Performance") {
                    state.selectPreset(.calmTrees)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(14)
        .m4Card(theme: theme)
    }

    private func quickSharpnessButton(_ title: String, res: String, filter: PresentFilter) -> some View {
        let isActive = state.config.outputResolution == res
            && state.config.presentFilter == filter
            && state.config.resolutionMode != .titleDefault
        return Button(title) {
            state.config.outputResolution = res
            state.config.presentFilter = filter
            if state.config.resolutionMode == .titleDefault {
                state.config.resolutionMode = .upstreamOutput
            }
            state.markCustom()
        }
        .buttonStyle(.bordered)
        .tint(isActive ? .primary : .secondary)
        .controlSize(.small)
    }

    private func sliderRow(
        _ title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        format: String,
        infoTitle: String? = nil,
        infoMessage: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(title)
                if let infoTitle, let infoMessage {
                    InfoPopoverButton(title: infoTitle, message: infoMessage)
                }
                Spacer()
                Text(String(format: format, value.wrappedValue))
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: step)
                .onChange(of: value.wrappedValue) { _, _ in state.markCustom() }
        }
    }
}
