import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var appState: AppStateManager

    @Query private var userProfiles: [UserProfile]

    @State private var showExportConfirmation = false
    @State private var showDeleteConfirmation = false
    @State private var showResetOnboarding = false
    @State private var isExporting = false

    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    private var user: UserProfile? {
        userProfiles.first
    }

    var body: some View {
        NavigationStack {
            List {
                // Profile section
                Section {
                    NavigationLink {
                        ProfileView()
                    } label: {
                        HStack(spacing: Spacing.md) {
                            ZStack {
                                Circle()
                                    .fill(LinearGradient.primaryGradient)
                                    .frame(width: 50, height: 50)

                                Text(user?.name.prefix(1).uppercased() ?? "Z")
                                    .font(.zenithTitle3)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(user?.name ?? "Your Profile")
                                    .font(.zenithHeadline)
                                Text("View and edit your profile")
                                    .font(.zenithCaption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                // Subscription section
                Section("Subscription") {
                    NavigationLink {
                        SubscriptionView()
                    } label: {
                        HStack {
                            Image(systemName: "crown.fill")
                                .foregroundColor(.yellow)
                            Text("Manage Subscription")
                            Spacer()
                            Text(subscriptionStatusText)
                                .font(.zenithCaption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                // Appearance section
                Section("Appearance") {
                    Toggle(isOn: $themeManager.isDarkMode) {
                        HStack {
                            Image(systemName: themeManager.isDarkMode ? "moon.fill" : "sun.max.fill")
                                .foregroundColor(.calmBlue)
                            Text("Dark Mode")
                        }
                    }
                    .tint(.calmBlue)
                }

                // Notifications section
                Section("Notifications") {
                    NavigationLink {
                        NotificationSettingsView()
                    } label: {
                        HStack {
                            Image(systemName: "bell.fill")
                                .foregroundColor(.orange)
                            Text("Notification Preferences")
                        }
                    }
                }

                // Coach settings
                Section("Coaching") {
                    NavigationLink {
                        CoachPreferencesView()
                    } label: {
                        HStack {
                            Image(systemName: "bubble.left.and.bubble.right.fill")
                                .foregroundColor(.blue)
                            Text("Coach Preferences")
                            Spacer()
                            Text(user?.preferredCoachType.rawValue ?? "Life Coach")
                                .font(.zenithCaption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                // Data & Privacy
                Section("Data & Privacy") {
                    Button {
                        exportData()
                    } label: {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundColor(.green)
                            Text("Export My Data")
                            Spacer()
                            if isExporting {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isExporting)

                    NavigationLink {
                        PrivacyPolicyView()
                    } label: {
                        HStack {
                            Image(systemName: "hand.raised.fill")
                                .foregroundColor(.purple)
                            Text("Privacy Policy")
                        }
                    }

                    Button {
                        showDeleteConfirmation = true
                    } label: {
                        HStack {
                            Image(systemName: "trash.fill")
                                .foregroundColor(.red)
                            Text("Delete All Data")
                                .foregroundColor(.red)
                        }
                    }
                }

                // Support
                Section("Support") {
                    NavigationLink {
                        CrisisAlertView()
                    } label: {
                        HStack {
                            Image(systemName: "heart.fill")
                                .foregroundColor(.red)
                            Text("Crisis Resources")
                        }
                    }

                    Link(destination: URL(string: "mailto:support@zenith.app")!) {
                        HStack {
                            Image(systemName: "envelope.fill")
                                .foregroundColor(.blue)
                            Text("Contact Support")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    Link(destination: URL(string: "https://zenith.app/faq")!) {
                        HStack {
                            Image(systemName: "questionmark.circle.fill")
                                .foregroundColor(.orange)
                            Text("FAQ")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                // About
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }

                    Button {
                        showResetOnboarding = true
                    } label: {
                        Text("Reset Onboarding")
                            .foregroundColor(.calmBlue)
                    }
                }
            }
            .navigationTitle("Settings")
        }
        .confirmationDialog("Delete All Data?", isPresented: $showDeleteConfirmation) {
            Button("Delete Everything", role: .destructive) {
                deleteAllData()
            }
        } message: {
            Text("This will permanently delete all your journal entries, coaching sessions, meditations, and progress. This cannot be undone.")
        }
        .confirmationDialog("Reset Onboarding?", isPresented: $showResetOnboarding) {
            Button("Reset", role: .destructive) {
                appState.resetOnboarding()
            }
        } message: {
            Text("This will show the onboarding flow again.")
        }
    }

    private var subscriptionStatusText: String {
        guard let user = user else { return "Free" }
        switch user.subscriptionStatus {
        case .trial: return "Trial"
        case .monthly: return "Monthly"
        case .annual: return "Annual"
        case .expired: return "Expired"
        case .cancelled: return "Cancelled"
        }
    }

    private func exportData() {
        Task {
            isExporting = true
            defer { isExporting = false }

            do {
                let data = try await knowledgeGraph.exportData(modelContext: modelContext)

                // Save to file
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("zenith_export.json")
                try data.write(to: url)

                // Share
                await MainActor.run {
                    let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let window = windowScene.windows.first,
                       let rootVC = window.rootViewController {
                        rootVC.present(activityVC, animated: true)
                    }
                }
            } catch {
                print("Export failed: \(error)")
            }
        }
    }

    private func deleteAllData() {
        Task {
            do {
                try await knowledgeGraph.deleteAllData(modelContext: modelContext)
                appState.resetOnboarding()
                HapticFeedback.success()
            } catch {
                print("Delete failed: \(error)")
            }
        }
    }
}

// MARK: - Notification Settings View

struct NotificationSettingsView: View {
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("notificationTime") private var notificationHour = 9
    @AppStorage("reminderStyle") private var reminderStyle = "gentle"

    var body: some View {
        List {
            Section {
                Toggle("Enable Notifications", isOn: $notificationsEnabled)
                    .tint(.calmBlue)
            }

            if notificationsEnabled {
                Section("Daily Reminder") {
                    Picker("Reminder Time", selection: $notificationHour) {
                        ForEach(6..<23) { hour in
                            Text(formatHour(hour)).tag(hour)
                        }
                    }

                    Picker("Reminder Style", selection: $reminderStyle) {
                        Text("Gentle").tag("gentle")
                        Text("Motivating").tag("motivating")
                        Text("Minimal").tag("minimal")
                    }
                }

                Section(footer: Text("We'll never send generic notifications. Each reminder is personalized based on your recent activity.")) {
                    EmptyView()
                }
            }
        }
        .navigationTitle("Notifications")
    }

    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date)
    }
}

// MARK: - Coach Preferences View

struct CoachPreferencesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]

    @State private var selectedCoach: CoachType = .life
    @State private var selectedStyle: CoachingStyle = .reflective

    private var user: UserProfile? {
        userProfiles.first
    }

    var body: some View {
        List {
            Section("Primary Coach") {
                ForEach(CoachType.allCases) { coach in
                    Button {
                        selectedCoach = coach
                        user?.preferredCoachType = coach
                    } label: {
                        HStack {
                            Image(systemName: coach.icon)
                                .foregroundColor(coach.color)
                                .frame(width: 30)

                            VStack(alignment: .leading) {
                                Text(coach.rawValue)
                                    .foregroundColor(.primary)
                                Text(coach.description)
                                    .font(.zenithCaption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if selectedCoach == coach {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.calmBlue)
                            }
                        }
                    }
                }
            }

            Section(footer: Text("You can always switch coaches during a session. Your primary coach will be the default.")) {
                EmptyView()
            }
        }
        .navigationTitle("Coach Preferences")
        .onAppear {
            if let user = user {
                selectedCoach = user.preferredCoachType
            }
        }
    }
}

// MARK: - Privacy Policy View

struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Group {
                    Text("Privacy Policy")
                        .font(.zenithTitle)
                        .fontWeight(.bold)

                    Text("Last updated: \(Date(), style: .date)")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)

                    sectionView(
                        title: "Your Privacy Matters",
                        content: "At Zenith, we believe your personal growth journey should remain personal. We've built our app with privacy at its core."
                    )

                    sectionView(
                        title: "What We Collect",
                        content: "We only collect data that you explicitly provide: journal entries, coaching conversations, and meditation preferences. All this data is encrypted end-to-end using AES-256 encryption."
                    )

                    sectionView(
                        title: "Zero-Knowledge Architecture",
                        content: "Your data is encrypted on your device before it ever leaves. We cannot read your journal entries or coaching sessions - only you can."
                    )

                    sectionView(
                        title: "No Data Selling",
                        content: "We will never sell, share, or monetize your personal data. Your trust is more valuable than any advertising revenue."
                    )

                    sectionView(
                        title: "HIPAA Compliance",
                        content: "Our infrastructure is HIPAA-compliant, meaning we meet the highest standards for protecting health information."
                    )

                    sectionView(
                        title: "Data Deletion",
                        content: "You can export or permanently delete all your data at any time from Settings. When you delete, it's gone within 24 hours - permanently."
                    )
                }
            }
            .padding(Spacing.md)
        }
        .navigationTitle("Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sectionView(title: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title)
                .font(.zenithHeadline)

            Text(content)
                .font(.zenithBody)
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(ThemeManager.shared)
        .environmentObject(AppStateManager())
        .modelContainer(for: UserProfile.self, inMemory: true)
}
