using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

static class Program
{
    [STAThread]
    static void Main()
    {
        bool isFirst;
        using (new Mutex(true, "Clawd-Figur", out isFirst))
        {
            if (!isFirst) return;
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new Figure());
        }
    }
}

/// <summary>The figure: a see-through window over Claude that takes no clicks.</summary>
sealed class Figure : Form
{
    const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run", RunName = "Clawd-Figur";
    const int Pixel = 4;
    static readonly Color Clear = Color.FromArgb(1, 2, 3);

    readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = 150 };
    readonly NotifyIcon tray = new NotifyIcon();
    readonly Looker looker = new Looker();
    readonly Brain brain = new Brain(Now);
    readonly Whereabouts place = new Whereabouts();
    Sight sight;
    bool isLooking, isOff, hasWarned;
    int tick;
    double lookMs;
    double? frontSince;
    double scale = 1;
    Mood mood = Mood.Idle;
    readonly List<string> visited = new List<string>();
    // From the window's top left to the message box's top right corner.
    Size cornerFor;
    Point corner;

    static double Now { get { return Stopwatch.GetTimestamp() / (double)Stopwatch.Frequency; } }

    public Figure()
    {
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual;
        AutoScaleMode = AutoScaleMode.None;
        BackColor = TransparencyKey = Clear;
        DoubleBuffered = true;
        Text = "Clawd-Figur";

        tray.Icon = DrawIcon();
        tray.Text = "Clawd-Figur";
        tray.ContextMenuStrip = new ContextMenuStrip();
        tray.ContextMenuStrip.Opening += (s, e) => { FillMenu(); e.Cancel = false; };
        tray.Visible = true;

        timer.Tick += (s, e) => Step();
        timer.Start();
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

    // The timer decides when he shows, not Application.Run.
    protected override void SetVisibleCore(bool value)
    {
        if (!IsHandleCreated) { CreateHandle(); value = false; }
        base.SetVisibleCore(value);
    }

    void Step()
    {
        tick++;
        var window = isOff ? IntPtr.Zero : ClaudeInFront();
        Native.Rect box;
        if (window == IntPtr.Zero || !Native.GetFrame(window, out box)
            || box.Width < 400 || box.Height < 300)
        {
            Visible = false;
            frontSince = null;
            return;
        }
        if (frontSince == null) frontSince = Now;
        scale = Math.Max(96, Native.GetDpiForWindow(window)) / 96.0;
        if (tick % 5 == 0) Look(window, box);
        if (!place.IsOurs(Now))
        {
            Visible = false;
            if (place.IsLost(Now, 20) && Now - frontSince > 20) Warn();
            return;
        }

        // He stands on the message box he sees, or nowhere.
        if (cornerFor != new Size(box.Width, box.Height))
        {
            Visible = false;
            return;
        }

        mood = brain.MoodAt(Now);
        Place(box);
        if (!Visible) Visible = true;
        Invalidate();
    }

    static IntPtr ClaudeInFront()
    {
        uint id;
        var window = Native.GetForegroundWindow();
        if (window == IntPtr.Zero) return window;
        Native.GetWindowThreadProcessId(window, out id);
        try
        {
            using (var process = Process.GetProcessById((int)id))
                return process.ProcessName.Equals("claude", StringComparison.OrdinalIgnoreCase)
                    ? window : IntPtr.Zero;
        }
        catch (ArgumentException) { return IntPtr.Zero; }
    }

    async void Look(IntPtr window, Native.Rect box)
    {
        if (isLooking) return;
        isLooking = true;
        var size = scale;
        var start = Now;
        var found = await Task.Run(() => looker.Look(window, size));
        lookMs = (Now - start) * 1000;
        isLooking = false;
        place.See(found == null ? null : found.Page, HasMod(), found != null && found.IsAway, Now);
        Remember(found);
        if (found == null)
        {
            if (place.IsLost(Now, 3)) sight = null;
            return;
        }
        sight = found;
        brain.See(found, Now);
        cornerFor = found.HasCorner ? new Size(box.Width, box.Height) : Size.Empty;
        corner = new Point((int)found.CornerX - box.Left, (int)found.CornerY - box.Top);
    }

    static bool HasMod()
    {
        return File.Exists(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),
            @".claude\skills\knolle\.claude-plugin\plugin.json"));
    }

    /// <summary>He stays away while he cannot read the window, so say why, once.</summary>
    void Warn()
    {
        if (hasWarned) return;
        hasWarned = true;
        tray.ShowBalloonTip(10000, "Clawd-Figur",
            "Ich kann das Claude-Fenster nicht lesen. Rechtsklick auf mein Symbol, dann \"Diagnose kopieren\".",
            ToolTipIcon.Info);
    }

    /// <summary>The last kinds of pages, as a report is often pasted from another one.</summary>
    void Remember(Sight found)
    {
        var what = found == null ? "nicht lesbar"
            : (found.Page == null ? "?" : "/" + Looker.First(found.Page) + Words.KindOf(found.Page)) + (found.HasCorner ? " mit Feld" : " ohne Feld")
                + (found.IsAway ? ", läuft woanders" : "");
        if (visited.Count > 0 && visited[visited.Count - 1] == what) return;
        visited.Add(what);
        if (visited.Count > 12) visited.RemoveAt(0);
    }

    string Report()
    {
        var page = sight == null || sight.Page == null ? "?" : Looker.First(sight.Page);
        return string.Join("\r\n", new[]
        {
            "Clawd-Figur " + Application.ProductVersion + ", " + Environment.OSVersion.VersionString,
            "Seite: " + page + ", Eingabefeld: " + (sight != null && sight.HasCorner ? "ja" : "nein"),
            "Knöpfe dort: " + (sight == null ? "" : string.Join(", ", sight.Nearby.Take(12))),
            "Code-Mod installiert: " + (HasMod() ? "ja" : "nein") + ", Figur gerade erlaubt: " + (place.IsOurs(Now) ? "ja" : "nein"),
            "Zuletzt: " + string.Join(" > ", visited),
            "Suche: " + looker.LastSearch,
            "Letzter Fehler: " + looker.LastError,
            "Dauer: " + (int)lookMs + " ms, Skalierung: " + scale,
        });
    }

    int Scaled(double value) { return (int)Math.Round(value * scale); }

    int Dot { get { return Math.Max(2, Scaled(Pixel)); } }

    void Place(Native.Rect box)
    {
        var size = new Size(Scene.Width * Dot, Scene.Height * Dot);
        Bounds = new Rectangle(
            box.Left + corner.X - Scaled(12) - size.Width, box.Top + corner.Y - size.Height, size.Width, size.Height);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        e.Graphics.SmoothingMode = SmoothingMode.None;
        Draw(e.Graphics, mood, Native.HasAnimation() ? tick : 0, 0, 0, Dot);
    }

    static void Draw(Graphics to, Mood mood, int tick, int left, int top, int dot)
    {
        foreach (var one in Scene.Blocks(mood, tick))
            using (var brush = new SolidBrush(Color.FromArgb(255, Color.FromArgb(one.Color))))
                to.FillRectangle(brush, left + one.X * dot, top + one.Y * dot, one.W * dot, one.H * dot);
    }

    static Icon DrawIcon()
    {
        using (var image = new Bitmap(32, 32))
        {
            using (var to = Graphics.FromImage(image)) Draw(to, Mood.Idle, 0, 2, 0, 1);
            return Icon.FromHandle(image.GetHicon());
        }
    }

    void FillMenu()
    {
        var menu = tray.ContextMenuStrip.Items;
        menu.Clear();
        ((ToolStripMenuItem)menu.Add("Figur zeigen", null, (s, e) => isOff = !isOff)).Checked = !isOff;
        menu.Add("Alle Posen zeigen", null, (s, e) =>
        {
            isOff = false;
            brain.Pose(Enum.GetValues(typeof(Mood)).Cast<Mood>(), Now);
        });
        menu.Add(new ToolStripSeparator());
        // Only the first part of the address: the rest names the conversation.
        var page = sight == null || sight.Page == null ? "?" : Looker.First(sight.Page);
        Note("Seite: " + page + " · Eingabefeld erkannt: " + (sight != null && sight.HasCorner ? "ja" : "nein"));
        Note("Knöpfe dort: " + (sight == null ? "" : string.Join(", ", sight.Nearby.Take(8))));
        menu.Add("Diagnose kopieren", null, (s, e) => Clipboard.SetText(Report()));
        menu.Add(new ToolStripSeparator());
        ((ToolStripMenuItem)menu.Add("Mit Windows starten", null, (s, e) => ToggleStart())).Checked = StartsWithWindows();
        menu.Add("Beenden", null, (s, e) => { tray.Visible = false; Application.Exit(); });
    }

    void Note(string text) { tray.ContextMenuStrip.Items.Add(text).Enabled = false; }

    static bool StartsWithWindows()
    {
        using (var key = Registry.CurrentUser.OpenSubKey(RunKey))
            return key != null && key.GetValue(RunName) != null;
    }

    static void ToggleStart()
    {
        using (var key = Registry.CurrentUser.CreateSubKey(RunKey))
        {
            if (key.GetValue(RunName) != null) key.DeleteValue(RunName);
            else key.SetValue(RunName, "\"" + Application.ExecutablePath + "\"");
        }
    }
}

static class Native
{
    [StructLayout(LayoutKind.Sequential)]
    public struct Rect
    {
        public int Left, Top, Right, Bottom;
        public int Width { get { return Right - Left; } }
        public int Height { get { return Bottom - Top; } }
    }

    delegate bool EachWindow(IntPtr window, IntPtr data);

    [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr parent, EachWindow each, IntPtr data);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, StringBuilder name, int size);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(
        IntPtr window, uint message, IntPtr w, IntPtr l, uint flags, uint wait, out IntPtr result);
    [DllImport("oleacc.dll")] static extern int AccessibleObjectFromWindow(
        IntPtr window, uint id, ref Guid type, [MarshalAs(UnmanagedType.Interface)] out object found);

    /// <summary>The windows that hold web pages, the largest first.</summary>
    public static List<IntPtr> WebViews(IntPtr window)
    {
        var all = new List<IntPtr>();
        EnumChildWindows(window, (one, data) =>
        {
            var name = new StringBuilder(64);
            GetClassName(one, name, name.Capacity);
            if (name.ToString() == "Chrome_RenderWidgetHostHWND" && IsWindowVisible(one)) all.Add(one);
            return true;
        }, IntPtr.Zero);
        return all.OrderByDescending(one =>
        {
            Rect box;
            return GetWindowRect(one, out box) ? (long)box.Width * box.Height : 0;
        }).ToList();
    }

    /// <summary>
    /// Chromium describes a page only to a program that answers its test object
    /// (id 1) and then asks for a name, so do both.
    /// </summary>
    public static void Wake(IntPtr window)
    {
        IntPtr ignored;
        SendMessageTimeout(window, 0x003D, IntPtr.Zero, new IntPtr(1), 0x0002, 500, out ignored);
        var type = typeof(Accessibility.IAccessible).GUID;
        object found;
        if (AccessibleObjectFromWindow(window, 0xFFFFFFFC, ref type, out found) != 0) return;
        var page = found as Accessibility.IAccessible;
        if (page == null) return;
        try { page.get_accName(0); }
        catch (Exception) { } // Asking is what counts, not the answer.
    }

    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
    [DllImport("user32.dll")] public static extern int GetDpiForWindow(IntPtr window);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Rect box);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr window, int what, out Rect box, int size);
    [DllImport("user32.dll")] static extern bool SystemParametersInfo(int what, int number, out int value, int flags);

    /// <summary>The window as drawn, without its invisible borders.</summary>
    public static bool GetFrame(IntPtr window, out Rect box)
    {
        return DwmGetWindowAttribute(window, 9, out box, Marshal.SizeOf(typeof(Rect))) == 0
            || GetWindowRect(window, out box);
    }

    public static bool HasAnimation()
    {
        int isOn;
        return !SystemParametersInfo(0x1042, 0, out isOn, 0) || isOn != 0;
    }
}
