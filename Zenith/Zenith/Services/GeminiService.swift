import Foundation

/// Service for interacting with Google Gemini API
/// Handles all AI-powered features including coaching, journaling, and meditation generation
final class GeminiService: ObservableObject {
    static let shared = GeminiService()

    private let baseURL = "https://generativelanguage.googleapis.com/v1beta/models"
    private var apiKey: String {
        // In production, this should be retrieved from secure storage or environment
        ProcessInfo.processInfo.environment["GEMINI_API_KEY"] ?? ""
    }

    @Published var isLoading = false
    @Published var lastError: String?

    private init() {}

    // MARK: - Chat Completion

    struct ChatRequest: Codable {
        let contents: [Content]
        let generationConfig: GenerationConfig?
        let safetySettings: [SafetySetting]?

        struct Content: Codable {
            let role: String
            let parts: [Part]
        }

        struct Part: Codable {
            let text: String
        }

        struct GenerationConfig: Codable {
            let temperature: Double?
            let topP: Double?
            let topK: Int?
            let maxOutputTokens: Int?
        }

        struct SafetySetting: Codable {
            let category: String
            let threshold: String
        }
    }

    struct ChatResponse: Codable {
        let candidates: [Candidate]?
        let error: APIError?

        struct Candidate: Codable {
            let content: Content?
            let finishReason: String?
        }

        struct Content: Codable {
            let parts: [Part]?
            let role: String?
        }

        struct Part: Codable {
            let text: String?
        }

        struct APIError: Codable {
            let code: Int?
            let message: String?
            let status: String?
        }
    }

    // MARK: - Journal Analysis

    /// Analyze journal entry for themes, sentiment, and insights
    func analyzeJournalEntry(_ content: String, userContext: String = "") async throws -> JournalAnalysis {
        let systemPrompt = """
        You are a compassionate wellness companion analyzing a journal entry.
        Your role is to:
        1. Identify key emotional themes and patterns
        2. Assess overall sentiment (0.0 = very negative, 1.0 = very positive)
        3. Create a solution-focused summary using CBT principles
        4. Suggest personalized insights
        5. Detect any crisis language that needs immediate attention

        User Context: \(userContext)

        Respond in JSON format:
        {
            "themes": ["theme1", "theme2"],
            "sentimentScore": 0.6,
            "solutionSummary": "Brief CBT-based insight",
            "insights": ["insight1", "insight2"],
            "mood": "calm",
            "isCrisisDetected": false,
            "suggestedActions": ["action1", "action2"]
        }
        """

        let response = try await sendMessage(
            userMessage: content,
            systemPrompt: systemPrompt,
            temperature: 0.3
        )

        return try parseJournalAnalysis(response)
    }

    /// Generate personalized journal prompts
    func generateJournalPrompts(basedOn context: String, count: Int = 3) async throws -> [String] {
        let prompt = """
        Based on the user's recent context and history, generate \(count) thoughtful,
        personalized journal prompts. Make them specific, not generic.

        Context: \(context)

        Return as JSON array: ["prompt1", "prompt2", "prompt3"]
        """

        let response = try await sendMessage(
            userMessage: prompt,
            systemPrompt: "You are a mindful journaling guide. Generate prompts that encourage self-reflection and growth.",
            temperature: 0.7
        )

        return try parseStringArray(response)
    }

    // MARK: - Coaching

    /// Get coaching response based on coach type and style
    func getCoachingResponse(
        message: String,
        coachType: CoachType,
        style: CoachingStyle,
        conversationHistory: [ChatMessage],
        userContext: String = ""
    ) async throws -> String {
        let systemPrompt = buildCoachingSystemPrompt(
            coachType: coachType,
            style: style,
            userContext: userContext
        )

        var messages: [(role: String, content: String)] = []

        // Add conversation history
        for msg in conversationHistory.suffix(10) { // Keep last 10 messages for context
            messages.append((
                role: msg.role == .user ? "user" : "model",
                content: msg.content
            ))
        }

        // Add current message
        messages.append((role: "user", content: message))

        return try await sendConversation(messages: messages, systemPrompt: systemPrompt)
    }

    private func buildCoachingSystemPrompt(
        coachType: CoachType,
        style: CoachingStyle,
        userContext: String
    ) -> String {
        let basePrompt = """
        You are a professional \(coachType.rawValue) with expertise in \(coachType.description).
        Your communication style is: \(coachType.tone)

        Coaching Approach: \(style.description)

        Guidelines:
        - Keep responses concise (2-3 paragraphs max)
        - Be warm and encouraging, not clinical
        - Reference past context when relevant: \(userContext)
        - Ask one clarifying question if needed
        - Offer one actionable next step when appropriate
        - Never diagnose or provide medical advice
        - If crisis language is detected, provide crisis resources immediately

        """

        switch style {
        case .reflective:
            return basePrompt + """
            Use Socratic questioning to help the user discover insights themselves.
            Ask open-ended questions that encourage self-reflection.
            Avoid giving direct advice unless explicitly asked.
            """
        case .advisory:
            return basePrompt + """
            Offer balanced advice and consultation.
            Provide options and let the user choose.
            Share relevant strategies and frameworks.
            """
        case .straightforward:
            return basePrompt + """
            Give clear, direct, expert-driven advice.
            Be concise and action-oriented.
            Provide specific recommendations.
            """
        }
    }

    // MARK: - Meditation Generation

    /// Generate custom meditation script
    func generateMeditationScript(
        prompt: String,
        duration: TimeInterval,
        category: MeditationCategory,
        userContext: String = ""
    ) async throws -> MeditationScript {
        let durationMinutes = Int(duration / 60)

        let systemPrompt = """
        You are a meditation guide creating a personalized \(durationMinutes)-minute meditation.
        Category: \(category.rawValue)

        User's Request: \(prompt)
        User Context: \(userContext)

        Create a meditation script that:
        1. Has a gentle, calming opening
        2. Includes breathing exercises
        3. Addresses the user's specific needs
        4. Has appropriate pacing (marked with [PAUSE 3s], [PAUSE 5s], etc.)
        5. Ends with a gentle return to awareness

        Respond in JSON:
        {
            "title": "Meditation title",
            "description": "Brief description",
            "script": "Full meditation script with pause markers",
            "recommendedAmbient": "rain|ocean|forest|silence",
            "affirmations": ["affirmation1", "affirmation2"]
        }
        """

        let response = try await sendMessage(
            userMessage: "Create the meditation",
            systemPrompt: systemPrompt,
            temperature: 0.6
        )

        return try parseMeditationScript(response)
    }

    // MARK: - Challenge Generation

    /// Generate personalized challenge
    func generateChallenge(
        topic: String,
        duration: Int,
        userContext: String = ""
    ) async throws -> ChallengeContent {
        let systemPrompt = """
        Create a \(duration)-day personalized challenge for: \(topic)

        User Context: \(userContext)

        The challenge should:
        1. Have clear, achievable daily tasks
        2. Include companion meditation themes
        3. Include relevant journal prompts
        4. Build progressively in difficulty
        5. Feel supportive, not overwhelming

        Respond in JSON:
        {
            "title": "Challenge title",
            "description": "Brief description",
            "dailyTasks": [
                {
                    "day": 1,
                    "title": "Task title",
                    "description": "What to do",
                    "taskType": "action|meditation|journal|reflection"
                }
            ],
            "meditationThemes": ["theme1", "theme2"],
            "journalPrompts": ["prompt1", "prompt2"]
        }
        """

        let response = try await sendMessage(
            userMessage: "Create the challenge",
            systemPrompt: systemPrompt,
            temperature: 0.5
        )

        return try parseChallengeContent(response)
    }

    // MARK: - Insights Generation

    /// Generate weekly insight report
    func generateInsightReport(
        journalEntries: [String],
        coachSessions: [String],
        meditationsCompleted: Int,
        period: String
    ) async throws -> InsightContent {
        let systemPrompt = """
        Analyze the user's \(period) activity and generate insights:

        Journal Entries: \(journalEntries.joined(separator: "\n---\n"))

        Coach Sessions: \(coachSessions.joined(separator: "\n---\n"))

        Meditations Completed: \(meditationsCompleted)

        Generate a supportive, encouraging insight report that:
        1. Identifies key themes and patterns
        2. Celebrates progress and breakthroughs
        3. Offers personalized recommendations
        4. Uses positive, growth-oriented language

        Respond in JSON:
        {
            "summary": "Overall summary",
            "keyThemes": ["theme1", "theme2"],
            "breakthroughs": ["breakthrough1"],
            "moodTrend": "improving|stable|challenging",
            "recommendations": ["recommendation1", "recommendation2"],
            "encouragement": "Personalized encouragement message"
        }
        """

        let response = try await sendMessage(
            userMessage: "Generate the insight report",
            systemPrompt: systemPrompt,
            temperature: 0.4
        )

        return try parseInsightContent(response)
    }

    // MARK: - API Communication

    private func sendMessage(
        userMessage: String,
        systemPrompt: String,
        temperature: Double = 0.7
    ) async throws -> String {
        let request = ChatRequest(
            contents: [
                ChatRequest.Content(role: "user", parts: [
                    ChatRequest.Part(text: systemPrompt + "\n\n" + userMessage)
                ])
            ],
            generationConfig: ChatRequest.GenerationConfig(
                temperature: temperature,
                topP: 0.95,
                topK: 40,
                maxOutputTokens: 2048
            ),
            safetySettings: [
                ChatRequest.SafetySetting(
                    category: "HARM_CATEGORY_HARASSMENT",
                    threshold: "BLOCK_ONLY_HIGH"
                ),
                ChatRequest.SafetySetting(
                    category: "HARM_CATEGORY_HATE_SPEECH",
                    threshold: "BLOCK_ONLY_HIGH"
                )
            ]
        )

        return try await executeRequest(request)
    }

    private func sendConversation(
        messages: [(role: String, content: String)],
        systemPrompt: String
    ) async throws -> String {
        var contents: [ChatRequest.Content] = []

        // Add system context as first user message
        contents.append(ChatRequest.Content(
            role: "user",
            parts: [ChatRequest.Part(text: systemPrompt)]
        ))
        contents.append(ChatRequest.Content(
            role: "model",
            parts: [ChatRequest.Part(text: "I understand. I'm ready to help.")]
        ))

        // Add conversation history
        for message in messages {
            contents.append(ChatRequest.Content(
                role: message.role,
                parts: [ChatRequest.Part(text: message.content)]
            ))
        }

        let request = ChatRequest(
            contents: contents,
            generationConfig: ChatRequest.GenerationConfig(
                temperature: 0.7,
                topP: 0.95,
                topK: 40,
                maxOutputTokens: 1024
            ),
            safetySettings: nil
        )

        return try await executeRequest(request)
    }

    private func executeRequest(_ request: ChatRequest) async throws -> String {
        await MainActor.run { isLoading = true }
        defer { Task { @MainActor in isLoading = false } }

        let url = URL(string: "\(baseURL)/gemini-1.5-flash:generateContent?key=\(apiKey)")!
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeminiError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let errorResponse = try? JSONDecoder().decode(ChatResponse.self, from: data)
            throw GeminiError.apiError(
                errorResponse?.error?.message ?? "Request failed with status \(httpResponse.statusCode)"
            )
        }

        let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)

        guard let text = chatResponse.candidates?.first?.content?.parts?.first?.text else {
            throw GeminiError.emptyResponse
        }

        return text
    }

    // MARK: - Response Parsing

    private func parseJournalAnalysis(_ response: String) throws -> JournalAnalysis {
        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else {
            throw GeminiError.parsingError
        }
        return try JSONDecoder().decode(JournalAnalysis.self, from: data)
    }

    private func parseStringArray(_ response: String) throws -> [String] {
        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else {
            throw GeminiError.parsingError
        }
        return try JSONDecoder().decode([String].self, from: data)
    }

    private func parseMeditationScript(_ response: String) throws -> MeditationScript {
        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else {
            throw GeminiError.parsingError
        }
        return try JSONDecoder().decode(MeditationScript.self, from: data)
    }

    private func parseChallengeContent(_ response: String) throws -> ChallengeContent {
        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else {
            throw GeminiError.parsingError
        }
        return try JSONDecoder().decode(ChallengeContent.self, from: data)
    }

    private func parseInsightContent(_ response: String) throws -> InsightContent {
        let jsonString = extractJSON(from: response)
        guard let data = jsonString.data(using: .utf8) else {
            throw GeminiError.parsingError
        }
        return try JSONDecoder().decode(InsightContent.self, from: data)
    }

    private func extractJSON(from text: String) -> String {
        // Find JSON object or array in response
        if let start = text.firstIndex(of: "{"),
           let end = text.lastIndex(of: "}") {
            return String(text[start...end])
        }
        if let start = text.firstIndex(of: "["),
           let end = text.lastIndex(of: "]") {
            return String(text[start...end])
        }
        return text
    }
}

// MARK: - Response Models

struct JournalAnalysis: Codable {
    let themes: [String]
    let sentimentScore: Double
    let solutionSummary: String
    let insights: [String]
    let mood: String
    let isCrisisDetected: Bool
    let suggestedActions: [String]
}

struct MeditationScript: Codable {
    let title: String
    let description: String
    let script: String
    let recommendedAmbient: String
    let affirmations: [String]
}

struct ChallengeContent: Codable {
    let title: String
    let description: String
    let dailyTasks: [ChallengeTask]
    let meditationThemes: [String]
    let journalPrompts: [String]

    struct ChallengeTask: Codable {
        let day: Int
        let title: String
        let description: String
        let taskType: String
    }
}

struct InsightContent: Codable {
    let summary: String
    let keyThemes: [String]
    let breakthroughs: [String]
    let moodTrend: String
    let recommendations: [String]
    let encouragement: String
}

// MARK: - Errors

enum GeminiError: Error, LocalizedError {
    case invalidResponse
    case apiError(String)
    case emptyResponse
    case parsingError
    case rateLimited

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid response from AI service"
        case .apiError(let message):
            return "AI service error: \(message)"
        case .emptyResponse:
            return "No response received"
        case .parsingError:
            return "Failed to parse AI response"
        case .rateLimited:
            return "Too many requests. Please wait a moment."
        }
    }
}
