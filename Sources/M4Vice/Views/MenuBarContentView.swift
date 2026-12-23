import M4ViceCore
import SwiftUI

struct MenuBarContentView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        if state.isGameRunning {
            Text("Session Running · \(state.config.preset.title)")
        } else {
            Text("M4Vice · Ready")
        }

        if let fps = state.liveMetrics.realFPS {
            let fgText = state.liveMetrics.estimatedShownFPS.map { String(format: " (FG %.0f)", $0) } ?? ""
            Text(String(format: "FPS: %.1f%@ · Hitches: %d", fps, fgText, state.liveMetrics.hitchCount))
        }
        if let left = state.liveMetrics.shadersLeft, left > 0 {
            Text("Shaders: \(left) left")
        }

        Divider()

        Button(state.isBenchmarkActive ? "Benchmark: \(state.benchmarkRemainingSeconds)s left" : "Start 60s Benchmark") {
            state.startBenchmark60s()
        }
        .disabled(state.isBenchmarkActive)

        Divider()

        Button("Restore 1512x982 (Mode 61)") {
            state.restoreNative1512x982()
        }
        Button("Restore Pre-Launch Mode") {
            state.restorePreLaunchDisplay()
        }
        .disabled(state.savedPreLaunchModeNumber == nil)

        Divider()

        Button("Show M4Vice Window") {
            state.exitMenuBarAgentMode()
        }
        Button("Force Stop Stuck Game/Wine") {
            state.exitMenuBarAgentMode()
            state.openForceStopSheet()
        }

        Divider()

        Button("Quit M4Vice") {
            NSApp.terminate(nil)
        }
    }
}
