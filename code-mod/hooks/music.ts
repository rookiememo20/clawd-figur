// Which programs play music: players and browsers. Calls, games and the sounds
// of the system are none of it.
const PLAYERS =
  /\/(Spotify|Music|Safari|Google Chrome|Chromium|Firefox|Microsoft Edge|Brave Browser|Opera|Arc|Dia|Vivaldi|VLC|TIDAL|Deezer|Amazon Music|Plexamp|Cider|YouTube Music)\.app\/|com\.apple\.WebKit\.GPU/i

/**
 * The programs that play sound, by number, from what `pmset -g assertions`
 * says; none while somebody talks: a call is nothing to dance to.
 */
export const playing = (text: string): number[] => {
  if (/webrtc/i.test(text)) return []
  const found: number[] = []
  let isSound = false
  for (const line of text.split('\n')) {
    const maker = /^\s*Created for PID:\s*(\d+)/.exec(line)
    if (maker !== null) {
      if (isSound) found.push(Number(maker[1]))
      continue
    }
    isSound = /^\s*pid \d+\(coreaudiod\)/.test(line)
    if (isSound && /microphone|input/i.test(line)) return []
  }

  return [...new Set(found)]
}

export const isPlayer = (paths: string): boolean => PLAYERS.test(paths)
