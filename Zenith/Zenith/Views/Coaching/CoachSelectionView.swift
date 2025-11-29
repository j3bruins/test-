import SwiftUI

struct CoachSelectionView: View {
    @Binding var selectedCoach: CoachType
    @Binding var selectedStyle: CoachingStyle
    let onStart: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.xl) {
                    // Coach selection
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        Text("Choose Your Coach")
                            .font(.zenithTitle3)
                            .fontWeight(.bold)

                        Text("Each coach brings a unique perspective to help you grow")
                            .font(.zenithBody)
                            .foregroundColor(.secondary)

                        ForEach(CoachType.allCases) { coach in
                            CoachSelectionCard(
                                coach: coach,
                                isSelected: selectedCoach == coach
                            ) {
                                withAnimation(.zenithSpring) {
                                    selectedCoach = coach
                                }
                                HapticFeedback.selection()
                            }
                        }
                    }

                    Divider()

                    // Style selection
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        Text("Coaching Approach")
                            .font(.zenithTitle3)
                            .fontWeight(.bold)

                        Text("How would you like your coach to guide you?")
                            .font(.zenithBody)
                            .foregroundColor(.secondary)

                        ForEach(CoachingStyle.allCases) { style in
                            StyleSelectionCard(
                                style: style,
                                isSelected: selectedStyle == style
                            ) {
                                withAnimation(.zenithSpring) {
                                    selectedStyle = style
                                }
                                HapticFeedback.selection()
                            }
                        }
                    }

                    // Start button
                    Button {
                        HapticFeedback.medium()
                        onStart()
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("Start Session")
                        }
                    }
                    .buttonStyle(ZenithPrimaryButtonStyle())
                    .padding(.top, Spacing.md)
                }
                .padding(Spacing.md)
            }
            .navigationTitle("Coach Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Coach Selection Card

struct CoachSelectionCard: View {
    let coach: CoachType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                ZStack {
                    Circle()
                        .fill(coach.color.opacity(0.2))
                        .frame(width: 56, height: 56)

                    Image(systemName: coach.icon)
                        .font(.system(size: 24))
                        .foregroundColor(coach.color)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(coach.rawValue)
                        .font(.zenithHeadline)
                        .foregroundColor(.primary)

                    Text(coach.description)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(coach.color)
                } else {
                    Circle()
                        .stroke(Color.gray.opacity(0.3), lineWidth: 2)
                        .frame(width: 24, height: 24)
                }
            }
            .padding(Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isSelected ? coach.color.opacity(0.1) : Color.zenithCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(isSelected ? coach.color : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Style Selection Card

struct StyleSelectionCard: View {
    let style: CoachingStyle
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                Image(systemName: style.icon)
                    .font(.system(size: 20))
                    .foregroundColor(.calmBlue)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(style.rawValue)
                        .font(.zenithSubheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Text(style.description)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.calmBlue)
                } else {
                    Circle()
                        .stroke(Color.gray.opacity(0.3), lineWidth: 2)
                        .frame(width: 20, height: 20)
                }
            }
            .padding(Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isSelected ? Color.calmBlue.opacity(0.1) : Color.zenithCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(isSelected ? Color.calmBlue : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    CoachSelectionView(
        selectedCoach: .constant(.life),
        selectedStyle: .constant(.reflective)
    ) {
        print("Start session")
    }
}
