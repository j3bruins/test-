import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]

    @State private var editedName = ""
    @State private var editedGoals: [String] = []
    @State private var isEditing = false

    private var user: UserProfile? {
        userProfiles.first
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Profile header
                profileHeader

                // Stats
                statsSection

                // Goals
                goalsSection

                // Journey
                journeySection
            }
            .padding(.vertical, Spacing.md)
        }
        .navigationTitle("Profile")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isEditing ? "Done" : "Edit") {
                    if isEditing {
                        saveChanges()
                    } else {
                        startEditing()
                    }
                }
            }
        }
        .onAppear {
            loadUserData()
        }
    }

    // MARK: - Profile Header

    private var profileHeader: some View {
        VStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(LinearGradient.primaryGradient)
                    .frame(width: 100, height: 100)

                Text(user?.name.prefix(1).uppercased() ?? "Z")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)
            }

            if isEditing {
                TextField("Your name", text: $editedName)
                    .font(.zenithTitle2)
                    .multilineTextAlignment(.center)
                    .textFieldStyle(.plain)
                    .padding()
                    .background(Color.zenithSurface)
                    .cornerRadius(CornerRadius.medium)
                    .padding(.horizontal, Spacing.xl)
            } else {
                Text(user?.name ?? "Your Name")
                    .font(.zenithTitle2)
                    .fontWeight(.bold)
            }

            if let user = user {
                Text("Member since \(user.createdAt, style: .date)")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(Spacing.md)
    }

    // MARK: - Stats Section

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Your Journey")

            HStack(spacing: Spacing.sm) {
                ProfileStatCard(
                    value: "\(user?.totalGrowthSessions ?? 0)",
                    label: "Growth Sessions",
                    icon: "chart.bar.fill",
                    color: .green
                )

                ProfileStatCard(
                    value: "\(Int(user?.mountainHeight ?? 0))",
                    label: "Feet Climbed",
                    icon: "mountain.2.fill",
                    color: .calmBlue
                )
            }
            .padding(.horizontal, Spacing.md)

            HStack(spacing: Spacing.sm) {
                ProfileStatCard(
                    value: "\(user?.milestonesUnlocked.count ?? 0)",
                    label: "Milestones",
                    icon: "star.fill",
                    color: .yellow
                )

                ProfileStatCard(
                    value: daysActive,
                    label: "Days Active",
                    icon: "calendar",
                    color: .purple
                )
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    private var daysActive: String {
        guard let user = user else { return "0" }
        let days = Calendar.current.dateComponents([.day], from: user.createdAt, to: Date()).day ?? 0
        return "\(days)"
    }

    // MARK: - Goals Section

    private var goalsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Your Goals")

            if isEditing {
                VStack(spacing: Spacing.sm) {
                    ForEach(editedGoals.indices, id: \.self) { index in
                        HStack {
                            TextField("Goal", text: $editedGoals[index])
                                .textFieldStyle(.plain)
                                .padding(Spacing.sm)
                                .background(Color.zenithSurface)
                                .cornerRadius(CornerRadius.small)

                            Button {
                                editedGoals.remove(at: index)
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundColor(.red)
                            }
                        }
                    }

                    Button {
                        editedGoals.append("")
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Goal")
                        }
                        .font(.zenithSubheadline)
                        .foregroundColor(.calmBlue)
                    }
                }
                .padding(Spacing.md)
                .background(Color.zenithCard)
                .cornerRadius(CornerRadius.medium)
                .padding(.horizontal, Spacing.md)
            } else {
                if let goals = user?.goals, !goals.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        ForEach(goals, id: \.self) { goal in
                            HStack {
                                Image(systemName: "checkmark.circle")
                                    .foregroundColor(.green)
                                Text(goal)
                                    .font(.zenithBody)
                            }
                        }
                    }
                    .zenithCard()
                    .padding(.horizontal, Spacing.md)
                } else {
                    Text("No goals set yet")
                        .font(.zenithBody)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(Spacing.lg)
                        .background(Color.zenithCard)
                        .cornerRadius(CornerRadius.medium)
                        .padding(.horizontal, Spacing.md)
                }
            }
        }
    }

    // MARK: - Journey Section

    private var journeySection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Unlocked Milestones")

            if let milestones = user?.milestonesUnlocked, !milestones.isEmpty {
                FlowLayout(spacing: Spacing.sm) {
                    ForEach(milestones, id: \.self) { milestone in
                        HStack {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                                .font(.caption)
                            Text(milestone)
                                .font(.zenithCaption)
                        }
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, Spacing.xs)
                        .background(Color.yellow.opacity(0.2))
                        .cornerRadius(CornerRadius.circular)
                    }
                }
                .padding(.horizontal, Spacing.md)
            } else {
                Text("Start your journey to unlock milestones")
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(Spacing.lg)
                    .background(Color.zenithCard)
                    .cornerRadius(CornerRadius.medium)
                    .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Actions

    private func loadUserData() {
        editedName = user?.name ?? ""
        editedGoals = user?.goals ?? []
    }

    private func startEditing() {
        loadUserData()
        withAnimation {
            isEditing = true
        }
    }

    private func saveChanges() {
        user?.name = editedName
        user?.goals = editedGoals.filter { !$0.isEmpty }
        user?.updatedAt = Date()

        withAnimation {
            isEditing = false
        }
        HapticFeedback.success()
    }
}

// MARK: - Profile Stat Card

struct ProfileStatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(color)

            Text(value)
                .font(.zenithTitle2)
                .fontWeight(.bold)

            Text(label)
                .font(.zenithCaption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
    }
}

#Preview {
    NavigationStack {
        ProfileView()
    }
    .modelContainer(for: UserProfile.self, inMemory: true)
}
