import SwiftUI

struct CommunityView: View {
    @State private var selectedTab = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tab picker
                Picker("View", selection: $selectedTab) {
                    Text("Leaderboard").tag(0)
                    Text("Groups").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.sm)

                // Content
                TabView(selection: $selectedTab) {
                    LeaderboardView()
                        .tag(0)

                    GroupsView()
                        .tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .navigationTitle("Community")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        CommunitySettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
        }
    }
}

// MARK: - Leaderboard View

struct LeaderboardView: View {
    @State private var timeframe = "week"

    // Sample leaderboard data
    private let leaders: [LeaderboardEntry] = [
        LeaderboardEntry(rank: 1, name: "Mountain Climber", sessions: 42, height: 1250),
        LeaderboardEntry(rank: 2, name: "Peaceful Mind", sessions: 38, height: 1180),
        LeaderboardEntry(rank: 3, name: "Growth Seeker", sessions: 35, height: 1050),
        LeaderboardEntry(rank: 4, name: "Calm Waters", sessions: 32, height: 980),
        LeaderboardEntry(rank: 5, name: "Rising Star", sessions: 28, height: 840),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Timeframe picker
                Picker("Timeframe", selection: $timeframe) {
                    Text("This Week").tag("week")
                    Text("This Month").tag("month")
                    Text("All Time").tag("all")
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, Spacing.md)

                // Your rank
                YourRankCard(rank: 12, totalUsers: 156)

                // Leaderboard
                VStack(spacing: Spacing.sm) {
                    ForEach(leaders) { leader in
                        LeaderboardRow(entry: leader)
                    }
                }
                .padding(.horizontal, Spacing.md)

                // Info
                Text("Leaderboard is anonymous. Your display name is randomly generated.")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(Spacing.md)
            }
            .padding(.vertical, Spacing.md)
        }
    }
}

struct LeaderboardEntry: Identifiable {
    let id = UUID()
    let rank: Int
    let name: String
    let sessions: Int
    let height: Int
}

struct YourRankCard: View {
    let rank: Int
    let totalUsers: Int

    var body: some View {
        HStack(spacing: Spacing.md) {
            Text("#\(rank)")
                .font(.zenithLargeTitle)
                .fontWeight(.bold)
                .foregroundColor(.calmBlue)

            VStack(alignment: .leading, spacing: 2) {
                Text("Your Rank")
                    .font(.zenithHeadline)

                Text("Out of \(totalUsers) climbers")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "mountain.2.fill")
                .font(.system(size: 30))
                .foregroundColor(.calmBlue.opacity(0.5))
        }
        .padding(Spacing.md)
        .background(Color.calmBlue.opacity(0.1))
        .cornerRadius(CornerRadius.medium)
        .padding(.horizontal, Spacing.md)
    }
}

struct LeaderboardRow: View {
    let entry: LeaderboardEntry

    var body: some View {
        HStack(spacing: Spacing.md) {
            // Rank
            ZStack {
                if entry.rank <= 3 {
                    Circle()
                        .fill(rankColor)
                        .frame(width: 36, height: 36)
                }

                Text("\(entry.rank)")
                    .font(.zenithHeadline)
                    .fontWeight(.bold)
                    .foregroundColor(entry.rank <= 3 ? .white : .primary)
            }
            .frame(width: 40)

            // Name and stats
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                Text("\(entry.sessions) sessions • \(entry.height) ft")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Trophy for top 3
            if entry.rank == 1 {
                Image(systemName: "trophy.fill")
                    .foregroundColor(.yellow)
            } else if entry.rank == 2 {
                Image(systemName: "medal.fill")
                    .foregroundColor(.gray)
            } else if entry.rank == 3 {
                Image(systemName: "medal.fill")
                    .foregroundColor(.orange)
            }
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
    }

    private var rankColor: Color {
        switch entry.rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .orange
        default: return .clear
        }
    }
}

// MARK: - Groups View

struct GroupsView: View {
    private let groups: [CommunityGroup] = [
        CommunityGroup(name: "Mindful Professionals", members: 234, description: "For working professionals managing work-life balance"),
        CommunityGroup(name: "Anxiety Warriors", members: 189, description: "Support for those working through anxiety"),
        CommunityGroup(name: "New Parents", members: 156, description: "Finding calm amidst the beautiful chaos"),
        CommunityGroup(name: "Students & Learners", members: 312, description: "Managing academic stress and growth"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Create group CTA
                Button {
                    // Create group action
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Create a Private Group")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(ZenithSecondaryButtonStyle())
                .padding(.horizontal, Spacing.md)

                // Available groups
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("Discover Groups")
                        .font(.zenithHeadline)
                        .padding(.horizontal, Spacing.md)

                    ForEach(groups) { group in
                        GroupCard(group: group)
                    }
                }

                // Info
                Text("Groups are opt-in and privacy-focused. Your journal entries are never shared.")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(Spacing.md)
            }
            .padding(.vertical, Spacing.md)
        }
    }
}

struct CommunityGroup: Identifiable {
    let id = UUID()
    let name: String
    let members: Int
    let description: String
}

struct GroupCard: View {
    let group: CommunityGroup

    var body: some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: CornerRadius.small)
                    .fill(Color.calmBlue.opacity(0.2))
                    .frame(width: 50, height: 50)

                Image(systemName: "person.3.fill")
                    .foregroundColor(.calmBlue)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(group.name)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                Text(group.description)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                Text("\(group.members) members")
                    .font(.zenithCaption)
                    .foregroundColor(.calmBlue)
            }

            Spacer()

            Button("Join") {
                // Join action
            }
            .font(.zenithCaption)
            .fontWeight(.medium)
            .foregroundColor(.white)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
            .background(Color.calmBlue)
            .cornerRadius(CornerRadius.circular)
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .padding(.horizontal, Spacing.md)
    }
}

// MARK: - Community Settings View

struct CommunitySettingsView: View {
    @AppStorage("communityOptIn") private var communityOptIn = false
    @AppStorage("showOnLeaderboard") private var showOnLeaderboard = true
    @AppStorage("displayName") private var displayName = ""

    var body: some View {
        List {
            Section {
                Toggle("Participate in Community", isOn: $communityOptIn)
                    .tint(.calmBlue)
            } footer: {
                Text("Your journal entries and coaching sessions are never shared with the community.")
            }

            if communityOptIn {
                Section("Leaderboard") {
                    Toggle("Show on Leaderboard", isOn: $showOnLeaderboard)
                        .tint(.calmBlue)

                    HStack {
                        Text("Display Name")
                        Spacer()
                        Text(displayName.isEmpty ? "Random" : displayName)
                            .foregroundColor(.secondary)
                    }
                }

                Section {
                    Button("Regenerate Anonymous Name") {
                        generateRandomName()
                    }
                }
            }
        }
        .navigationTitle("Community Settings")
        .onAppear {
            if displayName.isEmpty {
                generateRandomName()
            }
        }
    }

    private func generateRandomName() {
        let adjectives = ["Peaceful", "Calm", "Rising", "Growing", "Mindful", "Serene", "Brave", "Gentle"]
        let nouns = ["Climber", "Mind", "Soul", "Heart", "Spirit", "Traveler", "Seeker", "Warrior"]

        let adj = adjectives.randomElement()!
        let noun = nouns.randomElement()!

        displayName = "\(adj) \(noun)"
    }
}

#Preview {
    CommunityView()
}
