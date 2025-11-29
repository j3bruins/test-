import SwiftUI
import SwiftData

struct JournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var entries: [JournalEntry]

    @State private var showNewEntry = false
    @State private var selectedEntryType: JournalEntryType = .text
    @State private var searchText = ""
    @State private var selectedMoodFilter: Mood?

    var filteredEntries: [JournalEntry] {
        var result = entries

        if !searchText.isEmpty {
            result = result.filter {
                $0.content.localizedCaseInsensitiveContains(searchText) ||
                $0.extractedThemes.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }

        if let mood = selectedMoodFilter {
            result = result.filter { $0.mood == mood }
        }

        return result
    }

    var groupedEntries: [(String, [JournalEntry])] {
        let grouped = Dictionary(grouping: filteredEntries) { entry in
            entry.createdAt.relativeDescription
        }

        let order = ["Today", "Yesterday"]
        return grouped.sorted { first, second in
            let firstIndex = order.firstIndex(of: first.key) ?? Int.max
            let secondIndex = order.firstIndex(of: second.key) ?? Int.max
            if firstIndex != secondIndex {
                return firstIndex < secondIndex
            }
            return first.key < second.key
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if entries.isEmpty {
                    EmptyStateView(
                        icon: "book.closed",
                        title: "Start Your Journal",
                        message: "Your journal is a safe space to reflect, process, and grow.",
                        actionTitle: "Write First Entry",
                        action: { showNewEntry = true }
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: Spacing.md) {
                            // Entry type selector
                            entryTypeSelector

                            // Mood filter
                            moodFilterSection

                            // Entries list
                            ForEach(groupedEntries, id: \.0) { date, entries in
                                Section {
                                    ForEach(entries) { entry in
                                        NavigationLink {
                                            JournalEntryView(entry: entry)
                                        } label: {
                                            JournalEntryCard(entry: entry)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                } header: {
                                    Text(date)
                                        .font(.zenithSubheadline)
                                        .fontWeight(.medium)
                                        .foregroundColor(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, Spacing.md)
                                        .padding(.top, Spacing.sm)
                                }
                            }
                        }
                        .padding(.bottom, 100)
                    }
                }

                // Floating action button
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        FloatingActionButton(icon: "plus") {
                            showNewEntry = true
                        }
                        .padding(.trailing, Spacing.lg)
                        .padding(.bottom, Spacing.lg)
                    }
                }
            }
            .navigationTitle("Journal")
            .searchable(text: $searchText, prompt: "Search entries...")
            .sheet(isPresented: $showNewEntry) {
                NewJournalEntrySheet(entryType: $selectedEntryType)
            }
        }
    }

    // MARK: - Entry Type Selector

    private var entryTypeSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(JournalEntryType.allCases, id: \.self) { type in
                    EntryTypeChip(
                        type: type,
                        isSelected: selectedEntryType == type
                    ) {
                        selectedEntryType = type
                        showNewEntry = true
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Mood Filter Section

    private var moodFilterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.xs) {
                // All moods button
                Button {
                    selectedMoodFilter = nil
                } label: {
                    Text("All")
                        .font(.zenithCaption)
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, Spacing.xs)
                        .background(selectedMoodFilter == nil ? Color.calmBlue : Color.zenithSurface)
                        .foregroundColor(selectedMoodFilter == nil ? .white : .primary)
                        .cornerRadius(CornerRadius.circular)
                }

                ForEach(Mood.allCases) { mood in
                    Button {
                        selectedMoodFilter = selectedMoodFilter == mood ? nil : mood
                    } label: {
                        Text(mood.emoji)
                            .padding(Spacing.xs)
                            .background(selectedMoodFilter == mood ? mood.color.opacity(0.3) : Color.zenithSurface)
                            .cornerRadius(CornerRadius.circular)
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
        }
    }
}

// MARK: - Entry Type Chip

struct EntryTypeChip: View {
    let type: JournalEntryType
    let isSelected: Bool
    let action: () -> Void

    var icon: String {
        switch type {
        case .text: return "pencil"
        case .voice: return "mic"
        case .aiChat: return "bubble.left.and.bubble.right"
        case .prompt: return "lightbulb"
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.xxs) {
                Image(systemName: icon)
                    .font(.caption)
                Text(type.rawValue)
                    .font(.zenithCaption)
            }
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.circular)
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.circular)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Journal Entry Card

struct JournalEntryCard: View {
    let entry: JournalEntry

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                // Mood and type indicator
                HStack(spacing: Spacing.xs) {
                    Text(entry.mood.emoji)

                    Image(systemName: entryTypeIcon)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Text(entry.createdAt.timeString)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Text(entry.preview)
                .font(.zenithBody)
                .foregroundColor(.primary)
                .lineLimit(3)

            // Themes
            if !entry.extractedThemes.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.xxs) {
                        ForEach(entry.extractedThemes.prefix(3), id: \.self) { theme in
                            PillTag(text: theme)
                        }
                    }
                }
            }

            // Solution summary (if available)
            if let summary = entry.solutionFocusedSummary, !summary.isEmpty {
                HStack {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundColor(.calmBlue)

                    Text(summary.truncated(to: 80))
                        .font(.zenithCaption)
                        .foregroundColor(.calmBlue)
                }
            }
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
        .padding(.horizontal, Spacing.md)
    }

    private var entryTypeIcon: String {
        switch entry.entryType {
        case .text: return "pencil.line"
        case .voice: return "mic.fill"
        case .aiChat: return "bubble.left.and.bubble.right.fill"
        case .prompt: return "lightbulb.fill"
        }
    }
}

// MARK: - New Journal Entry Sheet

struct NewJournalEntrySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var entryType: JournalEntryType

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.lg) {
                Text("How would you like to journal?")
                    .font(.zenithTitle3)
                    .padding(.top, Spacing.lg)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.md) {
                    JournalModeCard(
                        icon: "pencil.line",
                        title: "Write",
                        subtitle: "Free-form text entry",
                        color: .purple
                    ) {
                        entryType = .text
                        dismiss()
                    }

                    JournalModeCard(
                        icon: "mic.fill",
                        title: "Speak",
                        subtitle: "Voice recording",
                        color: .orange
                    ) {
                        entryType = .voice
                        dismiss()
                    }

                    JournalModeCard(
                        icon: "bubble.left.and.bubble.right.fill",
                        title: "AI Chat",
                        subtitle: "Guided conversation",
                        color: .blue
                    ) {
                        entryType = .aiChat
                        dismiss()
                    }

                    JournalModeCard(
                        icon: "lightbulb.fill",
                        title: "Prompt",
                        subtitle: "Guided questions",
                        color: .green
                    ) {
                        entryType = .prompt
                        dismiss()
                    }
                }
                .padding(.horizontal, Spacing.md)

                Spacer()
            }
            .navigationTitle("New Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .navigationDestination(isPresented: .constant(false)) {
                EmptyView()
            }
        }
        .presentationDetents([.medium])
    }
}

struct JournalModeCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.light()
            action()
        }) {
            VStack(spacing: Spacing.sm) {
                Image(systemName: icon)
                    .font(.system(size: 32))
                    .foregroundColor(color)

                VStack(spacing: 2) {
                    Text(title)
                        .font(.zenithHeadline)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(Spacing.lg)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.large)
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.large)
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    JournalView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
