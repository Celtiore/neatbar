import AppKit

/// Seul droit nécessaire : l'accès complet au disque, sans lequel la liste de la barre des menus est illisible.
enum Permissions {
    static var fullDiskAccessGranted: Bool { (try? AllowList.load()) != nil }

    static func openFullDiskAccess() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") else { return }
        NSWorkspace.shared.open(url)
    }
}
