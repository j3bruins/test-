import SwiftUI
import SwiftData

struct ChallengeDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var challenge: Challenge

    @State private var showCompletionCelebration = false

    var todaysTasks: [DailyTask] {
        challenge.dailyTasks.filter { $0.day == challenge.currentDay }
    }

    var completedTasksToday: Int {
        todaysTasks.filter { $0.isCompleted }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Progress header
                progressHeader

                // Today's tasks
                todaysTasksSection

                // Journal prompts
                if !challenge.journalPrompts.isEmpty {
                    journalPromptsSection
                }

                // Companion meditations
                if !challenge.companionMeditations.isEmpty {
                    meditationsSection
                }

                // Timeline
                timelineSection
            }
            .padding(.vertical, Spacing.md)
        }
        .background(Color.zenithBackground)
        .navigationTitle(challenge.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCompletionCelebration) {
            ChallengeCompletionView(challenge: challenge) {
                dismiss()
            }
        }
    }

    // MARK: - Progress Header

    private var progressHeader: some View {
        VStack(spacing: Spacing.md) {
            // Progress ring
            ZStack {
                ProgressRing(
                    progress: challenge.progressPercentage,
                    lineWidth: 8,
                    size: 120
                )

                VStack(spacing: 2) {
                    Text("Day \(challenge.currentDay + 1)")
                        .font(.zenithTitle2)
                        .fontWeight(.bold)
                    Text("of \(challenge.durationDays)")
                        .font(.zenithSubheadline)
                        .foregroundColor(.secondary)
                }
            }

            Text(challenge.challengeDescription)
                .font(.zenithBody)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.lg)

            // Today's progress
            HStack {
                Text("\(completedTasksToday)/\(todaysTasks.count) tasks completed today")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(Spacing.md)
    }

    // MARK: - Today's Tasks

    private var todaysTasksSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Today's Tasks")

            if todaysTasks.isEmpty {
                Text("No tasks for today")
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(Spacing.lg)
                    .background(Color.zenithCard)
                    .cornerRadius(CornerRadius.medium)
                    .padding(.horizontal, Spacing.md)
            } else {
                ForEach(challenge.dailyTasks.indices, id: \.self) { index in
                    let task = challenge.dailyTasks[index]
                    if task.day == challenge.currentDay {
                        TaskCard(
                            task: task,
                            onToggle: {
                                toggleTask(at: index)
                            }
                        )
                        .padding(.horizontal, Spacing.md)
                    }
                }
            }

            // Complete day button
            if completedTasksToday == todaysTasks.count && !todaysTasks.isEmpty {
                Button {
                    advanceToNextDay()
                } label: {
                    HStack {
                        Image(systemName: "arrow.right.circle.fill")
                        Text("Continue to Day \(challenge.currentDay + 2)")
                    }
                }
                .buttonStyle(ZenithPrimaryButtonStyle())
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Journal Prompts

    private var journalPromptsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Journal Prompts")

            VStack(spacing: Spacing.sm) {
                ForEach(challenge.journalPrompts.prefix(3), id: \.self) { prompt in
                    HStack(alignment: .top, spacing: Spacing.sm) {
                        Image(systemName: "pencil.circle")
                            .foregroundColor(.purple)

                        Text(prompt)
                            .font(.zenithBody)
                            .foregroundColor(.secondary)

                        Spacer()
                    }
                    .padding(Spacing.md)
                    .background(Color.purple.opacity(0.1))
                    .cornerRadius(CornerRadius.medium)
                }
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Meditations Section

    private var meditationsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Companion Meditations")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(challenge.companionMeditations, id: \.self) { theme in
                        MeditationSuggestionCard(theme: theme)
                    }
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Timeline Section

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Challenge Timeline")

            VStack(spacing: 0) {
                ForEach(0..<challenge.durationDays, id: \.self) { day in
                    TimelineDayRow(
                        day: day + 1,
                        isCurrentDay: day == challenge.currentDay,
                        isCompleted: day < challenge.currentDay,
                        tasks: challenge.dailyTasks.filter { $0.day == day }
                    )
                }
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Actions

    private func toggleTask(at index: Int) {
        challenge.dailyTasks[index].isCompleted.toggle()
        HapticFeedback.light()
    }

    private func advanceToNextDay() {
        if challenge.currentDay < challenge.durationDays - 1 {
            challenge.currentDay += 1
            HapticFeedback.success()
        } else {
            // Challenge complete!
            challenge.isCompleted = true
            HapticFeedback.success()
            showCompletionCelebration = true
        }
    }
}

// MARK: - Task Card

struct TaskCard: View {
    let task: DailyTask
    let onToggle: () -> Void

    var taskIcon: String {
        switch task.taskType {
        case .meditation: return "sparkles"
        case .journal: return "book"
        case .action: return "checkmark.circle"
        case .reflection: return "bubble.left"
        }
    }

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: Spacing.md) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundColor(task.isCompleted ? .green : .secondary)

                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Image(systemName: taskIcon)
                            .font(.caption)
                            .foregroundColor(.calmBlue)

                        Text(task.title)
                            .font(.zenithSubheadline)
                            .fontWeight(.medium)
                            .strikethrough(task.isCompleted)
                    }

                    Text(task.taskDescription)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }

                Spacer()
            }
            .padding(Spacing.md)
            .background(task.isCompleted ? Color.green.opacity(0.1) : Color.zenithCard)
            .cornerRadius(CornerRadius.medium)
            .zenithCardShadow()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Meditation Suggestion Card

struct MeditationSuggestionCard: View {
    let theme: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Image(systemName: "sparkles")
                .font(.system(size: 24))
                .foregroundColor(.green)

            Text(theme)
                .font(.zenithSubheadline)
                .fontWeight(.medium)

            Text("5-10 min")
                .font(.zenithCaption)
                .foregroundColor(.secondary)
        }
        .frame(width: 120)
        .padding(Spacing.md)
        .background(Color.green.opacity(0.1))
        .cornerRadius(CornerRadius.medium)
    }
}

// MARK: - Timeline Day Row

struct TimelineDayRow: View {
    let day: Int
    let isCurrentDay: Bool
    let isCompleted: Bool
    let tasks: [DailyTask]

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            // Timeline indicator
            VStack(spacing: 0) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 12, height: 12)

                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 2, height: 40)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Day \(day)")
                        .font(.zenithSubheadline)
                        .fontWeight(isCurrentDay ? .bold : .regular)

                    if isCurrentDay {
                        Text("Today")
                            .font(.zenithCaption)
                            .foregroundColor(.calmBlue)
                            .padding(.horizontal, Spacing.xs)
                            .padding(.vertical, 2)
                            .background(Color.calmBlue.opacity(0.2))
                            .cornerRadius(CornerRadius.small)
                    }

                    if isCompleted {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                    }
                }

                if !tasks.isEmpty {
                    Text("\(tasks.filter { $0.isCompleted }.count)/\(tasks.count) tasks")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()
        }
        .padding(.vertical, Spacing.xs)
    }

    private var dotColor: Color {
        if isCompleted {
            return .green
        } else if isCurrentDay {
            return .calmBlue
        } else {
            return .gray.opacity(0.3)
        }
    }
}

// MARK: - Challenge Completion View

struct ChallengeCompletionView: View {
    let challenge: Challenge
    let onDismiss: () -> Void

    @State private var showConfetti = false

    var body: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            // Celebration animation
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.2))
                    .frame(width: 150, height: 150)
                    .scaleEffect(showConfetti ? 1.2 : 1)
                    .animation(.easeInOut(duration: 0.5).repeatCount(3), value: showConfetti)

                Image(systemName: "trophy.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.yellow)
            }

            VStack(spacing: Spacing.sm) {
                Text("Challenge Complete!")
                    .font(.zenithLargeTitle)
                    .fontWeight(.bold)

                Text(challenge.title)
                    .font(.zenithTitle3)
                    .foregroundColor(.secondary)
            }

            // Stats
            HStack(spacing: Spacing.xl) {
                VStack {
                    Text("\(challenge.durationDays)")
                        .font(.zenithTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.calmBlue)
                    Text("Days")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }

                VStack {
                    Text("\(challenge.dailyTasks.filter { $0.isCompleted }.count)")
                        .font(.zenithTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("Tasks")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
            }

            Text("You've shown incredible commitment to your growth journey. Keep climbing!")
                .font(.zenithBody)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.lg)

            Spacer()

            Button("Continue") {
                onDismiss()
            }
            .buttonStyle(ZenithPrimaryButtonStyle())
            .padding(.horizontal, Spacing.lg)
        }
        .padding()
        .onAppear {
            showConfetti = true
            HapticFeedback.success()
        }
    }
}

// MARK: - Create Challenge View

struct CreateChallengeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @StateObject private var gemini = GeminiService.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    @State private var topic = ""
    @State private var selectedDuration = 5
    @State private var selectedCategory: ChallengeCategory = .general
    @State private var isGenerating = false

    private let durations = [3, 5, 7, 14]

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.lg) {
                // Topic input
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("What would you like to work on?")
                        .font(.zenithHeadline)

                    TextField("e.g., Managing work stress", text: $topic)
                        .textFieldStyle(.plain)
                        .padding(Spacing.md)
                        .background(Color.zenithSurface)
                        .cornerRadius(CornerRadius.medium)
                }

                // Duration picker
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("Duration")
                        .font(.zenithSubheadline)
                        .fontWeight(.medium)

                    HStack(spacing: Spacing.sm) {
                        ForEach(durations, id: \.self) { duration in
                            Button {
                                selectedDuration = duration
                            } label: {
                                Text("\(duration) days")
                                    .font(.zenithSubheadline)
                                    .padding(.horizontal, Spacing.md)
                                    .padding(.vertical, Spacing.sm)
                                    .background(selectedDuration == duration ? Color.calmBlue : Color.zenithSurface)
                                    .foregroundColor(selectedDuration == duration ? .white : .primary)
                                    .cornerRadius(CornerRadius.circular)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Category picker
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("Category")
                        .font(.zenithSubheadline)
                        .fontWeight(.medium)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Spacing.sm) {
                            ForEach(ChallengeCategory.allCases) { category in
                                Button {
                                    selectedCategory = category
                                } label: {
                                    HStack {
                                        Image(systemName: category.icon)
                                        Text(category.rawValue)
                                    }
                                    .font(.zenithCaption)
                                    .padding(.horizontal, Spacing.sm)
                                    .padding(.vertical, Spacing.xs)
                                    .background(selectedCategory == category ? Color.calmBlue : Color.zenithSurface)
                                    .foregroundColor(selectedCategory == category ? .white : .primary)
                                    .cornerRadius(CornerRadius.circular)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Spacer()

                // Create button
                Button {
                    createChallenge()
                } label: {
                    HStack {
                        if isGenerating {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "wand.and.stars")
                        }
                        Text(isGenerating ? "Creating..." : "Create Challenge")
                    }
                }
                .buttonStyle(ZenithPrimaryButtonStyle(isEnabled: !topic.isBlank && !isGenerating))
                .disabled(topic.isBlank || isGenerating)
            }
            .padding(Spacing.md)
            .navigationTitle("Create Challenge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func createChallenge() {
        Task {
            await MainActor.run { isGenerating = true }
            defer { Task { @MainActor in isGenerating = false } }

            do {
                let userContext = try await knowledgeGraph.buildUserContext(modelContext: modelContext)
                let content = try await gemini.generateChallenge(
                    topic: topic,
                    duration: selectedDuration,
                    userContext: userContext
                )

                await MainActor.run {
                    let challenge = Challenge(
                        title: content.title,
                        description: content.description,
                        durationDays: selectedDuration,
                        category: selectedCategory
                    )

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
                    dismiss()
                }
            } catch {
                print("Failed to create challenge: \(error)")
            }
        }
    }
}

#Preview {
    ChallengeDetailView(challenge: Challenge(
        title: "5-Day Stress Reset",
        description: "Learn to manage daily stress through journaling and meditation",
        durationDays: 5,
        category: .anxiety
    ))
    .modelContainer(for: Challenge.self, inMemory: true)
}
