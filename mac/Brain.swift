import Foundation

/// Turns what is seen in the window into a mood. No clock of its own.
struct Brain {
  static let sleepAfter = 120.0, cheerFor = 3.5, shockFor = 2.5, poseFor = 4.0
  /// The stop button can flicker between two steps of one answer.
  static let doneAfter = 1.5
  /// In a long answer he takes breaks, of this length each.
  static let boredAfter = 180.0, breakFor = 20.0
  /// Left alone he goes and builds something, for so long, and again after a while.
  static let outsideAfter = 25.0, outsideFor = 24.0, outsideEvery = 180.0

  private var base = Mood.idle
  private var lastWork = 0.0
  private(set) var isBusy = false
  /// Whether this answer was seen from its start, and nothing held it up.
  private var isWhole = false, hasSeenRest = false
  /// How long the answer took that ended with the last look.
  private(set) var took: Double?
  /// For how long Claude has been at this answer, as far as that is known.
  func busy(at now: Double) -> Double? { isBusy && isWhole && now - lastWork < 5 ? now - busySince : nil }
  private var hasFailed = false
  private var hadError = false
  private var page: String?
  private var isSpent = false
  private var reaction: (mood: Mood, until: Double)?
  private var poses: [Mood] = []
  private var poseUntil: Double?
  private var quietSince: Double
  private var busySince = 0.0
  private var danceUntil = 0.0

  /// Counts up with every answer that came to its end.
  var done: Int { counts.done }
  /// The same for errors and for questions to the person.
  private(set) var counts = Counts()
  private var wasAsking = false
  /// Beside the person, as long as the focus time runs.
  var isStudying = false
  /// Whether he takes breaks in a long wait.
  var getsBored = true
  /// With music he dances while nothing else is on. Awake for a while after it.
  var hasMusic = false { didSet { if oldValue && !hasMusic { hadMusic = true } } }
  private var hadMusic = false
  func isDancing(at now: Double) -> Bool { now < danceUntil }
  /// What the season has him build; none, he stays as he is.
  var outside: Mood?
  private var restSince: Double
  var isPosing: Bool { !poses.isEmpty }

  /// What the mod in the Code tab says he does: it knows better than a look.
  var told: Mood?

  /// False while the window cannot be read: then he only waits, since sleep
  /// would say that nothing is going on.
  var canSee = true

  init(now: Double) { (quietSince, restSince) = (now, now) }

  /// Where the mod tells of the session, it also counts and reacts.
  mutating func see(_ seen: Sight, at now: Double, isTold: Bool = false) {
    took = nil
    // Leaving a running chat for another is not the end of its answer.
    if seen.page != page {
      if let page, page != "/new", page != "/" {
        (isBusy, hasSeenRest) = (false, false)
        // Nor is an error that stood there before a new fright.
        hadError = seen.hasError
      }
      page = seen.page
    }
    if seen.isAsking && !wasAsking && !isTold { counts.asked += 1 }
    wasAsking = seen.isAsking
    base = seen.isAsking ? .wave : seen.isCompacting ? .vacuum : seen.isWorking ? .work : .idle
    if base != .idle {
      if !isBusy {
        hasFailed = false
        busySince = now
        isWhole = hasSeenRest
      }
      isBusy = true
      lastWork = now
      quietSince = now
    }
    // Waiting for the person is not Claude's time.
    if base == .wave { isWhole = false }
    if base == .idle { hasSeenRest = true }
    isSpent = seen.isSpent
    // An answer cut off by the limit is nothing to cheer.
    if isSpent { hasFailed = true }
    if seen.hasError && !hadError && !isTold {
      counts.failed += 1
      hasFailed = true
      reaction = (.shock, now + Brain.shockFor)
      quietSince = now
    }
    hadError = seen.hasError
    if isBusy && base == .idle {
      if now - lastWork < Brain.doneAfter {
        base = .work
      } else {
        // Not looked at for a while, nobody knows when it ended.
        if isWhole && !hasFailed && now - lastWork < 5 { took = lastWork - busySince }
        isBusy = false
        quietSince = now
        if !hasFailed && !isTold {
          reaction = (.cheer, now + Brain.cheerFor)
          counts.done += 1
        }
      }
    }
  }

  mutating func pose(_ moods: [Mood]) {
    poses = moods
    // The clock starts once he is on screen.
    poseUntil = nil
  }

  mutating func react(_ mood: Mood, for seconds: Double, at now: Double) {
    reaction = (mood, now + seconds)
    quietSince = now
  }

  mutating func dance(at now: Double) { danceUntil = isDancing(at: now) ? 0 : now + 180 }

  /// Touched he is awake.
  mutating func wake(at now: Double) { (quietSince, restSince) = (now, now) }

  mutating func mood(at now: Double) -> Mood {
    let one = plain(at: now)
    guard one == .idle, !isPosing, let outside else {
      restSince = now
      return one
    }
    let rest = (now - restSince).truncatingRemainder(dividingBy: Brain.outsideEvery) - Brain.outsideAfter
    return rest >= 0 && rest < Brain.outsideFor ? outside : one
  }

  private mutating func plain(at now: Double) -> Mood {
    if hadMusic { (hadMusic, quietSince) = (false, now) }
    if !poses.isEmpty {
      if poseUntil == nil { poseUntil = now + Brain.poseFor }
      if let until = poseUntil, now > until {
        poses.removeFirst()
        poseUntil = now + Brain.poseFor
        // Awake after the show, not straight to sleep.
        if poses.isEmpty { quietSince = now }
      }
    }
    if let pose = poses.first { return pose }
    if let told {
      if told == .wave { return told }
      if let reaction, now < reaction.until { return reaction.mood }
      switch told {
      case .idle, .asleep, .spent: break
      // The level is counted here.
      case .levelup: return .cheer
      default: return told
      }
      if isDancing(at: now) { return .dance }
      if isStudying { return .study }
      if told == .spent { return told }
      if hasMusic { return .dance }
      return told == .asleep && now - quietSince > Brain.sleepAfter ? told : .idle
    }
    if base == .wave { return .wave }
    if let reaction, now < reaction.until { return reaction.mood }
    if base == .vacuum { return base }
    if isDancing(at: now) { return .dance }
    if getsBored && base == .work && now - busySince > Brain.boredAfter {
      let turn = Int((now - busySince - Brain.boredAfter) / Brain.breakFor) % 4
      if turn % 2 == 0 { return turn == 0 ? .yoyo : .fish }
    }
    if base == .idle && isStudying { return .study }
    if base == .idle && isSpent { return .spent }
    if base == .idle && hasMusic { return .dance }
    return canSee && base == .idle && now - quietSince > Brain.sleepAfter ? .asleep : base
  }
}

/// Where he is needed: in a chat, in a session that runs on another computer, so
/// no mod here knows it, or in one of the Code tab whose mod has given him over.
/// Unknown counts as no, or he could be there twice.
struct Place {
  private var isChat = false, code: String?
  private var seenAt = -Double.infinity

  mutating func see(_ page: String?, isAway: Bool = false, at now: Double) {
    guard let page else { return }
    isChat = Words.isChat(page) || (Words.isCode(page) && (isAway || Words.isElsewhere(page)))
    code = Words.session(page)
    seenAt = now
  }

  /// One look can fail while a page changes; that alone must not hide him.
  func isChat(at now: Double) -> Bool { isChat && now - seenAt < 3 }
  /// The session of the Code tab in front.
  func code(at now: Double) -> String? { now - seenAt < 3 ? code : nil }
}

/// Whether the chat in front shows its message box. With a file opened over
/// the whole window, or a picture shown large, the chat is hidden: then he has
/// no place to stand on.
struct ChatBox {
  private var misses = 0
  /// The chat that had its box when last seen.
  private var home: String?, page: String?

  /// A look that read nothing says nothing; a page that is no chat has no say.
  /// While the Code tab asks something, the question stands where the box was.
  mutating func see(_ sight: Sight?, isAsking: Bool = false) {
    guard let sight, let page = sight.page else { return }
    self.page = page
    guard Words.isChat(page) || Words.isCode(page), sight.corner == nil, !isAsking else { return (misses, home) = (0, page) }
    misses += 1
  }

  /// It was here just now: no need to wait for a page still coming.
  var isSamePage: Bool { page == home }
  var isUnsure: Bool { misses > 0 && !isGone }
  var isGone: Bool { misses >= (isSamePage ? 2 : 4) }
}

/// What one look at the Claude window found.
struct Sight {
  var isWorking = false
  var isAsking = false
  var hasError = false
  var isSpent = false
  var isCompacting = false
  /// Used of the limit the app names, in percent: the one closest to its end.
  var used: Int?
  /// Which limit it is: "5H", "WEEK", or nothing where the page does not say.
  var limit = "5H"
  var page: String?
  /// The label under the message box says that the session runs on another computer.
  var isAway = false
  /// The page's title, read only where it can be bookmarked.
  var title = ""
  /// The names of the buttons at the message box, to tell what was missed.
  var nearby: [String] = []
  /// The message box's top right corner, in screen points, y down.
  var corner: CGPoint?
  /// Where the message box begins on the left, and what stands at the bottom of the window beside it.
  var boxLeft: CGFloat?
  var low: [CGRect] = []
  /// The message boxes of chats beside it: he can land there.
  var side: [CGRect] = []
}

/// The same words in the app's other languages: French, Spanish, Portuguese, Italian,
/// Japanese, Korean, Indonesian and Hindi, taken from the app's own texts.
enum Tongues {
  static let stop = [
    #"^arrêter\sla\sréponse"#,
    #"^detener\srespuesta"#,
    #"^interromper\sresposta"#,
    #"^interrompi\s(la\s)?risposta"#,
    #"応答を停止$"#,
    #"응답\s중[단지]$"#,
    #"^hentikan\srespons"#,
    #"^जवाब\sको\sरोकें$"#,
  ].joined(separator: "|")
  /// A bare one, only for a button at the message box.
  static let near = #"^(arrêter|detener|parar|ferma|interrompi|停止|중지|hentikan|berhenti|रोकें)$"#
  static let send = [
    #"^(envoyer|enviar|invia|送信|보내기|kirim|भेजें)$"#,
    #"^envoyer\s(le|un)\smessage"#,
    #"^enviar\s(un\s|uma\s)?(mensaje|mensagem)"#,
    #"^invia\s(un\s)?messaggio"#,
    #"メッセージを送信$"#,
    #"메시지\s보내기$"#,
    #"^kirim\spesan"#,
    #"(मैसेज|संदेश)\sभेजें$"#,
    #"^(dicter|dictar|ditar|detta|dikte|音声入力|받아쓰기|बोलकर\sलिखें)$"#,
    #"mode\svocal|modo\sde\svo[zc]|modalità\svocale|音声モード|음성\s모드|mode\ssuara|वॉइस\sमोड"#,
  ].joined(separator: "|")
  static let allow = [
    #"^((toujours\s|tout\s)?autoriser|approuver|(sempre\s)?permitir|aprobar|aprovar|consenti|approva|(selalu\s)?izinkan|setujui)\b"#,
    #"^((このチャットで|すべて|一度だけ|今回のみ|常に)?許可|すべてのタスクに許可する|(リクエストを|計画を)?承認|((모두|항상|한\s번만?|모든\s작업에|이\s채팅)\s)?허용|((계획|요청)\s)?승인|((सभी\sको|एक\sबार|हमेशा|इस\sचैट\sके\sलिए|सभी\sटास्क\sके\sलिए)\s)?अनुमति\sदें|((अनुरोध|योजना)\s)?स्वीकार\sकरें|स्वीकृत\sकरें|मंज़ूरी\sदें)(\s?[⌘⌃⌥⇧⏎↵].*)?$"#,
  ].joined(separator: "|")
  static let error = [
    #"erreur|échec|échoué|impossible|n.a\spas\spu"#,
    #"no\sse\spudo|no\sse\sha\spodido|falló|\berro\b|falha|não\sfoi\spossível"#,
    #"errore|impossibile|non\sriuscit"#,
    #"エラー|失敗|できません"#,
    #"오류|실패|못했습니다|수\s없습니다"#,
    #"kesalahan|gagal|tidak\sdapat"#,
    #"गड़बड़ी|त्रुटि|विफल|नहीं"#,
  ].joined(separator: "|")
  static let limit = [
    #"^limite\s(d.utilisation\s(de\sl.organisation\s)?|de\sdépenses\s(de\sl.organisation\s|mensuelle\s)?|hebdomadaire\s|(de|sur)\s(5|24)\sheures\s)?atteinte(?!\sà)"#,
    #"^vous\savez\satteint\s(votre\slimite\s(d.utilisation|de\sdépenses|de\smessages|hebdomadaire|sur\s5)|une\slimite\sd.utilisation)"#,
    #"^vous\sn.avez\splus\sde\smessages\sgratuits"#,
    #"^votre\sorganisation\s(a\satteint\ssa\slimite\sde\sdépenses|a\sépuisé\sson\squota|n.a\splus\s(de\scrédits|d.utilisation))"#,
    #"^utilisation\s(supplémentaire\s)?épuisée"#,
    #"^(has\salcanzado|alcanzaste)\s(tu|el|un)\slímite\s(de\s(uso|gasto|mensajes|5\shoras)|semanal)"#,
    #"^límite\s(de\suso\s(de\sla\sorganización\s)?|de\sgastos?\s(de\sla\sorganización\s|mensual\s)?|semanal\s|de\s(5|24)\shoras\s)?alcanzado"#,
    #"^se\s(ha\salcanzado|alcanzó)\sel\slímite\sde\suso"#,
    #"^no\ste\squedan?\s(uso\sdisponible|mensajes\sgrat)"#,
    #"^(te\shas\squedado|se\sha\squedado|te\squedaste)\ssin\smensajes"#,
    #"^tu\sorganización\s(ha\sagotado|agotó|(ha\salcanzado|alcanzó)\s(el|su)\slímite\sde\s(uso|gasto)|(se\sha\squedado|se\squedó)\ssin\s(uso|créditos))"#,
    #"^uso\s(adicional\s)?agotado"#,
    #"^limite\s(de\suso\s(da\sorganização\s)?|(mensal\s)?de\sgastos\s(da\sorganização\s)?|semanal\s|de\s(5|24)\shoras\s)?atingido"#,
    #"^você\satingiu\s(seu|o|um)\slimite\s(de\s(uso|gastos|mensagens|5\shoras)|semanal|mensal)"#,
    #"^você\s(está\ssem|não\stem\smais)\smensagens"#,
    #"^seu\suso\sdisponível\sacabou"#,
    #"^suas\smensagens\sgratuitas\sacabaram"#,
    #"^sua\sorganização\s(atingiu\so\slimite\sde\s(uso|gastos)|(está|ficou)\ssem\s(créditos|uso)|não\stem\smais\suso)"#,
    #"^uso\s(extra\s)?esgotado"#,
    #"^hai\sraggiunto\s(il\s(tuo\s)?|un\s)limite\s(di\s(utilizzo|spesa|messaggi|5\sore)|settimanale|per\si\smessaggi)"#,
    #"^limite\s(di\sutilizzo\s(dell.organizzazione\s)?|di\sspesa\s(dell.organizzazione\s|mensile\s)?|settimanale\s|(di|delle)\s(5|24)\sore\s)?raggiunto"#,
    #"^hai\sesaurito\s(i\smessaggi|l.utilizzo)"#,
    #"^non\shai\spiù\smessaggi"#,
    #"^la\stua\sorganizzazione\sha\s(esaurito|raggiunto\sil\slimite\sdi\s(spesa|utilizzo))"#,
    #"^utilizzo\s(extra\s)?esaurito"#,
    #"^(claude\s?の?\s?)?((5|24)\s?時間の|週間の?|週次|月間の?)?(使用量の|使用|利用|支出|メッセージの?|無料メッセージの)?(上限|制限)に達し(まし|たため|て)"#,
    #"^組織(の使用量が|が今月の支出)上限に達し"#,
    #"^利用量超過"#,
    #"^組織の使用クレジット(がなくなり|を使い切り)"#,
    #"^使用量が残っていない"#,
    #"^(claude\s)?((5|24)시간\s|주간\s(claude\s)?|월(간|별)?\s)?(메시지\s|사용량?\s|지출\s)?(한도|제한)에?\s도달(했|함|\s?·|$)"#,
    #"^사용량(을\s모두\s소진|\s초과)"#,
    #"^조직의\s(추가\s)?사용(량|\s크레딧)(이|을)\s(모두\s)?소진"#,
    #"^무료\s메시지를\s모두"#,
    #"^anda\s(telah\s)?mencapai\sbatas\s(5\sjam|mingguan|pengeluaran|penggunaan|pesan)"#,
    #"^batas\s(5\sjam\s|24\sjam\s|mingguan\s|pengeluaran\s(bulanan\s)?|penggunaan\s)?tercapai"#,
    #"^(kuota|pesan\sgratis|kredit\spenggunaan|penggunaan\stambahan|batas\spenggunaan)\s.{0,45}habis"#,
    #"^kuota\shabis"#,
    #"^organisasi\sanda\s(telah\s)?(kehabisan|mencapai\sbatas\s(penggunaan|pengeluaran))"#,
    #"^anda\s(telah\s)?kehabisan\spesan"#,
    #"^(आप\sअपनी\s|आपकी\s)?((5|24)[\s-]घंटे\sकी\s|साप्ताहिक\s(claude\s)?|मासिक\s)?(मैसेज\s|संदेश\s|उपयोग\s(की\s)?|इस्तेमाल\sकी\s|खर्च\s)?सीमा\s(पूरी\sहो\sगई|तक\sपहु[ँं]च\sगए|पहु[ँं]च\sगई|समाप्त\sहो\sगई)"#,
    #"^उपयोग\sसमाप्त"#,
    #"^आपके\sसंगठन\s.{0,8}(उपयोग|उपलब्ध)\s.{0,20}(खत्म|समाप्त)\sहो"#,
  ].joined(separator: "|")
  static let compact = #"^(compactage(\sde\sla\ssession)?|compression\sde\snotre\sconversation\sen\scours\s.{1,60}|compactando(\s(la\s)?sesión|\ssessão|\s(nuestra|nossa)\s.{1,60})?|compattazione(\sin\scorso|\ssessione|\sdella\sconversazione\s.{1,60})?|(セッションを)?圧縮中|会話を圧縮して.{1,40}|(세션\s)?압축\s중|대화를\s계속하기\s위해\s압축하고\s있습니다|memadatkan(\ssesi|\spercakapan\s.{1,60})?|(सेशन\s)?संक्षिप्त\sकिया\sजा\sरहा\sहै|हम\sअपनी\sबातचीत\sको\sसंक्षिप्त\s.{1,60})\s?(…|\.\.\.)$"#
  /// The five hours: the limit first and then the figure, or the other way round.
  static let before = #"^(5-hour\slimit\sat|5-stunden-limit\sbei|limite\sde\s5\sheures\satteinte\sà|límite\sde\s5\shoras\sal|limite\sde\s5\shoras\sem|limite\sdi\s5\sore:|5\s?時間の(利用)?上限の|5시간\s(사용량\s제한|한도)의|5시간\s한도\s중|batas\s5\sjam\stelah\smencapai|(आप(की|ने\sअपनी)\s)?5\sघंटे\sकी\sसीमा\sका)\s?[0-9]{1,3}\s*%"#
  static let after = #"^(plus\sde\s|vous\savez\sutilisé\s(plus\sde\s)?|(has\susado|usaste)\s(más\sd)?el\s|mais\sde\s|você\susou\s(mais\sde\s)?|hai\s(usato|utilizzato)\s(oltre\s|più\sdi\s)?|lebih\sdari\s|anda\stelah\smenggunakan\s)?[0-9]{1,3}\s*%\s(de\svotre\slimite\sde\s5\sheures|de\stu\slímite\sde\s5\shoras|do\sseu\slimite\sde\s5\shoras|del\slimite\sdi\s5\sore|(dari\s)?batas\s5\sjam)"#
  /// The plan's figure on its own button, up to the figure.
  static let ring = #"^(?:afficher\sles\slimites\sd.utilisation|ver\sl[íi]mites\sde\suso|visualizza\slimiti\sdi\sutilizzo|使用量の上限を表示|사용량\s한도\s보기|lihat\sbatas\spenggunaan|उपयोग\sसीमाएं\sदेखें)\s·\s(?:(?:plano?|forfait|piano|プラン|플랜|paket|प्लैन)\s)?"#
  static let part = #"^(?:(?:utilisation|uso|utilizzo|penggunaan)\s?:\s)?"#
  static let of = #"(?:de\sla\slimite\sde\s5\sheures|del\slímite\sde\s5\shoras|do\slimite\sde\s5\shoras|del\slimite\sdi\s5\sore|dari\sbatas\s5\sjam)"#
  static let week = #"^(?:(?:utilisation|uso|utilizzo|penggunaan|使用量|사용량|उपयोग)\s?[:：]\s?)?(?:hebdomadaire|semanal|settimanale|週次|毎週|주간|매주|mingguan|साप्ताहिक)[^%:：]{0,60}[:：]\s?"#
  static let whole = #"^(?:(?:使用量|사용량|उपयोग)\s?[:：]\s?)?(?:5\s?時間の上限の|5시간\s한도의|5\sघंटे\sकी\sसीमा\sका)\s?"#
}

enum Words {
  static func matches(_ pattern: String, _ text: String) -> Bool {
    text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
  }
  /// Clear enough to count anywhere on the page. A bare "Stop" is not: previews,
  /// servers and background tasks have one too.
  static func isStop(_ name: String) -> Bool {
    matches(
      "stop (response|generating|claude)|(antwort|generierung|claude) (stoppen|anhalten|abbrechen)|" + Tongues.stop,
      name)
  }
  /// What only the message box has beside it.
  static func isSend(_ name: String) -> Bool {
    isStop(name)
      || matches(
        "^(stop|stopp(en)?|anhalten)$|^(send|senden)$|^send (a )?message|^nachricht senden|^(diktieren|dictate)|sprachmodus|voice mode|" + Tongues.near + "|" + Tongues.send,
        name)
  }
  /// The plan's own figure, however the page names it: "View usage limits · 77% used",
  /// "View usage limits · Plan 77%", "Usage: 77% of 5-hour limit, …" or
  /// "Usage: Weekly · all models: 40%". A full context window is not usage.
  static func used(_ name: String) -> Int? {
    guard name.count <= 300 else { return nil }
    for form in [
      "^(view usage limits|nutzungslimits anzeigen) · (plan )?\\d{1,3}(?=\\s*%)",
      "^((usage|nutzung): )?\\d{1,3}(?=\\s*% (of 5-hour limit|des 5-stunden-limits))",
      "^((usage|nutzung): (?!context|kontext)|(?=weekly|wöchentlich))[^%:]{1,60}: \\d{1,3}(?=\\s*%)",
      Tongues.ring + "\\d{1,3}(?=\\s*%)", Tongues.part + "\\d{1,3}(?=\\s*%\\s" + Tongues.of + ")",
      Tongues.whole + "\\d{1,3}(?=\\s*%)", Tongues.week + "\\d{1,3}(?=\\s*%)",
    ] {
      guard let part = name.range(of: form, options: [.regularExpression, .caseInsensitive]) else { continue }
      let used = Int(name[part].reversed().prefix { $0.isNumber }.reversed().map(String.init).joined())
      return used.flatMap { $0 <= 100 ? $0 : nil }
    }
    return nil
  }
  /// Which limit it is: "5H", "WEEK", or nothing where the page does not say.
  static func limit(_ name: String) -> String {
    matches("5-hour limit|5-stunden-limit|\\d\\s*%\\s" + Tongues.of + "|" + Tongues.whole, name) ? "5H"
      : matches("(weekly|wöchentlich)[^%]*%|" + Tongues.week, name) ? "WEEK" : ""
  }
  /// The notice at the message box, like "Over 90% of your 5-hour limit used"
  /// or "5-hour limit at 85%".
  static func usedNotice(_ text: String) -> Int? {
    guard text.count < 160,
      matches(
        "^(over |you.ve used |über |du hast )?\\d{1,3}\\s*% (of your 5-hour limit|deines 5-stunden-limits)\\b|" + Tongues.before + "|" + Tongues.after, text),
      let part = text.range(of: "\\d{1,3}(?=\\s*%)", options: .regularExpression),
      let used = Int(text[part]), used <= 100
    else { return nil }
    return used
  }
  /// Looser, for a button that sits at the message box itself.
  static func isStopNearby(_ name: String) -> Bool {
    matches("\\b(stop|stopp|stoppen|anhalten|abbrechen)\\b|" + Tongues.near + "|" + Tongues.stop, name)
      && !matches("aufnahme|diktat|record|dictat|sprach|voice", name)
  }
  static func isAllow(_ name: String) -> Bool {
    matches(
      "^(always allow|allow|approve|(einmal |immer )?(erlauben|zulassen)|genehmigen)\\b|" + Tongues.allow, name)
  }
  static func isError(_ text: String) -> Bool {
    matches(
      "error|went wrong|failed|couldn.t|could not|unable|fehler|schiefgelaufen|fehlgeschlagen|konnte nicht|" + Tongues.error,
      text)
  }
  /// The app's own notices, from their first word on.
  static func isLimit(_ text: String) -> Bool {
    text.count < 250
      && matches(
        "^you(.ve| have)? (hit|reached) (your (?!project|organi).{0,40}limit|a usage limit(?! recent))|^you(.re| are) out of (free|usage)|^your org(anization)? (is out of|has reached its spend)|^((usage|5-hour|24-hour|weekly|(org |organization |monthly )?(spend|usage)) )?limit reached(?!\\. (this|you.re))|^out of (extra )?usage$|^du hast (dein|folgendes) (?!projekt).{0,40}limit(?! fast).{0,30} erreicht|^du hast bis .{0,40}keine kostenlosen|^(dein nutzungskontingent ist|kontingent) aufgebraucht|^das nutzungskontingent deiner|^deiner? organisation (hat (kein(e extra-| )nutzung|(ihr|das) ausgaben)|stehen keine nutz|ist das nutz)|^((nutzungs|ausgaben|(5|24)-stunden-|wöchentliches ))?limit erreicht(?!\\. (dieses|du verwendest))|" + Tongues.limit,
        text)
  }
  static func isCompacting(_ text: String) -> Bool {
    text.count < 250
      && matches(
        "^(compacting( (our|the|this))?( (conversation|session|chat))?( so we can keep chatting)?|komprimiere|wir komprimieren unsere unterhaltung, damit wir weiterchatten können|(sitzung|chat|unterhaltung) wird komprimiert) ?(…|\\.\\.\\.)$|" + Tongues.compact,
        text)
  }
  /// Naming the chat pages, not the others, keeps him off any page not thought of.
  static func isChat(_ page: String) -> Bool {
    matches("^/(chat|new|projects?|cowork|task)(/|$)", page)
  }
}
