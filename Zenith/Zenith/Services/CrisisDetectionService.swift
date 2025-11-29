import Foundation
import SwiftUI

/// Service for detecting crisis language and providing resources
final class CrisisDetectionService: ObservableObject {
    static let shared = CrisisDetectionService()

    @Published var showCrisisAlert = false
    @Published var detectedSeverity: CrisisSeverity = .none

    private init() {
        setupNotificationObserver()
    }

    private func setupNotificationObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCrisisDetection),
            name: .crisisDetected,
            object: nil
        )
    }

    @objc private func handleCrisisDetection(_ notification: Notification) {
        DispatchQueue.main.async {
            self.showCrisisAlert = true
            self.detectedSeverity = .moderate
        }
    }

    // MARK: - Local Detection

    /// Check text for crisis language locally
    func checkForCrisisLanguage(_ text: String) -> CrisisResult {
        let lowercasedText = text.lowercased()

        // High severity keywords
        let highSeverityKeywords = [
            "suicide", "kill myself", "end my life", "want to die",
            "don't want to live", "no reason to live", "better off dead",
            "self-harm", "hurt myself", "cutting myself"
        ]

        // Moderate severity keywords
        let moderateSeverityKeywords = [
            "hopeless", "no way out", "can't go on", "worthless",
            "nobody cares", "all alone", "give up", "burden to everyone",
            "nothing matters", "pointless"
        ]

        // Low severity keywords (may need support)
        let lowSeverityKeywords = [
            "depressed", "anxious", "panic", "overwhelmed",
            "can't cope", "falling apart", "breaking down",
            "scared", "terrified", "desperate"
        ]

        // Check high severity first
        for keyword in highSeverityKeywords {
            if lowercasedText.contains(keyword) {
                return CrisisResult(severity: .high, matchedKeyword: keyword)
            }
        }

        // Check moderate severity
        for keyword in moderateSeverityKeywords {
            if lowercasedText.contains(keyword) {
                return CrisisResult(severity: .moderate, matchedKeyword: keyword)
            }
        }

        // Check low severity
        for keyword in lowSeverityKeywords {
            if lowercasedText.contains(keyword) {
                return CrisisResult(severity: .low, matchedKeyword: keyword)
            }
        }

        return CrisisResult(severity: .none, matchedKeyword: nil)
    }

    // MARK: - Resources

    struct CrisisResource: Identifiable {
        let id = UUID()
        let name: String
        let description: String
        let phoneNumber: String?
        let textNumber: String?
        let website: String?
        let isAvailable24Hours: Bool
    }

    static let crisisResources: [CrisisResource] = [
        CrisisResource(
            name: "988 Suicide & Crisis Lifeline",
            description: "Free, confidential support for people in distress",
            phoneNumber: "988",
            textNumber: "988",
            website: "https://988lifeline.org",
            isAvailable24Hours: true
        ),
        CrisisResource(
            name: "Crisis Text Line",
            description: "Text HOME to connect with a trained crisis counselor",
            phoneNumber: nil,
            textNumber: "741741",
            website: "https://www.crisistextline.org",
            isAvailable24Hours: true
        ),
        CrisisResource(
            name: "SAMHSA National Helpline",
            description: "Treatment referral and information service",
            phoneNumber: "1-800-662-4357",
            textNumber: nil,
            website: "https://www.samhsa.gov/find-help/national-helpline",
            isAvailable24Hours: true
        ),
        CrisisResource(
            name: "National Alliance on Mental Illness",
            description: "Support, education, and advocacy",
            phoneNumber: "1-800-950-6264",
            textNumber: "NAMI to 741741",
            website: "https://www.nami.org",
            isAvailable24Hours: false
        ),
        CrisisResource(
            name: "International Association for Suicide Prevention",
            description: "Find crisis centers worldwide",
            phoneNumber: nil,
            textNumber: nil,
            website: "https://www.iasp.info/resources/Crisis_Centres/",
            isAvailable24Hours: true
        )
    ]

    // MARK: - Actions

    func call988() {
        if let url = URL(string: "tel://988") {
            UIApplication.shared.open(url)
        }
    }

    func textCrisisLine() {
        if let url = URL(string: "sms:741741&body=HOME") {
            UIApplication.shared.open(url)
        }
    }

    func openResource(url: String) {
        if let resourceURL = URL(string: url) {
            UIApplication.shared.open(resourceURL)
        }
    }

    func dismissAlert() {
        showCrisisAlert = false
        detectedSeverity = .none
    }
}

// MARK: - Models

enum CrisisSeverity: Int, Comparable {
    case none = 0
    case low = 1
    case moderate = 2
    case high = 3

    static func < (lhs: CrisisSeverity, rhs: CrisisSeverity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .none: return ""
        case .low: return "We're here for you"
        case .moderate: return "You're not alone"
        case .high: return "Immediate support available"
        }
    }

    var message: String {
        switch self {
        case .none: return ""
        case .low:
            return "It sounds like you might be going through a difficult time. Remember, it's okay to ask for help."
        case .moderate:
            return "We noticed you might be struggling. Speaking with someone who understands can help."
        case .high:
            return "Your wellbeing matters. If you're thinking about harming yourself, please reach out to a crisis counselor right now."
        }
    }

    var color: Color {
        switch self {
        case .none: return .clear
        case .low: return .blue
        case .moderate: return .orange
        case .high: return .red
        }
    }
}

struct CrisisResult {
    let severity: CrisisSeverity
    let matchedKeyword: String?
}

// MARK: - Crisis Alert View

struct CrisisAlertView: View {
    @ObservedObject var crisisService = CrisisDetectionService.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 60))
                            .foregroundColor(crisisService.detectedSeverity.color)

                        Text(crisisService.detectedSeverity.title)
                            .font(.title2)
                            .fontWeight(.bold)

                        Text(crisisService.detectedSeverity.message)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top, 20)

                    // Quick actions
                    if crisisService.detectedSeverity >= .moderate {
                        VStack(spacing: 12) {
                            Button(action: crisisService.call988) {
                                HStack {
                                    Image(systemName: "phone.fill")
                                    Text("Call 988 Now")
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }

                            Button(action: crisisService.textCrisisLine) {
                                HStack {
                                    Image(systemName: "message.fill")
                                    Text("Text Crisis Line")
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Resources list
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Support Resources")
                            .font(.headline)
                            .padding(.horizontal)

                        ForEach(CrisisDetectionService.crisisResources) { resource in
                            ResourceCard(resource: resource)
                        }
                    }

                    // Disclaimer
                    Text("Zenith is not a substitute for professional mental health care. If you're in crisis, please contact one of the resources above.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }
            .navigationTitle("Support")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        crisisService.dismissAlert()
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ResourceCard: View {
    let resource: CrisisDetectionService.CrisisResource

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(resource.name)
                    .font(.headline)

                if resource.isAvailable24Hours {
                    Text("24/7")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.green.opacity(0.2))
                        .foregroundColor(.green)
                        .cornerRadius(4)
                }

                Spacer()
            }

            Text(resource.description)
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack(spacing: 16) {
                if let phone = resource.phoneNumber {
                    Button(action: {
                        if let url = URL(string: "tel://\(phone.replacingOccurrences(of: "-", with: ""))") {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        HStack {
                            Image(systemName: "phone.fill")
                            Text(phone)
                        }
                        .font(.subheadline)
                    }
                }

                if let text = resource.textNumber {
                    Button(action: {
                        if let url = URL(string: "sms:\(text)") {
                            UIApplication.shared.open(url)
                        }
                    }) {
                        HStack {
                            Image(systemName: "message.fill")
                            Text("Text \(text)")
                        }
                        .font(.subheadline)
                    }
                }

                if let website = resource.website {
                    Button(action: {
                        CrisisDetectionService.shared.openResource(url: website)
                    }) {
                        HStack {
                            Image(systemName: "globe")
                            Text("Website")
                        }
                        .font(.subheadline)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

#Preview {
    CrisisAlertView()
}
