import type { AgentInfo, EngineInterface } from 'claude-code'
import { atom, read, update } from 'claude-code'

import type { Helper } from '../types'

// Helpers: one small Clawd for each agent that works for this chat.
// The engine reads where a value lives off each file, so it is named twice.
const helpers = atom(
  { plugin: 'knolle', key: 'helpers' } as const,
  [] as Helper[],
)
export const SLOTS = 4
const STAY_MS = 2400
const LOOK_MS = 3000
// An agent the engine does not list tells its end itself, or is given up.
const LOST_MS = 30 * 60_000

const WORKING: readonly AgentInfo['status'][] = ['pending', 'running', 'waiting']

type Seen = { isListed: boolean; since: number }
const seen = new Map<string, Seen>()
let isLooking = false

export const isHelped = (): boolean => seen.size > 0

const freeSlot = (all: readonly Helper[]): number => {
  let slot = 0
  while (all.some(one => one.slot === slot)) slot += 1

  return slot
}

export async function addHelper(
  $: EngineInterface,
  id: string,
  isListed = false,
): Promise<void> {
  if (seen.has(id)) return
  seen.set(id, { isListed, since: await $.clock.now() })
  await update($, helpers, all => {
    const others = all.filter(one => one.id !== id)

    return [...others, { id, mood: 'work' as const, slot: freeSlot(others) }]
  })
  look($)
}

/** He cheers, or gets a fright, and is gone; a stopped one just leaves. */
export async function endHelper(
  $: EngineInterface,
  id: string,
  mood?: 'cheer' | 'shock',
): Promise<void> {
  if (!seen.delete(id)) return
  if (mood === undefined) await drop($, id)
  else {
    await update($, helpers, all =>
      all.map(one => (one.id === id ? { ...one, mood } : one)),
    )
    // Unless he was called back meanwhile.
    $.clock.after(STAY_MS, () => {
      if (!seen.has(id)) void drop($, id)
    })
  }
}

async function drop($: EngineInterface, id: string): Promise<void> {
  await update($, helpers, all => {
    const left = all.filter(one => one.id !== id)
    const slot = freeSlot(left)
    // One who found no room steps into the place that is free now.
    const next = left.find(one => one.slot >= SLOTS && one.slot > slot)

    return left.map(one => (one === next ? { ...one, slot } : one))
  })
}

/** Compares with the engine's own list, which also knows who was stopped. */
export async function syncHelpers($: EngineInterface): Promise<void> {
  const list = await $.agent.list().catch(() => undefined)
  if (list === undefined) return
  const now = await $.clock.now()
  for (const one of list) {
    if (WORKING.includes(one.status)) {
      const known = seen.get(one.id)
      if (known === undefined) await addHelper($, one.id, true)
      else known.isListed = true
    } else if (one.status === 'failed') await endHelper($, one.id, 'shock')
    else if (one.status === 'killed') await endHelper($, one.id)
    else await endHelper($, one.id, 'cheer')
  }
  for (const [id, { isListed, since }] of [...seen]) {
    if (id.startsWith('demo-') || list.some(one => one.id === id)) continue
    if (isListed) await endHelper($, id, 'cheer')
    else if (now - since > LOST_MS) await endHelper($, id)
  }
}

function look($: EngineInterface): void {
  if (isLooking) return
  isLooking = true
  $.clock.after(LOOK_MS, async () => {
    await syncHelpers($).catch(() => undefined)
    isLooking = false
    if (isHelped()) look($)
  })
}

/** Takes up the agents that run already, and clears what a reload left. */
export async function startHelpers($: EngineInterface): Promise<void> {
  seen.clear()
  isLooking = false
  if ((await read($, helpers)).length > 0) await update($, helpers, () => [])
  await syncHelpers($)
}

let demoId = 0
/** Three come one after the other, work, and leave. */
export function demoHelpers($: EngineInterface): void {
  demoId += 1
  for (const [i, mood] of (['cheer', 'shock', 'cheer'] as const).entries()) {
    const id = `demo-${demoId}-${i}`
    $.clock.after(1 + i * 600, () => void addHelper($, id))
    $.clock.after(7000 + i * 1500, () => void endHelper($, id, mood))
  }
}
