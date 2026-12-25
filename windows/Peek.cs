using System;
using System.Collections.Generic;
using System.IO;

/// <summary>
/// When he looks in from the side of the screen: there is news while Claude is
/// behind another window. Knows no window and no clock.
/// </summary>
public sealed class Peek
{
    public const double Slide = 0.45, Stay = 8.5;
    /// <summary>How often to look at a window behind, and for how long without work
    /// in it: a message may have been sent just before.</summary>
    public const double Every = 0.8, Again = 1.0, Eager = 15, Most = 4 * 3600;
    /// <summary>A limit used up starts anew some time: a look now and then will do.</summary>
    const double Patient = 60;
    /// <summary>How he leans in, in degrees, and how far outside his middle stays, in his own pixels.</summary>
    const double Angle = 22, Out = -5, Away = 16;
    /// <summary>The room he takes there, in quarters of his pixels.</summary>
    public const int Wide = 76, Half = 44, Head = 34;

    public double? Since { get; private set; }
    public News What { get; private set; }
    /// <summary>How Claude's answer begins, or what it asks.</summary>
    public string Words = "";
    bool isTrial;
    readonly Dictionary<News, double> last = new Dictionary<News, double>();
    double looked;
    double? behindSince;
    Counts before;
    int doubts;

    public bool IsBehind { get { return behindSince != null; } }

    /// <summary>Claude is in front: nothing to tell.</summary>
    public void Front()
    {
        if (!isTrial) Since = null;
        behindSince = null;
        doubts = 0;
    }

    /// <summary>What was done up to now was seen by the person.</summary>
    public void Behind(Counts counts, double now)
    {
        if (behindSince != null) return;
        behindSince = looked = now;
        before = counts;
    }

    public bool WantsLook(bool isBusy, double now, bool isHigh = false)
    {
        if (behindSince == null || now - behindSince >= (isBusy || isHigh ? Most : Eager)) return false;
        if (now - looked < (!isBusy && now - behindSince >= Eager ? Patient : Every)) return false;
        looked = now;
        return true;
    }

    /// <summary>The stop button can flicker between two steps, so the end has to be seen twice.</summary>
    public bool Believes(bool isIdle, bool isBusy)
    {
        doubts = isIdle && isBusy ? doubts + 1 : 0;
        // A pause between two steps is over by then.
        if (doubts == 1) looked += Again - Every;
        return doubts != 1;
    }

    /// <summary>What happened since Claude went behind, each thing once.</summary>
    public News? Hears(Counts counts)
    {
        if (!IsBehind) return null;
        var was = before;
        before = counts;
        return counts.Asked > was.Asked ? News.Asks : counts.Failed > was.Failed ? News.Failed : counts.Done > was.Done ? News.Done : (News?)null;
    }

    public void Call(News news, double now, bool asTrial = false, string words = "")
    {
        double told;
        if (!asTrial && (!IsBehind || (last.TryGetValue(news, out told) && now - told < news.Again()))) return;
        // Already there he only takes up what matters more.
        if (Since != null && news <= What) return;
        Since = Since == null ? now : now - Slide;
        What = news;
        Words = words;
        isTrial = asTrial;
        if (!asTrial) last[news] = now;
    }

    /// <summary>From 0, outside, to 1; nothing once he is gone again.</summary>
    public double? Shown(double now, bool isStill)
    {
        if (Since == null) return null;
        double t = now - Since.Value, all = Slide * 2 + Stay;
        if (t >= all)
        {
            Leave();
            return null;
        }
        var way = isStill ? 1 : Math.Min(1, Math.Max(0, Math.Min(t, all - t) / Slide));
        return 1 - (1 - way) * (1 - way);
    }

    /// <summary>
    /// He leaning in from the edge, as rows of quarters of his pixels: x below
    /// zero is on the screen, y is counted from his middle. Takes costume blocks,
    /// which are halves.
    /// </summary>
    public static List<Block> Lean(IEnumerable<Block> him, double shown)
    {
        const int wide = 80, high = 60;
        var grid = new int[wide * high];
        for (var i = 0; i < grid.Length; i++) grid[i] = -1;
        foreach (var one in him)
            for (var y = Math.Max(0, one.Y + 8); y < Math.Min(high, one.Y + one.H + 8); y++)
                for (var x = Math.Max(0, one.X + 12); x < Math.Min(wide, one.X + one.W + 12); x++) grid[y * wide + x] = one.Color;
        double turn = Angle * Math.PI / 180, c = Math.Cos(turn), s = Math.Sin(turn), middle = (Out + (1 - shown) * (Away - Out)) * 4;
        var rows = new List<Block>();
        for (var y = -64; y < 64; y++)
        {
            int from = 0, last = -1;
            for (var x = -88; x <= 0; x++)
            {
                var color = -1;
                if (x < 0)
                {
                    double dx = x + 0.5 - middle, dy = y + 0.5;
                    int u = (int)Math.Floor((dx * c - dy * s) / 2 + 28) + 12, v = (int)Math.Floor((dx * s + dy * c) / 2 + 28) + 8;
                    if (u >= 0 && u < wide && v >= 0 && v < high) color = grid[v * wide + u];
                }
                if (color == last) continue;
                if (last >= 0) rows.Add(new Block(from, y, x - from, 1, last));
                from = x;
                last = color;
            }
        }
        return rows;
    }

    public void Leave() { Since = null; isTrial = false; }

    /// <summary>In lines of at most so many signs.</summary>
    public static string Wrapped(string text, int most)
    {
        var lines = new List<string> { "" };
        foreach (var word in text.Split(new[] { ' ', '\n', '\r' }, StringSplitOptions.RemoveEmptyEntries))
            for (var rest = word; rest.Length > 0;)
            {
                var part = rest.Length > most ? rest.Substring(0, most) : rest;
                rest = rest.Substring(part.Length);
                var last = lines[lines.Count - 1];
                if (last.Length == 0) lines[lines.Count - 1] = part;
                else if (last.Length + 1 + part.Length <= most) lines[lines.Count - 1] = last + " " + part;
                else lines.Add(part);
            }
        return string.Join("\n", lines);
    }
}

/// <summary>
/// A note the mod in the Code tab leaves as there is news: its time, and under
/// it how the answer begins or what is asked. A minimized window cannot be read, this can.
/// </summary>
public sealed class Note
{
    readonly string at;
    DateTime? known;

    public Note(string path) { at = path; known = Time; }

    DateTime? Time
    {
        get
        {
            try { return File.Exists(at) ? File.GetLastWriteTimeUtc(at) : (DateTime?)null; }
            catch (Exception) { return known; }
        }
    }

    /// <summary>What stands under the time.</summary>
    public string Words
    {
        get
        {
            try
            {
                using (var file = new FileStream(at, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                using (var reader = new StreamReader(file))
                {
                    reader.ReadLine();
                    var text = reader.ReadToEnd().Trim();
                    return text.Length > 160 ? text.Substring(0, 160) : text;
                }
            }
            catch (Exception) { return ""; }
        }
    }

    /// <summary>Whether one came since the last time asked.</summary>
    public bool IsNew(DateTime now)
    {
        var time = Time;
        if (time == null || time == known) return false;
        known = time;
        return (now - time.Value).TotalSeconds < 30;
    }
}
