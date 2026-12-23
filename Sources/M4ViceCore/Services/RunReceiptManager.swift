import Foundation

public struct RunReceipt: Identifiable, Codable, Sendable, Equatable {
    public let id: UUID
    public let startedAt: Date
    public var endedAt: Date?
    public let profileName: String
    public let backendName: String
    public let commit: String
    public let logFileName: String
    public let envDiffVsBaseline: [String]
    public let startRAMGB: Double
    public var endRAMGB: Double?
    public var shaderDoneTimestamp: String?
    public var userNotes: String
    public var receiptFileName: String

    public init(
        id: UUID = UUID(),
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        profileName: String,
        backendName: String,
        commit: String,
        logFileName: String,
        envDiffVsBaseline: [String],
        startRAMGB: Double,
        endRAMGB: Double? = nil,
        shaderDoneTimestamp: String? = nil,
        userNotes: String = "",
        receiptFileName: String
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.profileName = profileName
        self.backendName = backendName
        self.commit = commit
        self.logFileName = logFileName
        self.envDiffVsBaseline = envDiffVsBaseline
        self.startRAMGB = startRAMGB
        self.endRAMGB = endRAMGB
        self.shaderDoneTimestamp = shaderDoneTimestamp
        self.userNotes = userNotes
        self.receiptFileName = receiptFileName
    }
}

public enum RunReceiptManager {
    public static var receiptsDirectoryURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport
            .appendingPathComponent("M4Vice", isDirectory: true)
            .appendingPathComponent("run-receipts", isDirectory: true)
    }

    public static func envDiff(current: LaunchConfig, supportedFlags: Set<String>) -> [String] {
        let baseDict = Dictionary(
            uniqueKeysWithValues: LaunchConfig.preset(.aliveFast, base: current)
                .buildEnvironment(supportedFlags: supportedFlags)
        )
        let curDict = Dictionary(
            uniqueKeysWithValues: current.buildEnvironment(supportedFlags: supportedFlags)
        )
        let allKeys = Set(baseDict.keys).union(curDict.keys).sorted()
        var diffs: [String] = []
        for k in allKeys where k != "WINMAC_GAME_EXE" {
            let bv = baseDict[k]
            let cv = curDict[k]
            if bv != cv {
                diffs.append("\(k): \(bv ?? "<unset>") → \(cv ?? "<unset>")")
            }
        }
        return diffs
    }

    public static func formatMarkdown(_ receipt: RunReceipt) -> String {
        let iso = ISO8601DateFormatter()
        let diffText = receipt.envDiffVsBaseline.isEmpty
            ? "  - *(Exact baseline — zero diff)*"
            : receipt.envDiffVsBaseline.map { "  - `\($0)`" }.joined(separator: "\n")
        let endRAM = receipt.endRAMGB.map { String(format: "%.1f GB", $0) } ?? "pending"
        let ended = receipt.endedAt.map { iso.string(from: $0) } ?? "active / not ended"
        let shaderDone = receipt.shaderDoneTimestamp ?? "not observed"
        let notes = receipt.userNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "_(none)_"
            : receipt.userNotes.trimmingCharacters(in: .whitespacesAndNewlines)

        return """
        # M4Vice Run Receipt — \(receipt.profileName)
        - **Started:** \(iso.string(from: receipt.startedAt))
        - **Ended:** \(ended)
        - **Backend:** `\(receipt.backendName)` (`\(receipt.commit)`)
        - **Log File:** `\(receipt.logFileName)`
        - **Start RAM (System Used):** \(String(format: "%.1f GB", receipt.startRAMGB))
        - **End RAM (System Used):** \(endRAM)
        - **Shader Done Timestamp:** \(shaderDone)
        - **Env Diff vs Baseline:**
        \(diffText)
        - **Notes:** \(notes)
        """
    }

    public static func makeFileName(profileTag: String, date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd-HHmmss"
        return "\(f.string(from: date))-\(profileTag)-receipt.md"
    }

    @discardableResult
    public static func write(_ receipt: RunReceipt, directory: URL = receiptsDirectoryURL) throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(receipt.receiptFileName)
        let md = formatMarkdown(receipt) + "\n"
        try md.write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}
