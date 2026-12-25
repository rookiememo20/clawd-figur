using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;

/// <summary>What one look at the Claude window found.</summary>
public sealed class Sight
{
    public bool IsWorking, IsAsking, HasError, IsSpent, IsCompacting;
    /// <summary>The session runs elsewhere: on another computer or in the cloud.</summary>
    public bool IsAway;
    /// <summary>Used of the limit the app names, in percent: the one closest to its end.</summary>
    public int? Used;
    /// <summary>Which limit it is: "5H", "WEEK", or nothing where the page does not say.</summary>
    public string Limit = "5H";
    public string Page;
    /// <summary>The page's title, read only where it can be bookmarked.</summary>
    public string Title = "";
    /// <summary>The names of the buttons at the message box, to tell what was missed.</summary>
    public List<string> Nearby = new List<string>();
    /// <summary>The message box's top right corner, in screen pixels.</summary>
    public bool HasCorner;
    public double CornerX, CornerY;
    /// <summary>Where the message box begins on the left, and what stands at the bottom of the window beside it.</summary>
    public double BoxLeft;
    public List<Control> Low = new List<Control>();
    /// <summary>The message boxes of chats beside it: he can land there.</summary>
    public List<Control> Side = new List<Control>();
}

/// <summary>
/// Whether he has a place on the page in front. In the Code tab the mod draws
/// its own figure, but only where it is installed and the session runs here.
/// An unread window could be either, so it counts as no.
/// </summary>
public sealed class Whereabouts
{
    bool isOurs;
    string session;
    double? unknownSince = 0;
    double seenAt;

    public void See(string page, bool hasMod, bool isAway, double now)
    {
        if (page == null) { if (unknownSince == null) unknownSince = now; return; }
        unknownSince = null;
        seenAt = now;
        session = Words.SessionOf(page);
        isOurs = Words.IsChat(page) || (Words.IsCode(page) && (isAway || Words.IsElsewhere(page) || !hasMod));
    }

    /// <summary>One look can fail while a page changes; that alone must not hide him.</summary>
    public bool IsOurs(double now) { return isOurs && !IsLost(now, 3); }

    /// <summary>The session of the Code tab in front, where it runs here: its mod may give him over.</summary>
    public string SessionAt(double now) { return IsLost(now, 3) ? null : session; }

    /// <summary>Also when a look hangs and never comes back.</summary>
    public bool IsLost(double now, double wait)
    {
        return (unknownSince != null && now - unknownSince > wait) || now - seenAt > wait + 15;
    }
}

/// <summary>Turns what is seen in the window into a mood. No clock of its own.</summary>
public sealed class Brain
{
    public const double SleepAfter = 120, CheerFor = 3.5, ShockFor = 2.5, PoseFor = 4;
    /// <summary>The stop button can flicker between two steps of one answer.</summary>
    public const double DoneAfter = 1.5;
    /// <summary>In a long answer he takes breaks, of this length each.</summary>
    const double BoredAfter = 180, BreakFor = 20;
    /// <summary>Left alone he goes and builds something, for so long, and again after a while.</summary>
    const double OutsideAfter = 25, OutsideFor = 24, OutsideEvery = 180;
    /// <summary>What the season has him build; null, he stays as he is.</summary>
    public Mood? Outside;
    double restSince;
    public bool IsPosing { get { return poses.Count > 0; } }
    /// <summary>Whether he takes breaks in a long wait.</summary>
    public bool GetsBored = true;

    Mood seen = Mood.Idle, reaction;
    bool hasFailed, hadError, isSpent, hasMusic;
    bool isBusy;
    public bool IsBusy { get { return isBusy; } }
    /// <summary>Whether this answer was seen from its start, and nothing held it up.</summary>
    bool isWhole, hasSeenRest;
    /// <summary>How long the answer took that ended with the last look.</summary>
    public double? Took { get; private set; }
    /// <summary>For how long Claude has been at this answer, as far as that is known.</summary>
    public double? BusyFor(double now) { return isBusy && isWhole && now - lastWork < 5 ? now - busySince : (double?)null; }
    double lastWork, quietSince, reactionUntil, busySince, danceUntil;
    double? poseUntil;
    string page;
    List<Mood> poses = new List<Mood>();

    /// <summary>What the mod in the Code tab says he does: it knows better than a look.</summary>
    public Mood? Told;

    /// <summary>False while the window cannot be read: then he only waits.</summary>
    public bool CanSee = true;

    /// <summary>Counts up with every answer that came to its end.</summary>
    public int Done { get { return counts.Done; } }
    /// <summary>The same for errors and for questions to the person.</summary>
    public Counts Counts { get { return counts; } }
    Counts counts;
    bool wasAsking;
    /// <summary>Beside the person, as long as the focus time runs.</summary>
    public bool IsStudying;

    public Brain(double now) { quietSince = restSince = now; }

    /// <summary>With music he dances while nothing else is on. Awake for a while after it.</summary>
    public void Hear(bool isOn, double now)
    {
        if (hasMusic && !isOn) quietSince = now;
        hasMusic = isOn;
    }

    public void React(Mood mood, double seconds, double now)
    {
        Show(mood, now + seconds);
        quietSince = now;
    }

    public bool IsDancing(double now) { return now < danceUntil; }
    public void Dance(double now) { danceUntil = IsDancing(now) ? 0 : now + 180; }
    /// <summary>Touched he is awake.</summary>
    public void Wake(double now) { quietSince = restSince = now; }

    /// <summary>Where the mod tells of the session, it also counts and reacts.</summary>
    public void See(Sight sight, double now, bool isTold = false)
    {
        Took = null;
        // Leaving a running chat for another is not the end of its answer.
        if (sight.Page != page)
        {
            if (page != null && page != "/new" && page != "/") isBusy = hasSeenRest = false;
            // Nor is an error that stood there before a new fright.
            if (page != null && page != "/new" && page != "/") hadError = sight.HasError;
            page = sight.Page;
        }
        if (sight.IsAsking && !wasAsking && !isTold) counts.Asked++;
        wasAsking = sight.IsAsking;
        seen = sight.IsAsking ? Mood.Wave : sight.IsCompacting ? Mood.Vacuum : sight.IsWorking ? Mood.Work : Mood.Idle;
        if (seen != Mood.Idle)
        {
            if (!isBusy)
            {
                hasFailed = false;
                busySince = now;
                isWhole = hasSeenRest;
            }
            isBusy = true;
            lastWork = quietSince = now;
        }
        // Waiting for the person is not Claude's time.
        if (seen == Mood.Wave) isWhole = false;
        if (seen == Mood.Idle) hasSeenRest = true;
        isSpent = sight.IsSpent;
        // An answer cut off by the limit is nothing to cheer.
        if (isSpent) hasFailed = true;
        if (sight.HasError && !hadError && !isTold)
        {
            counts.Failed++;
            hasFailed = true;
            Show(Mood.Shock, now + ShockFor);
            quietSince = now;
        }
        hadError = sight.HasError;
        if (isBusy && seen == Mood.Idle)
        {
            if (now - lastWork < DoneAfter) seen = Mood.Work;
            else
            {
                // Not looked at for a while, nobody knows when it ended.
                if (isWhole && !hasFailed && now - lastWork < 5) Took = lastWork - busySince;
                isBusy = false;
                quietSince = now;
                if (!hasFailed && !isTold)
                {
                    Show(Mood.Cheer, now + CheerFor);
                    counts.Done++;
                }
            }
        }
    }

    void Show(Mood mood, double until) { reaction = mood; reactionUntil = until; }

    public void Pose(IEnumerable<Mood> moods)
    {
        poses = moods.ToList();
        // The clock starts once he is on screen: the menu takes Claude from the front.
        poseUntil = null;
    }

    public Mood MoodAt(double now)
    {
        var one = Plain(now);
        if (one != Mood.Idle || IsPosing || Outside == null) { restSince = now; return one; }
        var rest = (now - restSince) % OutsideEvery - OutsideAfter;
        return rest >= 0 && rest < OutsideFor ? Outside.Value : one;
    }

    Mood Plain(double now)
    {
        if (poses.Count > 0)
        {
            if (poseUntil == null) poseUntil = now + PoseFor;
            else if (now > poseUntil)
            {
                poses.RemoveAt(0);
                poseUntil = now + PoseFor;
                // Awake after the show, not straight to sleep.
                if (poses.Count == 0) quietSince = now;
            }
        }
        if (poses.Count > 0) return poses[0];
        if (Told != null)
        {
            var told = Told.Value;
            if (told == Mood.Wave) return told;
            if (now < reactionUntil) return reaction;
            // The level is counted here.
            if (told == Mood.LevelUp) return Mood.Cheer;
            if (told != Mood.Idle && told != Mood.Asleep && told != Mood.Spent) return told;
            if (IsDancing(now)) return Mood.Dance;
            if (IsStudying) return Mood.Study;
            if (told == Mood.Spent) return told;
            if (hasMusic) return Mood.Dance;
            return told == Mood.Asleep && now - quietSince > SleepAfter ? told : Mood.Idle;
        }
        if (seen == Mood.Wave) return Mood.Wave;
        if (now < reactionUntil) return reaction;
        if (seen == Mood.Vacuum) return seen;
        if (IsDancing(now)) return Mood.Dance;
        if (GetsBored && seen == Mood.Work && now - busySince > BoredAfter)
        {
            var turn = (int)((now - busySince - BoredAfter) / BreakFor) % 4;
            if (turn % 2 == 0) return turn == 0 ? Mood.Yoyo : Mood.Fish;
        }
        if (seen == Mood.Idle && IsStudying) return Mood.Study;
        if (seen == Mood.Idle && isSpent) return Mood.Spent;
        if (seen == Mood.Idle && hasMusic) return Mood.Dance;
        return CanSee && seen == Mood.Idle && now - quietSince > SleepAfter ? Mood.Asleep : seen;
    }
}

/// <summary>
/// The same words in the app's other languages: French, Spanish, Portuguese, Italian,
/// Japanese, Korean, Indonesian and Hindi, taken from the app's own texts.
/// </summary>
public static class Tongues
{
    public static readonly string Stop = string.Join("|", new[]
    {
        @"^arrêter\sla\sréponse",
        @"^detener\srespuesta",
        @"^interromper\sresposta",
        @"^interrompi\s(la\s)?risposta",
        @"応答を停止$",
        @"응답\s중[단지]$",
        @"^hentikan\srespons",
        @"^जवाब\sको\sरोकें$",
    });
    /// <summary>A bare one, only for a button at the message box.</summary>
    public const string Near = @"^(arrêter|detener|parar|ferma|interrompi|停止|중지|hentikan|berhenti|रोकें)$";
    public static readonly string Send = string.Join("|", new[]
    {
        @"^(envoyer|enviar|invia|送信|보내기|kirim|भेजें)$",
        @"^envoyer\s(le|un)\smessage",
        @"^enviar\s(un\s|uma\s)?(mensaje|mensagem)",
        @"^invia\s(un\s)?messaggio",
        @"メッセージを送信$",
        @"메시지\s보내기$",
        @"^kirim\spesan",
        @"(मैसेज|संदेश)\sभेजें$",
        @"^(dicter|dictar|ditar|detta|dikte|音声入力|받아쓰기|बोलकर\sलिखें)$",
        @"mode\svocal|modo\sde\svo[zc]|modalità\svocale|音声モード|음성\s모드|mode\ssuara|वॉइस\sमोड",
    });
    public static readonly string Allow = string.Join("|", new[]
    {
        @"^((toujours\s|tout\s)?autoriser|approuver|(sempre\s)?permitir|aprobar|aprovar|consenti|approva|(selalu\s)?izinkan|setujui)\b",
        @"^((このチャットで|すべて|一度だけ|今回のみ|常に)?許可|すべてのタスクに許可する|(リクエストを|計画を)?承認|((모두|항상|한\s번만?|모든\s작업에|이\s채팅)\s)?허용|((계획|요청)\s)?승인|((सभी\sको|एक\sबार|हमेशा|इस\sचैट\sके\sलिए|सभी\sटास्क\sके\sलिए)\s)?अनुमति\sदें|((अनुरोध|योजना)\s)?स्वीकार\sकरें|स्वीकृत\sकरें|मंज़ूरी\sदें)(\s?[⌘⌃⌥⇧⏎↵].*)?$",
    });
    public static readonly string Error = string.Join("|", new[]
    {
        @"erreur|échec|échoué|impossible|n.a\spas\spu",
        @"no\sse\spudo|no\sse\sha\spodido|falló|\berro\b|falha|não\sfoi\spossível",
        @"errore|impossibile|non\sriuscit",
        @"エラー|失敗|できません",
        @"오류|실패|못했습니다|수\s없습니다",
        @"kesalahan|gagal|tidak\sdapat",
        @"गड़बड़ी|त्रुटि|विफल|नहीं",
    });
    public static readonly string Limit = string.Join("|", new[]
    {
        @"^limite\s(d.utilisation\s(de\sl.organisation\s)?|de\sdépenses\s(de\sl.organisation\s|mensuelle\s)?|hebdomadaire\s|(de|sur)\s(5|24)\sheures\s)?atteinte(?!\sà)",
        @"^vous\savez\satteint\s(votre\slimite\s(d.utilisation|de\sdépenses|de\smessages|hebdomadaire|sur\s5)|une\slimite\sd.utilisation)",
        @"^vous\sn.avez\splus\sde\smessages\sgratuits",
        @"^votre\sorganisation\s(a\satteint\ssa\slimite\sde\sdépenses|a\sépuisé\sson\squota|n.a\splus\s(de\scrédits|d.utilisation))",
        @"^utilisation\s(supplémentaire\s)?épuisée",
        @"^(has\salcanzado|alcanzaste)\s(tu|el|un)\slímite\s(de\s(uso|gasto|mensajes|5\shoras)|semanal)",
        @"^límite\s(de\suso\s(de\sla\sorganización\s)?|de\sgastos?\s(de\sla\sorganización\s|mensual\s)?|semanal\s|de\s(5|24)\shoras\s)?alcanzado",
        @"^se\s(ha\salcanzado|alcanzó)\sel\slímite\sde\suso",
        @"^no\ste\squedan?\s(uso\sdisponible|mensajes\sgrat)",
        @"^(te\shas\squedado|se\sha\squedado|te\squedaste)\ssin\smensajes",
        @"^tu\sorganización\s(ha\sagotado|agotó|(ha\salcanzado|alcanzó)\s(el|su)\slímite\sde\s(uso|gasto)|(se\sha\squedado|se\squedó)\ssin\s(uso|créditos))",
        @"^uso\s(adicional\s)?agotado",
        @"^limite\s(de\suso\s(da\sorganização\s)?|(mensal\s)?de\sgastos\s(da\sorganização\s)?|semanal\s|de\s(5|24)\shoras\s)?atingido",
        @"^você\satingiu\s(seu|o|um)\slimite\s(de\s(uso|gastos|mensagens|5\shoras)|semanal|mensal)",
        @"^você\s(está\ssem|não\stem\smais)\smensagens",
        @"^seu\suso\sdisponível\sacabou",
        @"^suas\smensagens\sgratuitas\sacabaram",
        @"^sua\sorganização\s(atingiu\so\slimite\sde\s(uso|gastos)|(está|ficou)\ssem\s(créditos|uso)|não\stem\smais\suso)",
        @"^uso\s(extra\s)?esgotado",
        @"^hai\sraggiunto\s(il\s(tuo\s)?|un\s)limite\s(di\s(utilizzo|spesa|messaggi|5\sore)|settimanale|per\si\smessaggi)",
        @"^limite\s(di\sutilizzo\s(dell.organizzazione\s)?|di\sspesa\s(dell.organizzazione\s|mensile\s)?|settimanale\s|(di|delle)\s(5|24)\sore\s)?raggiunto",
        @"^hai\sesaurito\s(i\smessaggi|l.utilizzo)",
        @"^non\shai\spiù\smessaggi",
        @"^la\stua\sorganizzazione\sha\s(esaurito|raggiunto\sil\slimite\sdi\s(spesa|utilizzo))",
        @"^utilizzo\s(extra\s)?esaurito",
        @"^(claude\s?の?\s?)?((5|24)\s?時間の|週間の?|週次|月間の?)?(使用量の|使用|利用|支出|メッセージの?|無料メッセージの)?(上限|制限)に達し(まし|たため|て)",
        @"^組織(の使用量が|が今月の支出)上限に達し",
        @"^利用量超過",
        @"^組織の使用クレジット(がなくなり|を使い切り)",
        @"^使用量が残っていない",
        @"^(claude\s)?((5|24)시간\s|주간\s(claude\s)?|월(간|별)?\s)?(메시지\s|사용량?\s|지출\s)?(한도|제한)에?\s도달(했|함|\s?·|$)",
        @"^사용량(을\s모두\s소진|\s초과)",
        @"^조직의\s(추가\s)?사용(량|\s크레딧)(이|을)\s(모두\s)?소진",
        @"^무료\s메시지를\s모두",
        @"^anda\s(telah\s)?mencapai\sbatas\s(5\sjam|mingguan|pengeluaran|penggunaan|pesan)",
        @"^batas\s(5\sjam\s|24\sjam\s|mingguan\s|pengeluaran\s(bulanan\s)?|penggunaan\s)?tercapai",
        @"^(kuota|pesan\sgratis|kredit\spenggunaan|penggunaan\stambahan|batas\spenggunaan)\s.{0,45}habis",
        @"^kuota\shabis",
        @"^organisasi\sanda\s(telah\s)?(kehabisan|mencapai\sbatas\s(penggunaan|pengeluaran))",
        @"^anda\s(telah\s)?kehabisan\spesan",
        @"^(आप\sअपनी\s|आपकी\s)?((5|24)[\s-]घंटे\sकी\s|साप्ताहिक\s(claude\s)?|मासिक\s)?(मैसेज\s|संदेश\s|उपयोग\s(की\s)?|इस्तेमाल\sकी\s|खर्च\s)?सीमा\s(पूरी\sहो\sगई|तक\sपहु[ँं]च\sगए|पहु[ँं]च\sगई|समाप्त\sहो\sगई)",
        @"^उपयोग\sसमाप्त",
        @"^आपके\sसंगठन\s.{0,8}(उपयोग|उपलब्ध)\s.{0,20}(खत्म|समाप्त)\sहो",
    });
    public const string Compact = @"^(compactage(\sde\sla\ssession)?|compression\sde\snotre\sconversation\sen\scours\s.{1,60}|compactando(\s(la\s)?sesión|\ssessão|\s(nuestra|nossa)\s.{1,60})?|compattazione(\sin\scorso|\ssessione|\sdella\sconversazione\s.{1,60})?|(セッションを)?圧縮中|会話を圧縮して.{1,40}|(세션\s)?압축\s중|대화를\s계속하기\s위해\s압축하고\s있습니다|memadatkan(\ssesi|\spercakapan\s.{1,60})?|(सेशन\s)?संक्षिप्त\sकिया\sजा\sरहा\sहै|हम\sअपनी\sबातचीत\sको\sसंक्षिप्त\s.{1,60})\s?(…|\.\.\.)$";
    /// <summary>The five hours: the limit first and then the figure, or the other way round.</summary>
    public const string Before = @"^(5-hour\slimit\sat|5-stunden-limit\sbei|limite\sde\s5\sheures\satteinte\sà|límite\sde\s5\shoras\sal|limite\sde\s5\shoras\sem|limite\sdi\s5\sore:|5\s?時間の(利用)?上限の|5시간\s(사용량\s제한|한도)의|5시간\s한도\s중|batas\s5\sjam\stelah\smencapai|(आप(की|ने\sअपनी)\s)?5\sघंटे\sकी\sसीमा\sका)\s?[0-9]{1,3}\s*%";
    public const string After = @"^(plus\sde\s|vous\savez\sutilisé\s(plus\sde\s)?|(has\susado|usaste)\s(más\sd)?el\s|mais\sde\s|você\susou\s(mais\sde\s)?|hai\s(usato|utilizzato)\s(oltre\s|più\sdi\s)?|lebih\sdari\s|anda\stelah\smenggunakan\s)?[0-9]{1,3}\s*%\s(de\svotre\slimite\sde\s5\sheures|de\stu\slímite\sde\s5\shoras|do\sseu\slimite\sde\s5\shoras|del\slimite\sdi\s5\sore|(dari\s)?batas\s5\sjam)";
    /// <summary>The plan's figure on its own button, up to the figure.</summary>
    public const string Ring = @"^(?:afficher\sles\slimites\sd.utilisation|ver\sl[íi]mites\sde\suso|visualizza\slimiti\sdi\sutilizzo|使用量の上限を表示|사용량\s한도\s보기|lihat\sbatas\spenggunaan|उपयोग\sसीमाएं\sदेखें)\s·\s(?:(?:plano?|forfait|piano|プラン|플랜|paket|प्लैन)\s)?";
    public const string Part = @"^(?:(?:utilisation|uso|utilizzo|penggunaan)\s?:\s)?";
    public const string Of = @"(?:de\sla\slimite\sde\s5\sheures|del\slímite\sde\s5\shoras|do\slimite\sde\s5\shoras|del\slimite\sdi\s5\sore|dari\sbatas\s5\sjam)";
    public const string Week = @"^(?:(?:utilisation|uso|utilizzo|penggunaan|使用量|사용량|उपयोग)\s?[:：]\s?)?(?:hebdomadaire|semanal|settimanale|週次|毎週|주간|매주|mingguan|साप्ताहिक)[^%:：]{0,60}[:：]\s?";
    public const string Whole = @"^(?:(?:使用量|사용량|उपयोग)\s?[:：]\s?)?(?:5\s?時間の上限の|5시간\s한도의|5\sघंटे\sकी\sसीमा\sका)\s?";
}

public static class Words
{
    // The 15 it keeps by itself are fewer than there are here: it would read them all anew each time.
    static Words() { Regex.CacheSize = 64; }

    static bool Matches(string pattern, string text)
    {
        return Regex.IsMatch(text ?? "", pattern, RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
    }

    /// <summary>
    /// Clear enough to count anywhere on the page. A bare "Stop" is not: previews,
    /// servers and background tasks have one too.
    /// </summary>
    public static bool IsStop(string name)
    {
        return Matches("stop (response|generating|claude)|(antwort|generierung|claude) (stoppen|anhalten|abbrechen)|" + Tongues.Stop, name);
    }

    /// <summary>What only the message box has beside it.</summary>
    public static bool IsSend(string name)
    {
        return IsStop(name) || Matches("^(stop|stopp(en)?|anhalten)$|^(send|senden)$|^send (a )?message|^nachricht senden|^(diktieren|dictate)|sprachmodus|voice mode|" + Tongues.Near + "|" + Tongues.Send, name);
    }

    /// <summary>
    /// The plan's own figure, however the page names it: "View usage limits · 77% used",
    /// "View usage limits · Plan 77%", "Usage: 77% of 5-hour limit, …" or
    /// "Usage: Weekly · all models: 40%". A full context window is not usage.
    /// </summary>
    public static int? Used(string name)
    {
        if (name.Length > 300) return null;
        foreach (var form in new[]
        {
            @"^(?:view usage limits|nutzungslimits anzeigen) · (?:plan )?([0-9]{1,3})\s*%",
            @"^(?:(?:usage|nutzung): )?([0-9]{1,3})\s*% (?:of 5-hour limit|des 5-stunden-limits)",
            @"^(?:(?:usage|nutzung): (?!context|kontext)|(?=weekly|wöchentlich))[^%:]{1,60}: ([0-9]{1,3})\s*%",
            Tongues.Ring + @"([0-9]{1,3})\s*%", Tongues.Part + @"([0-9]{1,3})\s*%\s" + Tongues.Of,
            Tongues.Whole + @"([0-9]{1,3})\s*%", Tongues.Week + @"([0-9]{1,3})\s*%",
        })
        {
            var part = Regex.Match(name, form, RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);
            if (part.Success) return Percent(part.Groups[1].Value + "%");
        }
        return null;
    }

    /// <summary>For the report: a usage button's name, every word that is not the app's own blanked.</summary>
    public static string UsageShape(string name)
    {
        if (name.Length > 300 || !Matches(@"^(view usage|usage|nutzung|plan\b|context|kontext|weekly|wöchentlich|[0-9]{1,3}\s*%)", name)) return null;
        return Regex.Replace(name, @"\p{L}+", one => Matches("^(view|usage|limits?|nutzung|nutzungslimits|anzeigen|plan|context|kontext|window|kontextfenster|weekly|wöchentlich|all|alle|models|modelle|used|verwendet|of|des|hour|stunden|k|m)$", one.Value) ? one.Value : "x");
    }

    /// <summary>Which limit it is: "5H", "WEEK", or nothing where the page does not say.</summary>
    public static string LimitOf(string name)
    {
        return Matches(@"5-hour limit|5-stunden-limit|[0-9]\s*%\s" + Tongues.Of + "|" + Tongues.Whole, name) ? "5H"
            : Matches("(weekly|wöchentlich)[^%]*%|" + Tongues.Week, name) ? "WEEK" : "";
    }

    /// <summary>The notice at the message box, like "Over 90% of your 5-hour limit used" or "5-hour limit at 85%".</summary>
    public static int? UsedNotice(string text)
    {
        return text.Length < 160 && Matches(@"^(over |you.ve used |über |du hast )?[0-9]{1,3}\s*% (of your 5-hour limit|deines 5-stunden-limits)\b|" + Tongues.Before + "|" + Tongues.After, text)
            ? Percent(text) : null;
    }

    static int? Percent(string text)
    {
        var part = Regex.Match(text, @"[0-9]{1,3}(?=\s*%)");
        var used = part.Success ? int.Parse(part.Value) : 101;
        return used <= 100 ? used : (int?)null;
    }

    /// <summary>Looser, for a button that sits at the message box itself.</summary>
    public static bool IsStopNearby(string name)
    {
        return Matches(@"\b(stop|stopp|stoppen|anhalten|abbrechen)\b|" + Tongues.Near + "|" + Tongues.Stop, name)
            && !Matches("aufnahme|diktat|record|dictat|sprach|voice", name);
    }

    public static bool IsAllow(string name)
    {
        return Matches(@"^(always allow|allow|approve|(einmal |immer )?(erlauben|zulassen)|genehmigen)\b|" + Tongues.Allow, name);
    }

    public static bool IsError(string text)
    {
        return Matches("error|went wrong|failed|couldn.t|could not|unable|fehler|schiefgelaufen|fehlgeschlagen|konnte nicht|" + Tongues.Error, text);
    }

    /// <summary>The app's own notices, from their first word on.</summary>
    public static bool IsLimit(string text)
    {
        return text.Length < 250 && Matches(@"^you(.ve| have)? (hit|reached) (your (?!project|organi).{0,40}limit|a usage limit(?! recent))|^you(.re| are) out of (free|usage)|^your org(anization)? (is out of|has reached its spend)|^((usage|5-hour|24-hour|weekly|(org |organization |monthly )?(spend|usage)) )?limit reached(?!\. (this|you.re))|^out of (extra )?usage$|^du hast (dein|folgendes) (?!projekt).{0,40}limit(?! fast).{0,30} erreicht|^du hast bis .{0,40}keine kostenlosen|^(dein nutzungskontingent ist|kontingent) aufgebraucht|^das nutzungskontingent deiner|^deiner? organisation (hat (kein(e extra-| )nutzung|(ihr|das) ausgaben)|stehen keine nutz|ist das nutz)|^((nutzungs|ausgaben|(5|24)-stunden-|wöchentliches ))?limit erreicht(?!\. (dieses|du verwendest))|" + Tongues.Limit, text);
    }

    /// <summary>The whole notice with its dots, so talk of it in a chat does not count.</summary>
    public static bool IsCompacting(string text)
    {
        return text.Length < 250 && Matches(@"^(compacting( (our|the|this))?( (conversation|session|chat))?( so we can keep chatting)?|komprimiere|wir komprimieren unsere unterhaltung, damit wir weiterchatten können|(sitzung|chat|unterhaltung) wird komprimiert) ?(…|\.\.\.)$|" + Tongues.Compact, text);
    }

    /// <summary>An artifact lies under the same address, but is no session.</summary>
    public static bool IsCode(string page) { return Matches("^/(epitaxy|code)(/(?!artifacts?(/|$))|$)", page); }

    /// <summary>The id of the session in front, where it runs on this computer.</summary>
    public static string SessionOf(string page)
    {
        var id = Regex.Match(page ?? "", "^/(epitaxy|code)/(local_[A-Za-z0-9_-]{8,80})(/|$)");
        return id.Success ? id.Groups[2].Value : null;
    }

    /// <summary>For the report: the kind of session, never its id.</summary>
    public static string KindOf(string page)
    {
        var kind = Regex.Match(page, "^/(epitaxy|code)/(local|session|cse)_");
        return kind.Success ? "/" + kind.Groups[2].Value : IsCode(page) && page.Trim('/').Contains("/") ? "/andere" : "";
    }

    /// <summary>The id in the address: local_ runs on this computer, session_ and cse_ do not.</summary>
    public static bool IsElsewhere(string page) { return Matches("^/(epitaxy|code)/(session|cse)_", page); }

    /// <summary>
    /// The label under the message box that says where a session runs, for SSH
    /// and WSL, whose ids are local. Some carry a title: "Umgebung: WSL".
    /// </summary>
    public static bool IsAway(string label) { return Matches(@"^([^:]{1,30}: ?)?(remote control|cloud|ssh|wsl)\b", label); }

    public static bool IsChat(string page)
    {
        return Matches("^/(chat|new|projects?|cowork|task)(/|$)", page);
    }
}
