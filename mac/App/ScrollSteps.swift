/// Turns scrolling into whole steps: one for each notch of a mouse wheel, or for each short stretch
/// of a swipe on a trackpad.
struct ScrollSteps {
    static let pointsPerStep = 16.0

    private var leftover = 0.0

    /// The number of steps to take now; positive is up.
    mutating func add(_ distance: Double, isPrecise: Bool) -> Int {
        guard isPrecise else { return distance > 0 ? 1 : distance < 0 ? -1 : 0 }

        leftover += distance
        let steps = (leftover / ScrollSteps.pointsPerStep).rounded(.towardZero)
        leftover -= steps * ScrollSteps.pointsPerStep
        return Int(steps)
    }
}
