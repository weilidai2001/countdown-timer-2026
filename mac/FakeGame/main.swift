// A stand-in for a fullscreen game. "space" goes fullscreen the usual macOS way, in a Space of its own.
// "cover" puts a window over the whole screen at the level macOS reserves for that, and keeps claiming
// the front, as some games do.
import AppKit

final class Scenery: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSGradient(starting: color(238, 150, 104), ending: color(38, 52, 92))!.draw(in: bounds, angle: 90)
        let sun = bounds.height * 0.16
        color(255, 226, 170).setFill()
        NSBezierPath(ovalIn: NSRect(
            x: bounds.width * 0.62, y: bounds.height * 0.58 - sun, width: sun, height: sun)).fill()
        hills(level: 0.62, size: 0.09, waves: 2.1, color(92, 78, 116))
        hills(level: 0.72, size: 0.07, waves: 3.4, color(58, 56, 92))
        hills(level: 0.84, size: 0.05, waves: 5.3, color(28, 32, 58))
    }

    private func hills(level: Double, size: Double, waves: Double, _ color: NSColor) {
        let path = NSBezierPath()
        path.move(to: .zero)
        for x in stride(from: 0, through: 1, by: 1.0 / 128) {
            let depth = level + size * sin(x * waves * 3.1 + waves) * cos(x * waves * 1.3)
            path.line(to: NSPoint(x: x * bounds.width, y: (1 - depth) * bounds.height))
        }
        path.line(to: NSPoint(x: bounds.width, y: 0))
        color.setFill()
        path.fill()
    }

    private func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> NSColor {
        NSColor(srgbRed: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
    }
}

final class GameWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let screen = NSScreen.screens[0].frame
let window: NSWindow
if CommandLine.arguments.dropFirst().first == "cover" {
    window = GameWindow(contentRect: screen, styleMask: .borderless, backing: .buffered, defer: false)
    window.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
    app.presentationOptions = [.hideDock, .hideMenuBar]
    Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { _ in
        MainActor.assumeIsolated { window.orderFrontRegardless() }
    }
} else {
    window = NSWindow(contentRect: screen.insetBy(dx: 200, dy: 150), styleMask: [.titled, .resizable],
                      backing: .buffered, defer: false)
    window.collectionBehavior = .fullScreenPrimary
    DispatchQueue.main.async { window.toggleFullScreen(nil) }
}
window.title = "Fake game"
window.contentView = Scenery()
app.activate(ignoringOtherApps: true)
window.makeKeyAndOrderFront(nil)
app.run()
