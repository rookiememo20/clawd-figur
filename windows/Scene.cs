using System.Collections.Generic;
using System.Linq;

public enum Mood
{
    Idle, Asleep, Work, Cheer, Shock, Wave, Spent, Vacuum, Yoyo, Fish, Dance, Study, LevelUp,
    // Under the pointer.
    Petted, Angry, Held, Dizzy, Walk, Eat, Round, Kick,
    // On his way home through the air, and on a window.
    Glide, Soar, Perch,
    // What he builds in each season.
    Snowman, Garden, Beach, Leaves,
    // At the edge of the screen, as it is done, as it failed, and worn out.
    Peek, Startle, Pant,
    // With Claude's tools, in the Code tab.
    Search, Surf, Build, Wreck, Lab, Glow, Puff,
}

/// <summary>One flat rectangle, in pixels of a 28 x 22 canvas, y down.</summary>
public struct Block
{
    public readonly int X, Y, W, H, Color;

    public Block(int x, int y, int w, int h, int color = Scene.Skin)
    {
        X = x; Y = y; W = w; H = h; Color = color;
    }

    public Block Moved(int dx, int dy) { return new Block(X + dx, Y + dy, W, H, Color); }
}

public static partial class Scene
{
    public const int Width = 28, Height = 22;
    public const int Skin = 0xd97757;
    public const int Dark = 0x1f1411;
    const int Blue = 0x7aa7f0, Red = 0xf2545b, Yellow = 0xffc83d, Green = 0x5cc26a, Grey = 0x8e9bb3, Slate = 0x5d6a84;

    static readonly Block Body = new Block(6, 9, 16, 10);
    static readonly Block[] Legs = new[] { 7, 10, 16, 19 }.Select(x => new Block(x, 17, 2, 5)).ToArray();
    static readonly Block[] Splayed =
        new[] { 6, 10, 16, 20 }.Select(x => new Block(x, 17, 2, 4))
        .Concat(new[] { 5, 9, 17, 21 }.Select(x => new Block(x, 21, 2, 1))).ToArray();
    static readonly Block[] Arms = { new Block(4, 13, 3, 3), new Block(21, 13, 3, 3) };
    static readonly Block[] ArmsHigh = { new Block(4, 8, 3, 5), new Block(21, 8, 3, 5) };
    static readonly Block[] Happy = new[] { 8, 16 }.SelectMany(x => new[]
    {
        new Block(x + 1, 12, 2, 1, Dark),
        new Block(x, 13, 1, 1, Dark),
        new Block(x + 3, 13, 1, 1, Dark),
    }).ToArray();
    static readonly Block[] Laptop =
    {
        new Block(8, 16, 12, 5, 0x8e9bb3),
        new Block(13, 17, 2, 2, 0xf6e6d8),
        new Block(8, 20, 12, 1, 0x5d6a84),
        new Block(3, 21, 22, 1, 0x8e9bb3),
    };
    static readonly Block[] Confetti =
    {
        new Block(2, 5, 1, 1, Yellow), new Block(6, 2, 1, 1, Red),
        new Block(10, 0, 1, 1, Blue), new Block(18, 1, 1, 1, Green),
        new Block(22, 3, 1, 1, Yellow), new Block(26, 6, 1, 1, Red),
        new Block(1, 12, 1, 1, Blue), new Block(26, 14, 1, 1, Green),
    };

    static readonly Block[] Battery =
    {
        new Block(9, 2, 9, 5, Grey), new Block(18, 3, 1, 3, Grey), new Block(10, 3, 7, 3, Dark),
    };
    static readonly Block[] Tired = new[] { 8, 16 }.SelectMany(x => new[]
    {
        new Block(x, 15, 4, 1, Dark), new Block(x + 1, 16, 2, 1, Dark),
    }).ToArray();
    static readonly Block[] Cleaner =
    {
        new Block(9, 11, 2, 3, Slate), new Block(7, 12, 3, 3, Red),
        new Block(6, 14, 3, 3, Red), new Block(5, 16, 3, 2, Red),
        new Block(4, 18, 3, 2, Slate), new Block(1, 20, 8, 2, Grey),
    };
    /// <summary>Lines of the chat, each from its own place down into the nozzle.</summary>
    static readonly Block[] Lines =
    {
        new Block(0, 0, 6, 1, Blue), new Block(7, 0, 6, 1, Yellow),
        new Block(0, 5, 6, 1, Green), new Block(4, 3, 6, 1, Red),
    };

    static Block[] Eyes(int y, int w, int h)
    {
        return new[] { new Block(w == 3 ? 8 : 9, y, w, h, Dark), new Block(17, y, w, h, Dark) };
    }

    static IEnumerable<Block> LetterZ(int x, int y, int size)
    {
        yield return new Block(x, y, size, 1, Blue);
        for (var i = 0; i < size - 2; i++) yield return new Block(x + size - 2 - i, y + 1 + i, 1, 1, Blue);
        yield return new Block(x, y + size - 1, size, 1, Blue);
    }

    static IEnumerable<Block> Shift(IEnumerable<Block> blocks, int dx, int dy)
    {
        return blocks.Select(one => one.Moved(dx, dy));
    }

    /// <summary>In the order of the seasons.</summary>
    public static readonly Mood[] Outside = { Mood.Snowman, Mood.Garden, Mood.Beach, Mood.Leaves };

    /// <summary>What the show in the menu goes through.</summary>
    public static readonly Mood[] Show =
    {
        Mood.Idle, Mood.Asleep, Mood.Work, Mood.Cheer, Mood.Shock, Mood.Wave,
        Mood.Spent, Mood.Vacuum, Mood.Yoyo, Mood.Fish, Mood.Dance, Mood.Study,
        Mood.Snowman, Mood.Garden, Mood.Beach, Mood.Leaves,
    };

    /// <summary>Back to front. Tick 0 is also the still picture without animation.</summary>
    public static List<Block> Blocks(Mood mood, int tick, int beat = 0, bool isLeft = false)
    {
        if (mood >= Mood.Search) return Working(mood, tick);
        if (Outside.Contains(mood)) return Built(mood, tick);
        var all = new List<Block>();
        switch (mood)
        {
            case Mood.Idle:
                all.AddRange(Legs);
                all.AddRange(Shift(new[] { Body }.Concat(Arms)
                    .Concat(tick % 30 == 29 ? Eyes(14, 3, 1) : Eyes(12, 2, 3)), 0, tick / 10 % 2));
                break;
            case Mood.Asleep:
                int breath = tick / 12 % 2, rise = tick / 5 % 4, up = rise > 0 ? 1 : 0;
                all.Add(new Block(6, 12 + breath, 16, 10 - breath));
                all.AddRange(Shift(Arms.Concat(Eyes(14, 3, 1)), 0, 3));
                all.AddRange(LetterZ(20, 8 - up, 3));
                if (rise != 3) all.AddRange(LetterZ(23, 2 - up, 4));
                break;
            case Mood.Work:
                var tap = tick % 2;
                all.AddRange(Legs);
                all.Add(Body);
                all.AddRange(Shift(Eyes(12, 2, 3), tick / 8 % 2, 0));
                all.AddRange(Laptop);
                all.Add(new Block(4, 17 - tap, 3, 3));
                all.Add(new Block(21, 16 + tap, 3, 3));
                break;
            case Mood.Cheer:
            case Mood.LevelUp:
                var jump = new[] { 0, 2, 3, 1 }[tick % 4];
                all.AddRange(Confetti.Select((bit, i) => bit.Moved(0, (tick + i * 2) % 7)));
                all.AddRange(Shift(Legs.Concat(new[] { Body }).Concat(ArmsHigh).Concat(Happy), 0, -jump));
                break;
            case Mood.Shock:
                all.AddRange(Shift(Splayed.Concat(new[] { Body }).Concat(ArmsHigh).Concat(Eyes(11, 3, 5)), tick % 2, 0));
                if (tick % 6 < 4)
                {
                    all.Add(new Block(25, 1, 2, 3, Red));
                    all.Add(new Block(25, 5, 2, 1, Red));
                }
                break;
            case Mood.Wave:
                all.AddRange(Legs);
                all.Add(Body);
                all.Add(new Block(4, 13, 3, 3));
                all.Add(tick / 2 % 2 == 0 ? new Block(21, 7, 3, 6) : new Block(21, 11, 5, 2));
                all.AddRange(Eyes(12, 2, 3));
                break;
            case Mood.Peek:
                // He waves with the arm that is on the screen, and blinks now and then.
                all.AddRange(Legs);
                all.Add(Body);
                all.Add(tick / 2 % 2 == 0 ? new Block(4, 7, 3, 6) : new Block(2, 11, 5, 2));
                all.Add(Arms[1]);
                all.AddRange(tick % 20 == 17 ? Eyes(13, 2, 1) : Eyes(12, 2, 3));
                break;
            case Mood.Startle:
                all.AddRange(Legs);
                all.Add(Body);
                all.Add(new Block(4, 7 + tick / 2 % 2, 3, 6));
                all.Add(ArmsHigh[1]);
                all.AddRange(Eyes(11, 3, 5));
                break;
            case Mood.Pant:
                all.AddRange(Legs);
                all.Add(Body);
                all.Add(tick / 2 % 2 == 0 ? new Block(4, 7, 3, 6) : new Block(2, 11, 5, 2));
                all.Add(Arms[1]);
                all.AddRange(Shift(Tired, 0, -2));
                all.Add(new Block(8, 9 + tick / 2 % 3, 1, 2, Blue));
                break;
            case Mood.Spent:
                // He shakes his head for a while, then only breathes.
                var shake = tick % 28;
                var turn = shake < 16 ? new[] { -1, -2, -1, 0, 1, 2, 1, 0 }[shake % 8] : 0;
                var sag = shake >= 16 && shake / 4 % 2 == 1 ? 1 : 0;
                all.AddRange(Battery);
                if (tick / 4 % 2 == 0) all.Add(new Block(10, 3, 1, 3, Red));
                all.AddRange(Legs.Select(one => new Block(one.X, 18, 2, 4)));
                all.Add(new Block(6 + turn, 12 + sag, 16, 8 - sag));
                all.Add(new Block(4 + turn, 16 + sag, 3, 5 - sag));
                all.Add(new Block(21 + turn, 16 + sag, 3, 5 - sag));
                all.Add(new Block(25, 10 + tick / 2 % 6, 1, 2, Blue));
                all.AddRange(Shift(Tired, turn * 3 / 2, sag));
                break;
            case Mood.Vacuum:
                // The lines shrink on their way in, and each one swells him a little.
                int push = tick / 2 % 2, gulp = tick % 4 == 3 ? 1 : 0;
                all.AddRange(Lines.Select((line, i) =>
                {
                    var way = (tick + i * 4) % 16 / 2;
                    return new Block(line.X + (2 - line.X) * way / 7, line.Y + (19 - line.Y) * way / 7,
                        6 - way * 5 / 7, 1, line.Color);
                }));
                all.AddRange(Shift(Cleaner, -push, 0));
                all.AddRange(new[] { 13, 16, 21, 24 }.Select(x => new Block(x, 17, 2, 5)));
                all.Add(new Block(12, 9 - gulp, 15, 10 + gulp));
                all.Add(new Block(10 - push, 12, 3 + push, 3));
                all.Add(new Block(14, 12, 2, 3, Dark));
                all.Add(new Block(21, 12, 2, 3, Dark));
                break;
            default: return Moving(mood, tick, beat, isLeft);
        }
        return all;
    }
}
