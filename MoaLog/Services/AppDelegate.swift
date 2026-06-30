import SwiftData
import UIKit
import UserNotifications

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        Task { @MainActor in
            _ = await NotificationService.shared.requestAuthorization()
        }
        return true
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let status: DoseStatus?
        switch response.actionIdentifier {
        case NotificationService.takenActionIdentifier:
            status = .taken
        case NotificationService.skippedActionIdentifier:
            status = .skipped
        case UNNotificationDefaultActionIdentifier:
            return
        default:
            return
        }

        guard let status, let payload = NotificationDosePayload(userInfo: userInfo, status: status) else {
            return
        }

        await NotificationResponseHandler.shared.handle(payload: payload)
    }
}

@MainActor
final class NotificationResponseHandler: ObservableObject {
    static let shared = NotificationResponseHandler()

    @Published var pendingPayload: NotificationDosePayload?

    func handle(payload: NotificationDosePayload) {
        pendingPayload = payload
    }

    func consumePendingPayload() -> NotificationDosePayload? {
        defer { pendingPayload = nil }
        return pendingPayload
    }

    func logDose(
        payload: NotificationDosePayload,
        medications: [Medication],
        modelContext: ModelContext
    ) {
        guard let medication = medications.first(where: { $0.id == payload.medicationId }) else {
            return
        }

        if let existing = ComplianceCalculator.doseLog(
            for: ScheduledDose(medication: medication, schedule: DoseSchedule(hour: payload.hour, minute: payload.minute)),
            in: medications
        ) {
            existing.status = payload.status
            existing.takenAt = .now
        } else {
            let log = DoseLog(
                status: payload.status,
                scheduledHour: payload.hour,
                scheduledMinute: payload.minute,
                medication: medication
            )
            modelContext.insert(log)
        }
        try? modelContext.save()
    }
}
