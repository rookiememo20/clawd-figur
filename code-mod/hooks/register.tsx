import { atom, read, update } from 'claude-code'
import type {
  EngineInterface,
  Register,
  SessionRateLimit,
  SessionState,
} from 'claude-code'

import type { CostumeName, Mood } from '../types'
import { COLUMNS, ROWS } from './scene'

// The widget an earlier version sat in, out of sight in the desktop app.
const OLD_PANE = 'knolle'
const SLEEP_AFTER_MS = 2 * 60_000
const CHEER_MS = 3500
const SHOCK_MS = 2500
const DEMO_MS = 4000

const DEMO = [
  'idle',
  'asleep',
  'work',
  'cheer',
  'shock',
  'wave',
  'spent',
  'vacuum',
] as const
const FACES: Record<Mood, string> = {
  idle: '(o_o)',
  asleep: '(-_-) zZ',
  work: '(o_o)_[=]',
  cheer: '\\(^o^)/',
  shock: '(O_O)!',
  wave: '(o_o)/',
  spent: '(=_=) ...',
  vacuum: '(o_o)_/=',
}
const ENGLISH: Record<string, Mood> = {
  wait: 'idle',
  sleep: 'asleep',
  type: 'work',
  cheer: 'cheer',
  startle: 'shock',
  wave: 'wave',
  tired: 'spent',
  vacuum: 'vacuum',
}
const GERMAN: Record<string, Mood> = {
  warten: 'idle',
  schlafen: 'asleep',
  tippen: 'work',
  jubeln: 'cheer',
  erschrecken: 'shock',
  winken: 'wave',
  erschöpft: 'spent',
  saugen: 'vacuum',
}

const COSTUMES: Record<string, CostumeName> = {
  original: 'original',
  math: 'mathe',
  mechanic: 'mechanik',
  'van gogh': 'gogh',
  code: 'code',
}
const GERMAN_COSTUMES: Record<string, CostumeName> = {
  mathe: 'mathe',
  mechanik: 'mechanik',
}
const STORED = 'costume'

const costume = atom({ plugin: 'knolle', key: 'costume' } as const, 'original')
const shown = atom({ plugin: 'knolle', key: 'mood' } as const, 'idle')
const isClosed = atom({ plugin: 'knolle', key: 'isClosed' } as const, false)
const isAsking = atom({ plugin: 'knolle', key: 'isAsking' } as const, false)

const BASE: Record<SessionState['status'], Mood> = {
  busy: 'work',
  waiting: 'wave',
  idle: 'idle',
}

// What the session does, a short reaction over it, and a pose asked for by
// command over both.
let base: Mood = 'idle'
let reaction: Mood | undefined
let preview: Mood | undefined
let isAsleep = false
let reactionId = 0
let previewId = 0
let restId = 0
let isCompacting = false
// The plan's usage is gone: by its figures, or as a turn was refused for it.
let isUsedUp = false
let wasRefused = false
// An answer past the limit was paid with credits, so he is not worn out.
let hasCredits = false
let startedSpent = false
let limitId = 0

const isSpent = (): boolean => (isUsedUp && !hasCredits) || wasRefused

const current = (): Mood => {
  if (preview !== undefined) return preview
  // A question to the person is never hidden by a cheer or a fright.
  if (base === 'wave') return base
  if (isCompacting) return 'vacuum'
  if (reaction !== undefined) return reaction
  if (base !== 'idle') return base
  if (isSpent()) return 'spent'
  return isAsleep ? 'asleep' : base
}

const show = async ($: EngineInterface): Promise<void> => {
  if ((await read($, shown)) !== current()) {
    await update($, shown, current)
  }
  if ((await read($, isAsking)) !== (base === 'wave')) {
    await update($, isAsking, () => base === 'wave')
  }
}

/** Wakes Clawd and starts the wait for sleep again. */
const rest = ($: EngineInterface): void => {
  isAsleep = false
  const id = ++restId
  $.clock.after(SLEEP_AFTER_MS, () => {
    if (id !== restId || base !== 'idle') return
    isAsleep = true
    void show($)
  })
}

/** Takes in the plan's figures, and waits for the windows that are full. */
const measure = async (
  $: EngineInterface,
  limits: readonly SessionRateLimit[],
): Promise<void> => {
  const id = ++limitId
  const now = await $.clock.now()
  const full = limits.filter(
    one =>
      one.percentUsed >= 100 &&
      (one.resetsAt === undefined || Date.parse(one.resetsAt) > now),
  )
  isUsedUp = full.length > 0
  if (!isUsedUp) hasCredits = false
  await show($)
  const ends = full.map(one => Date.parse(one.resetsAt ?? ''))
  if (ends.length === 0 || ends.some(Number.isNaN)) return
  $.clock.after(Math.max(...ends) - now, () => {
    if (id !== limitId) return
    isUsedUp = wasRefused = hasCredits = false
    rest($)
    void show($)
  })
}

const react = async (
  $: EngineInterface,
  mood: Mood,
  ms: number,
): Promise<void> => {
  const id = ++reactionId
  reaction = mood
  rest($)
  $.clock.after(ms, () => {
    if (id !== reactionId) return
    reaction = undefined
    void show($)
  })
  await show($)
}

const pose = async (
  $: EngineInterface,
  moods: readonly Mood[],
): Promise<void> => {
  const id = ++previewId
  const step = (at: number): void => {
    if (id !== previewId) return
    preview = moods[at]
    void show($)
    if (preview !== undefined) $.clock.after(DEMO_MS, () => step(at + 1))
  }
  step(0)
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'knolle',
      description: 'Show Clawd, change his costume or try a pose',
      argumentHint: `[demo|hide|${[...Object.keys(COSTUMES), ...Object.keys(ENGLISH)].join('|')}]`,
      immediate: true,
    })
    // A store that fails must cost him his clothes only.
    const stored = await $.store.get(STORED).catch(() => undefined)
    const worn = Object.values(COSTUMES).find(one => one === stored)
    if (worn !== undefined) await update($, costume, () => worn)
    const { state } = await $.session.info()
    if (state !== undefined) base = BASE[state.status]
    rest($)
    await show($)
    const { rateLimits } = await $.session.usage()
    await measure($, rateLimits)
    void $.ui.close({ id: OLD_PANE }).catch(() => undefined)

    return next(e)
  })

  on('session.state', async ($, e, next) => {
    if (base === 'idle' && e.status === 'busy') startedSpent = isSpent()
    base = BASE[e.status]
    rest($)
    await show($)

    return next(e)
  })

  on('turn.complete', async ($, e, next) => {
    if (e.agentId === undefined) {
      if (e.reason === 'answer') {
        wasRefused = false
        if (startedSpent) hasCredits = true
        await react($, 'cheer', CHEER_MS)
      }
      if (e.reason === 'error' || e.reason === 'refusal') {
        await react($, 'shock', SHOCK_MS)
      }
    }

    return next(e)
  })

  on('session.measure', async ($, e, next) => {
    if (e.changed.includes('rateLimits')) await measure($, e.rateLimits)

    return next(e)
  })

  on('classic.StopFailure', async ($, e, next) => {
    if (e.error === 'rate_limit' || e.error === 'billing_error') {
      wasRefused = true
      await show($)
    }

    return next(e)
  })

  on('session.compact', async ($, e, next) => {
    // One made ahead of time, or a subagent's, is not this chat's.
    if (e.trigger === 'precompute' || e.agentId !== undefined) return next(e)
    isCompacting = true
    await show($)
    try {
      return await next(e)
    } finally {
      isCompacting = false
      rest($)
      await show($)
    }
  })

  on('tool.call', async ($, e, next) => {
    const ran = await next(e)
    // A stop by the person is no fright.
    if (e.agentId === undefined && ran.isError && !next.signal.aborted) {
      await react($, 'shock', SHOCK_MS)
    }

    return ran
  })

  on('command.run', { command: 'knolle' }, async ($, e) => {
    const word = e.args.trim().toLowerCase().replace('oe', 'ö')
    const mood = ENGLISH[word] ?? GERMAN[word]
    const wanted =
      COSTUMES[word.replace(/^(van)?[ -]*gogh$/, 'van gogh')] ??
      GERMAN_COSTUMES[word]
    // He answers in the language he is spoken to.
    const isGerman =
      word === 'weg' || word in GERMAN || word in GERMAN_COSTUMES
    const local = (english: string, german: string): string =>
      isGerman ? german : english
    if (wanted !== undefined) {
      await update($, costume, () => wanted)
      await update($, isClosed, () => false)
      const isKept = await $.store.set(STORED, wanted).then(
        () => true,
        () => false,
      )

      return {
        text: isKept
          ? local('Clawd has changed clothes.', 'Clawd hat sich umgezogen.')
          : local(
              'Clawd has changed clothes, but only for this session: saving did not work.',
              'Clawd hat sich umgezogen, aber nur für diese Sitzung: Das Speichern ging nicht.',
            ),
      }
    }
    if (word === 'weg' || word === 'hide') {
      await update($, isClosed, () => true)

      return {
        text: local(
          'Clawd is gone. /knolle brings him back.',
          'Clawd ist weg. Mit /knolle kommt er zurück.',
        ),
      }
    }
    if (word !== '' && word !== 'demo' && mood === undefined) {
      return {
        text: `Clawd does not know that. Costumes: ${Object.keys(COSTUMES).join(', ')}. Also possible: demo, hide, ${Object.keys(ENGLISH).join(', ')}.`,
      }
    }

    await update($, isClosed, () => false)
    if (word === 'demo') await pose($, DEMO)
    if (mood !== undefined) await pose($, [mood])

    return {
      text:
        word === 'demo'
          ? 'Clawd shows all his poses, above the right end of the message box.'
          : local(
              'Clawd is here, above the right end of the message box.',
              'Clawd ist da, rechts über dem Eingabefeld.',
            ),
    }
  })

  // Stands on the top edge of the message box, over the conversation.
  on('ui.render', { component: 'BesidePrompt' }, async ($, e, next) => {
    if (await read($, isClosed)) return next(e)
    const mood = await read($, shown)

    if (e.surface !== 'desktop') {
      const { Text } = $.ui.resolve(e)

      return <Text>{FACES[mood]}</Text>
    }

    const { Box, Client } = $.ui.resolve(e)

    return (
      <Box width={0}>
        <Box
          position="absolute"
          anchor="above"
          right={1}
          width={COLUMNS}
          height={ROWS}
        >
          <Client
            key="clawd"
            module="./clawd.tsx"
            props={{ mood, costume: await read($, costume) }}
            width={COLUMNS}
            height={ROWS}
          />
        </Box>
      </Box>
    )
  })

  // That place is gone while something asks the person: wave from the band.
  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    const isHere =
      e.surface === 'desktop' &&
      !e.props.hasSurvey &&
      (await read($, isAsking)) &&
      !(await read($, isClosed))
    if (!isHere) return next(e)

    const { Box, Client } = $.ui.resolve(e)

    return (
      <Box justifyContent="flex-end">
        <Box mono width={COLUMNS} height={ROWS}>
          <Client
            key="clawd-asks"
            module="./clawd.tsx"
            props={{ mood: 'wave', costume: await read($, costume) }}
            width={COLUMNS}
            height={ROWS}
          />
        </Box>
      </Box>
    )
  })
}
