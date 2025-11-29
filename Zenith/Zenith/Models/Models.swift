import Foundation
import SwiftData
import SwiftUI

// MARK: - User Profile

@Model
final class UserProfile {
    var id: UUID
    var name: String
    var email: String
    var goals: [String]
    var emotionBaseline: Double
    var preferredCoachType: CoachType
    var notificationTime: Date
    var preferredVoice: VoicePreference
    var isDarkModeEnabled: Bool
    var isAccessibilityEnabled: Bool
    var mountainHeight: Double
    var totalGrowthSessions: Int
    var milestonesUnlocked: [String]
    var subscriptionStatus: SubscriptionStatus
    var trialStartDate: Date?
    var createdAt: Date
    var updatedAt: Date

    init(
        name: String = "",
        email: String = "",
        goals: [String] = [],
        emotionBaseline: Double = 0.5,
        preferredCoachType: CoachType = .life,
        notificationTime: Date = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date(),
        preferredVoice: VoicePreference = .warm,
        isDarkModeEnabled: Bool = true,
        isAccessibilityEnabled: Bool = false,
        mountainHeight: Double = 0,
        totalGrowthSessions: Int = 0,
        milestonesUnlocked: [String] = [],
        subscriptionStatus: SubscriptionStatus = .trial
    ) {
        self.id = UUID()
        self.name = name
        self.email = email
        self.goals = goals
        self.emotionBaseline = emotionBaseline
        self.preferredCoachType = preferredCoachType
        self.notificationTime = notificationTime
        self.preferredVoice = preferredVoice
        self.isDarkModeEnabled = isDarkModeEnabled
        self.isAccessibilityEnabled = isAccessibilityEnabled
        self.mountainHeight = mountainHeight
        self.totalGrowthSessions = totalGrowthSessions
        self.milestonesUnlocked = milestonesUnlocked
        self.subscriptionStatus = subscriptionStatus
        self.trialStartDate = Date()
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Journal Entry

@Model
final class JournalEntry {
    var id: UUID
    var content: String
    var rawTranscript: String?
    var solutionFocusedSummary: String?
    var extractedThemes: [String]
    var sentimentScore: Double
    var mood: Mood
    var entryType: JournalEntryType
    var isEncrypted: Bool
    var encryptedData: Data?
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify, inverse: \KnowledgeNode.relatedJournalEntries)
    var knowledgeNodes: [KnowledgeNode]?

    init(
        content: String,
        rawTranscript: String? = nil,
        solutionFocusedSummary: String? = nil,
        extractedThemes: [String] = [],
        sentimentScore: Double = 0.5,
        mood: Mood = .neutral,
        entryType: JournalEntryType = .text
    ) {
        self.id = UUID()
        self.content = content
        self.rawTranscript = rawTranscript
        self.solutionFocusedSummary = solutionFocusedSummary
        self.extractedThemes = extractedThemes
        self.sentimentScore = sentimentScore
        self.mood = mood
        self.entryType = entryType
        self.isEncrypted = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }

    var preview: String {
        String(content.prefix(100)) + (content.count > 100 ? "..." : "")
    }
}

// MARK: - Coach Session

@Model
final class CoachSession {
    var id: UUID
    var coachType: CoachType
    var sessionType: SessionType
    var messages: [ChatMessage]
    var transcript: String?
    var summary: String?
    var topic: String?
    var insight: String?
    var nextStep: String?
    var isCompleted: Bool
    var duration: TimeInterval
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .nullify, inverse: \KnowledgeNode.relatedCoachSessions)
    var knowledgeNodes: [KnowledgeNode]?

    init(
        coachType: CoachType = .life,
        sessionType: SessionType = .text
    ) {
        self.id = UUID()
        self.coachType = coachType
        self.sessionType = sessionType
        self.messages = []
        self.isCompleted = false
        self.duration = 0
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Meditation

@Model
final class Meditation {
    var id: UUID
    var title: String
    var meditationDescription: String
    var duration: TimeInterval
    var voiceType: VoicePreference
    var ambientSoundType: AmbientSoundType
    var script: String?
    var audioURL: String?
    var customPrompt: String?
    var category: MeditationCategory
    var isCustomGenerated: Bool
    var isSaved: Bool
    var completionRate: Double
    var userRating: Int?
    var timesPlayed: Int
    var createdAt: Date
    var updatedAt: Date

    init(
        title: String,
        description: String = "",
        duration: TimeInterval = 300,
        voiceType: VoicePreference = .warm,
        ambientSoundType: AmbientSoundType = .rain,
        category: MeditationCategory = .stress,
        isCustomGenerated: Bool = false
    ) {
        self.id = UUID()
        self.title = title
        self.meditationDescription = description
        self.duration = duration
        self.voiceType = voiceType
        self.ambientSoundType = ambientSoundType
        self.category = category
        self.isCustomGenerated = isCustomGenerated
        self.isSaved = false
        self.completionRate = 0
        self.timesPlayed = 0
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - Challenge

@Model
final class Challenge {
    var id: UUID
    var title: String
    var challengeDescription: String
    var durationDays: Int
    var currentDay: Int
    var category: ChallengeCategory
    var dailyTasks: [DailyTask]
    var companionMeditations: [String]
    var journalPrompts: [String]
    var isCompleted: Bool
    var isAIGenerated: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        title: String,
        description: String,
        durationDays: Int = 5,
        category: ChallengeCategory = .general
    ) {
        self.id = UUID()
        self.title = title
        self.challengeDescription = description
        self.durationDays = durationDays
        self.currentDay = 0
        self.category = category
        self.dailyTasks = []
        self.companionMeditations = []
        self.journalPrompts = []
        self.isCompleted = false
        self.isAIGenerated = false
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var progressPercentage: Double {
        guard durationDays > 0 else { return 0 }
        return Double(currentDay) / Double(durationDays)
    }
}

// MARK: - Knowledge Node (Personal Knowledge Graph)

@Model
final class KnowledgeNode {
    var id: UUID
    var nodeType: KnowledgeNodeType
    var theme: String
    var content: String
    var sentimentScore: Double
    var frequency: Int
    var relatedNodeIds: [String]
    var createdAt: Date
    var updatedAt: Date

    var relatedJournalEntries: [JournalEntry]?
    var relatedCoachSessions: [CoachSession]?

    init(
        nodeType: KnowledgeNodeType,
        theme: String,
        content: String = "",
        sentimentScore: Double = 0.5
    ) {
        self.id = UUID()
        self.nodeType = nodeType
        self.theme = theme
        self.content = content
        self.sentimentScore = sentimentScore
        self.frequency = 1
        self.relatedNodeIds = []
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Insight Report

@Model
final class InsightReport {
    var id: UUID
    var reportType: ReportType
    var periodStart: Date
    var periodEnd: Date
    var summary: String
    var keyThemes: [String]
    var moodTrend: [Double]
    var breakthroughs: [String]
    var recommendations: [String]
    var growthSessionsCount: Int
    var mountainClimbed: Double
    var createdAt: Date

    init(
        reportType: ReportType,
        periodStart: Date,
        periodEnd: Date
    ) {
        self.id = UUID()
        self.reportType = reportType
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.summary = ""
        self.keyThemes = []
        self.moodTrend = []
        self.breakthroughs = []
        self.recommendations = []
        self.growthSessionsCount = 0
        self.mountainClimbed = 0
        self.createdAt = Date()
    }
}

// MARK: - Chat Message

struct ChatMessage: Codable, Identifiable, Hashable {
    var id: UUID
    var role: MessageRole
    var content: String
    var timestamp: Date

    init(role: MessageRole, content: String) {
        self.id = UUID()
        self.role = role
        self.content = content
        self.timestamp = Date()
    }
}

// MARK: - Daily Task

struct DailyTask: Codable, Identifiable, Hashable {
    var id: UUID
    var day: Int
    var title: String
    var taskDescription: String
    var isCompleted: Bool
    var taskType: TaskType

    init(day: Int, title: String, description: String, taskType: TaskType = .action) {
        self.id = UUID()
        self.day = day
        self.title = title
        self.taskDescription = description
        self.isCompleted = false
        self.taskType = taskType
    }
}

// MARK: - Enums

enum CoachType: String, Codable, CaseIterable, Identifiable {
    case life = "Life Coach"
    case career = "Career Coach"
    case wellness = "Wellness Coach"
    case financial = "Financial Coach"
    case relationship = "Relationship Coach"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .life: return "heart.fill"
        case .career: return "briefcase.fill"
        case .wellness: return "leaf.fill"
        case .financial: return "dollarsign.circle.fill"
        case .relationship: return "person.2.fill"
        }
    }

    var description: String {
        switch self {
        case .life: return "General growth, clarity, big picture"
        case .career: return "Work, professional development, leadership"
        case .wellness: return "Fitness, nutrition, energy, habits"
        case .financial: return "Money, budgeting, financial anxiety"
        case .relationship: return "Family, partnerships, communication"
        }
    }

    var tone: String {
        switch self {
        case .life: return "Warm, encouraging, reflective"
        case .career: return "Strategic, confident, action-oriented"
        case .wellness: return "Energizing, supportive, practical"
        case .financial: return "Calm, non-judgmental, structured"
        case .relationship: return "Empathetic, thoughtful, balanced"
        }
    }

    var color: Color {
        switch self {
        case .life: return .purple
        case .career: return .blue
        case .wellness: return .green
        case .financial: return .orange
        case .relationship: return .pink
        }
    }
}

enum CoachingStyle: String, Codable, CaseIterable, Identifiable {
    case reflective = "Reflective"
    case advisory = "Advisory"
    case straightforward = "Straightforward"

    var id: String { rawValue }

    var description: String {
        switch self {
        case .reflective: return "Socratic, non-directive coaching"
        case .advisory: return "Advice and consultation based"
        case .straightforward: return "Hard-lined expert driven advice"
        }
    }

    var icon: String {
        switch self {
        case .reflective: return "bubble.left.and.bubble.right"
        case .advisory: return "lightbulb"
        case .straightforward: return "arrow.right.circle"
        }
    }
}

enum SessionType: String, Codable {
    case text
    case voice
}

enum JournalEntryType: String, Codable, CaseIterable {
    case text = "Text"
    case voice = "Voice Note"
    case aiChat = "AI Conversation"
    case prompt = "Guided Prompt"
}

enum Mood: String, Codable, CaseIterable, Identifiable {
    case joyful = "Joyful"
    case calm = "Calm"
    case grateful = "Grateful"
    case hopeful = "Hopeful"
    case neutral = "Neutral"
    case anxious = "Anxious"
    case stressed = "Stressed"
    case sad = "Sad"
    case frustrated = "Frustrated"
    case overwhelmed = "Overwhelmed"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .joyful: return "😊"
        case .calm: return "😌"
        case .grateful: return "🙏"
        case .hopeful: return "✨"
        case .neutral: return "😐"
        case .anxious: return "😰"
        case .stressed: return "😓"
        case .sad: return "😢"
        case .frustrated: return "😤"
        case .overwhelmed: return "😵"
        }
    }

    var color: Color {
        switch self {
        case .joyful: return .yellow
        case .calm: return .blue
        case .grateful: return .purple
        case .hopeful: return .cyan
        case .neutral: return .gray
        case .anxious: return .orange
        case .stressed: return .red
        case .sad: return .indigo
        case .frustrated: return .pink
        case .overwhelmed: return .brown
        }
    }
}

enum MeditationCategory: String, Codable, CaseIterable, Identifiable {
    case stress = "Stress Relief"
    case sleep = "Sleep"
    case focus = "Focus"
    case anxiety = "Anxiety"
    case selfCompassion = "Self-Compassion"
    case gratitude = "Gratitude"
    case morningRoutine = "Morning Routine"
    case breathwork = "Breathwork"
    case bodyRelaxation = "Body Relaxation"
    case custom = "Custom"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .stress: return "wind"
        case .sleep: return "moon.stars.fill"
        case .focus: return "scope"
        case .anxiety: return "heart.circle"
        case .selfCompassion: return "heart.fill"
        case .gratitude: return "sun.max.fill"
        case .morningRoutine: return "sunrise.fill"
        case .breathwork: return "lungs.fill"
        case .bodyRelaxation: return "figure.mind.and.body"
        case .custom: return "wand.and.stars"
        }
    }
}

enum AmbientSoundType: String, Codable, CaseIterable, Identifiable {
    case rain = "Rain"
    case ocean = "Ocean Waves"
    case forest = "Forest"
    case wind = "Gentle Wind"
    case river = "River Stream"
    case fireplace = "Fireplace"
    case singingBowls = "Singing Bowls"
    case softPiano = "Soft Piano"
    case binauralFocus = "Binaural Focus"
    case binauralRelax = "Binaural Relaxation"
    case binauralSleep = "Binaural Sleep"
    case silence = "Silence"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .rain: return "cloud.rain.fill"
        case .ocean: return "water.waves"
        case .forest: return "leaf.fill"
        case .wind: return "wind"
        case .river: return "drop.fill"
        case .fireplace: return "flame.fill"
        case .singingBowls: return "bell.fill"
        case .softPiano: return "pianokeys"
        case .binauralFocus: return "brain.head.profile"
        case .binauralRelax: return "sparkles"
        case .binauralSleep: return "moon.zzz.fill"
        case .silence: return "speaker.slash.fill"
        }
    }
}

enum VoicePreference: String, Codable, CaseIterable, Identifiable {
    case warm = "Warm & Gentle"
    case calm = "Calm & Steady"
    case energetic = "Energetic & Uplifting"
    case deep = "Deep & Grounding"

    var id: String { rawValue }
}

enum ChallengeCategory: String, Codable, CaseIterable, Identifiable {
    case general = "General Growth"
    case anxiety = "Anxiety Management"
    case workConflict = "Work Conflict"
    case relationship = "Relationship"
    case selfEsteem = "Self-Esteem"
    case productivity = "Productivity"
    case mindfulness = "Mindfulness"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .general: return "star.fill"
        case .anxiety: return "heart.circle"
        case .workConflict: return "briefcase"
        case .relationship: return "person.2"
        case .selfEsteem: return "sparkles"
        case .productivity: return "bolt.fill"
        case .mindfulness: return "brain.head.profile"
        }
    }
}

enum TaskType: String, Codable {
    case meditation
    case journal
    case action
    case reflection
}

enum KnowledgeNodeType: String, Codable {
    case theme
    case emotion
    case goal
    case breakthrough
    case pattern
    case relationship
}

enum MessageRole: String, Codable {
    case user
    case assistant
    case system
}

enum SubscriptionStatus: String, Codable {
    case trial
    case monthly
    case annual
    case expired
    case cancelled

    var isActive: Bool {
        switch self {
        case .trial, .monthly, .annual:
            return true
        case .expired, .cancelled:
            return false
        }
    }
}

enum ReportType: String, Codable {
    case daily
    case weekly
    case monthly
}

// MARK: - Milestone

struct Milestone: Identifiable, Hashable {
    var id: String { name }
    var name: String
    var heightRequired: Double
    var description: String
    var icon: String
    var isUnlocked: Bool

    static let allMilestones: [Milestone] = [
        Milestone(name: "First Steps", heightRequired: 0, description: "Begin your journey", icon: "figure.walk", isUnlocked: true),
        Milestone(name: "Base Camp", heightRequired: 100, description: "Complete 5 growth sessions", icon: "tent.fill", isUnlocked: false),
        Milestone(name: "Forest Trail", heightRequired: 300, description: "Unlock deeper insights", icon: "tree.fill", isUnlocked: false),
        Milestone(name: "Mountain Meadow", heightRequired: 500, description: "Find your calm", icon: "leaf.fill", isUnlocked: false),
        Milestone(name: "Cloud Pass", heightRequired: 800, description: "Rise above challenges", icon: "cloud.fill", isUnlocked: false),
        Milestone(name: "Summit View", heightRequired: 1200, description: "Gain clarity", icon: "eye.fill", isUnlocked: false),
        Milestone(name: "Peak Climber", heightRequired: 2000, description: "Master your journey", icon: "mountain.2.fill", isUnlocked: false),
        Milestone(name: "Zenith", heightRequired: 3000, description: "Achieve inner peace", icon: "sun.max.fill", isUnlocked: false)
    ]
}

// MARK: - Onboarding

struct OnboardingQuestion: Identifiable {
    var id: Int { step }
    var step: Int
    var title: String
    var subtitle: String
    var options: [OnboardingOption]?
    var isTextInput: Bool
    var placeholder: String?
}

struct OnboardingOption: Identifiable, Hashable {
    var id: String { title }
    var title: String
    var icon: String
    var isSelected: Bool
}

// MARK: - App State

@Observable
class AppState {
    var isOnboardingComplete: Bool = false
    var selectedTab: Tab = .home
    var showPaywall: Bool = false
    var currentUser: UserProfile?

    enum Tab: Hashable {
        case home
        case journal
        case coach
        case meditate
        case progress
    }
}
