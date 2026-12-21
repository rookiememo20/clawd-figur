import Foundation

/// His pet on its leash.
func leashTest() -> Int {
  var failed = 0
  func check(_ name: String, _ isOk: Bool) {
    print(isOk ? "ok    \(name)" : "FAIL  \(name)")
    if !isOk { failed += 1 }
  }
  // Das Haustier an der Leine
  let wide = Toy.Limits(left: 2000, right: -2000, up: 1500, down: -500)
  func far(_ leash: Leash, _ toy: Toy) -> Double {
    let hand = leash.hand(toy)
    return hypot(leash.collar.x - hand.x, leash.collar.y - hand.y)
  }
  func carried(_ x: Double, _ y: Double, _ toy: inout Toy, _ leash: inout Leash, steps: Int = 90) -> Double {
    toy.press(CGPoint(x: toy.dx + 50, y: toy.dy + 20), .idle)
    let from = (toy.dx, toy.dy)
    var most = 0.0
    for i in 1...steps {
      let part = min(1, Double(i) / 10)
      toy.drag(CGPoint(x: from.0 + (x - from.0) * part + 50, y: from.1 + (y - from.1) * part + 20), wide, at: Double(i) / 30)
      leash.move(Toy.frame, toy)
      most = max(most, far(leash, toy))
    }
    return most
  }
  var pet = Leash(), him = Toy()
  pet.move(1, him)
  check("zu Hause ruht das Haustier", pet.isAtRest && !pet.isMoving(him) && pet.gait == .stand)
  var most = carried(400, 300, &him, &pet)
  check("hochgehoben kommt es mit, nie weiter als die Leine", most < Leash.length + 2 && pet.at.y > 150 && pet.gait == .fly)
  check("und hängt dann ruhig unter ihm", abs(pet.collar.x - pet.hand(him).x) < 25 && pet.collar.y < pet.hand(him).y - 60)
  most = carried(-300, 20, &him, &pet)
  check("knapp über dem Boden läuft es mit", most < Leash.length + 2 && pet.at.y == 0)
  check("und sieht ihn an", pet.isMirrored(him) == (pet.collar.x < him.dx + 56))
  most = carried(0, -300, &him, &pet)
  check("unter seinem Platz hängt es auch", most < Leash.length + 2 && pet.at.y < -250)
  for (x, y, push) in [(600.0, 500.0, 80.0), (-700, 300, -80), (0, -300, 0), (30, 10, 0), (900, 0, 40)] {
    (him, pet) = (Toy(), Leash())
    _ = carried(x, y, &him, &pet, steps: 30)
    for i in 1...3 { him.drag(CGPoint(x: x + 50 + push * Double(i), y: y + 20 + abs(push) / 2 * Double(i)), wide, at: 1 + Double(i) / 30) }
    him.release(CGPoint(x: x + 50 + push * 3, y: y + 20 + abs(push) * 1.5), .idle, isStill: false, at: 1.1)
    var longest = 0.0, steps = 0, isSane = true
    while (him.phase != .home || !pet.isAtRest) && steps < 1500 {
      if steps % 5 == 0 { him.beatOn() }
      him.move(Toy.frame, room: 500)
      pet.move(Toy.frame, him)
      longest = max(longest, far(pet, him))
      isSane = isSane && pet.at.x.isFinite && pet.at.y.isFinite && pet.blocks(him, steps, stage: steps % 3 + 1, hop: 0, isAsleep: false).allSatisfy { $0.x >= 0 && $0.y >= 0 && $0.x + $0.w <= 40 && $0.y + $0.h <= 40 }
      steps += 1
    }
    check("geworfen von \(Int(x)),\(Int(y)): kommt mit nach Hause (\(steps) Schritte, Leine \(Int(longest)))", him.phase == .home && pet.isAtRest && longest < Leash.length + 12 && isSane && steps < 900)
  }
  (him, pet) = (Toy(), Leash())
  _ = carried(300, 400, &him, &pet)
  him.ledges = [Toy.Ledge(left: 700, right: -100, y: 200)]
  him.release(CGPoint(x: 350, y: 420), .idle, isStill: false, at: 99)
  for i in 0..<90 { if i % 5 == 0 { him.beatOn() }; him.move(Toy.frame, room: 500); pet.move(Toy.frame, him) }
  check("auf dem Fenster sitzt es neben ihm", him.phase == .sit && pet.at == CGPoint(x: him.dx + 112, y: 200) && pet.gait == .stand)
  him.ledges = [Toy.Ledge(left: him.dx + 80, right: him.dx + 20, y: 200)]
  for _ in 0..<60 { pet.move(Toy.frame, him) }
  check("ist es dort zu schmal, hängt es an der Leine", pet.at.y < 190 && far(pet, him) < Leash.length + 2)
  pet.settle()
  check("geht das Fenster weg, ist es zu Hause", pet.isAtRest)
  // Der Heimweg: unten entlang, über Hindernisse, hoch auf das Eingabefeld. Alles in Punkten von seinem Platz aus.
  let own = Toy.Limits(left: 1150, right: -600, up: 900, down: -95), boxLeft = 480.0
  func block(_ left: Double, _ right: Double, _ bottom: Double, _ top: Double) -> Toy.Hurdle { Toy.Hurdle(left: left, right: right, top: top, bottom: bottom) }
  let row = block(1250, 1090, -92, -58), far2 = Toy.Limits(left: 3180, right: 1262, up: 880, down: -60)
  let right2 = Toy.Limits(left: -712, right: -2000, up: 700, down: -300)
  typealias Way = (name: String, away: Toy.Limits?, x: Double, y: Double, hurdles: [Toy.Hurdle], leaps: ClosedRange<Int>)
  let ways: [Way] = [
    ("dein Bild: Symbol am Rand, dann die Zeile unten links", far2, 2900, 500, [block(1430, 1354, 5, 65), row], 2...2),
    ("links, ohne Hindernis", far2, 2500, 400, [], 2...2),
    ("links, Symbol mitten im Weg", far2, 2900, 300, [block(2200, 2124, 5, 65)], 3...3),
    ("links, drei Symbole dicht nebeneinander", far2, 2900, 300, [block(2200, 2124, 0, 60), block(2100, 2024, 0, 60), block(2000, 1924, 0, 60)], 3...3),
    ("links, Symbole weit oben stören nicht", far2, 2900, 300, [block(2200, 2124, 300, 360)], 2...2),
    ("links, auf einem Symbol gelandet", far2, 2190, 300, [block(2240, 2164, 0, 60)], 2...2),
    ("rechts und tiefer", right2, -1500, 200, [block(-1100, -1176, -290, -230)], 3...3),
    ("links und höher", Toy.Limits(left: 2400, right: 1262, up: 1300, down: 260), 1800, 800, [], 2...2),
    ("darunter", Toy.Limits(left: 1150, right: -600, up: -250, down: -1300), 300, -700, [], 1...1),
    ("darüber", Toy.Limits(left: 1150, right: -600, up: 2000, down: 1000), -400, 1500, [], 1...1),
    ("eigener Bildschirm, links neben dem Feld", nil, 1000, 400, [row], 1...1),
    ("eigener Bildschirm, hinter der Zeile", nil, 1145, 400, [row], 1...2),
    ("eigener Bildschirm, rechts neben dem Feld", nil, -500, 400, [block(-200, -260, -90, -50)], 1...2),
    ("eigener Bildschirm, über dem Feld", nil, 300, 400, [], 0...0),
    ("eigener Bildschirm, unter dem Feld", nil, 300, -80, [], 0...1),
  ]
  for way in ways {
    for isThrown in [false, true] {
      (him, pet) = (Toy(), Leash())
      (him.boxLeft, him.hurdles) = (boxLeft, way.hurdles)
      him.press(CGPoint(x: 50, y: 20), .idle)
      for i in 0...6 {
        him.drag(CGPoint(x: way.x + 50 + (isThrown ? 30 * Double(i) : 0), y: way.y + 20 + (isThrown ? 15 * Double(i) : 0)), way.away ?? own, own: way.away == nil ? nil : own, at: 5 + Double(i) / 60)
        pet.move(Toy.frame, him)
      }
      him.release(.zero, .idle, isStill: false, at: 5.11)
      var steps = 0, leaps = 0, isOnGround = true, isClear = true, isInIt = false, longest = 0.0, hasLanded = false, slip = ""
      while (him.phase != .home || !pet.isAtRest) && steps < 1500 {
        let before = him.phase
        if steps % 5 == 0 { him.beatOn() }
        him.move(Toy.frame, room: 500)
        pet.move(Toy.frame, him)
        steps += 1
        longest = max(longest, far(pet, him))
        if before == .walk || before == .dizzy, him.phase == .fall { leaps += 1 }
        if him.phase == .walk || him.phase == .dizzy {
          if !hasLanded { isInIt = way.hurdles.contains { $0.right < him.dx + 98 && $0.left > him.dx + 14 } }
          hasLanded = true
          let isRight = him.dy == 0 ? him.dx <= boxLeft + 56 && him.dx >= -56 : him.dy == own.down || him.dy == way.away?.down
          if !isRight { (isOnGround, slip) = (false, "\(Int(him.dx)),\(Int(him.dy))") }
        }
        // Mit dem Körper nie durch ein Hindernis, außer er ist darauf gelandet.
        if leaps > 0 || him.phase == .walk {
          for one in way.hurdles where one.right < him.dx + 94 && one.left > him.dx + 18 && him.dy < one.top - 6 && one.bottom < him.dy + 60 {
            if hasLanded && !(isInIt && leaps == 0) { (isClear, slip) = (false, "Hindernis bei \(Int(him.dx)),\(Int(him.dy))") }
          }
        }
      }
      check("\(way.name)\(isThrown ? ", geworfen" : ""): \(leaps) Sprünge, \(steps) Schritte \(slip)",
        him.phase == .home && him.dx == 0 && him.dy == 0 && hasLanded && isOnGround && isClear && (isThrown || way.leaps.contains(leaps)) && pet.isAtRest && steps < 900)
      if longest >= Leash.length + 16 { check("  Leine zu lang: \(Int(longest))", false) }
    }
  }
  him = Toy()
  him.boxLeft = boxLeft
  him.press(CGPoint(x: 50, y: 20), .idle)
  him.drag(CGPoint(x: 1800, y: 200), far2, own: own)
  him.release(.zero, .idle, isStill: false)
  for i in 0..<900 where !(him.phase == .fall && him.dx < 1262) { if i % 5 == 0 { him.beatOn() }; him.move(Toy.frame, room: 500) }
  him.press(CGPoint(x: him.dx + 50, y: him.dy + 20), .idle)
  him.drag(CGPoint(x: 350, y: 320), own)
  check("auch mitten im Sprung zu fangen", him.isHeld && him.dx == 300)
  him.release(.zero, .idle, isStill: false)
  for i in 0..<600 { if i % 5 == 0 { him.beatOn() }; him.move(Toy.frame, room: 500) }
  check("und dann wie immer nach Hause", him.phase == .home && him.dy == 0)
  // Was nacheinander kommt, jedes an seinem Tag.
  let plan: [(Feature, String)] = [
    (.play, "2026-12-21 17"), (.gifts, "2026-12-25 10"), (.outside, "2026-12-26 17"), (.throwing, "2026-12-27 17"), (.peek, "2026-12-28 17"), (.hours, "2026-12-31 17"), (.pet, "2027-01-03 17"),
    (.crew, "2027-01-07 17"), (.music, "2027-01-12 17"), (.wings, "2027-01-14 17"), (.alone, "2027-01-17 18"), (.photo, "2027-01-20 17"), (.jet, "2027-01-23 17"),
  ]
  let berlin = TimeZone(identifier: "Europe/Berlin")!
  for zone in ["Europe/Berlin", "America/Los_Angeles", "Asia/Tokyo"].compactMap(TimeZone.init(identifier:)) {
    let day = DateFormatter()
    (day.locale, day.timeZone, day.dateFormat) = (Locale(identifier: "en_US_POSIX"), zone.identifier == "Asia/Tokyo" ? zone : berlin, "yyyy-MM-dd HH")
    // Westlich von Berlin zur deutschen Stunde, östlich zur eigenen.
    check("jede Funktion an ihrem Tag, \(zone.identifier)", plan.map(\.0) == Feature.allCases && plan.allSatisfy { one, at in
      let at = day.date(from: at)!
      return one.opening(zone) == at && !one.isOpen(at: at - 1, zone) && one.isOpen(at: at, zone)
    })
  }
  for (n, one) in Feature.allCases.enumerated() {
    let at = one.opening(), before = at - 60
    var kid = Progress()
    (kid.tasks, kid.days, kid.last, kid.gift) = (40, 9, Progress.day(at), 1)
    var night = kid.extras(at: at)
    (night.hasGift, night.hasPumpkin, night.part) = (true, true, .night)
    let all = night
    night.hide(at: before)
    check("\(one) noch nicht eine Minute vorher", night.hasCrown == (n > 0) && night.hasFlame == (n > 0) && night.level == (n > 0 ? all.level : 1)
      && night.hasGift == (n > 1) && night.hasPumpkin == (n > 1) && (night.season != nil) == (n > 1) && (night.accessory != nil) == (n > 1)
      && night.pet == (n > 6 ? 2 : 0) && night.part == (n > 10 ? .night : .day))
    let shown = Mood.showing(at: before)
    check("\(one): Vorschau passt dazu", shown.contains(.study) == (n > 0) && shown.contains(.snowman) == (n > 2) && shown.contains(.dance) == (n > 8) && shown.contains(.yoyo) == (n > 10) && shown.contains(.vacuum))
    check("\(one): Hinweis im Menü", Feature.ahead(at: before) != nil && Feature.ahead(at: before) != Feature.ahead(at: at))
  }
  check("danach nichts mehr angekündigt", Feature.ahead(at: Feature.jet.opening()) == nil)
  check("Farben erst mit dem Spielen", Costume.paints.allSatisfy { !$0.isOpen(at: Feature.play.opening() - 1) && $0.isOpen(at: Feature.play.opening()) })
  // Heute: hochheben geht, der Rest noch nicht.
  var today = Toy()
  (today.canPlay, today.canThrow) = (false, false)
  let sky = Toy.Limits(left: 1200, right: -100, up: 800, down: 0)
  for i in 0..<40 { today.point(CGPoint(x: i % 2 == 0 ? 20 : 60, y: 20), .idle); today.beatOn() }
  check("noch kein Streicheln, kein Keks", today.pose(over: .idle) == .idle && !today.isOffering(.idle))
  for _ in 0..<6 { today.press(CGPoint(x: 40, y: 20), .idle); today.release(CGPoint(x: 40, y: 20), .idle, isStill: false) }
  check("Klicks tun noch nichts", today.pose(over: .idle) == .idle)
  today.ledges = [Toy.Ledge(left: 900, right: 0, y: 300)]
  today.press(CGPoint(x: 40, y: 20), .idle)
  for i in 1...10 { today.drag(CGPoint(x: 40 + Double(i) * 50, y: 20 + Double(i) * 65), sky, at: Double(i) * 0.016) }
  check("hochheben geht heute schon", today.isHeld && today.pose(over: .idle) == .held)
  today.release(CGPoint(x: 540, y: 670), .idle, isStill: false, at: 0.165)
  var seen = Set<String>(), top = today.dy, steps = 0
  while today.phase != .home && steps < 2000 {
    today.move(Toy.frame, room: 600)
    if steps % 7 == 0 { today.beatOn() }
    (top, steps) = (max(top, today.dy), steps + 1)
    seen.insert("\(today.pose(over: .idle))")
  }
  check("fällt nur und läuft heim (\(seen.sorted()))", today.phase == .home && top <= 650 && seen.isSubset(of: ["held", "walk", "idle"]))
  // Im Vollbild ist das Dock weg, der Mac hält ihm trotzdem Platz frei. Maße von diesem Mac.
  let screen = CGRect(x: 0, y: 0, width: 1470, height: 956), visible = CGRect(x: 0, y: 61, width: 1470, height: 862)
  func part(_ boxes: [CGRect]) -> CGRect { openPart(of: screen, visible: visible, under: boxes, top: 956) }
  check("Vollbild: bis ganz unten", part([CGRect(x: 0, y: 33, width: 1470, height: 923)]) == CGRect(x: 0, y: 0, width: 1470, height: 923))
  check("mit Dock: darüber", part([CGRect(x: 0, y: 33, width: 1470, height: 862), CGRect(x: 200, y: 300, width: 800, height: 656)]) == visible && part([]) == visible)
  check("Vollbild nebenan zählt hier nicht", part([CGRect(x: 1470, y: 0, width: 1470, height: 956)]) == visible)
  let upper = CGRect(x: 0, y: 956, width: 1920, height: 1080)
  check("Vollbild auf dem Bildschirm darüber", openPart(of: upper, visible: CGRect(x: 0, y: 1017, width: 1920, height: 990), under: [CGRect(x: 0, y: -1080, width: 1920, height: 1080)], top: 956).minY == 956)
  var plainPet = true
  for stage in 1...3 { for gait in [Leash.Gait.stand, .run, .fly] { for tick in 0..<80 {
    let all = Scene.leashed(tick, stage: stage, hop: tick % 9, isAsleep: tick % 2 == 0, gait: gait, beat: tick)
    plainPet = plainPet && all.allSatisfy { $0.x >= 0 && $0.x + $0.w <= 8 && $0.y >= 0 && $0.y + $0.h <= 22 && $0.h > 0 && $0.w > 0 }
  } } }
  check("jedes Haustier passt in seinen Rahmen", plainPet)
  return failed
}
