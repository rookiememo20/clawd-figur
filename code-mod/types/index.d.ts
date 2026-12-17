export type Mood =
  | 'idle'
  | 'asleep'
  | 'work'
  | 'cheer'
  | 'shock'
  | 'wave'
  | 'spent'
  | 'vacuum'

export type CostumeName = 'original' | 'mathe' | 'mechanik' | 'gogh' | 'code'

declare module 'claude-code' {
  interface PluginState {
    knolle: {
      mood: Mood
      costume: CostumeName
      isClosed: boolean
      isAsking: boolean
    }
  }
}
