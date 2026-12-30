using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

/// <summary>
/// What he learns one after another, by the person's own clock. Nothing has to
/// be loaded for it.
/// </summary>
public sealed class Feature
{
    /// <summary>Only a test sets it.</summary>
    public static Func<DateTime> Clock = () => DateTime.Now;

    readonly DateTime at;
    Feature(int year, int month, int day, int hour) { at = new DateTime(year, month, day, hour, 0, 0); }

    public static readonly Feature
        // Stroking, cookies, the ball, studying, levels and colours.
        Play = new Feature(2026, 12, 21, 17),
        // Presents, the seasons and their weather.
        Gifts = new Feature(2026, 12, 25, 10),
        // The snowman and what he builds in the other seasons.
        Outside = new Feature(2026, 12, 26, 17),
        // With the parachute and the tops of windows.
        Throwing = new Feature(2026, 12, 27, 17),
        Peek = new Feature(2026, 12, 28, 17),
        Hours = new Feature(2026, 12, 31, 17),
        Pet = new Feature(2027, 1, 3, 17),
        // Small ones for Claude's helpers, and his looks for its tools.
        Crew = new Feature(2027, 1, 7, 17),
        Music = new Feature(2027, 1, 12, 17),
        Wings = new Feature(2027, 1, 14, 17),
        // What he does in a long wait, and at night.
        Alone = new Feature(2027, 1, 17, 18),
        Photo = new Feature(2027, 1, 20, 17),
        Jet = new Feature(2027, 1, 23, 17);

    static readonly Feature[] All = { Play, Gifts, Outside, Throwing, Peek, Hours, Pet, Crew, Music, Wings, Alone, Photo, Jet };

    public DateTime Opening { get { return at; } }
    public bool IsOpen { get { return IsOpenAt(Clock()); } }
    /// <summary>
    /// The person's own clock or the German one, whichever is there first: by that one it is announced.
    /// </summary>
    public static bool HasCome(DateTime at, DateTime now, TimeSpan? offset = null)
    {
        // shortcut: summer time is April to October, look again for a day in late March or on October 31.
        return now >= at || now >= at.AddHours(at.Month > 3 && at.Month < 11 ? -2 : -1) + (offset ?? TimeZoneInfo.Local.GetUtcOffset(now));
    }
    public bool IsOpenAt(DateTime now) { return HasCome(at, now); }

    /// <summary>The next day something comes, without telling what; null as all is there.</summary>
    public static string Ahead(DateTime now)
    {
        var one = All.FirstOrDefault(it => !it.IsOpenAt(now));
        return one == null ? null : Local.Of("Something new comes on " + (one.at.Month == 12 ? "Dec " : "Jan ") + one.at.Day, "Am " + one.at.Day + "." + one.at.Month + ". kommt etwas Neues");
    }

    /// <summary>Takes off him what is still to come.</summary>
    public static void Hide(Extras one, DateTime now)
    {
        if (!Play.IsOpenAt(now)) { one.Level = 1; one.HasFlame = one.HasCrown = false; }
        if (!Gifts.IsOpenAt(now)) { one.HasGift = one.HasPumpkin = false; one.Worn = null; one.Season = null; }
        if (!Pet.IsOpenAt(now)) one.Pet = 0;
        if (!Alone.IsOpenAt(now)) one.Part = DayPart.Day;
    }

    /// <summary>The show in the menu, as far as he knows it by now.</summary>
    public static IEnumerable<Mood> Show(DateTime now)
    {
        return Scene.Show.Where(one => one == Mood.Study ? Play.IsOpenAt(now) : one == Mood.Dance ? Music.IsOpenAt(now) : Scene.Outside.Contains(one) ? Outside.IsOpenAt(now)
            : one != Mood.Yoyo && one != Mood.Fish || Alone.IsOpenAt(now));
    }
}

/// <summary>How he comes down from high up; the number is the level it comes at.</summary>
public enum Flight { Chute = 5, Wings = 15, Jet = 20 }

public static class Flights
{
    public static readonly Flight[] All = { Flight.Chute, Flight.Wings, Flight.Jet };
    public static int Needs(Flight one) { return (int)one; }
    public static string Title(Flight one)
    {
        return one == Flight.Chute ? Local.Of("Parachute", "Fallschirm") : one == Flight.Wings ? Local.Of("Wings", "Flügel") : "Jetpack";
    }
    public static Feature Comes(Flight one) { return one == Flight.Chute ? Feature.Throwing : one == Flight.Wings ? Feature.Wings : Feature.Jet; }
    /// <summary>What the person chose, else the best he has by now; null, he just falls.</summary>
    public static Flight? Own(int level, string chosen, DateTime now)
    {
        var open = All.Where(one => Needs(one) <= level && Comes(one).IsOpenAt(now)).Select(one => (Flight?)one).ToList();
        return open.FirstOrDefault(one => ((int)one).ToString() == chosen) ?? open.LastOrDefault();
    }
}

/// <summary>How long Claude was in front of the person, in seconds. Only on this computer.</summary>
public sealed class Hours
{
    public double Chat, Code;
    double? at;

    /// <summary>`read` answers the stored text of a name, or null.</summary>
    public static Hours From(Func<string, string> read)
    {
        Func<string, double> number = name =>
        {
            double value;
            return double.TryParse(read(name), NumberStyles.Float, CultureInfo.InvariantCulture, out value) && value > 0 && value < 1e10 ? value : 0;
        };
        return new Hours { Chat = number("chatSeconds"), Code = number("codeSeconds") };
    }

    public void Keep(Action<string, string> write)
    {
        write("chatSeconds", Chat.ToString("0", CultureInfo.InvariantCulture));
        write("codeSeconds", Code.ToString("0", CultureInfo.InvariantCulture));
    }

    /// <summary>Again and again: where the person is now, or null for elsewhere. What he says as a round number is reached, or null.</summary>
    public string Pass(bool? isCode, double now)
    {
        var last = at;
        at = isCode == null ? (double?)null : now;
        // A longer gap was sleep.
        if (isCode == null || last == null || now <= last || now - last >= 3) return null;
        var before = (int)((isCode.Value ? Code : Chat) / 3600);
        if (isCode.Value) Code += now - last.Value; else Chat += now - last.Value;
        var hours = (int)((isCode.Value ? Code : Chat) / 3600);
        if (hours <= before || hours != 10 && hours != 25 && hours != 50 && hours % 100 != 0) return null;
        return isCode.Value ? Local.Of(hours + " hours in Code!", "Schon " + hours + " Stunden in Code!") : Local.Of(hours + " hours in chat!", "Schon " + hours + " Stunden im Chat!");
    }

    static string Span(double seconds) { return seconds < 3600 ? (int)(seconds / 60) + " min" : (int)(seconds / 3600) + Local.Of(" h", " Std."); }
    public string Text { get { return Local.Of("With Claude: " + Span(Chat) + " in chat · " + Span(Code) + " in Code", "Mit Claude: " + Span(Chat) + " im Chat · " + Span(Code) + " in Code"); } }
}

/// <summary>
/// What is kept between starts: tasks done, days in a row, the last present and
/// the best game. Only on this computer.
/// </summary>
public sealed class Progress
{
    const int FlameDays = 3, CrownDays = 7, EggLevel = 3, ChickLevel = 4, BirdLevel = 8;

    public int Tasks, Days, Last, GiftDay, Best;
    public int? Gift;
    /// <summary>Tasks of the Code tab counted in already, as the mod there counts them.</summary>
    public int? Code;

    /// <summary>`read` answers the stored text of a name, or null.</summary>
    public static Progress From(Func<string, string> read)
    {
        Func<string, int?> number = name =>
        {
            int value;
            return int.TryParse(read(name), out value) ? Math.Min(Math.Max(0, value), 1000000) : (int?)null;
        };
        var gift = number("gift");
        return new Progress
        {
            Tasks = number("tasks") ?? 0, Days = number("days") ?? 0, Last = number("lastDay") ?? 0,
            GiftDay = number("giftDay") ?? 0, Best = number("best") ?? 0, Gift = gift < Many ? gift : null, Code = number("codeTasks"),
        };
    }

    public void Keep(Action<string, string> write)
    {
        write("tasks", Tasks.ToString());
        write("days", Days.ToString());
        write("lastDay", Last.ToString());
        write("giftDay", GiftDay.ToString());
        write("best", Best.ToString());
        if (Gift != null) write("gift", Gift.ToString());
        if (Code != null) write("codeTasks", Code.ToString());
    }

    static readonly int Many = Enum.GetValues(typeof(Accessory)).Length;

    /// <summary>The day's number by the person's own clock.</summary>
    public static int DayOf(DateTime now) { return (int)(now.Date - new DateTime(1970, 1, 1)).TotalDays; }

    /// <summary>Level 2 after 3 tasks, 3 after 9, 4 after 18, 5 after 30 ...</summary>
    public static int TasksFor(int level) { return 3 * level * (level - 1) / 2; }

    public int Level
    {
        get
        {
            var one = 1;
            while (one < 99 && Tasks >= TasksFor(one + 1)) one++;
            return one;
        }
    }

    public int Pet { get { return Level >= BirdLevel ? 3 : Level >= ChickLevel ? 2 : Level >= EggLevel ? 1 : 0; } }

    public void Finish(int today)
    {
        Tasks++;
        Days = Last == today ? Math.Max(1, Days) : Last == today - 1 ? Days + 1 : 1;
        Last = today;
    }

    /// <summary>Takes in what was done in the Code tab since the last time; true as there was more.</summary>
    public bool Learn(int tasks, int today)
    {
        if (tasks == Code) return false;
        // The first time nobody knows which of them were counted here as well.
        if (Code == null) Tasks = Math.Max(Tasks, tasks);
        else for (var i = Code.Value; i < Math.Min(tasks, Code.Value + 100); i++) Finish(today);
        Code = tasks;
        return true;
    }

    /// <summary>A streak lives on until a whole day went by without a task.</summary>
    public int Streak(int today) { return Last >= today - 1 ? Days : 0; }

    /// <summary>The first task of a day brings a present.</summary>
    public bool HasGift(int today) { return Tasks > 0 && Last == today && GiftDay != today; }

    /// <summary>Another thing than last time, and all in turn; the first by the day.</summary>
    public Accessory? Unwrap(int today)
    {
        if (!HasGift(today)) return null;
        Gift = Gift == null ? today % Many : (Gift.Value + 3) % Many;
        GiftDay = today;
        return (Accessory)Gift.Value;
    }

    public Extras ExtrasAt(DateTime now)
    {
        var today = DayOf(now);
        var one = new Extras
        {
            Part = now.Hour >= 22 || now.Hour < 5 ? DayPart.Night : now.Hour < 10 ? DayPart.Morning : DayPart.Day,
            HasFlame = Streak(today) >= FlameDays, HasCrown = Streak(today) >= CrownDays,
            Level = Level, Pet = Pet, HasGift = HasGift(today), HasPumpkin = now.Month == 10 && now.Day >= 24,
            Worn = (Accessory?)Gift, Season = (Season)(now.Month % 12 / 3),
        };
        if (one.Season == Season.Summer && one.Part == DayPart.Night) one.Season = null;
        return one;
    }
}
