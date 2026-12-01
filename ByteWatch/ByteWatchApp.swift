import AppKit
import SwiftUI

@main
struct ByteWatchApp: App {
    @StateObject private var monitor = TrafficMonitor()

    var body: some Scene {
        MenuBarExtra {
            MenuBarPanel()
                .environmentObject(monitor)
        } label: {
            Label(menuBarText, systemImage: "arrow.up.arrow.down.circle.fill")
                .onAppear { monitor.start() }
        }
        .menuBarExtraStyle(.window)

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
}
