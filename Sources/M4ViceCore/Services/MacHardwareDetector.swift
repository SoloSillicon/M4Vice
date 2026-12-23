import Foundation
import Darwin

public struct MacHardwareProfile: Sendable, Equatable {
    public let chipBrand: String
    public let memoryGB: Int
    public let cpuFamily: Int?
    public let physicalCores: Int?
    public let logicalCores: Int?
    public let isTranslated: Bool
    public let recommendedPreset: PresetID
    public let fallbackPreset: PresetID
    public let hasLimitedMemoryHeadroom: Bool
    public let reason: String
    public let isFallback: Bool

    public var badgeText: String {
        if memoryGB > 0 {
            return "\(chipBrand) · \(memoryGB) GB"
        }
        return chipBrand
    }

    public init(
        chipBrand: String,
        memoryGB: Int,
        cpuFamily: Int? = nil,
        physicalCores: Int? = nil,
        logicalCores: Int? = nil,
        isTranslated: Bool = false,
        recommendedPreset: PresetID,
        fallbackPreset: PresetID = .balancedPerformance,
        hasLimitedMemoryHeadroom: Bool = false,
        reason: String,
        isFallback: Bool
    ) {
        self.chipBrand = chipBrand
        self.memoryGB = memoryGB
        self.cpuFamily = cpuFamily
        self.physicalCores = physicalCores
        self.logicalCores = logicalCores
        self.isTranslated = isTranslated
        self.recommendedPreset = recommendedPreset
        self.fallbackPreset = fallbackPreset
        self.hasLimitedMemoryHeadroom = hasLimitedMemoryHeadroom
        self.reason = reason
        self.isFallback = isFallback
    }
}

public enum MacHardwareDetector {
    /// Apple Silicon M1 CPU family identifier (Firestorm/Icestorm).
    private static let appleM1CPUFamily = 0x1B58_8BB3

    public static func detect() -> MacHardwareProfile {
        let chip = readSysctlString("machdep.cpu.brand_string") ?? ""
        let bytes = ProcessInfo.processInfo.physicalMemory
        let gb = max(0, Int((Double(bytes) / 1_073_741_824.0).rounded()))
        let cpuFamily = readSysctlInt("hw.cpufamily")
        let physicalCores = readSysctlInt("hw.physicalcpu")
        let logicalCores = readSysctlInt("hw.logicalcpu")
        let isTranslated = (readSysctlInt("sysctl.proc_translated") ?? 0) == 1
        return recommend(
            chipBrand: chip,
            memoryGB: gb,
            cpuFamily: cpuFamily,
            physicalCores: physicalCores,
            logicalCores: logicalCores,
            isTranslated: isTranslated
        )
    }

    public static func recommend(
        chipBrand: String,
        memoryGB: Int,
        cpuFamily: Int? = nil,
        physicalCores: Int? = nil,
        logicalCores: Int? = nil,
        isTranslated: Bool = false
    ) -> MacHardwareProfile {
        let cleanChip = chipBrand.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = cleanChip.lowercased()
        let isAppleSilicon = lower.contains("apple m")

        if isTranslated {
            return MacHardwareProfile(
                chipBrand: cleanChip.isEmpty ? "Translated Mac" : cleanChip,
                memoryGB: memoryGB,
                cpuFamily: cpuFamily,
                physicalCores: physicalCores,
                logicalCores: logicalCores,
                isTranslated: true,
                recommendedPreset: .fullPerformance,
                fallbackPreset: .balancedPerformance,
                hasLimitedMemoryHeadroom: true,
                reason: "Rosetta translation detected with limited memory headroom: conservative 720p profile selected. You can override manually.",
                isFallback: true
            )
        }

        guard isAppleSilicon, memoryGB > 0 else {
            return MacHardwareProfile(
                chipBrand: cleanChip.isEmpty ? "Unrecognized Mac" : cleanChip,
                memoryGB: memoryGB,
                cpuFamily: cpuFamily,
                physicalCores: physicalCores,
                logicalCores: logicalCores,
                isTranslated: false,
                recommendedPreset: .balancedPerformance,
                fallbackPreset: .fullPerformance,
                hasLimitedMemoryHeadroom: true,
                reason: "Unrecognized Mac with limited memory headroom: safe 720p fallback selected. You can override manually.",
                isFallback: true
            )
        }

        let isBaseM1Class = (cpuFamily == appleM1CPUFamily || lower == "apple m1") && memoryGB < 16

        if memoryGB <= 8 || memoryGB <= 12 || isBaseM1Class {
            return MacHardwareProfile(
                chipBrand: cleanChip,
                memoryGB: memoryGB,
                cpuFamily: cpuFamily,
                physicalCores: physicalCores,
                logicalCores: logicalCores,
                isTranslated: false,
                recommendedPreset: .fullPerformance,
                fallbackPreset: .balancedPerformance,
                hasLimitedMemoryHeadroom: true,
                reason: "Limited memory headroom (\(memoryGB) GB): most conservative 720p profile selected to minimize swap risk. You can override manually.",
                isFallback: false
            )
        }

        if memoryGB >= 24 {
            return MacHardwareProfile(
                chipBrand: cleanChip,
                memoryGB: memoryGB,
                cpuFamily: cpuFamily,
                physicalCores: physicalCores,
                logicalCores: logicalCores,
                isTranslated: false,
                recommendedPreset: .balanced936p,
                fallbackPreset: .balancedPerformance,
                hasLimitedMemoryHeadroom: false,
                reason: "Adaptive preset tested on M4 16 GB, tuned for \(memoryGB) GB Apple Silicon: starting with Balanced (936p), fallback Balanced Performance.",
                isFallback: false
            )
        }

        return MacHardwareProfile(
            chipBrand: cleanChip,
            memoryGB: memoryGB,
            cpuFamily: cpuFamily,
            physicalCores: physicalCores,
            logicalCores: logicalCores,
            isTranslated: false,
            recommendedPreset: .balanced936p,
            fallbackPreset: .balancedPerformance,
            hasLimitedMemoryHeadroom: false,
            reason: "Adaptive preset tested on M4 16 GB for \(memoryGB) GB Apple Silicon: starting with Balanced (936p), fallback Balanced Performance.",
            isFallback: false
        )
    }

    private static func readSysctlString(_ key: String) -> String? {
        var size: size_t = 0
        guard sysctlbyname(key, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctlbyname(key, &buffer, &size, nil, 0) == 0 else { return nil }
        let trimmed = buffer.prefix(while: { $0 != 0 })
        return String(decoding: trimmed, as: UTF8.self)
    }

    private static func readSysctlInt(_ key: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(key, &value, &size, nil, 0) == 0 else { return nil }
        return Int(value)
    }
}
