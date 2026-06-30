import SwiftUI
import SwiftData

struct DoseActionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Medication.name) private var medications: [Medication]

    let scheduledDose: ScheduledDose

    private var existingLog: DoseLog? {
        ComplianceCalculator.doseLog(for: scheduledDose, in: medications)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text(scheduledDose.medication.name)
                        .font(.title2.bold())
                    Text(scheduledDose.medication.dosage)
                        .foregroundStyle(.secondary)
                    Text("Scheduled for \(scheduledDose.schedule.timeLabel)")
                        .font(.headline)
                }
                .padding(.top, 32)

                if let existingLog {
                    Text("Current status: \(existingLog.status.label)")
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 12) {
                    Button("Taken") {
                        log(status: .taken)
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)

                    Button("Late") {
                        log(status: .late)
                    }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)

                    Button("Skipped") {
                        log(status: .skipped)
                    }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("Log Dose")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private func log(status: DoseStatus) {
        if let existingLog {
            existingLog.status = status
            existingLog.takenAt = .now
        } else {
            let log = DoseLog(
                status: status,
                scheduledHour: scheduledDose.schedule.hour,
                scheduledMinute: scheduledDose.schedule.minute,
                medication: scheduledDose.medication
            )
            modelContext.insert(log)
        }
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    let medication = Medication(name: "Gabapentin", dosage: "300mg")
    let schedule = DoseSchedule(hour: 8, minute: 0, medication: medication)
    medication.schedules = [schedule]
    let dose = ScheduledDose(medication: medication, schedule: schedule)

    return DoseActionView(scheduledDose: dose)
        .modelContainer(for: Medication.self, inMemory: true)
}
