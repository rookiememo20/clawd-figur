using System;
using System.Collections.Generic;
using System.Linq;
using System.Windows.Automation;

/// <summary>
/// Reads the names and places of controls in the Claude window through
/// Windows UI Automation, and compares its text with the app's own notices.
/// Keeps nothing and sends nothing.
/// </summary>
public sealed class Looker
{
    static readonly Condition Wanted = new OrCondition(
        Type(ControlType.Button), Type(ControlType.Edit),
        // A button that opens something can come as one of these.
        Type(ControlType.SplitButton), Type(ControlType.MenuItem), Type(ControlType.ComboBox),
        Kind("alert"), Kind("Warnung"), Kind("Benachrichtigung"));

    readonly HashSet<IntPtr> awake = new HashSet<IntPtr>();
    AutomationElement area;
    IntPtr window;
    int looks;
    bool isSpent, isCompacting, isAway, hasField;
    int? used;
    string noticesFor;

    static Condition Type(ControlType type)
    {
        return new PropertyCondition(AutomationElement.ControlTypeProperty, type);
    }

    static Condition Kind(string name)
    {
        return new PropertyCondition(
            AutomationElement.LocalizedControlTypeProperty, name, PropertyConditionFlags.IgnoreCase);
    }

    /// <summary>What the last looks came to, for a report by the person. No names of chats.</summary>
    public string LastError = "-", LastSearch = "-", LastFields = "-", LastUsage = "-";

    /// <summary>Null when the page could not be read this time.</summary>
    public Sight Look(IntPtr handle, double scale)
    {
        try
        {
            looks++;
            // Chat and Code can be pages of their own, so look again now and then.
            if (area == null || handle != window || looks % 4 == 0)
            {
                window = handle;
                area = FindArea(handle);
            }
            hasField = false;
            if (area == null) return null;
            var sight = Read(area, scale);
            hasField = sight.HasCorner;
            return sight;
        }
        catch (Exception e)
        {
            // The page changed while it was read; the next look starts afresh.
            LastError = e.GetType().Name + " 0x" + e.HResult.ToString("x8");
            area = null;
            return null;
        }
    }

    /// <summary>The chat's web page in the window; a preview and the app's own frame can be pages of their own.</summary>
    AutomationElement FindArea(IntPtr handle)
    {
        var views = Native.WebViews(handle);
        // Blind, he knocks again: the page may not have been ready before.
        if (!hasField && looks % 8 == 0) awake.Clear();
        foreach (var view in views.Concat(new[] { handle }))
            if (awake.Add(view)) Native.Wake(view);

        var shown = new Dictionary<WebPage, AutomationElement>();
        var pages = new List<string>();
        foreach (var view in views.Concat(new[] { handle }))
        {
            // The window as a whole only where its web views show nothing.
            if (view == handle && shown.Count > 0) break;
            foreach (AutomationElement one in AutomationElement.FromHandle(view)
                .FindAll(TreeScope.Subtree, Type(ControlType.Document)))
            {
                var box = one.Current.BoundingRectangle;
                var address = AddressOf(one);
                pages.Add((address == null ? "?" : address.Scheme + ":" + address.Host + "/" + First(address.AbsolutePath))
                    + " " + (box.IsEmpty ? "leer" : (int)box.Width + "x" + (int)box.Height)
                    + (one.Current.IsOffscreen ? " verdeckt" : ""));
                if (box.IsEmpty || box.Width * box.Height == 0 || one.Current.IsOffscreen) continue;
                shown.Add(new WebPage { Address = address, Left = box.Left, Top = box.Top, Right = box.Right, Bottom = box.Bottom }, one);
            }
        }
        LastSearch = views.Count + Local.Of(" views; pages: ", " Ansichten; Seiten: ") + (pages.Count == 0 ? Local.Of("none", "keine") : string.Join(", ", pages.Take(8)));
        var main = WebPage.Main(shown.Keys.ToList());
        if (main != null) LastSearch += Local.Of("; chosen: ", "; gewählt: ") + (main.Address == null ? "?" : main.Address.Host + "/" + First(main.Address.AbsolutePath));
        return main == null ? null : shown[main];
    }

    public static string First(string path) { return path.Trim('/').Split('/')[0]; }

    static Uri AddressOf(AutomationElement page)
    {
        Uri address;
        var value = page.GetCurrentPropertyValue(ValuePattern.ValueProperty) as string;
        return Uri.TryCreate(value, UriKind.Absolute, out address) ? address : null;
    }

    /// <summary>The fields in pages within this one that are no chat. By what holds them, not by place: the chat scrolls such pages under its box.</summary>
    static List<Control> Foreign(AutomationElement area)
    {
        return area.FindAll(TreeScope.Descendants, Type(ControlType.Document)).Cast<AutomationElement>()
            .Where(one => { var address = AddressOf(one); return address != null && !new WebPage { Address = address }.IsChat; })
            .SelectMany(one => one.FindAll(TreeScope.Descendants, Type(ControlType.Edit)).Cast<AutomationElement>())
            .Where(one => !one.Current.BoundingRectangle.IsEmpty)
            .Select(one => { var box = one.Current.BoundingRectangle; return new Control { Left = box.Left, Top = box.Top, Right = box.Right, Bottom = box.Bottom }; }).ToList();
    }

    static string PageOf(AutomationElement area)
    {
        var address = AddressOf(area);
        return address == null ? null : address.AbsolutePath;
    }

    Sight Read(AutomationElement area, double scale)
    {
        var sight = new Sight { Page = PageOf(area) };
        if (Bookmark.LinkOf(sight.Page) != null) sight.Title = area.Current.Name ?? "";

        var request = new CacheRequest { TreeScope = TreeScope.Element };
        request.Add(AutomationElement.NameProperty);
        request.Add(AutomationElement.ControlTypeProperty);
        request.Add(AutomationElement.BoundingRectangleProperty);
        request.Add(AutomationElement.IsOffscreenProperty);
        List<AutomationElement> whole, all;
        using (request.Activate())
        {
            whole = area.FindAll(TreeScope.Descendants, Wanted).Cast<AutomationElement>().ToList();
            all = whole
                .Where(one => !one.Cached.IsOffscreen && !one.Cached.BoundingRectangle.IsEmpty).ToList();
        }

        var buttons = new List<Control>();
        var fields = new List<Control>();
        foreach (var one in all)
        {
            var type = one.Cached.ControlType;
            if (type == ControlType.Button) buttons.Add(ControlOf(one));
            else if (type == ControlType.Edit) fields.Add(ControlOf(one));
            else if (type == ControlType.SplitButton || type == ControlType.MenuItem || type == ControlType.ComboBox) continue;
            else if (Words.IsError(!string.IsNullOrWhiteSpace(one.Cached.Name) ? one.Cached.Name : TextIn(one))) sight.HasError = true;
        }
        // Its name holds the figure even where the button itself is tucked away.
        var names = whole.Where(one => one.Cached.ControlType != ControlType.Edit).Select(one => (one.Cached.Name ?? "").Trim()).ToList();
        var ring = names.FirstOrDefault(one => Words.Used(one) != null);
        if (ring != null) { sight.Used = Words.Used(ring); sight.Limit = Words.LimitOf(ring); }
        var shapes = names.Select(Words.UsageShape).Where(one => one != null).Distinct().Take(4).ToList();
        LastUsage = shapes.Count == 0 ? "-" : string.Join(" | ", shapes);
        // A preview inside the chat's page brings fields of its own.
        var foreign = Foreign(area);
        LastFields = fields.Count + Local.Of(" fields, in previews: ", " Felder, in Vorschauen: ") + foreign.Count;
        var composer = Composer.Find(fields.Where(one => !foreign.Any(it => it.Left == one.Left && it.Top == one.Top && it.Right == one.Right && it.Bottom == one.Bottom)), buttons, scale);
        var field = composer == null ? null : composer.Field;

        // Chats in the sidebar can be named like these buttons.
        foreach (var one in buttons.Where(one => composer == null || composer.IsInColumn(one, scale)))
        {
            if (Words.IsAway(one.Name) && IsUnder(one, field, scale)) sight.IsAway = true;
            if (Words.IsStop(one.Name)) sight.IsWorking = true;
            if (one.Name.Length < 60 && Words.IsAllow(one.Name)) sight.IsAsking = true;
        }
        if (composer != null)
        {
            sight.Nearby = composer.Buttons.Select(one => one.Name).Where(name => name.Length > 0).ToList();
            if (sight.Nearby.Any(Words.IsStopNearby)) sight.IsWorking = true;
            sight.HasCorner = true;
            sight.CornerX = composer.Right + 10 * scale;
            // Under a mod's bar he would stand in it: he stands on it.
            var edit = all.First(one => one.Cached.ControlType == ControlType.Edit && one.Cached.BoundingRectangle.Left == field.Left && one.Cached.BoundingRectangle.Top == field.Top);
            var card = composer.Card(Around(edit, 12), scale);
            var ground = card == null ? null : Composer.Top(card, all.Where(one => one.Cached.ControlType == ControlType.Button)
                .Where(one => one.Cached.BoundingRectangle.Bottom < card.Top && one.Cached.BoundingRectangle.Bottom > card.Top - 200 * scale)
                .SelectMany(one => Around(one, 5)).ToList(), scale);
            sight.CornerY = card == null ? field.Top - 10 * scale : ground.Top + 2 * scale;
            sight.Side = composer.Side;
            sight.BoxLeft = field.Left - 10 * scale;
            var page = area.Current.BoundingRectangle;
            if (!page.IsEmpty) sight.Low = composer.Low(buttons, page.Bottom, scale);
        }
        // What was read on another page says nothing about this one.
        if (looks % 3 == 1 || sight.Page != noticesFor) ReadNotices(area, field, scale);
        noticesFor = sight.Page;
        sight.IsSpent = isSpent;
        sight.IsAway |= isAway;
        sight.IsCompacting = isCompacting;
        sight.Used = sight.Used ?? used;
        return sight;
    }

    /// <summary>The text marked in the program in front, where that tells it; else null.</summary>
    public static string Marked()
    {
        object found;
        var one = AutomationElement.FocusedElement;
        if (one == null || one.Current.IsPassword || !one.TryGetCurrentPattern(TextPattern.Pattern, out found)) return null;
        var parts = ((TextPattern)found).GetSelection();
        var text = parts.Length == 0 ? "" : parts[0].GetText(14000);
        return string.IsNullOrWhiteSpace(text) ? null : text;
    }

    /// <summary>Where the things on the desktop lie, not what they are.</summary>
    public static List<Control> Desktop()
    {
        var sheet = Native.DesktopSheet();
        if (sheet == IntPtr.Zero) return new List<Control>();
        var request = new CacheRequest { TreeScope = TreeScope.Element };
        request.Add(AutomationElement.BoundingRectangleProperty);
        request.Add(AutomationElement.IsOffscreenProperty);
        using (request.Activate())
            return AutomationElement.FromHandle(sheet).FindAll(TreeScope.Children, Type(ControlType.ListItem)).Cast<AutomationElement>()
                .Where(one => !one.Cached.IsOffscreen && !one.Cached.BoundingRectangle.IsEmpty).Take(300)
                .Select(one =>
                {
                    var box = one.Cached.BoundingRectangle;
                    return new Control { Left = box.Left, Top = box.Top, Right = box.Right, Bottom = box.Bottom };
                }).ToList();
    }

    static Control ControlOf(AutomationElement one)
    {
        var box = one.Cached.BoundingRectangle;
        return new Control
        {
            Name = (one.Cached.Name ?? "").Trim(),
            Left = box.Left, Top = box.Top, Right = box.Right, Bottom = box.Bottom,
        };
    }

    /// <summary>The places of what holds it, from the inside out.</summary>
    static IEnumerable<Control> Around(AutomationElement one, int steps)
    {
        for (var i = 0; i < steps; i++)
        {
            one = TreeWalker.RawViewWalker.GetParent(one);
            if (one == null) yield break;
            var all = one.Current.BoundingRectangle;
            if (!all.IsEmpty) yield return new Control { Left = all.Left, Top = all.Top, Right = all.Right, Bottom = all.Bottom };
        }
    }

    /// <summary>Right below the message box, not in a panel beside it.</summary>
    static bool IsUnder(Control box, Control field, double scale)
    {
        if (field == null) return false;
        var middle = (box.Top + box.Bottom) / 2;
        return middle > field.Bottom && middle < field.Bottom + 90 * scale
            && box.Left > field.Left - 70 * scale && box.Right < field.Right + 150 * scale;
    }

    /// <summary>Limit notices count only at the message box: in a message they are talk.</summary>
    void ReadNotices(AutomationElement area, Control field, double scale)
    {
        var request = new CacheRequest { TreeScope = TreeScope.Element };
        request.Add(AutomationElement.NameProperty);
        request.Add(AutomationElement.BoundingRectangleProperty);
        isSpent = isCompacting = isAway = false;
        used = null;
        using (request.Activate())
        {
            foreach (AutomationElement one in area.FindAll(TreeScope.Descendants, Type(ControlType.Text)))
            {
                if (one.Cached.BoundingRectangle.IsEmpty) continue;
                var box = ControlOf(one);
                var said = box.Name;
                if (said.Length == 0) continue;
                if (Words.IsCompacting(said)) isCompacting = true;
                if (Words.IsAway(said) && IsUnder(box, field, scale)) isAway = true;
                var middle = (box.Top + box.Bottom) / 2;
                var isNear = field != null && box.Right > field.Left && box.Left < field.Right
                    && middle > field.Top - 170 * scale && middle < field.Bottom + 80 * scale;
                if (!isNear) continue;
                if (Words.IsLimit(said)) isSpent = true;
                used = used ?? Words.UsedNotice(said);
            }
        }
    }

    static string TextIn(AutomationElement alert)
    {
        return string.Join(" ", alert.FindAll(TreeScope.Descendants, Type(ControlType.Text))
            .Cast<AutomationElement>().Take(10).Select(one => one.Current.Name));
    }
}
