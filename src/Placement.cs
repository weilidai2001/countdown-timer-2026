using System;
using System.Windows;

namespace CountdownTimer
{
    /// <summary>
    /// Where the timer sits, as a distance from the nearest screen corner. Measuring from the corner
    /// keeps it in place when a game changes the screen resolution.
    /// </summary>
    public sealed class Placement
    {
        public static readonly Placement Default = new Placement("", true, false, 10, 10);

        public Placement(string monitor, bool fromRight, bool fromBottom, double x, double y)
        {
            Monitor = monitor;
            FromRight = fromRight;
            FromBottom = fromBottom;
            X = x;
            Y = y;
        }

        /// <summary>Windows' device name for the monitor; empty for the main one.</summary>
        public string Monitor { get; }
        public bool FromRight { get; }
        public bool FromBottom { get; }

        /// <summary>Distances from the corner in scale-independent units.</summary>
        public double X { get; }
        public double Y { get; }

        /// <summary>Describes a timer that was dropped at <paramref name="timer"/>. Both areas are in pixels.</summary>
        public static Placement FromDrop(string monitor, Rect screen, Rect timer, double scale)
        {
            var fromRight = timer.Left + timer.Width / 2 > screen.Left + screen.Width / 2;
            var fromBottom = timer.Top + timer.Height / 2 > screen.Top + screen.Height / 2;
            var x = fromRight ? screen.Right - timer.Right : timer.Left - screen.Left;
            var y = fromBottom ? screen.Bottom - timer.Bottom : timer.Top - screen.Top;
            return new Placement(monitor, fromRight, fromBottom, Math.Max(0, x / scale), Math.Max(0, y / scale));
        }

        /// <summary>The top-left pixel for something of this size, kept fully on the screen.</summary>
        public Point TopLeft(Rect screen, Size size, double scale)
        {
            var x = FromRight ? screen.Right - X * scale - size.Width : screen.Left + X * scale;
            var y = FromBottom ? screen.Bottom - Y * scale - size.Height : screen.Top + Y * scale;
            return new Point(
                Math.Max(screen.Left, Math.Min(x, screen.Right - size.Width)),
                Math.Max(screen.Top, Math.Min(y, screen.Bottom - size.Height)));
        }
    }
}
