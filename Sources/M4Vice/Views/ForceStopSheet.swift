import M4ViceCore
import SwiftUI

struct ForceStopSheet: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Force Stop Stuck Game / Wine")
                        .font(.title2.bold())
                    Text("Sends SIGTERM, waits 2 s, then SIGKILL only if still alive. Restores display if auto-switched.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cancel") { dismiss() }
            }

            if state.matchingGameProcesses.isEmpty {
                Text("No matching wine, wineserver, winmac, or game executable processes found.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                List(state.matchingGameProcesses) { proc in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("PID \(proc.pid)")
                            .font(.callout.monospaced().bold())
                        Text(proc.commandLine)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    .padding(.vertical, 2)
                }
                .listStyle(.inset)
            }

            HStack {
                Spacer()
                Button("Stop \(state.matchingGameProcesses.count) Process(es)", role: .destructive) {
                    state.forceStopConfirmedProcesses()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(state.matchingGameProcesses.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 660, height: 380)
    }
}
