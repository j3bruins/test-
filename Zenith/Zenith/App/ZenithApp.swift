import SwiftUI
import SwiftData

@main
struct ZenithApp: App {
    @StateObject private var appState = AppStateManager()
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var crisisService = CrisisDetectionService.shared

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            JournalEntry.self,
            CoachSession.self,
            Meditation.self,
            Challenge.self,
            KnowledgeNode.self,
            InsightReport.self
        ])

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(themeManager)
                .environmentObject(crisisService)
                .preferredColorScheme(themeManager.colorScheme)
                .sheet(isPresented: $crisisService.showCrisisAlert) {
                    CrisisAlertView()
                }
        }
        .modelContainer(sharedModelContainer)
    }
}

// MARK: - App State Manager

final class AppStateManager: ObservableObject {
    @Published var isOnboardingComplete: Bool {
        didSet {
            UserDefaults.standard.set(isOnboardingComplete, forKey: "isOnboardingComplete")
        }
    }

    @Published var selectedTab: Tab = .home
    @Published var showPaywall = false
    @Published var isLoading = false

    enum Tab: Hashable {
        case home
        case journal
        case coach
        case meditate
        case progress
    }

    init() {
        self.isOnboardingComplete = UserDefaults.standard.bool(forKey: "isOnboardingComplete")
    }

    func completeOnboarding() {
        withAnimation(.easeInOut(duration: 0.5)) {
            isOnboardingComplete = true
        }
    }

    func resetOnboarding() {
        isOnboardingComplete = false
    }
}

// MARK: - Root View

struct RootView: View {
    @EnvironmentObject var appState: AppStateManager
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]

    var body: some View {
        Group {
            if appState.isOnboardingComplete {
                TabBarView()
            } else {
                OnboardingView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: appState.isOnboardingComplete)
    }
}

#Preview {
    RootView()
        .environmentObject(AppStateManager())
        .environmentObject(ThemeManager.shared)
        .environmentObject(CrisisDetectionService.shared)
        .modelContainer(for: [UserProfile.self, JournalEntry.self], inMemory: true)
}
