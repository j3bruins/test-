import SwiftUI
import SwiftData

struct CoachChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let coachType: CoachType
    let style: CoachingStyle

    @StateObject private var gemini = GeminiService.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    @State private var session: CoachSession?
    @State private var messages: [ChatMessage] = []
    @State private var inputText = ""
    @State private var isTyping = false
    @State private var showEndConfirmation = false
    @State private var sessionStartTime = Date()
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Coach header
                coachHeader

                Divider()

                // Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: Spacing.md) {
                            ForEach(messages) { message in
                                CoachChatBubble(
                                    message: message,
                                    coachType: coachType
                                )
                                .id(message.id)
                            }

                            if isTyping {
                                CoachTypingIndicator(coachType: coachType)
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
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("End") {
                        if messages.count > 2 {
                            showEndConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .principal) {
                    VStack {
                        Text(coachType.rawValue)
                            .font(.zenithHeadline)
                        Text(style.rawValue)
                            .font(.zenithCaption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .confirmationDialog("End Session?", isPresented: $showEndConfirmation) {
                Button("End & Save") {
                    endSession()
                }
                Button("Discard", role: .destructive) {
                    dismiss()
                }
                Button("Continue", role: .cancel) {}
            }
            .onAppear {
                createSession()
                startSession()
            }
        }
    }

    // MARK: - Coach Header

    private var coachHeader: some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(coachType.color.opacity(0.2))
                    .frame(width: 44, height: 44)

                Image(systemName: coachType.icon)
                    .foregroundColor(coachType.color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(coachType.rawValue)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                Text(coachType.tone)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Session timer
            Text(sessionDuration)
                .font(.zenithCaption)
                .monospacedDigit()
                .foregroundColor(.secondary)
        }
        .padding(Spacing.md)
        .background(Color.zenithSurface)
    }

    private var sessionDuration: String {
        let duration = Date().timeIntervalSince(sessionStartTime)
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Input Area

    private var inputArea: some View {
        HStack(spacing: Spacing.sm) {
            TextField("Share your thoughts...", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .padding(Spacing.sm)
                .background(Color.zenithSurface)
                .cornerRadius(CornerRadius.large)
                .focused($isInputFocused)

            Button(action: sendMessage) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(inputText.isBlank ? .gray : coachType.color)
            }
            .disabled(inputText.isBlank || isTyping)
        }
        .padding(Spacing.md)
        .background(Color.zenithBackground)
    }

    // MARK: - Actions

    private func createSession() {
        let newSession = CoachSession(
            coachType: coachType,
            sessionType: .text
        )
        modelContext.insert(newSession)
        session = newSession
        sessionStartTime = Date()
    }

    private func startSession() {
        Task {
            await getCoachResponse(isInitial: true)
        }
    }

    private func sendMessage() {
        let userMessage = inputText.trimmed
        guard !userMessage.isEmpty else { return }

        let message = ChatMessage(role: .user, content: userMessage)
        messages.append(message)
        session?.messages = messages
        inputText = ""
        HapticFeedback.light()

        Task {
            await getCoachResponse()
        }
    }

    private func getCoachResponse(isInitial: Bool = false) async {
        await MainActor.run { isTyping = true }

        do {
            let userContext = try await knowledgeGraph.buildUserContext(modelContext: modelContext)

            let message = isInitial ? "Start the session and greet me warmly" : messages.last?.content ?? ""

            let response = try await gemini.getCoachingResponse(
                message: message,
                coachType: coachType,
                style: style,
                conversationHistory: messages,
                userContext: userContext
            )

            await MainActor.run {
                let coachMessage = ChatMessage(role: .assistant, content: response)
                messages.append(coachMessage)
                session?.messages = messages
                isTyping = false
            }
        } catch {
            await MainActor.run {
                isTyping = false
                let errorMessage = ChatMessage(
                    role: .assistant,
                    content: "I'm having a moment of connection issues. Let's try that again."
                )
                messages.append(errorMessage)
            }
        }
    }

    private func endSession() {
        guard let session = session else {
            dismiss()
            return
        }

        session.isCompleted = true
        session.duration = Date().timeIntervalSince(sessionStartTime)
        session.messages = messages

        // Process session
        Task {
            do {
                try await knowledgeGraph.processCoachSession(session, modelContext: modelContext)
            } catch {
                print("Failed to process session: \(error)")
            }

            await MainActor.run {
                HapticFeedback.success()
                dismiss()
            }
        }
    }
}

// MARK: - Coach Chat Bubble

struct CoachChatBubble: View {
    let message: ChatMessage
    let coachType: CoachType

    var isUser: Bool {
        message.role == .user
    }

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            if !isUser {
                // Coach avatar
                ZStack {
                    Circle()
                        .fill(coachType.color.opacity(0.2))
                        .frame(width: 32, height: 32)

                    Image(systemName: coachType.icon)
                        .font(.caption)
                        .foregroundColor(coachType.color)
                }
            }

            if isUser { Spacer(minLength: 40) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: Spacing.xxs) {
                Text(message.content)
                    .font(.zenithBody)
                    .foregroundColor(isUser ? .white : .primary)
                    .padding(Spacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: CornerRadius.medium)
                            .fill(isUser ? coachType.color : Color.zenithCard)
                    )

                Text(message.timestamp, style: .time)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            if !isUser { Spacer(minLength: 40) }
        }
    }
}

// MARK: - Coach Typing Indicator

struct CoachTypingIndicator: View {
    let coachType: CoachType
    @State private var animationPhase = 0

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            ZStack {
                Circle()
                    .fill(coachType.color.opacity(0.2))
                    .frame(width: 32, height: 32)

                Image(systemName: coachType.icon)
                    .font(.caption)
                    .foregroundColor(coachType.color)
            }

            HStack(spacing: 4) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(coachType.color.opacity(0.6))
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
            Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { _ in
                withAnimation(.easeInOut(duration: 0.2)) {
                    animationPhase = (animationPhase + 1) % 3
                }
            }
        }
    }
}

#Preview {
    CoachChatView(coachType: .life, style: .reflective)
        .modelContainer(for: CoachSession.self, inMemory: true)
}
