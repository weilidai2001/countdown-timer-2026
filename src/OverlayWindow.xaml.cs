using System;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Threading;

namespace CountdownTimer
{
    /// <summary>The small timer that floats above everything else and never takes focus from the game.</summary>
    public partial class OverlayWindow : Window
    {
        private const string PauseIcon = "\uE769";
        private const string PlayIcon = "\uE768";

        private static readonly Color PillColor = Color.FromArgb(0xE6, 0, 0, 0);
        private static readonly Color FinishedColor = Color.FromRgb(0x00, 0x87, 0x4A);
        private static readonly Color FinishedPulseColor = Color.FromRgb(0x00, 0xC8, 0x6E);

        private const double ControlsGap = 6;

        private enum Hotkey { Pause = 1, Restart, Hide, Lock }

        private readonly Countdown _countdown;
        private readonly Settings _settings;
        private readonly DispatcherTimer _ticker;

        private IntPtr _handle;
        private int _shownSecond;
        private bool _isFinishedShown;
        private bool _isLocked;
        private Native.Point? _dragOffset;

        public OverlayWindow(Countdown countdown, Settings settings)
        {
            _countdown = countdown;
            _settings = settings;
            InitializeComponent();

            _ticker = new DispatcherTimer(DispatcherPriority.Normal) { Interval = TimeSpan.FromMilliseconds(100) };
            _ticker.Tick += (_, __) => Tick();
            Draw();
        }

        /// <summary>Undoes hiding and locking.</summary>
        public void BringBack()
        {
            SetLocked(false);
            Show();
            KeepOnTop();
        }

        protected override void OnSourceInitialized(EventArgs e)
        {
            base.OnSourceInitialized(e);
            var source = (HwndSource)PresentationSource.FromVisual(this);
            _handle = source.Handle;
            source.AddHook(OnMessage);

            Native.SetExStyle(_handle, Native.ExNoActivate | Native.ExToolWindow, true);
            RegisterHotkeys();
            Place();
            _ticker.Start();
        }

        protected override void OnClosed(EventArgs e)
        {
            _ticker.Stop();
            foreach (Hotkey key in Enum.GetValues(typeof(Hotkey))) Native.UnregisterHotKey(_handle, (int)key);
            base.OnClosed(e);
        }

        private void Tick()
        {
            // Redraw only when the digits change, to leave the graphics card to the game.
            if (CurrentSecond != _shownSecond) Draw();

            KeepOnTop();

            // Checked here rather than on MouseLeave, which also fires when a game covers the timer for a
            // moment. That would fold the buttons away just as someone reaches for one.
            if (Controls.IsVisible && _dragOffset == null && !IsCursorOverPill()) ShowControls(false);
        }

        /// <summary>Counts down to zero, then on below it.</summary>
        private int CurrentSecond => _countdown.SecondsLeft - _countdown.SecondsOver;

        private bool IsCursorOverPill()
        {
            var scale = Native.GetScale(_handle);
            var size = new Size(Pill.ActualWidth * scale, Pill.ActualHeight * scale);
            var cursor = Native.GetCursor();
            return new Rect(Pill.PointToScreen(new Point()), size).Contains(cursor.X, cursor.Y);
        }

        private void Draw()
        {
            _shownSecond = CurrentSecond;
            var finished = _countdown.IsFinished;
            var brush = (Brush)FindResource(
                _countdown.IsPaused ? "Muted" : _countdown.IsNearlyDone ? "Amber" : "Green");

            TimeLabel.Text = finished ? "Finished" : TimeText.Format(_countdown.SecondsLeft);
            TimeLabel.Foreground = finished ? Brushes.White : brush;
            TimeLabel.FontFamily = finished ? FontFamily : (FontFamily)FindResource("Digits");
            TimeLabel.FontSize = finished ? 17 : 20;
            TimeLabel.FontWeight = finished ? FontWeights.SemiBold : FontWeights.Normal;

            OverLabel.Text = TimeText.FormatOver(_countdown.SecondsOver);
            OverLabel.Visibility = finished ? Visibility.Visible : Visibility.Collapsed;

            Progress.Fill = brush;
            Progress.Visibility = finished ? Visibility.Collapsed : Visibility.Visible;
            ProgressScale.ScaleX = _countdown.FractionLeft;

            var pauseName = _countdown.IsPaused ? "Resume" : "Pause";
            PauseButton.Visibility = finished ? Visibility.Collapsed : Visibility.Visible;
            PauseButton.Content = _countdown.IsPaused ? PlayIcon : PauseIcon;
            AutomationProperties.SetName(PauseButton, pauseName);

            ShowControls(Controls.IsVisible);
            if (finished != _isFinishedShown) ShowFinished(finished);
        }

        /// <summary>The buttons already include the paused state, so the mark only shows without them.</summary>
        private void ShowControls(bool show)
        {
            Controls.Visibility = show ? Visibility.Visible : Visibility.Collapsed;
            PausedMark.Visibility = _countdown.IsPaused && !show ? Visibility.Visible : Visibility.Collapsed;
        }

        private void ShowFinished(bool finished)
        {
            _isFinishedShown = finished;
            var background = new SolidColorBrush(finished ? FinishedColor : PillColor);
            Pill.Background = background;
            if (!finished) return;

            // A hidden timer still has to say that time is up.
            Show();
            if (SystemParameters.ClientAreaAnimation)
            {
                background.BeginAnimation(SolidColorBrush.ColorProperty,
                    new ColorAnimation(FinishedPulseColor, TimeSpan.FromMilliseconds(500))
                    {
                        AutoReverse = true,
                        RepeatBehavior = new RepeatBehavior(5),
                    });
            }
        }

        /// <summary>
        /// Some games keep putting themselves on top, so the timer has to keep asking. Asking often keeps
        /// it from blinking out; when it is already on top this does nothing.
        /// </summary>
        private void KeepOnTop() => Native.SetWindowPos(
            _handle, Native.TopMost, 0, 0, 0, 0, Native.NoSize | Native.NoMove | Native.NoActivate);

        private void TogglePause()
        {
            _countdown.TogglePause();
            Draw();
        }

        private void Restart()
        {
            _countdown.Restart();
            Draw();
        }

        private void ToggleHidden()
        {
            if (IsVisible) Hide();
            else BringBack();
        }

        private void SetLocked(bool locked)
        {
            _isLocked = locked;
            Native.SetExStyle(_handle, Native.ExTransparent, locked);
            if (locked) ShowControls(false);
        }

        private void RegisterHotkeys()
        {
            Register(Hotkey.Pause, 'P', PauseButton, "Pause or resume");
            Register(Hotkey.Restart, 'R', RestartButton, "Restart");
            Register(Hotkey.Hide, 'H', null, "");

            // Without its shortcut a locked timer would be hard to unlock.
            if (!Register(Hotkey.Lock, 'L', LockButton, "Lock: clicks pass through"))
                LockButton.Visibility = Visibility.Collapsed;
        }

        /// <summary>Fails when another program already owns the shortcut; the button then omits it.</summary>
        private bool Register(Hotkey key, char letter, Button? button, string tip)
        {
            var registered = Native.RegisterHotKey(
                _handle, (int)key, Native.ModAlt | Native.ModControl | Native.ModNoRepeat, letter);
            if (button != null) button.ToolTip = registered ? $"{tip} (Ctrl+Alt+{letter})" : tip;
            return registered;
        }

        private IntPtr OnMessage(IntPtr window, int message, IntPtr wParam, IntPtr lParam, ref bool handled)
        {
            switch (message)
            {
                case Native.MessageMouseActivate:
                    handled = true;
                    return new IntPtr(Native.MouseNoActivate);

                case Native.MessageDisplayChange:
                    Dispatcher.BeginInvoke(new Action(Place));
                    break;

                case Native.MessageHotkey:
                    handled = true;
                    switch ((Hotkey)wParam.ToInt32())
                    {
                        case Hotkey.Pause: TogglePause(); break;
                        case Hotkey.Restart: Restart(); break;
                        case Hotkey.Hide: ToggleHidden(); break;
                        case Hotkey.Lock: SetLocked(!_isLocked); break;
                    }
                    break;
            }
            return IntPtr.Zero;
        }

        /// <summary>Puts the timer where it was last left, in physical pixels so mixed-DPI monitors work.</summary>
        private void Place()
        {
            var placement = _settings.Placement;
            Align(placement.FromRight);

            // Entering a monitor with a different scale resizes the window, so the second pass corrects for that.
            for (var pass = 0; pass < 2; pass++)
            {
                var size = Native.GetBounds(_handle).Size;
                var at = placement.TopLeft(Native.FindMonitor(placement.Monitor), size, Native.GetScale(_handle));
                MoveTo(at.X, at.Y);
            }
        }

        /// <summary>Keeps the digits against the screen edge, so the buttons open inwards without moving them.</summary>
        private void Align(bool right)
        {
            Pill.HorizontalAlignment = right ? HorizontalAlignment.Right : HorizontalAlignment.Left;
            DockPanel.SetDock(TimePanel, right ? Dock.Right : Dock.Left);
            foreach (var part in new FrameworkElement[] { PausedMark, Controls })
            {
                DockPanel.SetDock(part, right ? Dock.Right : Dock.Left);
                part.Margin = right ? new Thickness(0, 0, ControlsGap, 0) : new Thickness(ControlsGap, 0, 0, 0);
            }
        }

        private void MoveTo(double x, double y) => Native.SetWindowPos(
            _handle, IntPtr.Zero, (int)Math.Round(x), (int)Math.Round(y), 0, 0,
            Native.NoSize | Native.NoZOrder | Native.NoActivate);

        private void OnDragStart(object sender, MouseButtonEventArgs e)
        {
            var cursor = Native.GetMessageCursor();
            var window = Native.GetBounds(_handle);
            _dragOffset = new Native.Point(cursor.X - (int)window.X, cursor.Y - (int)window.Y);
            Pill.CaptureMouse();
        }

        private void OnDragMove(object sender, MouseEventArgs e) => FollowCursor();

        private void OnDragEnd(object sender, MouseButtonEventArgs e)
        {
            // On a busy PC Windows drops the moves just before the release, so catch up with it here.
            FollowCursor();
            Pill.ReleaseMouseCapture();
        }

        private void FollowCursor()
        {
            if (!(_dragOffset is { } offset)) return;
            var cursor = Native.GetMessageCursor();
            MoveTo(cursor.X - offset.X, cursor.Y - offset.Y);
        }

        private void OnDragLost(object sender, MouseEventArgs e)
        {
            if (_dragOffset == null) return;
            _dragOffset = null;

            var scale = Native.GetScale(_handle);
            var window = Native.GetBounds(_handle);
            var width = (Pill.ActualWidth - (Controls.IsVisible ? Controls.ActualWidth + ControlsGap : 0)) * scale;
            var left = Pill.HorizontalAlignment == HorizontalAlignment.Right ? window.Right - width : window.Left;
            var timer = new Rect(left, window.Top, width, window.Height);

            _settings.Placement = Placement.FromDrop(
                Native.GetMonitorName(_handle), Native.GetMonitorBounds(_handle), timer, scale);
            _settings.Save();
            Place();
        }

        private void OnMouseEnter(object sender, MouseEventArgs e)
        {
            if (!_isLocked) ShowControls(true);
        }

        private void OnPause(object sender, RoutedEventArgs e) => TogglePause();

        private void OnRestart(object sender, RoutedEventArgs e) => Restart();

        private void OnLock(object sender, RoutedEventArgs e) => SetLocked(true);

        private void OnStop(object sender, RoutedEventArgs e) => Close();
    }
}
