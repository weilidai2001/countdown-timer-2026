using System;
using System.Runtime.InteropServices;
using System.Windows;

namespace CountdownTimer
{
    /// <summary>The few Windows calls WPF has no equivalent for.</summary>
    internal static class Native
    {
        public const int ExTransparent = 0x20;
        public const int ExToolWindow = 0x80;
        public const int ExNoActivate = 0x08000000;

        public const uint NoSize = 0x1;
        public const uint NoMove = 0x2;
        public const uint NoZOrder = 0x4;
        public const uint NoActivate = 0x10;
        public static readonly IntPtr TopMost = new IntPtr(-1);

        public const uint ModAlt = 0x1;
        public const uint ModControl = 0x2;
        public const uint ModNoRepeat = 0x4000;

        public const int MessageMouseActivate = 0x21;
        public const int MessageDisplayChange = 0x7E;
        public const int MessageHotkey = 0x312;
        public const int MouseNoActivate = 3;

        public const int AnyProcess = -1;

        private const int ExStyleIndex = -20;
        private const uint NearestMonitor = 2;
        private const uint PrimaryMonitorFlag = 1;

        [StructLayout(LayoutKind.Sequential)]
        public readonly struct Point
        {
            public Point(int x, int y) { X = x; Y = y; }
            public readonly int X;
            public readonly int Y;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct Bounds
        {
            public int Left, Top, Right, Bottom;
            public Rect ToRect() => new Rect(Left, Top, Right - Left, Bottom - Top);
        }

        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        private struct MonitorInfo
        {
            public int Size;
            public Bounds Screen;
            public Bounds WorkArea;
            public uint Flags;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string Name;
        }

        private delegate bool MonitorCallback(IntPtr monitor, IntPtr context, IntPtr bounds, IntPtr data);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int width, int height, uint flags);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool UnregisterHotKey(IntPtr window, int id);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool AllowSetForegroundWindow(int processId);

        [DllImport("user32.dll")]
        private static extern int GetWindowLong(IntPtr window, int index);

        [DllImport("user32.dll")]
        private static extern int SetWindowLong(IntPtr window, int index, int value);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool GetWindowRect(IntPtr window, out Bounds bounds);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool GetCursorPos(out Point point);

        [DllImport("user32.dll")]
        private static extern uint GetMessagePos();

        [DllImport("user32.dll")]
        private static extern uint GetDpiForWindow(IntPtr window);

        [DllImport("user32.dll")]
        private static extern IntPtr MonitorFromWindow(IntPtr window, uint flags);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool GetMonitorInfo(IntPtr monitor, ref MonitorInfo info);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool EnumDisplayMonitors(IntPtr context, IntPtr clip, MonitorCallback callback, IntPtr data);

        public static void SetExStyle(IntPtr window, int style, bool on)
        {
            var current = GetWindowLong(window, ExStyleIndex);
            SetWindowLong(window, ExStyleIndex, on ? current | style : current & ~style);
        }

        public static Rect GetBounds(IntPtr window)
        {
            GetWindowRect(window, out var bounds);
            return bounds.ToRect();
        }

        /// <summary>Where the mouse is right now.</summary>
        public static Point GetCursor()
        {
            GetCursorPos(out var point);
            return point;
        }

        /// <summary>
        /// Where the mouse was when it caused the message being handled. On a busy PC that can be some way
        /// from where it is by now.
        /// </summary>
        public static Point GetMessageCursor()
        {
            var packed = GetMessagePos();
            return new Point((short)(packed & 0xFFFF), (short)(packed >> 16));
        }

        /// <summary>1 at 100% display scaling, 1.5 at 150%.</summary>
        public static double GetScale(IntPtr window) => GetDpiForWindow(window) / 96.0;

        public static string GetMonitorName(IntPtr window) => Describe(MonitorFromWindow(window, NearestMonitor)).Name;

        public static Rect GetMonitorBounds(IntPtr window) =>
            Describe(MonitorFromWindow(window, NearestMonitor)).Screen.ToRect();

        /// <summary>The named monitor's area, or the main monitor's if it isn't connected.</summary>
        public static Rect FindMonitor(string name)
        {
            var found = new Rect();
            var primary = new Rect();
            EnumDisplayMonitors(IntPtr.Zero, IntPtr.Zero, (monitor, _, __, ___) =>
            {
                var info = Describe(monitor);
                if (info.Name == name) found = info.Screen.ToRect();
                if ((info.Flags & PrimaryMonitorFlag) != 0) primary = info.Screen.ToRect();
                return true;
            }, IntPtr.Zero);
            return found.Width > 0 ? found : primary;
        }

        private static MonitorInfo Describe(IntPtr monitor)
        {
            var info = new MonitorInfo { Size = Marshal.SizeOf(typeof(MonitorInfo)) };
            GetMonitorInfo(monitor, ref info);
            return info;
        }
    }
}
