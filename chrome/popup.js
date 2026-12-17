// German in a German browser, English everywhere else.
const isGerman = chrome.i18n.getUILanguage().startsWith('de')
const local = (english, german) => (isGerman ? german : english)
const TITLES = { mathe: 'Math', mechanik: 'Mechanic' }

if (isGerman) {
  document.documentElement.lang = 'de'
  for (const one of document.querySelectorAll('[data-de]')) one.textContent = one.dataset.de
}

const shown = document.getElementById('shown')
const note = document.getElementById('note')

const costume = document.getElementById('costume')

for (const [name, { title }] of Object.entries(globalThis.clawdCostumes.COSTUMES)) {
  costume.add(new Option(local(TITLES[name] ?? title, title), name))
}
chrome.storage.local.get({ isShown: true, costume: 'original' }, saved => {
  shown.checked = saved.isShown
  costume.value = saved.costume
})
costume.addEventListener('change', () =>
  chrome.storage.local.set({ costume: costume.value }),
)
shown.addEventListener('change', () =>
  chrome.storage.local.set({ isShown: shown.checked }),
)

for (const button of document.querySelectorAll('[data-pose]')) {
  button.addEventListener('click', async () => {
    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true })
    try {
      await chrome.tabs.sendMessage(tab.id, { pose: button.dataset.pose })
      note.textContent = ''
    } catch {
      note.textContent = local(
        'Open claude.ai and reload the page once.',
        'Öffne claude.ai und lade die Seite einmal neu.',
      )
    }
  })
}

// Asks GitHub, and only on a click: nothing goes out unless the person asks.
const LIST = 'https://raw.githubusercontent.com/rookiememo20/clawd-figur/main/downloads/version.json'
const PAGE =
  'https://github.com/rookiememo20/clawd-figur' +
  local('#download', '/blob/main/README.de.md#herunterladen')

const isNewer = (one, other) => one.localeCompare(other, 'en', { numeric: true }) > 0

document.getElementById('update').addEventListener('click', async () => {
  const mine = chrome.runtime.getManifest().version
  let text = local('I could not check. ', 'Ich konnte nicht nachsehen. ')
  try {
    const answer = await fetch(LIST, { cache: 'no-store' })
    const newest = (await answer.json()).chrome.version
    if (!isNewer(newest, mine)) {
      note.textContent = local(
        `You already have the latest version (${mine}).`,
        `Du hast schon die neueste Version (${mine}).`,
      )
      return
    }
    text = local(
      `Version ${newest} is here, you have ${mine}. `,
      `Version ${newest} ist da, du hast ${mine}. `,
    )
  } catch {
    // Offline, or the list is not there: the page itself still helps.
  }
  const link = Object.assign(document.createElement('a'), {
    href: PAGE,
    target: '_blank',
    textContent: local('View on GitHub', 'Auf GitHub ansehen'),
  })
  note.replaceChildren(text, link)
})
