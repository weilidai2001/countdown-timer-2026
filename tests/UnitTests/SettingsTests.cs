using System;
using System.Globalization;
using System.IO;
using System.Threading;
using CountdownTimer;
using Xunit;

public sealed class SettingsTests : IDisposable
{
    private readonly string _folder = Path.Combine(Path.GetTempPath(), Guid.NewGuid().ToString());

    private string FilePath => Path.Combine(_folder, "CountdownTimer", "settings.txt");

    public void Dispose()
    {
        if (Directory.Exists(_folder)) Directory.Delete(_folder, true);
    }

    [Fact]
    public void StartsAt24Minutes()
    {
        var settings = Settings.Load(FilePath);
        Assert.Equal(24 * 60, settings.Seconds);
        Assert.Same(Placement.Default, settings.Placement);
    }

    [Theory]
    [InlineData("en-GB")]
    [InlineData("de-DE")]
    public void RemembersTheLastTimeAndPlace(string culture)
    {
        Thread.CurrentThread.CurrentCulture = new CultureInfo(culture);
        var settings = Settings.Load(FilePath);
        settings.Seconds = 450;
        settings.Placement = new Placement(@"\\.\DISPLAY2", false, true, 12.5, 40);
        settings.Save();

        var loaded = Settings.Load(FilePath);
        Assert.Equal(450, loaded.Seconds);
        Assert.Equal(@"\\.\DISPLAY2", loaded.Placement.Monitor);
        Assert.False(loaded.Placement.FromRight);
        Assert.True(loaded.Placement.FromBottom);
        Assert.Equal(12.5, loaded.Placement.X);
        Assert.Equal(40, loaded.Placement.Y);
    }

    [Theory]
    [InlineData("seconds=0")]
    [InlineData("seconds=99999999")]
    [InlineData("seconds=soon")]
    [InlineData("nonsense")]
    public void IgnoresADamagedFile(string contents)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(FilePath)!);
        File.WriteAllText(FilePath, contents);
        Assert.Equal(Settings.DefaultSeconds, Settings.Load(FilePath).Seconds);
    }
}
