// Drives the real app with the mouse and keyboard over a fake fullscreen game, and takes screenshots.
// It takes over the mouse, so it is meant for a machine nobody is using.
// The parts are independent. Without a name they run one after another.
// Usage: OnScreenTests <path to Countdown Timer.app> <folder for screenshots> [part]
import AppKit
import Carbon.HIToolbox

let appURL = URL(fileURLWithPath: CommandLine.arguments[1])
let shots = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let bundleID = Bundle(url: appURL)!.bundleIdentifier!
let desk = Desk()
// macOS only answers questions about other apps' windows to something that is an app itself.
NSApplication.shared.setActivationPolicy(.prohibited)
let screen = NSScreen.screens[0].frame
let started = ProcessInfo.processInfo.systemUptime
var failures = 0

try FileManager.default.createDirectory(at: shots, withIntermediateDirectories: true)
print("macOS \(ProcessInfo.processInfo.operatingSystemVersionString), screen \(Int(screen.width))x\(Int(screen.height))")
guard AXIsProcessTrusted(), CGPreflightScreenCaptureAccess() else {
    print("FAIL  needs the Accessibility and Screen Recording permissions")
    exit(1)
}

let parts: KeyValuePairs = [
    "setup": testSetup,
    "space": { testControls(over: "space") },
    "cover": { testControls(over: "cover") },
    "placement": testPlacement,
    "finish": testFinish,
]
for (name, test) in parts where CommandLine.arguments.count < 4 || CommandLine.arguments[3] == name { test() }

print("\(failures) failed")
if failures > 0 { exit(1) }

// MARK: - Tests

func testSetup() {
    print("\nSetup window")
    forget()
    openApp()
    check("first run offers 24:00", text("TimeBox") == "24:00")
    check("the setup window has the keyboard", waitFor("focus") { desk.frontApp() == timerApp()?.processIdentifier })
    shoot("setup", around: bounds("StartButton").union(bounds("TimeBox")).insetBy(dx: -40, dy: -75))

    desk.move(to: middle("TimeBox"))
    desk.scroll(1)
    check("scrolling up adds a minute (\(text("TimeBox") ?? ""))", text("TimeBox") == "25:00")
    desk.scroll(-1)
    desk.scroll(-1, holding: .maskShift)
    check("scrolling with Shift takes 10 seconds (\(text("TimeBox") ?? ""))", text("TimeBox") == "23:50")
    desk.press(kVK_UpArrow)
    check("the up arrow adds a minute (\(text("TimeBox") ?? ""))", text("TimeBox") == "24:00")
    click("Preset12")
    check("a preset sets the time", text("TimeBox") == "12:00")

    typeTime("99:99")
    desk.press(kVK_Return)
    check("a bad time is explained", text("Hint")?.hasPrefix("Try 24") == true)
    check("a bad time does not start", !isTimerShown())
    shoot("setup-invalid", around: bounds("StartButton").union(bounds("TimeBox")).insetBy(dx: -40, dy: -75))
    typeTime("1:30:00")
    desk.press(kVK_Return)
    check("a typed time starts with Return", waitFor("timer") { ["1:30:00", "90:00", "89:59"].contains(time()) })
    check("the setup window goes away", waitFor("setup to go") { text("StartButton") == nil })
    quit()
}

func testControls(over mode: String) {
    print("\nControls, over a game in \(mode) mode")
    forget()
    openApp()
    click("StartButton")
    check("the timer appears", waitFor("timer") { isTimerShown() })
    check("the timer starts below the menu bar", bounds("TimeLabel").minY > 24)
    if mode == "space" { shootScreen("desktop") }

    let game = openGame(mode)
    let digits = middle("TimeLabel")
    check("the timer is above the game", waitFor("on top") { isTimer(at: digits) })
    let samples = (0..<30).filter { _ in pause(0.2); return isTimer(at: digits) }.count
    check("it stays above while the game keeps claiming the front (\(samples) of 30 samples)", samples == 30)
    let first = time()
    check("the time counts down from \(first ?? "nothing")", waitFor("tick", 3) { time() != first })
    check("the digits can be seen", greenPixels(around: bounds("TimeLabel")) > 40)
    shootScreen("game-running-\(mode)")
    shootPill("running")
    check("clicks beside the timer reach the game", desk.owner(at: CGPoint(x: digits.x - 150, y: digits.y)) == game.processIdentifier)

    check("buttons are hidden until then", text("StopButton") == nil)
    hover()
    check("the digits stay put on hover", abs(middle("TimeLabel").x - digits.x) <= 1)
    shootPill("hover")
    click("PauseButton")
    let held = time()
    pause(2.2)
    check("the pause button holds the time", time() == held)
    check("the game keeps focus after a click on the timer", desk.frontApp() == game.processIdentifier)
    desk.move(to: away)
    check("the buttons fold away again", waitFor("buttons to go") { text("StopButton") == nil })
    shootPill("paused")

    desk.shortcut(kVK_ANSI_P)
    check("Control+Option+P resumes", waitFor("tick", 3) { time() != held })
    desk.shortcut(kVK_ANSI_R)
    check("Control+Option+R restarts (\(time() ?? ""))", ["24:00", "23:59"].contains(time()))
    desk.shortcut(kVK_ANSI_H)
    check("Control+Option+H hides", waitFor("hidden") { !isTimerShown() })
    desk.shortcut(kVK_ANSI_H)
    check("Control+Option+H shows again", waitFor("shown") { isTimerShown() })
    desk.shortcut(kVK_ANSI_L)
    check("Control+Option+L lets clicks through", waitFor("click-through") { desk.owner(at: digits) == game.processIdentifier })
    desk.move(to: digits)
    pause(0.5)
    check("a locked timer shows no buttons", isTimerShown() && text("StopButton") == nil)
    check("the game keeps focus after shortcuts", desk.frontApp() == game.processIdentifier)
    desk.move(to: away)

    desk.shortcut(kVK_ANSI_H)
    _ = waitFor("hidden") { !isTimerShown() }
    open(appURL)
    check("opening the app again brings the timer back, unlocked", waitFor("on top") { isTimerShown() && isTimer(at: digits) })
    check("and the game gets the focus back", waitFor("focus") { desk.frontApp() == game.processIdentifier })

    desk.shortcut(kVK_ANSI_H)
    _ = waitFor("hidden") { !isTimerShown() }
    let copy = FileManager.default.temporaryDirectory.appendingPathComponent("Copy of the timer.app")
    try? FileManager.default.removeItem(at: copy)
    try? FileManager.default.copyItem(at: appURL, to: copy)
    open(copy)
    check("so does opening a second copy", waitFor("on top") { isTimerShown() && isTimer(at: digits) })
    check("only one copy runs", waitFor("one copy") { timerApps().count == 1 })

    hover()
    click("StopButton")
    check("stop returns to the setup window, above the game", waitFor("setup") {
        text("StartButton") != nil && desk.owner(at: middle("StartButton")) == timerApp()?.processIdentifier
    })
    shootScreen("game-setup-\(mode)")
    typeTime("0:07")
    check("which has the keyboard", text("TimeBox") == "0:07")
    game.terminate()
    quit()
}

func testPlacement() {
    print("\nPlacement")
    forget()
    openApp()
    click("StartButton")
    _ = waitFor("timer") { isTimerShown() }
    let game = openGame("space")

    let from = middle("TimeLabel")
    let to = CGPoint(x: 120, y: screen.height - 90)
    desk.drag(from: from, to: to)
    let dropped = middle("TimeLabel")
    check("the timer can be dragged (\(Int(dropped.x)),\(Int(dropped.y)))", near(dropped, to, 3))
    shootPill("hover-left")
    desk.move(to: away)
    pause(0.5)
    check("the digits stay where they were dropped", near(middle("TimeLabel"), to, 3))

    desk.drag(from: to, to: CGPoint(x: screen.width - 60, y: 6))
    desk.move(to: away)
    pause(0.5)
    check("it can cover the very top of the screen", pill().minY <= 1)
    desk.drag(from: middle("TimeLabel"), to: to)
    desk.move(to: away)

    if let old = desk.changeResolution() {
        pause(2)
        let height = CGDisplayBounds(CGMainDisplayID()).height
        let moved = middle("TimeLabel")
        check("it keeps its corner from \(Int(screen.height)) to \(Int(height)) points high",
              height != screen.height && abs((height - moved.y) - (screen.height - to.y)) <= 3)
        CGDisplaySetDisplayMode(CGMainDisplayID(), old, nil)
        pause(2)
    } else {
        print("      (this display has only one resolution)")
    }

    hover()
    click("StopButton")
    _ = waitFor("setup") { text("StartButton") != nil }
    click("StartButton")
    _ = waitFor("timer") { isTimerShown() }
    desk.move(to: away)
    pause(0.5)
    check("the timer reopens where it was left", near(middle("TimeLabel"), to, 3))
    game.terminate()
    quit()
}

func testFinish() {
    print("\nFinish")
    forget()
    openApp()
    typeTime("0:12")
    click("StartButton")
    _ = waitFor("timer") { isTimerShown() }
    let game = openGame("space")
    check("the time gets close", waitFor("00:02", 15) { time() == "00:02" })
    shootPill("nearly-done")
    check("no time past the end while it is running", over() == nil)
    desk.shortcut(kVK_ANSI_H)
    check("says Finished, even if it was hidden", waitFor("finished") { isTimerShown() && time() == "Finished" })

    let first = over() ?? -1
    let since = Date()
    check("time past the end starts near zero (\(first))", (0...2).contains(first))
    pause(6)
    let counted = (over() ?? -1) - first
    let passed = Date().timeIntervalSince(since)
    check("it keeps up with the clock (\(counted) after \(Int(passed)) seconds)", abs(Double(counted) - passed) <= 1.5)
    check("Finished stays on the screen", isTimerShown() && time() == "Finished")
    let big = bounds("TimeLabel"), small = bounds("OverLabel")
    check("time past the end is smaller and follows Finished", small.height < big.height && small.minX >= big.maxX - 4)
    let held = over() ?? 0
    desk.shortcut(kVK_ANSI_P)
    pause(2)
    check("the pause shortcut does not stop it", (over() ?? 0) > held)
    desk.shortcut(kVK_ANSI_H)
    pause(1)
    check("a finished timer can be hidden", !isTimerShown())
    desk.shortcut(kVK_ANSI_H)
    check("Finished is above the game", waitFor("on top") { isTimer(at: middle("TimeLabel")) })
    shootPill("finished")
    shootScreen("game-finished")
    hover()
    shootPill("finished-hover")
    click("RestartButton")
    check("restart works after finishing (\(time() ?? ""))", time()?.hasPrefix("00:1") == true)
    check("restart clears the time past the end", over() == nil)
    desk.move(to: away)
    check("it finishes again", waitFor("finished", 15) { time() == "Finished" })
    check("time past the end starts over (\(over() ?? -1))", (0...1).contains(over() ?? -1))
    check("the game is still running", !game.isTerminated)

    hover()
    click("StopButton")
    check("stop works after finishing", waitFor("setup") { text("StartButton") != nil })
    click("CloseButton")
    check("closing the setup window ends the app", waitFor("exit") { timerApps().isEmpty })
    openApp()
    check("the next run offers the last time used (\(text("TimeBox") ?? ""))", text("TimeBox") == "00:12")
    game.terminate()
    quit()
}

// MARK: - The app

func check(_ what: String, _ passed: Bool) {
    if !passed { print("      after \(Int(ProcessInfo.processInfo.systemUptime - started)) seconds") }
    print(passed ? "PASS  \(what)" : "FAIL  \(what)")
    fflush(stdout)
    if !passed {
        failures += 1
        shootScreen("failure-\(failures)")
    }
}

func pause(_ seconds: Double) { RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds)) }

func waitFor(_ what: String, _ seconds: Double = 10, _ test: () -> Bool) -> Bool {
    let end = Date(timeIntervalSinceNow: seconds)
    while Date() < end {
        if test() { return true }
        pause(0.1)
    }
    print("      (timed out: \(what))")
    return false
}

func timerApps() -> [NSRunningApplication] {
    NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).filter { !$0.isTerminated }
}
func timerApp() -> NSRunningApplication? { timerApps().first }

func forget() {
    let defaults = Process()
    defaults.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
    defaults.arguments = ["delete", bundleID]
    defaults.standardError = FileHandle.nullDevice
    try? defaults.run()
    defaults.waitUntilExit()
}

func open(_ url: URL) {
    NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, error in
        if let error { print("      (\(error.localizedDescription))") }
    }
}

func openApp() {
    open(appURL)
    check("the setup window opens", waitFor("setup", 20) { text("StartButton") != nil })
    pause(0.5)
}

func quit() {
    timerApps().forEach { $0.terminate() }
    _ = waitFor("exit") { timerApps().isEmpty }
}

func openGame(_ mode: String) -> NSRunningApplication {
    let process = Process()
    process.executableURL = Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent("FakeGame")
    process.arguments = [mode]
    try! process.run()
    let opened = waitFor("game", 20) {
        desk.frontApp() == process.processIdentifier && desk.owner(at: away) == process.processIdentifier
    }
    pause(2)
    check("the fake game fills the screen and has focus", opened && desk.windowFillsScreen(of: process.processIdentifier))
    return NSRunningApplication(processIdentifier: process.processIdentifier)!
}

// MARK: - What the app shows

func element(_ id: String) -> AXUIElement? {
    guard let pid = timerApp()?.processIdentifier else { return nil }
    let app = AXUIElementCreateApplication(pid)
    let windows: [AXUIElement] = attribute(app, kAXWindowsAttribute) ?? []
    return (windows + [pillElement(of: app)].compactMap { $0 }).lazy.compactMap { find(id, in: $0) }.first
}
/// Older versions of macOS leave the timer out of the app's list of windows, but it can be found by its position.
func pillElement(of app: AXUIElement) -> AXUIElement? {
    let area = pill()
    var found: AXUIElement?
    guard area != .zero,
          AXUIElementCopyElementAtPosition(app, Float(area.midX), Float(area.midY), &found) == .success,
          let found else { return nil }
    return attribute(found, kAXWindowAttribute) ?? found
}
func find(_ id: String, in parent: AXUIElement) -> AXUIElement? {
    if attribute(parent, kAXIdentifierAttribute) == id { return parent }
    let children: [AXUIElement] = attribute(parent, kAXChildrenAttribute) ?? []
    return children.lazy.compactMap { find(id, in: $0) }.first
}
func attribute<T>(_ element: AXUIElement, _ name: String) -> T? {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(element, name as CFString, &value)
    return value as? T
}
/// What an element says, or an empty text for a button; nothing if it isn't on the screen.
func text(_ id: String) -> String? { element(id).map { attribute($0, kAXValueAttribute) ?? "" } }
func bounds(_ id: String) -> CGRect {
    guard let found = element(id) else { return .zero }
    var position = CGPoint.zero, size = CGSize.zero
    if let value: AXValue = attribute(found, kAXPositionAttribute) { AXValueGetValue(value, .cgPoint, &position) }
    if let value: AXValue = attribute(found, kAXSizeAttribute) { AXValueGetValue(value, .cgSize, &size) }
    return CGRect(origin: position, size: size)
}
func middle(_ id: String) -> CGPoint { let b = bounds(id); return CGPoint(x: b.midX, y: b.midY) }
func time() -> String? { text("TimeLabel") }
/// How long ago the time ran out, in seconds; nothing while it is still running.
func over() -> Int? {
    guard let shown = text("OverLabel"), shown.hasPrefix("-") else { return nil }
    return shown.dropFirst().split(separator: ":").reduce(0) { $0 * 60 + (Int($1) ?? 0) }
}

/// The timer's own window, as macOS draws it.
func pill() -> CGRect {
    guard let pid = timerApp()?.processIdentifier else { return .zero }
    return desk.windows(of: pid).first { $0.bounds.height == 30 }?.bounds ?? .zero
}
func isTimerShown() -> Bool { pill() != .zero }
func isTimer(at point: CGPoint) -> Bool { desk.owner(at: point) == timerApp()?.processIdentifier }

// MARK: - What a person does

var away: CGPoint { CGPoint(x: 300, y: 400) }

func near(_ a: CGPoint, _ b: CGPoint, _ distance: Double) -> Bool { abs(a.x - b.x) <= distance && abs(a.y - b.y) <= distance }

func hover() {
    desk.move(to: middle("TimeLabel"))
    check("buttons appear on hover", waitFor("buttons", 3) { text("StopButton") != nil })
    pause(0.2)
}
func click(_ id: String) {
    desk.click(middle(id))
    pause(0.3)
}
func typeTime(_ time: String) {
    desk.press(kVK_ANSI_A, holding: .maskCommand)
    desk.type(time)
    pause(0.2)
}

// MARK: - Screenshots

func capture(_ area: CGRect?, to file: URL) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    let region = area.map { ["-R\($0.minX),\($0.minY),\($0.width),\($0.height)"] } ?? ["-m"]
    process.arguments = ["-x"] + region + [file.path]
    try! process.run()
    process.waitUntilExit()
}
func shoot(_ name: String, around area: CGRect) { capture(area.integral, to: shots.appendingPathComponent("\(name).png")) }
func shootScreen(_ name: String) { capture(nil, to: shots.appendingPathComponent("\(name).png")) }
func shootPill(_ name: String) { shoot(name, around: pill()) }

/// Counts pixels in the colour of the running digits, to show that they really are drawn.
func greenPixels(around area: CGRect) -> Int {
    let file = shots.appendingPathComponent("digits.png")
    capture(area.integral, to: file)
    guard let data = try? Data(contentsOf: file), let image = NSBitmapImageRep(data: data) else { return 0 }
    var count = 0
    for x in 0..<image.pixelsWide {
        for y in 0..<image.pixelsHigh {
            guard let color = image.colorAt(x: x, y: y) else { continue }
            if color.greenComponent > 0.7, color.redComponent < 0.5 { count += 1 }
        }
    }
    return count
}
