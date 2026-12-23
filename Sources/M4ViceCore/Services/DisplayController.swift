import Foundation

public struct DisplayControllerResult: Sendable, Equatable {
    public let success: Bool
    public let output: String
    public let errorMessage: String?

    public init(success: Bool, output: String, errorMessage: String? = nil) {
        self.success = success
        self.output = output
        self.errorMessage = errorMessage
    }
}

public enum DisplayController {
    public static let cliPath = DiscoveredCapabilities.betterDisplayCLIPath
    public static let displayMatch = "Built-in"

    /// Parses BetterDisplay `-displayModeList` lines such as:
    /// `61 - 1512x982 HiDPI ProMotion 10bpc Default Native `
    /// `85 - 1920x1080 HiDPI ProMotion 10bpc Current `
    public static func parseModeList(_ raw: String) -> [DisplayMode] {
        var modes: [DisplayMode] = []
        let lines = raw.split(whereSeparator: \.isNewline)
        for lineSub in lines {
            let line = lineSub.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let dashRange = line.range(of: " - ") else { continue }
            guard let modeNum = Int(line[..<dashRange.lowerBound].trimmingCharacters(in: .whitespaces)) else { continue }
            let rest = String(line[dashRange.upperBound...])
            let tokens = rest.split(separator: " ").map(String.init)
            guard let resToken = tokens.first,
                  let xIdx = resToken.firstIndex(of: "x"),
                  let width = Int(resToken[..<xIdx]),
                  let height = Int(resToken[resToken.index(after: xIdx)...]) else {
                continue
            }
            let lower = rest.lowercased()
            let isHiDPI = lower.contains("hidpi")
            let isCurrent = lower.contains("current")
            let isDefaultNative = lower.contains("default native") || (width == 1512 && height == 982 && isHiDPI && lower.contains("promotion"))
            let isUnsafe = lower.contains("unsafe")

            let refreshLabel: String
            if lower.contains("promotion") {
                refreshLabel = "ProMotion"
            } else if let hz = tokens.first(where: { $0.lowercased().hasSuffix("hz") }) {
                refreshLabel = hz
            } else {
                refreshLabel = "Unknown"
            }

            modes.append(DisplayMode(
                number: modeNum,
                width: width,
                height: height,
                isHiDPI: isHiDPI,
                refreshLabel: refreshLabel,
                isCurrent: isCurrent,
                isDefaultNative: isDefaultNative,
                isUnsafe: isUnsafe,
                rawLine: line
            ))
        }
        return modes.sorted { $0.number < $1.number }
    }

    public static func recommendedSixteenByNineModes(from modes: [DisplayMode]) -> [DisplayMode] {
        let filtered = modes.filter { $0.isSixteenByNine && !$0.isUnsafe }
        // Prioritize HiDPI + ProMotion first, then larger resolutions.
        return filtered.sorted { lhs, rhs in
            if lhs.isHiDPI != rhs.isHiDPI { return lhs.isHiDPI }
            let lp = lhs.refreshLabel == "ProMotion"
            let rp = rhs.refreshLabel == "ProMotion"
            if lp != rp { return lp }
            return (lhs.width * lhs.height) < (rhs.width * rhs.height)
        }
    }

    public static func nativeMode(from modes: [DisplayMode]) -> DisplayMode? {
        modes.first(where: { $0.number == DiscoveredCapabilities.nativeDesktopModeNumber }) ??
        modes.first(where: { $0.width == 1512 && $0.height == 982 && $0.isHiDPI && $0.refreshLabel == "ProMotion" })
    }

    public static func setModeCommandString(modeNumber: Int) -> String {
        "\(LaunchConfig.shellQuote(cliPath)) set -nameLike=\"\(displayMatch)\" -displayModeNumber=\(modeNumber)"
    }

    public static func getModeCommandString() -> String {
        "\(LaunchConfig.shellQuote(cliPath)) get -nameLike=\"\(displayMatch)\" -displayModeNumber"
    }

    public static func runCLI(arguments: [String], timeoutSeconds: Double = 4.0) -> DisplayControllerResult {
        guard FileManager.default.isExecutableFile(atPath: cliPath) else {
            return DisplayControllerResult(success: false, output: "", errorMessage: "BetterDisplay CLI not found at \(cliPath)")
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: cliPath)
        process.arguments = arguments

        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe

        do {
            try process.run()
        } catch {
            return DisplayControllerResult(success: false, output: "", errorMessage: error.localizedDescription)
        }

        let deadline = Date().addingTimeInterval(timeoutSeconds)
        while process.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if process.isRunning {
            process.terminate()
            return DisplayControllerResult(success: false, output: "", errorMessage: "BetterDisplay CLI timed out.")
        }

        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        let out = String(data: outData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let err = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if process.terminationStatus == 0 {
            return DisplayControllerResult(success: true, output: out)
        }
        return DisplayControllerResult(
            success: false,
            output: out,
            errorMessage: err.isEmpty ? "BetterDisplay exited with status \(process.terminationStatus)" : err
        )
    }

    public static func fetchCurrentModeNumber() -> Int? {
        let res = runCLI(arguments: ["get", "-nameLike=\(displayMatch)", "-displayModeNumber"])
        guard res.success else { return nil }
        return Int(res.output.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    public static func fetchModeList() -> (modes: [DisplayMode], error: String?) {
        let res = runCLI(arguments: ["get", "-nameLike=\(displayMatch)", "-displayModeList"], timeoutSeconds: 6.0)
        guard res.success else {
            return ([], res.errorMessage ?? "Unable to read BetterDisplay mode list.")
        }
        let modes = parseModeList(res.output)
        if modes.isEmpty {
            return ([], "BetterDisplay returned no display modes.")
        }
        return (modes, nil)
    }

    public static func setModeNumber(_ number: Int) -> DisplayControllerResult {
        runCLI(arguments: ["set", "-nameLike=\(displayMatch)", "-displayModeNumber=\(number)"], timeoutSeconds: 5.0)
    }

    public static func restoreNative1512x982() -> DisplayControllerResult {
        setModeNumber(DiscoveredCapabilities.nativeDesktopModeNumber)
    }
}
