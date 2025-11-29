import SwiftUI

struct TabBarView: View {
    @EnvironmentObject var appState: AppStateManager
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            ContentView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(AppStateManager.Tab.home)

            JournalView()
                .tabItem {
                    Label("Journal", systemImage: "book.fill")
                }
                .tag(AppStateManager.Tab.journal)

            CoachingView()
                .tabItem {
                    Label("Coach", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .tag(AppStateManager.Tab.coach)

            MeditationView()
                .tabItem {
                    Label("Meditate", systemImage: "sparkles")
                }
                .tag(AppStateManager.Tab.meditate)

            ProgressTabView()
                .tabItem {
                    Label("Progress", systemImage: "mountain.2.fill")
                }
                .tag(AppStateManager.Tab.progress)
        }
        .tint(.calmBlue)
    }
}

// MARK: - Progress Tab View

struct ProgressTabView: View {
    @State private var selectedSegment = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Segment picker
                Picker("View", selection: $selectedSegment) {
                    Text("Journey").tag(0)
                    Text("Insights").tag(1)
                    Text("Challenges").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.sm)

                // Content
                TabView(selection: $selectedSegment) {
                    MountainProgressView()
                        .tag(0)

                    InsightsView()
                        .tag(1)

                    ChallengesView()
                        .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .navigationTitle("Progress")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
        }
    }
}

#Preview {
    TabBarView()
        .environmentObject(AppStateManager())
        .environmentObject(ThemeManager.shared)
        .modelContainer(for: [UserProfile.self, JournalEntry.self], inMemory: true)
}
