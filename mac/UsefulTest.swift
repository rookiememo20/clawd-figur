import AppKit

func usefulTest() -> Int {
  var failed = 0
  func check(_ what: String, _ isRight: Bool) {
    if !isRight { failed += 1 }
    print(isRight ? "ok  " : "FAIL", what)
  }
  let shelf = UserDefaults(suiteName: "clawd-useful-\(getpid())")!
  defer { shelf.removePersistentDomain(forName: "clawd-useful-\(getpid())") }

  // How long an answer takes.
  check("Wartezeit: zu wenig bekannt", Waits.left([100, 200, 300, 400], after: 30) == nil)
  check("Wartezeit: die mittlere der längeren", Waits.left([10, 20, 100, 200, 300, 400, 500], after: 60) == 240)
  check("Wartezeit: länger als alle", Waits.left([100, 200, 300, 400, 500], after: 500) == nil)
  for n in 1...70 { Waits.keep(Double(n), true, in: shelf) }
  check("Wartezeit: merkt sich die letzten 60, Code und Chat getrennt", Waits.all(true, in: shelf).first == 11 && Waits.all(true, in: shelf).count == 60 && Waits.all(false, in: shelf).isEmpty)
  func run(_ steps: [(Double, Sight)]) -> (took: Double?, busy: Double?) {
    var brain = Brain(now: 0), took: Double?, busy: Double?
    for (at, sight) in steps {
      brain.see(sight, at: at)
      took = brain.took ?? took
      busy = brain.busy(at: at) ?? busy
    }
    return (took, busy)
  }
  let rest = Sight(page: "/chat/a"), work = Sight(isWorking: true, page: "/chat/a"), ask = Sight(isWorking: true, isAsking: true, page: "/chat/a")
  func answer(_ from: Double, _ to: Double) -> [(Double, Sight)] { stride(from: from, through: to, by: 1).map { ($0, work) } }
  check("Wartezeit: misst eine ganze Antwort", run([(1, rest)] + answer(10, 100) + [(101, rest), (102, rest)]) == (90, 91))
  check("Wartezeit: mittendrin dazugekommen zählt nicht", run(answer(10, 100) + [(101, rest), (102, rest)]) == (nil, nil))
  check("Wartezeit: anderer Chat, mittendrin", run([(1, Sight(page: "/chat/b"))] + answer(10, 100) + [(101, rest), (102, rest)]) == (nil, nil))
  check("Wartezeit: neuer Chat zählt", run([(1, Sight(page: "/new"))] + answer(10, 100) + [(101, rest), (102, rest)]).took == 90)
  check("Wartezeit: nach einer Frage an dich nicht", run([(1, rest)] + answer(10, 50) + [(51, ask)] + answer(52, 100) + [(101, rest), (102, rest)]).took == nil)
  check("Wartezeit: lange nicht hingesehen", run([(1, rest)] + answer(10, 50) + [(300, rest)]).took == nil)
  check("Wartezeit: mit Fehler nicht", run([(1, rest)] + answer(10, 50) + [(51, Sight(hasError: true, page: "/chat/a")), (53, Sight(hasError: true, page: "/chat/a"))]).took == nil)

  // Whether the limit lasts: a window from 0 to 18000.
  check("Limit: Tempo zu hoch", Forecast.end(50, ends: 18_000, at: 7200) == 14_400)
  check("Limit: es reicht", Forecast.end(30, ends: 18_000, at: 7200) == nil)
  check("Limit: zu früh, schon leer, schon neu", Forecast.end(50, ends: 18_000, at: 600) == nil && Forecast.end(100, ends: 18_000, at: 7200) == nil && Forecast.end(60, ends: 18_000, at: 19_000) == nil)

  // Bookmarks.
  let id = "15a633d5-ddbb-405a-92ec-1fe9a7531f75"
  check("Lesezeichen: Chat und Code", Bookmark.link("/chat/" + id) == "claude://claude.ai/chat/" + id && Bookmark.link("/epitaxy/local_" + id) == "claude://code/local_" + id)
  check("Lesezeichen: sonst nichts", [nil, "/new", "/chat/a", "/chat/\(id)/x", "/code/session_01", "/chat/\(id)?x=1"].allSatisfy { Bookmark.link($0) == nil })
  check("Lesezeichen: Name", Bookmark.name("Mathe Übung 3 - Claude") == "Mathe Übung 3" && Bookmark.name("Claude").hasPrefix("Chat ") && Bookmark.name("a\tb\nc") == "a b c" && Bookmark.name(String(repeating: "x", count: 90)).count == 41)
  let two = [Bookmark(link: "claude://code/local_1", name: "Eins"), Bookmark(link: "claude://code/local_2", name: "Zwei")]
  Bookmark.keep(two, in: shelf)
  check("Lesezeichen: gespeichert und wieder da", Bookmark.all(in: shelf) == two)

  // Marked text.
  let tricky = "50 % & ä=\"ß\"?\n#1 + 😀"
  let link = Asking.link(Asking.own.draft(tricky)).flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }
  check("Fragen: der Text kommt heil an", link?.queryItems?.first { $0.name == "q" }?.value == Asking.own.draft(tricky) && link?.host == "claude.ai" && link?.path == "/new")
  check("Fragen: zu lang für einen Link", Asking.link(String(repeating: "a", count: 14_001)) == nil)
  let board = NSPasteboard(name: NSPasteboard.Name("clawd-\(getpid())"))
  defer { board.releaseGlobally() }
  board.clearContents()
  board.setString("offen", forType: .string)
  let plain = Shortcut.copied(board)
  board.setString("", forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
  check("Fragen: kein Passwort aus der Zwischenablage", plain == "offen" && Shortcut.copied(board) == nil)

  // News.
  check("Nicht stören: Zusammenfassung", News.summary([]) == nil && News.summary([.done, .nearly, .done, .failed, .spent]).map { $0.contains("2×") && $0.contains("1×") && !$0.contains(local("low", "knapp")) } == true)
  let file = NSTemporaryDirectory() + "clawd-note-\(getpid())"
  defer { try? FileManager.default.removeItem(atPath: file) }
  var note = Note(at: file)
  try? "1766400000000\nAlles fertig\nzweite Zeile".write(toFile: file, atomically: true, encoding: .utf8)
  check("Vorschau: aus dem Zettel", note.isNew() && note.words == "Alles fertig\nzweite Zeile")
  try? "1766400000000".write(toFile: file, atomically: true, encoding: .utf8)
  check("Vorschau: ältere Mod ohne Text", note.words.isEmpty)
  var peek = Peek()
  peek.behind(Counts(), at: 0)
  peek.call(.asks, "Soll ich?", at: 1)
  peek.call(.done, "Fertig", at: 2)
  check("Vorschau: die Frage bleibt stehen", peek.words == "Soll ich?")

  // The week in parts.
  let day = 86_400.0
  var share = Share()
  share.see((40, 4 * day), on: 1)
  check("Woche: Tagesportion", share.left(40, dayBegan: 0) == 15 && share.left(50, dayBegan: 0) == 5 && share.left(60, dayBegan: 0) == -5)
  share.see((50, 4 * day + 60), on: 1)
  share.hasTold = true
  check("Woche: am selben Tag bleibt der Anfang", share.used == 40 && Share(kept: share.kept) == share && Share(kept: "1 2") == Share() && Share(kept: nil) == Share())
  share.see((60, 4 * day), on: 2)
  check("Woche: neuer Tag, neuer Teil", share.used == 60 && !share.hasTold && share.left(60, dayBegan: day) == 13)
  share.see((3, 11 * day), on: 2)
  check("Woche: neu gestartet", share.used == 3 && share.left(3, dayBegan: 3.5 * day) == 14)
  share.see((99, 11 * day), on: 10)
  check("Woche: letzter Tag alles", share.left(99, dayBegan: 10.4 * day) == 1 && Share.text(0, ends: 0) != Share.text(1, ends: 0))

  // All sessions.
  func tale(_ more: String, _ at: Int = 100) -> Told { Told(Data("{\"at\":\(at * 1000),\"isHis\":true\(more)}".utf8))! }
  let works = tale(",\"isBusy\":true,\"folder\":\"pxl\",\"context\":82"), rests = tale(""), asks = tale(",\"isBusy\":true,\"isAsking\":true")
  var all = Sessions()
  all.see(["a": works, "b": works, "c": asks, "d": rests, "e": tale(",\"isBusy\":true", 1)], front: "d", at: 100)
  check("Chats: wer was macht", all.all.map(\.id) == ["c", "a", "b", "d"] && all.all.map(\.state) == [.asking, .working, .working, .resting] && all.all[1].folder == "pxl" && works.context == 82)
  all.see(["a": rests, "b": rests, "c": works, "d": rests], front: "b", at: 100)
  check("Chats: ungesehen fertig", all.all.map(\.id) == ["a", "c", "b", "d"] && all.all[0].state == .done)
  all.see(["a": rests], front: nil, at: 100)
  let stays = all.all[0].state == .done
  all.see(["a": rests], front: "a", at: 100)
  all.see(["a": rests], front: nil, at: 100)
  check("Chats: angesehen ist erledigt", stays && all.all[0].state == .resting)
  check("Chats: Überschrift", Sessions.title([.asking, .working, .working, .resting]).hasSuffix(local("1 waiting for you, 2 working", "1 wartet auf dich, 2 arbeiten")) && Sessions.title([.resting]).hasSuffix(local("quiet", "ruhig")))
  var long = Long()
  check("Langer Chat: einmal je Chat, nach dem Aufräumen wieder", [("a", 69), ("a", 70), ("a", 90), ("b", 71), ("a", 30), ("a", 75), ("a", nil)].map { long.wantsWord($0.0, $0.1) } == [false, true, false, true, false, true, false])

  // The status page.
  func page(_ one: String, _ two: String) -> Data { Data("{\"components\":[{\"name\":\"claude.ai\",\"status\":\"\(one)\"},{\"name\":\"Claude for Government\",\"status\":\"\(two)\"}]}".utf8) }
  check("Störung: nur was uns angeht", Status.hasTrouble(page("operational", "major_outage")) == false && Status.hasTrouble(page("partial_outage", "operational")) == true && Status.hasTrouble(page("degraded_performance", "")) == true && Status.hasTrouble(page("under_maintenance", "")) == false)
  check("Störung: unlesbar ist keine Antwort", Status.hasTrouble(Data("<html>".utf8)) == nil && Status.hasTrouble(Data("{\"components\":[]}".utf8)) == nil && Status.hasTrouble(nil) == nil)

  // Cards and drafts.
  let text = "Hier sind deine Karten:\n\nF: Was ist Zug?\nA: Kraft durch Fläche\nin N/mm²\n\n**Q2:** What is E?\n- **Answer:** Young's modulus\n```\n---\nFrage: ohne Antwort\n"
  let read = Card.read(text)
  check("Karten: aus der Antwort gelesen", read == [Card(front: "Was ist Zug?", back: "Kraft durch Fläche\nin N/mm²"), Card(front: "What is E?", back: "Young's modulus")])
  check("Karten: sonst nichts", Card.read("Alles gut: ja\nA: allein").isEmpty && Card.read("").isEmpty && Card.read("F: x\nA: " + String(repeating: "y", count: 900))[0].back.count == 600)
  var known = read
  known[0].known = 2
  check("Karten: Bekanntes bleibt beim Übernehmen", Card.join(known, read + [Card(front: "neu", back: "x")]).map(\.known) == [2, 0, 0] && Card.join([], (0..<400).map { Card(front: "\($0)", back: "x") }).count == 300)
  // Switches, tasks, dates and files.
  let box = "clawd-kit-\(getpid())", rack = UserDefaults(suiteName: box)!
  defer { rack.removePersistentDomain(forName: box) }
  let isAllOn = Kit.allCases.allSatisfy { $0.isOn(in: rack) }
  Kit.cards.turn(in: rack); Kit.hang.turn(in: rack); Kit.hang.turn(in: rack)
  check("Schalter: aus, und wieder an", isAllOn && Kit.allCases.filter { !$0.isOn(in: rack) } == [.cards])
  Kit.marks.lift(in: rack); Kit.study.lift(in: rack)
  check("Oben im Menü: selbst gewählt", Kit.top(in: rack) == [.chats, .stack, .results, .checks, .marks] && Set(Kit.rows + Kit.words) == Set(Kit.allCases))
  Kit.keepTop([], in: rack)
  check("Oben im Menü: auch nichts", Kit.top(in: rack).isEmpty)
  let isAdded = [" eins\nzwei ", "eins\nzwei", "  ", "drei"].map { Stack.add($0, in: rack) }
  Stack.take("eins\nzwei", in: rack)
  check("Stapel: aufnehmen und abhaken", isAdded == [true, false, false, true] && Stack.all(in: rack) == ["drei"] && Stack.taken(in: rack) == "eins\nzwei")
  _ = Stack.add("eins\nzwei", isFirst: true, in: rack)
  check("Stapel: zurückgelegt", Stack.all(in: rack) == ["eins\nzwei", "drei"] && Stack.taken(in: rack) == nil && Stack.short("a\n b") == "a b" && Stack.short("12345", 3) == "123…")
  for i in 0..<40 { _ = Stack.add("Nr. \(i)", in: rack) }
  check("Stapel: nicht endlos", Stack.all(in: rack).count == 30)
  Due.keep([Due(day: 12, name: "Mathe\tII"), Due(day: 9, name: "alt"), Due(day: 10, name: "Bio")], in: rack)
  let dues = Due.all(on: 10, in: rack)
  check("Abgaben: sortiert, Vergangenes weg", dues.map(\.name) == ["Bio", "Mathe\tII"] && Due.all(on: 13, in: rack).isEmpty)
  check("Abgaben: Text", dues[0].text(on: 10) == local("Bio: today", "Bio: heute") && dues[0].text(on: 9) == local("Bio: tomorrow", "Bio: morgen") && dues[1].text(on: 10).hasSuffix(local("2 days left", "noch 2 Tage")))
  let made = NSTemporaryDirectory() + "clawd-made-\(getpid())"
  for end in [".sh", ".PDF"] { FileManager.default.createFile(atPath: made + end, contents: Data()) }
  defer { [".sh", ".PDF"].forEach { try? FileManager.default.removeItem(atPath: made + $0) } }
  func maker(_ count: Int) -> Told { tale(",\"made\":\(count),\"files\":[\"/weg.pdf\",\"\(made).sh\",\"\(made).PDF\",7]") }
  check("Ergebnis: nur was sich zeigen lässt und da ist", Result.best(maker(3)) == made + ".PDF" && Result.best(maker(2)) == nil && Result.all([maker(0), maker(0)]) == [made + ".sh", made + ".PDF"] && !Result.isThere("/tmp") && !Result.isShown("a.command"))
  var still = Sessions()
  func waits(_ active: Int, _ more: String = "") -> [String: Told] { ["a": tale(",\"isBusy\":true,\"active\":\(active * 1000)" + more, 1000)] }
  let tries: [Bool] = [waits(281), waits(280), waits(280), waits(990), waits(200), waits(0), waits(200, ",\"isAsking\":true")].map { still.see($0, front: nil, at: 1000); return still.wantsWord() }
  check("Hänger: einmal, und nach neuer Arbeit wieder", tries == [false, true, false, false, true, false, false] && Sessions.text(.working, quiet: 12).contains("12 min"))

  let drawer = "clawd-cards-\(getpid())", kept = UserDefaults(suiteName: drawer)!
  defer { kept.removePersistentDomain(forName: drawer) }
  Card.keep(known, in: kept)
  check("Karten: gespeichert und wieder da", Card.all(in: kept) == known)
  var round = Round(known)
  let turns = [false, true, true].map { round.answer($0) }
  check("Abfragen: Unsicheres zuerst, Falsches nochmal", turns.map(\.front) == ["What is E?", "Was ist Zug?", "What is E?"] && turns.map(\.known) == [0, 3, 1] && round.ahead.isEmpty && round.right == 2 && round.count == 2)
  check("Aufträge passen in einen Link", Paper.allCases.allSatisfy { Asking.link($0.draft) != nil } && Set(Again.allCases.map(\.draft)).count == 4 && Card.read(Paper.cards.draft).count == 1)
  // Read aloud.
  check("Vorlesen: ohne Zeichen", Voice.plain("# Titel\n**Das** ist `gut`, siehe [hier](https://x.de/a).\n\n```js\nlet a = 1\n```\n| a | b |\n|---|---|\n- eins\n1. zwei https://x.de/b_c\n") == "Titel\nDas ist gut, siehe hier.\na b\neins\n1. zwei" && Voice.plain("```\nnur Code") == "" && Voice.plain(String(repeating: "x", count: 30_000)).count == 20_000)
  check("Vorlesen: Sprache", Voice.isGerman("Das ist nicht der Fehler für dich") == true && Voice.isGerman("This is not the bug you want") == false && Voice.isGerman("Ok") == nil)
  return failed
}
