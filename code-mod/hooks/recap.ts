import type { SessionRateLimit } from 'claude-code'

import { windowOf } from './usage'

/** What one turn came to. */
export type Turn = {
  from: number
  // The files changed in it.
  files: Set<string>
  // How the last run of tests went.
  isGreen?: boolean
  // The five hours as they stood before.
  hours?: { used: number; ends: number }
}

const WORTH_MS = 60_000

export const turnAt = (limits: readonly SessionRateLimit[], now: number): Turn => ({
  from: now,
  files: new Set(),
  hours: windowOf(limits, 'five_hour', now),
})

/** How much of the five hours it took; other chats at work count in as well. */
export const costOf = (turn: Turn, limits: readonly SessionRateLimit[], now: number): number => {
  const is = windowOf(limits, 'five_hour', now)

  return is === undefined || turn.hours === undefined || Math.abs(is.ends - turn.hours.ends) > 600_000 ? 0 : Math.max(0, is.used - turn.hours.used)
}

/** The turn in one line; nothing for a short one. */
export const recapOf = (
  turn: Turn,
  cost: number,
  now: number,
  isGerman: boolean,
  { hasRecap, hasCost }: { hasRecap: boolean; hasCost: boolean },
): string => {
  const minutes = Math.floor((now - turn.from) / 60_000)
  if (now - turn.from < WORTH_MS) return ''
  const { size } = turn.files
  const files = isGerman ? (size === 1 ? 'Datei' : 'Dateien') : size === 1 ? 'file' : 'files'
  const parts = [
    hasRecap && (minutes < 60 ? `${minutes} min` : `${Math.floor(minutes / 60)} h ${minutes % 60} min`),
    hasRecap && size > 0 && `${size} ${files}`,
    hasRecap && turn.isGreen !== undefined && (isGerman ? `Tests ${turn.isGreen ? 'grün' : 'rot'}` : `tests ${turn.isGreen ? 'green' : 'red'}`),
    hasCost && cost > 0 && (isGerman ? `ca. ${cost} % Limit` : `about ${cost}% of limit`),
  ]

  return parts.filter(one => one !== false).join(', ')
}
