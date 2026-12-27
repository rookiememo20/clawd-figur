using System;
using System.Collections.Generic;
using System.Linq;

/// <summary>A place in points, counted to the left and up from his place at the message box.</summary>
public struct Spot
{
    public readonly double X, Y;
    public Spot(double x, double y) { X = x; Y = y; }
}

/// <summary>
/// What he does under the pointer, and his ball game. Knows no window and no
/// clock; a point is a quarter of one of his pixels.
/// </summary>
public sealed class Toy
{
    public const double Width = 112, Height = 88, Frame = 1.0 / 30;
    const double Gravity = 1230, Pace = 90, Stroke = 72;
    // Waits in ticks of 0.15 seconds, and how much stroking he needs to feel it.
    public const int EatTicks = 11, AngryTicks = 18, LingerTicks = 14;
    const int PetTicks = 9, DizzyTicks = 8, ClicksIn = 20, TooMany = 5, OfferTicks = 4, FullIn = 200, Full = 5, RoundTicks = 42;
    /// <summary>From this speed on letting go is a throw, and none is faster than the last.</summary>
    const double Thrown = 650, Fastest = 2400, TrailFor = 0.12;
    /// <summary>So high over the ground the parachute opens, and how fast he comes down on it.</summary>
    const double ChuteFrom = 260;
    public const double ChuteSpeed = 150;
    const double JetSpeed = 700, WingSpeed = 450;
    /// <summary>On a window he sits for a while, his legs hanging over its edge.</summary>
    const int SitTicks = 40;
    public const double Hang = 12;
    /// <summary>Leaping: how far past the border of a screen, how high, and how far before a hurdle.</summary>
    const double Over = 60, High = 60, Gap = 30;
    /// <summary>His body within his width, from the right.</summary>
    const double BodyRight = 14, BodyLeft = 98;
    static readonly Spot Foot = new Spot(104, 10.5);

    public enum Phase { Home, Held, Fall, Sit, Dizzy, Walk, Homing }

    /// <summary>The ball goes to the person, and back as it is clicked.</summary>
    public sealed class Game
    {
        public enum Phase { Ready, Out, Lies, Back, Over }
        public Phase Now = Phase.Ready;
        public double Time, Lasts = 1, To = Foot.X, High = 18;
        public int Score;
        public Spot At = Foot, From = Foot;
        public bool IsOpen { get { return Now == Phase.Out || Now == Phase.Lies; } }
    }

    /// <summary>How far he may be carried on the screen under the pointer.</summary>
    public struct Limits
    {
        public double Left, Right, Up, Down;
        /// <summary>The place on it nearest to his own.</summary>
        public double Edge { get { return Math.Min(Math.Max(0, Right), Math.Max(Left, Right)); } }
    }

    /// <summary>What stands in his way on the ground, counted like his own place.</summary>
    public struct Hurdle
    {
        public double Left, Right, Top, Bottom;
        /// <summary>The wider it is, the longer his run-up.</summary>
        public double Gap { get { return Toy.Gap + (Left - Right) / 6; } }
    }

    /// <summary>The top of a window as far as it can be seen, counted like his own place.</summary>
    public struct Ledge { public double Left, Right, Y; }
    /// <summary>Where he could land, as his window's owner sees them now.</summary>
    public List<Ledge> Ledges = new List<Ledge>();

    public Phase Now { get; private set; }
    public double Dx { get; private set; }
    public double Dy { get; private set; }
    public Game Ball { get; private set; }
    /// <summary>Where the cookie is in the hand, once it was pulled away from its place.</summary>
    public Spot? CookieAt { get; private set; }
    /// <summary>A finished game, taken by whoever shows it.</summary>
    public int? Score;

    int tick;
    double speed, pace, high, stroked, grabX, grabY;
    /// <summary>Sideways, to the left, in points a second.</summary>
    double push;
    struct Step { public double X, Y, At; }
    List<Step> trail = new List<Step>();
    /// <summary>The screen he is on, his own, and whether these are two.</summary>
    Limits? walls, own;
    bool isAway;
    /// <summary>How far to the left the message box reaches that he walks on; not known, it has no end.</summary>
    public double? BoxLeft;
    /// <summary>What stands on the ground of the screens.</summary>
    public List<Hurdle> Hurdles = new List<Hurdle>();
    public bool HasChute { get; private set; }
    /// <summary>What he has to come down with.</summary>
    public Flight? Flight = global::Flight.Chute;
    /// <summary>What of it is out right now.</summary>
    public Flight? Flying
    {
        get
        {
            var isLetGo = Now == Phase.Fall && target == null && CanThrow && Flight == global::Flight.Wings && !Power.IsBouncing;
            return Now == Phase.Homing || HasChute || isLetGo ? Flight : null;
        }
    }
    bool hasBumped, hasSat;
    /// <summary>What he can by now: strokes and cookies, and flying.</summary>
    public bool CanPlay = true, CanThrow = true;
    int sitUntil;
    bool isGrabbed, isMoved, hasCookie;
    Spot? lastAt;
    List<int> clicks = new List<int>(), eaten = new List<int>();
    int petUntil, angryUntil, dizzyUntil, kickUntil, roundUntil, eatFrom = -EatTicks;
    int? overSince, leftAt;

    public bool IsHeld { get { return Now == Phase.Held; } }
    public bool IsGrabbed { get { return isGrabbed || hasCookie; } }
    /// <summary>What his costume lets him do, and whether that needs the quick clock too.</summary>
    public readonly Power Power = new Power();
    public bool NeedsClock { get { return IsMoving || Power.IsBusy || (Power.IsRubber && IsHeld); } }
    public int Tick { get { return tick; } }
    /// <summary>Whether he needs the quick clock. Dizzy he stands still, but walks on after.</summary>
    public bool IsMoving { get { return (Now != Phase.Home && Now != Phase.Held) || Ball != null; } }
    public int Beat { get { return tick - eatFrom; } }
    public bool IsWalkingLeft { get { return Dx < Goal; } }
    /// <summary>Away from home on his own, so it matters what he could land on.</summary>
    public bool IsOut { get { return Now == Phase.Fall || Now == Phase.Sit; } }

    public bool IsOnHim(Spot at) { return at.X >= Dx + 8 && at.X <= Dx + Width - 8 && at.Y >= Dy && at.Y <= Dy + 56; }

    public bool IsOnCookie(Spot at, Mood mood) { return IsOffering(mood) && at.X > 78 && at.X < 120 && at.Y > 52 && at.Y < Height + 10; }

    /// <summary>Whether a press there is meant for him, not for what lies under him.</summary>
    public bool Wants(Spot at, Mood mood) { return IsGrabbed || (Ball == null && (IsOnHim(at) || IsOnCookie(at, mood))); }

    /// <summary>The cookie shows as the pointer rests with him.</summary>
    public bool IsOffering(Mood mood)
    {
        return CanPlay && Ball == null && Now == Phase.Home && mood != Mood.Wave && overSince != null
            && tick - overSince >= OfferTicks && Beat >= EatTicks && tick >= roundUntil;
    }

    /// <summary>What he stands on: the message box, or the bottom of a screen.</summary>
    public double Floor { get; private set; }
    /// <summary>Where a leap of his own ends.</summary>
    Spot? target;
    /// <summary>Where his own way leads, over the border first.</summary>
    double Goal { get { return isAway && walls != null ? walls.Value.Edge : 0; } }

    public Mood PoseOver(Mood mood)
    {
        if (Ball != null)
        {
            if (Ball.Now == Game.Phase.Over) return Ball.Score > 0 ? Mood.Cheer : Mood.Shock;
            return tick < kickUntil ? Mood.Kick : Mood.Idle;
        }
        if (Now == Phase.Fall) return Flying == null ? Mood.Held : Flying == global::Flight.Chute ? Mood.Glide : Mood.Soar;
        if (Now == Phase.Homing) return Mood.Soar;
        if (Now == Phase.Held) return Mood.Held;
        if (Now == Phase.Sit) return Mood.Perch;
        if (Now == Phase.Dizzy) return Mood.Dizzy;
        if (Now == Phase.Walk) return Mood.Walk;
        // A question to the person is more important than a cuddle.
        if (mood == Mood.Wave) return mood;
        if (Power.Blast != null) return Mood.Idle;
        if (Beat < EatTicks) return Mood.Eat;
        if (tick < angryUntil) return Mood.Angry;
        if (tick < roundUntil) return Mood.Round;
        if (Power.IsTired(tick)) return Mood.Pant;
        return tick < petUntil ? Mood.Petted : mood;
    }

    public void Point(Spot at, Mood mood)
    {
        if (Ball != null || !(IsOnHim(at) || IsOnCookie(at, mood)))
        {
            if (Ball == null && IsOffering(mood)) leftAt = leftAt ?? tick;
            else overSince = null;
            lastAt = null;
            return;
        }
        overSince = overSince ?? tick;
        leftAt = null;
        // Stroked by the pointer going to and fro over him, not by one pass.
        if (lastAt != null && !isGrabbed && IsOnHim(at))
        {
            stroked += Math.Abs(at.X - lastAt.Value.X) + Math.Abs(at.Y - lastAt.Value.Y);
            if (CanPlay && stroked > Stroke && tick >= angryUntil)
            {
                stroked = Stroke;
                petUntil = tick + PetTicks;
            }
        }
        lastAt = at;
    }

    /// <summary>Pressed and not moved: held for a while it is meant for his menu.</summary>
    public bool IsPressed { get { return isGrabbed && !isMoved && !hasCookie; } }
    public void LetBe() { isGrabbed = false; }

    public void Press(Spot at, Mood mood)
    {
        if (Ball != null) return;
        hasCookie = IsOnCookie(at, mood);
        if (hasCookie || !IsOnHim(at)) return;
        isGrabbed = true;
        isMoved = false;
        grabX = at.X - Dx;
        grabY = at.Y - Dy;
    }

    /// <summary>`now` only tells how fast he is moved; the seconds may start anywhere.</summary>
    /// <summary>`home` is given only where he is over another screen than his own.</summary>
    public void Drag(Spot at, Limits limits, double now = 0, Limits? home = null)
    {
        if (hasCookie)
        {
            if (CookieAt != null || Math.Abs(at.X - 100) > 22 || Math.Abs(at.Y - 77) > 18) CookieAt = at;
            return;
        }
        if (!isGrabbed) return;
        double x = at.X - grabX, y = at.Y - grabY;
        if (!isMoved)
        {
            if (Math.Abs(x - Dx) <= 6 && Math.Abs(y - Dy) <= 6) return;
            isMoved = true;
            Now = Phase.Held;
            HasChute = false;
            target = null;
            trail.Clear();
            Power.Stop();
        }
        Dx = Math.Min(Math.Max(x, limits.Right), Math.Max(limits.Left, limits.Right));
        Dy = Math.Min(Math.Max(y, limits.Down), Math.Max(limits.Up, limits.Down));
        walls = limits;
        own = home ?? limits;
        isAway = home != null;
        Floor = GroundUnder(Dx + Width / 2);
        trail = trail.Where(one => now - one.At < TrailFor).ToList();
        trail.Add(new Step { X = Dx, Y = Dy, At = now });
    }

    public void Release(Spot at, Mood mood, bool isStill, double now = 0)
    {
        if (hasCookie)
        {
            // A click gives it, and so does letting go of it over him. Anywhere
            // else it goes back to its place.
            var isGiven = Now == Phase.Home && (CookieAt == null || IsOnHim(at));
            hasCookie = false;
            CookieAt = null;
            if (isGiven) Feed();
            return;
        }
        if (!isGrabbed) return;
        isGrabbed = false;
        if (isMoved)
        {
            if (isStill) Settle(); else Drop(now);
            return;
        }
        if (!CanPlay) return;
        clicks = clicks.Where(one => tick - one < ClicksIn).Concat(new[] { tick }).ToList();
        if (clicks.Count >= TooMany)
        {
            angryUntil = tick + AngryTicks;
            petUntil = 0;
            clicks.Clear();
        }
        else if (tick >= angryUntil) { petUntil = tick + PetTicks; Power.Fire(); }
    }

    public void Feed()
    {
        eaten = eaten.Where(one => tick - one < FullIn).Concat(new[] { tick }).ToList();
        eatFrom = tick;
        petUntil = angryUntil = 0;
        if (eaten.Count < Full) return;
        roundUntil = tick + EatTicks + RoundTicks;
        eaten.Clear();
    }

    /// <summary>Taken out of the hand, as his window goes away.</summary>
    public void Settle()
    {
        Now = Phase.Home;
        isGrabbed = hasCookie = false;
        CookieAt = null;
        Dx = Dy = speed = high = push = Floor = 0;
        HasChute = hasBumped = hasSat = isAway = false;
        walls = own = null;
        target = null;
        trail.Clear();
        Power.Stop();
    }

    void Drop(double now)
    {
        Now = Phase.Fall;
        high = Dy;
        push = speed = 0;
        HasChute = hasBumped = hasSat = false;
        // Thrown only by a hand still moving as it lets go.
        var recent = trail.Where(one => now - one.At < TrailFor).ToList();
        if (CanThrow && recent.Count > 1 && recent.Last().At - recent[0].At >= 0.02)
        {
            Step from = recent[0], to = recent.Last();
            double x = (to.X - from.X) / (to.At - from.At), y = (to.Y - from.Y) / (to.At - from.At), fast = Math.Sqrt(x * x + y * y);
            if (fast >= Thrown)
            {
                var part = Math.Min(1, Fastest / fast);
                push = x * part;
                speed = -y * part;
                Power.ThrowOff(tick);
                if (Power.IsBouncing) { push = x / fast * Power.SpeedAt(tick); speed = -y / fast * Power.SpeedAt(tick); }
            }
        }
        trail.Clear();
        // From under his place he leaps up to it.
        if (Dy < 0 && !isAway && !Power.IsBouncing && IsAtBox(Dx + Width / 2)) speed = Math.Min(speed, -Math.Sqrt(2 * Gravity * (40 - Dy)));
    }

    // His way home.

    /// <summary>The bottom of his own screen; about as high as the message box, it is none.</summary>
    double Low { get { return BoxLeft != null && own != null && own.Value.Down < -20 ? own.Value.Down : 0; } }

    bool IsAtBox(double middle) { return BoxLeft == null || (middle >= 0 && middle <= BoxLeft.Value + Width); }

    /// <summary>What lies there under him, or under his pet.</summary>
    public double GroundUnder(double middle)
    {
        if (isAway) return walls == null ? 0 : walls.Value.Down;
        return Dy >= -1 && IsAtBox(middle) ? 0 : Low;
    }

    /// <summary>The next hurdle ahead, with all that stand too close behind it to land between.</summary>
    Hurdle? Ahead(bool isLeft, double x, double ground, Limits screen)
    {
        var ahead = Hurdles.Where(one => one.Bottom < ground + 100 && one.Top > ground + 12 && one.Top < ground + 260 && one.Left - one.Right < 500
            && one.Left > screen.Right && one.Right < Math.Max(screen.Left, screen.Right) + Width
            // One he stands in already is behind him.
            && (isLeft ? one.Right >= x + BodyLeft - 20 : one.Left <= x + BodyRight + 20))
            .OrderBy(one => isLeft ? one.Right : -one.Left).ToList();
        if (ahead.Count == 0) return null;
        var all = ahead[0];
        const double room = 2 * Gap + BodyLeft - BodyRight;
        foreach (var one in ahead.Skip(1))
            if (isLeft ? one.Right < all.Left + room : one.Left > all.Right - room)
                all = new Hurdle
                {
                    Left = Math.Max(all.Left, one.Left), Right = Math.Min(all.Right, one.Right),
                    Top = Math.Max(all.Top, one.Top), Bottom = Math.Min(all.Bottom, one.Bottom),
                };
        return all;
    }

    /// <summary>Where he leaves the ground before it, and where he is back on it.</summary>
    static void Around(Hurdle one, bool isLeft, out double before, out double behind)
    {
        double left = one.Left + one.Gap - BodyRight, right = one.Right - one.Gap - BodyLeft;
        before = isLeft ? right : left;
        behind = isLeft ? left : right;
    }

    sealed class Leap
    {
        public double X, Y, Over = double.NegativeInfinity, Gap = Toy.Gap;
        public bool IsCrossing;
    }

    double OnBox(double x) { return Math.Min(Math.Max(x, 0), Math.Max(BoxLeft ?? 0, 0)); }

    /// <summary>Over to his own screen, just past the border.</summary>
    Leap Crossing(double edge)
    {
        if (own == null) return new Leap { IsCrossing = true };
        var border = Math.Min(Math.Max(edge, own.Value.Right), Math.Max(own.Value.Left, own.Value.Right));
        var to = new Leap { X = border + Math.Max(-Over, Math.Min(Over, -border)), Y = Low, IsCrossing = true };
        var isLeft = border < 0;
        if (Low < 0 && !IsAtBox(to.X + Width / 2))
        {
            var one = Ahead(isLeft, isLeft ? double.NegativeInfinity : double.PositiveInfinity, Low, own.Value);
            if (one != null)
            {
                double before, behind;
                Around(one.Value, isLeft, out before, out behind);
                if (isLeft ? to.X > before : to.X < before)
                {
                    to.X = behind;
                    to.Over = one.Value.Top;
                    to.Gap = one.Value.Gap;
                }
            }
        }
        if (BoxLeft != null && IsAtBox(to.X + Width / 2))
        {
            to.X = OnBox(to.X);
            to.Y = 0;
        }
        return to;
    }

    /// <summary>Where he walks to now, and the leap from there; null where he is home then.</summary>
    Leap Stage(out double stop)
    {
        stop = 0;
        if (walls == null || (!isAway && Floor >= -1)) return null;
        stop = walls.Value.Edge;
        var to = new Leap();
        if (isAway) to = Crossing(stop);
        else if (IsAtBox(Dx + Width / 2))
        {
            // From right under the message box.
            stop = Dx;
            return new Leap { X = OnBox(Dx) };
        }
        else if (Dx > 0 && BoxLeft != null)
        {
            stop = Math.Min(Dx, BoxLeft.Value + 110);
            to.X = Math.Max(0, BoxLeft.Value - 10);
        }
        else stop = Math.Max(Dx, -Width - 20);
        var isLeft = isAway ? stop > Dx : Dx < 0;
        var one = Ahead(isLeft, Dx, Floor, walls.Value);
        if (one == null) return to;
        double before, behind;
        Around(one.Value, isLeft, out before, out behind);
        if (isLeft ? before >= stop : before <= stop) return to;
        // Right before the end of his way one leap takes him over both.
        if (isLeft ? behind < stop : behind > stop) to = new Leap { X = behind, Y = Floor };
        stop = isLeft ? Math.Max(Dx, before) : Math.Min(Dx, before);
        // Come down close before it, he has less of a run-up.
        var gap = Math.Max(8, one.Value.Gap - Math.Abs(stop - before));
        to.Gap = double.IsNegativeInfinity(to.Over) ? gap : Math.Min(gap, to.Gap);
        to.Over = Math.Max(to.Over, one.Value.Top);
        return to;
    }

    void Jump(Leap to)
    {
        var top = Math.Max(Dy, to.Y) + (to.Y == Dy ? 24 : High);
        if (!double.IsNegativeInfinity(to.Over))
        {
            // High enough over both its ends, not only in the middle.
            var part = Math.Min(0.5, to.Gap / Math.Max(1, Math.Abs(to.X - Dx)));
            top = Math.Max(top, Dy + Math.Min(480, (to.Over + 12 - Dy) / (4 * part * (1 - part))));
        }
        speed = -Math.Sqrt(2 * Gravity * (top - Dy));
        push = (to.X - Dx) / (-speed / Gravity + Math.Sqrt(2 * (top - to.Y) / Gravity));
        Now = Phase.Fall;
        target = new Spot(to.X, to.Y);
        if (!to.IsCrossing) return;
        walls = own;
        isAway = false;
    }

    void WalkOn()
    {
        // From far off he hurries, so that nobody waits for him.
        Now = Phase.Walk;
        push = 0;
        pace = Math.Max(Pace, Math.Abs(Dx - Goal) / 5);
    }

    void HeadHome()
    {
        // Home, wherever that is: no border between him and there is in his way. Held to
        // the other screen alone, he was set back to it each time he flew past his place.
        if (walls != null && own != null)
        {
            Limits there = walls.Value, mine = own.Value;
            walls = new Limits
            {
                Left = Math.Max(0, Math.Max(there.Left, mine.Left)), Right = Math.Min(0, Math.Min(there.Right, mine.Right)),
                Up = Math.Max(0, Math.Max(there.Up, mine.Up)), Down = Math.Min(0, Math.Min(there.Down, mine.Down)),
            };
        }
        Now = Phase.Homing;
        HasChute = isAway = false;
    }

    /// <summary>Straight to his place, in an arc from above, and gently down on it.</summary>
    void FlyHome(double dt)
    {
        double x = -Dx, y = Math.Min(120, Math.Abs(Dx) / 3) - Dy, far = Math.Sqrt(x * x + y * y);
        if (far < 4) { Settle(); return; }
        double fast = Math.Max(60, Math.Min(Flight == global::Flight.Wings ? WingSpeed : JetSpeed, far * 2.5)), part = Math.Min(1, 6 * dt);
        push += (x / far * fast - push) * part;
        speed += (-y / far * fast - speed) * part;
        Dx += push * dt;
        Dy -= speed * dt;
        // Carried on by the throw he bounces off the sides and the top, never off the ground.
        if (walls == null) return;
        var edge = walls.Value;
        if (Dx > 0 && Dx > edge.Left && push > 0) { Dx = edge.Left; push *= -0.6; }
        if (Dx < 0 && Dx < edge.Right && push < 0) { Dx = edge.Right; push *= -0.6; }
        if (Dy > 0 && Dy > edge.Up && speed < 0) { Dy = edge.Up; speed *= -0.3; }
        if (Dy < 0 && Dy < edge.Down && speed > 0) { Dy = edge.Down; speed = 0; }
    }

    /// <summary>Made of rubber he keeps his speed off every side, as long as it lasts.</summary>
    void Bounce(double dt)
    {
        if (walls == null) return;
        var fast = Power.SpeedAt(tick);
        speed += Gravity * 0.4 * dt;
        Dx += push * dt;
        Dy -= speed * dt;
        Floor = GroundUnder(Dx + Width / 2);
        double right = walls.Value.Right, left = Math.Max(walls.Value.Left, right), up = Math.Max(walls.Value.Up, Floor);
        Power.Side? side = null;
        if (Dx > left && push > 0) { Dx = left; push = -push; side = Power.Side.Left; }
        else if (Dx < right && push < 0) { Dx = right; push = -push; side = Power.Side.Right; }
        if (Dy > up && speed < 0) { Dy = up; speed = -speed; side = Power.Side.Top; }
        else if (Dy < Floor && speed > 0) { Dy = Floor; speed = -speed; side = Power.Side.Bottom; }
        high = Dy;
        if (side == null) return;
        // Always aslant, so that he comes around everywhere.
        push = (push < 0 ? -1 : 1) * Math.Max(Math.Abs(push), fast * 0.4);
        speed = (speed < 0 ? -1 : 1) * Math.Max(Math.Abs(speed), fast * 0.5);
        var part = fast / Math.Sqrt(push * push + speed * speed);
        push *= part;
        speed *= part;
        Power.Bump(side.Value);
    }

    /// <summary>
    /// One step through the air: off the edges of the screen, on a parachute from
    /// high up, and onto the first window top on his way.
    /// </summary>
    void Fly(double dt)
    {
        if (Power.IsBouncing && target == null) { Bounce(dt); return; }
        speed += Gravity * dt;
        if (target != null)
        {
            Dy -= speed * dt;
            Dx += push * dt;
            if (speed <= 0 || Dy > target.Value.Y) return;
            Dx = target.Value.X;
            Dy = Floor = target.Value.Y;
            target = null;
            WalkOn();
            return;
        }
        Floor = GroundUnder(Dx + Width / 2);
        var flies = CanThrow && (Flight == global::Flight.Wings || Flight == global::Flight.Jet);
        if (flies && speed > 0)
        {
            // Right before he comes down anywhere he turns for home. The faster he is, the earlier; a jetpack starts as the throw is over.
            var near = Flight == global::Flight.Jet && speed > 240 && Math.Abs(push) < Thrown ? double.PositiveInfinity : 30 + speed * 0.2;
            if (Dy - Floor < near || LedgeUnder(Dy, Dy - near) != null) { HeadHome(); return; }
        }
        if (CanThrow && Flight != null && !HasChute && speed > 240 && Dy - Floor > ChuteFrom && Math.Abs(push) < Thrown) HasChute = true;
        if (HasChute)
        {
            speed = Math.Max(ChuteSpeed * (Flight == global::Flight.Wings ? 2 : 1), speed - 3600 * dt);
            // He steers for home, gently.
            push += (Math.Max(-70, Math.Min(70, Goal - Dx)) - push) * Math.Min(1, 2 * dt);
        }
        var before = Dy;
        Dy -= speed * dt;
        Dx += push * dt;
        high = Math.Max(high, Dy);
        if (walls != null)
        {
            double left = Math.Max(walls.Value.Left, walls.Value.Right), right = walls.Value.Right, up = walls.Value.Up;
            if ((Dx > left && push > 0) || (Dx < right && push < 0))
            {
                Dx = Math.Min(Math.Max(Dx, right), left);
                push *= -0.6;
                // On the parachute he only brushes it.
                hasBumped = hasBumped || !HasChute;
            }
            if (Dy > up && speed < 0)
            {
                Dy = Math.Max(up, Floor);
                speed *= -0.3;
            }
        }
        if (speed <= 0) return;
        var sill = hasSat || flies || !CanThrow ? null : LedgeUnder(before, Dy);
        if (sill != null)
        {
            Now = Phase.Sit;
            Dy = sill.Value.Y - Hang;
            push = speed = 0;
            HasChute = false;
            hasSat = true;
            sitUntil = tick + SitTicks;
            return;
        }
        if (Dy > Floor) return;
        Dy = Floor;
        if (speed > 210)
        {
            speed *= -0.35;
            push *= 0.6;
            return;
        }
        WalkOn();
        if (CanThrow && (hasBumped || (high - Floor > 70 && !HasChute && !hasSat)))
        {
            Now = Phase.Dizzy;
            dizzyUntil = tick + DizzyTicks;
        }
        HasChute = hasBumped = false;
    }

    Ledge? LedgeUnder(double from, double to)
    {
        var middle = Dx + Width / 2;
        var up = walls == null ? double.PositiveInfinity : walls.Value.Up;
        return Ledges.Where(one => one.Y > Floor + 60 && one.Y <= from + 1 && one.Y >= to && middle > one.Right + 12 && middle < one.Left - 12 && one.Y <= up)
            .OrderByDescending(one => one.Y).Cast<Ledge?>().FirstOrDefault();
    }

    /// <summary>The window he sits on may be moved, and he with it, or be gone.</summary>
    void SitOn()
    {
        double middle = Dx + Width / 2, y = Dy + Hang;
        var under = Ledges.Where(one => middle > one.Right && middle < one.Left && Math.Abs(one.Y - y) < 60)
            .OrderBy(one => Math.Abs(one.Y - y)).Cast<Ledge?>().FirstOrDefault();
        if (under != null && tick < sitUntil)
        {
            Dy = under.Value.Y - Hang;
            return;
        }
        // Down again with a hop, this time all the way.
        Now = Phase.Fall;
        high = 0;
        speed = under == null ? 0 : -260;
    }

    public void BeatOn()
    {
        tick++;
        stroked = Math.Max(0, stroked - 4);
        if (leftAt != null && tick - leftAt >= LingerTicks && !hasCookie) overSince = leftAt = null;
        if (Now == Phase.Dizzy && tick >= dizzyUntil) Now = Phase.Walk;
        if (Now == Phase.Sit) SitOn();
    }

    /// <summary>One step of the quick clock. `room` is the width left of him to play in.</summary>
    public void Move(double dt, double room)
    {
        MoveOn(dt, room);
        var wasBouncing = Power.IsBouncing;
        Power.Move(dt, Dx, Dy, IsHeld || (Now == Phase.Fall && wasBouncing));
        // Spent, he comes down like after any throw.
        if (wasBouncing && !Power.IsBouncing && Now == Phase.Fall) { push *= 0.25; speed *= 0.25; }
    }

    void MoveOn(double dt, double room)
    {
        if (Ball != null) { Play(dt, room); return; }
        if (Now == Phase.Fall) Fly(dt);
        else if (Now == Phase.Homing) FlyHome(dt);
        else if (Now == Phase.Walk)
        {
            double stop;
            var next = Stage(out stop);
            var far = stop - Dx;
            Dx = Math.Abs(far) <= pace * dt ? stop : Dx + (far < 0 ? -pace : pace) * dt;
            if (Dx != stop) return;
            if (next != null) Jump(next);
            else Settle();
        }
    }

    public void KickOff()
    {
        if (Now != Phase.Home || Ball != null) return;
        isGrabbed = false;
        Ball = new Game();
    }

    public void StopGame() { Ball = null; }

    public bool IsOnBall(Spot at)
    {
        return Ball != null && Ball.IsOpen && Math.Abs(at.X - Ball.At.X) <= 24 && Math.Abs(at.Y - Ball.At.Y) <= 26;
    }

    public void Hit(Spot at)
    {
        if (!IsOnBall(at)) return;
        Ball.Score++;
        Ball.Now = Game.Phase.Back;
        Ball.Time = 0;
        Ball.Lasts = 0.5;
        Ball.From = Ball.At;
        Ball.To = Foot.X;
    }

    /// <summary>Each shot goes elsewhere, and is faster than the last.</summary>
    void Shoot(double room)
    {
        kickUntil = tick + 3;
        Ball.Now = Game.Phase.Out;
        Ball.Time = 0;
        Ball.Lasts = Math.Max(0.75, 1.7 - Ball.Score * 0.07);
        Ball.From = Foot;
        Ball.To = Width + 40 + (Ball.Score * 7 + 3) % 11 / 10.0 * Math.Max(0, Math.Min(420, room - 24) - 40);
        Ball.High = 88 + Ball.Score * 5 % 7 * 18;
    }

    void Play(double dt, double room)
    {
        var one = Ball;
        one.Time += dt;
        var part = Math.Min(1, one.Time / one.Lasts);
        switch (one.Now)
        {
            case Game.Phase.Ready:
                // A window too narrow to play in.
                if (one.Time >= 0.6 && room >= 104) Shoot(room);
                else if (one.Time >= 3) Ball = null;
                break;
            case Game.Phase.Out:
            case Game.Phase.Back:
                var arc = one.Now == Game.Phase.Out ? one.High : 35;
                one.At = new Spot(one.From.X + (one.To - one.From.X) * part,
                    one.From.Y + (Foot.Y - one.From.Y) * part + 4 * arc * part * (1 - part));
                if (part < 1) break;
                if (one.Now == Game.Phase.Back) Shoot(room);
                else { one.Now = Game.Phase.Lies; one.Time = 0; }
                break;
            case Game.Phase.Lies:
                one.At = new Spot(one.At.X, Foot.Y + Math.Abs(Math.Sin(one.Time * 9)) * 18 * Math.Max(0, 1 - one.Time * 2));
                if (one.Time >= 0.8) { one.Now = Game.Phase.Over; one.Time = 0; }
                break;
            case Game.Phase.Over:
                if (one.Time < 2.2) break;
                Score = one.Score;
                Ball = null;
                break;
        }
    }
}
