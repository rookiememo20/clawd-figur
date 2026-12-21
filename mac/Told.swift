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
  var isHis = false, isGone = false, isAsking = false
  var mood = Mood.idle
  var words = ""
  var helpers: [Helper] = []
  var used: Int?, limit = "5H"
  /// The five hours alone, and when they begin anew.
  var hours: (used: Int, ends: Double)?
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
    if let one = all["hours"] as? [String: Any], let used = one["used"] as? Int, 0...100 ~= used, let ends = one["ends"] as? Double {
      hours = (used, ends / 1000)
    }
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

  static func of(_ session: String, in folder: String = Told.folder) -> Told? {
    FileManager.default.contents(atPath: folder + session + ".json").flatMap(Told.init)
  }

  /// The five hours as any session last had them. Within one window they only
  /// grow, so the highest figure of the last window is the newest.
  static func hours(in folder: String = Told.folder, at now: Double) -> Int? {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
    let all = names.filter { $0.hasSuffix(".json") }.compactMap { Told.of(String($0.dropLast(5)), in: folder)?.hours }
      .filter { $0.ends > now && $0.ends < now + 6 * 3600 }
    guard let last = all.map(\.ends).max() else { return nil }
    return all.filter { $0.ends > last - 600 }.map(\.used).max()
  }

  /// The five hours where they are known, unless the week is nearly gone.
  static func shown(_ last: (percent: Int, limit: String)?, _ hours: Int?) -> (percent: Int, limit: String)? {
    guard let hours else { return last }
    if let last, last.limit == "5H" || last.limit == "WEEK" && last.percent >= 90 && last.percent > hours { return last }
    return (hours, "5H")
  }

  /// Sessions not heard of for days leave nothing behind.
  static func tidy(_ folder: String = Told.folder, at now: Date = Date()) {
    let files = FileManager.default
    for name in (try? files.contentsOfDirectory(atPath: folder)) ?? [] where name.hasPrefix("local_") && name.hasSuffix(".json") {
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
  mutating func hold(isOut: Bool, _ progress: Progress, at now: Double) {
    if let told, told.isOut == isOut, now - told.at < Claim.every, now >= told.at { return }
    told = (now, isOut)
    let all: [String: Any] = [
      "at": (now * 1000).rounded(), "isOut": isOut, "tasks": progress.tasks, "days": progress.days, "last": progress.last,
      "best": progress.best,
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
  static func isCode(_ page: String) -> Bool { matches("^/(epitaxy|code)(/|$)", page) }
  /// The id of the session in front, where it runs on this computer.
  static func session(_ page: String) -> String? {
    guard matches("^/(epitaxy|code)/local_[\\w-]{8,80}(/|$)", page) else { return nil }
    return page.split(separator: "/").dropFirst().first.map(String.init)
  }
}
