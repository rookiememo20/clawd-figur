import AppKit

/// How much of the week may be used today, so that it lasts until it begins anew.
struct Share: Equatable {
  /// The day it was first seen today, how much was used by then, and whether he has told that today's part is gone.
  var day = 0, used = 0, ends = 0.0, hasTold = false

  mutating func see(_ week: (used: Int, ends: Double), on today: Int) {
    if day != today || abs(ends - week.ends) > 600 || week.used < used { self = Share(day: today, used: week.used, ends: week.ends) }
  }
  /// shortcut: counts from the first look of a day, so what was used before that is not today's.
  func left(_ now: Int, dayBegan: Double) -> Int {
    let days = max(1, min(7, ((ends - dayBegan) / 86_400).rounded(.up)))
    return Int((Double(used) + Double(100 - used) / days - Double(now)).rounded())
  }

  var kept: String { "\(day) \(used) \(Int(ends)) \(hasTold ? 1 : 0)" }
  init() {}
  init(day: Int, used: Int, ends: Double) { (self.day, self.used, self.ends) = (day, used, ends) }
  init(kept: String?) {
    let all = (kept ?? "").split(separator: " ").compactMap { Int($0) }
    guard all.count == 4 else { return }
    (day, used, ends, hasTold) = (all[0], all[1], Double(all[2]), all[3] == 1)
  }

  static func text(_ left: Int, ends: Double) -> String {
    if left <= 0 { return local("Today's part of your week is used up", "Tagesportion vom Wochenlimit ist weg") }
    let day = DateFormatter()
    day.locale = Locale(identifier: Locale.preferredLanguages.first ?? "en")
    day.setLocalizedDateFormatFromTemplate("EEEE")
    let until = day.string(from: Date(timeIntervalSince1970: ends))
    return local("Week: \(left)% left for today, then it lasts until \(until)", "Woche: heute noch \(left) %, dann reicht sie bis \(until)")
  }
}

/// All sessions of the Code tab that run now, and which of them ended unseen.
struct Sessions {
  enum State: Int { case asking, done, working, resting }
  private var busy: Set<String> = [], ended: Set<String> = []
  /// `quiet`: for how many minutes nothing has moved, where that is long.
  private(set) var all: [(id: String, state: State, folder: String, quiet: Int?)] = []
  /// No command runs longer than ten minutes.
  static let stuckAfter = 720.0
  private var hasTold: Set<String> = []

  mutating func see(_ told: [String: Told], front: String?, at now: Double) {
    let here = told.filter { $0.value.isFresh(at: now) }
    let works = Set(here.filter { $0.value.isBusy }.keys)
    ended = ended.union(busy.subtracting(works)).intersection(here.keys).subtracting(works)
    if let front { ended.remove(front) }
    busy = works
    all = here.map { id, one in
      let quiet = one.isBusy && !one.isAsking && one.active > 0 && now - one.active >= Sessions.stuckAfter ? Int((now - one.active) / 60) : nil
      return (id, one.isAsking ? .asking : one.isBusy ? .working : ended.contains(id) ? .done : .resting, one.folder, quiet)
    }.sorted { ($0.state.rawValue, $0.id) < ($1.state.rawValue, $1.id) }
    hasTold.formIntersection(all.filter { $0.quiet != nil }.map(\.id))
  }

  /// Once for each time a session stands still.
  mutating func wantsWord() -> Bool {
    let new = all.filter { $0.quiet != nil && !hasTold.contains($0.id) }.map(\.id)
    hasTold.formUnion(new)
    return !new.isEmpty
  }

  static func title(_ all: [State]) -> String {
    let names: [(State, String, String)] = [(.asking, local("waiting for you", "wartet auf dich"), local("waiting for you", "warten auf dich")), (.done, local("done", "fertig"), local("done", "fertig")), (.working, local("working", "arbeitet"), local("working", "arbeiten"))]
    let parts = names.compactMap { state, one, many in
      let count = all.filter { $0 == state }.count
      return count > 0 ? "\(count) \(count == 1 ? one : many)" : nil
    }
    return local("Code chats: ", "Code-Chats: ") + (parts.isEmpty ? local("all quiet", "alles ruhig") : parts.joined(separator: ", "))
  }
  static func text(_ state: State, quiet: Int? = nil) -> String {
    if let quiet { return local("nothing new for \(quiet) min", "seit \(quiet) min nichts Neues") }
    switch state {
    case .asking: return local("waits for you", "wartet auf dich")
    case .done: return local("done", "fertig")
    case .working: return local("works", "arbeitet")
    case .resting: return local("rests", "ruht")
    }
  }
}

/// What is worth asking again in the chat that is open. It is copied; the person pastes and sends it.
enum Again: CaseIterable {
  case math, code, sources, move

  var title: String {
    switch self {
    case .math: return local("Check the calculation", "Rechnung prüfen")
    case .code: return local("Check the code", "Code prüfen")
    case .sources: return local("Check the facts", "Fakten prüfen")
    case .move: return local("Move, 1: ask for a summary", "Umziehen, 1: Zusammenfassung holen")
    }
  }
  var draft: String {
    switch self {
    case .math: return local("Check your calculation again from the start, by another way if there is one. Watch signs, units and rounding. Say first whether the result stays, then what was wrong.", "Rechne alles noch einmal von vorn nach, wenn möglich auf einem anderen Weg. Achte auf Vorzeichen, Einheiten und Rundung. Sag zuerst, ob das Ergebnis bleibt, dann was falsch war.")
    case .code: return local("Check your last change again: run it and the tests, look for cases that break it, and check what else uses the changed code. Fix what you find and say honestly what you did not test.", "Prüf deine letzte Änderung noch einmal: Führ sie und die Tests aus, such Fälle, die sie kaputt machen, und schau, was den geänderten Code noch benutzt. Behebe, was du findest, und sag ehrlich, was du nicht getestet hast.")
    case .sources: return local("Check the facts in your last answer again. Name a source for each important one, mark what you are not sure of, and correct what is wrong.", "Prüf die Fakten in deiner letzten Antwort noch einmal. Nenn zu jedem wichtigen eine Quelle, markier, wo du unsicher bist, und berichtige, was falsch ist.")
    case .move: return local("I want to go on in a new chat. Write a summary for it that needs nothing from here: the goal, what is done, what we decided and why, what I do not want, important files and links, and the next step. Only the summary, no passwords or keys.", "Ich will in einem neuen Chat weitermachen. Schreib dafür eine Zusammenfassung, die ohne diesen Chat verständlich ist: das Ziel, was fertig ist, was wir entschieden haben und warum, was ich nicht will, wichtige Dateien und Links und der nächste Schritt. Nur die Zusammenfassung, keine Passwörter oder Schlüssel.")
    }
  }
}

/// Once for each session that its chat has grown long: every message there costs more.
struct Long {
  static let high = 70, low = 40
  private var told: Set<String> = []

  mutating func wantsWord(_ id: String, _ context: Int?) -> Bool {
    guard let context else { return false }
    if context < Long.low { told.remove(id) }
    return context >= Long.high && told.insert(id).inserted
  }
  static var text: String { local("Long chat: a new one saves limit", "Langer Chat: ein neuer spart Limit") }
}

/// Claude's own public status page. It is asked for nothing but itself.
enum Status {
  static let page = URL(string: "https://status.claude.com/api/v2/summary.json")!
  static let again = 300.0

  /// Whether the app or Claude Code has trouble; nil where the page says nothing of them.
  static func hasTrouble(_ data: Data?) -> Bool? {
    guard let data, let all = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let parts = all["components"] as? [[String: Any]] else { return nil }
    let ours = parts.filter { ["claude.ai", "Claude Code"].contains($0["name"] as? String ?? "") }.compactMap { $0["status"] as? String }
    return ours.isEmpty ? nil : ours.contains { $0.hasSuffix("outage") || $0 == "degraded_performance" }
  }
  /// Answers on the main thread.
  static func find(_ then: @escaping (Bool?) -> Void) {
    URLSession.shared.dataTask(with: URLRequest(url: page, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)) { data, answer, _ in
      let isFound = (answer as? HTTPURLResponse)?.statusCode == 200
      DispatchQueue.main.async { then(isFound ? hasTrouble(data) : nil) }
    }.resume()
  }
  static func text(_ hasTrouble: Bool?) -> String {
    switch hasTrouble {
    case true?: return local("Claude has trouble, it is not you", "Störung bei Claude, nicht bei dir")
    case false?: return local("All is well with Claude", "Bei Claude läuft alles")
    case nil: return local("I could not look it up", "Ich konnte nicht nachsehen")
    }
  }
}

/// What to do with a PDF. Claude reads it, not he.
enum Paper: CaseIterable {
  case cards, shorten, formulas

  var title: String {
    switch self {
    case .cards: return local("PDF: make study cards …", "PDF: Lernkarten machen …")
    case .shorten: return local("PDF: summarize …", "PDF: Zusammenfassen …")
    case .formulas: return local("PDF: collect formulas …", "PDF: Formeln sammeln …")
    }
  }
  var draft: String {
    switch self {
    case .cards: return local("Make study cards from this PDF, 30 at most, only what is in it. Write every card exactly like this, without numbers or bold type, with an empty line between two cards:\nQ: question\nA: answer", "Mach Lernkarten aus diesem PDF, höchstens 30, nur was darin steht. Schreib jede Karte genau so, ohne Nummern und ohne Fettschrift, mit einer leeren Zeile dazwischen:\nF: Frage\nA: Antwort")
    case .shorten: return local("Summarize this PDF so that I can study with it: the most important points first, then the terms with a short explanation.", "Fass dieses PDF so zusammen, dass ich damit lernen kann: zuerst die wichtigsten Punkte, dann die Begriffe mit kurzer Erklärung.")
    case .formulas: return local("Collect all formulas from this PDF: the formula, what each sign means with its unit, and when to use it.", "Sammle alle Formeln aus diesem PDF: die Formel, was jedes Zeichen bedeutet mit Einheit, und wann man sie benutzt.")
    }
  }
}

/// A question and its answer. Kept only on this Mac.
struct Card: Equatable {
  static let most = 300, longest = 600
  var front: String, back: String, known = 0

  /// Every "Q:" with its "A:" in a text, German or English, also with signs of a list or bold type.
  static func read(_ text: String) -> [Card] {
    let mark = try! NSRegularExpression(pattern: #"^[\s>*#\-\d.)]*(?:(F|Q|Frage|Question)|A|Antwort|Answer)\s*\d*\**\s*:\s*\**\s*(.*)$"#)
    var all: [Card] = [], isBack = false
    for line in text.components(separatedBy: .newlines) {
      let whole = NSRange(line.startIndex..., in: line)
      if let found = mark.firstMatch(in: line, range: whole), let rest = Range(found.range(at: 2), in: line) {
        isBack = found.range(at: 1).location == NSNotFound
        if isBack { if !all.isEmpty { all[all.count - 1].back += "\n" + line[rest] } } else { all.append(Card(front: String(line[rest]), back: "")) }
      } else if !all.isEmpty, !line.hasPrefix("```"), !line.hasPrefix("---") {
        if isBack { all[all.count - 1].back += "\n" + line } else { all[all.count - 1].front += "\n" + line }
      }
    }
    func neat(_ text: String) -> String { String(text.trimmingCharacters(in: .whitespacesAndNewlines).filter { $0 != "\u{1E}" && $0 != "\u{1F}" }.prefix(longest)) }
    return all.map { Card(front: neat($0.front), back: neat($0.back)) }.filter { !$0.front.isEmpty && !$0.back.isEmpty }
  }
  /// New ones behind those there are; the same question keeps what is known of it.
  static func join(_ old: [Card], _ new: [Card]) -> [Card] {
    var all = old
    for one in new where !all.contains(where: { $0.front == one.front }) { all.append(one) }
    return Array(all.prefix(most))
  }

  static func all(in kept: UserDefaults = .standard) -> [Card] {
    (kept.string(forKey: "cards") ?? "").components(separatedBy: "\u{1E}").compactMap {
      let parts = $0.components(separatedBy: "\u{1F}")
      return parts.count == 3 ? Card(front: parts[0], back: parts[1], known: Int(parts[2]) ?? 0) : nil
    }
  }
  static func keep(_ all: [Card], in kept: UserDefaults = .standard) {
    kept.set(all.map { "\($0.front)\u{1F}\($0.back)\u{1F}\($0.known)" }.joined(separator: "\u{1E}"), forKey: "cards")
  }
}

/// One round through the cards: the least known first, the wrong ones again at the end.
struct Round {
  private(set) var ahead: [Card], right = 0
  let count: Int

  init(_ all: [Card]) {
    ahead = all.enumerated().sorted { ($0.element.known, $0.offset) < ($1.element.known, $1.offset) }.map(\.element)
    count = all.count
  }
  /// The card as it is known now.
  mutating func answer(_ isKnown: Bool) -> Card {
    var one = ahead.removeFirst()
    one.known = isKnown ? one.known + 1 : 0
    if isKnown { right += 1 } else { ahead.append(one) }
    return one
  }
}
