import Foundation
import SwiftData

@Model
final class MoodEntry {
    var id: UUID
    var timestamp: Date
    var rating: Int
    var notes: String?

    init(
        id: UUID = UUID(),
        timestamp: Date = .now,
        rating: Int,
        notes: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.rating = rating
        self.notes = notes
    }
}
