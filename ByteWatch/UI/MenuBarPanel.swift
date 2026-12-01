import AppKit
import SwiftUI

struct MenuBarPanel: View {
    @EnvironmentObject private var monitor: TrafficMonitor
    @Environment(\.openWindow) private var openWindow

    private let panelWidth: CGFloat = 280
    private let topAppLimit = 6

    private var downloadColor: Color { Color(red: 0.12, green: 0.62, blue: 0.58) }
    private var uploadColor: Color { Color(red: 0.35, green: 0.42, blue: 0.50) }
    private var barTrack: Color { Color.primary.opacity(0.08) }

    private var todayTotal: Int64 {
        monitor.rates.todayBytesIn + monitor.rates.todayBytesOut
    }

    private var topApps: [AppUsageRow] {
        Array(monitor.todayApps.prefix(topAppLimit))
    }

    private var largestAppTotal: Int64 {
        max(topApps.first?.totalBytes ?? 1, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            heroMeters
            topAppsSection
            Divider()
            footerActions
        }
        .padding(14)
        .frame(width: panelWidth)
        .onAppear {
            monitor.start()
            monitor.setPanelVisible(true)
            if monitor.showOnboarding {
                openWindow(id: "onboarding")
                NSApp.activate(ignoringOtherApps: true)
            }
        }
        .onDisappear {
            monitor.setPanelVisible(false)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: 28, height: 28)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text("ByteWatch")
                    .font(.headline)
                Text(monitor.isSampling ? "Recording" : "Paused")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
    }

    private var heroMeters: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(ByteFormat.string(todayTotal))
                    .font(.title2.monospacedDigit().weight(.semibold))
                    .contentTransition(.numericText())
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 4) {
                Label {
                    Text(ByteFormat.rate(monitor.rates.downloadPerSecond))
                        .font(.caption.monospacedDigit().weight(.medium))
                        .contentTransition(.numericText())
                } icon: {
                    Image(systemName: "arrow.down")
                }
                .foregroundStyle(downloadColor)
                .labelStyle(.titleAndIcon)

                Label {
                    Text(ByteFormat.rate(monitor.rates.uploadPerSecond))
                        .font(.caption.monospacedDigit().weight(.medium))
                        .contentTransition(.numericText())
                } icon: {
                    Image(systemName: "arrow.up")
                }
                .foregroundStyle(uploadColor)
                .labelStyle(.titleAndIcon)
            }
        }
        .animation(.snappy(duration: 0.25), value: todayTotal)
        .animation(.snappy(duration: 0.25), value: monitor.rates.downloadPerSecond)
        .animation(.snappy(duration: 0.25), value: monitor.rates.uploadPerSecond)
    }

    private var topAppsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Top apps")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            if topApps.isEmpty {
                Text("Waiting for traffic…")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 8) {
                    ForEach(topApps) { row in
                        PanelAppRow(
                            row: row,
                            share: Double(row.totalBytes) / Double(largestAppTotal),
                            barColor: downloadColor.opacity(0.85),
                            trackColor: barTrack
                        )
                    }
                }
            }
        }
    }

    private var footerActions: some View {
        VStack(spacing: 2) {
            panelButton("Today…") {
                openWindow(id: "today")
                NSApp.activate(ignoringOtherApps: true)
            }
            panelButton("History…") {
                openWindow(id: "history")
                NSApp.activate(ignoringOtherApps: true)
            }
            if monitor.showOnboarding {
                panelButton("Welcome…") {
                    openWindow(id: "onboarding")
                    NSApp.activate(ignoringOtherApps: true)
                }
            }
            SettingsLink {
                footerLabel("Settings…")
            }
            .buttonStyle(.plain)

            panelButton("Quit ByteWatch") {
                monitor.stop()
                NSApplication.shared.terminate(nil)
            }
        }
    }

    private func panelButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            footerLabel(title)
        }
        .buttonStyle(.plain)
    }

    private func footerLabel(_ title: String) -> some View {
        Text(title)
            .font(.body)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
    }
}

private struct PanelAppRow: View {
    let row: AppUsageRow
    let share: Double
    let barColor: Color
    let trackColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(row.displayName)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(ByteFormat.string(row.totalBytes))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(trackColor)
                    Capsule()
                        .fill(barColor)
                        .frame(width: max(2, geo.size.width * min(max(share, 0), 1)))
                }
            }
            .frame(height: 3)
        }
        .animation(.snappy(duration: 0.3), value: row.totalBytes)
        .animation(.snappy(duration: 0.3), value: share)
    }
}
