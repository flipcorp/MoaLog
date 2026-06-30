import Foundation

enum DateHelpers {
    static func startOfDay(for date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    static func endOfDay(for date: Date, calendar: Calendar = .current) -> Date {
        let start = startOfDay(for: date, calendar: calendar)
        return calendar.date(byAdding: .day, value: 1, to: start) ?? date
    }

    static func isSameDay(_ lhs: Date, _ rhs: Date, calendar: Calendar = .current) -> Bool {
        calendar.isDate(lhs, inSameDayAs: rhs)
    }

    static func formatTime(hour: Int, minute: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let calendar = Calendar.current
        guard let date = calendar.date(from: components) else {
            return String(format: "%02d:%02d", hour, minute)
        }
        return date.formatted(date: .omitted, time: .shortened)
    }

    static func formatRelative(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: .now)
    }

    static func scheduledDate(hour: Int, minute: Int, on day: Date = .now, calendar: Calendar = .current) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components) ?? day
    }
}

struct ScheduledDose: Identifiable, Hashable {
    let id: String
    let medication: Medication
    let schedule: DoseSchedule
    let scheduledAt: Date

    init(medication: Medication, schedule: DoseSchedule, on day: Date = .now) {
        self.medication = medication
        self.schedule = schedule
        self.scheduledAt = DateHelpers.scheduledDate(hour: schedule.hour, minute: schedule.minute, on: day)
        self.id = "\(medication.id.uuidString)-\(schedule.id.uuidString)-\(schedule.hour)-\(schedule.minute)"
    }

    static func == (lhs: ScheduledDose, rhs: ScheduledDose) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

enum ComplianceCalculator {
    static func scheduledDoses(for medications: [Medication], on day: Date = .now) -> [ScheduledDose] {
        medications
            .filter(\.isActive)
            .flatMap { medication in
                medication.schedules.map { ScheduledDose(medication: medication, schedule: $0, on: day) }
            }
            .sorted { $0.scheduledAt < $1.scheduledAt }
    }

    static func doseLog(
        for scheduledDose: ScheduledDose,
        in medications: [Medication],
        on day: Date = .now
    ) -> DoseLog? {
        guard let medication = medications.first(where: { $0.id == scheduledDose.medication.id }) else {
            return nil
        }
        return medication.doseLogs.first { log in
            DateHelpers.isSameDay(log.takenAt, day)
                && log.scheduledHour == scheduledDose.schedule.hour
                && log.scheduledMinute == scheduledDose.schedule.minute
        }
    }

    static func compliance(for medications: [Medication], on day: Date = .now) -> (taken: Int, total: Int) {
        let scheduled = scheduledDoses(for: medications, on: day)
        let total = scheduled.count
        let taken = scheduled.filter { dose in
            guard let log = doseLog(for: dose, in: medications, on: day) else { return false }
            return log.status == .taken || log.status == .late
        }.count
        return (taken, total)
    }

    static func nextPendingDose(for medications: [Medication], on day: Date = .now) -> ScheduledDose? {
        let now = Date()
        return scheduledDoses(for: medications, on: day).first { dose in
            doseLog(for: dose, in: medications, on: day) == nil && dose.scheduledAt >= now
        } ?? scheduledDoses(for: medications, on: day).first { dose in
            doseLog(for: dose, in: medications, on: day) == nil
        }
    }
}
