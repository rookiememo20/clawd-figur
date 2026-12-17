import Foundation

/// Costumes: what Clawd wears over the rectangles of the scene. Pictures are
/// rows of letters on a grid twice as fine as the scene's, each letter a colour,
/// a dot see-through, and 1 the brush colour of that leg.
struct Costume {
  let id: String, title: String
  var colors: [Character: Int] = [:]
  var eye: Character = ".", limb: Character = "."
  /// A line around the legs, and a bar that joins two of them.
  var edge: Character?, bar: Character?
  var tips = "", coreY = 0, lensY = 0
  var body: [String] = [], lens: [String] = [], leg: [String] = [], hand: [String] = []
  var core: [[String]] = []

  static let original = Costume(id: "original", title: "Original")
  static let all = [original, mathe, mechanik, gogh, code]

  static let mathe = Costume(
    id: "mathe", title: "Mathe",
    colors: [
      "K": 0x17171c, "W": 0xffffff, "S": 0x8b8f9a, "O": 0xd97757,
    ],
    eye: "W", limb: "K", edge: "W", bar: "K",
    tips: "KKKK", coreY: 2, lensY: 5,
    body: [
      "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW",
      "WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW",
      "WKKWWKWWKKKKKKKKKKKKKKKKWKKSKSKW",
      "WKKWKWKWKKKKKKKKKKKKKKKWWWKKSKKW",
      "WKKWWKWWKKKKKKKKKKKKKKKKWKKSKSKW",
      "WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW",
      "WKWWWKKKKKKKKKKKKKKKKKKKKKKKWWKW",
      "WKWKKKKKKKKKKKKKKKKKKKKKKKKKWKKW",
      "WKKWKKKKKKKKKKKKKKKKKKKKKKKKWKKW",
      "WKWKKKKKKKKKKKKKKKKKKKKKKKKKWKKW",
      "WKWWWKKKKKKKKKKKKKKKKKKKKKKWWKKW",
      "WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW",
      "WKKKKOOOOOOOOOOOOOOOOOOOOOOKKKKW",
      "WKSKKOWWWOOOOOOOOOOOOOOOWWOKKSKW",
      "WKKKKOWOOOWWWOWWOWOOOWWOOWOKKKKW",
      "WKSKKOWWOOOOOOWOWOWOWOOOWOOKKSKW",
      "WKKKKOWOOOWWWOWOWOWOWOOOWWOKKKKW",
      "WKSKKOWWWOOOOOWOWOWOOWWOOOOKKSKW",
      "WKKKKOOOOOOOOOOOOOOOOOOOOOOKKKKW",
      "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW",
    ],
    lens: [
      "KKKKKK",
      "KKKKKK",
      "KKKKKK",
      "KKKKKK",
      "KKKKKK",
      "KKKKKK",
      "KKKKKK",
    ],
    leg: [
      "KKKK",
      "KKKK",
      "KKKK",
      "KKKK",
      "KKKK",
      "KKKK",
    ],
    hand: [
      "WWWWWWWW",
      "WKKKKKKK",
      "WWWWWKKK",
      "WKKKKKKK",
      "WWWWWKKK",
      "WKKKKKKK",
      "WWWWWWWW",
      "........",
    ],
    core: [
      [
        "..WWWWWW..",
        ".WWWWWWWW.",
        "WWKKKKKKWW",
        "WWWKWWKWWW",
        "WWWKWWKWWW",
        "WWWKWWKKWW",
        "WWWWWWWWWW",
        ".WWWWWWWW.",
        "..WWWWWW..",
      ],
      [
        "..WWWWWW..",
        ".WWWWWWWW.",
        "WWKKKKKKWW",
        "WWWKWWKWWW",
        "WWWKWWKWWW",
        "WWWKWWKKWW",
        "WWWWWWWWWW",
        ".WWWWWWWW.",
        "..WWWWWW..",
      ],
    ])

  static let mechanik = Costume(
    id: "mechanik", title: "Mechanik",
    colors: [
      "D": 0x23262d, "M": 0x6d7481, "S": 0xa3aab5, "L": 0xdfe3e8, "O": 0xf0641e, "K": 0x101114,
    ],
    eye: "K", limb: "S",
    tips: "SSSS", coreY: 1, lensY: 4,
    body: [
      "LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL",
      "LDDDDDSDDDDDDDDDDDDDDDDDDSDDDDDL",
      "LDSDDDDDDDSDDDDDDDDDDSDDDDDDDSDL",
      "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
      "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
      "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
      "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
      "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
      "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
      "LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL",
      "LDSDDDDDDDDDDDDDDDDDDDDDDDDDDSDL",
      "LDDDDDDDDDDDLDDDDDDDDDDDDDDSDDDL",
      "LDDDSDDDDLLLLDLDDDDMDDDDSSSSDSDL",
      "LDSSSSSDDDLLLLLDDMMMMMDDDSSSSSDL",
      "LDSSSSSDLLLDDLLDDMMMMMDSSSDDSSDL",
      "LSSSDSSSDLLDDLLLMMMDMMMDSSDDSSSL",
      "LDSSSSSDDLLLLLDDDMMMMMDDSSSSSDDL",
      "LDSSSSSDDLDLLLLDDMMMMMDDSDSSSSDL",
      "LDDDSDDDDDDLDDDDDDDMDDDDDDSDDDDL",
      "LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL",
    ],
    lens: [
      "...MMMM...",
      ".MMLLLLMM.",
      ".MLLLLLLM.",
      "MLLLLLLSSM",
      "MLLLLLSSSM",
      "MLLLLSSSSM",
      "MLLLSSSSSM",
      ".MLSSSSSM.",
      ".MMSSSSMM.",
      "...MMMM...",
    ],
    leg: [
      "MMMM",
      "LLLL",
      "MMMM",
      "LLLL",
      "MMMM",
      "SSSS",
    ],
    hand: [
      ".LLL....",
      "LLSLL...",
      "L...SS..",
      "....SSSS",
      "....SSSS",
      "L...SS..",
      "LLSSL...",
      ".LLL....",
    ],
    core: [
      [
        "....OOO....",
        ".OO.OOO.OO.",
        ".OOOOOOOOO.",
        "..OODDDOO..",
        "OOODDODDOOO",
        "OOODOLODOOO",
        "OOODDODDOOO",
        "..OODDDOO..",
        ".OOOOOOOOO.",
        ".OO.OOO.OO.",
        "....OOO....",
      ],
      [
        "..OOO.OOO..",
        "..OOOOOOO..",
        ".OOOOOOOOO.",
        "OOOODODOOOO",
        "OOODDODDOOO",
        "..OOOLOOO..",
        "OOODDODDOOO",
        "OOOODODOOOO",
        ".OOOOOOOOO.",
        "..OOOOOOO..",
        "..OOO.OOO..",
      ],
    ])

  static let gogh = Costume(
    id: "gogh", title: "Van Gogh",
    colors: [
      "B": 0x2f5fc4, "H": 0x6ea6ea, "N": 0x17306e, "C": 0xf1e7b8, "Y": 0xf6c22d, "P": 0xfbe98a, "A": 0xa9d6f5, "O": 0xee6a2c, "Q": 0xf9b27c, "T": 0x8a5a2b, "S": 0xc9ced6, "K": 0x141a3a,
    ],
    eye: "K", limb: "Y",
    tips: "YBOA", coreY: 1, lensY: 4,
    body: [
      "NNYYYYYNNNYYYNNNNNYYYYYYNNNYYYNN",
      "NHHHPPBBBBBBBBBBBBBBPPNNNNNNBBBN",
      "NHBBBBBBBBBBBBBBBBBNNNNNNBBBBBBN",
      "YBBNNNNNNBBBBBBBBBBNNBBBBBHHHHHY",
      "YNNNNNNBBBBBBBBBBBBBBBBBHHHHHHBY",
      "YBBBBBBBBBHHHHHBBBBBBBBBBHHBBBBY",
      "NBBBBBBBBHHHHHHBBBBBBBBBBBBBBBBN",
      "NHBBBBBBBBBBBBBBBBNNNNNNNBBBBBBN",
      "NBBBBBNNNNNNBBBBBBBBBNNNBBBBBHHN",
      "NBBBBBBNNNNNNBBBBBBBBBBBBBBBBBHN",
      "NBBBBBBBBBBBBBBBBHHHHHHHBBBBBBBN",
      "NBBBBHHHHHHBBBBBBBBBBHHBBBBBNNNN",
      "NBBBBBHHHHHBBBBBNNNBBBBBBBBBBNNN",
      "NBBCCCCBBBHHHHBNNCCCCBBBHHHHBBBN",
      "YBCNNNNCBHBBBBHBCNNNBCBHBHHHHBBY",
      "YNCNCCBCBHBCCBHBCBCCBCBHHCCHHBBY",
      "NNCBBCBBHHHHCHBBCBBCBBBHHHCBBBBN",
      "NBBCCCHHHHCCCBBBBCCCBBBBCCCBNNNN",
      "NBBBHHHHBBBBBNNNNBBBBBBBBBNNNNNN",
      "NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN",
    ],
    lens: [
      "...AAAA...",
      ".AAYYYYAA.",
      ".AYYPPYYA.",
      "AYYPPPPYYA",
      "AYPPPPPPYA",
      "AYPPPPPPYA",
      "AYYPPPPYYA",
      ".AYYPPYYA.",
      ".AAYYYYAA.",
      "...AAAA...",
    ],
    leg: [
      "TTTT",
      "TTTT",
      "SSSS",
      "1111",
      "1111",
      "1111",
    ],
    hand: [
      "NYYN....",
      ".NYYN...",
      "..NYYN..",
      "..NYYYN.",
      "..NYYYN.",
      "..NYYN..",
      ".NYYN...",
      "NYYN....",
    ],
    core: [
      [
        "...QQQQ...",
        ".QQQQQQQO.",
        ".QOOOOOQQ.",
        "QOOOOOOQQO",
        "QOOQQOOQQO",
        "QOOQOOOQQO",
        "QOOQQQQQQO",
        ".OOOQQQQO.",
        ".QOOOOOOO.",
        "...OOOO...",
      ],
      [
        "...OOOO...",
        ".OQQQQQOO.",
        ".QQQQQQQO.",
        "QQOOOOQQOO",
        "QQOOOOQQOO",
        "QQOOQOQQOO",
        "QQOOQQQOOO",
        ".QOOOOOOO.",
        ".QQOOOOOQ.",
        "...QQQQ...",
      ],
    ])

  static let code = Costume(
    id: "code", title: "Code",
    colors: [
      "K": 0x06180e, "G": 0x3be57f, "D": 0x1b7a45, "W": 0xf2fff6, "O": 0xd97757,
    ],
    eye: "W", limb: "G",
    tips: "GGGG", coreY: 2, lensY: 5,
    body: [
      "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKGGGKGGGGKGKKKKKKKKKKWWKGGGKGKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKKGGKGGGKKKKKKKKKKKKKKGGGKGGKKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKGGKKKKKKKKGKKKKKKGKKKKKKKKGGKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKKGKKKKKKKKKKKKKKKKKKKKKKKGGKKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKGGKKKKKKKKGKKKKKKGGKKKKKKKGKKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKWWWWKGGGGGGGKGGGKGGKGGGGKKKKKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKKOOOOOOOOOKOKOOOOOOKGGGGGKKKKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKKWWWKGGGGKGKDDDDDDDDDDDDDDDKKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG",
      "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
    ],
    lens: [
      "KKKKKKKK",
      "KKKKKKKK",
      "KKKKKKKK",
      "KKKKKKKK",
      "KKKKKKKK",
      "KKKKKKKK",
      "KKKKKKKK",
      "KKKKKKKK",
    ],
    leg: [
      "GGDK",
      "GGDK",
      "GGDK",
      "GGDK",
      "GGDK",
      "GGDK",
    ],
    hand: [
      "GGGG....",
      "...GG...",
      "...GG...",
      "....GGGG",
      "....GGGG",
      "...GG...",
      "...GG...",
      "GGGG....",
    ],
    core: [
      [
        "....O....",
        ".O..O..O.",
        "..O.O.O..",
        "...OOO...",
        "OOOOOOOOO",
        "...OOO...",
        "..O.O.O..",
        ".O..O..O.",
        "....O....",
      ],
      [
        "...O.O...",
        "...O.O...",
        "OO.O.O.OO",
        "..OOOOO..",
        "...OOO...",
        "..OOOOO..",
        "OO.O.O.OO",
        "...O.O...",
        "...O.O...",
      ],
    ])

  static func named(_ id: String?) -> Costume { all.first { $0.id == id } ?? original }

  private static func mirror(_ rows: [String]) -> [String] { rows.map { String($0.reversed()) } }
  private static func raised(_ rows: [String]) -> [String] {
    let cells = rows.map(Array.init)
    return cells.indices.map { y in String(cells.indices.map { cells[cells.count - 1 - $0][y] }) }
  }

  /// The scene's rectangles dressed, on a grid twice as fine.
  func dress(_ scene: [Block], _ tick: Int) -> [Block] {
    let all = scene.map { Block(x: $0.x * 2, y: $0.y * 2, w: $0.w * 2, h: $0.h * 2, color: $0.color) }
    guard !self.body.isEmpty, let main = all.firstIndex(where: { $0.color == Scene.skin && $0.w >= 30 })
    else { return all }

    let body = all[main]
    var to: [Block] = []
    func fill(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: Character) {
      to.append(Block(x: x, y: y, w: w, h: h, color: colors[color] ?? Scene.skin))
    }
    func put(_ rows: [String], _ x: Int, _ y: Int, _ tip: Character = ".") {
      // A run that stood in the row above too only grows, to draw less.
      var above: [String: Int] = [:]
      for (j, line) in rows.enumerated() {
        var here: [String: Int] = [:]
        let row = Array(line)
        var i = 0
        while i < row.count {
          var end = i
          while end < row.count && row[end] == row[i] { end += 1 }
          let color = row[i] == "1" ? tip : row[i]
          if color != "." {
            let key = "\(i) \(end) \(color)"
            if let at = above[key] {
              to[at].h += 1
              here[key] = at
            } else {
              here[key] = to.count
              fill(x + i, y + j, end - i, 1, color)
            }
          }
          i = end
        }
        above = here
      }
    }
    func isLeg(_ one: Block) -> Bool { one.color == Scene.skin && one.w == 4 }
    func isEye(_ one: Block) -> Bool { one.color == Scene.dark && one.y >= body.y }

    let legs = all.filter(isLeg)
    if let edge { for one in legs { fill(one.x - 1, one.y, one.w + 2, one.h, edge) } }
    if let bar {
      for i in [0, 2] where i + 1 < legs.count {
        let w = legs[i + 1].x + 8 - legs[i].x, under = body.y + body.h
        if let edge { fill(legs[i].x - 3, under, w + 2, 3, edge) }
        fill(legs[i].x - 2, under, w, 2, bar)
      }
    }

    var leg = 0
    for (n, one) in all.enumerated() {
      if n == main {
        fill(one.x, one.y, one.w, one.h, limb)
        // However much of him shows, his outline stays closed.
        put(
          (0..<one.h).map { y in
            let row = self.body[y == one.h - 1 ? 19 : min(y, 18)]
            return String(row.prefix(one.w - 1) + row.suffix(1))
          }, one.x, one.y)
        let middle = one.x + one.w / 2
        let eyes = all.filter(isEye)
        let left = eyes.filter { $0.x + $0.w / 2 < middle }, right = eyes.filter { $0.x + $0.w / 2 >= middle }
        func from(_ some: [Block]) -> Int { some.map(\.x).min() ?? middle }
        func to(_ some: [Block]) -> Int { some.map { $0.x + $0.w }.max() ?? middle }
        func center(_ rows: [String], _ sum: Int, _ y: Int) {
          put(rows, sum / 2 - rows[0].count / 2, one.y + y)
        }
        center(core[tick / 4 % 2], to(left) + from(right), coreY)
        for some in [left, right] { center(lens, from(some) + to(some), lensY) }
      } else if isLeg(one) {
        fill(one.x, one.y, one.w, one.h, limb)
        let rows = Array(self.leg.suffix(min(one.h, 6)))
        put(rows, one.x, one.y + one.h - rows.count, Array(tips)[leg % 4])
        leg += 1
      } else if one.color == Scene.skin {
        let isLeft = one.x + one.w / 2 < body.x + body.w / 2
        let isRaised = one.h >= 10 && one.y <= body.y
        let reach = isRaised ? 4 : 7
        let hand = isRaised ? Costume.raised(self.hand) : self.hand
        put(
          isLeft ? hand : Costume.mirror(hand),
          isLeft ? body.x - reach : body.x + body.w + reach - 8,
          isRaised ? one.y - 2 : one.y + one.h / 2 - 4)
      } else if isEye(one) {
        fill(one.x, one.y, one.w, one.h, eye)
      } else {
        to.append(one)
      }
    }
    return to
  }
}
