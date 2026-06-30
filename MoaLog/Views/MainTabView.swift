import SwiftUI
import SwiftData

struct MainTabView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem {
                    Label("Today", systemImage: "sun.max")
                }

            LogTabView()
                .tabItem {
                    Label("Log", systemImage: "plus.circle")
                }

            HistoryView()
                .tabItem {
                    Label("History", systemImage: "clock")
                }

            MedicationListView()
                .tabItem {
                    Label("Meds", systemImage: "pills")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}

struct LogTabView: View {
    var body: some View {
        NavigationStack {
            List {
                NavigationLink {
                    LogPainView()
                } label: {
                    Label("Log Pain", systemImage: "waveform.path.ecg")
                }

                NavigationLink {
                    LogMoodView()
                } label: {
                    Label("Log Mood", systemImage: "face.smiling")
                }
            }
            .navigationTitle("Log")
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: [Medication.self, PainEntry.self, MoodEntry.self], inMemory: true)
}
