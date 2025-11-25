import SwiftUI
import SwiftData

struct JournalListView: View {
    let entries: [JournalEntry]
    @Binding var selectedEntry: JournalEntry?
    @Binding var searchText: String
    let onNew: () -> Void
    let onDelete: (JournalEntry) -> Void

    @State private var filterMood: String?
    @State private var showFavoritesOnly = false

    var filteredByMoodAndFavorites: [JournalEntry] {
        entries.filter { entry in
            let moodMatch = filterMood == nil || entry.mood == filterMood
            let favoriteMatch = !showFavoritesOnly || entry.isFavorite
            return moodMatch && favoriteMatch
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            List(selection: $selectedEntry) {
                ForEach(filteredByMoodAndFavorites) { entry in
                    NavigationLink(value: entry) {
                        JournalRowView(entry: entry)
                    }
                    .tag(entry)
                }
                .onDelete(perform: delete)
            }
            #if os(macOS)
            .listStyle(.sidebar)
            #else
            .listStyle(.insetGrouped)
            #endif
        }
        .searchable(text: $searchText, prompt: "Search entries")
        .toolbar {
            ToolbarItemGroup {
                Menu {
                    Picker("Filter by Mood", selection: $filterMood) {
                        Text("All Moods").tag(String?.none)
                        Divider()
                        ForEach(Array(JournalEntry.moodEmoji.keys.sorted()), id: \.self) { mood in
                            HStack {
                                Text(JournalEntry.moodEmoji[mood] ?? "")
                                Text(mood.capitalized)
                            }
                            .tag(String?.some(mood))
                        }
                    }

                    Toggle(isOn: $showFavoritesOnly) {
                        Label("Favorites Only", systemImage: "star.fill")
                    }
                } label: {
                    Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
                }

                Button {
                    selectedEntry = nil
                    onNew()
                } label: {
                    Label("New Entry", systemImage: "square.and.pencil")
                }
            }
        }
        .navigationTitle("Journal Entries")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let entry = filteredByMoodAndFavorites[index]
            onDelete(entry)
        }
    }
}

struct JournalRowView: View {
    let entry: JournalEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                if entry.isFavorite {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                        .font(.caption)
                }

                Text(entry.title.isEmpty ? "Untitled Entry" : entry.title)
                    .font(.headline)
                    .lineLimit(1)

                Spacer()

                if let emoji = JournalEntry.moodEmoji[entry.mood] {
                    Text(emoji)
                        .font(.caption)
                }
            }

            Text(entry.preview)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            HStack {
                Text(entry.formattedDate)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)

                if !entry.tags.isEmpty {
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(entry.tags.prefix(3), id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.accentColor.opacity(0.2))
                                .cornerRadius(4)
                        }
                        if entry.tags.count > 3 {
                            Text("+\(entry.tags.count - 3)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
