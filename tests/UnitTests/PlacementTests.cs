using System.Windows;
using CountdownTimer;
using Xunit;

public class PlacementTests
{
    private static readonly Rect FullHd = new Rect(0, 0, 1920, 1080);
    private static readonly Size Timer = new Size(230, 30);

    [Fact]
    public void StartsInTheTopRight() =>
        Assert.Equal(new Point(1680, 10), Placement.Default.TopLeft(FullHd, Timer, 1));

    [Fact]
    public void KeepsItsCornerWhenTheResolutionChanges()
    {
        var placement = Placement.FromDrop("", FullHd, new Rect(1800, 1000, 100, 30), 1);
        Assert.True(placement.FromRight);
        Assert.True(placement.FromBottom);
        Assert.Equal(new Point(1280 - 20 - 230, 720 - 50 - 30), placement.TopLeft(new Rect(0, 0, 1280, 720), Timer, 1));
    }

    [Fact]
    public void WorksOnAMonitorLeftOfTheMainOne()
    {
        var screen = new Rect(-2560, -200, 2560, 1440);
        var placement = Placement.FromDrop("", screen, new Rect(-2500, -150, 100, 45), 1.5);
        Assert.False(placement.FromRight);
        Assert.Equal(40, placement.X);
        Assert.Equal(new Point(-2500, -150), placement.TopLeft(screen, new Size(345, 45), 1.5));
    }

    [Fact]
    public void PullsATimerDroppedOffScreenBackOn()
    {
        var placement = Placement.FromDrop("", FullHd, new Rect(1900, -20, 100, 30), 1);
        Assert.Equal(new Point(1690, 0), placement.TopLeft(FullHd, Timer, 1));
    }
}
