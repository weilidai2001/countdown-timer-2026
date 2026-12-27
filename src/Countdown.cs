using System;
using System.Diagnostics;

namespace CountdownTimer
{
    /// <summary>
    /// A countdown measured against a clock rather than by counting ticks, so it stays
    /// accurate when a game starves the UI thread or the PC sleeps.
    /// </summary>
    public sealed class Countdown
    {
        private readonly Func<TimeSpan> _clock;
        private TimeSpan _endsAt;
        private TimeSpan _pausedWith;

        public Countdown(int seconds, Func<TimeSpan>? clock = null)
        {
            if (seconds < 1) throw new ArgumentOutOfRangeException(nameof(seconds));
            Seconds = seconds;
            _clock = clock ?? SystemClock;
            Restart();
        }

        /// <summary>The length the countdown was started with.</summary>
        public int Seconds { get; }

        public bool IsPaused { get; private set; }

        public bool IsFinished => Remaining <= TimeSpan.Zero;

        /// <summary>Rounded up, so "00:00" is only reached when the time is really up.</summary>
        public int SecondsLeft => IsFinished ? 0 : (int)Math.Ceiling(Remaining.TotalSeconds);

        /// <summary>How long ago the time ran out, in whole seconds.</summary>
        public int SecondsOver => IsFinished ? (int)-Remaining.TotalSeconds : 0;

        public double FractionLeft => (double)SecondsLeft / Seconds;

        /// <summary>The last minute, or the last fifth of a countdown too short for that to mean much.</summary>
        public bool IsNearlyDone => SecondsLeft <= Math.Min(60, Seconds / 5);

        /// <summary>Goes below zero once the time is up.</summary>
        private TimeSpan Remaining => IsPaused ? _pausedWith : _endsAt - _clock();

        public void Restart()
        {
            IsPaused = false;
            _endsAt = _clock() + TimeSpan.FromSeconds(Seconds);
        }

        public void TogglePause()
        {
            if (IsFinished) return;

            if (IsPaused)
            {
                _endsAt = _clock() + _pausedWith;
                IsPaused = false;
            }
            else
            {
                _pausedWith = Remaining;
                IsPaused = true;
            }
        }

        // Unlike DateTime.Now this ignores clock changes, and it keeps counting during sleep.
        private static TimeSpan SystemClock() =>
            TimeSpan.FromSeconds((double)Stopwatch.GetTimestamp() / Stopwatch.Frequency);
    }
}
