export type Mood =
  | 'idle'
  | 'asleep'
  | 'work'
  | 'cheer'
  | 'shock'
  | 'wave'
  | 'spent'
  | 'vacuum'
  | 'search'
  | 'surf'
  | 'build'
  | 'wreck'
  | 'lab'
  | 'glow'
  | 'puff'
  | 'yoyo'
  | 'fish'
  | 'levelup'
  | 'dance'
  | 'study'

export type CostumeName = 'original' | 'mathe' | 'mechanik' | 'gogh' | 'code' | 'boxer' | 'weihnachten' | 'silvester' | 'pirat' | 'astronaut' | 'detektiv' | 'flummi' | 'turboflummi' | 'komet' | 'raeuber' | 'amor' | 'hase' | 'schatten' | 'schleife' | 'nachteule' | 'gecko' | 'einauge' | 'koch' | 'gaertner' | 'drache' | 'ritter' | 'biene' | 'roboter' | 'zauberer' | 'feuerwehr' | 'kaktus' | 'alien' | 'taucher' | 'eis' | 'hai' | 'kuerbis' | 'geist' | 'pinguin' | Paint

/** Costumes that change only his own colour. */
export type Paint =
  | 'blue'
  | 'green'
  | 'pink'
  | 'purple'
  | 'teal'
  | 'gold'
  | 'diamond'

/** What is in his present of the day. */
export type Accessory =
  | 'party hat'
  | 'sunglasses'
  | 'scarf'
  | 'bow'
  | 'moustache'
  | 'flower'
  | 'propeller cap'
  | 'monocle'

export type Season = 'winter' | 'spring' | 'summer' | 'autumn'

/** What stands on the ground beside him. */
export type Thing = 'gift' | 'pet' | 'pumpkin'

/** What is left of the plan's limit, in percent, and of which: 5H or WEEK. */
export type Battery = { used: number; label: string }

/** What the time of day, his streak and his level add to him. */
export type Extras = {
  part: 'morning' | 'day' | 'night'
  hasFlame: boolean
  hasCrown: boolean
  level: number
  // 1 an egg, 2 a chick, 3 a bird; 0 none yet.
  pet: number
  hasGift: boolean
  // Music plays on this computer.
  hasMusic: boolean
  hasPumpkin: boolean
  accessory: Accessory | 'none'
  // Hat, present, crown and nightcap are off.
  isBare: boolean
  season: Season | 'none'
  // Left of the focus time, 0 outside it.
  minutes: number
  battery: Battery | null
  isBatteryUp: boolean
  // Counted up to have him eat, and to start a game.
  treats: number
  games: number
  // By now he can be stroked and fed, and gets dizzy from a fall.
  canPlay: boolean
  canFall: boolean
}

/** A helper agent's small Clawd: what he does, and his place in the row. */
export type Helper = { id: string; mood: 'work' | 'cheer' | 'shock'; slot: number }

declare module 'claude-code' {
  interface PluginState {
    knolle: {
      mood: Mood
      costume: CostumeName
      isClosed: boolean
      isAsking: boolean
      isAway: boolean
      isTaken: boolean
      isOut: boolean
      extras: Extras
      bubble: string
      focusEnds: number
      helpers: Helper[]
    }
  }
}
