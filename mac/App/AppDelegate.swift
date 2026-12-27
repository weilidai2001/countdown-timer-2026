import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = Settings()
    private var setup: SetupWindow?
    private var overlay: OverlayPanel?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let running = otherCopy() else { return openSetup() }

        // Already running from another folder: bring back its timer instead of starting a second one.
        NSWorkspace.shared.openApplication(at: running, configuration: .init()) { _, error in
            let failed = error != nil
            DispatchQueue.main.async { if failed { self.openSetup() } else { NSApp.terminate(nil) } }
        }
    }

    /// Opening the app again brings back a timer that is hidden or locked.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if let overlay {
            overlay.bringBack()
            giveBackFocus()
        } else {
            showSetup()
        }
        return false
    }

    private func otherCopy() -> URL? {
        guard let id = Bundle.main.bundleIdentifier else { return nil }
        return NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .first { $0 != .current }?.bundleURL
    }

    private func openSetup() {
        NSApp.mainMenu = makeMenu()
        let setup = SetupWindow(seconds: settings.seconds)
        setup.onStart = { [unowned self] in start($0) }
        self.setup = setup
        showSetup()
    }

    private func showSetup() {
        NSApp.activate(ignoringOtherApps: true)
        setup?.makeKeyAndOrderFront(nil)
    }

    private func start(_ seconds: Int) {
        settings.seconds = seconds
        let overlay = OverlayPanel(countdown: Countdown(seconds: seconds), settings: settings)
        overlay.onStop = { [unowned self] in
            self.overlay = nil
            showSetup()
        }
        self.overlay = overlay
        setup?.orderOut(nil)
        overlay.start()
        giveBackFocus()
    }

    /// Hiding is how an app on macOS returns to the one used before it. The timer opts out of being hidden.
    private func giveBackFocus() { NSApp.hide(nil) }

    /// The menu is never seen, but without it the usual shortcuts for editing and quitting don't work.
    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        for (title, items) in [
            ("Countdown Timer", [("Close", #selector(NSApplication.terminate(_:)), "w"),
                                 ("Quit", #selector(NSApplication.terminate(_:)), "q")]),
            ("Edit", [("Undo", Selector(("undo:")), "z"), ("Cut", #selector(NSText.cut(_:)), "x"),
                      ("Copy", #selector(NSText.copy(_:)), "c"), ("Paste", #selector(NSText.paste(_:)), "v"),
                      ("Select All", #selector(NSText.selectAll(_:)), "a")]),
        ] {
            let submenu = NSMenu(title: title)
            for (name, action, key) in items { submenu.addItem(withTitle: name, action: action, keyEquivalent: key) }
            menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = submenu
        }
        return menu
    }
}
