import SwiftUI

struct SettingsView: View {
    @AppStorage("wantsLaunchAtLogin") private var wantsLaunchAtLogin = true
    @State private var statusText = LaunchAtLoginManager.statusDescription

    var body: some View {
        Form {
            Section("Recording") {
                Toggle("Launch at Login", isOn: $wantsLaunchAtLogin)
                    .onChange(of: wantsLaunchAtLogin) { _, newValue in
                        _ = LaunchAtLoginManager.setEnabled(newValue)
                        statusText = LaunchAtLoginManager.statusDescription
                    }
                LabeledContent("Login item status", value: statusText)
                if LaunchAtLoginManager.statusDescription.contains("Needs approval") {
                    Button("Open Login Items Settings") {
                        LaunchAtLoginManager.openLoginItemsSettings()
                    }
                }
                Text("ByteWatch only records usage while it is running. Keep Launch at Login on for accurate Today/History.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section("About") {
                LabeledContent("App", value: "ByteWatch")
                LabeledContent("Publisher", value: "KaleoTechSolutions")
                LabeledContent("License", value: "MIT")
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 420)
        .onAppear {
            statusText = LaunchAtLoginManager.statusDescription
        }
    }
}
