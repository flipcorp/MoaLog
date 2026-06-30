import Foundation

enum DoseStatus: String, Codable, CaseIterable, Identifiable {
    case taken
    case skipped
    case late

    var id: String { rawValue }

    var label: String {
        switch self {
        case .taken: "Taken"
        case .skipped: "Skipped"
        case .late: "Late"
        }
    }
}
