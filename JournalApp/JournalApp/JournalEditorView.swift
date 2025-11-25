import SwiftUI
import SwiftData

struct JournalEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var entry: JournalEntry?
    @Binding var isPresented: Bool

    @State private var title: String = ""
    @State private var content: String = ""
    @State private var mood: String = "neutral"
    @State private var tags: [String] = []
    @State private var tagInput: String = ""
    @State private var isFavorite: Bool = false

    private var isEditing: Bool {
        entry != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $title)
                        .font(.headline)

                    #if os(macOS)
                    TextEditor(text: $content)
                        .frame(minHeight: 300)
                        .font(.body)
                    #else
                    TextEditor(text: $content)
                        .frame(minHeight: 200)
                        .font(.body)
                    #endif
                } header: {
                    Text("Entry Details")
                }

                Section {
                    Picker("Mood", selection: $mood) {
                        ForEach(Array(JournalEntry.moodEmoji.keys.sorted()), id: \.self) { moodKey in
                            HStack {
                                Text(JournalEntry.moodEmoji[moodKey] ?? "")
                                Text(moodKey.capitalized)
                            }
                            .tag(moodKey)
                        }
                    }
                    #if os(iOS)
                    .pickerStyle(.menu)
                    #endif

                    Toggle(isOn: $isFavorite) {
                        Label("Mark as Favorite", systemImage: "star.fill")
                    }
                } header: {
                    Text("Mood & Status")
                }

                Section {
                    HStack {
                        TextField("Add tag", text: $tagInput)
                            .textInputAutocapitalization(.never)
                            .onSubmit {
                                addTag()
                            }

                        Button("Add") {
                            addTag()
                        }
                        .disabled(tagInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }

                    if !tags.isEmpty {
                        FlowLayout(spacing: 8) {
                            ForEach(tags, id: \.self) { tag in
                                TagView(text: tag) {
                                    removeTag(tag)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Tags")
                }
            }
            .navigationTitle(isEditing ? "Edit Entry" : "New Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveEntry()
                        dismiss()
                    }
                    .disabled(title.isEmpty && content.isEmpty)
                }
            }
        }
        .onAppear {
            if let entry = entry {
                title = entry.title
                content = entry.content
                mood = entry.mood
                tags = entry.tags
                isFavorite = entry.isFavorite
            }
        }
    }

    private func addTag() {
        let trimmed = tagInput.trimmingCharacters(in: .whitespaces).lowercased()
        if !trimmed.isEmpty && !tags.contains(trimmed) {
            tags.append(trimmed)
            tagInput = ""
        }
    }

    private func removeTag(_ tag: String) {
        tags.removeAll { $0 == tag }
    }

    private func saveEntry() {
        if let entry = entry {
            entry.title = title
            entry.content = content
            entry.mood = mood
            entry.tags = tags
            entry.isFavorite = isFavorite
            entry.updatedAt = Date()
        } else {
            let newEntry = JournalEntry(
                title: title,
                content: content,
                mood: mood,
                tags: tags,
                isFavorite: isFavorite
            )
            modelContext.insert(newEntry)
        }
    }
}

struct TagView: View {
    let text: String
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text("#\(text)")
                .font(.caption)

            Button {
                onRemove()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.accentColor.opacity(0.2))
        .cornerRadius(8)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(
            in: proposal.replacingUnspecifiedDimensions().width,
            subviews: subviews,
            spacing: spacing
        )
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(
            in: bounds.width,
            subviews: subviews,
            spacing: spacing
        )
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x, y: bounds.minY + result.positions[index].y), proposal: .unspecified)
        }
    }

    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []

        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var lineHeight: CGFloat = 0

            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)

                if x + size.width > maxWidth && x > 0 {
                    x = 0
                    y += lineHeight + spacing
                    lineHeight = 0
                }

                positions.append(CGPoint(x: x, y: y))
                lineHeight = max(lineHeight, size.height)
                x += size.width + spacing
            }

            self.size = CGSize(width: maxWidth, height: y + lineHeight)
        }
    }
}
