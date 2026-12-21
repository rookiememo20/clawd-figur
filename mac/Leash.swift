import Foundation

/// His pet on its leash. Knows no window and no clock: all places are points,
/// counted to the left and up from his place at the message box, the pet's own
/// is its right bottom corner.
struct Leash {
  static let rest = CGPoint(x: 112, y: 0), length = 76.0, width = 32.0
  static let gravity = 1000.0, flutter = 420.0, fastest = 2600.0
  /// The room around it the leash needs, in points; so far from its corner to the left and up.
  static let side = 160.0, toLeft = 96.0, toTop = 100.0
  enum Gait { case stand, run, fly }

  private(set) var at = Leash.rest
  private(set) var gait = Gait.stand
  /// Its own beat, quicker than his.
  var beat: Int { Int(time / 0.1) }
  private var vx = 0.0, vy = 0.0, time = 0.0

  /// Whether it needs the quick clock.
  func isMoving(_ toy: Toy) -> Bool { toy.phase != .home || !isAtRest }
  var isAtRest: Bool { at == Leash.rest }

  /// Where the leash is tied to the pet, and where he holds it: at the side nearest to the pet.
  var collar: CGPoint { CGPoint(x: at.x + 16, y: at.y + 20) }
  func hand(_ toy: Toy) -> CGPoint {
    let middle = toy.dx + Toy.width / 2
    return CGPoint(x: middle + min(30, max(-30, collar.x - middle)), y: toy.dy + 28)
  }
  /// It looks at him.
  func isMirrored(_ toy: Toy) -> Bool { collar.x < toy.dx + Toy.width / 2 }

  mutating func settle() { self = Leash() }

  mutating func move(_ dt: Double, _ toy: Toy) {
    guard isMoving(toy), dt > 0 else { return }
    time += dt
    // Small steps, so that a fast throw does not tear at it.
    let steps = max(1, Int((dt * 120).rounded(.up)))
    for _ in 0..<steps { step(dt / Double(steps), toy) }
  }

  /// Where it wants to be: beside him as he sits, behind him as he walks.
  private func goal(_ toy: Toy) -> CGPoint? {
    switch toy.phase {
    case .home: return Leash.rest
    case .walk, .dizzy:
      let x = toy.isWalkingLeft ? toy.dx - Leash.width : toy.dx + Toy.width
      return CGPoint(x: x, y: toy.ground(under: x + Leash.width / 2))
    case .sit:
      let y = toy.dy + Toy.hang
      return [toy.dx + Toy.width, toy.dx - Leash.width].first { x in
        toy.ledges.contains { abs($0.y - y) < 2 && $0.right < x + 8 && $0.left > x + 24 }
      }.map { CGPoint(x: $0, y: y) }
    case .held, .fall, .homing: return nil
    }
  }

  private mutating func step(_ dt: Double, _ toy: Toy) {
    let old = at, goal = goal(toy)
    // Held under his place there is nothing to stand on.
    let ground = toy.ground(under: at.x + Leash.width / 2)
    let floor = goal.map { Double($0.y) } ?? (toy.dy < ground ? -.infinity : ground)
    let isDown = at.y <= floor
    if let goal {
      let way = goal.x - at.x, most = min(900, max(120, abs(way) * 4)) * dt
      at.x += max(-most, min(most, way))
      vx = 0
    } else if isDown {
      // On the ground it runs along under him.
      let way = toy.dx + 40 - at.x
      if abs(way) > 50 { at.x += (way < 0 ? -1 : 1) * min(900, max(160, abs(way) * 5)) * dt }
      vx = 0
    } else {
      vx *= exp(-1.2 * dt)
      at.x += vx * dt
    }
    if at.y < floor {
      at.y = min(floor, at.y + 480 * dt)
      vy = 0
    } else if at.y > floor {
      vy = max(-Leash.flutter, vy - Leash.gravity * dt) * exp(-0.6 * dt)
      at.y = max(floor, at.y + vy * dt)
    }
    // No farther from him than the leash is long.
    let hand = hand(toy), x = collar.x - hand.x, y = collar.y - hand.y, far = (x * x + y * y).squareRoot()
    if far > Leash.length {
      let part = Leash.length / far
      at.x += x * (part - 1)
      at.y += y * (part - 1)
      if at.y < floor && old.y >= floor { at.y = floor }
    }
    (vx, vy) = ((at.x - old.x) / dt, (at.y - old.y) / dt)
    let fast = (vx * vx + vy * vy).squareRoot()
    if fast > Leash.fastest { (vx, vy) = (vx * Leash.fastest / fast, vy * Leash.fastest / fast) }
    gait = abs(at.y - floor) > 1 ? .fly : abs(vx) > 20 ? .run : .stand
    if toy.phase == .home && isAtRest { settle() }
  }

  /// The leash in his pixels, in the room around the pet; slack it hangs through.
  func line(_ toy: Toy) -> [Block] {
    let from = hand(toy), to = collar, x = to.x - from.x, y = to.y - from.y
    let far = (x * x + y * y).squareRoot()
    guard far < Leash.length + 12 else { return [] }
    let sag = 0.35 * max(0, Leash.length * Leash.length - far * far).squareRoot()
    let ground = min(at.y, toy.dy) + 2
    var cells: [(Int, Int)] = []
    for i in 0...48 {
      let part = Double(i) / 48
      let left = from.x + x * part, up = max(ground, from.y + y * part - 4 * sag * part * (1 - part))
      let cell = (Int(((at.x + Leash.toLeft - left) / 4).rounded(.down)), Int(((at.y + Leash.toTop - up) / 4).rounded(.down)))
      if cells.last.map({ $0 != cell }) ?? true { cells.append(cell) }
    }
    return cells.map { rect($0.0, $0.1, 1, 1, Scene.leash) }
  }

  /// All of it, in a room of 40 by 40 of his pixels.
  func blocks(_ toy: Toy, _ tick: Int, stage: Int, hop: Int, isAsleep: Bool) -> [Block] {
    let pet = Scene.leashed(tick, stage: stage, hop: hop, isAsleep: isAsleep, gait: gait, beat: beat)
    let isMirrored = isMirrored(toy)
    return line(toy) + pet.map { rect((isMirrored ? 8 - $0.x - $0.w : $0.x) + 16, $0.y + 3, $0.w, $0.h, $0.color) }
  }
}

extension Scene {
  static let leash = 0xd63b4b

  /// The pet in its harness, on a ground of 8 by 22 like all that stands beside him.
  static func leashed(_ tick: Int, stage: Int, hop: Int, isAsleep: Bool, gait: Leash.Gait, beat: Int) -> [Block] {
    if stage == 1 {
      // An egg can only wobble.
      let shake = gait != .stand ? beat % 2 : tick % 40 < 6 || hop > 0 ? tick % 2 : 0
      return standing(.pet, 20, stage: 1, hop: hop, isAsleep: isAsleep).map { hop > 0 ? $0 : $0.moved(shake, 0) } + [rect(shake, 19, 7, 1, leash)]
    }
    if gait == .stand {
      return standing(.pet, tick, stage: stage, hop: hop, isAsleep: isAsleep) + [rect(4, 17 - (hop > 0 ? 2 * (hop % 2) : 0), 1, 3, leash)]
    }
    let isUp = beat % 2 == 1
    if gait == .run { return bird(stage >= 3, flap: isUp ? 1 : 0, legs: isUp ? (1, 2) : (2, 1)).moved(0, isUp ? -1 : 0) + [rect(4, isUp ? 16 : 17, 1, 3, leash)] }
    return bird(stage >= 3, flap: isUp ? 3 : -1, legs: (1, 1)) + [rect(4, 17, 1, 3, leash)]
  }
}
