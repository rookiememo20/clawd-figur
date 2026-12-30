;(() => {
  const { scene, WIDTH, HEIGHT } = globalThis.clawdScene
  const { dress, isOpen } = globalThis.clawdCostumes
  const detect = globalThis.clawdDetect

  const PIXEL = 4
  const TICK_MS = 150
  const SLEEP_AFTER_MS = 2 * 60_000
  const CHEER_MS = 3500
  const SHOCK_MS = 2500
  const POSE_MS = 4000
  // The stop button can flicker between two steps of one answer.
  const DONE_AFTER_MS = 1000
  const ALL = ['idle', 'asleep', 'work', 'cheer', 'shock', 'wave', 'spent', 'vacuum']

  const canvas = document.createElement('canvas')
  canvas.width = WIDTH * 2 // costumes are drawn twice as fine
  canvas.height = HEIGHT * 2
  canvas.setAttribute('aria-hidden', 'true')
  Object.assign(canvas.style, {
    position: 'fixed',
    zIndex: '2147483000',
    width: `${WIDTH * PIXEL}px`,
    height: `${HEIGHT * PIXEL}px`,
    imageRendering: 'pixelated',
    pointerEvents: 'none',
  })
  const pen = canvas.getContext('2d')
  const stillness = matchMedia('(prefers-reduced-motion: reduce)')

  let base = 'idle'
  let lastWorkAt = 0
  let isBusy = false
  let wasStopped = false
  let reaction
  let reactionUntil = 0
  let poses = []
  let poseUntil = 0
  let quietSince = Date.now()
  let path = location.pathname
  let isShown = true
  let costume = 'original'
  let tick = 0
  let notices = { isSpent: false, isCompacting: false }
  const seen = new WeakSet(detect.alerts())

  const react = (mood, ms) => {
    reaction = mood
    reactionUntil = Date.now() + ms
    quietSince = Date.now()
  }

  const look = () => {
    const now = Date.now()

    // Leaving a running chat for another is not the end of its answer.
    if (location.pathname !== path) {
      if (path !== '/new' && path !== '/') isBusy = false
      path = location.pathname
    }

    if (tick % 8 === 0) notices = detect.notices()
    base = detect.read()
    if (notices.isCompacting && base !== 'wave') base = 'vacuum'
    if (base !== 'idle') {
      if (!isBusy) wasStopped = false
      isBusy = true
      lastWorkAt = now
      quietSince = now
    }
    // An answer cut off by the limit is nothing to cheer.
    if (notices.isSpent) wasStopped = true
    const fresh = detect.alerts().filter(one => !seen.has(one))
    for (const one of fresh) seen.add(one)
    if (fresh.length > 0) {
      wasStopped = true // an answer that failed is nothing to cheer
      react('shock', SHOCK_MS)
    }
    if (isBusy && base === 'idle') {
      if (now - lastWorkAt < DONE_AFTER_MS) base = 'work'
      else {
        isBusy = false
        if (!wasStopped) react('cheer', CHEER_MS)
      }
    }
  }

  const mood = () => {
    const now = Date.now()
    if (poses.length > 0 && now > poseUntil) {
      poses.shift()
      poseUntil = now + POSE_MS
      // Awake after the show, not straight to sleep.
      if (poses.length === 0) quietSince = now
    }
    if (poses.length > 0) return poses[0]
    if (base === 'wave') return base
    if (now < reactionUntil) return reaction
    if (base === 'idle' && notices.isSpent) return 'spent'
    if (base === 'idle' && now - quietSince > SLEEP_AFTER_MS) return 'asleep'
    return base
  }

  const place = () => {
    const box = detect.composer()?.getBoundingClientRect()
    // Without a message box he keeps his last place, else the corner.
    if (box !== undefined) {
      canvas.style.left = `${Math.round(box.right - WIDTH * PIXEL - 12)}px`
      canvas.style.top = `${Math.round(box.top - HEIGHT * PIXEL)}px`
    } else if (canvas.style.top === '') {
      canvas.style.left = `${innerWidth - WIDTH * PIXEL - 24}px`
      canvas.style.top = `${innerHeight - HEIGHT * PIXEL - 24}px`
    }
  }

  const draw = now => {
    const at = stillness.matches ? 0 : tick
    pen.clearRect(0, 0, canvas.width, canvas.height)
    for (const { x, y, w, h, color } of dress(isOpen(costume) ? costume : 'original', scene(now, at), at, now)) {
      pen.fillStyle = color
      pen.fillRect(x, y, w, h)
    }
    canvas.dataset.mood = now
  }

  const step = () => {
    if (document.hidden) return
    tick += 1
    if (tick % 2 === 0) look()
    canvas.style.display = isShown ? '' : 'none'
    if (!isShown) return
    // The site may replace its whole page while it loads.
    if (!canvas.isConnected) document.body.append(canvas)
    place()
    draw(mood())
  }

  const markStop = event => {
    const button = event.target?.closest?.('button, [role="button"]')
    if (button && detect.isStop(button)) wasStopped = true
  }
  document.addEventListener('click', markStop, true)

  chrome.storage.local.get({ isShown: true, costume }, saved => {
    isShown = saved.isShown
    costume = saved.costume
  })
  chrome.storage.onChanged.addListener(changes => {
    if (changes.isShown) isShown = changes.isShown.newValue
    if (changes.costume) costume = changes.costume.newValue
  })
  chrome.runtime.onMessage.addListener(message => {
    const wanted = message?.pose === 'demo' ? ALL : [message?.pose]
    poses = wanted.filter(one => ALL.includes(one))
    poseUntil = Date.now() + POSE_MS
  })

  setInterval(step, TICK_MS)
})()
