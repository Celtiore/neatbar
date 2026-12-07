import AppKit
import ServiceManagement

/// Ouverture automatique à la connexion. L'état affiché est toujours celui de macOS (l'utilisateur peut le changer
/// dans Réglages Système › Général › Ouverture) : on ne le mémorise pas.
enum LoginItem {
    enum State: Equatable { case enabled, disabled, requiresApproval }

    static var state: State {
        switch SMAppService.mainApp.status {
        case .enabled: return .enabled
        case .requiresApproval: return .requiresApproval
        default: return .disabled
        }
    }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }

    static func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }

    /// Vrai si macOS vient de lancer l'app à l'ouverture de session (et non l'utilisateur).
    static var launchedAtLogin: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == AEEventID(kAEOpenApplication) else { return false }
        return event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
    }
}
