// What the page is doing, read from its controls, and from its text only by
// comparing it with the site's own notices. Nothing is kept or sent.
// claude.ai has no public interface for this: when the site changes its
// buttons, these patterns are the place to mend.
globalThis.clawdDetect = (() => {
  const STOP = /^(stop|stopp(en)?|anhalten)$|stop (response|generating|claude)|(antwort|generierung|claude) (stoppen|anhalten|abbrechen)/i
  const ALLOW = /^(always allow|allow|approve|(einmal |immer )?(erlauben|zulassen)|genehmigen)\b/i
  const ERROR = /error|went wrong|failed|couldn.t|could not|unable|fehler|schiefgelaufen|fehlgeschlagen|konnte nicht/i

  // The site's own notices, English and German, from their first word on.
  const LIMIT = /^you(.ve| have)? (hit|reached) (your (?!project|organi).{0,40}limit|a usage limit(?! recent))|^you(.re| are) out of (free|usage)|^your org(anization)? (is out of|has reached its spend)|^((usage|5-hour|24-hour|weekly|(org |organization |monthly )?(spend|usage)) )?limit reached(?!\. (this|you.re))|^out of (extra )?usage$|^du hast (dein|folgendes) (?!projekt).{0,40}limit(?! fast).{0,30} erreicht|^du hast bis .{0,40}keine kostenlosen|^(dein nutzungskontingent ist|kontingent) aufgebraucht|^das nutzungskontingent deiner|^deiner? organisation (hat (kein(e extra-| )nutzung|(ihr|das) ausgaben)|stehen keine nutz|ist das nutz)|^((nutzungs|ausgaben|(5|24)-stunden-|wöchentliches ))?limit erreicht(?!\. (dieses|du verwendest))/i
  const COMPACTING = /^(compacting( (our|the|this))?( (conversation|session|chat))?( so we can keep chatting)?|komprimiere|wir komprimieren unsere unterhaltung, damit wir weiterchatten können|(sitzung|chat|unterhaltung) wird komprimiert) ?(…|\.\.\.)$/i

  const isVisible = node => {
    const box = node.getBoundingClientRect()
    return box.width > 0 && box.height > 0 && getComputedStyle(node).visibility !== 'hidden'
  }

  const nameOf = button =>
    (button.getAttribute('aria-label') || button.textContent || '').trim()

  const buttons = () =>
    [...document.querySelectorAll('button, [role="button"]')].filter(
      one => !one.closest('nav, aside') && nameOf(one).length < 60,
    )

  const isStop = button => STOP.test(nameOf(button))

  const read = () => {
    const all = buttons()
    const isWaiting = all.some(one => ALLOW.test(nameOf(one)) && isVisible(one))
    const isWorking =
      document.querySelector('[data-is-streaming="true"]') !== null ||
      all.some(one => isStop(one) && isVisible(one))

    return isWaiting ? 'wave' : isWorking ? 'work' : 'idle'
  }

  const alerts = () =>
    [...document.querySelectorAll('[role="alert"]')].filter(
      one => isVisible(one) && ERROR.test(one.textContent.slice(0, 400)),
    )

  /** The message box: the rounded frame around the lowest wide text field. */
  const composer = () => {
    const fields = [
      ...document.querySelectorAll('[contenteditable="true"], textarea'),
    ].filter(one => isVisible(one) && one.getBoundingClientRect().width > 200)
    const field = fields.sort(
      (a, b) => b.getBoundingClientRect().bottom - a.getBoundingClientRect().bottom,
    )[0]
    if (field === undefined) return undefined
    let node = field
    for (let i = 0; i < 8 && node !== null && node !== document.body; i += 1) {
      if (parseFloat(getComputedStyle(node).borderTopLeftRadius) >= 8) return node
      node = node.parentElement
    }
    return field
  }

  /** Text of the page outside the message box and the sidebar. */
  const said = pattern => {
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT)
    const found = []
    while (walker.nextNode()) {
      const { data, parentElement } = walker.currentNode
      const text = data.trim()
      if (text.length > 250 || !pattern.test(text)) continue
      if (parentElement.closest('nav, aside, script, style, [contenteditable="true"]')) continue
      if (isVisible(parentElement)) found.push(parentElement)
    }
    return found
  }

  /** Limit notices count only at the message box: in a message they are talk. */
  const notices = () => {
    const box = composer()?.getBoundingClientRect()
    const isNear = one => {
      const { top, bottom } = one.getBoundingClientRect()
      const middle = (top + bottom) / 2
      return box === undefined || (middle > box.top - 170 && middle < box.bottom + 80)
    }

    return {
      isSpent: said(LIMIT).some(isNear),
      isCompacting: said(COMPACTING).length > 0,
    }
  }

  return { read, alerts, notices, composer, isStop }
})()
