import Foundation

func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Int = Scene.skin) -> Block {
  Block(x: x, y: y, w: w, h: h, color: color)
}

extension Array where Element == Block {
  func moved(_ dx: Int, _ dy: Int) -> [Block] { map { $0.moved(dx, dy) } }
}

/// What he does under the pointer, as he plays and while he waits.
extension Scene {
  static let white = 0xffffff, orange = 0xf28c28, wood = 0x9a6232, glass = 0xcfe6ff
  static let smoke = 0x8b8781, pink = 0xff9ecb, crumb = 0x5a2a1c, navy = 0x4f7fd0

  static func heart(_ x: Int, _ y: Int) -> [Block] {
    [
      rect(x, y, 2, 1, red), rect(x + 3, y, 2, 1, red), rect(x, y + 1, 5, 1, red),
      rect(x + 1, y + 2, 3, 1, red), rect(x + 2, y + 3, 1, 1, red),
    ]
  }
  static let frown = [
    rect(8, 11, 2, 1, dark), rect(10, 12, 2, 1, dark), rect(9, 13, 2, 2, dark),
    rect(18, 11, 2, 1, dark), rect(16, 12, 2, 1, dark), rect(17, 13, 2, 2, dark),
  ]
  static let fume = [
    rect(21, 3, 2, 1, red), rect(22, 1, 1, 2, red), rect(24, 3, 2, 1, red), rect(24, 1, 1, 2, red),
    rect(21, 5, 2, 1, red), rect(22, 6, 1, 2, red), rect(24, 5, 2, 1, red), rect(24, 6, 1, 2, red),
  ]
  static let crossed = [8, 17].flatMap { x in
    [
      rect(x, 13, 1, 1, dark), rect(x + 2, 13, 1, 1, dark), rect(x + 1, 14, 1, 1, dark),
      rect(x, 15, 1, 1, dark), rect(x + 2, 15, 1, 1, dark),
    ]
  }
  static func cookie(_ x: Int, _ y: Int, _ w: Int = 6) -> [Block] {
    [
      rect(x + 1, y, max(1, w - 2), 1, 0xd9a05b), rect(x, y + 1, w, 3, 0xd9a05b),
      rect(x + 1, y + 4, max(1, w - 2), 1, 0xc98a4b), rect(x + 1, y + 1, 1, 1, crumb),
    ]
      + (w > 3 ? [rect(x + 3, y + 2, 1, 1, crumb)] : [])
      + (w > 4 ? [rect(x + 4, y + 1, 1, 1, crumb), rect(x + 2, y + 3, 1, 1, crumb)] : [])
  }

  /// The parachute over him: what is below zero is above his own canvas.
  static func chute(_ tick: Int) -> [Block] {
    let sway = [0, 0, 1, 1, 0, 0, -1, -1][tick / 2 % 8]
    let rows: [(Int, Int, Int)] = [(9, -14, 10), (6, -13, 16), (4, -12, 20), (3, -11, 22), (2, -10, 24), (2, -9, 24)]
    let cloth = rows.flatMap { x, y, w in
      (0..<w).map { rect(x + $0 + sway, y, 1, 1, (x + $0) / 4 % 2 == 0 ? red : white) }
    }
    // Two lines from its ends to his hands.
    return cloth + (0..<16).flatMap { i -> [Block] in
      let part = i * 3 / 16, lean = sway * (15 - i) / 15
      return [rect(2 + part + lean, i - 8, 1, 1, grey), rect(25 - part + lean, i - 8, 1, 1, grey)]
    }
  }

  /// Beating at his sides, wherever this pose has them.
  static func wings(_ him: [Block], _ tick: Int) -> [Block] {
    guard let body = him.first(where: { $0.color == skin && $0.w >= 14 && $0.h >= 8 }) else { return [] }
    // Each row: how far from the top of his body, from his side, and how wide.
    let up = [(-3, 4, 2), (-2, 2, 4), (-1, 1, 5), (0, 0, 6), (1, 0, 5), (2, 0, 4), (3, 0, 2)]
    let down = [(1, 0, 3), (2, 0, 5), (3, 0, 6), (4, 0, 6), (5, 1, 5), (6, 2, 4), (7, 4, 2)]
    return (tick / 2 % 2 == 0 ? up : down).flatMap { y, from, w -> [Block] in
      let left = body.x - from - w, right = body.x + body.w + from, y = body.y + y
      // Blue enough to be seen on a light page as well.
      return [rect(left, y, w, 1, 0xa9cbf5), rect(right, y, w, 1, 0xa9cbf5), rect(left + 1, y, w - 2, 1, 0xe4f0ff), rect(right + 1, y, w - 2, 1, 0xe4f0ff)]
    }
  }

  /// Two tanks at his sides, and the fire under them.
  static func jetpack(_ him: [Block], _ tick: Int) -> [Block] {
    guard let body = him.first(where: { $0.color == skin && $0.w >= 14 && $0.h >= 8 }) else { return [] }
    // No longer than his own canvas goes down.
    let long = [3, 4, 3, 2][tick % 4]
    return [body.x - 4, body.x + body.w].flatMap { x in
      [
        rect(x, body.y - 1, 4, 9, grey), rect(x, body.y - 1, 1, 9, slate), rect(x, body.y - 2, 4, 1, red), rect(x + 1, body.y - 3, 2, 1, red),
        rect(x + 1, body.y + 8, 2, 1, slate), rect(x, body.y + 9, 4, long - 1, orange), rect(x + 1, body.y + 9, 2, long, yellow),
      ]
    }
  }

  /// He begins at tick `built`; before that, and in the still picture, it is done.
  static let built = 40
  /// What he builds beside him: a snowman, a flower, a sand castle, a heap of leaves.
  static func outside(_ mood: Mood, _ tick: Int) -> [Block] {
    let t = tick % 160, isDone = t < built, way = isDone ? 120 : t - built, tap = way / 3 % 2
    let him = isDone
      ? (legs + [body] + armsHigh + happy).moved(-5, mood == .beach ? 0 : -[0, 1, 2, 1][t % 4])
      : (legs + [body, rect(4, 13, 3, 3), rect(21, 12 + tap, 3, 3)] + eyes(12, 2, 3).moved(1, 0)).moved(-5, 0)
    /// Grows from the ground up to `h` within 20 ticks, all sizes around its middle.
    func grown(_ from: Int, _ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Int) -> [Block] {
      guard way >= from else { return [] }
      let part = min(20, way - from + 5), wide = max(1, w * part / 20), high = max(1, h * part / 20)
      return [rect(x + (w - wide) / 2, y + h - high, wide, high, color)]
    }
    func shown(_ from: Int, _ blocks: [Block]) -> [Block] { way >= from ? blocks : [] }
    switch mood {
    case .snowman:
      // Not `dark`, or a costume takes them for his own eyes.
      let snow = 0xe4eefb, shade = 0xb9d2ee, coal = 0x2b2622
      return him + grown(0, 18, 16, 10, 6, snow) + grown(30, 19, 11, 8, 5, snow) + grown(60, 20, 7, 6, 4, snow)
        + shown(20, [rect(18, 21, 10, 1, shade), rect(27, 17, 1, 4, shade)]) + shown(50, [rect(19, 15, 8, 1, shade), rect(26, 12, 1, 3, shade)])
        + shown(80, [rect(20, 10, 6, 1, red), rect(24, 11, 2, 3, red)])
        + shown(88, [rect(21, 8, 1, 1, coal), rect(24, 8, 1, 1, coal), rect(22, 13, 1, 1, coal), rect(22, 17, 1, 1, coal), rect(22, 19, 1, 1, coal)])
        + shown(96, [rect(22, 9, 3, 1, orange)]) + shown(106, [rect(19, 6, 8, 1, slate), rect(20, 3, 6, 3, slate), rect(20, 5, 6, 1, red)])
    case .garden:
      let high = min(10, way / 8)
      let can = way >= 95 ? [] : [
        rect(17, 9 + tap, 4, 4, blue), rect(18, 8 + tap, 2, 1, navy), rect(21, 9 + tap, 2, 1, blue),
        rect(23, 11 + way % 4 * 2, 1, 1, blue), rect(22, 12 + (way + 2) % 4 * 2, 1, 1, blue),
      ]
      return him + [rect(19, 20, 9, 2, 0x7a4a2b), rect(20, 19, 7, 1, 0x7a4a2b)] + (high > 0 ? [rect(23, 19 - high, 1, high, green)] : [])
        + shown(45, [rect(24, 16, 3, 1, green), rect(25, 15, 2, 1, green)]) + shown(65, [rect(20, 14, 3, 1, green), rect(20, 13, 2, 1, green)])
        + shown(85, [rect(22, 7, 3, 3, pink)])
        + shown(105, [rect(22, 5, 3, 7, pink), rect(20, 7, 7, 3, pink), rect(21, 6, 5, 5, pink), rect(22, 7, 3, 3, yellow)]) + can
    case .beach:
      let sand = 0xedc97c, shade = 0xc99a4e
      return [rect(-3, 21, 31, 1, sand)] + him + grown(0, 18, 17, 10, 4, sand) + grown(30, 18, 13, 3, 4, sand) + grown(45, 25, 13, 3, 4, sand)
        + grown(60, 21, 12, 4, 5, sand)
        + shown(80, [18, 20, 25, 27].map { rect($0, 12, 1, 1, sand) } + [21, 24].map { rect($0, 11, 1, 1, sand) })
        + shown(90, [rect(22, 18, 2, 3, shade), rect(19, 14, 1, 2, shade), rect(26, 14, 1, 2, shade), rect(18, 17, 10, 1, shade)])
        + shown(106, [rect(22, 7, 1, 5, wood), rect(23, 7, 3, 2, red)])
        + (isDone ? [] : [rect(17, 13 + tap, 1, 5, wood), rect(16, 17 + tap, 3, 3, red)])
    default:
      let colors = [orange, 0xc4553d, 0xb5833a], high = min(7, way / 15)
      let heap = (0..<high).flatMap { r in (0..<(10 - r)).map { rect(18 + r / 2 + $0, 21 - r, 1, 1, colors[($0 * 5 + r * 7) / 2 % 3]) } }
      let rake = isDone ? [] : [rect(17, 11 + tap, 1, 9, wood), rect(16, 20, 4, 1, slate), rect(16, 21, 1, 1, slate), rect(19, 21, 1, 1, slate)]
      let flung = isDone ? (0..<5).map { rect(18 + $0 * 2, 11 - (t + $0 * 3) % 8, 2, 1, colors[$0 % 3]) } : []
      return him + heap + rake + flung
    }
  }

  static func moving(_ mood: Mood, _ tick: Int, _ beat: Int, _ isLeft: Bool) -> [Block] {
    let open = eyes(12, 2, 3)
    switch mood {
    case .petted:
      // He leans into the hand, and hearts rise from him in turn.
      let lean = tick / 3 % 2
      let hearts = [6, 13, 21].enumerated().flatMap { i, x -> [Block] in
        let way = (tick + i * 3) % 9
        return way > 5 ? [] : heart(x + way % 2, 5 - way)
      }
      return legs + ([body] + arms + happy).moved(0, lean)
        + [rect(7, 15 + lean, 1, 1, red), rect(20, 15 + lean, 1, 1, red)] + hearts
    case .angry:
      return legs + ([body] + arms + frown).moved([-1, 0, 1, 0][tick % 4], 0) + (tick % 6 < 4 ? fume : [])
    case .held:
      // Hangs by the pointer and kicks.
      return legs.enumerated().map { rect($1.x, 17, 2, 3 + ($0 + tick) % 2 * 2) }
        + [body] + armsHigh + eyes(11, 3, 5)
    case .glide:
      // Both hands at the lines, his legs swing behind.
      let sway = [0, 0, 1, 1, 0, 0, -1, -1][tick / 2 % 8]
      return legs.map { rect($0.x + sway, 18, 2, 3) } + [body] + armsHigh + happy
    case .soar:
      // Arms out, his legs together behind him.
      let bob = tick / 3 % 2
      return [8, 10, 16, 18].map { rect($0, 18, 2, 3 + bob) } + [body] + arms.moved(0, -2) + happy
    case .perch:
      // Sits with his legs over the edge and swings them in turn.
      let swing = tick / 3 % 2
      return [body] + arms.moved(0, 3) + (tick % 30 > 26 ? eyes(14, 3, 1) : eyes(12, 2, 3).moved(tick / 12 % 3 - 1, 0))
        + legs.enumerated().map { rect($1.x, 18, 2, $0 % 2 == swing ? 4 : 3) }
    case .dizzy:
      let stars = (0..<3).map { i -> Block in
        let way = (tick + i * 4) % 12
        return rect(way < 6 ? 5 + way * 3 : 5 + (12 - way) * 3, way < 6 ? 7 : 4, 2, 2, i == 1 ? blue : yellow)
      }
      return splayed + [rect(6, 11, 16, 8)] + arms.moved(0, 3) + crossed + stars
    case .walk:
      let hop = tick % 2
      return legs.enumerated().map { rect($1.x + ($0 + tick) % 2, 17, 2, 5 - ($0 + tick) % 2) }
        + ([body] + arms).moved(0, -hop) + open.moved(isLeft ? -1 : 1, -hop)
    case .kick:
      return [rect(3, 16, 2, 4)] + legs.dropFirst() + ([body] + arms + open).moved(1, 0)
    case .eat:
      // Four bites, then he licks his lips.
      let bite = min(4, beat / 2)
      return legs + [body] + happy.moved(0, -1) + [rect(12, 16, 4, 1 + beat % 2, crumb)]
        + (bite < 4 ? cookie(12 + bite, 14, 6 - bite) : []) + [rect(7, 15, 4, 3), rect(17, 15, 4, 3)]
        + (beat % 3 == 0 ? [] : [rect(9 + beat % 4 * 3, 19, 1, 1, 0xc98a4b)])
    case .round:
      // Far too many. He sways, and hiccups.
      let sway = [0, 1, 0, -1][tick / 3 % 4], hick = tick % 14 == 0 ? 1 : 0
      return [rect(9, 20, 2, 2), rect(17, 20, 2, 2)]
        + [rect(3 + sway, 5 - hick, 22, 16 + hick), rect(1 + sway, 12, 3, 3), rect(24 + sway, 12, 3, 3)]
        + [rect(8, 10, 3, 1, dark), rect(17, 10, 3, 1, dark)].moved(sway, -hick)
        + [rect(12 + sway, 14, 4, 1, crumb)]
    case .yoyo:
      let long = [0, 2, 4, 6, 7, 6, 4, 2][tick % 8]
      return legs + [body, rect(4, 13, 3, 3), rect(21, 10, 4, 3)] + open.moved(1, long > 4 ? 1 : 0)
        + [
          rect(24, 13, 1, long, white), rect(23, 12 + long, 4, 3, red), rect(24, 13 + long, 2, 1, yellow),
        ]
    case .fish:
      let way = tick % 60, hasBite = way >= 44
      let dip = way >= 38 && way < 44 ? way % 2 : 0, up = hasBite ? min(way - 43, 6) : 0
      return (legs + [body, rect(4, 13, 3, 3)] + (hasBite ? happy : open)).moved(-5, 0)
        + [
          rect(16, 12, 3, 3), rect(18, 10, 2, 2, wood), rect(20, 8, 2, 2, wood), rect(22, 6, 2, 2, wood),
          rect(24, 4, 2, 2, wood), rect(25, 6, 1, 12 - up + dip, white),
        ]
        + (hasBite
          ? [
            rect(23, 18 - up, 5, 3, blue), rect(22, 17 - up + tick % 2, 1, 5 - tick % 2 * 2, blue),
            rect(26, 19 - up, 1, 1, white),
          ]
          : [rect(24, 18 + dip, 3, 2, red), rect(24, 20 + dip, 3, 1, white)])
    case .dance:
      let step = tick / 2 % 4, drop = step % 2, onLeft = step < 2
      let notes = (0..<2).flatMap { i -> [Block] in
        let way = (tick + i * 6) % 12, color = i == 0 ? blue : yellow
        let x = (i == 0 ? 2 : 24) + way / 3 % 2, y = 8 - way * 8 / 12
        return [rect(x + 1, y, 1, 4, color), rect(x + 2, y, 1, 2, color), rect(x, y + 3, 2, 2, color)]
      }
      let his =
        [body, onLeft ? rect(3, 7, 3, 5) : rect(3, 15, 3, 3), onLeft ? rect(22, 15, 3, 3) : rect(22, 7, 3, 5)]
        + happy + [
          rect(6, 7, 16, 2, slate), rect(4, 10, 3, 5, red), rect(21, 10, 3, 5, red),
          rect(5, 8, 1, 2, slate), rect(22, 8, 1, 2, slate),
        ]
      return legs.enumerated().map { ($0 < 2) == onLeft && drop == 0 ? rect($1.x, 17, 2, 4) : $1 }
        + his.moved([-1, 0, 1, 0][step], drop) + notes
    case .study:
      // His eyes go along the lines, and now and then he turns the page.
      let turn = tick % 48
      let rims = [7, 15].flatMap { x in
        [
          rect(x, 10, 6, 1, slate), rect(x, 15, 6, 1, slate), rect(x, 11, 1, 4, slate),
          rect(x + 5, 11, 1, 4, slate),
        ]
      }
      let lines = [17, 19].flatMap { [rect(8, $0, 5, 1, grey), rect(15, $0, 5, 1, grey)] }
      return legs + [body] + open.moved(tick / 4 % 2, 0) + rims
        + [
          rect(13, 12, 2, 1, slate), rect(6, 17, 16, 5, navy), rect(7, 16, 7, 5, white),
          rect(14, 16, 7, 5, 0xe6e9f0),
        ] + lines + (turn > 43 ? [rect(20 - (turn - 43) * 3, 14, 3, 6, white)] : [])
        + [rect(4, 17, 3, 3), rect(21, 17, 3, 3)]
    default: return blocks(.idle, tick)
    }
  }
}
