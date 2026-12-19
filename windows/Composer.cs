using System;
using System.Collections.Generic;
using System.Linq;

/// <summary>A control and its place, in screen pixels.</summary>
public sealed class Control
{
    public string Name = "";
    public double Left, Top, Right, Bottom;
    public double Width { get { return Right - Left; } }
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

    public static Composer Find(IEnumerable<Control> fields, IList<Control> buttons, double scale)
    {
        // Lowest first, but one with a send button of its own goes before.
        var all = fields.Where(one => one.Width > 200 * scale).OrderByDescending(one => one.Bottom)
            .Select(one => Around(one, buttons, scale)).ToList();
        return all.FirstOrDefault(one => one.Buttons.Any(button => Words.IsSend(button.Name))) ?? all.FirstOrDefault();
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
