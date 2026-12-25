const MOST = 160

const text = (value: unknown): string => (typeof value === 'string' ? value : '')

/** How a text begins, in one line and without its markup. */
export const previewOf = (all: string): string => {
  const line = all
    .replace(/```[\s\S]*?(```|$)/g, ' ')
    .replace(/\[([^\]]*)\]\([^)]*\)/g, '$1')
    .replace(/^\s*(#{1,6}|[-*>]|\d+\.)\s+/gm, '')
    .replace(/[*`|]|__/g, '')
    .replace(/\s+/g, ' ')
    .trim()

  return line.length <= MOST ? line : `${line.slice(0, MOST - 1).trimEnd()}…`
}

/** What a tool call would ask the person: its question, else what it is for. */
export const questionOf = (
  call: { readonly tool: string } & Readonly<Record<string, unknown>>,
): string => {
  const [first] = Array.isArray(call.questions) ? (call.questions as { question?: unknown }[]) : []
  const file = text(call.file_path).split(/[\\/]/).pop()

  return previewOf(text(first?.question) || text(call.description) || (file ? `${call.tool}: ${file}` : ''))
}
