import Foundation
import SwiftData

@Model
final class JournalEntry {
    var id: UUID
    var title: String
    var content: String
    var createdAt: Date
    var updatedAt: Date
    var mood: String
    var tags: [String]
    var isFavorite: Bool

    init(title: String = "", content: String = "", mood: String = "neutral", tags: [String] = [], isFavorite: Bool = false) {
        self.id = UUID()
        self.title = title
        self.content = content
        self.createdAt = Date()
        self.updatedAt = Date()
        self.mood = mood
        self.tags = tags
        self.isFavorite = isFavorite
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }

    var preview: String {
        let maxLength = 100
        if content.count <= maxLength {
            return content
        }
        return String(content.prefix(maxLength)) + "..."
    }

    static var moodEmoji: [String: String] = [
        "happy": "😊",
        "sad": "😢",
        "excited": "🤩",
        "angry": "😠",
        "anxious": "😰",
        "calm": "😌",
        "neutral": "😐",
        "grateful": "🙏",
        "tired": "😴",
        "energetic": "⚡️"
    ]
}
