using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;

/// <summary>What he looks in for, the most important last.</summary>
public enum News { Done, Fresh, Nearly, Spent, Failed, Asks }

public static class Newspaper
{
    public static readonly News[] All = { News.Done, News.Fresh, News.Nearly, News.Spent, News.Failed, News.Asks };

    /// <summary>The same thing must not bring him twice; a limit is told once and for all.</summary>
    public static double Again(this News one) { return one == News.Fresh || one == News.Nearly || one == News.Spent ? 1800 : 20; }

    public static Mood MoodOf(this News one)
    {
        return one == News.Failed ? Mood.Startle : one == News.Nearly || one == News.Spent ? Mood.Pant : Mood.Peek;
    }

    /// <summary>The file the mod in the Code tab leaves for it.</summary>
    public static string FileOf(this News one) { return one.ToString().ToLowerInvariant(); }

    public static string TextOf(this News one)
    {
        switch (one)
        {
            case News.Asks: return Local.Of("Claude needs you!", "Claude braucht dich!");
            case News.Failed: return Local.Of("Something went wrong!", "Da ging was schief!");
            case News.Nearly: return Local.Of("Your limit is almost used up!", "Dein Limit ist bald aufgebraucht!");
            case News.Spent: return Local.Of("Your limit is used up!", "Dein Limit ist aufgebraucht!");
            case News.Fresh: return Local.Of("Your limit is fresh again!", "Dein Limit ist wieder frisch!");
            default: return Local.Of("Claude is done!", "Claude ist fertig!");
        }
    }

    /// <summary>What came while nobody was to be disturbed, in one line; null for nothing.</summary>
    public static string Summary(IList<News> all)
    {
        int done = all.Count(one => one == News.Done), failed = all.Count(one => one == News.Failed);
        var parts = new List<string>();
        if (done > 0) parts.Add(done + Local.Of("× done", "× fertig"));
        if (failed > 0) parts.Add(failed + Local.Of("× failed", "× Fehler"));
        var limit = all.Where(one => one == News.Nearly || one == News.Spent || one == News.Fresh).Cast<News?>().LastOrDefault();
        if (limit != null) parts.Add(limit == News.Nearly ? Local.Of("limit low", "Limit knapp") : limit == News.Spent ? Local.Of("limit used up", "Limit leer") : Local.Of("limit fresh", "Limit frisch"));
        return parts.Count == 0 ? null : Local.Of("Break! ", "Pause! ") + string.Join(", ", parts);
    }
}

/// <summary>How often each thing happened up to now.</summary>
public struct Counts { public int Done, Failed, Asked; }

/// <summary>Follows how much of the limit is used and says when it is worth a word.</summary>
public sealed class Meter
{
    const int High = 80, Low = 20;
    int level;
    readonly Dictionary<News, double> told = new Dictionary<News, double>();

    /// <summary>High or used up: it is worth looking out for the new start.</summary>
    public bool IsHigh { get { return level > 0; } }

    public News? Read(int used, double now)
    {
        var before = level;
        level = used >= 100 ? 2 : used >= High ? Math.Max(1, level) : used < Low ? 0 : Math.Min(1, level);
        if (level == before) return null;
        var news = level == 2 ? News.Spent : level == 1 ? News.Nearly : News.Fresh;
        // The page shows the hours in turn with the week: not told to and fro.
        double last;
        if (told.TryGetValue(news, out last) && now - last < news.Again()) return null;
        told[news] = now;
        return news;
    }
}

public static class Windowsill
{
    /// <summary>
    /// The part of a screen he moves in: Windows keeps room for the taskbar even
    /// where a window fills the whole screen and hides it.
    /// </summary>
    public static Rectangle OpenPart(Rectangle screen, Rectangle visible, IEnumerable<Rectangle> boxes)
    {
        return boxes.Any(one => one.Contains(screen)) ? screen : visible;
    }

    /// <summary>What of the tops of these windows can be seen, the front one first.</summary>
    public static List<Rectangle> Tops(IList<Rectangle> boxes)
    {
        var all = new List<Rectangle>();
        for (var i = 0; i < boxes.Count; i++)
        {
            var box = boxes[i];
            if (box.Width <= 160) continue;
            var parts = new List<Rectangle> { new Rectangle(box.Left, box.Top, box.Width, 1) };
            foreach (var over in boxes.Take(i).Where(one => one.Top <= box.Top && one.Bottom > box.Top))
                parts = parts.SelectMany(one => over.Left >= one.Right || over.Right <= one.Left ? new[] { one } : new[]
                {
                    new Rectangle(one.Left, one.Top, over.Left - one.Left, 1), new Rectangle(over.Right, one.Top, one.Right - over.Right, 1),
                }).Where(one => one.Width > 0).ToList();
            all.AddRange(parts.Where(one => one.Width > 90));
        }
        return all;
    }
}
