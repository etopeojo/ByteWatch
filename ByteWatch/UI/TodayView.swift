import SwiftUI
import UniformTypeIdentifiers

struct TodayView: View {
    @EnvironmentObject private var monitor: TrafficMonitor
    @State private var exportDocument: CSVDocument?
    @State private var showExporter = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            totals
            Divider()
            appList
        }
        .padding(20)
        .frame(minWidth: 520, minHeight: 420)
        .fileExporter(
            isPresented: $showExporter,
            document: exportDocument,
            contentType: .commaSeparatedText,
            defaultFilename: "bytewatch-\(DayKey.make())"
        ) { _ in }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Today")
                    .font(.largeTitle.weight(.semibold))
                Text(DayKey.make())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Export CSV") {
                exportDocument = CSVDocument(text: monitor.exportTodayCSV())
                showExporter = true
            }
        }
    }

    private var totals: some View {
        HStack(spacing: 12) {
            MetricCard(
                title: "Total",
                value: ByteFormat.string(monitor.rates.todayBytesIn + monitor.rates.todayBytesOut)
            )
            MetricCard(
                title: "Downloaded",
                value: ByteFormat.string(monitor.rates.todayBytesIn)
            )
            MetricCard(
                title: "Uploaded",
                value: ByteFormat.string(monitor.rates.todayBytesOut)
            )
            MetricCard(
                title: "Live ↓",
                value: ByteFormat.rate(monitor.rates.downloadPerSecond)
            )
            MetricCard(
                title: "Live ↑",
                value: ByteFormat.rate(monitor.rates.uploadPerSecond)
            )
        }
    }

    private var appList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Apps")
                .font(.headline)
            if monitor.todayApps.isEmpty {
                ContentUnavailableView(
                    "Waiting for traffic",
                    systemImage: "wifi",
                    description: Text("ByteWatch records usage while it is running. Keep it open (Launch at Login helps).")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(monitor.todayApps) { row in
                    AppUsageRowView(row: row)
                }
                .listStyle(.inset)
            }
        }
    }
}

struct MetricCard: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.monospacedDigit().weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct AppUsageRowView: View {
    let row: AppUsageRow

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(row.displayName)
                    .font(.body.weight(.medium))
                Text("↓ \(ByteFormat.string(row.bytesIn))   ↑ \(ByteFormat.string(row.bytesOut))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(ByteFormat.string(row.totalBytes))
                .font(.body.monospacedDigit().weight(.semibold))
        }
        .padding(.vertical, 2)
    }
}

struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }

    var text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        text = configuration.file.regularFileContents
            .flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
