using System;
using System.Linq;
using System.Text.RegularExpressions;

/// <summary>A text as it is read aloud. Nothing of it leaves the computer.</summary>
public static class Voice
{
    public const int Most = 20000;
    static readonly string[] German = { "der", "die", "das", "und", "ist", "nicht", "ein", "eine", "ich", "du", "mit", "zu", "den", "auf", "für" };
    static readonly string[] English = { "the", "and", "is", "of", "to", "a", "in", "you", "that", "it", "for", "with", "not", "are", "this" };

    /// <summary>As one would say it: no code, no addresses, no signs of layout.</summary>
    public static string Plain(string text)
    {
        var all = text ?? "";
        if (all.Length > Most) all = all.Substring(0, Most);
        foreach (var one in new[]
        {
            new[] { @"```[\s\S]*?(```|$)", " " }, new[] { @"!?\[([^\]]*)\]\([^)]*\)", "$1" }, new[] { @"https?://\S+", " " }, new[] { @"(?m)^\s*\|?[\s:|-]*-{3,}[\s:|-]*$", "" },
            new[] { @"(?m)^\s*(#{1,6}|[-*>])\s+", "" }, new[] { @"[*`]|__", "" }, new[] { @"\|", " " }, new[] { @"[ \t]+", " " }, new[] { @"\s*\n\s*", "\n" },
        }) all = Regex.Replace(all, one[0], one[1]);
        return all.Trim();
    }

    /// <summary>Null for another language: then the computer's own voice has to do.</summary>
    public static bool? IsGerman(string text)
    {
        var words = Regex.Split(text.ToLowerInvariant(), @"\P{L}+");
        int german = words.Count(German.Contains), english = words.Count(English.Contains);
        return german == english ? (bool?)null : german > english;
    }
}
