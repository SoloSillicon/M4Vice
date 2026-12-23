import Foundation

public struct ThemeColorToken: Sendable, Equatable, Codable {
    public let hex: String
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(hex: String) {
        self.hex = hex
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.red = Double((value >> 16) & 0xFF) / 255.0
        self.green = Double((value >> 8) & 0xFF) / 255.0
        self.blue = Double(value & 0xFF) / 255.0
    }
}

public enum M4VicePalette {
    // Core palette
    public static let midnightTeal = ThemeColorToken(hex: "#0B1D24")
    public static let coastalSlate = ThemeColorToken(hex: "#132E38")
    public static let sunsetCoral = ThemeColorToken(hex: "#E06D53")
    public static let warmCharcoal = ThemeColorToken(hex: "#161A1D")
    public static let offWhite = ThemeColorToken(hex: "#E6EAEB")

    // Holiday subtle overlay palette (borders & accents only — no animations/particles)
    public static let pineSpruce = ThemeColorToken(hex: "#1E3F35")
    public static let mutedCranberry = ThemeColorToken(hex: "#B84A4A")
    public static let warmCandlelight = ThemeColorToken(hex: "#E5C07B")

    // Subtle seasonal accent tokens
    public static let springSage = ThemeColorToken(hex: "#4C8C73")
    public static let summerAmber = ThemeColorToken(hex: "#D69E56")
    public static let autumnCopper = ThemeColorToken(hex: "#C06B47")
}

public enum SeasonalTheme: String, CaseIterable, Identifiable, Codable, Sendable {
    case none
    case holiday
    case spring
    case summer
    case autumn

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .none: "None"
        case .holiday: "Holiday"
        case .spring: "Spring"
        case .summer: "Summer"
        case .autumn: "Autumn"
        }
    }

    /// Defaults to .holiday in December, .none otherwise.
    public static func defaultForDate(_ date: Date = Date(), calendar: Calendar = .current) -> SeasonalTheme {
        let month = calendar.component(.month, from: date)
        return month == 12 ? .holiday : .none
    }

    /// Subtle border token for cards/dividers.
    public var borderToken: ThemeColorToken {
        switch self {
        case .holiday: M4VicePalette.pineSpruce
        case .spring: M4VicePalette.springSage
        case .summer: M4VicePalette.summerAmber
        case .autumn: M4VicePalette.autumnCopper
        case .none: M4VicePalette.coastalSlate
        }
    }

    /// Subtle accent token for highlights & active indicators.
    public var accentToken: ThemeColorToken {
        switch self {
        case .holiday: M4VicePalette.warmCandlelight
        case .spring: M4VicePalette.springSage
        case .summer: M4VicePalette.summerAmber
        case .autumn: M4VicePalette.autumnCopper
        case .none: M4VicePalette.sunsetCoral
        }
    }

    /// Optional secondary badge/border accent (holiday uses Muted Cranberry).
    public var secondaryAccentToken: ThemeColorToken {
        switch self {
        case .holiday: M4VicePalette.mutedCranberry
        default: M4VicePalette.sunsetCoral
        }
    }
}

public enum SeasonalThemePreference: String, CaseIterable, Identifiable, Codable, Sendable {
    case auto
    case none
    case holiday
    case spring
    case summer
    case autumn

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .auto: "Auto (Holiday in Dec)"
        case .none: "None"
        case .holiday: "Holiday"
        case .spring: "Spring"
        case .summer: "Summer"
        case .autumn: "Autumn"
        }
    }

    public func resolved(date: Date = Date(), calendar: Calendar = .current) -> SeasonalTheme {
        switch self {
        case .auto: SeasonalTheme.defaultForDate(date, calendar: calendar)
        case .none: .none
        case .holiday: .holiday
        case .spring: .spring
        case .summer: .summer
        case .autumn: .autumn
        }
    }
}

public enum SnowfallMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case off
    case subtle

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .off: "Off"
        case .subtle: "Subtle"
        }
    }

    /// Snowfall only renders in December Holiday mode when explicitly set to Subtle,
    /// and disables automatically under Reduce Motion or Low Power Mode.
    public static func isActive(
        mode: SnowfallMode,
        theme: SeasonalTheme,
        reduceMotion: Bool,
        lowPowerMode: Bool
    ) -> Bool {
        mode == .subtle && theme == .holiday && !reduceMotion && !lowPowerMode
    }
}

public struct SetupStateStore: Sendable {
    public static let defaultKey = "M4Vice.HasCompletedSetup.v1"

    public static func hasCompleted(in defaults: UserDefaults = .standard, key: String = defaultKey) -> Bool {
        defaults.bool(forKey: key)
    }

    public static func markCompleted(in defaults: UserDefaults = .standard, key: String = defaultKey) {
        defaults.set(true, forKey: key)
    }

    public static func shouldAutoOpenOnLaunch(in defaults: UserDefaults = .standard, key: String = defaultKey) -> Bool {
        !hasCompleted(in: defaults, key: key)
    }
}

public struct OnboardingChecklist: Sendable, Equatable {
    public let backendConfigured: Bool
    public let executableConfigured: Bool
    public let backupFolderReady: Bool

    public var isReadyToLaunch: Bool {
        backendConfigured && executableConfigured && backupFolderReady
    }

    public init(
        backendConfigured: Bool,
        executableConfigured: Bool,
        backupFolderReady: Bool
    ) {
        self.backendConfigured = backendConfigured
        self.executableConfigured = executableConfigured
        self.backupFolderReady = backupFolderReady
    }
}

public enum SwapBadgeLevel: String, Sendable, Equatable {
    case normal
    case elevated
    case warning

    /// Deterministic swap & thermal severity:
    /// - `< 4 GB` swap (and nominal/fair thermal): `.normal` (neutral/teal)
    /// - `4...7.5 GB` swap (and nominal/fair thermal): `.elevated` (amber)
    /// - `> 7.5 GB` swap OR thermal `.serious`/`.critical`: `.warning`
    public static func evaluate(swapUsedGB: Double, thermalState: String) -> SwapBadgeLevel {
        let lowerThermal = thermalState.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lowerThermal == "serious" || lowerThermal == "critical" {
            return .warning
        }
        if swapUsedGB > 7.5 {
            return .warning
        }
        if swapUsedGB >= 4.0 {
            return .elevated
        }
        return .normal
    }
}

public enum PathDisplayFormatter {
    /// Replaces the current user's home directory prefix with `~` and redacts any other
    /// `/Users/<name>` prefix so public UI copy never exposes hardcoded user paths.
    public static func displayPath(_ path: String, homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path) -> String {
        if path.isEmpty { return "Not configured" }
        if path == homeDirectory { return "~" }
        if path.hasPrefix(homeDirectory + "/") {
            return "~" + path.dropFirst(homeDirectory.count)
        }
        if path.hasPrefix("/Users/") {
            let afterUsers = path.dropFirst("/Users/".count)
            if let slashIndex = afterUsers.firstIndex(of: "/") {
                return "<home>" + afterUsers[slashIndex...]
            }
            return "<home>"
        }
        return path
    }

    /// Redacts every `/Users/<name>/` occurrence inside arbitrary multi-line text (e.g., logs & crash reports)
    /// to `~/`, ensuring personal usernames never leak into exported diagnostics.
    public static func redactAllUserPaths(
        in text: String,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path
    ) -> String {
        var result = text
        if !homeDirectory.isEmpty {
            result = result.replacingOccurrences(of: homeDirectory + "/", with: "~/")
            result = result.replacingOccurrences(of: homeDirectory, with: "~")
        }
        // Catch any remaining /Users/<name>/ segments (e.g., different account or quoted paths)
        guard let regex = try? NSRegularExpression(pattern: #"/Users/[^/\s"'`:;,\)]+/"#) else {
            return result
        }
        let range = NSRange(result.startIndex..., in: result)
        return regex.stringByReplacingMatches(in: result, range: range, withTemplate: "~/")
    }
}
