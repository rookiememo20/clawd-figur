import type { Accessory, Battery, Extras, Mood, Season, Thing } from '../types'

// The canvas in sprite pixels, and the room it takes in character cells: a
// cell is a bit over twice as tall as wide, so a pixel comes out square.
export const WIDTH = 28
export const HEIGHT = 22
export const COLUMNS = 14
export const ROWS = 5
export const TICK_MS = 150
/** The room of one thing beside him, in cells. */
export const YARD = 4

/** A mood, or what he does under the pointer. */
export type Pose = Mood | 'petted' | 'angry' | 'held' | 'dizzy' | 'walk' | 'eat' | 'round' | 'kick'

export type Rect = {
  x: number
  y: number
  w: number
  h: number
  color: `#${string}`
}

const SKIN = '#d97757'
const DARK = '#1f1411'
const BLUE = '#7aa7f0'
const RED = '#f2545b'
const YELLOW = '#ffc83d'
const GREEN = '#5cc26a'

const rect = (
  x: number,
  y: number,
  w: number,
  h: number,
  color: Rect['color'] = SKIN,
): Rect => ({ x, y, w, h, color })

const shift = (rects: readonly Rect[], dx: number, dy: number): Rect[] =>
  rects.map(one => ({ ...one, x: one.x + dx, y: one.y + dy }))

const BODY = rect(6, 9, 16, 10)
// The legs reach up under the body, so no seam shows between them.
const LEGS = [7, 10, 16, 19].map(x => rect(x, 17, 2, 5))
const SPLAYED = [
  ...[6, 10, 16, 20].map(x => rect(x, 17, 2, 4)),
  ...[5, 9, 17, 21].map(x => rect(x, 21, 2, 1)),
]
const ARMS = [rect(4, 13, 3, 3), rect(21, 13, 3, 3)]
const ARMS_HIGH = [rect(4, 8, 3, 5), rect(21, 8, 3, 5)]

const eyes = (y: number, w: number, h: number): Rect[] => [
  rect(w === 3 ? 8 : 9, y, w, h, DARK),
  rect(17, y, w, h, DARK),
]
const OPEN = eyes(12, 2, 3)
const SHUT = eyes(14, 3, 1)
const WIDE = eyes(11, 3, 5)
const HAPPY = [8, 16].flatMap(x => [
  rect(x + 1, 12, 2, 1, DARK),
  rect(x, 13, 1, 1, DARK),
  rect(x + 3, 13, 1, 1, DARK),
])

const LAPTOP = [
  rect(8, 16, 12, 5, '#8e9bb3'),
  rect(13, 17, 2, 2, '#f6e6d8'),
  rect(8, 20, 12, 1, '#5d6a84'),
  rect(3, 21, 22, 1, '#8e9bb3'),
]

const letterZ = (x: number, y: number, size: number): Rect[] => [
  rect(x, y, size, 1, BLUE),
  ...Array.from({ length: size - 2 }, (_, i) =>
    rect(x + size - 2 - i, y + 1 + i, 1, 1, BLUE),
  ),
  rect(x, y + size - 1, size, 1, BLUE),
]

const CONFETTI = [
  rect(2, 5, 1, 1, YELLOW),
  rect(6, 2, 1, 1, RED),
  rect(10, 0, 1, 1, BLUE),
  rect(18, 1, 1, 1, GREEN),
  rect(22, 3, 1, 1, YELLOW),
  rect(26, 6, 1, 1, RED),
  rect(1, 12, 1, 1, BLUE),
  rect(26, 14, 1, 1, GREEN),
]

const GREY = '#8e9bb3'
const SLATE = '#5d6a84'
const BATTERY = [
  rect(9, 2, 9, 5, GREY),
  rect(18, 3, 1, 3, GREY),
  rect(10, 3, 7, 3, DARK),
]
const TIRED = [8, 16].flatMap(x => [
  rect(x, 15, 4, 1, DARK),
  rect(x + 1, 16, 2, 1, DARK),
])
const CLEANER = [
  rect(9, 11, 2, 3, SLATE),
  rect(7, 12, 3, 3, RED),
  rect(6, 14, 3, 3, RED),
  rect(5, 16, 3, 2, RED),
  rect(4, 18, 3, 2, SLATE),
  rect(1, 20, 8, 2, GREY),
]
// Lines of the chat, each from its own place down into the nozzle.
const LINES = [
  rect(0, 0, 6, 1, BLUE),
  rect(7, 0, 6, 1, YELLOW),
  rect(0, 5, 6, 1, GREEN),
  rect(4, 3, 6, 1, RED),
]

const heart = (x: number, y: number): Rect[] => [
  rect(x, y, 2, 1, RED),
  rect(x + 3, y, 2, 1, RED),
  rect(x, y + 1, 5, 1, RED),
  rect(x + 1, y + 2, 3, 1, RED),
  rect(x + 2, y + 3, 1, 1, RED),
]
const FROWN = [
  rect(8, 11, 2, 1, DARK),
  rect(10, 12, 2, 1, DARK),
  rect(9, 13, 2, 2, DARK),
  rect(18, 11, 2, 1, DARK),
  rect(16, 12, 2, 1, DARK),
  rect(17, 13, 2, 2, DARK),
]
const FUME = [
  rect(21, 3, 2, 1, RED),
  rect(22, 1, 1, 2, RED),
  rect(24, 3, 2, 1, RED),
  rect(24, 1, 1, 2, RED),
  rect(21, 5, 2, 1, RED),
  rect(22, 6, 1, 2, RED),
  rect(24, 5, 2, 1, RED),
  rect(24, 6, 1, 2, RED),
]
const CROSSED = [8, 17].flatMap(x => [
  rect(x, 13, 1, 1, DARK),
  rect(x + 2, 13, 1, 1, DARK),
  rect(x + 1, 14, 1, 1, DARK),
  rect(x, 15, 1, 1, DARK),
  rect(x + 2, 15, 1, 1, DARK),
])

const WHITE = '#ffffff'
const GLASS = '#cfe6ff'
const WOOD = '#9a6232'
const BRICK = '#c4553d'
const SOOT = '#3a3633'
const SMOKE = '#8b8781'
const ORANGE = '#f28c28'

const MAGNIFIER = [
  rect(15, 10, 6, 1, SLATE),
  rect(15, 15, 6, 1, SLATE),
  rect(14, 11, 1, 4, SLATE),
  rect(21, 11, 1, 4, SLATE),
  rect(15, 11, 6, 4, GLASS),
  rect(17, 11, 3, 4, '#2b1d18'),
  rect(17, 11, 1, 1, WHITE),
  rect(21, 15, 2, 2, WOOD),
  rect(23, 17, 2, 2, WOOD),
]
const HELMET = [
  rect(5, 6, 10, 1, YELLOW),
  rect(4, 7, 12, 2, YELLOW),
  rect(9, 5, 2, 4, '#e0a91f'),
  rect(2, 9, 16, 1, '#e0a91f'),
]
// Bottom row first, each brick from the ground up.
const BRICKS = [0, 1, 2, 3].flatMap(row =>
  (row % 2 === 0 ? [22, 25] : [23.5]).map(x => rect(x, 20 - row * 3, 2.5, 2.5, BRICK)),
)
export const cookie = (x: number, y: number, w = 6): Rect[] => [
  rect(x + 1, y, Math.max(1, w - 2), 1, '#d9a05b'),
  rect(x, y + 1, w, 3, '#d9a05b'),
  rect(x + 1, y + 4, Math.max(1, w - 2), 1, '#c98a4b'),
  rect(x + 1, y + 1, 1, 1, '#5a2a1c'),
  ...(w > 3 ? [rect(x + 3, y + 2, 1, 1, '#5a2a1c')] : []),
  ...(w > 4 ? [rect(x + 4, y + 1, 1, 1, '#5a2a1c'), rect(x + 2, y + 3, 1, 1, '#5a2a1c')] : []),
]
const flask = (color: Rect['color'], tick: number): Rect[] => [
  rect(12, 13, 4, 1, GLASS),
  rect(13, 14, 2, 2, GLASS),
  rect(12, 16, 4, 1, GLASS),
  rect(11, 17, 6, 1, color),
  rect(10, 18, 8, 4, color),
  rect(11 + (tick % 3) * 2, 19, 1, 1, WHITE),
  rect(15 - (tick % 2) * 3, 20, 1, 1, WHITE),
]

/**
 * Clawd in a mood at a tick, back to front. Tick 0 is also the still picture
 * for a person who asked for less motion, so it must look finished.
 */
export const scene = (mood: Pose, tick: number, beat = tick): Rect[] => {
  switch (mood) {
    case 'idle': {
      const bob = Math.floor(tick / 10) % 2
      const face = tick % 30 === 29 ? SHUT : OPEN

      return [...LEGS, ...shift([BODY, ...ARMS, ...face], 0, bob)]
    }
    case 'asleep': {
      // Flat on the ground, legs tucked in.
      const breath = Math.floor(tick / 12) % 2
      const rise = Math.floor(tick / 5) % 4

      return [
        rect(6, 12 + breath, 16, 10 - breath),
        ...shift([...ARMS, ...SHUT], 0, 3),
        ...letterZ(20, 8 - Math.min(rise, 1), 3),
        ...(rise === 3 ? [] : letterZ(23, 2 - Math.min(rise, 1), 4)),
      ]
    }
    case 'work': {
      const tap = tick % 2

      return [
        ...LEGS,
        BODY,
        ...shift(OPEN, Math.floor(tick / 8) % 2, 0),
        ...LAPTOP,
        rect(4, 17 - tap, 3, 3),
        rect(21, 16 + tap, 3, 3),
      ]
    }
    case 'cheer': {
      const jump = [0, 2, 3, 1][tick % 4] ?? 0
      const bits = CONFETTI.map((bit, i) => ({
        ...bit,
        y: bit.y + ((tick + i * 2) % 7),
      }))

      return [
        ...bits,
        ...shift([...LEGS, BODY, ...ARMS_HIGH, ...HAPPY], 0, -jump),
      ]
    }
    case 'shock': {
      const alarm =
        tick % 6 < 4 ? [rect(25, 1, 2, 3, RED), rect(25, 5, 2, 1, RED)] : []

      return [
        ...shift([...SPLAYED, BODY, ...ARMS_HIGH, ...WIDE], tick % 2, 0),
        ...alarm,
      ]
    }
    case 'wave': {
      const arm =
        Math.floor(tick / 2) % 2 === 0 ? rect(21, 7, 3, 6) : rect(21, 11, 5, 2)

      return [...LEGS, BODY, rect(4, 13, 3, 3), arm, ...OPEN]
    }
    case 'spent': {
      // He shakes his head for a while, then only breathes.
      const beat = tick % 28
      const turn = beat < 16 ? ([-1, -2, -1, 0, 1, 2, 1, 0][beat % 8] ?? 0) : 0
      const sag = beat >= 16 && Math.floor(beat / 4) % 2 === 1 ? 1 : 0
      const low = Math.floor(tick / 4) % 2 === 0 ? [rect(10, 3, 1, 3, RED)] : []
      const head = [
        rect(6, 12 + sag, 16, 8 - sag),
        rect(4, 16 + sag, 3, 5 - sag),
        rect(21, 16 + sag, 3, 5 - sag),
      ]

      return [
        ...BATTERY,
        ...low,
        ...LEGS.map(one => rect(one.x, 18, 2, 4)),
        ...shift(head, turn, 0),
        rect(25, 10 + (Math.floor(tick / 2) % 6), 1, 2, BLUE),
        ...shift(TIRED, Math.trunc((turn * 3) / 2), sag),
      ]
    }
    case 'petted': {
      // He leans into the hand, and hearts rise from him in turn.
      const lean = Math.floor(tick / 3) % 2
      const hearts = [6, 13, 21].flatMap((x, i) => {
        const way = (tick + i * 3) % 9

        return way > 5 ? [] : heart(x + (way % 2), 5 - way)
      })

      return [
        ...LEGS,
        ...shift([BODY, ...ARMS, ...HAPPY], 0, lean),
        ...[6, 20].map(x => rect(x + (x === 6 ? 1 : 0), 15 + lean, 1, 1, RED)),
        ...hearts,
      ]
    }
    case 'angry': {
      const turn = [-1, 0, 1, 0][tick % 4] ?? 0

      return [
        ...LEGS,
        ...shift([BODY, ...ARMS, ...FROWN], turn, 0),
        ...(tick % 6 < 4 ? FUME : []),
      ]
    }
    case 'held':
      // Hangs by the pointer and kicks.
      return [
        ...LEGS.map((one, i) => rect(one.x, 17, 2, 3 + ((i + tick) % 2) * 2)),
        ...shift([BODY, ...ARMS_HIGH, ...WIDE], 0, 0),
      ]
    case 'dizzy': {
      const stars = [0, 1, 2].map(i => {
        const way = (tick + i * 4) % 12
        const x = way < 6 ? 5 + way * 3 : 5 + (12 - way) * 3

        return rect(x, way < 6 ? 7 : 4, 2, 2, i === 1 ? BLUE : YELLOW)
      })

      return [
        ...SPLAYED,
        rect(6, 11, 16, 8),
        ...shift(ARMS, 0, 3),
        ...CROSSED,
        ...stars,
      ]
    }
    case 'walk': {
      // Home is to his left, on the person's right.
      const hop = tick % 2

      return [
        ...LEGS.map((one, i) => rect(one.x + ((i + tick) % 2), 17, 2, 5 - ((i + tick) % 2))),
        ...shift([BODY, ...ARMS], 0, -hop),
        ...shift(OPEN, 1, -hop),
      ]
    }
    case 'search': {
      // To and fro, with a big eye behind the glass.
      const way = Math.floor(tick / 2) % 12
      const dx = way < 6 ? way - 3 : 9 - way
      const step = tick % 2

      return shift(
        [
          ...LEGS.map((one, i) => rect(one.x, 17, 2, 5 - ((i + step) % 2))),
          BODY,
          rect(4, 13, 3, 3),
          ...OPEN,
          ...MAGNIFIER,
          rect(22, 17, 3, 3),
        ],
        dx,
        0,
      )
    }
    case 'surf': {
      const rise = [0, 1, 2, 1][Math.floor(tick / 2) % 4] ?? 0
      const run = tick % 8
      const wave = Array.from({ length: 5 }, (_, i) => {
        const x = ((i * 7 - run + 35) % 35) - 4

        return [rect(x, 20, 4, 2, BLUE), rect(x, 19, 2, 1, WHITE)]
      })

      return [
        rect(0, 21, 28, 1, '#4f7fd0'),
        ...wave.flat().filter(one => one.x >= 0 && one.x + one.w <= WIDTH),
        ...shift(
          [
            ...[8, 11, 15, 18].map(x => rect(x, 15, 2, 4)),
            rect(6, 7, 16, 9),
            rect(3, 10 - (tick % 2), 4, 3),
            rect(21, 9 + (tick % 2), 4, 3),
            ...eyes(10, 2, 3),
            rect(3, 18, 22, 2, YELLOW),
            rect(5, 19, 18, 1, RED),
          ],
          0,
          -rise + 1,
        ),
        rect(26 - (tick % 3), 15 - rise, 1, 1, WHITE),
        rect(25, 12 + (tick % 4), 1, 1, GLASS),
      ]
    }
    case 'build':
    case 'wreck': {
      // A wall goes up beside him, or comes down.
      const hit = tick % 4 < 2
      const done = Math.floor(tick / 4) % 8
      const count = mood === 'build' ? Math.min(done + 1, 6) : Math.max(6 - done, 0)
      const loose =
        mood === 'wreck' && count < 6
          ? [rect(22 + (tick % 4), 12 + (tick % 4) * 2, 2, 2, BRICK)]
          : []

      return [
        ...BRICKS.slice(0, count),
        ...loose,
        ...shift([...LEGS, BODY, rect(4, 13, 3, 3), ...OPEN], -4, 0),
        ...HELMET,
        ...(hit
          ? [rect(17, 13, 3, 3), rect(19, 12, 3, 1, WOOD), rect(21, 10, 2, 5, SLATE)]
          : [rect(17, 9, 3, 4), rect(18, 6, 1, 4, WOOD), rect(16, 4, 5, 2, SLATE)]),
      ]
    }
    case 'lab': {
      const colors: Rect['color'][] = [BLUE, '#c77dff', RED, ORANGE]
      const color = colors[Math.floor(tick / 5) % 4] ?? BLUE
      const bubbles = [0, 1, 2].map(i => {
        const way = (tick + i * 3) % 9

        return rect(12 + ((i * 2 + way) % 4), 11 - way, i === 1 ? 2 : 1, i === 1 ? 2 : 1, color)
      })

      return [
        ...LEGS,
        BODY,
        ...shift(OPEN, 0, -2),
        rect(5, 16 + (tick % 2), 4, 3),
        rect(19, 17 - (tick % 2), 4, 3),
        ...flask(color, tick),
        ...bubbles,
      ]
    }
    case 'glow': {
      const jump = tick % 4 === 1 ? 1 : 0
      const rays = [
        [1, 8],
        [3, 3],
        [13, 1],
        [23, 3],
        [26, 8],
      ].filter((_, i) => (i + tick) % 2 === 0)

      return [
        ...rays.map(([x = 0, y = 0]) => rect(x, y, 2, 2, GREEN)),
        ...LEGS,
        ...shift([BODY, ...shift(HAPPY, 0, -2)], 0, -jump),
        rect(5, 16, 4, 3),
        rect(19, 16, 4, 3),
        ...flask(GREEN, tick),
      ]
    }
    case 'puff': {
      const way = tick % 10
      const clouds = [
        rect(6 - (way % 3), 5 - Math.floor(way / 3), 5, 4, SMOKE),
        rect(12, 3 - Math.floor(way / 4), 6, 5, '#a5a19b'),
        rect(18 + (way % 3), 5 - Math.floor(way / 3), 4, 4, SMOKE),
      ]

      return [
        ...SPLAYED,
        BODY,
        rect(4, 14, 3, 3),
        rect(21, 14, 3, 3),
        ...[7, 11, 14, 18].map((x, i) => rect(x, 8 - (i % 2), 2, 2, SOOT)),
        rect(6, 9, 16, 1, SOOT),
        rect(6, 10, 4, 2, SOOT),
        rect(18, 15, 4, 3, SOOT),
        rect(7, 16, 3, 2, SOOT),
        rect(13, 13, 2, 2, SOOT),
        ...(tick % 8 === 7 ? SHUT : WIDE.map(one => ({ ...one, color: WHITE as Rect['color'] }))),
        ...(tick % 8 === 7 ? [] : [rect(9, 13, 1, 2, DARK), rect(18, 13, 1, 2, DARK)]),
        ...clouds,
      ]
    }
    case 'yoyo': {
      const long = [0, 2, 4, 6, 7, 6, 4, 2][tick % 8] ?? 0

      return [
        ...LEGS,
        BODY,
        rect(4, 13, 3, 3),
        rect(21, 10, 4, 3),
        ...shift(OPEN, 1, long > 4 ? 1 : 0),
        rect(24, 13, 1, long, WHITE),
        rect(23, 12 + long, 4, 3, RED),
        rect(24, 13 + long, 2, 1, YELLOW),
      ]
    }
    case 'fish': {
      const way = tick % 60
      const hasBite = way >= 44
      const dip = way >= 38 && way < 44 ? way % 2 : 0
      const up = hasBite ? Math.min(way - 43, 6) : 0

      return [
        ...shift([...LEGS, BODY, rect(4, 13, 3, 3), ...(hasBite ? HAPPY : OPEN)], -5, 0),
        rect(16, 12, 3, 3),
        rect(18, 10, 2, 2, WOOD),
        rect(20, 8, 2, 2, WOOD),
        rect(22, 6, 2, 2, WOOD),
        rect(24, 4, 2, 2, WOOD),
        rect(25, 6, 1, 12 - up + dip, WHITE),
        ...(hasBite
          ? [
              rect(23, 18 - up, 5, 3, BLUE),
              rect(22, 17 - up + (tick % 2), 1, 5 - (tick % 2) * 2, BLUE),
              rect(26, 19 - up, 1, 1, WHITE),
            ]
          : [rect(24, 18 + dip, 3, 2, RED), rect(24, 20 + dip, 3, 1, WHITE)]),
      ]
    }
    case 'dance': {
      const step = Math.floor(tick / 2) % 4
      const sway = [-1, 0, 1, 0][step] ?? 0
      const drop = step % 2
      const isLeft = step < 2
      const notes = [0, 1].flatMap(i => {
        const way = (tick + i * 6) % 12
        const x = (i === 0 ? 2 : 24) + (Math.floor(way / 3) % 2)
        const y = 8 - Math.floor((way * 8) / 12)

        return [
          rect(x + 1, y, 1, 4, i === 0 ? BLUE : YELLOW),
          rect(x + 2, y, 1, 2, i === 0 ? BLUE : YELLOW),
          rect(x, y + 3, 2, 2, i === 0 ? BLUE : YELLOW),
        ]
      })

      return [
        ...LEGS.map((one, i) =>
          (i < 2) === isLeft && drop === 0 ? rect(one.x, 17, 2, 4) : one,
        ),
        ...shift(
          [
            BODY,
            isLeft ? rect(3, 7, 3, 5) : rect(3, 15, 3, 3),
            isLeft ? rect(22, 15, 3, 3) : rect(22, 7, 3, 5),
            ...HAPPY,
            rect(6, 7, 16, 2, SLATE),
            rect(4, 10, 3, 5, RED),
            rect(21, 10, 3, 5, RED),
            rect(5, 8, 1, 2, SLATE),
            rect(22, 8, 1, 2, SLATE),
          ],
          sway,
          drop,
        ),
        ...notes,
      ]
    }
    case 'study': {
      // His eyes go along the lines, and now and then he turns the page.
      const look = Math.floor(tick / 4) % 2
      const turn = tick % 48
      const rims = [7, 15].flatMap(x => [
        rect(x, 10, 6, 1, SLATE),
        rect(x, 15, 6, 1, SLATE),
        rect(x, 11, 1, 4, SLATE),
        rect(x + 5, 11, 1, 4, SLATE),
      ])

      return [
        ...LEGS,
        BODY,
        ...shift([rect(9, 12, 2, 3, DARK), rect(17, 12, 2, 3, DARK)], look, 0),
        ...rims,
        rect(13, 12, 2, 1, SLATE),
        rect(6, 17, 16, 5, '#4f7fd0'),
        rect(7, 16, 7, 5, WHITE),
        rect(14, 16, 7, 5, '#e6e9f0'),
        ...[17, 19].flatMap(y => [rect(8, y, 5, 1, GREY), rect(15, y, 5, 1, GREY)]),
        ...(turn > 43 ? [rect(20 - (turn - 43) * 3, 14, 3, 6, WHITE)] : []),
        rect(4, 17, 3, 3),
        rect(21, 17, 3, 3),
      ]
    }
    case 'kick':
      return [
        rect(3, 16, 2, 4),
        ...LEGS.slice(1),
        ...shift([BODY, ...ARMS, ...OPEN], 1, 0),
      ]
    case 'levelup':
      return scene('cheer', tick)
    case 'eat': {
      // Four bites, then he licks his lips.
      const bite = Math.min(4, Math.floor(beat / 2))
      const chew = beat % 2
      const crumbs = beat % 3 === 0 ? [] : [rect(9 + (beat % 4) * 3, 19, 1, 1, '#c98a4b')]

      return [
        ...LEGS,
        BODY,
        ...shift(HAPPY, 0, -1),
        rect(12, 16, 4, 1 + chew, '#5a2a1c'),
        ...(bite < 4 ? cookie(12 + bite, 14, 6 - bite) : []),
        rect(7, 15, 4, 3),
        rect(17, 15, 4, 3),
        ...crumbs,
      ]
    }
    case 'round': {
      // Far too many. He sways, and hiccups.
      const sway = [0, 1, 0, -1][Math.floor(tick / 3) % 4] ?? 0
      const hick = tick % 14 === 0 ? 1 : 0

      return [
        ...[9, 17].map(x => rect(x, 20, 2, 2)),
        rect(3 + sway, 5 - hick, 22, 16 + hick),
        rect(1 + sway, 12, 3, 3),
        rect(24 + sway, 12, 3, 3),
        ...shift([rect(8, 10, 3, 1, DARK), rect(17, 10, 3, 1, DARK)], sway, -hick),
        rect(12 + sway, 14, 4, 1, '#5a2a1c'),
      ]
    }
    case 'vacuum': {
      // The lines shrink on their way in, and each one swells him a little.
      const push = Math.floor(tick / 2) % 2
      const gulp = tick % 4 === 3 ? 1 : 0
      const bits = LINES.map((line, i) => {
        const way = Math.floor(((tick + i * 4) % 16) / 2)

        return {
          ...line,
          x: line.x + Math.trunc(((2 - line.x) * way) / 7),
          y: line.y + Math.trunc(((19 - line.y) * way) / 7),
          w: 6 - Math.floor((way * 5) / 7),
        }
      })

      return [
        ...bits,
        ...shift(CLEANER, -push, 0),
        ...[13, 16, 21, 24].map(x => rect(x, 17, 2, 5)),
        rect(12, 9 - gulp, 15, 10 + gulp),
        rect(10 - push, 12, 3 + push, 3),
        rect(14, 12, 2, 3, DARK),
        rect(21, 12, 2, 3, DARK),
      ]
    }
  }
}

const BROWN = '#3b2416'
const PINK = '#ff9ecb'

const wearing = (one: Accessory, t: number): Rect[] => {
  switch (one) {
    case 'party hat':
      return [
        rect(10, t - 1, 8, 1, YELLOW),
        rect(11, t - 3, 6, 2, RED),
        rect(12, t - 5, 4, 2, BLUE),
        rect(13, t - 7, 2, 2, YELLOW),
      ]
    case 'sunglasses':
      return [
        rect(6, t + 2, 16, 1, DARK),
        rect(7, t + 3, 6, 3, DARK),
        rect(15, t + 3, 6, 3, DARK),
        rect(8, t + 3, 2, 1, '#6f7c96'),
        rect(16, t + 3, 2, 1, '#6f7c96'),
      ]
    case 'scarf':
      return [
        rect(5, t + 7, 18, 2, GREEN),
        ...[7, 11, 15, 19].map(x => rect(x, t + 7, 2, 2, '#3f9950')),
        rect(8, t + 9, 3, 3, GREEN),
        rect(8, t + 11, 3, 1, WHITE),
      ]
    case 'bow':
      return [
        rect(7, t - 3, 3, 4, RED),
        rect(12, t - 3, 3, 4, RED),
        rect(10, t - 2, 2, 2, '#b83a41'),
      ]
    case 'moustache':
      return [
        rect(10, t + 7, 8, 2, BROWN),
        rect(8, t + 6, 2, 2, BROWN),
        rect(18, t + 6, 2, 2, BROWN),
      ]
    case 'flower':
      return [
        rect(17, t - 4, 2, 6, PINK),
        rect(15, t - 2, 6, 2, PINK),
        rect(17, t - 2, 2, 2, YELLOW),
        rect(21, t, 2, 1, GREEN),
      ]
    case 'propeller cap':
      return [
        rect(7, t - 2, 14, 2, BLUE),
        rect(9, t - 4, 10, 2, RED),
        rect(13, t - 4, 2, 4, YELLOW),
        rect(4, t - 1, 4, 1, '#4f7fd0'),
        rect(13, t - 6, 2, 2, SLATE),
      ]
    case 'monocle':
      return [
        rect(16, t + 2, 4, 1, YELLOW),
        rect(16, t + 6, 4, 1, YELLOW),
        rect(15, t + 3, 1, 3, YELLOW),
        rect(20, t + 3, 1, 3, YELLOW),
        rect(20, t + 7, 1, 2, YELLOW),
      ]
  }
}
/** Headphones on his head, wherever this pose has it. */
export const headphones = (him: readonly Rect[]): Rect[] => {
  const body = him.find(one => one.color === SKIN && one.w >= 14 && one.h >= 8)
  if (body === undefined) return []
  const { x, y, w } = body

  return [
    rect(x, y - 2, w, 2, SLATE),
    rect(x - 1, y - 1, 1, 2, SLATE),
    rect(x + w, y - 1, 1, 2, SLATE),
    rect(x - 2, y + 1, 3, 5, RED),
    rect(x + w - 1, y + 1, 3, 5, RED),
  ]
}

const ON_HEAD: readonly string[] = ['party hat', 'bow', 'flower', 'propeller cap']
const LOW: readonly string[] = ['scarf', 'moustache']

/** The season around him, drawn behind him. */
export const weather = (mood: Pose, tick: number, season: Season | 'none'): Rect[] => {
  if (season === 'none' || (mood !== 'idle' && mood !== 'asleep')) return []
  if (season === 'summer') {
    if (mood === 'asleep') return []
    const isOut = Math.floor(tick / 4) % 2 === 0

    return [
      rect(22, 1, 4, 4, YELLOW),
      ...(isOut
        ? [rect(23, 0, 2, 6, YELLOW), rect(21, 2, 6, 2, YELLOW)]
        : [rect(21, 0, 1, 1, YELLOW), rect(26, 0, 1, 1, YELLOW), rect(21, 5, 1, 1, YELLOW), rect(26, 5, 1, 1, YELLOW)]),
    ]
  }
  const isSnow = season === 'winter'
  const colors: readonly Rect['color'][] = isSnow
    ? [WHITE, GLASS]
    : season === 'spring'
      ? [PINK, '#ffd1e6']
      : [ORANGE, '#c4553d', '#b5833a']
  const falling = [1, 6, 11, 17, 22, 26].slice(isSnow ? 0 : 1).map((x, i) => {
    const way = (Math.floor(tick / 2) + i * 9) % 24
    const drift = Math.floor(way / 3) % 2
    const color = colors[i % colors.length] ?? WHITE

    return rect(Math.min(26, x + drift), Math.min(21, way), isSnow ? 1 : 2, 1, color)
  })

  return isSnow
    ? [...falling, rect(1, 21, 4, 1, WHITE), rect(23, 21, 4, 1, WHITE)]
    : falling
}

/** One thing beside him, on a ground of 8 by 22. `hop` is the joy it has left. */
export const standing = (
  thing: Thing,
  tick: number,
  stage: number,
  hop: number,
  isAsleep: boolean,
): Rect[] => {
  if (thing === 'gift') {
    const t = tick % 24
    const dx = t < 6 ? (t % 2) : 0

    return shift(
      [
        rect(0, 17, 7, 5, RED),
        rect(0, 16, 7, 2, '#ff7a80'),
        rect(3, 16, 1, 6, YELLOW),
        rect(1, 14, 2, 2, YELLOW),
        rect(4, 14, 2, 2, YELLOW),
      ],
      dx,
      t < 6 && t % 3 === 1 ? -1 : 0,
    )
  }
  if (thing === 'pumpkin') {
    const glow: Rect['color'] = tick % 9 === 4 ? '#ffe89a' : YELLOW

    return [
      rect(1, 16, 6, 6, ORANGE),
      rect(0, 17, 8, 4, ORANGE),
      rect(3, 14, 2, 2, GREEN),
      rect(2, 17, 1, 2, glow),
      rect(5, 17, 1, 2, glow),
      rect(2, 20, 4, 1, glow),
      rect(3, 19, 1, 1, glow),
    ]
  }
  const joy = hop > 0 ? [...shift(heart(1, 6 + (hop % 3)), 0, 0)] : []
  const up = hop > 0 ? -2 * (hop % 2) : 0
  if (stage === 1) {
    const t = tick % 40
    const dx = t < 6 || hop > 0 ? (t % 2) : 0

    return [
      ...joy,
      ...shift(
        [
          rect(2, 15, 3, 1, '#fff3d6'),
          rect(1, 16, 5, 5, '#fff3d6'),
          rect(0, 18, 7, 3, '#fff3d6'),
          rect(1, 21, 5, 1, '#e0cfa6'),
          rect(2, 17, 1, 1, BLUE),
          rect(4, 19, 2, 1, BLUE),
          rect(1, 20, 1, 1, BLUE),
        ],
        dx,
        0,
      ),
    ]
  }
  const isBird = stage >= 3
  const coat: Rect['color'] = isBird ? BLUE : '#ffd95c'
  const wing: Rect['color'] = isBird ? '#4f7fd0' : '#e8b92f'
  const flap = isAsleep ? 0 : hop > 0 ? hop % 2 : tick % 20 < 4 ? tick % 2 : 0
  const peck = !isAsleep && hop === 0 && tick % 50 > 44 ? 1 : 0

  return [
    ...joy,
    ...shift(
      [
        rect(2, 20, 1, 2, ORANGE),
        rect(4, 20, 1, 2, ORANGE),
        rect(0, 16, 6, 4, coat),
        rect(3, 13 + peck, 4, 4, coat),
        isAsleep ? rect(5, 15, 1, 1, wing) : rect(5, 14 + peck, 1, 1, DARK),
        rect(7, 15 + peck, 1, 1, ORANGE),
        rect(1, 17 - flap, 3, 2, wing),
        ...(isBird ? [rect(3, 11 + peck, 1, 2, RED), rect(5, 12 + peck, 1, 1, RED)] : []),
      ],
      0,
      up,
    ),
  ]
}

/** The ball of his game, 10 by 10 on the fine grid, turning as it flies. */
export const ball = (turn: number): Rect[] => {
  const spot = ([[4, 4], [5, 3], [3, 5], [4, 5]] as const)[turn % 4] ?? [4, 4]

  return [
    rect(2, 0, 6, 10, WHITE),
    rect(0, 2, 10, 6, WHITE),
    rect(1, 1, 8, 8, WHITE),
    rect(spot[0], spot[1], 3, 3, DARK),
    ...(turn % 2 === 0
      ? [rect(0, 4, 1, 2, DARK), rect(9, 4, 1, 2, DARK), rect(4, 0, 2, 1, DARK), rect(4, 9, 2, 1, DARK)]
      : [rect(1, 1, 2, 1, DARK), rect(7, 1, 2, 1, DARK), rect(1, 8, 2, 1, DARK), rect(7, 8, 2, 1, DARK)]),
  ]
}

/** The battery over his head: its room in pixels, as wide as the scene. */
export const BATTERY_HEIGHT = 15

export const battery = ({ used, label }: Battery): Rect[] => {
  const inner = 19
  const x = 3
  const fill = used === 0 ? 0 : Math.max(1, Math.round((used / 100) * inner))
  const color: Rect['color'] = used < 50 ? GREEN : used < 80 ? YELLOW : RED
  const inside = x + 1
  const sign = (word: string, from: number, y: number, ink: Rect['color']): Rect[] => {
    let at = from

    return [...word].flatMap(one => {
      const rows = DIGITS[one] ?? []
      const here = at
      at += (rows[0]?.length ?? 0) + 1

      return rows.flatMap((row, dy) =>
        [...row].flatMap((dot, dx) =>
          dot === '1' ? [rect(here + dx, y + dy, 1, 1, ink)] : [],
        ),
      )
    })
  }
  const widthOf = (word: string): number =>
    [...word].reduce((sum, one) => sum + (DIGITS[one]?.[0]?.length ?? 0) + 1, -1)
  const text = `${used}%`

  return [
    ...sign(label, Math.round(14 - widthOf(label) / 2), 0, WHITE),
    rect(x, 6, inner + 2, 9, GREY),
    rect(x + inner + 2, 9, 1, 3, GREY),
    rect(inside, 7, inner, 7, '#ece7dd'),
    ...(fill > 0 ? [rect(inside, 7, fill, 7, color)] : []),
    ...sign(text, inside + Math.round((inner - widthOf(text)) / 2), 8, DARK),
  ]
}

/** Signs above his head. */
export const written = (word: string, color: Rect['color']): Rect[] => {
  const from = Math.round(14 - (word.length * 4 - 1) / 2)

  return [...word].flatMap((sign, i) =>
    (DIGITS[sign] ?? []).flatMap((row, y) =>
      [...row].flatMap((dot, x) =>
        dot === '1' ? [rect(from + i * 4 + x, y, 1, 1, color)] : [],
      ),
    ),
  )
}

const DIGITS: Record<string, readonly string[]> = {
  L: ['1..', '1..', '1..', '1..', '111'],
  V: ['1.1', '1.1', '1.1', '1.1', '.1.'],
  H: ['1.1', '1.1', '111', '1.1', '1.1'],
  W: ['1...1', '1...1', '1.1.1', '1.1.1', '.1.1.'],
  E: ['111', '1..', '11.', '1..', '111'],
  K: ['1.1', '1.1', '11.', '1.1', '1.1'],
  '%': ['1.1', '..1', '.1.', '1..', '1.1'],
  0: ['111', '1.1', '1.1', '1.1', '111'],
  1: ['.1.', '11.', '.1.', '.1.', '111'],
  2: ['111', '..1', '111', '1..', '111'],
  3: ['111', '..1', '111', '..1', '111'],
  4: ['1.1', '1.1', '111', '..1', '..1'],
  5: ['111', '1..', '11.', '..1', '11.'],
  6: ['111', '1..', '111', '1.1', '111'],
  7: ['111', '..1', '..1', '.1.', '.1.'],
  8: ['111', '1.1', '111', '1.1', '111'],
  9: ['111', '1.1', '111', '..1', '111'],
}

/** Where the top of his head is, for what he wears on it; none in a pose that hides it. */
const headOf = (mood: Pose, tick: number): number | undefined => {
  switch (mood) {
    case 'idle':
      return 9 + (Math.floor(tick / 10) % 2)
    case 'asleep':
      return 12 + (Math.floor(tick / 12) % 2)
    case 'work':
      return 9
    case 'study':
      return 9
    case 'petted':
      return 9 + (Math.floor(tick / 3) % 2)
    default:
      return undefined
  }
}

/** Time of day, streak and level, drawn over him whatever he wears. */
export const adorn = (mood: Pose, tick: number, extras: Extras): Rect[] => {
  const out: Rect[] = []
  const top = headOf(mood, tick)
  const isNight = extras.part === 'night' && (mood === 'idle' || mood === 'asleep')
  if (isNight && top !== undefined) {
    if (!extras.isBare) {
      out.push(
        rect(8, top - 1, 12, 2, WHITE),
        rect(8, top - 3, 10, 2, '#4f7fd0'),
        rect(6, top - 4, 8, 2, '#4f7fd0'),
        rect(4, top - 3, 3, 2, '#4f7fd0'),
        rect(2, top - 2, 3, 3, WHITE),
      )
    }
    const yawn = tick % 60
    if (mood === 'idle' && yawn >= 48) {
      out.push(rect(13, top + 6, 2, yawn % 12 < 3 ? 1 : 3, '#5a2a1c'))
    }
  } else if (!extras.isBare && extras.hasCrown && !ON_HEAD.includes(extras.accessory) && top !== undefined) {
    out.push(
      ...[10, 13, 16].map(x => rect(x, top - 4, 2, 2, YELLOW)),
      rect(10, top - 2, 8, 2, YELLOW),
      rect(13, top - 2, 2, 1, RED),
    )
  }
  if (!extras.isBare && extras.accessory !== 'none' && top !== undefined) {
    const isHidden =
      (isNight && ON_HEAD.includes(extras.accessory)) ||
      ((mood === 'work' || mood === 'study') && LOW.includes(extras.accessory)) ||
      (mood === 'study' && (extras.accessory === 'sunglasses' || extras.accessory === 'monocle'))
    if (!isHidden) out.push(...wearing(extras.accessory, top))
  }
  if (extras.part === 'morning' && mood === 'idle') {
    const puff = Math.floor(tick / 3) % 3
    out.push(
      rect(23, 13, 4, 5, WHITE),
      rect(27, 14, 1, 2, WHITE),
      rect(23, 13, 4, 1, '#6b4423'),
      rect(24 + (puff % 2), 11 - puff, 1, 1, SMOKE),
      rect(25 - (puff % 2), 9 - puff, 1, 1, SMOKE),
    )
  }
  if (extras.hasFlame && (mood === 'idle' || mood === 'asleep')) {
    const lick = tick % 2
    out.push(
      rect(0, 18, 4, 4, ORANGE),
      rect(1 + lick, 15 + lick, 2, 3, ORANGE),
      rect(1, 19, 2, 3, YELLOW),
      rect(1 + lick, 18, 1, 1, YELLOW),
    )
  }
  if (mood === 'levelup') out.push(...written(`LV${extras.level}`, YELLOW))
  if (extras.minutes > 0 && (mood === 'study' || mood === 'work')) {
    out.push(...written(String(extras.minutes), WHITE))
  }

  return out
}
