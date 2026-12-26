# A fullscreen, borderless, topmost window that keeps claiming the top spot, as games do.
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

public class FakeGame : Form
{
    public FakeGame()
    {
        Text = "Fake game";
        FormBorderStyle = FormBorderStyle.None;
        StartPosition = FormStartPosition.Manual;
        Bounds = Screen.PrimaryScreen.Bounds;
        TopMost = true;
        DoubleBuffered = true;
        var claim = new Timer { Interval = 2500, Enabled = true };
        claim.Tick += delegate { Bounds = Screen.PrimaryScreen.Bounds; TopMost = false; TopMost = true; };
    }

    protected override void OnResize(EventArgs e) { base.OnResize(e); Invalidate(); }

    protected override void OnPaint(PaintEventArgs e)
    {
        var g = e.Graphics;
        int w = Width, h = Height;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        using (var sky = new LinearGradientBrush(ClientRectangle, Color.FromArgb(38, 52, 92), Color.FromArgb(238, 150, 104), 90f))
            g.FillRectangle(sky, ClientRectangle);
        using (var sun = new SolidBrush(Color.FromArgb(255, 226, 170)))
            g.FillEllipse(sun, w * 0.62f, h * 0.42f, h * 0.16f, h * 0.16f);
        Hills(g, 0.62f, 0.09f, 2.1f, Color.FromArgb(92, 78, 116));
        Hills(g, 0.72f, 0.07f, 3.4f, Color.FromArgb(58, 56, 92));
        Hills(g, 0.84f, 0.05f, 5.3f, Color.FromArgb(28, 32, 58));
    }

    private void Hills(Graphics g, float level, float size, float waves, Color color)
    {
        var points = new PointF[66];
        for (int i = 0; i <= 63; i++)
        {
            double x = i / 63.0;
            points[i] = new PointF((float)(x * Width), (float)(Height * (level + size * Math.Sin(x * waves * 3.1 + waves) * Math.Cos(x * waves * 1.3))));
        }
        points[64] = new PointF(Width, Height);
        points[65] = new PointF(0, Height);
        using (var brush = new SolidBrush(color)) g.FillPolygon(brush, points);
    }
}
'@
[System.Windows.Forms.Application]::Run((New-Object FakeGame))
