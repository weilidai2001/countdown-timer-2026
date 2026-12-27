import CoreGraphics
import Testing
@testable import CountdownTimer

/// macOS measures from the bottom left of the main display.
struct PlacementTests {
    private let laptop = CGRect(x: 0, y: 0, width: 1496, height: 967)
    private let timer = CGSize(width: 180, height: 30)

    @Test func startsInTheTopRightBelowTheMenuBar() {
        let frame = Placement.initial(menuBarHeight: 33).frame(for: timer, on: laptop)
        #expect(frame == CGRect(x: 1306, y: 894, width: 180, height: 30))
    }

    @Test func keepsItsCornerWhenTheResolutionChanges() {
        let placement = Placement.dropped(at: CGRect(x: 1380, y: 50, width: 96, height: 30), on: laptop, display: "")
        #expect(placement.fromRight && placement.fromBottom)
        let small = CGRect(x: 0, y: 0, width: 1280, height: 720)
        #expect(placement.frame(for: timer, on: small).origin == CGPoint(x: 1280 - 20 - 180, y: 50))
    }

    @Test func worksOnADisplayAboveAndLeftOfTheMainOne() {
        let screen = CGRect(x: -2109, y: 967, width: 2048, height: 1152)
        let placement = Placement.dropped(at: CGRect(x: -2069, y: 2079, width: 96, height: 30), on: screen, display: "left")
        #expect(placement == Placement(display: "left", fromRight: false, fromBottom: false, x: 40, y: 10))
        #expect(placement.frame(for: timer, on: screen).origin == CGPoint(x: -2069, y: 2079))
    }

    @Test func pullsATimerDroppedOffScreenBackOn() {
        let placement = Placement.dropped(at: CGRect(x: 1450, y: 950, width: 96, height: 30), on: laptop, display: "")
        #expect(placement.frame(for: timer, on: laptop).origin == CGPoint(x: 1316, y: 937))
    }
}
