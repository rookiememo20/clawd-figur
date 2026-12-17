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
using System.Text.RegularExpressions;
using Microsoft.Win32;

static class Program
{
    [STAThread]
    static void Main(string[] args)
    {
        bool isFirst;
        var mutex = new Mutex(true, "Clawd-Figur", out isFirst);
        // Started by an update: the old one is just leaving.
        for (var i = 0; i < 50 && !isFirst && args.Contains(Figure.AfterUpdate); i++)
        {
            mutex.Dispose();
            Thread.Sleep(200);
            mutex = new Mutex(true, "Clawd-Figur", out isFirst);
        }
        using (mutex)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            if (!isFirst)
            {
                MessageBox.Show(Local.Of("Clawd is already running. To use a new version, first choose \"Quit\" in his menu beside the clock.", "Clawd-Figur läuft schon. Für eine neue Version zuerst im Menü neben der Uhr \"Beenden\" wählen."),
                    "Clawd-Figur", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            // One bad moment must not end him, nor show a box of technical text.
            Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
            Application.ThreadException += (s, e) => Figure.Note(e.Exception);
            Application.Run(new Figure());
        }
    }
}

/// <summary>The figure: a see-through window over Claude that takes no clicks.</summary>
sealed class Figure : Form
{
    const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run", RunName = "Clawd-Figur";
    const string OwnKey = @"Software\Clawd-Figur", CostumeName = "Kostuem";
    public const string AfterUpdate = "--nach-update";
    const int Pixel = 4;
    static readonly Color Clear = Color.FromArgb(1, 2, 3);

    readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = 150 };
    readonly NotifyIcon tray = new NotifyIcon();
    Looker looker = new Looker();
    readonly Pace pace = new Pace();
    readonly Brain brain = new Brain(Now);
    readonly Whereabouts place = new Whereabouts();
    Sight sight;
    /// <summary>The Claude window that was last in front, kept while only the taskbar or his own menu is.</summary>
    IntPtr claude;
    bool isOff, hasWarned, isUpdating;
    int tick;
    static string lastTrouble = "-";
    double lookMs;
    double? frontSince;
    double scale = 1;
    Mood mood = Mood.Idle;
    Costume costume = Costume.Named(StoredCostume());
    readonly List<string> visited = new List<string>();
    // From the window's top left to the message box's top right corner.
    Size cornerFor;
    Point corner;

    static readonly uint OwnId = (uint)Process.GetCurrentProcess().Id;

    /// <summary>For the report: what went wrong here, without any text of the window.</summary>
    public static void Note(Exception e) { lastTrouble = e.GetType().Name + " 0x" + e.HResult.ToString("x8"); }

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
        RefreshStart();
        Try(() => File.Delete(Updater.OldOf(Application.ExecutablePath)));
    }

    protected override void OnFormClosed(FormClosedEventArgs e)
    {
        // Else his icon stays beside the clock until the mouse passes over it.
        tray.Visible = false;
        base.OnFormClosed(e);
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
        scale = Native.ScaleOf(window);
        Look(window, box);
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
        // Claude can be set to stay on top as well; the last one to ask wins.
        if (tick % 4 == 0) Native.KeepOnTop(Handle);
        Invalidate();
    }

    IntPtr ClaudeInFront()
    {
        uint id;
        var window = Native.GetForegroundWindow();
        if (window == IntPtr.Zero) return window;
        Native.GetWindowThreadProcessId(window, out id);
        // His own menu leaves Claude behind it in view, so he stays.
        if (id == OwnId) return Native.IsOpen(claude) ? claude : IntPtr.Zero;
        if (IsClaude(id)) return claude = window;
        if (!Native.IsTaskbar(window)) claude = IntPtr.Zero;
        return IntPtr.Zero;
    }

    static bool IsClaude(uint id)
    {
        try
        {
            using (var process = Process.GetProcessById((int)id))
                return process.ProcessName.Equals("claude", StringComparison.OrdinalIgnoreCase);
        }
        // It ended in between, or is not ours to ask.
        catch (Exception) { return false; }
    }

    /// <summary>After a choice in his menu Windows leaves no window in front.</summary>
    void BackToClaude()
    {
        isOff = false;
        if (Native.IsOpen(claude)) Native.SetForegroundWindow(claude);
    }

    async void Look(IntPtr window, Native.Rect box)
    {
        bool isLost;
        var ticket = pace.Start(Now, out isLost);
        if (ticket == 0) return;
        // The old one still hangs in a window that does not answer.
        if (isLost) looker = new Looker { LastError = Local.Of("Window does not answer", "Fenster antwortet nicht") };
        var eyes = looker;
        var size = scale;
        var start = Now;
        var found = await Task.Run(() => eyes.Look(window, size));
        if (!pace.Finish(ticket, Now)) return;
        lookMs = (Now - start) * 1000;
        place.See(found == null ? null : found.Page, HasMod(), found != null && found.IsAway, Now);
        Remember(found);
        if (found == null)
        {
            if (place.IsLost(Now, 3)) sight = null;
            return;
        }
        sight = found;
        brain.See(found, Now);
        // Moved while it was read: the corner belongs to neither place.
        Native.Rect after;
        if (!Native.GetFrame(window, out after) || !after.Equals(box)) return;
        cornerFor = found.HasCorner ? new Size(box.Width, box.Height) : Size.Empty;
        corner = new Point((int)found.CornerX - box.Left, (int)found.CornerY - box.Top);
    }

    static string ClaudeHome
    {
        get
        {
            var home = Environment.GetEnvironmentVariable("CLAUDE_CONFIG_DIR");
            return !string.IsNullOrWhiteSpace(home) ? home
                : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".claude");
        }
    }

    static bool HasMod()
    {
        // As a folder, or as a plugin added in Claude.
        try
        {
            var home = ClaudeHome;
            if (File.Exists(Path.Combine(home, @"skills\knolle\.claude-plugin\plugin.json"))) return true;
            if (!TextOf(Path.Combine(home, @"plugins\installed_plugins.json")).Contains("\"knolle@")) return false;
            // Installed, but switched off in Claude.
            return !Regex.IsMatch(TextOf(Path.Combine(home, "settings.json")), "\"knolle@[^\"]*\"\\s*:\\s*false");
        }
        catch (Exception) { return false; }
    }

    static string TextOf(string path)
    {
        if (!File.Exists(path)) return "";
        // Claude may be writing it just now.
        using (var file = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
        using (var reader = new StreamReader(file))
            return reader.ReadToEnd();
    }

    /// <summary>He stays away while he cannot read the window, so say why, once.</summary>
    void Warn()
    {
        if (hasWarned) return;
        hasWarned = true;
        Say(Local.Of("I cannot read the Claude window. Right-click my icon, then choose \"Copy diagnostics\".", "Ich kann das Claude-Fenster nicht lesen. Rechtsklick auf mein Symbol, dann \"Diagnose kopieren\"."));
    }

    /// <summary>The last kinds of pages, as a report is often pasted from another one.</summary>
    void Remember(Sight found)
    {
        var what = found == null ? Local.Of("not readable", "nicht lesbar")
            : (found.Page == null ? "?" : "/" + Looker.First(found.Page) + Words.KindOf(found.Page)) + (found.HasCorner ? Local.Of(" with box", " mit Feld") : Local.Of(" without box", " ohne Feld"))
                + (found.IsAway ? Local.Of(", runs elsewhere", ", läuft woanders") : "");
        if (visited.Count > 0 && visited[visited.Count - 1] == what) return;
        visited.Add(what);
        if (visited.Count > 12) visited.RemoveAt(0);
    }

    void CopyReport()
    {
        // Another program can hold the clipboard for a moment.
        try { Clipboard.SetDataObject(Report(), true, 10, 100); }
        catch (Exception e) { Note(e); Say(Local.Of("Copying did not work. Please try again.", "Das Kopieren hat nicht geklappt. Versuch es noch einmal.")); }
    }

    string Report()
    {
        var page = sight == null || sight.Page == null ? "?" : Looker.First(sight.Page);
        return string.Join("\r\n", new[]
        {
            "Clawd-Figur " + Application.ProductVersion + ", " + Environment.OSVersion.VersionString,
            Local.Of("Page: ", "Seite: ") + page + Local.Of(", message box: ", ", Eingabefeld: ") + Local.YesNo(sight != null && sight.HasCorner),
            Local.Of("Buttons there: ", "Knöpfe dort: ") + (sight == null ? "" : string.Join(", ", sight.Nearby.Take(12))),
            Local.Of("Code mod installed: ", "Code-Mod installiert: ") + Local.YesNo(HasMod()) + Local.Of(", figure allowed now: ", ", Figur gerade erlaubt: ") + Local.YesNo(place.IsOurs(Now)),
            Local.Of("Recent: ", "Zuletzt: ") + string.Join(" > ", visited),
            Local.Of("Search: ", "Suche: ") + looker.LastSearch,
            Local.Of("Last error: ", "Letzter Fehler: ") + looker.LastError + Local.Of(", in the program: ", ", im Programm: ") + lastTrouble,
            Local.Of("Time: ", "Dauer: ") + (int)lookMs + Local.Of(" ms, scale: ", " ms, Skalierung: ") + scale,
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
        // Windows Forms never paints a window again that failed once.
        try
        {
            e.Graphics.SmoothingMode = SmoothingMode.None;
            Draw(e.Graphics, costume, mood, Native.HasAnimation() ? tick : 0, 0, 0, Dot);
        }
        catch (Exception trouble) { Note(trouble); }
    }

    static void Draw(Graphics to, Costume costume, Mood mood, int tick, int left, int top, int dot)
    {
        // Costumes are drawn on a grid twice as fine as the scene.
        Func<int, int> at = cells => cells * dot / 2;
        foreach (var one in costume.Dress(Scene.Blocks(mood, tick), tick))
            using (var brush = new SolidBrush(Color.FromArgb(255, Color.FromArgb(one.Color))))
                to.FillRectangle(brush, left + at(one.X), top + at(one.Y),
                    at(one.X + one.W) - at(one.X), at(one.Y + one.H) - at(one.Y));
    }

    static Icon DrawIcon()
    {
        using (var image = new Bitmap(32, 32))
        {
            using (var to = Graphics.FromImage(image)) Draw(to, Costume.Original, Mood.Idle, 0, 2, 0, 1);
            return Icon.FromHandle(image.GetHicon());
        }
    }

    void FillMenu()
    {
        var menu = tray.ContextMenuStrip.Items;
        var old = menu.Cast<ToolStripItem>().ToList();
        menu.Clear();
        foreach (var one in old) one.Dispose();
        ((ToolStripMenuItem)menu.Add(Local.Of("Show figure", "Figur zeigen"), null, (s, e) => { if (isOff) BackToClaude(); else isOff = true; })).Checked = !isOff;
        menu.Add(Local.Of("Show all poses", "Alle Posen zeigen"), null, (s, e) =>
        {
            brain.Pose(Enum.GetValues(typeof(Mood)).Cast<Mood>());
            BackToClaude();
        });
        var costumes = (ToolStripMenuItem)menu.Add(Local.Of("Costume", "Kostüm"));
        foreach (var one in Costume.All)
            ((ToolStripMenuItem)costumes.DropDownItems.Add(TitleOf(one), null, (s, e) => Wear(one))).Checked = one == costume;
        menu.Add(new ToolStripSeparator());
        // Only the first part of the address: the rest names the conversation.
        var page = sight == null || sight.Page == null ? "?" : Looker.First(sight.Page);
        Grey(Local.Of("Page: ", "Seite: ") + page + Local.Of(" · Message box found: ", " · Eingabefeld erkannt: ") + Local.YesNo(sight != null && sight.HasCorner));
        Grey(Local.Of("Buttons there: ", "Knöpfe dort: ") + (sight == null ? "" : Short(string.Join(", ", sight.Nearby.Take(8)), 120)));
        menu.Add(Local.Of("Copy diagnostics", "Diagnose kopieren"), null, (s, e) => CopyReport());
        menu.Add(new ToolStripSeparator());
        ((ToolStripMenuItem)menu.Add(Local.Of("Start with Windows", "Mit Windows starten"), null, (s, e) => ToggleStart())).Checked = StartsWithWindows();
        menu.Add(isUpdating ? Local.Of("Updating …", "Update läuft …") : Local.Of("Check for updates", "Nach Update suchen"), null, (s, e) => Update()).Enabled = !isUpdating;
        menu.Add(Local.Of("Quit", "Beenden"), null, (s, e) => { tray.Visible = false; Application.Exit(); });
    }

    static string TitleOf(Costume one)
    {
        return one.Id == "mathe" ? Local.Of("Math", one.Title)
            : one.Id == "mechanik" ? Local.Of("Mechanic", one.Title) : one.Title;
    }

    static string Short(string text, int most) { return text.Length <= most ? text : text.Substring(0, most) + "…"; }

    void Grey(string text) { tray.ContextMenuStrip.Items.Add(text).Enabled = false; }

    void Wear(Costume one)
    {
        costume = one;
        // Where settings are locked he still wears it until he is closed.
        Try(() => { using (var key = Registry.CurrentUser.CreateSubKey(OwnKey)) key.SetValue(CostumeName, one.Id); });
        BackToClaude();
    }

    static string StoredCostume()
    {
        string stored = null;
        Try(() =>
        {
            using (var key = Registry.CurrentUser.OpenSubKey(OwnKey))
                stored = key == null ? null : key.GetValue(CostumeName) as string;
        });
        return stored;
    }

    static bool Try(Action what)
    {
        try { what(); return true; }
        catch (Exception e) { Note(e); return false; }
    }

    static string StartCommand { get { return "\"" + Application.ExecutablePath + "\""; } }

    static bool StartsWithWindows()
    {
        var isOn = false;
        Try(() =>
        {
            using (var key = Registry.CurrentUser.OpenSubKey(RunKey))
                isOn = key != null && key.GetValue(RunName) != null;
        });
        return isOn;
    }

    /// <summary>His folder was moved: Windows would look for him in the old place.</summary>
    static void RefreshStart()
    {
        if (!StartsWithWindows() || IsInTemp) return;
        Try(() => { using (var key = Registry.CurrentUser.CreateSubKey(RunKey)) key.SetValue(RunName, StartCommand); });
    }

    /// <summary>Started right out of the ZIP file, he runs from a folder that Windows empties.</summary>
    static bool IsInTemp
    {
        get { return Application.ExecutablePath.StartsWith(Path.GetTempPath(), StringComparison.OrdinalIgnoreCase); }
    }

    void ToggleStart()
    {
        var isOn = StartsWithWindows();
        if (!isOn && IsInTemp)
        {
            Say(Local.Of("Please extract the whole ZIP file first and start Clawd-Figur.exe from there.", "Bitte zuerst die ZIP-Datei ganz entpacken und Clawd-Figur.exe von dort starten."));
            return;
        }
        var isDone = Try(() =>
        {
            using (var key = Registry.CurrentUser.CreateSubKey(RunKey))
            {
                if (isOn) key.DeleteValue(RunName, false);
                else key.SetValue(RunName, StartCommand);
            }
        });
        if (!isDone) Say(Local.Of("Windows does not allow this setting here.", "Windows lässt diese Einstellung hier nicht zu."));
    }

    /// <summary>Asks GitHub, and only now: nothing goes out unless the person asks for it.</summary>
    new async void Update()
    {
        if (isUpdating) return;
        isUpdating = true;
        try
        {
            var mine = Application.ProductVersion.Split('+')[0];
            var found = await Task.Run(() => Updater.Find());
            if (!found.IsNewerThan(mine))
            {
                Say(Local.Of("You already have the latest version (", "Du hast schon die neueste Version (") + mine + ").");
                return;
            }
            var choice = Ask("Clawd " + found.Version + Local.Of(" is here. You have ", " ist da. Du hast ") + mine + ".");
            if (choice == DialogResult.No) OpenPage();
            if (choice != DialogResult.Yes) return;
            if (IsInTemp)
            {
                Say(Local.Of("Please extract the whole ZIP file first. I am opening the download page.", "Bitte zuerst die ZIP-Datei ganz entpacken. Ich öffne die Download-Seite."));
                OpenPage();
                return;
            }
            Say(Local.Of("I am downloading the new version. Then I will restart.", "Ich lade die neue Version. Danach starte ich neu."));
            var exe = Application.ExecutablePath;
            await Task.Run(() => found.Install(exe, Path.Combine(ClaudeHome, @"skills\knolle")));
            Process.Start(new ProcessStartInfo(exe, AfterUpdate) { UseShellExecute = false });
            Application.Exit();
        }
        catch (Exception e)
        {
            Note(e);
            Say(Local.Of("The update did not work. The old version stays, and I am opening the download page.", "Das Update hat nicht geklappt. Die alte Version bleibt, ich öffne die Download-Seite."));
            OpenPage();
        }
        finally { isUpdating = false; }
    }

    static void OpenPage() { Try(() => Process.Start(new ProcessStartInfo(Updater.Page) { UseShellExecute = true })); }

    static DialogResult Ask(string text)
    {
        using (var box = new Form
        {
            Text = "Clawd-Figur", FormBorderStyle = FormBorderStyle.FixedDialog, MaximizeBox = false, MinimizeBox = false,
            StartPosition = FormStartPosition.CenterScreen, TopMost = true, AutoSize = true,
            AutoSizeMode = AutoSizeMode.GrowAndShrink, Padding = new Padding(14), Font = SystemFonts.MessageBoxFont,
        })
        {
            var rows = new FlowLayoutPanel { FlowDirection = FlowDirection.TopDown, AutoSize = true };
            var buttons = new FlowLayoutPanel { AutoSize = true, WrapContents = false, Margin = new Padding(0, 14, 0, 0) };
            rows.Controls.Add(new Label { Text = text, AutoSize = true });
            Func<string, DialogResult, Button> add = (name, result) =>
            {
                var one = new Button { Text = name, DialogResult = result, AutoSize = true };
                buttons.Controls.Add(one);
                return one;
            };
            box.AcceptButton = add(Local.Of("Update now", "Jetzt aktualisieren"), DialogResult.Yes);
            add(Local.Of("View on GitHub", "Auf GitHub ansehen"), DialogResult.No);
            box.CancelButton = add(Local.Of("Later", "Später"), DialogResult.Cancel);
            rows.Controls.Add(buttons);
            box.Controls.Add(rows);
            return box.ShowDialog();
        }
    }

    void Say(string text) { tray.ShowBalloonTip(8000, "Clawd-Figur", text, ToolTipIcon.Info); }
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

    static string ClassOf(IntPtr window)
    {
        var name = new StringBuilder(64);
        GetClassName(window, name, name.Capacity);
        return name.ToString();
    }

    public static bool IsOpen(IntPtr window)
    {
        int cloak;
        // Cloaked is a window on another virtual desktop.
        return window != IntPtr.Zero && IsWindowVisible(window) && !IsIconic(window)
            && (IsCloaked(window, 14, out cloak, sizeof(int)) != 0 || cloak == 0);
    }

    /// <summary>The taskbar, or the box beside the clock with the hidden icons (Windows 10, then 11).</summary>
    public static bool IsTaskbar(IntPtr window)
    {
        return new[]
        {
            "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "NotifyIconOverflowWindow", "TopLevelWindowForXamlIslands",
        }.Contains(ClassOf(window));
    }

    /// <summary>The windows that hold web pages, the largest first.</summary>
    public static List<IntPtr> WebViews(IntPtr window)
    {
        var all = new List<IntPtr>();
        EnumChildWindows(window, (one, data) =>
        {
            if (ClassOf(one) == "Chrome_RenderWidgetHostHWND" && IsWindowVisible(one)) all.Add(one);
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

    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr window);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
    [DllImport("user32.dll")] static extern int GetDpiForWindow(IntPtr window);
    [DllImport("user32.dll")] static extern bool SetWindowPos(
        IntPtr window, IntPtr after, int x, int y, int width, int height, uint flags);
    [DllImport("dwmapi.dll", EntryPoint = "DwmGetWindowAttribute")] static extern int IsCloaked(
        IntPtr window, int what, out int value, int size);

    public static double ScaleOf(IntPtr window)
    {
        // Unknown to the first versions of Windows 10.
        try { return Math.Max(96, GetDpiForWindow(window)) / 96.0; }
        catch (EntryPointNotFoundException) { return 1; }
    }

    /// <summary>On top, without moving, resizing or activating.</summary>
    public static void KeepOnTop(IntPtr window) { SetWindowPos(window, new IntPtr(-1), 0, 0, 0, 0, 0x1 | 0x2 | 0x10); }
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
