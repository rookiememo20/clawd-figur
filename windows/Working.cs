using System;
using System.Collections.Generic;
using System.Linq;

/// <summary>What he does as Claude works with its tools, told by the mod.</summary>
public static partial class Scene
{
    const int Brick = 0xc4553d, Soot = 0x3a3633;

    static readonly Block[] Magnifier =
    {
        R(15, 10, 6, 1, Slate), R(15, 15, 6, 1, Slate), R(14, 11, 1, 4, Slate), R(21, 11, 1, 4, Slate),
        R(15, 11, 6, 4, Glass), R(17, 11, 3, 4, 0x2b1d18), R(17, 11, 1, 1, White), R(21, 15, 2, 2, Wood),
        R(23, 17, 2, 2, Wood),
    };
    static readonly Block[] Helmet =
    {
        R(5, 6, 10, 1, Yellow), R(4, 7, 12, 2, Yellow), R(9, 5, 2, 4, 0xe0a91f), R(2, 9, 16, 1, 0xe0a91f),
    };
    /// <summary>Bottom row first, each brick from the ground up.</summary>
    static readonly Block[] Bricks =
    {
        R(22, 20, 2, 2, Brick), R(25, 20, 2, 2, Brick), R(23, 17, 3, 2, Brick),
        R(22, 14, 2, 2, Brick), R(25, 14, 2, 2, Brick), R(23, 11, 3, 2, Brick),
    };

    static IEnumerable<Block> Flask(int color, int tick)
    {
        return new[]
        {
            R(12, 13, 4, 1, Glass), R(13, 14, 2, 2, Glass), R(12, 16, 4, 1, Glass), R(11, 17, 6, 1, color),
            R(10, 18, 8, 4, color), R(11 + tick % 3 * 2, 19, 1, 1, White), R(15 - tick % 2 * 3, 20, 1, 1, White),
        };
    }

    static List<Block> Working(Mood mood, int tick)
    {
        var all = new List<Block>();
        var open = Eyes(12, 2, 3);
        switch (mood)
        {
            case Mood.Search:
                // To and fro, with a big eye behind the glass.
                var way = tick / 2 % 12;
                var him = Legs.Select((one, i) => R(one.X, 17, 2, 5 - (i + tick % 2) % 2)).Concat(new[] { Body, R(4, 13, 3, 3) })
                    .Concat(open).Concat(Magnifier).Concat(new[] { R(22, 17, 3, 3) });
                all.AddRange(Shift(him, way < 6 ? way - 3 : 9 - way, 0));
                break;
            case Mood.Surf:
                var rise = new[] { 0, 1, 2, 1 }[tick / 2 % 4];
                all.Add(R(0, 21, 28, 1, Navy));
                for (var i = 0; i < 5; i++)
                {
                    var x = (i * 7 - tick % 8 + 35) % 35 - 4;
                    all.AddRange(new[] { R(x, 20, 4, 2, Blue), R(x, 19, 2, 1, White) }.Where(one => one.X >= 0 && one.X + one.W <= Width));
                }
                all.AddRange(Shift(new[] { 8, 11, 15, 18 }.Select(x => R(x, 15, 2, 4))
                    .Concat(new[] { R(6, 7, 16, 9), R(3, 10 - tick % 2, 4, 3), R(21, 9 + tick % 2, 4, 3) }).Concat(Eyes(10, 2, 3))
                    .Concat(new[] { R(3, 18, 22, 2, Yellow), R(5, 19, 18, 1, Red) }), 0, 1 - rise));
                all.Add(R(26 - tick % 3, 15 - rise, 1, 1, White));
                all.Add(R(25, 12 + tick % 4, 1, 1, Glass));
                break;
            case Mood.Build:
            case Mood.Wreck:
                // A wall goes up beside him, or comes down.
                var done = tick / 4 % 8;
                var count = mood == Mood.Build ? Math.Min(done + 1, 6) : Math.Max(6 - done, 0);
                all.AddRange(Bricks.Take(count));
                if (mood == Mood.Wreck && count < 6) all.Add(R(22 + tick % 4, 12 + tick % 4 * 2, 2, 2, Brick));
                all.AddRange(Shift(Legs.Concat(new[] { Body, R(4, 13, 3, 3) }).Concat(open), -4, 0));
                all.AddRange(Helmet);
                all.AddRange(tick % 4 < 2
                    ? new[] { R(17, 13, 3, 3), R(19, 12, 3, 1, Wood), R(21, 10, 2, 5, Slate) }
                    : new[] { R(17, 9, 3, 4), R(18, 6, 1, 4, Wood), R(16, 4, 5, 2, Slate) });
                break;
            case Mood.Lab:
                var color = new[] { Blue, 0xc77dff, Red, Orange }[tick / 5 % 4];
                all.AddRange(Legs);
                all.Add(Body);
                all.AddRange(Shift(open, 0, -2));
                all.Add(R(5, 16 + tick % 2, 4, 3));
                all.Add(R(19, 17 - tick % 2, 4, 3));
                all.AddRange(Flask(color, tick));
                for (var i = 0; i < 3; i++)
                {
                    int up = (tick + i * 3) % 9, size = i == 1 ? 2 : 1;
                    all.Add(R(12 + (i * 2 + up) % 4, 11 - up, size, size, color));
                }
                break;
            case Mood.Glow:
                var rays = new[] { new[] { 1, 8 }, new[] { 3, 3 }, new[] { 13, 1 }, new[] { 23, 3 }, new[] { 26, 8 } };
                all.AddRange(rays.Where((one, i) => (i + tick) % 2 == 0).Select(one => R(one[0], one[1], 2, 2, Green)));
                all.AddRange(Legs);
                all.AddRange(Shift(new[] { Body }.Concat(Shift(Happy, 0, -2)), 0, tick % 4 == 1 ? -1 : 0));
                all.Add(R(5, 16, 4, 3));
                all.Add(R(19, 16, 4, 3));
                all.AddRange(Flask(Green, tick));
                break;
            default:
                var drift = tick % 10;
                all.AddRange(Splayed);
                all.AddRange(new[] { Body, R(4, 14, 3, 3), R(21, 14, 3, 3) });
                all.AddRange(new[] { 7, 11, 14, 18 }.Select((x, i) => R(x, 8 - i % 2, 2, 2, Soot)));
                all.AddRange(new[] { R(6, 9, 16, 1, Soot), R(6, 10, 4, 2, Soot), R(18, 15, 4, 3, Soot), R(7, 16, 3, 2, Soot), R(13, 13, 2, 2, Soot) });
                if (tick % 8 == 7) all.AddRange(Eyes(14, 3, 1));
                else
                {
                    all.AddRange(Eyes(11, 3, 5).Select(one => R(one.X, one.Y, one.W, one.H, White)));
                    all.AddRange(new[] { R(9, 13, 1, 2, Dark), R(18, 13, 1, 2, Dark) });
                }
                all.AddRange(new[]
                {
                    R(6 - drift % 3, 5 - drift / 3, 5, 4, Smoke), R(12, 3 - drift / 4, 6, 5, 0xa5a19b),
                    R(18 + drift % 3, 5 - drift / 3, 4, 4, Smoke),
                });
                break;
        }
        return all;
    }
}
