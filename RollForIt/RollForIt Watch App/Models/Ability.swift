import Foundation

/// The four ability scores that make up a character sheet.
/// Kept deliberately small for v1 — see PLAN.md §4.1 / v1 scope.
enum Ability: String, CaseIterable, Codable, Identifiable {
    case stamina
    case wisdom
    case willpower
    case charm

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stamina:   return "Stamina"
        case .wisdom:    return "Wisdom"
        case .willpower: return "Willpower"
        case .charm:     return "Charm"
        }
    }

    /// SF Symbol used throughout the UI for this ability.
    var symbol: String {
        switch self {
        case .stamina:   return "bolt.heart.fill"
        case .wisdom:    return "brain.head.profile"
        case .willpower: return "flame.fill"
        case .charm:     return "sparkles"
        }
    }

    /// A one-line hint for what kinds of decisions map to this ability.
    var blurb: String {
        switch self {
        case .stamina:   return "Exercise, effort, pushing on"
        case .wisdom:    return "Good judgement, patience"
        case .willpower: return "Resisting temptation"
        case .charm:     return "Reaching out, socialising"
        }
    }
}
