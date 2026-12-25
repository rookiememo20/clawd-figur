import Foundation

enum Season: String, CaseIterable { case winter, spring, summer, autumn }
enum Part { case morning, day, night }
/// What stands on the ground beside him.
enum Thing { case pet, paper, gift, pumpkin }

/// What is in his present of the day.
enum Accessory: Int, CaseIterable {
  case partyHat, sunglasses, scarf, bow, moustache, flower, propellerCap, monocle

  var isOnHead: Bool { [.partyHat, .bow, .flower, .propellerCap].contains(self) }
  var isLow: Bool { self == .scarf || self == .moustache }
  var title: String {
    switch self {
    case .partyHat: return local("a party hat", "ein Partyhut")
    case .sunglasses: return local("sunglasses", "eine Sonnenbrille")
    case .scarf: return local("a scarf", "ein Schal")
    case .bow: return local("a bow", "eine Schleife")
    case .moustache: return local("a moustache", "ein Schnurrbart")
    case .flower: return local("a flower", "eine Blume")
    case .propellerCap: return local("a propeller cap", "eine Propellermütze")
    case .monocle: return local("a monocle", "ein Monokel")
    }
  }
}

/// What the time of day, his streak and his level add to him.
struct Extras {
  var part = Part.day
  var hasFlame = false, hasCrown = false
  var level = 1
  /// 1 an egg, 2 a chick, 3 a bird; 0 none yet.
  var pet = 0
  var hasGift = false, hasPumpkin = false
  /// Something to click: a file that was made, or the next task.
  var hasPaper = false
  /// Music plays on this Mac.
  var hasMusic = false
  var accessory: Accessory?
  /// Hat, present, crown and nightcap are off.
  var isBare = false
  var season: Season?
  /// Left of the focus time, 0 outside it.
  var minutes = 0

  /// There is room for three.
  var yard: [Thing] { Array(((pet > 0 ? [.pet] : []) + (hasPaper ? [.paper] : []) + (hasGift ? [.gift] : []) + (hasPumpkin ? [.pumpkin] : [])).prefix(3)) }
}

extension Scene {
  private static func wearing(_ one: Accessory, _ t: Int) -> [Block] {
    let brown = 0x3b2416
    switch one {
    case .partyHat:
      return [
        rect(10, t - 1, 8, 1, yellow), rect(11, t - 3, 6, 2, red), rect(12, t - 5, 4, 2, blue),
        rect(13, t - 7, 2, 2, yellow),
      ]
    case .sunglasses:
      return [
        rect(6, t + 2, 16, 1, dark), rect(7, t + 3, 6, 3, dark), rect(15, t + 3, 6, 3, dark),
        rect(8, t + 3, 2, 1, 0x6f7c96), rect(16, t + 3, 2, 1, 0x6f7c96),
      ]
    case .scarf:
      return [rect(5, t + 7, 18, 2, green)] + [7, 11, 15, 19].map { rect($0, t + 7, 2, 2, 0x3f9950) }
        + [rect(8, t + 9, 3, 3, green), rect(8, t + 11, 3, 1, white)]
    case .bow:
      return [rect(7, t - 3, 3, 4, red), rect(12, t - 3, 3, 4, red), rect(10, t - 2, 2, 2, 0xb83a41)]
    case .moustache:
      return [rect(10, t + 7, 8, 2, brown), rect(8, t + 6, 2, 2, brown), rect(18, t + 6, 2, 2, brown)]
    case .flower:
      return [
        rect(17, t - 4, 2, 6, pink), rect(15, t - 2, 6, 2, pink), rect(17, t - 2, 2, 2, yellow),
        rect(21, t, 2, 1, green),
      ]
    case .propellerCap:
      return [
        rect(7, t - 2, 14, 2, blue), rect(9, t - 4, 10, 2, red), rect(13, t - 4, 2, 4, yellow),
        rect(4, t - 1, 4, 1, navy), rect(13, t - 6, 2, 2, slate),
      ]
    case .monocle:
      return [
        rect(16, t + 2, 4, 1, yellow), rect(16, t + 6, 4, 1, yellow), rect(15, t + 3, 1, 3, yellow),
        rect(20, t + 3, 1, 3, yellow), rect(20, t + 7, 1, 2, yellow),
      ]
    }
  }

  /// Headphones on his head, wherever this pose has it.
  static func headphones(_ him: [Block]) -> [Block] {
    guard let body = him.first(where: { $0.color == skin && $0.w >= 14 && $0.h >= 8 }) else { return [] }
    let (x, y, w) = (body.x, body.y, body.w)
    return [
      rect(x, y - 2, w, 2, slate), rect(x - 1, y - 1, 1, 2, slate), rect(x + w, y - 1, 1, 2, slate),
      rect(x - 2, y + 1, 3, 5, red), rect(x + w - 1, y + 1, 3, 5, red),
    ]
  }

  /// Where the top of his head is, for what he wears on it; none in a pose that hides it.
  private static func head(_ mood: Mood, _ tick: Int) -> Int? {
    switch mood {
    case .idle: return 9 + tick / 10 % 2
    case .asleep: return 12 + tick / 12 % 2
    case .work, .study: return 9
    case .petted: return 9 + tick / 3 % 2
    default: return nil
    }
  }

  /// Time of day, streak and level, drawn over him whatever he wears.
  static func adorn(_ mood: Mood, _ tick: Int, _ extras: Extras) -> [Block] {
    var out: [Block] = []
    let isResting = mood == .idle || mood == .asleep
    let isNight = extras.part == .night && isResting
    if let top = head(mood, tick) {
      if isNight {
        if !extras.isBare { out += [
          rect(8, top - 1, 12, 2, white), rect(8, top - 3, 10, 2, navy), rect(6, top - 4, 8, 2, navy),
          rect(4, top - 3, 3, 2, navy), rect(2, top - 2, 3, 3, white),
        ] }
        let yawn = tick % 60
        if mood == .idle && yawn >= 48 { out.append(rect(13, top + 6, 2, yawn % 12 < 3 ? 1 : 3, crumb)) }
      } else if !extras.isBare && extras.hasCrown && extras.accessory?.isOnHead != true {
        out += [10, 13, 16].map { rect($0, top - 4, 2, 2, yellow) }
        out += [rect(10, top - 2, 8, 2, yellow), rect(13, top - 2, 2, 1, red)]
      }
      if !extras.isBare, let worn = extras.accessory {
        let isHidden =
          (isNight && worn.isOnHead) || ((mood == .work || mood == .study) && worn.isLow)
          || (mood == .study && (worn == .sunglasses || worn == .monocle))
        if !isHidden { out += wearing(worn, top) }
      }
    }
    if extras.part == .morning && mood == .idle {
      let puff = tick / 3 % 3
      out += [
        rect(23, 13, 4, 5, white), rect(27, 14, 1, 2, white), rect(23, 13, 4, 1, 0x6b4423),
        rect(24 + puff % 2, 11 - puff, 1, 1, smoke), rect(25 - puff % 2, 9 - puff, 1, 1, smoke),
      ]
    }
    if extras.hasFlame && isResting {
      let lick = tick % 2
      out += [
        rect(0, 18, 4, 4, orange), rect(1 + lick, 15 + lick, 2, 3, orange), rect(1, 19, 2, 3, yellow),
        rect(1 + lick, 18, 1, 1, yellow),
      ]
    }
    if mood == .beach { out += [rect(1, 11, 16, 1, dark), rect(2, 12, 6, 3, dark), rect(10, 12, 6, 3, dark), rect(3, 12, 2, 1, 0x6f7c96), rect(11, 12, 2, 1, 0x6f7c96)] }
    if mood == .levelup { out += written("LV\(extras.level)", yellow) }
    if extras.minutes > 0 && (mood == .study || mood == .work) { out += written(String(extras.minutes), white) }
    return out
  }

  /// The season around him, drawn behind him.
  static func weather(_ mood: Mood, _ tick: Int, _ season: Season?) -> [Block] {
    guard let season, mood == .idle || mood == .asleep || Mood.outside.contains(mood) else { return [] }
    if season == .summer {
      guard mood != .asleep else { return [] }
      return [rect(22, 1, 4, 4, yellow)]
        + (tick / 4 % 2 == 0
          ? [rect(23, 0, 2, 6, yellow), rect(21, 2, 6, 2, yellow)]
          : [(21, 0), (26, 0), (21, 5), (26, 5)].map { rect($0.0, $0.1, 1, 1, yellow) })
    }
    let isSnow = season == .winter
    let colors = isSnow ? [white, glass] : season == .spring ? [pink, 0xffd1e6] : [orange, 0xc4553d, 0xb5833a]
    let falling = [1, 6, 11, 17, 22, 26].dropFirst(isSnow ? 0 : 1).enumerated().map { i, x -> Block in
      let way = (tick / 2 + i * 9) % 24
      return rect(min(26, x + way / 3 % 2), min(21, way), isSnow ? 1 : 2, 1, colors[i % colors.count])
    }
    return falling + (isSnow ? [rect(1, 21, 4, 1, white), rect(23, 21, 4, 1, white)] : [])
  }

  /// One thing beside him, on a ground of 8 by 22. `hop` is the joy it has left.
  static func standing(_ thing: Thing, _ tick: Int, stage: Int, hop: Int, isAsleep: Bool) -> [Block] {
    switch thing {
    case .gift:
      let t = tick % 24
      return [
        rect(0, 17, 7, 5, red), rect(0, 16, 7, 2, 0xff7a80), rect(3, 16, 1, 6, yellow),
        rect(1, 14, 2, 2, yellow), rect(4, 14, 2, 2, yellow),
      ].moved(t < 6 ? t % 2 : 0, t < 6 && t % 3 == 1 ? -1 : 0)
    case .paper:
      return [
        rect(0, 12, 7, 10, white), rect(5, 12, 2, 2, smoke), rect(1, 15, 5, 1, blue), rect(1, 17, 5, 1, slate), rect(1, 19, 3, 1, slate),
      ].moved(0, tick / 6 % 2 == 0 ? 0 : -1)
    case .pumpkin:
      let glow = tick % 9 == 4 ? 0xffe89a : yellow
      return [
        rect(1, 16, 6, 6, orange), rect(0, 17, 8, 4, orange), rect(3, 14, 2, 2, green), rect(2, 17, 1, 2, glow),
        rect(5, 17, 1, 2, glow), rect(2, 20, 4, 1, glow), rect(3, 19, 1, 1, glow),
      ]
    case .pet:
      let joy = hop > 0 ? heart(1, 6 + hop % 3) : []
      if stage == 1 {
        let t = tick % 40
        return joy
          + [
            rect(2, 15, 3, 1, 0xfff3d6), rect(1, 16, 5, 5, 0xfff3d6), rect(0, 18, 7, 3, 0xfff3d6),
            rect(1, 21, 5, 1, 0xe0cfa6), rect(2, 17, 1, 1, blue), rect(4, 19, 2, 1, blue), rect(1, 20, 1, 1, blue),
          ].moved(t < 6 || hop > 0 ? t % 2 : 0, 0)
      }
      let isBird = stage >= 3
      let flap = isAsleep ? 0 : hop > 0 ? hop % 2 : tick % 20 < 4 ? tick % 2 : 0
      let peck = !isAsleep && hop == 0 && tick % 50 > 44 ? 1 : 0
      return joy
        + bird(isBird, flap: flap, peck: peck, isAsleep: isAsleep).moved(0, hop > 0 ? -2 * (hop % 2) : 0)
    }
  }

  /// A chick, or the bird it grows to; `legs` is how long each of them is.
  static func bird(_ isBird: Bool, flap: Int, peck: Int = 0, isAsleep: Bool = false, legs: (Int, Int) = (2, 2)) -> [Block] {
    let coat = isBird ? blue : 0xffd95c, wing = isBird ? navy : 0xe8b92f
    return [
      rect(2, 20, 1, legs.0, orange), rect(4, 20, 1, legs.1, orange), rect(0, 16, 6, 4, coat), rect(3, 13 + peck, 4, 4, coat),
      isAsleep ? rect(5, 15, 1, 1, wing) : rect(5, 14 + peck, 1, 1, dark), rect(7, 15 + peck, 1, 1, orange),
      rect(1, 17 - flap, 3, 2, wing),
    ] + (isBird ? [rect(3, 11 + peck, 1, 2, red), rect(5, 12 + peck, 1, 1, red)] : [])
  }

  /// The ball of his game, 10 by 10 on the fine grid, turning as it flies.
  static func ball(_ turn: Int) -> [Block] {
    let spot = [(4, 4), (5, 3), (3, 5), (4, 5)][turn % 4]
    let seams = turn % 2 == 0
      ? [(0, 4, 1, 2), (9, 4, 1, 2), (4, 0, 2, 1), (4, 9, 2, 1)]
      : [(1, 1, 2, 1), (7, 1, 2, 1), (1, 8, 2, 1), (7, 8, 2, 1)]
    return [
      rect(2, 0, 6, 10, white), rect(0, 2, 10, 6, white), rect(1, 1, 8, 8, white), rect(spot.0, spot.1, 3, 3, dark),
    ] + seams.map { rect($0.0, $0.1, $0.2, $0.3, dark) }
  }

  static let batteryHeight = 15
  /// The battery he holds up: how much of a limit is used, in percent, and which.
  static func battery(_ used: Int, _ limit: String) -> [Block] {
    let inner = 19, x = 3
    let fill = used <= 0 ? 0 : max(1, Int((Double(used) / 100 * Double(inner)).rounded()))
    let color = used < 50 ? green : used < 80 ? yellow : red
    let text = "\(used)%"
    return written(limit, white)
      + [rect(x, 6, inner + 2, 9, grey), rect(x + inner + 2, 9, 1, 3, grey), rect(x + 1, 7, inner, 7, 0xece7dd)]
      + (fill > 0 ? [rect(x + 1, 7, fill, 7, color)] : [])
      + sign(text, x + 1 + (inner - width(text) + 1) / 2, 8, dark)
  }

  /// Signs above his head.
  static func written(_ word: String, _ color: Int) -> [Block] { sign(word, 14 - width(word) / 2, 0, color) }

  private static func width(_ word: String) -> Int {
    word.reduce(-1) { $0 + (signs[$1]?.first?.count ?? 0) + 1 }
  }
  private static func sign(_ word: String, _ from: Int, _ y: Int, _ color: Int) -> [Block] {
    var at = from
    return word.flatMap { one -> [Block] in
      let rows = signs[one] ?? [], here = at
      at += (rows.first?.count ?? 0) + 1
      return rows.enumerated().flatMap { dy, row in
        row.enumerated().compactMap { dx, dot in dot == "1" ? rect(here + dx, y + dy, 1, 1, color) : nil }
      }
    }
  }
  private static let signs: [Character: [String]] = [
    "W": ["1...1", "1...1", "1.1.1", "1.1.1", ".1.1."], "E": ["111", "1..", "11.", "1..", "111"], "K": ["1.1", "1.1", "11.", "1.1", "1.1"],
    "L": ["1..", "1..", "1..", "1..", "111"], "V": ["1.1", "1.1", "1.1", "1.1", ".1."],
    "H": ["1.1", "1.1", "111", "1.1", "1.1"], "%": ["1.1", "..1", ".1.", "1..", "1.1"],
    "0": ["111", "1.1", "1.1", "1.1", "111"], "1": [".1.", "11.", ".1.", ".1.", "111"],
    "2": ["111", "..1", "111", "1..", "111"], "3": ["111", "..1", "111", "..1", "111"],
    "4": ["1.1", "1.1", "111", "..1", "..1"], "5": ["111", "1..", "11.", "..1", "11."],
    "6": ["111", "1..", "111", "1.1", "111"], "7": ["111", "..1", "..1", ".1.", ".1."],
    "8": ["111", "1.1", "111", "1.1", "111"], "9": ["111", "1.1", "111", "..1", "111"],
  ]
}
