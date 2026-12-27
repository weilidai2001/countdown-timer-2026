import Foundation

/// A countdown measured against a clock rather than by counting ticks, so it stays accurate when
/// a game starves the app or the Mac sleeps.
struct Countdown {
    /// The length the countdown was started with.
    let seconds: Int
    private(set) var isPaused = false

    private let clock: () -> TimeInterval
    private var endsAt: TimeInterval
    private var pausedWith: TimeInterval = 0

    init(seconds: Int, clock: @escaping () -> TimeInterval = Countdown.systemClock) {
        precondition(seconds > 0)
        self.seconds = seconds
        self.clock = clock
        endsAt = clock() + TimeInterval(seconds)
    }

    var isFinished: Bool { remaining <= 0 }

    /// Rounded up, so "00:00" is only reached when the time is really up.
    var secondsLeft: Int { max(0, Int(remaining.rounded(.up))) }

    /// How long ago the time ran out, in whole seconds.
    var secondsOver: Int { max(0, Int(-remaining)) }

    var fractionLeft: Double { Double(secondsLeft) / Double(seconds) }

    /// The last minute, or the last fifth of a countdown too short for that to mean much.
    var isNearlyDone: Bool { secondsLeft <= min(60, seconds / 5) }

    mutating func restart() {
        isPaused = false
        endsAt = clock() + TimeInterval(seconds)
    }

    mutating func togglePause() {
        if isFinished { return }

        if isPaused {
            endsAt = clock() + pausedWith
            isPaused = false
        } else {
            pausedWith = remaining
            isPaused = true
        }
    }

    /// Goes below zero once the time is up.
    private var remaining: TimeInterval { isPaused ? pausedWith : endsAt - clock() }

    /// Unlike the date this ignores clock changes, and it keeps counting during sleep.
    static func systemClock() -> TimeInterval {
        TimeInterval(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / TimeInterval(NSEC_PER_SEC)
    }
}
