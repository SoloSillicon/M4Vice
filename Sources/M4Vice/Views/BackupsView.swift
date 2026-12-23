import M4ViceCore
import SwiftUI

struct BackupsView: View {
    @Environment(AppState.self) private var state
    @State private var pendingRestore: BackupItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Save Backups")
                        .font(.largeTitle.bold())
                    Text("Stored in ~/Documents/M4Vice-Backups/ (keeps last \(SaveBackupManager.maxAutoBackups) auto-backups)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    state.openBackupsFolder()
                } label: {
                    Label("Open Backups Folder", systemImage: "folder")
                }
                Button {
                    state.backupNow(label: "manual")
                } label: {
                    Label("Backup Now", systemImage: "plus.circle.fill")
                }
                .buttonStyle(.borderedProminent)
            }

            HStack(spacing: 14) {
                statBox("Current Saves Folder", formatBytes(state.savesFolderSizeBytes), subtitle: PathDisplayFormatter.displayPath(state.config.savesPath))
                statBox("All Backups Total", formatBytes(state.totalBackupSizeBytes), subtitle: "\(state.backups.count) archive(s)")
            }

            GroupBox("Available Archives (saves/ + settings.ini)") {
                if state.backups.isEmpty {
                    Text("No backups yet. Click Backup Now or launch the game with auto-backup enabled.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    List(state.backups) { backup in
                        HStack {
                            Image(systemName: "doc.zipper")
                                .foregroundStyle(.cyan)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(backup.fileName)
                                    .font(.callout.monospaced())
                                Text("\(backup.createdAt.formatted(date: .abbreviated, time: .shortened)) · \(formatBytes(backup.sizeBytes))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Restore Backup…") {
                                pendingRestore = backup
                            }
                            .buttonStyle(.bordered)
                            .disabled(state.isGameRunning)
                        }
                        .padding(.vertical, 4)
                    }
                    .listStyle(.inset)
                }
            }
        }
        .padding(22)
        .confirmationDialog(
            "Restore this save backup?",
            isPresented: Binding(
                get: { pendingRestore != nil },
                set: { if !$0 { pendingRestore = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let backup = pendingRestore {
                Button("Restore (Create Safety Backup First)", role: .destructive) {
                    state.restoreBackup(backup)
                    pendingRestore = nil
                }
            }
            Button("Cancel", role: .cancel) { pendingRestore = nil }
        } message: {
            Text("M4Vice will create a pre-restore safety backup of your current saves before replacing them with \(pendingRestore?.fileName ?? "").")
        }
    }

    private func statBox(_ title: String, _ value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.monospacedDigit().bold())
            Text(subtitle)
                .font(.caption2.monospaced())
                .foregroundStyle(.tertiary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
    }

    private func formatBytes(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
