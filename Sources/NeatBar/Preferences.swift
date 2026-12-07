import AppKit

/// Réglages de l'app elle-même : icônes, thème, comportement de la chope.
/// Stockés dans les préférences de l'utilisateur. « Ouvrir à l'ouverture de session » n'est pas ici : son état réel est
/// celui de macOS (`LoginItem`).
enum Preferences {
    enum Theme: String, CaseIterable {
        case automatic, light, dark

        var label: String {
            switch self {
            case .automatic: return "Automatique"
            case .light: return "Clair"
            case .dark: return "Sombre"
            }
        }

        /// nil = suivre le système.
        var appearance: NSAppearance? {
            switch self {
            case .automatic: return nil
            case .light: return NSAppearance(named: .aqua)
            case .dark: return NSAppearance(named: .darkAqua)
            }
        }
    }

    static let didChange = Notification.Name("com.celtiore.neatbar.preferencesDidChange")

    /// Remplaçable dans les tests.
    static var defaults = UserDefaults.standard

    private enum Key {
        static let menuBar = "showMenuBarIcon", dock = "showDockIcon", theme = "theme"
        static let startHidden = "startHidden", loginInitialized = "loginItemInitialized"
        static let autoRehide = "autoRehide", rehideDelay = "rehideDelay", hiddenApps = "hiddenApps"
    }

    static func registerDefaults() {
        defaults.register(defaults: [
            Key.menuBar: true, Key.dock: true, Key.theme: Theme.automatic.rawValue,
            Key.startHidden: true, Key.autoRehide: true, Key.rehideDelay: 5.0,
        ])
        normalize()
    }

    private static func set(_ value: Any, for key: String) {
        defaults.set(value, forKey: key)
        NotificationCenter.default.post(name: didChange, object: nil)
    }

    static var showMenuBarIcon: Bool { defaults.bool(forKey: Key.menuBar) }
    static var showDockIcon: Bool { defaults.bool(forKey: Key.dock) }
    /// Au lancement par l'ouverture de session : ne pas ouvrir la fenêtre.
    static var startHidden: Bool { defaults.bool(forKey: Key.startHidden) }
    static var theme: Theme { Theme(rawValue: defaults.string(forKey: Key.theme) ?? "") ?? .automatic }

    /// Apps masquées depuis NeatBar : ce sont elles que la chope réaffiche, pas celles désactivées ailleurs.
    /// Clic sur la chope : panneau sous la barre (par défaut) ou réaffichage dans la barre.
    static var usePanel: Bool { UserDefaults.standard.object(forKey: "usePanel") as? Bool ?? true }
    static func setUsePanel(_ value: Bool) { UserDefaults.standard.set(value, forKey: "usePanel") }

    /// Ouvrir en posant le pointeur sur la barre des menus (désactivé par défaut).
    static var showOnHover: Bool { defaults.bool(forKey: "showOnHover") }
    static func setShowOnHover(_ on: Bool) { set(on, for: "showOnHover") }

    static var hiddenApps: Set<String> { Set(defaults.stringArray(forKey: Key.hiddenApps) ?? []) }
    static func setHiddenApps(_ ids: Set<String>) { set(ids.sorted(), for: Key.hiddenApps) }

    /// Remasquer automatiquement les icônes après un délai (secondes).
    static var autoRehide: Bool { defaults.bool(forKey: Key.autoRehide) }
    static var rehideDelay: Double { min(60, max(1, defaults.double(forKey: Key.rehideDelay))) }
    static func setAutoRehide(_ on: Bool) { set(on, for: Key.autoRehide) }
    static func setRehideDelay(_ seconds: Double) { set(seconds, for: Key.rehideDelay) }

    static func setStartHidden(_ on: Bool) { set(on, for: Key.startHidden) }
    static func setTheme(_ theme: Theme) { set(theme.rawValue, for: Key.theme) }

    /// Retourne vrai si l'autre icône a dû être réactivée : sans icône dans le Dock ni dans la barre des menus,
    /// l'app serait inaccessible.
    @discardableResult
    static func setShowMenuBarIcon(_ on: Bool) -> Bool {
        var adjusted = false
        if !on && !showDockIcon { defaults.set(true, forKey: Key.dock); adjusted = true }
        set(on, for: Key.menuBar)
        return adjusted
    }

    @discardableResult
    static func setShowDockIcon(_ on: Bool) -> Bool {
        var adjusted = false
        if !on && !showMenuBarIcon { defaults.set(true, forKey: Key.menuBar); adjusted = true }
        set(on, for: Key.dock)
        return adjusted
    }

    /// Ouverture à la connexion activée par défaut : proposée une seule fois, au premier lancement ; l'utilisateur garde la main ensuite.
    static var loginItemInitialized: Bool { defaults.bool(forKey: Key.loginInitialized) }
    static func markLoginItemInitialized() { defaults.set(true, forKey: Key.loginInitialized) }

    /// Réglages incohérents (édités à la main) : au moins une icône.
    static func normalize() {
        if !showMenuBarIcon && !showDockIcon { defaults.set(true, forKey: Key.dock) }
    }
}
