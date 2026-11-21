import AppKit
import SwiftUI

@main
struct ByteWatchApp: App {
    @StateObject private var monitor = TrafficMonitor()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        MenuBarExtra {
            menuContent
                .onAppear {
                    monitor.start()
                    if monitor.showOnboarding {
                        openWindow(id: "onboarding")
                        NSApp.activate(ignoringOtherApps: true)
                    }
                }
        } label: {
            Label(menuBarText, systemImage: "arrow.up.arrow.down.circle.fill")
        }
        .menuBarExtraStyle(.menu)

        Window("Today", id: "today") {
            TodayView()
                .environmentObject(monitor)
        }
        .defaultSize(width: 560, height: 480)

        Window("History", id: "history") {
            HistoryView()
                .environmentObject(monitor)
        }
        .defaultSize(width: 720, height: 480)

        Settings {
            SettingsView()
        }

        Window("Welcome", id: "onboarding") {
            OnboardingView()
                .environmentObject(monitor)
        }
        .windowResizability(.contentSize)
    }

    private var menuBarText: String {
        let down = ByteFormat.rate(monitor.rates.downloadPerSecond)
        let today = ByteFormat.string(monitor.rates.todayBytesIn + monitor.rates.todayBytesOut)
        return "\(down) · \(today)"
    }

    @ViewBuilder
    private var menuContent: some View {
        Text("ByteWatch")
            .font(.headline)
        Text("Today \(ByteFormat.string(monitor.rates.todayBytesIn + monitor.rates.todayBytesOut))")
        Text("↓ \(ByteFormat.rate(monitor.rates.downloadPerSecond))  ↑ \(ByteFormat.rate(monitor.rates.uploadPerSecond))")

        Divider()

        Button("Today…") {
            openWindow(id: "today")
            NSApp.activate(ignoringOtherApps: true)
        }
        Button("History…") {
            openWindow(id: "history")
            NSApp.activate(ignoringOtherApps: true)
        }
        if monitor.showOnboarding {
            Button("Welcome…") {
                openWindow(id: "onboarding")
                NSApp.activate(ignoringOtherApps: true)
            }
        }

        Divider()

        Text(monitor.isSampling ? "Status: recording" : "Status: paused")

        SettingsLink {
            Text("Settings…")
        }

        Divider()

        Button("Quit ByteWatch") {
            monitor.stop()
            NSApplication.shared.terminate(nil)
        }
    }
}
