import SwiftUI
import SwiftData

struct OnboardingView: View {
    @EnvironmentObject var appState: AppStateManager
    @Environment(\.modelContext) private var modelContext

    @State private var currentStep = 0
    @State private var userName = ""
    @State private var selectedGoals: Set<String> = []
    @State private var selectedChallenges: Set<String> = []
    @State private var preferredCoach: CoachType = .life
    @State private var showSkipConfirmation = false

    private let totalSteps = 5

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient.nightSkyGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Progress indicator
                progressIndicator
                    .padding(.top, Spacing.md)

                // Content
                TabView(selection: $currentStep) {
                    WelcomeStep()
                        .tag(0)

                    NameStep(name: $userName)
                        .tag(1)

                    GoalsStep(selectedGoals: $selectedGoals)
                        .tag(2)

                    ChallengesStep(selectedChallenges: $selectedChallenges)
                        .tag(3)

                    CoachStep(selectedCoach: $preferredCoach)
                        .tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentStep)

                // Navigation buttons
                navigationButtons
                    .padding(.horizontal, Spacing.lg)
                    .padding(.bottom, Spacing.xl)
            }
        }
        .confirmationDialog("Skip onboarding?", isPresented: $showSkipConfirmation) {
            Button("Skip", role: .destructive) {
                completeOnboarding()
            }
            Button("Continue Setup", role: .cancel) {}
        } message: {
            Text("You can always update your preferences later in Settings.")
        }
    }

    // MARK: - Progress Indicator

    private var progressIndicator: some View {
        HStack(spacing: Spacing.xs) {
            ForEach(0..<totalSteps, id: \.self) { step in
                Capsule()
                    .fill(step <= currentStep ? Color.white : Color.white.opacity(0.3))
                    .frame(height: 4)
                    .animation(.easeInOut, value: currentStep)
            }
        }
        .padding(.horizontal, Spacing.lg)
    }

    // MARK: - Navigation Buttons

    private var navigationButtons: some View {
        HStack(spacing: Spacing.md) {
            if currentStep > 0 {
                Button("Back") {
                    withAnimation {
                        currentStep -= 1
                    }
                }
                .foregroundColor(.white.opacity(0.8))
            }

            Spacer()

            if currentStep == 0 {
                Button("Skip") {
                    showSkipConfirmation = true
                }
                .foregroundColor(.white.opacity(0.6))
            }

            Button(action: handleNextStep) {
                HStack {
                    Text(currentStep == totalSteps - 1 ? "Get Started" : "Continue")
                    Image(systemName: "arrow.right")
                }
                .font(.zenithHeadline)
                .foregroundColor(.white)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.sm)
                .background(
                    Capsule()
                        .fill(LinearGradient.primaryGradient)
                )
            }
        }
    }

    private func handleNextStep() {
        HapticFeedback.light()

        if currentStep < totalSteps - 1 {
            withAnimation(.easeInOut) {
                currentStep += 1
            }
        } else {
            completeOnboarding()
        }
    }

    private func completeOnboarding() {
        // Create user profile
        let profile = UserProfile(
            name: userName,
            goals: Array(selectedGoals),
            preferredCoachType: preferredCoach
        )

        modelContext.insert(profile)

        HapticFeedback.success()
        appState.completeOnboarding()
    }
}

// MARK: - Welcome Step

struct WelcomeStep: View {
    @State private var showContent = false

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            // App icon/logo
            ZStack {
                Circle()
                    .fill(LinearGradient.primaryGradient)
                    .frame(width: 120, height: 120)

                Image(systemName: "mountain.2.fill")
                    .font(.system(size: 50))
                    .foregroundColor(.white)
            }
            .scaleEffect(showContent ? 1 : 0.5)
            .opacity(showContent ? 1 : 0)

            VStack(spacing: Spacing.md) {
                Text("Welcome to Zenith")
                    .font(.zenithLargeTitle)
                    .foregroundColor(.white)

                Text("Your personal companion for growth, clarity, and inner peace")
                    .font(.zenithBody)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Spacing.lg)
            }
            .opacity(showContent ? 1 : 0)
            .offset(y: showContent ? 0 : 20)

            Spacer()

            // Features preview
            VStack(spacing: Spacing.md) {
                FeatureRow(icon: "book.fill", title: "Personalized Journaling")
                FeatureRow(icon: "bubble.left.and.bubble.right.fill", title: "AI Coaching")
                FeatureRow(icon: "sparkles", title: "Custom Meditations")
            }
            .opacity(showContent ? 1 : 0)
            .offset(y: showContent ? 0 : 30)

            Spacer()
        }
        .padding()
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                showContent = true
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.calmBlue)
                .frame(width: 40)

            Text(title)
                .font(.zenithSubheadline)
                .foregroundColor(.white)

            Spacer()
        }
        .padding(.horizontal, Spacing.lg)
    }
}

// MARK: - Name Step

struct NameStep: View {
    @Binding var name: String
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            VStack(spacing: Spacing.md) {
                Text("What should we call you?")
                    .font(.zenithTitle)
                    .foregroundColor(.white)

                Text("We'll use this to personalize your experience")
                    .font(.zenithBody)
                    .foregroundColor(.white.opacity(0.7))
            }

            TextField("Your name", text: $name)
                .font(.zenithTitle2)
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: CornerRadius.medium)
                        .fill(Color.white.opacity(0.1))
                )
                .padding(.horizontal, Spacing.xl)
                .focused($isFocused)

            Spacer()
            Spacer()
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isFocused = true
            }
        }
    }
}

// MARK: - Goals Step

struct GoalsStep: View {
    @Binding var selectedGoals: Set<String>

    private let goals = [
        ("Reduce stress & anxiety", "wind"),
        ("Build better habits", "arrow.triangle.2.circlepath"),
        ("Improve self-awareness", "brain.head.profile"),
        ("Sleep better", "moon.stars"),
        ("Boost confidence", "star.fill"),
        ("Find clarity & focus", "scope"),
        ("Process emotions", "heart.fill"),
        ("Navigate life changes", "arrow.triangle.branch")
    ]

    var body: some View {
        VStack(spacing: Spacing.lg) {
            VStack(spacing: Spacing.sm) {
                Text("What are your goals?")
                    .font(.zenithTitle)
                    .foregroundColor(.white)

                Text("Select all that apply")
                    .font(.zenithBody)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(.top, Spacing.xl)

            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                    ForEach(goals, id: \.0) { goal in
                        GoalCard(
                            title: goal.0,
                            icon: goal.1,
                            isSelected: selectedGoals.contains(goal.0)
                        ) {
                            if selectedGoals.contains(goal.0) {
                                selectedGoals.remove(goal.0)
                            } else {
                                selectedGoals.insert(goal.0)
                            }
                            HapticFeedback.selection()
                        }
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }
}

struct GoalCard: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.sm) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(isSelected ? .white : .calmBlue)

                Text(title)
                    .font(.zenithCaption)
                    .foregroundColor(isSelected ? .white : .white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .padding(Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isSelected ? Color.calmBlue : Color.white.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(isSelected ? Color.calmBlue : Color.white.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .animation(.zenithSpring, value: isSelected)
    }
}

// MARK: - Challenges Step

struct ChallengesStep: View {
    @Binding var selectedChallenges: Set<String>

    private let challenges = [
        ("Work stress", "briefcase"),
        ("Relationship issues", "heart"),
        ("Anxiety", "bolt.heart"),
        ("Low motivation", "battery.25"),
        ("Self-doubt", "person.crop.circle.badge.questionmark"),
        ("Overwhelm", "tornado"),
        ("Anger management", "flame"),
        ("Life transitions", "arrow.2.squarepath")
    ]

    var body: some View {
        VStack(spacing: Spacing.lg) {
            VStack(spacing: Spacing.sm) {
                Text("What challenges are you facing?")
                    .font(.zenithTitle)
                    .foregroundColor(.white)

                Text("This helps us personalize your experience")
                    .font(.zenithBody)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(.top, Spacing.xl)

            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                    ForEach(challenges, id: \.0) { challenge in
                        GoalCard(
                            title: challenge.0,
                            icon: challenge.1,
                            isSelected: selectedChallenges.contains(challenge.0)
                        ) {
                            if selectedChallenges.contains(challenge.0) {
                                selectedChallenges.remove(challenge.0)
                            } else {
                                selectedChallenges.insert(challenge.0)
                            }
                            HapticFeedback.selection()
                        }
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }
}

// MARK: - Coach Step

struct CoachStep: View {
    @Binding var selectedCoach: CoachType

    var body: some View {
        VStack(spacing: Spacing.lg) {
            VStack(spacing: Spacing.sm) {
                Text("Meet your coaches")
                    .font(.zenithTitle)
                    .foregroundColor(.white)

                Text("Choose your primary coach (you can switch anytime)")
                    .font(.zenithBody)
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
            .padding(.top, Spacing.xl)

            ScrollView {
                VStack(spacing: Spacing.md) {
                    ForEach(CoachType.allCases) { coach in
                        OnboardingCoachCard(
                            coach: coach,
                            isSelected: selectedCoach == coach
                        ) {
                            selectedCoach = coach
                            HapticFeedback.selection()
                        }
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }
}

struct OnboardingCoachCard: View {
    let coach: CoachType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                ZStack {
                    Circle()
                        .fill(coach.color.opacity(0.3))
                        .frame(width: 50, height: 50)

                    Image(systemName: coach.icon)
                        .font(.system(size: 22))
                        .foregroundColor(coach.color)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(coach.rawValue)
                        .font(.zenithHeadline)
                        .foregroundColor(.white)

                    Text(coach.description)
                        .font(.zenithCaption)
                        .foregroundColor(.white.opacity(0.7))
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(coach.color)
                        .font(.system(size: 24))
                }
            }
            .padding(Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isSelected ? coach.color.opacity(0.2) : Color.white.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(isSelected ? coach.color : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .animation(.zenithSpring, value: isSelected)
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppStateManager())
        .modelContainer(for: UserProfile.self, inMemory: true)
}
