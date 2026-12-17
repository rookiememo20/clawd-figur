import { expect, mock, test } from 'claude-code/testing'

const BESIDE = {
  plugin: 'knolle',
  component: 'BesidePrompt',
  props: {
    maxColumns: 3,
    floatRows: 30,
    floatColumns: 70,
    isWorking: false,
    view: {},
  },
} as const

const ABOVE = {
  plugin: 'knolle',
  component: 'AbovePrompt',
  props: {
    hasSurvey: false,
    isCollapsed: false,
    isWorking: false,
    maxRows: 20,
    bodyColumns: 80,
    scroll: { offset: 0, bodyRows: 20 },
    view: {},
  },
} as const

const command = {
  command: 'knolle',
  origin: { kind: 'composer' },
  presentation: { isFullscreen: false, columns: 80 },
} as const

const turn = { answer: 'ok', durationMs: 1, isAborted: false, turnId: 't' }

const limit = (percentUsed: number, resetsAt?: string) => ({
  context: { window: 200_000 },
  rateLimits: [{ kind: 'five_hour', percentUsed, resetsAt }],
  changed: ['rateLimits' as const],
})

const start = async ($: any, on: any, rateLimits: unknown[] = [], stored = {}) => {
  const clock = mock.clock(on)
  on('session.usage', () => ({ value: { startedAt: 0, context: {}, rateLimits } }))
  on('session.measure', (_: any, e: any) => ({ changed: e.changed }))
  on('classic.StopFailure', () => ({}))
  on('command.register', () => ({ value: { command: 'knolle' } }))
  const kept = new Map<string, unknown>(Object.entries(stored))
  on('store.get', (_: any, e: any) => {
    if (kept.has('broken')) throw new Error('broken')
    return { value: kept.get(e.key) }
  })
  on('store.set', (_: any, e: any) => {
    if (kept.has('broken')) throw new Error('broken')
    kept.set(e.key, e.value)
    return { value: undefined }
  })
  on('ui.close', () => ({ value: undefined }))
  on('session.info', () => ({ value: { state: { status: 'idle' } } }))
  on('session.start', (_: any, e: any) => ({ cwd: e.cwd }))
  on('session.state', (_: any, e: any) => ({ status: e.status }))
  on('tool.call', () => ({ result: {}, text: 'no', isError: true }))
  on('turn.complete', (_: any, e: any) => ({ text: e.answer }))
  await $.session.start({ cwd: '/', surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...BESIDE, surface: 'desktop' })
  const mood = async () => (await ui.find({ key: 'clawd' }))?.props.props.mood

  const costume = async () => (await ui.find({ key: 'clawd' }))?.props.props.costume

  return { clock, ui, mood, costume, kept }
}

test('idle, asleep after two minutes, awake at work', async ($, on) => {
  const { clock, mood } = await start($, on)
  expect(await mood()).toBe('idle')
  await clock.advance(119_000)
  expect(await mood()).toBe('idle')
  await clock.advance(2_000)
  expect(await mood()).toBe('asleep')
  await $.session.state({ status: 'busy' })
  expect(await mood()).toBe('work')
  await clock.advance(600_000)
  expect(await mood()).toBe('work')
})

test('a finished answer cheers, then rests', async ($, on) => {
  const { clock, mood } = await start($, on)
  await $.session.state({ status: 'busy' })
  await $.turn.complete({ ...turn, reason: 'answer' })
  expect(await mood()).toBe('cheer')
  await $.session.state({ status: 'idle' })
  expect(await mood()).toBe('cheer')
  await clock.advance(4_000)
  expect(await mood()).toBe('idle')
})

test('a subagent or a stop neither cheers nor frightens', async ($, on) => {
  const { mood } = await start($, on)
  await $.session.state({ status: 'busy' })
  await $.turn.complete({ ...turn, reason: 'answer', agentId: 'a1' })
  await $.turn.complete({ ...turn, reason: 'aborted', isAborted: true })
  expect(await mood()).toBe('work')
})

test('a failed tool frightens, then work goes on', async ($, on) => {
  const { clock, mood } = await start($, on)
  await $.session.state({ status: 'busy' })
  await $.tool.call({ tool: 'Bash', command: 'false' })
  expect(await mood()).toBe('shock')
  await clock.advance(3_000)
  expect(await mood()).toBe('work')
})

test('a question waves over any reaction', async ($, on) => {
  const { mood } = await start($, on)
  await $.turn.complete({ ...turn, reason: 'error' })
  expect(await mood()).toBe('shock')
  await $.session.state({ status: 'waiting', waitingFor: 'permission prompt' })
  expect(await mood()).toBe('wave')
})

test('the demo walks every pose and ends', async ($, on) => {
  const { clock, mood } = await start($, on)
  await $.command.run({ ...command, args: 'demo' })
  for (const pose of ['idle', 'asleep', 'work', 'cheer', 'shock', 'wave', 'spent', 'vacuum'] as const) {
    expect(await mood()).toBe(pose)
    await clock.advance(4_000)
  }
  expect(await mood()).toBe('idle')
})

test('an unknown pose is named', async ($, on) => {
  await start($, on)
  const ran = await $.command.run({ ...command, args: 'tanzen' })
  expect(ran.text).toMatch(/Also possible/)
})

test('a question moves him to the band, a pose by command does not', async ($, on) => {
  await start($, on)
  const band = await $.ui.mount({ ...ABOVE, surface: 'desktop' })
  await $.command.run({ ...command, args: 'winken' })
  expect(await band.find({ key: 'clawd-asks' })).toBeUndefined()
  await $.session.state({ status: 'waiting', waitingFor: 'permission prompt' })
  expect(await band.find({ key: 'clawd-asks' })).toBeDefined()
  await $.session.state({ status: 'busy' })
  expect(await band.find({ key: 'clawd-asks' })).toBeUndefined()
})

test('he leaves and comes back by command', async ($, on) => {
  const { mood } = await start($, on)
  await $.command.run({ ...command, args: 'weg' })
  expect(await mood()).toBeUndefined()
  await $.command.run({ ...command, args: '' })
  expect(await mood()).toBe('idle')
})

test('he is drawn, and moves with the clock', async ($, on) => {
  const { ui } = await start($, on)
  await $.command.run({ ...command, args: 'tippen' })
  const boxes = async () => JSON.stringify(await ui.drawn({ in: 'clawd' }))
  const before = await boxes()
  expect(before).toMatch(/#d97757/)
  await ui.advance(150)
  expect((await boxes()) === before).toBe(false)
})

test('he changes clothes by command, and keeps them', async ($, on) => {
  const { ui, costume, kept } = await start($, on)
  expect(await costume()).toBe('original')
  for (const [word, name, color] of [
    ['mathe', 'mathe', '#17171c'],
    ['Mechanik', 'mechanik', '#23262d'],
    ['math', 'mathe', '#17171c'],
    ['mechanic', 'mechanik', '#23262d'],
    ['van gogh', 'gogh', '#2f5fc4'],
    ['gogh', 'gogh', '#2f5fc4'],
    ['code', 'code', '#3be57f'],
  ] as const) {
    await $.command.run({ ...command, args: word })
    expect(await costume()).toBe(name)
    expect(kept.get('costume')).toBe(name)
    expect(JSON.stringify(await ui.drawn({ in: 'clawd' })).includes(color)).toBe(true)
  }
})

test('he answers in the language he is spoken to', async ($, on) => {
  const { mood } = await start($, on)
  const say = async (args: string) => (await $.command.run({ ...command, args })).text
  expect(await say('math')).toBe('Clawd has changed clothes.')
  expect(await say('mathe')).toBe('Clawd hat sich umgezogen.')
  expect(await say('hide')).toMatch(/is gone/)
  expect(await say('weg')).toMatch(/ist weg/)
  expect(await say('wave')).toMatch(/is here/)
  expect(await mood()).toBe('wave')
  expect(await say('erschöpft')).toMatch(/ist da/)
  expect(await mood()).toBe('spent')
})

test('he still wears what he wore last time', async ($, on) => {
  const { costume } = await start($, on, [], { costume: 'gogh' })
  expect(await costume()).toBe('gogh')
})

test('he works without a store', async ($, on) => {
  const { costume, mood } = await start($, on, [], { broken: true })
  expect(await mood()).toBe('idle')
  const ran = await $.command.run({ ...command, args: 'mathe' })
  expect(ran.text).toMatch(/nur für diese Sitzung/)
  expect(await costume()).toBe('mathe')
  await $.session.state({ status: 'busy' })
  expect(await mood()).toBe('work')
})

test('a costume no longer known is left off', async ($, on) => {
  const { costume } = await start($, on, [], { costume: 'pirat' })
  expect(await costume()).toBe('original')
})

test('a terminal shows his face', async ($, on) => {
  await start($, on)
  const ui = await $.ui.mount({ ...BESIDE, surface: 'terminal' })
  expect((await ui.find({ type: 'Text' }))?.text).toBe('(o_o)')
})

test('used-up usage wears him out until it resets', async ($, on) => {
  const { clock, mood } = await start($, on)
  const now = clock.now()
  await $.session.measure(limit(99.5))
  expect(await mood()).toBe('idle')
  await $.session.measure(limit(100, new Date(now + 600_000).toISOString()))
  expect(await mood()).toBe('spent')
  await clock.advance(500_000)
  expect(await mood()).toBe('spent')
  await clock.advance(101_000)
  expect(await mood()).toBe('idle')
})

test('usage already gone at the start is seen', async ($, on) => {
  const { mood } = await start($, on, limit(100).rateLimits)
  expect(await mood()).toBe('spent')
})

test('a refused turn frightens, then wears him out until an answer', async ($, on) => {
  const { clock, mood } = await start($, on)
  await $.session.state({ status: 'busy' })
  await $.classic.StopFailure({ error: 'rate_limit' })
  await $.turn.complete({ ...turn, reason: 'error' })
  await $.session.state({ status: 'idle' })
  expect(await mood()).toBe('shock')
  await clock.advance(3_000)
  expect(await mood()).toBe('spent')
  await $.session.state({ status: 'busy' })
  expect(await mood()).toBe('work')
  await $.turn.complete({ ...turn, reason: 'answer' })
  await $.session.state({ status: 'idle' })
  await clock.advance(4_000)
  expect(await mood()).toBe('idle')
})

test('answers paid with credits do not wear him out', async ($, on) => {
  const { clock, mood } = await start($, on)
  await $.session.measure(limit(100))
  await $.session.state({ status: 'busy' })
  await $.turn.complete({ ...turn, reason: 'answer' })
  await $.session.state({ status: 'idle' })
  await clock.advance(4_000)
  expect(await mood()).toBe('idle')
})

test('he vacuums while the chat is compacted, and only then', async ($, on) => {
  const messages = [{ role: 'user', text: 'hi', toolUses: [] }] as any
  const during: unknown[] = []
  let look = async (): Promise<unknown> => undefined
  on('session.compact', async () => {
    during.push(await look())
    return { messages }
  })
  const { mood } = await start($, on)
  look = mood
  await $.session.compact({ trigger: 'manual', messages })
  expect(await mood()).toBe('idle')
  await $.session.compact({ trigger: 'precompute', messages })
  expect(during).toEqual(['vacuum', 'idle'])
})
