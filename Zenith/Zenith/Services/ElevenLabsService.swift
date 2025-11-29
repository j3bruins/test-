import Foundation
import AVFoundation

/// Service for ElevenLabs text-to-speech integration
/// Used for meditation narration generation
final class ElevenLabsService: ObservableObject {
    static let shared = ElevenLabsService()

    private let baseURL = "https://api.elevenlabs.io/v1"
    private var apiKey: String {
        ProcessInfo.processInfo.environment["ELEVENLABS_API_KEY"] ?? ""
    }

    @Published var isGenerating = false
    @Published var progress: Double = 0
    @Published var lastError: String?

    // Voice IDs from ElevenLabs
    private let voiceMapping: [VoicePreference: String] = [
        .warm: "EXAVITQu4vr4xnSDxMaL",      // Sarah - warm and gentle
        .calm: "21m00Tcm4TlvDq8ikWAM",       // Rachel - calm and steady
        .energetic: "AZnzlk1XvdvUeBnXmlld",  // Domi - energetic
        .deep: "VR6AewLTigWG4xSOukaG"        // Arnold - deep and grounding
    ]

    private init() {}

    // MARK: - Text to Speech

    struct TTSRequest: Codable {
        let text: String
        let model_id: String
        let voice_settings: VoiceSettings

        struct VoiceSettings: Codable {
            let stability: Double
            let similarity_boost: Double
            let style: Double
            let use_speaker_boost: Bool
        }
    }

    /// Generate meditation audio from script
    func generateMeditationAudio(
        script: String,
        voicePreference: VoicePreference,
        onProgress: ((Double) -> Void)? = nil
    ) async throws -> URL {
        await MainActor.run {
            isGenerating = true
            progress = 0
        }

        defer {
            Task { @MainActor in
                isGenerating = false
                progress = 1.0
            }
        }

        let voiceId = voiceMapping[voicePreference] ?? voiceMapping[.warm]!

        // Process script to handle pause markers
        let processedScript = processMeditationScript(script)

        await MainActor.run { progress = 0.1 }
        onProgress?(0.1)

        // Generate audio for each segment
        var audioSegments: [Data] = []
        let segments = processedScript.segments

        for (index, segment) in segments.enumerated() {
            let segmentProgress = 0.1 + (0.8 * Double(index) / Double(segments.count))
            await MainActor.run { progress = segmentProgress }
            onProgress?(segmentProgress)

            switch segment {
            case .text(let text):
                let audioData = try await generateSpeech(text: text, voiceId: voiceId)
                audioSegments.append(audioData)
            case .pause(let seconds):
                let silenceData = generateSilence(seconds: seconds)
                audioSegments.append(silenceData)
            }
        }

        await MainActor.run { progress = 0.9 }
        onProgress?(0.9)

        // Combine audio segments
        let combinedAudio = combineAudioSegments(audioSegments)

        // Save to file
        let outputURL = try saveAudioToFile(combinedAudio)

        await MainActor.run { progress = 1.0 }
        onProgress?(1.0)

        return outputURL
    }

    private func generateSpeech(text: String, voiceId: String) async throws -> Data {
        let url = URL(string: "\(baseURL)/text-to-speech/\(voiceId)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "xi-api-key")
        request.setValue("audio/mpeg", forHTTPHeaderField: "Accept")

        let ttsRequest = TTSRequest(
            text: text,
            model_id: "eleven_monolingual_v1",
            voice_settings: TTSRequest.VoiceSettings(
                stability: 0.75,
                similarity_boost: 0.75,
                style: 0.5,
                use_speaker_boost: true
            )
        )

        request.httpBody = try JSONEncoder().encode(ttsRequest)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw ElevenLabsError.generationFailed
        }

        return data
    }

    // MARK: - Script Processing

    private struct ProcessedScript {
        enum Segment {
            case text(String)
            case pause(Double)
        }
        var segments: [Segment]
    }

    private func processMeditationScript(_ script: String) -> ProcessedScript {
        var segments: [ProcessedScript.Segment] = []
        var remainingScript = script

        // Pattern for pause markers like [PAUSE 3s] or [PAUSE 5s]
        let pausePattern = #"\[PAUSE\s+(\d+)s?\]"#
        let regex = try! NSRegularExpression(pattern: pausePattern, options: .caseInsensitive)

        while let match = regex.firstMatch(
            in: remainingScript,
            options: [],
            range: NSRange(remainingScript.startIndex..., in: remainingScript)
        ) {
            // Get text before pause
            if let textRange = Range(NSRange(location: 0, length: match.range.location), in: remainingScript) {
                let text = String(remainingScript[textRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    segments.append(.text(text))
                }
            }

            // Get pause duration
            if let durationRange = Range(match.range(at: 1), in: remainingScript) {
                let durationString = String(remainingScript[durationRange])
                if let duration = Double(durationString) {
                    segments.append(.pause(duration))
                }
            }

            // Move past the match
            if let matchRange = Range(match.range, in: remainingScript) {
                remainingScript = String(remainingScript[matchRange.upperBound...])
            }
        }

        // Add any remaining text
        let finalText = remainingScript.trimmingCharacters(in: .whitespacesAndNewlines)
        if !finalText.isEmpty {
            segments.append(.text(finalText))
        }

        return ProcessedScript(segments: segments)
    }

    // MARK: - Audio Processing

    private func generateSilence(seconds: Double) -> Data {
        // Generate silent audio data (MP3 format approximation)
        // In production, this would generate actual silent audio frames
        let sampleRate = 44100
        let samplesNeeded = Int(Double(sampleRate) * seconds)
        var silentData = Data(count: samplesNeeded * 2) // 16-bit audio
        silentData.withUnsafeMutableBytes { buffer in
            buffer.initializeMemory(as: UInt8.self, repeating: 0)
        }
        return silentData
    }

    private func combineAudioSegments(_ segments: [Data]) -> Data {
        var combined = Data()
        for segment in segments {
            combined.append(segment)
        }
        return combined
    }

    private func saveAudioToFile(_ audioData: Data) throws -> URL {
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let meditationsURL = documentsURL.appendingPathComponent("Meditations", isDirectory: true)

        try FileManager.default.createDirectory(at: meditationsURL, withIntermediateDirectories: true)

        let fileName = "meditation_\(UUID().uuidString).mp3"
        let fileURL = meditationsURL.appendingPathComponent(fileName)

        try audioData.write(to: fileURL)

        return fileURL
    }

    // MARK: - Voice Information

    func getAvailableVoices() async throws -> [VoiceInfo] {
        let url = URL(string: "\(baseURL)/voices")!
        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "xi-api-key")

        let (data, _) = try await URLSession.shared.data(for: request)

        struct VoicesResponse: Codable {
            let voices: [VoiceInfo]
        }

        let response = try JSONDecoder().decode(VoicesResponse.self, from: data)
        return response.voices
    }
}

// MARK: - Models

struct VoiceInfo: Codable, Identifiable {
    let voice_id: String
    let name: String
    let category: String?
    let description: String?
    let preview_url: String?

    var id: String { voice_id }
}

// MARK: - Errors

enum ElevenLabsError: Error, LocalizedError {
    case generationFailed
    case invalidVoice
    case quotaExceeded
    case networkError

    var errorDescription: String? {
        switch self {
        case .generationFailed:
            return "Failed to generate meditation audio"
        case .invalidVoice:
            return "Selected voice is not available"
        case .quotaExceeded:
            return "Audio generation quota exceeded"
        case .networkError:
            return "Network connection error"
        }
    }
}

// MARK: - Audio Mixer for Ambient Sounds

final class AmbientAudioMixer {
    static let shared = AmbientAudioMixer()

    private var meditationPlayer: AVAudioPlayer?
    private var ambientPlayer: AVAudioPlayer?
    private var isPlaying = false

    private init() {
        setupAudioSession()
    }

    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .default,
                options: [.mixWithOthers, .duckOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }

    /// Play meditation with ambient background
    func playMeditation(
        meditationURL: URL,
        ambientSound: AmbientSoundType,
        meditationVolume: Float = 1.0,
        ambientVolume: Float = 0.3
    ) throws {
        // Stop any existing playback
        stop()

        // Setup meditation audio
        meditationPlayer = try AVAudioPlayer(contentsOf: meditationURL)
        meditationPlayer?.volume = meditationVolume
        meditationPlayer?.prepareToPlay()

        // Setup ambient audio if not silence
        if ambientSound != .silence {
            if let ambientURL = getAmbientSoundURL(for: ambientSound) {
                ambientPlayer = try AVAudioPlayer(contentsOf: ambientURL)
                ambientPlayer?.volume = ambientVolume
                ambientPlayer?.numberOfLoops = -1 // Loop indefinitely
                ambientPlayer?.prepareToPlay()
            }
        }

        // Start playback
        meditationPlayer?.play()
        ambientPlayer?.play()
        isPlaying = true
    }

    func pause() {
        meditationPlayer?.pause()
        ambientPlayer?.pause()
        isPlaying = false
    }

    func resume() {
        meditationPlayer?.play()
        ambientPlayer?.play()
        isPlaying = true
    }

    func stop() {
        meditationPlayer?.stop()
        ambientPlayer?.stop()
        meditationPlayer = nil
        ambientPlayer = nil
        isPlaying = false
    }

    func setMeditationVolume(_ volume: Float) {
        meditationPlayer?.volume = volume
    }

    func setAmbientVolume(_ volume: Float) {
        ambientPlayer?.volume = volume
    }

    var currentTime: TimeInterval {
        meditationPlayer?.currentTime ?? 0
    }

    var duration: TimeInterval {
        meditationPlayer?.duration ?? 0
    }

    var isCurrentlyPlaying: Bool {
        isPlaying
    }

    func seek(to time: TimeInterval) {
        meditationPlayer?.currentTime = time
    }

    private func getAmbientSoundURL(for soundType: AmbientSoundType) -> URL? {
        // In production, these would be actual audio files in the app bundle
        // For now, return nil as placeholder
        Bundle.main.url(forResource: soundType.rawValue.lowercased(), withExtension: "mp3")
    }
}
