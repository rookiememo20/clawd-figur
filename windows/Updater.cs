using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;

/// <summary>
/// Looks for a newer version on GitHub and puts it in place, only when asked to.
/// The old program stays until the new one is complete and checked.
/// </summary>
public sealed class Updater
{
    public static readonly string Page = "https://github.com/rookiememo20/clawd-figur"
        + Local.Of("#download", "/blob/main/README.de.md#herunterladen");
    const string Root = "https://raw.githubusercontent.com/rookiememo20/clawd-figur/main/downloads/";
    const string Folder = "Clawd-Windows/", Program = "Clawd-Figur.exe";
    const int Most = 50 * 1024 * 1024;

    public string Version { get; private set; }
    string hash;

    /// <summary>Null where the text names no version for Windows.</summary>
    public static Updater Parse(string text)
    {
        var part = Regex.Match(text ?? "", "\"windows\"\\s*:\\s*\\{([^}]*)\\}").Groups[1].Value;
        var version = Regex.Match(part, "\"version\"\\s*:\\s*\"(\\d+(\\.\\d+){1,3})\"");
        var hash = Regex.Match(part, "\"sha256\"\\s*:\\s*\"([0-9a-fA-F]{64})\"");
        return version.Success && hash.Success
            ? new Updater { Version = version.Groups[1].Value, hash = hash.Groups[1].Value } : null;
    }

    public static Updater Find()
    {
        var found = Parse(Encoding.UTF8.GetString(Get(Root + "version.json")));
        if (found == null) throw new InvalidDataException("version.json");
        return found;
    }

    public bool IsNewerThan(string mine)
    {
        Version a, b;
        return System.Version.TryParse(Version, out a) && System.Version.TryParse(mine, out b) && a > b;
    }

    /// <summary>Downloads, checks and puts in place. The program runs on until it is started again.</summary>
    public void Install(string exe, string mod) { Place(Get(Root + "Clawd-Windows.zip"), exe, mod); }

    public static string Read(string address) { return System.Text.Encoding.UTF8.GetString(Get(address)); }

    static byte[] Get(string address)
    {
        ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
        var request = (HttpWebRequest)WebRequest.Create(address);
        request.UserAgent = "Clawd-Figur";
        request.Timeout = request.ReadWriteTimeout = 20000;
        using (var answer = request.GetResponse())
        using (var from = answer.GetResponseStream())
        using (var to = new MemoryStream())
        {
            var part = new byte[81920];
            for (int n; (n = from.Read(part, 0, part.Length)) > 0;)
            {
                to.Write(part, 0, n);
                if (to.Length > Most) throw new InvalidDataException("zu groß");
            }
            return to.ToArray();
        }
    }

    public void Place(byte[] zip, string exe, string mod)
    {
        using (var sha = SHA256.Create())
            if (!string.Equals(string.Concat(sha.ComputeHash(zip).Select(one => one.ToString("x2"))), hash,
                StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException("Prüfsumme");

        using (var all = new ZipArchive(new MemoryStream(zip), ZipArchiveMode.Read))
        {
            var program = all.GetEntry(Folder + Program);
            if (program == null) throw new InvalidDataException("kein Programm");
            string next = exe + ".neu", last = OldOf(exe);
            Write(program, next);
            File.Delete(last);
            // A running program can be renamed, not replaced.
            File.Move(exe, last);
            try { File.Move(next, exe); }
            catch (Exception)
            {
                File.Move(last, exe);
                throw;
            }

            // What lies beside him is of use but not needed, so a failure here is no failure.
            var home = Path.GetDirectoryName(exe);
            foreach (var name in new[] { "Code-Mod/", "Chrome-Erweiterung/", "Quelltext/" })
                if (Directory.Exists(Path.Combine(home, name))) Unpack(all, Folder + name, Path.Combine(home, name));
            if (mod != null && Directory.Exists(mod)) Unpack(all, Folder + "Code-Mod/knolle/", mod);
        }
    }

    public static string OldOf(string exe) { return exe + ".alt"; }

    static void Write(ZipArchiveEntry from, string path)
    {
        using (var source = from.Open())
        using (var to = File.Create(path)) source.CopyTo(to);
    }

    static void Unpack(ZipArchive all, string from, string to)
    {
        var root = Path.GetFullPath(to).TrimEnd('/', '\\') + Path.DirectorySeparatorChar;
        foreach (var one in all.Entries.Where(one => one.FullName.StartsWith(from) && one.Name.Length > 0))
        {
            try
            {
                var path = Path.GetFullPath(Path.Combine(root, one.FullName.Substring(from.Length)));
                if (!path.StartsWith(root, StringComparison.OrdinalIgnoreCase)) continue;
                Directory.CreateDirectory(Path.GetDirectoryName(path));
                Write(one, path);
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }
    }
}
