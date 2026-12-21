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
    // Leaving a running chat for another is not the end of its answer.
    if seen.page != page {
      if let page, page != "/new", page != "/" {
        isBusy = false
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
      }
      isBusy = true
      lastWork = now
      quietSince = now
    }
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

/// Where he is needed: in a chat, or in a session of the Code tab whose mod has
/// given him over. Unknown counts as no, or he could be there twice.
struct Place {
  private var isChat = false, code: String?
  private var seenAt = -Double.infinity

  mutating func see(_ page: String?, at now: Double) {
    guard let page else { return }
    isChat = Words.isChat(page)
    code = Words.session(page)
    seenAt = now
  }

  /// One look can fail while a page changes; that alone must not hide him.
  func isChat(at now: Double) -> Bool { isChat && now - seenAt < 3 }
  /// The session of the Code tab in front.
  func code(at now: Double) -> String? { now - seenAt < 3 ? code : nil }
}

/// Whether the chat in front shows its message box. With a file opened over
/// the whole window the chat is hidden: then he has no place to stand on.
struct ChatBox {
  private var misses = 0
  /// The chat that had its box when last seen.
  private var home: String?, page: String?

  /// A look that read nothing says nothing; a page that is no chat has no say.
  mutating func see(_ sight: Sight?) {
    guard let sight, let page = sight.page else { return }
    self.page = page
    guard Words.isChat(page), sight.corner == nil else { return (misses, home) = (0, page) }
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
  /// Used of the five hours in percent, where the app shows its ring.
  var used: Int?
  var page: String?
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

enum Words {
  static func matches(_ pattern: String, _ text: String) -> Bool {
    text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
  }
  /// Clear enough to count anywhere on the page. A bare "Stop" is not: previews,
  /// servers and background tasks have one too.
  static func isStop(_ name: String) -> Bool {
    matches(
      "stop (response|generating|claude)|(antwort|generierung|claude) (stoppen|anhalten|abbrechen)",
      name)
  }
  /// What only the message box has beside it.
  static func isSend(_ name: String) -> Bool {
    isStop(name)
      || matches(
        "^(stop|stopp(en)?|anhalten)$|^(send|senden)$|^send (a )?message|^nachricht senden|^(diktieren|dictate)|sprachmodus|voice mode",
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
    ] {
      guard let part = name.range(of: form, options: [.regularExpression, .caseInsensitive]) else { continue }
      let used = Int(name[part].reversed().prefix { $0.isNumber }.reversed().map(String.init).joined())
      return used.flatMap { $0 <= 100 ? $0 : nil }
    }
    return nil
  }
  /// The notice at the message box, like "Over 90% of your 5-hour limit used".
  static func usedNotice(_ text: String) -> Int? {
    guard text.count < 160,
      matches("^(over |you.ve used |über |du hast )?\\d{1,3}\\s*% (of your 5-hour limit|deines 5-stunden-limits)\\b", text),
      let part = text.range(of: "\\d{1,3}(?=\\s*%)", options: .regularExpression),
      let used = Int(text[part]), used <= 100
    else { return nil }
    return used
  }
  /// Looser, for a button that sits at the message box itself.
  static func isStopNearby(_ name: String) -> Bool {
    matches("\\b(stop|stopp|stoppen|anhalten|abbrechen)\\b", name)
      && !matches("aufnahme|diktat|record|dictat|sprach|voice", name)
  }
  static func isAllow(_ name: String) -> Bool {
    matches(
      "^(always allow|allow|approve|(einmal |immer )?(erlauben|zulassen)|genehmigen)\\b", name)
  }
  static func isError(_ text: String) -> Bool {
    matches(
      "error|went wrong|failed|couldn.t|could not|unable|fehler|schiefgelaufen|fehlgeschlagen|konnte nicht",
      text)
  }
  /// The app's own notices, English and German, from their first word on.
  static func isLimit(_ text: String) -> Bool {
    text.count < 250
      && matches(
        "^you(.ve| have)? (hit|reached) (your (?!project|organi).{0,40}limit|a usage limit(?! recent))|^you(.re| are) out of (free|usage)|^your org(anization)? (is out of|has reached its spend)|^((usage|5-hour|24-hour|weekly|(org |organization |monthly )?(spend|usage)) )?limit reached(?!\\. (this|you.re))|^out of (extra )?usage$|^du hast (dein|folgendes) (?!projekt).{0,40}limit(?! fast).{0,30} erreicht|^du hast bis .{0,40}keine kostenlosen|^(dein nutzungskontingent ist|kontingent) aufgebraucht|^das nutzungskontingent deiner|^deiner? organisation (hat (kein(e extra-| )nutzung|(ihr|das) ausgaben)|stehen keine nutz|ist das nutz)|^((nutzungs|ausgaben|(5|24)-stunden-|wöchentliches ))?limit erreicht(?!\\. (dieses|du verwendest))",
        text)
  }
  static func isCompacting(_ text: String) -> Bool {
    text.count < 250
      && matches(
        "^(compacting( (our|the|this))?( (conversation|session|chat))?( so we can keep chatting)?|komprimiere|wir komprimieren unsere unterhaltung, damit wir weiterchatten können|(sitzung|chat|unterhaltung) wird komprimiert) ?(…|\\.\\.\\.)$",
        text)
  }
  /// Naming the chat pages, not the others, keeps him off any page not thought of.
  static func isChat(_ page: String) -> Bool {
    matches("^/(chat|new|projects?|cowork|task)(/|$)", page)
  }
}
