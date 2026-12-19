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
