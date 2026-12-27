using System;
using System.Collections.Generic;
using System.Linq;

public enum Season { Winter, Spring, Summer, Autumn }
public enum DayPart { Morning, Day, Night }
/// <summary>What stands on the ground beside him.</summary>
public enum Thing { Pet, Paper, Gift, Pumpkin }

/// <summary>What is in his present of the day.</summary>
public enum Accessory { PartyHat, Sunglasses, Scarf, Bow, Moustache, Flower, PropellerCap, Monocle }

/// <summary>What the time of day, his streak and his level add to him.</summary>
public sealed class Extras
{
    public DayPart Part = DayPart.Day;
    public bool HasFlame, HasCrown;
    public int Level = 1;
    /// <summary>1 an egg, 2 a chick, 3 a bird; 0 none yet.</summary>
    public int Pet;
    public bool HasGift, HasPumpkin;
    /// <summary>Something to click: a file that was made, or the next task.</summary>
    public bool HasPaper;
    /// <summary>Music plays on this computer.</summary>
    public bool HasMusic;
    public Accessory? Worn;
    /// <summary>Hat, present, crown and nightcap are off.</summary>
    public bool IsBare;
    public Season? Season;
    /// <summary>Left of the focus time, 0 outside it.</summary>
    public int Minutes;

    /// <summary>What a costume wears on its head itself needs the room there.</summary>
    public Extras Under(Costume one)
    {
        if (one.CoreY >= 0) return this;
        var rest = (Extras)MemberwiseClone();
        rest.HasCrown = false;
        if (rest.Worn != null && IsOnHead(rest.Worn.Value)) rest.Worn = null;
        if (rest.Part == DayPart.Night) rest.Part = DayPart.Day;
        return rest;
    }

    public List<Thing> Yard
    {
        get
        {
            var all = new List<Thing>();
            if (Pet > 0) all.Add(Thing.Pet);
            if (HasPaper) all.Add(Thing.Paper);
            if (HasGift) all.Add(Thing.Gift);
            if (HasPumpkin) all.Add(Thing.Pumpkin);
            // There is room for three.
            return all.Take(3).ToList();
        }
    }

    public static bool IsOnHead(Accessory one)
    {
        return one == Accessory.PartyHat || one == Accessory.Bow || one == Accessory.Flower || one == Accessory.PropellerCap;
    }

    public static string TitleOf(Accessory one)
    {
        switch (one)
        {
            case Accessory.PartyHat: return Local.Of("a party hat", "ein Partyhut");
            case Accessory.Sunglasses: return Local.Of("sunglasses", "eine Sonnenbrille");
            case Accessory.Scarf: return Local.Of("a scarf", "ein Schal");
            case Accessory.Bow: return Local.Of("a bow", "eine Schleife");
            case Accessory.Moustache: return Local.Of("a moustache", "ein Schnurrbart");
            case Accessory.Flower: return Local.Of("a flower", "eine Blume");
            case Accessory.PropellerCap: return Local.Of("a propeller cap", "eine Propellermütze");
            default: return Local.Of("a monocle", "ein Monokel");
        }
    }
}

public static partial class Scene
{
    static Block[] Wearing(Accessory one, int t)
    {
        const int brown = 0x3b2416;
        switch (one)
        {
            case Accessory.PartyHat:
                return new[]
                {
                    R(10, t - 1, 8, 1, Yellow), R(11, t - 3, 6, 2, Red), R(12, t - 5, 4, 2, Blue), R(13, t - 7, 2, 2, Yellow),
                };
            case Accessory.Sunglasses:
                return new[]
                {
                    R(6, t + 2, 16, 1, Dark), R(7, t + 3, 6, 3, Dark), R(15, t + 3, 6, 3, Dark),
                    R(8, t + 3, 2, 1, 0x6f7c96), R(16, t + 3, 2, 1, 0x6f7c96),
                };
            case Accessory.Scarf:
                return new[] { R(5, t + 7, 18, 2, Green) }
                    .Concat(new[] { 7, 11, 15, 19 }.Select(x => R(x, t + 7, 2, 2, 0x3f9950)))
                    .Concat(new[] { R(8, t + 9, 3, 3, Green), R(8, t + 11, 3, 1, White) }).ToArray();
            case Accessory.Bow:
                return new[] { R(7, t - 3, 3, 4, Red), R(12, t - 3, 3, 4, Red), R(10, t - 2, 2, 2, 0xb83a41) };
            case Accessory.Moustache:
                return new[] { R(10, t + 7, 8, 2, brown), R(8, t + 6, 2, 2, brown), R(18, t + 6, 2, 2, brown) };
            case Accessory.Flower:
                return new[]
                {
                    R(17, t - 4, 2, 6, Pink), R(15, t - 2, 6, 2, Pink), R(17, t - 2, 2, 2, Yellow), R(21, t, 2, 1, Green),
                };
            case Accessory.PropellerCap:
                return new[]
                {
                    R(7, t - 2, 14, 2, Blue), R(9, t - 4, 10, 2, Red), R(13, t - 4, 2, 4, Yellow),
                    R(4, t - 1, 4, 1, Navy), R(13, t - 6, 2, 2, Slate),
                };
            default:
                return new[]
                {
                    R(16, t + 2, 4, 1, Yellow), R(16, t + 6, 4, 1, Yellow), R(15, t + 3, 1, 3, Yellow),
                    R(20, t + 3, 1, 3, Yellow), R(20, t + 7, 1, 2, Yellow),
                };
        }
    }

    /// <summary>Headphones on his head, wherever this pose has it.</summary>
    public static Block[] Headphones(IEnumerable<Block> him)
    {
        var found = him.Where(one => one.Color == Skin && one.W >= 14 && one.H >= 8).Take(1).ToArray();
        if (found.Length == 0) return new Block[0];
        int x = found[0].X, y = found[0].Y, w = found[0].W;
        return new[]
        {
            R(x, y - 2, w, 2, Slate), R(x - 1, y - 1, 1, 2, Slate), R(x + w, y - 1, 1, 2, Slate),
            R(x - 2, y + 1, 3, 5, Red), R(x + w - 1, y + 1, 3, 5, Red),
        };
    }

    /// <summary>Where the top of his head is, for what he wears on it; none in a pose that hides it.</summary>
    static int? Head(Mood mood, int tick)
    {
        switch (mood)
        {
            case Mood.Idle: return 9 + tick / 10 % 2;
            case Mood.Asleep: return 12 + tick / 12 % 2;
            case Mood.Work: case Mood.Study: return 9;
            case Mood.Petted: return 9 + tick / 3 % 2;
            default: return null;
        }
    }

    /// <summary>Time of day, streak and level, drawn over him whatever he wears.</summary>
    public static List<Block> Adorn(Mood mood, int tick, Extras extras)
    {
        var all = new List<Block>();
        var isResting = mood == Mood.Idle || mood == Mood.Asleep;
        var isNight = extras.Part == DayPart.Night && isResting;
        var head = Head(mood, tick);
        if (head != null)
        {
            var top = head.Value;
            var isOnHead = extras.Worn != null && Extras.IsOnHead(extras.Worn.Value);
            if (isNight)
            {
                if (!extras.IsBare)
                    all.AddRange(new[]
                    {
                        R(8, top - 1, 12, 2, White), R(8, top - 3, 10, 2, Navy), R(6, top - 4, 8, 2, Navy),
                        R(4, top - 3, 3, 2, Navy), R(2, top - 2, 3, 3, White),
                    });
                var yawn = tick % 60;
                if (mood == Mood.Idle && yawn >= 48) all.Add(R(13, top + 6, 2, yawn % 12 < 3 ? 1 : 3, Crumb));
            }
            else if (!extras.IsBare && extras.HasCrown && !isOnHead)
            {
                all.AddRange(new[] { 10, 13, 16 }.Select(x => R(x, top - 4, 2, 2, Yellow)));
                all.Add(R(10, top - 2, 8, 2, Yellow));
                all.Add(R(13, top - 2, 2, 1, Red));
            }
            if (!extras.IsBare && extras.Worn != null)
            {
                var worn = extras.Worn.Value;
                var isHidden = (isNight && isOnHead)
                    || ((mood == Mood.Work || mood == Mood.Study) && (worn == Accessory.Scarf || worn == Accessory.Moustache))
                    || (mood == Mood.Study && (worn == Accessory.Sunglasses || worn == Accessory.Monocle));
                if (!isHidden) all.AddRange(Wearing(worn, top));
            }
        }
        if (extras.Part == DayPart.Morning && mood == Mood.Idle)
        {
            var puff = tick / 3 % 3;
            all.AddRange(new[]
            {
                R(23, 13, 4, 5, White), R(27, 14, 1, 2, White), R(23, 13, 4, 1, 0x6b4423),
                R(24 + puff % 2, 11 - puff, 1, 1, Smoke), R(25 - puff % 2, 9 - puff, 1, 1, Smoke),
            });
        }
        if (extras.HasFlame && isResting)
        {
            var lick = tick % 2;
            all.AddRange(new[]
            {
                R(0, 18, 4, 4, Orange), R(1 + lick, 15 + lick, 2, 3, Orange), R(1, 19, 2, 3, Yellow), R(1 + lick, 18, 1, 1, Yellow),
            });
        }
        if (mood == Mood.Beach) all.AddRange(new[] { R(1, 11, 16, 1, Dark), R(2, 12, 6, 3, Dark), R(10, 12, 6, 3, Dark), R(3, 12, 2, 1, 0x6f7c96), R(11, 12, 2, 1, 0x6f7c96) });
        if (mood == Mood.LevelUp) all.AddRange(Written("LV" + extras.Level, Yellow));
        if (extras.Minutes > 0 && (mood == Mood.Study || mood == Mood.Work)) all.AddRange(Written(extras.Minutes.ToString(), White));
        return all;
    }

    /// <summary>The season around him, drawn behind him.</summary>
    public static List<Block> Weather(Mood mood, int tick, Season? season)
    {
        var all = new List<Block>();
        if (season == null || (mood != Mood.Idle && mood != Mood.Asleep && !Outside.Contains(mood))) return all;
        if (season == Season.Summer)
        {
            if (mood == Mood.Asleep) return all;
            all.Add(R(22, 1, 4, 4, Yellow));
            all.AddRange(tick / 4 % 2 == 0
                ? new[] { R(23, 0, 2, 6, Yellow), R(21, 2, 6, 2, Yellow) }
                : new[] { R(21, 0, 1, 1, Yellow), R(26, 0, 1, 1, Yellow), R(21, 5, 1, 1, Yellow), R(26, 5, 1, 1, Yellow) });
            return all;
        }
        var isSnow = season == Season.Winter;
        var colors = isSnow ? new[] { White, Glass } : season == Season.Spring ? new[] { Pink, 0xffd1e6 } : new[] { Orange, 0xc4553d, 0xb5833a };
        all.AddRange(new[] { 1, 6, 11, 17, 22, 26 }.Skip(isSnow ? 0 : 1).Select((x, i) =>
        {
            var way = (tick / 2 + i * 9) % 24;
            return R(Math.Min(26, x + way / 3 % 2), Math.Min(21, way), isSnow ? 1 : 2, 1, colors[i % colors.Length]);
        }));
        if (isSnow) { all.Add(R(1, 21, 4, 1, White)); all.Add(R(23, 21, 4, 1, White)); }
        return all;
    }

    /// <summary>One thing beside him, on a ground of 8 by 22. `hop` is the joy it has left.</summary>
    public static List<Block> Standing(Thing thing, int tick, int stage, int hop, bool isAsleep)
    {
        var all = new List<Block>();
        if (thing == Thing.Gift)
        {
            var t = tick % 24;
            all.AddRange(Shift(new[]
            {
                R(0, 17, 7, 5, Red), R(0, 16, 7, 2, 0xff7a80), R(3, 16, 1, 6, Yellow), R(1, 14, 2, 2, Yellow), R(4, 14, 2, 2, Yellow),
            }, t < 6 ? t % 2 : 0, t < 6 && t % 3 == 1 ? -1 : 0));
            return all;
        }
        if (thing == Thing.Paper)
        {
            all.AddRange(Shift(new[]
            {
                R(0, 12, 7, 10, White), R(5, 12, 2, 2, Smoke), R(1, 15, 5, 1, Blue), R(1, 17, 5, 1, Slate), R(1, 19, 3, 1, Slate),
            }, 0, tick / 6 % 2 == 0 ? 0 : -1));
            return all;
        }
        if (thing == Thing.Pumpkin)
        {
            var glow = tick % 9 == 4 ? 0xffe89a : Yellow;
            all.AddRange(new[]
            {
                R(1, 16, 6, 6, Orange), R(0, 17, 8, 4, Orange), R(3, 14, 2, 2, Green), R(2, 17, 1, 2, glow),
                R(5, 17, 1, 2, glow), R(2, 20, 4, 1, glow), R(3, 19, 1, 1, glow),
            });
            return all;
        }
        if (hop > 0) all.AddRange(Heart(1, 6 + hop % 3));
        if (stage == 1)
        {
            var t = tick % 40;
            const int shell = 0xfff3d6;
            all.AddRange(Shift(new[]
            {
                R(2, 15, 3, 1, shell), R(1, 16, 5, 5, shell), R(0, 18, 7, 3, shell), R(1, 21, 5, 1, 0xe0cfa6),
                R(2, 17, 1, 1, Blue), R(4, 19, 2, 1, Blue), R(1, 20, 1, 1, Blue),
            }, t < 6 || hop > 0 ? t % 2 : 0, 0));
            return all;
        }
        var isBird = stage >= 3;
        var flap = isAsleep ? 0 : hop > 0 ? hop % 2 : tick % 20 < 4 ? tick % 2 : 0;
        var peck = !isAsleep && hop == 0 && tick % 50 > 44 ? 1 : 0;
        all.AddRange(Shift(Bird(isBird, flap, peck, isAsleep, 2, 2), 0, hop > 0 ? -2 * (hop % 2) : 0));
        return all;
    }

    /// <summary>A chick, or the bird it grows to; with how long each of its legs is.</summary>
    static List<Block> Bird(bool isBird, int flap, int peck, bool isAsleep, int left, int right)
    {
        int coat = isBird ? Blue : 0xffd95c, wing = isBird ? Navy : 0xe8b92f;
        var pet = new List<Block>
        {
            R(2, 20, 1, left, Orange), R(4, 20, 1, right, Orange), R(0, 16, 6, 4, coat), R(3, 13 + peck, 4, 4, coat),
            isAsleep ? R(5, 15, 1, 1, wing) : R(5, 14 + peck, 1, 1, Dark), R(7, 15 + peck, 1, 1, Orange), R(1, 17 - flap, 3, 2, wing),
        };
        if (isBird) { pet.Add(R(3, 11 + peck, 1, 2, Red)); pet.Add(R(5, 12 + peck, 1, 1, Red)); }
        return pet;
    }

    /// <summary>The ball of his game, 10 by 10 on the fine grid, turning as it flies.</summary>
    public static List<Block> Ball(int turn)
    {
        int x = new[] { 4, 5, 3, 4 }[turn % 4], y = new[] { 4, 3, 5, 5 }[turn % 4];
        var all = new List<Block> { R(2, 0, 6, 10, White), R(0, 2, 10, 6, White), R(1, 1, 8, 8, White), R(x, y, 3, 3, Dark) };
        all.AddRange(turn % 2 == 0
            ? new[] { R(0, 4, 1, 2, Dark), R(9, 4, 1, 2, Dark), R(4, 0, 2, 1, Dark), R(4, 9, 2, 1, Dark) }
            : new[] { R(1, 1, 2, 1, Dark), R(7, 1, 2, 1, Dark), R(1, 8, 2, 1, Dark), R(7, 8, 2, 1, Dark) });
        return all;
    }

    public const int BatteryHeight = 15;

    /// <summary>The battery he holds up: how much of a limit is used, in percent, and which.</summary>
    public static List<Block> BatteryOf(int used, string limit)
    {
        const int inner = 19, x = 3;
        var fill = used <= 0 ? 0 : Math.Max(1, (int)Math.Round(used / 100.0 * inner, MidpointRounding.AwayFromZero));
        var text = used + "%";
        var all = Written(limit, White);
        all.AddRange(new[] { R(x, 6, inner + 2, 9, Grey), R(x + inner + 2, 9, 1, 3, Grey), R(x + 1, 7, inner, 7, 0xece7dd) });
        if (fill > 0) all.Add(R(x + 1, 7, fill, 7, used < 50 ? Green : used < 80 ? Yellow : Red));
        all.AddRange(Sign(text, x + 1 + (inner - WidthOf(text) + 1) / 2, 8, Dark));
        return all;
    }

    /// <summary>Signs above his head.</summary>
    public static List<Block> Written(string word, int color) { return Sign(word, 14 - WidthOf(word) / 2, 0, color); }

    static int WidthOf(string word) { return word.Sum(one => Signs.ContainsKey(one) ? Signs[one][0].Length + 1 : 1) - 1; }

    static List<Block> Sign(string word, int from, int y, int color)
    {
        var all = new List<Block>();
        foreach (var one in word)
        {
            string[] rows;
            if (!Signs.TryGetValue(one, out rows)) { from++; continue; }
            for (var dy = 0; dy < rows.Length; dy++)
                for (var dx = 0; dx < rows[dy].Length; dx++)
                    if (rows[dy][dx] == '1') all.Add(R(from + dx, y + dy, 1, 1, color));
            from += rows[0].Length + 1;
        }
        return all;
    }

    static readonly Dictionary<char, string[]> Signs = new Dictionary<char, string[]>
    {
        { 'W', new[] { "1...1", "1...1", "1.1.1", "1.1.1", ".1.1." } }, { 'E', new[] { "111", "1..", "11.", "1..", "111" } },
        { 'K', new[] { "1.1", "1.1", "11.", "1.1", "1.1" } },
        { 'L', new[] { "1..", "1..", "1..", "1..", "111" } }, { 'V', new[] { "1.1", "1.1", "1.1", "1.1", ".1." } },
        { 'H', new[] { "1.1", "1.1", "111", "1.1", "1.1" } }, { '%', new[] { "1.1", "..1", ".1.", "1..", "1.1" } },
        { '0', new[] { "111", "1.1", "1.1", "1.1", "111" } }, { '1', new[] { ".1.", "11.", ".1.", ".1.", "111" } },
        { '2', new[] { "111", "..1", "111", "1..", "111" } }, { '3', new[] { "111", "..1", "111", "..1", "111" } },
        { '4', new[] { "1.1", "1.1", "111", "..1", "..1" } }, { '5', new[] { "111", "1..", "11.", "..1", "11." } },
        { '6', new[] { "111", "1..", "111", "1.1", "111" } }, { '7', new[] { "111", "..1", "..1", ".1.", ".1." } },
        { '8', new[] { "111", "1.1", "111", "1.1", "111" } }, { '9', new[] { "111", "1.1", "111", "..1", "111" } },
    };
}
