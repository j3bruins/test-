import Foundation
import SwiftData

/// Personal Knowledge Graph service
/// Manages the user's encrypted knowledge base for personalization
final class KnowledgeGraphService: ObservableObject {
    static let shared = KnowledgeGraphService()

    private let encryption = EncryptionService.shared
    private let gemini = GeminiService.shared

    @Published var isProcessing = false
    @Published var lastUpdated: Date?

    private init() {}

    // MARK: - Entry Processing

    /// Process and add a journal entry to the knowledge graph
    func processJournalEntry(
        _ entry: JournalEntry,
        modelContext: ModelContext
    ) async throws {
        await MainActor.run { isProcessing = true }
        defer { Task { @MainActor in isProcessing = false } }

        // Analyze entry with Gemini
        let analysis = try await gemini.analyzeJournalEntry(entry.content)

        // Update entry with analysis results
        await MainActor.run {
            entry.extractedThemes = analysis.themes
            entry.sentimentScore = analysis.sentimentScore
            entry.solutionFocusedSummary = analysis.solutionSummary

            if let moodValue = Mood.allCases.first(where: { $0.rawValue.lowercased() == analysis.mood.lowercased() }) {
                entry.mood = moodValue
            }
        }

        // Create or update knowledge nodes for themes
        for theme in analysis.themes {
            try await updateKnowledgeNode(
                theme: theme,
                nodeType: .theme,
                relatedEntry: entry,
                sentimentScore: analysis.sentimentScore,
                modelContext: modelContext
            )
        }

        // Check for crisis and handle
        if analysis.isCrisisDetected {
            await handleCrisisDetection(entry: entry)
        }

        await MainActor.run {
            lastUpdated = Date()
            try? modelContext.save()
        }
    }

    /// Process a coaching session
    func processCoachSession(
        _ session: CoachSession,
        modelContext: ModelContext
    ) async throws {
        await MainActor.run { isProcessing = true }
        defer { Task { @MainActor in isProcessing = false } }

        // Combine messages for analysis
        let sessionContent = session.messages
            .map { "\($0.role.rawValue): \($0.content)" }
            .joined(separator: "\n")

        let analysis = try await gemini.analyzeJournalEntry(sessionContent)

        // Update session
        await MainActor.run {
            session.topic = analysis.themes.first ?? "General"
            session.insight = analysis.solutionSummary
            session.summary = analysis.solutionSummary
        }

        // Create knowledge nodes
        for theme in analysis.themes {
            try await updateKnowledgeNode(
                theme: theme,
                nodeType: .theme,
                relatedSession: session,
                sentimentScore: analysis.sentimentScore,
                modelContext: modelContext
            )
        }

        await MainActor.run {
            lastUpdated = Date()
            try? modelContext.save()
        }
    }

    // MARK: - Knowledge Node Management

    private func updateKnowledgeNode(
        theme: String,
        nodeType: KnowledgeNodeType,
        relatedEntry: JournalEntry? = nil,
        relatedSession: CoachSession? = nil,
        sentimentScore: Double,
        modelContext: ModelContext
    ) async throws {
        let normalizedTheme = theme.lowercased().trimmingCharacters(in: .whitespaces)

        // Fetch existing node
        let descriptor = FetchDescriptor<KnowledgeNode>(
            predicate: #Predicate { node in
                node.theme == normalizedTheme && node.nodeType == nodeType
            }
        )

        let existingNodes = try modelContext.fetch(descriptor)

        await MainActor.run {
            if let existingNode = existingNodes.first {
                // Update existing node
                existingNode.frequency += 1
                existingNode.sentimentScore = (existingNode.sentimentScore + sentimentScore) / 2
                existingNode.updatedAt = Date()

                if let entry = relatedEntry {
                    existingNode.relatedJournalEntries?.append(entry)
                }
                if let session = relatedSession {
                    existingNode.relatedCoachSessions?.append(session)
                }
            } else {
                // Create new node
                let newNode = KnowledgeNode(
                    nodeType: nodeType,
                    theme: normalizedTheme,
                    sentimentScore: sentimentScore
                )

                if let entry = relatedEntry {
                    newNode.relatedJournalEntries = [entry]
                }
                if let session = relatedSession {
                    newNode.relatedCoachSessions = [session]
                }

                modelContext.insert(newNode)
            }
        }
    }

    // MARK: - Context Building

    /// Build user context for AI personalization
    func buildUserContext(
        modelContext: ModelContext,
        limit: Int = 10
    ) async throws -> String {
        // Fetch recent themes
        let themeDescriptor = FetchDescriptor<KnowledgeNode>(
            predicate: #Predicate { $0.nodeType == .theme },
            sortBy: [SortDescriptor(\.frequency, order: .reverse)]
        )

        let themes = try modelContext.fetch(themeDescriptor)
        let topThemes = themes.prefix(5).map { $0.theme }

        // Fetch recent journal summaries
        let journalDescriptor = FetchDescriptor<JournalEntry>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entries = try modelContext.fetch(journalDescriptor)
        let recentSummaries = entries.prefix(limit)
            .compactMap { $0.solutionFocusedSummary }

        // Build context string
        var context = ""

        if !topThemes.isEmpty {
            context += "Key themes in user's journey: \(topThemes.joined(separator: ", ")). "
        }

        if !recentSummaries.isEmpty {
            context += "Recent reflections: \(recentSummaries.joined(separator: " | "))"
        }

        return context
    }

    /// Get related content for a topic
    func getRelatedContent(
        for topic: String,
        modelContext: ModelContext
    ) async throws -> RelatedContent {
        let normalizedTopic = topic.lowercased()

        // Find matching knowledge nodes
        let nodeDescriptor = FetchDescriptor<KnowledgeNode>(
            predicate: #Predicate { node in
                node.theme.contains(normalizedTopic)
            }
        )

        let nodes = try modelContext.fetch(nodeDescriptor)

        var relatedEntries: [JournalEntry] = []
        var relatedSessions: [CoachSession] = []

        for node in nodes {
            if let entries = node.relatedJournalEntries {
                relatedEntries.append(contentsOf: entries)
            }
            if let sessions = node.relatedCoachSessions {
                relatedSessions.append(contentsOf: sessions)
            }
        }

        return RelatedContent(
            journalEntries: Array(Set(relatedEntries)).sorted { $0.createdAt > $1.createdAt },
            coachSessions: Array(Set(relatedSessions)).sorted { $0.createdAt > $1.createdAt }
        )
    }

    /// Get suggested coach based on recent activity
    func getSuggestedCoach(modelContext: ModelContext) async throws -> CoachType {
        let themeDescriptor = FetchDescriptor<KnowledgeNode>(
            predicate: #Predicate { $0.nodeType == .theme },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )

        let recentThemes = try modelContext.fetch(themeDescriptor)
        let themes = recentThemes.prefix(5).map { $0.theme.lowercased() }

        // Map themes to coach types
        let workKeywords = ["work", "job", "career", "boss", "promotion", "salary", "office", "professional"]
        let relationshipKeywords = ["relationship", "partner", "spouse", "family", "friend", "communication"]
        let wellnessKeywords = ["health", "fitness", "exercise", "sleep", "energy", "diet", "wellness"]
        let financialKeywords = ["money", "budget", "finance", "debt", "saving", "spending", "financial"]

        var scores: [CoachType: Int] = [:]

        for theme in themes {
            if workKeywords.contains(where: { theme.contains($0) }) {
                scores[.career, default: 0] += 1
            }
            if relationshipKeywords.contains(where: { theme.contains($0) }) {
                scores[.relationship, default: 0] += 1
            }
            if wellnessKeywords.contains(where: { theme.contains($0) }) {
                scores[.wellness, default: 0] += 1
            }
            if financialKeywords.contains(where: { theme.contains($0) }) {
                scores[.financial, default: 0] += 1
            }
        }

        return scores.max(by: { $0.value < $1.value })?.key ?? .life
    }

    // MARK: - Pattern Detection

    /// Detect recurring patterns in user's data
    func detectPatterns(modelContext: ModelContext) async throws -> [Pattern] {
        let nodeDescriptor = FetchDescriptor<KnowledgeNode>(
            sortBy: [SortDescriptor(\.frequency, order: .reverse)]
        )

        let nodes = try modelContext.fetch(nodeDescriptor)
        var patterns: [Pattern] = []

        // High frequency themes
        let frequentThemes = nodes.filter { $0.frequency >= 3 }
        for theme in frequentThemes.prefix(5) {
            patterns.append(Pattern(
                type: .recurring,
                theme: theme.theme,
                frequency: theme.frequency,
                sentiment: theme.sentimentScore,
                description: "This topic appears frequently in your reflections"
            ))
        }

        // Sentiment trends
        let recentNodes = nodes.filter {
            $0.updatedAt > Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        }

        if !recentNodes.isEmpty {
            let avgSentiment = recentNodes.map { $0.sentimentScore }.reduce(0, +) / Double(recentNodes.count)

            if avgSentiment < 0.4 {
                patterns.append(Pattern(
                    type: .sentiment,
                    theme: "Overall mood",
                    frequency: recentNodes.count,
                    sentiment: avgSentiment,
                    description: "Your recent entries show you may be going through a challenging time"
                ))
            } else if avgSentiment > 0.7 {
                patterns.append(Pattern(
                    type: .sentiment,
                    theme: "Overall mood",
                    frequency: recentNodes.count,
                    sentiment: avgSentiment,
                    description: "You've been feeling positive lately!"
                ))
            }
        }

        return patterns
    }

    // MARK: - Crisis Detection

    private func handleCrisisDetection(entry: JournalEntry) async {
        // Log crisis detection (in production, this would trigger appropriate support)
        print("Crisis language detected in entry: \(entry.id)")

        // The app should show crisis resources
        NotificationCenter.default.post(
            name: .crisisDetected,
            object: nil,
            userInfo: ["entryId": entry.id.uuidString]
        )
    }

    // MARK: - Data Export

    /// Export user's knowledge graph as JSON
    func exportData(modelContext: ModelContext) async throws -> Data {
        let journalDescriptor = FetchDescriptor<JournalEntry>()
        let sessionDescriptor = FetchDescriptor<CoachSession>()
        let nodeDescriptor = FetchDescriptor<KnowledgeNode>()

        let entries = try modelContext.fetch(journalDescriptor)
        let sessions = try modelContext.fetch(sessionDescriptor)
        let nodes = try modelContext.fetch(nodeDescriptor)

        let exportData = ExportData(
            exportDate: Date(),
            journalEntries: entries.map { ExportData.ExportedEntry(
                id: $0.id.uuidString,
                content: $0.content,
                mood: $0.mood.rawValue,
                themes: $0.extractedThemes,
                createdAt: $0.createdAt
            )},
            coachSessions: sessions.map { ExportData.ExportedSession(
                id: $0.id.uuidString,
                coachType: $0.coachType.rawValue,
                summary: $0.summary ?? "",
                createdAt: $0.createdAt
            )},
            insights: nodes.map { ExportData.ExportedNode(
                theme: $0.theme,
                type: $0.nodeType.rawValue,
                frequency: $0.frequency
            )}
        )

        return try JSONEncoder().encode(exportData)
    }

    /// Delete all user data
    func deleteAllData(modelContext: ModelContext) async throws {
        // Delete all knowledge nodes
        let nodeDescriptor = FetchDescriptor<KnowledgeNode>()
        let nodes = try modelContext.fetch(nodeDescriptor)
        for node in nodes {
            modelContext.delete(node)
        }

        // Delete all journal entries
        let entryDescriptor = FetchDescriptor<JournalEntry>()
        let entries = try modelContext.fetch(entryDescriptor)
        for entry in entries {
            modelContext.delete(entry)
        }

        // Delete all coach sessions
        let sessionDescriptor = FetchDescriptor<CoachSession>()
        let sessions = try modelContext.fetch(sessionDescriptor)
        for session in sessions {
            modelContext.delete(session)
        }

        // Delete all meditations
        let meditationDescriptor = FetchDescriptor<Meditation>()
        let meditations = try modelContext.fetch(meditationDescriptor)
        for meditation in meditations {
            modelContext.delete(meditation)
        }

        // Delete all challenges
        let challengeDescriptor = FetchDescriptor<Challenge>()
        let challenges = try modelContext.fetch(challengeDescriptor)
        for challenge in challenges {
            modelContext.delete(challenge)
        }

        // Delete encryption keys
        _ = encryption.securelyDeleteAllKeys()

        try modelContext.save()
    }
}

// MARK: - Supporting Types

struct RelatedContent {
    let journalEntries: [JournalEntry]
    let coachSessions: [CoachSession]
}

struct Pattern: Identifiable {
    let id = UUID()
    let type: PatternType
    let theme: String
    let frequency: Int
    let sentiment: Double
    let description: String

    enum PatternType {
        case recurring
        case sentiment
        case breakthrough
        case challenge
    }
}

struct ExportData: Codable {
    let exportDate: Date
    let journalEntries: [ExportedEntry]
    let coachSessions: [ExportedSession]
    let insights: [ExportedNode]

    struct ExportedEntry: Codable {
        let id: String
        let content: String
        let mood: String
        let themes: [String]
        let createdAt: Date
    }

    struct ExportedSession: Codable {
        let id: String
        let coachType: String
        let summary: String
        let createdAt: Date
    }

    struct ExportedNode: Codable {
        let theme: String
        let type: String
        let frequency: Int
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let crisisDetected = Notification.Name("crisisDetected")
}
