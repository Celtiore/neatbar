import AppKit

/// Icône de NeatBar dans la barre des menus. Clic : panneau des icônes masquées (ou, selon le réglage ou avec ⌥,
/// réaffichage dans la barre) ; clic droit : menu.
final class MenuBarController: NSObject, NSMenuDelegate {
    private var item: NSStatusItem?
    private var rehideTimer: Timer?
    private let panel = HiddenPanel()
    private var hover = Hover()
    private var hoverTimer: Timer?
    /// Vrai tant que le panneau ouvert l'a été par le survol : lui seul se referme quand le pointeur s'en va.
    private var openedByHover = false
    var onSettings: () -> Void = {} {
        didSet { panel.onSettings = onSettings }
    }
    /// Éléments propres à l'app, placés avant « Réglages… ».
    var extraItems: () -> [NSMenuItem] = { [] }

    /// Première installation : la chope se place tout à droite, avant les icônes de macOS, jamais perdue près de
    /// l'encoche. Ensuite, la position choisie par ⌘-glisser reste maîtresse.
    static func proposeInitialPosition(in defaults: UserDefaults = .standard) {
        let key = "NSStatusItem Preferred Position NeatBarToggle"
        // 1 = le plus à droite que macOS accepte ; 0 est ignoré.
        if defaults.object(forKey: key) == nil { defaults.set(1, forKey: key) }
    }

    func setHover(_ on: Bool) {
        guard on != (hoverTimer != nil) else { return }
        hoverTimer?.invalidate()
        hover = Hover()
        // Interroger le pointeur cinq fois par seconde suffit et ne demande aucune permission.
        hoverTimer = on ? Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.followPointer() } : nil
    }

    private func followPointer() {
        switch hover.update(inZone: Hover.pointerInZone, inPanel: panel.containsPointer) {
        case .open:
            guard item != nil, !Preferences.hiddenApps.isEmpty, !panel.isOpen, !isRevealed else { return }
            if Preferences.usePanel {
                panel.open()
                openedByHover = true
            } else {
                reveal(true)
            }
        case .leave:
            if openedByHover { panel.close() }
            openedByHover = false
        case nil:
            break
        }
    }

    func setVisible(_ visible: Bool) {
        if visible, item == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            item.autosaveName = "NeatBarToggle"
            item.button?.target = self
            item.button?.action = #selector(clicked(_:))
            item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
            self.item = item
            updateIcon()
        } else if !visible, let item {
            NSStatusBar.system.removeStatusItem(item)
            self.item = nil
        }
    }

    /// Vrai quand des apps masquées par NeatBar sont momentanément affichées.
    private var isRevealed: Bool {
        MenuBarIcons.isRevealed(hidden: Preferences.hiddenApps)
    }

    func updateIcon() {
        item?.button?.image = MugIcon.image(full: !Preferences.hiddenApps.isEmpty && isRevealed)
    }

    /// Affiche (`true`) ou remasque les apps masquées.
    func reveal(_ show: Bool) {
        rehideTimer?.invalidate()
        let hidden = Preferences.hiddenApps
        guard !hidden.isEmpty else { return updateIcon() }
        do { try MenuBarIcons.apply(Dictionary(uniqueKeysWithValues: hidden.map { ($0, show) })) } catch {
            NSLog("NeatBar : écriture de la liste impossible (%@)", error.localizedDescription)
            return onSettings()
        }
        updateIcon()
        if show, Preferences.autoRehide {
            rehideTimer = Timer.scheduledTimer(withTimeInterval: Preferences.rehideDelay, repeats: false) { [weak self] _ in
                self?.rehide()
            }
        }
    }

    /// Avec le survol, on ne retire pas les icônes tant que le pointeur est dessus.
    private func rehide() {
        if Preferences.showOnHover && Hover.pointerInZone {
            rehideTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: false) { [weak self] _ in self?.rehide() }
        } else {
            reveal(false)
        }
    }

    /// Après « Appliquer » : tout ce qui est masqué l'est de nouveau, plus de minuterie en attente.
    func selectionApplied() {
        rehideTimer?.invalidate()
        updateIcon()
        reassertHidden(after: 1)
    }

    /// La barre ne suit pas toujours une icône de macOS déjà notée « masquée » (après son redémarrage ou celui du Mac) :
    /// un aller-retour affiché puis masqué la fait disparaître.
    func reassertHidden(after delay: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, !self.isRevealed else { return }
            let bundles = SystemIcon.allCases.filter { Preferences.hiddenApps.contains($0.id) }.compactMap(\.bundle)
            guard !bundles.isEmpty else { return }
            self.writeList(bundles, allowed: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.writeList(bundles, allowed: false) }
        }
    }

    private func writeList(_ bundles: [String], allowed: Bool) {
        do { try AllowList.apply(Dictionary(uniqueKeysWithValues: bundles.map { ($0, allowed) })) } catch {
            NSLog("NeatBar : écriture de la liste impossible (%@)", error.localizedDescription)
        }
    }

    @objc private func clicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            let menu = NSMenu()
            menu.delegate = self
            item?.menu = menu
            sender.performClick(nil)
            item?.menu = nil
        } else if Preferences.hiddenApps.isEmpty {
            onSettings()
        } else if openedByHover && panel.isOpen && event?.modifierFlags.contains(.option) != true {
            // Déjà ouvert par le survol : le clic le garde ouvert au lieu de le refermer.
            openedByHover = false
        } else if Preferences.usePanel != (event?.modifierFlags.contains(.option) == true) && !isRevealed {
            panel.toggle()
        } else {
            panel.close()
            reveal(!isRevealed)
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if !Preferences.hiddenApps.isEmpty {
            let title = isRevealed ? "Masquer les icônes" : "Afficher les icônes masquées"
            menu.addItem(withTitle: title, action: #selector(toggleFromMenu), keyEquivalent: "").target = self
        }
        let extra = extraItems()
        if !extra.isEmpty { menu.addItem(.separator()); extra.forEach(menu.addItem) }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Relancer la barre des menus", action: #selector(restartBar), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Réglages de NeatBar…", action: #selector(openSettings), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quitter NeatBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func toggleFromMenu() { reveal(!isRevealed) }
    @objc private func openSettings() { onSettings() }
    @objc private func restartBar() {
        AllowList.restartMenuBar()
        reassertHidden(after: 8)
    }
}
