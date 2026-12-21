import type { SessionRateLimit } from 'claude-code'

import type { Battery } from '../types'

// The week takes over on his battery when it is nearly gone, and the hours not.
const WEEK_IS_HIGH = 90

/** How much of a window is used in whole percent; nothing once it has begun anew. */
export const usedOf = (one: SessionRateLimit, now: number): number => {
  const ends = Date.parse(one.resetsAt ?? '')
  if (!Number.isNaN(ends) && ends <= now) return 0

  return Math.max(0, Math.min(100, Math.round(one.percentUsed)))
}

/** The five hours where the plan has them, else the week, else what there is. */
export const batteryOf = (
  limits: readonly SessionRateLimit[],
  now: number,
): Battery | null => {
  const of = (kind: string): Battery | undefined => {
    const one = limits.find(limit => limit.kind === kind)
    const label = kind === 'five_hour' ? '5H' : kind === 'seven_day' ? 'WEEK' : ''

    return one === undefined ? undefined : { used: usedOf(one, now), label }
  }
  const hours = of('five_hour')
  const week = of('seven_day')
  if (hours !== undefined && week !== undefined) {
    return week.used >= WEEK_IS_HIGH && week.used > hours.used ? week : hours
  }

  return hours ?? week ?? (limits[0] === undefined ? null : (of(limits[0].kind) ?? null))
}

/** The five hours alone, until they begin anew: the chat may name only the week. */
export const hoursOf = (
  limits: readonly SessionRateLimit[],
  now: number,
): { used: number; ends: number } | undefined => {
  const one = limits.find(limit => limit.kind === 'five_hour')
  const ends = Date.parse(one?.resetsAt ?? '')

  return one !== undefined && ends > now ? { used: usedOf(one, now), ends } : undefined
}

const HIGH = 80

/** 0 with room left, 1 as the limit is almost used up, 2 as it is gone; nothing without figures. */
export const levelAt = (
  limits: readonly SessionRateLimit[],
  now: number,
): 0 | 1 | 2 | undefined => {
  const used = batteryOf(limits, now)?.used
  if (used === undefined) return undefined

  return used >= 100 ? 2 : used >= HIGH ? 1 : 0
}

/** When the windows that are almost or wholly used up have all begun anew. */
export const freshAt = (
  limits: readonly SessionRateLimit[],
  now: number,
): number | undefined => {
  const ends = limits
    .filter(one => usedOf(one, now) >= HIGH)
    .map(one => Date.parse(one.resetsAt ?? ''))

  return ends.length === 0 || ends.some(Number.isNaN) ? undefined : Math.max(...ends)
}

const NAMES: Record<string, string> = { five_hour: '5 hours', seven_day: 'Week' }

const until = (ms: number): string => {
  const minutes = Math.max(1, Math.ceil(ms / 60_000))
  const hours = Math.floor(minutes / 60)
  if (hours >= 24) return `${Math.floor(hours / 24)} d ${hours % 24} h`

  return hours > 0 ? `${hours} h ${minutes % 60} min` : `${minutes} min`
}

/** Every window in words. */
export const usageText = (
  limits: readonly SessionRateLimit[],
  now: number,
): string =>
  limits.length === 0
    ? 'No figures yet. They come with the next answer from Claude, on a plan with limits.'
    : limits
        .map(one => {
          const ends = Date.parse(one.resetsAt ?? '')
          const rest = Number.isNaN(ends) || ends <= now ? '' : `, starts again in ${until(ends - now)}`

          return `${NAMES[one.kind] ?? 'Limit'}: ${usedOf(one, now)}% used${rest}`
        })
        .join('\n')
