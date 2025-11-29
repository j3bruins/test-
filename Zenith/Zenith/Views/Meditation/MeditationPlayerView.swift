import SwiftUI
import SwiftData

struct MeditationPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var meditation: Meditation

    @StateObject private var audioMixer = AmbientAudioMixer.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    @State private var isPlaying = false
    @State private var currentTime: TimeInterval = 0
    @State private var breathPhase: BreathingCircle.BreathPhase = .inhale
    @State private var showSettings = false
    @State private var ambientVolume: Float = 0.3
    @State private var voiceVolume: Float = 1.0

    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient.nightSkyGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView

                Spacer()

                // Main visualization
                visualizationView

                Spacer()

                // Progress
                progressView

                // Controls
                controlsView

                Spacer(minLength: Spacing.xl)
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            meditation.timesPlayed += 1
            startBreathingAnimation()
        }
        .onDisappear {
            stopPlayback()
            updateCompletionRate()
        }
        .onReceive(timer) { _ in
            if isPlaying {
                updateProgress()
            }
        }
        .sheet(isPresented: $showSettings) {
            PlayerSettingsSheet(
                ambientVolume: $ambientVolume,
                voiceVolume: $voiceVolume,
                ambientSound: meditation.ambientSoundType
            )
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.1))
                    .clipShape(Circle())
            }

            Spacer()

            VStack(spacing: 2) {
                Text(meditation.title)
                    .font(.zenithHeadline)
                    .foregroundColor(.white)

                Text(meditation.category.rawValue)
                    .font(.zenithCaption)
                    .foregroundColor(.white.opacity(0.7))
            }

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.1))
                    .clipShape(Circle())
            }
        }
        .padding(Spacing.md)
    }

    // MARK: - Visualization View

    private var visualizationView: some View {
        ZStack {
            // Outer rings
            ForEach(0..<3) { i in
                Circle()
                    .stroke(Color.white.opacity(0.1 - Double(i) * 0.02), lineWidth: 1)
                    .frame(width: CGFloat(200 + i * 50), height: CGFloat(200 + i * 50))
                    .scaleEffect(isPlaying ? 1.0 + sin(currentTime * 0.5) * 0.05 : 1.0)
                    .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: isPlaying)
            }

            // Breathing circle
            BreathingCircle(phase: breathPhase)

            // Category icon
            Image(systemName: meditation.category.icon)
                .font(.system(size: 40))
                .foregroundColor(.white)
        }
    }

    // MARK: - Progress View

    private var progressView: some View {
        VStack(spacing: Spacing.sm) {
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.2))
                        .frame(height: 4)

                    Capsule()
                        .fill(Color.white)
                        .frame(width: geo.size.width * progress, height: 4)
                }
            }
            .frame(height: 4)

            // Time labels
            HStack {
                Text(currentTime.mmss)
                    .font(.zenithCaption)
                    .monospacedDigit()
                    .foregroundColor(.white.opacity(0.7))

                Spacer()

                Text(meditation.duration.mmss)
                    .font(.zenithCaption)
                    .monospacedDigit()
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(.horizontal, Spacing.xl)
    }

    // MARK: - Controls View

    private var controlsView: some View {
        HStack(spacing: Spacing.xl) {
            // Rewind 15s
            Button {
                rewind()
            } label: {
                Image(systemName: "gobackward.15")
                    .font(.system(size: 28))
                    .foregroundColor(.white)
            }

            // Play/Pause
            Button {
                togglePlayback()
            } label: {
                Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 70))
                    .foregroundColor(.white)
            }

            // Forward 15s
            Button {
                forward()
            } label: {
                Image(systemName: "goforward.15")
                    .font(.system(size: 28))
                    .foregroundColor(.white)
            }
        }
        .padding(.vertical, Spacing.lg)
    }

    // MARK: - Computed Properties

    private var progress: Double {
        guard meditation.duration > 0 else { return 0 }
        return min(currentTime / meditation.duration, 1.0)
    }

    // MARK: - Actions

    private func togglePlayback() {
        isPlaying.toggle()
        HapticFeedback.light()

        if isPlaying {
            // In production, would start audio playback
            // try? audioMixer.playMeditation(...)
        } else {
            audioMixer.pause()
        }
    }

    private func stopPlayback() {
        isPlaying = false
        audioMixer.stop()
    }

    private func rewind() {
        currentTime = max(0, currentTime - 15)
        audioMixer.seek(to: currentTime)
        HapticFeedback.light()
    }

    private func forward() {
        currentTime = min(meditation.duration, currentTime + 15)
        audioMixer.seek(to: currentTime)
        HapticFeedback.light()
    }

    private func updateProgress() {
        if currentTime < meditation.duration {
            currentTime += 0.1
        } else {
            isPlaying = false
            meditation.completionRate = 1.0
            HapticFeedback.success()
        }
    }

    private func updateCompletionRate() {
        if meditation.duration > 0 {
            let rate = currentTime / meditation.duration
            if rate > meditation.completionRate {
                meditation.completionRate = rate
            }
        }
    }

    private func startBreathingAnimation() {
        cycleBreathPhase()
    }

    private func cycleBreathPhase() {
        guard isPlaying else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                cycleBreathPhase()
            }
            return
        }

        // Inhale
        breathPhase = .inhale
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            // Hold
            breathPhase = .hold
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                // Exhale
                breathPhase = .exhale
                DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
                    cycleBreathPhase()
                }
            }
        }
    }
}

// MARK: - Player Settings Sheet

struct PlayerSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var ambientVolume: Float
    @Binding var voiceVolume: Float
    let ambientSound: AmbientSoundType

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.lg) {
                // Voice volume
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    HStack {
                        Image(systemName: "waveform")
                        Text("Voice Volume")
                        Spacer()
                        Text("\(Int(voiceVolume * 100))%")
                            .foregroundColor(.secondary)
                    }
                    .font(.zenithSubheadline)

                    Slider(value: $voiceVolume, in: 0...1)
                        .tint(.calmBlue)
                }
                .padding(.horizontal, Spacing.md)

                // Ambient volume
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    HStack {
                        Image(systemName: ambientSound.icon)
                        Text("\(ambientSound.rawValue) Volume")
                        Spacer()
                        Text("\(Int(ambientVolume * 100))%")
                            .foregroundColor(.secondary)
                    }
                    .font(.zenithSubheadline)

                    Slider(value: $ambientVolume, in: 0...1)
                        .tint(.calmBlue)
                }
                .padding(.horizontal, Spacing.md)

                Spacer()
            }
            .padding(.top, Spacing.lg)
            .navigationTitle("Audio Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.height(250)])
    }
}

// MARK: - Meditation Library View

struct MeditationLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(
        filter: #Predicate<Meditation> { $0.isSaved },
        sort: \Meditation.createdAt,
        order: .reverse
    ) private var savedMeditations: [Meditation]

    var body: some View {
        NavigationStack {
            Group {
                if savedMeditations.isEmpty {
                    EmptyStateView(
                        icon: "bookmark",
                        title: "No saved meditations",
                        message: "Save custom meditations to access them here anytime"
                    )
                } else {
                    List {
                        ForEach(savedMeditations) { meditation in
                            NavigationLink {
                                MeditationPlayerView(meditation: meditation)
                            } label: {
                                MeditationLibraryRow(meditation: meditation)
                            }
                        }
                        .onDelete(perform: deleteMeditations)
                    }
                }
            }
            .navigationTitle("Your Library")
        }
    }

    private func deleteMeditations(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(savedMeditations[index])
        }
    }
}

struct MeditationLibraryRow: View {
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
                    if meditation.isCustomGenerated {
                        Text("•")
                        Text("Custom")
                            .foregroundColor(.calmBlue)
                    }
                }
                .font(.zenithCaption)
                .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    MeditationPlayerView(meditation: Meditation(
        title: "Releasing Perfectionism",
        description: "A calming meditation to let go of perfectionist tendencies",
        duration: 300,
        category: .anxiety
    ))
    .modelContainer(for: Meditation.self, inMemory: true)
}
