import type { SessionRateLimit } from 'claude-code'

import type { Battery } from '../types'

// So high the week counts for a warning, whatever his battery shows.
const WEEK_IS_HIGH = 90

/** How much of a window is used in whole percent; nothing once it has begun anew. */
export const usedOf = (one: SessionRateLimit, now: number): number => {
  const ends = Date.parse(one.resetsAt ?? '')
  if (!Number.isNaN(ends) && ends <= now) return 0

  return Math.max(0, Math.min(100, Math.round(one.percentUsed)))
}

/** The five hours or the week, as chosen, but the other one where only that is used up. */
export const batteryOf = (
  limits: readonly SessionRateLimit[],
  now: number,
  isWeek = false,
): Battery | null => {
  const of = (kind: string): Battery | undefined => {
    const one = limits.find(limit => limit.kind === kind)
    const label = kind === 'five_hour' ? '5H' : kind === 'seven_day' ? 'WEEK' : ''

    return one === undefined ? undefined : { used: usedOf(one, now), label }
  }
  const hours = of('five_hour')
  const week = of('seven_day')
  const [mine, other] = isWeek ? [week, hours] : [hours, week]
  if (mine !== undefined && other !== undefined) return other.used >= 100 && mine.used < 100 ? other : mine

  return mine ?? other ?? (limits[0] === undefined ? null : (of(limits[0].kind) ?? null))
}

/** Figures kept from an earlier session, as far as their windows still run. */
export const limitsOf = (kept: unknown, now: number): readonly SessionRateLimit[] =>
  Array.isArray(kept)
    ? kept.filter(one => typeof one?.kind === 'string' && Number.isFinite(one.percentUsed) && Date.parse(one.resetsAt ?? '') > now)
    : []

/** One window alone, until it begins anew: the chat may name only the other. */
export const windowOf = (
  limits: readonly SessionRateLimit[],
  kind: 'five_hour' | 'seven_day',
  now: number,
): { used: number; ends: number } | undefined => {
  const one = limits.find(limit => limit.kind === kind)
  const ends = Date.parse(one?.resetsAt ?? '')

  return one !== undefined && ends > now ? { used: usedOf(one, now), ends } : undefined
}

const HIGH = 80

/** 0 with room left, 1 as the limit is almost used up, 2 as it is gone; nothing without figures. */
export const levelAt = (
  limits: readonly SessionRateLimit[],
  now: number,
): 0 | 1 | 2 | undefined => {
  const hours = batteryOf(limits, now)?.used
  if (hours === undefined) return undefined
  const week = windowOf(limits, 'seven_day', now)?.used ?? 0
  const used = week >= WEEK_IS_HIGH ? Math.max(hours, week) : hours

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
