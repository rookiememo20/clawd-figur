/** What cannot be taken back, or leaves this computer. */
export type Risk = 'delete' | 'discard' | 'force' | 'publish' | 'upload'

const START = String.raw`(?:^|[;&|({\n]|\b(?:sudo|xargs|then|do|else)\s)\s*(?:-\S+\s+)*`
const at = (command: string): RegExp => new RegExp(START + command)

const RISKS: readonly (readonly [Risk, readonly RegExp[]])[] = [
  ['force', [at(String.raw`git\s[^;&|\n]*\bpush\b[^;&|\n]*\s(?:-f\b|--force|\+\w)`)]],
  ['discard', [at(String.raw`git\s[^;&|\n]*\b(?:reset\s[^;&|\n]*--hard|checkout\s+(?:--\s|\.(?:\s|$))|restore\s+(?!--staged)|stash\s+(?:drop|clear)|branch\s+-D\b)`)]],
  ['delete', [at(String.raw`(?:rm|rmdir|unlink|shred|del|erase|rd|[Rr]emove-[Ii]tem)\s`), /\s-exec\s+rm\s/, /\bfind\s[^;|\n]*\s-delete\b/, at(String.raw`git\s[^;&|\n]*\bclean\s+-\w*f`)]],
  [
    'publish',
    [
      at(String.raw`(?:npm|pnpm|yarn|cargo)\s+publish\b`),
      at(String.raw`twine\s+upload\b`),
      at(String.raw`gh\s+(?:release|repo|gist)\s+create\b`),
      at(String.raw`docker\s+push\b`),
      at(String.raw`(?:netlify|firebase|vercel|wrangler)\s[^;&|\n]*(?:deploy|--prod)\b`),
    ],
  ],
  [
    'upload',
    [
      at(String.raw`git\s[^;&|\n]*\bpush\b`),
      at(String.raw`gh\s+pr\s+create\b`),
      at(String.raw`(?:scp|rsync)\s[^;&|\n]*\s[\w.@-]+:`),
      at(String.raw`curl\b(?![^;&|\n]*(?:localhost|127\.0\.0\.1))[^;&|\n]*\s(?:-T|-F|-d|--upload-file|--form|--data)`),
    ],
  ],
]

const text = (value: unknown): string => (typeof value === 'string' ? value : '')

/**
 * What a tool call would do for good, by its command or its name.
 * shortcut: a script that deletes, or a command inside quotes, is not seen; look into those if that is missed.
 */
export const riskOf = (call: { readonly tool: string } & Readonly<Record<string, unknown>>): Risk | undefined => {
  if (call.tool === 'Bash' || call.tool === 'PowerShell') {
    // What is only written or said there is not done.
    const line = text(call.command)
      .replace(/<<-?\s*(['"]?)(\w+)\1[\s\S]*?\n\s*\2(?=\s|$)/g, '')
      .replace(/"(?:\\.|[^"\\])*"|'[^']*'/g, 'x')

    return RISKS.find(([, all]) => all.some(one => one.test(line)))?.[0]
  }
  const name = /^mcp__.*__(.+)$/.exec(call.tool)?.[1] ?? ''
  if (/(^|_)(delete|trash)(_|$)/i.test(name)) return 'delete'

  return /(^|_)(send|publish|upload|forward)(_|$)/i.test(name) ? 'upload' : undefined
}

const WORDS: Record<Risk, readonly [string, string]> = {
  delete: ['Claude wants to delete something', 'Claude will etwas löschen'],
  discard: ['Claude wants to drop changes', 'Claude will Änderungen verwerfen'],
  force: ['Claude wants to overwrite it online', 'Claude will online überschreiben'],
  publish: ['Claude wants to publish something', 'Claude will etwas veröffentlichen'],
  upload: ['Claude wants to send something out', 'Claude will etwas hochladen'],
}
export const riskText = (risk: Risk, isGerman: boolean): string => WORDS[risk][isGerman ? 1 : 0]
