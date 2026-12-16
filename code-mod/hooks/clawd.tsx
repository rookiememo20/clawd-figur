import type { ClientModule } from 'claude-code'

import type { Mood } from '../types'
import { COLUMNS, HEIGHT, ROWS, scene, TICK_MS, WIDTH } from './scene'

const across = COLUMNS / WIDTH
const down = ROWS / HEIGHT

const Clawd: ClientModule<{ mood: Mood }, number> = ({ mood }, surface) => {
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
      {scene(mood, tick).map(one => (
        <Box
          position="absolute"
          left={one.x * across}
          right={(WIDTH - one.x - one.w) * across}
          top={one.y * down}
          bottom={(HEIGHT - one.y - one.h) * down}
          backgroundColor={one.color}
        />
      ))}
    </Box>
  )
}

export default Clawd
