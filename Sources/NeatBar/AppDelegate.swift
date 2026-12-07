import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var generalWindow: GeneralSettingsWindowController?
    private let menuBar = MenuBarController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Tests hébergés par Xcode : pas de fenêtre ni de demandes de permission.
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        Preferences.registerDefaults()
        buildMenu()
        menuBar.onSettings = { [weak self] in self?.showMainWindow() }
        menuBar.extraItems = { [weak self] in self?.permissionItems() ?? [] }
        NotificationCenter.default.addObserver(forName: Preferences.didChange, object: nil, queue: .main) { [weak self] _ in self?.applyPreferences() }
        // Avant de créer la chope, et seulement au tout premier lancement.
        if !Preferences.loginItemInitialized { MenuBarController.proposeInitialPosition() }
        applyPreferences()

        proposeLoginItemOnce()
        // Quittée pendant que les apps masquées étaient affichées : on les remasque.
        if MenuBarIcons.isRevealed(hidden: Preferences.hiddenApps) { menuBar.reveal(false) }
        // À l'ouverture de session, la barre finit de se construire après nous.
        menuBar.reassertHidden(after: 5)

        // Lancée par l'ouverture de session avec « sans ouvrir la fenêtre » : on reste discret (icône seulement).
        if LoginItem.launchedAtLogin && Preferences.startHidden { return }
        showMainWindow()
    }

    /// Applique les réglages de l'app : thème, icône du Dock, icône de la barre des menus.
    private func applyPreferences() {
        NSApp.appearance = Preferences.theme.appearance
        let policy: NSApplication.ActivationPolicy = Preferences.showDockIcon ? .regular : .accessory
        if NSApp.activationPolicy() != policy {
            NSApp.setActivationPolicy(policy)
            if policy == .regular { NSApp.activate(ignoringOtherApps: true) }
        }
        menuBar.setVisible(Preferences.showMenuBarIcon)
        menuBar.setHover(Preferences.showOnHover)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Relancer l'app (Spotlight, Finder, Dock) rouvre la fenêtre : utile quand la chope est cachée (encoche, trop d'icônes).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    /// Réglage « activé par défaut » : on l'enregistre auprès de macOS au premier lancement seulement.
    private func proposeLoginItemOnce() {
        guard !Preferences.loginItemInitialized else { return }
        Preferences.markLoginItemInitialized()
        do { try LoginItem.setEnabled(true) } catch { NSLog("NeatBar : ouverture à la connexion impossible (%@)", error.localizedDescription) }
    }

    // MARK: Fenêtres

    @objc private func showMainWindow() {
        if generalWindow == nil { generalWindow = GeneralSettingsWindowController(menuBar: menuBar) } else { generalWindow?.refresh() }
        generalWindow?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: Menus

    private func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem(); main.addItem(appItem)
        let app = NSMenu(); appItem.submenu = app
        app.addItem(withTitle: "À propos de NeatBar", action: #selector(showAbout), keyEquivalent: "").target = self
        app.addItem(.separator())
        app.addItem(withTitle: "Réglages de NeatBar…", action: #selector(showMainWindow), keyEquivalent: ",").target = self
        app.addItem(.separator())
        app.addItem(withTitle: "Masquer NeatBar", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Quitter NeatBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let windowItem = NSMenuItem(); main.addItem(windowItem)
        let window = NSMenu(title: "Fenêtre"); windowItem.submenu = window
        window.addItem(withTitle: "Fermer", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        window.addItem(withTitle: "Réduire", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        NSApp.mainMenu = main
        NSApp.windowsMenu = window
    }

    // MARK: Permission

    private func permissionItems() -> [NSMenuItem] {
        guard !Permissions.fullDiskAccessGranted else { return [] }
        let item = NSMenuItem(title: "✗ Accès complet au disque…", action: #selector(openAccess), keyEquivalent: "")
        item.target = self
        return [item]
    }

    @objc private func openAccess() { Permissions.openFullDiskAccess() }

    @objc private func showAbout() {
        let credits = NSAttributedString(
            string: "Développé par Celtiore.\nLogiciel libre et gratuit (licence MIT).\nInspiré par Bartender ; sans affiliation ; réécriture indépendante, aucun code repris.",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.labelColor])
        NSApp.orderFrontStandardAboutPanel(options: [.applicationName: "NeatBar", .credits: credits])
    }
}
