import SwiftUI
import SwiftData

struct MedicationListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Medication.name) private var medications: [Medication]
    @State private var showAddMedication = false
    @State private var editingMedication: Medication?

    var body: some View {
        NavigationStack {
            List {
                if medications.isEmpty {
                    ContentUnavailableView(
                        "No Medications",
                        systemImage: "pills",
                        description: Text("Add a medication to track compliance and get reminders.")
                    )
                } else {
                    ForEach(medications) { medication in
                        NavigationLink {
                            MedicationDetailView(medication: medication)
                        } label: {
                            MedicationRowView(medication: medication)
                        }
                    }
                    .onDelete(perform: deleteMedications)
                }
            }
            .navigationTitle("Medications")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddMedication = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddMedication) {
                NavigationStack {
                    AddMedicationView()
                }
            }
        }
    }

    private func deleteMedications(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(medications[index])
        }
        try? modelContext.save()
        Task {
            let descriptor = FetchDescriptor<Medication>()
            let meds = (try? modelContext.fetch(descriptor)) ?? []
            await NotificationService.shared.rescheduleAll(for: meds)
        }
    }
}

struct MedicationRowView: View {
    let medication: Medication

    private var todayStatus: String {
        let scheduled = ComplianceCalculator.scheduledDoses(for: [medication])
        let taken = scheduled.filter { dose in
            guard let log = ComplianceCalculator.doseLog(for: dose, in: [medication]) else { return false }
            return log.status == .taken || log.status == .late
        }.count
        return "\(taken)/\(scheduled.count) today"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(medication.name)
                    .font(.headline)
                if !medication.isActive {
                    Text("Inactive")
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.secondary.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
            Text(medication.dosage)
                .foregroundStyle(.secondary)
            Text(todayStatus)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct MedicationDetailView: View {
    @Bindable var medication: Medication
    @Environment(\.modelContext) private var modelContext
    @Query private var allMedications: [Medication]
    @State private var showEdit = false

    init(medication: Medication) {
        self.medication = medication
        _allMedications = Query(sort: \Medication.name)
    }

    var body: some View {
        List {
            Section("Details") {
                LabeledContent("Name", value: medication.name)
                LabeledContent("Dosage", value: medication.dosage)
                Toggle("Active", isOn: $medication.isActive)
                    .onChange(of: medication.isActive) { _, _ in
                        saveAndReschedule()
                    }
            }

            Section("Today's Doses") {
                let doses = ComplianceCalculator.scheduledDoses(for: [medication])
                if doses.isEmpty {
                    Text("No schedule set.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(doses) { dose in
                        NavigationLink {
                            DoseActionView(scheduledDose: dose)
                        } label: {
                            DoseRowView(dose: dose, medications: allMedications)
                        }
                    }
                }
            }

            Section("Schedule") {
                ForEach(medication.schedules.sorted(by: { lhs, rhs in
                    lhs.hour == rhs.hour ? lhs.minute < rhs.minute : lhs.hour < rhs.hour
                })) { schedule in
                    Text(schedule.timeLabel)
                }
            }
        }
        .navigationTitle(medication.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    showEdit = true
                }
            }
        }
        .sheet(isPresented: $showEdit) {
            NavigationStack {
                AddMedicationView(medication: medication)
            }
        }
    }

    private func saveAndReschedule() {
        try? modelContext.save()
        Task {
            await NotificationService.shared.rescheduleAll(for: allMedications)
        }
    }
}

struct DoseRowView: View {
    let dose: ScheduledDose
    let medications: [Medication]

    private var log: DoseLog? {
        ComplianceCalculator.doseLog(for: dose, in: medications)
    }

    var body: some View {
        HStack {
            Text(dose.schedule.timeLabel)
            Spacer()
            if let log {
                Text(log.status.label)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(statusColor(log.status).opacity(0.2))
                    .foregroundStyle(statusColor(log.status))
                    .clipShape(Capsule())
            } else {
                Text("Pending")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func statusColor(_ status: DoseStatus) -> Color {
        switch status {
        case .taken: .green
        case .skipped: .orange
        case .late: .yellow
        }
    }
}

#Preview {
    MedicationListView()
        .modelContainer(for: Medication.self, inMemory: true)
}
