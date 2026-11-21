import AppKit
import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var monitor: TrafficMonitor
    @Environment(\.dismiss) private var dismiss
    @State private var enableLaunchAtLogin = true
    @State private var statusMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Welcome to ByteWatch")
                .font(.largeTitle.weight(.semibold))
            Text("A free, open-source Mac traffic monitor from KaleoTechSolutions. It records per-app and interface usage for Today and History.")
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 10) {
                Label("Live menu-bar rates", systemImage: "gauge.with.dots.needle.67percent")
                Label("Today breakdown by app", systemImage: "list.bullet.rectangle")
                Label("Historical day reports + CSV export", systemImage: "calendar")
            }

            if monitor.isSampling {
                Label("Already recording in the background", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }

            Toggle("Launch at Login (recommended)", isOn: $enableLaunchAtLogin)
                .toggleStyle(.checkbox)

            Text("ByteWatch only counts traffic while it is running. Launch at Login keeps Today and History accurate across reboots.")
                .font(.callout)
                .foregroundStyle(.secondary)

            if let statusMessage {
                Text(statusMessage)
                    .font(.callout)
                    .foregroundStyle(.orange)
            }

            HStack {
                Button("Not now") {
                    finish(enableLaunchAtLogin: false)
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button(monitor.isSampling ? "Continue" : "Start monitoring") {
                    finish(enableLaunchAtLogin: enableLaunchAtLogin)
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(28)
        .frame(width: 480)
    }

    private func finish(enableLaunchAtLogin: Bool) {
        monitor.start()
        monitor.completeOnboarding(enableLaunchAtLogin: enableLaunchAtLogin)

        if enableLaunchAtLogin {
            let status = LaunchAtLoginManager.statusDescription
            if status.contains("Needs approval") {
                statusMessage = "Login item needs approval in System Settings. Opening settings…"
                LaunchAtLoginManager.openLoginItemsSettings()
                // Still close after a beat so the sheet doesn't feel stuck.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    closeWelcomeWindow()
                }
                return
            }
        }

        closeWelcomeWindow()
    }

    private func closeWelcomeWindow() {
        dismiss()
        // Menu-bar Window scenes sometimes ignore dismiss(); close explicitly.
        for window in NSApplication.shared.windows where window.title == "Welcome" {
            window.close()
        }
    }
}
