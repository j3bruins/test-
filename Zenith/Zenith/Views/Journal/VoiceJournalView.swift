import SwiftUI
import SwiftData

struct VoiceJournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @StateObject private var audioService = AudioService.shared
    @StateObject private var speechService = SpeechRecognitionService.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    @State private var recordingState: RecordingState = .idle
    @State private var recordingURL: URL?
    @State private var transcript = ""
    @State private var selectedMood: Mood = .neutral
    @State private var isProcessing = false
    @State private var showMoodSelector = false
    @State private var errorMessage: String?

    enum RecordingState {
        case idle
        case recording
        case paused
        case finished
        case transcribing
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.xl) {
                // Status indicator
                statusSection

                Spacer()

                // Main recording area
                recordingSection

                Spacer()

                // Transcript preview
                if !transcript.isEmpty {
                    transcriptPreview
                }

                // Controls
                controlsSection
            }
            .padding(Spacing.lg)
            .navigationTitle("Voice Journal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        cancelRecording()
                        dismiss()
                    }
                }

                if recordingState == .finished && !transcript.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Save") {
                            saveEntry()
                        }
                        .fontWeight(.semibold)
                        .disabled(isProcessing)
                    }
                }
            }
            .sheet(isPresented: $showMoodSelector) {
                MoodSelectorSheet(selectedMood: $selectedMood)
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "")
            }
            .onAppear {
                requestPermissions()
            }
        }
    }

    // MARK: - Status Section

    private var statusSection: some View {
        VStack(spacing: Spacing.sm) {
            switch recordingState {
            case .idle:
                Text("Ready to record")
                    .font(.zenithHeadline)
                    .foregroundColor(.secondary)

            case .recording:
                HStack(spacing: Spacing.sm) {
                    Circle()
                        .fill(.red)
                        .frame(width: 12, height: 12)
                        .pulse()

                    Text("Recording")
                        .font(.zenithHeadline)
                        .foregroundColor(.red)
                }

                Text(audioService.formattedRecordingTime)
                    .font(.zenithLargeTitle)
                    .fontWeight(.light)
                    .monospacedDigit()

            case .paused:
                Text("Paused")
                    .font(.zenithHeadline)
                    .foregroundColor(.orange)

            case .finished:
                Text("Recording complete")
                    .font(.zenithHeadline)
                    .foregroundColor(.green)

            case .transcribing:
                HStack {
                    ProgressView()
                    Text("Transcribing...")
                        .font(.zenithHeadline)
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    // MARK: - Recording Section

    private var recordingSection: some View {
        ZStack {
            // Background visualization
            ForEach(0..<3) { i in
                Circle()
                    .stroke(Color.calmBlue.opacity(0.2 - Double(i) * 0.05), lineWidth: 2)
                    .frame(width: CGFloat(180 + i * 40), height: CGFloat(180 + i * 40))
                    .scaleEffect(recordingState == .recording ? 1.0 + CGFloat(audioService.audioLevel) * 0.1 : 1.0)
                    .animation(.easeInOut(duration: 0.1), value: audioService.audioLevel)
            }

            // Main button
            Button(action: handleMainButton) {
                ZStack {
                    Circle()
                        .fill(mainButtonColor)
                        .frame(width: 120, height: 120)
                        .zenithShadow()

                    Image(systemName: mainButtonIcon)
                        .font(.system(size: 40))
                        .foregroundColor(.white)
                }
            }
            .disabled(recordingState == .transcribing)

            // Audio level indicator
            if recordingState == .recording {
                AudioWaveform(level: audioService.audioLevel, barCount: 15)
                    .frame(height: 40)
                    .offset(y: 100)
            }
        }
    }

    // MARK: - Transcript Preview

    private var transcriptPreview: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Text("Transcript")
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                Spacer()

                if recordingState == .finished {
                    Button {
                        showMoodSelector = true
                    } label: {
                        HStack {
                            Text(selectedMood.emoji)
                            Text(selectedMood.rawValue)
                                .font(.zenithCaption)
                        }
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, Spacing.xxs)
                        .background(selectedMood.color.opacity(0.2))
                        .cornerRadius(CornerRadius.circular)
                    }
                }
            }

            ScrollView {
                Text(transcript)
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 150)
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
    }

    // MARK: - Controls Section

    private var controlsSection: some View {
        HStack(spacing: Spacing.xl) {
            if recordingState == .recording || recordingState == .paused {
                // Cancel button
                Button {
                    cancelRecording()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 24))
                        .foregroundColor(.secondary)
                        .frame(width: 60, height: 60)
                        .background(Color.zenithSurface)
                        .clipShape(Circle())
                }

                Spacer()

                // Stop button
                Button {
                    stopRecording()
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                        .frame(width: 60, height: 60)
                        .background(Color.red)
                        .clipShape(Circle())
                }
            }

            if recordingState == .finished {
                // Re-record button
                Button {
                    resetRecording()
                } label: {
                    VStack {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 20))
                        Text("Re-record")
                            .font(.zenithCaption)
                    }
                    .foregroundColor(.secondary)
                }

                Spacer()

                // Play button
                Button {
                    playRecording()
                } label: {
                    Image(systemName: audioService.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                        .frame(width: 60, height: 60)
                        .background(Color.calmBlue)
                        .clipShape(Circle())
                }
            }
        }
        .frame(height: 80)
    }

    // MARK: - Helper Properties

    private var mainButtonColor: Color {
        switch recordingState {
        case .idle: return .calmBlue
        case .recording: return .red
        case .paused: return .orange
        case .finished: return .green
        case .transcribing: return .gray
        }
    }

    private var mainButtonIcon: String {
        switch recordingState {
        case .idle: return "mic.fill"
        case .recording: return "pause.fill"
        case .paused: return "mic.fill"
        case .finished: return "checkmark"
        case .transcribing: return "waveform"
        }
    }

    // MARK: - Actions

    private func requestPermissions() {
        Task {
            _ = await speechService.requestAuthorization()
        }
    }

    private func handleMainButton() {
        switch recordingState {
        case .idle:
            startRecording()
        case .recording:
            pauseRecording()
        case .paused:
            resumeRecording()
        case .finished, .transcribing:
            break
        }
    }

    private func startRecording() {
        do {
            recordingURL = try audioService.startRecording()
            withAnimation {
                recordingState = .recording
            }
            HapticFeedback.medium()
        } catch {
            errorMessage = "Could not start recording: \(error.localizedDescription)"
        }
    }

    private func pauseRecording() {
        // Note: AVAudioRecorder doesn't support pause, so we treat pause as a visual state
        withAnimation {
            recordingState = .paused
        }
    }

    private func resumeRecording() {
        withAnimation {
            recordingState = .recording
        }
    }

    private func stopRecording() {
        guard let url = audioService.stopRecording() else { return }
        recordingURL = url

        withAnimation {
            recordingState = .transcribing
        }
        HapticFeedback.success()

        transcribeRecording(url: url)
    }

    private func transcribeRecording(url: URL) {
        Task {
            do {
                let transcribedText = try await speechService.transcribe(audioURL: url)
                await MainActor.run {
                    transcript = transcribedText
                    withAnimation {
                        recordingState = .finished
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Transcription failed: \(error.localizedDescription)"
                    recordingState = .finished
                }
            }
        }
    }

    private func playRecording() {
        guard let url = recordingURL else { return }

        if audioService.isPlaying {
            audioService.pause()
        } else {
            do {
                try audioService.play(url: url)
            } catch {
                errorMessage = "Could not play recording"
            }
        }
    }

    private func cancelRecording() {
        audioService.cancelRecording()
        recordingState = .idle
        transcript = ""
        recordingURL = nil
    }

    private func resetRecording() {
        if let url = recordingURL {
            audioService.deleteRecording(at: url)
        }
        recordingURL = nil
        transcript = ""
        withAnimation {
            recordingState = .idle
        }
    }

    private func saveEntry() {
        guard !transcript.isEmpty else { return }

        isProcessing = true

        let entry = JournalEntry(
            content: transcript,
            rawTranscript: transcript,
            mood: selectedMood,
            entryType: .voice
        )

        modelContext.insert(entry)

        // Process with AI
        Task {
            do {
                try await knowledgeGraph.processJournalEntry(entry, modelContext: modelContext)
            } catch {
                print("Failed to process entry: \(error)")
            }

            await MainActor.run {
                isProcessing = false
                HapticFeedback.success()
                dismiss()
            }
        }
    }
}

// MARK: - Mood Selector Sheet

struct MoodSelectorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedMood: Mood

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.md) {
                    ForEach(Mood.allCases) { mood in
                        Button {
                            selectedMood = mood
                            HapticFeedback.selection()
                            dismiss()
                        } label: {
                            VStack(spacing: Spacing.sm) {
                                Text(mood.emoji)
                                    .font(.system(size: 40))

                                Text(mood.rawValue)
                                    .font(.zenithSubheadline)
                                    .foregroundColor(.primary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(Spacing.lg)
                            .background(
                                RoundedRectangle(cornerRadius: CornerRadius.medium)
                                    .fill(selectedMood == mood ? mood.color.opacity(0.2) : Color.zenithCard)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: CornerRadius.medium)
                                    .stroke(selectedMood == mood ? mood.color : Color.clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Spacing.md)
            }
            .navigationTitle("How are you feeling?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    VoiceJournalView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
