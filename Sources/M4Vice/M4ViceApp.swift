import AppKit
import M4ViceCore
import SwiftUI

@main
struct M4ViceApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup("M4Vice", id: "main") {
            ContentView()
                .environment(appState)
                .preferredColorScheme(.dark)
                .frame(minWidth: 980, minHeight: 680)
        }
        .defaultSize(width: 1120, height: 760)
        .windowStyle(.titleBar)

        MenuBarExtra {
            MenuBarContentView()
                .environment(appState)
        } label: {
            if appState.isGameRunning, let fps = appState.liveMetrics.realFPS {
                Text(String(format: "M4 %.0f", fps))
                    .monospacedDigit()
            } else {
                Image(systemName: appState.isGameRunning ? "gamecontroller.fill" : "gauge.with.dots.needle.33percent")
            }
        }
        .menuBarExtraStyle(.menu)
    }
}
