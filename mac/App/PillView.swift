import AppKit

/// Everything drawn in the floating timer. It reports what is pressed or dragged and decides nothing.
final class PillView: NSView {
    static let height: CGFloat = 30
    private static let background = NSColor(white: 0, alpha: 0.9)

    let pauseButton: FlatButton
    let restartButton: FlatButton
    let lockButton: FlatButton
    let stopButton: FlatButton

    /// How far the pointer moved, and whether that was the end of the drag.
    var onDrag: (CGVector, _ ended: Bool) -> Void = { _, _ in }

    /// Keeps the digits against this side, so the buttons open the other way without moving them.
    var isAlignedRight = true { didSet { arrange() } }

    var showsButtons = false { didSet { updateVisibility() } }

    private let timeLabel = NSTextField.label(id: "TimeLabel", font: .systemFont(ofSize: 20), color: .white)
    private let overLabel = NSTextField.label(
        id: "OverLabel", font: .monospacedSystemFont(ofSize: 12, weight: .regular), color: NSColor(white: 1, alpha: 0.8))
    private let pausedMark = NSImageView()
    private let time: NSStackView
    private let buttons: NSStackView
    private let row = NSStackView()
    private let progress = CALayer()

    private var isPaused = false
    private var isFinished = false
    private var fractionLeft = 1.0
    private var lastPointer: CGPoint?

    init(onPause: @escaping () -> Void, onRestart: @escaping () -> Void,
         onLock: @escaping () -> Void, onStop: @escaping () -> Void) {
        pauseButton = FlatButton(id: "PauseButton", symbol: "pause", name: "Pause", onPress: onPause)
        restartButton = FlatButton(id: "RestartButton", symbol: "arrow.clockwise", name: "Restart", onPress: onRestart)
        lockButton = FlatButton(id: "LockButton", symbol: "lock", name: "Lock so clicks pass through", onPress: onLock)
        stopButton = FlatButton(id: "StopButton", symbol: "xmark", name: "Stop", onPress: onStop)
        stopButton.toolTip = "Stop"
        time = NSStackView(views: [timeLabel, overLabel])
        buttons = NSStackView(views: [pauseButton, restartButton, lockButton, stopButton])
        super.init(frame: NSRect(x: 0, y: 0, width: 100, height: PillView.height))

        time.alignment = .firstBaseline
        time.spacing = 6
        buttons.spacing = 0
        row.spacing = 6
        row.alignment = .centerY
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
        ])
        pausedMark.image = NSImage(systemSymbolName: "pause", accessibilityDescription: "Paused")?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .medium))
        pausedMark.contentTintColor = .muted

        wantsLayer = true
        layer?.cornerRadius = 5
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(white: 1, alpha: 0.15).cgColor
        layer?.backgroundColor = PillView.background.cgColor
        layer?.addSublayer(progress)
        arrange()
        updateVisibility()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// The width everything needs, or would need without the buttons.
    func width(withButtons: Bool) -> CGFloat {
        let buttonsWidth = showsButtons && !withButtons ? buttons.fittingSize.width + row.spacing : 0
        return (row.fittingSize.width - buttonsWidth + 18).rounded(.up)
    }

    func show(_ countdown: Countdown) {
        isFinished = countdown.isFinished
        isPaused = countdown.isPaused
        fractionLeft = countdown.fractionLeft
        let color: NSColor = isPaused ? .muted : countdown.isNearlyDone ? .timerAmber : .timerGreen

        timeLabel.stringValue = isFinished ? "Finished" : TimeText.format(countdown.secondsLeft)
        timeLabel.textColor = isFinished ? .white : color
        timeLabel.font = isFinished
            ? .systemFont(ofSize: 16, weight: .semibold) : .monospacedSystemFont(ofSize: 19, weight: .regular)
        overLabel.stringValue = TimeText.formatOver(countdown.secondsOver)
        pauseButton.setSymbol(isPaused ? "play" : "pause", name: isPaused ? "Resume" : "Pause")
        progress.backgroundColor = color.cgColor
        updateVisibility()
        needsLayout = true
    }

    /// Turns the background green, pulsing for a few seconds if the Mac allows motion.
    func setFinishedBackground(_ finished: Bool) {
        layer?.removeAllAnimations()
        layer?.backgroundColor = (finished ? NSColor.finished : PillView.background).cgColor
        guard finished, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }

        let pulse = CABasicAnimation(keyPath: "backgroundColor")
        pulse.toValue = NSColor.finishedPulse.cgColor
        pulse.duration = 0.5
        pulse.autoreverses = true
        pulse.repeatCount = 5
        layer?.add(pulse, forKey: "pulse")
    }

    private func arrange() {
        let inwards: [NSView] = [time, pausedMark, buttons]
        row.setViews(isAlignedRight ? inwards.reversed() : inwards, in: .leading)
    }

    private func updateVisibility() {
        overLabel.isHidden = !isFinished
        progress.isHidden = isFinished
        pauseButton.isHidden = isFinished
        buttons.isHidden = !showsButtons
        // The buttons already include the paused state, so the mark only shows without them.
        pausedMark.isHidden = !isPaused || showsButtons
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        progress.frame = CGRect(x: 5, y: 1, width: (bounds.width - 10) * fractionLeft, height: 2)
        CATransaction.commit()
    }

    // The whole pill can be dragged, so only the buttons get clicks of their own.
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        return hit == nil || hit is FlatButton ? hit : self
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { lastPointer = pointer(event) }
    override func mouseDragged(with event: NSEvent) { drag(event, ended: false) }

    override func mouseUp(with event: NSEvent) {
        drag(event, ended: true)
        lastPointer = nil
    }

    private func drag(_ event: NSEvent, ended: Bool) {
        guard let from = lastPointer else { return }
        let to = pointer(event)
        lastPointer = to
        onDrag(CGVector(dx: to.x - from.x, dy: from.y - to.y), ended)
    }

    /// Where the pointer was when it caused the event, counting down from the top of the screen. On
    /// a busy Mac that can be some way from where it is by now.
    private func pointer(_ event: NSEvent) -> CGPoint { event.cgEvent?.location ?? .zero }
}
