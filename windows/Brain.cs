using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;

/// <summary>What one look at the Claude window found.</summary>
public sealed class Sight
{
    public bool IsWorking, IsAsking, HasError, IsSpent, IsCompacting;
    /// <summary>The session runs elsewhere: on another computer or in the cloud.</summary>
    public bool IsAway;
    public string Page;
    /// <summary>The names of the buttons at the message box, to tell what was missed.</summary>
    public List<string> Nearby = new List<string>();
    /// <summary>The message box's top right corner, in screen pixels.</summary>
    public bool HasCorner;
    public double CornerX, CornerY;
}

/// <summary>
/// Whether he has a place on the page in front. In the Code tab the mod draws
/// its own figure, but only where it is installed and the session runs here.
/// An unread window could be either, so it counts as no.
/// </summary>
public sealed class Whereabouts
{
    bool isOurs;
    double? unknownSince = 0;
    double seenAt;

    public void See(string page, bool hasMod, bool isAway, double now)
    {
        if (page == null) { if (unknownSince == null) unknownSince = now; return; }
        unknownSince = null;
        seenAt = now;
        isOurs = Words.IsChat(page) || (Words.IsCode(page) && (isAway || Words.IsElsewhere(page) || !hasMod));
    }

    /// <summary>One look can fail while a page changes; that alone must not hide him.</summary>
    public bool IsOurs(double now) { return isOurs && !IsLost(now, 3); }

    /// <summary>Also when a look hangs and never comes back.</summary>
    public bool IsLost(double now, double wait)
    {
        return (unknownSince != null && now - unknownSince > wait) || now - seenAt > wait + 15;
    }
}

/// <summary>Turns what is seen in the window into a mood. No clock of its own.</summary>
public sealed class Brain
{
    public const double SleepAfter = 120, CheerFor = 3.5, ShockFor = 2.5, PoseFor = 4;
    /// <summary>The stop button can flicker between two steps of one answer.</summary>
    public const double DoneAfter = 1.5;

    Mood seen = Mood.Idle, reaction;
    bool isBusy, hasFailed, hadError, isSpent;
    double lastWork, quietSince, reactionUntil;
    double? poseUntil;
    string page;
    List<Mood> poses = new List<Mood>();

    /// <summary>False while the window cannot be read: then he only waits.</summary>
    public bool CanSee = true;

    public Brain(double now) { quietSince = now; }

    public void See(Sight sight, double now)
    {
        // Leaving a running chat for another is not the end of its answer.
        if (sight.Page != page)
        {
            if (page != null && page != "/new" && page != "/") isBusy = false;
            // Nor is an error that stood there before a new fright.
            if (page != null && page != "/new" && page != "/") hadError = sight.HasError;
            page = sight.Page;
        }
        seen = sight.IsAsking ? Mood.Wave : sight.IsCompacting ? Mood.Vacuum : sight.IsWorking ? Mood.Work : Mood.Idle;
        if (seen != Mood.Idle)
        {
            if (!isBusy) hasFailed = false;
            isBusy = true;
            lastWork = quietSince = now;
        }
        isSpent = sight.IsSpent;
        // An answer cut off by the limit is nothing to cheer.
        if (isSpent) hasFailed = true;
        if (sight.HasError && !hadError)
        {
            hasFailed = true;
            React(Mood.Shock, now + ShockFor);
            quietSince = now;
        }
        hadError = sight.HasError;
        if (isBusy && seen == Mood.Idle)
        {
            if (now - lastWork < DoneAfter) seen = Mood.Work;
            else
            {
                isBusy = false;
                quietSince = now;
                if (!hasFailed) React(Mood.Cheer, now + CheerFor);
            }
        }
    }

    void React(Mood mood, double until) { reaction = mood; reactionUntil = until; }

    public void Pose(IEnumerable<Mood> moods)
    {
        poses = moods.ToList();
        // The clock starts once he is on screen: the menu takes Claude from the front.
        poseUntil = null;
    }

    public Mood MoodAt(double now)
    {
        if (poses.Count > 0)
        {
            if (poseUntil == null) poseUntil = now + PoseFor;
            else if (now > poseUntil)
            {
                poses.RemoveAt(0);
                poseUntil = now + PoseFor;
                // Awake after the show, not straight to sleep.
                if (poses.Count == 0) quietSince = now;
            }
        }
        if (poses.Count > 0) return poses[0];
        if (seen == Mood.Wave) return Mood.Wave;
        if (now < reactionUntil) return reaction;
        if (seen == Mood.Idle && isSpent) return Mood.Spent;
        return CanSee && seen == Mood.Idle && now - quietSince > SleepAfter ? Mood.Asleep : seen;
    }
}

public static class Words
{
    static bool Matches(string pattern, string text)
    {
        return Regex.IsMatch(text ?? "", pattern, RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
    }

    /// <summary>
    /// Clear enough to count anywhere on the page. A bare "Stop" is not: previews,
    /// servers and background tasks have one too.
    /// </summary>
    public static bool IsStop(string name)
    {
        return Matches("stop (response|generating|claude)|(antwort|generierung|claude) (stoppen|anhalten|abbrechen)", name);
    }

    /// <summary>What only the message box has beside it.</summary>
    public static bool IsSend(string name)
    {
        return IsStop(name) || Matches("^(stop|stopp(en)?|anhalten)$|^(send|senden)$|^send (a )?message|^nachricht senden|^(diktieren|dictate)|sprachmodus|voice mode", name);
    }

    /// <summary>Looser, for a button that sits at the message box itself.</summary>
    public static bool IsStopNearby(string name)
    {
        return Matches(@"\b(stop|stopp|stoppen|anhalten|abbrechen)\b", name)
            && !Matches("aufnahme|diktat|record|dictat|sprach|voice", name);
    }

    public static bool IsAllow(string name)
    {
        return Matches(@"^(always allow|allow|approve|(einmal |immer )?(erlauben|zulassen)|genehmigen)\b", name);
    }

    public static bool IsError(string text)
    {
        return Matches("error|went wrong|failed|couldn.t|could not|unable|fehler|schiefgelaufen|fehlgeschlagen|konnte nicht", text);
    }

    /// <summary>The app's own notices, English and German, from their first word on.</summary>
    public static bool IsLimit(string text)
    {
        return text.Length < 250 && Matches(@"^you(.ve| have)? (hit|reached) (your (?!project|organi).{0,40}limit|a usage limit(?! recent))|^you(.re| are) out of (free|usage)|^your org(anization)? (is out of|has reached its spend)|^((usage|5-hour|24-hour|weekly|(org |organization |monthly )?(spend|usage)) )?limit reached(?!\. (this|you.re))|^out of (extra )?usage$|^du hast (dein|folgendes) (?!projekt).{0,40}limit(?! fast).{0,30} erreicht|^du hast bis .{0,40}keine kostenlosen|^(dein nutzungskontingent ist|kontingent) aufgebraucht|^das nutzungskontingent deiner|^deiner? organisation (hat (kein(e extra-| )nutzung|(ihr|das) ausgaben)|stehen keine nutz|ist das nutz)|^((nutzungs|ausgaben|(5|24)-stunden-|wöchentliches ))?limit erreicht(?!\. (dieses|du verwendest))", text);
    }

    /// <summary>The whole notice with its dots, so talk of it in a chat does not count.</summary>
    public static bool IsCompacting(string text)
    {
        return text.Length < 250 && Matches(@"^(compacting( (our|the|this))?( (conversation|session|chat))?( so we can keep chatting)?|komprimiere|wir komprimieren unsere unterhaltung, damit wir weiterchatten können|(sitzung|chat|unterhaltung) wird komprimiert) ?(…|\.\.\.)$", text);
    }

    public static bool IsCode(string page) { return Matches("^/(epitaxy|code)(/|$)", page); }

    /// <summary>For the report: the kind of session, never its id.</summary>
    public static string KindOf(string page)
    {
        var kind = Regex.Match(page, "^/(epitaxy|code)/(local|session|cse)_");
        return kind.Success ? "/" + kind.Groups[2].Value : IsCode(page) && page.Trim('/').Contains("/") ? "/andere" : "";
    }

    /// <summary>The id in the address: local_ runs on this computer, session_ and cse_ do not.</summary>
    public static bool IsElsewhere(string page) { return Matches("^/(epitaxy|code)/(session|cse)_", page); }

    /// <summary>
    /// The label under the message box that says where a session runs, for SSH
    /// and WSL, whose ids are local. Some carry a title: "Umgebung: WSL".
    /// </summary>
    public static bool IsAway(string label) { return Matches(@"^([^:]{1,30}: ?)?(remote control|cloud|ssh|wsl)\b", label); }

    public static bool IsChat(string page)
    {
        return Matches("^/(chat|new|projects?|cowork|task)(/|$)", page);
    }
}
