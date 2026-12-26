using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;

namespace CountdownTimer
{
    /// <summary>What the app remembers between runs, kept as a small text file.</summary>
    public sealed class Settings
    {
        public const int DefaultSeconds = 24 * 60;

        private readonly string _path;

        private Settings(string path)
        {
            _path = path;
        }

        public static string DefaultPath => Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "CountdownTimer", "settings.txt");

        /// <summary>The length last started.</summary>
        public int Seconds { get; set; } = DefaultSeconds;

        public Placement Placement { get; set; } = Placement.Default;

        /// <summary>Reads the file. Anything missing or unreadable keeps its default.</summary>
        public static Settings Load(string path)
        {
            var settings = new Settings(path);
            var values = Read(path);

            if (values.TryGetValue("seconds", out var text)
                && int.TryParse(text, NumberStyles.None, CultureInfo.InvariantCulture, out var seconds)
                && seconds >= 1 && seconds <= TimeText.MaxSeconds)
            {
                settings.Seconds = seconds;
            }

            if (values.TryGetValue("monitor", out var monitor)
                && values.TryGetValue("fromRight", out var right) && bool.TryParse(right, out var fromRight)
                && values.TryGetValue("fromBottom", out var bottom) && bool.TryParse(bottom, out var fromBottom)
                && TryDistance(values, "x", out var x) && TryDistance(values, "y", out var y))
            {
                settings.Placement = new Placement(monitor, fromRight, fromBottom, x, y);
            }

            return settings;
        }

        /// <summary>Writes the file. The timer still works if the disk refuses; it just won't remember.</summary>
        public void Save()
        {
            try
            {
                Directory.CreateDirectory(Path.GetDirectoryName(_path)!);
                File.WriteAllLines(_path, new[]
                {
                    "seconds=" + Seconds.ToString(CultureInfo.InvariantCulture),
                    "monitor=" + Placement.Monitor,
                    "fromRight=" + Placement.FromRight,
                    "fromBottom=" + Placement.FromBottom,
                    "x=" + Placement.X.ToString("0.##", CultureInfo.InvariantCulture),
                    "y=" + Placement.Y.ToString("0.##", CultureInfo.InvariantCulture),
                });
            }
            catch (Exception error) when (error is IOException || error is UnauthorizedAccessException)
            {
            }
        }

        private static Dictionary<string, string> Read(string path)
        {
            var values = new Dictionary<string, string>();
            try
            {
                foreach (var line in File.ReadAllLines(path))
                {
                    var split = line.IndexOf('=');
                    if (split > 0) values[line.Substring(0, split)] = line.Substring(split + 1);
                }
            }
            catch (Exception error) when (error is IOException || error is UnauthorizedAccessException)
            {
            }
            return values;
        }

        private static bool TryDistance(Dictionary<string, string> values, string key, out double distance)
        {
            distance = 0;
            return values.TryGetValue(key, out var text)
                && double.TryParse(text, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out distance);
        }
    }
}
