using System;
using System.Collections.Generic;
using System.Linq;

/// <summary>A control and its place, in screen pixels.</summary>
public class Control
{
    public string Name = "";
    public double Left, Top, Right, Bottom;
    public double Width { get { return Right - Left; } }
}

/// <summary>A web page in the window. A preview beside the chat is one of its own, and can be the larger one.</summary>
public sealed class WebPage : Control
{
    public Uri Address;
    bool IsContent { get { return Address != null && Address.Scheme != "file"; } }
    bool IsClaude { get { return IsContent && (Address.Host == "claude.ai" || Address.Host.EndsWith(".claude.ai")); } }
    public bool IsChat { get { return IsClaude && (Words.IsChat(Address.AbsolutePath) || Words.IsCode(Address.AbsolutePath)); } }

    bool Covers(WebPage one) { return Left <= one.Left + 2 && Top <= one.Top + 2 && Right >= one.Right - 2 && Bottom >= one.Bottom - 2; }

    /// <summary>The chat, unless another page hides all of it; without one the largest, Claude's own first.</summary>
    public static WebPage Main(IList<WebPage> pages)
    {
        var all = pages.OrderByDescending(one => one.IsClaude).ThenByDescending(one => one.IsContent)
            .ThenByDescending(one => one.Width * (one.Bottom - one.Top)).ToList();
        var chat = all.FirstOrDefault(one => one.IsChat);
        return chat == null || all[0].Covers(chat) ? all.FirstOrDefault() : chat;
    }
}

/// <summary>
/// The message box: its text field and the buttons in a row with it. A preview
/// or another panel beside the chat has fields and buttons of its own, some at
/// the same height, so only what adjoins the field counts.
/// </summary>
public sealed class Composer
{
    public Control Field;
    public List<Control> Buttons = new List<Control>();
    public double Right;
    /// <summary>The message boxes of chats opened beside this one.</summary>
    public List<Control> Side = new List<Control>();

    public static Composer Find(IEnumerable<Control> fields, IList<Control> buttons, double scale)
    {
        // Lowest first, but one with a send button of its own goes before.
        var all = fields.Where(one => one.Width > 200 * scale).OrderByDescending(one => one.Bottom)
            .Select(one => Around(one, buttons, scale)).ToList();
        var open = all.Where(one => one.Buttons.Any(button => Words.IsSend(button.Name))).ToList();
        // Of two beside each other the chat's is the left one, however low a panel's is.
        var found = open.FirstOrDefault() ?? all.FirstOrDefault();
        if (found != null) found = open.Where(one => one.Right < found.Field.Left).OrderBy(one => one.Field.Left).FirstOrDefault() ?? found;
        if (found != null)
            found.Side = open.Where(one => one != found).Select(one => new Control
            {
                Left = one.Field.Left - 10 * scale, Right = one.Right + 10 * scale,
                Top = one.Field.Top - 10 * scale, Bottom = one.Field.Bottom + 10 * scale,
            }).ToList();
        return found;
    }

    /// <summary>
    /// The box itself, of all that is around its field from the inside out: the
    /// first to reach past the buttons. Pictures and more lines make it taller.
    /// </summary>
    public Control Card(IEnumerable<Control> around, double scale)
    {
        return around.FirstOrDefault(one => one.Right > Right + 4 * scale && one.Right < Right + 40 * scale
            && one.Left <= Field.Left && one.Top <= Field.Top && one.Bottom >= Field.Bottom);
    }

    /// <summary>A mod's bar right over the box, exactly as wide. What scrolls by there is not.</summary>
    public static bool IsBar(Control one, Control card, double scale)
    {
        return Math.Abs(one.Left - card.Left) < 6 * scale && Math.Abs(one.Right - card.Right) < 6 * scale
            && one.Bottom < card.Top + 2 * scale && one.Bottom > card.Top - 20 * scale && one.Bottom - one.Top < 200 * scale;
    }

    /// <summary>What he stands on: the box, or the highest of the bars piled up on it.</summary>
    public static Control Top(Control card, IList<Control> boxes, double scale)
    {
        var top = card;
        for (Control bar; (bar = boxes.FirstOrDefault(one => one.Top < top.Top && IsBar(one, top, scale))) != null;) top = bar;
        return top;
    }

    /// <summary>In the chat's own column, not in a sidebar or a panel beside it.</summary>
    public bool IsInColumn(Control one, double scale)
    {
        return one.Right > Field.Left - 70 * scale && one.Left < Right + 70 * scale;
    }

    /// <summary>What stands at the bottom of the window to the left and right of the message box.</summary>
    public List<Control> Low(IEnumerable<Control> all, double ground, double scale)
    {
        return all.Where(one => one.Bottom > ground - 60 * scale && one.Bottom <= ground + 2 * scale
            && one.Bottom - one.Top < 80 * scale && one.Width > 20 * scale
            && (one.Right < Field.Left - 20 * scale || one.Left > Right + 60 * scale)).ToList();
    }

    static Composer Around(Control field, IEnumerable<Control> buttons, double scale)
    {
        var found = new Composer { Field = field, Right = field.Right };
        foreach (var one in buttons.OrderBy(one => one.Left))
        {
            // Level with the field, however many lines it has grown to.
            var middle = (one.Top + one.Bottom) / 2;
            if (one.Left < field.Left || middle < field.Top - 20 * scale || middle > field.Bottom + 60 * scale) continue;
            if (one.Left > found.Right + 40 * scale) break;
            found.Buttons.Add(one);
            found.Right = Math.Max(found.Right, one.Right);
        }
        return found;
    }
}
