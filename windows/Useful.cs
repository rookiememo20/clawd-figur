using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.RegularExpressions;

/// <summary>How long Claude's last answers took, to say how long this one may still take.</summary>
public static class Waits
{
    const int Most = 60, Needed = 5;

    /// <summary>Of the answers that took longer than this one until now, the middle one.</summary>
    public static double? Left(IEnumerable<double> all, double passed)
    {
        var longer = all.Where(one => one > passed).OrderBy(one => one).ToList();
        return longer.Count >= Needed ? longer[longer.Count / 2] - passed : (double?)null;
    }

    public static string TextOf(double left)
    {
        var minutes = Math.Max(1, (int)Math.Round(left / 60));
        return minutes == 1 ? Local.Of("Mostly 1 more minute", "Meistens noch 1 Minute")
            : Local.Of("Mostly " + minutes + " more minutes", "Meistens noch " + minutes + " Minuten");
    }

    /// <summary>Chat and Code differ too much for one list.</summary>
    public static string Key(bool isCode) { return isCode ? "codeWaits" : "chatWaits"; }

    /// <summary>What is kept as whole seconds with blanks between.</summary>
    public static List<double> From(string kept)
    {
        double one = 0;
        return (kept ?? "").Split(' ').Where(it => double.TryParse(it, NumberStyles.None, CultureInfo.InvariantCulture, out one)).Select(it => one).ToList();
    }
    public static string With(string kept, double took)
    {
        var all = From(kept);
        all.Add(Math.Round(took));
        return string.Join(" ", all.Skip(all.Count - Most).Select(one => one.ToString("0", CultureInfo.InvariantCulture)));
    }
}

/// <summary>When the five hours are used up if it goes on like this.</summary>
public static class Forecast
{
    const double Window = 5 * 3600;

    /// <summary>
    /// Nothing where they last, or where it is too early to tell.
    /// shortcut: one even pace since the window began, use the last hour alone if that proves too calm.
    /// </summary>
    public static double? End(int used, double ends, double now)
    {
        var passed = now - (ends - Window);
        if (used < 10 || used >= 100 || passed < 900) return null;
        var at = ends - Window + passed * 100 / used;
        return at < ends ? at : (double?)null;
    }

    public static string TextOf(double end)
    {
        var time = new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(end).ToLocalTime().ToShortTimeString();
        return Local.Of("At this pace your limit ends at " + time, "Bei dem Tempo ist um " + time + " Schluss");
    }
}

/// <summary>A chat or a session of the Code tab to come back to. Kept only on this computer.</summary>
public sealed class Bookmark
{
    public string Link, Name;

    /// <summary>The app's own address for that page; null for a page it cannot open that way.</summary>
    public static string LinkOf(string page)
    {
        if (page == null) return null;
        if (Regex.IsMatch(page, @"^/chat/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\z", RegexOptions.IgnoreCase)) return "claude://claude.ai" + page;
        var session = Words.SessionOf(page);
        return session == null ? null : "claude://code/" + session;
    }

    /// <summary>The page's title without the app's name, else the day and time.</summary>
    public static string NameOf(string title, DateTime now)
    {
        var own = Plain(title);
        return own.Length == 0 ? "Chat " + now.ToString("g") : own;
    }
    public static string Plain(string title)
    {
        var own = Regex.Replace(Regex.Replace(title ?? "", @"\s*[-–|·]\s*Claude$|^Claude$", ""), @"\s+", " ").Trim();
        return own.Length > 40 ? own.Substring(0, char.IsHighSurrogate(own[39]) ? 39 : 40) + "…" : own;
    }

    public static List<Bookmark> From(string kept)
    {
        return (kept ?? "").Split('\n').Select(one => one.Split(new[] { '\t' }, 2)).Where(one => one.Length == 2)
            .Select(one => new Bookmark { Link = one[0], Name = one[1] }).ToList();
    }
    public static string Kept(IEnumerable<Bookmark> all) { return string.Join("\n", all.Select(one => one.Link + "\t" + one.Name)); }
}

/// <summary>What to do with a text marked anywhere. It opens as a draft in a new chat; the person sends it.</summary>
public enum Asking { Explain, Shorten, Translate, Improve, Own }

public static class Drafts
{
    public const string Empty = "claude://claude.ai/new?surface=chat";
    /// <summary>Windows hands on no longer address.</summary>
    const int Most = 2000;
    public static readonly Asking[] All = { Asking.Explain, Asking.Shorten, Asking.Translate, Asking.Improve, Asking.Own };

    public static string TitleOf(this Asking one)
    {
        switch (one)
        {
            case Asking.Explain: return Local.Of("Explain", "Erklären");
            case Asking.Shorten: return Local.Of("Summarize", "Zusammenfassen");
            case Asking.Translate: return Local.Of("Translate", "Übersetzen");
            case Asking.Improve: return Local.Of("Improve", "Verbessern");
            default: return Local.Of("Ask something else", "Etwas anderes fragen");
        }
    }

    public static string DraftOf(this Asking one, string text)
    {
        switch (one)
        {
            case Asking.Explain: return Local.Of("Explain this to me in simple words:", "Erklär mir das in einfachen Worten:") + "\n\n" + text;
            case Asking.Shorten: return Local.Of("Summarize this briefly:", "Fass das kurz zusammen:") + "\n\n" + text;
            case Asking.Translate: return Local.Of("Translate this into English, or into German if it is English:", "Übersetz das ins Deutsche, oder ins Englische, falls es schon Deutsch ist:") + "\n\n" + text;
            case Asking.Improve: return Local.Of("Improve this text without changing what it says:", "Verbessere diesen Text, ohne den Inhalt zu ändern:") + "\n\n" + text;
            default: return text + "\n\n" + Local.Of("My question about it: ", "Meine Frage dazu: ");
        }
    }

    /// <summary>A new chat with that draft; null where it is too long for an address.</summary>
    public static string LinkOf(string draft)
    {
        // Longer than this it is too long in any case, and escaping would not take it.
        if (draft.Length > Most) return null;
        string link;
        try { link = Empty + "&q=" + Uri.EscapeDataString(draft); }
        // Half a sign at the end of what was marked.
        catch (UriFormatException) { return null; }
        return link.Length <= Most ? link : null;
    }
}
