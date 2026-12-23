import AppKit
import Foundation
import M4ViceCore
import Observation
import SwiftUI

@MainActor
@Observable
final class AppState {
    enum SidebarTab: String, CaseIterable, Identifiable {
        case dashboard = "Dashboard"
        case graphics = "Graphics & Presets"
        case benchmarks = "Benchmark & Logs"
        case backups = "Backups"
        case advanced = "Advanced / Guardrails"

        var id: String { rawValue }

        var systemImage: String {
            switch self {
            case .dashboard: "gauge.with.dots.needle.33percent"
            case .graphics: "slider.horizontal.3"
            case .benchmarks: "chart.bar.xaxis"
            case .backups: "archivebox"
            case .advanced: "shield.lefthalf.filled"
            }
        }
    }

    var selectedTab: SidebarTab = .dashboard
    var config: LaunchConfig
    var discovery: DiscoverySnapshot = DiscoverySnapshot()
    var memory: MemorySnapshot = MemorySnapshot()
    var currentSettingsIni: SettingsIniValues = SettingsIniValues()
    var settingsIniError: String?

    // Display modes
    var displayModes: [DisplayMode] = []
    var currentDisplayModeNumber: Int?
    var savedPreLaunchModeNumber: Int?
    var displayError: String?
    var isRefreshingDisplay: Bool = false

    // Logs & Live Metrics
    var activeLogURL: URL?
    var logEntries: [LogEntry] = []
    var logFilter: LogFilter = .all
    var logSearchText: String = ""
    var liveMetrics: LiveMetrics = LiveMetrics()
    private var lastLogOffset: UInt64 = 0
    private var partialLogLine: String = ""
    private var sessionPeakRAMGB: Double = 0
    var runNotes: String = ""
    var activeRunReceipt: RunReceipt?
    var shaderDoneTimestamp: String?
    private var sawPendingShaders: Bool = false

    // Process lifecycle
    var isGameRunning: Bool = false
    var launchedPID: Int32?
    var isMinimizedAgent: Bool = false
    var isBenchmarkActive: Bool = false
    var benchmarkRemainingSeconds: Int = 0
    var benchmarkStartFrameSummaryCount: Int = 0
    var benchmarkStartHitchCount: Int = 0
    var benchmarkRecords: [BenchmarkRecord] = []

    // Backups
    var backups: [BackupItem] = []
    var totalBackupSizeBytes: Int64 = 0
    var savesFolderSizeBytes: Int64 = 0

    // Sheets & Alerts
    var dryRunPlan: DryRunPlan?
    var showingDryRunSheet: Bool = false
    var heavyApps: [HeavyAppInfo] = []
    var showingHeavyAppsSheet: Bool = false
    var matchingGameProcesses: [RunningGameProcess] = []
    var showingForceStopSheet: Bool = false
    var showingSetupSheet: Bool = false
    var showingHealthCheckSheet: Bool = false
    var healthCheckReport: HealthCheckReport?
    var isRunningHealthCheck: Bool = false

    // Updates
    var updateStatus: UpdateStatus = .idle
    var lastUpdateCheckDate: Date?
    var isCheckingForUpdates: Bool = false

    // Diagnostics confirmation
    var diagnosticsCopiedRecently: Bool = false
    private var diagnosticsToastTask: Task<Void, Never>?

    var seasonalThemePreference: SeasonalThemePreference = .auto
    var snowfallMode: SnowfallMode = .off
    var macProfile: MacHardwareProfile = MacHardwareDetector.detect()
    var enableBetterDisplayIntegration: Bool = false
    var hasCompletedSetup: Bool = false
    var statusBanner: String?
    var alertMessage: String?

    var activeSeasonalTheme: SeasonalTheme {
        seasonalThemePreference.resolved()
    }

    var currentAppVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
    }

    var onboardingChecklist: OnboardingChecklist {
        let fm = FileManager.default
        return OnboardingChecklist(
            backendConfigured: discovery.playLoggedExists,
            executableConfigured: fm.fileExists(atPath: config.gameExePath),
            backupFolderReady: fm.fileExists(atPath: SaveBackupManager.backupFolderURL.path)
        )
    }

    // Background polling tasks
    private var dashboardPollTask: Task<Void, Never>?
    private var tailTask: Task<Void, Never>?
    private var benchmarkTask: Task<Void, Never>?
    private var launchedProcess: Process?

    private static let configDefaultsKey = "M4Vice.SavedLaunchConfig.v7"
    private static let legacyConfigDefaultsKeys = ["M4Vice.SavedLaunchConfig.v6", "M4Vice.SavedLaunchConfig.v5"]
    private static let themeDefaultsKey = "M4Vice.SeasonalThemePreference.v1"
    private static let snowfallDefaultsKey = "M4Vice.SnowfallMode.v1"
    private static let betterDisplayOptInKey = "M4Vice.EnableBetterDisplay.v1"
    private static let setupCompleteKey = SetupStateStore.defaultKey

    var availableBackends: [BackendProfile] {
        WinMacDiscovery.defaultBackendProfiles(additional: config.additionalBackends)
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.configDefaultsKey),
           let decoded = try? JSONDecoder().decode(LaunchConfig.self, from: data) {
            self.config = decoded
        } else if let migrated = Self.migrateLegacyConfig() {
            self.config = migrated
            if let data = try? JSONEncoder().encode(migrated) {
                UserDefaults.standard.set(data, forKey: Self.configDefaultsKey)
            }
        } else {
            self.config = LaunchConfig.preset(.smoothCrisp)
        }
        if let rawTheme = UserDefaults.standard.string(forKey: Self.themeDefaultsKey),
           let pref = SeasonalThemePreference(rawValue: rawTheme) {
            self.seasonalThemePreference = pref
        }
        if let rawSnow = UserDefaults.standard.string(forKey: Self.snowfallDefaultsKey),
           let snow = SnowfallMode(rawValue: rawSnow) {
            self.snowfallMode = snow
        }
        self.enableBetterDisplayIntegration = UserDefaults.standard.bool(forKey: Self.betterDisplayOptInKey)
        self.hasCompletedSetup = SetupStateStore.hasCompleted()
        self.lastUpdateCheckDate = UpdateCheckerService.lastCheckedDate()
        self.benchmarkRecords = BenchScorer.loadRecords()
        refreshAll()
        startDashboardPolling()
        checkForUpdatesAutomaticallyOnLaunch()
        if SetupStateStore.shouldAutoOpenOnLaunch() {
            showingSetupSheet = true
        }
    }

    // MARK: - Automatic Update Checker

    func checkForUpdatesAutomaticallyOnLaunch() {
        let version = currentAppVersion
        Task { [weak self] in
            let result = await UpdateCheckerService.checkForUpdates(currentVersion: version, force: false)
            guard let self else { return }
            self.lastUpdateCheckDate = result.lastChecked
            // Fail silently in background on launch (never pop alerts or noisy banners)
            switch result.status {
            case .updateAvailable, .upToDate:
                self.updateStatus = result.status
            case .unavailable:
                if self.updateStatus == .idle {
                    self.updateStatus = result.status
                }
            default:
                break
            }
        }
    }

    func checkForUpdatesManually() {
        guard !isCheckingForUpdates else { return }
        isCheckingForUpdates = true
        updateStatus = .checking
        let version = currentAppVersion
        Task { [weak self] in
            let result = await UpdateCheckerService.checkForUpdates(currentVersion: version, force: true)
            guard let self else { return }
            self.isCheckingForUpdates = false
            self.lastUpdateCheckDate = result.lastChecked
            self.updateStatus = result.status
        }
    }

    func openAvailableUpdateURL() {
        if case .updateAvailable(_, let url) = updateStatus {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Health Check

    func runHealthCheck(showSheet: Bool = false) {
        guard !isRunningHealthCheck else { return }
        isRunningHealthCheck = true
        if showSheet {
            showingHealthCheckSheet = true
        }
        let currentConfig = config
        let supportedFlags = discovery.supportedFlags
        let currentIni = currentSettingsIni
        let commit = discovery.winMacCommit
        Task { [weak self] in
            let report = await PresetHealthCheckService.run(
                config: currentConfig,
                supportedFlags: supportedFlags,
                settingsIniValues: currentIni,
                backendCommit: commit
            )
            guard let self else { return }
            self.healthCheckReport = report
            self.isRunningHealthCheck = false
        }
    }

    func clearPresentFilterOverrideInSettingsIni() {
        guard !isGameRunning else {
            alertMessage = "Cannot modify settings.ini while the game or Wine is running."
            return
        }
        var updated = currentSettingsIni
        updated.presentFilter = "default"
        do {
            let backup = try SettingsIniManager.writeAtomically(
                values: updated,
                to: config.settingsIniPath,
                isGameRunning: isGameRunning
            )
            refreshSettingsIni()
            runHealthCheck(showSheet: false)
            statusBanner = backup != nil
                ? "Set present_filter = default in settings.ini (backup: \(backup!.lastPathComponent))."
                : "Set present_filter = default in settings.ini."
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    private static func migrateLegacyConfig() -> LaunchConfig? {
        for key in legacyConfigDefaultsKeys {
            if let data = UserDefaults.standard.data(forKey: key),
               let decoded = try? JSONDecoder().decode(LaunchConfig.self, from: data) {
                return decoded
            }
        }
        return nil
    }

    func setSeasonalThemePreference(_ preference: SeasonalThemePreference) {
        seasonalThemePreference = preference
        UserDefaults.standard.set(preference.rawValue, forKey: Self.themeDefaultsKey)
    }

    func setSnowfallMode(_ mode: SnowfallMode) {
        snowfallMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: Self.snowfallDefaultsKey)
    }

    func applyRecommendedForThisMac() {
        var tierConfig = LaunchConfig.forThisMac(profile: macProfile, base: config)
        if macProfile.recommendedPreset == .smoothCrisp {
            tierConfig.preset = .smoothCrisp
        }
        withAnimation(.easeInOut(duration: 0.18)) {
            config = tierConfig
        }
        saveConfig()
        statusBanner = "Applied \(macProfile.recommendedPreset.displayName) (\(macProfile.tierLabel)) for \(macProfile.chipBrand) (\(macProfile.memoryGB) GB)."
    }

    func setBetterDisplayIntegration(_ enabled: Bool) {
        enableBetterDisplayIntegration = enabled
        UserDefaults.standard.set(enabled, forKey: Self.betterDisplayOptInKey)
        if !enabled {
            config.displaySwitchMode = .keepCurrent
            displayError = nil
            saveConfig()
        } else {
            refreshDisplayInfo()
        }
    }

    func initializeBackupFolder() {
        do {
            _ = try SaveBackupManager.ensureBackupFolder()
            statusBanner = "Initialized backup folder at \(PathDisplayFormatter.displayPath(SaveBackupManager.backupFolderURL.path))."
        } catch {
            alertMessage = "Failed to initialize backup folder: \(error.localizedDescription)"
        }
    }

    func completeSetup() {
        hasCompletedSetup = true
        SetupStateStore.markCompleted()
    }

    func saveConfig() {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: Self.configDefaultsKey)
        }
    }

    func selectPreset(_ preset: PresetID) {
        withAnimation(.easeInOut(duration: 0.18)) {
            if preset == .custom {
                config.preset = .custom
            } else {
                config = LaunchConfig.preset(preset, base: config)
            }
        }
        saveConfig()
    }

    func markCustom() {
        if config.preset != .custom {
            config.preset = .custom
        }
        saveConfig()
    }

    func restoreBaseline() {
        config = LaunchConfig.preset(.balanced936p, base: config)
        config.upstreamFGHitchSkip = false
        config.upstreamTexHeapCache = false
        config.fixBlinkingTrees = false
        config.keymapLayout = .xbox
        saveConfig()
        statusBanner = "Restored Balanced (936p) — linear, cull=0, governor=0, xbox."
    }

    func resetToSafeDefaults() {
        let recommended = macProfile.recommendedPreset
        var reset = LaunchConfig.preset(recommended, base: config)
        reset.allowExperimentalFlags = false
        reset.consoleProfile = .seriesS
        reset.raysMode = .off
        reset.metalRetina = false
        reset.upstreamFGHitchSkip = false
        reset.upstreamTexHeapCache = false
        reset.fixBlinkingTrees = false
        reset.disableDoFAndHeatHaze = false
        reset.skipComputeHashes = ""
        reset.enableBinaryArchive = false
        reset.upstreamCanonicalSpans = false
        reset.keymapLayout = .auto
        withAnimation(.easeInOut(duration: 0.18)) {
            config = reset
        }
        saveConfig()
        refreshSettingsIni()
        statusBanner = "Reset graphics sliders and flags to \(recommended.displayName). Backups and saves were not touched."
    }

    func launchBaselineAndLog() {
        restoreBaseline()
        launchGame(writeReceipt: true)
    }

    func writeRunReceiptNow() {
        let logName = activeLogURL?.lastPathComponent ?? config.makeLogTag() + ".log"
        let receipt = RunReceipt(
            profileName: config.preset.title,
            backendName: URL(fileURLWithPath: config.winMacRepoPath).lastPathComponent,
            commit: discovery.winMacCommit,
            logFileName: logName,
            envDiffVsBaseline: RunReceiptManager.envDiff(current: config, supportedFlags: discovery.supportedFlags),
            startRAMGB: memory.usedGB,
            endRAMGB: isGameRunning ? nil : memory.usedGB,
            shaderDoneTimestamp: shaderDoneTimestamp,
            userNotes: runNotes,
            receiptFileName: RunReceiptManager.makeFileName(profileTag: config.preset.logTag)
        )
        do {
            let url = try RunReceiptManager.write(receipt)
            activeRunReceipt = receipt
            statusBanner = "Saved run receipt: \(url.lastPathComponent)"
        } catch {
            alertMessage = "Failed to save run receipt: \(error.localizedDescription)"
        }
    }

    func openReceiptsFolder() {
        let dir = RunReceiptManager.receiptsDirectoryURL
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dir)
    }

    func selectBackend(_ path: String) {
        guard config.winMacRepoPath != path else { return }
        config.winMacRepoPath = path
        activeLogURL = nil
        let detected = WinMacDiscovery.detectSavesAndIni(for: path)
        config.savesPath = detected.savesPath
        config.settingsIniPath = detected.settingsIniPath
        saveConfig()
        refreshAll()
        statusBanner = "Switched backend to \(URL(fileURLWithPath: path).lastPathComponent) (\(discovery.winMacCommit), \(discovery.supportedFlags.count) verified flags)."
    }

    func addBackendFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select WinMac Folder"
        if panel.runModal() == .OK, let url = panel.url {
            let path = url.path
            let label = url.lastPathComponent
            if !config.additionalBackends.contains(where: { $0.path == path }) &&
               path != DiscoveredCapabilities.winMacRepoPath &&
               path != DiscoveredCapabilities.defaultUpstreamRepoPath {
                config.additionalBackends.append(BackendProfile(name: label, path: path))
            }
            selectBackend(path)
        }
    }

    // MARK: - Discovery & Refresh

    func refreshAll() {
        let bdRunning = NSRunningApplication.runningApplications(withBundleIdentifier: "pro.betterdisplay.BetterDisplay").isEmpty == false
            || NSWorkspace.shared.runningApplications.contains { ($0.localizedName ?? "").lowercased() == "betterdisplay" }
        let snap = WinMacDiscovery.discover(repoPath: config.winMacRepoPath, betterDisplayRunning: bdRunning, scanFlags: true)
        discovery = snap

        // Sync discovered exe/saves/settings defaults if current paths are missing
        if !FileManager.default.fileExists(atPath: config.gameExePath), snap.gameExeExists {
            config.gameExePath = snap.gameExePath
        }
        if !FileManager.default.fileExists(atPath: config.savesPath), snap.savesExists {
            config.savesPath = snap.savesPath
        }
        if !FileManager.default.fileExists(atPath: config.settingsIniPath), snap.settingsIniExists {
            config.settingsIniPath = snap.settingsIniPath
        }

        refreshMemory()
        refreshSettingsIni()
        refreshBackups()
        refreshLatestLogIfIdle()
        refreshDisplayInfo()
        checkExternalGameProcesses()
    }

    func refreshMemory() {
        let snap = MemoryMonitor.capture()
        memory = snap
        if isGameRunning && snap.usedGB > sessionPeakRAMGB {
            sessionPeakRAMGB = snap.usedGB
        }
    }

    func refreshSettingsIni() {
        do {
            currentSettingsIni = try SettingsIniManager.read(from: config.settingsIniPath)
            settingsIniError = nil
        } catch {
            settingsIniError = error.localizedDescription
        }
    }

    func refreshBackups() {
        backups = SaveBackupManager.listBackups()
        totalBackupSizeBytes = backups.reduce(0) { $0 + $1.sizeBytes }
        let savesPath = config.savesPath
        Task.detached {
            let size = WinMacDiscovery.directorySizeBytes(path: savesPath)
            await MainActor.run { [weak self] in
                self?.savesFolderSizeBytes = size
            }
        }
    }

    func refreshDisplayInfo() {
        guard enableBetterDisplayIntegration else {
            displayError = nil
            return
        }
        guard !isRefreshingDisplay else { return }
        isRefreshingDisplay = true
        Task.detached {
            let current = DisplayController.fetchCurrentModeNumber()
            let (modes, err) = DisplayController.fetchModeList()
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isRefreshingDisplay = false
                self.currentDisplayModeNumber = current
                if !modes.isEmpty {
                    self.displayModes = modes
                }
                // Keep BetterDisplay strictly non-blocking and silent on Dashboard if missing/timed out
                self.displayError = err
            }
        }
    }

    func checkExternalGameProcesses() {
        let exe = config.gameExePath
        Task.detached {
            let procs = MemoryMonitor.findMatchingGameProcesses(exePath: exe)
            await MainActor.run { [weak self] in
                guard let self else { return }
                if self.launchedProcess == nil {
                    self.isGameRunning = !procs.isEmpty
                }
            }
        }
    }

    func refreshLatestLogIfIdle() {
        guard !isGameRunning, activeLogURL == nil else { return }
        if let latest = WinMacDiscovery.latestLogURL(repoPath: config.winMacRepoPath) {
            loadLogTail(url: latest)
        }
    }

    // MARK: - Polling Control

    func startDashboardPolling() {
        dashboardPollTask?.cancel()
        dashboardPollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                // Pause heavy polling when minimized as menu bar agent while playing
                if !(self.isMinimizedAgent && self.isGameRunning) {
                    self.refreshMemory()
                }
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    func stopDashboardPolling() {
        dashboardPollTask?.cancel()
        dashboardPollTask = nil
    }

    // MARK: - Display Actions

    var recommendedDisplayModes: [DisplayMode] {
        let found = DisplayController.recommendedSixteenByNineModes(from: displayModes)
        if !found.isEmpty { return found }
        // Fallback metadata labels from Phase 1 discovery when BetterDisplay CLI is unreachable
        return [
            DisplayMode(number: 68, width: 1600, height: 900, isHiDPI: true, refreshLabel: "ProMotion", rawLine: "68 - 1600x900 HiDPI ProMotion 10bpc"),
            DisplayMode(number: 85, width: 1920, height: 1080, isHiDPI: true, refreshLabel: "ProMotion", rawLine: "85 - 1920x1080 HiDPI ProMotion 10bpc")
        ]
    }

    func restorePreLaunchDisplay() {
        guard let target = savedPreLaunchModeNumber else {
            restoreNative1512x982()
            return
        }
        setDisplayMode(target, label: "pre-launch mode \(target)")
    }

    func restoreNative1512x982() {
        setDisplayMode(DiscoveredCapabilities.nativeDesktopModeNumber, label: "native 1512x982 HiDPI ProMotion (mode 61)")
    }

    func setDisplayMode(_ modeNumber: Int, label: String) {
        Task.detached {
            let res = DisplayController.setModeNumber(modeNumber)
            let updated = DisplayController.fetchCurrentModeNumber()
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.currentDisplayModeNumber = updated ?? self.currentDisplayModeNumber
                if res.success {
                    self.statusBanner = "Display switched to \(label)."
                    self.displayError = nil
                } else {
                    self.displayError = res.errorMessage
                    self.alertMessage = "BetterDisplay could not switch to \(label): \(res.errorMessage ?? "unknown error")"
                }
            }
        }
    }

    // MARK: - Dry Run & Launch

    func buildDryRunPlan(logTag: String? = nil) -> DryRunPlan {
        let tag = logTag ?? config.makeLogTag()
        let logPath = "\(config.winMacRepoPath)/bench-logs/\(tag).log"
        let env = config.buildEnvironment(supportedFlags: discovery.supportedFlags)
        let shellCmd = config.buildShellCommand(logTag: tag, includeCD: true, supportedFlags: discovery.supportedFlags)

        var bdCommands: [String] = []
        if enableBetterDisplayIntegration && discovery.betterDisplayInstalled && config.displaySwitchMode == .autoSwitch16By9 {
            bdCommands.append("# Save current mode: \(DisplayController.getModeCommandString())")
            bdCommands.append(DisplayController.setModeCommandString(modeNumber: config.targetDisplayModeNumber))
            let restoreMode = (config.restoreTarget == .native1512x982)
                ? "\(DiscoveredCapabilities.nativeDesktopModeNumber) (1512x982 HiDPI ProMotion)"
                : "<saved pre-launch mode>"
            bdCommands.append("# On exit restore: \(DisplayController.setModeCommandString(modeNumber: config.restoreTarget == .native1512x982 ? DiscoveredCapabilities.nativeDesktopModeNumber : (savedPreLaunchModeNumber ?? 61)))  [\(restoreMode)]")
        }

        let targetIni = config.expectedSettingsIni(preservingMouseSpeed: currentSettingsIni.mouseSpeed)
        let iniDiff = SettingsIniManager.diff(old: currentSettingsIni, new: targetIni)

        var warnings = config.validationWarnings(supportedFlags: discovery.supportedFlags)
        if memory.isOverIdleRiskThreshold {
            warnings.insert(String(format: "Idle unified RAM is %.1f GB (> 7.5 GB threshold). Close heavy apps to reduce swap risk on 16 GB M4.", memory.usedGB), at: 0)
        }
        if memory.onBattery {
            warnings.append("Running on battery power. Plug in AC for steady M4 GPU clocks.")
        }
        if memory.isLowPowerMode {
            warnings.append("macOS Low Power Mode is ON — frame rates will be severely throttled.")
        }
        if !FileManager.default.fileExists(atPath: config.gameExePath) {
            warnings.append("Game executable not found at \(config.gameExePath).")
        }

        return DryRunPlan(
            workingDirectory: config.winMacRepoPath,
            scriptPath: "\(config.winMacRepoPath)/tools/macos/play-logged.sh",
            logTag: tag,
            logPath: logPath,
            envVars: env,
            shellCommand: shellCmd,
            betterDisplayCommands: bdCommands,
            settingsIniDiff: iniDiff,
            warnings: warnings
        )
    }

    func openDryRunSheet() {
        refreshMemory()
        refreshSettingsIni()
        dryRunPlan = buildDryRunPlan()
        showingDryRunSheet = true
    }

    func applySettingsIniNow() {
        guard !isGameRunning else {
            alertMessage = "Cannot modify settings.ini while the game or Wine is running."
            return
        }
        let target = config.expectedSettingsIni(preservingMouseSpeed: currentSettingsIni.mouseSpeed)
        do {
            let backup = try SettingsIniManager.writeAtomically(
                values: target,
                to: config.settingsIniPath,
                isGameRunning: isGameRunning
            )
            refreshSettingsIni()
            statusBanner = backup != nil
                ? "Synced settings.ini (backup: \(backup!.lastPathComponent))."
                : "Synced settings.ini."
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    func launchGame(writeReceipt: Bool = false) {
        guard !isGameRunning else {
            alertMessage = "A game or Wine session is already running."
            return
        }
        let currentConfig = config
        let supportedFlags = discovery.supportedFlags
        let currentIni = currentSettingsIni
        let commit = discovery.winMacCommit
        Task { [weak self] in
            guard let self else { return }
            self.isRunningHealthCheck = true
            let report = await PresetHealthCheckService.run(
                config: currentConfig,
                supportedFlags: supportedFlags,
                settingsIniValues: currentIni,
                backendCommit: commit
            )
            self.healthCheckReport = report
            self.isRunningHealthCheck = false
            if report.hasFailures {
                self.showingHealthCheckSheet = true
                return
            }
            self.performLaunchAfterHealthCheck(writeReceipt: writeReceipt)
        }
    }

    private func performLaunchAfterHealthCheck(writeReceipt: Bool) {
        guard !isGameRunning else {
            alertMessage = "A game or Wine session is already running."
            return
        }
        guard FileManager.default.fileExists(atPath: config.gameExePath) else {
            alertMessage = "Game executable not found: \(PathDisplayFormatter.displayPath(config.gameExePath))"
            return
        }
        guard FileManager.default.fileExists(atPath: config.winMacRepoPath + "/tools/macos/play-logged.sh") else {
            alertMessage = "WinMac launcher script missing at \(PathDisplayFormatter.displayPath(config.winMacRepoPath))/tools/macos/play-logged.sh"
            return
        }

        saveConfig()

        // 1. Auto-backup saves before launch
        if config.autoBackupBeforeLaunch && FileManager.default.fileExists(atPath: config.savesPath) {
            do {
                _ = try SaveBackupManager.createBackup(
                    savesPath: config.savesPath,
                    settingsIniPath: config.settingsIniPath,
                    label: config.preset.logTag,
                    isAuto: true
                )
                refreshBackups()
            } catch {
                statusBanner = "Auto-backup skipped: \(error.localizedDescription)"
            }
        }

        // 2. Sync settings.ini explicitly (non-default values override WINMAC_* env vars)
        let targetIni = config.expectedSettingsIni(preservingMouseSpeed: currentSettingsIni.mouseSpeed)
        do {
            _ = try SettingsIniManager.writeAtomically(
                values: targetIni,
                to: config.settingsIniPath,
                isGameRunning: false
            )
            refreshSettingsIni()
        } catch {
            alertMessage = "Failed to sync settings.ini: \(error.localizedDescription)"
            return
        }

        // 3. Save & optionally switch BetterDisplay mode (strictly optional — never blocks launch)
        var preLaunchMode: Int?
        var switchedDisplay = false
        if enableBetterDisplayIntegration && discovery.betterDisplayInstalled && config.displaySwitchMode == .autoSwitch16By9 {
            preLaunchMode = DisplayController.fetchCurrentModeNumber()
            savedPreLaunchModeNumber = preLaunchMode
            let res = DisplayController.setModeNumber(config.targetDisplayModeNumber)
            if res.success {
                switchedDisplay = true
                currentDisplayModeNumber = config.targetDisplayModeNumber
            } else {
                displayError = res.errorMessage
                statusBanner = "BetterDisplay switch failed (continuing launch): \(res.errorMessage ?? "unavailable")"
            }
        }

        // 4. Prepare log path & env
        let logTag = config.makeLogTag()
        let logURL = URL(fileURLWithPath: "\(config.winMacRepoPath)/bench-logs/\(logTag).log")
        activeLogURL = logURL
        logEntries.removeAll()
        liveMetrics = LiveMetrics()
        lastLogOffset = 0
        partialLogLine = ""
        sessionPeakRAMGB = memory.usedGB
        shaderDoneTimestamp = nil
        sawPendingShaders = false

        if writeReceipt {
            let receipt = RunReceipt(
                profileName: config.preset.title,
                backendName: URL(fileURLWithPath: config.winMacRepoPath).lastPathComponent,
                commit: discovery.winMacCommit,
                logFileName: "\(logTag).log",
                envDiffVsBaseline: RunReceiptManager.envDiff(current: config, supportedFlags: discovery.supportedFlags),
                startRAMGB: memory.usedGB,
                userNotes: runNotes,
                receiptFileName: RunReceiptManager.makeFileName(profileTag: config.preset.logTag)
            )
            activeRunReceipt = receipt
            _ = try? RunReceiptManager.write(receipt)
        } else {
            activeRunReceipt = nil
        }

        if config.overheadMode == .exitLauncher {
            launchDetachedAndExit(logTag: logTag, preLaunchMode: preLaunchMode, switchedDisplay: switchedDisplay)
            return
        }

        // Default: Minimize to Menu Bar Agent and supervise child process
        let proc = Process()
        proc.currentDirectoryURL = URL(fileURLWithPath: config.winMacRepoPath)
        proc.executableURL = URL(fileURLWithPath: "/bin/bash")
        proc.arguments = ["tools/macos/play-logged.sh", logTag]

        var env = ProcessInfo.processInfo.environment
        env["PATH"] = LaunchConfig.fullUserPATH(inherited: env["PATH"] ?? "")
        for (k, v) in config.buildEnvironment(supportedFlags: discovery.supportedFlags) {
            env[k] = v
        }
        proc.environment = env

        let devNull = FileHandle.nullDevice
        proc.standardOutput = devNull
        proc.standardError = devNull

        let capturedSwitchedDisplay = switchedDisplay
        let capturedPreLaunchMode = preLaunchMode
        proc.terminationHandler = { [weak self] finished in
            let exitStatus = finished.terminationStatus
            Task { @MainActor in
                self?.handleGameExited(status: exitStatus, switchedDisplay: capturedSwitchedDisplay, preLaunchMode: capturedPreLaunchMode)
            }
        }

        do {
            try proc.run()
            launchedProcess = proc
            launchedPID = proc.processIdentifier
            isGameRunning = true
            statusBanner = "Launched \(config.preset.title) (PID \(proc.processIdentifier))."
            startLogTailer(url: logURL)
            if config.overheadMode == .minimizeToMenuBar {
                enterMenuBarAgentMode()
            }
        } catch {
            if switchedDisplay {
                restoreDisplayOnExit(preLaunchMode: preLaunchMode)
            }
            alertMessage = "Failed to launch game: \(error.localizedDescription)"
        }
    }

    private func launchDetachedAndExit(logTag: String, preLaunchMode: Int?, switchedDisplay: Bool) {
        let baseCmd = config.buildShellCommand(logTag: logTag, includeCD: true, supportedFlags: discovery.supportedFlags)
        var restoreCmd = ""
        if switchedDisplay {
            let modeToRestore: Int
            switch config.restoreTarget {
            case .native1512x982:
                modeToRestore = DiscoveredCapabilities.nativeDesktopModeNumber
            case .preLaunchMode:
                modeToRestore = preLaunchMode ?? DiscoveredCapabilities.nativeDesktopModeNumber
            }
            restoreCmd = "; \(DisplayController.setModeCommandString(modeNumber: modeToRestore)) >/dev/null 2>&1 || true"
        }

        let wrapperScript = "trap '' HUP; export PATH=\(LaunchConfig.shellQuote(LaunchConfig.fullUserPATH())); \(baseCmd)\(restoreCmd)"
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        proc.arguments = ["-MPOSIX=setsid", "-e", "setsid(); exec '/bin/bash', '-c', shift", wrapperScript]
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        proc.standardInput = FileHandle.nullDevice
        do {
            try proc.run()
            NSApp.terminate(nil)
        } catch {
            alertMessage = "Detached launch failed: \(error.localizedDescription)"
        }
    }

    private func handleGameExited(status: Int32, switchedDisplay: Bool, preLaunchMode: Int?) {
        launchedProcess = nil
        launchedPID = nil
        isGameRunning = false
        stopLogTailer()
        if let url = activeLogURL {
            readNewLogBytes(from: url)
        }
        if switchedDisplay {
            restoreDisplayOnExit(preLaunchMode: preLaunchMode)
        }
        if var receipt = activeRunReceipt {
            refreshMemory()
            receipt.endedAt = Date()
            receipt.endRAMGB = memory.usedGB
            receipt.shaderDoneTimestamp = shaderDoneTimestamp
            receipt.userNotes = runNotes
            activeRunReceipt = receipt
            _ = try? RunReceiptManager.write(receipt)
        }
        exitMenuBarAgentMode()
        statusBanner = "Session ended (exit code \(status))."
        refreshBackups()
    }

    private func restoreDisplayOnExit(preLaunchMode: Int?) {
        switch config.restoreTarget {
        case .native1512x982:
            restoreNative1512x982()
        case .preLaunchMode:
            if let preLaunchMode {
                setDisplayMode(preLaunchMode, label: "pre-launch mode \(preLaunchMode)")
            } else {
                restoreNative1512x982()
            }
        }
    }

    // MARK: - Menu Bar Agent Mode

    func enterMenuBarAgentMode() {
        isMinimizedAgent = true
        NSApp.setActivationPolicy(.accessory)
        for window in NSApp.windows where window.canBecomeMain {
            window.orderOut(nil)
        }
    }

    func exitMenuBarAgentMode() {
        isMinimizedAgent = false
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        for window in NSApp.windows where window.canBecomeMain {
            window.makeKeyAndOrderFront(nil)
        }
    }

    // MARK: - Heavy Apps & Force Stop

    func openHeavyAppsSheet() {
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .map { app -> HeavyAppInfo in
                let name = app.localizedName ?? app.bundleIdentifier ?? "PID \(app.processIdentifier)"
                let rss = MemoryMonitor.rssMB(for: app.processIdentifier)
                let protected = MemoryMonitor.isProtectedApp(name: name, bundleID: app.bundleIdentifier)
                return HeavyAppInfo(
                    pid: app.processIdentifier,
                    name: name,
                    bundleIdentifier: app.bundleIdentifier,
                    rssMB: rss,
                    isProtected: protected
                )
            }
            .sorted { $0.rssMB > $1.rssMB }
        heavyApps = Array(apps.prefix(20))
        showingHeavyAppsSheet = true
    }

    func quitAppSafely(_ appInfo: HeavyAppInfo) {
        guard !appInfo.isProtected else { return }
        if let app = NSRunningApplication(processIdentifier: appInfo.pid) {
            app.terminate()
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(800))
                self?.openHeavyAppsSheet()
                self?.refreshMemory()
            }
        }
    }

    func openForceStopSheet() {
        let exe = config.gameExePath
        Task.detached {
            let procs = MemoryMonitor.findMatchingGameProcesses(exePath: exe)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.matchingGameProcesses = procs
                self.showingForceStopSheet = true
            }
        }
    }

    func forceStopConfirmedProcesses() {
        let pids = matchingGameProcesses.map(\.pid)
        let shouldRestore = (config.displaySwitchMode == .autoSwitch16By9)
        let preLaunch = savedPreLaunchModeNumber
        Task.detached {
            for pid in pids {
                kill(pid, SIGTERM)
            }
            try? await Task.sleep(for: .seconds(2))
            for pid in pids {
                if kill(pid, 0) == 0 {
                    kill(pid, SIGKILL)
                }
            }
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isGameRunning = false
                self.launchedPID = nil
                self.matchingGameProcesses = []
                self.showingForceStopSheet = false
                self.statusBanner = "Sent stop signal to \(pids.count) process(es)."
                if shouldRestore {
                    self.restoreDisplayOnExit(preLaunchMode: preLaunch)
                }
                self.exitMenuBarAgentMode()
            }
        }
    }

    // MARK: - Log Tailer & Filtering

    func loadLogTail(url: URL) {
        activeLogURL = url
        logEntries.removeAll()
        liveMetrics = LiveMetrics()
        lastLogOffset = 0
        partialLogLine = ""
        readNewLogBytes(from: url)
    }

    func startLogTailer(url: URL) {
        stopLogTailer()
        tailTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.readNewLogBytes(from: url)
                try? await Task.sleep(for: .milliseconds(750))
            }
        }
    }

    func stopLogTailer() {
        tailTask?.cancel()
        tailTask = nil
    }

    private func readNewLogBytes(from url: URL) {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return }
        defer { try? handle.close() }
        do {
            let fileSize = try handle.seekToEnd()
            if fileSize < lastLogOffset {
                lastLogOffset = 0
                partialLogLine = ""
            }
            guard fileSize > lastLogOffset else { return }
            try handle.seek(toOffset: lastLogOffset)
            let data = handle.readDataToEndOfFile()
            lastLogOffset += UInt64(data.count)

            guard let chunk = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else { return }
            let combined = partialLogLine + chunk
            var lines = combined.components(separatedBy: .newlines)
            if !combined.hasSuffix("\n") && !combined.hasSuffix("\r") {
                partialLogLine = lines.popLast() ?? ""
            } else {
                partialLogLine = ""
            }

            for line in lines where !line.isEmpty {
                let category = LogLineParser.classify(line)
                logEntries.append(LogEntry(rawText: LogLineParser.stripANSI(line), category: category))
                LogLineParser.ingest(line: line, into: &liveMetrics, frameGenerationEnabled: config.frameGeneration)
                if let left = liveMetrics.shadersLeft {
                    if left > 0 {
                        sawPendingShaders = true
                    } else if sawPendingShaders && shaderDoneTimestamp == nil {
                        shaderDoneTimestamp = ISO8601DateFormatter().string(from: Date())
                    }
                }
            }
            if logEntries.count > 1000 {
                logEntries.removeFirst(logEntries.count - 1000)
            }
        } catch {
            // Transient file read errors during rotation are ignored.
        }
    }

    var filteredLogEntries: [LogEntry] {
        let base = logEntries.suffix(100)
        return base.filter { entry in
            switch logFilter {
            case .all: break
            case .errors: guard entry.category == .error else { return false }
            case .memory: guard entry.category == .memory else { return false }
            case .hitches: guard entry.category == .hitch else { return false }
            case .shaders: guard entry.category == .shader else { return false }
            }
            if !logSearchText.trimmingCharacters(in: .whitespaces).isEmpty {
                return entry.rawText.localizedCaseInsensitiveContains(logSearchText)
            }
            return true
        }
    }

    // MARK: - 60-Second Benchmark

    func startBenchmark60s() {
        guard !isBenchmarkActive else { return }
        if liveMetrics.isCompilingShaders {
            statusBanner = "Waiting for shader compilation to settle (\(liveMetrics.shadersLeft ?? 0) left)..."
        }
        isBenchmarkActive = true
        benchmarkRemainingSeconds = 60
        benchmarkStartFrameSummaryCount = liveMetrics.frameSummarySamples.count
        benchmarkStartHitchCount = liveMetrics.hitchCount

        benchmarkTask?.cancel()
        benchmarkTask = Task { [weak self] in
            // Wait up to a brief check if shaders are compiling, or proceed immediately when settled.
            while let self, !Task.isCancelled, self.benchmarkRemainingSeconds > 0 {
                try? await Task.sleep(for: .seconds(1))
                self.benchmarkRemainingSeconds -= 1
            }
            guard let self, !Task.isCancelled else { return }
            self.finishBenchmark()
        }
    }

    func cancelBenchmark() {
        benchmarkTask?.cancel()
        benchmarkTask = nil
        isBenchmarkActive = false
        benchmarkRemainingSeconds = 0
    }

    func finishBenchmark() {
        isBenchmarkActive = false
        benchmarkRemainingSeconds = 0
        let newSamples = Array(liveMetrics.frameSummarySamples.dropFirst(min(benchmarkStartFrameSummaryCount, liveMetrics.frameSummarySamples.count)))
        let hitches = max(0, liveMetrics.hitchCount - benchmarkStartHitchCount)

        let summary: ParsedScoreSummary?
        if let logURL = activeLogURL,
           let scriptScore = BenchScorer.runScoreBenchScript(repoPath: config.winMacRepoPath, logPath: logURL.path) {
            summary = scriptScore
        } else {
            summary = BenchScorer.score(samples: newSamples.isEmpty ? liveMetrics.frameSummarySamples : newSamples)
        }

        guard let summary else {
            statusBanner = "Benchmark finished, but no `metal frame summary` samples were found yet."
            return
        }

        let logFileName = activeLogURL?.lastPathComponent ?? "live-session"
        let inferredTitle = activeLogURL != nil
            ? BenchScorer.inferPresetTitle(fromLogFileName: logFileName)
            : config.preset.title
        let record = BenchmarkRecord(
            presetTitle: inferredTitle,
            resolutionSummary: config.resolutionSummary,
            logFileName: logFileName,
            sampleCount: summary.sampleCount,
            minFPS: summary.minFPS,
            p5FPS: summary.p5FPS,
            p10FPS: summary.p10FPS,
            medianFPS: summary.medianFPS,
            meanFPS: summary.meanFPS,
            pct20: summary.pct20,
            pct25: summary.pct25,
            pct30: summary.pct30,
            hitchCount: hitches,
            peakRAMGB: max(sessionPeakRAMGB, memory.usedGB),
            source: summary.source
        )
        benchmarkRecords.insert(record, at: 0)
        try? BenchScorer.saveRecords(benchmarkRecords)
        statusBanner = String(format: "Saved benchmark (%@): %.1f med / %.1f mean FPS (%d hitches).", inferredTitle, record.medianFPS, record.meanFPS, record.hitchCount)
    }

    func scoreLatestLogNow() {
        guard let url = activeLogURL ?? WinMacDiscovery.latestLogURL(repoPath: config.winMacRepoPath) else {
            alertMessage = "No session log found in \(config.winMacRepoPath)/bench-logs/."
            return
        }
        let repo = config.winMacRepoPath
        let inferredTitle = BenchScorer.inferPresetTitle(fromLogFileName: url.lastPathComponent)
        let resSummary = url.lastPathComponent.lowercased().contains("936p") ? "1664x936" : (url.lastPathComponent.lowercased().contains("720p") ? "1280x720" : config.resolutionSummary)
        let peakRAM = max(sessionPeakRAMGB, memory.usedGB)

        Task.detached {
            let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            let hitches = LogLineParser.countHitches(in: text)
            let scriptScore = BenchScorer.runScoreBenchScript(repoPath: repo, logPath: url.path)
            let score = scriptScore ?? BenchScorer.score(samples: LogLineParser.parseFrameSummaries(from: text))
            await MainActor.run { [weak self] in
                guard let self else { return }
                guard let score else {
                    self.alertMessage = "Log \(url.lastPathComponent) has no `metal frame summary` data yet."
                    return
                }
                let record = BenchmarkRecord(
                    presetTitle: inferredTitle,
                    resolutionSummary: resSummary,
                    logFileName: url.lastPathComponent,
                    sampleCount: score.sampleCount,
                    minFPS: score.minFPS,
                    p5FPS: score.p5FPS,
                    p10FPS: score.p10FPS,
                    medianFPS: score.medianFPS,
                    meanFPS: score.meanFPS,
                    pct20: score.pct20,
                    pct25: score.pct25,
                    pct30: score.pct30,
                    hitchCount: hitches,
                    peakRAMGB: peakRAM,
                    source: score.source
                )
                self.benchmarkRecords.insert(record, at: 0)
                try? BenchScorer.saveRecords(self.benchmarkRecords)
                self.statusBanner = "Scored \(url.lastPathComponent) as \(inferredTitle) via \(score.source)."
            }
        }
    }

    func deleteBenchmarkRecord(_ record: BenchmarkRecord) {
        benchmarkRecords = BenchScorer.removeRecord(id: record.id, from: benchmarkRecords)
        try? BenchScorer.saveRecords(benchmarkRecords)
        statusBanner = "Deleted benchmark row for \(record.logFileName)."
    }

    func clearAllBenchmarkRecords() {
        benchmarkRecords.removeAll()
        try? BenchScorer.saveRecords(benchmarkRecords)
        statusBanner = "Cleared all benchmark records."
    }

    // MARK: - Backups

    func backupNow(label: String = "manual") {
        do {
            let item = try SaveBackupManager.createBackup(
                savesPath: config.savesPath,
                settingsIniPath: config.settingsIniPath,
                label: label,
                isAuto: false
            )
            refreshBackups()
            statusBanner = "Created backup: \(item.fileName)"
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    func restoreBackup(_ backup: BackupItem) {
        do {
            let safety = try SaveBackupManager.restore(
                backup: backup,
                toSavesPath: config.savesPath,
                settingsIniPath: config.settingsIniPath,
                isGameRunning: isGameRunning
            )
            refreshBackups()
            statusBanner = "Restored \(backup.fileName). Safety copy saved as \(safety.fileName)."
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    func openBackupsFolder() {
        if let url = try? SaveBackupManager.ensureBackupFolder() {
            NSWorkspace.shared.open(url)
        }
    }

    func revealActiveLogInFinder() {
        guard let url = activeLogURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func copyCommunityBenchmarkCard(for record: BenchmarkRecord? = nil) {
        guard let target = record ?? benchmarkRecords.first else {
            alertMessage = "No benchmark record available yet. Run a 60s benchmark or click Score Latest Log first."
            return
        }
        let backendName = URL(fileURLWithPath: config.winMacRepoPath).lastPathComponent
        let keyFlags = config.buildEnvironment(supportedFlags: discovery.supportedFlags)
            .filter { $0.key != "WINMAC_GAME_EXE" && $0.key != "WINMAC_KEYS" }
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: " ")
        let card = BenchScorer.markdownBenchmarkCard(
            record: target,
            macOSVersion: ProcessInfo.processInfo.operatingSystemVersionString,
            backendLabel: backendName,
            commit: discovery.winMacCommit,
            flagsSummary: keyFlags
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(card, forType: .string)
        statusBanner = "Copied Community Benchmark Card (Markdown) for \(target.logFileName)."
    }

    func copyDiagnosticSummary() {
        let lines = [
            "M4Vice Diagnostic Summary",
            "Host: \(macProfile.badgeText), macOS \(ProcessInfo.processInfo.operatingSystemVersionString)",
            "WinMac Repo: \(PathDisplayFormatter.displayPath(config.winMacRepoPath)) (commit \(discovery.winMacCommit))",
            "Preset: \(config.preset.title) | Resolution: \(config.resolutionSummary)",
            String(format: "Memory: %.1f/%.1f GB used (wired %.1f, compressed %.1f, swap %.2f GB) | Pressure: %@",
                   memory.usedGB, memory.totalGB, memory.wiredGB, memory.compressedGB, memory.swapUsedGB, memory.pressure.rawValue),
            "Thermal: \(memory.thermalStateLabel) | Battery: \(memory.onBattery) | Low Power: \(memory.isLowPowerMode)",
            "Display Mode: \(currentDisplayModeNumber.map(String.init) ?? "unknown")",
            "Active Log: \(activeLogURL.map { PathDisplayFormatter.displayPath($0.path) } ?? "none")",
            "Live FPS: \(liveMetrics.realFPS.map { String(format: "%.1f", $0) } ?? "--") | FG Est: \(liveMetrics.estimatedShownFPS.map { String(format: "%.1f", $0) } ?? "--") | Hitches: \(liveMetrics.hitchCount)",
            "Launch Command: \(config.buildShellCommand(logTag: config.makeLogTag(), supportedFlags: discovery.supportedFlags))"
        ]
        let redacted = PathDisplayFormatter.redactAllUserPaths(in: lines.joined(separator: "\n"))
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(redacted, forType: .string)
        statusBanner = "Copied diagnostic summary to clipboard."
    }

    private func makeCrashDiagnosticsInput() -> CrashDiagnosticsInput {
        let errorCount = logEntries.filter { $0.category == .error }.count
        return CrashDiagnosticsInput(
            appVersion: currentAppVersion,
            backendName: URL(fileURLWithPath: config.winMacRepoPath).lastPathComponent,
            commitHash: discovery.winMacCommit,
            macHardwareBadge: macProfile.badgeText,
            macOSVersion: ProcessInfo.processInfo.operatingSystemVersionString,
            presetTitle: config.preset.title,
            resolutionSummary: config.resolutionSummary,
            drawScale: config.drawScale,
            upscalerLabel: config.upscaler.label,
            frameGenerationEnabled: config.frameGeneration,
            envVars: config.buildEnvironment(supportedFlags: discovery.supportedFlags),
            realFPS: liveMetrics.realFPS,
            estimatedShownFPS: liveMetrics.estimatedShownFPS,
            hitchCount: liveMetrics.hitchCount,
            errorCount: errorCount,
            logEntries: logEntries
        )
    }

    func copyCrashDiagnostics() {
        let input = makeCrashDiagnosticsInput()
        Task { [weak self] in
            let report = await CrashDiagnosticsExporter.generateReportAsync(input)
            guard let self else { return }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(report, forType: .string)
            self.triggerDiagnosticsCopiedFeedback()
            self.statusBanner = "Copied crash diagnostics report to clipboard (paths redacted)."
        }
    }

    func saveCrashDiagnosticsReport() {
        let input = makeCrashDiagnosticsInput()
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = CrashDiagnosticsExporter.defaultFileName()
        panel.prompt = "Save Report"
        if panel.runModal() == .OK, let destinationURL = panel.url {
            Task { [weak self] in
                let report = await CrashDiagnosticsExporter.generateReportAsync(input)
                let writeResult: Result<Void, Error> = await Task.detached(priority: .userInitiated) {
                    Result {
                        try report.write(to: destinationURL, atomically: true, encoding: .utf8)
                    }
                }.value
                guard let self else { return }
                switch writeResult {
                case .success:
                    self.statusBanner = "Saved diagnostics report: \(destinationURL.lastPathComponent)"
                case .failure(let error):
                    self.alertMessage = "Failed to save diagnostics report: \(error.localizedDescription)"
                }
            }
        }
    }

    private func triggerDiagnosticsCopiedFeedback() {
        diagnosticsToastTask?.cancel()
        withAnimation(.easeInOut(duration: 0.16)) {
            diagnosticsCopiedRecently = true
        }
        diagnosticsToastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            guard let self, !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                self.diagnosticsCopiedRecently = false
            }
        }
    }

    func chooseGameExecutable() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Select Game Executable"
        if panel.runModal() == .OK, let url = panel.url {
            config.gameExePath = url.path
            saveConfig()
            refreshAll()
        }
    }

    func chooseSettingsIni() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Select settings.ini"
        if panel.runModal() == .OK, let url = panel.url {
            config.settingsIniPath = url.path
            saveConfig()
            refreshSettingsIni()
        }
    }
}
