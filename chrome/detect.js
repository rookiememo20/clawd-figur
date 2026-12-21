// What the page is doing, read from its controls, and from its text only by
// comparing it with the site's own notices. Nothing is kept or sent.
// claude.ai has no public interface for this: when the site changes its
// buttons, these patterns are the place to mend.
globalThis.clawdDetect = (() => {
  // One pattern of several. The first line is English and German; the others are French, Spanish,
  // Portuguese, Italian, Japanese, Korean, Indonesian and Hindi, from the site's own texts.
  const any = parts => new RegExp(parts.map(one => one.source).join('|'), 'i')

  const STOP = any([
    /^(stop|stopp(en)?|anhalten)$|stop (response|generating|claude)|(antwort|generierung|claude) (stoppen|anhalten|abbrechen)/,
    /^(arrêter|detener|parar|ferma|interrompi|停止|중지|hentikan|berhenti|रोकें)$/,
    /^arrêter\sla\sréponse/,
    /^detener\srespuesta/,
    /^interromper\sresposta/,
    /^interrompi\s(la\s)?risposta/,
    /応答を停止$/,
    /응답\s중[단지]$/,
    /^hentikan\srespons/,
    /^जवाब\sको\sरोकें$/,
  ])
  const ALLOW = any([
    /^(always allow|allow|approve|(einmal |immer )?(erlauben|zulassen)|genehmigen)\b/,
    /^((toujours\s|tout\s)?autoriser|approuver|(sempre\s)?permitir|aprobar|aprovar|consenti|approva|(selalu\s)?izinkan|setujui)\b/,
    /^((このチャットで|すべて|一度だけ|今回のみ|常に)?許可|すべてのタスクに許可する|(リクエストを|計画を)?承認|((모두|항상|한\s번만?|모든\s작업에|이\s채팅)\s)?허용|((계획|요청)\s)?승인|((सभी\sको|एक\sबार|हमेशा|इस\sचैट\sके\sलिए|सभी\sटास्क\sके\sलिए)\s)?अनुमति\sदें|((अनुरोध|योजना)\s)?स्वीकार\sकरें|स्वीकृत\sकरें|मंज़ूरी\sदें)(\s?[⌘⌃⌥⇧⏎↵].*)?$/,
  ])
  const ERROR = any([
    /error|went wrong|failed|couldn.t|could not|unable|fehler|schiefgelaufen|fehlgeschlagen|konnte nicht/,
    /erreur|échec|échoué|impossible|n.a\spas\spu/,
    /no\sse\spudo|no\sse\sha\spodido|falló|\berro\b|falha|não\sfoi\spossível/,
    /errore|impossibile|non\sriuscit/,
    /エラー|失敗|できません/,
    /오류|실패|못했습니다|수\s없습니다/,
    /kesalahan|gagal|tidak\sdapat/,
    /गड़बड़ी|त्रुटि|विफल|नहीं/,
  ])

  // The site's own notices, from their first word on.
  const LIMIT = any([
    /^you(.ve| have)? (hit|reached) (your (?!project|organi).{0,40}limit|a usage limit(?! recent))|^you(.re| are) out of (free|usage)|^your org(anization)? (is out of|has reached its spend)|^((usage|5-hour|24-hour|weekly|(org |organization |monthly )?(spend|usage)) )?limit reached(?!\. (this|you.re))|^out of (extra )?usage$|^du hast (dein|folgendes) (?!projekt).{0,40}limit(?! fast).{0,30} erreicht|^du hast bis .{0,40}keine kostenlosen|^(dein nutzungskontingent ist|kontingent) aufgebraucht|^das nutzungskontingent deiner|^deiner? organisation (hat (kein(e extra-| )nutzung|(ihr|das) ausgaben)|stehen keine nutz|ist das nutz)|^((nutzungs|ausgaben|(5|24)-stunden-|wöchentliches ))?limit erreicht(?!\. (dieses|du verwendest))/,
    /^limite\s(d.utilisation\s(de\sl.organisation\s)?|de\sdépenses\s(de\sl.organisation\s|mensuelle\s)?|hebdomadaire\s|(de|sur)\s(5|24)\sheures\s)?atteinte(?!\sà)/,
    /^vous\savez\satteint\s(votre\slimite\s(d.utilisation|de\sdépenses|de\smessages|hebdomadaire|sur\s5)|une\slimite\sd.utilisation)/,
    /^vous\sn.avez\splus\sde\smessages\sgratuits/,
    /^votre\sorganisation\s(a\satteint\ssa\slimite\sde\sdépenses|a\sépuisé\sson\squota|n.a\splus\s(de\scrédits|d.utilisation))/,
    /^utilisation\s(supplémentaire\s)?épuisée/,
    /^(has\salcanzado|alcanzaste)\s(tu|el|un)\slímite\s(de\s(uso|gasto|mensajes|5\shoras)|semanal)/,
    /^límite\s(de\suso\s(de\sla\sorganización\s)?|de\sgastos?\s(de\sla\sorganización\s|mensual\s)?|semanal\s|de\s(5|24)\shoras\s)?alcanzado/,
    /^se\s(ha\salcanzado|alcanzó)\sel\slímite\sde\suso/,
    /^no\ste\squedan?\s(uso\sdisponible|mensajes\sgrat)/,
    /^(te\shas\squedado|se\sha\squedado|te\squedaste)\ssin\smensajes/,
    /^tu\sorganización\s(ha\sagotado|agotó|(ha\salcanzado|alcanzó)\s(el|su)\slímite\sde\s(uso|gasto)|(se\sha\squedado|se\squedó)\ssin\s(uso|créditos))/,
    /^uso\s(adicional\s)?agotado/,
    /^limite\s(de\suso\s(da\sorganização\s)?|(mensal\s)?de\sgastos\s(da\sorganização\s)?|semanal\s|de\s(5|24)\shoras\s)?atingido/,
    /^você\satingiu\s(seu|o|um)\slimite\s(de\s(uso|gastos|mensagens|5\shoras)|semanal|mensal)/,
    /^você\s(está\ssem|não\stem\smais)\smensagens/,
    /^seu\suso\sdisponível\sacabou/,
    /^suas\smensagens\sgratuitas\sacabaram/,
    /^sua\sorganização\s(atingiu\so\slimite\sde\s(uso|gastos)|(está|ficou)\ssem\s(créditos|uso)|não\stem\smais\suso)/,
    /^uso\s(extra\s)?esgotado/,
    /^hai\sraggiunto\s(il\s(tuo\s)?|un\s)limite\s(di\s(utilizzo|spesa|messaggi|5\sore)|settimanale|per\si\smessaggi)/,
    /^limite\s(di\sutilizzo\s(dell.organizzazione\s)?|di\sspesa\s(dell.organizzazione\s|mensile\s)?|settimanale\s|(di|delle)\s(5|24)\sore\s)?raggiunto/,
    /^hai\sesaurito\s(i\smessaggi|l.utilizzo)/,
    /^non\shai\spiù\smessaggi/,
    /^la\stua\sorganizzazione\sha\s(esaurito|raggiunto\sil\slimite\sdi\s(spesa|utilizzo))/,
    /^utilizzo\s(extra\s)?esaurito/,
    /^(claude\s?の?\s?)?((5|24)\s?時間の|週間の?|週次|月間の?)?(使用量の|使用|利用|支出|メッセージの?|無料メッセージの)?(上限|制限)に達し(まし|たため|て)/,
    /^組織(の使用量が|が今月の支出)上限に達し/,
    /^利用量超過/,
    /^組織の使用クレジット(がなくなり|を使い切り)/,
    /^使用量が残っていない/,
    /^(claude\s)?((5|24)시간\s|주간\s(claude\s)?|월(간|별)?\s)?(메시지\s|사용량?\s|지출\s)?(한도|제한)에?\s도달(했|함|\s?·|$)/,
    /^사용량(을\s모두\s소진|\s초과)/,
    /^조직의\s(추가\s)?사용(량|\s크레딧)(이|을)\s(모두\s)?소진/,
    /^무료\s메시지를\s모두/,
    /^anda\s(telah\s)?mencapai\sbatas\s(5\sjam|mingguan|pengeluaran|penggunaan|pesan)/,
    /^batas\s(5\sjam\s|24\sjam\s|mingguan\s|pengeluaran\s(bulanan\s)?|penggunaan\s)?tercapai/,
    /^(kuota|pesan\sgratis|kredit\spenggunaan|penggunaan\stambahan|batas\spenggunaan)\s.{0,45}habis/,
    /^kuota\shabis/,
    /^organisasi\sanda\s(telah\s)?(kehabisan|mencapai\sbatas\s(penggunaan|pengeluaran))/,
    /^anda\s(telah\s)?kehabisan\spesan/,
    /^(आप\sअपनी\s|आपकी\s)?((5|24)[\s-]घंटे\sकी\s|साप्ताहिक\s(claude\s)?|मासिक\s)?(मैसेज\s|संदेश\s|उपयोग\s(की\s)?|इस्तेमाल\sकी\s|खर्च\s)?सीमा\s(पूरी\sहो\sगई|तक\sपहु[ँं]च\sगए|पहु[ँं]च\sगई|समाप्त\sहो\sगई)/,
    /^उपयोग\sसमाप्त/,
    /^आपके\sसंगठन\s.{0,8}(उपयोग|उपलब्ध)\s.{0,20}(खत्म|समाप्त)\sहो/,
  ])
  const COMPACTING = any([
    /^(compacting( (our|the|this))?( (conversation|session|chat))?( so we can keep chatting)?|komprimiere|wir komprimieren unsere unterhaltung, damit wir weiterchatten können|(sitzung|chat|unterhaltung) wird komprimiert) ?(…|\.\.\.)$/,
    /^(compactage(\sde\sla\ssession)?|compression\sde\snotre\sconversation\sen\scours\s.{1,60}|compactando(\s(la\s)?sesión|\ssessão|\s(nuestra|nossa)\s.{1,60})?|compattazione(\sin\scorso|\ssessione|\sdella\sconversazione\s.{1,60})?|(セッションを)?圧縮中|会話を圧縮して.{1,40}|(세션\s)?압축\s중|대화를\s계속하기\s위해\s압축하고\s있습니다|memadatkan(\ssesi|\spercakapan\s.{1,60})?|(सेशन\s)?संक्षिप्त\sकिया\sजा\sरहा\sहै|हम\sअपनी\sबातचीत\sको\sसंक्षिप्त\s.{1,60})\s?(…|\.\.\.)$/,
  ])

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
