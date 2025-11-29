import SwiftUI
import SwiftData

struct MeditationView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Meditation.createdAt, order: .reverse) private var meditations: [Meditation]

    @State private var showCustomMeditation = false
    @State private var selectedCategory: MeditationCategory?

    var savedMeditations: [Meditation] {
        meditations.filter { $0.isSaved }
    }

    var recentMeditations: [Meditation] {
        meditations.filter { $0.timesPlayed > 0 }.prefix(5).map { $0 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Quick actions
                    quickActionsSection

                    // Categories
                    categoriesSection

                    // Custom meditation CTA
                    customMeditationCTA

                    // Saved meditations
                    if !savedMeditations.isEmpty {
                        savedMeditationsSection
                    }

                    // Recent meditations
                    if !recentMeditations.isEmpty {
                        recentMeditationsSection
                    }
                }
                .padding(.vertical, Spacing.md)
            }
            .background(Color.zenithBackground)
            .navigationTitle("Meditate")
            .sheet(isPresented: $showCustomMeditation) {
                CustomMeditationView()
            }
        }
    }

    // MARK: - Quick Actions

    private var quickActionsSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                QuickMeditationCard(
                    icon: "wind",
                    title: "Quick Calm",
                    subtitle: "3 min",
                    color: .cyan
                ) {
                    // Start quick calm meditation
                }

                QuickMeditationCard(
                    icon: "moon.stars",
                    title: "Sleep",
                    subtitle: "10 min",
                    color: .indigo
                ) {
                    // Start sleep meditation
                }

                QuickMeditationCard(
                    icon: "scope",
                    title: "Focus",
                    subtitle: "5 min",
                    color: .orange
                ) {
                    // Start focus meditation
                }

                QuickMeditationCard(
                    icon: "heart.fill",
                    title: "Self-Love",
                    subtitle: "7 min",
                    color: .pink
                ) {
                    // Start self-love meditation
                }
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Categories

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Browse by Category")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                ForEach(MeditationCategory.allCases.filter { $0 != .custom }) { category in
                    CategoryCard(category: category) {
                        selectedCategory = category
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Custom Meditation CTA

    private var customMeditationCTA: some View {
        Button {
            showCustomMeditation = true
        } label: {
            HStack(spacing: Spacing.md) {
                ZStack {
                    Circle()
                        .fill(LinearGradient.primaryGradient)
                        .frame(width: 50, height: 50)

                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Create Custom Meditation")
                        .font(.zenithHeadline)
                        .foregroundColor(.primary)

                    Text("AI generates a meditation just for you")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding(Spacing.md)
            .background(
                LinearGradient(
                    colors: [Color.calmBlue.opacity(0.1), Color.serenePurple.opacity(0.1)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(CornerRadius.large)
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.large)
                    .stroke(LinearGradient.primaryGradient, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Spacing.md)
    }

    // MARK: - Saved Meditations

    private var savedMeditationsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(
                title: "Your Library",
                action: {},
                actionLabel: "See All"
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(savedMeditations) { meditation in
                        NavigationLink {
                            MeditationPlayerView(meditation: meditation)
                        } label: {
                            MeditationCard(meditation: meditation)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Recent Meditations

    private var recentMeditationsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Recently Played")

            ForEach(recentMeditations) { meditation in
                NavigationLink {
                    MeditationPlayerView(meditation: meditation)
                } label: {
                    RecentMeditationRow(meditation: meditation)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, Spacing.md)
            }
        }
    }
}

// MARK: - Quick Meditation Card

struct QuickMeditationCard: View {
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
            VStack(spacing: Spacing.sm) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.2))
                        .frame(width: 50, height: 50)

                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(color)
                }

                VStack(spacing: 2) {
                    Text(title)
                        .font(.zenithSubheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(width: 100)
            .padding(Spacing.md)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.large)
            .zenithCardShadow()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Category Card

struct CategoryCard: View {
    let category: MeditationCategory
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.light()
            action()
        }) {
            HStack {
                Image(systemName: category.icon)
                    .font(.system(size: 20))
                    .foregroundColor(.calmBlue)

                Text(category.rawValue)
                    .font(.zenithSubheadline)
                    .foregroundColor(.primary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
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

// MARK: - Meditation Card

struct MeditationCard: View {
    let meditation: Meditation

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            // Category icon
            ZStack {
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(LinearGradient.primaryGradient.opacity(0.2))
                    .frame(height: 80)

                Image(systemName: meditation.category.icon)
                    .font(.system(size: 30))
                    .foregroundColor(.calmBlue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(meditation.title)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)

                Text(meditation.formattedDuration)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: 140)
        .padding(Spacing.sm)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
    }
}

// MARK: - Recent Meditation Row

struct RecentMeditationRow: View {
    let meditation: Meditation

    var body: some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: CornerRadius.small)
                    .fill(Color.calmBlue.opacity(0.2))
                    .frame(width: 50, height: 50)

                Image(systemName: meditation.category.icon)
                    .foregroundColor(.calmBlue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(meditation.title)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                HStack {
                    Text(meditation.formattedDuration)
                    Text("•")
                    Text("Played \(meditation.timesPlayed) times")
                }
                .font(.zenithCaption)
                .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "play.circle.fill")
                .font(.system(size: 32))
                .foregroundColor(.calmBlue)
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
    }
}

#Preview {
    MeditationView()
        .modelContainer(for: Meditation.self, inMemory: true)
}
