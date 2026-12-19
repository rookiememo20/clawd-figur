import type { Mood } from '../types'

// What a tool call looks like on him; undefined leaves him at his laptop.
const TEST =
  /\b(pytest|jest|vitest|mocha|rspec|phpunit|ctest|unittest|playwright test)\b|\b(npm|pnpm|yarn|bun|cargo|go|swift|dotnet|make|mvn|gradle|deno|plugin)\s+(run\s+)?test\b|\btests?\.(sh|py|js|ts)\b/
const LOOK = /^\s*(cd\s+\S+\s*(&&|;)\s*)?(rg|grep|find|ls|cat|head|tail|tree|wc|sed -n|git (log|diff|show|status|grep))\b/
const REMOVE = /^\s*(cd\s+\S+\s*(&&|;)\s*)?(git\s+)?rm\b/
const WEB = /\b(curl|wget)\b/

/** A run of tests that failed, though a pipe behind it hid that. */
export const isFailed = (output: unknown): boolean =>
  /\b[1-9]\d* (tests? )?(fail|failed|failing|failures?)\b/i.test(text(output))

const text = (value: unknown): string => (typeof value === 'string' ? value : '')

export const activityOf = (
  call: { readonly tool: string } & Readonly<Record<string, unknown>>,
): Mood | undefined => {
  switch (call.tool) {
    case 'Read':
    case 'Grep':
    case 'Glob':
    case 'LS':
      return 'search'
    case 'WebSearch':
    case 'WebFetch':
      return 'surf'
    case 'Write':
    case 'NotebookEdit':
      return 'build'
    case 'Edit':
      // Taken away more than put in its place.
      return text(call.new_string).length < text(call.old_string).length * 0.6
        ? 'wreck'
        : 'build'
    case 'Bash': {
      const line = text(call.command)
      // One in the background says nothing yet about how it went.
      if (TEST.test(line)) {
        return call.run_in_background === true ? undefined : 'lab'
      }
      if (REMOVE.test(line)) return 'wreck'
      if (LOOK.test(line)) return 'search'

      return WEB.test(line) ? 'surf' : undefined
    }
    default:
      return /^mcp__.*(browser|chrome)/i.test(call.tool) ? 'surf' : undefined
  }
}
