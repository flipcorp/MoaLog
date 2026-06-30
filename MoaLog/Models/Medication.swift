import Foundation
import SwiftData

@Model
final class Medication {
    var id: UUID
    var name: String
    var dosage: String
    var isActive: Bool
    @Relationship(deleteRule: .cascade, inverse: \DoseSchedule.medication)
    var schedules: [DoseSchedule]
    @Relationship(deleteRule: .cascade, inverse: \DoseLog.medication)
    var doseLogs: [DoseLog]

    init(
        id: UUID = UUID(),
        name: String,
        dosage: String,
        isActive: Bool = true,
        schedules: [DoseSchedule] = [],
        doseLogs: [DoseLog] = []
    ) {
        self.id = id
        self.name = name
        self.dosage = dosage
        self.isActive = isActive
        self.schedules = schedules
        self.doseLogs = doseLogs
    }
}
