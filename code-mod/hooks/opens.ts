import type { CostumeName } from '../types'

// Costumes that come one after another: year, month from 0, day and hour, by
// the person's own clock or the German one, whichever is there first. Nothing has to be loaded for them.
const OPENS: Partial<Record<CostumeName, readonly [number, number, number, number]>> = {
  boxer: [2026, 11, 22, 17],
  weihnachten: [2026, 11, 24, 9],
  pirat: [2026, 11, 30, 17],
  silvester: [2027, 0, 1, 0],
  astronaut: [2027, 0, 5, 17],
  detektiv: [2027, 0, 9, 17],
  amor: [2027, 1, 14, 17],
  flummi: [2027, 1, 15, 17],
  turboflummi: [2027, 1, 15, 17],
  komet: [2027, 1, 16, 17],
  raeuber: [2027, 1, 17, 17],
  schatten: [2027, 1, 26, 17],
  schleife: [2027, 2, 5, 17],
  nachteule: [2027, 2, 12, 17],
  gecko: [2027, 2, 19, 17],
  hase: [2027, 2, 26, 17],
  einauge: [2027, 3, 2, 17],
}
// shortcut: summer time is April to September, look again for a day in late March or October.
const first = ([year, month, day, hour]: readonly [number, number, number, number]): number =>
  Math.min(new Date(year, month, day, hour).getTime(), Date.UTC(year, month, day, hour - (month > 2 && month < 9 ? 2 : 1)))
// What he learns one after another, in the same way.
const LEARNS = {
  // Stroking, cookies, the ball, studying, levels and colours.
  play: [2026, 11, 21, 17],
  // Presents, the seasons and their weather.
  gifts: [2026, 11, 25, 10],
  // Without the app he only gets dizzy from a fall.
  throwing: [2026, 11, 27, 17],
  pet: [2027, 0, 3, 17],
  // Small ones for Claude's helpers, and his looks for its tools.
  crew: [2027, 0, 7, 17],
  music: [2027, 0, 12, 17],
  // What he does in a long wait, and at night.
  alone: [2027, 0, 17, 18],
} as const
export type Feature = keyof typeof LEARNS
const PAINTS: readonly CostumeName[] = ['blue', 'green', 'pink', 'purple', 'teal', 'gold', 'diamond']
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']

export const isOpen = (name: CostumeName, now: number): boolean => {
  const at = PAINTS.includes(name) ? LEARNS.play : OPENS[name]

  return at === undefined || now >= first(at)
}

/** Whether he can do it by now. */
export const knows = (one: Feature, now: number): boolean =>
  now >= first(LEARNS[one])

export const dayLearned = (one: Feature): string =>
  `${MONTHS[LEARNS[one][1]]} ${LEARNS[one][2]}`

/** The day it comes, like "Dec 22", or undefined for one that was always there. */
export const dayOpened = (name: CostumeName): string | undefined => {
  const at = PAINTS.includes(name) ? LEARNS.play : OPENS[name]

  return at === undefined ? undefined : `${MONTHS[at[1]]} ${at[2]}`
}

/** The days still ahead, the next one first. */
export const daysAhead = (now: number): string[] =>
  // Two can come on the same day.
  [...new Set((Object.keys(OPENS) as CostumeName[])
    .filter(one => !isOpen(one, now))
    .map(one => dayOpened(one) ?? ''))]
