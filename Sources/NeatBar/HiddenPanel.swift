import AppKit
import SwiftUI

/// Petite barre sous la barre des menus avec les icônes masquées.
final class HiddenPanel {
    struct Item: Identifiable, Equatable {
        let id: String
        let name: String
        var path = ""
        var symbol: String? = nil
    }

    private var panel: NSPanel?
    private var monitor: Any?
    var onSettings: () -> Void = {}

    var isOpen: Bool { panel != nil }

    /// Apps masquées en cours d'exécution (les autres n'ont pas d'icône), puis icônes système masquées.
    static func items(hidden: Set<String>, entries: [AllowList.Entry], running: Set<String>,
                      app: (String) -> (name: String, path: String)?) -> [Item] {
        let apps = entries.compactMap { entry -> Item? in
            guard hidden.contains(entry.id), !running.isDisjoint(with: [entry.id] + entry.hosts), let found = app(entry.id) else { return nil }
            return Item(id: entry.id, name: found.name, path: found.path)
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        return apps + SystemIcon.allCases.filter { hidden.contains($0.id) }.map { Item(id: $0.id, name: $0.label, symbol: $0.symbol) }
    }

    func toggle() { isOpen ? close() : show() }

    func open() { if !isOpen { show() } }

    var containsPointer: Bool { panel.map { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? false }

    func close() {
        panel?.orderOut(nil)
        panel = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func show() {
        let items = Self.items(hidden: Preferences.hiddenApps, entries: (try? AllowList.load()) ?? [],
                               running: Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))) { id in
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return nil }
            return (FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: ""), url.path)
        }
        let view = NSHostingView(rootView: PanelView(items: items, pick: { [weak self] in self?.pick($0) },
                                                     settings: { [weak self] in self?.close(); self?.onSettings() }))
        let size = view.fittingSize
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = view
        // Sous le pointeur, qui vient de cliquer la chope, sans sortir de l'écran.
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        if let area = screen?.visibleFrame {
            let x = min(max(mouse.x - size.width / 2, area.minX + 8), area.maxX - size.width - 8)
            panel.setFrameOrigin(NSPoint(x: x, y: area.maxY - size.height - 4))
        }
        panel.orderFrontRegardless()
        self.panel = panel
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            // Un clic sur la barre des menus est laissé à la chope, qui referme elle-même.
            let point = NSEvent.mouseLocation
            if NSScreen.screens.contains(where: { NSMouseInRect(point, $0.frame, false) && point.y > $0.visibleFrame.maxY }) { return }
            self?.close()
        }
    }

    /// Ouvre l'application (ou la ramène au premier plan) ; pour une icône système, sa page de réglages.
    /// L'icône reste masquée.
    private func pick(_ item: Item) {
        close()
        if let icon = SystemIcon(id: item.id) {
            NSWorkspace.shared.open(icon.settingsURL)
        } else {
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: item.path), configuration: NSWorkspace.OpenConfiguration()) { _, error in
                if let error { NSLog("NeatBar : ouverture de %@ impossible (%@)", item.name, error.localizedDescription) }
            }
        }
    }
}

private struct PanelView: View {
    let items: [HiddenPanel.Item]
    let pick: (HiddenPanel.Item) -> Void
    let settings: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            if items.isEmpty {
                Text("Rien à afficher").font(.system(size: 12)).foregroundColor(.secondary).padding(.horizontal, 6)
            }
            ForEach(items) { item in
                Button { pick(item) } label: {
                    Group {
                        if let symbol = item.symbol {
                            Image(systemName: symbol).font(.system(size: 15))
                        } else {
                            Image(nsImage: NSWorkspace.shared.icon(forFile: item.path)).resizable().frame(width: 24, height: 24)
                        }
                    }
                    .frame(width: 30, height: 30).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(item.name)
                .accessibilityLabel(item.name)
            }
            Divider().frame(height: 20)
            Button(action: settings) { Image(systemName: "gearshape").frame(width: 24, height: 30).contentShape(Rectangle()) }
                .buttonStyle(.plain).foregroundColor(.secondary).help("Réglages de NeatBar")
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.1)))
        .fixedSize()
    }
}
