using System.Globalization;

/// <summary>German on a German Windows, English everywhere else.</summary>
public static class Local
{
    public static readonly bool IsGerman = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "de";

    public static string Of(string english, string german) { return IsGerman ? german : english; }

    public static string YesNo(bool value) { return value ? Of("yes", "ja") : Of("no", "nein"); }
}
