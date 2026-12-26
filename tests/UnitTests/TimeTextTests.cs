using CountdownTimer;
using Xunit;

public class TimeTextTests
{
    [Theory]
    [InlineData(0, "00:00")]
    [InlineData(1440, "24:00")]
    [InlineData(5999, "99:59")]
    [InlineData(6000, "1:40:00")]
    [InlineData(TimeText.MaxSeconds, "23:59:59")]
    public void Formats(int seconds, string expected) => Assert.Equal(expected, TimeText.Format(seconds));

    [Theory]
    [InlineData("24", 1440)]
    [InlineData(" 24:30 ", 1470)]
    [InlineData("0:05", 5)]
    [InlineData("90:00", 5400)]
    [InlineData("1:30:00", 5400)]
    public void Parses(string text, int expected)
    {
        Assert.True(TimeText.TryParse(text, out var seconds));
        Assert.Equal(expected, seconds);
    }

    [Theory]
    [InlineData("")]
    [InlineData("abc")]
    [InlineData("0")]
    [InlineData("-5")]
    [InlineData("1:75")]
    [InlineData("24:")]
    [InlineData("1:2:3:4")]
    [InlineData("24:00:00")]
    [InlineData("99999999")]
    public void Rejects(string text) => Assert.False(TimeText.TryParse(text, out _));

    [Theory]
    [InlineData(1440, 60, true, 1500)]
    [InlineData(1440, 60, false, 1380)]
    [InlineData(90, 60, true, 120)]
    [InlineData(90, 60, false, 60)]
    [InlineData(60, 60, false, 60)]
    [InlineData(60, 10, false, 50)]
    [InlineData(TimeText.MaxSeconds, 60, true, TimeText.MaxSeconds)]
    public void Nudges(int seconds, int step, bool up, int expected) =>
        Assert.Equal(expected, TimeText.Nudge(seconds, step, up));
}
