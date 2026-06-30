import SwiftUI
import SwiftData

struct AddMedicationView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Medication.name) private var allMedications: [Medication]

    var medication: Medication?

    @State private var name: String = ""
    @State private var dosage: String = ""
    @State private var isActive: Bool = true
    @State private var scheduleTimes: [Date] = [
        DateHelpers.scheduledDate(hour: 8, minute: 0),
        DateHelpers.scheduledDate(hour: 20, minute: 0)
    ]

    private var isEditing: Bool { medication != nil }

    var body: some View {
        Form {
            Section("Medication") {
                TextField("Name", text: $name)
                TextField("Dosage (e.g. 300mg)", text: $dosage)
                Toggle("Active", isOn: $isActive)
            }

            Section("Daily Schedule") {
                ForEach(scheduleTimes.indices, id: \.self) { index in
                    DatePicker(
                        "Time \(index + 1)",
                        selection: $scheduleTimes[index],
                        displayedComponents: .hourAndMinute
                    )
                }
                .onDelete(perform: deleteTime)

                Button("Add Time") {
                    scheduleTimes.append(DateHelpers.scheduledDate(hour: 12, minute: 0))
                }
            }
        }
        .navigationTitle(isEditing ? "Edit Medication" : "Add Medication")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || dosage.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .onAppear(perform: loadExisting)
    }

    private func loadExisting() {
        guard let medication else { return }
        name = medication.name
        dosage = medication.dosage
        isActive = medication.isActive
        scheduleTimes = medication.schedules.map { schedule in
            DateHelpers.scheduledDate(hour: schedule.hour, minute: schedule.minute)
        }
        if scheduleTimes.isEmpty {
            scheduleTimes = [DateHelpers.scheduledDate(hour: 8, minute: 0)]
        }
    }

    private func deleteTime(at offsets: IndexSet) {
        scheduleTimes.remove(atOffsets: offsets)
        if scheduleTimes.isEmpty {
            scheduleTimes = [DateHelpers.scheduledDate(hour: 8, minute: 0)]
        }
    }

    private func save() {
        let calendar = Calendar.current
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let trimmedDosage = dosage.trimmingCharacters(in: .whitespaces)

        if let medication {
            medication.name = trimmedName
            medication.dosage = trimmedDosage
            medication.isActive = isActive
            medication.schedules.forEach { modelContext.delete($0) }
            medication.schedules.removeAll()
            for time in scheduleTimes {
                let components = calendar.dateComponents([.hour, .minute], from: time)
                let schedule = DoseSchedule(
                    hour: components.hour ?? 0,
                    minute: components.minute ?? 0,
                    medication: medication
                )
                modelContext.insert(schedule)
                medication.schedules.append(schedule)
            }
        } else {
            let newMedication = Medication(name: trimmedName, dosage: trimmedDosage, isActive: isActive)
            modelContext.insert(newMedication)
            for time in scheduleTimes {
                let components = calendar.dateComponents([.hour, .minute], from: time)
                let schedule = DoseSchedule(
                    hour: components.hour ?? 0,
                    minute: components.minute ?? 0,
                    medication: newMedication
                )
                modelContext.insert(schedule)
                newMedication.schedules.append(schedule)
            }
        }

        try? modelContext.save()

        Task {
            _ = await NotificationService.shared.requestAuthorization()
            let descriptor = FetchDescriptor<Medication>()
            let meds = (try? modelContext.fetch(descriptor)) ?? allMedications
            await NotificationService.shared.rescheduleAll(for: meds)
        }

        dismiss()
    }
}

#Preview {
    NavigationStack {
        AddMedicationView()
    }
    .modelContainer(for: Medication.self, inMemory: true)
}
