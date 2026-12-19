using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

/// <summary>A window of his: over Claude, see-through, and it takes no clicks.</summary>
class Pane : Form
{
    static readonly Color Clear = Color.FromArgb(1, 2, 3);
    /// <summary>Draws it; null draws nothing.</summary>
    protected Action<Graphics> Picture;

    public Pane(Action<Graphics> picture = null)
    {
        Picture = picture;
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual;
        AutoScaleMode = AutoScaleMode.None;
        BackColor = TransparencyKey = Clear;
        DoubleBuffered = true;
        Text = "Clawd-Figur";
    }

    protected override bool ShowWithoutActivation { get { return true; } }

    protected override CreateParams CreateParams
    {
        get
        {
            var all = base.CreateParams;
            // Layered, click-through, no task switcher entry, never active, on top.
            all.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x8000000 | 0x8;
            return all;
        }
    }

    protected override void WndProc(ref Message m)
    {
        // Carried to a screen of another scale he keeps his size.
        if (m.Msg == 0x02E0) return;
        base.WndProc(ref m);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        // Windows Forms never paints a window again that failed once.
        try
        {
            e.Graphics.SmoothingMode = SmoothingMode.None;
            if (Picture != null) Picture(e.Graphics);
        }
        catch (Exception trouble) { Figure.Note(trouble); }
    }

    /// <summary>Puts it there and shows it, or hides it.</summary>
    public void Stand(bool isShown, Rectangle at)
    {
        if (!isShown)
        {
            if (Visible) Visible = false;
            return;
        }
        if (Bounds != at) Bounds = at;
        if (Visible) return;
        Visible = true;
        // Windows makes a new window no smaller than it likes.
        if (Bounds != at) Bounds = at;
        Native.KeepOnTop(Handle);
    }

    static int Half(int cells, int dot) { return (int)Math.Floor(cells * dot / 2.0); }

    /// <summary>Blocks on the fine grid, twice as fine as the scene's.</summary>
    public static void PaintFine(Graphics to, IEnumerable<Block> blocks, int left, int top, int dot)
    {
        foreach (var one in blocks)
            using (var brush = new SolidBrush(Color.FromArgb(255, Color.FromArgb(one.Color))))
                to.FillRectangle(brush, left + Half(one.X, dot), top + Half(one.Y, dot),
                    Half(one.X + one.W, dot) - Half(one.X, dot), Half(one.Y + one.H, dot) - Half(one.Y, dot));
    }

    public static void PaintBig(Graphics to, IEnumerable<Block> blocks, int left, int top, int dot) { PaintFine(to, blocks, left, top, dot * 2); }
}

/// <summary>
/// Takes the mouse where it is meant for him. It cannot be seen, stands only
/// there, and only while the pointer is there: all other clicks are Claude's.
/// </summary>
sealed class Hand : Form
{
    public Hand()
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual;
        AutoScaleMode = AutoScaleMode.None;
        BackColor = Color.Black;
        // At 0 Windows would let the clicks through.
        Opacity = 0.01;
        Cursor = Cursors.Hand;
        Text = "Clawd-Figur";
    }

    protected override bool ShowWithoutActivation { get { return true; } }

    protected override CreateParams CreateParams
    {
        get
        {
            var all = base.CreateParams;
            // No task switcher entry, never active, on top.
            all.ExStyle |= 0x80 | 0x8000000 | 0x8;
            return all;
        }
    }

    protected override void WndProc(ref Message m)
    {
        // A click on him leaves Claude's window the active one.
        if (m.Msg == 0x0021) { m.Result = new IntPtr(3); return; }
        if (m.Msg == 0x02E0) return;
        base.WndProc(ref m);
    }

    public void Cover(Rectangle at)
    {
        if (Bounds != at) Bounds = at;
        if (Visible) return;
        Visible = true;
        // Windows makes a new window no smaller than it likes.
        if (Bounds != at) Bounds = at;
        Native.KeepOnTop(Handle);
    }

    public void Rest() { if (Visible) Visible = false; }
}
