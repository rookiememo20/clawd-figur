/** The last files Claude made in this session, the newest first. */
export const MOST_FILES = 5

const isWhole = (path: string): boolean => /^(\/|[A-Za-z]:[\\/])/.test(path)

/** What a tool made: a file it wrote, or those it hands to the person. */
export const madeBy = (
  call: { readonly tool: string } & Readonly<Record<string, unknown>>,
  cwd: string,
): string[] => {
  const all = call.tool === 'Write' ? [call.file_path] : call.tool === 'SendUserFile' && Array.isArray(call.files) ? call.files : []

  return all
    .filter((one): one is string => typeof one === 'string' && one !== '' && one.length <= 500)
    .map(one => (isWhole(one) || !isWhole(cwd) ? one : `${cwd}/${one}`))
    .filter(isWhole)
}

export const withFiles = (old: readonly string[], more: readonly string[]): string[] =>
  [...new Set([...[...more].reverse(), ...old])].slice(0, MOST_FILES)

/** The file a tool changed. */
export const changedBy = (call: { readonly tool: string } & Readonly<Record<string, unknown>>): string | undefined => {
  const path = { Write: call.file_path, Edit: call.file_path, NotebookEdit: call.notebook_path }[call.tool]

  return typeof path === 'string' ? path : undefined
}
