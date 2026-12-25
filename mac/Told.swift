import Foundation

/// What the mod in the Code tab says of him for one session, so that he can be
/// drawn here instead of there: his mood and his own words, nothing of the talk.
struct Told {
  struct Helper: Equatable { var slot: Int, mood: Mood }
  struct Look { var season: Season?, part: Part?, pet: Int?, hasPumpkin: Bool? }
  /// Without a word from the mod for so long, its session is not running.
  static let freshFor = 45.0, folder = Note.folder + "code/"

  var at = 0.0
  /// The mod has stepped back; he was sent away there; something asks the person.
  var isHis = false, isGone = false, isAsking = false, isBusy = false
  var mood = Mood.idle
  var words = ""
  var helpers: [Helper] = []
  var used: Int?, limit = "5H"
  /// The five hours alone, and when they begin anew.
  var hours: (used: Int, ends: Double)?
  /// The same for the week.
  var week: (used: Int, ends: Double)?
  /// How full the chat is in percent, and the folder it works in.
  var context: Int?, folder = ""
  /// The last files made there, the newest first, how many of them in this turn, and the last sign of work.
  var files: [String] = [], made = 0, active = 0.0
  /// All tasks done in the Code tab, as the mod counts them.
  var tasks = 0
  var look = Look()
  /// The last command that is for him, and when it was given.
  var word: (text: String, at: Double)?

  func isFresh(at now: Double) -> Bool { abs(now - at) < Told.freshFor }

  /// Whether he is to be drawn here. A question has the mod wave over it.
  func isHere(isOut: Bool, at now: Double) -> Bool {
    isHis && !isGone && (isOut || !isAsking || !isFresh(at: now))
  }

  init?(_ data: Data) {
    guard let all = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
      let at = all["at"] as? Double, let isHis = all["isHis"] as? Bool
    else { return nil }
    (self.at, self.isHis) = (at / 1000, isHis)
    isGone = all["isGone"] as? Bool ?? false
    isAsking = all["isAsking"] as? Bool ?? false
    mood = (all["mood"] as? String).flatMap(Mood.init) ?? .idle
    words = String((all["words"] as? String ?? "").prefix(60))
    helpers = (all["helpers"] as? [[String: Any]] ?? []).prefix(50).compactMap { one in
      guard let slot = one["slot"] as? Int, slot >= 0, let mood = (one["mood"] as? String).flatMap(Mood.init) else { return nil }
      return Helper(slot: slot, mood: mood)
    }
    used = (all["used"] as? Int).flatMap { 0...100 ~= $0 ? $0 : nil }
    if let one = all["limit"] as? String, ["WEEK", ""].contains(one) { limit = one }
    func window(_ name: String) -> (used: Int, ends: Double)? {
      guard let one = all[name] as? [String: Any], let used = one["used"] as? Int, 0...100 ~= used, let ends = one["ends"] as? Double else { return nil }
      return (used, ends / 1000)
    }
    (hours, week) = (window("hours"), window("week"))
    isBusy = all["isBusy"] as? Bool ?? false
    context = (all["context"] as? Int).flatMap { 0...100 ~= $0 ? $0 : nil }
    folder = String((all["folder"] as? String ?? "").prefix(40))
    files = (all["files"] as? [Any] ?? []).prefix(5).compactMap { $0 as? String }
    made = max(0, all["made"] as? Int ?? 0)
    active = (all["active"] as? Double ?? 0) / 1000
    tasks = min(max(0, all["tasks"] as? Int ?? 0), 1_000_000)
    if let one = all["look"] as? [String: Any] {
      look.season = (one["season"] as? String).flatMap(Season.init)
      look.part = ["morning": .morning, "day": .day, "night": .night][one["part"] as? String ?? ""]
      look.pet = (one["pet"] as? Int).flatMap { 0...3 ~= $0 ? $0 : nil }
      look.hasPumpkin = one["hasPumpkin"] as? Bool
    }
    if let one = all["word"] as? [String: Any], let text = one["text"] as? String, let at = one["at"] as? Double {
      word = (text, at / 1000)
    }
  }

  static func all(in folder: String = Told.folder) -> [String: Told] {
    let names = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }
    return names.reduce(into: [:]) { $0[$1] = Told.of($1, in: folder) }
  }
  static func of(_ session: String, in folder: String = Told.folder) -> Told? {
    FileManager.default.contents(atPath: folder + session + ".json").flatMap(Told.init)
  }

  /// Claude's last answer there, as the mod keeps it to be read aloud.
  static func answer(_ session: String, in folder: String = Told.folder) -> String? { try? String(contentsOfFile: folder + session + ".txt", encoding: .utf8) }

  /// The five hours, or the week, as any session last had them. Within one window they only
  /// grow, so the highest figure of the last window is the newest.
  static func hours(in folder: String = Told.folder, at now: Double, isWeek: Bool = false) -> (used: Int, ends: Double)? {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
    let all = names.filter { $0.hasSuffix(".json") }.compactMap { Told.of(String($0.dropLast(5)), in: folder) }.compactMap { isWeek ? $0.week : $0.hours }
      .filter { $0.ends > now && $0.ends < now + (isWeek ? 8 * 86_400 : 6 * 3600) }
    guard let last = all.map(\.ends).max() else { return nil }
    return all.filter { $0.ends > last - 600 }.max { $0.used < $1.used }
  }

  /// The five hours or the week, as chosen, but the other one where only that is used up.
  static func shown(_ last: (percent: Int, limit: String)?, hours: Int?, week: Int?, isWeek: Bool) -> (percent: Int, limit: String)? {
    func one(_ limit: String, _ told: Int?) -> (percent: Int, limit: String)? { last?.limit == limit ? last : told.map { ($0, limit) } }
    let both = (one("5H", hours), one("WEEK", week)), (mine, other) = isWeek ? (both.1, both.0) : both
    guard let mine else { return last ?? other }
    if let other, other.percent >= 100, mine.percent < 100 { return other }
    return mine
  }

  /// Sessions not heard of for days leave nothing behind.
  static func tidy(_ folder: String = Told.folder, at now: Date = Date()) {
    let files = FileManager.default
    for name in (try? files.contentsOfDirectory(atPath: folder)) ?? [] where name.hasPrefix("local_") && (name.hasSuffix(".json") || name.hasSuffix(".txt")) {
      let time = (try? files.attributesOfItem(atPath: folder + name))?[.modificationDate] as? Date
      if let time, now.timeIntervalSince(time) > 3 * 86_400 { try? files.removeItem(atPath: folder + name) }
    }
  }
}

/// Tells the mod that he is drawn here, for as long as that is so.
struct Claim {
  static let every = 2.0
  let path: String
  private var told: (at: Double, isOut: Bool)?

  init(at path: String = Note.folder + "app") { self.path = path }

  /// Where Claude keeps nothing, there is no mod to tell.
  mutating func hold(isOut: Bool, _ progress: Progress, off: [Kit] = [], at now: Double) {
    if let told, told.isOut == isOut, now - told.at < Claim.every, now >= told.at { return }
    told = (now, isOut)
    let all: [String: Any] = [
      "at": (now * 1000).rounded(), "isOut": isOut, "tasks": progress.tasks, "days": progress.days, "last": progress.last,
      "best": progress.best, "isGerman": isGerman, "off": off.map(\.rawValue),
    ]
    let folder = (path as NSString).deletingLastPathComponent, home = (folder as NSString).deletingLastPathComponent
    guard FileManager.default.fileExists(atPath: home), let data = try? JSONSerialization.data(withJSONObject: all) else { return }
    try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
    try? data.write(to: URL(fileURLWithPath: path), options: .atomic)
  }

  /// Said, not only taken away: a missing file could be one just being written.
  mutating func drop() {
    guard told != nil else { return }
    told = nil
    guard FileManager.default.fileExists(atPath: path) else { return }
    try? Data("{\"at\":0}".utf8).write(to: URL(fileURLWithPath: path), options: .atomic)
  }
}

/// Whether he finds his place in the Code tab. Where not, the mod has him again.
struct Footing {
  static let patience = 4.0
  private(set) var isLost = false
  private var missedSince: Double?

  mutating func see(isCode: Bool, hasBox: Bool, isAsking: Bool, at now: Double) {
    // A question stands where the message box was.
    guard isCode, !isAsking else { return missedSince = nil }
    if hasBox {
      (missedSince, isLost) = (nil, false)
    } else {
      missedSince = missedSince ?? now
      if now - missedSince! > Footing.patience { isLost = true }
    }
  }
}

/// The small Clawds of the helpers: each pops out of the ground, works, and is gone.
struct Crew {
  struct One { var mood: Mood, born: Int, since: Int }
  static let most = 4
  private static let coming = [0.25, 0.6, 0.9], going = [0.75, 0.45, 0.2], goesAt = 12
  private(set) var all: [Int: One] = [:]
  /// Those there is no room for.
  private(set) var extra = 0

  mutating func see(_ helpers: [Told.Helper], room: Int, at tick: Int) {
    let places = max(0, min(Crew.most, room)), seen = helpers.filter { $0.slot < places }
    extra = helpers.count - seen.count
    all = all.filter { slot, _ in seen.contains { $0.slot == slot } }
    for one in seen {
      if let old = all[one.slot] {
        if old.mood != one.mood { all[one.slot] = One(mood: one.mood, born: old.born, since: tick) }
      } else {
        all[one.slot] = One(mood: one.mood, born: tick, since: tick)
      }
    }
  }

  static func size(_ one: One, at tick: Int, isStill: Bool) -> Double {
    if isStill { return 1 }
    if one.mood == .work { return coming.indices.contains(tick - one.born) ? coming[tick - one.born] : 1 }
    let age = tick - one.since - goesAt
    return age < 0 ? 1 : going.indices.contains(age) ? going[age] : 0
  }
}

extension Words {
  /// An artifact lies under the same address, but is no session.
  static func isCode(_ page: String) -> Bool { matches("^/(epitaxy|code)(/(?!artifacts?(/|$))|$)", page) }
  /// The id in the address: local_ runs on this computer, session_ and cse_ do not.
  static func isElsewhere(_ page: String) -> Bool { matches("^/(epitaxy|code)/(session|cse)_", page) }
  /// The label under the message box, for those whose ids are local. Some carry a title: "Umgebung: WSL".
  static func isAway(_ label: String) -> Bool { matches(#"^([^:]{1,30}: ?)?(remote control|cloud|ssh|wsl)\b"#, label) }
  /// The id of the session in front, where it runs on this computer.
  static func session(_ page: String) -> String? {
    guard matches("^/(epitaxy|code)/local_[\\w-]{8,80}(/|$)", page) else { return nil }
    return page.split(separator: "/").dropFirst().first.map(String.init)
  }
}
