import SwiftUI
import UniformTypeIdentifiers

struct HistoryView: View {
    @EnvironmentObject private var monitor: TrafficMonitor
    @State private var exportDocument: CSVDocument?
    @State private var showExporter = false

    var body: some View {
        HSplitView {
            dayList
                .frame(minWidth: 180, idealWidth: 220)
            detail
                .frame(minWidth: 360)
        }
        .padding(16)
        .frame(minWidth: 640, minHeight: 420)
        .fileExporter(
            isPresented: $showExporter,
            document: exportDocument,
            contentType: .commaSeparatedText,
            defaultFilename: "bytewatch-\(monitor.selectedHistoryDay)"
        ) { _ in }
    }

    private var dayList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("History")
                .font(.title2.weight(.semibold))
            if monitor.history.isEmpty {
                Text("No history yet")
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                List(monitor.history) { day in
                    Button {
                        monitor.selectHistoryDay(day.dayKey)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(day.dayKey)
                                    .font(.body.weight(.medium))
                                Text(ByteFormat.string(preferredTotal(for: day)))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if day.dayKey == monitor.selectedHistoryDay {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.sidebar)
            }
        }
    }

    private var detail: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(monitor.selectedHistoryDay)
                        .font(.title.weight(.semibold))
                    Text("Per-app usage recorded while ByteWatch was running")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Export CSV") {
                    exportDocument = CSVDocument(text: monitor.exportSelectedDayCSV())
                    showExporter = true
                }
            }

            if let summary = monitor.history.first(where: { $0.dayKey == monitor.selectedHistoryDay })
                ?? (monitor.selectedHistoryDay == DayKey.make() ? monitor.todaySummary : nil) {
                HStack(spacing: 12) {
                    MetricCard(title: "Apps ↓", value: ByteFormat.string(summary.bytesIn))
                    MetricCard(title: "Apps ↑", value: ByteFormat.string(summary.bytesOut))
                    MetricCard(title: "Interface total", value: ByteFormat.string(summary.interfaceTotalBytes))
                }
            }

            if monitor.selectedHistoryApps.isEmpty {
                ContentUnavailableView(
                    "No app samples",
                    systemImage: "chart.bar",
                    description: Text("Interface totals may still exist if sampling started mid-day.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(monitor.selectedHistoryApps) { row in
                    AppUsageRowView(row: row)
                }
                .listStyle(.inset)
            }
        }
    }

    private func preferredTotal(for day: DayUsageSummary) -> Int64 {
        day.interfaceTotalBytes > 0 ? day.interfaceTotalBytes : day.totalBytes
    }
}
