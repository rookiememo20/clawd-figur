import type { ClientModule } from 'claude-code'

import type { CostumeName, Helper } from '../types'
import { dress } from './costumes'
import { COLUMNS, HEIGHT, ROWS, scene, TICK_MS, WIDTH } from './scene'

// A helper is Clawd at half his size: one pixel of a costume, one on screen.
const across = COLUMNS / WIDTH / 4
const down = ROWS / HEIGHT / 4
// He pops out of the ground, and back into it when he is done.
const COMING = [0.25, 0.6, 0.9]
const GOING = [0.75, 0.45, 0.2]
const GOES_AT = 12

type State = { tick: number; mood: Helper['mood']; since: number }

const Mini: ClientModule<
  { mood: Helper['mood']; costume: CostumeName; slot: number },
  State
> = ({ mood, costume, slot }, surface) => {
  const { Box } = surface.elements

  if (surface.state === undefined) {
    let tick = 0
    const first: State = { tick, mood, since: 0 }
    surface.setState(first)
    surface.every(TICK_MS, () => {
      tick += 1
      if (!surface.isMotionReduced) {
        surface.setState({ ...(surface.state ?? first), tick })
      }
    })
  }
  const state = surface.state ?? { tick: 0, mood, since: 0 }
  if (state.mood !== mood) {
    state.mood = mood
    state.since = state.tick
  }

  const isStill = surface.isMotionReduced
  const age = state.tick - state.since
  const size = isStill
    ? 1
    : mood === 'work'
      ? (COMING[state.tick] ?? 1)
      : age < GOES_AT
        ? 1
        : (GOING[age - GOES_AT] ?? 0)
  // Each taps in his own time.
  const tick = isStill ? 0 : state.tick + slot * 3

  return (
    <Box width={COLUMNS / 2} height={ROWS / 2}>
      {(size === 0 ? [] : dress(costume, scene(mood, tick), tick, mood)).map(one => {
        const left = WIDTH + (one.x - WIDTH) * size
        const top = 2 * HEIGHT + (one.y - 2 * HEIGHT) * size

        return (
          <Box
            position="absolute"
            left={left * across}
            right={(2 * WIDTH - left - one.w * size) * across}
            top={top * down}
            bottom={(2 * HEIGHT - top - one.h * size) * down}
            backgroundColor={one.color}
          />
        )
      })}
    </Box>
  )
}

export default Mini
