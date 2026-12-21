import AppKit

enum Mood: String, CaseIterable {
  case idle, asleep, work, cheer, shock, wave, spent, vacuum, yoyo, fish, dance, study, levelup
  // Under the pointer.
  case petted, angry, held, dizzy, walk, eat, round, kick
  // On his way home through the air, and on a window.
  case glide, soar, perch
  // What he builds in each season.
  case snowman, garden, beach, leaves
  // At the edge of the screen, as it is done, as it failed, and worn out.
  case peek, startle, pant
  // With Claude's tools, in the Code tab.
  case search, surf, build, wreck, lab, glow, puff

  /// What the show in the menu goes through.
  static let show: [Mood] = [
    .idle, .asleep, .work, .cheer, .shock, .wave, .spent, .vacuum, .yoyo, .fish, .dance, .study,
  ] + outside
  /// In the order of the seasons.
  static let outside: [Mood] = [.snowman, .garden, .beach, .leaves]
}

/// One flat rectangle, in pixels of a 28 x 22 canvas, y down.
struct Block {
  var x: Int, y: Int, w: Int, h: Int
  var color = Scene.skin

  func moved(_ dx: Int, _ dy: Int) -> Block {
    Block(x: x + dx, y: y + dy, w: w, h: h, color: color)
  }
}

enum Scene {
  static let width = 28, height = 22
  static let skin = 0xd97757, dark = 0x1f1411, blue = 0x7aa7f0
  static let red = 0xf2545b, yellow = 0xffc83d, green = 0x5cc26a

  static let body = Block(x: 6, y: 9, w: 16, h: 10)
  static let legs = [7, 10, 16, 19].map { Block(x: $0, y: 17, w: 2, h: 5) }
  static let splayed =
    [6, 10, 16, 20].map { Block(x: $0, y: 17, w: 2, h: 4) }
    + [5, 9, 17, 21].map { Block(x: $0, y: 21, w: 2, h: 1) }
  static let arms = [Block(x: 4, y: 13, w: 3, h: 3), Block(x: 21, y: 13, w: 3, h: 3)]
  static let armsHigh = [Block(x: 4, y: 8, w: 3, h: 5), Block(x: 21, y: 8, w: 3, h: 5)]

  static func eyes(_ y: Int, _ w: Int, _ h: Int) -> [Block] {
    [w == 3 ? 8 : 9, 17].map { Block(x: $0, y: y, w: w, h: h, color: dark) }
  }
  static let happy = [8, 16].flatMap { x in
    [
      Block(x: x + 1, y: 12, w: 2, h: 1, color: dark),
      Block(x: x, y: 13, w: 1, h: 1, color: dark),
      Block(x: x + 3, y: 13, w: 1, h: 1, color: dark),
    ]
  }
  static let laptop = [
    Block(x: 8, y: 16, w: 12, h: 5, color: 0x8e9bb3),
    Block(x: 13, y: 17, w: 2, h: 2, color: 0xf6e6d8),
    Block(x: 8, y: 20, w: 12, h: 1, color: 0x5d6a84),
    Block(x: 3, y: 21, w: 22, h: 1, color: 0x8e9bb3),
  ]
  static let confetti = [
    (2, 5, yellow), (6, 2, red), (10, 0, blue), (18, 1, green),
    (22, 3, yellow), (26, 6, red), (1, 12, blue), (26, 14, green),
  ].map { Block(x: $0.0, y: $0.1, w: 1, h: 1, color: $0.2) }

  static func letterZ(_ x: Int, _ y: Int, _ size: Int) -> [Block] {
    [Block(x: x, y: y, w: size, h: 1, color: blue)]
      + (0..<size - 2).map {
        Block(x: x + size - 2 - $0, y: y + 1 + $0, w: 1, h: 1, color: blue)
      }
      + [Block(x: x, y: y + size - 1, w: size, h: 1, color: blue)]
  }

  static let grey = 0x8e9bb3, slate = 0x5d6a84
  static let battery = [
    Block(x: 9, y: 2, w: 9, h: 5, color: grey),
    Block(x: 18, y: 3, w: 1, h: 3, color: grey),
    Block(x: 10, y: 3, w: 7, h: 3, color: dark),
  ]
  static let tired = [8, 16].flatMap { x in
    [
      Block(x: x, y: 15, w: 4, h: 1, color: dark),
      Block(x: x + 1, y: 16, w: 2, h: 1, color: dark),
    ]
  }
  static let cleaner = [
    Block(x: 9, y: 11, w: 2, h: 3, color: slate),
    Block(x: 7, y: 12, w: 3, h: 3, color: red),
    Block(x: 6, y: 14, w: 3, h: 3, color: red),
    Block(x: 5, y: 16, w: 3, h: 2, color: red),
    Block(x: 4, y: 18, w: 3, h: 2, color: slate),
    Block(x: 1, y: 20, w: 8, h: 2, color: grey),
  ]
  /// Lines of the chat, each from its own place down into the nozzle.
  static let lines = [(0, 0, blue), (7, 0, yellow), (0, 5, green), (4, 3, red)]

  /// Back to front. Tick 0 is also the still picture under reduced motion.
  /// `beat` counts from the first bite; `isLeft` has him walk to the left.
  static func blocks(_ mood: Mood, _ tick: Int, beat: Int = 0, isLeft: Bool = false) -> [Block] {
    switch mood {
    case .idle:
      let face = tick % 30 == 29 ? eyes(14, 3, 1) : eyes(12, 2, 3)
      return legs + ([body] + arms + face).map { $0.moved(0, tick / 10 % 2) }
    case .asleep:
      let breath = tick / 12 % 2, rise = tick / 5 % 4
      return [Block(x: 6, y: 12 + breath, w: 16, h: 10 - breath)]
        + (arms + eyes(14, 3, 1)).map { $0.moved(0, 3) }
        + letterZ(20, 8 - min(rise, 1), 3)
        + (rise == 3 ? [] : letterZ(23, 2 - min(rise, 1), 4))
    case .work:
      let tap = tick % 2
      return legs + [body] + eyes(12, 2, 3).map { $0.moved(tick / 8 % 2, 0) } + laptop
        + [Block(x: 4, y: 17 - tap, w: 3, h: 3), Block(x: 21, y: 16 + tap, w: 3, h: 3)]
    case .cheer:
      let bits = confetti.enumerated().map { $1.moved(0, (tick + $0 * 2) % 7) }
      let jump = [0, 2, 3, 1][tick % 4]
      return bits + (legs + [body] + armsHigh + happy).map { $0.moved(0, -jump) }
    case .shock:
      let alarm =
        tick % 6 < 4
        ? [
          Block(x: 25, y: 1, w: 2, h: 3, color: red),
          Block(x: 25, y: 5, w: 2, h: 1, color: red),
        ] : []
      return (splayed + [body] + armsHigh + eyes(11, 3, 5)).map { $0.moved(tick % 2, 0) } + alarm
    case .wave:
      let arm =
        tick / 2 % 2 == 0
        ? Block(x: 21, y: 7, w: 3, h: 6) : Block(x: 21, y: 11, w: 5, h: 2)
      return legs + [body, Block(x: 4, y: 13, w: 3, h: 3), arm] + eyes(12, 2, 3)
    case .peek:
      // He waves with the arm that is on the screen, and blinks now and then.
      let arm = tick / 2 % 2 == 0 ? Block(x: 4, y: 7, w: 3, h: 6) : Block(x: 2, y: 11, w: 5, h: 2)
      return legs + [body, arm, arms[1]] + (tick % 20 == 17 ? eyes(13, 2, 1) : eyes(12, 2, 3))
    case .startle:
      let up = tick / 2 % 2
      return legs + [body, Block(x: 4, y: 7 + up, w: 3, h: 6), armsHigh[1]] + eyes(11, 3, 5)
    case .pant:
      let arm = tick / 2 % 2 == 0 ? Block(x: 4, y: 7, w: 3, h: 6) : Block(x: 2, y: 11, w: 5, h: 2)
      return legs + [body, arm, arms[1]] + tired.map { $0.moved(0, -2) }
        + [Block(x: 8, y: 9 + tick / 2 % 3, w: 1, h: 2, color: blue)]
    case .spent:
      // He shakes his head for a while, then only breathes.
      let beat = tick % 28
      let turn = beat < 16 ? [-1, -2, -1, 0, 1, 2, 1, 0][beat % 8] : 0
      let sag = beat >= 16 && beat / 4 % 2 == 1 ? 1 : 0
      let low = tick / 4 % 2 == 0 ? [Block(x: 10, y: 3, w: 1, h: 3, color: red)] : []
      let drop = Block(x: 25, y: 10 + tick / 2 % 6, w: 1, h: 2, color: blue)
      return battery + low + legs.map { Block(x: $0.x, y: 18, w: 2, h: 4) }
        + [
          Block(x: 6, y: 12 + sag, w: 16, h: 8 - sag).moved(turn, 0),
          Block(x: 4, y: 16 + sag, w: 3, h: 5 - sag).moved(turn, 0),
          Block(x: 21, y: 16 + sag, w: 3, h: 5 - sag).moved(turn, 0), drop,
        ] + tired.map { $0.moved(turn * 3 / 2, sag) }
    case .vacuum:
      // The lines shrink on their way in, and each one swells him a little.
      let push = tick / 2 % 2, gulp = tick % 4 == 3 ? 1 : 0
      let bits = lines.enumerated().map { i, line -> Block in
        let way = (tick + i * 4) % 16 / 2
        return Block(
          x: line.0 + (2 - line.0) * way / 7, y: line.1 + (19 - line.1) * way / 7,
          w: max(1, 6 - way * 5 / 7), h: 1, color: line.2)
      }
      return bits + cleaner.map { $0.moved(-push, 0) }
        + [13, 16, 21, 24].map { Block(x: $0, y: 17, w: 2, h: 5) }
        + [
          Block(x: 12, y: 9 - gulp, w: 15, h: 10 + gulp), Block(x: 10 - push, y: 12, w: 3 + push, h: 3),
          Block(x: 14, y: 12, w: 2, h: 3, color: dark), Block(x: 21, y: 12, w: 2, h: 3, color: dark),
        ]
    case .levelup: return blocks(.cheer, tick)
    case .search, .surf, .build, .wreck, .lab, .glow, .puff: return working(mood, tick)
    case .snowman, .garden, .beach, .leaves: return outside(mood, tick)
    default: return moving(mood, tick, beat, isLeft)
    }
  }
}
