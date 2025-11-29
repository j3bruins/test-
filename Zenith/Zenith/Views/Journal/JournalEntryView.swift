import SwiftUI
import SwiftData

struct JournalEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var entry: JournalEntry
    @State private var isEditing = false
    @State private var editedContent = ""
    @State private var selectedMood: Mood = .neutral
    @State private var showDeleteConfirmation = false
    @State private var isAnalyzing = false

    @StateObject private var gemini = GeminiService.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                // Header with mood and date
                headerSection

                // Content
                if isEditing {
                    editingSection
                } else {
                    contentSection
                }

                // AI Insights
                if !isEditing && entry.solutionFocusedSummary != nil {
                    insightsSection
                }

                // Themes
                if !entry.extractedThemes.isEmpty && !isEditing {
                    themesSection
                }
            }
            .padding(Spacing.md)
        }
        .navigationTitle("Journal Entry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        if isEditing {
                            saveChanges()
                        } else {
                            startEditing()
                        }
                    } label: {
                        Label(isEditing ? "Save" : "Edit", systemImage: isEditing ? "checkmark" : "pencil")
                    }

                    if !isEditing {
                        Button {
                            analyzeEntry()
                        } label: {
                            Label("Re-analyze", systemImage: "sparkles")
                        }
                        .disabled(isAnalyzing)
                    }

                    Divider()

                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .confirmationDialog("Delete Entry?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                deleteEntry()
            }
        } message: {
            Text("This action cannot be undone.")
        }
        .onAppear {
            editedContent = entry.content
            selectedMood = entry.mood
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        HStack {
            // Mood selector (when editing) or display
            if isEditing {
                Menu {
                    ForEach(Mood.allCases) { mood in
                        Button {
                            selectedMood = mood
                        } label: {
                            HStack {
                                Text(mood.emoji)
                                Text(mood.rawValue)
                                if mood == selectedMood {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack {
                        Text(selectedMood.emoji)
                            .font(.title)
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .padding(Spacing.sm)
                    .background(selectedMood.color.opacity(0.2))
                    .cornerRadius(CornerRadius.medium)
                }
            } else {
                HStack(spacing: Spacing.sm) {
                    Text(entry.mood.emoji)
                        .font(.title)

                    VStack(alignment: .leading) {
                        Text(entry.mood.rawValue)
                            .font(.zenithSubheadline)
                            .fontWeight(.medium)

                        Text(entry.createdAt.relativeDescription)
                            .font(.zenithCaption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()

            // Entry type badge
            HStack(spacing: Spacing.xxs) {
                Image(systemName: entryTypeIcon)
                Text(entry.entryType.rawValue)
            }
            .font(.zenithCaption)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xxs)
            .background(Color.zenithSurface)
            .cornerRadius(CornerRadius.circular)
        }
    }

    // MARK: - Content Section

    private var contentSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(entry.content)
                .font(.zenithBody)
                .lineSpacing(6)
                .textSelection(.enabled)

            // Timestamp
            Text(entry.createdAt, style: .date)
                .font(.zenithCaption)
                .foregroundColor(.secondary)
                .padding(.top, Spacing.sm)
        }
        .zenithCard()
    }

    // MARK: - Editing Section

    private var editingSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            TextEditor(text: $editedContent)
                .font(.zenithBody)
                .frame(minHeight: 200)
                .scrollContentBackground(.hidden)
                .padding(Spacing.sm)
                .background(Color.zenithSurface)
                .cornerRadius(CornerRadius.medium)

            HStack {
                Button("Cancel") {
                    cancelEditing()
                }
                .foregroundColor(.secondary)

                Spacer()

                Button("Save") {
                    saveChanges()
                }
                .buttonStyle(ZenithPrimaryButtonStyle())
                .frame(width: 100)
            }
        }
        .zenithCard()
    }

    // MARK: - Insights Section

    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(.calmBlue)
                Text("AI Insights")
                    .font(.zenithHeadline)

                Spacer()

                if isAnalyzing {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }

            if let summary = entry.solutionFocusedSummary {
                Text(summary)
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
            }

            // Sentiment indicator
            HStack {
                Text("Sentiment")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)

                Spacer()

                SentimentIndicator(score: entry.sentimentScore)
            }
        }
        .padding(Spacing.md)
        .background(Color.calmBlue.opacity(0.1))
        .cornerRadius(CornerRadius.medium)
    }

    // MARK: - Themes Section

    private var themesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Themes")
                .font(.zenithSubheadline)
                .fontWeight(.medium)

            FlowLayout(spacing: Spacing.xs) {
                ForEach(entry.extractedThemes, id: \.self) { theme in
                    PillTag(text: theme)
                }
            }
        }
    }

    // MARK: - Helper Properties

    private var entryTypeIcon: String {
        switch entry.entryType {
        case .text: return "pencil.line"
        case .voice: return "mic.fill"
        case .aiChat: return "bubble.left.and.bubble.right.fill"
        case .prompt: return "lightbulb.fill"
        }
    }

    // MARK: - Actions

    private func startEditing() {
        editedContent = entry.content
        selectedMood = entry.mood
        withAnimation {
            isEditing = true
        }
    }

    private func cancelEditing() {
        editedContent = entry.content
        selectedMood = entry.mood
        withAnimation {
            isEditing = false
        }
    }

    private func saveChanges() {
        entry.content = editedContent
        entry.mood = selectedMood
        entry.updatedAt = Date()

        withAnimation {
            isEditing = false
        }

        // Re-analyze if content changed significantly
        analyzeEntry()
    }

    private func analyzeEntry() {
        Task {
            isAnalyzing = true
            defer { isAnalyzing = false }

            do {
                try await knowledgeGraph.processJournalEntry(entry, modelContext: modelContext)
            } catch {
                print("Analysis failed: \(error)")
            }
        }
    }

    private func deleteEntry() {
        modelContext.delete(entry)
        dismiss()
    }
}

// MARK: - Sentiment Indicator

struct SentimentIndicator: View {
    let score: Double

    var color: Color {
        switch score {
        case 0..<0.3: return .red
        case 0.3..<0.5: return .orange
        case 0.5..<0.7: return .yellow
        case 0.7..<0.9: return .green
        default: return .blue
        }
    }

    var label: String {
        switch score {
        case 0..<0.3: return "Challenging"
        case 0.3..<0.5: return "Mixed"
        case 0.5..<0.7: return "Neutral"
        case 0.7..<0.9: return "Positive"
        default: return "Very Positive"
        }
    }

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Text(label)
                .font(.zenithCaption)
                .foregroundColor(color)

            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)

        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func arrangeSubviews(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var frames: [CGRect] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }

            frames.append(CGRect(x: currentX, y: currentY, width: size.width, height: size.height))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
        }

        let totalHeight = currentY + lineHeight
        return (CGSize(width: maxWidth, height: totalHeight), frames)
    }
}

#Preview {
    NavigationStack {
        JournalEntryView(entry: JournalEntry(
            content: "Today was a challenging day at work. I had a difficult conversation with my manager about the project timeline. I'm feeling a mix of frustration and determination. I know I need to set better boundaries, but it's hard when there's so much pressure.",
            extractedThemes: ["work", "stress", "boundaries"],
            sentimentScore: 0.4,
            mood: .stressed
        ))
    }
    .modelContainer(for: JournalEntry.self, inMemory: true)
}
