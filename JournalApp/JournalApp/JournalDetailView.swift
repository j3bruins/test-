import SwiftUI
import SwiftData

struct JournalDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var entry: JournalEntry
    var onEdit: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(entry.title.isEmpty ? "Untitled Entry" : entry.title)
                                .font(.title)
                                .fontWeight(.bold)

                            if entry.isFavorite {
                                Image(systemName: "star.fill")
                                    .foregroundStyle(.yellow)
                            }
                        }

                        HStack(spacing: 12) {
                            if let emoji = JournalEntry.moodEmoji[entry.mood] {
                                HStack(spacing: 4) {
                                    Text(emoji)
                                    Text(entry.mood.capitalized)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Text("•")
                                .foregroundStyle(.secondary)

                            Text(entry.formattedDate)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()
                }

                if !entry.tags.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(entry.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.accentColor.opacity(0.2))
                                .cornerRadius(8)
                        }
                    }
                }

                Divider()

                Text(entry.content)
                    .font(.body)
                    .lineSpacing(4)
                    .textSelection(.enabled)

                Spacer()
            }
            .padding()
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    toggleFavorite()
                } label: {
                    Label("Favorite", systemImage: entry.isFavorite ? "star.fill" : "star")
                }

                Button {
                    onEdit()
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 400)
        #endif
    }

    private func toggleFavorite() {
        withAnimation {
            entry.isFavorite.toggle()
        }
    }
}
