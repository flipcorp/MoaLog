import Foundation

enum PainType: String, Codable, CaseIterable, Identifiable {
    case neuropathic
    case muscular

    var id: String { rawValue }

    var label: String {
        switch self {
        case .neuropathic: "Neuropathic"
        case .muscular: "Muscular"
        }
    }
}
