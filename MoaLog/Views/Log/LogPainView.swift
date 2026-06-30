import SwiftUI
import SwiftData

struct LogPainView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var initialType: PainType = .neuropathic

    @State private var painType: PainType = .neuropathic
    @State private var intensity: Double = 0
    @State private var bodyArea: String = "None"
    @State private var notes: String = ""

    private let bodyAreas = ["None", "Head", "Neck", "Back", "Chest", "Arms", "Hands", "Legs", "Feet", "Other"]

    var body: some View {
        Form {
            Section("Pain Type") {
                Picker("Type", selection: $painType) {
                    ForEach(PainType.allCases) { type in
                        Text(type.label).tag(type)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Intensity") {
                Slider(value: $intensity, in: 0...10, step: 1)
                Text("\(Int(intensity))/10 — \(intensityLabel)")
                    .foregroundStyle(.secondary)
            }

            Section("Body Area") {
                Picker("Area", selection: $bodyArea) {
                    ForEach(bodyAreas, id: \.self) { area in
                        Text(area).tag(area)
                    }
                }
            }

            Section("Notes") {
                TextField("Optional notes", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
        }
        .navigationTitle("Log Pain")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    save()
                }
            }
        }
        .onAppear {
            painType = initialType
        }
    }

    private var intensityLabel: String {
        switch Int(intensity) {
        case 0: "None"
        case 1...3: "Mild"
        case 4...6: "Moderate"
        case 7...8: "Severe"
        default: "Worst"
        }
    }

    private func save() {
        let entry = PainEntry(
            painType: painType,
            intensity: Int(intensity),
            bodyArea: bodyArea == "None" ? nil : bodyArea,
            notes: notes.isEmpty ? nil : notes
        )
        modelContext.insert(entry)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    NavigationStack {
        LogPainView()
    }
    .modelContainer(for: PainEntry.self, inMemory: true)
}
