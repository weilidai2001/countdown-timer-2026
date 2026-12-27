import AppKit
import Carbon.HIToolbox

/// The mouse, the keyboard and the windows on the screen. Points count from the top left.
struct Desk {
    struct Window {
        let bounds: CGRect
        let layer: Int
    }

    // MARK: Windows

    /// The windows an app has on the screen, front to back.
    func windows(of pid: pid_t) -> [Window] {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { info in
            guard info[kCGWindowOwnerPID as String] as? pid_t == pid,
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds) else { return nil }
            return Window(bounds: rect, layer: info[kCGWindowLayer as String] as? Int ?? 0)
        }
    }

    func windowFillsScreen(of pid: pid_t) -> Bool {
        let display = CGDisplayBounds(CGMainDisplayID())
        return windows(of: pid).contains { $0.bounds.width == display.width && $0.bounds.height >= display.height - 40 }
    }

    /// The app that would receive a click here.
    func owner(at point: CGPoint) -> pid_t? {
        let flipped = NSPoint(x: point.x, y: CGDisplayBounds(CGMainDisplayID()).height - point.y)
        let number = MainActor.assumeIsolated { NSWindow.windowNumber(at: flipped, belowWindowWithWindowNumber: 0) }
        let list = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(number)) as? [[String: Any]]
        return list?.first?[kCGWindowOwnerPID as String] as? pid_t
    }

    func frontApp() -> pid_t? { NSWorkspace.shared.frontmostApplication?.processIdentifier }

    /// Switches to a smaller resolution and returns the one it replaced.
    func changeResolution() -> CGDisplayMode? {
        let display = CGMainDisplayID()
        guard let old = CGDisplayCopyDisplayMode(display),
              let modes = CGDisplayCopyAllDisplayModes(display, nil) as? [CGDisplayMode],
              let smaller = modes.filter({ $0.height < old.height && $0.height >= 600 && $0.isUsableForDesktopGUI() })
                  .max(by: { $0.height < $1.height }) else { return nil }
        CGDisplaySetDisplayMode(display, smaller, nil)
        return old
    }

    // MARK: Mouse

    func move(to point: CGPoint) {
        // Arrive in two steps: a jump to where the pointer already is would not count as moving.
        mouse(.mouseMoved, CGPoint(x: point.x - 4, y: point.y))
        mouse(.mouseMoved, point)
        wait(0.3)
    }

    func click(_ point: CGPoint) {
        move(to: point)
        mouse(.leftMouseDown, point)
        mouse(.leftMouseUp, point)
    }

    func drag(from: CGPoint, to: CGPoint) {
        move(to: from)
        mouse(.leftMouseDown, from)
        for step in 1...10 {
            let part = Double(step) / 10
            mouse(.leftMouseDragged, CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part))
        }
        mouse(.leftMouseUp, to)
        wait(0.5)
    }

    /// Turns the mouse wheel by whole notches; positive is away from you.
    func scroll(_ notches: Int32, holding flags: CGEventFlags = []) {
        let event = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: notches, wheel2: 0, wheel3: 0)
        event?.flags = flags
        event?.post(tap: .cghidEventTap)
        wait(0.3)
    }

    private func mouse(_ type: CGEventType, _ point: CGPoint) {
        CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)?
            .post(tap: .cghidEventTap)
        wait(0.04)
    }

    // MARK: Keyboard

    func shortcut(_ key: Int) {
        press(key, holding: [.maskControl, .maskAlternate])
        wait(0.4)
    }

    func press(_ key: Int, holding flags: CGEventFlags = []) {
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(key), keyDown: down)
            event?.flags = flags
            event?.post(tap: .cghidEventTap)
            wait(0.05)
        }
    }

    func type(_ text: String) {
        for character in text.utf16 {
            for down in [true, false] {
                let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: down)
                event?.flags = []
                event?.keyboardSetUnicodeString(stringLength: 1, unicodeString: [character])
                event?.post(tap: .cghidEventTap)
                wait(0.02)
            }
        }
    }

    private func wait(_ seconds: Double) { RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds)) }
}
