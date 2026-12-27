using System;
using System.Collections.Generic;
using System.Linq;

/// <summary>
/// What some costumes can do. The rubber ones bounce
/// off everything after a throw and swing their arms, the comet fires a beam.
/// Knows no window; places are points like in Toy.
/// </summary>
public sealed class Power
{
    public enum Kind { None, Ball, Turbo, Comet }
    public enum Side { Left, Right, Top, Bottom }
    /// <summary>So long he bounces, in seconds, and how fast.</summary>
    public const double BallLasts = 5, TurboLasts = 6, BallFast = 1700, TurboFast = 2300;
    /// <summary>Three throws within so many ticks of 0.15 seconds make him turbo, for so many, and tired after.</summary>
    public const int ThrowsIn = 270, TurboFor = 134, TiredFor = 24, Flash = 8;
    public const double Squashed = 0.18, Burst = 0.3, Charge = 0.9, Beam = 1.0, Reach = 120;
    /// <summary>The room around him his arms and the beam need, in points, and where his right bottom corner is in it.</summary>
    public const int RoomWide = 440, RoomHigh = 252, CornerX = 84, CornerY = 96;

    public struct Arm { public double X, Y, Vx, Vy; }

    /// <summary>By his costume.</summary>
    public Kind Worn;
    public double Left { get; private set; }
    public Side HitSide { get; private set; }
    /// <summary>Seconds since he struck, and since he began to charge; null where he does not.</summary>
    public double? HitAgo { get; private set; }
    public double? Blast { get; private set; }
    public Arm[] Arms { get; private set; }
    List<int> thrown = new List<int>();
    int? turboFrom;

    public static Kind KindOf(string id) { return id == "flummi" ? Kind.Ball : id == "turboflummi" ? Kind.Turbo : id == "komet" ? Kind.Comet : Kind.None; }

    public bool IsTurbo(int tick) { return Worn == Kind.Ball && turboFrom != null && tick - turboFrom < TurboFor; }
    public bool IsTired(int tick) { return Worn == Kind.Ball && turboFrom != null && tick - turboFrom >= TurboFor && tick - turboFrom < TurboFor + TiredFor; }
    public Kind KindAt(int tick) { return IsTurbo(tick) ? Kind.Turbo : Worn; }
    /// <summary>What he looks like instead of his costume; he flickers as he changes.</summary>
    public string Disguise(int tick) { return IsTurbo(tick) && (tick - turboFrom >= Flash || (tick - turboFrom) % 2 == 0) ? "turboflummi" : null; }
    public bool IsRubber { get { return Worn == Kind.Ball || Worn == Kind.Turbo; } }
    public bool IsBouncing { get { return Left > 0; } }
    public bool IsBusy { get { return IsBouncing || Blast != null || Arms != null || HitAgo != null; } }

    public void Stop() { Left = 0; HitAgo = Blast = null; Arms = null; }

    public void ThrowOff(int tick)
    {
        if (!IsRubber) return;
        thrown = thrown.Where(one => tick - one < ThrowsIn).Concat(new[] { tick }).ToList();
        if (Worn == Kind.Ball && thrown.Count >= 3 && !IsTurbo(tick)) { turboFrom = tick; thrown.Clear(); }
        Left = KindAt(tick) == Kind.Turbo ? TurboLasts : BallLasts;
    }
    public void Fire() { if (Worn == Kind.Comet && Blast == null) Blast = 0; }
    public void Bump(Side side) { HitSide = side; HitAgo = 0; }
    public double SpeedAt(int tick) { return KindAt(tick) == Kind.Turbo ? TurboFast : BallFast; }

    /// <summary>Where an arm begins, and where its hand hangs as he is still. 0 is the left one on the screen.</summary>
    static Spot Shoulder(int n, double dx, double dy) { return new Spot(dx + (n == 0 ? 86 : 26), dy + 30); }
    static Spot Rest(int n, double dx, double dy) { return new Spot(dx + (n == 0 ? 106 : 6), dy + 18); }

    /// <summary>`isLoose` as he is in the hand or in the air: then his arms fly after him.</summary>
    public void Move(double dt, double dx, double dy, bool isLoose)
    {
        Left = Math.Max(0, Left - dt);
        if (HitAgo != null) HitAgo = HitAgo + dt < Burst ? HitAgo + dt : null;
        if (Blast != null) Blast = Blast + dt < Charge + Beam ? Blast + dt : null;
        if (!IsRubber || !isLoose) { Arms = null; return; }
        var all = Arms ?? Enumerable.Range(0, 2).Select(n => { var at = Rest(n, dx, dy); return new Arm { X = at.X, Y = at.Y }; }).ToArray();
        var steps = Math.Max(1, (int)Math.Ceiling(dt * 120));
        var part = dt / steps;
        for (var n = 0; n < 2; n++)
        {
            Spot rest = Rest(n, dx, dy), from = Shoulder(n, dx, dy);
            for (var i = 0; i < steps; i++)
            {
                all[n].Vx += ((rest.X - all[n].X) * 130 - all[n].Vx * 6) * part;
                all[n].Vy += ((rest.Y - all[n].Y) * 130 - all[n].Vy * 6) * part;
                all[n].X += all[n].Vx * part;
                all[n].Y += all[n].Vy * part;
                // Rubber gives, but not without end.
                double x = all[n].X - from.X, y = all[n].Y - from.Y, far = Math.Sqrt(x * x + y * y);
                if (far <= Reach) continue;
                all[n].X = from.X + x * Reach / far;
                all[n].Y = from.Y + y * Reach / far;
                all[n].Vx *= 0.9;
                all[n].Vy *= 0.9;
            }
        }
        Arms = all;
    }

    // Pictures, on the grid twice as fine as the scene's: 2 points each.

    /// <summary>Pressed flat against what he hit.</summary>
    public List<Block> Squash(List<Block> blocks)
    {
        if (HitAgo == null || HitAgo >= Squashed) return blocks;
        var much = Math.Sin(Math.PI * HitAgo.Value / Squashed) * 0.4;
        var isSide = HitSide == Side.Left || HitSide == Side.Right;
        double wide = isSide ? 1 - much : 1 + much * 0.4, tall = isSide ? 1 + much * 0.3 : 1 - much;
        double x = HitSide == Side.Left ? 12 : HitSide == Side.Right ? 44 : 28, y = HitSide == Side.Top ? 18 : 44;
        Func<int, int> across = at => (int)Math.Round(x + (at - x) * wide, MidpointRounding.AwayFromZero), down = at => (int)Math.Round(y + (at - y) * tall, MidpointRounding.AwayFromZero);
        return blocks.Select(one => new Block(across(one.X), down(one.Y), across(one.X + one.W) - across(one.X), down(one.Y + one.H) - down(one.Y), one.Color)).Where(one => one.W > 0 && one.H > 0).ToList();
    }

    /// <summary>His own arms are left out while the long ones are there.</summary>
    public List<Block> Bare(List<Block> him) { return Arms == null ? him : him.Where(one => !(one.Color == Scene.Skin && one.W == 3)).ToList(); }

    /// <summary>All that is around him, in a room of 220 by 126.</summary>
    public List<Block> Blocks(double dx, double dy, int tick)
    {
        var isTurbo = KindAt(tick) == Kind.Turbo;
        Func<double, double, int[]> cell = (x, y) => new[] { (int)Math.Floor((RoomWide - CornerX - (x - dx)) / 2), (int)Math.Floor((RoomHigh - CornerY - (y - dy)) / 2) };
        var all = new List<Block>();
        for (var n = 0; Arms != null && n < 2; n++)
        {
            int skin = isTurbo ? 0x2a1a6b : 0x25b7b0, edge = isTurbo ? 0xc6ff3d : 0x12716f, fist = isTurbo ? 0xc6ff3d : 0xf0509a, light = isTurbo ? 0xf6ffb8 : 0xffffff;
            var arm = Arms[n];
            // From inside him, so that it holds on to him pressed flat too.
            var root = Shoulder(n, dx, dy);
            var from = new Spot(root.X + (n == 0 ? -24 : 24), root.Y);
            var line = new List<int[]>();
            for (var i = 0; i <= 60; i++)
            {
                double part = i / 60.0, sag = 10 * part * (1 - part);
                var it = cell(from.X + (arm.X - from.X) * part, from.Y + (arm.Y - from.Y) * part - sag);
                if (line.Count == 0 || line[line.Count - 1][0] != it[0] || line[line.Count - 1][1] != it[1]) line.Add(it);
            }
            all.AddRange(line.Select(one => new Block(one[0] - 3, one[1] - 3, 6, 6, edge)));
            all.AddRange(line.Select(one => new Block(one[0] - 2, one[1] - 2, 4, 4, skin)));
            var at = cell(arm.X, arm.Y);
            all.AddRange(Round(at[0], at[1], 5, fist));
            all.Add(new Block(at[0] - 3, at[1] - 3, 2, 2, light));
        }
        if (HitAgo != null && isTurbo)
        {
            // Lightning where he struck.
            var at = HitSide == Side.Left ? cell(dx + 100, dy + 30) : HitSide == Side.Right ? cell(dx + 12, dy + 30) : HitSide == Side.Top ? cell(dx + 56, dy + 58) : cell(dx + 56, dy);
            var far = 8 + (int)(HitAgo.Value / Burst * 26);
            int[] ways = { 1, 0, -1, 0, 0, 1, 0, -1, 1, 1, -1, 1, 1, -1, -1, -1 };
            for (var n = 0; n < 8; n++)
                for (var step = Math.Max(4, far - 14); step < far; step += 2)
                {
                    int x = ways[2 * n], y = ways[2 * n + 1], zig = step / 4 % 2 == 0 ? 2 : -2, slow = x != 0 && y != 0 ? 3 : 4;
                    all.Add(new Block(at[0] + x * step * slow / 4 + (x == 0 ? zig : 0), at[1] + y * step * slow / 4 + (y == 0 ? zig : 0), 3, 3, n % 2 == 0 ? 0xc6ff3d : 0xff5fd2));
                }
        }
        if (Blast != null) { var at = cell(dx + 104, dy + 28); all.AddRange(Comet(Blast.Value, at[0], at[1])); }
        return all;
    }

    static IEnumerable<Block> Round(int x, int y, int size, int color)
    {
        for (var row = -size; row < size; row++)
        {
            var half = (int)Math.Round(Math.Sqrt(size * size - (row + 0.5) * (row + 0.5)), MidpointRounding.AwayFromZero);
            yield return new Block(x - half, y + row, 2 * half, 1, color);
        }
    }

    /// <summary>First a ball that grows and draws in sparks, then a comet with its tail, off to the left.</summary>
    static List<Block> Comet(double time, int x, int y)
    {
        const int pink = 0xe5459b, violet = 0x7a4be0, gold = 0xffd45c, white = 0xffffff;
        var all = new List<Block>();
        if (time < Charge)
        {
            var grown = time / Charge;
            var size = 2 + (int)(grown * 7);
            for (var n = 0; n < 8; n++)
            {
                double turn = n * Math.PI / 4 + time * 3, far = 26 * (1 - (grown * 2 + n / 8.0) % 1) + 4;
                all.Add(new Block(x + (int)(Math.Cos(turn) * far), y + (int)(Math.Sin(turn) * far), 2, 2, n % 2 == 0 ? gold : pink));
            }
            all.AddRange(Round(x, y, size + 2, violet).Concat(Round(x, y, size, pink)).Concat(Round(x, y, Math.Max(1, size - 2), gold)).Concat(Round(x, y, Math.Max(1, size - 5), white)));
            return all;
        }
        var part = (time - Charge) / Beam;
        var head = Math.Max(14, x - (int)(Math.Min(1, part * 2.5) * 118));
        var tail = x - (int)(Math.Max(0, part - 0.6) / 0.4 * (x - head));
        if (tail <= head) return all;
        int[] halves = { 8, 6, 4, 2 }, colors = { violet, pink, gold, white };
        for (var n = 0; n < 4; n++)
            for (var at = head; at < tail; at += 4)
            {
                // Wide at its head, thin at its end, and it ripples.
                var thick = Math.Max(1, halves[n] * (tail - at + 30) / (tail - head + 30) + (halves[n] > 2 ? (at / 4 + (int)(time * 30)) % 3 - 1 : 0));
                all.Add(new Block(at, y - thick, Math.Min(4, tail - at), 2 * thick, colors[n]));
            }
        all.AddRange(Round(head, y, 12, violet).Concat(Round(head, y, 10, pink)).Concat(Round(head, y, 7, gold)).Concat(Round(head, y, 4, white)));
        return all;
    }
}
