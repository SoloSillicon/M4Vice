import Foundation

public struct ParsedScoreSummary: Sendable, Equatable {
    public let sampleCount: Int
    public let minFPS: Double
    public let p5FPS: Double
    public let p10FPS: Double
    public let medianFPS: Double
    public let meanFPS: Double
    public let pct20: Double
    public let pct25: Double
    public let pct30: Double
    public let source: String

    public init(
        sampleCount: Int,
        minFPS: Double,
        p5FPS: Double,
        p10FPS: Double,
        medianFPS: Double,
        meanFPS: Double,
        pct20: Double,
        pct25: Double,
        pct30: Double,
        source: String
    ) {
        self.sampleCount = sampleCount
        self.minFPS = minFPS
        self.p5FPS = p5FPS
        self.p10FPS = p10FPS
        self.medianFPS = medianFPS
        self.meanFPS = meanFPS
        self.pct20 = pct20
        self.pct25 = pct25
        self.pct30 = pct30
        self.source = source
    }
}

public enum LogLineParser {
    public static func stripANSI(_ line: String) -> String {
        guard line.contains("\u{1B}[") else { return line }
        guard let regex = try? NSRegularExpression(pattern: "\\x1B\\[[0-9;]*m") else { return line }
        let range = NSRange(line.startIndex..., in: line)
        return regex.stringByReplacingMatches(in: line, range: range, withTemplate: "")
    }

    public static func classify(_ rawLine: String) -> LogCategory {
        let line = stripANSI(rawLine)
        let lower = line.lowercased()
        if lower.contains("metal hitch") || lower.contains("hitch:") {
            return .hitch
        }
        if line.contains("FPS_SAMPLE") || line.contains("metal frame summary") {
            return .fps
        }
        if line.contains("SHADER_SAMPLE") || lower.contains("shader") || lower.contains("pipeline") {
            return .shader
        }
        if lower.contains("error") || lower.contains("panic") || lower.contains("fault") || lower.contains("crash") || lower.contains("failed") || lower.contains("gpu_errors=1") {
            return .error
        }
        if lower.contains("memlog") || lower.contains("memory") || lower.contains("wired") || lower.contains("residency") || lower.contains("mib") || lower.contains("gib") || lower.contains("evict") {
            return .memory
        }
        return .info
    }

    /// Parses a single key=value token from a whitespace-delimited log line.
    public static func extractDouble(key: String, from line: String) -> Double? {
        let prefix = key + "="
        guard let range = line.range(of: prefix) else { return nil }
        let rest = line[range.upperBound...]
        let valueStr = rest.prefix(while: { $0.isNumber || $0 == "." || $0 == "-" })
        return Double(valueStr)
    }

    public static func extractInt(key: String, from line: String) -> Int? {
        guard let d = extractDouble(key: key, from: line) else { return nil }
        return Int(d)
    }

    /// Applies one log line to a LiveMetrics snapshot (mutates in place for speed).
    public static func ingest(line rawLine: String, into metrics: inout LiveMetrics, frameGenerationEnabled: Bool) {
        let line = stripANSI(rawLine)

        if line.contains("FPS_SAMPLE ") {
            if let dur = extractDouble(key: "duration", from: line), dur > 0,
               let real = extractDouble(key: "real", from: line) {
                let realFPS = real / dur
                let gen = extractDouble(key: "generated", from: line) ?? 0
                let genFPS = gen / dur
                metrics.realFPS = realFPS
                metrics.generatedFPS = genFPS
                metrics.estimatedShownFPS = realFPS + genFPS
                metrics.frameTimeMS = realFPS > 0 ? (1000.0 / realFPS) : nil
                metrics.lastSource = "FPS_SAMPLE (1s)"
            }
            if let maxMS = extractDouble(key: "max_ms", from: line) {
                metrics.maxFrameMS = maxMS
            }
            if let q = extractInt(key: "queue", from: line) {
                metrics.shadersLeft = q
            }
            if let b = extractInt(key: "built", from: line) {
                metrics.shadersBuilt = b
            }
            return
        }

        if line.contains("SHADER_SAMPLE ") {
            if let q = extractInt(key: "queue", from: line) {
                metrics.shadersLeft = q
            }
            if let b = extractInt(key: "built", from: line) {
                metrics.shadersBuilt = b
            }
            return
        }

        if line.contains("metal frame summary") {
            if let fps = extractDouble(key: "fps", from: line),
               let fm = extractDouble(key: "frame_ms", from: line) {
                let gpu = extractDouble(key: "gpu_ms", from: line) ?? 0
                metrics.frameSummarySamples.append(FrameSummarySample(fps: fps, frameMS: fm, gpuMS: gpu))
                if metrics.realFPS == nil || metrics.lastSource == "metal frame summary (5s)" {
                    metrics.realFPS = fps
                    metrics.estimatedShownFPS = frameGenerationEnabled ? (fps * 2.0) : fps
                    metrics.frameTimeMS = fm
                    metrics.lastSource = "metal frame summary (5s)"
                }
                metrics.gpuTimeMS = gpu
            }
            return
        }

        if line.contains("metal hitch:") {
            metrics.hitchCount += 1
        }
    }

    public static func parseFrameSummaries(from text: String) -> [FrameSummarySample] {
        var samples: [FrameSummarySample] = []
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = stripANSI(String(raw))
            guard line.contains("metal frame summary") else { continue }
            guard let fps = extractDouble(key: "fps", from: line),
                  let fm = extractDouble(key: "frame_ms", from: line) else { continue }
            let gpu = extractDouble(key: "gpu_ms", from: line) ?? 0
            samples.append(FrameSummarySample(fps: fps, frameMS: fm, gpuMS: gpu))
        }
        return samples
    }

    public static func countHitches(in text: String) -> Int {
        var count = 0
        for raw in text.split(whereSeparator: \.isNewline) {
            if stripANSI(String(raw)).contains("metal hitch:") {
                count += 1
            }
        }
        return count
    }
}

public enum BenchScorer {
    public static var benchmarksFileURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport
            .appendingPathComponent("M4Vice", isDirectory: true)
            .appendingPathComponent("benchmarks.json")
    }

    /// Infers the preset title from a bench log filename tag so Score Latest Log never mislabels old logs.
    public static func inferPresetTitle(fromLogFileName fileName: String) -> String {
        let lower = fileName.lowercased()
        if lower.contains("balanced-936p") || lower.contains("base-16gb-keeper") || lower.contains("step1-cull0") {
            return PresetID.balanced936p.title
        }
        if lower.contains("balanced-performance") || lower.contains("safe-57fps") {
            return PresetID.balancedPerformance.title
        }
        if lower.contains("detailed-draft") {
            return PresetID.detailed.title
        }
        if lower.contains("full-performance-draft") {
            return PresetID.fullPerformance.title
        }
        if lower.contains("for-this-mac") {
            return PresetID.forThisMac.title
        }
        if lower.contains("smooth-crisp-720p-metalfx") || lower.contains("smooth-crisp") {
            return PresetID.smoothCrisp.title
        }
        if lower.contains("calm-trees-720p") || lower.contains("calm-trees") {
            return PresetID.calmTrees.title
        }
        if lower.contains("ab1-fg-hitch-skip") {
            return PresetID.ab1FGHitchSkip.title
        }
        if lower.contains("ab2-tex-heap-cache") {
            return PresetID.ab2TexHeapCache.title
        }
        if lower.contains("ab3-wait-for-cull") {
            return PresetID.ab3WaitForCull.title
        }
        if lower.contains("baseline-720p") || lower.contains("alive-fast-720p") || lower.contains("alive-fast") {
            return PresetID.aliveFast.title
        }
        if lower.contains("m4-potential-720p") || lower.contains("m4-potential") {
            return "M4 Potential (Legacy)"
        }
        if lower.contains("alive-720p") || lower.contains("-alive") {
            return PresetID.alive.title
        }
        if lower.contains("sharp-936p") || lower.contains("-sharp") {
            return PresetID.sharpSmooth.title
        }
        if lower.contains("max-smooth") || lower.contains("smooth-720p") {
            return PresetID.maxSmooth.title
        }
        return PresetID.custom.title
    }

    /// Generates a clean Markdown block ready for GitHub PRs or MetalWatch VI.
    public static func markdownBenchmarkCard(
        record: BenchmarkRecord,
        chip: String = "Apple M4 (10-core CPU / 10-core GPU)",
        ramGB: Int = 16,
        macOSVersion: String,
        backendLabel: String,
        commit: String,
        flagsSummary: String
    ) -> String {
        """
        ### M4Vice Benchmark — \(record.presetTitle)
        - **Chip / RAM:** \(chip) · \(ramGB) GB unified memory
        - **macOS:** \(macOSVersion)
        - **WinMac Backend:** `\(backendLabel)` (`\(commit)`)
        - **Preset / Flags:** \(record.resolutionSummary) · `\(flagsSummary)`
        - **Real FPS (5s windows, n=\(record.sampleCount)):** Min **\(String(format: "%.1f", record.minFPS))** · p5 **\(String(format: "%.1f", record.p5FPS))** · Med **\(String(format: "%.1f", record.medianFPS))** · Mean **\(String(format: "%.1f", record.meanFPS))**
        - **Hitches (>100 ms):** \(record.hitchCount)
        - **Peak Metal/System RAM:** \(String(format: "%.1f GB", record.peakRAMGB))
        - **Log File:** `\(record.logFileName)` *(scored via \(record.source))*
        """
    }

    /// Computes identical statistics to tools/macos/score-bench.sh directly from `metal frame summary` lines.
    /// Explicitly ignores `FPS_SAMPLE` and `SHADER_SAMPLE`.
    public static func score(samples: [FrameSummarySample], source: String = "Swift scorer") -> ParsedScoreSummary? {
        guard !samples.isEmpty else { return nil }
        let sorted = samples.map(\.fps).sorted()
        let n = sorted.count
        let sum = sorted.reduce(0, +)
        let p5Idx = min(n - 1, Int(Double(n) * 0.05))
        let p10Idx = min(n - 1, Int(Double(n) * 0.10))
        let median: Double = (n % 2 == 1)
            ? sorted[(n - 1) / 2]
            : (sorted[n / 2 - 1] + sorted[n / 2]) / 2.0
        let c20 = sorted.filter { $0 >= 20 }.count
        let c25 = sorted.filter { $0 >= 25 }.count
        let c30 = sorted.filter { $0 >= 30 }.count

        return ParsedScoreSummary(
            sampleCount: n,
            minFPS: sorted[0],
            p5FPS: sorted[p5Idx],
            p10FPS: sorted[p10Idx],
            medianFPS: median,
            meanFPS: sum / Double(n),
            pct20: Double(c20) * 100.0 / Double(n),
            pct25: Double(c25) * 100.0 / Double(n),
            pct30: Double(c30) * 100.0 / Double(n),
            source: source
        )
    }

    /// Parses the stdout of tools/macos/score-bench.sh:
    /// `foo.log: n=12 min=18.2 p5=18.2 p10=19.0 med=21.5 mean=21.3 >=20:75% >=25:17% >=30:0%`
    public static func parseScoreBenchOutput(_ output: String) -> ParsedScoreSummary? {
        let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("no data") else { return nil }
        guard let n = LogLineParser.extractInt(key: "n", from: trimmed), n > 0,
              let minF = LogLineParser.extractDouble(key: "min", from: trimmed),
              let p5 = LogLineParser.extractDouble(key: "p5", from: trimmed),
              let p10 = LogLineParser.extractDouble(key: "p10", from: trimmed),
              let med = LogLineParser.extractDouble(key: "med", from: trimmed),
              let mean = LogLineParser.extractDouble(key: "mean", from: trimmed) else {
            return nil
        }
        let pct20 = LogLineParser.extractDouble(key: ">=20", from: trimmed.replacingOccurrences(of: ">=20:", with: ">=20=")) ?? 0
        let pct25 = LogLineParser.extractDouble(key: ">=25", from: trimmed.replacingOccurrences(of: ">=25:", with: ">=25=")) ?? 0
        let pct30 = LogLineParser.extractDouble(key: ">=30", from: trimmed.replacingOccurrences(of: ">=30:", with: ">=30=")) ?? 0

        return ParsedScoreSummary(
            sampleCount: n,
            minFPS: minF,
            p5FPS: p5,
            p10FPS: p10,
            medianFPS: med,
            meanFPS: mean,
            pct20: pct20,
            pct25: pct25,
            pct30: pct30,
            source: "score-bench.sh"
        )
    }

    public static func runScoreBenchScript(repoPath: String, logPath: String) -> ParsedScoreSummary? {
        let scriptPath = repoPath + "/tools/macos/score-bench.sh"
        guard FileManager.default.isExecutableFile(atPath: scriptPath),
              FileManager.default.fileExists(atPath: logPath) else {
            return nil
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [scriptPath, logPath]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""
            return parseScoreBenchOutput(output)
        } catch {
            return nil
        }
    }

    public static func removeRecord(id: UUID, from records: [BenchmarkRecord]) -> [BenchmarkRecord] {
        records.filter { $0.id != id }
    }

    public static func loadRecords(from url: URL = benchmarksFileURL) -> [BenchmarkRecord] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([BenchmarkRecord].self, from: data)) ?? []
    }

    public static func saveRecords(_ records: [BenchmarkRecord], to url: URL = benchmarksFileURL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(records)
        try data.write(to: url, options: .atomic)
    }
}
