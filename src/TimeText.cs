using System.Globalization;

namespace CountdownTimer
{
    /// <summary>Converts between a number of seconds and the text shown to the user.</summary>
    public static class TimeText
    {
        public const int MaxSeconds = 24 * 60 * 60 - 1;

        private const int SecondsInHour = 60 * 60;
        private const int LongestMinutesFormat = 100 * 60;

        /// <summary>"24:00" below 100 minutes, "1:40:00" from there up.</summary>
        public static string Format(int seconds)
        {
            return seconds < LongestMinutesFormat
                ? string.Format(CultureInfo.InvariantCulture, "{0:00}:{1:00}", seconds / 60, seconds % 60)
                : string.Format(CultureInfo.InvariantCulture, "{0}:{1:00}:{2:00}",
                    seconds / SecondsInHour, seconds / 60 % 60, seconds % 60);
        }

        /// <summary>Time past the end, such as "-02:13".</summary>
        public static string FormatOver(int seconds) => "-" + Format(seconds);

        /// <summary>Accepts minutes ("24"), minutes and seconds ("24:30") or hours too ("1:30:00").</summary>
        public static bool TryParse(string text, out int seconds)
        {
            seconds = 0;
            var parts = text.Trim().Split(':');
            if (parts.Length > 3) return false;

            var values = new int[parts.Length];
            for (var i = 0; i < parts.Length; i++)
            {
                if (!int.TryParse(parts[i], NumberStyles.None, CultureInfo.InvariantCulture, out values[i])) return false;
                if (i > 0 && values[i] > 59) return false;
            }

            long total;
            switch (values.Length)
            {
                case 1: total = values[0] * 60L; break;
                case 2: total = values[0] * 60L + values[1]; break;
                default: total = values[0] * (long)SecondsInHour + values[1] * 60L + values[2]; break;
            }

            if (total < 1 || total > MaxSeconds) return false;
            seconds = (int)total;
            return true;
        }

        /// <summary>Moves to the next multiple of <paramref name="step"/>, staying within the allowed range.</summary>
        public static int Nudge(int seconds, int step, bool up)
        {
            var next = up
                ? (seconds / step + 1) * step
                : ((seconds + step - 1) / step - 1) * step;
            return next < 1 || next > MaxSeconds ? seconds : next;
        }
    }
}
