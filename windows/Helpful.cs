using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Runtime.Serialization;
using System.Runtime.Serialization.Json;
using System.Text;
using System.Text.RegularExpressions;

/// <summary>How much of the week may be used today, so that it lasts until it begins anew.</summary>
public struct Share
{
    /// <summary>The day it was first seen today, how much was used by then, and whether he has told that today's part is gone.</summary>
    public int Day, Used;
    public double Ends;
    public bool HasTold;

    public void See(int used, double ends, int today)
    {
        if (Day != today || Math.Abs(Ends - ends) > 600 || used < Used) this = new Share { Day = today, Used = used, Ends = ends };
    }

    /// <summary>shortcut: counts from the first look of a day, so what was used before that is not today's.</summary>
    public int Left(int now, double dayBegan)
    {
        var days = Math.Max(1, Math.Min(7, Math.Ceiling((Ends - dayBegan) / 86400)));
        return (int)Math.Round(Used + (100 - Used) / days - now, MidpointRounding.AwayFromZero);
    }

    public string Kept { get { return Day + " " + Used + " " + Ends.ToString("0", CultureInfo.InvariantCulture) + " " + (HasTold ? 1 : 0); } }
    public static Share From(string kept)
    {
        long one = 0;
        var all = (kept ?? "").Split(' ').Where(it => long.TryParse(it, NumberStyles.None, CultureInfo.InvariantCulture, out one)).Select(it => one).ToList();
        return all.Count != 4 ? new Share() : new Share { Day = (int)all[0], Used = (int)all[1], Ends = all[2], HasTold = all[3] == 1 };
    }

    public static string TextOf(int left, double ends)
    {
        if (left <= 0) return Local.Of("Today's part of your week is used up", "Tagesportion vom Wochenlimit ist weg");
        var until = new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(ends).ToLocalTime().ToString("dddd", CultureInfo.CurrentUICulture);
        return Local.Of("Week: " + left + "% left for today, then it lasts until " + until, "Woche: heute noch " + left + " %, dann reicht sie bis " + until);
    }
}

/// <summary>All sessions of the Code tab that run now, and which of them ended unseen.</summary>
public sealed class Sessions
{
    public enum State { Asking, Done, Working, Resting }
    public sealed class One
    {
        public string Id, Folder;
        public State State;
        /// <summary>For how many minutes nothing has moved, where that is long.</summary>
        public int? Quiet;
    }
    /// <summary>No command runs longer than ten minutes.</summary>
    const double StuckAfter = 720;
    readonly HashSet<string> hasTold = new HashSet<string>();
    HashSet<string> busy = new HashSet<string>();
    readonly HashSet<string> ended = new HashSet<string>();
    public List<One> All = new List<One>();

    public void See(Dictionary<string, Told> told, string front, double now)
    {
        var here = told.Where(one => one.Value.IsFresh(now)).ToList();
        var works = new HashSet<string>(here.Where(one => one.Value.IsBusy).Select(one => one.Key));
        ended.UnionWith(busy.Except(works));
        ended.IntersectWith(here.Select(one => one.Key));
        ended.ExceptWith(works);
        if (front != null) ended.Remove(front);
        busy = works;
        All = here.Select(one => new One
        {
            Id = one.Key, Folder = one.Value.Folder,
            Quiet = one.Value.IsBusy && !one.Value.IsAsking && one.Value.Active > 0 && now - one.Value.Active >= StuckAfter ? (int)((now - one.Value.Active) / 60) : (int?)null,
            State = one.Value.IsAsking ? State.Asking : one.Value.IsBusy ? State.Working : ended.Contains(one.Key) ? State.Done : State.Resting,
        }).OrderBy(one => one.State).ThenBy(one => one.Id, StringComparer.Ordinal).ToList();
        hasTold.IntersectWith(All.Where(one => one.Quiet != null).Select(one => one.Id));
    }

    /// <summary>Once for each time a session stands still.</summary>
    public bool WantsWord()
    {
        var more = All.Where(one => one.Quiet != null && !hasTold.Contains(one.Id)).Select(one => one.Id).ToList();
        hasTold.UnionWith(more);
        return more.Count > 0;
    }

    public static string TitleOf(IEnumerable<State> all)
    {
        var names = new[] { (State.Asking, Local.Of("waiting for you", "wartet auf dich"), Local.Of("waiting for you", "warten auf dich")), (State.Done, Local.Of("done", "fertig"), Local.Of("done", "fertig")), (State.Working, Local.Of("working", "arbeitet"), Local.Of("working", "arbeiten")) };
        var parts = names.Select(name => (all.Count(one => one == name.Item1), name)).Where(one => one.Item1 > 0).Select(one => one.Item1 + " " + (one.Item1 == 1 ? one.name.Item2 : one.name.Item3)).ToList();
        return Local.Of("Code chats: ", "Code-Chats: ") + (parts.Count == 0 ? Local.Of("all quiet", "alles ruhig") : string.Join(", ", parts));
    }
    public static string TextOf(State state, int? quiet = null)
    {
        if (quiet != null) return Local.Of("nothing new for " + quiet + " min", "seit " + quiet + " min nichts Neues");
        switch (state)
        {
            case State.Asking: return Local.Of("waits for you", "wartet auf dich");
            case State.Done: return Local.Of("done", "fertig");
            case State.Working: return Local.Of("works", "arbeitet");
            default: return Local.Of("rests", "ruht");
        }
    }
}

/// <summary>What is worth asking again in the chat that is open. It is copied; the person pastes and sends it.</summary>
public enum Again { Math, Code, Sources, Move }

/// <summary>What to do with a PDF. Claude reads it, not he.</summary>
public enum Paper { Cards, Shorten, Formulas }

public static class Errands
{
    public static readonly Again[] Agains = { Again.Math, Again.Code, Again.Sources, Again.Move };
    public static readonly Paper[] Papers = { Paper.Cards, Paper.Shorten, Paper.Formulas };

    public static string TitleOf(this Again one)
    {
        switch (one)
        {
            case Again.Math: return Local.Of("Check the calculation", "Rechnung prüfen");
            case Again.Code: return Local.Of("Check the code", "Code prüfen");
            case Again.Sources: return Local.Of("Check the facts", "Fakten prüfen");
            default: return Local.Of("Move, 1: ask for a summary", "Umziehen, 1: Zusammenfassung holen");
        }
    }
    public static string DraftOf(this Again one)
    {
        switch (one)
        {
            case Again.Math: return Local.Of("Check your calculation again from the start, by another way if there is one. Watch signs, units and rounding. Say first whether the result stays, then what was wrong.", "Rechne alles noch einmal von vorn nach, wenn möglich auf einem anderen Weg. Achte auf Vorzeichen, Einheiten und Rundung. Sag zuerst, ob das Ergebnis bleibt, dann was falsch war.");
            case Again.Code: return Local.Of("Check your last change again: run it and the tests, look for cases that break it, and check what else uses the changed code. Fix what you find and say honestly what you did not test.", "Prüf deine letzte Änderung noch einmal: Führ sie und die Tests aus, such Fälle, die sie kaputt machen, und schau, was den geänderten Code noch benutzt. Behebe, was du findest, und sag ehrlich, was du nicht getestet hast.");
            case Again.Sources: return Local.Of("Check the facts in your last answer again. Name a source for each important one, mark what you are not sure of, and correct what is wrong.", "Prüf die Fakten in deiner letzten Antwort noch einmal. Nenn zu jedem wichtigen eine Quelle, markier, wo du unsicher bist, und berichtige, was falsch ist.");
            default: return Local.Of("I want to go on in a new chat. Write a summary for it that needs nothing from here: the goal, what is done, what we decided and why, what I do not want, important files and links, and the next step. Only the summary, no passwords or keys.", "Ich will in einem neuen Chat weitermachen. Schreib dafür eine Zusammenfassung, die ohne diesen Chat verständlich ist: das Ziel, was fertig ist, was wir entschieden haben und warum, was ich nicht will, wichtige Dateien und Links und der nächste Schritt. Nur die Zusammenfassung, keine Passwörter oder Schlüssel.");
        }
    }

    public static string TitleOf(this Paper one)
    {
        switch (one)
        {
            case Paper.Cards: return Local.Of("PDF: make study cards …", "PDF: Lernkarten machen …");
            case Paper.Shorten: return Local.Of("PDF: summarize …", "PDF: Zusammenfassen …");
            default: return Local.Of("PDF: collect formulas …", "PDF: Formeln sammeln …");
        }
    }
    public static string DraftOf(this Paper one)
    {
        switch (one)
        {
            case Paper.Cards: return Local.Of("Make study cards from this PDF, 30 at most, only what is in it. Write every card exactly like this, without numbers or bold type, with an empty line between two cards:\nQ: question\nA: answer", "Mach Lernkarten aus diesem PDF, höchstens 30, nur was darin steht. Schreib jede Karte genau so, ohne Nummern und ohne Fettschrift, mit einer leeren Zeile dazwischen:\nF: Frage\nA: Antwort");
            case Paper.Shorten: return Local.Of("Summarize this PDF so that I can study with it: the most important points first, then the terms with a short explanation.", "Fass dieses PDF so zusammen, dass ich damit lernen kann: zuerst die wichtigsten Punkte, dann die Begriffe mit kurzer Erklärung.");
            default: return Local.Of("Collect all formulas from this PDF: the formula, what each sign means with its unit, and when to use it.", "Sammle alle Formeln aus diesem PDF: die Formel, was jedes Zeichen bedeutet mit Einheit, und wann man sie benutzt.");
        }
    }
}

/// <summary>Once for each session that its chat has grown long: every message there costs more.</summary>
public sealed class Long
{
    const int High = 70, Low = 40;
    readonly HashSet<string> told = new HashSet<string>();

    public bool WantsWord(string id, int? context)
    {
        if (context < Low) told.Remove(id);
        return context >= High && told.Add(id);
    }
    public static string Text { get { return Local.Of("Long chat: a new one saves limit", "Langer Chat: ein neuer spart Limit"); } }
}

/// <summary>Claude's own public status page. It is asked for nothing but itself.</summary>
public static class Status
{
    public const string Page = "https://status.claude.com/api/v2/summary.json";
    public const double Again = 300;

    [DataContract] sealed class All { [DataMember(Name = "components")] public List<Part> Parts { get; set; } }
    [DataContract] sealed class Part
    {
        [DataMember(Name = "name")] public string Name { get; set; }
        [DataMember(Name = "status")] public string Status { get; set; }
    }

    /// <summary>Whether the app or Claude Code has trouble; null where the page says nothing of them.</summary>
    public static bool? HasTrouble(string text)
    {
        try
        {
            using (var from = new MemoryStream(Encoding.UTF8.GetBytes(text ?? "")))
            {
                var all = (All)new DataContractJsonSerializer(typeof(All)).ReadObject(from);
                var ours = all.Parts.Where(one => (one.Name == "claude.ai" || one.Name == "Claude Code") && one.Status != null).ToList();
                return ours.Count == 0 ? (bool?)null : ours.Any(one => one.Status.EndsWith("outage", StringComparison.Ordinal) || one.Status == "degraded_performance");
            }
        }
        catch (Exception) { return null; }
    }
    public static string TextOf(bool? hasTrouble)
    {
        return hasTrouble == null ? Local.Of("I could not look it up", "Ich konnte nicht nachsehen")
            : hasTrouble.Value ? Local.Of("Claude has trouble, it is not you", "Störung bei Claude, nicht bei dir") : Local.Of("All is well with Claude", "Bei Claude läuft alles");
    }
}

/// <summary>A question and its answer. Kept only on this computer.</summary>
public sealed class Card
{
    const int Most = 300, Longest = 600;
    const char Next = '\u001E', Between = '\u001F';
    static readonly Regex Mark = new Regex(@"^[\s>*#\-\d.)]*(?:(F|Q|Frage|Question)|A|Antwort|Answer)\s*\d*\**\s*:\s*\**\s*(.*)$");
    public string Front = "", Back = "";
    public int Known;

    /// <summary>Every "Q:" with its "A:" in a text, German or English, also with signs of a list or bold type.</summary>
    public static List<Card> Read(string text)
    {
        var all = new List<Card>();
        var isBack = false;
        foreach (var line in (text ?? "").Replace("\r", "").Split('\n'))
        {
            var found = Mark.Match(line);
            if (found.Success)
            {
                isBack = !found.Groups[1].Success;
                if (!isBack) all.Add(new Card { Front = found.Groups[2].Value });
                else if (all.Count > 0) all[all.Count - 1].Back += "\n" + found.Groups[2].Value;
            }
            else if (all.Count > 0 && !line.StartsWith("```", StringComparison.Ordinal) && !line.StartsWith("---", StringComparison.Ordinal))
            {
                if (isBack) all[all.Count - 1].Back += "\n" + line; else all[all.Count - 1].Front += "\n" + line;
            }
        }
        foreach (var one in all) { one.Front = Neat(one.Front); one.Back = Neat(one.Back); }
        return all.Where(one => one.Front.Length > 0 && one.Back.Length > 0).ToList();
    }
    static string Neat(string text)
    {
        var own = text.Trim().Replace(Next.ToString(), "").Replace(Between.ToString(), "");
        return own.Length <= Longest ? own : own.Substring(0, char.IsHighSurrogate(own[Longest - 1]) ? Longest - 1 : Longest);
    }

    /// <summary>New ones behind those there are; the same question keeps what is known of it.</summary>
    public static List<Card> Join(List<Card> old, List<Card> more)
    {
        var all = old.ToList();
        foreach (var one in more) if (all.All(it => it.Front != one.Front)) all.Add(one);
        return all.Take(Most).ToList();
    }

    public static List<Card> From(string kept)
    {
        int known = 0;
        return (kept ?? "").Split(Next).Select(one => one.Split(Between)).Where(one => one.Length == 3)
            .Select(one => new Card { Front = one[0], Back = one[1], Known = int.TryParse(one[2], out known) ? known : 0 }).ToList();
    }
    public static string Kept(IEnumerable<Card> all) { return string.Join(Next.ToString(), all.Select(one => one.Front + Between + one.Back + Between + one.Known)); }
}

/// <summary>One round through the cards: the least known first, the wrong ones again at the end.</summary>
public sealed class Round
{
    public readonly List<Card> Ahead;
    public readonly int Count;
    public int Right;

    public Round(IEnumerable<Card> all) { Ahead = all.OrderBy(one => one.Known).ToList(); Count = Ahead.Count; }

    /// <summary>The card as it is known now.</summary>
    public Card Answer(bool isKnown)
    {
        var one = Ahead[0];
        Ahead.RemoveAt(0);
        one.Known = isKnown ? one.Known + 1 : 0;
        if (isKnown) Right++; else Ahead.Add(one);
        return one;
    }
}
