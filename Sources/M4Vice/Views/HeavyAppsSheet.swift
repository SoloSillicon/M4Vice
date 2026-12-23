import M4ViceCore
import SwiftUI

struct HeavyAppsSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Heavy Background Apps")
                        .font(.title2.bold())
                    Text("Sorted by RSS memory. System apps and BetterDisplay are protected and never quit.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Refresh") { state.openHeavyAppsSheet() }
                Button("Close") { dismiss() }
            }

            List(state.heavyApps) { app in
                HStack {
                    VStack(alignment: .leading) {
                        Text(app.name).font(.callout.bold())
                        Text("PID \(app.pid) · \(app.bundleIdentifier ?? "app")")
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(String(format: "%.0f MB", app.rssMB))
                        .font(.callout.monospacedDigit())
                        .frame(width: 80, alignment: .trailing)
                    if app.isProtected {
                        Text("Protected")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .frame(width: 72)
                    } else {
                        Button("Quit") {
                            state.quitAppSafely(app)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .frame(width: 72)
                    }
                }
                .padding(.vertical, 2)
            }
            .listStyle(.inset)
        }
        .padding(20)
        .frame(width: 600, height: 480)
    }
}
