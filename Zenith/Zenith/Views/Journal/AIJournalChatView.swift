import SwiftUI
import SwiftData

struct AIJournalChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @StateObject private var gemini = GeminiService.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    @State private var messages: [ChatMessage] = []
    @State private var inputText = ""
    @State private var isTyping = false
    @State private var showSaveConfirmation = false
    @State private var selectedMood: Mood = .neutral
    @FocusState private var isInputFocused: Bool

    private let systemPrompt = """
    You are a compassionate journaling companion helping the user reflect on their thoughts and feelings.

    Guidelines:
    - Ask thoughtful, open-ended questions
    - Reflect back what you hear to show understanding
    - Gently guide toward insights and clarity
    - Be warm, encouraging, and non-judgmental
    - Keep responses concise (2-3 sentences)
    - Ask only one question at a time
    - After 5-7 exchanges, offer to summarize the session

    Start by warmly greeting the user and asking what's on their mind today.
    """

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: Spacing.md) {
                            ForEach(messages) { message in
                                ChatBubble(message: message)
                                    .id(message.id)
                            }

                            if isTyping {
                                TypingIndicator()
                                    .id("typing")
                            }
                        }
                        .padding(Spacing.md)
                    }
                    .onChange(of: messages.count) { _, _ in
                        withAnimation {
                            proxy.scrollTo(messages.last?.id ?? "typing", anchor: .bottom)
                        }
                    }
                }

                Divider()

                // Input area
                inputArea
            }
            .navigationTitle("Journal Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        if messages.count > 2 {
                            showSaveConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        saveSession()
                    }
                    .disabled(messages.count < 2)
                }
            }
            .confirmationDialog("Save this session?", isPresented: $showSaveConfirmation) {
                Button("Save & Exit") {
                    saveSession()
                }
                Button("Discard", role: .destructive) {
                    dismiss()
                }
                Button("Continue", role: .cancel) {}
            }
            .onAppear {
                startSession()
            }
        }
    }

    // MARK: - Input Area

    private var inputArea: some View {
        HStack(spacing: Spacing.sm) {
            TextField("Type your thoughts...", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .padding(Spacing.sm)
                .background(Color.zenithSurface)
                .cornerRadius(CornerRadius.large)
                .focused($isInputFocused)

            Button(action: sendMessage) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(inputText.isBlank ? .gray : .calmBlue)
            }
            .disabled(inputText.isBlank || isTyping)
        }
        .padding(Spacing.md)
        .background(Color.zenithBackground)
    }

    // MARK: - Actions

    private func startSession() {
        Task {
            await getAIResponse(initialMessage: true)
        }
    }

    private func sendMessage() {
        let userMessage = inputText.trimmed
        guard !userMessage.isEmpty else { return }

        // Add user message
        let message = ChatMessage(role: .user, content: userMessage)
        messages.append(message)
        inputText = ""
        HapticFeedback.light()

        // Get AI response
        Task {
            await getAIResponse()
        }
    }

    private func getAIResponse(initialMessage: Bool = false) async {
        await MainActor.run { isTyping = true }

        do {
            let userContext = try await knowledgeGraph.buildUserContext(modelContext: modelContext)

            let prompt = initialMessage ? systemPrompt : ""
            let conversationHistory = messages.map { message in
                (role: message.role == .user ? "user" : "model", content: message.content)
            }

            var fullPrompt = prompt
            if !userContext.isEmpty {
                fullPrompt += "\n\nContext about the user: \(userContext)"
            }

            // Build conversation content
            var contents: [String] = []
            for msg in conversationHistory {
                contents.append("\(msg.role): \(msg.content)")
            }

            let response = try await gemini.getCoachingResponse(
                message: initialMessage ? "Start the session" : messages.last?.content ?? "",
                coachType: .life,
                style: .reflective,
                conversationHistory: messages,
                userContext: userContext
            )

            await MainActor.run {
                let aiMessage = ChatMessage(role: .assistant, content: response)
                messages.append(aiMessage)
                isTyping = false
            }
        } catch {
            await MainActor.run {
                isTyping = false
                let errorMessage = ChatMessage(
                    role: .assistant,
                    content: "I'm having trouble connecting right now. Let's try again in a moment."
                )
                messages.append(errorMessage)
            }
        }
    }

    private func saveSession() {
        // Combine messages into journal entry
        let conversationText = messages
            .filter { $0.role == .user }
            .map { $0.content }
            .joined(separator: "\n\n")

        let entry = JournalEntry(
            content: conversationText,
            mood: selectedMood,
            entryType: .aiChat
        )

        modelContext.insert(entry)

        // Process with AI for insights
        Task {
            do {
                try await knowledgeGraph.processJournalEntry(entry, modelContext: modelContext)
            } catch {
                print("Failed to process entry: \(error)")
            }

            await MainActor.run {
                HapticFeedback.success()
                dismiss()
            }
        }
    }
}

// MARK: - Chat Bubble

struct ChatBubble: View {
    let message: ChatMessage

    var isUser: Bool {
        message.role == .user
    }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 60) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: Spacing.xxs) {
                Text(message.content)
                    .font(.zenithBody)
                    .foregroundColor(isUser ? .white : .primary)
                    .padding(Spacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: CornerRadius.medium)
                            .fill(isUser ? Color.calmBlue : Color.zenithCard)
                    )

                Text(message.timestamp, style: .time)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            if !isUser { Spacer(minLength: 60) }
        }
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var animationPhase = 0

    var body: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(Color.secondary)
                        .frame(width: 8, height: 8)
                        .opacity(animationPhase == index ? 1 : 0.4)
                }
            }
            .padding(Spacing.sm)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.medium)

            Spacer()
        }
        .onAppear {
            startAnimation()
        }
    }

    private func startAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { _ in
            withAnimation(.easeInOut(duration: 0.2)) {
                animationPhase = (animationPhase + 1) % 3
            }
        }
    }
}

#Preview {
    AIJournalChatView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
