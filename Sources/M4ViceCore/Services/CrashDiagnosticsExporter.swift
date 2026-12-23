import Foundation

public struct CrashDiagnosticsInput: Sendable {
    public let appVersion: String
    public let backendName: String
    public let commitHash: String
    public let macHardwareBadge: String
    public let macOSVersion: String
    public let presetTitle: String
    public let resolutionSummary: String
    public let drawScale: Double
    public let upscalerLabel: String
    public let frameGenerationEnabled: Bool
    public let envVars: [(key: String, value: String)]
    public let realFPS: Double?
    public let estimatedShownFPS: Double?
    public let hitchCount: Int
    public let errorCount: Int
    public let logEntries: [LogEntry]
    public let generatedAt: Date

    public init(
        appVersion: String,
        backendName: String,
        commitHash: String,
        macHardwareBadge: String,
        macOSVersion: String,
        presetTitle: String,
        resolutionSummary: String,
        drawScale: Double,
        upscalerLabel: String,
        frameGenerationEnabled: Bool,
        envVars: [(key: String, value: String)],
        realFPS: Double?,
        estimatedShownFPS: Double?,
        hitchCount: Int,
        errorCount: Int,
        logEntries: [LogEntry],
        generatedAt: Date = Date()
    ) {
        self.appVersion = appVersion
        self.backendName = backendName
        self.commitHash = commitHash
        self.macHardwareBadge = macHardwareBadge
        self.macOSVersion = macOSVersion
        self.presetTitle = presetTitle
        self.resolutionSummary = resolutionSummary
        self.drawScale = drawScale
        self.upscalerLabel = upscalerLabel
        self.frameGenerationEnabled = frameGenerationEnabled
        self.envVars = envVars
        self.realFPS = realFPS
        self.estimatedShownFPS = estimatedShownFPS
        self.hitchCount = hitchCount
        self.errorCount = errorCount
        self.logEntries = logEntries
        self.generatedAt = generatedAt
    }
}

public enum CrashDiagnosticsExporter {
    public static let maxRelevantLogLines = 150

    public static func generateReportAsync(
        _ input: CrashDiagnosticsInput,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path
    ) async -> String {
        await Task.detached(priority: .userInitiated) {
            generateReport(input, homeDirectory: homeDirectory)
        }.value
    }

    public static func generateReport(
        _ input: CrashDiagnosticsInput,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path
    ) -> String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        let relevantLines = input.logEntries
            .filter { entry in
                if entry.category == .error || entry.category == .hitch || entry.category == .memory {
                    return true
                }
                let lower = entry.rawText.lowercased()
                return lower.contains("error")
                    || lower.contains("warn")
                    || lower.contains("fail")
                    || lower.contains("crash")
                    || lower.contains("panic")
                    || lower.contains("fault")
                    || lower.contains("hitch")
            }
            .suffix(maxRelevantLogLines)
            .map(\.rawText)

        let envBlock: String
        if input.envVars.isEmpty {
            envBlock = "(none)"
        } else {
            envBlock = input.envVars
                .map { "\($0.key)=\($0.value)" }
                .joined(separator: "\n")
        }

        let logBlock: String
        if relevantLines.isEmpty {
            logBlock = "(no error, warning, or hitch lines recorded in the current buffer)"
        } else {
            logBlock = relevantLines.joined(separator: "\n")
        }

        let realFPSText = input.realFPS.map { String(format: "%.1f", $0) } ?? "--"
        let fgFPSText = input.estimatedShownFPS.map { String(format: "%.1f", $0) } ?? "--"

        let sections: [String] = [
            "# M4Vice Crash Diagnostics Report",
            "Generated: \(iso.string(from: input.generatedAt))",
            "",
            "## Environment",
            "- **M4Vice Version:** \(input.appVersion)",
            "- **Backend:** \(input.backendName) (`\(input.commitHash)`)",
            "- **Mac Hardware:** \(input.macHardwareBadge)",
            "- **macOS:** \(input.macOSVersion)",
            "",
            "## Active Preset & Graphics",
            "- **Preset:** \(input.presetTitle)",
            "- **Resolution:** \(input.resolutionSummary)",
            String(format: "- **Draw Scale:** %.2f", input.drawScale),
            "- **Upscaling Mode:** \(input.upscalerLabel)",
            "- **Frame Generation:** \(input.frameGenerationEnabled ? "ON" : "OFF")",
            "",
            "## Last Summary Metrics",
            "- **Real FPS:** \(realFPSText)",
            "- **Est. Shown (FG):** \(fgFPSText)",
            "- **Hitches (>100 ms):** \(input.hitchCount)",
            "- **Error Lines:** \(input.errorCount)",
            "",
            "## Active Environment Flags",
            "```",
            envBlock,
            "```",
            "",
            "## Recent Error / Warning / Hitch Logs (last \(relevantLines.count) of max \(maxRelevantLogLines))",
            "```",
            logBlock,
            "```"
        ]

        let rawMarkdown = sections.joined(separator: "\n")
        return PathDisplayFormatter.redactAllUserPaths(in: rawMarkdown, homeDirectory: homeDirectory)
    }

    public static func defaultFileName(date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmm"
        return "m4vice-diagnostics-\(formatter.string(from: date)).md"
    }
}
