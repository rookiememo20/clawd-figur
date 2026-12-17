// Costumes: what Clawd wears over the rectangles of the scene. Pictures are
// rows of letters on a grid twice as fine as the scene's, each letter a colour,
// a dot see-through, and 1 the brush colour of that leg.
globalThis.clawdCostumes = (() => {
  const SKIN = '#d97757'
  const DARK = '#1f1411'

  const COSTUMES = {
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
  }

  const mirror = (rows) =>
    rows.map(row => [...row].reverse().join(''))
  const raised = (rows) =>
    rows.map((_, y) => rows.map((_, x) => rows[rows.length - 1 - x][y]).join(''))

  /** The scene's rectangles dressed, on a grid twice as fine. */
  const dress = (
    name,
    scene,
    tick,
  ) => {
    const all = scene.map(one => ({
      x: one.x * 2,
      y: one.y * 2,
      w: one.w * 2,
      h: one.h * 2,
      color: one.color,
    }))
    const body = all.find(one => one.color === SKIN && one.w >= 30)
    if (COSTUMES[name] === undefined || body === undefined) return all

    const wear = COSTUMES[name]
    const out = []
    const fill = (x, y, w, h, color) => {
      out.push({ x, y, w, h, color: wear.colors[color] })
    }
    const put = (rows, x, y, tip = '.') => {
      // A run that stood in the row above too only grows, to draw less.
      let above = new Map()
      rows.forEach((row, j) => {
        const here = new Map()
        for (let i = 0, end = 0; i < row.length; i = end) {
          while (end < row.length && row[end] === row[i]) end += 1
          const color = row[i] === '1' ? tip : row[i]
          if (color === '.') continue
          const key = `${i} ${end} ${color}`
          const run = above.get(key) ?? {
            x: x + i,
            y: y + j,
            w: end - i,
            h: 0,
            color: wear.colors[color],
          }
          if (run.h === 0) out.push(run)
          run.h += 1
          here.set(key, run)
        }
        above = here
      })
    }

    const isLeg = (one) => one.color === SKIN && one.w === 4
    const isEye = (one) => one.color === DARK && one.y >= body.y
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
            const row = wear.body[y === one.h - 1 ? 19 : Math.min(y, 18)]
            return row.slice(0, one.w - 1) + row.slice(-1)
          }),
          one.x,
          one.y,
        )
        const eyes = all.filter(isEye)
        const middle = one.x + one.w / 2
        const left = eyes.filter(eye => eye.x + eye.w / 2 < middle)
        const right = eyes.filter(eye => eye.x + eye.w / 2 >= middle)
        const from = (some) => Math.min(...some.map(eye => eye.x))
        const to = (some) => Math.max(...some.map(eye => eye.x + eye.w))
        const put2 = (rows, sum, y) =>
          put(rows, Math.floor(sum / 2) - Math.floor(rows[0].length / 2), one.y + y)
        put2(wear.core[Math.floor(tick / 4) % 2], to(left) + from(right), wear.coreY)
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

  return { dress, COSTUMES }
})()
