import Foundation

/// The new costumes: he bounces everywhere, comes home, changes, and fires.
func powerTest() -> Int {
  var failed = 0
  func check(_ name: String, _ isRight: Bool) { print(isRight ? "ok  " : "FAIL", name); failed += isRight ? 0 : 1 }
  let screen = Toy.Limits(left: 1300, right: -300, up: 800, down: -120)
  func throwOff(_ toy: inout Toy, _ x: Double, _ y: Double) {
    toy.press(CGPoint(x: toy.dx + 50, y: toy.dy + 20), .idle)
    let from = CGPoint(x: 500, y: 300)
    for n in 0...4 { toy.drag(CGPoint(x: from.x + x * Double(n) * 0.02, y: from.y + y * Double(n) * 0.02), screen, at: Double(n) * 0.02) }
    toy.release(from, .idle, isStill: false, at: 0.09)
  }
  for (kind, flight) in [(Power.Kind.ball, Flight?.some(.jet)), (.ball, .chute), (.ball, .wings), (.ball, nil), (.turbo, .jet), (.turbo, nil)] {
    var isIn = true, isHome = true, isSmooth = true, isDrawn = true, sides = 0, few = 99
    for way in [(1500.0, 200.0), (-1500, 300), (100, 1500), (-100, -1500), (900, 900), (-900, -900), (2400, 0)] {
      var toy = Toy(), hits = 0
      (toy.power.worn, toy.flight, toy.boxLeft) = (kind, flight, 700)
      throwOff(&toy, way.0, way.1)
      isDrawn = isDrawn && toy.power.isBouncing
      for n in 0..<1200 where toy.phase != .home {
        let old = (toy.dx, toy.dy)
        toy.move(Toy.frame, room: 500)
        if n % 5 == 0 { toy.beatOn() }
        if toy.power.hit?.ago == Toy.frame || toy.power.hit?.ago == 0 { hits += 1; sides |= [.left: 1, .right: 2, .top: 4, .bottom: 8][toy.power.hit!.side]! }
        isIn = isIn && toy.dx <= screen.left + 1 && toy.dx >= screen.right - 1 && toy.dy <= screen.up + 1 && toy.dy >= screen.down - 1
        isSmooth = isSmooth && toy.phase == .home || abs(toy.dx - old.0) < 100 && abs(toy.dy - old.1) < 100
        let all = toy.power.blocks(toy.dx, toy.dy, toy.tick)
        isDrawn = isDrawn && all.allSatisfy { $0.w > 0 && $0.h > 0 }
      }
      few = min(few, hits)
      isHome = isHome && toy.phase == .home && !toy.power.isBusy && toy.dx == 0 && toy.dy == 0
    }
    let name = "\(kind)/\(flight.map { "\($0)" } ?? "ohne")"
    check("prallt oft ab (\(few)) und an allen Seiten, \(name)", few >= 6 && sides == 15)
    check("bleibt auf dem Bildschirm, \(name)", isIn)
    check("ohne Sprung, \(name)", isSmooth)
    check("kommt heim und ruht, \(name)", isHome)
    check("Bild stimmt, \(name)", isDrawn)
  }
  var toy = Toy()
  toy.power.worn = .ball
  for n in 1...3 { throwOff(&toy, 1500, 300); check("Superform nach \(n) Würfen: \(n == 3)", toy.power.isTurbo(toy.tick) == (n == 3)) }
  toy.settle()
  for _ in 0..<Power.flash { toy.beatOn() }
  check("sieht dann aus wie Turbo", toy.power.disguise(toy.tick) == "turboflummi")
  for _ in 0..<Power.turboFor - Power.flash { toy.beatOn() }
  check("danach müde", toy.power.disguise(toy.tick) == nil && toy.pose(over: .idle) == .pant)
  for _ in 0..<Power.tiredFor { toy.beatOn() }
  check("und wieder er selbst", toy.pose(over: .idle) == .idle)
  // In the hand his arms fly after him, no farther than rubber gives.
  toy.press(CGPoint(x: 50, y: 20), .idle)
  var far = 0.0
  for n in 0..<90 {
    toy.drag(CGPoint(x: 400 + sin(Double(n) / 4) * 200, y: 300), screen, at: Double(n) / 30)
    toy.move(Toy.frame, room: 500)
    for (i, one) in (toy.power.arms ?? []).enumerated() { let from = Power.shoulder(i, toy.dx, toy.dy); far = max(far, hypot(one.x - from.x, one.y - from.y)) }
  }
  check("Gummiarme schlenkern (\(Int(far)) Punkte)", far > 60 && far <= Power.reach + 1)
  for worn in [Power.Kind.none, .comet] {
    var one = Toy()
    one.power.worn = worn
    one.press(CGPoint(x: 50, y: 20), .idle); one.release(CGPoint(x: 50, y: 20), .idle, isStill: false)
    check("Klick: Strahl nur beim Komet, \(worn)", (one.power.blast != nil) == (worn == .comet) && one.needsClock == (worn == .comet))
    var most = 0
    for _ in 0..<70 { one.move(Toy.frame, room: 500); most = max(most, one.power.blocks(0, 0, 0).count) }
    check("und endet von selbst, \(worn)", one.power.blast == nil && !one.needsClock && (most > 40) == (worn == .comet))
    throwOff(&one, 1500, 300)
    check("prallt nicht, \(worn)", !one.power.isBouncing && one.power.arms == nil)
  }
  check("alle neuen Kostüme da", Costume.extra.count >= 4 && Costume.extra.allSatisfy { Costume.named($0.id).id == $0.id && Costume.english[$0.id] != nil })
  check("Kostüme in jeder Pose gezeichnet", Costume.extra.allSatisfy { one in Mood.allCases.allSatisfy { mood in (0..<40).allSatisfy { !one.dress(Scene.blocks(mood, $0), $0, mood).isEmpty } } })
  let laptop = 0x5d6a84
  check("Sachen je Pose: im Bild, Laptop nur wo er hingehört", Costume.extra.allSatisfy { one in one.props.allSatisfy { mood, prop in (0..<8).allSatisfy {
    let all = one.dress(Scene.blocks(mood, $0), $0, mood), bare = one.dress(Scene.blocks(mood, $0), $0)
    return all.count != bare.count && all.allSatisfy { $0.x >= 0 && $0.x + $0.w <= 56 && $0.y >= 0 && $0.y + $0.h <= 44 }
      && (mood != .work || bare.contains { $0.color == laptop } && all.contains { $0.color == laptop } != prop.isInstead)
  } } })
  return failed
}
