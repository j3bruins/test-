import SwiftUI
import SwiftData

struct SubscriptionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var userProfiles: [UserProfile]

    @State private var selectedPlan: SubscriptionPlan = .annual
    @State private var isProcessing = false

    private var user: UserProfile? {
        userProfiles.first
    }

    enum SubscriptionPlan: String, CaseIterable {
        case monthly = "Monthly"
        case annual = "Annual"

        var price: String {
            switch self {
            case .monthly: return "$12.99"
            case .annual: return "$99.99"
            }
        }

        var perMonth: String {
            switch self {
            case .monthly: return "$12.99/mo"
            case .annual: return "$8.33/mo"
            }
        }

        var savings: String? {
            switch self {
            case .monthly: return nil
            case .annual: return "Save 36%"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Header
                headerSection

                // Current status
                if let user = user {
                    currentStatusSection(user: user)
                }

                // Features
                featuresSection

                // Plans
                plansSection

                // Subscribe button
                if user?.subscriptionStatus != .monthly && user?.subscriptionStatus != .annual {
                    subscribeButton
                }

                // Legal
                legalSection
            }
            .padding(.vertical, Spacing.md)
        }
        .navigationTitle("Subscription")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Header Section

    private var headerSection: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "crown.fill")
                .font(.system(size: 50))
                .foregroundColor(.yellow)

            Text("Unlock Your Full Potential")
                .font(.zenithTitle2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            Text("Get unlimited access to all features and personalized growth tools")
                .font(.zenithBody)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.lg)
        }
        .padding(Spacing.md)
    }

    // MARK: - Current Status

    private func currentStatusSection(user: UserProfile) -> some View {
        VStack(spacing: Spacing.sm) {
            HStack {
                Text("Current Plan")
                    .font(.zenithSubheadline)
                    .foregroundColor(.secondary)

                Spacer()

                Text(statusText(for: user))
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)
                    .foregroundColor(statusColor(for: user))
            }

            if user.subscriptionStatus == .trial, let trialStart = user.trialStartDate {
                let daysRemaining = 7 - Calendar.current.dateComponents([.day], from: trialStart, to: Date()).day!
                if daysRemaining > 0 {
                    HStack {
                        Image(systemName: "clock.fill")
                            .foregroundColor(.orange)
                        Text("\(daysRemaining) days left in trial")
                            .font(.zenithCaption)
                            .foregroundColor(.orange)
                    }
                }
            }
        }
        .padding(Spacing.md)
        .background(Color.zenithCard)
        .cornerRadius(CornerRadius.medium)
        .padding(.horizontal, Spacing.md)
    }

    private func statusText(for user: UserProfile) -> String {
        switch user.subscriptionStatus {
        case .trial: return "Free Trial"
        case .monthly: return "Monthly ($12.99/mo)"
        case .annual: return "Annual ($8.33/mo)"
        case .expired: return "Expired"
        case .cancelled: return "Cancelled"
        }
    }

    private func statusColor(for user: UserProfile) -> Color {
        switch user.subscriptionStatus {
        case .trial: return .orange
        case .monthly, .annual: return .green
        case .expired, .cancelled: return .red
        }
    }

    // MARK: - Features Section

    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("What's Included")
                .font(.zenithHeadline)
                .padding(.horizontal, Spacing.md)

            VStack(spacing: Spacing.sm) {
                FeatureRow(icon: "infinity", title: "Unlimited journaling", description: "Text, voice, and AI chat")
                FeatureRow(icon: "bubble.left.and.bubble.right.fill", title: "Unlimited coaching", description: "All 5 coach personas")
                FeatureRow(icon: "wand.and.stars", title: "Custom meditations", description: "AI-generated just for you")
                FeatureRow(icon: "chart.bar.fill", title: "Weekly insights", description: "AI-powered reports")
                FeatureRow(icon: "trophy.fill", title: "Challenges", description: "Personalized growth plans")
                FeatureRow(icon: "lock.shield.fill", title: "Privacy first", description: "End-to-end encryption")
            }
            .padding(Spacing.md)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.medium)
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Plans Section

    private var plansSection: some View {
        VStack(spacing: Spacing.sm) {
            ForEach(SubscriptionPlan.allCases, id: \.rawValue) { plan in
                PlanCard(
                    plan: plan,
                    isSelected: selectedPlan == plan
                ) {
                    selectedPlan = plan
                    HapticFeedback.selection()
                }
            }
        }
        .padding(.horizontal, Spacing.md)
    }

    // MARK: - Subscribe Button

    private var subscribeButton: some View {
        VStack(spacing: Spacing.sm) {
            Button {
                subscribe()
            } label: {
                HStack {
                    if isProcessing {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(isProcessing ? "Processing..." : "Start \(selectedPlan.rawValue) Plan")
                }
            }
            .buttonStyle(ZenithPrimaryButtonStyle(isEnabled: !isProcessing))
            .disabled(isProcessing)

            Text("Cancel anytime")
                .font(.zenithCaption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, Spacing.md)
    }

    // MARK: - Legal Section

    private var legalSection: some View {
        VStack(spacing: Spacing.sm) {
            Text("Subscription automatically renews unless cancelled at least 24 hours before the end of the current period. Manage subscriptions in your App Store settings.")
                .font(.zenithCaption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: Spacing.md) {
                Link("Terms of Service", destination: URL(string: "https://zenith.app/terms")!)
                Text("•")
                Link("Privacy Policy", destination: URL(string: "https://zenith.app/privacy")!)
            }
            .font(.zenithCaption)
            .foregroundColor(.calmBlue)
        }
        .padding(Spacing.md)
    }

    // MARK: - Actions

    private func subscribe() {
        isProcessing = true

        // In production, this would integrate with StoreKit
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            user?.subscriptionStatus = selectedPlan == .annual ? .annual : .monthly
            isProcessing = false
            HapticFeedback.success()
            dismiss()
        }
    }
}

// MARK: - Feature Row

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.calmBlue)
                .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                Text(description)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "checkmark")
                .foregroundColor(.green)
        }
    }
}

// MARK: - Plan Card

struct PlanCard: View {
    let plan: SubscriptionView.SubscriptionPlan
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(plan.rawValue)
                            .font(.zenithHeadline)

                        if let savings = plan.savings {
                            Text(savings)
                                .font(.zenithCaption)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .padding(.horizontal, Spacing.xs)
                                .padding(.vertical, 2)
                                .background(Color.green)
                                .cornerRadius(CornerRadius.small)
                        }
                    }

                    Text(plan.perMonth)
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text(plan.price)
                        .font(.zenithTitle3)
                        .fontWeight(.bold)

                    if plan == .annual {
                        Text("/year")
                            .font(.zenithCaption)
                            .foregroundColor(.secondary)
                    } else {
                        Text("/month")
                            .font(.zenithCaption)
                            .foregroundColor(.secondary)
                    }
                }

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundColor(isSelected ? .calmBlue : .gray)
                    .padding(.leading, Spacing.sm)
            }
            .padding(Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(Color.zenithCard)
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
    NavigationStack {
        SubscriptionView()
    }
    .modelContainer(for: UserProfile.self, inMemory: true)
}
