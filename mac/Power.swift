import Foundation

/// What some costumes can do. The rubber ones bounce
/// off everything after a throw and swing their arms, the comet fires a beam.
/// Knows no window; places are points like in Toy.
struct Power {
  enum Kind { case none, ball, turbo, comet }
  enum Side { case left, right, top, bottom }
  /// So long he bounces, in seconds, and how fast.
  static let lasts = (ball: 5.0, turbo: 6.0), fast = (ball: 1700.0, turbo: 2300.0)
  /// Three throws within so many ticks of 0.15 seconds make him turbo, for so many, and tired after.
  static let throwsIn = 270, turboFor = 134, tiredFor = 24, flash = 8
  static let squashed = 0.18, burst = 0.3, charge = 0.9, beam = 1.0
  /// The room around him his arms and the beam need, in points, and where his right bottom corner is in it.
  static let room = CGSize(width: 440, height: 252), corner = CGPoint(x: 84, y: 96)
  static let reach = 120.0

  struct Arm { var x = 0.0, y = 0.0, vx = 0.0, vy = 0.0 }

  /// By his costume.
  var worn = Kind.none
  private(set) var left = 0.0
  private(set) var hit: (side: Side, ago: Double)?
  private(set) var blast: Double?
  private(set) var arms: [Arm]?
  private var thrown: [Int] = [], turboFrom: Int?

  static func kind(of id: String) -> Kind { ["flummi": .ball, "turboflummi": .turbo, "komet": .comet][id] ?? .none }

  func isTurbo(_ tick: Int) -> Bool { worn == .ball && turboFrom.map { tick - $0 < Power.turboFor } == true }
  func isTired(_ tick: Int) -> Bool { worn == .ball && turboFrom.map { tick - $0 >= Power.turboFor && tick - $0 < Power.turboFor + Power.tiredFor } == true }
  func kind(_ tick: Int) -> Kind { isTurbo(tick) ? .turbo : worn }
  /// What he looks like instead of his costume; he flickers as he changes.
  func disguise(_ tick: Int) -> String? {
    guard isTurbo(tick), let turboFrom, tick - turboFrom >= Power.flash || (tick - turboFrom) % 2 == 0 else { return nil }
    return "turboflummi"
  }
  var isRubber: Bool { worn == .ball || worn == .turbo }
  var isBouncing: Bool { left > 0 }
  var isBusy: Bool { isBouncing || blast != nil || arms != nil || hit != nil }

  mutating func stop() { (left, hit, blast, arms) = (0, nil, nil, nil) }

  mutating func throwOff(_ tick: Int) {
    guard isRubber else { return }
    thrown = thrown.filter { tick - $0 < Power.throwsIn } + [tick]
    if worn == .ball && thrown.count >= 3 && !isTurbo(tick) { (turboFrom, thrown) = (tick, []) }
    left = kind(tick) == .turbo ? Power.lasts.turbo : Power.lasts.ball
  }
  mutating func fire() { if worn == .comet && blast == nil { blast = 0 } }
  mutating func bump(_ side: Side) { hit = (side, 0) }
  func speed(_ tick: Int) -> Double { kind(tick) == .turbo ? Power.fast.turbo : Power.fast.ball }

  /// Where an arm begins, and where its hand hangs as he is still. 0 is the left one on the screen.
  static func shoulder(_ n: Int, _ dx: Double, _ dy: Double) -> CGPoint { CGPoint(x: dx + (n == 0 ? 86 : 26), y: dy + 30) }
  static func rest(_ n: Int, _ dx: Double, _ dy: Double) -> CGPoint { CGPoint(x: dx + (n == 0 ? 106 : 6), y: dy + 18) }

  /// `isLoose` as he is in the hand or in the air: then his arms fly after him.
  mutating func move(_ dt: Double, _ dx: Double, _ dy: Double, isLoose: Bool) {
    left = max(0, left - dt)
    if let one = hit { hit = one.ago + dt < Power.burst ? (one.side, one.ago + dt) : nil }
    if let one = blast { blast = one + dt < Power.charge + Power.beam ? one + dt : nil }
    guard isRubber, isLoose else { return arms = nil }
    var all = arms ?? (0..<2).map { let at = Power.rest($0, dx, dy); return Arm(x: at.x, y: at.y) }
    let steps = max(1, Int((dt * 120).rounded(.up))), part = dt / Double(steps)
    for n in 0..<2 {
      let rest = Power.rest(n, dx, dy), from = Power.shoulder(n, dx, dy)
      for _ in 0..<steps {
        all[n].vx += ((rest.x - all[n].x) * 130 - all[n].vx * 6) * part
        all[n].vy += ((rest.y - all[n].y) * 130 - all[n].vy * 6) * part
        all[n].x += all[n].vx * part
        all[n].y += all[n].vy * part
        // Rubber gives, but not without end.
        let x = all[n].x - from.x, y = all[n].y - from.y, far = (x * x + y * y).squareRoot()
        if far > Power.reach {
          (all[n].x, all[n].y) = (from.x + x * Power.reach / far, from.y + y * Power.reach / far)
          all[n].vx *= 0.9
          all[n].vy *= 0.9
        }
      }
    }
    arms = all
  }

  // MARK: pictures, on the grid twice as fine as the scene's: 2 points each

  /// Pressed flat against what he hit.
  func squash(_ blocks: [Block]) -> [Block] {
    guard let hit, hit.ago < Power.squashed else { return blocks }
    let much = sin(Double.pi * hit.ago / Power.squashed) * 0.4
    let isSide = hit.side == .left || hit.side == .right
    let (wide, tall) = isSide ? (1 - much, 1 + much * 0.3) : (1 + much * 0.4, 1 - much)
    let x = hit.side == .left ? 12.0 : hit.side == .right ? 44 : 28, y = hit.side == .top ? 18.0 : 44
    func across(_ at: Int) -> Int { Int((x + (Double(at) - x) * wide).rounded()) }
    func down(_ at: Int) -> Int { Int((y + (Double(at) - y) * tall).rounded()) }
    return blocks.compactMap { one in
      let at = (across(one.x), down(one.y)), end = (across(one.x + one.w), down(one.y + one.h))
      return end.0 > at.0 && end.1 > at.1 ? Block(x: at.0, y: at.1, w: end.0 - at.0, h: end.1 - at.1, color: one.color) : nil
    }
  }

  /// His own arms are left out while the long ones are there.
  func bare(_ him: [Block]) -> [Block] { arms == nil ? him : him.filter { !($0.color == Scene.skin && $0.w == 3) } }

  /// All that is around him, in a room of 220 by 126.
  func blocks(_ dx: Double, _ dy: Double, _ tick: Int) -> [Block] {
    let isTurbo = kind(tick) == .turbo
    func cell(_ x: Double, _ y: Double) -> (x: Int, y: Int) {
      (Int(((Power.room.width - Power.corner.x - (x - dx)) / 2).rounded(.down)), Int(((Power.room.height - Power.corner.y - (y - dy)) / 2).rounded(.down)))
    }
    var out: [Block] = []
    if let arms {
      let skin = isTurbo ? 0x2a1a6b : 0x25b7b0, edge = isTurbo ? 0xc6ff3d : 0x12716f, fist = isTurbo ? 0xc6ff3d : 0xf0509a, light = isTurbo ? 0xf6ffb8 : 0xffffff
      for (n, arm) in arms.enumerated() {
        // From inside him, so that it holds on to him pressed flat too.
        var from = Power.shoulder(n, dx, dy)
        from.x += n == 0 ? -24 : 24
        var line: [(x: Int, y: Int)] = []
        for i in 0...60 {
          let part = Double(i) / 60, sag = 10 * part * (1 - part)
          let at = cell(from.x + (arm.x - from.x) * part, from.y + (arm.y - from.y) * part - sag)
          if line.last.map({ $0 != at }) ?? true { line.append(at) }
        }
        out += line.map { Block(x: $0.x - 3, y: $0.y - 3, w: 6, h: 6, color: edge) }
        out += line.map { Block(x: $0.x - 2, y: $0.y - 2, w: 4, h: 4, color: skin) }
        let at = cell(arm.x, arm.y)
        out += Power.ball(at.x, at.y, 5, fist) + [Block(x: at.x - 3, y: at.y - 3, w: 2, h: 2, color: light)]
      }
    }
    if let hit, isTurbo {
      // Lightning where he struck.
      let spots: [Side: (Double, Double)] = [.left: (100, 30), .right: (12, 30), .top: (56, 58), .bottom: (56, 0)]
      let at = cell(dx + spots[hit.side]!.0, dy + spots[hit.side]!.1), far = 8 + Int(hit.ago / Power.burst * 26)
      for (n, way) in [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)].enumerated() {
        for step in stride(from: max(4, far - 14), to: far, by: 2) {
          let zig = step / 4 % 2 == 0 ? 2 : -2, slow = way.0 != 0 && way.1 != 0 ? 3 : 4
          out.append(Block(x: at.x + way.0 * step * slow / 4 + (way.0 == 0 ? zig : 0), y: at.y + way.1 * step * slow / 4 + (way.1 == 0 ? zig : 0), w: 3, h: 3, color: n % 2 == 0 ? 0xc6ff3d : 0xff5fd2))
        }
      }
    }
    if let blast { out += Power.comet(blast, cell(dx + 104, dy + 28)) }
    return out
  }

  static func ball(_ x: Int, _ y: Int, _ size: Int, _ color: Int) -> [Block] {
    (-size..<size).map { row in
      let half = Int((Double(size * size) - pow(Double(row) + 0.5, 2)).squareRoot().rounded())
      return Block(x: x - half, y: y + row, w: 2 * half, h: 1, color: color)
    }
  }

  /// First a ball that grows and draws in sparks, then a comet with its tail, off to the left.
  static func comet(_ time: Double, _ at: (x: Int, y: Int)) -> [Block] {
    let pink = 0xe5459b, violet = 0x7a4be0, gold = 0xffd45c, white = 0xffffff
    if time < charge {
      let part = time / charge, size = 2 + Int(part * 7)
      let sparks = (0..<8).map { n -> Block in
        let turn = Double(n) * .pi / 4 + time * 3, far = 26 * (1 - (part * 2 + Double(n) / 8).truncatingRemainder(dividingBy: 1)) + 4
        return Block(x: at.x + Int(cos(turn) * far), y: at.y + Int(sin(turn) * far), w: 2, h: 2, color: n % 2 == 0 ? gold : pink)
      }
      return sparks + ball(at.x, at.y, size + 2, violet) + ball(at.x, at.y, size, pink) + ball(at.x, at.y, max(1, size - 2), gold) + ball(at.x, at.y, max(1, size - 5), white)
    }
    let part = (time - charge) / beam, head = max(14, at.x - Int(min(1, part * 2.5) * 118)), tail = at.x - Int(max(0, part - 0.6) / 0.4 * Double(at.x - head))
    guard tail > head else { return [] }
    var out: [Block] = []
    for (half, color) in [(8, violet), (6, pink), (4, gold), (2, white)] {
      for x in stride(from: head, to: tail, by: 4) {
        // Wide at its head, thin at its end, and it ripples.
        let thick = max(1, half * (tail - x + 30) / (tail - head + 30) + (half > 2 ? (x / 4 + Int(time * 30)) % 3 - 1 : 0))
        out.append(Block(x: x, y: at.y - thick, w: min(4, tail - x), h: 2 * thick, color: color))
      }
    }
    return out + ball(head, at.y, 12, violet) + ball(head, at.y, 10, pink) + ball(head, at.y, 7, gold) + ball(head, at.y, 4, white)
  }
}
