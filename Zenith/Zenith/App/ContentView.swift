import SwiftUI
import SwiftData

struct ContentView: View {
    @EnvironmentObject var appState: AppStateManager
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \UserProfile.createdAt, order: .reverse) private var userProfiles: [UserProfile]

    var currentUser: UserProfile? {
        userProfiles.first
    }

    var body: some View {
        HomeView(user: currentUser)
    }
}

// MARK: - Home View

struct HomeView: View {
    let user: UserProfile?
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var appState: AppStateManager
    @StateObject private var gemini = GeminiService.shared

    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var journalEntries: [JournalEntry]
    @Query(sort: \Meditation.createdAt, order: .reverse) private var meditations: [Meditation]
    @Query(sort: \Challenge.createdAt, order: .reverse) private var challenges: [Challenge]

    @State private var showQuickAction = false
    @State private var selectedQuickAction: QuickAction?
    @State private var greeting: String = ""

    enum QuickAction: Identifiable {
        case journal
        case coach
        case meditate
        case breathe

        var id: String {
            switch self {
            case .journal: return "journal"
            case .coach: return "coach"
            case .meditate: return "meditate"
            case .breathe: return "breathe"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Header with greeting
                    headerSection

                    // Quick actions
                    quickActionsSection

                    // Mountain progress preview
                    mountainPreviewSection

                    // Continue where you left off
                    if !journalEntries.isEmpty || !meditations.isEmpty {
                        continueSection
                    }

                    // Active challenges
                    if !activeChallenges.isEmpty {
                        challengesSection
                    }

                    // Suggested actions
                    suggestionsSection

                    Spacer(minLength: 100)
                }
                .padding(.top, Spacing.md)
            }
            .background(Color.zenithBackground)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            updateGreeting()
        }
    }

    private var activeChallenges: [Challenge] {
        challenges.filter { !$0.isCompleted }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(greeting)
                .font(.zenithTitle2)
                .foregroundColor(.secondary)

            Text(user?.name.isEmpty == false ? user!.name : "Welcome")
                .font(.zenithLargeTitle)
                .fontWeight(.bold)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.md)
    }

    // MARK: - Quick Actions

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("What brings you here today?")
                .font(.zenithHeadline)
                .padding(.horizontal, Spacing.md)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    QuickActionCard(
                        icon: "pencil.line",
                        title: "Journal",
                        subtitle: "Reflect on your day",
                        color: .purple
                    ) {
                        appState.selectedTab = .journal
                    }

                    QuickActionCard(
                        icon: "bubble.left.and.bubble.right",
                        title: "Coach",
                        subtitle: "Get guidance",
                        color: .blue
                    ) {
                        appState.selectedTab = .coach
                    }

                    QuickActionCard(
                        icon: "sparkles",
                        title: "Meditate",
                        subtitle: "Find your calm",
                        color: .green
                    ) {
                        appState.selectedTab = .meditate
                    }

                    QuickActionCard(
                        icon: "wind",
                        title: "Breathe",
                        subtitle: "Quick relief",
                        color: .cyan
                    ) {
                        selectedQuickAction = .breathe
                        showQuickAction = true
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
        .sheet(item: $selectedQuickAction) { action in
            if action == .breathe {
                QuickBreathingView()
            }
        }
    }

    // MARK: - Mountain Preview

    private var mountainPreviewSection: some View {
        NavigationLink {
            MountainProgressView()
        } label: {
            VStack(spacing: Spacing.sm) {
                ZStack {
                    // Mountain background
                    MountainShape()
                        .fill(LinearGradient.mountainGradient)
                        .frame(height: 120)

                    // Progress indicator
                    VStack {
                        Spacer()
                        HStack {
                            VStack(alignment: .leading) {
                                Text("\(Int(user?.mountainHeight ?? 0)) ft")
                                    .font(.zenithTitle2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)

                                Text("Keep climbing!")
                                    .font(.zenithCaption)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                            Spacer()

                            Image(systemName: "chevron.right")
                                .foregroundColor(.white.opacity(0.6))
                        }
                        .padding(Spacing.md)
                    }
                }
                .cornerRadius(CornerRadius.large)
            }
            .padding(.horizontal, Spacing.md)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Continue Section

    private var continueSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Continue")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    // Recent journal entries
                    ForEach(journalEntries.prefix(2)) { entry in
                        NavigationLink {
                            JournalEntryView(entry: entry)
                        } label: {
                            ContinueCard(
                                icon: "book.closed",
                                title: "Journal Entry",
                                subtitle: entry.createdAt.relativeDescription,
                                preview: entry.preview,
                                color: .purple
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    // Recent meditations
                    ForEach(meditations.prefix(2)) { meditation in
                        NavigationLink {
                            MeditationPlayerView(meditation: meditation)
                        } label: {
                            ContinueCard(
                                icon: "sparkles",
                                title: meditation.title,
                                subtitle: meditation.formattedDuration,
                                preview: meditation.meditationDescription,
                                color: .green
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Challenges Section

    private var challengesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(
                title: "Active Challenges",
                action: { appState.selectedTab = .progress },
                actionLabel: "See All"
            )

            ForEach(activeChallenges.prefix(2)) { challenge in
                NavigationLink {
                    ChallengeDetailView(challenge: challenge)
                } label: {
                    ChallengeCard(challenge: challenge)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Suggestions Section

    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Suggested for You")

            VStack(spacing: Spacing.sm) {
                SuggestionCard(
                    icon: "moon.stars",
                    title: "Evening Wind-Down",
                    subtitle: "A 5-minute meditation for restful sleep",
                    action: {
                        appState.selectedTab = .meditate
                    }
                )

                SuggestionCard(
                    icon: "lightbulb",
                    title: "Weekly Reflection",
                    subtitle: "Take a moment to review your week",
                    action: {
                        appState.selectedTab = .journal
                    }
                )
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    private func updateGreeting() {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12:
            greeting = "Good morning"
        case 12..<17:
            greeting = "Good afternoon"
        default:
            greeting = "Good evening"
        }
    }
}

// MARK: - Quick Action Card

struct QuickActionCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.light()
            action()
        }) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(color)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.zenithHeadline)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: 130, alignment: .leading)
            .padding(Spacing.md)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.large)
            .zenithCardShadow()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Continue Card

struct ContinueCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let preview: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)

                Spacer()

                Text(subtitle)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Text(title)
                .font(.zenithSubheadline)
                .fontWeight(.medium)
                .lineLimit(1)

            Text(preview)
                .font(.zenithCaption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .frame(width: 180, alignment: .leading)
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
    }
}

// MARK: - Challenge Card

struct ChallengeCard: View {
    let challenge: Challenge

    var body: some View {
        HStack(spacing: Spacing.md) {
            ProgressRing(
                progress: challenge.progressPercentage,
                lineWidth: 4,
                size: 50
            )
            .overlay(
                Text("\(challenge.currentDay)/\(challenge.durationDays)")
                    .font(.zenithCaption)
                    .fontWeight(.medium)
            )

            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(challenge.title)
                    .font(.zenithHeadline)

                Text("Day \(challenge.currentDay + 1) of \(challenge.durationDays)")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
    }
}

// MARK: - Suggestion Card

struct SuggestionCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.light()
            action()
        }) {
            HStack(spacing: Spacing.md) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(.calmBlue)
                    .frame(width: 44, height: 44)
                    .background(Color.calmBlue.opacity(0.15))
                    .cornerRadius(CornerRadius.small)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.zenithSubheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding(Spacing.md)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.medium)
            .zenithCardShadow()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Mountain Shape

struct MountainShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        let width = rect.width
        let height = rect.height

        path.move(to: CGPoint(x: 0, y: height))

        // First mountain
        path.addLine(to: CGPoint(x: width * 0.15, y: height * 0.6))
        path.addLine(to: CGPoint(x: width * 0.25, y: height * 0.3))
        path.addLine(to: CGPoint(x: width * 0.35, y: height * 0.5))

        // Second (main) mountain
        path.addLine(to: CGPoint(x: width * 0.45, y: height * 0.25))
        path.addLine(to: CGPoint(x: width * 0.55, y: height * 0.1))
        path.addLine(to: CGPoint(x: width * 0.65, y: height * 0.25))

        // Third mountain
        path.addLine(to: CGPoint(x: width * 0.75, y: height * 0.4))
        path.addLine(to: CGPoint(x: width * 0.85, y: height * 0.55))
        path.addLine(to: CGPoint(x: width, y: height * 0.7))

        path.addLine(to: CGPoint(x: width, y: height))
        path.closeSubpath()

        return path
    }
}

// MARK: - Quick Breathing View

struct QuickBreathingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var phase: BreathingCircle.BreathPhase = .inhale
    @State private var cycleCount = 0
    @State private var isActive = true

    private let totalCycles = 3

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.xl) {
                Spacer()

                BreathingCircle(phase: phase)

                Text(phase.instruction)
                    .font(.zenithTitle2)
                    .fontWeight(.medium)
                    .animation(.easeInOut, value: phase)

                Text("Cycle \(cycleCount + 1) of \(totalCycles)")
                    .font(.zenithSubheadline)
                    .foregroundColor(.secondary)

                Spacer()

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(ZenithSecondaryButtonStyle())
                .padding(.horizontal, Spacing.lg)
            }
            .padding()
            .navigationTitle("Quick Breathe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            startBreathingCycle()
        }
        .onDisappear {
            isActive = false
        }
    }

    private func startBreathingCycle() {
        guard isActive else { return }

        // Inhale
        phase = .inhale
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            guard isActive else { return }

            // Hold
            phase = .hold
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                guard isActive else { return }

                // Exhale
                phase = .exhale
                DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
                    guard isActive else { return }

                    cycleCount += 1
                    if cycleCount < totalCycles {
                        startBreathingCycle()
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppStateManager())
        .environmentObject(ThemeManager.shared)
        .modelContainer(for: [UserProfile.self, JournalEntry.self, Meditation.self, Challenge.self], inMemory: true)
}
