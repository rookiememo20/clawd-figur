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
  // A preview beside the chat, larger than it and on the same site.
  func page(_ url: String, _ x: CGFloat, _ width: CGFloat) -> WebPage { WebPage(url: URL(string: url), frame: CGRect(x: x, y: 40, width: width, height: 960)) }
  let talk = page("https://claude.ai/chat/a", 0, 700), art = page("https://claude.ai/code/artifact/b", 700, 1300)
  let shell = page("file:///app/index.html", 0, 2000), strange = page("https://x.claudeusercontent.com/", 700, 1300)
  check("größeres Artefakt neben dem Chat", WebPage.main([shell, art, talk]) == 2 && WebPage.main([talk, strange, shell]) == 0, true)
  check("Artefakt über dem ganzen Chat", WebPage.main([talk, page("https://claude.ai/artifact/b", 0, 2000)]) == 1, true)
  check("ohne Chat die größte", WebPage.main([strange, shell]) == 1 && WebPage.main([]) == nil, true)
  check("Artefakt ist keine Sitzung", Words.isCode("/code/artifact/b") || !Words.isCode("/code") || !Words.isCode("/code/artifact-idee"), false)
  let chatField = CGRect(x: 40, y: 900, width: 560, height: 30)
  let beside = Composer.find([CGRect(x: 800, y: 950, width: 900, height: 30), chatField],
    [("Diktieren", CGRect(x: 610, y: 900, width: 30, height: 30)), ("Senden", CGRect(x: 1710, y: 950, width: 30, height: 30))])
  check("leeres Chatfeld gegen Artefakt mit Senden", beside?.field == chatField && beside?.side.count == 1, true)
  // Measured in the Code tab, with a mod's bar over the box and a chat beside it.
  let left = CGRect(x: 364, y: 884, width: 451, height: 21), right = CGRect(x: 908, y: 884, width: 546, height: 21)
  let two = Composer.find([left, right], [("Mit Claude sprechen", CGRect(x: 715, y: 880, width: 28, height: 28)),
    ("Stopp", CGRect(x: 787, y: 880, width: 28, height: 28)), ("Senden", CGRect(x: 1426, y: 880, width: 28, height: 28))])
  if two?.field != left || two?.side != [CGRect(x: 898, y: 874, width: 566, height: 41)] || found?.side != [] {
    failed += 1
    print("FAIL Chat daneben", two?.side ?? [])
  }
  let card = two?.card([
    CGRect(x: 356, y: 884, width: 459, height: 21), CGRect(x: 328, y: 880, width: 487, height: 28),
    CGRect(x: 320, y: 872, width: 503, height: 44), CGRect(x: 320, y: 872, width: 503, height: 76), CGRect(x: 288, y: 816, width: 567, height: 132)])
  // Two lines, or a picture over the text: the buttons are below it, the box is taller.
  let tall = Composer.find([CGRect(x: 511, y: 848, width: 736, height: 21)], [("Senden", CGRect(x: 1227, y: 880, width: 28, height: 28))])
  let tallCard = tall?.card([CGRect(x: 503, y: 848, width: 752, height: 60), CGRect(x: 495, y: 751, width: 768, height: 165)])
  if card != CGRect(x: 320, y: 872, width: 503, height: 44) || tallCard?.minY != 751 {
    failed += 1
    print("FAIL Kasten um das Eingabefeld", card ?? .zero, tallCard ?? .zero)
  }
  for (box, want) in [
    (CGRect(x: 320, y: 796, width: 503, height: 68), true), (CGRect(x: 320, y: 816, width: 503, height: 48), true),
    (CGRect(x: 332, y: 836, width: 483, height: 28), false), (CGRect(x: 288, y: 816, width: 567, height: 48), false),
    (CGRect(x: 288, y: 816, width: 567, height: 132), false), (CGRect(x: 320, y: 700, width: 503, height: 68), false),
  ] where Composer.isBar(box, over: card ?? .zero) != want {
    failed += 1
    print("FAIL Leiste über dem Eingabefeld", box)
  }
  // A notice on top of a mod's bar, and an empty line that must not hold him up.
  let bar = CGRect(x: 320, y: 816, width: 503, height: 48), notice = CGRect(x: 320, y: 759, width: 503, height: 48)
  let line = CGRect(x: 320, y: 872, width: 503, height: 1), message = CGRect(x: 332, y: 700, width: 479, height: 50)
  for (boxes, want) in [([], 872), ([line, bar], 816), ([message, notice, line, bar], 759), ([notice], 872)] as [([CGRect], CGFloat)]
  where Composer.top(card ?? .zero, boxes).minY != want {
    failed += 1
    print("FAIL oberste Leiste", want)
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
  var chatBox = ChatBox()
  var withBox = Sight(page: "/chat/a")
  withBox.corner = CGPoint(x: 900, y: 700)
  let hidden = Sight(page: "/chat/a")
  chatBox.see(withBox)
  check("Eingabefeld da: er bleibt", chatBox.isGone, false)
  chatBox.see(hidden)
  check("Chat kurz ohne Eingabefeld: er bleibt", chatBox.isGone, false)
  check("beim ersten Fehlen schaut er gleich noch mal", chatBox.isUnsure, true)
  chatBox.see(nil)
  chatBox.see(hidden)
  check("Chat hinter einer Datei versteckt: er geht", chatBox.isGone, true)
  check("ist er weg, schaut er wieder in Ruhe", chatBox.isUnsure, false)
  chatBox.see(withBox)
  check("Chat wieder da: er kommt zurück", chatBox.isGone || chatBox.isUnsure, false)
  chatBox.see(hidden)
  let code = "/epitaxy/local_12345678"
  for (page, isAway, want) in [("/epitaxy/session_01A", false, true), ("/code/cse_1", false, true), (code, true, true), (code, false, false), ("/settings", true, false), ("/code/artifact/b", true, false)] {
    var there = Place()
    there.see(page, isAway: isAway, at: 10)
    check("läuft woanders: \(page) \(isAway)", there.isChat(at: 10), want)
  }
  check("Schild unter dem Feld", Words.isAway("Remote Control") && Words.isAway("Umgebung: WSL") && !Words.isAway("Lokal") && !Words.isAway("Remote-Team"), true)
  var codeBox = Sight(page: code)
  codeBox.corner = withBox.corner
  chatBox.see(codeBox)
  for _ in 0..<5 { chatBox.see(Sight(page: code), isAsking: true) }
  check("Code-Tab fragt etwas: das zählt nicht", chatBox.isGone || chatBox.isUnsure, false)
  for _ in 0..<2 { chatBox.see(Sight(page: code)) }
  check("Bild groß über dem Code-Tab: er geht gleich", chatBox.isGone, true)
  chatBox.see(codeBox)
  check("Bild wieder zu: er kommt zurück", chatBox.isGone, false)
  chatBox.see(withBox)
  let other = Sight(page: "/chat/b")
  for _ in 0..<3 { chatBox.see(other) }
  check("neuer Chat lädt noch: er wartet kurz", chatBox.isGone, false)
  chatBox.see(other)
  check("neuer Chat bleibt ohne Eingabefeld: er geht", chatBox.isGone, true)
  chatBox.see(withBox)
  chatBox.see(Sight())
  chatBox.see(hidden)
  check("ohne gelesene Seite zählt nichts", chatBox.isGone, false)
  for (page, want) in [
    ("/chat/abc", true), ("/new", true), ("/project/x", true), ("/cowork/a", true), ("/task/new", true),
    ("/code/session", false), ("/epitaxy/local_1", false), ("/", false), ("/chats-x", false),
  ] where Words.isChat(page) != want {
    failed += 1
    print("FAIL Seite:", page)
  }
  for zone in ["Europe/Berlin", "Pacific/Auckland", "America/Los_Angeles"].map({ TimeZone(identifier: $0)! }) {
    let there = ISO8601DateFormatter()
    there.timeZone = zone.identifier == "America/Los_Angeles" ? TimeZone(identifier: "Europe/Berlin")! : zone
    there.formatOptions = [.withFullDate, .withTime, .withColonSeparatorInTime]
    for (id, day) in [
      ("boxer", "2026-12-22T17:00:00"), ("weihnachten", "2026-12-24T09:00:00"), ("pirat", "2026-12-30T17:00:00"),
      ("silvester", "2027-01-01T00:00:00"), ("astronaut", "2027-01-05T17:00:00"), ("detektiv", "2027-01-09T17:00:00"),
      ("amor", "2027-02-14T17:00:00"), ("flummi", "2027-02-15T17:00:00"), ("turboflummi", "2027-02-15T17:00:00"), ("komet", "2027-02-16T17:00:00"), ("raeuber", "2027-02-17T17:00:00"),
      ("schatten", "2027-02-26T17:00:00"), ("schleife", "2027-03-05T17:00:00"), ("nachteule", "2027-03-12T17:00:00"), ("gecko", "2027-03-19T17:00:00"), ("hase", "2027-03-26T17:00:00"), ("einauge", "2027-04-02T17:00:00"),
      ("koch", "2027-04-09T17:00:00"), ("gaertner", "2027-04-16T17:00:00"), ("drache", "2027-04-23T17:00:00"), ("ritter", "2027-04-30T17:00:00"),
      ("biene", "2027-05-07T17:00:00"), ("roboter", "2027-05-14T17:00:00"), ("zauberer", "2027-05-21T17:00:00"), ("feuerwehr", "2027-05-28T17:00:00"),
      ("kaktus", "2027-06-04T17:00:00"), ("alien", "2027-06-11T17:00:00"), ("taucher", "2027-06-18T17:00:00"), ("eis", "2027-06-25T17:00:00"),
      ("hai", "2027-07-02T17:00:00"), ("kuerbis", "2027-10-15T17:00:00"), ("geist", "2027-10-22T17:00:00"), ("pinguin", "2027-12-03T17:00:00"),
    ] {
      let one = Costume.named(id), at = there.date(from: day)!
      check("\(id) erst ab seinem Tag, \(zone.identifier)", one.id == id && !one.isOpen(at: at - 1, zone) && one.isOpen(at: at, zone), true)
    }
  }
  let early = Date(timeIntervalSince1970: 0)
  check("die anderen sind immer da", Costume.all.filter { $0.isOpen(at: early) }.count == 5, true)
  check("alle in der Reihe", Costume.inTurn.map(\.id).suffix(33).joined(separator: " ") == "boxer weihnachten pirat silvester astronaut detektiv amor flummi turboflummi komet raeuber schatten schleife nachteule gecko hase einauge koch gaertner drache ritter biene roboter zauberer feuerwehr kaktus alien taucher eis hai kuerbis geist pinguin" && Costume.inTurn.count == 38, true)
  check("kein Name vor dem Tag", Costume.dressed.filter { $0.opening() != nil }.allSatisfy { $0.riddle.hasPrefix("???") }, true)
  failed += toyTest()
  failed += usefulTest()
  failed += powerTest()
  print(failed == 0 ? "ALLES OK" : "\(failed) FEHLER")
}
