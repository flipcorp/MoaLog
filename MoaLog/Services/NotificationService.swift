import Foundation
import UserNotifications

@MainActor
final class NotificationService: NSObject, ObservableObject {
    static let shared = NotificationService()

    static let categoryIdentifier = "MEDICATION_DOSE"
    static let takenActionIdentifier = "TAKEN_ACTION"
    static let skippedActionIdentifier = "SKIPPED_ACTION"

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private override init() {
        super.init()
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            if granted {
                registerCategories()
            }
            return granted
        } catch {
            await refreshAuthorizationStatus()
            return false
        }
    }

    func registerCategories() {
        let taken = UNNotificationAction(
            identifier: Self.takenActionIdentifier,
            title: "Taken",
            options: [.foreground]
        )
        let skipped = UNNotificationAction(
            identifier: Self.skippedActionIdentifier,
            title: "Skipped",
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: Self.categoryIdentifier,
            actions: [taken, skipped],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    func rescheduleAll(for medications: [Medication]) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        guard authorizationStatus == .authorized || authorizationStatus == .provisional else {
            return
        }

        registerCategories()

        for medication in medications where medication.isActive {
            for schedule in medication.schedules {
                let content = UNMutableNotificationContent()
                content.title = "Medication reminder"
                content.body = "Time for \(medication.name) (\(medication.dosage))"
                content.sound = .default
                content.categoryIdentifier = Self.categoryIdentifier
                content.userInfo = [
                    "medicationId": medication.id.uuidString,
                    "hour": schedule.hour,
                    "minute": schedule.minute
                ]

                var dateComponents = DateComponents()
                dateComponents.hour = schedule.hour
                dateComponents.minute = schedule.minute

                let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
                let identifier = notificationIdentifier(
                    medicationId: medication.id,
                    hour: schedule.hour,
                    minute: schedule.minute
                )
                let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
                try? await center.add(request)
            }
        }
    }

    func notificationIdentifier(medicationId: UUID, hour: Int, minute: Int) -> String {
        "med-\(medicationId.uuidString)-\(hour)-\(minute)"
    }
}

struct NotificationDosePayload: Equatable {
    let medicationId: UUID
    let hour: Int
    let minute: Int
    let status: DoseStatus

    init?(userInfo: [AnyHashable: Any], status: DoseStatus) {
        guard
            let medicationIdString = userInfo["medicationId"] as? String,
            let medicationId = UUID(uuidString: medicationIdString),
            let hour = userInfo["hour"] as? Int,
            let minute = userInfo["minute"] as? Int
        else {
            return nil
        }
        self.medicationId = medicationId
        self.hour = hour
        self.minute = minute
        self.status = status
    }
}
