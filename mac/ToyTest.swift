import AppKit

/// Plays with him without a window. Answers how many checks failed.
func toyTest() -> Int {
  var failed = 0
  func check(_ what: String, _ isRight: Bool) {
    if !isRight { failed += 1 }
    print(isRight ? "ok  " : "FAIL", what)
  }
  let wide = Toy.Limits(left: 1200, right: -300, up: 700, down: -80)
  let him = CGPoint(x: 56, y: 35)
  func ran(_ toy: inout Toy, _ seconds: Double, _ mood: Mood = .idle) {
    for i in 0..<Int(seconds * 30) {
      toy.move(Toy.frame, room: 600)
      if i % 5 == 0 { toy.beatOn() }
    }
  }
  func lifted(to: CGPoint) -> Toy {
    var toy = Toy()
    toy.press(him, .idle)
    toy.drag(to, wide)
    return toy
  }

  var toy = Toy()
  toy.press(him, .idle)
  toy.release(him, .idle, isStill: false)
  check("ein Klick streichelt ihn", toy.pose(over: .idle) == .petted)
  check("eine Frage geht vor", toy.pose(over: .wave) == .wave)
  for _ in 0..<4 {
    toy.press(him, .idle)
    toy.release(him, .idle, isStill: false)
  }
  check("zu viele Klicks ärgern ihn", toy.pose(over: .idle) == .angry)
  for _ in 0..<Toy.angryTicks { toy.beatOn() }
  check("er beruhigt sich", toy.pose(over: .idle) == .idle)

  toy = Toy()
  for i in 0..<6 { toy.point(CGPoint(x: i % 2 == 0 ? 40 : 70, y: 40), .idle) }
  check("hin und her streicheln", toy.pose(over: .idle) == .petted)
  toy = Toy()
  toy.point(CGPoint(x: 90, y: 40), .idle)
  toy.point(CGPoint(x: 60, y: 40), .idle)
  check("einmal drüberfahren ist kein Streicheln", toy.pose(over: .idle) == .idle)
  check("daneben gehört der Klick Claude", !toy.wants(CGPoint(x: 200, y: 40), .idle) && !toy.wants(CGPoint(x: 56, y: 84), .idle))

  toy = lifted(to: CGPoint(x: 656, y: 435))
  check("folgt dem Zeiger", toy.isHeld && toy.dx == 600 && toy.dy == 400)
  check("bleibt auch neben der Maus in der Hand", toy.wants(CGPoint(x: 5, y: 900), .idle))
  toy.drag(CGPoint(x: 5000, y: 5000), wide)
  check("nie über den linken und oberen Rand", toy.dx == 1200 && toy.dy == 700)
  toy.drag(CGPoint(x: -5000, y: -5000), wide)
  check("nie über den rechten und unteren Rand", toy.dx == -300 && toy.dy == -80)
  toy.drag(CGPoint(x: 1256, y: 235), wide)
  toy.release(him, .idle, isStill: false)
  check("fällt", toy.phase == .fall && toy.isMoving)
  for _ in 0..<120 where toy.phase == .fall { toy.move(Toy.frame, room: 600) }
  check("von hoch oben wird ihm schwindlig", toy.phase == .dizzy)
  ran(&toy, 8)
  check("läuft ganz nach Hause", toy.phase == .home && toy.dx == 0 && toy.dy == 0 && !toy.isMoving)
  // With the clocks as the app runs them: the quick one runs until he asks for it no more.
  for (x, y) in [(1200.0, 700.0), (600, 400), (600, 20), (-300, 600), (-300, -80), (40, 75), (0, 700)] {
    toy = lifted(to: CGPoint(x: x + 56, y: y + 35))
    toy.release(him, .idle, isStill: false)
    var isRunning = toy.isMoving
    for i in 0..<400 {
      // Once stopped, nobody starts it again.
      if isRunning { toy.move(Toy.frame, room: 600) }
      isRunning = isRunning && toy.isMoving
      if i % 5 == 0 { toy.beatOn() }
    }
    check("kommt heim aus \(Int(x)), \(Int(y))", toy.phase == .home && toy.dx == 0 && toy.dy == 0)
  }
  toy = lifted(to: CGPoint(x: -100, y: -40))
  toy.release(him, .idle, isStill: false)
  check("rechts von zu Hause läuft er nach links", toy.isWalkingLeft)
  var top = -80.0
  for _ in 0..<30 {
    toy.move(Toy.frame, room: 600)
    top = max(top, toy.dy)
  }
  check("von unten springt er hoch", top > 10 && top < 120)
  ran(&toy, 6)
  check("und kommt auch an", toy.phase == .home && toy.dx == 0 && toy.dy == 0)
  toy = lifted(to: CGPoint(x: 656, y: 435))
  toy.release(him, .idle, isStill: true)
  check("ohne Bewegung ist er gleich zu Hause", toy.phase == .home && toy.dx == 0)
  toy = Toy()
  toy.press(him, .idle)
  toy.drag(CGPoint(x: 60, y: 37), wide)
  check("ein Zittern hebt ihn nicht hoch", !toy.isHeld)

  // Thrown, on a parachute, and on a window.
  func thrownBy(_ x: Double, _ y: Double, from: CGPoint = CGPoint(x: 356, y: 135), _ walls: Toy.Limits? = nil) -> Toy {
    var toy = Toy()
    toy.press(him, .idle)
    for i in 0...6 {
      toy.drag(CGPoint(x: from.x + x * Double(i) / 60, y: from.y + y * Double(i) / 60), walls ?? wide, at: 5 + Double(i) / 60)
    }
    toy.release(him, .idle, isStill: false, at: 5.11)
    return toy
  }
  func home(_ toy: inout Toy) -> Bool {
    ran(&toy, 25)
    return toy.phase == .home && toy.dx == 0 && toy.dy == 0 && !toy.isMoving
  }
  toy = thrownBy(900, 900)
  let start = toy.dx
  ran(&toy, 0.4)
  check("geworfen fliegt er weiter", toy.phase == .fall && toy.dx > start + 250 && toy.dy > 300)
  check("und kommt heim", home(&toy))
  toy = thrownBy(2300, 300, from: CGPoint(x: 900, y: 235))
  var far = 0.0, turns = 0.0
  for _ in 0..<60 {
    toy.move(Toy.frame, room: 600)
    far = max(far, toy.dx)
    if far == 1200 { turns = toy.dx }
  }
  check("prallt am Rand ab", far == 1200 && turns < 1150)
  for _ in 0..<60 where toy.phase == .fall { toy.move(Toy.frame, room: 600) }
  check("davon wird ihm schwindlig", toy.phase == .dizzy)
  check("und kommt auch dann heim", home(&toy))
  toy = thrownBy(-2300, 1500)
  check("auch vom rechten Rand", home(&toy))
  toy = thrownBy(0, -2300, from: CGPoint(x: 300, y: 600))
  check("auch nach unten geworfen", home(&toy))
  toy = thrownBy(0, 2400, from: CGPoint(x: 300, y: 500))
  var highest = 0.0
  for _ in 0..<30 {
    toy.move(Toy.frame, room: 600)
    highest = max(highest, toy.dy)
  }
  check("nie über den oberen Rand", highest == 700)
  toy = thrownBy(100, 0)
  ran(&toy, 0.3)
  check("langsam losgelassen ist kein Wurf", abs(toy.dx - 310) < 1)
  toy = Toy()
  toy.press(him, .idle)
  for i in 0...6 { toy.drag(CGPoint(x: 356 + i * 60, y: 135), wide, at: 5 + Double(i) / 60) }
  toy.release(him, .idle, isStill: false, at: 5.4)
  ran(&toy, 0.2)
  check("erst angehalten, dann losgelassen: kein Wurf", toy.dx == 660)

  toy = lifted(to: CGPoint(x: 456, y: 735))
  toy.release(him, .idle, isStill: false)
  ran(&toy, 0.8)
  check("von weit oben am Fallschirm", toy.hasChute && toy.pose(over: .idle) == .glide)
  let up = toy.dy
  ran(&toy, 1)
  check("langsam, und Richtung Zuhause", abs(up - toy.dy - Toy.chuteSpeed) < 12 && toy.dx < 400)
  for _ in 0..<300 where toy.phase == .fall { toy.move(Toy.frame, room: 600) }
  check("weich gelandet", toy.phase == .walk && !toy.hasChute)
  check("und kommt heim vom Fallschirm", home(&toy))

  // Die Zeit mit Claude.
  var hours = Hours(), said: [String] = []
  for n in 0...1000 { if let one = hours.pass(isCode: n < 500 ? true : n < 700 ? nil : false, at: Double(n)) { said.append(one) } }
  check("zählt Chat und Code getrennt, sonst nichts", hours.code == 499 && hours.chat == 300 && said.isEmpty)
  _ = hours.pass(isCode: false, at: 9000)
  check("im Schlaf nicht", hours.chat == 300)
  hours.code = 300 * 3600 - 2
  _ = hours.pass(isCode: true, at: 9001)
  check("sagt die 300 genau einmal", [9002.0, 9003, 9004].compactMap { hours.pass(isCode: true, at: $0) }.count == 1)
  hours.chat = 11 * 3600 - 2
  _ = hours.pass(isCode: false, at: 9005)
  check("die 11 nicht", hours.pass(isCode: false, at: 9006) == nil && hours.text.contains("11 ") && hours.text.contains("300 "))
  let shelf = UserDefaults(suiteName: "clawd-hours-\(getpid())")!
  hours.keep(in: shelf)
  let again = Hours(from: shelf)
  check("Stunden gespeichert und wieder da", again.chat == hours.chat && again.code == hours.code)
  shelf.removePersistentDomain(forName: "clawd-hours-\(getpid())")

  // What he has by his level.
  check("Fluggerät nach Level", [4, 5, 14, 15, 19, 20].map { Flight.own($0, chosen: nil) } == [nil, .chute, .chute, .wings, .wings, .jet] && Flight.own(30, chosen: 5) == .chute && Flight.own(9, chosen: 20) == .chute)
  check("Flügel und Jetpack erst an ihrem Tag", [Feature.throwing, .wings, .jet].map { Flight.own(30, chosen: nil, at: $0.opening() - 1) } == [nil, .chute, .wings]
    && Flight.own(30, chosen: 20, at: Feature.jet.opening()) == .jet)
  func high(_ flight: Flight?, _ ledges: [Toy.Ledge] = []) -> Toy {
    var toy = lifted(to: CGPoint(x: 456, y: 735))
    (toy.flight, toy.ledges) = (flight, ledges)
    toy.release(him, .idle, isStill: false)
    return toy
  }
  toy = high(nil)
  ran(&toy, 0.8)
  check("ohne Fallschirm fällt er", !toy.hasChute && toy.pose(over: .idle) == .held && home(&toy))
  // On wings and with a jetpack he bounces off the sides, but never off the ground, wherever he is thrown.
  for flight in [Flight.wings, .jet] {
    for (x, y) in [(900.0, 700.0), (-900, 700), (2000, 100), (-2000, 100), (300, -2000), (0, 2300), (0, 0), (-1400, 100)] {
      for from in [CGPoint(x: 456, y: 435), CGPoint(x: 456, y: 75), CGPoint(x: 1200, y: 600), CGPoint(x: -200, y: 300)] {
        toy = thrownBy(x, y, from: from)
        (toy.flight, toy.ledges) = (flight, [Toy.Ledge(left: 700, right: 200, y: 200)])
        var ways = Set<Toy.Phase>(), isFree = true, isOut = false, isBack = false
        for i in 0..<900 where toy.phase != .home {
          let old = (x: toy.dx, y: toy.dy)
          toy.move(Toy.frame, room: 600)
          if i % 5 == 0 { toy.beatOn() }
          ways.insert(toy.phase)
          isOut = isOut || (toy.flying == flight && toy.pose(over: .idle) == .soar)
          // Falling, he is over the ground, or on his way up from under it.
          if toy.phase == .fall { isFree = isFree && (toy.dy > toy.floor || toy.dy > old.y) }
          isBack = isBack || (toy.phase == .fall && (toy.dx - old.x) * x < -10 * abs(x))
          isFree = isFree && toy.dx <= wide.left && toy.dx >= wide.right && toy.dy <= wide.up && toy.dy >= wide.down
        }
        if abs(x) == 2000 && from == CGPoint(x: 456, y: 435) { check("\(flight.title): prallt an der Seite ab (\(x))", isBack) }
        check("\(flight.title): prallt nie unten ab (\(x), \(y) aus \(from.x), \(from.y))", isOut && isFree && ways.isSubset(of: [.fall, .homing, .home]) && toy.flying == nil && toy.dx == 0 && toy.dy == 0)
      }
    }
  }
  // From another screen as well he gets home in one go, and is never set back to its border.
  let mine = Toy.Limits(left: 1150, right: -600, up: 900, down: -95)
  for (side, there) in [("rechts", Toy.Limits(left: -712, right: -2520, up: 900, down: -95)), ("links", Toy.Limits(left: 3180, right: 1262, up: 880, down: -60)),
                        ("oben", Toy.Limits(left: 1150, right: -600, up: 1980, down: 1000)), ("unten", Toy.Limits(left: 1150, right: -600, up: -190, down: -1100))] {
    for flight in [Flight.wings, .jet] {
      var longest = 0.0, slowest = 0
      for (x, y) in [(0.0, 0.0), (900, 700), (-900, 700), (2400, 0), (-2400, 0), (0, 2300), (0, -2300)] {
        for (across, along) in [(0.1, 0.1), (0.5, 0.5), (0.9, 0.9), (0.1, 0.9), (0.9, 0.1)] {
          toy = Toy()
          toy.press(him, .idle)
          let from = CGPoint(x: there.right + (there.left - there.right) * across, y: there.down + (there.up - there.down) * along)
          for i in 0...6 { toy.drag(CGPoint(x: from.x + x * Double(i) / 60, y: from.y + y * Double(i) / 60), there, own: mine, at: 5 + Double(i) / 60) }
          (toy.flight, toy.boxLeft) = (flight, 480)
          toy.release(him, .idle, isStill: false, at: 5.11)
          var steps = 0
          while toy.phase != .home, steps < 900 {
            let old = (x: toy.dx, y: toy.dy)
            toy.move(Toy.frame, room: 600)
            steps += 1
            if toy.phase != .home { longest = max(longest, abs(toy.dx - old.x), abs(toy.dy - old.y)) }
          }
          slowest = max(slowest, steps)
        }
      }
      check("\(flight.title): vom Bildschirm \(side) in einem Zug heim (\(slowest) Schritte, höchstens \(Int(longest)) Punkte auf einmal)", slowest < 450 && longest < 100)
    }
  }
  toy = high(.jet)
  ran(&toy, 1)
  toy.press(CGPoint(x: toy.dx + 50, y: toy.dy + 20), .idle)
  toy.drag(CGPoint(x: toy.dx + 90, y: toy.dy + 60), wide)
  check("aus dem Flug gefangen", toy.isHeld && toy.flying == nil)

  // What he builds as nobody needs him.
  var idler = Brain(now: 0)
  check("ohne Jahreszeit baut er nichts", idler.mood(at: 30) == .idle)
  idler.outside = .snowman
  idler.wake(at: 100)
  check("nach einer Weile ein Schneemann", idler.mood(at: 124) == .idle && idler.mood(at: 126) == .snowman && idler.mood(at: 148) == .snowman && idler.mood(at: 150) == .idle)
  idler.see(Sight(isWorking: true, page: "/chat/a"), at: 160)
  check("Arbeit geht vor", idler.mood(at: 187) == .work)
  idler.told = .idle
  idler.wake(at: 200)
  check("auch im Code-Tab", idler.mood(at: 230) == .snowman)
  idler.told = .wave
  check("eine Frage unterbricht das Bauen", idler.mood(at: 231) == .wave)

  func dropped(_ ledges: [Toy.Ledge]) -> Toy {
    var toy = lifted(to: CGPoint(x: 456, y: 635))
    toy.ledges = ledges
    toy.release(him, .idle, isStill: false)
    return toy
  }
  let sill = Toy.Ledge(left: 800, right: 200, y: 300)
  toy = dropped([sill, Toy.Ledge(left: 900, right: 100, y: 150)])
  ran(&toy, 4)
  check("sitzt auf dem obersten Fenster", toy.phase == .sit && toy.dy == 288 && toy.pose(over: .idle) == .perch && !toy.hasChute)
  toy.ledges = [Toy.Ledge(left: 800, right: 200, y: 320)]
  toy.beatOn()
  check("das Fenster nimmt ihn mit", toy.dy == 308)
  check("danach hüpft er ganz nach Hause", home(&toy))
  toy = dropped([sill])
  ran(&toy, 4)
  toy.ledges = []
  toy.beatOn()
  check("Fenster weg: er fällt", toy.phase == .fall)
  toy = dropped([Toy.Ledge(left: 1000, right: 600, y: 300), Toy.Ledge(left: 800, right: 200, y: 900)])
  ran(&toy, 4)
  check("daneben landet er nicht", toy.phase != .sit)
  check("und kommt auch so heim", home(&toy))
  // The box of the chat beside his, once level with him and once under a mod's bar.
  for down in [-82.0, -160] {
    toy = Toy()
    toy.boxLeft = 450
    toy.press(CGPoint(x: 56, y: 35), .idle)
    toy.drag(CGPoint(x: -344, y: 300), Toy.Limits(left: 700, right: -645, up: 700, down: down))
    toy.ledges = [Toy.Ledge(left: -85, right: -651, y: down + 82)]
    toy.release(CGPoint(x: -344, y: 300), .idle, isStill: false)
    ran(&toy, 4)
    check("landet auf dem Chat daneben, Boden \(Int(down))", toy.phase == .sit && toy.dy == down + 70)
    check("und kommt von dort heim", home(&toy))
  }
  toy = dropped([sill])
  ran(&toy, 4)
  toy.press(CGPoint(x: toy.dx + 56, y: toy.dy + 35), .idle)
  toy.drag(CGPoint(x: toy.dx + 156, y: toy.dy + 35), wide)
  check("auch vom Fenster hebt man ihn hoch", toy.isHeld)
  for (x, y) in [(1800.0, 200.0), (-900, 900), (2300, 2300), (-2300, -2300), (700, -100)] {
    toy = thrownBy(x, y)
    toy.ledges = [sill, Toy.Ledge(left: 1200, right: -300, y: 500)]
    check("heim nach Wurf \(Int(x)), \(Int(y))", home(&toy))
  }
  let front = CGRect(x: 100, y: 100, width: 400, height: 500), back = CGRect(x: 0, y: 200, width: 900, height: 300)
  check("nur sichtbare Fensterkanten", tops([front, back]).map { [$0.minX, $0.maxX, $0.minY] } == [[100, 500, 100], [0, 100, 200], [500, 900, 200]])
  check("ganz verdeckt zählt nicht", tops([front, CGRect(x: 150, y: 200, width: 200, height: 100)]).count == 1)

  toy = Toy()
  toy.point(him, .idle)
  let cookie = CGPoint(x: 100, y: 75)
  check("der Keks kommt erst beim Verweilen", !toy.isOffering(.idle))
  for _ in 0..<5 { toy.beatOn() }
  toy.point(him, .idle)
  check("Keks da", toy.isOffering(.idle) && toy.wants(cookie, .idle))
  toy.press(cookie, .idle)
  toy.release(cookie, .idle, isStill: false)
  check("frisst", toy.pose(over: .work) == .eat)
  func offered() -> Toy {
    var toy = Toy()
    toy.point(him, .idle)
    for _ in 0..<5 { toy.beatOn() }
    toy.point(him, .idle)
    return toy
  }
  var other = offered()
  let nowhere = CGPoint(x: 70, y: 68)
  other.point(nowhere, .idle)
  check("auf dem Weg zum Keks liegt nichts", !other.wants(nowhere, .idle))
  for _ in 0..<6 {
    other.beatOn()
    other.point(nowhere, .idle)
  }
  check("der Keks wartet auf die Maus", other.isOffering(.idle))
  other.point(cookie, .idle)
  for _ in 0..<30 {
    other.beatOn()
    other.point(cookie, .idle)
  }
  check("und bleibt unter ihr", other.isOffering(.idle))
  other.press(cookie, .idle)
  other.drag(CGPoint(x: 98, y: 76), wide)
  check("ein Zittern zieht den Keks nicht weg", other.cookieAt == nil)
  other.drag(CGPoint(x: 70, y: 45), wide)
  check("der Keks folgt der Maus, Clawd bleibt", other.cookieAt?.x == 70 && other.phase == .home && other.isGrabbed)
  other.release(him, .idle, isStill: false)
  check("über ihm losgelassen frisst er", other.pose(over: .idle) == .eat && other.cookieAt == nil && !other.isGrabbed)
  other = offered()
  other.press(cookie, .idle)
  other.drag(CGPoint(x: 200, y: 120), wide)
  other.release(CGPoint(x: 200, y: 120), .idle, isStill: false)
  check("woanders losgelassen kommt der Keks zurück", other.pose(over: .idle) == .idle && other.isOffering(.idle) && other.cookieAt == nil)
  other.point(CGPoint(x: 400, y: 300), .idle)
  for _ in 0..<(Toy.lingerTicks + 1) { other.beatOn() }
  check("später ist der Keks weg", !other.isOffering(.idle))
  other = Toy()
  other.point(him, .idle)
  other.beatOn()
  other.point(CGPoint(x: 400, y: 300), .idle)
  for _ in 0..<6 { other.beatOn() }
  check("im Vorbeigehen kommt kein Keks", !other.isOffering(.idle))
  for _ in 0..<4 { toy.feed() }
  for _ in 0..<Toy.eatTicks { toy.beatOn() }
  check("nach fünf Keksen ist er rund", toy.pose(over: .idle) == .round)

  toy = Toy()
  toy.kickOff()
  ran(&toy, 0.8)
  check("Anstoß", toy.game?.phase == .out)
  var hits = 0
  for _ in 0..<900 where hits < 5 {
    toy.move(Toy.frame, room: 600)
    if let at = toy.game?.at, at.x > 150, toy.isOnBall(at) {
      toy.hit(at)
      hits += 1
    }
  }
  check("fünf Treffer zählen", toy.game?.score == 5)
  ran(&toy, 8)
  check("danach Punktzahl und Schluss", toy.game == nil && toy.score == 5 && !toy.isMoving)
  toy = Toy()
  toy.kickOff()
  for _ in 0..<100 { toy.move(Toy.frame, room: 50) }
  check("kein Spiel ohne Platz", toy.game == nil && toy.score == nil)

  var kept = Progress()
  check("am Anfang Level 1, kein Geschenk", kept.level == 1 && !kept.hasGift(on: 100))
  for _ in 0..<9 { kept.finish(on: 100) }
  check("neun Aufgaben: Level 3 und ein Ei", kept.level == 3 && kept.pet == 1 && kept.days == 1)
  let first = kept.unwrap(on: 100)
  check("ein Geschenk am Tag", first != nil && kept.unwrap(on: 100) == nil)
  kept.finish(on: 101)
  check("morgen ein anderes", kept.unwrap(on: 101) != first && kept.days == 2)
  check("eine Pause beendet die Serie", kept.streak(on: 102) == 2 && kept.streak(on: 103) == 0)
  let berlin = TimeZone(identifier: "Europe/Berlin")!
  func at(_ text: String) -> Extras { kept.extras(at: ISO8601DateFormatter().date(from: text)!, berlin) }
  check("Nacht im Winter", at("2026-12-19T22:30:00Z").part == .night && at("2026-12-19T12:00:00Z").season == .winter)
  check("Morgen im Sommer", at("2027-07-01T06:00:00Z").part == .morning && at("2027-07-01T06:00:00Z").season == .summer)
  check("Kürbis nur Ende Oktober", at("2027-10-28T12:00:00Z").hasPumpkin && !at("2027-10-20T12:00:00Z").hasPumpkin)
  let name = "clawd-figur-test", store = UserDefaults(suiteName: name)!
  kept.keep(in: store)
  check("gespeichert und wieder da", Progress(from: store) == kept)
  store.removePersistentDomain(forName: name)

  for (name, want) in [
    ("View usage limits · 77% used", 77), ("Nutzungslimits anzeigen · 77 % verwendet", 77),
    ("Nutzungslimits anzeigen · 5\u{a0}% verwendet", 5), ("View usage limits", nil),
    ("Rabatt 77 % verwendet", nil), ("View usage limits · 770% used", nil),
    ("View usage limits · Plan 45% · Context 50k / 200k (25%)", 45),
    ("Nutzungslimits anzeigen · Plan 45%", 45),
    ("View usage limits · Context 50k / 200k (25%)", nil),
    ("Nutzungslimits anzeigen · Kontext 50k / 200k (25 %)", nil),
    ("Nutzungslimits anzeigen · Plan 100%", 100),
    ("Usage: 45% of 5-hour limit, Resets in 3 hr, and Compacts automatically", 45),
    ("Nutzung: 45\u{a0}% des 5-Stunden-Limits, Wird um 05:50 zurückgesetzt", 45),
    ("Nutzung: 0\u{a0}% des 5-Stunden-Limits", 0),
    ("45 % des 5-Stunden-Limits, Wird automatisch komprimiert", 45),
    ("Nutzung: Wöchentlich · alle Modelle: 40\u{a0}%, Wird am Montag zurückgesetzt", 40),
    ("Weekly · all models: 40%", 40),
    ("Usage: Context 50k / 200k (25%), Compacts automatically", nil),
    ("Nutzung: Kontext 50k / 200k (25 %)", nil),
    ("Kontext 50k / 200k (25 %)", nil),
    ("Nutzung", nil),
    ("Nutzung der Batterie: 40 % im Test", nil),
    ("Nutzung: 450 % des 5-Stunden-Limits", nil),
    ("Afficher les limites d’utilisation · Forfait 45 %", 45),
    ("Utilisation : 45 % de la limite de 5 heures, Se compacte automatiquement", 45),
    ("Uso: 45 % del límite de 5 horas", 45),
    ("Uso: 45% do limite de 5 horas", 45),
    ("Utilizzo: 45% del limite di 5 ore", 45),
    ("使用量：5 時間の上限の 45%", 45),
    ("사용량: 5시간 한도의 45%", 45),
    ("Penggunaan: 45% dari batas 5 jam", 45),
    ("उपयोग: 5 घंटे की सीमा का 45%", 45),
    ("Uso: Semanal · Todos los modelos: 40%", 40),
    ("Uso: Contexto 50k / 200k (25%)", nil),
  ] as [(String, Int?)] { check("Ring: \(name)", Words.used(name) == want) }
  for (name, want) in [("Nutzung: Wöchentlich · alle Modelle: 80%, Zurücksetzung am Mi., 20:00", "WEEK"), ("Weekly · all models: 40%", "WEEK"), ("Nutzung: 45 % des 5-Stunden-Limits, Wird um 05:50 zurückgesetzt", "5H"), ("Usage: 45% of 5-hour limit, Resets in 3 hr", "5H"), ("Nutzungslimits anzeigen · Plan 45%", ""), ("Uso: Semanal · Todos los modelos: 40%", "WEEK"), ("Uso: 45 % del límite de 5 horas", "5H"), ("使用量：5 時間の上限の 45%", "5H")] { check("welches Limit: \(name)", Words.limit(name) == want) }
  check("die Woche steht über dem Akku", Scene.battery(80, "WEEK").count != Scene.battery(80, "5H").count && Scene.battery(80, "WEEK").allSatisfy { $0.x >= 0 && $0.x + $0.w <= Scene.width })

  for (text, want) in [
    ("Über 90 % deines 5-Stunden-Limits genutzt · Wird um 05:50 zurückgesetzt", 90),
    ("Du hast 75\u{a0}% deines 5-Stunden-Limits genutzt", 75), ("Over 90% of your 5-hour limit used", 90),
    ("You’ve used 75% of your 5-hour limit · Resets at 5:50", 75), ("Über 90 % deines Wochenlimits genutzt", nil),
    ("Ich habe 90 % deines 5-Stunden-Limits geraten", nil),
    ("5-Stunden-Limit bei 85 %", 85),
    ("5-hour limit at 85%", 85),
    ("Wochenlimit bei 77 %", nil),
    ("Weekly limit at 77%", nil),
    ("Limite de 5 heures atteinte à 85 %", 85),
    ("Límite de 5 horas al 85 %", 85),
    ("Você usou mais de 85% do seu limite de 5 horas", 85),
    ("5 時間の上限の 85%", 85),
    ("Limite hebdomadaire atteinte à 77 %", nil),
  ] as [(String, Int?)] { check("Hinweis: \(text)", Words.usedNotice(text) == want) }
  // Die anderen Sprachen der App, mit ihren eigenen Texten.
  for (text, want) in [("Arrêter la réponse", true), ("Detener respuesta", true), ("応答を停止", true), ("응답 중단", true), ("Arrêter", false), ("Arrêter le serveur", false)] { check("isStop: \(text)", Words.isStop(text) == want) }
  for (text, want) in [("Arrêter", true), ("停止", true), ("Arrêter la dictée", false), ("Detener dictado", false)] { check("isStopNearby: \(text)", Words.isStopNearby(text) == want) }
  for (text, want) in [("Toujours autoriser", true), ("Permitir una vez", true), ("一度だけ許可", true), ("항상 허용", true), ("अनुमति दें", true), ("Refuser", false), ("자동 승인", false)] { check("isAllow: \(text)", Words.isAllow(text) == want) }
  for (text, want) in [("Limite de 5 heures atteinte", true), ("Has alcanzado tu límite de uso. Vuelve a intentarlo", true), ("Você atingiu seu limite semanal.", true), ("Limite di 5 ore raggiunto", true), ("5 時間の上限に達しました", true), ("5시간 한도에 도달함", true), ("Batas 5 jam tercapai", true), ("5 घंटे की सीमा पूरी हो गई", true), ("Limite de 5 heures atteinte à 85 %", false), ("Has alcanzado el límite de Skills.", false)] { check("isLimit: \(text)", Words.isLimit(text) == want) }
  for (text, want) in [("Compactage de la session…", true), ("Compactando sesión…", true), ("圧縮中…", true), ("Compactage de la session", false)] { check("isCompacting: \(text)", Words.isCompacting(text) == want) }
  for text in ["Envoyer", "Enviar mensaje", "メッセージを送信", "Dikte", "Usar el modo de voz"] { check("Senden: \(text)", Words.isSend(text)) }
  check("über seinem Kopf gehört der Klick Claude", !Toy().wants(CGPoint(x: 40, y: 60), .idle))

  var brain = Brain(now: 0)
  brain.see(Sight(isWorking: true, page: "/chat/a"), at: 10)
  check("kurze Antwort: tippt", brain.mood(at: 60) == .work)
  check("lange Antwort: Jo-Jo, tippen, angeln", brain.mood(at: 195) == .yoyo && brain.mood(at: 215) == .work && brain.mood(at: 235) == .fish)
  brain.see(Sight(page: "/chat/a"), at: 240)
  check("eine Aufgabe mehr", brain.done == 1)
  brain.isStudying = true
  check("lernt mit, wenn nichts los ist", brain.mood(at: 500) == .study)
  brain.dance(at: 500)
  check("tanzt", brain.mood(at: 501) == .dance)
  brain.see(Sight(isAsking: true, page: "/chat/a"), at: 502)
  check("eine Frage unterbricht den Tanz", brain.mood(at: 502) == .wave)

  var dressed = Extras()
  (dressed.hasCrown, dressed.accessory, dressed.part) = (true, .propellerCap, .night)
  check("trägt seine Sachen", !Scene.adorn(.idle, 0, dressed).isEmpty && !Scene.adorn(.work, 0, dressed).isEmpty)
  dressed.isBare = true
  check("ohne Mütze, Krone und Nachtmütze", Scene.adorn(.idle, 0, dressed).isEmpty && Scene.adorn(.work, 0, dressed).isEmpty)
  dressed.hasFlame = true
  check("die Flamme bleibt", !Scene.adorn(.idle, 0, dressed).isEmpty)

  typealias One = Music.Program
  for (what, all, want) in [
    ("Chrome spielt", [One(id: "com.google.Chrome.helper", plays: true)], true),
    ("Spotify spielt", [One(id: "com.spotify.client", plays: true)], true),
    ("Safari spielt", [One(id: "com.apple.WebKit.GPU", plays: true)], true),
    ("Siri hört nebenbei zu", [One(id: "com.apple.CoreSpeech", records: true), One(id: "com.apple.Music", plays: true)], true),
    ("nur Discord", [One(id: "com.hnc.Discord.helper", plays: true)], false),
    ("Anruf im Browser", [One(id: "com.google.Chrome.helper", plays: true, records: true)], false),
    ("FaceTime neben Musik", [One(id: "com.apple.avconferenced", records: true), One(id: "com.spotify.client", plays: true)], false),
    ("Stille", [], false),
  ] as [(String, [One], Bool)] { check("Musik: \(what)", Music.isPlaying(all) == want) }
  var ear = Ear()
  ear.hear(true, at: 0)
  ear.hear(true, at: 2)
  check("ein kurzer Ton ist keine Musik", !ear.hasMusic)
  ear.hear(false, at: 2.5)
  ear.hear(true, at: 3)
  check("und zählt nicht weiter", !ear.hasMusic)
  ear.hear(true, at: 6)
  check("Musik nach drei Sekunden", ear.hasMusic)
  ear.hear(false, at: 10)
  ear.hear(true, at: 11)
  check("eine Pause zwischen zwei Liedern stört nicht", ear.hasMusic)
  ear.hear(false, at: 20)
  ear.hear(false, at: 23)
  check("dann ist sie aus", !ear.hasMusic)

  brain = Brain(now: 0)
  brain.see(Sight(page: "/chat/a"), at: 0)
  brain.hasMusic = true
  check("tanzt zu Musik und schläft nicht ein", brain.mood(at: 900) == .dance)
  brain.see(Sight(isWorking: true, page: "/chat/a"), at: 901)
  check("arbeitet auch mit Musik", brain.mood(at: 902) == .work)
  brain.see(Sight(isAsking: true, page: "/chat/a"), at: 903)
  check("winkt auch mit Musik", brain.mood(at: 903) == .wave)
  brain = Brain(now: 0)
  brain.see(Sight(page: "/chat/a"), at: 0)
  brain.hasMusic = true
  _ = brain.mood(at: 900)
  brain.hasMusic = false
  check("nach der Musik noch wach, dann schläft er", brain.mood(at: 910) == .idle && brain.mood(at: 1000) == .idle && brain.mood(at: 1040) == .asleep)

  // Looking in from the side of the screen.
  var peek = Peek()
  brain = Brain(now: 0)
  let busy = Sight(isWorking: true, page: "/chat/a"), idle = Sight(page: "/chat/a")
  brain.see(busy, at: 0)
  peek.call(at: 0)
  check("Claude vorn: er guckt nicht rein", peek.since == nil && !peek.wantsLook(isBusy: true, at: 5))
  peek.behind(brain.counts, at: 10)
  check("hinten wird weiter nachgesehen", !peek.wantsLook(isBusy: true, at: 10.5) && peek.wantsLook(isBusy: true, at: 11.3) && !peek.wantsLook(isBusy: true, at: 11.6))
  func look(_ seen: Sight, _ at: Double) {
    if peek.believes(isIdle: !seen.isWorking, isBusy: brain.isBusy) { brain.see(seen, at: at) }
  }
  // From the real end to the wave, at every moment between two looks.
  var longest = 0.0, isEarly = false
  for start in 0..<16 {
    for gap in [0.9, 60] {
      var one = Peek(), mind = Brain(now: 0)
      mind.see(busy, at: 0)
      one.behind(mind.counts, at: 0)
      let end = 20 + Double(start) * 0.05
      var at = 0.15, called: Double?
      while at < 26 {
        let seen = at < end || at >= end + gap ? busy : idle
        if one.wantsLook(isBusy: mind.isBusy, at: at), one.believes(isIdle: !seen.isWorking, isBusy: mind.isBusy) { mind.see(seen, at: at) }
        if called == nil, one.hears(mind.counts) != nil { called = at }
        at += 0.15
      }
      if gap < 1 { isEarly = isEarly || called != nil } else { longest = max(longest, (called ?? 99) - end) }
    }
  }
  check("winkt spätestens nach zwei Sekunden (\((longest * 100).rounded() / 100)), nie in einer kurzen Pause", longest <= 2.2 && !isEarly)
  look(busy, 20)
  look(idle, 22)
  check("ein Flackern ist kein Ende", peek.hears(brain.counts) == nil)
  look(busy, 23.5)
  look(idle, 25)
  look(idle, 26.5)
  check("zweimal fertig gesehen: Bescheid", peek.hears(brain.counts) == .done && peek.hears(brain.counts) == nil)
  peek.call(at: 27)
  check("kommt, bleibt und geht", peek.shown(at: 27, isStill: false) == 0 && peek.shown(at: 28, isStill: false) == 1
    && peek.shown(at: 35.9, isStill: false) == 1 && (peek.shown(at: 36.2, isStill: false) ?? 0) < 1 && peek.shown(at: 36.5, isStill: false) == nil && peek.since == nil)
  let seen = Peek.lean(Costume.original.dress(Scene.blocks(.peek, 0), 0), 1)
  let left = seen.map(\.x).min() ?? 0
  check("er guckt schräg rein, mit beiden Augen", left > -Peek.wide && left < -56 && seen.allSatisfy { $0.x + $0.w <= 0 && abs($0.y) < Peek.half }
    && seen.contains { $0.color == Scene.dark && $0.x > -20 } && seen.contains { $0.color == Scene.dark && $0.x < -32 })
  check("in jedem Kostüm ganz im Fenster, vorher ganz weg", Costume.all.allSatisfy { one in
    (0..<4).allSatisfy { tick in
      let him = one.dress(Scene.blocks(.peek, tick), tick)
      // Above him his window has room for what he says.
      return Peek.lean(him, 1).allSatisfy { $0.x >= -86 && $0.y <= Peek.half && $0.y >= Peek.half - Int(PeekView.size.height) } && Peek.lean(him, 0).isEmpty
    }
  })
  peek.call(at: 40)
  check("nicht zweimal für dieselbe Antwort", peek.since == nil)
  peek.call(at: 50)
  check("ohne Bewegung gleich da", peek.shown(at: 50, isStill: true) == 1)
  peek.front()
  check("Claude kommt nach vorn: gleich weg", peek.since == nil && peek.shown(at: 50.1, isStill: false) == nil)
  peek.call(at: 60, isTrial: true)
  peek.front()
  check("die Probe geht auch, wenn Claude vorn ist", peek.shown(at: 62, isStill: false) == 1)
  peek.leave()
  peek.behind(brain.counts, at: 100)
  check("ohne Arbeit hört er nach kurzer Zeit auf nachzusehen", peek.wantsLook(isBusy: false, at: 110) && !peek.wantsLook(isBusy: false, at: 116))
  check("schon gesehene Antworten zählen nicht", peek.hears(brain.counts) == nil)

  brain.see(Sight(isWorking: true, isAsking: true, page: "/chat/a"), at: 130)
  check("Claude braucht dich", peek.hears(brain.counts) == .asks)
  brain.see(Sight(isWorking: true, isAsking: true, page: "/chat/a"), at: 131)
  check("eine Frage nur einmal", peek.hears(brain.counts) == nil)
  brain.see(busy, at: 132)
  brain.see(Sight(isWorking: true, hasError: true, page: "/chat/a"), at: 133)
  check("ein Fehler", peek.hears(brain.counts) == .failed)
  peek.call(.done, at: 200)
  peek.call(.asks, at: 203)
  check("eine Frage geht vor und bleibt neun Sekunden", peek.news == .asks && peek.shown(at: 203, isStill: false) == 1 && peek.shown(at: 211, isStill: false) == 1)
  peek.call(.failed, at: 204)
  check("Unwichtigeres wartet nicht daneben", peek.news == .asks)
  peek.leave()
  peek.call(.asks, at: 215)
  check("dieselbe Frage nicht gleich noch einmal", peek.since == nil)
  peek.call(.nearly, at: 300)
  peek.leave()
  peek.call(.nearly, at: 1000)
  check("vor dem Limit wird nur einmal gewarnt", peek.since == nil)
  check("nach dem Limit sieht er ab und zu nach", peek.wantsLook(isBusy: false, isHigh: true, at: 1000) && !peek.wantsLook(isBusy: false, isHigh: true, at: 1030)
    && peek.wantsLook(isBusy: false, isHigh: true, at: 1061))
  var meter = Meter()
  check("unter 80 % nichts", meter.read(40, at: 0) == nil && meter.read(79, at: 1) == nil)
  check("ab 80 % gewarnt, einmal", meter.read(83, at: 2) == .nearly && meter.read(90, at: 3) == nil && meter.isHigh)
  check("aufgebraucht", meter.read(100, at: 4) == .spent && meter.read(100, at: 5) == nil)
  check("wieder frisch", meter.read(3, at: 900) == .fresh && !meter.isHigh && meter.read(3, at: 901) == nil)
  meter = Meter()
  _ = meter.read(85, at: 0)
  _ = meter.read(40, at: 10)
  check("Woche und Stunden im Wechsel nerven nicht", meter.read(85, at: 20) == nil)
  check("jede Nachricht passt ins Fenster", News.allCases.allSatisfy { one in
    NSAttributedString(string: one.text, attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .medium)]).size().width < 206
  })

  let file = NSTemporaryDirectory() + "clawd-note-\(getpid())"
  try? "".write(toFile: file, atomically: true, encoding: .utf8)
  var note = Note(at: file)
  check("ein alter Zettel zählt nicht", !note.isNew())
  let later = Date().addingTimeInterval(2)
  try? FileManager.default.setAttributes([.modificationDate: later], ofItemAtPath: file)
  check("ein neuer Zettel genau einmal", note.isNew(at: later) && !note.isNew(at: later))
  try? FileManager.default.setAttributes([.modificationDate: later.addingTimeInterval(1)], ofItemAtPath: file)
  check("ein Zettel von vorhin nicht", !note.isNew(at: later.addingTimeInterval(60)))
  try? FileManager.default.removeItem(atPath: file)
  check("ohne Zettel nichts", !note.isNew())

  // Im Code-Tab: was die Mod erzählt.
  let home = NSTemporaryDirectory() + "clawd-test-\(getpid())/", folder = home + "clawd-figur/code/"
  try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
  defer { try? FileManager.default.removeItem(atPath: home) }
  func tell(_ more: String, _ at: Double = 1000) -> Told? {
    Told(Data("{\"at\":\(Int(at * 1000)),\"isHis\":true\(more)}".utf8))
  }
  let full = tell(",\"isGone\":false,\"mood\":\"lab\",\"isAsking\":false,\"words\":\"oops\",\"helpers\":[{\"slot\":1,\"mood\":\"cheer\"}],\"used\":23,\"tasks\":9,\"look\":{\"season\":\"winter\",\"part\":\"day\"},\"word\":{\"at\":999000,\"text\":\"wear gogh\"}")
  check("liest, was die Mod erzählt", full?.mood == .lab && full?.words == "oops" && full?.helpers == [Told.Helper(slot: 1, mood: .cheer)]
    && full?.used == 23 && full?.limit == "5H" && tell(",\"used\":95,\"limit\":\"WEEK\"")?.limit == "WEEK" && full?.tasks == 9 && full?.look.season == .winter && full?.look.part == .day && full?.word?.text == "wear gogh" && full?.word?.at == 999)
  check("Unsinn zählt nicht", Told(Data("{\"at\":1".utf8)) == nil && Told(Data("[]".utf8)) == nil && tell(",\"mood\":\"xx\",\"used\":400")?.mood == .idle
    && tell(",\"used\":400")?.used == nil)
  check("hier, sobald die Mod ihn abgibt", full?.isHere(isOut: false, at: 1001) == true)
  let asks = tell(",\"isAsking\":true,\"mood\":\"wave\"")
  check("bei einer Frage winkt die Mod", asks?.isHere(isOut: false, at: 1001) == false && asks?.isHere(isOut: true, at: 1001) == true)
  check("eine beendete Sitzung fragt nichts mehr", asks?.isHere(isOut: false, at: 1100) == true)
  check("weggeschickt bleibt er weg", tell(",\"isGone\":true")?.isHere(isOut: false, at: 1001) == false)
  let id = "local_15a633d5-ddbb-405a-92ec-1fe9a7531f75"
  try? Data("{\"at\":5000,\"isHis\":false}".utf8).write(to: URL(fileURLWithPath: folder + id + ".json"))
  check("nach dem Namen der Sitzung", Told.of(id, in: folder)?.isHis == false && Told.of(id, in: folder)?.isHere(isOut: false, at: 5) == false && Told.of("local_anders00", in: folder) == nil)
  let hoursIn = home + "stunden/"
  try? FileManager.default.createDirectory(atPath: hoursIn, withIntermediateDirectories: true)
  for (name, used, ends) in [("a", 20, 9000), ("b", 38, 8999), ("c", 99, 4000), ("d", 97, 99_000), ("e", 400, 9000)] {
    try? Data("{\"at\":1,\"isHis\":true,\"hours\":{\"used\":\(used),\"ends\":\(ends * 1000)}}".utf8).write(to: URL(fileURLWithPath: hoursIn + "local_\(name).json"))
  }
  check("5 Stunden aus den Code-Tabs", Told.hours(in: hoursIn, at: 5000)?.used == 38 && Told.hours(in: hoursIn, at: 9001) == nil && Told.hours(in: hoursIn + "x/", at: 5000) == nil)
  try? Data("{\"at\":1,\"isHis\":true,\"week\":{\"used\":91,\"ends\":500000000}}".utf8).write(to: URL(fileURLWithPath: hoursIn + "local_w.json"))
  check("die Woche aus den Code-Tabs", Told.hours(in: hoursIn, at: 5000, isWeek: true)?.used == 91 && Told.hours(in: hoursIn, at: 5000)?.used == 38)
  for (last, hours, week, isWeek, want) in [((95, "WEEK"), 38, nil, false, (38, "5H")), ((41, "5H"), 38, 91, false, (41, "5H")), ((80, "WEEK"), nil, nil, false, (80, "WEEK")), (nil, 38, nil, false, (38, "5H")),
    ((41, "5H"), 38, 91, true, (91, "WEEK")), ((95, "WEEK"), 38, 91, true, (95, "WEEK")), ((41, "5H"), 38, nil, true, (41, "5H")), ((41, "5H"), nil, 100, false, (100, "WEEK")), ((100, "5H"), nil, 60, true, (100, "5H")), ((40, ""), nil, nil, true, (40, ""))]
    as [((Int, String)?, Int?, Int?, Bool, (Int, String))] {
    let got = Told.shown(last.map { ($0.0, $0.1) }, hours: hours, week: week, isWeek: isWeek)
    check("Akku: \(want), Woche gewählt: \(isWeek)", got?.percent == want.0 && got?.limit == want.1)
  }
  check("Seiten im Code-Tab", Words.session("/epitaxy/\(id)") == id && Words.session("/code/\(id)/x") == id && Words.session("/epitaxy/session_0123456789") == nil
    && Words.session("/chat/\(id)") == nil && Words.session("/epitaxy/local_..") == nil && Words.session("/epitaxy") == nil)
  Told.tidy(folder, at: Date().addingTimeInterval(2 * 86_400))
  check("Altes bleibt drei Tage", Told.of(id, in: folder) != nil)
  Told.tidy(folder, at: Date().addingTimeInterval(4 * 86_400))
  check("dann räumt er auf", Told.of(id, in: folder) == nil)
  var spot = Place()
  spot.see("/epitaxy/\(id)", at: 10)
  check("weiß, welche Sitzung vorn ist", spot.code(at: 12) == id && !spot.isChat(at: 12) && spot.code(at: 14) == nil)
  spot.see("/new", at: 15)
  check("im Chat keine", spot.code(at: 15) == nil && spot.isChat(at: 15))

  var claim = Claim(at: home + "clawd-figur/app"), kept2 = Progress()
  (kept2.tasks, kept2.best) = (12, 7)
  func claimed() -> [String: Any]? {
    FileManager.default.contents(atPath: home + "clawd-figur/app").flatMap { (try? JSONSerialization.jsonObject(with: $0)) as? [String: Any] }
  }
  claim.hold(isOut: false, kept2, at: 100)
  check("sagt der Mod, dass er hier ist", claimed()?["at"] as? Double == 100_000 && claimed()?["tasks"] as? Int == 12 && claimed()?["isOut"] as? Bool == false)
  claim.hold(isOut: false, kept2, at: 101)
  check("nicht öfter als nötig", claimed()?["at"] as? Double == 100_000)
  claim.hold(isOut: true, kept2, at: 101)
  check("fliegt er, gleich", claimed()?["isOut"] as? Bool == true && claimed()?["at"] as? Double == 101_000)
  claim.drop()
  check("geht er, steht es auf dem Zettel", claimed()?["at"] as? Double == 0)
  claim.hold(isOut: false, kept2, at: 101.5)
  check("und kommt gleich wieder", claimed()?["at"] as? Double == 101_500)
  var noClaude = Claim(at: home + "nichts/clawd-figur/app")
  noClaude.hold(isOut: false, kept2, at: 1)
  check("ohne Claude-Ordner legt er nichts an", !FileManager.default.fileExists(atPath: home + "nichts"))

  var foot = Footing()
  foot.see(isCode: true, hasBox: false, isAsking: false, at: 0)
  foot.see(isCode: true, hasBox: false, isAsking: false, at: 3)
  check("ein kurzer Fehlblick schadet nicht", !foot.isLost)
  foot.see(isCode: true, hasBox: false, isAsking: false, at: 5)
  check("ohne Eingabefeld gibt er an die Mod zurück", foot.isLost)
  foot.see(isCode: true, hasBox: true, isAsking: false, at: 6)
  check("und kommt wieder, sobald es da ist", !foot.isLost)
  for at in [10.0, 20, 30] { foot.see(isCode: true, hasBox: false, isAsking: true, at: at) }
  check("bei einer Frage fehlt es zu Recht", !foot.isLost)

  kept2.code = nil
  check("erste Begegnung zählt nicht doppelt", kept2.learn(9, on: 50) && kept2.tasks == 12 && kept2.code == 9 && !kept2.learn(9, on: 50))
  check("jede Aufgabe aus dem Code-Tab zählt", kept2.learn(11, on: 50) && kept2.tasks == 14 && kept2.last == 50)
  check("neu angefangen nimmt nichts weg", kept2.learn(0, on: 50) && kept2.tasks == 14 && kept2.learn(1, on: 51) && kept2.tasks == 15 && kept2.days == 2)

  var mind = Brain(now: 0)
  mind.told = .lab
  check("tut, was die Mod erzählt", mind.mood(at: 1) == .lab)
  mind.see(Sight(isWorking: true, page: "/epitaxy/a"), at: 2, isTold: true)
  mind.see(Sight(hasError: true, page: "/epitaxy/a"), at: 10, isTold: true)
  mind.told = .idle
  check("zählt und erschrickt dann nicht selbst", mind.done == 0 && mind.counts.failed == 0 && mind.mood(at: 10) == .idle)
  mind.react(.levelup, for: 5, at: 11)
  check("sein neues Level zeigt er auch dort", mind.mood(at: 12) == .levelup)
  mind.hasMusic = true
  check("tanzt auch im Code-Tab", mind.mood(at: 20) == .dance)
  mind.told = .work
  check("aber nicht bei der Arbeit", mind.mood(at: 21) == .work)
  mind.hasMusic = false
  mind.told = .asleep
  check("gestreichelt schläft er nicht gleich weiter", mind.mood(at: 30) == .idle && mind.mood(at: 200) == .asleep)
  mind.told = .levelup
  check("das Level der Mod ist nur ein Jubel", mind.mood(at: 201) == .cheer)
  mind.told = nil
  check("danach sieht er wieder selbst hin", mind.mood(at: 202) == .asleep)

  var row = Crew()
  let three = [Told.Helper(slot: 0, mood: .work), Told.Helper(slot: 1, mood: .work), Told.Helper(slot: 5, mood: .work)]
  row.see(three, room: 9, at: 100)
  check("Helfer in einer Reihe, der Rest als Zahl", row.all.count == 2 && row.extra == 1)
  check("sie wachsen aus dem Boden", Crew.size(row.all[0]!, at: 100, isStill: false) == 0.25 && Crew.size(row.all[0]!, at: 103, isStill: false) == 1)
  row.see([Told.Helper(slot: 0, mood: .cheer)], room: 9, at: 200)
  check("jubeln und gehen", row.all.count == 1 && Crew.size(row.all[0]!, at: 205, isStill: false) == 1 && Crew.size(row.all[0]!, at: 212, isStill: false) == 0.75
    && Crew.size(row.all[0]!, at: 216, isStill: false) == 0)
  row.see(three, room: 0, at: 300)
  check("ohne Platz nur die Zahl", row.all.isEmpty && row.extra == 3)
  check("jede Arbeit hat ein Bild im Rahmen", [Mood.search, .surf, .build, .wreck, .lab, .glow, .puff].allSatisfy { mood in
    (0..<240).allSatisfy { tick in !Scene.blocks(mood, tick).isEmpty && Scene.blocks(mood, tick).allSatisfy { $0.w > 0 && $0.h > 0 && $0.x >= 0 && $0.x + $0.w <= 29 && $0.y + $0.h <= 23 } } })
  return failed + leashTest()
}
