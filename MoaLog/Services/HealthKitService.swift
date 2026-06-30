import Foundation

protocol HealthDataSyncing {
    var isAvailable: Bool { get }
    func requestAuthorization() async throws
    func exportPainEntry(_ entry: PainEntry) async throws
    func exportMoodEntry(_ entry: MoodEntry) async throws
}

enum HealthKitError: Error {
    case notAvailable
}

final class StubHealthKitService: HealthDataSyncing {
    var isAvailable: Bool { false }

    func requestAuthorization() async throws {
        throw HealthKitError.notAvailable
    }

    func exportPainEntry(_ entry: PainEntry) async throws {
        throw HealthKitError.notAvailable
    }

    func exportMoodEntry(_ entry: MoodEntry) async throws {
        throw HealthKitError.notAvailable
    }
}
