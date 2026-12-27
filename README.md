# Countdown Timer

A small countdown timer for Windows and Mac that stays on top of everything, including fullscreen games.
Set a time, press Start, and it shrinks to a tiny timer in the corner of the screen. When time is up
it says **Finished** and counts how long ago that was, until you dismiss it.

There is nothing to install.

![The timer in the top-right corner of a fullscreen game](docs/in-game.png)

*The timer over a stand-in for a fullscreen game, used by the automated tests.*

## Download

| | Download | Works on |
|---|---|---|
| **Windows** | **[CountdownTimer.exe](https://github.com/weilidai2001/countdown-timer-2026/releases/latest/download/CountdownTimer.exe)** | Windows 10 (version 1903 or later) and Windows 11 |
| **Mac** | **[CountdownTimer-mac.zip](https://github.com/weilidai2001/countdown-timer-2026/releases/latest/download/CountdownTimer-mac.zip)** | macOS 13 or later, Apple silicon and Intel |

Both systems warn you the first time, because the app isn't signed with a paid certificate. It doesn't mean
a virus was found.

### Opening it on Windows

1. Double-click the file. Windows will probably say **"Windows protected your PC"**.
2. Click **More info**, then **Run anyway**.

If there is no "Run anyway" button, Smart App Control is on, and it blocks most unsigned apps. The only way
round it is to turn it off for the whole PC, under Windows Security > App & browser control.

### Opening it on a Mac

1. Double-click the zip if your browser hasn't already opened it, and drag **Countdown Timer** to Applications.
2. Double-click the app. macOS says **"Countdown Timer.app" Not Opened**. Click **Done**, not the
   highlighted button, which moves it to the Trash (or Bin).
3. Open **System Settings > Privacy & Security**, scroll down to **Security** and click **Open Anyway**.
   The button is only there for about an hour after step 2.
4. Confirm, and enter your password if asked.

From then on it opens normally. A Mac managed by an employer or school may not allow step 3.

## How it works

### 1. Choose a time

| Windows | Mac |
|---|---|
| <img src="docs/setup.png" width="280" alt="Setup window on Windows showing 24:00, preset buttons and a Start button"> | <img src="docs/mac/setup.png" width="280" alt="The same setup window on a Mac"> |

It starts at 24 minutes the first time. After that it remembers the last time you used.

Type a time (`24`, `24:30` or `1:30:00`), scroll to change it by a minute, or hold Shift and scroll to
change it by 10 seconds.

### 2. Play

| Windows | Mac | |
|---|---|---|
| <img src="docs/running.png" height="30" alt="24 minutes in green"> | <img src="docs/mac/running.png" height="30" alt="24 minutes in green, on a Mac"> | Running. The line underneath shows how much time is left. |
| <img src="docs/hover.png" height="30" alt="The timer with four buttons"> | <img src="docs/mac/hover.png" height="30" alt="The timer with four buttons, on a Mac"> | Point at it for pause, restart, lock and stop. |
| <img src="docs/paused.png" height="30" alt="Grey time with a pause symbol"> | <img src="docs/mac/paused.png" height="30" alt="Grey time with a pause symbol, on a Mac"> | Paused. |
| <img src="docs/nearly-done.png" height="30" alt="Two seconds left in amber"> | <img src="docs/mac/nearly-done.png" height="30" alt="Two seconds left in amber, on a Mac"> | Amber for the last minute, or the last fifth of a countdown under five minutes. |
| <img src="docs/finished.png" height="30" alt="Finished on a green background, with a small negative time"> | <img src="docs/mac/finished.png" height="30" alt="Finished on a green background, with a small negative time, on a Mac"> | Time is up. It pulses for a few seconds, then stays on the screen. The small time counts how long ago it finished. |

Drag the timer anywhere; it remembers where you left it. Clicking it never takes focus away from the game.

These shortcuts work from inside a game:

| Windows | Mac | What it does |
|---|---|---|
| Ctrl+Alt+P | Control+Option+P | Pause or resume |
| Ctrl+Alt+R | Control+Option+R | Restart |
| Ctrl+Alt+H | Control+Option+H | Hide or show. It reappears by itself when time is up. |
| Ctrl+Alt+L | Control+Option+L | Lock or unlock. While locked, clicks pass straight through to the game. |

Lost the timer? Open the app again and it comes back, unlocked.

On a Mac the app has no icon in the Dock. To quit it, stop the timer, then close the window where you choose a time.

![The Mac timer saying Finished over a fullscreen game](docs/mac/in-game.png)

*The Mac version when time is up, over the same stand-in for a game.*

## If a game hides the timer

**On Windows**, set the game's display mode to **borderless** or **windowed fullscreen**. A few games, mostly
older ones, use "exclusive" fullscreen, which takes over the whole display and hides every other window.

To check a game, change the volume while playing. If the Windows volume popup shows over the game,
the timer should too.

**On a Mac**, any fullscreen mode should work. If a game does hide the timer, try its windowed mode.

## For developers

There are two small native apps, one for each system. Each uses what the system already provides, which is
why the downloads are so small. They share the design, this page, the releases and a list of test cases for
how times are written, but not code: the Windows app's framework doesn't run on a Mac.

This is the successor to [electron-countdown-timer](https://github.com/weilidai2001/electron-countdown-timer),
which closes Chrome and locks a Mac's screen when time is up. This one only shows a message.

| | Windows | Mac |
|---|---|---|
| Built with | C# and WPF, on .NET Framework 4.8 | Swift and AppKit |
| Window for choosing a time | `src/SetupWindow.xaml` | `mac/App/SetupWindow.swift` |
| Floating timer | `src/OverlayWindow.xaml` | `mac/App/OverlayPanel.swift`, `PillView.swift` |
| Logic, without any UI | `Countdown`, `TimeText`, `Placement` and `Settings` in `src` | The same names in `mac/App` |
| Tests of the logic | `tests/UnitTests` | `mac/UnitTests` |
| Tests that drive the real app over a fake game, and take screenshots | `tests/on-screen.ps1` | `mac/OnScreenTests` |

Both sets of tests read `tests/time-text-cases.txt`, so the two apps write and read times the same way.

To build on Windows with the [.NET SDK](https://dotnet.microsoft.com/download):

```
dotnet build src/CountdownTimer.csproj -c Release -o out
```

To build on a Mac with [Xcode](https://developer.apple.com/xcode/):

```
mac/build.sh out
```

Every push is built and tested on GitHub, on Windows and on two versions of macOS. To publish a new version, push a
tag such as `v1.2.0`; once the tests pass, the release appears with both downloads attached.

Settings are kept in `%APPDATA%\CountdownTimer\settings.txt` on Windows, and in
`~/Library/Preferences/io.github.weilidai2001.countdown-timer.plist` on a Mac. To remove the app completely,
delete it and that file.
