import SwiftUI
import UIKit

struct SettingsView: View {
    @ObservedObject private var notificationService = NotificationService.shared
    private let healthKitService: HealthDataSyncing = StubHealthKitService()

    var body: some View {
        NavigationStack {
            List {
                Section("Notifications") {
                    LabeledContent("Status", value: notificationStatusLabel)

                    if notificationService.authorizationStatus == .denied {
                        Text("Notifications are disabled. Enable them in Settings to receive medication reminders.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)

                        Button("Open Settings") {
                            openAppSettings()
                        }
                    } else {
                        Button("Request Notification Permission") {
                            Task {
                                _ = await notificationService.requestAuthorization()
                            }
                        }
                    }
                }

                Section {
                    Toggle("Sync with Apple Health", isOn: .constant(false))
                        .disabled(true)

                    Text("HealthKit integration is coming in a future update. You'll be able to read sleep and heart rate for context, and export pain and mood entries.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Apple Health (Coming Soon)")
                } footer: {
                    Text("HealthKit is not enabled in this version.")
                }

                Section("About") {
                    LabeledContent("App", value: "MoaLog")
                    LabeledContent("Version", value: "1.0")
                    LabeledContent("HealthKit", value: healthKitService.isAvailable ? "Available" : "Not connected")
                }
            }
            .navigationTitle("Settings")
            .task {
                await notificationService.refreshAuthorizationStatus()
            }
        }
    }

    private var notificationStatusLabel: String {
        switch notificationService.authorizationStatus {
        case .authorized: "Authorized"
        case .denied: "Denied"
        case .notDetermined: "Not determined"
        case .provisional: "Provisional"
        case .ephemeral: "Ephemeral"
        @unknown default: "Unknown"
        }
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

#Preview {
    SettingsView()
}
