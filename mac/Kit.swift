import AppKit

/// What helps the person. Each can be switched off; those with a row of their own stand at the top of the menu or under "More".
enum Kit: String, CaseIterable {
  case study, chats, stack, results, checks, dates, cards, marks, resume, voice
  case waits, forecast, share, long, hang, status, risk, recap, cost

  static let rows: [Kit] = [.study, .chats, .stack, .results, .checks, .dates, .cards, .marks, .resume, .voice]
  static let words: [Kit] = [.waits, .forecast, .share, .long, .hang, .status, .risk, .recap, .cost]
  /// What the mod in the Code tab does, and has to be told when it is off.
  static let modded: [Kit] = [.voice, .risk, .recap, .cost]
  static let first: [Kit] = [.study, .chats, .stack, .results, .checks]
  static let learning: [Kit] = [.study, .dates, .cards, .marks, .voice], coding: [Kit] = [.chats, .stack, .results, .checks, .resume]

  var title: String {
    switch self {
    case .study: return local("Study together", "Zusammen lernen")
    case .chats: return local("All Code chats", "Alle Code-Chats")
    case .stack: return local("Task stack", "Aufgaben-Stapel")
    case .results: return local("Open a result", "Ergebnis öffnen")
    case .checks: return local("Check and move", "Prüfen und umziehen")
    case .dates: return local("Due dates", "Abgaben")
    case .cards: return local("PDF and study cards", "PDF und Lernkarten")
    case .marks: return local("Bookmarks", "Lesezeichen")
    case .resume: return local("Go on where I was", "Weitermachen")
    case .voice: return local("Read aloud", "Vorlesen")
    case .risk: return local("Before Claude deletes or sends something out (Code)", "Bevor Claude etwas löscht oder hochlädt (Code)")
    case .recap: return local("Time, files and tests of a task (Code)", "Dauer, Dateien und Tests einer Aufgabe (Code)")
    case .cost: return local("What a task took of the limit (Code)", "Was eine Aufgabe vom Limit gekostet hat (Code)")
    case .waits: return local("How long an answer may take", "Wartezeit einer Antwort")
    case .forecast: return local("When the 5 hours will be used up", "Wann die 5 Stunden leer sind")
    case .share: return local("Today's part of the week", "Tagesportion der Woche")
    case .long: return local("A chat has grown long", "Chat ist zu lang")
    case .hang: return local("A Code chat may be stuck", "Code-Chat hängt vielleicht")
    case .status: return local("Trouble at Claude after an error", "Störung bei Claude nach einem Fehler")
    }
  }

  private static func list(_ key: String, _ kept: UserDefaults) -> [Kit]? { kept.stringArray(forKey: key)?.compactMap(Kit.init) }
  func isOn(in kept: UserDefaults = .standard) -> Bool { !(Kit.list("helpOff", kept) ?? []).contains(self) }
  func turn(in kept: UserDefaults = .standard) {
    let off = Kit.list("helpOff", kept) ?? []
    kept.set((isOn(in: kept) ? off + [self] : off.filter { $0 != self }).map(\.rawValue), forKey: "helpOff")
  }
  static func top(in kept: UserDefaults = .standard) -> [Kit] {
    let all = list("helpTop", kept) ?? first
    return rows.filter(all.contains)
  }
  static func keepTop(_ all: [Kit], in kept: UserDefaults = .standard) { kept.set(all.map(\.rawValue), forKey: "helpTop") }
  func lift(in kept: UserDefaults = .standard) {
    let all = Kit.top(in: kept)
    Kit.keepTop(all.contains(self) ? all.filter { $0 != self } : all + [self], in: kept)
  }
}

/// Tasks written down while Claude works. Kept only on this Mac.
enum Stack {
  static let most = 30, longest = 4_000

  static func all(in kept: UserDefaults = .standard) -> [String] { kept.stringArray(forKey: "stack") ?? [] }
  /// False where there is nothing to add, or no room for it.
  static func add(_ text: String, isFirst: Bool = false, in kept: UserDefaults = .standard) -> Bool {
    let own = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(longest)), old = all(in: kept)
    guard !own.isEmpty, old.count < most, !old.contains(own) else { return false }
    kept.set(isFirst ? [own] + old : old + [own], forKey: "stack")
    return true
  }
  /// Takes one off; it can be laid back until the next one goes.
  static func take(_ text: String, in kept: UserDefaults = .standard) {
    kept.set(all(in: kept).filter { $0 != text }, forKey: "stack")
    kept.set(text, forKey: "stackTaken")
  }
  static func taken(in kept: UserDefaults = .standard) -> String? { kept.string(forKey: "stackTaken").flatMap { all(in: kept).contains($0) ? nil : $0 } }
  static func short(_ text: String, _ most: Int = 40) -> String {
    let line = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
    return line.count > most ? line.prefix(most) + "…" : line
  }
}

/// An exam or a paper to hand in, and its day. Kept only on this Mac.
struct Due: Equatable {
  static let most = 30
  let day: Int, name: String

  /// What is over is gone.
  static func all(on today: Int, in kept: UserDefaults = .standard) -> [Due] {
    (kept.stringArray(forKey: "dates") ?? []).compactMap {
      let parts = $0.split(separator: "\t", maxSplits: 1).map(String.init)
      return parts.count == 2 ? Int(parts[0]).map { Due(day: $0, name: parts[1]) } : nil
    }.filter { $0.day >= today }.sorted { ($0.day, $0.name) < ($1.day, $1.name) }
  }
  static func keep(_ all: [Due], in kept: UserDefaults = .standard) { kept.set(all.prefix(most).map { "\($0.day)\t\($0.name)" }, forKey: "dates") }

  func text(on today: Int) -> String {
    switch day - today {
    case 0: return local("\(name): today", "\(name): heute")
    case 1: return local("\(name): tomorrow", "\(name): morgen")
    default: return local("\(name): \(day - today) days left", "\(name): noch \(day - today) Tage")
    }
  }
}

/// A file Claude made in the Code tab.
enum Result {
  /// What only shows something. Anything else could run, so its folder is opened instead.
  static let shown: Set<String> = [
    "pdf", "png", "jpg", "jpeg", "gif", "webp", "heic", "svg", "html", "htm", "txt", "md", "csv", "rtf", "docx", "xlsx", "pptx", "mp4", "mov", "mp3", "wav",
  ]
  static func isShown(_ path: String) -> Bool { shown.contains((path as NSString).pathExtension.lowercased()) }
  static func isThere(_ path: String) -> Bool {
    var isFolder: ObjCBool = false
    return path.hasPrefix("/") && FileManager.default.fileExists(atPath: path, isDirectory: &isFolder) && !isFolder.boolValue
  }
  /// What to hold out after a turn.
  static func best(_ told: Told) -> String? { told.files.prefix(told.made).first { isShown($0) && isThere($0) } }
  /// The newest sessions first.
  static func all(_ told: [Told]) -> [String] {
    var out: [String] = []
    for path in told.sorted(by: { $0.at > $1.at }).flatMap(\.files) where !out.contains(path) && isThere(path) { out.append(path) }
    return Array(out.prefix(10))
  }
}
