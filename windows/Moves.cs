using System;
using System.Collections.Generic;
using System.Linq;

/// <summary>What he does under the pointer, as he plays and while he waits.</summary>
public static partial class Scene
{
    public const int White = 0xffffff, Orange = 0xf28c28, Wood = 0x9a6232, Glass = 0xcfe6ff;
    const int Smoke = 0x8b8781, Pink = 0xff9ecb, Crumb = 0x5a2a1c, Navy = 0x4f7fd0;

    static readonly int[] Sway = { 0, 0, 1, 1, 0, 0, -1, -1 };

    /// <summary>The parachute over him: what is below zero is above his own canvas.</summary>
    public static List<Block> Chute(int tick)
    {
        var sway = Sway[tick / 2 % 8];
        var all = new List<Block>();
        foreach (var row in new[] { new[] { 9, -14, 10 }, new[] { 6, -13, 16 }, new[] { 4, -12, 20 }, new[] { 3, -11, 22 }, new[] { 2, -10, 24 }, new[] { 2, -9, 24 } })
            for (var i = 0; i < row[2]; i++) all.Add(R(row[0] + i + sway, row[1], 1, 1, (row[0] + i) / 4 % 2 == 0 ? Red : White));
        // Two lines from its ends to his hands.
        for (var i = 0; i < 16; i++)
        {
            int part = i * 3 / 16, lean = sway * (15 - i) / 15;
            all.Add(R(2 + part + lean, i - 8, 1, 1, Grey));
            all.Add(R(25 - part + lean, i - 8, 1, 1, Grey));
        }
        return all;
    }

    /// <summary>Beating at his sides, wherever this pose has them.</summary>
    public static List<Block> Wings(IEnumerable<Block> him, int tick)
    {
        var all = new List<Block>();
        var found = him.Where(one => one.Color == Skin && one.W >= 14 && one.H >= 8).Take(1).ToArray();
        if (found.Length == 0) return all;
        // Each row: how far from the top of his body, from his side, and how wide.
        var up = new[] { -3, 4, 2, -2, 2, 4, -1, 1, 5, 0, 0, 6, 1, 0, 5, 2, 0, 4, 3, 0, 2 };
        var down = new[] { 1, 0, 3, 2, 0, 5, 3, 0, 6, 4, 0, 6, 5, 1, 5, 6, 2, 4, 7, 4, 2 };
        var rows = tick / 2 % 2 == 0 ? up : down;
        for (var i = 0; i < rows.Length; i += 3)
        {
            int w = rows[i + 2], y = found[0].Y + rows[i], left = found[0].X - rows[i + 1] - w, right = found[0].X + found[0].W + rows[i + 1];
            // Blue enough to be seen on a light page as well.
            all.AddRange(new[] { R(left, y, w, 1, 0xa9cbf5), R(right, y, w, 1, 0xa9cbf5) });
            if (w > 2) all.AddRange(new[] { R(left + 1, y, w - 2, 1, 0xe4f0ff), R(right + 1, y, w - 2, 1, 0xe4f0ff) });
        }
        return all;
    }

    /// <summary>Two tanks at his sides, and the fire under them.</summary>
    public static List<Block> Jetpack(IEnumerable<Block> him, int tick)
    {
        var all = new List<Block>();
        var found = him.Where(one => one.Color == Skin && one.W >= 14 && one.H >= 8).Take(1).ToArray();
        if (found.Length == 0) return all;
        int y = found[0].Y, burns = new[] { 3, 4, 3, 2 }[tick % 4]; // No longer than his own canvas goes down.
        foreach (var x in new[] { found[0].X - 4, found[0].X + found[0].W })
            all.AddRange(new[]
            {
                R(x, y - 1, 4, 9, Grey), R(x, y - 1, 1, 9, Slate), R(x, y - 2, 4, 1, Red), R(x + 1, y - 3, 2, 1, Red),
                R(x + 1, y + 8, 2, 1, Slate), R(x, y + 9, 4, burns - 1, Orange), R(x + 1, y + 9, 2, burns, Yellow),
            });
        return all;
    }

    /// <summary>He begins at tick `BuiltAt`; before that, and in the still picture, it is done.</summary>
    public const int BuiltAt = 40;

    /// <summary>What he builds beside him: a snowman, a flower, a sand castle, a heap of leaves.</summary>
    static List<Block> Built(Mood mood, int tick)
    {
        int t = tick % 160;
        var isDone = t < BuiltAt;
        int way = isDone ? 120 : t - BuiltAt, tap = way / 3 % 2;
        var all = new List<Block>();
        // Grows from the ground up to `h` within 20 ticks, all sizes around its middle.
        Action<int, int, int, int, int, int> grow = (from, x, y, w, h, color) =>
        {
            if (way < from) return;
            int part = Math.Min(20, way - from + 5), wide = Math.Max(1, w * part / 20), tall = Math.Max(1, h * part / 20);
            all.Add(R(x + (w - wide) / 2, y + h - tall, wide, tall, color));
        };
        Action<int, Block[]> show = (from, blocks) => { if (way >= from) all.AddRange(blocks); };
        const int sand = 0xedc97c, sandShade = 0xc99a4e;
        if (mood == Mood.Beach) all.Add(R(-3, 21, 31, 1, sand));
        all.AddRange(isDone
            ? Shift(Legs.Concat(new[] { Body }).Concat(ArmsHigh).Concat(Happy), -5, mood == Mood.Beach ? 0 : -new[] { 0, 1, 2, 1 }[t % 4])
            : Shift(Legs.Concat(new[] { Body, R(4, 13, 3, 3), R(21, 12 + tap, 3, 3) }).Concat(Shift(Eyes(12, 2, 3), 1, 0)), -5, 0));
        if (mood == Mood.Snowman)
        {
            // Not `Dark`, or a costume takes them for his own eyes.
            const int snow = 0xe4eefb, shade = 0xb9d2ee, coal = 0x2b2622;
            grow(0, 18, 16, 10, 6, snow); grow(30, 19, 11, 8, 5, snow); grow(60, 20, 7, 6, 4, snow);
            show(20, new[] { R(18, 21, 10, 1, shade), R(27, 17, 1, 4, shade) });
            show(50, new[] { R(19, 15, 8, 1, shade), R(26, 12, 1, 3, shade) });
            show(80, new[] { R(20, 10, 6, 1, Red), R(24, 11, 2, 3, Red) });
            show(88, new[] { R(21, 8, 1, 1, coal), R(24, 8, 1, 1, coal), R(22, 13, 1, 1, coal), R(22, 17, 1, 1, coal), R(22, 19, 1, 1, coal) });
            show(96, new[] { R(22, 9, 3, 1, Orange) });
            show(106, new[] { R(19, 6, 8, 1, Slate), R(20, 3, 6, 3, Slate), R(20, 5, 6, 1, Red) });
        }
        else if (mood == Mood.Garden)
        {
            var tall = Math.Min(10, way / 8);
            all.AddRange(new[] { R(19, 20, 9, 2, 0x7a4a2b), R(20, 19, 7, 1, 0x7a4a2b) });
            if (tall > 0) all.Add(R(23, 19 - tall, 1, tall, Green));
            show(45, new[] { R(24, 16, 3, 1, Green), R(25, 15, 2, 1, Green) });
            show(65, new[] { R(20, 14, 3, 1, Green), R(20, 13, 2, 1, Green) });
            show(85, new[] { R(22, 7, 3, 3, Pink) });
            show(105, new[] { R(22, 5, 3, 7, Pink), R(20, 7, 7, 3, Pink), R(21, 6, 5, 5, Pink), R(22, 7, 3, 3, Yellow) });
            if (way < 95) all.AddRange(new[]
            {
                R(17, 9 + tap, 4, 4, Blue), R(18, 8 + tap, 2, 1, Navy), R(21, 9 + tap, 2, 1, Blue),
                R(23, 11 + way % 4 * 2, 1, 1, Blue), R(22, 12 + (way + 2) % 4 * 2, 1, 1, Blue),
            });
        }
        else if (mood == Mood.Beach)
        {
            grow(0, 18, 17, 10, 4, sand); grow(30, 18, 13, 3, 4, sand); grow(45, 25, 13, 3, 4, sand); grow(60, 21, 12, 4, 5, sand);
            show(80, new[] { R(18, 12, 1, 1, sand), R(20, 12, 1, 1, sand), R(25, 12, 1, 1, sand), R(27, 12, 1, 1, sand), R(21, 11, 1, 1, sand), R(24, 11, 1, 1, sand) });
            show(90, new[] { R(22, 18, 2, 3, sandShade), R(19, 14, 1, 2, sandShade), R(26, 14, 1, 2, sandShade), R(18, 17, 10, 1, sandShade) });
            show(106, new[] { R(22, 7, 1, 5, Wood), R(23, 7, 3, 2, Red) });
            if (!isDone) all.AddRange(new[] { R(17, 13 + tap, 1, 5, Wood), R(16, 17 + tap, 3, 3, Red) });
        }
        else
        {
            var colors = new[] { Orange, 0xc4553d, 0xb5833a };
            for (var r = 0; r < Math.Min(7, way / 15); r++)
                for (var i = 0; i < 10 - r; i++) all.Add(R(18 + r / 2 + i, 21 - r, 1, 1, colors[(i * 5 + r * 7) / 2 % 3]));
            if (isDone) for (var i = 0; i < 5; i++) all.Add(R(18 + i * 2, 11 - (t + i * 3) % 8, 2, 1, colors[i % 3]));
            else all.AddRange(new[] { R(17, 11 + tap, 1, 9, Wood), R(16, 20, 4, 1, Slate), R(16, 21, 1, 1, Slate), R(19, 21, 1, 1, Slate) });
        }
        return all;
    }

    static Block R(int x, int y, int w, int h, int color = Skin) { return new Block(x, y, w, h, color); }

    static IEnumerable<Block> Heart(int x, int y)
    {
        return new[]
        {
            R(x, y, 2, 1, Red), R(x + 3, y, 2, 1, Red), R(x, y + 1, 5, 1, Red),
            R(x + 1, y + 2, 3, 1, Red), R(x + 2, y + 3, 1, 1, Red),
        };
    }

    static readonly Block[] Frown =
    {
        R(8, 11, 2, 1, Dark), R(10, 12, 2, 1, Dark), R(9, 13, 2, 2, Dark),
        R(18, 11, 2, 1, Dark), R(16, 12, 2, 1, Dark), R(17, 13, 2, 2, Dark),
    };
    static readonly Block[] Fume =
    {
        R(21, 3, 2, 1, Red), R(22, 1, 1, 2, Red), R(24, 3, 2, 1, Red), R(24, 1, 1, 2, Red),
        R(21, 5, 2, 1, Red), R(22, 6, 1, 2, Red), R(24, 5, 2, 1, Red), R(24, 6, 1, 2, Red),
    };
    static readonly Block[] Crossed = new[] { 8, 17 }.SelectMany(x => new[]
    {
        R(x, 13, 1, 1, Dark), R(x + 2, 13, 1, 1, Dark), R(x + 1, 14, 1, 1, Dark),
        R(x, 15, 1, 1, Dark), R(x + 2, 15, 1, 1, Dark),
    }).ToArray();

    public static List<Block> Cookie(int x, int y, int w = 6)
    {
        var all = new List<Block>
        {
            R(x + 1, y, Math.Max(1, w - 2), 1, 0xd9a05b), R(x, y + 1, w, 3, 0xd9a05b),
            R(x + 1, y + 4, Math.Max(1, w - 2), 1, 0xc98a4b), R(x + 1, y + 1, 1, 1, Crumb),
        };
        if (w > 3) all.Add(R(x + 3, y + 2, 1, 1, Crumb));
        if (w > 4) { all.Add(R(x + 4, y + 1, 1, 1, Crumb)); all.Add(R(x + 2, y + 3, 1, 1, Crumb)); }
        return all;
    }

    /// <summary>`beat` counts from the first bite; `isLeft` has him walk to the left.</summary>
    static List<Block> Moving(Mood mood, int tick, int beat, bool isLeft)
    {
        var all = new List<Block>();
        var open = Eyes(12, 2, 3);
        var bodyAndArms = new[] { Body }.Concat(Arms).ToArray();
        switch (mood)
        {
            case Mood.Petted:
                // He leans into the hand, and hearts rise from him in turn.
                var lean = tick / 3 % 2;
                all.AddRange(Legs);
                all.AddRange(Shift(bodyAndArms.Concat(Happy), 0, lean));
                all.Add(R(7, 15 + lean, 1, 1, Red));
                all.Add(R(20, 15 + lean, 1, 1, Red));
                for (var i = 0; i < 3; i++)
                {
                    var rise = (tick + i * 3) % 9;
                    if (rise <= 5) all.AddRange(Heart(new[] { 6, 13, 21 }[i] + rise % 2, 5 - rise));
                }
                break;
            case Mood.Angry:
                all.AddRange(Legs);
                all.AddRange(Shift(bodyAndArms.Concat(Frown), new[] { -1, 0, 1, 0 }[tick % 4], 0));
                if (tick % 6 < 4) all.AddRange(Fume);
                break;
            case Mood.Held:
                // Hangs by the pointer and kicks.
                all.AddRange(Legs.Select((one, i) => R(one.X, 17, 2, 3 + (i + tick) % 2 * 2)));
                all.Add(Body);
                all.AddRange(ArmsHigh);
                all.AddRange(Eyes(11, 3, 5));
                break;
            case Mood.Glide:
                // Both hands at the lines, his legs swing behind.
                all.AddRange(Legs.Select(one => R(one.X + Sway[tick / 2 % 8], 18, 2, 3)));
                all.Add(Body);
                all.AddRange(ArmsHigh);
                all.AddRange(Happy);
                break;
            case Mood.Soar:
                // Arms out, his legs together behind him.
                all.AddRange(new[] { 8, 10, 16, 18 }.Select(x => R(x, 18, 2, 3 + tick / 3 % 2)));
                all.Add(Body);
                all.AddRange(Shift(Arms, 0, -2));
                all.AddRange(Happy);
                break;
            case Mood.Perch:
                // Sits with his legs over the edge and swings them in turn.
                all.Add(Body);
                all.AddRange(Shift(Arms, 0, 3));
                all.AddRange(tick % 30 > 26 ? Eyes(14, 3, 1) : Shift(Eyes(12, 2, 3), tick / 12 % 3 - 1, 0));
                all.AddRange(Legs.Select((one, i) => R(one.X, 18, 2, i % 2 == tick / 3 % 2 ? 4 : 3)));
                break;
            case Mood.Dizzy:
                all.AddRange(Splayed);
                all.Add(R(6, 11, 16, 8));
                all.AddRange(Shift(Arms, 0, 3));
                all.AddRange(Crossed);
                for (var i = 0; i < 3; i++)
                {
                    var star = (tick + i * 4) % 12;
                    all.Add(R(star < 6 ? 5 + star * 3 : 5 + (12 - star) * 3, star < 6 ? 7 : 4, 2, 2, i == 1 ? Blue : Yellow));
                }
                break;
            case Mood.Walk:
                var hop = tick % 2;
                all.AddRange(Legs.Select((one, i) => R(one.X + (i + tick) % 2, 17, 2, 5 - (i + tick) % 2)));
                all.AddRange(Shift(bodyAndArms, 0, -hop));
                all.AddRange(Shift(open, isLeft ? -1 : 1, -hop));
                break;
            case Mood.Kick:
                all.Add(R(3, 16, 2, 4));
                all.AddRange(Legs.Skip(1));
                all.AddRange(Shift(bodyAndArms.Concat(open), 1, 0));
                break;
            case Mood.Eat:
                // Four bites, then he licks his lips.
                var bite = Math.Min(4, beat / 2);
                all.AddRange(Legs);
                all.Add(Body);
                all.AddRange(Shift(Happy, 0, -1));
                all.Add(R(12, 16, 4, 1 + beat % 2, Crumb));
                if (bite < 4) all.AddRange(Cookie(12 + bite, 14, 6 - bite));
                all.Add(R(7, 15, 4, 3));
                all.Add(R(17, 15, 4, 3));
                if (beat % 3 != 0) all.Add(R(9 + beat % 4 * 3, 19, 1, 1, 0xc98a4b));
                break;
            case Mood.Round:
                // Far too many. He sways, and hiccups.
                int sway = new[] { 0, 1, 0, -1 }[tick / 3 % 4], hick = tick % 14 == 0 ? 1 : 0;
                all.AddRange(new[]
                {
                    R(9, 20, 2, 2), R(17, 20, 2, 2),
                    R(3 + sway, 5 - hick, 22, 16 + hick), R(1 + sway, 12, 3, 3), R(24 + sway, 12, 3, 3),
                    R(8 + sway, 10 - hick, 3, 1, Dark), R(17 + sway, 10 - hick, 3, 1, Dark), R(12 + sway, 14, 4, 1, Crumb),
                });
                break;
            case Mood.Yoyo:
                var cord = new[] { 0, 2, 4, 6, 7, 6, 4, 2 }[tick % 8];
                all.AddRange(Legs);
                all.AddRange(new[] { Body, R(4, 13, 3, 3), R(21, 10, 4, 3) });
                all.AddRange(Shift(open, 1, cord > 4 ? 1 : 0));
                all.AddRange(new[] { R(24, 13, 1, cord, White), R(23, 12 + cord, 4, 3, Red), R(24, 13 + cord, 2, 1, Yellow) });
                break;
            case Mood.Fish:
                var wait = tick % 60;
                var hasBite = wait >= 44;
                int dip = wait >= 38 && wait < 44 ? wait % 2 : 0, up = hasBite ? Math.Min(wait - 43, 6) : 0;
                all.AddRange(Shift(Legs.Concat(new[] { Body, R(4, 13, 3, 3) }).Concat(hasBite ? Happy : open), -5, 0));
                all.AddRange(new[]
                {
                    R(16, 12, 3, 3), R(18, 10, 2, 2, Wood), R(20, 8, 2, 2, Wood), R(22, 6, 2, 2, Wood),
                    R(24, 4, 2, 2, Wood), R(25, 6, 1, 12 - up + dip, White),
                });
                all.AddRange(hasBite
                    ? new[]
                    {
                        R(23, 18 - up, 5, 3, Blue), R(22, 17 - up + tick % 2, 1, 5 - tick % 2 * 2, Blue), R(26, 19 - up, 1, 1, White),
                    }
                    : new[] { R(24, 18 + dip, 3, 2, Red), R(24, 20 + dip, 3, 1, White) });
                break;
            case Mood.Dance:
                int step = tick / 2 % 4, drop = step % 2;
                var onLeft = step < 2;
                all.AddRange(Legs.Select((one, i) => i < 2 == onLeft && drop == 0 ? R(one.X, 17, 2, 4) : one));
                all.AddRange(Shift(
                    new[] { Body, onLeft ? R(3, 7, 3, 5) : R(3, 15, 3, 3), onLeft ? R(22, 15, 3, 3) : R(22, 7, 3, 5) }
                        .Concat(Happy).Concat(new[]
                        {
                            R(6, 7, 16, 2, Slate), R(4, 10, 3, 5, Red), R(21, 10, 3, 5, Red), R(5, 8, 1, 2, Slate), R(22, 8, 1, 2, Slate),
                        }), new[] { -1, 0, 1, 0 }[step], drop));
                for (var i = 0; i < 2; i++)
                {
                    int note = (tick + i * 6) % 12, color = i == 0 ? Blue : Yellow;
                    int x = (i == 0 ? 2 : 24) + note / 3 % 2, y = 8 - note * 8 / 12;
                    all.AddRange(new[] { R(x + 1, y, 1, 4, color), R(x + 2, y, 1, 2, color), R(x, y + 3, 2, 2, color) });
                }
                break;
            case Mood.Study:
                // His eyes go along the lines, and now and then he turns the page.
                var page = tick % 48;
                all.AddRange(Legs);
                all.Add(Body);
                all.AddRange(Shift(open, tick / 4 % 2, 0));
                all.AddRange(new[] { 7, 15 }.SelectMany(x => new[]
                {
                    R(x, 10, 6, 1, Slate), R(x, 15, 6, 1, Slate), R(x, 11, 1, 4, Slate), R(x + 5, 11, 1, 4, Slate),
                }));
                all.AddRange(new[]
                {
                    R(13, 12, 2, 1, Slate), R(6, 17, 16, 5, Navy), R(7, 16, 7, 5, White), R(14, 16, 7, 5, 0xe6e9f0),
                });
                all.AddRange(new[] { 17, 19 }.SelectMany(y => new[] { R(8, y, 5, 1, Grey), R(15, y, 5, 1, Grey) }));
                if (page > 43) all.Add(R(20 - (page - 43) * 3, 14, 3, 6, White));
                all.AddRange(new[] { R(4, 17, 3, 3), R(21, 17, 3, 3) });
                break;
            default:
                return Blocks(Mood.Idle, tick);
        }
        return all;
    }
}
