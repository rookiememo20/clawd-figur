import type { Mood } from '../types'

// The canvas in sprite pixels, and the room it takes in character cells: a
// cell is a bit over twice as tall as wide, so a pixel comes out square.
export const WIDTH = 28
export const HEIGHT = 22
export const COLUMNS = 14
export const ROWS = 5
export const TICK_MS = 150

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

/**
 * Clawd in a mood at a tick, back to front. Tick 0 is also the still picture
 * for a person who asked for less motion, so it must look finished.
 */
export const scene = (mood: Mood, tick: number): Rect[] => {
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
