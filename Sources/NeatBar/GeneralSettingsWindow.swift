import AppKit
import SwiftUI

/// Fenêtre unique de l'app (⌘,) ; son contenu est `SettingsView`.
final class GeneralSettingsWindowController: NSWindowController {
    private let model: SettingsModel
    private var observers: [NSObjectProtocol] = []

    init(menuBar: MenuBarController) {
        model = SettingsModel(menuBar: menuBar)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 620, height: 660),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.title = "NeatBar"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: SettingsView(model: model))
        window.minSize = NSSize(width: 580, height: 460)
        window.setContentSize(NSSize(width: 620, height: 660))
        super.init(window: window)
        window.center()
        refresh()
        // L'utilisateur peut avoir changé un réglage dans Réglages Système : on relit au retour.
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil,
                                                                queue: .main) { [weak self] _ in self?.refresh() })
    }

    required init?(coder: NSCoder) { nil }

    deinit { observers.forEach(NotificationCenter.default.removeObserver) }

    func refresh() { model.refresh() }

    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        // Sans cela, la recherche prend la main à l'ouverture et macOS y déploie ses suggestions par-dessus la liste.
        DispatchQueue.main.async { [weak self] in self?.window?.makeFirstResponder(nil) }
    }
}
