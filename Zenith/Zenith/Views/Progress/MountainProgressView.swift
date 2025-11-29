import SwiftUI
import SwiftData

struct MountainProgressView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]
    @Query private var journalEntries: [JournalEntry]
    @Query private var coachSessions: [CoachSession]
    @Query private var meditations: [Meditation]

    @State private var animatedHeight: Double = 0
    @State private var showMilestoneDetail: Milestone?

    private var user: UserProfile? {
        userProfiles.first
    }

    private var currentHeight: Double {
        user?.mountainHeight ?? 0
    }

    private var totalGrowthSessions: Int {
        user?.totalGrowthSessions ?? 0
    }

    private var milestones: [Milestone] {
        Milestone.allMilestones.map { milestone in
            var updated = milestone
            updated.isUnlocked = currentHeight >= milestone.heightRequired
            return updated
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Mountain visualization
                mountainVisualization

                // Current progress card
                progressCard

                // Milestones section
                milestonesSection

                // Activity breakdown
                activityBreakdown
            }
            .padding(.vertical, Spacing.md)
        }
        .background(Color.zenithBackground)
        .onAppear {
            withAnimation(.easeOut(duration: 1.5)) {
                animatedHeight = currentHeight
            }
        }
        .sheet(item: $showMilestoneDetail) { milestone in
            MilestoneDetailSheet(milestone: milestone)
        }
    }

    // MARK: - Mountain Visualization

    private var mountainVisualization: some View {
        ZStack {
            // Sky gradient
            LinearGradient(
                colors: [
                    Color(red: 0.1, green: 0.1, blue: 0.3),
                    Color(red: 0.3, green: 0.4, blue: 0.6),
                    Color(red: 0.6, green: 0.7, blue: 0.9)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 300)

            // Stars (at night)
            ForEach(0..<20) { i in
                Circle()
                    .fill(.white)
                    .frame(width: CGFloat.random(in: 1...3))
                    .offset(
                        x: CGFloat.random(in: -150...150),
                        y: CGFloat.random(in: -130...0)
                    )
                    .opacity(0.6)
            }

            // Mountain layers
            VStack(spacing: 0) {
                Spacer()

                ZStack(alignment: .bottom) {
                    // Back mountain
                    MountainLayer(color: Color(red: 0.25, green: 0.3, blue: 0.4))
                        .frame(height: 180)
                        .offset(x: -20)

                    // Middle mountain
                    MountainLayer(color: Color(red: 0.35, green: 0.4, blue: 0.5))
                        .frame(height: 200)
                        .offset(x: 30)

                    // Front mountain (main)
                    MountainLayer(color: Color(red: 0.45, green: 0.5, blue: 0.6))
                        .frame(height: 220)

                    // Fog layer (clears as you progress)
                    fogLayer

                    // Climber position
                    climberMarker
                }
            }
        }
        .frame(height: 300)
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
        .padding(.horizontal, Spacing.md)
    }

    private var fogLayer: some View {
        let fogOpacity = max(0, 1 - (animatedHeight / 1000))
        return LinearGradient(
            colors: [
                Color.white.opacity(fogOpacity * 0.8),
                Color.white.opacity(fogOpacity * 0.4),
                Color.clear
            ],
            startPoint: .bottom,
            endPoint: .top
        )
        .frame(height: 150)
        .offset(y: 50)
    }

    private var climberMarker: some View {
        let maxHeight: Double = 3000
        let normalizedHeight = min(animatedHeight / maxHeight, 1.0)
        let yOffset = CGFloat(200 - (normalizedHeight * 180))

        return VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(Color.sunriseGold)
                    .frame(width: 20, height: 20)

                Image(systemName: "figure.hiking")
                    .font(.system(size: 10))
                    .foregroundColor(.white)
            }
            .pulse(isActive: true)

            Text("\(Int(animatedHeight)) ft")
                .font(.zenithCaption)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .padding(.horizontal, Spacing.xs)
                .padding(.vertical, 2)
                .background(Color.black.opacity(0.5))
                .cornerRadius(CornerRadius.small)
        }
        .offset(y: yOffset)
    }

    // MARK: - Progress Card

    private var progressCard: some View {
        VStack(spacing: Spacing.md) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your Journey")
                        .font(.zenithTitle3)
                        .fontWeight(.bold)

                    Text(currentMilestone?.name ?? "First Steps")
                        .font(.zenithSubheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(totalGrowthSessions)")
                        .font(.zenithLargeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.calmBlue)

                    Text("Growth Sessions")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
            }

            // Progress to next milestone
            if let next = nextMilestone {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack {
                        Text("Next: \(next.name)")
                            .font(.zenithCaption)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text("\(Int(currentHeight))/\(Int(next.heightRequired)) ft")
                            .font(.zenithCaption)
                            .foregroundColor(.calmBlue)
                    }

                    ProgressView(value: progressToNextMilestone)
                        .tint(.calmBlue)
                }
            }
        }
        .zenithCard()
        .padding(.horizontal, Spacing.md)
    }

    private var currentMilestone: Milestone? {
        milestones.filter { $0.isUnlocked }.last
    }

    private var nextMilestone: Milestone? {
        milestones.first { !$0.isUnlocked }
    }

    private var progressToNextMilestone: Double {
        guard let next = nextMilestone else { return 1.0 }
        let previous = milestones.filter { $0.isUnlocked }.last?.heightRequired ?? 0
        let range = next.heightRequired - previous
        guard range > 0 else { return 1.0 }
        return (currentHeight - previous) / range
    }

    // MARK: - Milestones Section

    private var milestonesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Milestones")

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                ForEach(milestones) { milestone in
                    MilestoneCard(milestone: milestone) {
                        showMilestoneDetail = milestone
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Activity Breakdown

    private var activityBreakdown: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "This Month's Activity")

            HStack(spacing: Spacing.sm) {
                StatCard(
                    title: "Journal Entries",
                    value: "\(monthlyJournalCount)",
                    icon: "book.fill",
                    color: .purple
                )

                StatCard(
                    title: "Coach Sessions",
                    value: "\(monthlyCoachCount)",
                    icon: "bubble.left.and.bubble.right.fill",
                    color: .blue
                )
            }
            .padding(.horizontal, Spacing.md)

            HStack(spacing: Spacing.sm) {
                StatCard(
                    title: "Meditations",
                    value: "\(monthlyMeditationCount)",
                    icon: "sparkles",
                    color: .green
                )

                StatCard(
                    title: "Minutes",
                    value: "\(totalMindfulMinutes)",
                    icon: "clock.fill",
                    color: .orange
                )
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    private var monthlyJournalCount: Int {
        let startOfMonth = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date()))!
        return journalEntries.filter { $0.createdAt >= startOfMonth }.count
    }

    private var monthlyCoachCount: Int {
        let startOfMonth = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date()))!
        return coachSessions.filter { $0.createdAt >= startOfMonth }.count
    }

    private var monthlyMeditationCount: Int {
        let startOfMonth = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date()))!
        return meditations.filter { $0.createdAt >= startOfMonth && $0.timesPlayed > 0 }.count
    }

    private var totalMindfulMinutes: Int {
        Int(meditations.reduce(0) { $0 + $1.duration * Double($1.timesPlayed) } / 60)
    }
}

// MARK: - Mountain Layer

struct MountainLayer: Shape {
    let color: Color

    func path(in rect: CGRect) -> Path {
        var path = Path()

        let width = rect.width
        let height = rect.height

        path.move(to: CGPoint(x: 0, y: height))

        // Create mountain peaks
        path.addLine(to: CGPoint(x: width * 0.1, y: height * 0.7))
        path.addLine(to: CGPoint(x: width * 0.25, y: height * 0.4))
        path.addLine(to: CGPoint(x: width * 0.35, y: height * 0.6))
        path.addLine(to: CGPoint(x: width * 0.5, y: height * 0.15))
        path.addLine(to: CGPoint(x: width * 0.65, y: height * 0.5))
        path.addLine(to: CGPoint(x: width * 0.8, y: height * 0.3))
        path.addLine(to: CGPoint(x: width * 0.9, y: height * 0.6))
        path.addLine(to: CGPoint(x: width, y: height * 0.5))
        path.addLine(to: CGPoint(x: width, y: height))

        path.closeSubpath()

        return path
    }
}

// MARK: - Milestone Card

struct MilestoneCard: View {
    let milestone: Milestone
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.sm) {
                ZStack {
                    Circle()
                        .fill(milestone.isUnlocked ? Color.sunriseGold.opacity(0.2) : Color.gray.opacity(0.1))
                        .frame(width: 50, height: 50)

                    Image(systemName: milestone.icon)
                        .font(.system(size: 22))
                        .foregroundColor(milestone.isUnlocked ? .sunriseGold : .gray)
                }

                VStack(spacing: 2) {
                    Text(milestone.name)
                        .font(.zenithCaption)
                        .fontWeight(.medium)
                        .foregroundColor(milestone.isUnlocked ? .primary : .secondary)

                    Text("\(Int(milestone.heightRequired)) ft")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(Spacing.md)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.medium)
            .opacity(milestone.isUnlocked ? 1 : 0.6)
            .zenithCardShadow()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Milestone Detail Sheet

struct MilestoneDetailSheet: View {
    let milestone: Milestone
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.xl) {
                // Icon
                ZStack {
                    Circle()
                        .fill(milestone.isUnlocked ? Color.sunriseGold.opacity(0.2) : Color.gray.opacity(0.1))
                        .frame(width: 100, height: 100)

                    Image(systemName: milestone.icon)
                        .font(.system(size: 44))
                        .foregroundColor(milestone.isUnlocked ? .sunriseGold : .gray)
                }

                VStack(spacing: Spacing.sm) {
                    Text(milestone.name)
                        .font(.zenithTitle2)
                        .fontWeight(.bold)

                    Text(milestone.description)
                        .font(.zenithBody)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                    Text("Reached at \(Int(milestone.heightRequired)) ft")
                        .font(.zenithSubheadline)
                        .foregroundColor(.calmBlue)
                        .padding(.top, Spacing.sm)
                }

                if milestone.isUnlocked {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Milestone Achieved!")
                            .font(.zenithHeadline)
                            .foregroundColor(.green)
                    }
                    .padding()
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(CornerRadius.medium)
                }

                Spacer()
            }
            .padding(Spacing.lg)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    MountainProgressView()
        .modelContainer(for: [UserProfile.self, JournalEntry.self, CoachSession.self, Meditation.self], inMemory: true)
}
