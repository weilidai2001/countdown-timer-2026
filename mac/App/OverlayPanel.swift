import AppKit
import Carbon.HIToolbox

/// The small timer that floats above everything else and never takes focus from the game.
final class OverlayPanel: NSPanel {
    var onStop: () -> Void = {}

    private var countdown: Countdown
    private let settings: Settings
    private let hotkeys = Hotkeys()
    private var pill: PillView!
    private var ticker: Timer?
    private var activity: NSObjectProtocol?
    private var shownSecond = 0
    private var isFinishedShown = false

    /// The corner nearest the digits while the timer is dragged. Kept apart from the window's own
    /// position, which macOS rounds at every step, so a long drag would drift.
    private var draggedCorner: CGPoint?

    init(countdown: Countdown, settings: Settings) {
        self.countdown = countdown
        self.settings = settings
        super.init(contentRect: NSRect(x: 0, y: 0, width: 100, height: PillView.height),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)

        title = "Countdown Timer overlay"
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        canHide = false
        isOpaque = false
        hasShadow = false
        backgroundColor = .clear
        animationBehavior = .none
        appearance = NSAppearance(named: .darkAqua)
        allowsToolTipsWhenApplicationIsInactive = true

        level = .aboveGames
        collectionBehavior = [
            .canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .stationary, .ignoresCycle,
        ]

        pill = PillView(
            onPause: { [unowned self] in togglePause() },
            onRestart: { [unowned self] in restart() },
            onLock: { [unowned self] in ignoresMouseEvents = true },
            onStop: { [unowned self] in close() })
        pill.onDrag = { [unowned self] distance, ended in drag(by: distance, ended: ended) }
        contentView = pill
    }

    func start() {
        registerHotkeys()
        NotificationCenter.default.addObserver(
            self, selector: #selector(place), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        // macOS slows down apps with nothing on the screen, which would make a hidden timer finish late.
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "Counting down")

        let ticker = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker

        draw()
        place()
        orderFrontRegardless()
    }

    /// Undoes hiding and locking.
    func bringBack() {
        ignoresMouseEvents = false
        orderFrontRegardless()
    }

    override func close() {
        ticker?.invalidate()
        hotkeys.unregisterAll()
        NotificationCenter.default.removeObserver(self)
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        super.close()
        onStop()
    }

    // Without this macOS keeps the timer from being dragged over the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    /// Counts down to zero, then on below it.
    private var currentSecond: Int { countdown.secondsLeft - countdown.secondsOver }

    private func tick() {
        // Redraw only when the digits change, to leave the graphics card to the game.
        if currentSecond != shownSecond { draw() }
        guard isVisible else { return }

        // In case a game has put a window at the same level. When already in front this does nothing.
        orderFrontRegardless()

        // Checked here because macOS only reports the pointer leaving if it can still see the timer.
        let hovered = !ignoresMouseEvents && NSMouseInRect(NSEvent.mouseLocation, frame, false)
        if hovered != pill.showsButtons, draggedCorner == nil {
            pill.showsButtons = hovered
            fitWidth()
        }
    }

    private func draw() {
        shownSecond = currentSecond
        pill.show(countdown)
        if countdown.isFinished != isFinishedShown {
            isFinishedShown = countdown.isFinished
            pill.setFinishedBackground(isFinishedShown)
            // A hidden timer still has to say that time is up.
            if isFinishedShown { orderFrontRegardless() }
        }
        fitWidth()
    }

    private func togglePause() {
        countdown.togglePause()
        draw()
    }

    private func restart() {
        countdown.restart()
        draw()
    }

    private func toggleHidden() {
        if isVisible { orderOut(nil) } else { bringBack() }
    }

    private func registerHotkeys() {
        register(kVK_ANSI_P, "P", pill.pauseButton, "Pause or resume") { $0.togglePause() }
        register(kVK_ANSI_R, "R", pill.restartButton, "Restart") { $0.restart() }
        register(kVK_ANSI_H, "H", nil, "") { $0.toggleHidden() }

        // Without its shortcut a locked timer would be hard to unlock.
        if !register(kVK_ANSI_L, "L", pill.lockButton, "Lock: clicks pass through", action: { $0.ignoresMouseEvents.toggle() }) {
            pill.lockButton.isHidden = true
        }
    }

    /// Fails when another program already owns the shortcut; the button then omits it.
    @discardableResult
    private func register(_ keyCode: Int, _ letter: String, _ button: FlatButton?, _ tip: String,
                          action: @escaping (OverlayPanel) -> Void) -> Bool {
        let registered = hotkeys.register(keyCode) { [unowned self] in action(self) }
        button?.toolTip = registered ? "\(tip) (Control+Option+\(letter))" : tip
        return registered
    }

    /// Puts the timer where it was last left.
    @objc private func place() {
        guard let main = NSScreen.screens.first else { return }
        let placement = settings.placement
            ?? .initial(menuBarHeight: main.frame.maxY - main.visibleFrame.maxY)
        let screen = NSScreen.screens.first { $0.identifier == placement.display } ?? main

        pill.isAlignedRight = placement.fromRight
        let size = CGSize(width: pill.width(withButtons: true), height: PillView.height)
        setFrame(placement.frame(for: size, on: screen.frame), display: true)
    }

    /// Makes room for what is shown, keeping the digits where they are.
    private func fitWidth() {
        let width = pill.width(withButtons: true)
        guard width != frame.width else { return }
        let x = pill.isAlignedRight ? frame.maxX - width : frame.minX
        setFrame(NSRect(x: x, y: frame.minY, width: width, height: frame.height), display: true)
    }

    private func drag(by distance: CGVector, ended: Bool) {
        var corner = draggedCorner ?? CGPoint(x: pill.isAlignedRight ? frame.maxX : frame.minX, y: frame.minY)
        corner.x += distance.dx
        corner.y += distance.dy
        draggedCorner = ended ? nil : corner
        setFrameOrigin(NSPoint(x: pill.isAlignedRight ? corner.x - frame.width : corner.x, y: corner.y))
        guard ended, let screen = screen ?? NSScreen.screens.first else { return }

        // Measure from the digits, which stay put, and not from buttons that are about to fold away.
        let width = pill.width(withButtons: false)
        let x = pill.isAlignedRight ? frame.maxX - width : frame.minX
        settings.placement = .dropped(
            at: CGRect(x: x, y: frame.minY, width: width, height: frame.height),
            on: screen.frame, display: screen.identifier)
        place()
    }
}

private extension NSScreen {
    /// Stays the same when displays are unplugged and plugged back in.
    var identifier: String {
        let number = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID ?? 0
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(number)?.takeRetainedValue() else { return "" }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
