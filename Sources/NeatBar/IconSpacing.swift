import Foundation

/// Espacement des icônes de la barre des menus : réglage global de macOS (`NSStatusItemSpacing` et
/// `NSStatusItemSelectionPadding`, domaine global), pris en compte à la prochaine ouverture de session.
/// Resserrer libère de la place : sur un Mac à encoche, les icônes qui ne rentrent pas disparaissent.
enum IconSpacing: String, CaseIterable {
    case standard, tight, tighter

    var label: String {
        switch self {
        case .standard: return "Par défaut"
        case .tight: return "Serré"
        case .tighter: return "Très serré"
        }
    }

    /// nil = valeur de macOS (les deux clés sont retirées).
    var points: Int? {
        switch self {
        case .standard: return nil
        case .tight: return 8
        case .tighter: return 4
        }
    }

    private static let keys = ["NSStatusItemSpacing", "NSStatusItemSelectionPadding"]

    static var current: IconSpacing {
        let stored = CFPreferencesCopyValue(keys[0] as CFString, kCFPreferencesAnyApplication,
                                            kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? Int
        return allCases.first { $0.points == stored } ?? .standard
    }

    func apply() {
        for key in Self.keys {
            let value: CFPropertyList? = points.map { $0 as CFNumber }
            CFPreferencesSetValue(key as CFString, value, kCFPreferencesAnyApplication,
                                  kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        }
        CFPreferencesSynchronize(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }
}
