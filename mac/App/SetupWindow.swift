import AppKit

/// Where the countdown length is chosen.
final class SetupWindow: NSWindow, NSTextFieldDelegate {
    private static let usualHint = "Type a time, or scroll to adjust"
    private static let invalidHint = "Try 24, 24:30 or 1:30:00"
    private static let maxLength = 8

    /// Called with the chosen number of seconds.
    var onStart: (Int) -> Void = { _ in }

    private let timeBox = NSTextField()
    private let hint = NSTextField.label(id: "Hint", font: .systemFont(ofSize: 12), color: .muted, text: usualHint)
    private var scrollSteps = ScrollSteps()

    init(seconds: Int) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 280, height: 100),
                   styleMask: .borderless, backing: .buffered, defer: false)
        title = "Countdown Timer"
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        appearance = NSAppearance(named: .darkAqua)

        // The app has no Dock icon to find this window with, so keep it in view, over a fullscreen game too.
        level = .floating
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]

        contentView = makeContent()
        timeBox.stringValue = TimeText.format(seconds)
        initialFirstResponder = timeBox
        setContentSize(contentView!.fittingSize)
        center()
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func becomeKey() {
        super.becomeKey()
        makeFirstResponder(timeBox)
        // The text cursor and selection belong to an editor that macOS lends to the box.
        guard let editor = timeBox.currentEditor() as? NSTextView else { return }
        editor.insertionPointColor = .timerGreen
        editor.selectedTextAttributes = [
            .backgroundColor: NSColor.timerGreen.withAlphaComponent(0.25), .foregroundColor: NSColor.timerGreen,
        ]
    }

    // Handled here because the text box would otherwise keep the scrolling that happens over it.
    override func sendEvent(_ event: NSEvent) {
        if event.type == .scrollWheel { scroll(event) } else { super.sendEvent(event) }
    }

    private func makeContent() -> NSView {
        timeBox.font = .monospacedSystemFont(ofSize: 48, weight: .regular)
        timeBox.textColor = .timerGreen
        timeBox.alignment = .center
        timeBox.isBordered = false
        timeBox.drawsBackground = false
        timeBox.focusRingType = .none
        timeBox.usesSingleLineMode = true
        timeBox.delegate = self
        timeBox.setAccessibilityIdentifier("TimeBox")
        timeBox.setAccessibilityLabel("Countdown length")
        hint.alignment = .center

        let closeButton = FlatButton(id: "CloseButton", symbol: "xmark", name: "Close") { NSApp.terminate(nil) }

        let presets = NSStackView(views: [5, 12, 24, 60].map { minutes in
            let button = FlatButton(id: "Preset\(minutes)", title: "\(minutes) min", font: .systemFont(ofSize: 12), height: 29) {
                [unowned self] in setTime(minutes * 60)
            }
            button.fill = .gray(0x2B)
            button.outline = .gray(0x4A)
            return button
        })
        presets.distribution = .fillEqually
        presets.spacing = 6

        let startButton = FlatButton(id: "StartButton", title: "Start", font: .systemFont(ofSize: 14, weight: .semibold), height: 36) {
            [unowned self] in start()
        }
        startButton.fill = NSColor(srgbRed: 0, green: 0x7A / 255, blue: 1, alpha: 1)

        let column = NSStackView(views: [timeBox, hint, presets, startButton, shortcutsLabel()])
        column.orientation = .vertical
        column.spacing = 12
        column.setCustomSpacing(0, after: timeBox)
        column.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor.gray(0x1A).cgColor
        content.layer?.borderColor = NSColor.gray(0x3A).cgColor
        content.layer?.borderWidth = 1
        content.layer?.cornerRadius = 10
        content.addSubview(column)
        content.addSubview(closeButton)
        NSLayoutConstraint.activate([
            content.widthAnchor.constraint(equalToConstant: 280),
            closeButton.topAnchor.constraint(equalTo: content.topAnchor, constant: 10),
            closeButton.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -10),
            column.topAnchor.constraint(equalTo: closeButton.bottomAnchor),
            column.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 18),
            column.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -18),
            column.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -16),
        ] + column.views.map { $0.widthAnchor.constraint(equalTo: column.widthAnchor) })
        return content
    }

    private func shortcutsLabel() -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: "")
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineSpacing = 2
        let text = NSMutableAttributedString(
            string: "While playing, press Control+Option and\nP pause · R restart · H hide · L lock",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.muted, .paragraphStyle: style])
        for key in ["P pause", "R restart", "H hide", "L lock"] {
            let start = (text.string as NSString).range(of: key).location
            text.addAttribute(.foregroundColor, value: NSColor.white, range: NSRange(location: start, length: 1))
        }
        label.attributedStringValue = text
        label.isSelectable = false
        return label
    }

    private func start() {
        guard let seconds = TimeText.parse(timeBox.stringValue) else {
            hint.stringValue = SetupWindow.invalidHint
            hint.textColor = .timerAmber
            timeBox.selectText(nil)
            return
        }
        setTime(seconds)
        onStart(seconds)
    }

    private func setTime(_ seconds: Int) {
        timeBox.stringValue = TimeText.format(seconds)
        showUsualHint()
    }

    private func nudge(up: Bool, finely: Bool) {
        guard let seconds = TimeText.parse(timeBox.stringValue) else { return }
        setTime(TimeText.nudge(seconds, by: finely ? 10 : 60, up: up))
    }

    private func scroll(_ event: NSEvent) {
        // After a flick the trackpad keeps scrolling by itself, which would overshoot.
        guard event.momentumPhase.isEmpty else { return }

        // With Shift held, macOS reports a mouse wheel as scrolling sideways.
        var distance = event.scrollingDeltaY != 0 ? event.scrollingDeltaY : event.scrollingDeltaX
        // Up is always more, whichever way "natural scrolling" moves a page.
        if event.isDirectionInvertedFromDevice { distance = -distance }

        let steps = scrollSteps.add(distance, isPrecise: event.hasPreciseScrollingDeltas)
        for _ in 0..<abs(steps) { nudge(up: steps > 0, finely: event.modifierFlags.contains(.shift)) }
    }

    private func showUsualHint() {
        hint.stringValue = SetupWindow.usualHint
        hint.textColor = .muted
    }

    func controlTextDidChange(_ notification: Notification) {
        if timeBox.stringValue.count > SetupWindow.maxLength {
            timeBox.stringValue = String(timeBox.stringValue.prefix(SetupWindow.maxLength))
        }
        showUsualHint()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
        switch command {
        case #selector(insertNewline(_:)): start()
        case #selector(moveUp(_:)): nudge(up: true, finely: false)
        case #selector(moveDown(_:)): nudge(up: false, finely: false)
        case #selector(moveUpAndModifySelection(_:)): nudge(up: true, finely: true)
        case #selector(moveDownAndModifySelection(_:)): nudge(up: false, finely: true)
        default: return false
        }
        return true
    }
}
