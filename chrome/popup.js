const shown = document.getElementById('shown')
const note = document.getElementById('note')

const costume = document.getElementById('costume')

for (const [name, { title }] of Object.entries(globalThis.clawdCostumes.COSTUMES)) {
  costume.add(new Option(title, name))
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
      note.textContent = 'Öffne claude.ai und lade die Seite einmal neu.'
    }
  })
}
