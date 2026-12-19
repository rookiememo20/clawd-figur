/// What he looks in for, the most important last.
enum News: Int, CaseIterable {
  case done, fresh, nearly, spent, failed, asks

  /// The same thing must not bring him twice; a limit is told once and for all.
  var again: Double { self == .fresh || self == .nearly || self == .spent ? 1800 : 20 }
  var mood: Mood { self == .failed ? .startle : self == .nearly || self == .spent ? .pant : .peek }
  /// The file the mod in the Code tab leaves for it.
  var file: String { "\(self)" }
  var text: String {
    switch self {
    case .done: return local("Claude is done!", "Claude ist fertig!")
    case .asks: return local("Claude needs you!", "Claude braucht dich!")
    case .failed: return local("Something went wrong!", "Da ging was schief!")
    case .nearly: return local("Your limit is almost used up!", "Dein Limit ist bald aufgebraucht!")
    case .spent: return local("Your limit is used up!", "Dein Limit ist aufgebraucht!")
    case .fresh: return local("Your limit is fresh again!", "Dein Limit ist wieder frisch!")
    }
  }
}

/// How often each thing happened up to now.
struct Counts: Equatable {
  var done = 0, failed = 0, asked = 0
}

/// Follows how much of the limit is used and says when it is worth a word.
struct Meter {
  static let high = 80, low = 20
  private(set) var level = 0
  private var told: [News: Double] = [:]
  /// High or used up: it is worth looking out for the new start.
  var isHigh: Bool { level > 0 }

  mutating func read(_ used: Int, at now: Double) -> News? {
    let before = level
    level = used >= 100 ? 2 : used >= Meter.high ? max(1, level) : used < Meter.low ? 0 : min(1, level)
    guard level != before else { return nil }
    let news: News = level == 2 ? .spent : level == 1 ? .nearly : .fresh
    // The page shows the hours in turn with the week: not told to and fro.
    guard now - (told[news] ?? -.infinity) >= news.again else { return nil }
    told[news] = now
    return news
  }
}
