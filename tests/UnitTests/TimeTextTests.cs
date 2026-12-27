using System.Collections.Generic;
using System.IO;
using System.Linq;
using CountdownTimer;
using Xunit;

/// <summary>Runs the cases shared with the Mac app.</summary>
public class TimeTextTests
{
    public static IEnumerable<object[]> Cases(string kind) =>
        File.ReadAllLines("time-text-cases.txt")
            .Select(line => line.Split('|').Select(part => part.Trim()).ToArray())
            .Where(parts => parts[0] == kind)
            .Select(parts => parts.Skip(1).ToArray<object>());

    [Theory]
    [MemberData(nameof(Cases), "format")]
    public void Formats(string seconds, string expected) => Assert.Equal(expected, TimeText.Format(int.Parse(seconds)));

    [Theory]
    [MemberData(nameof(Cases), "over")]
    public void FormatsTimePastTheEnd(string seconds, string expected) =>
        Assert.Equal(expected, TimeText.FormatOver(int.Parse(seconds)));

    [Theory]
    [MemberData(nameof(Cases), "parse")]
    public void Parses(string text, string expected)
    {
        Assert.True(TimeText.TryParse(text, out var seconds));
        Assert.Equal(int.Parse(expected), seconds);
    }

    [Fact]
    public void IgnoresSpacesAroundATime() => Assert.True(TimeText.TryParse(" 24:30 ", out _));

    [Theory]
    [MemberData(nameof(Cases), "reject")]
    public void Rejects(string text) => Assert.False(TimeText.TryParse(text, out _));

    [Theory]
    [MemberData(nameof(Cases), "nudge")]
    public void Nudges(string from, string step, string direction, string expected) =>
        Assert.Equal(int.Parse(expected), TimeText.Nudge(int.Parse(from), int.Parse(step), direction == "up"));
}
