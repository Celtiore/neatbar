import Foundation

/// Liste de macOS qui dit, app par app, si ses icônes ont leur place dans la barre des menus (non documentée).
/// macOS applique une écriture en moins d'une seconde ; il lui arrive de ne plus le faire, jusqu'à `restartMenuBar()`.
enum AllowList {
    struct Entry: Equatable {
        /// Identifiant de l'app.
        let id: String
        /// Identifiants des processus qui posent ses icônes (parfois un agent distinct de l'app).
        let hosts: [String]
        let isAllowed: Bool
    }

    struct Unreadable: LocalizedError {
        var errorDescription: String? { "La liste de macOS est illisible ou son format a changé." }
    }

    private static let domain = NSString(string: "~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter").expandingTildeInPath
    private static let key = "trackedApplications"

    // MARK: Décodage (pur, testé)

    private static func bundleID(_ location: Any?) -> String? {
        ((location as? [String: Any])?["bundle"] as? [String: Any])?["_0"] as? String
    }

    private static func items(_ blob: Data) throws -> [Any] {
        guard let items = try PropertyListSerialization.propertyList(from: blob, format: nil) as? [Any] else { throw Unreadable() }
        return items
    }

    static func entries(in blob: Data) throws -> [Entry] {
        try items(blob).compactMap { item in
            guard let value = item as? [String: Any], let allowed = value["isAllowed"] as? Bool,
                  let id = bundleID(value["location"]) else { return nil }
            let hosts = (value["menuItemLocations"] as? [Any])?.compactMap(bundleID) ?? []
            return Entry(id: id, hosts: hosts, isAllowed: allowed)
        }
    }

    /// Même liste, avec les seuls interrupteurs demandés changés : tout le reste est conservé.
    /// `adding` : identifiants qu'on inscrit s'ils sont absents (icônes de macOS, que la liste ne suit pas d'elle-même).
    static func applying(_ changes: [String: Bool], to blob: Data, adding: Set<String> = []) throws -> Data {
        // Pour une icône de macOS, la fiche peut porter un autre nom (Météo : celui de l'app, pas du programme).
        var changed: [Any] = try items(blob).map { item in
            guard var value = item as? [String: Any], value["isAllowed"] != nil,
                  let id = bundleID(value["location"]) else { return item }
            let hosts = (value["menuItemLocations"] as? [Any])?.compactMap(bundleID) ?? []
            guard let allowed = changes[id] ?? hosts.filter(adding.contains).compactMap({ changes[$0] }).first else { return item }
            value["isAllowed"] = allowed
            return value
        }
        let known = Set(try entries(in: blob).flatMap { [$0.id] + $0.hosts })
        for id in adding.subtracting(known).sorted() {
            guard let allowed = changes[id] else { continue }
            let location = ["bundle": ["_0": id]]
            changed.append(location)
            changed.append(["isAllowed": allowed, "location": location, "menuItemLocations": [location]] as [String: Any])
        }
        return try PropertyListSerialization.data(fromPropertyList: changed, format: .binary, options: 0)
    }

    /// Vrai si au moins une des apps masquées par NeatBar est actuellement autorisée.
    static func isRevealed(_ entries: [Entry], hidden: Set<String>) -> Bool {
        entries.contains { hidden.contains($0.id) && $0.isAllowed }
    }

    // MARK: Lecture et écriture réelles

    static func load() throws -> [Entry] { try entries(in: read()) }

    /// Sauvegarde la liste actuelle puis écrit les changements.
    static func apply(_ changes: [String: Bool]) throws {
        let current = try read()
        try backup(current)
        let updated = try applying(changes, to: current, adding: SystemIcon.bundles)
        let hex = updated.map { String(format: "%02x", $0) }.joined()
        _ = try run("/usr/bin/defaults", ["write", domain, key, "-data", hex])
    }

    /// Dépannage quand la barre ne suit plus la liste : macOS relance ces deux processus aussitôt.
    static func restartMenuBar() {
        _ = try? run("/usr/bin/killall", ["ControlCenter", "MenuBarAgent"])
    }

    private static func read() throws -> Data {
        let output = try run("/usr/bin/defaults", ["export", domain, "-"])
        guard let prefs = try PropertyListSerialization.propertyList(from: output, format: nil) as? [String: Any],
              let blob = prefs[key] as? Data else { throw Unreadable() }
        return blob
    }

    private static func backup(_ blob: Data) throws {
        let folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("NeatBar/Sauvegardes", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        try blob.write(to: folder.appendingPathComponent("\(key)-\(stamp).plist"))
        // Une copie par écriture : on ne garde que les 50 dernières (le nom porte la date).
        let copies = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        for old in copies.dropLast(50) { try FileManager.default.removeItem(at: old) }
    }

    static func run(_ tool: String, _ arguments: [String]) throws -> Data {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = pipe
        try process.run()
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw Unreadable() }
        return output
    }
}
