import SwiftUI
import SwiftData

struct InsightsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var journalEntries: [JournalEntry]
    @Query(sort: \CoachSession.createdAt, order: .reverse) private var coachSessions: [CoachSession]
    @Query(sort: \KnowledgeNode.frequency, order: .reverse) private var knowledgeNodes: [KnowledgeNode]
    @Query(sort: \InsightReport.createdAt, order: .reverse) private var reports: [InsightReport]

    @StateObject private var gemini = GeminiService.shared
    @StateObject private var knowledgeGraph = KnowledgeGraphService.shared

    @State private var selectedPeriod: ReportPeriod = .weekly
    @State private var isGenerating = false
    @State private var patterns: [Pattern] = []

    enum ReportPeriod: String, CaseIterable {
        case daily = "Today"
        case weekly = "This Week"
        case monthly = "This Month"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Period selector
                periodSelector

                // Summary card
                if let latestReport = filteredReports.first {
                    summaryCard(report: latestReport)
                } else {
                    generateInsightsCTA
                }

                // Mood trend
                moodTrendSection

                // Top themes
                themesSection

                // Patterns
                if !patterns.isEmpty {
                    patternsSection
                }

                // Breakthroughs
                breakthroughsSection
            }
            .padding(.vertical, Spacing.md)
        }
        .background(Color.zenithBackground)
        .onAppear {
            loadPatterns()
        }
    }

    private var filteredReports: [InsightReport] {
        let reportType: ReportType
        switch selectedPeriod {
        case .daily: reportType = .daily
        case .weekly: reportType = .weekly
        case .monthly: reportType = .monthly
        }
        return reports.filter { $0.reportType == reportType }
    }

    // MARK: - Period Selector

    private var periodSelector: some View {
        Picker("Period", selection: $selectedPeriod) {
            ForEach(ReportPeriod.allCases, id: \.self) { period in
                Text(period.rawValue).tag(period)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, Spacing.md)
    }

    // MARK: - Summary Card

    private func summaryCard(report: InsightReport) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(.calmBlue)
                Text("AI Insights")
                    .font(.zenithHeadline)

                Spacer()

                Text(report.createdAt.relativeDescription)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Text(report.summary)
                .font(.zenithBody)

            // Key stats
            HStack(spacing: Spacing.md) {
                InsightStat(
                    label: "Sessions",
                    value: "\(report.growthSessionsCount)",
                    icon: "chart.bar.fill"
                )

                InsightStat(
                    label: "Climbed",
                    value: "\(Int(report.mountainClimbed)) ft",
                    icon: "mountain.2.fill"
                )
            }

            // Recommendations
            if !report.recommendations.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text("Recommendations")
                        .font(.zenithSubheadline)
                        .fontWeight(.medium)

                    ForEach(report.recommendations, id: \.self) { recommendation in
                        HStack(alignment: .top, spacing: Spacing.sm) {
                            Image(systemName: "lightbulb.fill")
                                .foregroundColor(.yellow)
                                .font(.caption)

                            Text(recommendation)
                                .font(.zenithCaption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .zenithCard()
        .padding(.horizontal, Spacing.md)
    }

    // MARK: - Generate Insights CTA

    private var generateInsightsCTA: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "wand.and.stars")
                .font(.system(size: 40))
                .foregroundColor(.calmBlue)

            Text("Generate Your Insights")
                .font(.zenithHeadline)

            Text("Get personalized insights based on your recent activity")
                .font(.zenithBody)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button {
                generateInsights()
            } label: {
                HStack {
                    if isGenerating {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "sparkles")
                    }
                    Text(isGenerating ? "Analyzing..." : "Generate")
                }
            }
            .buttonStyle(ZenithPrimaryButtonStyle(isEnabled: !isGenerating))
            .disabled(isGenerating)
            .frame(width: 200)
        }
        .zenithCard()
        .padding(.horizontal, Spacing.md)
    }

    // MARK: - Mood Trend Section

    private var moodTrendSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Mood Trend")

            VStack(alignment: .leading, spacing: Spacing.md) {
                // Simplified mood chart
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(moodData.indices, id: \.self) { index in
                        VStack {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(moodColor(for: moodData[index]))
                                .frame(width: 20, height: CGFloat(moodData[index] * 60 + 10))
                        }
                    }
                }
                .frame(height: 80)
                .frame(maxWidth: .infinity)

                // Legend
                HStack {
                    ForEach(["Challenging", "Mixed", "Neutral", "Positive"], id: \.self) { label in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(legendColor(for: label))
                                .frame(width: 8, height: 8)
                            Text(label)
                                .font(.zenithCaption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                }
            }
            .zenithCard()
            .padding(.horizontal, Spacing.md)
        }
    }

    private var moodData: [Double] {
        // Get last 7 days of journal entries
        let calendar = Calendar.current
        return (0..<7).reversed().map { daysAgo in
            let date = calendar.date(byAdding: .day, value: -daysAgo, to: Date())!
            let dayStart = calendar.startOfDay(for: date)
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart)!

            let dayEntries = journalEntries.filter { $0.createdAt >= dayStart && $0.createdAt < dayEnd }

            if dayEntries.isEmpty {
                return 0.5
            }

            return dayEntries.map { $0.sentimentScore }.reduce(0, +) / Double(dayEntries.count)
        }
    }

    private func moodColor(for score: Double) -> Color {
        switch score {
        case 0..<0.3: return .red
        case 0.3..<0.5: return .orange
        case 0.5..<0.7: return .yellow
        default: return .green
        }
    }

    private func legendColor(for label: String) -> Color {
        switch label {
        case "Challenging": return .red
        case "Mixed": return .orange
        case "Neutral": return .yellow
        case "Positive": return .green
        default: return .gray
        }
    }

    // MARK: - Themes Section

    private var themesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Top Themes")

            if knowledgeNodes.isEmpty {
                Text("Start journaling to discover your themes")
                    .font(.zenithBody)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(Spacing.lg)
                    .background(Color.zenithCard)
                    .cornerRadius(CornerRadius.medium)
                    .padding(.horizontal, Spacing.md)
            } else {
                VStack(spacing: Spacing.sm) {
                    ForEach(knowledgeNodes.prefix(5)) { node in
                        ThemeRow(node: node)
                    }
                }
                .zenithCard()
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Patterns Section

    private var patternsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Patterns Detected")

            ForEach(patterns) { pattern in
                PatternCard(pattern: pattern)
            }
            .padding(.horizontal, Spacing.md)
        }
    }

    // MARK: - Breakthroughs Section

    private var breakthroughsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionHeader(title: "Recent Breakthroughs")

            let breakthroughNodes = knowledgeNodes.filter { $0.nodeType == .breakthrough }

            if breakthroughNodes.isEmpty {
                VStack(spacing: Spacing.sm) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 30))
                        .foregroundColor(.yellow.opacity(0.5))

                    Text("Breakthroughs will appear here")
                        .font(.zenithBody)
                        .foregroundColor(.secondary)

                    Text("Keep reflecting and growing!")
                        .font(.zenithCaption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(Spacing.lg)
                .background(Color.zenithCard)
                .cornerRadius(CornerRadius.medium)
                .padding(.horizontal, Spacing.md)
            } else {
                ForEach(breakthroughNodes.prefix(3)) { node in
                    BreakthroughCard(node: node)
                }
                .padding(.horizontal, Spacing.md)
            }
        }
    }

    // MARK: - Actions

    private func loadPatterns() {
        Task {
            do {
                patterns = try await knowledgeGraph.detectPatterns(modelContext: modelContext)
            } catch {
                print("Failed to load patterns: \(error)")
            }
        }
    }

    private func generateInsights() {
        Task {
            await MainActor.run { isGenerating = true }
            defer { Task { @MainActor in isGenerating = false } }

            do {
                let journalSummaries = journalEntries.prefix(10).compactMap { $0.solutionFocusedSummary }
                let sessionSummaries = coachSessions.prefix(5).compactMap { $0.summary }

                let meditationCount = filteredMeditations.count

                let period = selectedPeriod.rawValue

                let insights = try await gemini.generateInsightReport(
                    journalEntries: journalSummaries,
                    coachSessions: sessionSummaries,
                    meditationsCompleted: meditationCount,
                    period: period
                )

                let reportType: ReportType
                switch selectedPeriod {
                case .daily: reportType = .daily
                case .weekly: reportType = .weekly
                case .monthly: reportType = .monthly
                }

                let report = InsightReport(
                    reportType: reportType,
                    periodStart: periodStartDate,
                    periodEnd: Date()
                )
                report.summary = insights.summary
                report.keyThemes = insights.keyThemes
                report.breakthroughs = insights.breakthroughs
                report.recommendations = insights.recommendations

                await MainActor.run {
                    modelContext.insert(report)
                }
            } catch {
                print("Failed to generate insights: \(error)")
            }
        }
    }

    private var filteredMeditations: [Meditation] {
        []  // Placeholder - would filter by period
    }

    private var periodStartDate: Date {
        let calendar = Calendar.current
        switch selectedPeriod {
        case .daily:
            return calendar.startOfDay(for: Date())
        case .weekly:
            return calendar.date(byAdding: .day, value: -7, to: Date())!
        case .monthly:
            return calendar.date(byAdding: .month, value: -1, to: Date())!
        }
    }
}

// MARK: - Supporting Views

struct InsightStat: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: icon)
                .foregroundColor(.calmBlue)

            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.zenithHeadline)
                    .fontWeight(.bold)
                Text(label)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct ThemeRow: View {
    let node: KnowledgeNode

    var body: some View {
        HStack {
            Text(node.theme.capitalized)
                .font(.zenithSubheadline)

            Spacer()

            HStack(spacing: Spacing.xs) {
                Text("\(node.frequency)x")
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)

                SentimentIndicator(score: node.sentimentScore)
            }
        }
        .padding(.vertical, Spacing.xs)
    }
}

struct PatternCard: View {
    let pattern: Pattern

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: patternIcon)
                .foregroundColor(patternColor)
                .font(.system(size: 20))
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(pattern.theme.capitalized)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                Text(pattern.description)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(Spacing.md)
        .background(patternColor.opacity(0.1))
        .cornerRadius(CornerRadius.medium)
    }

    private var patternIcon: String {
        switch pattern.type {
        case .recurring: return "arrow.triangle.2.circlepath"
        case .sentiment: return "heart.fill"
        case .breakthrough: return "star.fill"
        case .challenge: return "exclamationmark.triangle"
        }
    }

    private var patternColor: Color {
        switch pattern.type {
        case .recurring: return .blue
        case .sentiment: return pattern.sentiment > 0.5 ? .green : .orange
        case .breakthrough: return .yellow
        case .challenge: return .red
        }
    }
}

struct BreakthroughCard: View {
    let node: KnowledgeNode

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "star.fill")
                .foregroundColor(.yellow)

            VStack(alignment: .leading, spacing: 2) {
                Text(node.theme.capitalized)
                    .font(.zenithSubheadline)
                    .fontWeight(.medium)

                Text(node.content)
                    .font(.zenithCaption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(Spacing.md)
        .background(Color.yellow.opacity(0.1))
        .cornerRadius(CornerRadius.medium)
    }
}

#Preview {
    InsightsView()
        .modelContainer(for: [JournalEntry.self, CoachSession.self, KnowledgeNode.self, InsightReport.self], inMemory: true)
}
