import { activityOf, isFailed } from './activity'
import { claimOf, isHostId } from './claim'
import { ACCESSORIES, dayOf, giftOf, isHalloween, levelOf, minutesOf, nextGift, NONE, partOf, petOf, progressOf, seasonOf, streakOf, withTask } from './progress'
import { dayLearned, dayOpened, daysAhead, isOpen, knows } from './opens'
import { isPlayer, playing } from './music'
import { previewOf, questionOf } from './preview'
import { changedBy, madeBy, withFiles } from './files'
import { costOf, recapOf, turnAt } from './recap'
import { riskOf, riskText } from './risk'
import { adorn, scene } from './scene'
import { dress } from './costumes'
import Mini from './mini'
import { batteryOf, freshAt, levelAt, usageText, windowOf, limitsOf } from './usage'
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
  command: 'clawd',
  origin: { kind: 'composer' },
  presentation: { isFullscreen: false, columns: 80 },
} as const

const turn = { answer: 'ok', durationMs: 1, isAborted: false, turnId: 't' }

const limit = (percentUsed: number, resetsAt?: string) => ({
  context: { window: 200_000 },
  rateLimits: [{ kind: 'five_hour', percentUsed, resetsAt }],
  changed: ['rateLimits' as const],
})

// After the last costume has come, unless a test is about the days before.
const LATER = new Date(2027, 3, 3, 12).getTime()
// The last costume is there.
const AT_LAST = new Date(2027, 11, 4, 12).getTime()

const said = (pids: number[], device = 'BuiltInSpeakerDevice') =>
  `Assertion status system-wide:\n   pid 28925(Claude): [0x0001] 00:00:20 NoIdleSleepAssertion named: "Electron"  \n${pids
    .map(
      one =>
        `   pid 443(coreaudiod): [0x0002] 00:00:07 PreventUserIdleSystemSleep named: "com.apple.audio.${device}.context.preventuseridlesleep"  \n\tCreated for PID: ${one}. \n`,
    )
    .join('')}   pid 665(sharingd): [0x0003] 00:05:28 PreventUserIdleSystemSleep named: "Handoff"  \n\tCreated for PID: 5. \n`
const CHROME = '/Applications/Google Chrome.app/Contents/Frameworks/x/Google Chrome Helper'

type Host = { id: string; claim?: (() => unknown) | undefined }
const start = async ($: any, on: any, rateLimits: unknown[] = [], stored = {}, now = LATER, host?: Host) => {
  const clock = mock.clock(on, { now })
  on('session.usage', () => ({ value: { startedAt: 0, context: {}, rateLimits } }))
  on('session.measure', (_: any, e: any) => ({ changed: e.changed }))
  on('classic.StopFailure', () => ({}))
  const asked: any[] = []
  on('command.register', (_: any, e: any) => {
    asked.push(e)
    if (kept.has('taken') && e.aliases !== undefined) throw new Error('taken')

    return { value: { command: 'clawd' } }
  })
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
  const agents: { id: string; status: string }[] = []
  on('agent.list', () => ({ value: agents.map(one => ({ ...one })) as any }))
  const toasts: string[] = []
  on('ui.toast', (_: any, e: any) => {
    toasts.push(e.text)

    return { value: undefined }
  })
  on('agent.spawn', (_: any, e: any) => ({ model: 'm', agentId: e.description }))
  on('session.info', () => ({ value: { state: { status: 'idle' } } }))
  on('session.start', (_: any, e: any) => ({ cwd: e.cwd }))
  on('session.state', (_: any, e: any) => ({ status: e.status }))
  const tool = { ran: { result: {}, text: 'no', isError: true } as any, during: async () => {} }
  on('tool.call', async () => {
    await tool.during()

    return tool.ran
  })
  // What the Mac says about sound, as each program would be found there.
  const sound = { pids: [] as number[], path: '', isMac: true, asked: 0, more: '' }
  on('process.run', (_: any, e: any) => {
    sound.asked += 1
    if (!sound.isMac) throw new Error('ENOENT')
    const stdout = e.argv[0].endsWith('ps') ? sound.path : said(sound.pids) + sound.more

    return { value: { exitCode: 0, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false } }
  })
  on('turn.complete', (_: any, e: any) => ({ text: e.answer }))
  const notes = { all: [] as any[], isDenied: false, env: { HOME: '/Users/x', ...(host === undefined ? {} : { CLAUDE_CODE_HOST_SESSION_ID: host.id }) } as Record<string, string | undefined> }
  on('fs.read', (_: any, e: any) => {
    if (host?.claim === undefined || e.path !== '/Users/x/.claude/clawd-figur/app') throw new Error('ENOENT')

    return { value: JSON.stringify(host.claim()) }
  })
  on('env.get', (_: any, e: any) => ({ value: notes.env[e.name] }))
  on('fs.write', (_: any, e: any) => {
    if (notes.isDenied) throw new Error('denied')
    notes.all.push([e.path, e.text])

    return { value: undefined }
  })
  await $.session.start({ cwd: '/', surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...BESIDE, surface: 'desktop' })
  const mood = async () => (await ui.find({ key: 'clawd' }))?.props.props.mood

  const costume = async () => (await ui.find({ key: 'clawd' }))?.props.props.costume

  const crew = async () => {
    const all = []
    for (const id of ['a', 'b', 'c', 'd', 'e', 'f', 'demo-1-0', 'demo-1-1', 'demo-1-2']) {
      const one = await ui.find({ key: `mini-${id}` })
      if (one !== undefined) all.push(`${id}:${one.props.props.mood}:${one.props.props.slot}`)
    }

    return all.join(' ')
  }
  const spawn = (id: string) =>
    $.agent.spawn({ prompt: 'p', description: id, subagentType: 'Explore' })

  const extras = async () => (await ui.find({ key: 'clawd' }))?.props.props.extras

  const says = async () => {
    const one = await ui.find({ key: 'bubble' })

    return one === undefined ? undefined : one.text
  }

  return { notes, sound, toasts, says, asked, tool, extras, clock, ui, mood, costume, kept, agents, crew, spawn }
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

test('a finished answer leaves a note with nothing but the time', async ($, on) => {
  const { clock, notes, mood } = await start($, on, [], {}, LATER)
  await mood()
  await $.turn.complete({ ...turn, reason: 'answer' })
  await clock.advance(1)
  expect(notes.all).toEqual([['/Users/x/.claude/clawd-figur/done', String(LATER)]])
  await $.turn.complete({ ...turn, reason: 'answer', agentId: 'a1' })
  await $.turn.complete({ ...turn, reason: 'aborted', isAborted: true })
  await clock.advance(1)
  expect(notes.all.length).toBe(1)
  notes.env = { USERPROFILE: 'C:\\Users\\x', CLAUDE_CONFIG_DIR: '/else' }
  await $.turn.complete({ ...turn, reason: 'answer' })
  await clock.advance(1)
  expect(notes.all[1][0]).toBe('/else/clawd-figur/done')
})

const files = (notes: any) => notes.all.map((one: any) => one[0].split('/').pop()).join(' ')

// The figure on the computer, as it has him from the start or comes later.
const figure = async ($: any, on: any, more = {}, stored = {}) => {
  let now = () => LATER
  const host: Host & { claim: () => unknown } = {
    id: 'local_15a633d5-ddbb-405a-92ec-1fe9a7531f75',
    claim: () => ({ at: now(), tasks: 9, days: 2, last: 1, best: 4, ...more }),
  }
  const all = await start($, on, limit(23).rateLimits, stored, LATER, host)
  now = () => LATER
  const states = () =>
    all.notes.all.filter((one: any) => one[0].includes('/code/') && one[0].endsWith('.json')).map((one: any) => ({ path: one[0], ...JSON.parse(one[1]) }))
  const state = () => states().pop()
  let past = 0
  const pass = async (ms: number) => {
    for (let left = ms; left > 0; left -= 1000) {
      past += Math.min(left, 1000)
      now = () => LATER + past
      await all.clock.advance(Math.min(left, 1000))
    }
  }

  return { ...all, host, states, state, pass }
}

test('started anew he still knows the limit, until its window ends', async ($, on) => {
  const at = (ms: number) => new Date(LATER + ms).toISOString()
  const week = { kind: 'seven_day', percentUsed: 3, resetsAt: at(9 * 3_600_000) }
  const kept = [{ kind: 'five_hour', percentUsed: 19, resetsAt: at(3_600_000) }, week]
  const host = { id: 'local_15a633d5-ddbb-405a-92ec-1fe9a7531f75', claim: () => ({ at: LATER, tasks: 9, days: 2, last: 1, best: 4 }) }
  const { notes, kept: store } = await start($, on, [], { limits: kept }, LATER, host)
  const state = () => JSON.parse(notes.all.filter((one: any) => one[0].endsWith(`${host.id}.json`)).pop()[1])
  expect([state().hours?.used, state().week?.used, state().used]).toEqual([19, 3, undefined])
  await $.session.measure({ context: {}, ...limit(25, at(3_600_000)) } as any)
  expect([state().hours?.used, state().used, (store.get('limits') as any)[0].percentUsed]).toEqual([25, 25, 25])
  expect(limitsOf(kept, LATER + 2 * 3_600_000)).toEqual([week])
  expect([limitsOf(undefined, 0), limitsOf([null, { kind: 'five_hour' }, 7], 0)]).toEqual([[], []])
})

test('a preview is one plain line', () => {
  expect(previewOf('## Fertig\n\n- **Alles** `ok`, siehe [hier](https://x.y)\n```ts\ncode\n```\nEnde')).toBe('Fertig Alles ok, siehe hier Ende')
  expect(previewOf('```\nnur code')).toBe('')
  expect(previewOf('x'.repeat(500)).length).toBe(160)
  expect(questionOf({ tool: 'AskUserQuestion', questions: [{ question: 'Welche Farbe?' }] })).toBe('Welche Farbe?')
  expect(questionOf({ tool: 'Bash', command: 'rm x', description: 'Delete x' })).toBe('Delete x')
  expect(questionOf({ tool: 'Edit', file_path: 'C:\\a\\b.ts' })).toBe('Edit: b.ts')
  expect(questionOf({ tool: 'mcp__a__b', questions: 'kaputt' })).toBe('')
})

test('the figure learns how the answer begins and what is asked', async ($, on) => {
  const { notes, mood, clock, tool } = await figure($, on)
  await mood()
  const last = (name: string) => notes.all.filter((one: any) => one[0].endsWith(`/${name}`)).pop()?.[1]
  await $.turn.complete({ ...turn, answer: '**Fertig.** Alles läuft.', reason: 'answer' })
  await clock.advance(1)
  expect(last('done')).toMatch(/^\d+\nFertig\. Alles läuft\.$/)
  tool.during = async () => void (await $.session.state({ status: 'waiting', waitingFor: 'permission prompt' }))
  await $.session.state({ status: 'busy' })
  await $.tool.call({ tool: 'Bash', command: 'rm x', description: 'Delete x' })
  await clock.advance(1)
  expect(last('asks')).toMatch(/\nClaude wants to delete something: Delete x$/)
  await $.session.state({ status: 'busy' })
  await $.session.state({ status: 'waiting' })
  await clock.advance(1)
  expect(last('asks')).toMatch(/^\d+$/)
})

test('a long chat is worth one word, and the figure learns how full it is', async ($, on) => {
  const { state, pass } = await figure($, on)
  const fill = (percent: number) => $.session.measure({ context: { window: 200_000, percent }, rateLimits: [], changed: ['context' as const] })
  await fill(82)
  await pass(21_000)
  expect([state().context, state().words, state().folder]).toEqual([82, '', ''])
})

test('files are made by writing and by handing over', () => {
  expect(madeBy({ tool: 'Write', file_path: '/a/b.pdf' }, '/x')).toEqual(['/a/b.pdf'])
  expect(madeBy({ tool: 'SendUserFile', files: ['b.pdf', 'C:\\c.html', 3, ''] }, '/x')).toEqual(['/x/b.pdf', 'C:\\c.html'])
  expect(madeBy({ tool: 'SendUserFile', files: ['b.pdf'] }, '')).toEqual([])
  expect(madeBy({ tool: 'Edit', file_path: '/a/b.ts' }, '/x')).toEqual([])
  expect(madeBy({ tool: 'Write', file_path: 7 }, '/x')).toEqual([])
  expect(withFiles(['/1', '/2', '/3', '/4', '/5'], ['/3', '/6'])).toEqual(['/6', '/3', '/1', '/2', '/4'])
})

test('the figure learns what was made in this turn, and when work last moved', async ($, on) => {
  const { state, tool, pass } = await figure($, on)
  await pass(21_000)
  expect([state().files, state().made, state().active]).toEqual([[], 0, 0])
  await $.session.state({ status: 'busy' })
  const began = state().active
  expect(began).toBe(LATER + 21_000)
  await $.tool.call({ tool: 'Write', file_path: '/a/kaputt.md', content: '' })
  expect(state().made).toBe(0)
  tool.ran = { result: {}, text: 'ok' }
  await $.tool.call({ tool: 'Write', file_path: '/a/b.md', content: '' })
  expect([state().files, state().made, state().active]).toEqual([['/a/b.md'], 1, began])
  await pass(130_000)
  expect(state().active).toBe(began)
  await $.tool.call({ tool: 'Bash', command: 'ls' })
  await pass(21_000)
  expect(state().active).toBe(began + 130_000)
  await $.session.state({ status: 'idle' })
  expect([state().made, state().active]).toEqual([1, 0])
  await $.session.state({ status: 'busy' })
  expect([state().files, state().made]).toEqual([['/a/b.md'], 0])
})

test('what deletes, overwrites or goes out is known, what only speaks of it is not', () => {
  const of = (command: string) => riskOf({ tool: 'Bash', command })
  for (const one of ['rm -rf build', 'cd /a && rm x', 'sudo rm x', 'find . -name y -delete', 'find . -exec rm {} +', 'ls | xargs rm -f', 'git clean -fd', 'if true; then rm x; fi', 'rm "my file"']) expect([one, of(one)]).toEqual([one, 'delete'])
  for (const one of ['git reset --hard HEAD~1', 'git checkout -- a.ts', 'git checkout .', 'git restore a.ts', 'git stash drop', 'git branch -D x', 'git -C /a reset --hard']) expect([one, of(one)]).toEqual([one, 'discard'])
  for (const one of ['git push --force', 'git push -f origin main', 'git push origin +main']) expect([one, of(one)]).toEqual([one, 'force'])
  for (const one of ['npm publish', 'gh release create v1', 'docker push a/b', 'vercel --prod']) expect([one, of(one)]).toEqual([one, 'publish'])
  for (const one of ['git push', 'git commit -m "x" && git push origin main', 'scp a me@host:/b', "curl -d 'a' https://x.de", 'gh pr create --title x']) expect([one, of(one)]).toEqual([one, 'upload'])
  for (const one of ['git commit -m "rm -rf all; git push"', "echo 'rm x'", 'npm run rm', 'git status', 'curl -fsSL https://x.de', 'git branch -d x', 'git checkout main', 'git restore --staged a', 'curl https://x.de', 'curl -d a http://localhost:3000', 'grep -r delete .', "cat > a <<'E'\nrm x\ngit push\nE\nls", 'npm test', 'docker run --rm x', 'git log --format=%h', 'ls format']) expect([one, of(one)]).toEqual([one, undefined])
  expect(['mcp__a__send_message', 'mcp__b_c__delete_file', 'mcp__a__outlook_trash_thread', 'mcp__a__read_message', 'mcp__a__list_sent', 'Read'].map(tool => riskOf({ tool }))).toEqual(['upload', 'delete', 'delete', undefined, undefined, undefined])
  expect(riskOf({ tool: 'Bash', command: 7 })).toBeUndefined()
  expect([riskText('delete', false), riskText('delete', true)]).toEqual(['Claude wants to delete something', 'Claude will etwas löschen'])
})

test('a turn in one line', () => {
  const ends = new Date(LATER + 3_600_000).toISOString()
  const at = (percentUsed: number, resetsAt = ends) => [{ kind: 'five_hour', percentUsed, resetsAt }] as any
  const one = turnAt(at(20), LATER)
  one.files.add('/a').add('/b').add('/a')
  one.isGreen = true
  const all = { hasRecap: true, hasCost: true }
  expect([costOf(one, at(26), LATER), costOf(one, at(19), LATER), costOf(one, [], LATER), costOf(one, at(26, new Date(LATER + 18_000_000).toISOString()), LATER)]).toEqual([6, 0, 0, 0])
  expect(recapOf(one, 6, LATER + 59_000, true, all)).toBe('')
  expect(recapOf(one, 6, LATER + 725_000, true, all)).toBe('12 min, 2 Dateien, Tests grün, ca. 6 % Limit')
  expect(recapOf(one, 0, LATER + 4_325_000, false, all)).toBe('1 h 12 min, 2 files, tests green')
  expect(recapOf(one, 6, LATER + 725_000, false, { hasRecap: false, hasCost: true })).toBe('about 6% of limit')
  expect(recapOf(one, 6, LATER + 725_000, false, { hasRecap: false, hasCost: false })).toBe('')
  expect([changedBy({ tool: 'Edit', file_path: '/a' }), changedBy({ tool: 'NotebookEdit', notebook_path: '/n' }), changedBy({ tool: 'Read', file_path: '/a' })]).toEqual(['/a', '/n', undefined])
})

test('the warning stands beside him as long as the question, and one word does where nobody is asked', async ($, on) => {
  const { says, tool, clock } = await start($, on)
  const above = await $.ui.mount({ ...ABOVE, surface: 'desktop' })
  const warning = async () => (await above.find({ key: 'warning' }))?.text
  tool.ran = { result: {}, text: 'ok' }
  let seen: unknown[] = []
  tool.during = async () => {
    await $.session.state({ status: 'waiting' })
    await clock.advance(20_000)
    seen.push(await warning())
    await $.session.state({ status: 'busy' })
    seen.push(await warning())
  }
  await $.session.state({ status: 'busy' })
  await $.tool.call({ tool: 'Bash', command: 'rm x' })
  await $.tool.call({ tool: 'Bash', command: 'ls' })
  expect(seen).toEqual(['Claude wants to delete something', undefined, undefined, undefined])
  seen = []
  tool.during = async () => void seen.push(await says())
  await $.tool.call({ tool: 'Bash', command: 'rm y' })
  await $.tool.call({ tool: 'Bash', command: 'git push' })
  await clock.advance(4_000)
  await $.tool.call({ tool: 'Bash', command: 'git push' })
  expect(seen).toEqual([undefined, 'Claude wants to send something out', undefined])
})

test('with the figure the turn is summed up in its language, and the answer is there to be read', async ($, on) => {
  let off: string[] = []
  const more = { isGerman: true, get off() { return off } }
  const { state, notes, pass, tool } = await figure($, on, more)
  tool.ran = { result: {}, text: '3 pass' }
  const last = (end: string) => notes.all.filter((one: any) => one[0].endsWith(end)).pop()?.[1]
  await $.session.state({ status: 'busy' })
  await $.tool.call({ tool: 'Edit', file_path: '/a/b.ts', old_string: 'a', new_string: 'b' })
  await $.tool.call({ tool: 'Bash', command: 'npm test' })
  await pass(130_000)
  await $.session.measure(limit(29))
  await $.turn.complete({ ...turn, answer: '**Fertig.**', reason: 'answer' })
  await pass(1_000)
  expect(state().words).toBe('2 min, 1 Datei, Tests grün')
  expect(last('/done')).toMatch(/\n2 min, 1 Datei, Tests grün · Fertig\.$/)
  expect(last('.txt')).toBe('**Fertig.**')
})

test('switched off in the figure, nothing of it is said or kept', async ($, on) => {
  const { state, notes, pass, tool } = await figure($, on, { off: ['risk', 'recap', 'cost', 'voice'] })
  tool.ran = { result: {}, text: 'ok' }
  await $.session.state({ status: 'busy' })
  await $.tool.call({ tool: 'Bash', command: 'git push' })
  expect(state().words).toBe('')
  await pass(130_000)
  await $.turn.complete({ ...turn, answer: 'Fertig.', reason: 'answer' })
  await pass(1_000)
  expect(state().words).toBe('')
  expect(notes.all.some((one: any) => one[0].endsWith('.txt'))).toBe(false)
})

test('without the figure he says himself that a chat is long, once', async ($, on) => {
  const { says } = await start($, on)
  const fill = (percent: number) => $.session.measure({ context: { window: 200_000, percent }, rateLimits: [], changed: ['context' as const] })
  await fill(60)
  expect(await says()).toBeUndefined()
  await fill(71)
  expect(await says()).toMatch(/^start a new chat\?/)
})

test('a claim counts only while it is fresh and whole', () => {
  const one = { at: 10_000, isOut: true, tasks: 3.5, days: -1, last: 'x', best: 7 }
  expect(claimOf(JSON.stringify(one), 12_000)).toEqual({ at: 10_000, isOut: true, tasks: 3, days: 0, last: 0, best: 7, isGerman: false, off: [] })
  const more = claimOf(JSON.stringify({ ...one, isGerman: true, off: ['risk', 3] }), 12_000)
  expect([more?.isGerman, more?.off]).toEqual([true, ['risk']])
  expect(claimOf(JSON.stringify(one), 17_000)).toBeUndefined()
  for (const bad of ['', 'null', '[]', '{"at":"1"}', '{"at":1']) expect(claimOf(bad, 1)).toBeUndefined()
  expect([isHostId('local_15a633d5-ddbb'), isHostId('local_../../x'), isHostId('session_15a633d5'), isHostId(undefined)]).toEqual([true, false, false, false])
})

test('the figure has him: he is not drawn here, and it is told what he does', async ($, on) => {
  const { mood, state, states, pass } = await figure($, on)
  expect(await mood()).toBeUndefined()
  expect(state().path).toBe('/Users/x/.claude/clawd-figur/code/local_15a633d5-ddbb-405a-92ec-1fe9a7531f75.json')
  expect([state().isHis, state().mood, state().used, state().limit, state().isAsking]).toEqual([true, 'idle', 23, '5H', false])
  await $.session.state({ status: 'busy' })
  expect([state().mood, state().isBusy]).toEqual(['work', true])
  await $.tool.call({ tool: 'Bash', command: 'false' })
  expect(state().mood).toBe('shock')
  expect(Object.keys(state()).sort()).toEqual(['active', 'at', 'files', 'folder', 'helpers', 'isAsking', 'isBusy', 'isGone', 'isHis', 'limit', 'look', 'made', 'mood', 'path', 'tasks', 'used', 'words'])
  await pass(4_000)
  const many = states().length
  await pass(10_000)
  expect(states().length).toBe(many)
  await pass(12_000)
  expect(states().length).toBe(many + 1)
  expect(await mood()).toBeUndefined()
})

test('the figure closes: he is back here, and says so once', async ($, on) => {
  const { host, mood, state, states, pass } = await figure($, on)
  ;(host as Host).claim = undefined
  await pass(1_000)
  // Unreadable for a moment is not closed.
  expect(await mood()).toBeUndefined()
  host.claim = () => ({ at: 0 })
  await pass(1_000)
  expect(await mood()).toBe('idle')
  expect(state().isHis).toBe(false)
  const many = states().length
  await pass(5_000)
  expect(states().length).toBe(many)
})

test('a figure that is just gone is missed soon', async ($, on) => {
  const { host, mood, pass } = await figure($, on)
  ;(host as Host).claim = undefined
  await pass(8_000)
  expect(await mood()).toBe('idle')
})

test('a figure that comes later takes him over', async ($, on) => {
  const { host, mood, states, pass } = await (async () => {
    const all = await figure($, on, { at: 0 })
    return all
  })()
  expect(await mood()).toBe('idle')
  expect(states()).toEqual([])
  host.claim = () => ({ at: LATER + 2_000 })
  await pass(2_000)
  expect(await mood()).toBeUndefined()
})

test('a question brings him to the band here, unless he is in the air', async ($, on) => {
  const { host, state, pass } = await figure($, on)
  const band = await $.ui.mount({ ...ABOVE, surface: 'desktop' })
  await $.session.state({ status: 'waiting', waitingFor: 'permission prompt' })
  expect(state().isAsking).toBe(true)
  expect(await band.find({ key: 'clawd-asks' })).toBeDefined()
  host.claim = () => ({ at: LATER + 1_000, isOut: true })
  await pass(1_000)
  expect(await band.find({ key: 'clawd-asks' })).toBeUndefined()
})

test('commands go on to the figure', async ($, on) => {
  const { state, kept, pass } = await figure($, on)
  const run = async (args: string) => {
    const { text } = await $.command.run({ ...command, args })

    return [state().word?.text, text]
  }
  for (const [args, word] of [
    ['ball', 'ball'], ['cookie', 'cookie'], ['usage', 'battery'], ['hat', 'bare on'], ['hat', 'bare off'],
    ['plain', 'plain on'], ['plain', 'plain off'], ['music', 'deaf on'], ['usage week', 'week on'], ['usage stunden', 'week off'], ['gift', 'gift'], ['gogh', 'wear gogh'],
    ['pet off', 'alone on'], ['pet on', 'alone off'],
    ['gold', 'wear gold'], ['focus 25', `focus ${LATER + 1_500_000}`], ['focus stop', 'focus 0'],
  ] as const) expect((await run(args))[0]).toBe(word)
  expect(kept.get('costume')).toBe('gogh')
  expect((await run('stats'))[1]).toMatch(/^Level 3, 9 tasks done.*Best ball game: 4\.$/)
  await $.command.run({ ...command, args: 'winter' })
  await $.command.run({ ...command, args: 'lab' })
  await pass(1_000)
  expect([state().look, state().mood]).toEqual([{ season: 'winter', part: 'day' }, 'lab'])
})

test('helpers and his words are told as well, a level only there', async ($, on) => {
  const { state, pass, spawn, kept } = await figure($, on, {}, { progress: { tasks: 2, days: 1, last: 1 } })
  await spawn('a')
  await pass(1_000)
  expect(state().helpers).toEqual([{ slot: 0, mood: 'work' }])
  await $.session.state({ status: 'busy' })
  await $.turn.complete({ ...turn, reason: 'answer' })
  expect([state().mood, state().words, state().tasks]).toEqual(['cheer', '', 3])
  expect((kept.get('progress') as any).tasks).toBe(3)
  await $.turn.complete({ ...turn, reason: 'error' })
  expect(state().words).toBe('oops')
  await pass(4_000)
  expect(state().words).toBe('')
})

test('without the app around it nothing is looked for', async ($, on) => {
  const { notes, clock, mood } = await start($, on, [], {}, LATER)
  await clock.advance(30_000)
  expect(await mood()).toBe('idle')
  expect(notes.all).toEqual([])
})

test('a question, an error and an answer each leave their own note', async ($, on) => {
  const { clock, notes, mood } = await start($, on)
  await mood()
  await $.session.state({ status: 'busy' })
  await $.session.state({ status: 'waiting' })
  await $.session.state({ status: 'waiting' })
  await clock.advance(1)
  expect(files(notes)).toBe('asks')
  await $.session.state({ status: 'busy' })
  await $.turn.complete({ ...turn, reason: 'error' })
  await $.turn.complete({ ...turn, reason: 'refusal' } as any)
  await clock.advance(1)
  expect(files(notes)).toBe('asks failed')
  await $.session.state({ status: 'waiting' })
  await clock.advance(1)
  expect(files(notes)).toBe('asks failed asks')
})

test('the limit running low, gone and fresh again are told once', async ($, on) => {
  const { clock, notes, mood } = await start($, on, [], {}, LATER)
  await mood()
  const ends = new Date(LATER + 600_000).toISOString()
  for (const used of [40, 82, 90]) await $.session.measure(limit(used, ends))
  await clock.advance(1)
  expect(files(notes)).toBe('nearly')
  await $.session.measure(limit(100, ends))
  await $.session.measure(limit(100, ends))
  await clock.advance(1)
  expect(files(notes)).toBe('nearly spent')
  await clock.advance(600_000)
  expect(files(notes)).toBe('nearly spent fresh')
  await $.session.measure(limit(3, new Date(LATER + 1.5e6).toISOString()))
  await clock.advance(900_000)
  expect(files(notes)).toBe('nearly spent fresh')
})

test('a limit already low at the start is no news, its new start is', async ($, on) => {
  const ends = new Date(LATER + 60_000).toISOString()
  const { clock, notes, mood } = await start($, on, limit(90, ends).rateLimits, {}, LATER)
  await mood()
  await clock.advance(1)
  expect(files(notes)).toBe('')
  await clock.advance(60_000)
  expect(files(notes)).toBe('fresh')
})

test('how near the limit is', () => {
  const at = (used: number, resetsAt?: string) => limit(used, resetsAt).rateLimits as any
  expect([levelAt([], 0), levelAt(at(79), 0), levelAt(at(80), 0), levelAt(at(100), 0)]).toEqual([undefined, 0, 1, 2])
  expect(freshAt(at(90), 0)).toBe(undefined)
  expect(freshAt(at(90, '1970-01-01T01:00:00Z'), 0)).toBe(3_600_000)
  expect(freshAt(at(40, '1970-01-01T01:00:00Z'), 0)).toBe(undefined)
})

test('a note that cannot be written costs nothing', async ($, on) => {
  const { clock, notes, mood } = await start($, on)
  notes.isDenied = true
  await $.turn.complete({ ...turn, reason: 'answer' })
  await clock.advance(1)
  expect(await mood()).toBe('cheer')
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
  for (const pose of ['idle', 'asleep', 'work', 'cheer', 'shock', 'wave', 'spent', 'vacuum', 'search', 'surf', 'build', 'wreck', 'lab', 'glow', 'puff', 'yoyo', 'fish', 'dance', 'study'] as const) {
    expect(await mood()).toBe(pose)
    await clock.advance(4_000)
  }
  expect(await mood()).toBe('idle')
})

test('an unknown pose is named', async ($, on) => {
  await start($, on, [], {}, new Date(2026, 11, 21, 18).getTime())
  const ran = await $.command.run({ ...command, args: 'tanzen' })
  expect(ran.text).toMatch(/does not know that.\nCostumes: .*van gogh.*\nNew costumes come by themselves on Dec 22, .*\nColors: blue/)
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

test('he answers in English, the old German words still work', async ($, on) => {
  const { mood } = await start($, on)
  const say = async (args: string) => (await $.command.run({ ...command, args })).text
  expect(await say('math')).toBe('Clawd has changed clothes.')
  expect(await say('mathe')).toBe('Clawd has changed clothes.')
  expect(await say('hide')).toMatch(/is gone/)
  expect(await say('weg')).toMatch(/is gone/)
  expect(await say('wave')).toMatch(/is here/)
  expect(await mood()).toBe('wave')
  expect(await say('erschöpft')).toMatch(/is here/)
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
  expect(ran.text).toMatch(/only for this session/)
  expect(await costume()).toBe('mathe')
  await $.session.state({ status: 'busy' })
  expect(await mood()).toBe('work')
})

test('a costume no longer known is left off', async ($, on) => {
  const { costume } = await start($, on, [], { costume: 'nobody' })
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

test('a small Clawd comes for each helper, and cheers as he is done', async ($, on) => {
  const { clock, agents, crew, spawn } = await start($, on)
  expect(await crew()).toBe('')
  agents.push({ id: 'a', status: 'running' }, { id: 'b', status: 'running' })
  await spawn('a')
  await spawn('b')
  expect(await crew()).toBe('a:work:0 b:work:1')
  agents[0]!.status = 'completed'
  await $.turn.complete({ ...turn, reason: 'answer', agentId: 'a' })
  await clock.advance(600)
  expect(await crew()).toBe('a:cheer:0 b:work:1')
  await clock.advance(2_500)
  expect(await crew()).toBe('b:work:1')
})

test('a helper between two turns stays', async ($, on) => {
  const { clock, agents, crew, spawn } = await start($, on)
  agents.push({ id: 'a', status: 'waiting' })
  await spawn('a')
  await $.turn.complete({ ...turn, reason: 'answer', agentId: 'a' })
  await clock.advance(60_000)
  expect(await crew()).toBe('a:work:0')
})

test('a failed helper is frightened, a stopped one just leaves', async ($, on) => {
  const { clock, agents, crew, spawn } = await start($, on)
  agents.push({ id: 'a', status: 'running' }, { id: 'b', status: 'running' })
  await spawn('a')
  await spawn('b')
  agents[0]!.status = 'failed'
  agents[1]!.status = 'killed'
  await clock.advance(3_100)
  expect(await crew()).toBe('a:shock:0')
  await clock.advance(3_000)
  expect(await crew()).toBe('')
})

test('a helper the engine never lists ends with his turn, or in time', async ($, on) => {
  const { clock, crew, spawn } = await start($, on)
  await spawn('a')
  await spawn('b')
  await clock.advance(10_000)
  expect(await crew()).toBe('a:work:0 b:work:1')
  await $.turn.complete({ ...turn, reason: 'error', agentId: 'a' })
  expect(await crew()).toBe('a:shock:0 b:work:1')
  await clock.advance(31 * 60_000)
  expect(await crew()).toBe('')
})

test('four fit, the rest is a number and moves up', async ($, on) => {
  const { clock, ui, agents, crew, spawn } = await start($, on)
  for (const id of ['a', 'b', 'c', 'd', 'e', 'f']) {
    agents.push({ id, status: 'running' })
    await spawn(id)
  }
  expect(await crew()).toBe('a:work:0 b:work:1 c:work:2 d:work:3')
  expect((await ui.find({ key: 'extra' }))?.text).toBe('+2')
  agents[1]!.status = 'completed'
  await clock.advance(6_000)
  expect(await crew()).toBe('a:work:0 c:work:2 d:work:3 e:work:1')
  expect((await ui.find({ key: 'extra' }))?.text).toBe('+1')
})

test('a narrow window shows fewer of them', async ($, on) => {
  const { agents, spawn } = await start($, on)
  for (const id of ['a', 'b', 'c']) {
    agents.push({ id, status: 'running' })
    await spawn(id)
  }
  const narrow = await $.ui.mount({
    ...BESIDE,
    props: { ...BESIDE.props, floatColumns: 26 },
    surface: 'desktop',
  })
  expect(await narrow.find({ key: 'mini-a' })).toBeDefined()
  expect(await narrow.find({ key: 'mini-b' })).toBeUndefined()
  expect((await narrow.find({ key: 'extra' }))?.text).toBe('+2')
})

test('he does not sleep while they work', async ($, on) => {
  const { clock, agents, mood, spawn } = await start($, on)
  agents.push({ id: 'a', status: 'running' })
  await spawn('a')
  await clock.advance(300_000)
  expect(await mood()).toBe('idle')
  agents[0]!.status = 'completed'
  await clock.advance(6_000)
  expect(await mood()).toBe('asleep')
})

test('the helpers come by command, and leave', async ($, on) => {
  const { clock, crew } = await start($, on)
  const ran = await $.command.run({ ...command, args: 'helfer' })
  expect(ran.text).toMatch(/Three small/)
  await clock.advance(2_000)
  expect(await crew()).toBe('demo-1-0:work:0 demo-1-1:work:1 demo-1-2:work:2')
  await clock.advance(6_800)
  expect(await crew()).toBe('demo-1-0:cheer:0 demo-1-1:shock:1 demo-1-2:work:2')
  await clock.advance(6_000)
  expect(await crew()).toBe('')
})

test('a small one is drawn in the costume, and pops out of the ground', async ($, on) => {
  const { ui, agents, spawn } = await start($, on, [], { costume: 'pirat' }, LATER)
  agents.push({ id: 'a', status: 'running' })
  await spawn('a')
  const look = async () => JSON.stringify(await ui.drawn({ in: 'mini-a' }))
  const top = (drawn: string) =>
    Math.min(...[...drawn.matchAll(/"top":([\d.]+)/g)].map(one => Number(one[1])))
  const first = top(await look())
  await ui.advance(600)
  const grown = await look()
  expect(top(grown) < first).toBe(true)
  expect(grown.length < 90_000).toBe(true)
})

// Looks at him as drawn: where he is, and his colours.
const CORNER = { x: 7, y: 2 }
const seen = async (ui: any) => {
  const tree = (await ui.drawn({ in: 'clawd' })) as any
  const him = tree.children[0]

  return {
    right: him.props.right as number,
    bottom: Math.round(him.props.bottom * 1000) / 1000,
    isRed: JSON.stringify(him).includes('#f2545b'),
    rects: him.children.length as number,
  }
}
const size = async (ui: any) => {
  const one = await ui.find({ key: 'clawd' })

  return [one.props.width, one.props.height]
}
const point = (ui: any, type: string, x: number, y: number, button?: string) =>
  ui.pointer({ type, x, y, in: 'clawd', ...(button === undefined ? {} : { button }) })
const lay = (ui: any, columns: number, rows: number) =>
  ui.resize({ columns, rows, in: 'clawd' })

test('stroking brings hearts, passing over does not', async ($, on) => {
  const { ui } = await start($, on)
  await lay(ui, 14, 5)
  await point(ui, 'enter', 2, 2)
  for (const x of [2, 5, 8]) await point(ui, 'move', x, 2)
  await ui.advance(150)
  expect((await seen(ui)).isRed).toBe(false)
  for (const x of [3, 9, 3, 9]) await point(ui, 'move', x, 2)
  await ui.advance(150)
  expect((await seen(ui)).isRed).toBe(true)
  await ui.advance(3_000)
  expect((await seen(ui)).isRed).toBe(false)
})

test('too many clicks make him angry, then he forgets', async ($, on) => {
  const { ui } = await start($, on)
  await lay(ui, 14, 5)
  const click = async () => {
    await point(ui, 'down', CORNER.x, CORNER.y, 'left')
    await point(ui, 'up', CORNER.x, CORNER.y, 'left')
  }
  await click()
  await ui.advance(150)
  const happy = await seen(ui)
  for (let i = 0; i < 4; i += 1) await click()
  await ui.advance(150)
  const angry = await seen(ui)
  expect(angry.isRed).toBe(true)
  expect(angry.rects === happy.rects).toBe(false)
  await ui.advance(4_000)
  await ui.advance(200)
  expect(await size(ui)).toEqual([14, 5])
  expect((await seen(ui)).isRed).toBe(false)
})

test('lifted he hangs at the pointer, falls, and walks home', async ($, on) => {
  const { ui } = await start($, on)
  await lay(ui, 14, 5)
  await point(ui, 'down', 7, 2, 'left')
  await point(ui, 'move', 3, 0, 'left')
  expect(await size(ui)).toEqual([68, 30])
  await lay(ui, 68, 30)
  // The same point of him: 7 from the right, 3 from the bottom.
  await point(ui, 'move', 31, 12, 'left')
  expect(await seen(ui)).toMatchObject({ right: 30, bottom: 15.0 })
  await point(ui, 'move', -50, -50, 'left')
  expect(await seen(ui)).toMatchObject({ right: 54, bottom: 25 })
  await point(ui, 'up', -50, -50, 'left')
  await ui.advance(400)
  const falling = await seen(ui)
  expect(falling.right).toBe(54)
  expect(falling.bottom < 25).toBe(true)
  await ui.advance(4_000)
  const walking = await seen(ui)
  expect(walking.bottom).toBe(0)
  expect(walking.right < 54).toBe(true)
  await ui.advance(10_000)
  expect(await seen(ui)).toMatchObject({ right: 0, bottom: 0 })
  expect(await size(ui)).toEqual([14, 5])
})

test('he can be caught again on his way', async ($, on) => {
  const { ui } = await start($, on)
  await lay(ui, 14, 5)
  await point(ui, 'down', 7, 2, 'left')
  await point(ui, 'move', 3, 0, 'left')
  await lay(ui, 68, 30)
  await point(ui, 'move', 31, 25, 'left')
  await point(ui, 'up', 31, 25, 'left')
  await ui.advance(700)
  // A press on the empty part of his room does nothing.
  await point(ui, 'down', 60, 3, 'left')
  await point(ui, 'move', 50, 3, 'left')
  await point(ui, 'up', 50, 3, 'left')
  const { right } = await seen(ui)
  await point(ui, 'down', 68 - right - 7, 27, 'left')
  await point(ui, 'move', 68 - right - 7, 15, 'left')
  const caught = await seen(ui)
  expect(caught.bottom > 10).toBe(true)
  await ui.advance(5_000)
  expect((await seen(ui)).bottom).toBe(caught.bottom)
})

test('his room shrinks again if he is never heard of', async ($, on) => {
  const { ui, clock } = await start($, on)
  await ui.post({ isAway: true }, { in: 'clawd' })
  expect(await size(ui)).toEqual([68, 30])
  await clock.advance(9_000)
  expect(await size(ui)).toEqual([14, 5])
  await ui.post({ isAway: 'x' }, { in: 'clawd' })
  expect(await size(ui)).toEqual([14, 5])
})

test('with less motion he is home at once', async ($, on) => {
  const { ui } = await start($, on)
  await ui.setMotionReduced(true)
  await lay(ui, 14, 5)
  await point(ui, 'down', 7, 2, 'left')
  await point(ui, 'move', 3, 0, 'left')
  await lay(ui, 68, 30)
  await point(ui, 'move', 31, 12, 'left')
  await point(ui, 'up', 31, 12, 'left')
  expect(await seen(ui)).toMatchObject({ right: 0, bottom: 0 })
  await ui.advance(4_000)
  expect(await size(ui)).toEqual([14, 5])
})

test('while he asks he is not lifted', async ($, on) => {
  await start($, on)
  const band = await $.ui.mount({ ...ABOVE, surface: 'desktop' })
  await $.session.state({ status: 'waiting', waitingFor: 'permission prompt' })
  await band.resize({ columns: 14, rows: 5, in: 'clawd-asks' })
  await band.pointer({ type: 'down', x: 7, y: 2, button: 'left', in: 'clawd-asks' })
  await band.pointer({ type: 'move', x: 2, y: 0, button: 'left', in: 'clawd-asks' })
  const tree = (await band.drawn({ in: 'clawd-asks' })) as any
  expect(tree.children[0].props).toMatchObject({ right: 0, bottom: 0 })
})

test('each tool has its look', () => {
  const look = (tool: string, more = {}) => activityOf({ tool, ...more })
  expect(look('Grep')).toBe('search')
  expect(look('WebSearch')).toBe('surf')
  expect(look('mcp__Claude_Browser__navigate')).toBe('surf')
  expect(look('Write')).toBe('build')
  expect(look('Edit', { old_string: 'a', new_string: 'a long one' })).toBe('build')
  expect(look('Edit', { old_string: 'a long one', new_string: '' })).toBe('wreck')
  expect(look('Task')).toBeUndefined()
  for (const command of ['npm test', 'npm run test', 'cd x && pytest -q', 'cargo test', 'sh ../test.sh | tail -4', 'npx vitest run']) {
    expect(look('Bash', { command })).toBe('lab')
  }
  expect(look('Bash', { command: 'npm test', run_in_background: true })).toBeUndefined()
  expect(look('Bash', { command: 'git rm a' })).toBe('wreck')
  expect(look('Bash', { command: 'cd a && rg b' })).toBe('search')
  expect(look('Bash', { command: 'curl x' })).toBe('surf')
  for (const command of ['npm run build', 'python3 a.py', 'echo latest', 'git commit -m "test"']) {
    expect(look('Bash', { command })).toBeUndefined()
  }
  expect(look('Bash')).toBeUndefined()
  expect(isFailed('36 pass\n1 fail')).toBe(true)
  expect(isFailed('37 pass\n0 fail')).toBe(false)
  expect(isFailed(undefined)).toBe(false)
})

test('levels and streaks add up', () => {
  expect([0, 2, 3, 8, 9, 18, 30].map(levelOf)).toEqual([1, 1, 2, 2, 3, 4, 5])
  let one = NONE
  for (const day of [5, 5, 6, 7]) one = withTask(one, day)
  expect(one).toEqual({ tasks: 4, days: 3, last: 7 })
  expect(streakOf(one, 8)).toBe(3)
  expect(streakOf(one, 9)).toBe(0)
  expect(withTask(one, 9).days).toBe(1)
  for (const odd of [undefined, null, 'x', [], { tasks: -1, days: 'a', last: NaN }]) {
    expect(progressOf(odd)).toEqual(NONE)
  }
  const at = (hour: number) => partOf(new Date(2026, 0, 5, hour).getTime())
  expect([0, 4, 5, 9, 10, 21, 22].map(at)).toEqual(['night', 'night', 'morning', 'morning', 'day', 'day', 'night'])
  expect(dayOf(new Date(2026, 0, 5, 0, 1).getTime())).toBe(dayOf(new Date(2026, 0, 5, 23, 59).getTime()))
})

test('he searches while Claude reads, then types on', async ($, on) => {
  const { mood, clock, tool } = await start($, on)
  tool.ran = { result: {}, text: 'ok' }
  await $.session.state({ status: 'busy' })
  expect(await mood()).toBe('work')
  await $.tool.call({ tool: 'Read', file_path: '/a' })
  expect(await mood()).toBe('search')
  // One that follows at once waits for its turn.
  await $.tool.call({ tool: 'Write', file_path: '/a', content: '' })
  expect(await mood()).toBe('search')
  await clock.advance(1_100)
  expect(await mood()).toBe('build')
  await clock.advance(2_000)
  expect(await mood()).toBe('work')
  await $.tool.call({ tool: 'Read', file_path: '/a' })
  await $.session.state({ status: 'idle' })
  expect(await mood()).toBe('idle')
})

test('tests glow or blow up', async ($, on) => {
  const { mood, clock, tool } = await start($, on)
  await $.session.state({ status: 'busy' })
  tool.ran = { result: {}, text: '37 pass 0 fail' }
  await $.tool.call({ tool: 'Bash', command: 'npm test' })
  expect(await mood()).toBe('glow')
  await clock.advance(4_000)
  tool.ran = { result: {}, text: '36 pass, 1 failed' }
  await $.tool.call({ tool: 'Bash', command: 'npm test | tail' })
  expect(await mood()).toBe('puff')
  await clock.advance(4_000)
  tool.ran = { result: {}, text: 'no', isError: true }
  await $.tool.call({ tool: 'Bash', command: 'npm test' })
  expect(await mood()).toBe('puff')
})

test('in a long turn he plays, and stops as it ends', async ($, on) => {
  const { mood, clock } = await start($, on)
  await $.session.state({ status: 'busy' })
  await clock.advance(170_000)
  expect(await mood()).toBe('work')
  await clock.advance(15_000)
  expect(await mood()).toBe('yoyo')
  await clock.advance(20_000)
  expect(await mood()).toBe('work')
  await clock.advance(20_000)
  expect(await mood()).toBe('fish')
  await $.session.state({ status: 'idle' })
  expect(await mood()).toBe('idle')
  await clock.advance(60_000)
  expect(await mood()).toBe('idle')
})

test('tasks are kept, and a level is cheered', async ($, on) => {
  const { mood, extras, kept, clock } = await start($, on)
  const done = () => $.turn.complete({ ...turn, reason: 'answer' })
  await done()
  await done()
  expect(await mood()).toBe('cheer')
  expect((await extras()).level).toBe(1)
  await done()
  expect(await mood()).toBe('levelup')
  expect((await extras()).level).toBe(2)
  expect((kept.get('progress') as any).tasks).toBe(3)
  await clock.advance(6_000)
  expect(await mood()).toBe('idle')
  const ran = await $.command.run({ ...command, args: 'stand' })
  expect(ran.text).toMatch(/Level 2, 3 tasks done, 1 day in a row. 6 more/)
})

test('a streak shows, and plain takes it off', async ($, on) => {
  const { extras, kept } = await start($, on, [], { progress: { tasks: 40, days: 8, last: 99_999_999 } })
  expect(await extras()).toMatchObject({ hasFlame: true, hasCrown: true, level: 5 })
  await $.command.run({ ...command, args: 'schlicht' })
  expect(await extras()).toMatchObject({ part: 'day', hasFlame: false, hasCrown: false, level: 5 })
  expect(kept.get('isPlain')).toBe(true)
  await $.command.run({ ...command, args: 'plain' })
  expect(await extras()).toMatchObject({ hasFlame: true, hasCrown: true })
})

test('gold is tried on first, and kept once earned', async ($, on) => {
  const { costume, clock, kept } = await start($, on, [], { costume: 'pirat' }, LATER)
  await $.command.run({ ...command, args: 'gold' })
  expect(await costume()).toBe('gold')
  await clock.advance(5_000)
  const ran = await $.command.run({ ...command, args: 'diamant' })
  expect(ran.text).toMatch(/from level 10/)
  await clock.advance(6_000)
  expect(await costume()).toBe('diamond')
  await clock.advance(5_000)
  expect(await costume()).toBe('pirat')
  expect(kept.get('costume')).toBe('pirat')
  await $.command.run({ ...command, args: 'gold' })
  await $.command.run({ ...command, args: 'boxer' })
  await clock.advance(11_000)
  expect(await costume()).toBe('boxer')
})

test('a colour is his at once, in both languages', async ($, on) => {
  const { costume, clock, kept } = await start($, on)
  for (const [word, name] of [['blau', 'blue'], ['grün', 'green'], ['gruen', 'green'], ['rosa', 'pink'], ['lila', 'purple'], ['türkis', 'teal'], ['Pink', 'pink']] as const) {
    await $.command.run({ ...command, args: word })
    expect(await costume()).toBe(name)
    expect(kept.get('costume')).toBe(name)
  }
  await clock.advance(20_000)
  expect(await costume()).toBe('pink')
  const ran = await $.command.run({ ...command, args: 'regenbogen' })
  expect(ran.text).toMatch(/does not know/)
})

test('who earned gold keeps it', async ($, on) => {
  const { costume, clock, kept } = await start($, on, [], { progress: { tasks: 30, days: 1, last: 0 } })
  await $.command.run({ ...command, args: 'gold' })
  await clock.advance(20_000)
  expect(await costume()).toBe('gold')
  expect(kept.get('costume')).toBe('gold')
})

// What he wears or holds shows in how many pieces he is drawn of.
const looks = async (ui: any): Promise<string> =>
  JSON.stringify(((await ui.drawn({ in: 'clawd' })) as any).children[0])
const COOKIE = '#d9a05b'

test('the cookie shows under the pointer and is eaten', async ($, on) => {
  const { ui } = await start($, on)
  await lay(ui, 14, 5)
  expect((await looks(ui)).includes(COOKIE)).toBe(false)
  await point(ui, 'enter', 7, 3)
  await ui.advance(900)
  expect((await looks(ui)).includes(COOKIE)).toBe(true)
  await point(ui, 'down', 1, 0, 'left')
  await point(ui, 'up', 1, 0, 'left')
  await ui.advance(150)
  expect((await looks(ui)).includes('#5a2a1c')).toBe(true)
  await point(ui, 'leave', 20, 3)
  await ui.advance(3_000)
  expect((await looks(ui)).includes(COOKIE)).toBe(false)
})

test('the cookie waits for the pointer, and can be pulled to him', async ($, on) => {
  const { ui } = await start($, on)
  await lay(ui, 40, 14)
  const drawn = async () => JSON.stringify(await ui.drawn({ in: 'clawd' }))
  // Only passing by brings none.
  await point(ui, 'enter', 33, 12)
  await ui.advance(150)
  await point(ui, 'leave', 10, 2)
  await ui.advance(900)
  expect((await drawn()).includes(COOKIE)).toBe(false)
  await point(ui, 'enter', 33, 12)
  await ui.advance(900)
  expect((await drawn()).includes(COOKIE)).toBe(true)
  await point(ui, 'leave', 20, 2)
  await ui.advance(900)
  expect((await drawn()).includes(COOKIE)).toBe(true)
  await point(ui, 'enter', 27, 9)
  await ui.advance(4_000)
  expect((await drawn()).includes(COOKIE)).toBe(true)
  const pieces = async () => ((await ui.drawn({ in: 'clawd' })) as any).children.length
  const usual = await pieces()
  // Let go somewhere else it goes back.
  await point(ui, 'down', 27, 9, 'left')
  await point(ui, 'move', 10, 4, 'left')
  expect(await pieces()).toBe(usual + 1)
  expect((await looks(ui)).includes(COOKIE)).toBe(false)
  await point(ui, 'up', 10, 4, 'left')
  await ui.advance(150)
  expect(await pieces()).toBe(usual)
  expect((await looks(ui)).includes(COOKIE)).toBe(true)
  // Over him he eats it, and is not picked up.
  await point(ui, 'down', 27, 9, 'left')
  await point(ui, 'move', 31, 11, 'left')
  await point(ui, 'move', 33, 12, 'left')
  const place = ((await ui.drawn({ in: 'clawd' })) as any).children[0].props
  expect([place.right, place.bottom]).toEqual([0, 0])
  await point(ui, 'up', 33, 12, 'left')
  await ui.advance(1_200)
  expect(await pieces()).toBe(usual)
  expect((await looks(ui)).includes('#c98a4b')).toBe(true)
})

test('five cookies make him round for a while', async ($, on) => {
  const { ui } = await start($, on)
  await lay(ui, 14, 5)
  // At night he yawns.
  await $.command.run({ ...command, args: 'plain' })
  const usual = await looks(ui)
  for (let i = 0; i < 5; i += 1) {
    const ran = await $.command.run({ ...command, args: 'keks' })
    expect(ran.text).toBe('Yum!')
    await ui.advance(1_700)
  }
  const round = await looks(ui)
  expect(round.includes(COOKIE)).toBe(false)
  expect(round === usual).toBe(false)
  expect(round.includes('#5a2a1c')).toBe(true)
  await ui.advance(9_000)
  expect((await looks(ui)).includes('#5a2a1c')).toBe(false)
})

test('he is called clawd, and knolle still reaches him', async ($, on) => {
  const { asked, mood } = await start($, on, [], { taken: true })
  expect(asked.map(one => [one.name, one.aliases])).toEqual([['clawd', ['knolle']], ['clawd', undefined]])
  expect(await mood()).toBe('idle')
  const ran = await $.command.run({ ...command, args: 'help' })
  expect(ran.text).toMatch(/^Costumes: original/)
})

test('seasons, pets and presents go by the figures', () => {
  const on = (month: number, day = 15) => new Date(2026, month - 1, day).getTime()
  expect([1, 3, 6, 9, 11, 12].map(one => seasonOf(on(one)))).toEqual(['winter', 'spring', 'summer', 'autumn', 'autumn', 'winter'])
  expect([on(10, 23), on(10, 24), on(10, 31), on(11, 1)].map(isHalloween)).toEqual([false, true, true, false])
  expect([1, 2, 3, 4, 7, 8].map(petOf)).toEqual([0, 0, 1, 2, 2, 3])
  let last = nextGift(undefined, 20_000)
  const seen = new Set([last.item])
  for (let day = 20_001; day < 20_060; day += 1) {
    const next = nextGift(last, day)
    expect(next.item === last.item).toBe(false)
    expect(giftOf(next)).toEqual(next)
    last = next
    seen.add(last.item)
  }
  expect(seen.size).toBe(ACCESSORIES.length)
  for (const odd of [undefined, null, 1, {}, { day: 1, item: 99 }, { day: 'a', item: 1 }]) {
    expect(giftOf(odd)).toBeUndefined()
  }
  expect(['', '1', '180', '0', '181', '-5', 'x', '2.5'].map(minutesOf)).toEqual([25, 1, 180, undefined, undefined, undefined, undefined, undefined])
})

test('the first task of a day brings a present', async ($, on) => {
  const { ui, extras, kept, says, clock } = await start($, on)
  expect((await extras()).hasGift).toBe(false)
  expect((await $.command.run({ ...command, args: 'gift' })).text).toMatch(/No present right now/)
  await $.turn.complete({ ...turn, reason: 'answer' })
  expect((await extras()).hasGift).toBe(true)
  expect(await says()).toBe('a present!')
  expect(await size(ui)).toEqual([18, 5])
  await lay(ui, 18, 5)
  await point(ui, 'down', 2, 4, 'left')
  const { hasGift, accessory } = await extras()
  expect(hasGift).toBe(false)
  expect(ACCESSORIES.includes(accessory)).toBe(true)
  expect(kept.get('gift')).toBeDefined()
  expect(await size(ui)).toEqual([14, 5])
  await clock.advance(10_000)
  await $.turn.complete({ ...turn, reason: 'answer' })
  expect((await extras()).hasGift).toBe(false)
  expect((await $.command.run({ ...command, args: 'gift' })).text).toMatch(/still wears the last one/)
})

test('he says little, and nothing when told to be quiet', async ($, on) => {
  const { says, clock } = await start($, on)
  await $.turn.complete({ ...turn, reason: 'error' })
  expect(await says()).toBe('oops')
  await clock.advance(4_000)
  expect(await says()).toBeUndefined()
  // Small talk again only after half an hour, and none over a task done.
  await $.turn.complete({ ...turn, reason: 'error' })
  expect(await says()).toBeUndefined()
  await $.turn.complete({ ...turn, reason: 'answer' })
  expect(await says()).toBe('a present!')
  await clock.advance(4_000)
  await $.turn.complete({ ...turn, reason: 'answer' })
  expect(await says()).toBeUndefined()
  await clock.advance(1_800_000)
  await $.turn.complete({ ...turn, reason: 'error' })
  expect(await says()).toBe('uh-oh')
  await clock.advance(1_804_000)
  await $.command.run({ ...command, args: 'quiet' })
  await $.turn.complete({ ...turn, reason: 'error' })
  expect(await says()).toBeUndefined()
})

test('he takes off only his hat, and a new present goes on again', async ($, on) => {
  const now = new Date(2027, 1, 1, 12).getTime()
  const today = dayOf(now)
  const progress = { tasks: 12, days: 7, last: today }
  const { extras, kept, ui } = await start($, on, [], { progress, gift: { day: today - 1, item: 6 } }, now)
  const before = await looks(ui)
  const first = await extras()
  expect(first.accessory).toBe('propeller cap')
  const ran = await $.command.run({ ...command, args: 'mütze' })
  expect(ran.text).toMatch(/takes off his propeller cap/)
  expect(await extras()).toEqual({ ...first, isBare: true })
  expect(kept.get('isBare')).toBe(true)
  await ui.advance(150)
  expect((await looks(ui)).length < before.length).toBe(true)
  await $.command.run({ ...command, args: 'hat' })
  expect((await extras()).isBare).toBe(false)
  await $.command.run({ ...command, args: 'hat' })
  expect((await $.command.run({ ...command, args: 'gift' })).text).toMatch(/In the present/)
  expect((await extras()).isBare).toBe(false)
  expect(kept.get('isBare')).toBe(false)
  await $.command.run({ ...command, args: 'plain' })
  expect((await $.command.run({ ...command, args: 'hat' })).text).toMatch(/clawd plain/)
  expect(kept.get('isBare')).toBe(false)
})

test('bare stays bare over a restart', async ($, on) => {
  const { extras } = await start($, on, [], { isBare: true, gift: { day: 1, item: 6 } })
  expect((await extras()).isBare).toBe(true)
})

test('bare by night he wears no nightcap either', () => {
  const extras = { part: 'night', hasCrown: true, accessory: 'sunglasses', season: 'none', minutes: 0, level: 1 } as any
  const on = adorn('idle', 0, { ...extras, isBare: false })
  expect(on.length > 0).toBe(true)
  expect(adorn('idle', 0, { ...extras, isBare: true })).toEqual([])
  expect(adorn('work', 0, { ...extras, part: 'day', isBare: true })).toEqual([])
})

test('which programs play music', () => {
  expect(playing(said([963, 12, 963]))).toEqual([963, 12])
  expect(playing(said([]))).toEqual([])
  expect(playing(said([963], 'BuiltInMicrophoneDevice'))).toEqual([])
  expect(playing(`${said([963])}   pid 9(Google Chrome): [0x1] NoIdleSleepAssertion named: "WebRTC has active PeerConnections"`)).toEqual([])
  for (const one of [CHROME, '/Applications/Spotify.app/Contents/MacOS/Spotify', '/System/Applications/Music.app/Contents/MacOS/Music', '/System/Library/Frameworks/WebKit.framework/Versions/A/XPCServices/com.apple.WebKit.GPU.xpc/Contents/MacOS/com.apple.WebKit.GPU']) {
    expect(isPlayer(one)).toBe(true)
  }
  for (const one of ['', '/Applications/Discord.app/Contents/MacOS/Discord', '/Applications/Claude.app/Contents/MacOS/Claude', '/Applications/zoom.us.app/Contents/MacOS/zoom.us', '/usr/sbin/systemsoundserverd']) {
    expect(isPlayer(one)).toBe(false)
  }
})

test('with music he dances, works on with headphones, and stops after it', async ($, on) => {
  const { clock, mood, extras, sound, ui } = await start($, on)
  sound.pids = [963]
  sound.path = CHROME
  await clock.advance(3_100)
  expect(await mood()).toBe('idle')
  await clock.advance(3_000)
  expect(await mood()).toBe('dance')
  await clock.advance(600_000)
  expect(await mood()).toBe('dance')
  await $.session.state({ status: 'busy' })
  expect(await mood()).toBe('work')
  expect((await extras()).hasMusic).toBe(true)
  await ui.advance(150)
  expect((await looks(ui)).includes('#5d6a84')).toBe(true)
  await $.session.state({ status: 'waiting' })
  expect(await mood()).toBe('wave')
  await $.session.state({ status: 'idle' })
  expect(await mood()).toBe('dance')
  sound.pids = []
  await clock.advance(6_100)
  expect(await mood()).toBe('idle')
  expect((await extras()).hasMusic).toBe(false)
  await clock.advance(100_000)
  expect(await mood()).toBe('idle')
  await clock.advance(30_000)
  expect(await mood()).toBe('asleep')
})

test('a short sound or another program brings no dance', async ($, on) => {
  const { clock, mood, sound } = await start($, on)
  sound.path = CHROME
  sound.pids = [963]
  await clock.advance(3_100)
  sound.pids = []
  await clock.advance(3_000)
  sound.pids = [963]
  await clock.advance(3_000)
  expect(await mood()).toBe('idle')
  sound.pids = [77]
  sound.path = '/Applications/Discord.app/Contents/MacOS/Discord'
  await clock.advance(12_000)
  expect(await mood()).toBe('idle')
})

test('music can be turned off, and that is kept', async ($, on) => {
  const { clock, mood, sound, kept } = await start($, on)
  sound.path = CHROME
  sound.pids = [963]
  await clock.advance(6_200)
  expect(await mood()).toBe('dance')
  expect((await $.command.run({ ...command, args: 'dance' })).text).toMatch(/already dances/)
  await $.command.run({ ...command, args: 'music' })
  expect(await mood()).toBe('idle')
  expect(kept.get('isDeaf')).toBe(true)
  const { asked } = sound
  await clock.advance(30_000)
  expect(sound.asked).toBe(asked)
  expect(await mood()).toBe('idle')
  await $.command.run({ ...command, args: 'musik' })
  await clock.advance(6_200)
  expect(await mood()).toBe('dance')
})

test('off a Mac he soon stops asking', async ($, on) => {
  const { clock, mood, sound } = await start($, on)
  sound.isMac = false
  await clock.advance(60_000)
  expect(sound.asked).toBe(3)
  expect(await mood()).toBe('idle')
})

test('he dances until told to stop, or for three minutes', async ($, on) => {
  const { mood, clock } = await start($, on)
  await $.command.run({ ...command, args: 'dance' })
  expect(await mood()).toBe('dance')
  await $.session.state({ status: 'busy' })
  expect(await mood()).toBe('dance')
  await $.session.state({ status: 'waiting', waitingFor: 'permission prompt' })
  expect(await mood()).toBe('wave')
  await $.session.state({ status: 'idle' })
  await $.command.run({ ...command, args: 'dance' })
  expect(await mood()).toBe('idle')
  await $.command.run({ ...command, args: 'dance' })
  await clock.advance(181_000)
  expect(await mood() === 'dance').toBe(false)
})

test('focus counts down, then he cheers', async ($, on) => {
  const { mood, extras, clock, says, toasts } = await start($, on)
  expect((await $.command.run({ ...command, args: 'focus 999' })).text).toMatch(/1 to 180/)
  await $.command.run({ ...command, args: 'focus 5' })
  expect(await mood()).toBe('study')
  expect((await extras()).minutes).toBe(5)
  await clock.advance(61_000)
  expect((await extras()).minutes).toBe(4)
  await $.session.state({ status: 'busy' })
  expect(await mood()).toBe('work')
  await $.session.state({ status: 'idle' })
  await clock.advance(180_000)
  expect(await mood()).toBe('study')
  await clock.advance(60_000)
  expect(await mood()).toBe('cheer')
  expect(await says()).toBe('time for a break!')
  expect(toasts.length).toBe(1)
  expect((await extras()).minutes).toBe(0)
  await clock.advance(10_000)
  expect(await mood()).toBe('idle')
  await $.command.run({ ...command, args: 'focus' })
  expect((await extras()).minutes).toBe(25)
  await $.command.run({ ...command, args: 'focus stop' })
  expect(await mood()).toBe('idle')
  await clock.advance(1_600_000)
  expect(toasts.length).toBe(1)
})

test('the pet can stay away', async ($, on) => {
  const { extras, kept } = await start($, on, [], { progress: { tasks: 12, days: 1, last: 1 } })
  expect((await extras()).pet).toBe(1)
  expect((await $.command.run({ ...command, args: 'pet off' })).text).toMatch(/pet on brings/)
  expect((await extras()).pet).toBe(0)
  expect(kept.get('isAlone')).toBe(true)
  expect((await $.command.run({ ...command, args: 'pet on' })).text).toMatch(/leash/)
  expect((await extras()).pet).toBe(1)
})

test('a season and the pet can be looked at', async ($, on) => {
  const { ui, extras, clock } = await start($, on)
  await $.command.run({ ...command, args: 'halloween' })
  expect(await extras()).toMatchObject({ hasPumpkin: true, season: 'autumn' })
  await $.command.run({ ...command, args: 'pet' })
  expect(await extras()).toMatchObject({ hasPumpkin: false, pet: 2 })
  expect(await size(ui)).toEqual([18, 5])
  await clock.advance(21_000)
  expect((await extras()).pet).toBe(0)
  expect(await size(ui)).toEqual([14, 5])
})

const ballAt = async (ui: any) => {
  const tree = (await ui.drawn({ in: 'clawd' })) as any
  const one = tree.children.find((child: any) => child?.props?.width === 2.5)

  return one === undefined ? undefined : { x: one.props.right + 1.25, y: one.props.bottom + 0.57 }
}
const hit = async (ui: any) => {
  const at = await ballAt(ui)
  if (at === undefined) throw new Error('no ball')
  await ui.pointer({ type: 'down', button: 'left', in: 'clawd', x: Math.floor(68 - at.x), y: Math.floor(30 - at.y), fine: { x: 68 - at.x, y: 30 - at.y } })
}

test('the ball flies, comes back when hit, and the score is kept', async ($, on) => {
  const { ui, kept, says } = await start($, on)
  await lay(ui, 14, 5)
  expect(await ballAt(ui)).toBeUndefined()
  await $.command.run({ ...command, args: 'ball' })
  await ui.advance(200)
  expect(await size(ui)).toEqual([68, 30])
  await lay(ui, 68, 30)
  await ui.advance(1_200)
  for (let i = 0; i < 3; i += 1) {
    const before = await ballAt(ui)
    expect(before!.x > 14).toBe(true)
    await hit(ui)
    // Hit once, not twice.
    await hit(ui)
    await ui.advance(1_000)
  }
  await ui.advance(3_000)
  expect(await ballAt(ui)).toBeUndefined()
  await ui.advance(3_000)
  expect(kept.get('best')).toBe(3)
  expect(await size(ui)).toEqual([14, 5])
  expect(await says()).toBe('3! New record!')
  expect((await $.command.run({ ...command, args: 'stats' })).text).toMatch(/Best ball game: 3/)
})

test('a missed ball ends the game, a narrow window has none', async ($, on) => {
  const { ui, kept } = await start($, on)
  await lay(ui, 14, 5)
  await $.command.run({ ...command, args: 'ball' })
  await lay(ui, 68, 30)
  await ui.advance(800)
  await ui.pointer({ type: 'down', button: 'left', in: 'clawd', x: 1, y: 1 })
  await ui.advance(6_000)
  expect(await size(ui)).toEqual([14, 5])
  expect(kept.get('best')).toBeUndefined()
  await $.command.run({ ...command, args: 'ball' })
  await lay(ui, 20, 30)
  await ui.advance(4_000)
  expect(await ballAt(ui)).toBeUndefined()
  expect(await size(ui)).toEqual([14, 5])
})

// What the session still holds from a version that knew less.
const OLD = { part: 'night', hasFlame: false, hasCrown: false, level: 1, treats: 2 }
for (const [name, old] of [['without', OLD], ['with a broken', { ...OLD, games: null, treats: null }]] as const) {
  test(`the game starts over a state ${name} count of games`, async ($, on) => {
    let isOld = true
    on('state.get', { plugin: 'knolle', key: 'extras' }, (_: any, e: any, next: any) =>
      isOld ? { value: { value: old as any, version: 0 } } : next(e),
    )
    on('state.set', { plugin: 'knolle', key: 'extras' }, (_: any, e: any, next: any) => {
      isOld = false

      return next(e)
    })
    const { ui, extras } = await start($, on)
    expect(await extras()).toMatchObject({ games: 0, pet: 0, accessory: 'none' })
    await lay(ui, 14, 5)
    await $.command.run({ ...command, args: 'ball' })
    expect((await extras()).games).toBe(1)
    await ui.advance(200)
    expect(await size(ui)).toEqual([68, 30])
    await lay(ui, 68, 30)
    await ui.advance(1_200)
    expect(await ballAt(ui)).toBeDefined()
  })
}

const FIVE = { kind: 'five_hour', percentUsed: 71, resetsAt: new Date(3 * 3_600_000).toISOString() }
const WEEK = { kind: 'seven_day', percentUsed: 25, resetsAt: new Date(4 * 86_400_000).toISOString() }

test('the chat gets the five hours until they begin anew', () => {
  expect(windowOf([WEEK, FIVE], 'five_hour', 0)).toEqual({ used: 71, ends: 3 * 3_600_000 })
  expect([windowOf([WEEK], 'five_hour', 0), windowOf([FIVE], 'five_hour', 3 * 3_600_000), windowOf([{ ...FIVE, resetsAt: undefined }], 'five_hour', 0)]).toEqual([undefined, undefined, undefined])
})

test('the battery takes the limit the plan has', () => {
  expect(batteryOf([], 0)).toBeNull()
  expect(batteryOf([WEEK, FIVE], 0)).toEqual({ used: 71, label: '5H' })
  expect(batteryOf([WEEK], 0)).toEqual({ used: 25, label: 'WEEK' })
  const high = [FIVE, { ...WEEK, percentUsed: 95 }]
  expect(batteryOf(high, 0)).toEqual({ used: 71, label: '5H' })
  expect(batteryOf(high, 0, true)).toEqual({ used: 95, label: 'WEEK' })
  expect(levelAt(high, 0)).toBe(1)
  expect(batteryOf([FIVE, { ...WEEK, percentUsed: 100 }], 0)).toEqual({ used: 100, label: 'WEEK' })
  expect(batteryOf([{ ...FIVE, percentUsed: 100 }, WEEK], 0, true)).toEqual({ used: 100, label: '5H' })
  expect(batteryOf([FIVE], 0, true)).toEqual({ used: 71, label: '5H' })
  expect(batteryOf([{ ...FIVE, percentUsed: 98 }, { ...WEEK, percentUsed: 95 }], 0)).toEqual({ used: 98, label: '5H' })
  expect(batteryOf([{ kind: 'spend_limit', percentUsed: 130 }], 0)).toEqual({ used: 100, label: '' })
  // The five hours are over: nothing used yet.
  expect(batteryOf([FIVE], 4 * 3_600_000)).toEqual({ used: 0, label: '5H' })
  expect(usageText([FIVE, WEEK], 0)).toBe('5 hours: 71% used, starts again in 3 h 0 min\nWeek: 25% used, starts again in 4 d 0 h')
  expect(usageText([], 0)).toMatch(/No figures yet/)
})

const isCharged = async (ui: any): Promise<boolean> => {
  const tree = (await ui.drawn({ in: 'clawd' })) as any

  return tree.children.some((one: any) => one?.key === 'battery' || one?.props?.height === (15 * 5) / 22)
}

test('usage shows the battery for a while', async ($, on) => {
  const { ui, clock, extras } = await start($, on, [FIVE, WEEK], {}, 0)
  await lay(ui, 14, 5)
  expect(await isCharged(ui)).toBe(false)
  expect((await $.command.run({ ...command, args: 'usage' })).text).toMatch(/^5 hours: 71% used/)
  expect(await size(ui)).toEqual([14, 8])
  await lay(ui, 14, 8)
  expect(await isCharged(ui)).toBe(true)
  await $.session.measure({ ...limit(90), changed: ['rateLimits'] })
  expect((await extras()).battery).toEqual({ used: 90, label: '5H' })
  await clock.advance(13_000)
  expect(await size(ui)).toEqual([14, 5])
  await lay(ui, 14, 5)
  expect(await isCharged(ui)).toBe(false)
})

const chargeOf = async (ui: any) => {
  const tree = (await ui.drawn({ in: 'clawd' })) as any

  return tree.children.find((one: any) => one?.props?.height === (15 * 5) / 22)?.props
}

test('lifted he holds the battery up, whole wherever he is', async ($, on) => {
  const { ui } = await start($, on, [FIVE])
  await lay(ui, 14, 5)
  await point(ui, 'down', 7, 2, 'left')
  await point(ui, 'move', 3, 0, 'left')
  // His room has not grown yet: rather none than half of one.
  expect(await chargeOf(ui)).toBeUndefined()
  await lay(ui, 68, 30)
  const places = []
  for (const [x, y] of [[61, 27], [40, 10], [31, -20], [-10, -20], [-10, 27], [90, -20]] as const) {
    await point(ui, 'move', x, y, 'left')
    const one = await chargeOf(ui)
    const him = await seen(ui)
    expect(one).toBeDefined()
    expect(one.right >= 0 && one.right + one.width <= 68).toBe(true)
    expect(one.bottom >= 0 && one.bottom + one.height <= 30.01).toBe(true)
    places.push(one.bottom > him.bottom + 3 ? 'over' : one.right === him.right ? 'under' : 'beside')
  }
  expect([...new Set(places)]).toEqual(['over'])
  await point(ui, 'up', 31, 5, 'left')
  for (let i = 0; i < 80; i += 1) {
    expect(await chargeOf(ui)).toBeUndefined()
    await ui.advance(100)
  }
  expect(await seen(ui)).toMatchObject({ right: 0, bottom: 0 })
})

test('the battery keeps clear of what the app cuts', async ($, on) => {
  const { ui } = await start($, on, [FIVE])
  await lay(ui, 14, 5)
  await point(ui, 'down', 7, 2, 'left')
  await point(ui, 'move', 3, 0, 'left')
  await lay(ui, 68, 30)
  await point(ui, 'move', 40, 10, 'left')
  const over = await chargeOf(ui)
  // A bar of the app across the top, down to just into the battery.
  const edge = 30 - over.bottom - over.height + 1
  await ui.setBeneath([{ x: 0, y: 0, columns: 68, rows: edge, kind: 'interface' }], { in: 'clawd' })
  const beside = await chargeOf(ui)
  expect(30 - beside.bottom - beside.height >= edge).toBe(true)
  // Words of the chat cut nothing.
  await ui.setBeneath([{ x: 0, y: 0, columns: 68, rows: 30, kind: 'conversation' }], { in: 'clawd' })
  expect(await chargeOf(ui)).toEqual(over)
})

test('without figures there is no battery', async ($, on) => {
  const { ui } = await start($, on)
  await lay(ui, 14, 5)
  expect((await $.command.run({ ...command, args: 'usage' })).text).toMatch(/No figures yet/)
  expect(await size(ui)).toEqual([14, 5])
  expect(await isCharged(ui)).toBe(false)
})

test('his room is there before he is grabbed, and goes after', async ($, on) => {
  const { ui, says } = await start($, on)
  await lay(ui, 14, 5)
  await point(ui, 'enter', 7, 3)
  await point(ui, 'move', 7, 3)
  expect(await size(ui)).toEqual([68, 30])
  await lay(ui, 68, 30)
  // Grabbed on the first try, and at the pointer from the first move on.
  await point(ui, 'down', 61, 27, 'left')
  await point(ui, 'move', 40, 12, 'left')
  expect(await seen(ui)).toMatchObject({ right: 21, bottom: 15 })
  await point(ui, 'up', 40, 12, 'left')
  await ui.advance(12_000)
  expect(await seen(ui)).toMatchObject({ right: 0, bottom: 0 })
  expect(await size(ui)).toEqual([14, 5])
  // Words show while the pointer only rests with him.
  await lay(ui, 14, 5)
  await point(ui, 'move', 7, 3)
  await $.turn.complete({ ...turn, reason: 'error' })
  expect(await says()).toBe('oops')
})

test('held still for long he keeps his room', async ($, on) => {
  const { ui, clock } = await start($, on)
  await lay(ui, 14, 5)
  await point(ui, 'move', 7, 3)
  await lay(ui, 68, 30)
  await point(ui, 'down', 61, 27, 'left')
  await point(ui, 'move', 40, 12, 'left')
  for (let i = 0; i < 10; i += 1) {
    await ui.advance(3_000)
    await clock.advance(3_000)
  }
  expect(await size(ui)).toEqual([68, 30])
  expect((await seen(ui)).right).toBe(21)
})

test('each costume comes at its own hour, by the clock of the place', () => {
  const days = [
    ['boxer', new Date(2026, 11, 22, 17), 'Dec 22'],
    ['weihnachten', new Date(2026, 11, 24, 9), 'Dec 24'],
    ['pirat', new Date(2026, 11, 30, 17), 'Dec 30'],
    ['silvester', new Date(2027, 0, 1, 0), 'Jan 1'],
    ['astronaut', new Date(2027, 0, 5, 17), 'Jan 5'],
    ['detektiv', new Date(2027, 0, 9, 17), 'Jan 9'],
    ['amor', new Date(2027, 1, 14, 17), 'Feb 14'],
    ['flummi', new Date(2027, 1, 15, 17), 'Feb 15'],
    ['turboflummi', new Date(2027, 1, 15, 17), 'Feb 15'],
    ['komet', new Date(2027, 1, 16, 17), 'Feb 16'],
    ['raeuber', new Date(2027, 1, 17, 17), 'Feb 17'],
    ['schatten', new Date(2027, 1, 26, 17), 'Feb 26'],
    ['schleife', new Date(2027, 2, 5, 17), 'Mar 5'],
    ['nachteule', new Date(2027, 2, 12, 17), 'Mar 12'],
    ['gecko', new Date(2027, 2, 19, 17), 'Mar 19'],
    ['hase', new Date(2027, 2, 26, 17), 'Mar 26'],
    ['einauge', new Date(2027, 3, 2, 17), 'Apr 2'],
    ['koch', new Date(2027, 3, 9, 17), 'Apr 9'],
    ['gaertner', new Date(2027, 3, 16, 17), 'Apr 16'],
    ['drache', new Date(2027, 3, 23, 17), 'Apr 23'],
    ['ritter', new Date(2027, 3, 30, 17), 'Apr 30'],
    ['biene', new Date(2027, 4, 7, 17), 'May 7'],
    ['roboter', new Date(2027, 4, 14, 17), 'May 14'],
    ['zauberer', new Date(2027, 4, 21, 17), 'May 21'],
    ['feuerwehr', new Date(2027, 4, 28, 17), 'May 28'],
    ['kaktus', new Date(2027, 5, 4, 17), 'Jun 4'],
    ['alien', new Date(2027, 5, 11, 17), 'Jun 11'],
    ['taucher', new Date(2027, 5, 18, 17), 'Jun 18'],
    ['eis', new Date(2027, 5, 25, 17), 'Jun 25'],
    ['hai', new Date(2027, 6, 2, 17), 'Jul 2'],
    ['kuerbis', new Date(2027, 9, 15, 17), 'Oct 15'],
    ['geist', new Date(2027, 9, 22, 17), 'Oct 22'],
    ['pinguin', new Date(2027, 11, 3, 17), 'Dec 3'],
  ] as const
  days.forEach(([name, at, day]) => {
    expect(isOpen(name, at.getTime() - 1)).toBe(false)
    expect(isOpen(name, at.getTime())).toBe(true)
    expect(dayOpened(name)).toBe(day)
    expect(daysAhead(at.getTime() - 1)).toEqual([...new Set(days.filter(one => one[1] >= at).map(one => one[2]))])
  })
  expect(daysAhead(AT_LAST)).toEqual([])
  for (const name of ['original', 'mathe', 'mechanik', 'gogh', 'code'] as const) {
    expect(isOpen(name, 0)).toBe(true)
  }
  const play = new Date(2026, 11, 21, 17).getTime()
  for (const name of ['blue', 'green', 'pink', 'purple', 'teal', 'gold', 'diamond'] as const) {
    expect([isOpen(name, play - 1), isOpen(name, play), dayOpened(name)]).toEqual([false, true, 'Dec 21'])
  }
})

test('west of Germany it comes by the German clock, east of it by the own', () => {
  const german = Date.UTC(2026, 11, 22, 16)
  const own = new Date(2026, 11, 22, 17).getTime()
  expect(isOpen('boxer', Math.min(german, own) - 1)).toBe(false)
  expect(isOpen('boxer', Math.min(german, own))).toBe(true)
  // In April German clocks are two hours ahead.
  const spring = Math.min(Date.UTC(2027, 3, 2, 15), new Date(2027, 3, 2, 17).getTime())
  expect(isOpen('einauge', spring - 1)).toBe(false)
  expect(isOpen('einauge', spring)).toBe(true)
  // And still in October.
  const autumn = Math.min(Date.UTC(2027, 9, 15, 15), new Date(2027, 9, 15, 17).getTime())
  expect(isOpen('kuerbis', autumn - 1)).toBe(false)
  expect(isOpen('kuerbis', autumn)).toBe(true)
})

test('a costume ahead stays shut and unnamed, and opens while he runs', async ($, on) => {
  const { costume, clock, kept } = await start($, on, [], {}, new Date(2026, 11, 22, 16, 59).getTime())
  const shut = await $.command.run({ ...command, args: 'boxer' })
  expect(shut.text).toMatch(/by itself on Dec 22/)
  expect(await costume()).toBe('original')
  expect(kept.has('costume')).toBe(false)
  const before = await $.command.run({ ...command, args: 'help' })
  expect(before.text).not.toMatch(/boxer|santa|pirate|new year|astronaut|detective|cupid|bouncy|comet|robber|shadow|sugar|owl|gecko|bunny|one-eye|chef|gardener|dragon|knight|bee|robot|wizard|firefighter|cactus|alien|diver|ice cream|shark|pumpkin|ghost|penguin/)
  expect(before.text).toMatch(/Dec 22, Dec 24, Dec 30, Jan 1, Jan 5, Jan 9, Feb 14, Feb 15, Feb 16, Feb 17, Feb 26, Mar 5, Mar 12, Mar 19, Mar 26, Apr 2, Apr 9, Apr 16, Apr 23, Apr 30, May 7, May 14, May 21, May 28, Jun 4, Jun 11, Jun 18, Jun 25, Jul 2, Oct 15, Oct 22, Dec 3/)
  await clock.advance(60_000)
  await $.command.run({ ...command, args: 'boxer' })
  expect(await costume()).toBe('boxer')
  expect(kept.get('costume')).toBe('boxer')
  const after = await $.command.run({ ...command, args: 'help' })
  expect(after.text).toMatch(/Costumes: .*boxer\nNew costumes .* Dec 24/)
  const santa = await $.command.run({ ...command, args: 'weihnachtsmann' })
  expect(santa.text).toMatch(/Dec 24/)
  expect(await costume()).toBe('boxer')
})

test('a costume kept from before its day waits for it', async ($, on) => {
  const { costume, kept } = await start($, on, [], { costume: 'detektiv' }, new Date(2026, 11, 20).getTime())
  expect(await costume()).toBe('original')
  expect(kept.get('costume')).toBe('detektiv')
})

test('with all of them there the help says nothing of days', async ($, on) => {
  await start($, on, [], {}, AT_LAST)
  const ran = await $.command.run({ ...command, args: 'help' })
  expect(ran.text).toMatch(/Costumes: .*new year, pirate, astronaut, detective, cupid, bouncy, turbo bouncy, comet, robber, shadow, sugar bow, night owl, gecko, easter bunny, one-eye, chef, gardener, dragon, knight, bee, robot, wizard, firefighter, cactus, alien, diver, ice cream, shark, pumpkin, ghost, penguin\nColors/)
})

test('at his pot he has no laptop, and nothing of his things leaves the picture', () => {
  const has = (all: readonly { color: string }[]): boolean => all.some(one => one.color === '#5d6a84')
  expect(has(dress('koch', scene('work', 0), 0, 'work'))).toBe(false)
  expect(has(dress('koch', scene('work', 0), 0))).toBe(true)
  expect(has(dress('drache', scene('work', 0), 0, 'work'))).toBe(true)
  for (const name of ['hai', 'feuerwehr', 'zauberer', 'kuerbis', 'drache', 'biene'] as const) {
    for (const tick of [0, 1, 2, 3]) {
      for (const one of dress(name, scene('cheer', tick), tick, 'cheer')) {
        expect(one.y >= 0 && one.y + one.h <= 44 && one.x >= 0 && one.x + one.w <= 56).toBe(true)
      }
    }
  }
})

test('his helpers carry the things of his costume too', () => {
  const surface = { elements: { Box: 'Box' }, state: undefined, setState() {}, every() {}, isMotionReduced: true }
  for (const mood of ['work', 'cheer', 'shock'] as const) {
    const drawn = (Mini as any)({ mood, costume: 'kaktus', slot: 0 }, surface)
    const colors = drawn.children.flat().map((one: any) => one.props.backgroundColor)
    expect(colors).toEqual(dress('kaktus', scene(mood, 0), 0, mood).map(one => one.color))
    expect(colors.length).not.toBe(dress('kaktus', scene(mood, 0), 0).length)
  }
})

const LEARNED = [
  ['play', new Date(2026, 11, 21, 17), 'Dec 21', ['ball', 'cookie', 'focus 25', 'stats', 'study', 'blue', 'gold']],
  ['gifts', new Date(2026, 11, 25, 10), 'Dec 25', ['gift', 'hat', 'plain', 'winter', 'halloween']],
  ['pet', new Date(2027, 0, 3, 17), 'Jan 3', ['pet', 'pet off', 'pet on']],
  ['crew', new Date(2027, 0, 7, 17), 'Jan 7', ['helpers', 'search', 'lab']],
  ['music', new Date(2027, 0, 12, 17), 'Jan 12', ['music', 'dance']],
  ['alone', new Date(2027, 0, 17, 18), 'Jan 17', ['yoyo', 'fish']],
] as const
const says = async ($: any, args: string) => (await $.command.run({ ...command, args })).text as string

for (const [name, at, day, words] of LEARNED) {
  test(`${name} comes on its day, not a moment before`, async ($, on) => {
    expect(knows(name, at.getTime() - 1)).toBe(false)
    expect(knows(name, at.getTime())).toBe(true)
    expect(dayLearned(name)).toBe(day)
    const { clock, kept } = await start($, on, [], {}, at.getTime() - 60_000)
    for (const word of words) {
      expect(await says($, word)).toContain(`comes by itself on ${day}`)
      expect((await says($, 'help')).split(/[\n,:] ?/).includes(word)).toBe(false)
    }
    expect([...kept.keys()]).toEqual([])
    await clock.advance(60_000)
    for (const word of words) expect(await says($, word)).not.toContain('comes by itself on')
    // What the last pose still draws belongs to this test.
    await clock.advance(30_000)
  })
}

test('today he has his battery, and nothing that is still to come', async ($, on) => {
  const now = new Date(2026, 11, 19, 23).getTime()
  const { clock, extras, tool, mood, crew, spawn, agents, sound } = await start($, on, limit(40).rateLimits, {
    progress: { tasks: 40, days: 9, last: dayOf(now) }, gift: { day: 0, item: 1 },
  }, now)
  const all = await extras()
  expect([all.part, all.hasFlame, all.hasCrown, all.pet, all.hasGift, all.accessory, all.season, all.canPlay, all.canFall]).toEqual(
    ['day', false, false, 0, false, 'none', 'none', false, false])
  expect(await says($, 'usage')).toContain('40')
  expect((await extras()).isBatteryUp).toBe(true)
  agents.push({ id: 'a', status: 'running' })
  await spawn('a')
  expect(await crew()).toBe('')
  await $.session.state({ status: 'busy' })
  tool.ran = { result: {}, text: 'ok' }
  await $.tool.call({ tool: 'Grep', input: { pattern: 'x' } } as any)
  expect(await mood()).toBe('work')
  sound.pids = [7]
  for (let i = 0; i < 22; i += 1) {
    await clock.advance(10_000)
    expect(await mood()).toBe('work')
  }
  expect(sound.asked).toBe(0)
})

test('the demo leaves out what is still to come', async ($, on) => {
  const { clock, mood } = await start($, on, [], {}, new Date(2026, 11, 19, 16).getTime())
  await says($, 'demo')
  const all = new Set<string>()
  for (let i = 0; i < 12; i += 1) {
    all.add(await mood())
    await clock.advance(4_000)
  }
  expect([...all].sort()).toEqual(['asleep', 'cheer', 'idle', 'shock', 'spent', 'vacuum', 'wave', 'work'])
})
