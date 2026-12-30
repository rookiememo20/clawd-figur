import type { ClientModule, ClientPointerEvent } from 'claude-code'

import type { CostumeName, Extras, Mood, Thing } from '../types'
import { dress } from './costumes'
import {
  adorn,
  ball,
  battery,
  BATTERY_HEIGHT,
  COLUMNS,
  cookie,
  headphones,
  HEIGHT,
  type Pose,
  ROWS,
  scene,
  standing,
  TICK_MS,
  weather,
  WIDTH,
  written,
  YARD,
} from './scene'

// Costumes are drawn on a grid twice as fine as the scene.
const across = COLUMNS / WIDTH / 2
const down = ROWS / HEIGHT / 2

// Falling and walking home, in cells and seconds.
const FRAME_MS = 33
const GRAVITY = 70
const SPEED = 11
// Waits in ticks, and how much stroking he needs to feel it, in cells.
const PET_TICKS = 9
const STROKE = 9
const DIZZY_TICKS = 8
const ANGRY_TICKS = 18
const CLICKS_IN = 20
const TOO_MANY = 5
// The cookie shows as the pointer rests with him, at the top left.
const OFFER_TICKS = 4
// Once there it stays a while as the pointer leaves, so it can be reached.
const LINGER_TICKS = 14
const COOKIE_W = 3
const COOKIE_H = (5 * ROWS) / HEIGHT
const EAT_TICKS = 11
const FULL_IN = 200
const FULL = 5
const ROUND_TICKS = 42

const HOP_TICKS = 8
// Room is asked for as the pointer comes near, not as he is pulled: it takes
// a moment to come. Given back this long after the pointer has gone.
const NEAR_TICKS = 20
// Where the battery is, in pixels over his ground: in his raised hands as he is
// lifted, else clear of any hat.
const IN_HANDS = 14
const OVER_HAT = 20
// The game: cells and seconds. The ball counts from the right and the bottom.
const BALL_W = 2.5
const BALL_H = 1.14
const FOOT = { x: COLUMNS - 1, y: 0.6 }
const NEAREST = 10
const FARTHEST = 34
const READY = 0.6
const LIES = 0.8
const BACK = 0.5
const OVER = 2.2
const NO_ROOM = 3

/** One ball game: the ball goes to the person, and back as it is clicked. */
type Game = {
  phase: 'ready' | 'out' | 'lies' | 'back' | 'over'
  time: number
  lasts: number
  score: number
  x: number
  y: number
  from: { x: number; y: number }
  to: number
  high: number
}

/** What he does under the pointer; `dx` and `dy` lead left and up from home. */
type Me = {
  tick: number
  phase: 'home' | 'held' | 'fall' | 'dizzy' | 'walk'
  dx: number
  dy: number
  speed: number
  high: number
  grab?: { x: number; y: number; isMoved: boolean }
  last?: { x: number; y: number }
  stroke: number
  clicks: number[]
  petUntil: number
  angryUntil: number
  dizzyUntil: number
  overSince?: number
  treats?: number
  games?: number
  // Asked for while drawing, done by the clock.
  wantsFood?: boolean
  wantsGame?: boolean
  game?: Game
  kickUntil: number
  hopUntil: number
  nearUntil: number
  hasRoom: boolean
  columns: number
  rows: number
  leftAt?: number
  // In the hand; its place only once it was pulled away.
  hasCookie: boolean
  cookieAt?: { x: number; y: number }
  eaten: number[]
  eatFrom: number
  roundUntil: number
  stop?: () => void
}

const Clawd: ClientModule<
  { mood: Mood; costume: CostumeName; isFree?: boolean; extras?: Extras; yard?: Thing[] },
  { me: Me }
> = ({ mood, costume, isFree = false, extras, yard = [] }, surface) => {
  const { Box } = surface.elements
  const columns = surface.columns || COLUMNS
  const rows = surface.rows || ROWS

  if (surface.state === undefined) {
    const me: Me = {
      tick: 0,
      phase: 'home',
      dx: 0,
      dy: 0,
      speed: 0,
      high: 0,
      stroke: 0,
      clicks: [],
      petUntil: 0,
      angryUntil: 0,
      dizzyUntil: 0,
      hasCookie: false,
      eaten: [],
      eatFrom: -EAT_TICKS,
      roundUntil: 0,
      kickUntil: 0,
      hopUntil: 0,
      nearUntil: 0,
      hasRoom: false,
      columns,
      rows,
    }
    surface.setState({ me })
    surface.every(TICK_MS, () => {
      me.tick += 1
      me.stroke = Math.max(0, me.stroke - 0.5)
      // Says he still needs his room, so it is kept for him.
      const isOut = me.phase !== 'home' || me.game !== undefined
      const isWanted = isOut || me.grab !== undefined || me.hasCookie || me.tick < me.nearUntil
      if (me.leftAt !== undefined && me.tick - me.leftAt >= LINGER_TICKS && !me.hasCookie) {
        me.overSince = me.leftAt = undefined
      }
      if (isWanted && me.tick % 15 === 0) surface.post({ isAway: true, isOut })
      if (!isWanted && me.hasRoom) {
        me.hasRoom = false
        surface.post({ isAway: false })
      }
      if (me.phase === 'dizzy' && me.tick >= me.dizzyUntil) me.phase = 'walk'
      if (me.wantsFood) feed(me)
      if (me.wantsGame) begin(me)
      if (!surface.isMotionReduced) surface.setState({ me })
    })
  }
  const me = surface.state?.me
  if (me !== undefined) {
    me.columns = columns
    me.rows = rows
  }

  const feed = (one: Me): void => {
    one.eaten = [...one.eaten.filter(at => one.tick - at < FULL_IN), one.tick]
    one.eatFrom = one.tick
    one.wantsFood = false
    one.petUntil = one.angryUntil = 0
    surface.post({ does: 'yum' })
    if (one.eaten.length >= FULL) {
      one.roundUntil = one.tick + EAT_TICKS + ROUND_TICKS
      one.eaten = []
    }
  }
  if (me !== undefined && extras !== undefined && me.treats !== extras.treats) {
    // The first figure is only where the count stands.
    if (me.treats !== undefined) me.wantsFood = true
    me.treats = extras.treats
  }

  const isOffered =
    me !== undefined &&
    isFree &&
    extras?.canPlay !== false &&
    me.game === undefined &&
    me.phase === 'home' &&
    mood !== 'wave' &&
    me.overSince !== undefined &&
    me.tick - me.overSince >= OFFER_TICKS &&
    me.tick - me.eatFrom >= EAT_TICKS &&
    me.tick >= me.roundUntil

  const settle = (one: Me): void => {
    one.stop?.()
    one.stop = undefined
    one.phase = 'home'
    one.dx = one.dy = one.speed = one.high = 0
    surface.setState({ me: one })
  }

  const move = (one: Me): void => {
    const s = FRAME_MS / 1000
    if (one.phase === 'fall') {
      one.speed += GRAVITY * s
      one.dy -= one.speed * s
      if (one.dy <= 0) {
        one.dy = 0
        if (one.speed > 12) one.speed *= -0.35
        else if (one.high > 4 && extras?.canFall !== false) {
          one.phase = 'dizzy'
          one.dizzyUntil = one.tick + DIZZY_TICKS
        } else one.phase = 'walk'
      }
    } else if (one.phase === 'walk') {
      one.dx -= Math.sign(one.dx) * Math.min(Math.abs(one.dx), SPEED * s)
      if (one.dx === 0) {
        settle(one)

        return
      }
    } else if (one.phase !== 'dizzy') return
    surface.setState({ me: one })
  }

  const kick = (one: Me, game: Game): void => {
    // Each shot goes elsewhere, and is faster than the last.
    const room = Math.min(FARTHEST, one.columns - COLUMNS - 3)
    const way = ((game.score * 7 + 3) % 11) / 10
    one.kickUntil = one.tick + 3
    game.phase = 'out'
    game.time = 0
    game.lasts = Math.max(0.75, 1.7 - game.score * 0.07)
    game.from = { ...FOOT }
    game.to = COLUMNS + NEAREST / 2 + way * Math.max(0, room - NEAREST / 2)
    game.high = Math.max(1, Math.min(one.rows - 3, 5 + ((game.score * 5) % 7)))
  }

  // Only one message goes out per frame, so the score goes with the rest.
  const finish = (one: Me, score?: number): void => {
    one.stop?.()
    one.stop = undefined
    one.game = undefined
    one.hasRoom = false
    surface.post(score === undefined ? { isAway: false } : { isAway: false, score })
    surface.setState({ me: one })
  }

  const play = (one: Me): void => {
    const game = one.game
    if (game === undefined) return
    game.time += FRAME_MS / 1000
    const part = Math.min(1, game.time / game.lasts)
    if (game.phase === 'ready') {
      const hasRoom = one.columns >= COLUMNS + NEAREST + 3
      if (game.time >= READY && hasRoom) kick(one, game)
      // A window too narrow to play in.
      else if (game.time >= NO_ROOM) finish(one)
    } else if (game.phase === 'out' || game.phase === 'back') {
      const high = game.phase === 'out' ? game.high : 2
      game.x = game.from.x + (game.to - game.from.x) * part
      game.y =
        game.from.y + (FOOT.y - game.from.y) * part + 4 * high * part * (1 - part)
      if (part === 1 && game.phase === 'back') kick(one, game)
      else if (part === 1) {
        game.phase = 'lies'
        game.time = 0
      }
    } else if (game.phase === 'lies') {
      game.y = FOOT.y + Math.abs(Math.sin(game.time * 9)) * Math.max(0, 1 - game.time * 2)
      if (game.time >= LIES) {
        game.phase = 'over'
        game.time = 0
      }
    } else if (game.time >= OVER) {
      finish(one, game.score)

      return
    }
    surface.setState({ me: one })
  }

  const begin = (one: Me): void => {
    one.wantsGame = false
    if (one.phase !== 'home' || one.game !== undefined) return
    one.game = {
      phase: 'ready',
      time: 0,
      lasts: 1,
      score: 0,
      x: FOOT.x,
      y: FOOT.y,
      from: { ...FOOT },
      to: FOOT.x,
      high: 1,
    }
    one.grab = undefined
    one.hasRoom = true
    surface.post({ isAway: true, isOut: true })
    one.stop = surface.every(FRAME_MS, () => play(one))
    surface.setState({ me: one })
  }

  if (me !== undefined && extras !== undefined && me.games !== extras.games) {
    // The first figure is only where the count stands.
    if (me.games !== undefined) me.wantsGame = true
    me.games = extras.games
  }


  if (me !== undefined) {
    // Counted from the right and the bottom: there he stays as his room grows.
    const place = (e: ClientPointerEvent): { x: number; y: number } => ({
      x: (surface.columns || COLUMNS) - (e.fine?.x ?? e.x + 0.5),
      y: (surface.rows || ROWS) - (e.fine?.y ?? e.y + 0.5),
    })
    const isOnHim = (at: { x: number; y: number }): boolean =>
      at.x >= me.dx + 1 &&
      at.x <= me.dx + COLUMNS - 1 &&
      at.y >= me.dy &&
      at.y <= me.dy + ROWS * 0.8

    surface.onPointer(e => {
      const at = place(e)
      if (me.game !== undefined) {
        const { game } = me
        const isFlying = game.phase === 'out' || game.phase === 'lies'
        if (
          e.type === 'down' &&
          isFlying &&
          Math.abs(at.x - game.x) <= BALL_W &&
          Math.abs(at.y - game.y) <= BALL_H * 1.3
        ) {
          game.score += 1
          game.phase = 'back'
          game.time = 0
          game.lasts = BACK
          game.from = { x: game.x, y: game.y }
          game.to = FOOT.x
          surface.setState({ me })
        }

        return
      }
      const beside = Math.floor((at.x - COLUMNS) / YARD)
      const thing = at.y <= 2 && me.phase === 'home' ? yard[beside] : undefined
      if (thing !== undefined) {
        if (e.type === 'down' && thing === 'gift') surface.post({ does: 'gift' })
        if (e.type === 'down' && thing === 'pet') {
          me.hopUntil = me.tick + HOP_TICKS
          surface.setState({ me })
        }
        if (me.grab === undefined) return
      }
      const isOnCookie =
        isOffered &&
        at.x > COLUMNS - COOKIE_W - 1 &&
        at.x < COLUMNS + 1 &&
        at.y > ROWS - 2 &&
        at.y < ROWS + 1
      if (e.type !== 'leave' && isFree && (isOnHim(at) || isOnCookie)) {
        me.nearUntil = me.tick + NEAR_TICKS
        if (!me.hasRoom) {
          me.hasRoom = true
          surface.post({ isAway: true, isOut: false })
        }
      }
      if (e.type !== 'leave') {
        me.overSince ??= me.tick
        me.leftAt = undefined
      } else if (isOffered) me.leftAt ??= me.tick
      else if (!me.hasCookie) me.overSince = undefined
      if (e.type === 'down') {
        me.hasCookie = e.button === 'left' && isOnCookie
        if (me.hasCookie) {
          me.cookieAt = undefined
          me.grab = undefined

          return
        }
        if (e.button === 'left' && isOnHim(at)) {
          me.grab = { x: at.x - me.dx, y: at.y - me.dy, isMoved: false }
        }
      } else if (e.type === 'move' && me.hasCookie) {
        // Pulled along by the pointer, to be let go over him.
        if (me.cookieAt === undefined && isOnCookie) return
        me.cookieAt = at
        surface.setState({ me })
      } else if (e.type === 'move' && me.grab !== undefined) {
        const dx = at.x - me.grab.x
        const dy = at.y - me.grab.y
        const isFar = Math.abs(dx - me.dx) > 1 || Math.abs(dy - me.dy) > 0.5
        if (!isFree || (!me.grab.isMoved && !isFar)) return
        if (!me.grab.isMoved) {
          me.grab.isMoved = true
          me.phase = 'held'
          me.stop?.()
          me.stop = undefined
          me.hasRoom = true
          surface.post({ isAway: true, isOut: true })
        }
        me.dx = Math.max(0, Math.min(dx, Math.max(0, surface.columns - COLUMNS)))
        // Only as high as he can still hold his battery up.
        const top =
          extras?.battery == null
            ? ROWS
            : ((IN_HANDS + BATTERY_HEIGHT) * ROWS) / HEIGHT + 0.05
        me.dy = Math.max(0, Math.min(dy, Math.max(0, surface.rows - top)))
        surface.setState({ me })
      } else if (e.type === 'up' && me.hasCookie) {
        // A click gives it, and so does letting go of it over him. Anywhere
        // else it goes back to its place.
        const isGiven = me.phase === 'home' && (me.cookieAt === undefined || isOnHim(at))
        me.hasCookie = false
        me.cookieAt = undefined
        if (isGiven) feed(me)
        surface.setState({ me })
      } else if (e.type === 'up' && me.grab !== undefined) {
        const { isMoved } = me.grab
        me.grab = undefined
        if (isMoved) {
          me.high = me.dy
          me.speed = 0
          me.phase = 'fall'
          if (surface.isMotionReduced) settle(me)
          else me.stop = surface.every(FRAME_MS, () => move(me))
        } else if (extras?.canPlay !== false) {
          me.clicks = [...me.clicks.filter(one => me.tick - one < CLICKS_IN), me.tick]
          if (me.clicks.length >= TOO_MANY) {
            me.angryUntil = me.tick + ANGRY_TICKS
            me.petUntil = 0
            me.clicks = []
            surface.post({ does: 'angry' })
          } else if (me.tick >= me.angryUntil) me.petUntil = me.tick + PET_TICKS
        }
        surface.setState({ me })
      } else if (e.type === 'move') {
        // Stroked by the pointer going to and fro over him, not by one pass.
        if (me.last !== undefined && isOnHim(at)) {
          me.stroke += Math.abs(at.x - me.last.x) + 2 * Math.abs(at.y - me.last.y)
          if (extras?.canPlay !== false && me.stroke > STROKE && me.tick >= me.angryUntil) {
            me.stroke = STROKE
            me.petUntil = me.tick + PET_TICKS
          }
        }
        me.last = at
      } else if (e.type === 'leave') me.last = undefined
    })
  }

  const isStill = surface.isMotionReduced
  const tick = isStill ? 0 : (me?.tick ?? 0)
  const pose = ((): Pose => {
    if (me === undefined) return mood
    if (me.game !== undefined) {
      if (me.game.phase === 'over') return me.game.score > 0 ? 'cheer' : 'shock'

      return me.tick < me.kickUntil ? 'kick' : 'idle'
    }
    if (me.phase === 'held' || me.phase === 'fall') return 'held'
    if (me.phase === 'dizzy') return 'dizzy'
    if (me.phase === 'walk') return 'walk'
    // A question to the person is more important than a cuddle.
    if (mood === 'wave') return mood
    if (me.tick - me.eatFrom < EAT_TICKS) return 'eat'
    if (me.tick < me.angryUntil) return 'angry'
    if (me.tick < me.roundUntil) return 'round'

    return me.tick < me.petUntil ? 'petted' : mood
  })()

  // On whole points of the screen, so his pixels stay sharp.
  const right = Math.round((me?.dx ?? 0) * 8) / 8
  const bottom = Math.round((me?.dy ?? 0) * 17.6) / 17.6

  const beat = me === undefined ? 0 : me.tick - me.eatFrom
  const game = me?.game
  const finer = (all: ReturnType<typeof scene>): ReturnType<typeof scene> =>
    all.map(one => ({
      ...one,
      x: one.x * 2,
      y: one.y * 2,
      w: one.w * 2,
      h: one.h * 2,
    }))
  const over = [
    ...(extras === undefined ? [] : adorn(pose, tick, extras)),
    ...(game === undefined ? [] : written(String(game.score), '#ffffff')),
    ...(isOffered && me?.cookieAt === undefined ? cookie(0, (tick >> 2) % 2) : []),
  ]
  // He holds it up. Where the app would cut it there, it goes to his side or
  // under him, the first place that shows all of it.
  const isCarried = me?.phase === 'held'
  const tall = (BATTERY_HEIGHT * ROWS) / HEIGHT
  const isWhole = (one: { right: number; bottom: number }): boolean => {
    const x = columns - one.right - COLUMNS
    const y = rows - one.bottom - tall
    const isInside = x >= 0 && one.right >= 0 && y >= -0.01 && one.bottom >= 0

    return (
      isInside &&
      !surface.beneath.some(
        cut =>
          cut.kind === 'interface' &&
          cut.x < x + COLUMNS - 0.5 &&
          cut.x + cut.columns > x + 0.5 &&
          cut.y < y + tall - 0.05 &&
          cut.y + cut.rows > y + 0.05,
      )
    )
  }
  const held = [
    { right, bottom: bottom + (IN_HANDS * ROWS) / HEIGHT },
    { right: right + COLUMNS, bottom },
    { right: right - COLUMNS, bottom },
    { right, bottom: bottom - tall },
  ].find(isWhole)
  const spot = isCarried
    ? held
    : extras?.isBatteryUp === true && me?.phase === 'home' && rows > ROWS
      ? { right, bottom: bottom + (OVER_HAT * ROWS) / HEIGHT }
      : undefined
  const charge =
    extras?.battery != null && game === undefined && spot !== undefined
      ? battery(extras.battery)
      : []
  // Worn out he has a small one of his own, which gives way.
  const him = scene(pose, tick, beat).filter(
    one => pose !== 'spent' || charge.length === 0 || one.y + one.h > 7,
  )
  // As he dances he wears them anyway; they would hide his arms held up.
  const hasPhones =
    extras?.hasMusic === true &&
    game === undefined &&
    pose !== 'dance' &&
    pose !== 'wave' &&
    pose !== 'cheer'
  const drawn = [
    ...finer(
      extras === undefined || game !== undefined
        ? []
        : weather(pose, tick, extras.season),
    ),
    ...dress(costume, him, tick, pose),
    ...(hasPhones ? finer(headphones(him)) : []),
    ...finer(over),
  ]
  const hop = me === undefined ? 0 : Math.max(0, me.hopUntil - me.tick)

  return (
    <Box width={columns} height={rows}>
      <Box
        position="absolute"
        right={right}
        bottom={bottom}
        width={COLUMNS}
        height={ROWS}
      >
        {drawn.map(one => (
          <Box
            position="absolute"
            left={one.x * across}
            right={(2 * WIDTH - one.x - one.w) * across}
            top={one.y * down}
            bottom={(2 * HEIGHT - one.y - one.h) * down}
            backgroundColor={one.color}
          />
        ))}
      </Box>
      {yard.map((thing, i) => (
        <Box
          key={thing}
          position="absolute"
          right={COLUMNS + i * YARD}
          bottom={0}
          width={YARD}
          height={ROWS}
        >
          {finer(
            standing(thing, tick, extras?.pet ?? 0, hop, mood === 'asleep'),
          ).map(one => (
            <Box
              position="absolute"
              left={one.x * across}
              right={YARD - (one.x + one.w) * across}
              top={one.y * down}
              bottom={(2 * HEIGHT - one.y - one.h) * down}
              backgroundColor={one.color}
            />
          ))}
        </Box>
      ))}
      {charge.length > 0 && spot !== undefined && (
        <Box
          key="battery"
          position="absolute"
          right={spot.right}
          bottom={spot.bottom}
          width={COLUMNS}
          height={tall}
        >
          {charge.map(one => (
            <Box
              position="absolute"
              left={(one.x * COLUMNS) / WIDTH}
              right={((WIDTH - one.x - one.w) * COLUMNS) / WIDTH}
              top={(one.y * ROWS) / HEIGHT}
              bottom={((BATTERY_HEIGHT - one.y - one.h) * ROWS) / HEIGHT}
              backgroundColor={one.color}
            />
          ))}
        </Box>
      )}
      {me?.hasCookie === true && me.cookieAt !== undefined && (
        <Box
          key="cookie"
          position="absolute"
          right={Math.max(0, Math.min(columns - COOKIE_W, Math.round((me.cookieAt.x - COOKIE_W / 2) * 8) / 8))}
          bottom={Math.max(0, Math.min(rows - COOKIE_H, Math.round((me.cookieAt.y - COOKIE_H / 2) * 17.6) / 17.6))}
          width={COOKIE_W}
          height={COOKIE_H}
        >
          {cookie(0, 0).map(one => (
            <Box
              position="absolute"
              left={(one.x * COLUMNS) / WIDTH}
              right={((6 - one.x - one.w) * COLUMNS) / WIDTH}
              top={(one.y * ROWS) / HEIGHT}
              bottom={((5 - one.y - one.h) * ROWS) / HEIGHT}
              backgroundColor={one.color}
            />
          ))}
        </Box>
      )}
      {game !== undefined && game.phase !== 'over' && (
        <Box
          key="ball"
          position="absolute"
          right={Math.round((game.x - BALL_W / 2) * 8) / 8}
          bottom={Math.round((game.y - BALL_H / 2) * 17.6) / 17.6}
          width={BALL_W}
          height={BALL_H}
        >
          {ball(Math.floor(game.x / 2)).map(one => (
            <Box
              position="absolute"
              left={one.x * across}
              right={(10 - one.x - one.w) * across}
              top={one.y * down}
              bottom={(10 - one.y - one.h) * down}
              backgroundColor={one.color}
            />
          ))}
        </Box>
      )}
    </Box>
  )
}

export default Clawd
