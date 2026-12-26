using System;
using CountdownTimer;
using Xunit;

public class CountdownTests
{
    private TimeSpan _now = TimeSpan.FromHours(1);

    private Countdown Start(int seconds) => new Countdown(seconds, () => _now);

    private void Pass(double seconds) => _now += TimeSpan.FromSeconds(seconds);

    [Fact]
    public void RoundsUpSoZeroMeansFinished()
    {
        var countdown = Start(10);
        Pass(9.5);
        Assert.Equal(1, countdown.SecondsLeft);
        Assert.False(countdown.IsFinished);

        Pass(0.5);
        Assert.Equal(0, countdown.SecondsLeft);
        Assert.True(countdown.IsFinished);
    }

    [Fact]
    public void StaysFinishedAfterALongSleep()
    {
        var countdown = Start(10);
        Pass(100000);
        Assert.Equal(0, countdown.SecondsLeft);
        Assert.True(countdown.IsFinished);
    }

    [Fact]
    public void PausingHoldsTheTime()
    {
        var countdown = Start(60);
        Pass(20);
        countdown.TogglePause();
        Pass(500);
        Assert.True(countdown.IsPaused);
        Assert.Equal(40, countdown.SecondsLeft);

        countdown.TogglePause();
        Pass(10);
        Assert.False(countdown.IsPaused);
        Assert.Equal(30, countdown.SecondsLeft);
    }

    [Fact]
    public void PausingAFinishedCountdownDoesNothing()
    {
        var countdown = Start(5);
        Pass(6);
        countdown.TogglePause();
        Assert.False(countdown.IsPaused);
        Assert.True(countdown.IsFinished);
    }

    [Fact]
    public void RestartsFromTheFullLengthEvenWhenPaused()
    {
        var countdown = Start(60);
        Pass(20);
        countdown.TogglePause();
        countdown.Restart();
        Assert.False(countdown.IsPaused);
        Assert.Equal(60, countdown.SecondsLeft);
    }

    [Theory]
    [InlineData(1440, 1379, false)]
    [InlineData(1440, 1380, true)]
    [InlineData(20, 15, false)]
    [InlineData(20, 16, true)]
    public void WarnsNearTheEnd(int length, int elapsed, bool expected)
    {
        var countdown = Start(length);
        Pass(elapsed);
        Assert.Equal(expected, countdown.IsNearlyDone);
    }
}
