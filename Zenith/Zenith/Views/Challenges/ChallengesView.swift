import SwiftUI
import SwiftData

struct ChallengesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Challenge.createdAt, order: .reverse) private var challenges: [Challenge]

    @StateObject private var gemini = GeminiService.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    @State private var showCreateChallenge = false

    var activeChallenges: [Challenge] {
        challenges.filter { !$0.isCompleted }
    }

    var completedChallenges: [Challenge] {
        challenges.filter { $0.isCompleted }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Create challenge CTA
                createChallengeCTA

                // Suggested challenges
                suggestedChallengesSection

                // Active challenges
                if !activeChallenges.isEmpty {
                    activeChallengesSection
                }

                // Completed challenges
                if !completedChallenges.isEmpty {
                    completedChallengesSection
                }
            }
            .padding(.vertical, Spacing.md)
        }
        .background(Color.zenithBackground)
        .sheet(isPresented: $showCreateChallenge) {
            CreateChallengeView()
        }
    }

    // MARK: - Create Challenge CTA

    private var createChallengeCTA: some View {
        Button {
            showCreateChallenge = true
        } label: {
            HStack(spacing: Spacing.md) {
                ZStack {
                    Circle()
                        .fill(LinearGradient.primaryGradient)
                        .frame(width: 50, height: 50)

                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Create Custom Challenge")
                        .font(.zenithHeadline)
                        .foregroundColor(.primary)

                    Text("AI generates a personalized plan for you")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .zenithCard()
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Spacing.md)
    }

    // MARK: - Suggested Challenges

    private var suggestedChallengesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Suggested Challenges")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(suggestedChallenges) { suggestion in
                        SuggestedChallengeCard(challenge: suggestion) {
                            startChallenge(suggestion)
                        }
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    private var suggestedChallenges: [SuggestedChallenge] {
        [
            SuggestedChallenge(
                title: "5-Day Stress Reset",
                description: "Learn to manage daily stress through journaling and meditation",
                duration: 5,
                category: .anxiety,
                icon: "wind"
            ),
            SuggestedChallenge(
                title: "7-Day Gratitude Journey",
                description: "Cultivate appreciation and positive thinking",
                duration: 7,
                category: .mindfulness,
                icon: "sun.max.fill"
            ),
            SuggestedChallenge(
                title: "Work-Life Balance",
                description: "Navigate professional challenges with clarity",
                duration: 5,
                category: .workConflict,
                icon: "briefcase.fill"
            ),
            SuggestedChallenge(
                title: "Self-Compassion Week",
                description: "Build a kinder relationship with yourself",
                duration: 7,
                category: .selfEsteem,
                icon: "heart.fill"
            )
        ]
    }

    // MARK: - Active Challenges

    private var activeChallengesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Active Challenges")

            ForEach(activeChallenges) { challenge in
                NavigationLink {
                    ChallengeDetailView(challenge: challenge)
                } label: {
                    ActiveChallengeCard(challenge: challenge)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Completed Challenges

    private var completedChallengesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(
                title: "Completed",
                action: {},
                actionLabel: "See All"
            )

            ForEach(completedChallenges.prefix(3)) { challenge in
                CompletedChallengeCard(challenge: challenge)
                    .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Actions

    private func startChallenge(_ suggestion: SuggestedChallenge) {
        let challenge = Challenge(
            title: suggestion.title,
            description: suggestion.description,
            durationDays: suggestion.duration,
            category: suggestion.category
        )

        // Generate daily tasks
        Task {
            do {
                let userContext = try await knowledgeGraph.buildUserContext(modelContext: modelContext)
                let content = try await gemini.generateChallenge(
                    topic: suggestion.title,
                    duration: suggestion.duration,
                    userContext: userContext
                )

                await MainActor.run {
                    challenge.dailyTasks = content.dailyTasks.map {
                        DailyTask(
                            day: $0.day,
                            title: $0.title,
                            description: $0.description,
                            taskType: TaskType(rawValue: $0.taskType) ?? .action
                        )
                    }
                    challenge.companionMeditations = content.meditationThemes
                    challenge.journalPrompts = content.journalPrompts
                    challenge.isAIGenerated = true

                    modelContext.insert(challenge)
                    HapticFeedback.success()
                }
            } catch {
                // Create with default tasks
                await MainActor.run {
                    modelContext.insert(challenge)
                }
            }
        }
    }
}

// MARK: - Suggested Challenge Model

struct SuggestedChallenge: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let duration: Int
    let category: ChallengeCategory
    let icon: String
}

// MARK: - Suggested Challenge Card

struct SuggestedChallengeCard: View {
    let challenge: SuggestedChallenge
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Image(systemName: challenge.icon)
                    .font(.system(size: 24))
                    .foregroundColor(.calmBlue)

                Spacer()

                Text("\(challenge.duration) days")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Text(challenge.title)
                .font(.zenithSubheadline)
                .fontWeight(.medium)
                .lineLimit(2)

            Text(challenge.description)
                .font(.zenithCaption)
                .foregroundColor(.secondary)
                .lineLimit(2)

            Button("Start", action: onStart)
                .font(.zenithCaption)
                .fontWeight(.medium)
                .foregroundColor(.calmBlue)
        }
        .frame(width: 160)
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
    }
}

// MARK: - Active Challenge Card

struct ActiveChallengeCard: View {
    let challenge: Challenge

    var body: some View {
        HStack(spacing: Spacing.md) {
            // Progress ring
            ZStack {
                ProgressRing(
                    progress: challenge.progressPercentage,
                    lineWidth: 4,
                    size: 60
                )

                VStack(spacing: 0) {
                    Text("\(challenge.currentDay)")
                        .font(.zenithTitle3)
                        .fontWeight(.bold)
                    Text("of \(challenge.durationDays)")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(challenge.title)
                    .font(.zenithHeadline)

                Text(challenge.challengeDescription)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                // Next task preview
                if let nextTask = challenge.dailyTasks.first(where: { $0.day == challenge.currentDay && !$0.isCompleted }) {
                    HStack {
                        Image(systemName: "arrow.right.circle")
                            .font(.caption)
                        Text(nextTask.title)
                            .font(.zenithCaption)
                    }
                    .foregroundColor(.calmBlue)
                    .padding(.top, 2)
                }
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

// MARK: - Completed Challenge Card

struct CompletedChallengeCard: View {
    let challenge: Challenge

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 30))
                .foregroundColor(.green)

            VStack(alignment: .leading, spacing: 2) {
                Text(challenge.title)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                Text("Completed \(challenge.durationDays) days")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(Spacing.md)
        .background(Color.green.opacity(0.1))
        .cornerRadius(CornerRadius.medium)
    }
}

#Preview {
    ChallengesView()
        .modelContainer(for: Challenge.self, inMemory: true)
}
