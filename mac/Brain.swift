import Foundation

/// Turns what is seen in the window into a mood. No clock of its own.
struct Brain {
  static let sleepAfter = 120.0, cheerFor = 3.5, shockFor = 2.5, poseFor = 4.0
  /// The stop button can flicker between two steps of one answer.
  static let doneAfter = 1.5

  private var base = Mood.idle
  private var lastWork = 0.0
  private var isBusy = false
  private var hasFailed = false
  private var hadError = false
  private var page: String?
  private var isSpent = false
  private var reaction: (mood: Mood, until: Double)?
  private var poses: [Mood] = []
  private var poseUntil: Double?
  private var quietSince: Double

  /// False while the window cannot be read: then he only waits, since sleep
  /// would say that nothing is going on.
  var canSee = true

  init(now: Double) { quietSince = now }

  mutating func see(_ seen: Sight, at now: Double) {
    // Leaving a running chat for another is not the end of its answer.
    if seen.page != page {
      if let page, page != "/new", page != "/" {
        isBusy = false
        // Nor is an error that stood there before a new fright.
        hadError = seen.hasError
      }
      page = seen.page
    }
    base = seen.isAsking ? .wave : seen.isCompacting ? .vacuum : seen.isWorking ? .work : .idle
    if base != .idle {
      if !isBusy { hasFailed = false }
      isBusy = true
      lastWork = now
      quietSince = now
    }
    isSpent = seen.isSpent
    // An answer cut off by the limit is nothing to cheer.
    if isSpent { hasFailed = true }
    if seen.hasError && !hadError {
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
        if !hasFailed { reaction = (.cheer, now + Brain.cheerFor) }
      }
    }
  }

  mutating func pose(_ moods: [Mood]) {
    poses = moods
    // The clock starts once he is on screen.
    poseUntil = nil
  }

  mutating func mood(at now: Double) -> Mood {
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
    if base == .wave { return .wave }
    if let reaction, now < reaction.until { return reaction.mood }
    if base == .idle && isSpent { return .spent }
    return canSee && base == .idle && now - quietSince > Brain.sleepAfter ? .asleep : base
  }
}

/// Whether a chat is in front. Unknown counts as no: the Code tab has a figure
/// of its own, and without the permission the two cannot be told apart.
struct Place {
  private var isChat = false
  private var seenAt = -Double.infinity

  mutating func see(_ page: String?, at now: Double) {
    guard let page else { return }
    isChat = Words.isChat(page)
    seenAt = now
  }

  /// One look can fail while a page changes; that alone must not hide him.
  func isChat(at now: Double) -> Bool { isChat && now - seenAt < 3 }
}

/// What one look at the Claude window found.
struct Sight {
  var isWorking = false
  var isAsking = false
  var hasError = false
  var isSpent = false
  var isCompacting = false
  var page: String?
  /// The names of the buttons at the message box, to tell what was missed.
  var nearby: [String] = []
  /// The message box's top right corner, in screen points, y down.
  var corner: CGPoint?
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
  /// Chat alone: the Code tab has its own figure, the mod's. Naming the chat
  /// pages, not the others, keeps him off any page not thought of.
  static func isChat(_ page: String) -> Bool {
    matches("^/(chat|new|projects?|cowork|task)(/|$)", page)
  }
}
