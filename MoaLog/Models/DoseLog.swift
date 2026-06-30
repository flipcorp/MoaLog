import Foundation
import SwiftData

@Model
final class DoseLog {
    var id: UUID
    var takenAt: Date
    var statusRaw: String
    var scheduledHour: Int
    var scheduledMinute: Int
    var medication: Medication?

    init(
        id: UUID = UUID(),
        takenAt: Date = .now,
        status: DoseStatus,
        scheduledHour: Int,
        scheduledMinute: Int,
        medication: Medication? = nil
    ) {
        self.id = id
        self.takenAt = takenAt
        self.statusRaw = status.rawValue
        self.scheduledHour = scheduledHour
        self.scheduledMinute = scheduledMinute
        self.medication = medication
    }

    var status: DoseStatus {
        get { DoseStatus(rawValue: statusRaw) ?? .taken }
        set { statusRaw = newValue.rawValue }
    }
}
