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
  /// What he has with him in a mood, counted from the corner of his body, some of it instead of his laptop.
  struct Prop { var isInstead = false; let x: Int, y: Int; var hand: [String]?; let rows: [String] }
  var props: [Mood: Prop] = [:]

  static let original = Costume(id: "original", title: "Original")
  static let dressed = [original, mathe, mechanik, gogh, code, boxer, weihnachten, silvester, pirat, astronaut, detektiv] + extra
  static let all = dressed + paints

  /// Only his own colour changes. A glint runs over the two he earns.
  struct Shades { let base: Int, light: Int, dark: Int, glint: Int? }
  var shades: Shades?
  /// The level from which he may keep it.
  var needs = 0

  /// Costumes that come one after another: year, month, day and hour, see
  /// firstMoment. Nothing has to be loaded for them.
  private static let opens: [String: (year: Int, month: Int, day: Int, hour: Int)] = [
    "boxer": (2026, 12, 22, 17), "weihnachten": (2026, 12, 24, 9), "pirat": (2026, 12, 30, 17),
    "silvester": (2027, 1, 1, 0), "astronaut": (2027, 1, 5, 17), "detektiv": (2027, 1, 9, 17),
    "amor": (2027, 2, 14, 17), "flummi": (2027, 2, 15, 17), "turboflummi": (2027, 2, 15, 17), "komet": (2027, 2, 16, 17), "raeuber": (2027, 2, 17, 17),
    "schatten": (2027, 2, 26, 17), "schleife": (2027, 3, 5, 17), "nachteule": (2027, 3, 12, 17), "gecko": (2027, 3, 19, 17),
    "hase": (2027, 3, 26, 17), "einauge": (2027, 4, 2, 17),
    "koch": (2027, 4, 9, 17), "gaertner": (2027, 4, 16, 17), "drache": (2027, 4, 23, 17), "ritter": (2027, 4, 30, 17),
    "biene": (2027, 5, 7, 17), "roboter": (2027, 5, 14, 17), "zauberer": (2027, 5, 21, 17), "feuerwehr": (2027, 5, 28, 17),
    "kaktus": (2027, 6, 4, 17), "alien": (2027, 6, 11, 17), "taucher": (2027, 6, 18, 17), "eis": (2027, 6, 25, 17),
    "hai": (2027, 7, 2, 17), "kuerbis": (2027, 10, 15, 17), "geist": (2027, 10, 22, 17), "pinguin": (2027, 12, 3, 17),
  ]
  func opening(_ zone: TimeZone = .current) -> Date? {
    guard let at = Costume.opens[id] else { return shades == nil ? nil : Feature.play.opening(zone) }
    return firstMoment(at, zone)
  }
  func isOpen(at now: Date = Feature.clock(), _ zone: TimeZone = .current) -> Bool { opening(zone).map { now >= $0 } ?? true }
  /// Its name stays a surprise until then.
  var riddle: String {
    guard let at = Costume.opens[id] else { return title }
    return local("??? (from \(["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][at.month - 1]) \(at.day))", "??? (ab \(at.day).\(at.month).)")
  }
  /// In the order they come.
  static var inTurn: [Costume] {
    dressed.filter { $0.opening() == nil } + dressed.filter { $0.opening() != nil }.sorted { $0.opening()! < $1.opening()! }
  }

  private static func paint(_ id: String, _ title: String, _ base: Int, _ light: Int, _ dark: Int, _ glint: Int? = nil, needs: Int = 0) -> Costume {
    Costume(id: id, title: title, shades: Shades(base: base, light: light, dark: dark, glint: glint), needs: needs)
  }
  static let paints = [
    paint("blue", "Blau", 0x5b9df0, 0x8fc0ff, 0x3f7bc9),
    paint("green", "Grün", 0x5fbf6b, 0x93e09c, 0x43994f),
    paint("pink", "Rosa", 0xf28ab8, 0xffb8d6, 0xd16696),
    paint("purple", "Lila", 0xa67df0, 0xc9adff, 0x8058c9),
    paint("teal", "Türkis", 0x3fc1b5, 0x7fe3da, 0x2a968c),
    paint("gold", "Gold", 0xf7c531, 0xffe89a, 0xd1951a, 0xfff3c4, needs: 5),
    paint("diamond", "Diamant", 0xb9ecff, 0xffffff, 0x7cc6ea, 0xffffff, needs: 10),
  ]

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

  static let boxer = Costume(
    id: "boxer", title: "Boxer",
    colors: [
      "S": 0xd97757, "R": 0xe23b3b, "D": 0x7a1a1f, "W": 0xffffff, "G": 0xd9a520, "Y": 0xffd75a, "B": 0x2f5fd0, "K": 0x18181b,
    ],
    eye: "K", limb: "S",
    tips: "KKKK", coreY: 0, lensY: 4,
    body: [
      "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRWWWWWWWWWWWWWWWWWWWWWWWWRRRD",
      "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
      "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
      "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
      "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
      "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
      "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
      "DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD",
      "DRRRSSSSSSSGGGGGGGGGGSSSSSSSRRRD",
      "DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD",
      "DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD",
      "DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD",
      "DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD",
      "DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD",
      "DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD",
      "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
    ],
    lens: [
      "..",
    ],
    leg: [
      "SSSS",
      "SSSS",
      "RRRR",
      "RWWR",
      "RRRR",
      "1111",
    ],
    hand: [
      ".DRRRR..",
      "DRRRRRWW",
      "RRRRRRWW",
      "RRRRRRWW",
      "RRRRRRWW",
      "DRRRRRWW",
      ".DDDDD..",
      "........",
    ],
    core: [
      [
        "...Y...",
        "..YYY..",
        "YYYYYYY",
        ".YYYYY.",
        ".Y...Y.",
      ],
      [
        "...W...",
        "..WWW..",
        "WWWWWWW",
        ".WWWWW.",
        ".W...W.",
      ],
    ])

  static let weihnachten = Costume(
    id: "weihnachten", title: "Weihnachtsmann",
    colors: [
      "R": 0xd7263d, "D": 0x7e1022, "W": 0xffffff, "C": 0xd9dde6, "K": 0x1a1a1f, "P": 0xf7a8b0, "L": 0x2e9e4f, "G": 0xf2c230,
    ],
    eye: "K", limb: "R",
    tips: "KKKK", coreY: 0, lensY: 4,
    body: [
      "CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC",
      "DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD",
      "DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD",
      "DCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD",
      "DRRRWWWWWWWWWWWWWWWWWWWWWWWWRRRD",
      "DRWWWWWWWWWWWWWWWWWWWWWWWWWWWWRD",
      "DWWWWWWWWWWWDDDDDDDDWWWWWWWWWWWD",
      "DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD",
      "DCWWWWWWWWWWWWWWWWWWWWWWWWWWWWCD",
      "DRCWWWWCWWWWWWCWWWWWWCWWWWWWCRRD",
      "DRRCWWCRRCWWWCRRCWWWCRRCWWWCRRRD",
      "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
    ],
    lens: [
      "..........",
      "..........",
      "..........",
      "..........",
      "..........",
      "..........",
      "..........",
      "PP......PP",
      ".PP....PP.",
    ],
    leg: [
      "RRRR",
      "RRRR",
      "WWWW",
      "KKKK",
      "KKKK",
      "1111",
    ],
    hand: [
      "........",
      ".KKKK...",
      "KKKKKWWW",
      "KKKKKWWW",
      "KKKKKWWW",
      "KKKKKWWW",
      ".KKKK...",
      "........",
    ],
    core: [
      [
        ".LL...LL.",
        "LLLL.LLLL",
        ".LLLRLLL.",
        "...RGR...",
      ],
      [
        ".LL...LL.",
        "LLLL.LLLL",
        ".LLGRRLL.",
        "...RRG...",
      ],
    ])

  static let silvester = Costume(
    id: "silvester", title: "Silvester",
    colors: [
      "N": 0x161b3d, "G": 0xf2c230, "Y": 0xffe27a, "W": 0xffffff, "R": 0xf2545b, "B": 0x7aa7f0, "L": 0x5cc26a, "P": 0xe07bd8, "M": 0x2b3366, "A": 0xb9c0c9,
    ],
    eye: "W", limb: "M",
    tips: "GRBL", coreY: 0, lensY: 4,
    body: [
      "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
      "GNNRNNNNNNNNNNNNNNNPNNNNNNNNNNNG",
      "GNNNNNNNNNNNLNNNNNNNNNNNNNNBNNNG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNRNG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
      "GNYNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNLNG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
      "GNNNNNNNNNNNNNBNNNNNNNNNNNNNNNNG",
      "GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG",
      "GNNNNNNNNGGGNGGGNGGGNGGGNNNNNNNG",
      "GNNNNLNNNNNGNGNGNNNGNNNGNNNNNNNG",
      "GNNNNNNNNGGGNGNGNGGGNNGNNNPNNNNG",
      "GNNNNNNNNGNNNGNGNGNNNNGNNNNNNNNG",
      "GNNNNNNNNGGGNGGGNGGGNNGNNNNNNNNG",
      "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG",
    ],
    lens: [
      "....GG....",
      "...GYYG...",
      "GGGY..YGGG",
      "GY......YG",
      ".GY....YG.",
      "..G....G..",
      ".GY....YG.",
      "GY.GGGG.YG",
      "GGG....GGG",
      "..........",
    ],
    leg: [
      "MMMM",
      "MMMM",
      "MMMM",
      "GGGG",
      "1111",
      "1111",
    ],
    hand: [
      "Y.W.Y...",
      ".YWY....",
      "WWYWW...",
      ".YWYA...",
      "Y.W.AA..",
      ".....AA.",
      "......AA",
      ".......A",
    ],
    core: [
      [
        "....P....",
        ".P..P..P.",
        "..P.Y.P..",
        "...YYY...",
        "PPYYWYYPP",
        "...YYY...",
        "..P.Y.P..",
        ".P..P..P.",
        "....P....",
      ],
      [
        "...Y.Y...",
        "Y..Y.Y..Y",
        "..YYPYY..",
        "YY.PWP.YY",
        "..YPWPY..",
        "YY.PWP.YY",
        "..YYPYY..",
        "Y..Y.Y..Y",
        "...Y.Y...",
      ],
    ])

  static let pirat = Costume(
    id: "pirat", title: "Pirat",
    colors: [
      "S": 0xd97757, "K": 0x15151a, "G": 0xd8b54a, "W": 0xffffff, "R": 0xc8323c, "A": 0xc3cad3, "T": 0x6b3f1f, "P": 0xc99a5b,
    ],
    eye: "K", limb: "S",
    tips: "TTPT", coreY: 0, lensY: 4,
    body: [
      "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
      "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
      "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
      "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
      "KGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGK",
      "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
      "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
      "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
      "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
      "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
      "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
      "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
      "KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK",
      "KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK",
      "KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK",
      "KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK",
      "KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK",
      "KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK",
      "KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK",
      "KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK",
    ],
    lens: [
      "..",
    ],
    leg: [
      "KKKK",
      "KKKK",
      "KKKK",
      "1111",
      "1111",
      "1111",
    ],
    hand: [
      "..AAA...",
      ".A...A..",
      ".A......",
      ".A...TTT",
      "..AAATTT",
      ".....TTT",
      "........",
      "........",
    ],
    core: [
      [
        "W.WWW.W",
        ".WWWWW.",
        ".W.W.W.",
        "..WWW..",
      ],
      [
        "W.WWW.W",
        ".WWWWW.",
        ".WW.WW.",
        "..WWW..",
      ],
    ])

  static let astronaut = Costume(
    id: "astronaut", title: "Astronaut",
    colors: [
      "W": 0xf4f6fa, "A": 0xc3cad6, "D": 0x6f7889, "V": 0x1b2a55, "H": 0x4f6fc2, "R": 0xf2545b, "Y": 0xffc83d, "L": 0x5cc26a, "B": 0x7aa7f0,
    ],
    eye: "W", limb: "W",
    tips: "AAAA", coreY: 0, lensY: 4,
    body: [
      "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
      "AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA",
      "AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA",
      "AWWWVVVVVVVVVVVVVVVVVVVVVVVVWWWA",
      "AWVVHHVVVVVVVVVVVVVVVVVVVVVVVVWA",
      "AVVHHVVVVVVVVVVVVVVVVVVVVVVVVVVA",
      "AVHHVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
      "AVHVVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
      "AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
      "AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
      "AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA",
      "AWVVVVVVVVVVVVVVVVVVVVVVVVVVVVWA",
      "AWWWVVVVVVVVVVVVVVVVVVVVVVVVWWWA",
      "AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA",
      "AWWWWWWWWWDDDDDDDDDDDDWWWWWWWWWA",
      "AWAAAAAWWWDAAAAAAAAAADWWWWWWWWWA",
      "AWABBBAWWWDARAAYAALAADWWWWWWWWWA",
      "AWAAAAAWWWDAAAAAAAAAADWWWWWWWWWA",
      "AWWWWWWWWWDDDDDDDDDDDDWWWWWWWWWA",
      "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
    ],
    lens: [
      "..",
    ],
    leg: [
      "WWWW",
      "WWWW",
      "AAAA",
      "DDDD",
      "1111",
      "1111",
    ],
    hand: [
      "........",
      ".WWWW...",
      "WWWWWAAA",
      "WWWWWAAA",
      "WWWWWAAA",
      "WWWWWAAA",
      ".WWWW...",
      "........",
    ],
    core: [
      [
        "..R..",
        ".RRR.",
        "..D..",
        "..D..",
      ],
      [
        "..D..",
        ".DDD.",
        "..D..",
        "..D..",
      ],
    ])

  static let detektiv = Costume(
    id: "detektiv", title: "Detektiv",
    colors: [
      "C": 0xc9a46a, "T": 0x9c7a45, "B": 0x8a6238, "D": 0x3d2a18, "K": 0x15151a, "G": 0xe0be52, "L": 0xbfe3f5, "S": 0xd97757, "W": 0xffffff, "Y": 0xfff2b0,
    ],
    eye: "K", limb: "C",
    tips: "DDDD", coreY: 0, lensY: 4,
    body: [
      "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
      "DDBBDDBBDDBBDDBBDDBBDDBBDDBBDDBD",
      "DBDDBBDDBBDDBBDDBBDDBBDDBBDDBBDD",
      "DBDDBBDDBBDDBBDDBBDDBBDDBBDDBBDD",
      "DDBBDDBBDDBBDDBBDDBBDDBBDDBBDDBD",
      "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
      "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
      "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
      "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
      "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
      "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
      "DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD",
      "DCCCCCCCCCCCCTTTTTTCCCCCCCCCCCCD",
      "DTCCCCCCCCCCCCTTTTCCCCCCCCCCCCTD",
      "DCTCCCCCCKCCCCCTTCCCCCKCCCCCCTCD",
      "DCCTCCCCCCCCCCCTTCCCCCCCCCCCTCCD",
      "DCCCTCCCCKCCCCCTTCCCCCKCCCCTCCCD",
      "DCCCCTCCCCCCCCCTTCCCCCCCCCTCCCCD",
      "DCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCD",
      "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
    ],
    lens: [
      "..",
    ],
    leg: [
      "KKKK",
      "KKKK",
      "KKKK",
      "KKKK",
      "1111",
      "1111",
    ],
    hand: [
      ".GGGG...",
      "GLLLLG..",
      "GLWLLG..",
      "GLLLLG..",
      ".GGGGD..",
      ".....DD.",
      "......DD",
      ".......D",
    ],
    core: [
      [
        ".GGG.",
        "G...G",
        "...G.",
        "..G..",
        ".....",
        "..G..",
      ],
      [
        ".YYY.",
        "Y...Y",
        "...Y.",
        "..Y..",
        ".....",
        "..Y..",
      ],
    ])

  static func named(_ id: String?) -> Costume { all.first { $0.id == id } ?? original }

  private static func mirror(_ rows: [String]) -> [String] { rows.map { String($0.reversed()) } }
  private static func raised(_ rows: [String]) -> [String] {
    let cells = rows.map(Array.init)
    return cells.indices.map { y in String(cells.indices.map { cells[cells.count - 1 - $0][y] }) }
  }

  private static func paint(_ all: [Block], _ main: Int?, _ one: Shades, _ tick: Int) -> [Block] {
    all.enumerated().flatMap { n, at -> [Block] in
      guard at.color == Scene.skin else { return [at] }
      var plain = at
      plain.color = one.base
      guard n == main else {
        if one.glint != nil { plain.color = one.dark }
        return [plain]
      }
      let x = at.x + tick * 3 % 90
      return [
        plain, rect(at.x, at.y, at.w, 2, one.light), rect(at.x, at.y + at.h - 3, at.w, 3, one.dark),
      ] + (one.glint != nil && x + 3 <= at.x + at.w ? [rect(x, at.y, 3, at.h, one.glint!)] : [])
    }
  }

  /// The scene's rectangles dressed, on a grid twice as fine.
  func dress(_ scene: [Block], _ tick: Int, _ mood: Mood? = nil) -> [Block] {
    let prop = mood.flatMap { props[$0] }
    let all = scene.filter { prop?.isInstead != true || $0.color == Scene.skin || $0.color == Scene.dark }.map { Block(x: $0.x * 2, y: $0.y * 2, w: $0.w * 2, h: $0.h * 2, color: $0.color) }
    let him = all.firstIndex { $0.color == Scene.skin && $0.w >= 30 }
    if let shades { return Costume.paint(all, him, shades, tick) }
    guard !self.body.isEmpty, let main = him else { return all }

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
            let line = Array(self.body[y == one.h - 1 ? 19 : one.h > 20 ? y * 20 / one.h : min(y, 18)])
            // Wider than his clothes, he stretches them.
            let row = one.w <= line.count ? line : (0..<one.w).map { line[$0 * line.count / one.w] }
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
        let hand = isRaised ? Costume.raised(self.hand) : prop?.hand ?? self.hand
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
    if let prop {
      // It moves with him; nothing of it goes over the top or under the ground.
      let top = max(0, body.y + prop.y)
      put(Array(prop.rows.dropFirst(top - body.y - prop.y).prefix(44 - top)), body.x + prop.x, top)
    }
    return to
  }
}
