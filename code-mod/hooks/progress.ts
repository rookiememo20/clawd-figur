import type { Accessory, Extras, Season } from '../types'

/** What is kept across sessions: tasks done, and days in a row. */
export type Progress = { tasks: number; days: number; last: number }

export const NONE: Progress = { tasks: 0, days: 0, last: 0 }
export const FLAME_DAYS = 3
export const CROWN_DAYS = 7

/** The day's number by the person's own clock. */
export const dayOf = (now: number): number =>
  Math.floor((now - new Date(now).getTimezoneOffset() * 60_000) / 86_400_000)

export const partOf = (now: number): Extras['part'] => {
  const hour = new Date(now).getHours()
  if (hour >= 22 || hour < 5) return 'night'

  return hour < 10 ? 'morning' : 'day'
}

const count = (value: unknown): number =>
  typeof value === 'number' && Number.isFinite(value) && value > 0
    ? Math.floor(value)
    : 0

/** A store holds whatever was put there: anything odd counts as nothing. */
export const progressOf = (value: unknown): Progress => {
  const one = (typeof value === 'object' && value !== null ? value : {}) as Partial<
    Record<keyof Progress, unknown>
  >

  return { tasks: count(one.tasks), days: count(one.days), last: count(one.last) }
}

export const withTask = (one: Progress, today: number): Progress => ({
  tasks: one.tasks + 1,
  days: one.last === today ? Math.max(1, one.days) : one.last === today - 1 ? one.days + 1 : 1,
  last: today,
})

/** A streak lives on until a whole day went by without a task. */
export const streakOf = (one: Progress, today: number): number =>
  one.last >= today - 1 ? one.days : 0

/** Level 2 after 3 tasks, 3 after 9, 4 after 18, 5 after 30 ... */
export const tasksFor = (level: number): number => (3 * level * (level - 1)) / 2

export const levelOf = (tasks: number): number => {
  let level = 1
  while (level < 99 && tasks >= tasksFor(level + 1)) level += 1

  return level
}

export const EGG_LEVEL = 3
export const CHICK_LEVEL = 4
export const BIRD_LEVEL = 8

export const petOf = (level: number): number =>
  level >= BIRD_LEVEL ? 3 : level >= CHICK_LEVEL ? 2 : level >= EGG_LEVEL ? 1 : 0

export const seasonOf = (now: number): Season => {
  const month = new Date(now).getMonth()

  return (['winter', 'spring', 'summer', 'autumn'] as const)[Math.floor(((month + 1) % 12) / 3)] ?? 'winter'
}

/** The last week of October. */
export const isHalloween = (now: number): boolean => {
  const day = new Date(now)

  return day.getMonth() === 9 && day.getDate() >= 24
}

export const ACCESSORIES: readonly Accessory[] = [
  'party hat',
  'sunglasses',
  'scarf',
  'bow',
  'moustache',
  'flower',
  'propeller cap',
  'monocle',
]

/** The present opened last: the day, and what was in it. */
export type Gift = { day: number; item: number }

export const giftOf = (value: unknown): Gift | undefined => {
  const one = (typeof value === 'object' && value !== null ? value : {}) as Partial<Record<keyof Gift, unknown>>
  const { day, item } = one

  return typeof day === 'number' &&
    typeof item === 'number' &&
    ACCESSORIES[item] !== undefined
    ? { day, item }
    : undefined
}

/** Another thing than last time, and all in turn; the first by the day. */
export const nextGift = (last: Gift | undefined, today: number): Gift => {
  const many = ACCESSORIES.length

  return {
    day: today,
    item: last === undefined ? Math.abs(today) % many : (last.item + 3) % many,
  }
}

/** Minutes after "focus": 25 when none are named, undefined for no number. */
export const minutesOf = (word: string): number | undefined => {
  if (word === '') return 25
  const minutes = /^\d{1,3}$/.test(word) ? Number(word) : 0

  return minutes >= 1 && minutes <= 180 ? minutes : undefined
}

export const numberOf = count
