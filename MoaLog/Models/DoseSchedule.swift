import Foundation
import SwiftData

@Model
final class DoseSchedule {
    var id: UUID
    var hour: Int
    var minute: Int
    var medication: Medication?

    init(id: UUID = UUID(), hour: Int, minute: Int, medication: Medication? = nil) {
        self.id = id
        self.hour = hour
        self.minute = minute
        self.medication = medication
    }

    var timeLabel: String {
        DateHelpers.formatTime(hour: hour, minute: minute)
    }
}
