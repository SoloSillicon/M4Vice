import Foundation
import Darwin
import IOKit.ps

public enum MemoryMonitor {
    private static let protectedBundleIDs: Set<String> = [
        "com.apple.finder",
        "com.apple.WindowServer",
        "com.apple.loginwindow",
        "com.apple.dock",
        "com.apple.systemuiserver",
        "com.apple.controlcenter",
        "pro.betterdisplay.BetterDisplay",
        "com.betterdisplay.BetterDisplay"
    ]

    public static func isProtectedApp(name: String, bundleID: String?) -> Bool {
        if let bundleID, protectedBundleIDs.contains(bundleID) {
            return true
        }
        let lower = name.lowercased()
        return lower == "finder" || lower == "windowserver" || lower == "betterdisplay" || lower == "m4vice" || lower == "dock"
    }

    public static func capture() -> MemorySnapshot {
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let totalGB = totalBytes / 1_073_741_824.0

        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let hostPort = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, hostPort) }

        let result = withUnsafeMutablePointer(to: &vmStats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(hostPort, HOST_VM_INFO64, intPtr, &count)
            }
        }

        var pageSize: vm_size_t = 0
        host_page_size(hostPort, &pageSize)
        let ps = Double(pageSize > 0 ? pageSize : 16_384)

        let activeGB: Double
        let wiredGB: Double
        let compressedGB: Double
        let usedGB: Double
        let freeGB: Double

        if result == KERN_SUCCESS {
            activeGB = (Double(vmStats.active_count) * ps) / 1_073_741_824.0
            wiredGB = (Double(vmStats.wire_count) * ps) / 1_073_741_824.0
            compressedGB = (Double(vmStats.compressor_page_count) * ps) / 1_073_741_824.0
            let specGB = (Double(vmStats.speculative_count) * ps) / 1_073_741_824.0
            let rawFreeGB = (Double(vmStats.free_count) * ps) / 1_073_741_824.0
            let inactiveGB = (Double(vmStats.inactive_count) * ps) / 1_073_741_824.0
            // Memory pressure used estimate matching Activity Monitor style (active + wired + compressed).
            usedGB = activeGB + wiredGB + compressedGB
            freeGB = max(0, rawFreeGB + specGB + inactiveGB)
        } else {
            activeGB = 0
            wiredGB = 0
            compressedGB = 0
            usedGB = 0
            freeGB = totalGB
        }

        let swapUsedGB = readSwapUsedGB()
        let pressure = readMemoryPressure(usedRatio: usedGB / max(totalGB, 1.0))

        let thermalLabel: String
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: thermalLabel = "Nominal"
        case .fair: thermalLabel = "Fair"
        case .serious: thermalLabel = "Serious"
        case .critical: thermalLabel = "Critical"
        @unknown default: thermalLabel = "Unknown"
        }

        return MemorySnapshot(
            totalGB: totalGB,
            usedGB: usedGB,
            wiredGB: wiredGB,
            compressedGB: compressedGB,
            activeGB: activeGB,
            freeGB: freeGB,
            swapUsedGB: swapUsedGB,
            pressure: pressure,
            thermalStateLabel: thermalLabel,
            isLowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled,
            onBattery: isRunningOnBattery(),
            timestamp: Date()
        )
    }

    private static func readSwapUsedGB() -> Double {
        var swap = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        if sysctlbyname("vm.swapusage", &swap, &size, nil, 0) == 0 {
            return Double(swap.xsu_used) / 1_073_741_824.0
        }
        return 0
    }

    private static func readMemoryPressure(usedRatio: Double) -> MemoryPressureLevel {
        var level: Int32 = 0
        var size = MemoryLayout<Int32>.size
        if sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0) == 0 {
            switch level {
            case 4: return .critical
            case 2: return .warning
            default: return usedRatio > 0.85 ? .warning : .nominal
            }
        }
        if usedRatio > 0.90 { return .critical }
        if usedRatio > 0.72 { return .warning }
        return .nominal
    }

    private static func isRunningOnBattery() -> Bool {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] else {
            return false
        }
        for ps in list {
            guard let desc = IOPSGetPowerSourceDescription(snapshot, ps)?.takeUnretainedValue() as? [String: Any],
                  let state = desc[kIOPSPowerSourceStateKey] as? String else {
                continue
            }
            if state == kIOPSBatteryPowerValue {
                return true
            }
        }
        return false
    }

    public static func rssMB(for pid: Int32) -> Double {
        var info = proc_taskinfo()
        let size = Int32(MemoryLayout<proc_taskinfo>.size)
        let res = proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &info, size)
        guard res == size else { return 0 }
        return Double(info.pti_resident_size) / 1_048_576.0
    }

    public static func findMatchingGameProcesses(exePath: String) -> [RunningGameProcess] {
        let exeBase = URL(fileURLWithPath: exePath).lastPathComponent.lowercased()
        let selfPID = getpid()

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-ax", "-o", "pid=,command="]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return []
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else { return [] }

        var matches: [RunningGameProcess] = []
        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard let firstSpace = line.firstIndex(where: \.isWhitespace) else { continue }
            guard let pid = Int32(line[..<firstSpace]), pid != selfPID else { continue }
            let cmd = line[firstSpace...].trimmingCharacters(in: .whitespaces)
            let lower = cmd.lowercased()
            let hit = lower.contains("wineserver") ||
                lower.contains("winmac") ||
                lower.contains("wine64-preloader") ||
                lower.contains("wine-preloader") ||
                (!exeBase.isEmpty && lower.contains(exeBase))
            // Ignore M4Vice itself, ps, and git queries
            if hit && !lower.contains("m4vice") && !lower.contains("git -c") {
                matches.append(RunningGameProcess(pid: pid, commandLine: cmd))
            }
        }
        return matches
    }
}
