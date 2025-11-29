import SwiftUI

/// Theme manager for consistent styling across the app
final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var isDarkMode: Bool {
        didSet {
            UserDefaults.standard.set(isDarkMode, forKey: "isDarkMode")
        }
    }

    var colorScheme: ColorScheme? {
        isDarkMode ? .dark : .light
    }

    private init() {
        self.isDarkMode = UserDefaults.standard.bool(forKey: "isDarkMode")
    }

    func toggle() {
        isDarkMode.toggle()
    }
}

// MARK: - Color Palette

extension Color {
    // Primary brand colors
    static let zenithPrimary = Color("ZenithPrimary", bundle: nil)
    static let zenithSecondary = Color("ZenithSecondary", bundle: nil)
    static let zenithAccent = Color("ZenithAccent", bundle: nil)

    // Semantic colors with fallbacks
    static let zenithBackground = Color(uiColor: .systemBackground)
    static let zenithSurface = Color(uiColor: .secondarySystemBackground)
    static let zenithCard = Color(uiColor: .tertiarySystemBackground)

    // Gradient colors
    static let mountainBase = Color(red: 0.2, green: 0.3, blue: 0.4)
    static let mountainPeak = Color(red: 0.6, green: 0.7, blue: 0.9)
    static let sunriseGold = Color(red: 1.0, green: 0.85, blue: 0.6)
    static let calmBlue = Color(red: 0.4, green: 0.6, blue: 0.8)
    static let serenePurple = Color(red: 0.5, green: 0.4, blue: 0.7)
    static let forestGreen = Color(red: 0.3, green: 0.5, blue: 0.4)
    static let warmCoral = Color(red: 0.95, green: 0.6, blue: 0.5)

    // Mood colors
    static func moodColor(for mood: Mood) -> Color {
        mood.color
    }

    // Coach colors
    static func coachColor(for coach: CoachType) -> Color {
        coach.color
    }
}

// MARK: - Gradients

extension LinearGradient {
    static let mountainGradient = LinearGradient(
        colors: [.mountainBase, .mountainPeak, .sunriseGold.opacity(0.3)],
        startPoint: .bottom,
        endPoint: .top
    )

    static let cardGradient = LinearGradient(
        colors: [.zenithSurface, .zenithCard],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let primaryGradient = LinearGradient(
        colors: [.calmBlue, .serenePurple],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let sunriseGradient = LinearGradient(
        colors: [.orange.opacity(0.8), .sunriseGold, .yellow.opacity(0.6)],
        startPoint: .bottom,
        endPoint: .top
    )

    static let nightSkyGradient = LinearGradient(
        colors: [Color(red: 0.1, green: 0.1, blue: 0.2), Color(red: 0.2, green: 0.2, blue: 0.4)],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - Typography

extension Font {
    static let zenithLargeTitle = Font.system(size: 34, weight: .bold, design: .rounded)
    static let zenithTitle = Font.system(size: 28, weight: .bold, design: .rounded)
    static let zenithTitle2 = Font.system(size: 22, weight: .semibold, design: .rounded)
    static let zenithTitle3 = Font.system(size: 20, weight: .semibold, design: .rounded)
    static let zenithHeadline = Font.system(size: 17, weight: .semibold, design: .rounded)
    static let zenithBody = Font.system(size: 17, weight: .regular, design: .default)
    static let zenithCallout = Font.system(size: 16, weight: .regular, design: .default)
    static let zenithSubheadline = Font.system(size: 15, weight: .regular, design: .default)
    static let zenithFootnote = Font.system(size: 13, weight: .regular, design: .default)
    static let zenithCaption = Font.system(size: 12, weight: .regular, design: .default)

    // Meditation specific
    static let meditationTitle = Font.system(size: 24, weight: .light, design: .serif)
    static let meditationBody = Font.system(size: 18, weight: .light, design: .serif)
}

// MARK: - Spacing

enum Spacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
}

// MARK: - Corner Radius

enum CornerRadius {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let extraLarge: CGFloat = 24
    static let circular: CGFloat = .infinity
}

// MARK: - Shadows

extension View {
    func zenithShadow(radius: CGFloat = 10, y: CGFloat = 4) -> some View {
        self.shadow(color: .black.opacity(0.1), radius: radius, x: 0, y: y)
    }

    func zenithCardShadow() -> some View {
        self.shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Button Styles

struct ZenithPrimaryButtonStyle: ButtonStyle {
    var isEnabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.zenithHeadline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(isEnabled ? LinearGradient.primaryGradient : LinearGradient(colors: [.gray], startPoint: .leading, endPoint: .trailing))
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct ZenithSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.zenithHeadline)
            .foregroundColor(.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(Color.primary.opacity(0.3), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct ZenithIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.primary)
            .padding(Spacing.sm)
            .background(
                Circle()
                    .fill(Color.zenithSurface)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Card Style

struct ZenithCardModifier: ViewModifier {
    var padding: CGFloat = Spacing.md

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.zenithCard)
            .cornerRadius(CornerRadius.large)
            .zenithCardShadow()
    }
}

extension View {
    func zenithCard(padding: CGFloat = Spacing.md) -> some View {
        modifier(ZenithCardModifier(padding: padding))
    }
}

// MARK: - Animation

extension Animation {
    static let zenithSpring = Animation.spring(response: 0.4, dampingFraction: 0.7)
    static let zenithEaseOut = Animation.easeOut(duration: 0.3)
    static let zenithBounce = Animation.interpolatingSpring(stiffness: 200, damping: 15)

    // Breathing animation for meditation
    static func breathe(inhale: Double = 4, exhale: Double = 6) -> Animation {
        .easeInOut(duration: inhale + exhale).repeatForever(autoreverses: false)
    }
}

// MARK: - Haptics

enum HapticFeedback {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func heavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
