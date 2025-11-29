import SwiftUI

// MARK: - Loading View

struct LoadingView: View {
    let message: String
    @State private var isAnimating = false

    init(_ message: String = "Loading...") {
        self.message = message
    }

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.3), lineWidth: 4)
                    .frame(width: 50, height: 50)

                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(LinearGradient.primaryGradient, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .rotationEffect(Angle(degrees: isAnimating ? 360 : 0))
                    .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: isAnimating)
            }

            Text(message)
                .font(.zenithSubheadline)
                .foregroundColor(.secondary)
        }
        .onAppear {
            isAnimating = true
        }
    }
}

// MARK: - Empty State View

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.secondary.opacity(0.5))

            VStack(spacing: Spacing.xs) {
                Text(title)
                    .font(.zenithTitle3)
                    .fontWeight(.semibold)

                Text(message)
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                }
                .buttonStyle(ZenithPrimaryButtonStyle())
                .frame(width: 200)
            }
        }
        .padding(Spacing.xl)
    }
}

// MARK: - Section Header

struct SectionHeader: View {
    let title: String
    var action: (() -> Void)?
    var actionLabel: String?

    var body: some View {
        HStack {
            Text(title)
                .font(.zenithHeadline)
                .foregroundColor(.primary)

            Spacer()

            if let action = action, let actionLabel = actionLabel {
                Button(action: action) {
                    Text(actionLabel)
                        .font(.zenithSubheadline)
                        .foregroundColor(.calmBlue)
                }
            }
        }
        .padding(.horizontal, Spacing.md)
    }
}

// MARK: - Mood Selector

struct MoodSelector: View {
    @Binding var selectedMood: Mood
    let moods: [Mood]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(moods) { mood in
                    MoodChip(
                        mood: mood,
                        isSelected: selectedMood == mood
                    )
                    .onTapGesture {
                        withAnimation(.zenithSpring) {
                            selectedMood = mood
                            HapticFeedback.selection()
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
        }
    }
}

struct MoodChip: View {
    let mood: Mood
    let isSelected: Bool

    var body: some View {
        VStack(spacing: Spacing.xxs) {
            Text(mood.emoji)
                .font(.system(size: 28))

            Text(mood.rawValue)
                .font(.zenithCaption)
                .foregroundColor(isSelected ? .white : .secondary)
        }
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xs)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.medium)
                .fill(isSelected ? mood.color : Color.zenithSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: CornerRadius.medium)
                .stroke(isSelected ? Color.clear : Color.gray.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Coach Card

struct CoachCard: View {
    let coach: CoachType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.sm) {
                ZStack {
                    Circle()
                        .fill(coach.color.opacity(0.2))
                        .frame(width: 60, height: 60)

                    Image(systemName: coach.icon)
                        .font(.system(size: 24))
                        .foregroundColor(coach.color)
                }

                VStack(spacing: Spacing.xxs) {
                    Text(coach.rawValue)
                        .font(.zenithSubheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Text(coach.description)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
            }
            .frame(width: 100)
            .padding(Spacing.sm)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.large)
                    .fill(Color.zenithCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: CornerRadius.large)
                            .stroke(isSelected ? coach.color : Color.clear, lineWidth: 2)
                    )
            )
            .zenithCardShadow()
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.02 : 1)
        .animation(.zenithSpring, value: isSelected)
    }
}

// MARK: - Breathing Circle

struct BreathingCircle: View {
    let phase: BreathPhase
    @State private var scale: CGFloat = 1

    enum BreathPhase {
        case inhale
        case hold
        case exhale

        var instruction: String {
            switch self {
            case .inhale: return "Breathe in"
            case .hold: return "Hold"
            case .exhale: return "Breathe out"
            }
        }

        var duration: Double {
            switch self {
            case .inhale: return 4
            case .hold: return 2
            case .exhale: return 6
            }
        }
    }

    var body: some View {
        ZStack {
            // Outer glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.calmBlue.opacity(0.3), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 100
                    )
                )
                .frame(width: 200, height: 200)
                .scaleEffect(scale)

            // Main circle
            Circle()
                .fill(LinearGradient.primaryGradient)
                .frame(width: 120, height: 120)
                .scaleEffect(scale)

            // Inner circle
            Circle()
                .fill(.white.opacity(0.3))
                .frame(width: 60, height: 60)
                .scaleEffect(scale)

            Text(phase.instruction)
                .font(.zenithHeadline)
                .foregroundColor(.white)
        }
        .onChange(of: phase) { _, newPhase in
            animatePhase(newPhase)
        }
        .onAppear {
            animatePhase(phase)
        }
    }

    private func animatePhase(_ phase: BreathPhase) {
        switch phase {
        case .inhale:
            withAnimation(.easeInOut(duration: phase.duration)) {
                scale = 1.3
            }
        case .hold:
            // Keep current scale
            break
        case .exhale:
            withAnimation(.easeInOut(duration: phase.duration)) {
                scale = 1.0
            }
        }
    }
}

// MARK: - Progress Ring

struct ProgressRing: View {
    let progress: Double
    let lineWidth: CGFloat
    var size: CGFloat = 100

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.gray.opacity(0.2), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: min(progress, 1))
                .stroke(
                    LinearGradient.primaryGradient,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.5), value: progress)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Spacer()
            }

            Text(value)
                .font(.zenithTitle2)
                .fontWeight(.bold)

            Text(title)
                .font(.zenithCaption)
                .foregroundColor(.secondary)
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .zenithCardShadow()
    }
}

// MARK: - Audio Waveform

struct AudioWaveform: View {
    let level: Float
    let barCount: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(LinearGradient.primaryGradient)
                    .frame(width: 4, height: barHeight(for: index))
                    .animation(.easeInOut(duration: 0.1), value: level)
            }
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        let centerIndex = barCount / 2
        let distance = abs(index - centerIndex)
        let maxDistance = CGFloat(barCount / 2)

        let baseHeight: CGFloat = 10
        let maxHeight: CGFloat = 40
        let heightRange = maxHeight - baseHeight

        let normalizedLevel = CGFloat(max(0, min(1, level)))
        let distanceFactor = 1 - (CGFloat(distance) / maxDistance)

        return baseHeight + (heightRange * normalizedLevel * distanceFactor)
    }
}

// MARK: - Floating Action Button

struct FloatingActionButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.medium()
            action()
        }) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 60, height: 60)
                .background(LinearGradient.primaryGradient)
                .clipShape(Circle())
                .zenithShadow()
        }
    }
}

// MARK: - Pill Tag

struct PillTag: View {
    let text: String
    var color: Color = .calmBlue

    var body: some View {
        Text(text)
            .font(.zenithCaption)
            .fontWeight(.medium)
            .foregroundColor(color)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xxs)
            .background(color.opacity(0.15))
            .cornerRadius(CornerRadius.circular)
    }
}

// MARK: - Coaching Style Picker

struct CoachingStylePicker: View {
    @Binding var selectedStyle: CoachingStyle

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Coaching Style")
                .font(.zenithSubheadline)
                .foregroundColor(.secondary)

            HStack(spacing: Spacing.sm) {
                ForEach(CoachingStyle.allCases) { style in
                    StyleChip(
                        style: style,
                        isSelected: selectedStyle == style
                    )
                    .onTapGesture {
                        withAnimation(.zenithSpring) {
                            selectedStyle = style
                            HapticFeedback.selection()
                        }
                    }
                }
            }
        }
    }
}

struct StyleChip: View {
    let style: CoachingStyle
    let isSelected: Bool

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            Image(systemName: style.icon)
                .font(.caption)

            Text(style.rawValue)
                .font(.zenithCaption)
        }
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xs)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.small)
                .fill(isSelected ? Color.calmBlue : Color.zenithSurface)
        )
        .foregroundColor(isSelected ? .white : .primary)
    }
}

// MARK: - Confirmation Dialog

struct ConfirmationDialog: View {
    let title: String
    let message: String
    let confirmTitle: String
    let confirmAction: () -> Void
    let cancelAction: () -> Void
    var isDestructive: Bool = false

    var body: some View {
        VStack(spacing: Spacing.lg) {
            VStack(spacing: Spacing.sm) {
                Text(title)
                    .font(.zenithTitle3)
                    .fontWeight(.bold)

                Text(message)
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: Spacing.sm) {
                Button(action: confirmAction) {
                    Text(confirmTitle)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ZenithPrimaryButtonStyle())
                .tint(isDestructive ? .red : .calmBlue)

                Button(action: cancelAction) {
                    Text("Cancel")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ZenithSecondaryButtonStyle())
            }
        }
        .padding(Spacing.lg)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.extraLarge)
        .zenithShadow()
        .padding(Spacing.lg)
    }
}

// MARK: - Previews

#Preview("Components") {
    ScrollView {
        VStack(spacing: 24) {
            LoadingView("Generating meditation...")

            EmptyStateView(
                icon: "book.closed",
                title: "No entries yet",
                message: "Start your journey by writing your first journal entry",
                actionTitle: "Start Writing",
                action: {}
            )

            SectionHeader(
                title: "Recent Sessions",
                action: {},
                actionLabel: "See All"
            )

            HStack {
                ForEach(CoachType.allCases.prefix(3)) { coach in
                    CoachCard(coach: coach, isSelected: coach == .life) {}
                }
            }

            StatCard(
                title: "Growth Sessions",
                value: "24",
                icon: "arrow.up.circle.fill",
                color: .green
            )
            .frame(width: 150)

            ProgressRing(progress: 0.7, lineWidth: 8)

            AudioWaveform(level: 0.6, barCount: 15)

            FloatingActionButton(icon: "plus") {}
        }
        .padding()
    }
}
