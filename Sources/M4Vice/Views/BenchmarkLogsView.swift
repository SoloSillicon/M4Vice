import M4ViceCore
import SwiftUI

struct BenchmarkLogsView: View {
    @Environment(AppState.self) private var state
    @State private var confirmClearAll = false

    var body: some View {
        @Bindable var bindable = state

        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Benchmark & Logs")
                        .font(.largeTitle.bold())
                    Text(state.activeLogURL?.lastPathComponent ?? "No session log loaded yet")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if state.isBenchmarkActive {
                    Button(role: .destructive) {
                        state.cancelBenchmark()
                    } label: {
                        Label("Cancel (\(state.benchmarkRemainingSeconds)s)", systemImage: "stop.fill")
                    }
                } else {
                    Button {
                        state.startBenchmark60s()
                    } label: {
                        Label("Start 60s Benchmark", systemImage: "timer")
                    }
                    .buttonStyle(.borderedProminent)
                }
                Button {
                    state.scoreLatestLogNow()
                } label: {
                    Label("Score Latest Log", systemImage: "chart.bar")
                }
                Button {
                    state.copyCommunityBenchmarkCard()
                } label: {
                    Label("Copy Community Card", systemImage: "doc.on.clipboard")
                }
                .disabled(state.benchmarkRecords.isEmpty)
                .help("Copies a Markdown benchmark card (chip, RAM, macOS, WinMac commit, preset/flags, FPS, hitches, peak RAM, log filename).")
                Button(role: .destructive) {
                    confirmClearAll = true
                } label: {
                    Label("Clear All", systemImage: "trash")
                }
                .disabled(state.benchmarkRecords.isEmpty)
            }

            // Benchmark Comparison Table
            GroupBox("Preset Comparison (~/Library/Application Support/M4Vice/benchmarks.json)") {
                if state.benchmarkRecords.isEmpty {
                    Text("No benchmark records saved yet. Run a 60s benchmark during gameplay or click Score Latest Log.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Table(state.benchmarkRecords) {
                        TableColumn("Preset / Log") { rec in
                            VStack(alignment: .leading, spacing: 1) {
                                Text(rec.presetTitle).font(.callout.bold())
                                Text("\(rec.resolutionSummary) · \(rec.logFileName)")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                        }
                        TableColumn("Min") { rec in Text(String(format: "%.1f", rec.minFPS)).monospacedDigit() }
                            .width(52)
                        TableColumn("p5") { rec in Text(String(format: "%.1f", rec.p5FPS)).monospacedDigit() }
                            .width(52)
                        TableColumn("Med") { rec in Text(String(format: "%.1f", rec.medianFPS)).monospacedDigit().bold() }
                            .width(52)
                        TableColumn("Mean") { rec in Text(String(format: "%.1f", rec.meanFPS)).monospacedDigit() }
                            .width(52)
                        TableColumn("Hitches") { rec in Text("\(rec.hitchCount)").monospacedDigit() }
                            .width(58)
                        TableColumn("Peak RAM") { rec in Text(String(format: "%.1f GB", rec.peakRAMGB)).monospacedDigit() }
                            .width(72)
                        TableColumn("Source") { rec in Text(rec.source).font(.caption) }
                            .width(96)
                        TableColumn("") { rec in
                            Button(role: .destructive) {
                                state.deleteBenchmarkRecord(rec)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.red.opacity(0.85))
                            }
                            .buttonStyle(.borderless)
                            .help("Delete benchmark row for \(rec.logFileName)")
                        }
                        .width(34)
                    }
                    .frame(minHeight: 140, maxHeight: 220)
                }
            }

            // Log viewer
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        ForEach(LogFilter.allCases) { chip in
                            Button(chip.rawValue) {
                                state.logFilter = chip
                            }
                            .buttonStyle(.bordered)
                            .tint(state.logFilter == chip ? .cyan : .secondary)
                            .controlSize(.small)
                        }
                        Spacer()
                        TextField("Search log…", text: $bindable.logSearchText)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 190)
                    }

                    HStack(spacing: 8) {
                        Button("Open in Finder") { state.revealActiveLogInFinder() }
                            .controlSize(.small)
                            .disabled(state.activeLogURL == nil)
                        Button("Copy Summary") { state.copyDiagnosticSummary() }
                            .controlSize(.small)
                        Button("Copy Crash Diagnostics") { state.copyCrashDiagnostics() }
                            .controlSize(.small)
                            .help("Copies a privacy-redacted Markdown crash report with hardware, flags, metrics, and up to 150 recent error/warning/hitch lines.")
                        Button("Save Report…") { state.saveCrashDiagnosticsReport() }
                            .controlSize(.small)
                            .help("Saves the privacy-redacted Markdown crash report to disk.")
                        Spacer()
                        if state.diagnosticsCopiedRecently {
                            HStack(spacing: 5) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(state.activeSeasonalTheme.accentToken.color)
                                Text("Copied to clipboard")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(Color.m4OffWhite)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(state.activeSeasonalTheme.accentToken.color.opacity(0.14), in: Capsule())
                            .transition(.opacity)
                        }
                    }

                    // Pinned summary bar above raw log lines
                    let errorCount = state.logEntries.filter { $0.category == .error }.count
                    HStack(spacing: 14) {
                        summaryPill("Real FPS", state.liveMetrics.realFPS.map { String(format: "%.1f", $0) } ?? "--", tint: Color.m4OffWhite.opacity(0.85))
                        if let fg = state.liveMetrics.estimatedShownFPS {
                            HStack(spacing: 4) {
                                summaryPill("Est. FG", String(format: "%.1f", fg), tint: state.activeSeasonalTheme.accentToken.color)
                                InfoPopoverButton(title: M4ViceHelpCopy.estShownFGTitle, message: M4ViceHelpCopy.estShownFGBody)
                            }
                        }
                        summaryPill("Hitches", "\(state.liveMetrics.hitchCount)", tint: state.liveMetrics.hitchCount > 0 ? Color.m4WarmCandlelight : Color.m4OffWhite.opacity(0.8))
                        summaryPill("Errors", "\(errorCount)", tint: errorCount > 0 ? Color.m4SunsetCoral : Color.m4OffWhite.opacity(0.8))
                        Spacer()
                        Text("\(state.filteredLogEntries.count) / \(state.logEntries.count) lines")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(Color.m4OffWhite.opacity(0.55))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color.m4WarmCharcoal.opacity(0.85), in: RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius))
                    .overlay(
                        RoundedRectangle(cornerRadius: M4ViceMetrics.tileRadius)
                            .stroke(state.activeSeasonalTheme.borderToken.color.opacity(0.55), lineWidth: 1)
                    )

                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 3) {
                            let rows = state.filteredLogEntries
                            if rows.isEmpty {
                                Text("No matching log lines (showing last 100 entries).")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                    .padding(8)
                            } else {
                                ForEach(rows) { entry in
                                    Text(entry.rawText)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(color(for: entry.category))
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        }
                        .padding(6)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
                }
                .padding(6)
            }
        }
        .padding(22)
        .confirmationDialog(
            "Clear all benchmark records?",
            isPresented: $confirmClearAll,
            titleVisibility: .visible
        ) {
            Button("Clear All (\(state.benchmarkRecords.count))", role: .destructive) {
                state.clearAllBenchmarkRecords()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes all rows from ~/Library/Application Support/M4Vice/benchmarks.json. Your raw bench-logs/*.log files are kept intact.")
        }
    }

    private func summaryPill(_ label: String, _ value: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.m4OffWhite.opacity(0.55))
            Text(value)
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(tint)
        }
    }

    private func color(for category: LogCategory) -> Color {
        switch category {
        case .error: .red
        case .hitch: .orange
        case .memory: .yellow
        case .shader: .cyan
        case .fps: .green
        case .info: .primary.opacity(0.85)
        }
    }
}
