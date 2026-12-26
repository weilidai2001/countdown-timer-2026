using System;
using System.Globalization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;

namespace CountdownTimer
{
    /// <summary>Where the countdown length is chosen.</summary>
    public partial class SetupWindow : Window
    {
        private const string UsualHint = "Type a time, or scroll to adjust";
        private const string InvalidHint = "Try 24, 24:30 or 1:30:00";

        public SetupWindow(int seconds)
        {
            InitializeComponent();
            TimeBox.Text = TimeText.Format(seconds);
        }

        /// <summary>Raised with the chosen number of seconds.</summary>
        public event Action<int>? Started;

        private void OnStart(object sender, RoutedEventArgs e)
        {
            if (!TimeText.TryParse(TimeBox.Text, out var seconds))
            {
                ShowHint(InvalidHint, "Amber");
                TimeBox.Focus();
                TimeBox.SelectAll();
                return;
            }

            TimeBox.Text = TimeText.Format(seconds);
            Started?.Invoke(seconds);
        }

        private void OnPreset(object sender, RoutedEventArgs e)
        {
            var minutes = int.Parse((string)((Button)sender).Tag, CultureInfo.InvariantCulture);
            TimeBox.Text = TimeText.Format(minutes * 60);
        }

        private void OnWheel(object sender, MouseWheelEventArgs e) => Nudge(e.Delta > 0);

        private void OnTimeKey(object sender, KeyEventArgs e)
        {
            if (e.Key != Key.Up && e.Key != Key.Down) return;
            Nudge(e.Key == Key.Up);
            e.Handled = true;
        }

        private void Nudge(bool up)
        {
            if (!TimeText.TryParse(TimeBox.Text, out var seconds)) return;
            var step = Keyboard.Modifiers.HasFlag(ModifierKeys.Shift) ? 10 : 60;
            TimeBox.Text = TimeText.Format(TimeText.Nudge(seconds, step, up));
        }

        private void OnTimeFocused(object sender, KeyboardFocusChangedEventArgs e) => TimeBox.SelectAll();

        private void OnTimeEdited(object sender, TextChangedEventArgs e) => ShowHint(UsualHint, "Muted");

        private void ShowHint(string text, string brush)
        {
            Hint.Text = text;
            Hint.Foreground = (Brush)FindResource(brush);
        }

        private void OnDrag(object sender, MouseButtonEventArgs e) => DragMove();

        private void OnClose(object sender, RoutedEventArgs e) => Close();
    }
}
