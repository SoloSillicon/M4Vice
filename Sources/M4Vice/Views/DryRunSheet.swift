import AppKit
import M4ViceCore
import SwiftUI

struct DryRunSheet: View {
    let plan: DryRunPlan
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dry Run Launch Preview")
                        .font(.title2.bold())
                    Text("Nothing was executed. Review env vars, BetterDisplay commands, and settings.ini diff.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Close") { dismiss() }
            }

            if !plan.warnings.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(plan.warnings, id: \.self) { warning in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text(warning).font(.caption)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    sectionBox("Working Directory & Log Path") {
                        Text("cwd: \(plan.workingDirectory)")
                        Text("log: \(plan.logPath)")
                    }

                    sectionBox("Shell Command") {
                        Text(plan.shellCommand)
                            .textSelection(.enabled)
                    }

                    if !plan.betterDisplayCommands.isEmpty {
                        sectionBox("BetterDisplay CLI Commands") {
                            ForEach(plan.betterDisplayCommands, id: \.self) { cmd in
                                Text(cmd).textSelection(.enabled)
                            }
                        }
                    }

                    sectionBox("settings.ini Diff (Applied Atomically Before Launch)") {
                        if plan.settingsIniDiff.isEmpty {
                            Text("No changes — settings.ini already matches preset.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(plan.settingsIniDiff, id: \.key) { d in
                                Text("\(d.key): \(d.oldValue) → \(d.newValue)")
                            }
                        }
                    }

                    sectionBox("Verified Environment Variables (\(plan.envVars.count))") {
                        ForEach(plan.envVars, id: \.key) { pair in
                            Text("\(pair.key)=\(pair.value)")
                        }
                    }
                }
            }

            HStack {
                if copied {
                    Label("Copied to clipboard", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.callout)
                }
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(plan.shellCommand, forType: .string)
                    copied = true
                } label: {
                    Label("Copy Launch Command", systemImage: "doc.on.doc")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 760, height: 580)
    }

    private func sectionBox<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        GroupBox(title) {
            VStack(alignment: .leading, spacing: 4) {
                content()
            }
            .font(.caption.monospaced())
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(6)
        }
    }
}
