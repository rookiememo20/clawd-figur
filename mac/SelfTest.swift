import AppKit

func selfTest() {
  var brain = Brain(now: 0)
  var failed = 0
  func check(_ what: String, _ got: Mood, _ want: Mood) {
    if got != want { failed += 1 }
    print(got == want ? "ok  " : "FAIL", what, got == want ? "" : "\(got) statt \(want)")
  }
  let quiet = Sight(page: "/chat/a")
  let work = Sight(isWorking: true, page: "/chat/a")
  let ask = Sight(isWorking: true, isAsking: true, page: "/chat/a")
  let work2 = Sight(isWorking: true, page: "/chat/b")
  brain.see(quiet, at: 0)
  check("ruhig", brain.mood(at: 1), .idle)
  check("schläft nach 2 Minuten", brain.mood(at: 121), .asleep)
  brain.see(work, at: 130)
  check("arbeitet", brain.mood(at: 130), .work)
  brain.see(ask, at: 140)
  check("fragt", brain.mood(at: 140), .wave)
  brain.see(work, at: 150)
  brain.see(quiet, at: 151)
  check("Flackern zählt als Arbeit", brain.mood(at: 151), .work)
  brain.see(quiet, at: 152)
  check("fertig", brain.mood(at: 152), .cheer)
  check("danach ruhig", brain.mood(at: 156), .idle)
  brain.see(work, at: 160)
  brain.see(Sight(hasError: true, page: "/chat/a"), at: 161)
  check("Fehler", brain.mood(at: 161), .shock)
  brain.see(Sight(hasError: true, page: "/chat/a"), at: 164)
  check("kein Jubel nach Fehler", brain.mood(at: 164), .idle)
  brain.see(work, at: 170)
  brain.see(Sight(page: "/chat/b"), at: 180)
  check("Chatwechsel ist kein Ende", brain.mood(at: 180), .idle)
  brain.see(Sight(isCompacting: true, page: "/chat/b"), at: 200)
  check("saugt beim Komprimieren", brain.mood(at: 200), .vacuum)
  brain.see(work2, at: 210)
  brain.see(Sight(isSpent: true, page: "/chat/b"), at: 220)
  check("erschöpft, kein Jubel", brain.mood(at: 220), .spent)
  check("bleibt erschöpft", brain.mood(at: 900), .spent)
  brain.see(Sight(isWorking: true, isSpent: true, page: "/chat/b"), at: 901)
  check("Arbeit geht vor", brain.mood(at: 901), .work)
  brain.see(Sight(page: "/chat/b"), at: 910)
  check("wieder frisch", brain.mood(at: 911), .idle)
  brain.pose([.cheer, .wave])
  check("Pose 1", brain.mood(at: 2000), .cheer)
  check("Pose 2", brain.mood(at: 2004.1), .wave)
  check("nach der Vorschau wach", brain.mood(at: 2008.2), .idle)
  brain.see(Sight(hasError: true, page: "/chat/c"), at: 2010)
  check("alter Fehler im anderen Chat", brain.mood(at: 2010), .idle)
  let box = CGRect(x: 895, y: 1322, width: 635, height: 32)
  let send: Composer.Button = ("Senden", CGRect(x: 1540, y: 1322, width: 27, height: 32))
  let pane: Composer.Button = ("Stopp", CGRect(x: 1700, y: 1325, width: 60, height: 25))
  let found = Composer.find([CGRect(x: 1700, y: 1360, width: 800, height: 30), box], [pane, send])
  if found?.right != 1567 || found?.buttons.count != 1 || found?.field != box {
    failed += 1
    print("FAIL Vorschau neben dem Chat")
  }
  if found?.isInColumn(CGRect(x: 10, y: 400, width: 290, height: 30)) != false
    || found?.isInColumn(CGRect(x: 1400, y: 1200, width: 100, height: 30)) != true
  {
    failed += 1
    print("FAIL Chatname in der Seitenleiste")
  }
  brain.canSee = false
  check("blind schläft er nicht ein", brain.mood(at: 900), .idle)
  for (name, want) in [("Claude stoppen", true), ("Stopp", true), ("Aufnahme stoppen", false), ("Senden", false)]
  where Words.isStopNearby(name) != want {
    failed += 1
    print("FAIL Knopf am Feld:", name)
  }
  for (name, want) in [
    ("Antwort stoppen", true), ("Stop response", true), ("Claude-Antwort stoppen", true),
    ("Stopp", false), ("Stoppuhr bauen", false), ("Abbrechen", false),
  ] where Words.isStop(name) != want {
    failed += 1
    print("FAIL Stopp-Knopf:", name)
  }
  for (name, want) in [
    ("Immer erlauben", true), ("Einmal erlauben", true), ("Allow once", true), ("Ablehnen", false),
  ] where Words.isAllow(name) != want {
    failed += 1
    print("FAIL Erlauben-Knopf:", name)
  }
  var place = Place()
  func check(_ what: String, _ got: Bool, _ want: Bool) {
    if got != want { failed += 1 }
    print(got == want ? "ok  " : "FAIL", what)
  }
  check("neuere Version", Update.isNewer("0.10.0", than: "0.9.1"), true)
  check("gleiche Version", Update.isNewer("0.5.0", than: "0.5.0"), false)
  check("Versionsliste", Update.parse(Data(#"{"mac":{"version":"0.6.0"}}"#.utf8)) == "0.6.0", true)
  check("kaputte Versionsliste", Update.parse(Data("404".utf8)) == nil, true)
  check("ohne Freigabe nirgends", place.isChat(at: 1), false)
  place.see("/chat/a", at: 10)
  check("im Chat sichtbar", place.isChat(at: 10), true)
  place.see(nil, at: 11)
  check("ein Fehlblick versteckt ihn nicht", place.isChat(at: 11), true)
  check("dauerhaft blind versteckt ihn", place.isChat(at: 14), false)
  place.see("/chat/a", at: 20)
  place.see("/epitaxy/local_1", at: 21)
  check("im Code-Tab weg", place.isChat(at: 21), false)
  for (page, want) in [
    ("/chat/abc", true), ("/new", true), ("/project/x", true), ("/cowork/a", true), ("/task/new", true),
    ("/code/session", false), ("/epitaxy/local_1", false), ("/", false), ("/chats-x", false),
  ] where Words.isChat(page) != want {
    failed += 1
    print("FAIL Seite:", page)
  }
  print(failed == 0 ? "ALLES OK" : "\(failed) FEHLER")
}

func snapshot(to path: String) {
  let sheet = NSView(frame: NSRect(x: 0, y: 0, width: Mood.allCases.count * 130, height: 110 * Costume.all.count))
  for (row, costume) in Costume.all.reversed().enumerated() {
    for (i, mood) in Mood.allCases.enumerated() {
      let one = FigureView(frame: NSRect(x: 9 + i * 130, y: 11 + row * 110, width: 112, height: 88))
      one.mood = mood
      one.costume = costume
      sheet.addSubview(one)
    }
  }
  let image = sheet.bitmapImageRepForCachingDisplay(in: sheet.bounds)!
  sheet.cacheDisplay(in: sheet.bounds, to: image)
  try? image.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}
