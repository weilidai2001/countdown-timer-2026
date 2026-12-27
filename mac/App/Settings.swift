import Foundation

/// What the app remembers between runs.
struct Settings {
    static let defaultSeconds = 24 * 60

    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
    }

    /// The length last started.
    var seconds: Int {
        get {
            let saved = store.integer(forKey: "seconds")
            return (1...TimeText.maxSeconds).contains(saved) ? saved : Settings.defaultSeconds
        }
        nonmutating set { store.set(newValue, forKey: "seconds") }
    }

    /// Where the timer was last dropped, if it has been moved.
    var placement: Placement? {
        get {
            guard let saved = store.dictionary(forKey: "placement"),
                  let display = saved["display"] as? String,
                  let fromRight = saved["fromRight"] as? Bool,
                  let fromBottom = saved["fromBottom"] as? Bool,
                  let x = saved["x"] as? Double, x >= 0,
                  let y = saved["y"] as? Double, y >= 0 else { return nil }
            return Placement(display: display, fromRight: fromRight, fromBottom: fromBottom, x: x, y: y)
        }
        nonmutating set {
            store.set(newValue.map {
                ["display": $0.display, "fromRight": $0.fromRight, "fromBottom": $0.fromBottom, "x": $0.x, "y": $0.y]
            }, forKey: "placement")
        }
    }
}
