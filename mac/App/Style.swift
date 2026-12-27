import AppKit

extension NSColor {
    static let timerGreen = NSColor(srgbRed: 0, green: 1, blue: 0x88 / 255, alpha: 1)
    static let timerAmber = NSColor(srgbRed: 1, green: 0xC1 / 255, blue: 0x4D / 255, alpha: 1)
    static let muted = NSColor(srgbRed: 0.7, green: 0.7, blue: 0.7, alpha: 1)
    static let finished = NSColor(srgbRed: 0, green: 0x87 / 255, blue: 0x4A / 255, alpha: 1)
    static let finishedPulse = NSColor(srgbRed: 0, green: 0xC8 / 255, blue: 0x6E / 255, alpha: 1)

    static func gray(_ level: Int) -> NSColor {
        NSColor(srgbRed: CGFloat(level) / 255, green: CGFloat(level) / 255, blue: CGFloat(level) / 255, alpha: 1)
    }
}

extension NSWindow.Level {
    /// Some games cover the screen at the level macOS reserves for that, so this is one above it.
    static let aboveGames = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()) + 1)
}

/// A plain rounded button that lightens under the pointer. It works in a window that doesn't have
/// focus, and never takes the focus itself.
final class FlatButton: NSButton {
    var fill = NSColor.clear
    var outline = NSColor.clear

    private var isHovered = false { didSet { needsDisplay = true } }
    private var onPress: () -> Void

    init(id: String, onPress: @escaping () -> Void) {
        self.onPress = onPress
        super.init(frame: .zero)
        isBordered = false
        focusRingType = .none
        refusesFirstResponder = true
        target = self
        action = #selector(press)
        setAccessibilityIdentifier(id)
        translatesAutoresizingMaskIntoConstraints = false
        addTrackingArea(NSTrackingArea(
            rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    /// A small square button showing one of Apple's symbols.
    convenience init(id: String, symbol: String, name: String, onPress: @escaping () -> Void) {
        self.init(id: id, onPress: onPress)
        setSymbol(symbol, name: name)
        widthAnchor.constraint(equalToConstant: 22).isActive = true
        heightAnchor.constraint(equalToConstant: 22).isActive = true
    }

    /// A button with words on it.
    convenience init(id: String, title: String, font: NSFont, height: CGFloat, onPress: @escaping () -> Void) {
        self.init(id: id, onPress: onPress)
        attributedTitle = NSAttributedString(string: title, attributes: [.font: font, .foregroundColor: NSColor.white])
        heightAnchor.constraint(equalToConstant: height).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func setSymbol(_ symbol: String, name: String) {
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: name)?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .medium))
        imagePosition = .imageOnly
        contentTintColor = .white
        setAccessibilityLabel(name)
    }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 6, yRadius: 6)
        fill.setFill()
        shape.fill()
        NSColor(white: 1, alpha: isHighlighted ? 0.25 : isHovered ? 0.15 : 0).setFill()
        shape.fill()
        outline.setStroke()
        shape.stroke()
        super.draw(dirtyRect)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseEntered(with event: NSEvent) { isHovered = true }
    override func mouseExited(with event: NSEvent) { isHovered = false }

    // Hiding a button under the pointer doesn't count as the pointer leaving.
    override func viewDidHide() {
        super.viewDidHide()
        isHovered = false
    }

    @objc private func press() { onPress() }
}

extension NSTextField {
    static func label(id: String, font: NSFont, color: NSColor, text: String = "") -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = font
        label.textColor = color
        label.setAccessibilityIdentifier(id)
        return label
    }
}
