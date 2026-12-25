using System;

/// <summary>
/// When to look at the window again: one look at a time, with a rest after a
/// long one, and a new start when one never comes back. No clock of its own.
/// </summary>
public sealed class Pace
{
    public const double Every = 0.75, GiveUpAfter = 12;
    const int MostStuck = 6;

    double next;
    double? since;
    int ticket, stuck;

    /// <summary>The ticket of a look to start now, or 0. A look given up for lost makes room.</summary>
    public int Start(double now, out bool isLost)
    {
        isLost = false;
        if (since != null)
        {
            // Each one that hangs holds a thread, so wait longer every time.
            if (stuck >= MostStuck || now - since < GiveUpAfter * (1 + stuck)) return 0;
            stuck++;
            isLost = true;
        }
        else if (now < next) return 0;
        since = now;
        return ++ticket;
    }

    /// <summary>The second look right after the first: something is not sure yet.</summary>
    public void Hurry() { next = 0; }

    /// <summary>False for a look already given up: what it saw is old.</summary>
    public bool Finish(int which, double now)
    {
        if (which != ticket || since == null)
        {
            if (stuck > 0) stuck--;
            return false;
        }
        next = now + Math.Max(Every, 3 * (now - since.Value));
        since = null;
        return true;
    }
}
