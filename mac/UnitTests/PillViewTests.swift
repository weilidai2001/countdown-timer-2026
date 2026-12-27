import AppKit
import Testing
@testable import CountdownTimer

@MainActor
struct PillViewTests {
    private func pill(after elapsed: TimeInterval) -> PillView {
        var now: TimeInterval = 0
        let countdown = Countdown(seconds: 60) { now }
        now = elapsed
        let pill = PillView(onPause: {}, onRestart: {}, onLock: {}, onStop: {})
        pill.show(countdown)
        return pill
    }

    @Test func growsWithTheTimePastTheEnd() {
        let widths = [0, 3600, 6000, 360_000].map { pill(after: 60 + $0).width(withButtons: true) }
        #expect(widths[0] == widths[1])
        #expect(widths[1] < widths[2])
        #expect(widths[2] < widths[3])
    }

    @Test func makesRoomForTheButtons() {
        let pill = pill(after: 60 + 6000)
        let folded = pill.width(withButtons: true)
        pill.showsButtons = true
        #expect(pill.width(withButtons: true) >= folded + 3 * 22)
        #expect(pill.width(withButtons: false) == folded)
    }
}
