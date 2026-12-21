using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;

/// <summary>What one look at the Claude window found.</summary>
public sealed class Sight
{
    public bool IsWorking, IsAsking, HasError, IsSpent, IsCompacting;
    /// <summary>The session runs elsewhere: on another computer or in the cloud.</summary>
    public bool IsAway;
    /// <summary>Used of the five hours in percent, where the app shows its ring.</summary>
    public int? Used;
    public string Page;
    /// <summary>The names of the buttons at the message box, to tell what was missed.</summary>
    public List<string> Nearby = new List<string>();
    /// <summary>The message box's top right corner, in screen pixels.</summary>
    public bool HasCorner;
    public double CornerX, CornerY;
    /// <summary>Where the message box begins on the left, and what stands at the bottom of the window beside it.</summary>
    public double BoxLeft;
    public List<Control> Low = new List<Control>();
    /// <summary>The message boxes of chats beside it: he can land there.</summary>
    public List<Control> Side = new List<Control>();
}

/// <summary>
/// Whether he has a place on the page in front. In the Code tab the mod draws
/// its own figure, but only where it is installed and the session runs here.
/// An unread window could be either, so it counts as no.
/// </summary>
public sealed class Whereabouts
{
    bool isOurs;
    string session;
    double? unknownSince = 0;
    double seenAt;

    public void See(string page, bool hasMod, bool isAway, double now)
    {
        if (page == null) { if (unknownSince == null) unknownSince = now; return; }
        unknownSince = null;
        seenAt = now;
        session = Words.SessionOf(page);
        isOurs = Words.IsChat(page) || (Words.IsCode(page) && (isAway || Words.IsElsewhere(page) || !hasMod));
    }

    /// <summary>One look can fail while a page changes; that alone must not hide him.</summary>
    public bool IsOurs(double now) { return isOurs && !IsLost(now, 3); }

    /// <summary>The session of the Code tab in front, where it runs here: its mod may give him over.</summary>
    public string SessionAt(double now) { return IsLost(now, 3) ? null : session; }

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
    /// <summary>In a long answer he takes breaks, of this length each.</summary>
    const double BoredAfter = 180, BreakFor = 20;
    /// <summary>Left alone he goes and builds something, for so long, and again after a while.</summary>
    const double OutsideAfter = 25, OutsideFor = 24, OutsideEvery = 180;
    /// <summary>What the season has him build; null, he stays as he is.</summary>
    public Mood? Outside;
    double restSince;
    public bool IsPosing { get { return poses.Count > 0; } }
    /// <summary>Whether he takes breaks in a long wait.</summary>
    public bool GetsBored = true;

    Mood seen = Mood.Idle, reaction;
    bool hasFailed, hadError, isSpent, hasMusic;
    bool isBusy;
    public bool IsBusy { get { return isBusy; } }
    double lastWork, quietSince, reactionUntil, busySince, danceUntil;
    double? poseUntil;
    string page;
    List<Mood> poses = new List<Mood>();

    /// <summary>What the mod in the Code tab says he does: it knows better than a look.</summary>
    public Mood? Told;

    /// <summary>False while the window cannot be read: then he only waits.</summary>
    public bool CanSee = true;

    /// <summary>Counts up with every answer that came to its end.</summary>
    public int Done { get { return counts.Done; } }
    /// <summary>The same for errors and for questions to the person.</summary>
    public Counts Counts { get { return counts; } }
    Counts counts;
    bool wasAsking;
    /// <summary>Beside the person, as long as the focus time runs.</summary>
    public bool IsStudying;

    public Brain(double now) { quietSince = restSince = now; }

    /// <summary>With music he dances while nothing else is on. Awake for a while after it.</summary>
    public void Hear(bool isOn, double now)
    {
        if (hasMusic && !isOn) quietSince = now;
        hasMusic = isOn;
    }

    public void React(Mood mood, double seconds, double now)
    {
        Show(mood, now + seconds);
        quietSince = now;
    }

    public bool IsDancing(double now) { return now < danceUntil; }
    public void Dance(double now) { danceUntil = IsDancing(now) ? 0 : now + 180; }
    /// <summary>Touched he is awake.</summary>
    public void Wake(double now) { quietSince = restSince = now; }

    /// <summary>Where the mod tells of the session, it also counts and reacts.</summary>
    public void See(Sight sight, double now, bool isTold = false)
    {
        // Leaving a running chat for another is not the end of its answer.
        if (sight.Page != page)
        {
            if (page != null && page != "/new" && page != "/") isBusy = false;
            // Nor is an error that stood there before a new fright.
            if (page != null && page != "/new" && page != "/") hadError = sight.HasError;
            page = sight.Page;
        }
        if (sight.IsAsking && !wasAsking && !isTold) counts.Asked++;
        wasAsking = sight.IsAsking;
        seen = sight.IsAsking ? Mood.Wave : sight.IsCompacting ? Mood.Vacuum : sight.IsWorking ? Mood.Work : Mood.Idle;
        if (seen != Mood.Idle)
        {
            if (!isBusy)
            {
                hasFailed = false;
                busySince = now;
            }
            isBusy = true;
            lastWork = quietSince = now;
        }
        isSpent = sight.IsSpent;
        // An answer cut off by the limit is nothing to cheer.
        if (isSpent) hasFailed = true;
        if (sight.HasError && !hadError && !isTold)
        {
            counts.Failed++;
            hasFailed = true;
            Show(Mood.Shock, now + ShockFor);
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
                if (!hasFailed && !isTold)
                {
                    Show(Mood.Cheer, now + CheerFor);
                    counts.Done++;
                }
            }
        }
    }

    void Show(Mood mood, double until) { reaction = mood; reactionUntil = until; }

    public void Pose(IEnumerable<Mood> moods)
    {
        poses = moods.ToList();
        // The clock starts once he is on screen: the menu takes Claude from the front.
        poseUntil = null;
    }

    public Mood MoodAt(double now)
    {
        var one = Plain(now);
        if (one != Mood.Idle || IsPosing || Outside == null) { restSince = now; return one; }
        var rest = (now - restSince) % OutsideEvery - OutsideAfter;
        return rest >= 0 && rest < OutsideFor ? Outside.Value : one;
    }

    Mood Plain(double now)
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
        if (Told != null)
        {
            var told = Told.Value;
            if (told == Mood.Wave) return told;
            if (now < reactionUntil) return reaction;
            // The level is counted here.
            if (told == Mood.LevelUp) return Mood.Cheer;
            if (told != Mood.Idle && told != Mood.Asleep && told != Mood.Spent) return told;
            if (IsDancing(now)) return Mood.Dance;
            if (IsStudying) return Mood.Study;
            if (told == Mood.Spent) return told;
            if (hasMusic) return Mood.Dance;
            return told == Mood.Asleep && now - quietSince > SleepAfter ? told : Mood.Idle;
        }
        if (seen == Mood.Wave) return Mood.Wave;
        if (now < reactionUntil) return reaction;
        if (seen == Mood.Vacuum) return seen;
        if (IsDancing(now)) return Mood.Dance;
        if (GetsBored && seen == Mood.Work && now - busySince > BoredAfter)
        {
            var turn = (int)((now - busySince - BoredAfter) / BreakFor) % 4;
            if (turn % 2 == 0) return turn == 0 ? Mood.Yoyo : Mood.Fish;
        }
        if (seen == Mood.Idle && IsStudying) return Mood.Study;
        if (seen == Mood.Idle && isSpent) return Mood.Spent;
        if (seen == Mood.Idle && hasMusic) return Mood.Dance;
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

    /// <summary>
    /// The plan's own figure, however the page names it: "View usage limits · 77% used",
    /// "View usage limits · Plan 77%", "Usage: 77% of 5-hour limit, …" or
    /// "Usage: Weekly · all models: 40%". A full context window is not usage.
    /// </summary>
    public static int? Used(string name)
    {
        if (name.Length > 300) return null;
        foreach (var form in new[]
        {
            @"^(?:view usage limits|nutzungslimits anzeigen) · (?:plan )?([0-9]{1,3})\s*%",
            @"^(?:(?:usage|nutzung): )?([0-9]{1,3})\s*% (?:of 5-hour limit|des 5-stunden-limits)",
            @"^(?:(?:usage|nutzung): (?!context|kontext)|(?=weekly|wöchentlich))[^%:]{1,60}: ([0-9]{1,3})\s*%",
        })
        {
            var part = Regex.Match(name, form, RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
            if (part.Success) return Percent(part.Groups[1].Value + "%");
        }
        return null;
    }

    /// <summary>For the report: a usage button's name, every word that is not the app's own blanked.</summary>
    public static string UsageShape(string name)
    {
        if (name.Length > 300 || !Matches(@"^(view usage|usage|nutzung|plan\b|context|kontext|weekly|wöchentlich|[0-9]{1,3}\s*%)", name)) return null;
        return Regex.Replace(name, @"\p{L}+", one => Matches("^(view|usage|limits?|nutzung|nutzungslimits|anzeigen|plan|context|kontext|window|kontextfenster|weekly|wöchentlich|all|alle|models|modelle|used|verwendet|of|des|hour|stunden|k|m)$", one.Value) ? one.Value : "x");
    }

    /// <summary>The notice at the message box, like "Over 90% of your 5-hour limit used".</summary>
    public static int? UsedNotice(string text)
    {
        return text.Length < 160 && Matches(@"^(over |you.ve used |über |du hast )?[0-9]{1,3}\s*% (of your 5-hour limit|deines 5-stunden-limits)\b", text)
            ? Percent(text) : null;
    }

    static int? Percent(string text)
    {
        var part = Regex.Match(text, @"[0-9]{1,3}(?=\s*%)");
        var used = part.Success ? int.Parse(part.Value) : 101;
        return used <= 100 ? used : (int?)null;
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

    /// <summary>The id of the session in front, where it runs on this computer.</summary>
    public static string SessionOf(string page)
    {
        var id = Regex.Match(page ?? "", "^/(epitaxy|code)/(local_[A-Za-z0-9_-]{8,80})(/|$)");
        return id.Success ? id.Groups[2].Value : null;
    }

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
