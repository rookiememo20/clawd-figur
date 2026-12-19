using System;
using System.Collections.Generic;
using System.Linq;

/// <summary>
/// His pet on its leash. Knows no window and no clock: all places are points,
/// counted to the left and up from his place at the message box, the pet's own
/// is its right bottom corner.
/// </summary>
public sealed class Leash
{
    public static readonly Spot Rest = new Spot(112, 0);
    public const double Length = 76;
    const double Wide = 32, Gravity = 1000, Flutter = 420, Fastest = 2600;
    /// <summary>The room around it the leash needs, in his pixels; so far from its corner to the left and up.</summary>
    public const int Side = 40, ToLeft = 24, ToTop = 25;
    public enum Gait { Stand, Run, Fly }

    public Spot At { get; private set; }
    public Gait Now { get; private set; }
    double vx, vy, time;

    public Leash() { At = Rest; }

    /// <summary>Its own beat, quicker than his.</summary>
    public int Beat { get { return (int)(time / 0.1); } }
    /// <summary>Whether it needs the quick clock.</summary>
    public bool IsMoving(Toy toy) { return toy.Now != Toy.Phase.Home || !IsAtRest; }
    public bool IsAtRest { get { return At.X == Rest.X && At.Y == Rest.Y; } }

    /// <summary>Where the leash is tied to the pet.</summary>
    public Spot Collar { get { return new Spot(At.X + 16, At.Y + 20); } }

    /// <summary>Where he holds it: at the side nearest to the pet.</summary>
    public Spot HandOf(Toy toy)
    {
        var middle = toy.Dx + Toy.Width / 2;
        return new Spot(middle + Math.Min(30, Math.Max(-30, Collar.X - middle)), toy.Dy + 28);
    }

    /// <summary>It looks at him.</summary>
    public bool IsMirrored(Toy toy) { return Collar.X < toy.Dx + Toy.Width / 2; }

    public void Settle()
    {
        At = Rest;
        Now = Gait.Stand;
        vx = vy = time = 0;
    }

    public void Move(double dt, Toy toy)
    {
        if (!IsMoving(toy) || dt <= 0) return;
        time += dt;
        // Small steps, so that a fast throw does not tear at it.
        var steps = Math.Max(1, (int)Math.Ceiling(dt * 120));
        for (var i = 0; i < steps; i++) Step(dt / steps, toy);
    }

    /// <summary>Where it wants to be: beside him as he sits, behind him as he walks.</summary>
    static Spot? GoalOf(Toy toy)
    {
        if (toy.Now == Toy.Phase.Home) return Rest;
        if (toy.Now == Toy.Phase.Walk || toy.Now == Toy.Phase.Dizzy)
        {
            var behind = toy.IsWalkingLeft ? toy.Dx - Wide : toy.Dx + Toy.Width;
            return new Spot(behind, toy.GroundUnder(behind + Wide / 2));
        }
        if (toy.Now != Toy.Phase.Sit) return null;
        var y = toy.Dy + Toy.Hang;
        foreach (var x in new[] { toy.Dx + Toy.Width, toy.Dx - Wide })
            if (toy.Ledges.Any(one => Math.Abs(one.Y - y) < 2 && one.Right < x + 8 && one.Left > x + 24)) return new Spot(x, y);
        return null;
    }

    void Step(double dt, Toy toy)
    {
        var old = At;
        var goal = GoalOf(toy);
        double x = At.X, y = At.Y;
        // Held under his place there is nothing to stand on.
        var ground = toy.GroundUnder(At.X + Wide / 2);
        var floor = goal != null ? goal.Value.Y : toy.Dy < ground ? double.NegativeInfinity : ground;
        if (goal != null)
        {
            double way = goal.Value.X - x, most = Math.Min(900, Math.Max(120, Math.Abs(way) * 4)) * dt;
            x += Math.Max(-most, Math.Min(most, way));
            vx = 0;
        }
        else if (y <= floor)
        {
            // On the ground it runs along under him.
            var way = toy.Dx + 40 - x;
            if (Math.Abs(way) > 50) x += (way < 0 ? -1 : 1) * Math.Min(900, Math.Max(160, Math.Abs(way) * 5)) * dt;
            vx = 0;
        }
        else
        {
            vx *= Math.Exp(-1.2 * dt);
            x += vx * dt;
        }
        if (y < floor)
        {
            y = Math.Min(floor, y + 480 * dt);
            vy = 0;
        }
        else if (y > floor)
        {
            vy = Math.Max(-Flutter, vy - Gravity * dt) * Math.Exp(-0.6 * dt);
            y = Math.Max(floor, y + vy * dt);
        }
        At = new Spot(x, y);
        // No farther from him than the leash is long.
        var hand = HandOf(toy);
        double across = Collar.X - hand.X, up = Collar.Y - hand.Y, far = Math.Sqrt(across * across + up * up);
        if (far > Length)
        {
            var part = Length / far;
            x += across * (part - 1);
            y += up * (part - 1);
            if (y < floor && old.Y >= floor) y = floor;
            At = new Spot(x, y);
        }
        vx = (x - old.X) / dt;
        vy = (y - old.Y) / dt;
        var fast = Math.Sqrt(vx * vx + vy * vy);
        if (fast > Fastest) { vx *= Fastest / fast; vy *= Fastest / fast; }
        Now = Math.Abs(y - floor) > 1 ? Gait.Fly : Math.Abs(vx) > 20 ? Gait.Run : Gait.Stand;
        if (toy.Now == Toy.Phase.Home && IsAtRest) Settle();
    }

    /// <summary>The leash in his pixels, in the room around the pet; slack it hangs through.</summary>
    public List<Block> Line(Toy toy)
    {
        var all = new List<Block>();
        Spot from = HandOf(toy), to = Collar;
        double x = to.X - from.X, y = to.Y - from.Y, far = Math.Sqrt(x * x + y * y);
        if (far >= Length + 12) return all;
        double sag = 0.35 * Math.Sqrt(Math.Max(0, Length * Length - far * far)), ground = Math.Min(At.Y, toy.Dy) + 2;
        for (var i = 0; i <= 48; i++)
        {
            var part = i / 48.0;
            double left = from.X + x * part, up = Math.Max(ground, from.Y + y * part - 4 * sag * part * (1 - part));
            int column = (int)Math.Floor((At.X + ToLeft * 4 - left) / 4), row = (int)Math.Floor((At.Y + ToTop * 4 - up) / 4);
            if (all.Count == 0 || all[all.Count - 1].X != column || all[all.Count - 1].Y != row) all.Add(new Block(column, row, 1, 1, Scene.LeashColor));
        }
        return all;
    }

    /// <summary>All of it, in a room of 40 by 40 of his pixels.</summary>
    public List<Block> Blocks(Toy toy, int tick, int stage, int hop, bool isAsleep)
    {
        var all = Line(toy);
        var isMirrored = IsMirrored(toy);
        foreach (var one in Scene.Leashed(tick, stage, hop, isAsleep, Now, Beat))
            all.Add(new Block((isMirrored ? 8 - one.X - one.W : one.X) + 16, one.Y + 3, one.W, one.H, one.Color));
        return all;
    }
}

public static partial class Scene
{
    public const int LeashColor = 0xd63b4b;

    /// <summary>The pet in its harness, on a ground of 8 by 22 like all that stands beside him.</summary>
    public static List<Block> Leashed(int tick, int stage, int hop, bool isAsleep, Leash.Gait gait, int beat)
    {
        if (stage == 1)
        {
            // An egg can only wobble.
            var shake = gait != Leash.Gait.Stand ? beat % 2 : tick % 40 < 6 || hop > 0 ? tick % 2 : 0;
            var egg = Standing(Thing.Pet, 20, 1, hop, isAsleep);
            if (hop == 0) egg = Shift(egg, shake, 0).ToList();
            egg.Add(R(shake, 19, 7, 1, LeashColor));
            return egg;
        }
        List<Block> all;
        if (gait == Leash.Gait.Stand)
        {
            all = Standing(Thing.Pet, tick, stage, hop, isAsleep);
            all.Add(R(4, 17 - (hop > 0 ? 2 * (hop % 2) : 0), 1, 3, LeashColor));
            return all;
        }
        var isUp = beat % 2 == 1;
        if (gait == Leash.Gait.Run)
        {
            all = Shift(Bird(stage >= 3, isUp ? 1 : 0, 0, false, isUp ? 1 : 2, isUp ? 2 : 1), 0, isUp ? -1 : 0).ToList();
            all.Add(R(4, isUp ? 16 : 17, 1, 3, LeashColor));
            return all;
        }
        all = Bird(stage >= 3, isUp ? 3 : -1, 0, false, 1, 1);
        all.Add(R(4, 17, 1, 3, LeashColor));
        return all;
    }
}
