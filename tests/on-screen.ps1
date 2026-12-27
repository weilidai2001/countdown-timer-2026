# Drives the real exe with the mouse and keyboard over a fake fullscreen game, and takes screenshots.
# The parts are independent, but each needs a desktop to itself: run them on separate machines.
param(
    [Parameter(Mandatory)][string]$Exe,
    [Parameter(Mandatory)][ValidateSet('controls', 'placement', 'finish', 'scaled')][string]$Part,
    [Parameter(Mandatory)][string]$Shots
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class Win
{
    [StructLayout(LayoutKind.Sequential)] public struct Pt { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)] public struct Box { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint action, int value, IntPtr data, uint flags);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out Box b);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Pt p);
    [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr h, uint flags);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, int d, UIntPtr e);
    [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint f, UIntPtr e);
    [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
    public static IntPtr At(int x, int y) { return GetAncestor(WindowFromPoint(new Pt { X = x, Y = y }), 2); }
}
'@
# Work in real pixels, whatever the display scale.
[void][Win]::SetThreadDpiAwarenessContext([IntPtr]-4)
New-Item -ItemType Directory -Force $Shots | Out-Null
$script:failures = 0

function Check($what, $ok) {
    if ($ok) { Write-Host "PASS  $what" } else { Write-Host "FAIL  $what"; $script:failures++ }
}
function WaitFor($what, [scriptblock]$test, $seconds = 10) {
    $until = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $until) { if (& $test) { return $true }; Start-Sleep -Milliseconds 100 }
    Write-Host "      (timed out: $what)"
    return $false
}
function Window($title) { [Win]::FindWindow([NullString]::Value, $title) }
function IsShown($title) { $h = Window $title; $h -ne [IntPtr]::Zero -and [Win]::IsWindowVisible($h) }
function Find($title, $id) {
    $root = [System.Windows.Automation.AutomationElement]::FromHandle((Window $title))
    $condition = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty, $id)
    $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $condition)
}
function Middle($part) { $r = $part.Current.BoundingRectangle; @([int]($r.X + $r.Width / 2), [int]($r.Y + $r.Height / 2)) }
function Press($part) { $part.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke() }
function MoveTo($at) { [void][Win]::SetCursorPos($at[0], $at[1]); Start-Sleep -Milliseconds 300 }
function Button($flag) { [Win]::mouse_event($flag, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 80 }
function Click($at) { MoveTo $at; Button 2; Button 4; Start-Sleep -Milliseconds 200 }
function Hotkey($letter) {
    foreach ($k in 0x11, 0x12, [byte][char]$letter) { [Win]::keybd_event($k, 0, 0, [UIntPtr]::Zero) }
    foreach ($k in [byte][char]$letter, 0x12, 0x11) { [Win]::keybd_event($k, 0, 2, [UIntPtr]::Zero) }
    Start-Sleep -Milliseconds 400
}
function Shoot($name, $x, $y, $w, $h) {
    $image = New-Object System.Drawing.Bitmap($w, $h)
    $g = [System.Drawing.Graphics]::FromImage($image)
    $g.CopyFromScreen($x, $y, 0, 0, $image.Size)
    $image.Save((Join-Path $Shots "$name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $image.Dispose()
}
function ShootScreen($name) { Shoot $name 0 0 ([Win]::GetSystemMetrics(0)) ([Win]::GetSystemMetrics(1)) }
function ShootWindow($name, $title, $margin = 0) {
    $b = New-Object Win+Box
    [void][Win]::GetWindowRect((Window $title), [ref]$b)
    $x = [Math]::Max(0, $b.Left - $margin); $y = [Math]::Max(0, $b.Top - $margin)
    $right = [Math]::Min([Win]::GetSystemMetrics(0), $b.Right + $margin)
    $bottom = [Math]::Min([Win]::GetSystemMetrics(1), $b.Bottom + $margin)
    Shoot $name $x $y ($right - $x) ($bottom - $y)
}
function Time() { (Find $overlay 'TimeLabel').Current.Name }
# How long ago the time ran out, in seconds; nothing while it is still running.
function Over() {
    $label = Find $overlay 'OverLabel'
    if ($label -and $label.Current.Name -match '^-(\d\d):(\d\d)$') { [int]$Matches[1] * 60 + [int]$Matches[2] }
}
function StartWith($text) {
    (Find $setup 'TimeBox').GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue($text)
    Press (Find $setup 'StartButton')
}
function TimeBoxText() { (Find $setup 'TimeBox').GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value }
function Resize($w, $h) {
    try { Set-DisplayResolution -Width $w -Height $h -Force | Out-Null; Start-Sleep 2 } catch { Write-Host "      (cannot change resolution: $_)" }
}

$setup = 'Countdown Timer'
$overlay = 'Countdown Timer overlay'
$away = @(300, 500)
$game = $null

function OpenApp {
    $process = Start-Process $Exe -PassThru
    Check 'setup window opens' (WaitFor 'setup' { (IsShown $setup) -and (Find $setup 'StartButton') } 30)
    Start-Sleep -Milliseconds 500
    $process
}
function OpenGame {
    $process = Start-Process powershell -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\fake-game.ps1`""
    Check 'fake game opens' (WaitFor 'game' { IsShown 'Fake game' } 30)
    Start-Sleep -Milliseconds 500
    Click $away
    Check 'game has focus' ([Win]::GetForegroundWindow() -eq (Window 'Fake game'))
    $process
}
function IsOnTop($at) { [Win]::At($at[0], $at[1]) -eq (Window $overlay) }
function Aim($at) {
    # Press only what can be seen: the fake game covers the timer for a moment whenever it claims the top.
    MoveTo $at
    [void](WaitFor 'timer under the pointer' { IsOnTop $at } 3)
}
function ClickTimer($id) { Aim (Middle (Find $overlay $id)); Button 2; Button 4; Start-Sleep -Milliseconds 200 }
function HasButtons { $p = Find $overlay 'StopButton'; [bool]$p -and -not $p.Current.IsOffscreen }
function Hover {
    # Arrive in two steps: a jump to where the pointer already is would not count as moving.
    $at = Middle (Find $overlay 'TimeLabel')
    MoveTo @(($at[0] - 4), $at[1])
    MoveTo $at
    Check 'buttons appear on hover' (WaitFor 'buttons' { HasButtons } 3)
}
function Stop {
    Hover
    ClickTimer 'StopButton'
    Check 'stop returns to the setup window' (WaitFor 'setup' { IsShown $setup })
}

function TestControls {
    Check 'first run offers 24:00' ((TimeBoxText) -eq '24:00')
    ShootWindow 'setup' $setup
    StartWith 'soon'
    Check 'a bad time is explained' ((Find $setup 'Hint').Current.Name -like 'Try 24*')
    Check 'a bad time does not start' (-not (IsShown $overlay))
    ShootWindow 'setup-invalid' $setup
    StartWith '24'
    Check 'timer appears' (WaitFor 'overlay' { IsShown $overlay })
    Check 'setup window goes away' (-not (IsShown $setup))

    $script:game = OpenGame
    $gameWindow = Window 'Fake game'
    $digits = Middle (Find $overlay 'TimeLabel')
    Check 'timer is drawn above the game' (WaitFor 'on top' { IsOnTop $digits } 5)
    $onTop = 0
    1..30 | ForEach-Object { if (IsOnTop $digits) { $onTop++ }; Start-Sleep -Milliseconds 200 }
    Check "timer stays above while the game keeps claiming the top ($onTop of 30 samples)" ($onTop -ge 27)
    [void](WaitFor 'on top' { IsOnTop $digits } 5)
    $first = Time
    Check "time counts down from $first" (WaitFor 'tick' { (Time) -ne $first } 3)
    ShootScreen 'game-running'
    ShootWindow 'running' $overlay 10
    Check 'clicks beside the timer reach the game' ([Win]::At($digits[0] - 150, $digits[1]) -eq $gameWindow)

    Check 'buttons are hidden until then' (-not (HasButtons))
    Hover
    $after = Middle (Find $overlay 'TimeLabel')
    Check 'digits stay put on hover' ([Math]::Abs($after[0] - $digits[0]) -le 1)
    ShootWindow 'hover' $overlay 10
    ClickTimer 'PauseButton'
    $held = Time; Start-Sleep -Milliseconds 2200
    Check 'pause button holds the time' ((Time) -eq $held)
    Check 'game keeps focus after a click on the timer' ([Win]::GetForegroundWindow() -eq $gameWindow)
    MoveTo $away
    ShootWindow 'paused' $overlay 10

    Hotkey 'P'
    Check 'Ctrl+Alt+P resumes' (WaitFor 'tick' { (Time) -ne $held } 3)
    Hotkey 'R'
    Check "Ctrl+Alt+R restarts ($(Time))" (@('24:00', '23:59') -contains (Time))
    Hotkey 'H'
    Check 'Ctrl+Alt+H hides' (-not (IsShown $overlay))
    Hotkey 'H'
    Check 'Ctrl+Alt+H shows again' (IsShown $overlay)
    Hotkey 'L'
    Start-Sleep 1
    Check 'Ctrl+Alt+L lets clicks through' ([Win]::At($digits[0], $digits[1]) -eq $gameWindow)
    Check 'game keeps focus after shortcuts' ([Win]::GetForegroundWindow() -eq $gameWindow)
    Hotkey 'H'
    Start-Process $Exe -Wait
    Check 'opening the app again brings the timer back' (WaitFor 'on top' { (IsShown $overlay) -and (IsOnTop $digits) } 5)
    Check 'only one copy runs' (@(Get-Process CountdownTimer).Count -eq 1)
}

function TestPlacement {
    StartWith '24'
    [void](WaitFor 'overlay' { IsShown $overlay })
    $script:game = OpenGame
    $digits = Middle (Find $overlay 'TimeLabel')
    [void](WaitFor 'on top' { IsOnTop $digits } 5)

    $target = @(120, ([Win]::GetSystemMetrics(1) - 90))
    Aim $digits; Button 2
    1..10 | ForEach-Object { [void][Win]::SetCursorPos([int]($digits[0] + ($target[0] - $digits[0]) * $_ / 10), [int]($digits[1] + ($target[1] - $digits[1]) * $_ / 10)); Start-Sleep -Milliseconds 40 }
    Button 4; Start-Sleep -Milliseconds 500
    $dropped = Middle (Find $overlay 'TimeLabel')
    Check "timer can be dragged ($($dropped -join ','))" ([Math]::Abs($dropped[0] - $target[0]) -le 3 -and [Math]::Abs($dropped[1] - $target[1]) -le 3)
    ShootWindow 'hover-left' $overlay 10
    MoveTo $away

    $oldHeight = [Win]::GetSystemMetrics(1)
    Resize 1280 720
    $newHeight = [Win]::GetSystemMetrics(1)
    $moved = Middle (Find $overlay 'TimeLabel')
    Check 'the resolution changed' ($newHeight -ne $oldHeight)
    Check "timer keeps its corner from $oldHeight to $newHeight pixels high" ([Math]::Abs(($newHeight - $moved[1]) - ($oldHeight - $dropped[1])) -le 2)
    Resize 1920 1080

    Stop
    StartWith '24'
    [void](WaitFor 'overlay' { IsShown $overlay })
    $reopened = Middle (Find $overlay 'TimeLabel')
    Check 'timer reopens where it was left' ([Math]::Abs($reopened[0] - $dropped[0]) -le 2 -and [Math]::Abs($reopened[1] - $dropped[1]) -le 2)
}

function TestFinish {
    StartWith '0:12'
    [void](WaitFor 'overlay' { IsShown $overlay })
    $script:game = OpenGame
    Check 'time gets close' (WaitFor '00:02' { (Time) -eq '00:02' } 15)
    ShootWindow 'nearly-done' $overlay 10
    Check 'no time past the end while it is running' ($null -eq (Over))
    Hotkey 'H'
    Check 'says Finished, even if it was hidden' (WaitFor 'finished' { (IsShown $overlay) -and (Time) -eq 'Finished' } 10)
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $first = Over
    Check "time past the end starts near zero ($first)" ($null -ne $first -and $first -le 2)
    Start-Sleep 6
    $counted = (Over) - $first
    Check "time past the end keeps up with the clock ($counted after $([int]$clock.Elapsed.TotalSeconds) seconds)" ([Math]::Abs($counted - $clock.Elapsed.TotalSeconds) -le 1.5)
    Check 'Finished stays on the screen' ((IsShown $overlay) -and (Time) -eq 'Finished')
    $big = (Find $overlay 'TimeLabel').Current.BoundingRectangle
    $small = (Find $overlay 'OverLabel').Current.BoundingRectangle
    Check "time past the end is smaller ($($small.Height) against $($big.Height)) and follows Finished" ($small.Height -lt $big.Height -and $small.Left -ge $big.Right)
    Hotkey 'P'
    $held = Over; Start-Sleep 2
    Check 'the pause shortcut does not stop it' ((Over) -gt $held)
    Hotkey 'H'
    Start-Sleep 1
    Check 'a finished timer can be hidden' (-not (IsShown $overlay))
    Hotkey 'H'
    $digits = Middle (Find $overlay 'TimeLabel')
    Check 'Finished is above the game' (WaitFor 'on top' { IsOnTop $digits } 5)
    ShootWindow 'finished' $overlay 10
    ShootScreen 'game-finished'
    Hover
    ShootWindow 'finished-hover' $overlay 10
    ClickTimer 'RestartButton'
    Check "restart works after finishing ($(Time))" ((Time) -like '00:1*')
    Check 'restart clears the time past the end' ($null -eq (Over))
    MoveTo $away
    Check 'finishes again' (WaitFor 'finished' { (Time) -eq 'Finished' } 15)
    Check "time past the end starts over ($(Over))" ((Over) -le 1)

    Stop
    Press (Find $setup 'CloseButton')
    Check 'closing the setup window ends the app' (WaitFor 'exit' { $script:app.HasExited })
    $script:app = OpenApp
    Check "next run offers the last time used ($(TimeBoxText))" ((TimeBoxText) -eq '00:12')
}

function TestScaled {
    ShootWindow 'large-setup' $setup
    StartWith '24'
    [void](WaitFor 'overlay' { IsShown $overlay })
    $script:game = OpenGame
    $scale = [Win]::GetDpiForWindow((Window $overlay)) / 96
    Check "display is scaled ($scale)" ($scale -gt 1)

    $b = New-Object Win+Box
    [void][Win]::GetWindowRect((Window $overlay), [ref]$b)
    Check "timer is scaled ($($b.Bottom - $b.Top) pixels high)" ([Math]::Abs(($b.Bottom - $b.Top) - 30 * $scale) -le 1)
    Check 'timer sits in the top right' ([Math]::Abs([Win]::GetSystemMetrics(0) - $b.Right - 10 * $scale) -le 1 -and [Math]::Abs($b.Top - 10 * $scale) -le 1)

    ShootWindow 'large-running' $overlay
    Hover
    ShootWindow 'large-hover' $overlay
    ClickTimer 'PauseButton'
    MoveTo $away
    ShootWindow 'large-paused' $overlay

    $from = Middle (Find $overlay 'TimeLabel')
    $to = @(400, 700)
    Aim $from; Button 2
    1..10 | ForEach-Object { [void][Win]::SetCursorPos([int]($from[0] + ($to[0] - $from[0]) * $_ / 10), [int]($from[1] + ($to[1] - $from[1]) * $_ / 10)); Start-Sleep -Milliseconds 40 }
    Button 4; Start-Sleep -Milliseconds 500
    $dropped = Middle (Find $overlay 'TimeLabel')
    Check "timer lands where it is dropped ($($dropped -join ','))" ([Math]::Abs($dropped[0] - $to[0]) -le 3 -and [Math]::Abs($dropped[1] - $to[1]) -le 3)

    Stop
    StartWith '0:10'
    [void](WaitFor 'overlay' { IsShown $overlay })
    MoveTo $away
    Check 'time gets close' (WaitFor '00:02' { (Time) -eq '00:02' } 15)
    ShootWindow 'large-nearly-done' $overlay
    Check 'says Finished' (WaitFor 'finished' { (Time) -eq 'Finished' } 5)
    Start-Sleep -Milliseconds 5500
    ShootWindow 'large-finished' $overlay
}

Resize 1920 1080
if ($Part -eq 'scaled') {
    # SPI_SETLOGICALDPIOVERRIDE: three steps above 100%, the most a 1080p screen allows.
    [void][Win]::SystemParametersInfo(0x9F, 3, [IntPtr]::Zero, 1)
    Start-Sleep 2
}
Write-Host "Screen: $([Win]::GetSystemMetrics(0))x$([Win]::GetSystemMetrics(1))"
$app = OpenApp
try {
    switch ($Part) {
        'controls' { TestControls }
        'placement' { TestPlacement }
        'finish' { TestFinish }
        'scaled' { TestScaled }
    }
}
finally {
    ShootScreen "last-$Part"
    if ($game -and -not $game.HasExited) { Stop-Process $game }
    if (-not $app.HasExited) { Stop-Process $app }
}

Write-Host "$script:failures failed"
exit [Math]::Min($script:failures, 1)
