using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;

/// <summary>What helps the person. Each can be switched off; those with a row of their own stand at the top of the menu or under "More".</summary>
public enum Kit { Study, Chats, Stack, Results, Checks, Dates, Cards, Marks, Resume, Voice, Waits, Forecast, Share, Long, Hang, Status, Risk, Recap, Cost }

public static class Kits
{
    public static readonly Kit[] Rows = { Kit.Study, Kit.Chats, Kit.Stack, Kit.Results, Kit.Checks, Kit.Dates, Kit.Cards, Kit.Marks, Kit.Resume, Kit.Voice };
    public static readonly Kit[] Words = { Kit.Waits, Kit.Forecast, Kit.Share, Kit.Long, Kit.Hang, Kit.Status, Kit.Risk, Kit.Recap, Kit.Cost };
    /// <summary>What the mod in the Code tab does, and has to be told when it is off.</summary>
    public static readonly Kit[] Modded = { Kit.Voice, Kit.Risk, Kit.Recap, Kit.Cost };
    public static readonly Kit[] First = { Kit.Study, Kit.Chats, Kit.Stack, Kit.Results, Kit.Checks };
    public static readonly Kit[] Learning = { Kit.Study, Kit.Dates, Kit.Cards, Kit.Marks, Kit.Voice }, Coding = { Kit.Chats, Kit.Stack, Kit.Results, Kit.Checks, Kit.Resume };

    public static string TitleOf(this Kit one)
    {
        switch (one)
        {
            case Kit.Study: return Local.Of("Study together", "Zusammen lernen");
            case Kit.Chats: return Local.Of("All Code chats", "Alle Code-Chats");
            case Kit.Stack: return Local.Of("Task stack", "Aufgaben-Stapel");
            case Kit.Results: return Local.Of("Open a result", "Ergebnis öffnen");
            case Kit.Checks: return Local.Of("Check and move", "Prüfen und umziehen");
            case Kit.Dates: return Local.Of("Due dates", "Abgaben");
            case Kit.Cards: return Local.Of("PDF and study cards", "PDF und Lernkarten");
            case Kit.Marks: return Local.Of("Bookmarks", "Lesezeichen");
            case Kit.Resume: return Local.Of("Go on where I was", "Weitermachen");
            case Kit.Voice: return Local.Of("Read aloud", "Vorlesen");
            case Kit.Risk: return Local.Of("Before Claude deletes or sends something out (Code)", "Bevor Claude etwas löscht oder hochlädt (Code)");
            case Kit.Recap: return Local.Of("Time, files and tests of a task (Code)", "Dauer, Dateien und Tests einer Aufgabe (Code)");
            case Kit.Cost: return Local.Of("What a task took of the limit (Code)", "Was eine Aufgabe vom Limit gekostet hat (Code)");
            case Kit.Waits: return Local.Of("How long an answer may take", "Wartezeit einer Antwort");
            case Kit.Forecast: return Local.Of("When the 5 hours will be used up", "Wann die 5 Stunden leer sind");
            case Kit.Share: return Local.Of("Today's part of the week", "Tagesportion der Woche");
            case Kit.Long: return Local.Of("A chat has grown long", "Chat ist zu lang");
            case Kit.Hang: return Local.Of("A Code chat may be stuck", "Code-Chat hängt vielleicht");
            default: return Local.Of("Trouble at Claude after an error", "Störung bei Claude nach einem Fehler");
        }
    }

    /// <summary>A list as it is kept; null where none was.</summary>
    public static List<Kit> From(string kept)
    {
        var one = Kit.Study;
        return kept == null ? null : kept.Split(' ').Where(it => Enum.TryParse(it, out one) && Enum.IsDefined(typeof(Kit), one)).Select(it => (Kit)Enum.Parse(typeof(Kit), it)).ToList();
    }
    public static string Kept(IEnumerable<Kit> all) { return string.Join(" ", all); }
    public static List<Kit> Turned(IEnumerable<Kit> all, Kit one) { return all.Contains(one) ? all.Where(it => it != one).ToList() : all.Concat(new[] { one }).ToList(); }
}

/// <summary>Tasks written down while Claude works. Kept only on this computer.</summary>
public static class Stack
{
    const int Most = 30, Longest = 4000;
    const char Next = '\u001E';

    public static List<string> From(string kept) { return (kept ?? "").Split(Next).Where(one => one.Length > 0).ToList(); }
    public static string Kept(IEnumerable<string> all) { return string.Join(Next.ToString(), all); }

    /// <summary>Null where there is nothing to add, or no room for it.</summary>
    public static List<string> With(List<string> old, string text, bool isFirst = false)
    {
        var own = (text ?? "").Replace(Next.ToString(), "").Trim();
        if (own.Length > Longest) own = own.Substring(0, char.IsHighSurrogate(own[Longest - 1]) ? Longest - 1 : Longest);
        if (own.Length == 0 || old.Count >= Most || old.Contains(own)) return null;
        return (isFirst ? new[] { own }.Concat(old) : old.Concat(new[] { own })).ToList();
    }
    public static string Short(string text, int most = 40)
    {
        var line = string.Join(" ", (text ?? "").Split((char[])null, StringSplitOptions.RemoveEmptyEntries));
        return line.Length > most ? line.Substring(0, char.IsHighSurrogate(line[most - 1]) ? most - 1 : most) + "…" : line;
    }
}

/// <summary>An exam or a paper to hand in, and its day. Kept only on this computer.</summary>
public sealed class Due
{
    const int Most = 30;
    public int Day;
    public string Name = "";

    /// <summary>What is over is gone.</summary>
    public static List<Due> From(string kept, int today)
    {
        var day = 0;
        return (kept ?? "").Split('\n').Select(one => one.Split(new[] { '\t' }, 2)).Where(one => one.Length == 2 && int.TryParse(one[0], NumberStyles.None, CultureInfo.InvariantCulture, out day))
            .Select(one => new Due { Day = int.Parse(one[0], CultureInfo.InvariantCulture), Name = one[1] }).Where(one => one.Day >= today).OrderBy(one => one.Day).ThenBy(one => one.Name, StringComparer.Ordinal).ToList();
    }
    public static string Kept(IEnumerable<Due> all) { return string.Join("\n", all.Take(Most).Select(one => one.Day + "\t" + one.Name)); }

    public string TextOn(int today)
    {
        switch (Day - today)
        {
            case 0: return Local.Of(Name + ": today", Name + ": heute");
            case 1: return Local.Of(Name + ": tomorrow", Name + ": morgen");
            default: return Local.Of(Name + ": " + (Day - today) + " days left", Name + ": noch " + (Day - today) + " Tage");
        }
    }
}

/// <summary>A file Claude made in the Code tab.</summary>
public static class Result
{
    /// <summary>What only shows something. Anything else could run, so its folder is opened instead.</summary>
    static readonly HashSet<string> Shown = new HashSet<string>((".pdf .png .jpg .jpeg .gif .webp .heic .svg .html .htm .txt .md .csv .rtf .docx .xlsx .pptx .mp4 .mov .mp3 .wav").Split(' '), StringComparer.OrdinalIgnoreCase);

    public static bool IsShown(string path) { return Shown.Contains(End(path)); }
    static string End(string path) { try { return Path.GetExtension(path); } catch (ArgumentException) { return ""; } }

    /// <summary>On a drive of this computer: another one is never asked for a file, it would be told who asks.</summary>
    public static bool IsWhole(string path) { return path != null && path.Length > 3 && char.IsLetter(path[0]) && path[1] == ':' && (path[2] == '\\' || path[2] == '/') && path.IndexOf('"') < 0; }
    public static Func<string, bool> IsThere = path => IsWhole(path) && File.Exists(path);

    /// <summary>What to hold out after a turn.</summary>
    public static string BestOf(Told told) { return told.Files.Take(told.Made).FirstOrDefault(one => IsShown(one) && IsThere(one)); }
    /// <summary>The newest sessions first.</summary>
    public static List<string> AllOf(IEnumerable<Told> told) { return told.OrderByDescending(one => one.At).SelectMany(one => one.Files).Distinct().Where(one => IsThere(one)).Take(10).ToList(); }
    public static string NameOf(string path) { return path.Split('\\', '/').Last(); }
}
