import SwiftUI
import SwiftData

struct LogMoodView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var rating: Int = 3
    @State private var notes: String = ""

    private let moodOptions: [(value: Int, label: String, symbol: String)] = [
        (1, "Very low", "😞"),
        (2, "Low", "😕"),
        (3, "Okay", "😐"),
        (4, "Good", "🙂"),
        (5, "Very good", "😊")
    ]

    var body: some View {
        Form {
            Section("How are you feeling?") {
                HStack {
                    ForEach(moodOptions, id: \.value) { option in
                        Button {
                            rating = option.value
                        } label: {
                            VStack(spacing: 4) {
                                Text(option.symbol)
                                    .font(.largeTitle)
                                Text(option.label)
                                    .font(.caption2)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(rating == option.value ? Color.accentColor.opacity(0.2) : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Section("Notes") {
                TextField("Optional notes", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
        }
        .navigationTitle("Log Mood")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    save()
                }
            }
        }
    }

    private func save() {
        let entry = MoodEntry(rating: rating, notes: notes.isEmpty ? nil : notes)
        modelContext.insert(entry)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        LogMoodView()
    }
    .modelContainer(for: MoodEntry.self, inMemory: true)
}
