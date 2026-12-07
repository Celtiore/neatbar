import XCTest
@testable import NeatBar

final class PreferencesTests: XCTestCase {
    private var saved: UserDefaults!

    private var suiteName = ""

    override func setUp() {
        saved = Preferences.defaults
        suiteName = "neatbar-test-\(UUID().uuidString)"
        Preferences.defaults = UserDefaults(suiteName: suiteName)!
        Preferences.registerDefaults()
    }

    override func tearDown() {
        Preferences.defaults.removePersistentDomain(forName: suiteName)
        Preferences.defaults = saved
    }

    func testDefaults() {
        XCTAssertTrue(Preferences.showMenuBarIcon)
        XCTAssertTrue(Preferences.showDockIcon)
        XCTAssertFalse(Preferences.loginItemInitialized)
        XCTAssertTrue(Preferences.startHidden)
        XCTAssertEqual(Preferences.theme, .automatic)
    }

    func testAtLeastOneIconStaysVisible() {
        XCTAssertFalse(Preferences.setShowDockIcon(false))   // la barre des menus reste : rien à corriger
        XCTAssertFalse(Preferences.showDockIcon)
        XCTAssertTrue(Preferences.setShowMenuBarIcon(false)) // plus aucune icône : le Dock revient
        XCTAssertTrue(Preferences.showDockIcon)
        XCTAssertFalse(Preferences.showMenuBarIcon)
    }

    func testInconsistentStoredValuesAreRepaired() {
        Preferences.defaults.set(false, forKey: "showMenuBarIcon")
        Preferences.defaults.set(false, forKey: "showDockIcon")
        Preferences.normalize()
        XCTAssertTrue(Preferences.showDockIcon)
    }

    func testThemeMapsToAppearance() {
        XCTAssertNil(Preferences.Theme.automatic.appearance)
        XCTAssertEqual(Preferences.Theme.light.appearance?.name, .aqua)
        XCTAssertEqual(Preferences.Theme.dark.appearance?.name, .darkAqua)
        Preferences.setTheme(.dark)
        XCTAssertEqual(Preferences.theme, .dark)
    }

    func testLoginItemIsProposedOnlyOnce() {
        Preferences.markLoginItemInitialized()
        XCTAssertTrue(Preferences.loginItemInitialized)
    }

    func testUnknownThemeFallsBackToAutomatic() {
        Preferences.defaults.set("sepia", forKey: "theme")
        XCTAssertEqual(Preferences.theme, .automatic)
    }

    func testChangesAreBroadcast() {
        let expectation = expectation(forNotification: Preferences.didChange, object: nil)
        Preferences.setTheme(.light)
        wait(for: [expectation], timeout: 1)
    }

    func testRehideDelayIsClamped() {
        Preferences.setRehideDelay(0)
        XCTAssertEqual(Preferences.rehideDelay, 1)
        Preferences.setRehideDelay(500)
        XCTAssertEqual(Preferences.rehideDelay, 60)
    }

    func testHiddenAppsArePersisted() {
        XCTAssertEqual(Preferences.hiddenApps, [])
        Preferences.setHiddenApps(["b", "a"])
        XCTAssertEqual(Preferences.hiddenApps, ["a", "b"])
    }
}

final class AllowListTests: XCTestCase {
    func testAllowListChangesOnlyRequestedApps() throws {
        func bundle(_ id: String) -> [String: Any] { ["bundle": ["_0": id]] }
        func value(_ id: String) -> [String: Any] { ["location": bundle(id), "menuItemLocations": [bundle(id)], "isAllowed": true] }
        let blob = try PropertyListSerialization.data(fromPropertyList: [bundle("a"), value("a"), bundle("b"), value("b")],
                                                      format: .binary, options: 0)
        let updated = try AllowList.applying(["b": false], to: blob)
        XCTAssertEqual(try AllowList.entries(in: updated), [AllowList.Entry(id: "a", hosts: ["a"], isAllowed: true),
                                                           AllowList.Entry(id: "b", hosts: ["b"], isAllowed: false)])
        XCTAssertThrowsError(try AllowList.entries(in: Data("rien".utf8)))
    }

    func testRevealedOnlyWhenAHiddenAppIsAllowed() {
        let entries = [AllowList.Entry(id: "a", hosts: [], isAllowed: true), AllowList.Entry(id: "b", hosts: [], isAllowed: false)]
        XCTAssertFalse(AllowList.isRevealed(entries, hidden: ["b"]))
        XCTAssertTrue(AllowList.isRevealed(entries, hidden: ["a", "b"]))
        XCTAssertFalse(AllowList.isRevealed(entries, hidden: []))
    }
}

final class IconSpacingTests: XCTestCase {
    func testStandardRemovesTheSystemKeys() {
        XCTAssertNil(IconSpacing.standard.points)
    }

    func testTighterIsSmallerThanTight() {
        XCTAssertLessThan(IconSpacing.tighter.points!, IconSpacing.tight.points!)
    }
}


final class SettingsSectionsTests: XCTestCase {
    func testAppsAreFiledByTheirSavedChoiceAndSearch() {
        func app(_ name: String, running: Bool, shown: Bool) -> SettingsModel.App {
            SettingsModel.App(id: name, name: name, path: "", isRunning: running, isShown: shown)
        }
        let apps = [app("Dropbox", running: true, shown: true), app("Exemple", running: true, shown: false),
                    app("Discord", running: false, shown: true)]
        let all = SettingsModel.sections(apps, search: "")
        XCTAssertEqual(all.hidden.map(\.name), ["Exemple"])
        XCTAssertEqual(all.shown.map(\.name), ["Dropbox"])
        XCTAssertEqual(all.notRunning.map(\.name), ["Discord"])
        XCTAssertEqual(SettingsModel.sections(apps, search: "drop").shown.map(\.name), ["Dropbox"])
        XCTAssertTrue(SettingsModel.sections(apps, search: "drop").hidden.isEmpty)
    }
}

final class SystemIconTests: XCTestCase {
    func testIdentifiersAndModes() {
        XCTAssertEqual(SystemIcon(id: SystemIcon.wifi.id), .wifi)
        XCTAssertNil(SystemIcon(id: "WiFi"))
        XCTAssertNil(SystemIcon(id: "com.example.app"))
        XCTAssertTrue(SystemIcon.isShown(mode: 18))
        XCTAssertTrue(SystemIcon.isShown(mode: 2))
        XCTAssertFalse(SystemIcon.isShown(mode: 24))
        XCTAssertFalse(SystemIcon.isShown(mode: 8))
        XCTAssertTrue(SystemIcon.isShown(mode: SystemIcon.focus.defaultMode))
        XCTAssertFalse(SystemIcon.isShown(mode: SystemIcon.bluetooth.defaultMode))
    }
}

final class HiddenPanelTests: XCTestCase {
    func testPanelListsRunningHiddenAppsThenSystemIcons() {
        let entries = [AllowList.Entry(id: "b", hosts: ["b.helper"], isAllowed: false),
                       AllowList.Entry(id: "a", hosts: [], isAllowed: false),
                       AllowList.Entry(id: "c", hosts: [], isAllowed: false),
                       AllowList.Entry(id: "d", hosts: [], isAllowed: true)]
        let items = HiddenPanel.items(hidden: ["a", "b", "c", SystemIcon.sound.id], entries: entries,
                                      running: ["a", "b.helper", "d"]) { (name: $0.uppercased(), path: "") }
        XCTAssertEqual(items.map(\.name), ["A", "B", "Son"])
    }
}

final class ListedSystemIconTests: XCTestCase {
    func testMissingSystemEntryIsAddedOnlyWhenAllowedTo() throws {
        let blob = try PropertyListSerialization.data(fromPropertyList: [Any](), format: .binary, options: 0)
        let id = SystemIcon.weather.bundle!
        XCTAssertTrue(try AllowList.entries(in: AllowList.applying([id: false], to: blob)).isEmpty)
        let added = try AllowList.applying([id: false], to: blob, adding: SystemIcon.bundles)
        XCTAssertEqual(try AllowList.entries(in: added), [AllowList.Entry(id: id, hosts: [id], isAllowed: false)])
        let again = try AllowList.applying([id: true], to: added, adding: SystemIcon.bundles)
        XCTAssertEqual(try AllowList.entries(in: again), [AllowList.Entry(id: id, hosts: [id], isAllowed: true)])
    }
}

final class WeatherEntryTests: XCTestCase {
    func testEntryNamedAfterTheAppFollowsItsMenuProgram() throws {
        let menu = SystemIcon.weather.bundle!
        let items: [Any] = [["bundle": ["_0": "com.apple.weather"]],
                            ["isAllowed": true, "location": ["bundle": ["_0": "com.apple.weather"]],
                             "menuItemLocations": [["bundle": ["_0": menu]]]] as [String: Any]]
        let blob = try PropertyListSerialization.data(fromPropertyList: items, format: .binary, options: 0)
        XCTAssertTrue(SystemIcon.isShown(bundle: menu, in: try AllowList.entries(in: blob)))
        let hidden = try AllowList.entries(in: AllowList.applying([menu: false], to: blob, adding: SystemIcon.bundles))
        XCTAssertEqual(hidden, [AllowList.Entry(id: "com.apple.weather", hosts: [menu], isAllowed: false)])
        XCTAssertFalse(SystemIcon.isShown(bundle: menu, in: hidden))
    }
}

final class HoverTests: XCTestCase {
    func testOpensOnceAfterAShortRestAndLeavesAfterADelay() {
        var hover = Hover()
        XCTAssertNil(hover.update(inZone: true, inPanel: false))
        XCTAssertEqual(hover.update(inZone: true, inPanel: false), .open)
        XCTAssertNil(hover.update(inZone: true, inPanel: false))
        // Descendre vers le panneau traverse un petit vide, puis y reste : rien ne se referme.
        XCTAssertNil(hover.update(inZone: false, inPanel: false))
        XCTAssertNil(hover.update(inZone: false, inPanel: true))
        XCTAssertNil(hover.update(inZone: false, inPanel: false))
        XCTAssertNil(hover.update(inZone: false, inPanel: false))
        XCTAssertEqual(hover.update(inZone: false, inPanel: false), .leave)
        XCTAssertNil(hover.update(inZone: false, inPanel: false))
        XCTAssertNil(hover.update(inZone: true, inPanel: false))
        XCTAssertEqual(hover.update(inZone: true, inPanel: false), .open)
    }

    func testZoneIsTheRightHalfOfTheMenuBarOnAnyScreen() {
        let frame = NSRect(x: 1512, y: 0, width: 1920, height: 1080)
        let visible = NSRect(x: 1512, y: 0, width: 1920, height: 1055)
        XCTAssertTrue(Hover.isInZone(NSPoint(x: 3000, y: 1070), frame: frame, visibleFrame: visible))
        XCTAssertFalse(Hover.isInZone(NSPoint(x: 1600, y: 1070), frame: frame, visibleFrame: visible))
        XCTAssertFalse(Hover.isInZone(NSPoint(x: 3000, y: 900), frame: frame, visibleFrame: visible))
    }

    func testInitialPositionNeverReplacesAChosenOne() {
        let defaults = UserDefaults(suiteName: "neatbar.tests.position")!
        defaults.removePersistentDomain(forName: "neatbar.tests.position")
        let key = "NSStatusItem Preferred Position NeatBarToggle"
        MenuBarController.proposeInitialPosition(in: defaults)
        XCTAssertEqual(defaults.double(forKey: key), 1)
        defaults.set(227, forKey: key)
        MenuBarController.proposeInitialPosition(in: defaults)
        XCTAssertEqual(defaults.double(forKey: key), 227)
        defaults.removePersistentDomain(forName: "neatbar.tests.position")
    }
}
