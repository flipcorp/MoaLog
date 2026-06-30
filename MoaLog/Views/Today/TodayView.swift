import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationHandler: NotificationResponseHandler
    @Query(filter: #Predicate<Medication> { $0.isActive }, sort: \Medication.name)
    private var medications: [Medication]
    @Query(sort: \PainEntry.timestamp, order: .reverse)
    private var painEntries: [PainEntry]
    @Query(sort: \MoodEntry.timestamp, order: .reverse)
    private var moodEntries: [MoodEntry]

    @State private var showDoseAction = false
    @State private var selectedDose: ScheduledDose?

    private var compliance: (taken: Int, total: Int) {
        ComplianceCalculator.compliance(for: medications)
    }

    private var nextDose: ScheduledDose? {
        ComplianceCalculator.nextPendingDose(for: medications)
    }

    private var latestNeuropathic: PainEntry? {
        painEntries.first { $0.painType == .neuropathic }
    }

    private var latestMuscular: PainEntry? {
        painEntries.first { $0.painType == .muscular }
    }

    private var latestMood: MoodEntry? {
        moodEntries.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    complianceCard
                    nextDoseCard
                    recentLogsCard
                    quickLogCard
                }
                .padding()
            }
            .navigationTitle("Today")
            .onAppear {
                handlePendingNotification()
            }
            .onChange(of: notificationHandler.pendingPayload) { _, _ in
                handlePendingNotification()
            }
            .sheet(item: $selectedDose) { dose in
                DoseActionView(scheduledDose: dose)
            }
        }
    }

    private var complianceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Medication Compliance")
                .font(.headline)

            if compliance.total == 0 {
                Text("No medications scheduled for today.")
                    .foregroundStyle(.secondary)
            } else {
                ProgressView(value: Double(compliance.taken), total: Double(compliance.total))
                    .tint(.green)

                Text("\(compliance.taken)/\(compliance.total) doses taken")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private var nextDoseCard: some View {
        if let nextDose {
            VStack(alignment: .leading, spacing: 12) {
                Text("Next Dose")
                    .font(.headline)

                Text("\(nextDose.medication.name) · \(nextDose.medication.dosage)")
                Text(nextDose.schedule.timeLabel)
                    .font(.title2.bold())

                HStack {
                    Button("Taken") {
                        logDose(nextDose, status: .taken)
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Skipped") {
                        logDose(nextDose, status: .skipped)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var recentLogsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Logs")
                .font(.headline)

            if let latestNeuropathic {
                recentRow(
                    title: "Neuropathic pain",
                    detail: "\(latestNeuropathic.intensity)/10",
                    time: latestNeuropathic.timestamp
                )
            }

            if let latestMuscular {
                recentRow(
                    title: "Muscular pain",
                    detail: "\(latestMuscular.intensity)/10",
                    time: latestMuscular.timestamp
                )
            }

            if let latestMood {
                recentRow(
                    title: "Mood",
                    detail: moodLabel(latestMood.rating),
                    time: latestMood.timestamp
                )
            }

            if latestNeuropathic == nil && latestMuscular == nil && latestMood == nil {
                Text("No logs yet today.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var quickLogCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Log Now")
                .font(.headline)

            HStack {
                NavigationLink {
                    LogPainView(initialType: .neuropathic)
                } label: {
                    Label("Neuropathic", systemImage: "bolt.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                NavigationLink {
                    LogPainView(initialType: .muscular)
                } label: {
                    Label("Muscular", systemImage: "figure.walk")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            NavigationLink {
                LogMoodView()
            } label: {
                Label("Mood", systemImage: "face.smiling")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func recentRow(title: String, detail: String, time: Date) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                    .font(.subheadline.bold())
                Text(detail)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(DateHelpers.formatRelative(time))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func moodLabel(_ rating: Int) -> String {
        switch rating {
        case 1: "Very low"
        case 2: "Low"
        case 3: "Okay"
        case 4: "Good"
        default: "Very good"
        }
    }

    private func logDose(_ dose: ScheduledDose, status: DoseStatus) {
        if let existing = ComplianceCalculator.doseLog(for: dose, in: medications) {
            existing.status = status
            existing.takenAt = .now
        } else {
            let log = DoseLog(
                status: status,
                scheduledHour: dose.schedule.hour,
                scheduledMinute: dose.schedule.minute,
                medication: dose.medication
            )
            modelContext.insert(log)
        }
        try? modelContext.save()
    }

    private func handlePendingNotification() {
        guard let payload = notificationHandler.consumePendingPayload() else { return }
        notificationHandler.logDose(payload: payload, medications: medications, modelContext: modelContext)
    }
}

#Preview {
    TodayView()
        .environmentObject(NotificationResponseHandler.shared)
        .modelContainer(for: [Medication.self, PainEntry.self, MoodEntry.self], inMemory: true)
}
