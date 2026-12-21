import Foundation

/// The person's own clock or the German one, whichever is there first: by that one it is announced.
func firstMoment(_ at: (year: Int, month: Int, day: Int, hour: Int), _ zone: TimeZone) -> Date {
  // All of it comes in winter, when German time is an hour ahead.
  [zone, TimeZone(secondsFromGMT: 3600)!].compactMap { zone in
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    return calendar.date(from: DateComponents(year: at.year, month: at.month, day: at.day, hour: at.hour))
  }.min() ?? .distantPast
}

/// What he learns one after another, see firstMoment. Nothing has to be loaded for it.
enum Feature: CaseIterable {
  case play, gifts, outside, throwing, peek, hours, pet, crew, music, wings, alone, photo, jet

  /// Only a test sets it.
  static var clock: () -> Date = { Date() }

  private var at: (year: Int, month: Int, day: Int, hour: Int) {
    switch self {
    // Stroking, cookies, the ball, studying, levels and colours.
    case .play: return (2026, 12, 21, 17)
    // Presents, the seasons and their weather.
    case .gifts: return (2026, 12, 25, 10)
    // The snowman and what he builds in the other seasons.
    case .outside: return (2026, 12, 26, 17)
    // With the parachute and the tops of windows.
    case .throwing: return (2026, 12, 27, 17)
    case .peek: return (2026, 12, 28, 17)
    case .hours: return (2026, 12, 31, 17)
    case .pet: return (2027, 1, 3, 17)
    // Small ones for Claude's helpers, and his looks for its tools.
    case .crew: return (2027, 1, 7, 17)
    case .music: return (2027, 1, 12, 17)
    case .wings: return (2027, 1, 14, 17)
    // What he does in a long wait, and at night.
    case .alone: return (2027, 1, 17, 18)
    case .photo: return (2027, 1, 20, 17)
    case .jet: return (2027, 1, 23, 17)
    }
  }
  func opening(_ zone: TimeZone = .current) -> Date { firstMoment(at, zone) }
  func isOpen(at now: Date = Feature.clock(), _ zone: TimeZone = .current) -> Bool { now >= opening(zone) }

  /// The next day something comes, without telling what.
  static func ahead(at now: Date = Feature.clock()) -> String? {
    guard let one = allCases.first(where: { !$0.isOpen(at: now) }) else { return nil }
    return local("Something new comes on \(one.at.month == 12 ? "Dec" : "Jan") \(one.at.day)", "Am \(one.at.day).\(one.at.month). kommt etwas Neues")
  }
}

extension Extras {
  /// Without what is still to come.
  mutating func hide(at now: Date = Feature.clock()) {
    if !Feature.play.isOpen(at: now) { (level, hasFlame, hasCrown) = (1, false, false) }
    if !Feature.gifts.isOpen(at: now) { (hasGift, hasPumpkin, accessory, season) = (false, false, nil, nil) }
    if !Feature.pet.isOpen(at: now) { pet = 0 }
    if !Feature.alone.isOpen(at: now) { part = .day }
  }
}

/// How he comes down from high up, each from a day and a level on.
enum Flight: Int, CaseIterable {
  case chute = 5, wings = 15, jet = 20

  var needs: Int { rawValue }
  var title: String {
    switch self {
    case .chute: return local("Parachute", "Fallschirm")
    case .wings: return local("Wings", "Flügel")
    case .jet: return local("Jetpack", "Jetpack")
    }
  }
  var comes: Feature { self == .chute ? .throwing : self == .wings ? .wings : .jet }
  /// What the person chose, else the best he has by now; none, he just falls.
  static func own(_ level: Int, chosen: Int?, at now: Date = Feature.clock()) -> Flight? {
    let open = allCases.filter { $0.needs <= level && $0.comes.isOpen(at: now) }
    return open.first { $0.rawValue == chosen } ?? open.last
  }
}

extension Mood {
  private var comes: Feature? {
    switch self {
    case .snowman, .garden, .beach, .leaves: return .outside
    case .study: return .play
    case .dance: return .music
    case .yoyo, .fish: return .alone
    default: return nil
    }
  }
  /// The show in the menu, as far as he knows it by now.
  static func showing(at now: Date = Feature.clock()) -> [Mood] { show.filter { $0.comes?.isOpen(at: now) ?? true } }
}

/// How long Claude was in front of the person, in seconds. Only on this Mac.
struct Hours: Equatable {
  var chat = 0.0, code = 0.0
  private var at: Double?

  init() {}
  init(from kept: UserDefaults) { (chat, code) = (max(0, kept.double(forKey: "chatSeconds")), max(0, kept.double(forKey: "codeSeconds"))) }
  func keep(in kept: UserDefaults) {
    kept.set(chat, forKey: "chatSeconds")
    kept.set(code, forKey: "codeSeconds")
  }

  /// Again and again: where the person is now, or nil for elsewhere. What he says as a round number is reached.
  mutating func pass(isCode: Bool?, at now: Double) -> String? {
    defer { at = isCode == nil ? nil : now }
    // A longer gap was sleep.
    guard let isCode, let at, now > at, now - at < 3 else { return nil }
    let before = Int((isCode ? code : chat) / 3600)
    if isCode { code += now - at } else { chat += now - at }
    let hours = Int((isCode ? code : chat) / 3600)
    guard hours > before, [10, 25, 50].contains(hours) || hours % 100 == 0 else { return nil }
    return isCode ? local("\(hours) hours in Code!", "Schon \(hours) Stunden in Code!") : local("\(hours) hours in chat!", "Schon \(hours) Stunden im Chat!")
  }
  var text: String {
    func span(_ seconds: Double) -> String { seconds < 3600 ? "\(Int(seconds / 60)) min" : local("\(Int(seconds / 3600)) h", "\(Int(seconds / 3600)) Std.") }
    return local("With Claude: \(span(chat)) in chat · \(span(code)) in Code", "Mit Claude: \(span(chat)) im Chat · \(span(code)) in Code")
  }
}

/// What is kept between starts: tasks done, days in a row, the last present and
/// the best game. Only on this Mac.
struct Progress: Equatable {
  static let flameDays = 3, crownDays = 7, eggLevel = 3, chickLevel = 4, birdLevel = 8

  var tasks = 0, days = 0, last = 0
  var giftDay = 0, gift: Int?
  var best = 0
  /// Tasks of the Code tab counted in already, as the mod there counts them.
  var code: Int?

  init() {}
  init(from kept: UserDefaults) {
    func number(_ key: String) -> Int { min(max(0, kept.integer(forKey: key)), 1_000_000) }
    tasks = number("tasks")
    days = number("days")
    last = number("lastDay")
    giftDay = number("giftDay")
    best = number("best")
    code = kept.object(forKey: "codeTasks") == nil ? nil : number("codeTasks")
    gift = (kept.object(forKey: "gift") as? Int).flatMap { Accessory(rawValue: $0)?.rawValue }
  }
  func keep(in kept: UserDefaults) {
    for (key, value) in [("tasks", tasks), ("days", days), ("lastDay", last), ("giftDay", giftDay), ("best", best)] {
      kept.set(value, forKey: key)
    }
    if let gift { kept.set(gift, forKey: "gift") }
    if let code { kept.set(code, forKey: "codeTasks") }
  }

  /// The day's number by the person's own clock.
  static func day(_ now: Date, _ zone: TimeZone = .current) -> Int {
    Int(((now.timeIntervalSince1970 + Double(zone.secondsFromGMT(for: now))) / 86_400).rounded(.down))
  }

  /// Level 2 after 3 tasks, 3 after 9, 4 after 18, 5 after 30 ...
  static func tasks(for level: Int) -> Int { 3 * level * (level - 1) / 2 }
  var level: Int {
    var one = 1
    while one < 99 && tasks >= Progress.tasks(for: one + 1) { one += 1 }
    return one
  }
  var pet: Int {
    level >= Progress.birdLevel ? 3 : level >= Progress.chickLevel ? 2 : level >= Progress.eggLevel ? 1 : 0
  }

  mutating func finish(on today: Int) {
    tasks += 1
    days = last == today ? max(1, days) : last == today - 1 ? days + 1 : 1
    last = today
  }
  /// Takes in what was done in the Code tab since the last time; true as there was more.
  mutating func learn(_ tasks: Int, on today: Int) -> Bool {
    guard tasks != code else { return false }
    defer { code = tasks }
    guard let code else {
      // The first time nobody knows which of them were counted here as well.
      self.tasks = max(self.tasks, tasks)
      return true
    }
    for _ in 0..<max(0, min(100, tasks - code)) { finish(on: today) }
    return true
  }
  /// A streak lives on until a whole day went by without a task.
  func streak(on today: Int) -> Int { last >= today - 1 ? days : 0 }

  /// The first task of a day brings a present.
  func hasGift(on today: Int) -> Bool { tasks > 0 && last == today && giftDay != today }
  /// Another thing than last time, and all in turn; the first by the day.
  mutating func unwrap(on today: Int) -> Accessory? {
    guard hasGift(on: today) else { return nil }
    let many = Accessory.allCases.count
    gift = gift.map { ($0 + 3) % many } ?? today % many
    giftDay = today
    return Accessory(rawValue: gift!)
  }

  func extras(at now: Date, _ zone: TimeZone = .current) -> Extras {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    let at = calendar.dateComponents([.month, .day, .hour], from: now)
    let month = at.month ?? 1, hour = at.hour ?? 12, today = Progress.day(now, zone)
    var one = Extras()
    one.part = hour >= 22 || hour < 5 ? .night : hour < 10 ? .morning : .day
    one.hasFlame = streak(on: today) >= Progress.flameDays
    one.hasCrown = streak(on: today) >= Progress.crownDays
    one.level = level
    one.pet = pet
    one.hasGift = hasGift(on: today)
    one.hasPumpkin = month == 10 && (at.day ?? 1) >= 24
    one.accessory = gift.flatMap(Accessory.init)
    let season = Season.allCases[month % 12 / 3]
    one.season = season == .summer && one.part == .night ? nil : season
    return one
  }
}
