import SwiftUI
import SwiftData

struct CustomMeditationView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @StateObject private var gemini = GeminiService.shared
    @StateObject private var elevenLabs = ElevenLabsService.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    @State private var customPrompt = ""
    @State private var selectedDuration: TimeInterval = 300 // 5 minutes
    @State private var selectedCategory: MeditationCategory = .stress
    @State private var selectedVoice: VoicePreference = .calm
    @State private var selectedAmbient: AmbientSoundType = .rain

    @State private var generationState: GenerationState = .idle
    @State private var generatedMeditation: Meditation?
    @State private var generatedScript: MeditationScript?
    @State private var errorMessage: String?

    enum GenerationState {
        case idle
        case generatingScript
        case generatingAudio
        case complete
        case error
    }

    private let durationOptions: [(String, TimeInterval)] = [
        ("3 min", 180),
        ("5 min", 300),
        ("7 min", 420),
        ("10 min", 600)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    switch generationState {
                    case .idle:
                        configurationView
                    case .generatingScript, .generatingAudio:
                        generatingView
                    case .complete:
                        completeView
                    case .error:
                        errorView
                    }
                }
                .padding(Spacing.md)
            }
            .navigationTitle("Custom Meditation")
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

    // MARK: - Configuration View

    private var configurationView: some View {
        VStack(spacing: Spacing.lg) {
            // Prompt input
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("What do you need today?")
                    .font(.zenithHeadline)

                Text("Describe what's on your mind or what you'd like help with")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)

                TextEditor(text: $customPrompt)
                    .font(.zenithBody)
                    .frame(minHeight: 100)
                    .padding(Spacing.sm)
                    .background(Color.zenithSurface)
                    .cornerRadius(CornerRadius.medium)
                    .overlay(
                        RoundedRectangle(cornerRadius: CornerRadius.medium)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )

                // Suggestions
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.xs) {
                        ForEach(promptSuggestions, id: \.self) { suggestion in
                            Button {
                                customPrompt = suggestion
                            } label: {
                                Text(suggestion)
                                    .font(.zenithCaption)
                                    .padding(.horizontal, Spacing.sm)
                                    .padding(.vertical, Spacing.xxs)
                                    .background(Color.zenithSurface)
                                    .cornerRadius(CornerRadius.circular)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Divider()

            // Duration picker
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Duration")
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                HStack(spacing: Spacing.sm) {
                    ForEach(durationOptions, id: \.1) { option in
                        DurationChip(
                            label: option.0,
                            isSelected: selectedDuration == option.1
                        ) {
                            selectedDuration = option.1
                        }
                    }
                }
            }

            // Category picker
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Focus")
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.sm) {
                        ForEach(MeditationCategory.allCases.filter { $0 != .custom }) { category in
                            CategoryChip(
                                category: category,
                                isSelected: selectedCategory == category
                            ) {
                                selectedCategory = category
                            }
                        }
                    }
                }
            }

            // Voice picker
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Voice")
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                HStack(spacing: Spacing.sm) {
                    ForEach(VoicePreference.allCases) { voice in
                        VoiceChip(
                            voice: voice,
                            isSelected: selectedVoice == voice
                        ) {
                            selectedVoice = voice
                        }
                    }
                }
            }

            // Ambient sound picker
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Background Sound")
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.sm) {
                        ForEach(AmbientSoundType.allCases) { sound in
                            AmbientChip(
                                sound: sound,
                                isSelected: selectedAmbient == sound
                            ) {
                                selectedAmbient = sound
                            }
                        }
                    }
                }
            }

            Spacer(minLength: Spacing.lg)

            // Generate button
            Button {
                generateMeditation()
            } label: {
                HStack {
                    Image(systemName: "wand.and.stars")
                    Text("Generate Meditation")
                }
            }
            .buttonStyle(ZenithPrimaryButtonStyle(isEnabled: !customPrompt.isBlank))
            .disabled(customPrompt.isBlank)
        }
    }

    // MARK: - Generating View

    private var generatingView: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            // Animated icon
            ZStack {
                Circle()
                    .fill(LinearGradient.primaryGradient.opacity(0.2))
                    .frame(width: 120, height: 120)

                Image(systemName: "wand.and.stars")
                    .font(.system(size: 40))
                    .foregroundColor(.calmBlue)
                    .pulse()
            }

            VStack(spacing: Spacing.sm) {
                Text(generationState == .generatingScript ? "Crafting your script..." : "Generating audio...")
                    .font(.zenithTitle3)

                Text(generationState == .generatingScript ?
                     "Creating a personalized meditation just for you" :
                     "This may take a moment")
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            // Progress indicator
            if generationState == .generatingAudio {
                VStack(spacing: Spacing.sm) {
                    ProgressView(value: elevenLabs.progress)
                        .tint(.calmBlue)

                    Text("\(Int(elevenLabs.progress * 100))%")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, Spacing.xl)
            }

            Spacer()
        }
    }

    // MARK: - Complete View

    private var completeView: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            // Success icon
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.2))
                    .frame(width: 120, height: 120)

                Image(systemName: "checkmark")
                    .font(.system(size: 50))
                    .foregroundColor(.green)
            }

            VStack(spacing: Spacing.sm) {
                Text("Your meditation is ready!")
                    .font(.zenithTitle3)

                if let script = generatedScript {
                    Text(script.title)
                        .font(.zenithBody)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            VStack(spacing: Spacing.md) {
                if let meditation = generatedMeditation {
                    NavigationLink {
                        MeditationPlayerView(meditation: meditation)
                    } label: {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("Start Meditation")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(ZenithPrimaryButtonStyle())
                }

                Button {
                    saveMeditation()
                } label: {
                    HStack {
                        Image(systemName: "bookmark")
                        Text("Save to Library")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(ZenithSecondaryButtonStyle())
            }
        }
    }

    // MARK: - Error View

    private var errorView: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.2))
                    .frame(width: 120, height: 120)

                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 40))
                    .foregroundColor(.red)
            }

            VStack(spacing: Spacing.sm) {
                Text("Something went wrong")
                    .font(.zenithTitle3)

                Text(errorMessage ?? "Please try again")
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            Button {
                resetToIdle()
            } label: {
                Text("Try Again")
            }
            .buttonStyle(ZenithPrimaryButtonStyle())
        }
    }

    // MARK: - Suggestions

    private var promptSuggestions: [String] {
        [
            "Help me relax before bed",
            "I'm feeling anxious about work",
            "I need to focus on a big project",
            "Help me process difficult emotions",
            "I want to feel more confident"
        ]
    }

    // MARK: - Actions

    private func generateMeditation() {
        Task {
            await MainActor.run {
                generationState = .generatingScript
            }

            do {
                // Get user context
                let userContext = try await knowledgeGraph.buildUserContext(modelContext: modelContext)

                // Generate script
                let script = try await gemini.generateMeditationScript(
                    prompt: customPrompt,
                    duration: selectedDuration,
                    category: selectedCategory,
                    userContext: userContext
                )

                await MainActor.run {
                    generatedScript = script
                    generationState = .generatingAudio
                }

                // Generate audio (in production)
                // For now, we'll skip audio generation and create the meditation
                // let audioURL = try await elevenLabs.generateMeditationAudio(
                //     script: script.script,
                //     voicePreference: selectedVoice
                // )

                // Create meditation
                let meditation = Meditation(
                    title: script.title,
                    description: script.description,
                    duration: selectedDuration,
                    voiceType: selectedVoice,
                    ambientSoundType: selectedAmbient,
                    category: selectedCategory,
                    isCustomGenerated: true
                )
                meditation.script = script.script
                meditation.customPrompt = customPrompt

                await MainActor.run {
                    modelContext.insert(meditation)
                    generatedMeditation = meditation
                    generationState = .complete
                    HapticFeedback.success()
                }

            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    generationState = .error
                    HapticFeedback.error()
                }
            }
        }
    }

    private func saveMeditation() {
        generatedMeditation?.isSaved = true
        HapticFeedback.success()
        dismiss()
    }

    private func resetToIdle() {
        generationState = .idle
        errorMessage = nil
    }
}

// MARK: - Chip Components

struct DurationChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.zenithSubheadline)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(isSelected ? Color.calmBlue : Color.zenithSurface)
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(CornerRadius.circular)
        }
        .buttonStyle(.plain)
    }
}

struct CategoryChip: View {
    let category: MeditationCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xxs) {
                Image(systemName: category.icon)
                    .font(.caption)
                Text(category.rawValue)
                    .font(.zenithCaption)
            }
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background(isSelected ? Color.calmBlue : Color.zenithSurface)
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(CornerRadius.circular)
        }
        .buttonStyle(.plain)
    }
}

struct VoiceChip: View {
    let voice: VoicePreference
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(voice.rawValue)
                .font(.zenithCaption)
                .padding(.horizontal, Spacing.sm)
                .padding(.vertical, Spacing.xs)
                .background(isSelected ? Color.calmBlue : Color.zenithSurface)
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(CornerRadius.circular)
        }
        .buttonStyle(.plain)
    }
}

struct AmbientChip: View {
    let sound: AmbientSoundType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xxs) {
                Image(systemName: sound.icon)
                    .font(.caption)
                Text(sound.rawValue)
                    .font(.zenithCaption)
            }
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background(isSelected ? Color.calmBlue : Color.zenithSurface)
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(CornerRadius.circular)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    CustomMeditationView()
        .modelContainer(for: Meditation.self, inMemory: true)
}
