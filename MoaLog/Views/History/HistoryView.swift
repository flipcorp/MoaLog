import SwiftUI
import SwiftData

enum HistoryFilter: String, CaseIterable, Identifiable {
    case all
    case pain
    case mood
    case meds

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .pain: "Pain"
        case .mood: "Mood"
        case .meds: "Meds"
        }
    }
}

enum HistoryItem: Identifiable {
    case pain(PainEntry)
    case mood(MoodEntry)
    case dose(DoseLog)

    var id: String {
        switch self {
        case .pain(let entry): "pain-\(entry.id.uuidString)"
        case .mood(let entry): "mood-\(entry.id.uuidString)"
        case .dose(let log): "dose-\(log.id.uuidString)"
        }
    }

    var timestamp: Date {
        switch self {
        case .pain(let entry): entry.timestamp
        case .mood(let entry): entry.timestamp
        case .dose(let log): log.takenAt
        }
    }
}

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PainEntry.timestamp, order: .reverse) private var painEntries: [PainEntry]
    @Query(sort: \MoodEntry.timestamp, order: .reverse) private var moodEntries: [MoodEntry]
    @Query(sort: \DoseLog.takenAt, order: .reverse) private var doseLogs: [DoseLog]

    @State private var filter: HistoryFilter = .all

    private var items: [HistoryItem] {
        var all: [HistoryItem] = []
        if filter == .all || filter == .pain {
            all.append(contentsOf: painEntries.map(HistoryItem.pain))
        }
        if filter == .all || filter == .mood {
            all.append(contentsOf: moodEntries.map(HistoryItem.mood))
        }
        if filter == .all || filter == .meds {
            all.append(contentsOf: doseLogs.map(HistoryItem.dose))
        }
        return all.sorted { $0.timestamp > $1.timestamp }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterBar

                if items.isEmpty {
                    ContentUnavailableView(
                        "No History",
                        systemImage: "clock",
                        description: Text("Your logged entries will appear here.")
                    )
                } else {
                    List {
                        ForEach(items) { item in
                            HistoryRowView(item: item)
                        }
                        .onDelete(perform: deleteItems)
                    }
                }
            }
            .navigationTitle("History")
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(HistoryFilter.allCases) { option in
                    Button {
                        filter = option
                    } label: {
                        Text(option.label)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(filter == option ? Color.accentColor : Color.secondary.opacity(0.15))
                            .foregroundStyle(filter == option ? Color.white : Color.primary)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding()
        }
    }

    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            switch items[index] {
            case .pain(let entry):
                modelContext.delete(entry)
            case .mood(let entry):
                modelContext.delete(entry)
            case .dose(let log):
                modelContext.delete(log)
            }
        }
        try? modelContext.save()
    }
}

struct HistoryRowView: View {
    let item: HistoryItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: iconName)
                .foregroundStyle(iconColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(item.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }

    private var title: String {
        switch item {
        case .pain(let entry):
            "\(entry.painType.label) pain"
        case .mood:
            "Mood"
        case .dose:
            "Medication dose"
        }
    }

    private var subtitle: String {
        switch item {
        case .pain(let entry):
            var parts = ["\(entry.intensity)/10"]
            if let bodyArea = entry.bodyArea { parts.append(bodyArea) }
            if let notes = entry.notes, !notes.isEmpty { parts.append(notes) }
            return parts.joined(separator: " · ")
        case .mood(let entry):
            let moodText: String = switch entry.rating {
            case 1: "Very low"
            case 2: "Low"
            case 3: "Okay"
            case 4: "Good"
            default: "Very good"
            }
            if let notes = entry.notes, !notes.isEmpty {
                return "\(moodText) · \(notes)"
            }
            return moodText
        case .dose(let log):
            let medName = log.medication?.name ?? "Unknown"
            return "\(medName) · \(log.status.label) · \(DateHelpers.formatTime(hour: log.scheduledHour, minute: log.scheduledMinute))"
        }
    }

    private var iconName: String {
        switch item {
        case .pain(let entry):
            entry.painType == .neuropathic ? "bolt.fill" : "figure.walk"
        case .mood:
            "face.smiling"
        case .dose:
            "pills"
        }
    }

    private var iconColor: Color {
        switch item {
        case .pain: .red
        case .mood: .blue
        case .dose: .green
        }
    }
}

#Preview {
    HistoryView()
        .modelContainer(for: [PainEntry.self, MoodEntry.self, DoseLog.self], inMemory: true)
}
