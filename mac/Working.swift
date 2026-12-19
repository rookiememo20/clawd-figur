import Foundation

/// What he does as Claude works with its tools, told by the mod.
extension Scene {
  static let brick = 0xc4553d, soot = 0x3a3633
  static let magnifier = [
    rect(15, 10, 6, 1, slate), rect(15, 15, 6, 1, slate), rect(14, 11, 1, 4, slate), rect(21, 11, 1, 4, slate),
    rect(15, 11, 6, 4, glass), rect(17, 11, 3, 4, 0x2b1d18), rect(17, 11, 1, 1, white), rect(21, 15, 2, 2, wood),
    rect(23, 17, 2, 2, wood),
  ]
  static let helmet = [
    rect(5, 6, 10, 1, yellow), rect(4, 7, 12, 2, yellow), rect(9, 5, 2, 4, 0xe0a91f), rect(2, 9, 16, 1, 0xe0a91f),
  ]
  /// Bottom row first, each brick from the ground up.
  static let bricks = [
    rect(22, 20, 2, 2, brick), rect(25, 20, 2, 2, brick), rect(23, 17, 3, 2, brick),
    rect(22, 14, 2, 2, brick), rect(25, 14, 2, 2, brick), rect(23, 11, 3, 2, brick),
  ]
  static func flask(_ color: Int, _ tick: Int) -> [Block] {
    [
      rect(12, 13, 4, 1, glass), rect(13, 14, 2, 2, glass), rect(12, 16, 4, 1, glass), rect(11, 17, 6, 1, color),
      rect(10, 18, 8, 4, color), rect(11 + tick % 3 * 2, 19, 1, 1, white), rect(15 - tick % 2 * 3, 20, 1, 1, white),
    ]
  }

  static func working(_ mood: Mood, _ tick: Int) -> [Block] {
    let open = eyes(12, 2, 3)
    switch mood {
    case .search:
      // To and fro, with a big eye behind the glass.
      let way = tick / 2 % 12, dx = way < 6 ? way - 3 : 9 - way
      let steps = legs.enumerated().map { rect($1.x, 17, 2, 5 - ($0 + tick % 2) % 2) }
      return (steps + [body, rect(4, 13, 3, 3)] + open + magnifier + [rect(22, 17, 3, 3)]).moved(dx, 0)
    case .surf:
      let rise = [0, 1, 2, 1][tick / 2 % 4]
      let wave = (0..<5).flatMap { i -> [Block] in
        let x = (i * 7 - tick % 8 + 35) % 35 - 4
        return [rect(x, 20, 4, 2, blue), rect(x, 19, 2, 1, white)]
      }
      var him = [8, 11, 15, 18].map { rect($0, 15, 2, 4) }
      him += [rect(6, 7, 16, 9), rect(3, 10 - tick % 2, 4, 3), rect(21, 9 + tick % 2, 4, 3)]
      him += eyes(10, 2, 3) + [rect(3, 18, 22, 2, yellow), rect(5, 19, 18, 1, red)]
      let drops = [rect(26 - tick % 3, 15 - rise, 1, 1, white), rect(25, 12 + tick % 4, 1, 1, glass)]
      return [rect(0, 21, 28, 1, navy)] + wave.filter { $0.x >= 0 && $0.x + $0.w <= width } + him.moved(0, 1 - rise) + drops
    case .build, .wreck:
      // A wall goes up beside him, or comes down.
      let done = tick / 4 % 8, count = mood == .build ? min(done + 1, 6) : max(6 - done, 0)
      let loose = mood == .wreck && count < 6 ? [rect(22 + tick % 4, 12 + tick % 4 * 2, 2, 2, brick)] : []
      let hammer = tick % 4 < 2
        ? [rect(17, 13, 3, 3), rect(19, 12, 3, 1, wood), rect(21, 10, 2, 5, slate)]
        : [rect(17, 9, 3, 4), rect(18, 6, 1, 4, wood), rect(16, 4, 5, 2, slate)]
      let him = (legs + [body, rect(4, 13, 3, 3)] + open).moved(-4, 0)
      return Array(bricks.prefix(count)) + loose + him + helmet + hammer
    case .lab:
      let color = [blue, 0xc77dff, red, orange][tick / 5 % 4]
      let bubbles = (0..<3).map { i -> Block in
        let way = (tick + i * 3) % 9, size = i == 1 ? 2 : 1
        return rect(12 + (i * 2 + way) % 4, 11 - way, size, size, color)
      }
      return legs + [body] + open.moved(0, -2) + [rect(5, 16 + tick % 2, 4, 3), rect(19, 17 - tick % 2, 4, 3)]
        + flask(color, tick) + bubbles
    case .glow:
      let jump = tick % 4 == 1 ? 1 : 0
      let rays = [(1, 8), (3, 3), (13, 1), (23, 3), (26, 8)].enumerated().filter { ($0.offset + tick) % 2 == 0 }
      let him = legs + ([body] + happy.moved(0, -2)).moved(0, -jump) + [rect(5, 16, 4, 3), rect(19, 16, 4, 3)]
      return rays.map { rect($0.element.0, $0.element.1, 2, 2, green) } + him + flask(green, tick)
    case .puff:
      let way = tick % 10, isShut = tick % 8 == 7
      let dirt = [7, 11, 14, 18].enumerated().map { rect($1, 8 - $0 % 2, 2, 2, soot) } + [
        rect(6, 9, 16, 1, soot), rect(6, 10, 4, 2, soot), rect(18, 15, 4, 3, soot), rect(7, 16, 3, 2, soot), rect(13, 13, 2, 2, soot),
      ]
      let look = isShut
        ? eyes(14, 3, 1)
        : eyes(11, 3, 5).map { rect($0.x, $0.y, $0.w, $0.h, white) } + [rect(9, 13, 1, 2, dark), rect(18, 13, 1, 2, dark)]
      return splayed + [body, rect(4, 14, 3, 3), rect(21, 14, 3, 3)] + dirt + look + [
        rect(6 - way % 3, 5 - way / 3, 5, 4, smoke), rect(12, 3 - way / 4, 6, 5, 0xa5a19b),
        rect(18 + way % 3, 5 - way / 3, 4, 4, smoke),
      ]
    default: return blocks(.idle, tick)
    }
  }
}
