import SwiftUI
import SwiftData

@main
struct MoaLogApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var notificationHandler = NotificationResponseHandler.shared

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Medication.self,
            DoseSchedule.self,
            DoseLog.self,
            PainEntry.self,
            MoodEntry.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(notificationHandler)
                .onAppear {
                    Task {
                        await NotificationService.shared.refreshAuthorizationStatus()
                    }
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
