import type { CostumeName, Paint } from '../types'
import type { Rect } from './scene'

// Costumes: what Clawd wears over the rectangles of the scene. Pictures are
// rows of letters on a grid twice as fine as the scene's, each letter a colour,
// a dot see-through, and 1 the brush colour of that leg.
type Rows = readonly string[]
type Costume = {
  title: string
  colors: Readonly<Record<string, Rect['color']>>
  eye: string
  limb: string
  /** A line around the legs, and a bar that joins two of them. */
  edge?: string
  bar?: string
  tips: string
  coreY: number
  lensY: number
  body: Rows
  lens: Rows
  leg: Rows
  hand: Rows
  core: readonly Rows[]
}

const SKIN = '#d97757'
const DARK = '#1f1411'

const COSTUMES: Record<Exclude<CostumeName, 'original' | Paint>, Costume> = {
  mathe: {
    title: 'Mathe',
    colors: { K: '#17171c', W: '#ffffff', S: '#8b8f9a', O: '#d97757' },
    eye: 'W',
    limb: 'K',
    edge: 'W',
    bar: 'K',
    tips: 'KKKK',
    coreY: 2,
    lensY: 5,
    body: [
      'WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW',
      'WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW',
      'WKKWWKWWKKKKKKKKKKKKKKKKWKKSKSKW',
      'WKKWKWKWKKKKKKKKKKKKKKKWWWKKSKKW',
      'WKKWWKWWKKKKKKKKKKKKKKKKWKKSKSKW',
      'WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW',
      'WKWWWKKKKKKKKKKKKKKKKKKKKKKKWWKW',
      'WKWKKKKKKKKKKKKKKKKKKKKKKKKKWKKW',
      'WKKWKKKKKKKKKKKKKKKKKKKKKKKKWKKW',
      'WKWKKKKKKKKKKKKKKKKKKKKKKKKKWKKW',
      'WKWWWKKKKKKKKKKKKKKKKKKKKKKWWKKW',
      'WKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKW',
      'WKKKKOOOOOOOOOOOOOOOOOOOOOOKKKKW',
      'WKSKKOWWWOOOOOOOOOOOOOOOWWOKKSKW',
      'WKKKKOWOOOWWWOWWOWOOOWWOOWOKKKKW',
      'WKSKKOWWOOOOOOWOWOWOWOOOWOOKKSKW',
      'WKKKKOWOOOWWWOWOWOWOWOOOWWOKKKKW',
      'WKSKKOWWWOOOOOWOWOWOOWWOOOOKKSKW',
      'WKKKKOOOOOOOOOOOOOOOOOOOOOOKKKKW',
      'WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW',
    ],
    lens: [
      'KKKKKK',
      'KKKKKK',
      'KKKKKK',
      'KKKKKK',
      'KKKKKK',
      'KKKKKK',
      'KKKKKK',
    ],
    leg: [
      'KKKK',
      'KKKK',
      'KKKK',
      'KKKK',
      'KKKK',
      'KKKK',
    ],
    hand: [
      'WWWWWWWW',
      'WKKKKKKK',
      'WWWWWKKK',
      'WKKKKKKK',
      'WWWWWKKK',
      'WKKKKKKK',
      'WWWWWWWW',
      '........',
    ],
    core: [
      [
        '..WWWWWW..',
        '.WWWWWWWW.',
        'WWKKKKKKWW',
        'WWWKWWKWWW',
        'WWWKWWKWWW',
        'WWWKWWKKWW',
        'WWWWWWWWWW',
        '.WWWWWWWW.',
        '..WWWWWW..',
      ],
      [
        '..WWWWWW..',
        '.WWWWWWWW.',
        'WWKKKKKKWW',
        'WWWKWWKWWW',
        'WWWKWWKWWW',
        'WWWKWWKKWW',
        'WWWWWWWWWW',
        '.WWWWWWWW.',
        '..WWWWWW..',
      ],
    ],
  },
  mechanik: {
    title: 'Mechanik',
    colors: { D: '#23262d', M: '#6d7481', S: '#a3aab5', L: '#dfe3e8', O: '#f0641e', K: '#101114' },
    eye: 'K',
    limb: 'S',
    tips: 'SSSS',
    coreY: 1,
    lensY: 4,
    body: [
      'LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL',
      'LDDDDDSDDDDDDDDDDDDDDDDDDSDDDDDL',
      'LDSDDDDDDDSDDDDDDDDDDSDDDDDDDSDL',
      'LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL',
      'LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL',
      'LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL',
      'LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL',
      'LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL',
      'LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL',
      'LDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDL',
      'LDSDDDDDDDDDDDDDDDDDDDDDDDDDDSDL',
      'LDDDDDDDDDDDLDDDDDDDDDDDDDDSDDDL',
      'LDDDSDDDDLLLLDLDDDDMDDDDSSSSDSDL',
      'LDSSSSSDDDLLLLLDDMMMMMDDDSSSSSDL',
      'LDSSSSSDLLLDDLLDDMMMMMDSSSDDSSDL',
      'LSSSDSSSDLLDDLLLMMMDMMMDSSDDSSSL',
      'LDSSSSSDDLLLLLDDDMMMMMDDSSSSSDDL',
      'LDSSSSSDDLDLLLLDDMMMMMDDSDSSSSDL',
      'LDDDSDDDDDDLDDDDDDDMDDDDDDSDDDDL',
      'LLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL',
    ],
    lens: [
      '...MMMM...',
      '.MMLLLLMM.',
      '.MLLLLLLM.',
      'MLLLLLLSSM',
      'MLLLLLSSSM',
      'MLLLLSSSSM',
      'MLLLSSSSSM',
      '.MLSSSSSM.',
      '.MMSSSSMM.',
      '...MMMM...',
    ],
    leg: [
      'MMMM',
      'LLLL',
      'MMMM',
      'LLLL',
      'MMMM',
      'SSSS',
    ],
    hand: [
      '.LLL....',
      'LLSLL...',
      'L...SS..',
      '....SSSS',
      '....SSSS',
      'L...SS..',
      'LLSSL...',
      '.LLL....',
    ],
    core: [
      [
        '....OOO....',
        '.OO.OOO.OO.',
        '.OOOOOOOOO.',
        '..OODDDOO..',
        'OOODDODDOOO',
        'OOODOLODOOO',
        'OOODDODDOOO',
        '..OODDDOO..',
        '.OOOOOOOOO.',
        '.OO.OOO.OO.',
        '....OOO....',
      ],
      [
        '..OOO.OOO..',
        '..OOOOOOO..',
        '.OOOOOOOOO.',
        'OOOODODOOOO',
        'OOODDODDOOO',
        '..OOOLOOO..',
        'OOODDODDOOO',
        'OOOODODOOOO',
        '.OOOOOOOOO.',
        '..OOOOOOO..',
        '..OOO.OOO..',
      ],
    ],
  },
  gogh: {
    title: 'Van Gogh',
    colors: { B: '#2f5fc4', H: '#6ea6ea', N: '#17306e', C: '#f1e7b8', Y: '#f6c22d', P: '#fbe98a', A: '#a9d6f5', O: '#ee6a2c', Q: '#f9b27c', T: '#8a5a2b', S: '#c9ced6', K: '#141a3a' },
    eye: 'K',
    limb: 'Y',
    tips: 'YBOA',
    coreY: 1,
    lensY: 4,
    body: [
      'NNYYYYYNNNYYYNNNNNYYYYYYNNNYYYNN',
      'NHHHPPBBBBBBBBBBBBBBPPNNNNNNBBBN',
      'NHBBBBBBBBBBBBBBBBBNNNNNNBBBBBBN',
      'YBBNNNNNNBBBBBBBBBBNNBBBBBHHHHHY',
      'YNNNNNNBBBBBBBBBBBBBBBBBHHHHHHBY',
      'YBBBBBBBBBHHHHHBBBBBBBBBBHHBBBBY',
      'NBBBBBBBBHHHHHHBBBBBBBBBBBBBBBBN',
      'NHBBBBBBBBBBBBBBBBNNNNNNNBBBBBBN',
      'NBBBBBNNNNNNBBBBBBBBBNNNBBBBBHHN',
      'NBBBBBBNNNNNNBBBBBBBBBBBBBBBBBHN',
      'NBBBBBBBBBBBBBBBBHHHHHHHBBBBBBBN',
      'NBBBBHHHHHHBBBBBBBBBBHHBBBBBNNNN',
      'NBBBBBHHHHHBBBBBNNNBBBBBBBBBBNNN',
      'NBBCCCCBBBHHHHBNNCCCCBBBHHHHBBBN',
      'YBCNNNNCBHBBBBHBCNNNBCBHBHHHHBBY',
      'YNCNCCBCBHBCCBHBCBCCBCBHHCCHHBBY',
      'NNCBBCBBHHHHCHBBCBBCBBBHHHCBBBBN',
      'NBBCCCHHHHCCCBBBBCCCBBBBCCCBNNNN',
      'NBBBHHHHBBBBBNNNNBBBBBBBBBNNNNNN',
      'NNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN',
    ],
    lens: [
      '...AAAA...',
      '.AAYYYYAA.',
      '.AYYPPYYA.',
      'AYYPPPPYYA',
      'AYPPPPPPYA',
      'AYPPPPPPYA',
      'AYYPPPPYYA',
      '.AYYPPYYA.',
      '.AAYYYYAA.',
      '...AAAA...',
    ],
    leg: [
      'TTTT',
      'TTTT',
      'SSSS',
      '1111',
      '1111',
      '1111',
    ],
    hand: [
      'NYYN....',
      '.NYYN...',
      '..NYYN..',
      '..NYYYN.',
      '..NYYYN.',
      '..NYYN..',
      '.NYYN...',
      'NYYN....',
    ],
    core: [
      [
        '...QQQQ...',
        '.QQQQQQQO.',
        '.QOOOOOQQ.',
        'QOOOOOOQQO',
        'QOOQQOOQQO',
        'QOOQOOOQQO',
        'QOOQQQQQQO',
        '.OOOQQQQO.',
        '.QOOOOOOO.',
        '...OOOO...',
      ],
      [
        '...OOOO...',
        '.OQQQQQOO.',
        '.QQQQQQQO.',
        'QQOOOOQQOO',
        'QQOOOOQQOO',
        'QQOOQOQQOO',
        'QQOOQQQOOO',
        '.QOOOOOOO.',
        '.QQOOOOOQ.',
        '...QQQQ...',
      ],
    ],
  },
  code: {
    title: 'Code',
    colors: { K: '#06180e', G: '#3be57f', D: '#1b7a45', W: '#f2fff6', O: '#d97757' },
    eye: 'W',
    limb: 'G',
    tips: 'GGGG',
    coreY: 2,
    lensY: 5,
    body: [
      'GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKGGGKGGGGKGKKKKKKKKKKWWKGGGKGKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKKGGKGGGKKKKKKKKKKKKKKGGGKGGKKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKGGKKKKKKKKGKKKKKKGKKKKKKKKGGKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKKGKKKKKKKKKKKKKKKKKKKKKKKGGKKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKGGKKKKKKKKGKKKKKKGGKKKKKKKGKKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKWWWWKGGGGGGGKGGGKGGKGGGGKKKKKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKKOOOOOOOOOKOKOOOOOOKGGGGGKKKKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKKWWWKGGGGKGKDDDDDDDDDDDDDDDKKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKG',
      'GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG',
    ],
    lens: [
      'KKKKKKKK',
      'KKKKKKKK',
      'KKKKKKKK',
      'KKKKKKKK',
      'KKKKKKKK',
      'KKKKKKKK',
      'KKKKKKKK',
      'KKKKKKKK',
    ],
    leg: [
      'GGDK',
      'GGDK',
      'GGDK',
      'GGDK',
      'GGDK',
      'GGDK',
    ],
    hand: [
      'GGGG....',
      '...GG...',
      '...GG...',
      '....GGGG',
      '....GGGG',
      '...GG...',
      '...GG...',
      'GGGG....',
    ],
    core: [
      [
        '....O....',
        '.O..O..O.',
        '..O.O.O..',
        '...OOO...',
        'OOOOOOOOO',
        '...OOO...',
        '..O.O.O..',
        '.O..O..O.',
        '....O....',
      ],
      [
        '...O.O...',
        '...O.O...',
        'OO.O.O.OO',
        '..OOOOO..',
        '...OOO...',
        '..OOOOO..',
        'OO.O.O.OO',
        '...O.O...',
        '...O.O...',
      ],
    ],
  },
  boxer: {
    title: 'Boxer',
    colors: { S: '#d97757', R: '#e23b3b', D: '#7a1a1f', W: '#ffffff', G: '#d9a520', Y: '#ffd75a', B: '#2f5fd0', K: '#18181b' },
    eye: 'K',
    limb: 'S',
    tips: 'KKKK',
    coreY: 0,
    lensY: 4,
    body: [
      'DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRWWWWWWWWWWWWWWWWWWWWWWWWRRRD',
      'DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD',
      'DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD',
      'DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD',
      'DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD',
      'DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD',
      'DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD',
      'DRRRSSSSSSSSSSSSSSSSSSSSSSSSRRRD',
      'DRRRSSSSSSSGGGGGGGGGGSSSSSSSRRRD',
      'DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD',
      'DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD',
      'DGGGGGGGGGGGYYYRRYYYGGGGGGGGGGGD',
      'DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD',
      'DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD',
      'DBWWBBBBBBBBBBBBBBBBBBBBBBBBWWBD',
      'DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD',
    ],
    lens: [
      '..',
    ],
    leg: [
      'SSSS',
      'SSSS',
      'RRRR',
      'RWWR',
      'RRRR',
      '1111',
    ],
    hand: [
      '.DRRRR..',
      'DRRRRRWW',
      'RRRRRRWW',
      'RRRRRRWW',
      'RRRRRRWW',
      'DRRRRRWW',
      '.DDDDD..',
      '........',
    ],
    core: [
      [
        '...Y...',
        '..YYY..',
        'YYYYYYY',
        '.YYYYY.',
        '.Y...Y.',
      ],
      [
        '...W...',
        '..WWW..',
        'WWWWWWW',
        '.WWWWW.',
        '.W...W.',
      ],
    ],
  },
  weihnachten: {
    title: 'Weihnachtsmann',
    colors: { R: '#d7263d', D: '#7e1022', W: '#ffffff', C: '#d9dde6', K: '#1a1a1f', P: '#f7a8b0', L: '#2e9e4f', G: '#f2c230' },
    eye: 'K',
    limb: 'R',
    tips: 'KKKK',
    coreY: 0,
    lensY: 4,
    body: [
      'CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC',
      'DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD',
      'DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD',
      'DCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRD',
      'DRRRWWWWWWWWWWWWWWWWWWWWWWWWRRRD',
      'DRWWWWWWWWWWWWWWWWWWWWWWWWWWWWRD',
      'DWWWWWWWWWWWDDDDDDDDWWWWWWWWWWWD',
      'DWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWD',
      'DCWWWWWWWWWWWWWWWWWWWWWWWWWWWWCD',
      'DRCWWWWCWWWWWWCWWWWWWCWWWWWWCRRD',
      'DRRCWWCRRCWWWCRRCWWWCRRCWWWCRRRD',
      'DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD',
    ],
    lens: [
      '..........',
      '..........',
      '..........',
      '..........',
      '..........',
      '..........',
      '..........',
      'PP......PP',
      '.PP....PP.',
    ],
    leg: [
      'RRRR',
      'RRRR',
      'WWWW',
      'KKKK',
      'KKKK',
      '1111',
    ],
    hand: [
      '........',
      '.KKKK...',
      'KKKKKWWW',
      'KKKKKWWW',
      'KKKKKWWW',
      'KKKKKWWW',
      '.KKKK...',
      '........',
    ],
    core: [
      [
        '.LL...LL.',
        'LLLL.LLLL',
        '.LLLRLLL.',
        '...RGR...',
      ],
      [
        '.LL...LL.',
        'LLLL.LLLL',
        '.LLGRRLL.',
        '...RRG...',
      ],
    ],
  },
  silvester: {
    title: 'Silvester',
    colors: { N: '#161b3d', G: '#f2c230', Y: '#ffe27a', W: '#ffffff', R: '#f2545b', B: '#7aa7f0', L: '#5cc26a', P: '#e07bd8', M: '#2b3366', A: '#b9c0c9' },
    eye: 'W',
    limb: 'M',
    tips: 'GRBL',
    coreY: 0,
    lensY: 4,
    body: [
      'GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG',
      'GNNRNNNNNNNNNNNNNNNPNNNNNNNNNNNG',
      'GNNNNNNNNNNNLNNNNNNNNNNNNNNBNNNG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNRNG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG',
      'GNYNNNNNNNNNNNNNNNNNNNNNNNNNNNNG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNLNG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG',
      'GNNNNNNNNNNNNNBNNNNNNNNNNNNNNNNG',
      'GNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNG',
      'GNNNNNNNNGGGNGGGNGGGNGGGNNNNNNNG',
      'GNNNNLNNNNNGNGNGNNNGNNNGNNNNNNNG',
      'GNNNNNNNNGGGNGNGNGGGNNGNNNPNNNNG',
      'GNNNNNNNNGNNNGNGNGNNNNGNNNNNNNNG',
      'GNNNNNNNNGGGNGGGNGGGNNGNNNNNNNNG',
      'GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG',
    ],
    lens: [
      '....GG....',
      '...GYYG...',
      'GGGY..YGGG',
      'GY......YG',
      '.GY....YG.',
      '..G....G..',
      '.GY....YG.',
      'GY.GGGG.YG',
      'GGG....GGG',
      '..........',
    ],
    leg: [
      'MMMM',
      'MMMM',
      'MMMM',
      'GGGG',
      '1111',
      '1111',
    ],
    hand: [
      'Y.W.Y...',
      '.YWY....',
      'WWYWW...',
      '.YWYA...',
      'Y.W.AA..',
      '.....AA.',
      '......AA',
      '.......A',
    ],
    core: [
      [
        '....P....',
        '.P..P..P.',
        '..P.Y.P..',
        '...YYY...',
        'PPYYWYYPP',
        '...YYY...',
        '..P.Y.P..',
        '.P..P..P.',
        '....P....',
      ],
      [
        '...Y.Y...',
        'Y..Y.Y..Y',
        '..YYPYY..',
        'YY.PWP.YY',
        '..YPWPY..',
        'YY.PWP.YY',
        '..YYPYY..',
        'Y..Y.Y..Y',
        '...Y.Y...',
      ],
    ],
  },
  pirat: {
    title: 'Pirat',
    colors: { S: '#d97757', K: '#15151a', G: '#d8b54a', W: '#ffffff', R: '#c8323c', A: '#c3cad3', T: '#6b3f1f', P: '#c99a5b' },
    eye: 'K',
    limb: 'S',
    tips: 'TTPT',
    coreY: 0,
    lensY: 4,
    body: [
      'KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK',
      'KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK',
      'KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK',
      'KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK',
      'KGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGK',
      'KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK',
      'KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK',
      'KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK',
      'KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK',
      'KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK',
      'KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK',
      'KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK',
      'KSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSK',
      'KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK',
      'KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK',
      'KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK',
      'KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK',
      'KRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRK',
      'KWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWK',
      'KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK',
    ],
    lens: [
      '..',
    ],
    leg: [
      'KKKK',
      'KKKK',
      'KKKK',
      '1111',
      '1111',
      '1111',
    ],
    hand: [
      '..AAA...',
      '.A...A..',
      '.A......',
      '.A...TTT',
      '..AAATTT',
      '.....TTT',
      '........',
      '........',
    ],
    core: [
      [
        'W.WWW.W',
        '.WWWWW.',
        '.W.W.W.',
        '..WWW..',
      ],
      [
        'W.WWW.W',
        '.WWWWW.',
        '.WW.WW.',
        '..WWW..',
      ],
    ],
  },
  astronaut: {
    title: 'Astronaut',
    colors: { W: '#f4f6fa', A: '#c3cad6', D: '#6f7889', V: '#1b2a55', H: '#4f6fc2', R: '#f2545b', Y: '#ffc83d', L: '#5cc26a', B: '#7aa7f0' },
    eye: 'W',
    limb: 'W',
    tips: 'AAAA',
    coreY: 0,
    lensY: 4,
    body: [
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
      'AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA',
      'AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA',
      'AWWWVVVVVVVVVVVVVVVVVVVVVVVVWWWA',
      'AWVVHHVVVVVVVVVVVVVVVVVVVVVVVVWA',
      'AVVHHVVVVVVVVVVVVVVVVVVVVVVVVVVA',
      'AVHHVVVVVVVVVVVVVVVVVVVVVVVVVVVA',
      'AVHVVVVVVVVVVVVVVVVVVVVVVVVVVVVA',
      'AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA',
      'AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA',
      'AVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVA',
      'AWVVVVVVVVVVVVVVVVVVVVVVVVVVVVWA',
      'AWWWVVVVVVVVVVVVVVVVVVVVVVVVWWWA',
      'AWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWA',
      'AWWWWWWWWWDDDDDDDDDDDDWWWWWWWWWA',
      'AWAAAAAWWWDAAAAAAAAAADWWWWWWWWWA',
      'AWABBBAWWWDARAAYAALAADWWWWWWWWWA',
      'AWAAAAAWWWDAAAAAAAAAADWWWWWWWWWA',
      'AWWWWWWWWWDDDDDDDDDDDDWWWWWWWWWA',
      'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
    ],
    lens: [
      '..',
    ],
    leg: [
      'WWWW',
      'WWWW',
      'AAAA',
      'DDDD',
      '1111',
      '1111',
    ],
    hand: [
      '........',
      '.WWWW...',
      'WWWWWAAA',
      'WWWWWAAA',
      'WWWWWAAA',
      'WWWWWAAA',
      '.WWWW...',
      '........',
    ],
    core: [
      [
        '..R..',
        '.RRR.',
        '..D..',
        '..D..',
      ],
      [
        '..D..',
        '.DDD.',
        '..D..',
        '..D..',
      ],
    ],
  },
  detektiv: {
    title: 'Detektiv',
    colors: { C: '#c9a46a', T: '#9c7a45', B: '#8a6238', D: '#3d2a18', K: '#15151a', G: '#e0be52', L: '#bfe3f5', S: '#d97757', W: '#ffffff', Y: '#fff2b0' },
    eye: 'K',
    limb: 'C',
    tips: 'DDDD',
    coreY: 0,
    lensY: 4,
    body: [
      'DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD',
      'DDBBDDBBDDBBDDBBDDBBDDBBDDBBDDBD',
      'DBDDBBDDBBDDBBDDBBDDBBDDBBDDBBDD',
      'DBDDBBDDBBDDBBDDBBDDBBDDBBDDBBDD',
      'DDBBDDBBDDBBDDBBDDBBDDBBDDBBDDBD',
      'DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD',
      'DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD',
      'DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD',
      'DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD',
      'DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD',
      'DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD',
      'DSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSD',
      'DCCCCCCCCCCCCTTTTTTCCCCCCCCCCCCD',
      'DTCCCCCCCCCCCCTTTTCCCCCCCCCCCCTD',
      'DCTCCCCCCKCCCCCTTCCCCCKCCCCCCTCD',
      'DCCTCCCCCCCCCCCTTCCCCCCCCCCCTCCD',
      'DCCCTCCCCKCCCCCTTCCCCCKCCCCTCCCD',
      'DCCCCTCCCCCCCCCTTCCCCCCCCCTCCCCD',
      'DCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCD',
      'DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD',
    ],
    lens: [
      '..',
    ],
    leg: [
      'KKKK',
      'KKKK',
      'KKKK',
      'KKKK',
      '1111',
      '1111',
    ],
    hand: [
      '.GGGG...',
      'GLLLLG..',
      'GLWLLG..',
      'GLLLLG..',
      '.GGGGD..',
      '.....DD.',
      '......DD',
      '.......D',
    ],
    core: [
      [
        '.GGG.',
        'G...G',
        '...G.',
        '..G..',
        '.....',
        '..G..',
      ],
      [
        '.YYY.',
        'Y...Y',
        '...Y.',
        '..Y..',
        '.....',
        '..Y..',
      ],
    ],
  },
}

const mirror = (rows: Rows): Rows =>
  rows.map(row => [...row].reverse().join(''))
const raised = (rows: Rows): Rows =>
  rows.map((_, y) => rows.map((_, x) => rows[rows.length - 1 - x]?.[y] ?? '.').join(''))

type Shades = {
  base: Rect['color']
  light: Rect['color']
  dark: Rect['color']
  // Runs over him now and then, on the two he earns.
  glint?: Rect['color']
}
const PAINTS: Record<Paint, Shades> = {
  blue: { base: '#5b9df0', light: '#8fc0ff', dark: '#3f7bc9' },
  green: { base: '#5fbf6b', light: '#93e09c', dark: '#43994f' },
  pink: { base: '#f28ab8', light: '#ffb8d6', dark: '#d16696' },
  purple: { base: '#a67df0', light: '#c9adff', dark: '#8058c9' },
  teal: { base: '#3fc1b5', light: '#7fe3da', dark: '#2a968c' },
  gold: { base: '#f7c531', light: '#ffe89a', dark: '#d1951a', glint: '#fff3c4' },
  diamond: { base: '#b9ecff', light: '#ffffff', dark: '#7cc6ea', glint: '#ffffff' },
}
const isPaint = (name: CostumeName): name is Paint => name in PAINTS

const paint = (
  name: Paint,
  all: readonly Rect[],
  body: Rect | undefined,
  tick: number,
): Rect[] => {
  const { base, light, dark, glint } = PAINTS[name]

  return all.flatMap(one => {
    if (one.color !== SKIN) return [one]
    if (one !== body) return [{ ...one, color: glint === undefined ? base : dark }]
    const at = one.x + ((tick * 3) % 90)

    return [
      { ...one, color: base },
      { ...one, h: 2, color: light },
      { ...one, y: one.y + one.h - 3, h: 3, color: dark },
      ...(glint !== undefined && at + 3 <= one.x + one.w
        ? [{ ...one, x: at, w: 3, color: glint }]
        : []),
    ]
  })
}

/** The scene's rectangles dressed, on a grid twice as fine. */
export const dress = (
  name: CostumeName,
  scene: readonly Rect[],
  tick: number,
): Rect[] => {
  const all = scene.map(one => ({
    x: one.x * 2,
    y: one.y * 2,
    w: one.w * 2,
    h: one.h * 2,
    color: one.color,
  }))
  const body = all.find(one => one.color === SKIN && one.w >= 30)
  if (isPaint(name)) return paint(name, all, body, tick)
  if (name === 'original' || body === undefined) return all

  const wear: Costume = COSTUMES[name]
  const out: Rect[] = []
  const fill = (x: number, y: number, w: number, h: number, color: string): void => {
    out.push({ x, y, w, h, color: wear.colors[color] ?? SKIN })
  }
  const put = (rows: Rows, x: number, y: number, tip = '.'): void => {
    // A run that stood in the row above too only grows, to draw less.
    let above = new Map<string, Rect>()
    rows.forEach((row, j) => {
      const here = new Map<string, Rect>()
      for (let i = 0, end = 0; i < row.length; i = end) {
        while (end < row.length && row[end] === row[i]) end += 1
        const color = row[i] === '1' ? tip : (row[i] ?? '.')
        if (color === '.') continue
        const key = `${i} ${end} ${color}`
        const run = above.get(key) ?? {
          x: x + i,
          y: y + j,
          w: end - i,
          h: 0,
          color: wear.colors[color] ?? SKIN,
        }
        if (run.h === 0) out.push(run)
        run.h += 1
        here.set(key, run)
      }
      above = here
    })
  }

  const isLeg = (one: Rect): boolean => one.color === SKIN && one.w === 4
  const isEye = (one: Rect): boolean => one.color === DARK && one.y >= body.y
  const legs = all.filter(isLeg)
  const under = body.y + body.h
  if (wear.edge !== undefined) {
    for (const one of legs) fill(one.x - 1, one.y, one.w + 2, one.h, wear.edge)
  }
  if (wear.bar !== undefined) {
    for (const [one, two] of [legs.slice(0, 2), legs.slice(2, 4)]) {
      if (one === undefined || two === undefined) continue
      const w = two.x + 8 - one.x
      if (wear.edge !== undefined) fill(one.x - 3, under, w + 2, 3, wear.edge)
      fill(one.x - 2, under, w, 2, wear.bar)
    }
  }

  let leg = 0
  for (const one of all) {
    if (one === body) {
      fill(one.x, one.y, one.w, one.h, wear.limb)
      // However much of him shows, his outline stays closed.
      put(
        Array.from({ length: one.h }, (_, y) => {
          const at = one.h > 20 ? Math.floor((y * 20) / one.h) : Math.min(y, 18)
          const line = wear.body[y === one.h - 1 ? 19 : at] ?? ''
          // Wider than his clothes, he stretches them.
          const row =
            one.w <= line.length
              ? line
              : Array.from({ length: one.w }, (_, x) => line[Math.floor((x * line.length) / one.w)]).join('')
          return row.slice(0, one.w - 1) + row.slice(-1)
        }),
        one.x,
        one.y,
      )
      const eyes = all.filter(isEye)
      const middle = one.x + one.w / 2
      const left = eyes.filter(eye => eye.x + eye.w / 2 < middle)
      const right = eyes.filter(eye => eye.x + eye.w / 2 >= middle)
      const from = (some: readonly Rect[]): number => Math.min(...some.map(eye => eye.x))
      const to = (some: readonly Rect[]): number => Math.max(...some.map(eye => eye.x + eye.w))
      const put2 = (rows: Rows, sum: number, y: number): void =>
        put(rows, Math.floor(sum / 2) - Math.floor((rows[0]?.length ?? 0) / 2), one.y + y)
      put2(wear.core[Math.floor(tick / 4) % 2] ?? [], to(left) + from(right), wear.coreY)
      for (const eye of [left, right]) put2(wear.lens, from(eye) + to(eye), wear.lensY)
    } else if (isLeg(one)) {
      fill(one.x, one.y, one.w, one.h, wear.limb)
      const rows = wear.leg.slice(-Math.min(one.h, 6))
      put(rows, one.x, one.y + one.h - rows.length, wear.tips[leg % 4])
      leg += 1
    } else if (one.color === SKIN) {
      const isLeft = one.x + one.w / 2 < body.x + body.w / 2
      const isRaised = one.h >= 10 && one.y <= body.y
      const reach = isRaised ? 4 : 7
      const hand = isRaised ? raised(wear.hand) : wear.hand
      put(
        isLeft ? hand : mirror(hand),
        isLeft ? body.x - reach : body.x + body.w + reach - 8,
        isRaised ? one.y - 2 : one.y + Math.floor(one.h / 2) - 4,
      )
    } else if (isEye(one)) fill(one.x, one.y, one.w, one.h, wear.eye)
    else out.push(one)
  }

  return out
}
