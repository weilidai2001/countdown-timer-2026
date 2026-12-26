# Countdown Timer

A small countdown timer for Windows that stays on top of everything, including fullscreen games.
Set a time, press Start, and it shrinks to a tiny timer in the corner of the screen. When time is up
it says **Finished** and stays there until you dismiss it.

It is one small `.exe` with nothing to install.

![The timer in the top-right corner of a fullscreen game](docs/in-game.png)

*The timer over a stand-in for a fullscreen game, used by the automated tests.*

## Download

**[Download CountdownTimer.exe](https://github.com/weilidai2001/countdown-timer-2026/releases/latest/download/CountdownTimer.exe)**
and double-click it. It needs Windows 10 (version 1903 or later) or Windows 11.

The first time, Windows will probably say **"Windows protected your PC"**. That is because the app isn't
signed with a paid certificate, not because a virus was found. Click **More info**, then **Run anyway**.

If there is no "Run anyway" button, Smart App Control is on, and it blocks most unsigned apps. The only way
round it is to turn it off for the whole PC, under Windows Security > App & browser control.

## How it works

### 1. Choose a time

<img src="docs/setup.png" width="280" alt="Setup window showing 24:00, preset buttons and a Start button">

It starts at 24 minutes the first time. After that it remembers the last time you used.

Type a time (`24`, `24:30` or `1:30:00`), scroll to change it by a minute, or hold Shift and scroll to
change it by 10 seconds.

### 2. Play

| | |
|---|---|
| <img src="docs/running.png" height="30" alt="24 minutes in green"> | Running. The line underneath shows how much time is left. |
| <img src="docs/hover.png" height="30" alt="The timer with four buttons"> | Point at it for pause, restart, lock and stop. |
| <img src="docs/paused.png" height="30" alt="Grey time with a pause symbol"> | Paused. |
| <img src="docs/nearly-done.png" height="30" alt="Two seconds left in amber"> | Amber for the last minute, or the last fifth of a countdown under five minutes. |
| <img src="docs/finished.png" height="30" alt="Finished on a green background"> | Time is up. It pulses for a few seconds, then stays on the screen. |

Drag the timer anywhere; it remembers where you left it. Clicking it never takes focus away from the game.

These shortcuts work from inside a game:

| Shortcut | What it does |
|---|---|
| Ctrl+Alt+P | Pause or resume |
| Ctrl+Alt+R | Restart |
| Ctrl+Alt+H | Hide or show. It reappears by itself when time is up. |
| Ctrl+Alt+L | Lock or unlock. While locked, clicks pass straight through to the game. |

Lost the timer? Open the app again and it comes back, unlocked.

## If a game hides the timer

Set the game's display mode to **borderless** or **windowed fullscreen**. A few games, mostly older ones, use
"exclusive" fullscreen, which takes over the whole display and hides every other window.

To check a game, change the volume while playing. If the Windows volume popup shows over the game,
the timer should too.

## For developers

This is a C# and WPF app for .NET Framework 4.8, which is part of Windows. That is why the download is so small.
It is the successor to [electron-countdown-timer](https://github.com/weilidai2001/electron-countdown-timer),
which closes Chrome and locks a Mac's screen when time is up. This one only shows a message.

| Path | Contents |
|---|---|
| `src/SetupWindow.xaml` | The window for choosing a time |
| `src/OverlayWindow.xaml` | The small timer that floats over the game |
| `src/Countdown.cs`, `TimeText.cs`, `Placement.cs`, `Settings.cs` | The logic, without any UI |
| `tests/UnitTests` | Tests for that logic |
| `tests/on-screen.ps1` | Drives the real app with mouse and keyboard over a fake game, and takes screenshots |

To build it on Windows with the [.NET SDK](https://dotnet.microsoft.com/download):

```
dotnet build src/CountdownTimer.csproj -c Release -o out
```

Every push is built and tested on GitHub. To publish a new version, push a tag such as `v1.1.0`; once the tests pass,
the release appears with the new exe attached.

Settings are kept in `%APPDATA%\CountdownTimer\settings.txt`. To remove the app completely, delete that folder and the exe.
