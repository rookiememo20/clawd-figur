import type { ClientModule } from 'claude-code'

import type { CostumeName, Mood } from '../types'
import { dress } from './costumes'
import { COLUMNS, HEIGHT, ROWS, scene, TICK_MS, WIDTH } from './scene'

// Costumes are drawn on a grid twice as fine as the scene.
const across = COLUMNS / WIDTH / 2
const down = ROWS / HEIGHT / 2

const Clawd: ClientModule<{ mood: Mood; costume: CostumeName }, number> = (
  { mood, costume },
  surface,
) => {
  const { Box } = surface.elements

  if (surface.state === undefined) {
    let tick = 0
    surface.setState(tick)
    surface.every(TICK_MS, () => {
      tick += 1
      if (!surface.isMotionReduced) surface.setState(tick)
    })
  }

  const tick = surface.isMotionReduced ? 0 : (surface.state ?? 0)

  return (
    <Box width={COLUMNS} height={ROWS}>
      {dress(costume, scene(mood, tick), tick).map(one => (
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
  )
}

export default Clawd
