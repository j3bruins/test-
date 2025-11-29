import SwiftUI
import SwiftData

struct CoachingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CoachSession.createdAt, order: .reverse) private var sessions: [CoachSession]

    @State private var showNewSession = false
    @State private var selectedCoach: CoachType = .life
    @State private var selectedStyle: CoachingStyle = .reflective

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Coach selection
                    coachSelectionSection

                    // Quick start
                    quickStartSection

                    // Recent sessions
                    if !sessions.isEmpty {
                        recentSessionsSection
                    }
                }
                .padding(.vertical, Spacing.md)
            }
            .background(Color.zenithBackground)
            .navigationTitle("Coach")
            .sheet(isPresented: $showNewSession) {
                CoachChatView(coachType: selectedCoach, style: selectedStyle)
            }
        }
    }

    // MARK: - Coach Selection

    private var coachSelectionSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Your Inner Circle")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(CoachType.allCases) { coach in
                        CoachCard(
                            coach: coach,
                            isSelected: selectedCoach == coach
                        ) {
                            withAnimation(.zenithSpring) {
                                selectedCoach = coach
                            }
                            HapticFeedback.selection()
                        }
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Quick Start

    private var quickStartSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Start a Session")

            VStack(spacing: Spacing.md) {
                // Selected coach summary
                HStack(spacing: Spacing.md) {
                    ZStack {
                        Circle()
                            .fill(selectedCoach.color.opacity(0.2))
                            .frame(width: 60, height: 60)

                        Image(systemName: selectedCoach.icon)
                            .font(.system(size: 24))
                            .foregroundColor(selectedCoach.color)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedCoach.rawValue)
                            .font(.zenithHeadline)

                        Text(selectedCoach.tone)
                            .font(.zenithCaption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()
                }

                // Style picker
                CoachingStylePicker(selectedStyle: $selectedStyle)

                // Start button
                Button {
                    showNewSession = true
                } label: {
                    HStack {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                        Text("Start Coaching Session")
                    }
                }
                .buttonStyle(ZenithPrimaryButtonStyle())
            }
            .zenithCard()
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Recent Sessions

    private var recentSessionsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(
                title: "Recent Sessions",
                action: {},
                actionLabel: "See All"
            )

            ForEach(sessions.prefix(5)) { session in
                NavigationLink {
                    SessionDetailView(session: session)
                } label: {
                    SessionCard(session: session)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, Spacing.md)
            }
        }
    }
}

// MARK: - Session Card

struct SessionCard: View {
    let session: CoachSession

    var body: some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(session.coachType.color.opacity(0.2))
                    .frame(width: 44, height: 44)

                Image(systemName: session.coachType.icon)
                    .foregroundColor(session.coachType.color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(session.topic ?? session.coachType.rawValue)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)

                HStack {
                    Text(session.createdAt.relativeDescription)
                    Text("•")
                    Text(session.duration.formattedDuration)
                }
                .font(.zenithCaption)
                .foregroundColor(.secondary)
            }

            Spacer()

            if session.isCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            } else {
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
    }
}

// MARK: - Session Detail View

struct SessionDetailView: View {
    let session: CoachSession

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                // Header
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    HStack {
                        Image(systemName: session.coachType.icon)
                            .foregroundColor(session.coachType.color)
                        Text(session.coachType.rawValue)
                            .font(.zenithHeadline)
                    }

                    HStack {
                        Text(session.createdAt, style: .date)
                        Text("•")
                        Text(session.duration.formattedDuration)
                    }
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
                }

                // Summary
                if let summary = session.summary {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("Summary")
                            .font(.zenithSubheadline)
                            .fontWeight(.medium)

                        Text(summary)
                            .font(.zenithBody)
                            .foregroundColor(.secondary)
                    }
                    .zenithCard()
                }

                // Key insight
                if let insight = session.insight {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        HStack {
                            Image(systemName: "lightbulb.fill")
                                .foregroundColor(.yellow)
                            Text("Key Insight")
                                .font(.zenithSubheadline)
                                .fontWeight(.medium)
                        }

                        Text(insight)
                            .font(.zenithBody)
                    }
                    .padding(Spacing.md)
                    .background(Color.yellow.opacity(0.1))
                    .cornerRadius(CornerRadius.medium)
                }

                // Next step
                if let nextStep = session.nextStep {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        HStack {
                            Image(systemName: "arrow.right.circle.fill")
                                .foregroundColor(.green)
                            Text("Next Step")
                                .font(.zenithSubheadline)
                                .fontWeight(.medium)
                        }

                        Text(nextStep)
                            .font(.zenithBody)
                    }
                    .padding(Spacing.md)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(CornerRadius.medium)
                }

                // Conversation transcript
                if !session.messages.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("Conversation")
                            .font(.zenithSubheadline)
                            .fontWeight(.medium)

                        ForEach(session.messages) { message in
                            ChatBubble(message: message)
                        }
                    }
                }
            }
            .padding(Spacing.md)
        }
        .navigationTitle(session.topic ?? "Session")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    CoachingView()
        .modelContainer(for: CoachSession.self, inMemory: true)
}
