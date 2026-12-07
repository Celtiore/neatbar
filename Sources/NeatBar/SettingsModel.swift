import AppKit

/// État de la fenêtre : la liste des apps et les choix en attente, plus les réglages relus à chaque ouverture.
final class SettingsModel: ObservableObject {
    struct App: Identifiable, Equatable {
        let id: String
        let name: String
        let path: String
        let isRunning: Bool
        /// Choix enregistré, indépendant de l'affichage momentané par la chope.
        let isShown: Bool
        /// Renseigné pour une icône de macOS, qui n'a pas d'icône d'app.
        var symbol: String? = nil
    }

    struct Sections: Equatable {
        var hidden: [App] = [], shown: [App] = [], notRunning: [App] = [], system: [App] = []
    }

    @Published private(set) var apps: [App] = []
    @Published private(set) var pending: [String: Bool] = [:]
    @Published private(set) var error: String?
    @Published var search = ""
    /// Incrémenté à chaque relecture : les réglages lus directement dans macOS sont alors redessinés.
    @Published private(set) var revision = 0

    private let menuBar: MenuBarController

    init(menuBar: MenuBarController) { self.menuBar = menuBar }

    /// Rangement par choix enregistré : une ligne ne saute pas de section tant qu'on n'a pas appliqué.
    static func sections(_ apps: [App], search: String) -> Sections {
        let found = search.isEmpty ? apps : apps.filter { $0.name.localizedCaseInsensitiveContains(search) }
        let apps = found.filter { $0.symbol == nil }
        // Les icônes de macOS gardent leur place : beaucoup sont simplement désactivées, pas « masquées ».
        return Sections(hidden: apps.filter { !$0.isShown },
                        shown: apps.filter { $0.isShown && $0.isRunning },
                        notRunning: apps.filter { $0.isShown && !$0.isRunning },
                        system: found.filter { $0.symbol != nil })
    }

    func isOn(_ app: App) -> Bool { pending[app.id] ?? app.isShown }

    func set(_ app: App, shown: Bool) { pending[app.id] = shown == app.isShown ? nil : shown }

    func cancel() { pending = [:] }

    func refresh() {
        revision += 1
        let entries: [AllowList.Entry]
        do { entries = try AllowList.load() } catch {
            apps = []
            self.error = "\(error.localizedDescription) Accordez à NeatBar l'« Accès complet au disque », puis relancez-la."
            return
        }
        error = nil
        let hidden = Preferences.hiddenApps
        let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        // Seules les apps installées, hors NeatBar (se masquer retirerait la chope de la barre).
        apps = entries.compactMap { entry -> App? in
            guard entry.id != Bundle.main.bundleIdentifier, SystemIcon.bundles.isDisjoint(with: [entry.id] + entry.hosts),
                  let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: entry.id) else { return nil }
            let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            return App(id: entry.id, name: name, path: url.path,
                       isRunning: !running.isDisjoint(with: [entry.id] + entry.hosts),
                       isShown: entry.isAllowed && !hidden.contains(entry.id))
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        apps += SystemIcon.allCases.map { icon in
            App(id: icon.id, name: icon.label, path: "", isRunning: true,
                isShown: icon.isShown && !hidden.contains(icon.id), symbol: icon.symbol)
        }
        pending = pending.filter { change in apps.contains { $0.id == change.key && $0.isShown != change.value } }
    }

    func apply() {
        var hidden = Preferences.hiddenApps
        for (id, shown) in pending {
            if shown { hidden.remove(id) } else { hidden.insert(id) }
        }
        // Les nouveaux choix, et tout ce qui reste masqué (au cas où les apps masquées étaient affichées).
        var changes = Dictionary(uniqueKeysWithValues: hidden.map { ($0, false) })
        changes.merge(pending) { _, new in new }
        do { try MenuBarIcons.apply(changes) } catch {
            self.error = "Impossible d'appliquer : \(error.localizedDescription)"
            NSLog("NeatBar : écriture de la liste impossible (%@)", error.localizedDescription)
            return
        }
        Preferences.setHiddenApps(hidden)
        pending = [:]
        menuBar.selectionApplied()
        refresh()
    }

    /// Après un réglage modifié dans la fenêtre.
    func changed() { revision += 1 }
}
