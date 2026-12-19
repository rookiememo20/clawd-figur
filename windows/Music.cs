using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Runtime.InteropServices;

/// <summary>
/// Whether music plays on this computer. Asks Windows which programs play
/// sound, not what they play.
/// </summary>
public static class Music
{
    public struct Player
    {
        public string Name;
        public bool Plays, Records;
    }

    static readonly string[] Browsers =
    {
        "chrome", "chromium", "msedge", "firefox", "brave", "opera", "vivaldi", "arc", "zen", "librewolf", "waterfox",
    };
    /// <summary>Players and browsers. Calls, games and the sounds of Windows are none.</summary>
    static readonly string[] Players = Browsers.Concat(new[]
    {
        "spotify", "applemusic", "amplibraryagent", "itunes", "tidal", "tidalplayer", "deezer", "amazon music", "vlc",
        "plexamp", "cider", "youtube music", "wmplayer", "microsoft.media.player", "foobar2000", "winamp", "musicbee", "aimp",
    }).ToArray();
    /// <summary>Only these mean a call: other programs hold a microphone all day long.</summary>
    static readonly string[] Callers = Browsers.Concat(new[]
    {
        "discord", "discordptb", "discordcanary", "teams", "ms-teams", "zoom", "skype", "slack", "webex", "ciscocollabhost",
        "whatsapp", "telegram", "signal", "facetime",
    }).ToArray();

    static bool IsOne(string name, string[] of) { return name != null && of.Contains(name.ToLowerInvariant()); }

    public static bool IsPlaying(ICollection<Player> all)
    {
        // Somebody talks: a call is nothing to dance to.
        return !all.Any(one => one.Records && IsOne(one.Name, Callers)) && all.Any(one => one.Plays && IsOne(one.Name, Players));
    }

    /// <summary>The programs that play or record right now.</summary>
    public static List<Player> Programs()
    {
        var all = new List<Player>();
        var devices = (IMMDeviceEnumerator)new MMDeviceEnumerator();
        try { Collect(devices, 0, all); Collect(devices, 1, all); }
        finally { Free(devices); }
        return all;
    }

    /// <summary>`flow` 0 are the speakers, 1 the microphones.</summary>
    static void Collect(IMMDeviceEnumerator devices, int flow, List<Player> all)
    {
        IMMDeviceCollection found;
        if (devices.EnumAudioEndpoints(flow, 1, out found) != 0) return;
        try
        {
            uint count;
            found.GetCount(out count);
            for (uint i = 0; i < count; i++)
            {
                IMMDevice device;
                if (found.Item(i, out device) != 0) continue;
                try { Sessions(device, flow, all); }
                finally { Free(device); }
            }
        }
        finally { Free(found); }
    }

    static void Sessions(IMMDevice device, int flow, List<Player> all)
    {
        var type = typeof(IAudioSessionManager2).GUID;
        object made;
        if (device.Activate(ref type, 23, IntPtr.Zero, out made) != 0) return;
        IAudioSessionEnumerator sessions = null;
        try
        {
            if (((IAudioSessionManager2)made).GetSessionEnumerator(out sessions) != 0) return;
            int count;
            sessions.GetCount(out count);
            for (var i = 0; i < count; i++)
            {
                object session;
                if (sessions.GetSession(i, out session) != 0) continue;
                try
                {
                    var one = session as IAudioSessionControl2;
                    int state;
                    uint id;
                    if (one == null || one.GetState(out state) != 0 || state != 1 || one.GetProcessId(out id) != 0 || id == 0) continue;
                    if (flow == 0 && !IsLoud(session)) continue;
                    all.Add(new Player { Name = NameOf(id), Plays = flow == 0, Records = flow == 1 });
                }
                finally { Free(session); }
            }
        }
        finally { Free(sessions); Free(made); }
    }

    /// <summary>A paused player may keep its session open, without a sound.</summary>
    static bool IsLoud(object session)
    {
        var meter = session as IAudioMeterInformation;
        float peak;
        return meter == null || meter.GetPeakValue(out peak) != 0 || peak > 0.0005f;
    }

    static string NameOf(uint id)
    {
        try { using (var one = Process.GetProcessById((int)id)) return one.ProcessName; }
        // It ended in between, or is not ours to ask.
        catch (Exception) { return ""; }
    }

    static void Free(object one) { if (one != null && Marshal.IsComObject(one)) Marshal.ReleaseComObject(one); }

    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
    class MMDeviceEnumerator { }

    [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceEnumerator
    {
        [PreserveSig] int EnumAudioEndpoints(int flow, int states, out IMMDeviceCollection found);
    }

    [ComImport, Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceCollection
    {
        [PreserveSig] int GetCount(out uint count);
        [PreserveSig] int Item(uint at, out IMMDevice device);
    }

    [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDevice
    {
        [PreserveSig] int Activate(ref Guid type, int context, IntPtr settings, [MarshalAs(UnmanagedType.IUnknown)] out object made);
    }

    [ComImport, Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioSessionManager2
    {
        void SkipSessionControl();
        void SkipSimpleVolume();
        [PreserveSig] int GetSessionEnumerator(out IAudioSessionEnumerator sessions);
    }

    [ComImport, Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioSessionEnumerator
    {
        [PreserveSig] int GetCount(out int count);
        [PreserveSig] int GetSession(int at, [MarshalAs(UnmanagedType.IUnknown)] out object session);
    }

    [ComImport, Guid("BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioSessionControl2
    {
        [PreserveSig] int GetState(out int state);
        void SkipGetDisplayName();
        void SkipSetDisplayName();
        void SkipGetIconPath();
        void SkipSetIconPath();
        void SkipGetGroupingParam();
        void SkipSetGroupingParam();
        void SkipRegister();
        void SkipUnregister();
        void SkipSessionIdentifier();
        void SkipSessionInstanceIdentifier();
        [PreserveSig] int GetProcessId(out uint id);
    }

    [ComImport, Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioMeterInformation
    {
        [PreserveSig] int GetPeakValue(out float peak);
    }
}

/// <summary>Believes it only once it went on for a while, either way.</summary>
public sealed class Ear
{
    const double After = 3;
    double? since;

    public bool HasMusic { get; private set; }

    public void Hear(bool isOn, double now)
    {
        if (isOn == HasMusic) { since = null; return; }
        since = since ?? now;
        if (now - since < After) return;
        HasMusic = isOn;
        since = null;
    }

    public void Close() { HasMusic = false; since = null; }
}
