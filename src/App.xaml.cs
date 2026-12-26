using System;
using System.Threading;
using System.Windows;

namespace CountdownTimer
{
    public partial class App : Application
    {
        private EventWaitHandle? _wake;
        private Settings? _settings;
        private SetupWindow? _setup;
        private OverlayWindow? _overlay;

        protected override void OnStartup(StartupEventArgs e)
        {
            base.OnStartup(e);

            _wake = new EventWaitHandle(false, EventResetMode.AutoReset, @"Local\CountdownTimer.Wake", out var isFirst);
            if (!isFirst)
            {
                // Already running: opening it again brings back a timer that is hidden or locked.
                Native.AllowSetForegroundWindow(Native.AnyProcess);
                _wake.Set();
                Shutdown();
                return;
            }

            ThreadPool.RegisterWaitForSingleObject(
                _wake, (_, __) => Dispatcher.BeginInvoke(new Action(BringBack)), null, Timeout.Infinite, false);

            _settings = Settings.Load(Settings.DefaultPath);
            _setup = new SetupWindow(_settings.Seconds);
            _setup.Started += Start;
            _setup.Closed += (_, __) => Shutdown();
            _setup.Show();
        }

        private void Start(int seconds)
        {
            _settings!.Seconds = seconds;
            _settings.Save();

            _overlay = new OverlayWindow(new Countdown(seconds), _settings);
            _overlay.Closed += (_, __) =>
            {
                _overlay = null;
                _setup!.Show();
                _setup.Activate();
            };
            _setup!.Hide();
            _overlay.Show();
        }

        private void BringBack()
        {
            if (_overlay != null) _overlay.BringBack();
            else _setup?.Activate();
        }
    }
}
