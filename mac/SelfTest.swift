import AppKit

func selfTest() {
  // After everything has come, unless a test is about the days before.
  Feature.clock = { Date(timeIntervalSince1970: 1_801_500_000) }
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
  check("Versionsliste", Update.parse(Data(#"{"mac":{"version":"0.6.0"}}"#.utf8)) == Update.Found(version: "0.6.0", hash: nil), true)
  let hash = String(repeating: "a1", count: 32)
  check("Versionsliste mit Prüfsumme", Update.parse(Data("{\"mac\":{\"version\":\"0.16.0\",\"sha256\":\"\(hash)\"}}".utf8)) == Update.Found(version: "0.16.0", hash: hash), true)
  check("keine Version ist keine", Update.parse(Data(#"{"mac":{"version":"../x"}}"#.utf8)) == nil, true)
  let speaker = "   pid 443(coreaudiod): [0x1] 00:01:57 PreventUserIdleSystemSleep named: \"com.apple.audio.BuiltInSpeakerDevice.context\"\n\tCreated for PID: 963. \n\tResources: x\n   pid 9(runningboardd): [0x2] named: \"y\"\n\tCreated for PID: 77. \n"
  check("älterer Mac: wer Ton macht", Music.playing(speaker) == [963], true)
  check("älterer Mac: im Gespräch keiner", Music.playing(speaker + "pid 5(x): named: \"WebRTC has active PeerConnections\"").isEmpty, true)
  check("älterer Mac: Spotify ist Musik, Zoom nicht", Music.isPlayer("/Applications/Spotify.app/Contents/MacOS/Spotify") && !Music.isPlayer("/Applications/zoom.us.app/Contents/MacOS/zoom.us"), true)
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
  for zone in ["Europe/Berlin", "Pacific/Auckland", "America/Los_Angeles"].map({ TimeZone(identifier: $0)! }) {
    let there = ISO8601DateFormatter()
    there.timeZone = zone
    there.formatOptions = [.withFullDate, .withTime, .withColonSeparatorInTime]
    for (id, day) in [
      ("boxer", "2026-12-22T17:00:00"), ("weihnachten", "2026-12-24T09:00:00"), ("pirat", "2026-12-30T17:00:00"),
      ("silvester", "2027-01-01T00:00:00"), ("astronaut", "2027-01-05T17:00:00"), ("detektiv", "2027-01-09T17:00:00"),
    ] {
      let one = Costume.named(id), at = there.date(from: day)!
      check("\(id) erst ab seinem Tag, \(zone.identifier)", one.id == id && !one.isOpen(at: at - 1, zone) && one.isOpen(at: at, zone), true)
    }
  }
  let early = Date(timeIntervalSince1970: 0)
  check("die anderen sind immer da", Costume.all.filter { $0.isOpen(at: early) }.count == 5, true)
  check("alle in der Reihe", Costume.inTurn.map(\.id).suffix(6).joined(separator: " ") == "boxer weihnachten pirat silvester astronaut detektiv" && Costume.inTurn.count == 11, true)
  check("kein Name vor dem Tag", Costume.dressed.filter { $0.opening() != nil }.allSatisfy { $0.riddle.hasPrefix("???") }, true)
  failed += toyTest()
  print(failed == 0 ? "ALLES OK" : "\(failed) FEHLER")
}
