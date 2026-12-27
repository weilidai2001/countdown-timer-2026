import CoreGraphics

/// Where the timer sits, as a distance from the nearest screen corner. Measuring from the corner
/// keeps it in place when a game changes the screen resolution.
struct Placement: Equatable {
    /// The display's identifier; empty for the main one.
    var display: String
    var fromRight: Bool
    var fromBottom: Bool
    var x: Double
    var y: Double

    /// Top right, clear of the clock and icons in the menu bar.
    static func initial(menuBarHeight: Double) -> Placement {
        Placement(display: "", fromRight: true, fromBottom: false, x: 10, y: menuBarHeight + 10)
    }

    /// Describes a timer that was dropped at `timer`.
    static func dropped(at timer: CGRect, on screen: CGRect, display: String) -> Placement {
        let fromRight = timer.midX > screen.midX
        let fromBottom = timer.midY < screen.midY
        return Placement(
            display: display, fromRight: fromRight, fromBottom: fromBottom,
            x: max(0, fromRight ? screen.maxX - timer.maxX : timer.minX - screen.minX),
            y: max(0, fromBottom ? timer.minY - screen.minY : screen.maxY - timer.maxY))
    }

    /// The area for something of this size, kept fully on the screen.
    func frame(for size: CGSize, on screen: CGRect) -> CGRect {
        let left = fromRight ? screen.maxX - x - size.width : screen.minX + x
        let bottom = fromBottom ? screen.minY + y : screen.maxY - y - size.height
        return CGRect(
            x: max(screen.minX, min(left, screen.maxX - size.width)),
            y: max(screen.minY, min(bottom, screen.maxY - size.height)),
            width: size.width, height: size.height)
    }
}
