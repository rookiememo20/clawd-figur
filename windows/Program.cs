using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Media;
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
sealed class Figure : Pane
{
    const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run", RunName = "Clawd-Figur";
    const string OwnKey = @"Software\Clawd-Figur", CostumeName = "Kostuem";
    public const string AfterUpdate = "--nach-update";
    const int Pixel = 4;
    /// <summary>His window in his pixels: high enough for a battery over a hat.</summary>
    const int Wide = 58, High = 37;
    const double UsageFor = 1800, SayFor = 3.5;

    readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = 150 };
    /// <summary>The quick clock: follows the pointer, and runs only while he shows.</summary>
    readonly System.Windows.Forms.Timer quick = new System.Windows.Forms.Timer { Interval = 15 };
    readonly NotifyIcon tray = new NotifyIcon();
    readonly Hand hand = new Hand(), guestHand = new Hand();
    readonly Pane yard, ball, guest, lead;
    readonly Leash leash = new Leash();
    /// <summary>Without his pet, and until when one is here to try.</summary>
    bool isAlone = Stored("isAlone") == "1";
    double petUntil;
    readonly Peek peek = new Peek();
    readonly Meter meter = new Meter();
    readonly Dictionary<News, Note> notes = Newspaper.All.ToDictionary(one => one, one => new Note(Path.Combine(ClaudeHome, "clawd-figur", one.FileOf())));
    /// <summary>What the mod says of the session in front, and the last command heard.</summary>
    Told told;
    double heardAt = Clock;
    readonly Claim claim = new Claim(Path.Combine(ClaudeHome, "clawd-figur", "app"));
    readonly Footing footing = new Footing();
    readonly Crew helpers = new Crew();
    readonly Pane crew;
    /// <summary>Tried on for a moment: what he wore before, and until when.</summary>
    Costume before;
    double tryUntil;
    static string CodeFolder { get { return Path.Combine(ClaudeHome, "clawd-figur", "code"); } }
    /// <summary>The clock of his way in from the side of the screen.</summary>
    readonly System.Windows.Forms.Timer slide = new System.Windows.Forms.Timer { Interval = 15 };
    double shown;
    Screen guestAt;
    Looker looker = new Looker();
    readonly Pace pace = new Pace();
    readonly Brain brain = new Brain(Now);
    readonly Whereabouts place = new Whereabouts();
    Sight sight;
    /// <summary>The Claude window that was last in front, kept while only the taskbar or his own menu is.</summary>
    IntPtr claude;
    /// <summary>The one to look at and to open while another program is in front.</summary>
    IntPtr lastClaude;
    bool isOff, hasWarned, isUpdating;
    /// <summary>Another program is in front, and his place at Claude's message box is still in view.</summary>
    bool isBeside;
    /// <summary>He stays though nothing of Claude is in view, as the person wants him always there.</summary>
    bool isStaying;
    bool isAlways = Stored("isAlways") == "1";
    /// <summary>He had a place as Claude was last seen: only then he can stay there.</summary>
    bool hadPlace;
    int tick;
    static string lastTrouble = "-";
    double lookMs;
    double? frontSince;
    double scale = 1;
    Mood mood = Mood.Idle;
    int moodFrom;
    string flight = Stored("flight");
    readonly Toy toy = new Toy();
    readonly Progress progress = Progress.From(Stored);
    readonly Hours hours = Hours.From(Stored);
    readonly Ear ear = new Ear();
    Costume costume;
    Extras extras = new Extras();
    bool isPlain = Stored("isPlain") == "1", isBare = Stored("isBare") == "1", isDeaf = Stored("isDeaf") == "1", isSilent = Stored("isSilent") == "1", isHearing;
    double focusEnds, batteryUntil, movedAt, playRoom, sayUntil;
    string speech = "";
    int counted, hop, presses, drags;
    /// <summary>How much of which limit is used in percent, and when that was read.</summary>
    int? usage;
    string limit = "";
    /// <summary>The five hours as the Code tab knows them, looked up now and then.</summary>
    int? fiveHours;
    double fiveHoursAt = -10;
    double usageAt;
    /// <summary>His place: the bottom right corner of him at the message box, in screen pixels.</summary>
    Point home;
    readonly List<string> visited = new List<string>();
    // From the window's top left to the message box's top right corner.
    Size cornerFor;
    Point corner;
    int boxLeft;
    List<global::Control> icons = new List<global::Control>();
    bool isFindingIcons;
    /// <summary>All windows as he was taken by the hand.</summary>
    List<Rectangle> boxes = new List<Rectangle>();

    static readonly uint OwnId = (uint)Process.GetCurrentProcess().Id;

    /// <summary>For the report: what went wrong here, without any text of the window.</summary>
    public static void Note(Exception e) { lastTrouble = e.GetType().Name + " 0x" + e.HResult.ToString("x8"); }

    /// <summary>Seconds since 1970, for what outlives this start.</summary>
    static double Clock { get { return (DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalSeconds; } }

    static double Now { get { return Stopwatch.GetTimestamp() / (double)Stopwatch.Frequency; } }

    public Figure()
    {
        Picture = DrawAll;
        yard = new Pane(DrawYard);
        ball = new Pane(to => { if (toy.Ball != null) PaintFine(to, Scene.Ball((int)(Math.Max(0, toy.Ball.At.X) / 16)), 0, 0, Dot); });
        guest = new Pane(DrawGuest);
        lead = new Pane(to => PaintBig(to, leash.Blocks(toy, Native.HasAnimation() ? tick : 0, extras.Pet, hop, mood == Mood.Asleep), 0, 0, Dot));
        crew = new Pane(DrawCrew);
        costume = Wearable(Costume.Named(Stored(CostumeName)));
        double.TryParse(Stored("focusEnds"), NumberStyles.Float, CultureInfo.InvariantCulture, out focusEnds);

        tray.Icon = DrawIcon();
        tray.Text = "Clawd-Figur";
        tray.ContextMenuStrip = new ContextMenuStrip();
        tray.ContextMenuStrip.Opening += (s, e) => { FillMenu(); e.Cancel = false; };
        // Closed here, Claude is in front again; by a click elsewhere, whoever was clicked.
        tray.ContextMenuStrip.Closed += (s, e) =>
        {
            if (e.CloseReason == ToolStripDropDownCloseReason.Keyboard || e.CloseReason == ToolStripDropDownCloseReason.ItemClicked) ToFront();
        };
        tray.Visible = true;

        hand.MouseDown += (s, e) => Press(e.Button);
        hand.MouseMove += (s, e) => Drag();
        hand.MouseUp += (s, e) => { if (e.Button == MouseButtons.Left) LetGo(); else if (e.Button == MouseButtons.Right) OpenMenu(); };
        guestHand.MouseDown += (s, e) => { if (e.Button == MouseButtons.Left) ToClaude(); };
        slide.Tick += (s, e) => SlideIn();
        timer.Tick += (s, e) => Step();
        timer.Start();
        quick.Tick += (s, e) => Hurry();
        RefreshStart();
        Try(() => File.Delete(Updater.OldOf(Application.ExecutablePath)));
        Told.Tidy(CodeFolder, DateTime.UtcNow);
        Application.ApplicationExit += (s, e) => claim.Drop();
    }

    protected override void OnFormClosed(FormClosedEventArgs e)
    {
        // Else his icon stays beside the clock until the mouse passes over it.
        tray.Visible = false;
        base.OnFormClosed(e);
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
        Ring();
        Offer();
        Count();
        // Let go of, though nobody told him so.
        if (toy.IsGrabbed && !Native.IsPressed()) LetGo();
        toy.CanPlay = Feature.Play.IsOpen;
        toy.CanThrow = Feature.Throwing.IsOpen;
        toy.Flight = Flights.Own(progress.Level, flight, Feature.Clock());
        brain.GetsBored = Feature.Alone.IsOpen;
        // In the hand he stays, whatever comes to the front.
        if (!toy.IsHeld && !FindPlace())
        {
            Behind();
            return;
        }
        if (!toy.IsHeld)
        {
            if (isBeside || isStaying) Behind(); else peek.Front();
        }

        if (toy.IsOut) toy.Ledges = Ledges();
        toy.BeatOn();
        hop = Math.Max(0, hop - 1);
        if (told != null) Listen();
        brain.IsStudying = focusEnds > Clock;
        brain.Told = told != null && told.IsFresh(Clock) ? told.Mood : (Mood?)null;
        brain.Outside = extras.Season == null || !Feature.Outside.IsOpen ? (Mood?)null : Scene.Outside[(int)extras.Season.Value];
        var next = brain.MoodAt(Now);
        if (next != mood) moodFrom = tick;
        mood = next;
        // Minimized, Claude shows nothing: he rather waits than works for ever.
        if (isStaying && brain.Told == null && !Native.IsOpen(lastClaude) && (mood == Mood.Work || mood == Mood.Wave || mood == Mood.Vacuum)) mood = Mood.Idle;
        if (brain.Done > counted) Reward();
        if (tick % 7 == 3) Hear();
        if (tick % 7 == 1) DressUp();
        ShowAll();
        Point();
        // Claude can be set to stay on top as well; the last one to ask wins.
        if (tick % 4 == 0 && !tray.ContextMenuStrip.Visible)
            foreach (var one in new Form[] { lead, this, yard, crew, ball, hand })
                if (one.Visible) Native.KeepOnTop(one.Handle);
    }

    /// <summary>The time with Claude in front; after five minutes without mouse and keyboard nobody is there.</summary>
    void Count()
    {
        var isThere = !isOff && sight != null && sight.Page != null && ClaudeInFront() != IntPtr.Zero && Native.IdleSeconds() < 300;
        var words = hours.Pass(isThere ? Words.IsCode(sight.Page) : (bool?)null, Now);
        if (words != null && Feature.Hours.IsOpen) Speak(words);
        if (tick % 420 == 0 || words != null) hours.Keep(Store);
    }

    /// <summary>False, and he is gone, where he has no place right now.</summary>
    bool FindPlace()
    {
        var window = isOff ? IntPtr.Zero : ClaudeInFront();
        isStaying = false;
        isBeside = window == IntPtr.Zero && !isOff && IsInSight();
        // Looking in from the side of the screen he is not here as well.
        if (isBeside && peek.Since != null)
        {
            isBeside = false;
            return GoAway();
        }
        if (isBeside) window = lastClaude;
        Native.Rect box;
        if (window == IntPtr.Zero || !Native.GetFrame(window, out box)
            || box.Width < 400 || box.Height < 300)
        {
            frontSince = null;
            isBeside = false;
            return Stays() || GoAway();
        }
        if (frontSince == null) frontSince = Now;
        scale = Native.ScaleOf(window);
        Look(window, box);
        var session = place.SessionAt(Now);
        told = ToldOf(session);
        toldOf = session;
        hadPlace = IsHere;
        if (!hadPlace)
        {
            if (place.IsLost(Now, 20) && Now - frontSince > 20) Warn();
            return GoAway();
        }
        if (cornerFor == new Size(box.Width, box.Height))
        {
            home = new Point(box.Left + corner.X - Scaled(12), box.Top + corner.Y);
            // The message box is 768 points wide at most: that is his field.
            playRoom = Math.Min(Scaled(768), home.X - box.Left - Scaled(16)) / Unit - Toy.Width;
            toy.BoxLeft = Math.Max(0, (home.X - box.Left - boxLeft) / Unit - Toy.Width);
            return true;
        }
        // He stands on the message box he sees, or nowhere. One look that
        // missed it must not end a game or a walk.
        return (toy.IsMoving || toy.IsGrabbed) && Visible || GoAway();
    }

    /// <summary>Whether a person sees the spot where he stands, though another program is in front.</summary>
    bool IsInSight()
    {
        Native.Rect box;
        if (!Native.IsOpen(lastClaude) || !Native.GetFrame(lastClaude, out box)) return false;
        int width = Scene.Width * Dot, height = Scene.Height * Dot;
        // Sized anew he has no spot yet: then the middle of the window has to do.
        return Native.IsSeen(lastClaude, cornerFor == new Size(box.Width, box.Height)
            ? new Rectangle(box.Left + corner.X - Scaled(12) - width, box.Top + corner.Y - height, width, height)
            : new Rectangle(box.Left + box.Width / 2, box.Top + box.Height / 2, 1, 1), OwnId);
    }

    /// <summary>Always there, if so wished: where he stood last, over whatever is in front.</summary>
    bool Stays()
    {
        if (!isAlways || isOff || !hadPlace || peek.Since != null || Native.IsPresenting()) return false;
        // That screen may be gone.
        if (!Screen.FromPoint(home).Bounds.Contains(home.X - 1, home.Y - 1)) return false;
        told = ToldOf(toldOf);
        return isStaying = true;
    }

    string toldOf;

    /// <summary>A file just being written is no news: what was known of it holds on.</summary>
    Told ToldOf(string session)
    {
        return session == null ? null : Told.Of(CodeFolder, session) ?? (toldOf == session ? told : null);
    }

    /// <summary>In a chat, or in a session of the Code tab whose mod has given him over.</summary>
    bool IsHere { get { return place.IsOurs(Now) || (told != null && told.IsHere(IsOut, Clock)); } }

    /// <summary>Off his place, or in the hand.</summary>
    bool IsOut { get { return toy.IsGrabbed || toy.Now != Toy.Phase.Home; } }

    /// <summary>Tells the mod that he is here, as long as he can be.</summary>
    void Offer()
    {
        if (isOff || footing.IsLost) claim.Drop(); else claim.Hold(IsOut, progress, Clock);
        if (before == null || Now < tryUntil) return;
        costume = before;
        before = null;
    }

    /// <summary>Tasks done there count here, and the commands are for him.</summary>
    void Listen()
    {
        var level = progress.Level;
        if (progress.Learn(told.Tasks, Progress.DayOf(DateTime.Now)))
        {
            Keep();
            if (progress.Level > level && !isPlain && Feature.Play.IsOpen) brain.React(Mood.LevelUp, 5, Now);
        }
        if (told.Word == null || told.WordAt <= heardAt) return;
        heardAt = told.WordAt;
        if (Clock - heardAt >= 10) return;
        var parts = told.Word.Split(' ');
        var last = parts[parts.Length - 1];
        switch (parts[0])
        {
            case "wear":
                var one = Costume.All.Concat(Costume.Paints).FirstOrDefault(it => it.Id == last);
                if (one == null || !one.IsOpen(Feature.Clock())) break;
                if (one.Needs <= progress.Level) { Wear(one); break; }
                before = before ?? costume;
                tryUntil = Now + 10;
                costume = one;
                break;
            case "ball": KickOff(); break;
            case "cookie": toy.Feed(); break;
            case "battery": ShowBattery(); break;
            case "gift": Unwrap(); break;
            case "bare": Set(ref isBare, "isBare", last == "on"); break;
            case "alone": Set(ref isAlone, "isAlone", last == "on"); break;
            case "plain": Set(ref isPlain, "isPlain", last == "on"); break;
            case "deaf": Listens(last != "on"); break;
            case "focus":
                double ends;
                if (double.TryParse(last, NumberStyles.Float, CultureInfo.InvariantCulture, out ends)) SetFocus(ends / 1000);
                break;
        }
    }

    /// <summary>What the mod wrote down since the last time, the most important last.</summary>
    List<News> ReadNotes() { return Newspaper.All.Where(one => notes[one].IsNew(DateTime.UtcNow)).ToList(); }

    /// <summary>Claude is behind another window: he looks in from the side if there is news.</summary>
    void Behind()
    {
        var front = Native.GetForegroundWindow();
        var isElsewhere = front != IntPtr.Zero && claude == IntPtr.Zero && !Native.IsTaskbar(front);
        if (claude != IntPtr.Zero && tick % 7 == 5) ReadNotes();
        // Staying he has to know what Claude does, also where he is not to look in.
        var isQuiet = isOff || (!isStaying && !CanLookIn);
        if (isQuiet || claude != IntPtr.Zero) peek.Front();
        // The taskbar or nothing at all in front says nothing.
        if (!isElsewhere || isQuiet) return;
        // A note that came while Claude was in front was seen there.
        if (!peek.IsBehind) ReadNotes();
        peek.Behind(brain.Counts, Now);
        if (tick % 5 == 0) foreach (var one in ReadNotes()) LookIn(one);
        var news = peek.Hears(brain.Counts);
        if (news != null) LookIn(news.Value);
        // In view it is looked at anyway.
        if (!isBeside && lastClaude != IntPtr.Zero && peek.WantsLook(brain.IsBusy, Now, meter.IsHigh)) Look(lastClaude, new Native.Rect(), true);
    }

    bool CanLookIn { get { return !isSilent && Feature.Peek.IsOpen; } }

    void LookIn(News news, bool isTrial = false)
    {
        // Not into a game or a talk before people.
        if (!isTrial && (!CanLookIn || Native.IsPresenting())) return;
        // On the screen the person is at he stands already, and tells it there.
        if (!isTrial && (isBeside || isStaying) && Screen.FromPoint(Cursor.Position).Bounds == Screen.FromPoint(new Point(home.X - 1, home.Y - 1)).Bounds)
        {
            if (isStaying || (news != News.Done && news != News.Failed && news != News.Asks)) Speak(news.TextOf());
            return;
        }
        peek.Call(news, Now, isTrial);
        if (peek.Since == null || slide.Enabled) return;
        guestAt = Screen.FromPoint(Cursor.Position);
        slide.Start();
        SlideIn();
    }

    void SlideIn()
    {
        var since = peek.Since;
        var way = peek.Shown(Now, !Native.HasAnimation());
        if (since == null || way == null)
        {
            slide.Stop();
            guestHand.Rest();
            guest.Stand(false, Rectangle.Empty);
            return;
        }
        shown = way.Value;
        var area = guestAt.WorkingArea;
        int width = Wide * Dot, height = High * Dot, ground = area.Top + (int)(area.Height * 0.6);
        guest.Stand(true, new Rectangle(area.Right - width, ground - height, width, height));
        guest.Invalidate();
        int seen = (int)Math.Round(Peek.Wide * shown * Dot / 4), tall = Peek.Half * Dot / 2;
        var him = new Rectangle(area.Right - seen, ground - tall, seen, tall);
        if (him.Contains(Cursor.Position)) guestHand.Cover(him); else guestHand.Rest();
    }

    /// <summary>He at the edge of the screen, cut off by it, and what he says.</summary>
    void DrawGuest(Graphics to)
    {
        if (peek.Since == null) return;
        var beat = Native.HasAnimation() ? (int)((Now - peek.Since.Value) / 0.15) : 0;
        int right = Wide * Dot, middle = High * Dot - Peek.Half * Dot / 4;
        foreach (var one in Peek.Lean(costume.Dress(Scene.Blocks(peek.What.MoodOf(), beat), beat), shown))
        {
            // Both edges from the same grid, so that no gap opens between two rows.
            int x = right + Quarter(one.X), y = middle + Quarter(one.Y);
            using (var brush = new SolidBrush(Color.FromArgb(255, Color.FromArgb(one.Color))))
                to.FillRectangle(brush, x, y, right + Quarter(one.X + one.W) - x, middle + Quarter(one.Y + 1) - y);
        }
        if (shown < 1) return;
        Written(to, peek.What.TextOf(), (size, all) => all - size.Width - 2 * Dot, middle - Peek.Head * Dot / 4);
    }

    /// <summary>Quarters of his pixels in those of the screen.</summary>
    int Quarter(int at) { return (int)Math.Floor(at * Dot / 4.0); }

    void ToClaude()
    {
        peek.Leave();
        SlideIn();
        if (lastClaude != IntPtr.Zero) Native.Open(lastClaude);
    }

    bool GoAway()
    {
        toy.Settle();
        toy.StopGame();
        leash.Settle();
        quick.Stop();
        hand.Rest();
        foreach (var one in new Form[] { this, lead, yard, crew, ball }) if (one.Visible) one.Visible = false;
        return false;
    }

    // What the mouse does with him.

    /// <summary>One point of his, a quarter of his pixel, in pixels of the screen.</summary>
    double Unit { get { return Dot / (double)Pixel; } }

    /// <summary>The pointer, counted to the left and up from his place.</summary>
    Spot Pointer()
    {
        var at = Cursor.Position;
        return new Spot((home.X - at.X) / Unit, (home.Y - at.Y) / Unit);
    }

    /// <summary>The other way round: a box from its left bottom spot, in pixels of the screen.</summary>
    Rectangle BoxAt(double x, double y, double width, double height)
    {
        return new Rectangle((int)Math.Round(home.X - x * Unit), (int)Math.Round(home.Y - (y + height) * Unit),
            (int)Math.Round(width * Unit), (int)Math.Round(height * Unit));
    }

    /// <summary>Holds out the hand wherever a press would be meant for him, and nowhere else.</summary>
    void Point()
    {
        // Never between the mouse and his menu.
        if (tray.ContextMenuStrip.Visible) { hand.Rest(); return; }
        if (!Visible || toy.IsGrabbed || Native.IsPressed()) return;
        var at = Pointer();
        toy.Point(at, mood);
        if (toy.Ball != null)
        {
            var it = toy.Ball.At;
            if (toy.Ball.IsOpen && Math.Abs(at.X - it.X) < 44 && Math.Abs(at.Y - it.Y) < 44) hand.Cover(BoxAt(it.X + 44, it.Y - 44, 88, 88));
            else hand.Rest();
        }
        else if (toy.IsOnCookie(at, mood)) hand.Cover(BoxAt(120, 52, 42, 46));
        else if (toy.IsOnHim(at)) hand.Cover(BoxAt(toy.Dx + Toy.Width - 8, toy.Dy, Toy.Width - 16, 56));
        else if (ThingAt(at) == Thing.Gift || ThingAt(at) == Thing.Pet) hand.Cover(BoxAt(Toy.Width + 32 * (Math.Floor((at.X - Toy.Width) / 32) + 1), 0, 32, 44));
        else hand.Rest();
    }

    /// <summary>What stands beside him there, the first thing nearest to him.</summary>
    Thing? ThingAt(Spot at)
    {
        var all = extras.Yard;
        var i = (int)Math.Floor((at.X - Toy.Width) / 32);
        if (!yard.Visible || at.Y < 0 || at.Y > 44 || i < 0 || i >= all.Count) return null;
        // His pet may be out with him.
        return all[i] == Thing.Pet && !leash.IsAtRest ? (Thing?)null : all[i];
    }

    void Press(MouseButtons button)
    {
        if (button != MouseButtons.Left) return;
        var at = Pointer();
        presses++;
        if (toy.Ball != null) { toy.Hit(at); return; }
        boxes = Native.Windows(OwnId);
        toy.Press(at, mood);
        if (toy.IsGrabbed) return;
        var thing = ThingAt(at);
        if (thing == Thing.Gift) Unwrap();
        if (thing == Thing.Pet) hop = 8;
    }

    void OpenMenu()
    {
        hand.Rest();
        // Else the menu would not close by a click elsewhere.
        Native.SetForegroundWindow(Handle);
        tray.ContextMenuStrip.Show(Cursor.Position);
    }

    void Drag()
    {
        if (!toy.IsGrabbed || !Native.IsPressed()) return;
        // Anywhere on the screen the pointer is on, his battery with him.
        var area = PartOf(Screen.FromPoint(Cursor.Position));
        var own = PartOf(Screen.FromPoint(new Point(home.X - (int)(Toy.Width * Unit / 2), home.Y - (int)(20 * Unit))));
        var wasHeld = toy.IsHeld;
        toy.Drag(Pointer(), LimitsOf(area), Now, area == own ? (Toy.Limits?)null : LimitsOf(own));
        if (toy.IsHeld && !wasHeld)
        {
            drags++;
            FindIcons();
        }
        ShowAll();
    }

    /// <summary>Looked up anew each time he is lifted; the desktop may take a moment to answer.</summary>
    async void FindIcons()
    {
        if (isFindingIcons) return;
        isFindingIcons = true;
        try
        {
            icons = await Task.Run(() => Looker.Desktop());
            toy.Hurdles = Hurdles();
        }
        catch (Exception e) { Note(e); }
        isFindingIcons = false;
    }

    /// <summary>
    /// What stands in his way: icons on the desktop no window covers, and what
    /// is at the bottom of the Claude window.
    /// </summary>
    List<Toy.Hurdle> Hurdles()
    {
        var boxes = Native.Windows(OwnId);
        return icons.Where(one => !boxes.Any(box => box.Contains((int)((one.Left + one.Right) / 2), (int)((one.Top + one.Bottom) / 2))))
            .Concat(sight == null ? new List<global::Control>() : sight.Low).Select(one => new Toy.Hurdle
            {
                Left = (home.X - one.Left) / Unit, Right = (home.X - one.Right) / Unit,
                Top = (home.Y - one.Top) / Unit, Bottom = (home.Y - one.Bottom) / Unit,
            }).ToList();
    }

    Rectangle PartOf(Screen one) { return Windowsill.OpenPart(one.Bounds, one.WorkingArea, boxes); }

    Toy.Limits LimitsOf(Rectangle area)
    {
        var tall = UsedNow == null ? Toy.Height : (14 + Scene.BatteryHeight) * Pixel;
        return new Toy.Limits
        {
            Left = (home.X - area.Left) / Unit - Toy.Width, Right = (home.X - area.Right) / Unit,
            Up = (home.Y - area.Top) / Unit - tall, Down = (home.Y - area.Bottom) / Unit,
        };
    }

    void LetGo()
    {
        if (!toy.IsGrabbed) return;
        toy.Ledges = Ledges();
        toy.Hurdles = Hurdles();
        toy.Release(Pointer(), mood, !Native.HasAnimation(), Now);
        brain.Wake(Now);
        ShowAll();
    }

    /// <summary>The tops of all windows, as far as nothing in front hides them.</summary>
    List<Toy.Ledge> Ledges()
    {
        return Windowsill.Tops(Native.Windows(OwnId)).Select(one => new Toy.Ledge
        {
            Left = (home.X - one.Left) / Unit, Right = (home.X - one.Right) / Unit, Y = (home.Y - one.Top) / Unit,
        }).Concat((sight == null ? new List<global::Control>() : sight.Side).Select(one => new Toy.Ledge
        {
            Left = (home.X - one.Left) / Unit, Right = (home.X - one.Right) / Unit, Y = (home.Y - one.Top) / Unit,
        })).ToList();
    }

    /// <summary>The quick clock. He falls, walks and plays by it.</summary>
    void Hurry()
    {
        // A stutter of the computer must not throw him through the floor.
        var passed = Math.Min(0.1, Math.Max(0, Now - movedAt));
        movedAt = Now;
        if (toy.IsGrabbed) Drag();
        var wasMoving = toy.IsMoving;
        if (wasMoving)
        {
            toy.Move(passed, playRoom);
            if (toy.Score != null)
            {
                var score = toy.Score.Value;
                toy.Score = null;
                var isBest = score > progress.Best;
                if (isBest) { progress.Best = score; Keep(); }
                Speak(score + (isBest ? Local.Of("! New record!", "! Neuer Rekord!") : Local.Of("! Best: ", "! Rekord: ") + progress.Best));
            }
        }
        // Without animations the pet waits at home for him.
        var isLed = extras.Pet > 0 && Native.HasAnimation() && leash.IsMoving(toy);
        if (isLed) leash.Move(passed, toy);
        if (wasMoving || isLed) ShowAll();
        Point();
    }

    // What he shows.

    /// <summary>How much of the limit is used in percent, as far as it is known.</summary>
    int? UsedNow
    {
        get
        {
            return IsHoursUp ? fiveHours : LastUsed;
        }
    }

    bool IsToldUsed { get { return told != null && told.Used != null && told.IsFresh(Clock); } }
    int? LastUsed { get { return IsToldUsed ? told.Used : sight != null && sight.IsSpent ? 100 : IsUsageFresh ? usage : null; } }
    string LastLimit { get { return IsToldUsed ? told.Limit : IsUsageFresh ? limit : ""; } }
    bool IsHoursUp { get { return (IsToldUsed || sight == null || !sight.IsSpent) && Told.IsHours(LastUsed, LastLimit, fiveHours); } }

    bool IsUsageFresh { get { return usage != null && Now - usageAt < UsageFor; } }
    string LimitNow { get { return IsHoursUp ? "5H" : LastLimit; } }

    bool IsBatteryUp { get { return UsedNow != null && (toy.IsHeld || (toy.Now == Toy.Phase.Home && toy.Ball == null && batteryUntil > Now)); } }

    void ShowAll()
    {
        var size = new Size(Wide * Dot, High * Dot);
        Stand(true, new Rectangle(
            (int)Math.Round(home.X - toy.Dx * Unit) - size.Width, (int)Math.Round(home.Y - toy.Dy * Unit) - size.Height, size.Width, size.Height));
        Invalidate();
        if (!quick.Enabled) { movedAt = Now; quick.Start(); }

        yard.Stand(extras.Yard.Count > 0, new Rectangle(home.X - (Scene.Width + 24) * Dot, home.Y - Scene.Height * Dot, 24 * Dot, Scene.Height * Dot));
        if (yard.Visible) yard.Invalidate();

        var isLeading = extras.Pet > 0;
        if (!isLeading) leash.Settle();
        var wasLeading = lead.Visible;
        lead.Stand(isLeading, new Rectangle((int)Math.Round(home.X - leash.At.X * Unit) - Leash.ToLeft * Dot, (int)Math.Round(home.Y - leash.At.Y * Unit) - Leash.ToTop * Dot, Leash.Side * Dot, Leash.Side * Dot));
        if (isLeading) lead.Invalidate();
        // Behind him, so that the leash comes from under him.
        if (isLeading && !wasLeading) Native.KeepOnTop(Handle);

        var beside = Scene.Width + extras.Yard.Count * 8;
        helpers.See(told != null && told.IsFresh(Clock) ? told.Helpers : new List<Told.Helper>(), (int)((playRoom + Toy.Width - beside * Pixel - 24) / 48), tick);
        crew.Stand(helpers.All.Count > 0 || helpers.Extra > 0, new Rectangle(home.X - (beside + CrewWide) * Dot, home.Y - 14 * Dot, CrewWide * Dot, 14 * Dot));
        if (crew.Visible) crew.Invalidate();

        var game = toy.Ball;
        ball.Stand(game != null && game.Now != Toy.Game.Phase.Over, game == null ? Rectangle.Empty
            : new Rectangle((int)Math.Round(home.X - game.At.X * Unit - 2.5 * Dot), (int)Math.Round(home.Y - game.At.Y * Unit - 2.5 * Dot), 5 * Dot, 5 * Dot));
        if (ball.Visible) ball.Invalidate();
    }

    /// <summary>What he builds he starts from the beginning.</summary>
    int BeatOf(Mood pose)
    {
        return !Native.HasAnimation() ? 0 : Scene.Outside.Contains(pose) ? tick - moodFrom + (brain.IsPosing ? 0 : Scene.BuiltAt) : tick;
    }

    void DrawAll(Graphics to)
    {
        var pose = toy.PoseOver(mood);
        int left = (Wide - Scene.Width) * Dot, top = (High - Scene.Height) * Dot, beat = BeatOf(pose);
        var isUp = IsBatteryUp;
        var isPlaying = toy.Ball != null;
        if (!isPlaying) PaintBig(to, Scene.Weather(pose, beat, extras.Season), left, top, Dot);
        // Worn out he has a small battery of his own, which gives way.
        var him = Scene.Blocks(pose, beat, toy.Beat, toy.IsWalkingLeft).Where(one => pose != Mood.Spent || !isUp || one.Y + one.H > 7).ToList();
        if (toy.Flying == Flight.Chute) PaintBig(to, Scene.Chute(beat), left, top, Dot);
        if (toy.Flying == Flight.Jet) PaintBig(to, Scene.Jetpack(him, beat), left, top, Dot);
        if (toy.Flying == Flight.Wings) PaintBig(to, Scene.Wings(him, beat), left, top, Dot);
        PaintFine(to, costume.Dress(him, beat), left, top, Dot);
        if (!isPlaying)
        {
            // As he dances he wears them anyway; they would hide his arms held up.
            if (extras.HasMusic && pose != Mood.Dance && pose != Mood.Wave && pose != Mood.Cheer) PaintBig(to, Scene.Headphones(him), left, top, Dot);
            PaintBig(to, Scene.Adorn(pose, beat, extras), left, top, Dot);
        }
        else PaintBig(to, Scene.Written(toy.Ball.Score.ToString(), Scene.White), left, top, Dot);
        if (toy.CookieAt != null)
        {
            // Whole, however far it is pulled.
            int width = Wide * Dot, height = High * Dot;
            var x = width - (int)Math.Round((toy.CookieAt.Value.X + 12) * Unit);
            var y = height - (int)Math.Round((toy.CookieAt.Value.Y + 10) * Unit);
            PaintBig(to, Scene.Cookie(0, 0), Math.Max(0, Math.Min(width - 6 * Dot, x)), Math.Max(0, Math.Min(height - 5 * Dot, y)), Dot);
        }
        else if (toy.IsOffering(mood)) PaintBig(to, Scene.Cookie(0, beat / 4 % 2), left, top, Dot);
        if (isUp) PaintBig(to, Scene.BatteryOf(UsedNow.Value, LimitNow), left, top + (Scene.Height - (toy.IsHeld ? 14 : 20) - Scene.BatteryHeight) * Dot, Dot);
        else if (toy.Now == Toy.Phase.Home && !isPlaying) DrawSpeech(to);
    }

    /// <summary>Room for the helpers in a row and their number, in his pixels.</summary>
    const int CrewWide = 63;

    /// <summary>The helpers' small Clawds, the first at the right. He at half his size.</summary>
    void DrawCrew(Graphics to)
    {
        var isStill = !Native.HasAnimation();
        foreach (var one in helpers.All)
        {
            var size = Crew.SizeOf(one.Value, tick, isStill) * Dot / 4;
            if (size <= 0) continue;
            // Each taps in his own time, and grows from the ground up.
            int beat = isStill ? 0 : tick + one.Key * 3, middle = (CrewWide - one.Key * 12 - 7) * Dot, ground = 14 * Dot;
            foreach (var it in costume.Dress(Scene.Blocks(one.Value.Mood, beat), beat))
            {
                int left = middle + (int)Math.Floor((it.X - 28) * size), top = ground + (int)Math.Floor((it.Y - 44) * size);
                int right = middle + (int)Math.Floor((it.X + it.W - 28) * size), bottom = ground + (int)Math.Floor((it.Y + it.H - 44) * size);
                using (var brush = new SolidBrush(Color.FromArgb(255, Color.FromArgb(it.Color)))) to.FillRectangle(brush, left, top, right - left, bottom - top);
            }
        }
        if (helpers.Extra > 0) Written(to, "+" + helpers.Extra, (size, all) => (CrewWide - helpers.All.Count * 12 - 1) * Dot - size.Width, 14 * Dot);
    }

    /// <summary>A picture of him as he is right now. It shows him alone, nothing of the screen.</summary>
    void TakePhoto()
    {
        var isDone = Try(() =>
        {
            using (var image = new Bitmap(1080, 1080, PixelFormat.Format24bppRgb))
            {
                using (var to = Graphics.FromImage(image)) DrawPhoto(to);
                Native.KeepPhoto(image, "Clawd " + DateTime.Now.ToString("yyyy-MM-dd HH.mm.ss", CultureInfo.InvariantCulture) + ".png");
            }
        });
        if (isDone) brain.React(Mood.Cheer, 2, Now);
        Speak(isDone ? Local.Of("Saved in Pictures\\Clawd!", "Liegt in Bilder\\Clawd!") : Local.Of("That did not work", "Das hat nicht geklappt"));
    }

    void DrawPhoto(Graphics to)
    {
        const int dot = 30, side = 1080, ground = 810;
        Action<int, int, int, int, int> fill = (color, x, y, width, height) =>
        {
            using (var brush = new SolidBrush(Color.FromArgb(255, Color.FromArgb(color)))) to.FillRectangle(brush, x, y, width, height);
        };
        int[] papers = { 0x2f3e64, 0x5b3a6e, 0x23605a, 0x8a3f3a, 0x3c4a2f }, dots = { 0x405071, 0x684a79, 0x366d67, 0x944f4b, 0x4c5940 };
        var paper = progress.Level % papers.Length;
        fill(papers[paper], 0, 0, side, side);
        for (var x = 30; x < side; x += 72) for (var y = 30; y < side; y += 72) fill(dots[paper], x, y, 12, 12);
        // What he stands on: the message box.
        fill(0xf7f3ec, 110, ground, side - 220, 140);
        int left = (side - Scene.Width * dot) / 2, top = ground - Scene.Height * dot, beat = BeatOf(mood);
        PaintBig(to, Scene.Weather(mood, beat, extras.Season), left, top, dot);
        var him = Scene.Blocks(mood, beat);
        PaintFine(to, costume.Dress(him, beat), left, top, dot);
        if (extras.HasMusic && mood != Mood.Dance && mood != Mood.Wave && mood != Mood.Cheer) PaintBig(to, Scene.Headphones(him), left, top, dot);
        PaintBig(to, Scene.Adorn(mood, beat, extras), left, top, dot);
        using (var font = new Font(SystemFonts.MessageBoxFont.FontFamily, 46, FontStyle.Regular, GraphicsUnit.Pixel))
            TextRenderer.DrawText(to, "Clawd · Level " + progress.Level, font, new Rectangle(150, ground, 700, 140), Color.FromArgb(107, 100, 89), Color.FromArgb(247, 243, 236),
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix);
    }

    void DrawSpeech(Graphics to)
    {
        if (speech.Length > 0 && sayUntil == 0) sayUntil = Now + SayFor;
        if (Now > sayUntil) speech = "";
        var words = speech.Length > 0 ? speech : told != null && told.IsFresh(Clock) ? told.Words : "";
        if (words.Length == 0) return;
        // Over his middle, or as far to the right as it goes.
        Written(to, words, (size, all) => Math.Min(all - Scene.Width * Dot / 2 - size.Width / 2, all - size.Width), (High - Scene.Height - 1) * Dot);
    }

    /// <summary>A line in its dark box that stands on that height.</summary>
    void Written(Graphics to, string text, Func<Size, int, int> leftOf, int bottom)
    {
        using (var font = new Font(SystemFonts.MessageBoxFont.FontFamily, (float)(12 * Unit), FontStyle.Regular, GraphicsUnit.Pixel))
        using (var back = new SolidBrush(Color.FromArgb(26, 26, 26)))
        {
            var size = TextRenderer.MeasureText(to, text, font);
            var all = Wide * Dot;
            var whole = new Size(Math.Min(all, size.Width + 2 * Dot), size.Height + Dot);
            var box = new Rectangle(Math.Max(0, leftOf(whole, all)), bottom - whole.Height, whole.Width, whole.Height);
            to.FillRectangle(back, box);
            TextRenderer.DrawText(to, text, font, box, Color.White, Color.FromArgb(26, 26, 26),
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix);
        }
    }

    void DrawYard(Graphics to)
    {
        var beat = Native.HasAnimation() ? tick : 0;
        var all = extras.Yard;
        // His pet has a window of its own, to come along on its leash.
        for (var i = 0; i < all.Count; i++)
            if (all[i] != Thing.Pet) PaintBig(to, Scene.Standing(all[i], beat, extras.Pet, hop, mood == Mood.Asleep), (2 - i) * 8 * Dot, 0, Dot);
    }

    /// <summary>A word over his head, said as soon as he is there to say it.</summary>
    void Speak(string text) { speech = text; sayUntil = 0; }

    // What he keeps, and what it adds to him.

    void Keep() { progress.Keep(Store); DressUp(); }

    void DressUp()
    {
        extras = isPlain ? new Extras() : progress.ExtrasAt(DateTime.Now);
        extras.Level = progress.Level;
        Feature.Hide(extras, Feature.Clock());
        extras.HasMusic = ear.HasMusic;
        extras.IsBare = isBare;
        extras.Minutes = focusEnds > Clock ? (int)Math.Ceiling((focusEnds - Clock) / 60) : 0;
        if (isAlone) extras.Pet = 0;
        if (petUntil > Now) extras.Pet = Math.Max(2, extras.Pet);
        // A season or a pet to look at for a moment.
        if (told == null || !told.IsFresh(Clock)) return;
        extras.Season = told.Season ?? extras.Season;
        extras.Part = told.Part ?? extras.Part;
        extras.Pet = told.Pet ?? extras.Pet;
        extras.HasPumpkin |= told.HasPumpkin;
    }

    void Reward()
    {
        counted = brain.Done;
        var level = progress.Level;
        progress.Finish(Progress.DayOf(DateTime.Now));
        Keep();
        if (progress.Level > level && !isPlain && Feature.Play.IsOpen) brain.React(Mood.LevelUp, 5, Now);
    }

    void Unwrap()
    {
        if (!Feature.Gifts.IsOpen) return;
        var found = progress.Unwrap(Progress.DayOf(DateTime.Now));
        if (found == null) return;
        // What is new he puts on.
        if (isBare) { isBare = false; Store("isBare", "0"); }
        Keep();
        brain.React(Mood.Cheer, Brain.CheerFor, Now);
        Speak(Local.Of("In it: ", "Drin ist ") + Extras.TitleOf(found.Value) + "!");
    }

    void Ring()
    {
        if (focusEnds <= 0 || focusEnds > Clock) return;
        SetFocus(0);
        SystemSounds.Asterisk.Play();
        brain.React(Mood.Cheer, 5, Now);
        Speak(Local.Of("Time for a break!", "Zeit für eine Pause!"));
    }

    void SetFocus(double ends)
    {
        focusEnds = ends;
        Store("focusEnds", ends.ToString("0", CultureInfo.InvariantCulture));
        DressUp();
    }

    /// <summary>Beside the window's thread: the sound system may take its time.</summary>
    async void Hear()
    {
        if (isDeaf || isHearing || !Feature.Music.IsOpen) return;
        isHearing = true;
        var isOn = false;
        try { isOn = await Task.Run(() => Music.IsPlaying(Music.Programs())); }
        catch (Exception e) { Note(e); }
        isHearing = false;
        if (isDeaf) return;
        ear.Hear(isOn, Now);
        brain.Hear(ear.HasMusic, Now);
        extras.HasMusic = ear.HasMusic;
    }

    IntPtr ClaudeInFront()
    {
        uint id;
        var window = Native.GetForegroundWindow();
        if (window == IntPtr.Zero) return window;
        Native.GetWindowThreadProcessId(window, out id);
        // His own menu leaves Claude behind it in view, so he stays.
        if (id == OwnId) return Native.IsOpen(claude) ? claude : IntPtr.Zero;
        if (IsClaude(id)) return claude = lastClaude = window;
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
    void BackToClaude() { isOff = false; ToFront(); }
    void ToFront() { if (Native.IsOpen(claude)) Native.SetForegroundWindow(claude); }

    async void Look(IntPtr window, Native.Rect box, bool isBehind = false)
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
        if (isBehind)
        {
            // What cannot be read behind another window says nothing.
            if (found == null || found.Page == null || !peek.IsBehind) return;
            if (!peek.Believes(!found.IsWorking && !found.IsAsking && !found.IsCompacting, brain.IsBusy)) return;
            sight = found;
            ReadLimit(found, true);
            brain.See(found, Now, IsTold(found));
            return;
        }
        lookMs = (Now - start) * 1000;
        place.See(found == null ? null : found.Page, HasMod(), found != null && found.IsAway, Now);
        Remember(found);
        if (found == null)
        {
            if (place.IsLost(Now, 3)) sight = null;
            return;
        }
        sight = found;
        ReadLimit(found, peek.IsBehind);
        var isTold = IsTold(found);
        brain.See(found, Now, isTold);
        if (isTold) footing.See(found.HasCorner, told != null && told.IsAsking, Now);
        else if (found.HasCorner && Words.IsCode(found.Page)) footing.See(true, false, Now);
        // Moved while it was read: the corner belongs to neither place.
        Native.Rect after;
        if (!Native.GetFrame(window, out after) || !after.Equals(box)) return;
        // A question hides the box for a while; he comes back to the same place.
        if (!found.HasCorner && isTold) return;
        cornerFor = found.HasCorner ? new Size(box.Width, box.Height) : Size.Empty;
        corner = new Point((int)found.CornerX - box.Left, (int)found.CornerY - box.Top);
        boxLeft = (int)found.BoxLeft - box.Left;
    }

    /// <summary>Whether the mod of that session has given him over, and tells of it.</summary>
    bool IsTold(Sight found)
    {
        var session = Words.SessionOf(found.Page);
        var it = ToldOf(session);
        return it != null && it.IsHis;
    }

    void ReadLimit(Sight found, bool isBehind)
    {
        if (Math.Abs(Now - fiveHoursAt) > 5) { fiveHours = Told.HoursIn(CodeFolder, Clock); fiveHoursAt = Now; }
        if (found.Used != null) { usage = found.Used; limit = found.Limit; usageAt = Now; }
        var used = found.IsSpent ? 100 : found.Used;
        var news = used == null ? null : meter.Read(used.Value, Now);
        if (news == null) return;
        if (isBehind) LookIn(news.Value);
        else if (place.IsOurs(Now)) Speak(news.Value.TextOf());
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
            Local.Of("Code mod installed: ", "Code-Mod installiert: ") + Local.YesNo(HasMod()) + Local.Of(", hands him over: ", ", gibt ihn ab: ") + Local.YesNo(told != null && told.IsHis) + Local.Of(", figure allowed now: ", ", Figur gerade erlaubt: ") + Local.YesNo(IsHere),
            Local.Of("Recent: ", "Zuletzt: ") + string.Join(" > ", visited),
            Local.Of("Search: ", "Suche: ") + looker.LastSearch,
            Local.Of("Touched: ", "Angefasst: ") + presses + Local.Of(", lifted: ", ", hochgehoben: ") + drags
                + Local.Of(", usage read: ", ", Nutzung gelesen: ") + Local.YesNo(usage != null) + Local.Of(", music: ", ", Musik: ") + Local.YesNo(ear.HasMusic),
            Local.Of("Usage button: ", "Nutzungs-Knopf: ") + looker.LastUsage,
            Local.Of("Last error: ", "Letzter Fehler: ") + looker.LastError + Local.Of(", in the program: ", ", im Programm: ") + lastTrouble,
            Local.Of("Time: ", "Dauer: ") + (int)lookMs + Local.Of(" ms, scale: ", " ms, Skalierung: ") + scale,
        });
    }

    int Scaled(double value) { return (int)Math.Round(value * scale); }

    int Dot { get { return Math.Max(2, Scaled(Pixel)); } }

    static Icon DrawIcon()
    {
        using (var image = new Bitmap(32, 32))
        {
            using (var to = Graphics.FromImage(image)) PaintBig(to, Scene.Blocks(Mood.Idle, 0), 2, 0, 1);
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
        FillPlay((ToolStripMenuItem)menu.Add(Local.Of("Play", "Spielen")));
        if (Feature.Play.IsOpen)
        {
            var times = (ToolStripMenuItem)menu.Add(Local.Of("Study together", "Zusammen lernen"));
            foreach (var minutes in new[] { 15, 25, 45, 60 })
                Add(times, minutes + Local.Of(" minutes", " Minuten"), () => SetFocus(Clock + minutes * 60));
            if (focusEnds > Clock) Add(times, Local.Of("Stop", "Beenden"), () => SetFocus(0));
        }
        var costumes = (ToolStripMenuItem)menu.Add(Local.Of("Costume", "Kostüm"));
        var colors = Feature.Play.IsOpen ? (ToolStripMenuItem)menu.Add(Local.Of("Color", "Farbe")) : null;
        foreach (var one in colors == null ? Costume.InTurn : Costume.InTurn.Concat(Costume.Paints))
        {
            var isOpen = one.IsOpen(Feature.Clock());
            var row = Add(one.Paint == null ? costumes : colors, !isOpen ? RiddleOf(one) : one.Needs <= progress.Level ? TitleOf(one)
                : TitleOf(one) + Local.Of(" (from level ", " (ab Level ") + one.Needs + ")", () => Wear(one));
            row.Checked = one == costume;
            row.Enabled = isOpen && one.Needs <= progress.Level;
        }
        if (Feature.Play.IsOpen) Grey(Standing());
        if (Feature.Hours.IsOpen) Grey(hours.Text);
        if (Feature.Throwing.IsOpen)
        {
            var flights = (ToolStripMenuItem)menu.Add(Local.Of("Flying", "Fliegen"));
            foreach (var one in Flights.All.Where(it => Flights.Comes(it).IsOpen))
            {
                var isOpen = Flights.Needs(one) <= progress.Level;
                var row = Add(flights, Flights.Title(one) + (isOpen ? "" : Local.Of(" (from level ", " (ab Level ") + Flights.Needs(one) + ")"), () => Store("flight", flight = ((int)one).ToString()));
                row.Checked = one == toy.Flight;
                row.Enabled = isOpen;
            }
        }
        if (Feature.Gifts.IsOpen)
        {
            var hat = (ToolStripMenuItem)menu.Add(Local.Of("Wear hat and present", "Mütze und Geschenk tragen"), null, (s, e) => Turn(ref isBare, "isBare"));
            hat.Checked = !isBare && !isPlain;
            hat.Enabled = !isPlain;
        }
        if (Feature.Pet.IsOpen) FillPets((ToolStripMenuItem)menu.Add(Local.Of("Pet", "Haustier")));
        if (Feature.Gifts.IsOpen)
        {
            var name = Feature.Pet.IsOpen ? Local.Of("Weather, pet and hats", "Wetter, Haustier und Hüte") : Local.Of("Weather and hats", "Wetter und Hüte");
            ((ToolStripMenuItem)menu.Add(name, null, (s, e) => Turn(ref isPlain, "isPlain"))).Checked = !isPlain;
        }
        var ahead = Feature.Ahead(Feature.Clock());
        if (ahead != null) Grey(ahead);
        menu.Add(new ToolStripSeparator());
        // Only the first part of the address: the rest names the conversation.
        var page = sight == null || sight.Page == null ? "?" : Looker.First(sight.Page);
        Grey(Local.Of("Page: ", "Seite: ") + page + Local.Of(" · Message box found: ", " · Eingabefeld erkannt: ") + Local.YesNo(sight != null && sight.HasCorner));
        Grey(Local.Of("Buttons there: ", "Knöpfe dort: ") + (sight == null ? "" : Short(string.Join(", ", sight.Nearby.Take(8)), 120)));
        menu.Add(Local.Of("Copy diagnostics", "Diagnose kopieren"), null, (s, e) => CopyReport());
        menu.Add(new ToolStripSeparator());
        if (Feature.Peek.IsOpen) ((ToolStripMenuItem)menu.Add(Local.Of("Look in when Claude is done or needs me", "Reingucken, wenn Claude fertig ist oder mich braucht"), null, (s, e) => Turn(ref isSilent, "isSilent"))).Checked = !isSilent;
        ((ToolStripMenuItem)menu.Add(Local.Of("Always there, also over other programs", "Immer da, auch über anderen Programmen"), null, (s, e) => Turn(ref isAlways, "isAlways"))).Checked = isAlways;
        ((ToolStripMenuItem)menu.Add(Local.Of("Start with Windows", "Mit Windows starten"), null, (s, e) => ToggleStart())).Checked = StartsWithWindows();
        menu.Add(isUpdating ? Local.Of("Updating …", "Update läuft …") : Local.Of("Check for updates", "Nach Update suchen"), null, (s, e) => Update()).Enabled = !isUpdating;
        menu.Add(Local.Of("Quit", "Beenden"), null, (s, e) => { tray.Visible = false; Application.Exit(); });
    }

    void FillPets(ToolStripMenuItem pets)
    {
        if (progress.Pet == 0)
        {
            Add(pets, Local.Of("Comes at level 3", "Kommt mit Level 3"), () => { }).Enabled = false;
            Add(pets, Local.Of("Try one for a minute", "Eine Minute ausprobieren"), () => { petUntil = petUntil > Now ? 0 : Now + 60; DressUp(); }).Checked = petUntil > Now;
        }
        else
        {
            Add(pets, Local.Of("On the leash", "An der Leine"), () => { isPlain = false; Store("isPlain", "0"); Set(ref isAlone, "isAlone", false); }).Checked = !isAlone && !isPlain;
            Add(pets, Local.Of("Without a pet", "Ohne Haustier"), () => Set(ref isAlone, "isAlone", true)).Checked = isAlone || isPlain;
        }
    }

    void FillPlay(ToolStripMenuItem play)
    {
        if (extras.HasGift) Add(play, Local.Of("Open the present", "Geschenk öffnen"), Unwrap);
        if (Feature.Play.IsOpen)
        {
            Add(play, Local.Of("Play ball", "Ball spielen"), KickOff);
            Add(play, Local.Of("Give a cookie", "Keks geben"), toy.Feed);
        }
        if (Feature.Music.IsOpen)
        {
            Add(play, Local.Of("Dance", "Tanzen"), () => brain.Dance(Now)).Checked = brain.IsDancing(Now);
            Add(play, Local.Of("Dance to my music", "Zu meiner Musik tanzen"), () => Listens(isDeaf)).Checked = !isDeaf;
        }
        Add(play, Local.Of("Show battery", "Akku zeigen"), ShowBattery);
        if (Feature.Photo.IsOpen) Add(play, Local.Of("Take his photo", "Foto machen"), TakePhoto);
        if (Feature.Peek.IsOpen) Add(play, Local.Of("Look in from the side", "Am Rand reinschauen"), () => LookIn(News.Done, true));
        Add(play, Local.Of("Show all poses", "Alle Posen zeigen"), () => brain.Pose(Feature.Show(Feature.Clock()).ToArray()));
    }

    /// <summary>A row that does something with him, so he shows and Claude is in front again.</summary>
    ToolStripMenuItem Add(ToolStripMenuItem to, string title, Action what)
    {
        return (ToolStripMenuItem)to.DropDownItems.Add(title, null, (s, e) => { what(); BackToClaude(); });
    }

    void KickOff()
    {
        if (Native.HasAnimation()) toy.KickOff();
        else Speak(Local.Of("Animations are off in Windows", "Animationen sind in Windows aus"));
    }

    void ShowBattery()
    {
        if (UsedNow == null) Speak(Local.Of("Claude shows no usage right now", "Claude zeigt gerade keine Nutzung"));
        else batteryUntil = Now + 12;
    }

    void Listens(bool does)
    {
        Set(ref isDeaf, "isDeaf", !does);
        if (isDeaf) ear.Close();
        brain.Hear(ear.HasMusic, Now);
        extras.HasMusic = ear.HasMusic;
    }

    void Turn(ref bool what, string name)
    {
        Set(ref what, name, !what);
        ToFront();
    }

    void Set(ref bool what, string name, bool to)
    {
        what = to;
        Store(name, to ? "1" : "0");
        DressUp();
    }

    string Standing()
    {
        return "Level " + progress.Level + Local.Of(" · ", " · noch ") + (Progress.TasksFor(progress.Level + 1) - progress.Tasks)
            + Local.Of(" more to the next · Days in a row: ", " bis zum nächsten · Tage in Folge: ") + progress.Streak(Progress.DayOf(DateTime.Now));
    }

    static string TitleOf(Costume one)
    {
        return one.Id == "mathe" ? Local.Of("Math", one.Title)
            : one.Id == "mechanik" ? Local.Of("Mechanic", one.Title)
            : one.Id == "weihnachten" ? Local.Of("Santa", one.Title)
            : one.Id == "silvester" ? Local.Of("New Year", one.Title)
            : one.Id == "pirat" ? Local.Of("Pirate", one.Title)
            : one.Id == "detektiv" ? Local.Of("Detective", one.Title)
            : one.Paint != null ? Local.Of(char.ToUpperInvariant(one.Id[0]) + one.Id.Substring(1), one.Title) : one.Title;
    }

    /// <summary>Its name stays a surprise until then.</summary>
    static string RiddleOf(Costume one)
    {
        var at = one.Opening;
        return Local.Of("??? (from " + (at.Month == 12 ? "Dec " : "Jan ") + at.Day + ")", "??? (ab " + at.Day + "." + at.Month + ".)");
    }

    static string Short(string text, int most) { return text.Length <= most ? text : text.Substring(0, most) + "…"; }

    void Grey(string text) { tray.ContextMenuStrip.Items.Add(text).Enabled = false; }

    void Wear(Costume one)
    {
        before = null;
        costume = one;
        Store(CostumeName, one.Id);
    }

    Costume Wearable(Costume one) { return one.IsOpen(Feature.Clock()) && one.Needs <= progress.Level ? one : Costume.Original; }

    /// <summary>Where settings are locked it holds until he is closed.</summary>
    static void Store(string name, string value)
    {
        Try(() => { using (var key = Registry.CurrentUser.CreateSubKey(OwnKey)) key.SetValue(name, value); });
    }

    static string Stored(string name)
    {
        string stored = null;
        Try(() =>
        {
            using (var key = Registry.CurrentUser.OpenSubKey(OwnKey))
                stored = key == null ? null : key.GetValue(name) as string;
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

    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string kind, string name);

    /// <summary>The list that holds the icons on the desktop; Windows moves it between windows.</summary>
    public static IntPtr DesktopSheet()
    {
        var found = IntPtr.Zero;
        EnumWindows((one, data) =>
        {
            var view = FindWindowEx(one, IntPtr.Zero, "SHELLDLL_DefView", null);
            if (view != IntPtr.Zero) found = FindWindowEx(view, IntPtr.Zero, "SysListView32", null);
            return found == IntPtr.Zero;
        }, IntPtr.Zero);
        return found != IntPtr.Zero && IsWindowVisible(found) ? found : IntPtr.Zero;
    }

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

    [DllImport("user32.dll")] static extern bool EnumWindows(EachWindow each, IntPtr data);
    [DllImport("user32.dll", EntryPoint = "GetWindowLong")] static extern int StyleOf(IntPtr window, int which);

    /// <summary>The frames of all windows a person sees, the front one first.</summary>
    public static List<Rectangle> Windows(uint own)
    {
        var all = new List<Rectangle>();
        EnumWindows((one, data) =>
        {
            Rectangle box;
            if (IsSolid(one, own, out box)) all.Add(box);
            return true;
        }, IntPtr.Zero);
        return all;
    }

    static bool IsSolid(IntPtr one, uint own, out Rectangle frame)
    {
        uint id;
        Rect box;
        frame = Rectangle.Empty;
        if (!IsOpen(one) || IsTaskbar(one)) return false;
        GetWindowThreadProcessId(one, out id);
        var name = ClassOf(one);
        // Not his own, not the desktop, and nothing that lets clicks through or has no place of its own.
        if (id == own || name == "Progman" || name == "WorkerW" || (StyleOf(one, -20) & (0x20 | 0x80 | 0x8000000)) != 0) return false;
        if (!GetFrame(one, out box) || box.Width <= 0 || box.Height <= 40) return false;
        frame = new Rectangle(box.Left, box.Top, box.Width, box.Height);
        return true;
    }

    /// <summary>Whether no window in front of this one covers that place in it.</summary>
    public static bool IsSeen(IntPtr window, Rectangle place, uint own)
    {
        bool isThere = false, isCovered = false;
        // The front one first.
        EnumWindows((one, data) =>
        {
            Rectangle box;
            if (one == window) isThere = true;
            else isCovered = IsSolid(one, own, out box) && box.IntersectsWith(place);
            return !isThere && !isCovered;
        }, IntPtr.Zero);
        return isThere;
    }

    /// <summary>In a folder of his own among the pictures.</summary>
    public static void KeepPhoto(Bitmap image, string name)
    {
        var folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyPictures), "Clawd");
        Directory.CreateDirectory(folder);
        image.Save(Path.Combine(folder, name), ImageFormat.Png);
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

    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);

    /// <summary>Whether the main mouse button is down now, on whatever window.</summary>
    public static bool IsPressed() { return GetAsyncKeyState(SystemInformation.MouseButtonsSwapped ? 2 : 1) < 0; }

    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr window);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr window, int how);
    [DllImport("shell32.dll")] static extern int SHQueryUserNotificationState(out int state);

    [StructLayout(LayoutKind.Sequential)] struct LastInput { public uint Size, Time; }
    [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LastInput last);

    /// <summary>How long nobody has touched mouse or keyboard.</summary>
    public static double IdleSeconds()
    {
        var last = new LastInput { Size = 8 };
        return GetLastInputInfo(ref last) ? unchecked((uint)Environment.TickCount - last.Time) / 1000.0 : 0;
    }

    /// <summary>A game fills the screen, or somebody presents.</summary>
    public static bool IsPresenting()
    {
        int state;
        return SHQueryUserNotificationState(out state) == 0 && (state == 3 || state == 4);
    }

    /// <summary>In front again, also out of the taskbar.</summary>
    public static void Open(IntPtr window)
    {
        if (IsIconic(window)) ShowWindow(window, 9);
        SetForegroundWindow(window);
    }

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
