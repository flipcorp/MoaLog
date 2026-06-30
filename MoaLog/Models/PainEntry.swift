import Foundation
import SwiftData

@Model
final class PainEntry {
    var id: UUID
    var timestamp: Date
    var painTypeRaw: String
    var intensity: Int
    var bodyArea: String?
    var notes: String?

    init(
        id: UUID = UUID(),
        timestamp: Date = .now,
        painType: PainType,
        intensity: Int,
        bodyArea: String? = nil,
        notes: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.painTypeRaw = painType.rawValue
        self.intensity = intensity
        self.bodyArea = bodyArea
        self.notes = notes
    }

    var painType: PainType {
        get { PainType(rawValue: painTypeRaw) ?? .neuropathic }
        set { painTypeRaw = newValue.rawValue }
    }
}
