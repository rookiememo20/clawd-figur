const shown = document.getElementById('shown')
const note = document.getElementById('note')

chrome.storage.local.get({ isShown: true }, saved => {
  shown.checked = saved.isShown
})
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
