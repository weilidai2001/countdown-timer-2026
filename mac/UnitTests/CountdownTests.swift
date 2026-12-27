import Foundation
import Testing
@testable import CountdownTimer

final class CountdownTests {
    private var now: TimeInterval = 3600

    private func start(_ seconds: Int) -> Countdown { Countdown(seconds: seconds) { [unowned self] in now } }

    @Test func roundsUpSoZeroMeansFinished() {
        let countdown = start(10)
        now += 9.5
        #expect(countdown.secondsLeft == 1)
        #expect(countdown.secondsOver == 0)
        #expect(!countdown.isFinished)

        now += 0.5
        #expect(countdown.secondsLeft == 0)
        #expect(countdown.isFinished)
    }

    @Test(arguments: [(0, 0), (0.9, 0), (1, 1), (133.5, 133), (100_000, 100_000)])
    func countsHowLongAgoItFinished(after: TimeInterval, expected: Int) {
        let countdown = start(10)
        now += 10 + after
        #expect(countdown.secondsOver == expected)
        #expect(countdown.secondsLeft == 0)
        #expect(countdown.isFinished)
    }

    @Test func pausingHoldsTheTime() {
        var countdown = start(60)
        now += 20
        countdown.togglePause()
        now += 500
        #expect(countdown.isPaused)
        #expect(countdown.secondsLeft == 40)

        countdown.togglePause()
        now += 10
        #expect(!countdown.isPaused)
        #expect(countdown.secondsLeft == 30)
    }

    @Test func pausingAFinishedCountdownDoesNothing() {
        var countdown = start(5)
        now += 6
        countdown.togglePause()
        now += 1
        #expect(!countdown.isPaused)
        #expect(countdown.secondsOver == 2)
    }

    @Test func restartsFromTheFullLengthEvenWhenPaused() {
        var countdown = start(60)
        now += 20
        countdown.togglePause()
        countdown.restart()
        #expect(!countdown.isPaused)
        #expect(countdown.secondsLeft == 60)
    }

    @Test func restartingAfterTheEndStartsOver() {
        var countdown = start(10)
        now += 75
        countdown.restart()
        #expect(!countdown.isFinished)
        #expect(countdown.secondsOver == 0)
        #expect(countdown.secondsLeft == 10)

        now += 12
        #expect(countdown.secondsOver == 2)
    }

    @Test(arguments: [(1440, 1379, false), (1440, 1380, true), (20, 15, false), (20, 16, true)])
    func warnsNearTheEnd(length: Int, elapsed: Int, expected: Bool) {
        let countdown = start(length)
        now += TimeInterval(elapsed)
        #expect(countdown.isNearlyDone == expected)
    }

    @Test func usesAClockThatMovesForward() async throws {
        let before = Countdown.systemClock()
        try await Task.sleep(for: .milliseconds(50))
        #expect((0.05...5).contains(Countdown.systemClock() - before))
    }
}
