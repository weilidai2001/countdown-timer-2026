import Foundation
import Testing
@testable import CountdownTimer

final class SettingsTests {
    private let name = "test-\(UUID().uuidString)"
    private lazy var store = UserDefaults(suiteName: name)!

    deinit { UserDefaults.standard.removePersistentDomain(forName: name) }

    @Test func startsAt24Minutes() {
        #expect(Settings(store: store).seconds == 24 * 60)
        #expect(Settings(store: store).placement == nil)
    }

    @Test func remembersTheLastTimeAndPlace() {
        let placement = Placement(display: "A1B2", fromRight: false, fromBottom: true, x: 12.5, y: 40)
        Settings(store: store).seconds = 450
        Settings(store: store).placement = placement
        #expect(Settings(store: store).seconds == 450)
        #expect(Settings(store: store).placement == placement)
    }

    @Test(arguments: ["0", "-5", "99999999", "soon"])
    func ignoresADamagedTime(_ value: String) {
        store.set(value, forKey: "seconds")
        #expect(Settings(store: store).seconds == Settings.defaultSeconds)
    }

    @Test func ignoresADamagedPlace() {
        store.set(["display": "", "fromRight": true, "x": "left"], forKey: "placement")
        #expect(Settings(store: store).placement == nil)
    }
}
