import { atom, read, update } from 'claude-code'
import type {
  EngineInterface,
  Register,
  SessionRateLimit,
  SessionState,
} from 'claude-code'

import type { CostumeName, Extras, Helper, Mood, Season, Thing } from '../types'
import {
  addHelper,
  demoHelpers,
  endHelper,
  isHelped,
  SLOTS,
  startHelpers,
  syncHelpers,
} from './helpers'
import { activityOf, isFailed } from './activity'
import { claimOf, isHostId } from './claim'
import type { Claim } from './claim'
import { isPlayer, playing } from './music'
import {
  ACCESSORIES,
  CROWN_DAYS,
  EGG_LEVEL,
  dayOf,
  FLAME_DAYS,
  giftOf,
  isHalloween,
  levelOf,
  minutesOf,
  nextGift,
  numberOf,
  partOf,
  petOf,
  progressOf,
  seasonOf,
  streakOf,
  tasksFor,
  withTask,
} from './progress'
import { dayLearned, dayOpened, daysAhead, isOpen, knows } from './opens'
import type { Feature } from './opens'
import { previewOf, questionOf } from './preview'
import { changedBy, madeBy, withFiles } from './files'
import { costOf, recapOf, turnAt } from './recap'
import type { Turn } from './recap'
import { riskOf, riskText } from './risk'
import type { Risk } from './risk'
import { COLUMNS, ROWS, YARD } from './scene'
import { batteryOf, freshAt, levelAt, limitsOf, usageText, windowOf } from './usage'

// The widget an earlier version sat in, out of sight in the desktop app.
const OLD_PANE = 'knolle'
const SLEEP_AFTER_MS = 2 * 60_000
const CHEER_MS = 3500
const SHOCK_MS = 2500
const DEMO_MS = 4000
const LEVEL_MS = 5000
// How long a tool is seen on him at least, and after its end.
const FRESH_MS = 1000
const LINGER_MS = 2500
// Morning and night come while nothing happens, too.
const HOUR_LOOK_MS = 10 * 60_000
// A long turn: from the ninth look on he takes breaks.
const LOOK_MS = 20_000
const BORED_AFTER = 9
// Costumes he earns; before, they are tried on for a moment only.
const EARNED: Partial<Record<CostumeName, number>> = { gold: 5, diamond: 10 }
const TRY_MS = 10_000
const LOOK_AT_MS = 20_000
const BATTERY_MS = 12_000
// More room over his head while his battery is up.
const BATTERY_ROWS = 3
const DANCE_MS = 3 * 60_000
const SAY_MS = 3500
// How often the figure is looked for, and told that the mod is still there.
const MEET_MS = 1000
const TELL_MS = 20_000
// Music is looked for this often, and counts from the second look on.
const LISTEN_MS = 3000
const MINUTE_MS = 60_000
// What he says, each in its turn.
const SAYINGS = {
  shock: ['oops', 'uh-oh', 'hmm, that broke'],
  puff: ['boom!', 'wrong potion…'],
  glow: ['all green!', 'it works!'],
  break: ['long one, huh?', 'still at it…'],
  compact: ['making some room'],
  angry: ['hey!', 'stop that!'],
  yum: ['yum', 'more?', 'nom nom'],
  gift: ['a present!'],
  focus: ['time for a break!'],
  nearly: ['limit almost gone'],
  fresh: ['fresh limit!'],
  long: ['start a new chat?'],
} as const
// Small talk comes once in this long at most; the rest is worth a word.
const CHAT_MS = 30 * 60_000
const NEWS: readonly string[] = ['gift', 'focus', 'nearly', 'fresh', 'long']
// Between two helpers, who stand closer than they are wide.
const STEP = COLUMNS / 2 - 1

const DEMO = [
  'idle',
  'asleep',
  'work',
  'cheer',
  'shock',
  'wave',
  'spent',
  'vacuum',
  'search',
  'surf',
  'build',
  'wreck',
  'lab',
  'glow',
  'puff',
  'yoyo',
  'fish',
  'dance',
  'study',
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
  search: '(o_O)o-',
  surf: '(o_o)~~~',
  build: '(o_o)_T',
  wreck: '(o_o)_T*',
  lab: '(o_o)_U',
  glow: '(^o^)_U*',
  puff: '(x_x)~',
  yoyo: '(o_o)_|o',
  fish: '(o_o)_/|',
  levelup: '\\(^o^)/ +1',
  dance: 'd(^o^)b ~',
  study: '(o-o)[_]',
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
  search: 'search',
  surf: 'surf',
  build: 'build',
  wreck: 'wreck',
  lab: 'lab',
  glow: 'glow',
  puff: 'puff',
  yoyo: 'yoyo',
  fish: 'fish',
  study: 'study',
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
  suchen: 'search',
  surfen: 'surf',
  bauen: 'build',
  abreißen: 'wreck',
  labor: 'lab',
  leuchten: 'glow',
  'jo-jo': 'yoyo',
  angeln: 'fish',
}

const COSTUMES: Record<string, CostumeName> = {
  original: 'original',
  math: 'mathe',
  mechanic: 'mechanik',
  'van gogh': 'gogh',
  code: 'code',
  'boxer': 'boxer',
  'santa': 'weihnachten',
  'new year': 'silvester',
  'pirate': 'pirat',
  'astronaut': 'astronaut',
  'detective': 'detektiv',
  'cupid': 'amor',
  'bouncy': 'flummi',
  'turbo bouncy': 'turboflummi',
  'comet': 'komet',
  'robber': 'raeuber',
  'shadow': 'schatten',
  'sugar bow': 'schleife',
  'night owl': 'nachteule',
  'gecko': 'gecko',
  'easter bunny': 'hase',
  'one-eye': 'einauge',
  'chef': 'koch',
  'gardener': 'gaertner',
  'dragon': 'drache',
  'knight': 'ritter',
  'bee': 'biene',
  'robot': 'roboter',
  'wizard': 'zauberer',
  'firefighter': 'feuerwehr',
  'cactus': 'kaktus',
  'alien': 'alien',
  'diver': 'taucher',
  'ice cream': 'eis',
  'shark': 'hai',
  'pumpkin': 'kuerbis',
  'ghost': 'geist',
  'penguin': 'pinguin',
  blue: 'blue',
  green: 'green',
  pink: 'pink',
  purple: 'purple',
  teal: 'teal',
  gold: 'gold',
  diamond: 'diamond',
}
const GERMAN_COSTUMES: Record<string, CostumeName> = {
  mathe: 'mathe',
  mechanik: 'mechanik',
  'weihnachtsmann': 'weihnachten',
  'weihnachten': 'weihnachten',
  'silvester': 'silvester',
  'pirat': 'pirat',
  'detektiv': 'detektiv',
  'liebesbote': 'amor',
  'flummi': 'flummi',
  'turbo-flummi': 'turboflummi',
  'komet': 'komet',
  'räuber': 'raeuber',
  'raeuber': 'raeuber',
  'schatten': 'schatten',
  'zuckerschleife': 'schleife',
  'nachteule': 'nachteule',
  'gecko': 'gecko',
  'osterhase': 'hase',
  'einauge': 'einauge',
  'koch': 'koch',
  'gärtner': 'gaertner',
  'gaertner': 'gaertner',
  'drache': 'drache',
  'ritter': 'ritter',
  'biene': 'biene',
  'roboter': 'roboter',
  'zauberer': 'zauberer',
  'feuerwehr': 'feuerwehr',
  'kaktus': 'kaktus',
  'alien': 'alien',
  'taucher': 'taucher',
  'eis': 'eis',
  'hai': 'hai',
  'kürbis': 'kuerbis',
  'kuerbis': 'kuerbis',
  'geist': 'geist',
  'pinguin': 'pinguin',
  blau: 'blue',
  grün: 'green',
  gruen: 'green',
  rosa: 'pink',
  lila: 'purple',
  türkis: 'teal',
  tuerkis: 'teal',
  diamant: 'diamond',
}
const PAINTED = ['blue', 'green', 'pink', 'purple', 'teal', 'gold', 'diamond']
// What a word or a pose needs him to know.
const POSE_OF: Partial<Record<Mood, Feature>> = {
  study: 'play',
  levelup: 'play',
  dance: 'music',
  yoyo: 'alone',
  fish: 'alone',
  search: 'crew',
  surf: 'crew',
  build: 'crew',
  wreck: 'crew',
  lab: 'crew',
  glow: 'crew',
  puff: 'crew',
}
const WORDS_OF: Record<Feature, readonly string[]> = {
  play: ['ball', 'cookie', 'keks', 'focus', 'stats', 'stand'],
  gifts: ['gift', 'hat', 'cap', 'hut', 'mütze', 'muetze', 'plain', 'schlicht', 'winter', 'spring', 'summer', 'autumn', 'halloween'],
  throwing: [],
  pet: ['pet', 'pet off', 'pet on'],
  crew: ['helpers', 'helfer'],
  music: ['music', 'musik', 'dance'],
  alone: [],
}
const needOf = (word: string): Feature | undefined =>
  (Object.keys(WORDS_OF) as Feature[]).find(one =>
    WORDS_OF[one].includes(word.startsWith('focus ') ? 'focus' : word),
  )
const isKnown = (mood: Mood, now: number): boolean => {
  const needs = POSE_OF[mood]

  return needs === undefined || knows(needs, now)
}
const helpAt = (now: number): string => {
  const ahead = daysAhead(now)
  const only = (words: readonly string[]): string =>
    words
      .filter(one => {
        const needs = needOf(one)

        return needs === undefined || knows(needs, now)
      })
      .join(', ')
  const play = only(['ball', 'dance', 'music', 'cookie', 'pet', 'pet off', 'pet on', 'gift', 'focus 25', 'focus stop'])

  return [
    `Costumes: ${Object.entries(COSTUMES)
      .filter(([word, name]) => !PAINTED.includes(word) && isOpen(name, now))
      .map(([word]) => word)
      .join(', ')}`,
    ...(ahead.length === 0 ? [] : [`New costumes come by themselves on ${ahead.join(', ')}`]),
    ...(knows('play', now) ? [`Colors: ${PAINTED.join(', ')}`] : []),
    `Poses: ${Object.entries(ENGLISH)
      .filter(([, mood]) => isKnown(mood, now))
      .map(([one]) => one)
      .join(', ')}`,
    ...(play === '' ? [] : [`Play: ${play}`]),
    ...(knows('gifts', now) ? ['Seasons: winter, spring, summer, autumn, halloween'] : []),
    `More: ${only(['usage', 'usage week', 'usage hours', 'demo', 'helpers', 'stats', 'quiet', 'hat', 'plain', 'hide'])}`,
    'For example: /clawd van gogh',
  ].join('\n')
}

const STORED = 'costume'
const PROGRESS = 'progress'
const PLAIN = 'isPlain'
const QUIET = 'isQuiet'
const DEAF = 'isDeaf'
const WEEKLY = 'isWeek'
const LIMITS = 'limits'
const BARE = 'isBare'
const ALONE = 'isAlone'
const GIFT = 'gift'
const BEST = 'best'
const SEASONS: readonly Season[] = ['winter', 'spring', 'summer', 'autumn']
// The longest answer that is kept to be read aloud.
const MOST_READ = 20_000
// How long the room stays large with no word from him: he may be gone.
const AWAY_MS = 8000
// Whether the app draws him, and not a terminal.
let isInApp = false

const costume = atom({ plugin: 'knolle', key: 'costume' } as const, 'original')
const shown = atom({ plugin: 'knolle', key: 'mood' } as const, 'idle')
const isClosed = atom({ plugin: 'knolle', key: 'isClosed' } as const, false)
const isAsking = atom({ plugin: 'knolle', key: 'isAsking' } as const, false)

const helpers = atom(
  { plugin: 'knolle', key: 'helpers' } as const,
  [] as Helper[],
)

const isAway = atom({ plugin: 'knolle', key: 'isAway' } as const, false)

const NO_EXTRAS: Extras = {
  part: 'day',
  hasFlame: false,
  hasCrown: false,
  level: 1,
  pet: 0,
  hasGift: false,
  hasMusic: false,
  hasPumpkin: false,
  accessory: 'none',
  isBare: false,
  season: 'none',
  minutes: 0,
  battery: null,
  isBatteryUp: false,
  treats: 0,
  games: 0,
  canPlay: false,
  canFall: false,
}
const extras = atom({ plugin: 'knolle', key: 'extras' } as const, NO_EXTRAS)
const bubble = atom({ plugin: 'knolle', key: 'bubble' } as const, '')
// The Mac or Windows figure has him: then he is not drawn here as well.
const isTaken = atom({ plugin: 'knolle', key: 'isTaken' } as const, false)
const isOut = atom({ plugin: 'knolle', key: 'isOut' } as const, false)
const focusEnds = atom({ plugin: 'knolle', key: 'focusEnds' } as const, 0)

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
let limits: readonly SessionRateLimit[] = []
// They are from an earlier session: other chats may know better by now.
let isKept = false
// How near the limit he last was; unknown before the first figures.
let level: 0 | 1 | 2 | undefined
let freshId = 0
let awayId = 0
// What the tool under way looks like, the next one if that came too soon, and
// what he does in a long turn while no tool shows.
let activity: Mood | undefined
let pending: Mood | undefined
let question = ''
let isFresh = false
let activityId = 0
let pastime: Mood | undefined
let turnId = 0
let hourId = 0
let isPlain = false
let tryId = 0
let owned: CostumeName | undefined
// Looked at for a moment by command, over what is true.
let lookAt: Partial<Extras> = {}
let lookId = 0
let isQuiet = false
let sayId = 0
let chattedAt: number | undefined
const said: Partial<Record<keyof typeof SAYINGS, number>> = {}
let isDancing = false
let danceId = 0
// Music on this computer, and whether he may care for it.
let hasMusic = false
let isDeaf = false
// Whether his battery shows the week and not the five hours.
let isWeek = false
// How full the chat is in percent, and whether he has said that it has grown long.
let fill: number | undefined
let isLong = false
// The last files made here, how many of them in this turn, and the last sign of work.
let files: readonly string[] = []
let made = 0
let activeAt = 0
// What this turn came to, what the tool under way would do for good, and what of that he has named.
let turn: Turn | undefined
let risk: Risk | undefined
let warned = new Set<Risk>()
// Words that stay as long as the question does.
let isHolding = false
let isBare = false
let isAlone = false
let isDrawn = false
let musicId = 0
let turns = 0
let failures = 0
let players = { of: '', isMusic: false }
let isFocused = false
// When it last looked at the clock, for what he knows by then.
let lookedAt = 0
const has = (one: Feature): boolean => knows(one, lookedAt)
let focusId = 0

// What the figure says, what it was told last, and the last word from a command.
let claim: Claim | undefined
let told = ''
let toldAt = 0
let word: { at: number; text: string } | undefined
let writing: Promise<void> = Promise.resolve()
let meetId = 0

const isSpent = (): boolean => (isUsedUp && !hasCredits) || wasRefused

const current = (): Mood => {
  if (preview !== undefined) return preview
  // A question to the person is never hidden by a cheer or a fright.
  if (base === 'wave') return base
  if (isCompacting) return 'vacuum'
  if (reaction !== undefined) return reaction
  if (isDancing) return 'dance'
  if (base === 'work') return activity ?? pastime ?? base
  if (base !== 'idle') return base
  if (isFocused) return 'study'
  if (isSpent()) return 'spent'
  if (hasMusic) return 'dance'
  return isAsleep ? 'asleep' : base
}

/** Work goes on. To the minute: each change is written down. */
const stir = async ($: EngineInterface): Promise<void> => {
  const now = await $.clock.now()
  if (now - activeAt >= MINUTE_MS) activeAt = now
}

/** The folder the figures look in. */
const folderOf = async ($: EngineInterface): Promise<string | undefined> => {
  const own = await $.env.get('CLAUDE_CONFIG_DIR')
  const home = (await $.env.get('HOME')) ?? (await $.env.get('USERPROFILE'))
  const at = own || (home ? `${home}/.claude` : undefined)

  return at === undefined ? undefined : `${at}/clawd-figur`
}

/**
 * Tells the figure what Clawd does, so that he can be drawn there instead. It
 * holds his mood and his own words, and nothing of the talk.
 */
const tell = async ($: EngineInterface): Promise<void> => {
  const isHis = await read($, isTaken)
  // Where no figure ever was, there is nobody to tell.
  if (!isHis && told === '') return
  const host = await $.env.get('CLAUDE_CODE_HOST_SESSION_ID')
  const folder = await folderOf($)
  if (folder === undefined || !isHostId(host)) return
  const kept = progressOf(await $.store.get(PROGRESS).catch(() => undefined))
  const now = await $.clock.now()
  const { season, part, pet, hasPumpkin } = lookAt
  const next = JSON.stringify({
    isHis,
    isGone: await read($, isClosed),
    mood: await read($, shown),
    isAsking: base === 'wave',
    isBusy: base !== 'idle',
    words: await read($, bubble),
    helpers: (await read($, helpers)).map(({ slot, mood }) => ({ slot, mood })),
    used: isKept ? undefined : batteryOf(limits, now, isWeek)?.used,
    limit: batteryOf(limits, now, isWeek)?.label,
    hours: windowOf(limits, 'five_hour', now),
    week: windowOf(limits, 'seven_day', now),
    context: fill,
    files,
    made,
    active: base === 'idle' ? 0 : activeAt,
    folder: (await $.session.cwd().catch(() => '')).split(/[\\/]/).pop(),
    tasks: kept.tasks,
    look: { season, part, pet, hasPumpkin },
    word,
  })
  if (next === told && now - toldAt < TELL_MS) return
  told = next
  toldAt = now
  // One after the other, or an older word could come last.
  writing = writing
    .then(() =>
      $.fs.write(`${folder}/code/${host}.json`, `{"at":${now},${next.slice(1)}`),
    )
    .catch(() => undefined)
  await writing
}

/** Never lets the figure's trouble reach anything else. */
const report = async ($: EngineInterface): Promise<void> => {
  await tell($).catch(() => undefined)
}

/** Hands a command on to the figure, who does it then. */
const send = async ($: EngineInterface, text: string): Promise<void> => {
  if (!(await read($, isTaken))) return
  word = { at: await $.clock.now(), text }
  await report($)
}

/** Looks whether the figure has him, and gives him over or takes him back. */
const meet = async ($: EngineInterface): Promise<void> => {
  const folder = await folderOf($)
  if (folder === undefined) return
  const text = await $.fs.read(`${folder}/app`).catch(() => undefined)
  claim = claimOf(typeof text === 'string' ? text : '', await $.clock.now(), claim)
  const isHis = claim !== undefined
  if ((await read($, isOut)) !== (claim?.isOut === true)) {
    await update($, isOut, () => claim?.isOut === true)
  }
  if ((await read($, isTaken)) !== isHis) await update($, isTaken, () => isHis)
  await report($)
}

const keepMeeting = ($: EngineInterface, id = ++meetId): void => {
  $.clock.after(MEET_MS, () => {
    void (async () => {
      if (id !== meetId) return
      await meet($).catch(() => undefined)
      keepMeeting($, id)
    })()
  })
}

const show = async ($: EngineInterface): Promise<void> => {
  if ((await read($, shown)) !== current()) {
    await update($, shown, current)
  }
  if ((await read($, isAsking)) !== (base === 'wave')) {
    await update($, isAsking, () => base === 'wave')
  }
  await report($)
}

/** A few words over his head, gone again soon. */
const speak = async ($: EngineInterface, text: string): Promise<void> => {
  if (isQuiet) return
  const id = ++sayId
  await update($, bubble, () => text)
  await report($)
  $.clock.after(SAY_MS, () => {
    if (id !== sayId) return
    void update($, bubble, () => '').then(() => report($), () => undefined)
  })
}

/** Whether the person left that on; without a figure there is no switch. */
const isOn = (one: string): boolean => claim?.off.includes(one) !== true

/** What Claude is about to do for good, as long as the question about it stands. */
const holdWarning = async ($: EngineInterface, does: boolean): Promise<void> => {
  const text = does && risk !== undefined && !isQuiet && isOn('risk') ? riskText(risk, claim?.isGerman === true) : ''
  if (text === '' && !isHolding) return
  isHolding = text !== ''
  sayId += 1
  await update($, bubble, () => text)
}

/** The last answer, for the figure to read aloud. It stays on this computer. */
const keepAnswer = async ($: EngineInterface, text: string): Promise<void> => {
  const host = await $.env.get('CLAUDE_CODE_HOST_SESSION_ID')
  const folder = await folderOf($)
  if (claim === undefined || !isOn('voice') || text === '' || folder === undefined || !isHostId(host)) return
  await $.fs.write(`${folder}/code/${host}.txt`, text.slice(0, MOST_READ))
}

const say = async (
  $: EngineInterface,
  of: keyof typeof SAYINGS,
): Promise<void> => {
  if (!NEWS.includes(of)) {
    const now = await $.clock.now()
    if (chattedAt !== undefined && now - chattedAt < CHAT_MS) return
    chattedAt = now
  }
  const all = SAYINGS[of]
  const at = said[of] ?? 0
  said[of] = at + 1

  await speak($, all[at % all.length] ?? '')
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

const wear = ($: EngineInterface, mood: Mood): void => {
  activity = mood
  pending = undefined
  isFresh = true
  const id = activityId
  $.clock.after(FRESH_MS, () => {
    isFresh = false
    if (pending !== undefined && activityId >= id) wear($, pending)
  })
  void show($)
}

/** Shows a tool as it starts, without a flicker as many follow fast. */
const take = ($: EngineInterface, mood: Mood): number => {
  activityId += 1
  if (mood !== activity) {
    if (isFresh) pending = mood
    else wear($, mood)
  } else pending = undefined

  return activityId
}

const letGo = ($: EngineInterface, id: number): void => {
  $.clock.after(LINGER_MS, () => {
    if (id !== activityId) return
    activity = pending = undefined
    void show($)
  })
}

/** Looks in on a long turn now and then, and lets him take a break. */
const wait = ($: EngineInterface, id: number, looks: number): void => {
  $.clock.after(LOOK_MS, () => {
    if (id !== turnId) return
    const isBreak = has('alone') && looks >= BORED_AFTER && looks % 2 === 1
    if (isBreak && looks === BORED_AFTER) void say($, 'break')
    pastime = !isBreak ? undefined : looks % 4 === 1 ? 'yoyo' : 'fish'
    void show($)
    wait($, id, looks + 1)
  })
}

/** The time of day, the streak and the level, as they stand now. */
const adornHim = async ($: EngineInterface): Promise<void> => {
  const now = await $.clock.now()
  lookedAt = now
  const kept = progressOf(await $.store.get(PROGRESS).catch(() => undefined))
  const days = streakOf(kept, dayOf(now))
  const today = dayOf(now)
  const gift = giftOf(await $.store.get(GIFT).catch(() => undefined))
  const ends = await read($, focusEnds)
  const level = levelOf(kept.tasks)
  const part = partOf(now)
  const season = seasonOf(now)
  const worn = gift === undefined ? undefined : ACCESSORIES[gift.item]
  const next = {
    part: isPlain || !has('alone') ? ('day' as const) : part,
    hasFlame: has('play') && !isPlain && days >= FLAME_DAYS,
    hasCrown: has('play') && !isPlain && days >= CROWN_DAYS,
    level,
    canPlay: has('play'),
    canFall: has('throwing'),
    pet: isPlain || isAlone || !has('pet') ? 0 : petOf(level),
    // The first task of the day brings it.
    hasGift:
      has('gifts') &&
      !isPlain &&
      kept.tasks > 0 &&
      kept.last === today &&
      gift?.day !== today,
    hasMusic,
    hasPumpkin: has('gifts') && !isPlain && isHalloween(now),
    accessory: isPlain || !has('gifts') ? ('none' as const) : (worn ?? ('none' as const)),
    isBare,
    season:
      isPlain || !has('gifts') || (season === 'summer' && part === 'night')
        ? ('none' as const)
        : season,
    battery: batteryOf(limits, now, isWeek),
    isBatteryUp: false,
    minutes: ends > now ? Math.ceil((ends - now) / MINUTE_MS) : 0,
    ...lookAt,
  }
  const is = await read($, extras)
  const then = { ...is, ...next }
  if (JSON.stringify(is) !== JSON.stringify(then)) {
    await update($, extras, one => ({ ...one, ...next }))
  }
}

const watchHours = ($: EngineInterface, id = ++hourId): void => {
  $.clock.after(HOUR_LOOK_MS, () => {
    if (id !== hourId) return
    void adornHim($).catch(() => undefined)
    watchHours($, id)
  })
}

type News = 'done' | 'asks' | 'failed' | 'nearly' | 'spent' | 'fresh'

/**
 * Leaves a note for the Mac or Windows figure that there is news, so he can
 * look in from the side of the screen. It holds the time, and only where the
 * figure is running, how the answer begins or what is asked.
 */
const leaveNote = async (
  $: EngineInterface,
  news: News,
  words: string,
): Promise<void> => {
  // In a terminal the person sees it themself.
  if (!isInApp) return
  const folder = await folderOf($)
  if (folder === undefined) return
  const more = words !== '' && (await read($, isTaken)) ? `\n${words}` : ''
  await $.fs.write(`${folder}/${news}`, `${await $.clock.now()}${more}`)
}

/** Not waited for: a note must never hold up anything else. */
const note = ($: EngineInterface, news: News, words = ''): void => {
  void leaveNote($, news, words).catch(() => undefined)
}

/** Asks the Mac which programs play sound; it needs no permission for that. */
const hearsMusic = async ($: EngineInterface): Promise<boolean> => {
  const { stdout } = await $.process.run(
    ['/usr/bin/pmset', '-g', 'assertions'],
    { timeoutMs: 2000 },
  )
  const of = playing(stdout).join(',')
  if (of === '') return false
  if (of !== players.of) {
    const ran = await $.process.run(['/bin/ps', '-o', 'comm=', '-p', of], {
      timeoutMs: 2000,
    })
    players = { of, isMusic: isPlayer(ran.stdout) }
  }

  return players.isMusic
}

/** Puts his headphones on or off, as two looks in a row agree. */
const hear = async ($: EngineInterface, isOn: boolean): Promise<void> => {
  turns = isOn === hasMusic ? 0 : turns + 1
  if (turns < 2 && !isDeaf) return
  if (isOn === hasMusic) return
  turns = 0
  hasMusic = isOn
  // Awake for a while after the last song.
  rest($)
  await adornHim($)
  await show($)
}

const listen = ($: EngineInterface, id = ++musicId): void => {
  $.clock.after(LISTEN_MS, () => {
    void (async () => {
      if (id !== musicId) return
      // The figure has ears of its own.
      const isSeen = has('music') && isDrawn && !isDeaf && !(await read($, isClosed)) && !(await read($, isTaken))
      let isOn = false
      if (isSeen) {
        try {
          isOn = await hearsMusic($)
          failures = 0
        } catch {
          failures += 1
        }
      }
      if (id !== musicId) return
      await hear($, isOn)
      // Anywhere but on a Mac there is nobody to ask.
      if (failures < 3) listen($, id)
    })().catch(() => undefined)
  })
}

const look = async (
  $: EngineInterface,
  at: Partial<Extras>,
  ms = LOOK_AT_MS,
): Promise<void> => {
  const id = ++lookId
  lookAt = at
  await adornHim($)
  $.clock.after(ms, () => {
    if (id !== lookId) return
    lookAt = {}
    void adornHim($).catch(() => undefined)
  })
}

/** Opens the present of the day; undefined when there is none. */
const unwrap = async ($: EngineInterface): Promise<string | undefined> => {
  if (!(await read($, extras)).hasGift) return undefined
  const last = giftOf(await $.store.get(GIFT).catch(() => undefined))
  const gift = nextGift(last, dayOf(await $.clock.now()))
  await $.store.set(GIFT, gift)
  // What is new he puts on.
  if (isBare) {
    isBare = false
    await $.store.set(BARE, false).catch(() => undefined)
  }
  await adornHim($)
  const name = ACCESSORIES[gift.item] ?? ''
  await react($, 'cheer', CHEER_MS)
  await speak($, `a ${name}!`.replace('a sunglasses', 'sunglasses'))

  return name
}

/** Counts the focus time down, over a reload of the mod too. */
const countDown = async ($: EngineInterface): Promise<void> => {
  const id = ++focusId
  const ends = await read($, focusEnds)
  const left = ends - (await $.clock.now())
  isFocused = left > 0
  await adornHim($)
  await show($)
  if (ends === 0) return
  if (left <= 0) {
    await update($, focusEnds, () => 0)
    rest($)
    await react($, 'cheer', LEVEL_MS)
    await say($, 'focus')
    $.ui.toast('Clawd: your focus time is over. Well done!')

    return
  }
  $.clock.after(left % MINUTE_MS || MINUTE_MS, () => {
    if (id === focusId) void countDown($).catch(() => undefined)
  })
}

/** Counts a task done; true as it took him up a level. */
const reward = async ($: EngineInterface): Promise<boolean> => {
  try {
    const today = dayOf(await $.clock.now())
    const kept = progressOf(await $.store.get(PROGRESS))
    const next = withTask(kept, today)
    await $.store.set(PROGRESS, next)
    await adornHim($)

    return levelOf(next.tasks) > levelOf(kept.tasks)
  } catch {
    // Without a store he cheers all the same.
    return false
  }
}

/** Every message of a long chat costs more. The figure says it itself. */
const watchFill = async ($: EngineInterface, percent: number | undefined): Promise<void> => {
  fill = percent
  if (percent === undefined || percent < 40) isLong = false
  if (percent === undefined || percent < 70 || isLong) return
  isLong = true
  if (!(await read($, isTaken))) await say($, 'long')
}

/** Warns as the limit runs low, and tells as it starts anew. */
const watchLimit = async ($: EngineInterface, now: number): Promise<void> => {
  const before = level
  level = levelAt(limits, now) ?? level
  const id = ++freshId
  // What was so from the start is no news.
  if (before !== undefined && level !== undefined && level > before) {
    note($, level === 2 ? 'spent' : 'nearly')
    if (level === 1) await say($, 'nearly')
  }
  const ends = freshAt(limits, now)
  if (!level || ends === undefined) return
  $.clock.after(Math.max(0, ends - now), () => {
    if (id !== freshId) return
    level = 0
    note($, 'fresh')
    void say($, 'fresh')
  })
}

/** Takes in the plan's figures, and waits for the windows that are full. */
const measure = async (
  $: EngineInterface,
  told: readonly SessionRateLimit[],
): Promise<void> => {
  const id = ++limitId
  const now = await $.clock.now()
  isKept = told.length === 0 && limits.length === 0
  // Started anew, Claude names no figures before its next answer.
  if (isKept) told = limitsOf(await $.store.get(LIMITS).catch(() => undefined), now)
  else if (told.length > 0) void $.store.set(LIMITS, told).catch(() => undefined)
  if (id !== limitId) return
  limits = told
  await adornHim($)
  await watchLimit($, now)
  const full = told.filter(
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
    // His old name goes on working. Taken by another, it must not cost the new.
    await $.command
      .register({
        name: 'clawd',
        aliases: ['knolle'],
        description: 'Show Clawd, dress him or try a pose',
        argumentHint:
          '[help|usage|quiet|hide|<costume>|<pose>]',
        immediate: true,
      })
      .catch(() =>
        $.command.register({
          name: 'clawd',
          description: 'Show Clawd, dress him or try a pose',
          argumentHint:
            '[help|usage|quiet|hide|<costume>|<pose>]',
          immediate: true,
        }),
      )
    // Known before he is drawn, so that he is never there twice.
    if (isHostId(await $.env.get('CLAUDE_CODE_HOST_SESSION_ID').catch(() => undefined))) {
      await meet($).catch(() => undefined)
      keepMeeting($)
    }
    // A store that fails must cost him his clothes only.
    const stored = await $.store.get(STORED).catch(() => undefined)
    const today = await $.clock.now()
    const worn = Object.values(COSTUMES).find(one => one === stored && isOpen(one, today))
    if (worn !== undefined) await update($, costume, () => worn)
    else {
      // Only tried on as the mod was loaded anew, or no longer there.
      const is = await read($, costume)
      const isHis = Object.values(COSTUMES).includes(is) && EARNED[is] === undefined && isOpen(is, today)
      if (!isHis) await update($, costume, () => 'original')
    }
    isPlain = (await $.store.get(PLAIN).catch(() => undefined)) === true
    isQuiet = (await $.store.get(QUIET).catch(() => undefined)) === true
    isDeaf = (await $.store.get(DEAF).catch(() => undefined)) === true
    isWeek = (await $.store.get(WEEKLY).catch(() => undefined)) === true
    isBare = (await $.store.get(BARE).catch(() => undefined)) === true
    isAlone = (await $.store.get(ALONE).catch(() => undefined)) === true
    // The session may hold them from a version that knew fewer.
    await update($, extras, one => ({
      ...NO_EXTRAS,
      ...one,
      treats: numberOf(one.treats),
      games: numberOf(one.games),
    }))
    if ((await read($, bubble)) !== '') await update($, bubble, () => '')
    // A trial version kept notes here.
    void $.store.delete('cuts').catch(() => undefined)
    await adornHim($)
    watchHours($)
    const { state } = await $.session.info()
    if (state !== undefined) base = BASE[state.status]
    rest($)
    await show($)
    const { rateLimits, context } = await $.session.usage()
    await measure($, rateLimits)
    await watchFill($, context?.percent)
    // Asked for only once he has any.
    if (has('crew')) await startHelpers($)
    await countDown($)
    listen($)
    if (await read($, isAway)) await update($, isAway, () => false)
    void $.ui.close({ id: OLD_PANE }).catch(() => undefined)

    return next(e)
  })

  on('session.state', async ($, e, next) => {
    if (base === 'idle' && e.status === 'busy') startedSpent = isSpent()
    if (base !== 'wave' && e.status === 'waiting') {
      const warning = risk !== undefined && isOn('risk') ? riskText(risk, claim?.isGerman === true) : ''
      note($, 'asks', [warning, question].filter(one => one !== '').join(': '))
    }
    if (e.status === 'idle') activity = pending = undefined
    if (e.status !== 'busy' || base !== 'work') {
      turnId += 1
      pastime = undefined
      if (e.status === 'busy') wait($, turnId, 1)
    }
    await adornHim($)
    if (e.status === 'busy' && base === 'idle') {
      made = 0
      activeAt = 0
      turn = turnAt(isKept ? [] : limits, await $.clock.now())
      warned = new Set()
    }
    base = BASE[e.status]
    await holdWarning($, base === 'wave')
    await stir($)
    rest($)
    await show($)

    return next(e)
  })

  on('turn.complete', async ($, e, next) => {
    if (e.agentId === undefined) {
      if (e.reason === 'answer') {
        const now = await $.clock.now()
        const recap =
          turn === undefined
            ? ''
            : recapOf(turn, costOf(turn, limits, now), now, claim?.isGerman === true, { hasRecap: isOn('recap'), hasCost: isOn('cost') })
        note($, 'done', [recap, previewOf(e.answer ?? '')].filter(one => one !== '').join(' · '))
        void keepAnswer($, e.answer ?? '').catch(() => undefined)
        wasRefused = false
        if (startedSpent) hasCredits = true
        const hadGift = (await read($, extras)).hasGift
        const isUp = (await reward($)) && has('play')
        // Level and present are the figure's to tell, where he is.
        const isHis = await read($, isTaken)
        if (isUp && !isHis) {
          const { level } = await read($, extras)
          await react($, 'levelup', LEVEL_MS)
          await speak($, level === EGG_LEVEL ? 'is that… an egg?' : `level ${level}!`)
        } else {
          await react($, 'cheer', CHEER_MS)
          const { hasGift } = await read($, extras)
          if (hasGift && !hadGift && !isHis) await say($, 'gift')
          else if (recap !== '') await speak($, recap)
        }
      }
      if (e.reason === 'error') note($, isSpent() ? 'spent' : 'failed')
      if (e.reason === 'error' || e.reason === 'refusal') {
        await react($, 'shock', SHOCK_MS)
        await say($, 'shock')
      }
    } else if (isHelped()) {
      const { agentId, reason } = e
      const ran = await next(e)
      const known = await $.agent.list().catch(() => [])
      // A listed one may go on after this turn: the list says when he is done.
      if (known.some(one => one.id === agentId)) {
        $.clock.after(500, () => void syncHelpers($))
      } else if (reason === 'answer') await endHelper($, agentId, 'cheer')
      else if (reason === 'aborted') await endHelper($, agentId)
      else await endHelper($, agentId, 'shock')

      return ran
    }

    return next(e)
  })

  on('agent.spawn', async ($, e, next) => {
    const ran = await next(e)
    // His own trouble must never reach the agent that just started.
    if (has('crew') && 'agentId' in ran && ran.agentId !== undefined) {
      await addHelper($, ran.agentId).catch(() => undefined)
    }

    return ran
  })

  on('session.measure', async ($, e, next) => {
    if (e.changed.includes('rateLimits')) await measure($, e.rateLimits)
    if (e.changed.includes('context')) await watchFill($, e.context.percent)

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
    await say($, 'compact')
    try {
      return await next(e)
    } finally {
      isCompacting = false
      rest($)
      await show($)
    }
  })

  on('tool.call', async ($, e, next) => {
    await stir($)
    // A helper's tools are his own business.
    if (e.agentId !== undefined) return next(e)
    // Should the person be asked now, it is about this.
    question = questionOf(e as never)
    risk = riskOf(e as never)
    // Where nobody is asked, one word a turn; deleting is too common for that.
    const quick = risk
    if (quick !== undefined && quick !== 'delete' && !warned.has(quick) && isOn('risk')) {
      warned.add(quick)
      await speak($, riskText(quick, claim?.isGerman === true))
    }
    const mood = has('crew') ? activityOf(e as never) : undefined
    const id = mood === undefined ? undefined : take($, mood)
    const ran = await next(e)
    await stir($)
    question = ''
    risk = undefined
    if (id !== undefined) letGo($, id)
    // A stop by the person is no fright.
    if (next.signal.aborted) return ran
    if (!ran.isError && ran.deny === undefined) {
      const changed = changedBy(e as never)
      if (changed !== undefined) turn?.files.add(changed)
      const more = madeBy(e as never, await $.session.cwd().catch(() => ''))
      if (more.length > 0) {
        files = withFiles(files, more)
        made += more.length
        await report($)
      }
    }
    if (mood === 'lab' && ran.deny === undefined) {
      const isBad = ran.isError === true || isFailed(ran.text)
      if (turn !== undefined) turn.isGreen = !isBad
      await react($, isBad ? 'puff' : 'glow', SHOCK_MS)
      await say($, isBad ? 'puff' : 'glow')
    } else if (ran.isError) {
      await react($, 'shock', SHOCK_MS)
      await say($, 'shock')
    }

    return ran
  })

  on('command.run', { command: 'clawd' }, async ($, e) => {
    const word = e.args.trim().toLowerCase().replace('oe', 'ö')
    const mood = ENGLISH[word] ?? GERMAN[word]
    const isHelperDemo = word === 'helpers' || word === 'helfer'
    const needs = needOf(word) ?? (mood === undefined ? undefined : POSE_OF[mood])
    const today = await $.clock.now()
    if (needs !== undefined && !knows(needs, today)) {
      return {
        text: `That comes by itself on ${dayLearned(needs)}. You do not need an update for it.`,
      }
    }
    const wanted =
      COSTUMES[word.replace(/^(van)?[ -]*gogh$/, 'van gogh')] ??
      GERMAN_COSTUMES[word]
    if (word === 'plain' || word === 'schlicht') {
      isPlain = !isPlain
      await $.store.set(PLAIN, isPlain).catch(() => undefined)
      await adornHim($)
      await send($, isPlain ? 'plain on' : 'plain off')

      return {
        text: isPlain
          ? 'No cap, coffee, flame or crown any more. The same word brings them back.'
          : 'He has his things back.',
      }
    }
    if (word === 'stats' || word === 'stand') {
      const kept = claim ?? progressOf(
        await $.store.get(PROGRESS).catch(() => undefined),
      )
      const best = claim?.best ?? numberOf(await $.store.get(BEST).catch(() => 0))
      const level = levelOf(kept.tasks)
      const days = streakOf(kept, dayOf(await $.clock.now()))
      const left = tasksFor(level + 1) - kept.tasks

      return {
        text: `Level ${level}, ${kept.tasks} ${kept.tasks === 1 ? 'task' : 'tasks'} done, ${days} ${days === 1 ? 'day' : 'days'} in a row. ${left} more to level ${level + 1}. Flame from ${FLAME_DAYS} days, crown from ${CROWN_DAYS}, gold from level ${EARNED.gold}, diamond from level ${EARNED.diamond}, an egg at level ${EGG_LEVEL}. Best ball game: ${best}.`,
      }
    }
    if (word === 'cookie' || word === 'keks') {
      await update($, isClosed, () => false)
      await update($, extras, one => ({ ...one, treats: numberOf(one.treats) + 1 }))
      await send($, 'cookie')

      return { text: 'Yum!' }
    }
    if (['usage week', 'usage woche', 'usage hours', 'usage stunden'].includes(word)) {
      isWeek = word === 'usage week' || word === 'usage woche'
      await $.store.set(WEEKLY, isWeek).catch(() => undefined)
      await update($, isClosed, () => false)
      await look($, { isBatteryUp: true }, BATTERY_MS)
      await send($, isWeek ? 'week on' : 'week off')

      return { text: isWeek ? 'His battery shows your week now.' : 'His battery shows your five hours now.' }
    }
    if (word === 'usage' || word === 'battery') {
      const now = await $.clock.now()
      await update($, isClosed, () => false)
      await look($, { isBatteryUp: true }, BATTERY_MS)
      await send($, 'battery')

      return { text: usageText(limits, now) }
    }
    if (word === 'ball') {
      await update($, isClosed, () => false)
      await update($, extras, one => ({ ...one, games: numberOf(one.games) + 1 }))
      await send($, 'ball')

      return {
        text: 'Kick-off! Click the ball before it rolls away, and Clawd shoots it back, faster each time.',
      }
    }
    if (['hat', 'cap', 'hut', 'mütze', 'muetze'].includes(word)) {
      await update($, isClosed, () => false)
      if (isPlain) {
        return {
          text: 'He has none of his things on right now. /clawd plain brings them back.',
        }
      }
      isBare = !isBare
      await $.store.set(BARE, isBare).catch(() => undefined)
      await adornHim($)
      await send($, isBare ? 'bare on' : 'bare off')
      const { accessory } = await read($, extras)
      const what = accessory === 'none' ? 'hat' : accessory

      return {
        text: isBare
          ? `Clawd takes off his ${what}. The same word puts it back on.`
          : `Clawd puts his ${what} back on.`,
      }
    }
    if (word === 'music' || word === 'musik') {
      isDeaf = !isDeaf
      await $.store.set(DEAF, isDeaf).catch(() => undefined)
      await update($, isClosed, () => false)
      if (isDeaf) await hear($, false)
      await send($, isDeaf ? 'deaf on' : 'deaf off')

      return {
        text: isDeaf
          ? 'Clawd does not care for your music any more. The same word changes that.'
          : 'Clawd puts his headphones on when music plays on this Mac, and dances while Claude has nothing to do.',
      }
    }
    if (word === 'dance' && hasMusic && !isDancing) {
      await update($, isClosed, () => false)

      return {
        text: 'Clawd already dances to your music. /clawd music turns that off.',
      }
    }
    if (word === 'dance') {
      const id = ++danceId
      isDancing = !isDancing
      await update($, isClosed, () => false)
      await show($)
      if (isDancing) {
        $.clock.after(DANCE_MS, () => {
          if (id !== danceId) return
          isDancing = false
          void show($)
        })
      }

      return {
        text: isDancing
          ? 'Clawd dances for three minutes. The same word stops him. The music is up to you.'
          : 'Clawd takes his headphones off.',
      }
    }
    if (word === 'quiet') {
      isQuiet = !isQuiet
      await $.store.set(QUIET, isQuiet).catch(() => undefined)
      if (isQuiet) await update($, bubble, () => '')

      return {
        text: isQuiet
          ? 'Clawd says nothing any more. The same word lets him speak again.'
          : 'Clawd speaks again.',
      }
    }
    if (word === 'pet off' || word === 'pet on') {
      isAlone = word === 'pet off'
      await $.store.set(ALONE, isAlone).catch(() => undefined)
      if (!isAlone) await update($, isClosed, () => false)
      await adornHim($)
      await send($, isAlone ? 'alone on' : 'alone off')
      const { level } = await read($, extras)

      return {
        text: isAlone
          ? 'His pet stays away. /clawd pet on brings it back.'
          : petOf(level) === 0
            ? `He takes his pet along, as soon as he finds an egg at level ${EGG_LEVEL}.`
            : 'His pet is back. With the Mac or Windows app it goes along on a leash, even as you throw him.',
      }
    }
    if (word === 'pet') {
      const { level } = await read($, extras)
      const stage = petOf(level)
      await update($, isClosed, () => false)
      await look($, { pet: Math.max(2, stage) })

      return {
        text:
          stage > 0
            ? 'Here is his pet. Click it.'
            : `At level ${EGG_LEVEL} he finds an egg, and it hatches a level later. Here is what will be in it, for a moment.`,
      }
    }
    if (word === 'gift') {
      await update($, isClosed, () => false)
      if (await read($, isTaken)) {
        await send($, 'gift')

        return { text: 'If a present is waiting, he opens it. The first finished task of a day brings one.' }
      }
      const name = await unwrap($).catch(() => undefined)
      const { accessory, isBare: isOff } = await read($, extras)

      return {
        text:
          name !== undefined
            ? `In the present: ${name}. The next one comes tomorrow.`
            : `No present right now${accessory === 'none' || isOff ? '' : `, he still wears the last one: ${accessory}`}. The first finished task of a day brings one.`,
      }
    }
    if (word === 'halloween' || (SEASONS as readonly string[]).includes(word)) {
      await update($, isClosed, () => false)
      await look(
        $,
        word === 'halloween'
          ? { season: 'autumn', hasPumpkin: true }
          : { season: word as Season, part: 'day' },
      )

      return { text: `A look at ${word}, for twenty seconds. It comes by itself at its time.` }
    }
    if (word === 'focus' || word.startsWith('focus ')) {
      const rest = word.slice(5).trim()
      const isOver = rest === 'stop' || rest === 'off'
      const minutes = minutesOf(rest)
      if (isOver) {
        await update($, focusEnds, () => 0)
        await countDown($)
        await send($, 'focus 0')

        return { text: 'Focus time stopped.' }
      }
      if (minutes === undefined) {
        return { text: 'Name 1 to 180 minutes, like /clawd focus 25, or /clawd focus stop.' }
      }
      const now = await $.clock.now()
      await update($, isClosed, () => false)
      await update($, focusEnds, () => now + minutes * MINUTE_MS)
      await countDown($)
      await send($, `focus ${now + minutes * MINUTE_MS}`)

      return {
        text: `Clawd studies with you for ${minutes} ${minutes === 1 ? 'minute' : 'minutes'}. /clawd focus stop ends it.`,
      }
    }
    if (wanted !== undefined && !isOpen(wanted, await $.clock.now())) {
      return {
        text: `${PAINTED.includes(word) ? 'This color' : 'This costume'} comes by itself on ${dayOpened(wanted)}. You do not need an update for it.`,
      }
    }
    const from = wanted === undefined ? undefined : EARNED[wanted]
    const level = claim === undefined ? (await read($, extras)).level : levelOf(claim.tasks)
    if (wanted !== undefined) await send($, `wear ${wanted}`)
    if (wanted !== undefined && from !== undefined && level < from) {
      const id = ++tryId
      owned ??= await read($, costume)
      const before = owned
      await update($, isClosed, () => false)
      await update($, costume, () => wanted)
      $.clock.after(TRY_MS, () => {
        if (id !== tryId) return
        owned = undefined
        void update($, costume, () => before)
      })

      return {
        text: `He may keep this from level ${from}; he is level ${level}. Here it is for ten seconds.`,
      }
    }
    if (wanted !== undefined) {
      tryId += 1
      owned = undefined
      await update($, costume, () => wanted)
      await update($, isClosed, () => false)
      const isKept = await $.store.set(STORED, wanted).then(
        () => true,
        () => false,
      )

      return {
        text: isKept
          ? 'Clawd has changed clothes.'
          : 'Clawd has changed clothes, but only for this session: saving did not work.',
      }
    }
    if (word === 'weg' || word === 'hide') {
      await update($, isClosed, () => true)

      return {
        text: 'Clawd is gone. /clawd brings him back.',
      }
    }
    if (word !== '' && word !== 'demo' && !isHelperDemo && mood === undefined) {
      const help = helpAt(await $.clock.now())

      return {
        text: word === 'help' ? help : `Clawd does not know that.\n${help}`,
      }
    }

    await update($, isClosed, () => false)
    if (word === 'demo') await pose($, DEMO.filter(one => isKnown(one, today)))
    if (mood !== undefined) await pose($, [mood])
    if (isHelperDemo) {
      demoHelpers($)

      return {
        text: 'Three small Clawds come to help.',
      }
    }

    return {
      text:
        word === 'demo'
          ? 'Clawd shows all his poses, above the right end of the message box.'
          : 'Clawd is here, above the right end of the message box.',
    }
  })

  // The app's own command, with his battery beside its answer.
  on('command.run', { command: 'usage' }, async ($, e, next) => {
    await look($, { isBatteryUp: true }, BATTERY_MS).catch(() => undefined)
    await send($, 'battery').catch(() => undefined)

    return next(e)
  })

  // Lifted by the pointer he needs more room than his corner, until he is back.
  on('ui.message', { element: 'clawd' }, async ($, e, next) => {
    const data = e.data as {
      isAway?: unknown
      score?: unknown
      does?: unknown
      isOut?: unknown
    } | null
    if (data?.does === 'gift') await unwrap($).catch(() => undefined)
    if (data?.does === 'angry') await say($, 'angry')
    if (data?.does === 'yum') await say($, 'yum')
    if (typeof data?.score === 'number') {
      const score = numberOf(data.score)
      const best = numberOf(await $.store.get(BEST).catch(() => 0))
      if (score > best) await $.store.set(BEST, score).catch(() => undefined)
      await speak(
        $,
        score > best ? `${score}! New record!` : `${score}! Best: ${best}`,
      )
    }
    // Off his place he leaves his words behind.
    if (data?.isOut === true && (await read($, bubble)) !== '') {
      await update($, bubble, () => '')
    }
    if (typeof data === 'object' && typeof data?.isAway === 'boolean') {
      const id = ++awayId
      const wanted = data.isAway
      if ((await read($, isAway)) !== wanted) {
        await update($, isAway, () => wanted)
      }
      if (wanted) {
        $.clock.after(AWAY_MS, () => {
          if (id === awayId) void update($, isAway, () => false)
        })
      }
    }

    return next(e)
  })

  // Stands on the top edge of the message box, over the conversation.
  on('ui.render', { component: 'BesidePrompt' }, async ($, e, next) => {
    if (await read($, isClosed)) return next(e)
    if (e.surface === 'desktop') isInApp = true
    if (e.surface === 'desktop' && (await read($, isTaken))) {
      // His headphones are the figure's matter now, the poses go on.
      isDrawn = true

      return next(e)
    }
    const crew = await read($, helpers)
    const asked = await read($, shown)
    // He keeps an eye on his helpers.
    const mood = asked === 'asleep' && crew.length > 0 ? 'idle' : asked

    if (e.surface !== 'desktop') {
      const { Text } = $.ui.resolve(e)

      return (
        <Text>
          {crew.length === 0 ? FACES[mood] : `${FACES[mood]} +${crew.length}`}
        </Text>
      )
    }

    isDrawn = true
    const { Box, Client, Text } = $.ui.resolve(e)
    const worn = await read($, costume)
    const hasRoom = await read($, isAway)
    const more = await read($, extras)
    const things: Thing[] = []
    if (more.hasGift) things.push('gift')
    if (more.pet > 0) things.push('pet')
    if (more.hasPumpkin) things.push('pumpkin')
    const fits = Math.floor((e.props.floatColumns - COLUMNS - 2) / YARD)
    const yard = things.slice(0, Math.max(0, fits))
    const home = COLUMNS + yard.length * YARD
    const words = more.isBatteryUp ? '' : await read($, bubble)
    const wide = hasRoom
      ? Math.max(home, Math.floor(e.props.floatColumns) - 2)
      : home
    const isUp = more.isBatteryUp && more.battery !== null
    const low =
      isUp && e.props.floatRows >= ROWS + BATTERY_ROWS
        ? ROWS + BATTERY_ROWS
        : ROWS
    const high = hasRoom ? Math.max(low, Math.floor(e.props.floatRows)) : low
    // Only as many as the window has room for; the rest is a number.
    const room = Math.floor((e.props.floatColumns - home - 5) / STEP)
    const places = Math.max(0, Math.min(SLOTS, room))
    const drawn = crew.filter(one => one.slot < places)
    const extra = crew.length - drawn.length

    return (
      <Box width={0}>
        {drawn.map(one => (
          <Box
            key={`place-${one.id}`}
            position="absolute"
            anchor="above"
            right={home + one.slot * STEP}
            width={COLUMNS / 2}
            height={ROWS / 2}
          >
            <Client
              key={`mini-${one.id}`}
              module="./mini.tsx"
              props={{ mood: one.mood, costume: worn, slot: one.slot }}
              width={COLUMNS / 2}
              height={ROWS / 2}
            />
          </Box>
        ))}
        {extra > 0 && (
          <Box
            key="extra"
            position="absolute"
            anchor="above"
            right={home + places * STEP + 1}
            height={1}
          >
            <Text bold>{`+${extra}`}</Text>
          </Box>
        )}
        <Box
          position="absolute"
          anchor="above"
          right={1}
          width={wide}
          height={high}
        >
          <Client
            key="clawd"
            module="./clawd.tsx"
            props={{ mood, costume: worn, isFree: true, extras: more, yard }}
            width={wide}
            height={high}
          />
        </Box>
        {words !== '' && e.props.floatRows >= ROWS + 3 && (
          <Box
            key="bubble"
            position="absolute"
            anchor="above"
            right={3}
            bottom={ROWS}
            borderStyle="round"
            borderColor="#ffffff"
            backgroundColor="#ffffff"
            paddingX={1}
          >
            <Text bold color="#1f1411">
              {words}
            </Text>
          </Box>
        )}
      </Box>
    )
  })

  // That place is gone while something asks the person: wave from the band.
  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    const isHere =
      e.surface === 'desktop' &&
      !e.props.hasSurvey &&
      (await read($, isAsking)) &&
      !(await read($, isOut)) &&
      !(await read($, isClosed))
    if (!isHere) return next(e)

    const { Box, Client, Text } = $.ui.resolve(e)
    const words = await read($, bubble)

    return (
      <Box justifyContent="flex-end" alignItems="center" gap={1}>
        {words !== '' && (
          <Box key="warning" borderStyle="round" borderColor="#ffffff" backgroundColor="#ffffff" paddingX={1}>
            <Text bold color="#1f1411">
              {words}
            </Text>
          </Box>
        )}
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
