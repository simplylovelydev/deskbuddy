import SwiftUI
import Combine

enum BubbleTheme: String, CaseIterable, Identifiable {
    case classicCream = "Cream"
    case darkTerminal = "Dark"
    case sakuraPink = "Sakura"

    var id: String { rawValue }

    var bgColor: Color {
        switch self {
        case .classicCream: return Color(red: 0.98, green: 0.96, blue: 0.90)
        case .darkTerminal: return Color(red: 0.11, green: 0.11, blue: 0.14)
        case .sakuraPink:   return Color(red: 1.00, green: 0.91, blue: 0.94)
        }
    }

    var borderColor: Color {
        switch self {
        case .classicCream: return Color(red: 0.15, green: 0.12, blue: 0.10)
        case .darkTerminal: return Color(red: 0.35, green: 0.95, blue: 0.65)
        case .sakuraPink:   return Color(red: 0.85, green: 0.25, blue: 0.45)
        }
    }

    var textColor: Color {
        switch self {
        case .classicCream: return Color(red: 0.15, green: 0.12, blue: 0.10)
        case .darkTerminal: return Color(red: 0.35, green: 0.95, blue: 0.65)
        case .sakuraPink:   return Color(red: 0.35, green: 0.10, blue: 0.20)
        }
    }
}

enum BuddyPersona: String, CaseIterable, Identifiable {
    case gf = "GF"
    case bf = "BF"

    var id: String { rawValue }
}

final class BuddySettings: ObservableObject {
    static let shared = BuddySettings()

    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding: Bool = false
    @AppStorage("buddyName") var buddyName: String = "Nikky"
    @AppStorage("activeAvatar") var activeAvatar: Bool = true
    @AppStorage("ambientCheckInMinutes") var ambientCheckInMinutes: Int = 5
    @AppStorage("followCursor") var followCursor: Bool = true
    @AppStorage("screenReactionsEnabled") var screenReactionsEnabled: Bool = true
    @AppStorage("aiCheckInterval") var aiCheckInterval: Double = 10.0
    @AppStorage("followSpeed") var followSpeed: Double = 0.08
    @AppStorage("spriteSize") var spriteSize: Double = 112.0
    @AppStorage("bubbleThemeRaw") var bubbleThemeRaw: String = BubbleTheme.classicCream.rawValue
    @AppStorage("personaRaw") var personaRaw: String = BuddyPersona.gf.rawValue

    var displayName: String {
        let trimmed = buddyName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Buddy" : trimmed
    }

    var studioTitle: String {
        "\(displayName)'s Studio"
    }

    var bubbleTheme: BubbleTheme {
        get { BubbleTheme(rawValue: bubbleThemeRaw) ?? .classicCream }
        set { bubbleThemeRaw = newValue.rawValue; objectWillChange.send() }
    }

    var persona: BuddyPersona {
        get { BuddyPersona(rawValue: personaRaw) ?? .gf }
        set { personaRaw = newValue.rawValue; objectWillChange.send() }
    }
}
