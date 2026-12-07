import SwiftUI

private let accent = Color(red: 0.07, green: 0.48, blue: 0.51)

/// Fenêtre de NeatBar : barre latérale Apps, Général, À propos.
struct SettingsView: View {
    enum Page: String, CaseIterable {
        case apps = "Apps", general = "Général", about = "À propos"

        var symbol: String {
            switch self {
            case .apps: return "menubar.rectangle"
            case .general: return "gearshape"
            case .about: return "info.circle"
            }
        }
    }

    @ObservedObject var model: SettingsModel
    @State private var page = Page.apps

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 4) {
                ForEach(Page.allCases, id: \.self) { item in
                    Button { page = item } label: {
                        HStack(spacing: 8) {
                            Image(systemName: item.symbol).frame(width: 18)
                            Text(item.rawValue)
                            Spacer()
                        }
                        .font(.system(size: 13, weight: page == item ? .semibold : .regular))
                        .foregroundColor(page == item ? .white : .primary)
                        .padding(.horizontal, 8).frame(height: 28)
                        .background(RoundedRectangle(cornerRadius: 6).fill(page == item ? accent : .clear))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(.horizontal, 12).padding(.top, 44)
            .frame(width: 170)
            .background(Color.primary.opacity(0.06))

            Group {
                switch page {
                case .apps: AppsPage(model: model)
                case .general: GeneralPage(model: model)
                case .about: AboutPage()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .tint(accent)
        .ignoresSafeArea()
    }
}

private struct Card<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(.secondary).padding(.leading, 4)
            VStack(spacing: 0) { content }
                .background(Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary.opacity(0.08)))
        }
    }
}

private struct AppsPage: View {
    @ObservedObject var model: SettingsModel
    @State private var showNotRunning = false

    var body: some View {
        let sections = SettingsModel.sections(model.apps, search: model.search)
        let all = SettingsModel.sections(model.apps, search: "")
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Barre des menus").font(.system(size: 20, weight: .bold))
                Text("Apps masquées : \(all.hidden.count) · affichées : \(all.shown.count)")
                    .font(.system(size: 12)).foregroundColor(.secondary)
            }
            if let error = model.error {
                Text(error).font(.system(size: 12)).foregroundColor(.orange).fixedSize(horizontal: false, vertical: true)
                Button("Ouvrir les réglages de confidentialité") { Permissions.openFullDiskAccess() }
            }
            TextField("Rechercher une app", text: $model.search).textFieldStyle(.roundedBorder)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !sections.hidden.isEmpty { Card(title: "Masquées") { rows(sections.hidden) } }
                    if !sections.shown.isEmpty { Card(title: "Affichées") { rows(sections.shown) } }
                    if !sections.system.isEmpty {
                        Card(title: "Système") { rows(sections.system) }
                        Text("Ajouter Spotlight, Saisie de texte, Time Machine ou Météo se fait dans Réglages Système › Barre des menus. Masquer Time Machine retire aussi l'icône VPN.")
                            .font(.system(size: 11)).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    if !sections.notRunning.isEmpty {
                        let open = showNotRunning || !model.search.isEmpty
                        Button { showNotRunning.toggle() } label: {
                            Label("Apps non lancées (\(sections.notRunning.count))", systemImage: open ? "chevron.down" : "chevron.right")
                                .font(.system(size: 12)).foregroundColor(.secondary).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if open { Card(title: "Non lancées") { rows(sections.notRunning) } }
                    }
                }
                .padding(.bottom, 4)
            }
            Divider()
            HStack {
                Text(model.pending.isEmpty ? "Aucun changement" : "Changements à appliquer : \(model.pending.count)")
                    .font(.system(size: 12)).foregroundColor(.secondary)
                Spacer()
                Button("Annuler") { model.cancel() }.disabled(model.pending.isEmpty)
                Button("Appliquer") { model.apply() }
                    .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction).disabled(model.pending.isEmpty)
            }
        }
        .padding(EdgeInsets(top: 36, leading: 24, bottom: 20, trailing: 24))
    }

    private func rows(_ apps: [SettingsModel.App]) -> some View {
        ForEach(apps) { app in
            HStack(spacing: 12) {
                if let symbol = app.symbol {
                    Image(systemName: symbol).font(.system(size: 15)).frame(width: 28, height: 28)
                } else {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: app.path)).resizable().frame(width: 28, height: 28)
                }
                Text(app.name).foregroundColor(model.isOn(app) ? .primary : .secondary)
                Spacer()
                if !model.isOn(app) {
                    Text("Masquée").font(.system(size: 11, weight: .medium)).foregroundColor(.orange)
                }
                Toggle(app.name, isOn: Binding(get: { model.isOn(app) }, set: { model.set(app, shown: $0) }))
                    .toggleStyle(.switch).controlSize(.small).labelsHidden()
            }
            .padding(.horizontal, 14).frame(height: 44)
            .overlay(alignment: .bottom) {
                if app.id != apps.last?.id { Divider().padding(.leading, 54) }
            }
        }
    }
}

private struct GeneralPage: View {
    @ObservedObject var model: SettingsModel
    @State private var note = ""

    /// Interrupteur lié à un réglage lu à la volée (macOS ou préférences).
    private func toggle(_ title: String, _ get: @escaping () -> Bool, _ set: @escaping (Bool) -> Void) -> some View {
        Toggle(title, isOn: Binding(get: get, set: { set($0); model.changed() })).toggleStyle(.switch).controlSize(.small)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Général").font(.system(size: 20, weight: .bold))
                section("Démarrage") {
                    toggle("Ouvrir NeatBar à l'ouverture de session", { LoginItem.state != .disabled }) { on in
                        do { try LoginItem.setEnabled(on) } catch { note = "Ouverture à la connexion impossible : \(error.localizedDescription)" }
                    }
                    toggle("Sans ouvrir la fenêtre", { Preferences.startHidden }, Preferences.setStartHidden)
                        .disabled(LoginItem.state == .disabled)
                    if LoginItem.state == .requiresApproval {
                        Button("Approuver dans Réglages Système") { LoginItem.openSystemSettings() }
                    }
                }
                section("Affichage") {
                    toggle("Chope dans la barre des menus", { Preferences.showMenuBarIcon }) {
                        note = Preferences.setShowMenuBarIcon($0) ? "Au moins une icône reste affichée : celle du Dock a été réactivée." : ""
                    }
                    toggle("Icône dans le Dock", { Preferences.showDockIcon }) {
                        note = Preferences.setShowDockIcon($0) ? "Au moins une icône reste affichée : la chope a été réactivée." : ""
                    }
                    Picker("Thème", selection: Binding(get: { Preferences.theme }, set: { Preferences.setTheme($0); model.changed() })) {
                        ForEach(Preferences.Theme.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .frame(width: 220)
                }
                section("Barre des menus") {
                    toggle("Panneau sous la barre au clic sur la chope", { Preferences.usePanel }, Preferences.setUsePanel)
                    toggle("Afficher au survol de la barre des menus", { Preferences.showOnHover }, Preferences.setShowOnHover)
                    toggle("Remasquer automatiquement", { Preferences.autoRehide }, Preferences.setAutoRehide)
                    Stepper("Après \(Int(Preferences.rehideDelay)) s",
                            value: Binding(get: { Preferences.rehideDelay }, set: { Preferences.setRehideDelay($0); model.changed() }),
                            in: 1...60, step: 1)
                        .disabled(!Preferences.autoRehide)
                    Picker("Espacement des icônes", selection: Binding(get: { IconSpacing.current }, set: {
                        $0.apply(); note = "Enregistré. Fermez la session macOS puis rouvrez-la pour voir le changement."; model.changed()
                    })) {
                        ForEach(IconSpacing.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .frame(width: 280)
                    caption("Dans le panneau, un clic ouvre l'application. ⌥-clic sur la chope : l'autre mode. Clic droit : menu. Le remasquage automatique concerne l'affichage dans la barre. Le survol réagit sur la moitié droite de la barre.")
                }
                section("Permission") {
                    Label("Accès complet au disque", systemImage: Permissions.fullDiskAccessGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                    caption("Nécessaire pour lire et modifier la liste de la barre des menus.")
                    if !Permissions.fullDiskAccessGranted {
                        Button("Ouvrir les réglages de confidentialité") { Permissions.openFullDiskAccess() }
                    }
                }
                if !note.isEmpty { caption(note) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(EdgeInsets(top: 36, leading: 24, bottom: 20, trailing: 24))
            // Relit les réglages après un changement ou au retour dans l'app.
            .id(model.revision)
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text).font(.system(size: 11)).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        Card(title: title) {
            VStack(alignment: .leading, spacing: 10) { content() }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct AboutPage: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 96, height: 96)
            Text("NeatBar").font(.system(size: 22, weight: .bold))
            Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                .foregroundColor(.secondary)
            Text("Développé par Celtiore").font(.system(size: 13, weight: .semibold))
            Link("github.com/Celtiore/neatbar", destination: URL(string: "https://github.com/Celtiore/neatbar")!)
                .font(.system(size: 11))
            Text("Logiciel libre et gratuit (licence MIT).\nInspiré par Bartender ; sans affiliation ; réécriture indépendante, aucun code repris.")
                .font(.system(size: 11)).foregroundColor(.secondary).multilineTextAlignment(.center)
        }
        .padding(24).padding(.top, 60)
    }
}
