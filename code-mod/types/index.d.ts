export type Mood =
  | 'idle'
  | 'asleep'
  | 'work'
  | 'cheer'
  | 'shock'
  | 'wave'
  | 'spent'
  | 'vacuum'

declare module 'claude-code' {
  interface PluginState {
    knolle: { mood: Mood; isClosed: boolean; isAsking: boolean }
  }
}
