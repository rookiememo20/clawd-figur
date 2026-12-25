/**
 * What the Mac or Windows figure leaves for the mod: that he has Clawd right
 * now, and what is kept about him there.
 */
export type Claim = {
  at: number
  // Thrown or carried, he is not at the message box.
  isOut: boolean
  tasks: number
  days: number
  last: number
  best: number
  // He speaks German there, and what the person has switched off.
  isGerman: boolean
  off: readonly string[]
}

// Older than this, the figure was closed or cannot see any more.
export const CLAIM_MS = 6000

const whole = (one: unknown): number =>
  typeof one === 'number' && Number.isFinite(one) ? Math.max(0, Math.floor(one)) : 0

const isFresh = (at: number, now: number): boolean => Math.abs(now - at) <= CLAIM_MS

/**
 * The claim as it holds now; undefined when there is none, or only an old one.
 * A file that cannot be read may just be written: what was known before holds on.
 */
export const claimOf = (
  text: string,
  now: number,
  before?: Claim,
): Claim | undefined => {
  let all: Record<string, unknown>
  try {
    all = JSON.parse(text) as Record<string, unknown>
  } catch {
    return before !== undefined && isFresh(before.at, now) ? before : undefined
  }
  if (typeof all !== 'object' || all === null || typeof all.at !== 'number') return undefined
  if (!isFresh(all.at, now)) return undefined

  return {
    at: all.at,
    isOut: all.isOut === true,
    tasks: whole(all.tasks),
    days: whole(all.days),
    last: whole(all.last),
    best: whole(all.best),
    isGerman: all.isGerman === true,
    off: Array.isArray(all.off) ? all.off.filter((one): one is string => typeof one === 'string') : [],
  }
}

/** The id the Code tab has in its address; only such a one may name a file. */
export const isHostId = (id: string | undefined): id is string =>
  id !== undefined && /^local_[\w-]{8,80}$/.test(id)
