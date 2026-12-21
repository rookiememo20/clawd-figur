using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Runtime.Serialization;
using System.Runtime.Serialization.Json;
using System.Text;
using System.Text.RegularExpressions;

/// <summary>
/// What the mod in the Code tab says of him for one session, so that he can be
/// drawn here instead of there: his mood and his own words, nothing of the talk.
/// </summary>
public sealed class Told
{
    public struct Helper { public int Slot; public Mood Mood; }

    /// <summary>Without a word from the mod for so long, its session is not running.</summary>
    const double FreshFor = 45;

    [DataContract] sealed class Hours_
    {
        [DataMember(Name = "used")] public int? Used { get; set; }
        [DataMember(Name = "ends")] public double Ends { get; set; }
    }

    [DataContract] sealed class File_
    {
        [DataMember(Name = "at", IsRequired = true)] public double At { get; set; }
        [DataMember(Name = "isHis", IsRequired = true)] public bool IsHis { get; set; }
        [DataMember(Name = "isGone")] public bool IsGone { get; set; }
        [DataMember(Name = "isAsking")] public bool IsAsking { get; set; }
        [DataMember(Name = "mood")] public string Mood { get; set; }
        [DataMember(Name = "words")] public string Words { get; set; }
        [DataMember(Name = "helpers")] public List<Helper_> Helpers { get; set; }
        [DataMember(Name = "used")] public int? Used { get; set; }
        [DataMember(Name = "limit")] public string Limit { get; set; }
        [DataMember(Name = "hours")] public Hours_ Hours { get; set; }
        [DataMember(Name = "tasks")] public int Tasks { get; set; }
        [DataMember(Name = "look")] public Look_ Look { get; set; }
        [DataMember(Name = "word")] public Word_ Word { get; set; }
    }
    [DataContract] sealed class Helper_
    {
        [DataMember(Name = "slot")] public int Slot { get; set; }
        [DataMember(Name = "mood")] public string Mood { get; set; }
    }
    [DataContract] sealed class Look_
    {
        [DataMember(Name = "season")] public string Season { get; set; }
        [DataMember(Name = "part")] public string Part { get; set; }
        [DataMember(Name = "pet")] public int? Pet { get; set; }
        [DataMember(Name = "hasPumpkin")] public bool? HasPumpkin { get; set; }
    }
    [DataContract] sealed class Word_
    {
        [DataMember(Name = "at")] public double At { get; set; }
        [DataMember(Name = "text")] public string Text { get; set; }
    }

    public double At;
    /// <summary>The mod has stepped back; he was sent away there; something asks the person.</summary>
    public bool IsHis, IsGone, IsAsking;
    public Mood Mood;
    public string Words = "";
    public List<Helper> Helpers = new List<Helper>();
    public int? Used;
    public string Limit = "5H";
    /// <summary>The five hours alone, and when they begin anew.</summary>
    public int? Hours;
    public double HoursEnd;
    /// <summary>All tasks done in the Code tab, as the mod counts them.</summary>
    public int Tasks;
    /// <summary>A season or a pet to look at for a moment.</summary>
    public Season? Season;
    public DayPart? Part;
    public int? Pet;
    public bool HasPumpkin;
    /// <summary>The last command that is for him, and when it was given.</summary>
    public string Word;
    public double WordAt;

    public bool IsFresh(double now) { return Math.Abs(now - At) < FreshFor; }

    /// <summary>Whether he is to be drawn here. A question has the mod wave over it.</summary>
    public bool IsHere(bool isOut, double now) { return IsHis && !IsGone && (isOut || !IsAsking || !IsFresh(now)); }

    static T? Named<T>(string name) where T : struct
    {
        T found;
        // A number would be taken as well.
        return name != null && Regex.IsMatch(name, "^[a-z]+$") && Enum.TryParse(name, true, out found) ? found : (T?)null;
    }

    /// <summary>Null for anything but a whole file.</summary>
    public static Told From(string text)
    {
        File_ all;
        try
        {
            using (var from = new MemoryStream(Encoding.UTF8.GetBytes(text)))
                all = (File_)new DataContractJsonSerializer(typeof(File_)).ReadObject(from);
        }
        catch (Exception) { return null; }
        if (all == null) return null;
        var look = all.Look ?? new Look_();
        var words = all.Words ?? "";
        return new Told
        {
            At = all.At / 1000, IsHis = all.IsHis, IsGone = all.IsGone, IsAsking = all.IsAsking,
            Mood = Named<Mood>(all.Mood) ?? Mood.Idle, Words = words.Length > 60 ? words.Substring(0, 60) : words,
            Helpers = (all.Helpers ?? new List<Helper_>()).Where(one => one != null && one.Slot >= 0 && Named<Mood>(one.Mood) != null).Take(50)
                .Select(one => new Helper { Slot = one.Slot, Mood = Named<Mood>(one.Mood).Value }).ToList(),
            Used = all.Used >= 0 && all.Used <= 100 ? all.Used : null, Limit = all.Limit == "WEEK" || all.Limit == "" ? all.Limit : "5H",
            Hours = all.Hours != null && all.Hours.Used >= 0 && all.Hours.Used <= 100 ? all.Hours.Used : null, HoursEnd = all.Hours == null ? 0 : all.Hours.Ends / 1000,
            Tasks = Math.Min(Math.Max(0, all.Tasks), 1000000),
            Season = Named<Season>(look.Season), Part = Named<DayPart>(look.Part),
            Pet = look.Pet >= 0 && look.Pet <= 3 ? look.Pet : null, HasPumpkin = look.HasPumpkin == true,
            Word = all.Word == null ? null : all.Word.Text, WordAt = all.Word == null ? 0 : all.Word.At / 1000,
        };
    }

    /// <summary>`folder` is the one the sessions are in. A file being written reads as null.</summary>
    public static Told Of(string folder, string session)
    {
        try
        {
            var path = Path.Combine(folder, session + ".json");
            if (!File.Exists(path)) return null;
            using (var file = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            using (var reader = new StreamReader(file))
                return From(reader.ReadToEnd());
        }
        catch (Exception) { return null; }
    }

    /// <summary>
    /// The five hours as any session last had them. Within one window they only
    /// grow, so the highest figure of the last window is the newest.
    /// </summary>
    public static int? HoursIn(string folder, double now)
    {
        try
        {
            if (!Directory.Exists(folder)) return null;
            var all = Directory.GetFiles(folder, "local_*.json").Select(path => Of(folder, Path.GetFileNameWithoutExtension(path)))
                .Where(one => one != null && one.Hours != null && one.HoursEnd > now && one.HoursEnd < now + 6 * 3600).ToList();
            return all.Count == 0 ? null : all.Where(one => one.HoursEnd > all.Max(other => other.HoursEnd) - 600).Max(one => one.Hours);
        }
        catch (Exception) { return null; }
    }

    /// <summary>Whether the five hours are to be shown instead: where they are known, unless the week is nearly gone.</summary>
    public static bool IsHours(int? last, string limit, int? hours)
    {
        return hours != null && !(last != null && (limit == "5H" || (limit == "WEEK" && last >= 90 && last > hours)));
    }

    /// <summary>Sessions not heard of for days leave nothing behind.</summary>
    public static void Tidy(string folder, DateTime now)
    {
        try
        {
            if (!Directory.Exists(folder)) return;
            foreach (var path in Directory.GetFiles(folder, "local_*.json"))
                if ((now - File.GetLastWriteTimeUtc(path)).TotalDays > 3) File.Delete(path);
        }
        catch (Exception) { }
    }
}

/// <summary>Tells the mod that he is drawn here, for as long as that is so.</summary>
public sealed class Claim
{
    const double Every = 2;
    readonly string path;
    double? toldAt;
    bool wasOut;

    public Claim(string path) { this.path = path; }

    /// <summary>Where Claude keeps nothing, there is no mod to tell.</summary>
    public void Hold(bool isOut, Progress kept, double now)
    {
        if (toldAt != null && wasOut == isOut && now - toldAt < Every && now >= toldAt) return;
        toldAt = now;
        wasOut = isOut;
        Write(string.Format(CultureInfo.InvariantCulture, "{{\"at\":{0:0},\"isOut\":{1},\"tasks\":{2},\"days\":{3},\"last\":{4},\"best\":{5}}}",
            now * 1000, isOut ? "true" : "false", kept.Tasks, kept.Days, kept.Last, kept.Best));
    }

    /// <summary>Said, not only taken away: a missing file could be one just being written.</summary>
    public void Drop()
    {
        if (toldAt == null) return;
        toldAt = null;
        Write("{\"at\":0}");
    }

    void Write(string text)
    {
        // The mod may be reading it; the next word comes soon.
        try
        {
            var folder = Path.GetDirectoryName(path);
            if (!Directory.Exists(Path.GetDirectoryName(folder))) return;
            Directory.CreateDirectory(folder);
            using (var file = new FileStream(path, FileMode.Create, FileAccess.Write, FileShare.ReadWrite | FileShare.Delete))
            {
                var all = Encoding.UTF8.GetBytes(text);
                file.Write(all, 0, all.Length);
            }
        }
        catch (Exception) { }
    }
}

/// <summary>Whether he finds his place in the Code tab. Where not, the mod has him again.</summary>
public sealed class Footing
{
    const double Patience = 4;
    public bool IsLost { get; private set; }
    double? missedSince;

    public void See(bool hasBox, bool isAsking, double now)
    {
        // A question stands where the message box was.
        if (isAsking) { missedSince = null; return; }
        if (hasBox)
        {
            missedSince = null;
            IsLost = false;
            return;
        }
        if (missedSince == null) missedSince = now;
        if (now - missedSince > Patience) IsLost = true;
    }
}

/// <summary>The small Clawds of the helpers: each pops out of the ground, works, and is gone.</summary>
public sealed class Crew
{
    public struct One { public Mood Mood; public int Born, Since; }
    public const int Most = 4;
    static readonly double[] Coming = { 0.25, 0.6, 0.9 }, Going = { 0.75, 0.45, 0.2 };
    const int GoesAt = 12;
    public Dictionary<int, One> All = new Dictionary<int, One>();
    /// <summary>Those there is no room for.</summary>
    public int Extra { get; private set; }

    public void See(IList<Told.Helper> helpers, int room, int tick)
    {
        var places = Math.Max(0, Math.Min(Most, room));
        var seen = helpers.Where(one => one.Slot < places).ToList();
        Extra = helpers.Count - seen.Count;
        var next = new Dictionary<int, One>();
        foreach (var one in seen)
        {
            One old;
            next[one.Slot] = !All.TryGetValue(one.Slot, out old) ? new One { Mood = one.Mood, Born = tick, Since = tick }
                : old.Mood != one.Mood ? new One { Mood = one.Mood, Born = old.Born, Since = tick } : old;
        }
        All = next;
    }

    public static double SizeOf(One one, int tick, bool isStill)
    {
        if (isStill) return 1;
        var age = tick - one.Born;
        if (one.Mood == Mood.Work) return age >= 0 && age < Coming.Length ? Coming[age] : 1;
        age = tick - one.Since - GoesAt;
        return age < 0 ? 1 : age < Going.Length ? Going[age] : 0;
    }
}
