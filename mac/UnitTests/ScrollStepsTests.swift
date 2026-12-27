import Testing
@testable import CountdownTimer

struct ScrollStepsTests {
    @Test func aMouseWheelTakesOneStepPerNotchHoweverFastItTurns() {
        var steps = ScrollSteps()
        #expect(steps.add(0.1, isPrecise: false) == 1)
        #expect(steps.add(12, isPrecise: false) == 1)
        #expect(steps.add(-3, isPrecise: false) == -1)
        #expect(steps.add(0, isPrecise: false) == 0)
    }

    @Test func aTrackpadAddsUpSmallMovements() {
        var steps = ScrollSteps()
        #expect((0..<8).map { _ in steps.add(5, isPrecise: true) }.reduce(0, +) == 2)
        #expect(steps.add(-8, isPrecise: true) == 0)
        #expect(steps.add(-40, isPrecise: true) == -2)
    }
}
