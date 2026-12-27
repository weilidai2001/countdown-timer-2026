using System;
using System.IO;
using System.Runtime.ExceptionServices;
using System.Threading;
using System.Windows;
using System.Windows.Threading;
using CountdownTimer;
using Xunit;

/// <summary>Opens the real window with a clock that can be moved, to see what can't be waited for.</summary>
public class OverlayWindowTests
{
    [Fact]
    public void HasRoomForAVeryLongOverrunBesideTheButtons() => OnUiThread(() =>
    {
        new App().InitializeComponent();
        var now = TimeSpan.Zero;
        var window = new OverlayWindow(new Countdown(60, () => now), Settings.Load(Path.GetRandomFileName()));
        window.Show();

        now = TimeSpan.FromSeconds(60) + TimeSpan.FromHours(100);
        PumpFor(TimeSpan.FromMilliseconds(500));
        Assert.Equal("Finished", window.TimeLabel.Text);
        Assert.Equal("-100:00:00", window.OverLabel.Text);

        window.Controls.Visibility = Visibility.Visible;
        window.Pill.Measure(new Size(double.PositiveInfinity, window.Height));
        Assert.InRange(window.Pill.DesiredSize.Width, 150, window.Width);
        window.Close();
    });

    private static void PumpFor(TimeSpan time)
    {
        var frame = new DispatcherFrame();
        var timer = new DispatcherTimer { Interval = time };
        timer.Tick += (_, __) => frame.Continue = false;
        timer.Start();
        Dispatcher.PushFrame(frame);
        timer.Stop();
    }

    private static void OnUiThread(Action test)
    {
        ExceptionDispatchInfo? failure = null;
        var thread = new Thread(() =>
        {
            try { test(); }
            catch (Exception error) { failure = ExceptionDispatchInfo.Capture(error); }
        });
        thread.SetApartmentState(ApartmentState.STA);
        thread.Start();
        thread.Join();
        failure?.Throw();
    }
}
