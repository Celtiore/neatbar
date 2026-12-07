import Foundation

/// Icônes de macOS que NeatBar sait masquer à chaud (non documenté).
enum SystemIcon: String, CaseIterable {
    // Ordre de la liste des Réglages Système.
    case spotlight = "Spotlight", wifi = "WiFi", bluetooth = "Bluetooth", battery = "Battery", airDrop = "AirDrop", focus = "FocusModes",
         mirroring = "ScreenMirroring", display = "Display", sound = "Sound", nowPlaying = "NowPlaying",
         user = "UserSwitcher", textInput = "TextInput", timeMachine = "TimeMachine", keyboard = "KeyboardBrightness",
         timer = "Timer", weather = "Weather"

    /// Programme qui porte l'icône, pour celles que seule la liste des apps de macOS sait retirer.
    var bundle: String? {
        switch self {
        case .spotlight: return "com.apple.campo"
        case .textInput: return "com.apple.TextInputMenuAgent"
        case .timeMachine: return "com.apple.systemuiserver"
        case .weather: return "com.apple.weather.menu"
        default: return nil
        }
    }

    static let bundles = Set(allCases.compactMap(\.bundle))

    private static let prefix = "system:"
    private static let domain = "com.apple.controlcenter"
    private static let hiddenMode = 24, shownMode = 18, whenActiveMode = 2, offMode = 8

    /// Identifiant rangé avec ceux des apps masquées.
    var id: String { Self.prefix + rawValue }

    init?(id: String) {
        guard id.hasPrefix(Self.prefix) else { return nil }
        self.init(rawValue: String(id.dropFirst(Self.prefix.count)))
    }

    var label: String {
        switch self {
        case .spotlight: return "Spotlight"
        case .textInput: return "Saisie de texte"
        case .timeMachine: return "Time Machine"
        case .weather: return "Météo"
        case .wifi: return "Wi-Fi"
        case .bluetooth: return "Bluetooth"
        case .battery: return "Batterie"
        case .airDrop: return "AirDrop"
        case .focus: return "Concentration"
        case .mirroring: return "Recopie de l'écran"
        case .display: return "Moniteur"
        case .sound: return "Son"
        case .nowPlaying: return "À l'écoute"
        case .user: return "Permutation d'utilisateur"
        case .keyboard: return "Luminosité du clavier"
        case .timer: return "Minuteur"
        }
    }

    var symbol: String {
        switch self {
        case .spotlight: return "magnifyingglass"
        case .textInput: return "keyboard"
        case .timeMachine: return "clock.arrow.circlepath"
        case .weather: return "cloud.sun"
        case .wifi: return "wifi"
        case .bluetooth: return "dot.radiowaves.left.and.right"
        case .battery: return "battery.100"
        case .airDrop: return "airplayaudio"
        case .focus: return "moon.fill"
        case .mirroring: return "rectangle.on.rectangle"
        case .display: return "display"
        case .sound: return "speaker.wave.2.fill"
        case .nowPlaying: return "play.circle"
        case .user: return "person.crop.circle"
        case .keyboard: return "light.max"
        case .timer: return "timer"
        }
    }

    /// Ce qu'ouvre un clic dans le panneau.
    var settingsURL: URL {
        let pane: String
        switch self {
        case .weather: return URL(fileURLWithPath: "/System/Applications/Weather.app")
        case .spotlight: pane = "com.apple.Spotlight-Settings.extension"
        case .textInput: pane = "com.apple.Keyboard-Settings.extension"
        case .timeMachine: pane = "com.apple.Time-Machine-Settings.extension"
        case .wifi: pane = "com.apple.wifi-settings-extension"
        case .bluetooth: pane = "com.apple.BluetoothSettings"
        case .battery: pane = "com.apple.Battery-Settings.extension"
        case .airDrop: pane = "com.apple.AirDrop-Handoff-Settings.extension"
        case .focus: pane = "com.apple.Focus-Settings.extension"
        case .mirroring, .display: pane = "com.apple.Displays-Settings.extension"
        case .sound: pane = "com.apple.Sound-Settings.extension"
        case .user: pane = "com.apple.Users-Groups-Settings.extension"
        case .keyboard: pane = "com.apple.Keyboard-Settings.extension"
        case .nowPlaying, .timer: pane = "com.apple.ControlCenter-Settings.extension"
        }
        return URL(string: "x-apple.systempreferences:\(pane)")!
    }

    /// Réglage de macOS tant que rien n'est enregistré.
    var defaultMode: Int {
        switch self {
        case .wifi, .battery, .sound, .user: return Self.shownMode
        case .focus, .mirroring, .display, .timer: return Self.whenActiveMode
        case .bluetooth, .airDrop, .nowPlaying, .keyboard: return Self.offMode
        case .spotlight, .textInput, .timeMachine, .weather: return Self.shownMode
        }
    }

    /// Le mode de macOS porte le bit 8 quand l'icône est retirée de la barre.
    static func isShown(mode: Int) -> Bool { mode & 8 == 0 }

    private var mode: Int {
        CFPreferencesSynchronize(Self.domain as CFString, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        return CFPreferencesCopyValue(rawValue as CFString, Self.domain as CFString,
                                      kCFPreferencesCurrentUser, kCFPreferencesCurrentHost) as? Int ?? defaultMode
    }

    /// Affichée tant qu'une des fiches qui la concernent l'autorise, ou qu'aucune n'existe.
    static func isShown(bundle: String, in entries: [AllowList.Entry]) -> Bool {
        let matching = entries.filter { $0.id == bundle || $0.hosts.contains(bundle) }
        return matching.isEmpty || matching.contains(where: \.isAllowed)
    }

    var isShown: Bool {
        guard let bundle else { return Self.isShown(mode: mode) }
        return Self.isShown(bundle: bundle, in: (try? AllowList.load()) ?? [])
    }

    /// Masque, ou remet le mode d'avant (« Toujours afficher » ou « Afficher si actif »).
    func setShown(_ shown: Bool) throws {
        if let bundle { return try AllowList.apply([bundle: shown]) }
        let key = "systemMode.\(rawValue)"
        let current = mode
        if !shown, Self.isShown(mode: current) { UserDefaults.standard.set(current, forKey: key) }
        let usual = Self.isShown(mode: defaultMode) ? defaultMode : Self.shownMode
        let target = shown ? (UserDefaults.standard.object(forKey: key) as? Int ?? usual) : Self.hiddenMode
        _ = try AllowList.run("/usr/bin/defaults", ["-currentHost", "write", Self.domain, rawValue, "-int", String(target)])
    }
}

/// Apps et icônes système, vues comme une seule liste d'identifiants.
enum MenuBarIcons {
    static func apply(_ changes: [String: Bool]) throws {
        // Apps et icônes portées par un programme : une seule écriture de la liste.
        var list: [String: Bool] = [:]
        for (id, shown) in changes {
            guard let icon = SystemIcon(id: id) else { list[id] = shown; continue }
            if let bundle = icon.bundle { list[bundle] = shown } else { try icon.setShown(shown) }
        }
        if !list.isEmpty { try AllowList.apply(list) }
    }

    /// Vrai si au moins une icône masquée par NeatBar est actuellement affichée.
    static func isRevealed(hidden: Set<String>) -> Bool {
        AllowList.isRevealed((try? AllowList.load()) ?? [], hidden: hidden)
            || SystemIcon.allCases.contains { hidden.contains($0.id) && $0.isShown }
    }
}
