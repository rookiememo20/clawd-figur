import AppKit
import WebKit

/// Reads a page of our own the way the Claude window is read. Looking at one's
/// own process needs no permission.
func lookTest() -> Never {
  let app = NSApplication.shared
  app.setActivationPolicy(.accessory)
  let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 900, height: 600), styleMask: [.titled],
    backing: .buffered, defer: false)
  let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 900, height: 600))
  window.contentView = web
  window.alphaValue = 0.01
  window.ignoresMouseEvents = true
  web.loadHTMLString(
    """
    <body style="margin:0"><nav><button>Stoppuhr Chat</button></nav>
    <p>Du hast dein Nutzungslimit erreicht. Das schreibt nur jemand im Chat.</p>
    <div id=ask></div><div id=err></div><div id=box style="position:absolute;left:100px;top:450px"></div>
    <div style="position:absolute;left:100px;top:500px;width:700px;height:40px;display:flex">
    <div contenteditable=true role=textbox aria-multiline=true style="width:600px">Antworten</div>
    <button aria-label="Aufnahme starten">o</button><button id=b aria-label="Antwort stoppen">x</button></div>
    """, baseURL: URL(string: "https://claude.ai/chat/abc"))
  window.orderFrontRegardless()
  window.makeKey()

  let looker = Looker()
  let pid = ProcessInfo.processInfo.processIdentifier
  func report(_ what: String, _ then: @escaping () -> Void) {
    DispatchQueue.global().asyncAfter(deadline: .now() + 1.5) {
      let start = Date()
      let seen = looker.look(pid: pid, isOwn: true)
      print(what, seen.map { "\($0)" } ?? "nil", "Fenster", window.frame, Int(Date().timeIntervalSince(start) * 1000), "ms")
      DispatchQueue.main.async(execute: then)
    }
  }
  // Notices are read at every third look only.
  func later(_ what: String, _ then: @escaping () -> Void) {
    report("(...)") { report("(...)") { report(what, then) } }
  }
  report("(wach werden)") { report("arbeitet:") {
    web.evaluateJavaScript("b.setAttribute('aria-label','Nachricht senden');ask.innerHTML='<button>Einmal erlauben</button>'") { _, _ in
      report("fragt:") {
        web.evaluateJavaScript("ask.innerHTML='';err.innerHTML='<div role=alert>Ein Fehler ist aufgetreten</div>'") { _, _ in
          report("Fehler:") {
            web.evaluateJavaScript("err.innerHTML='<p>Wir komprimieren unsere Unterhaltung, damit wir weiterchatten können ...</p>'") { _, _ in
              later("saugt:") {
                web.evaluateJavaScript("err.innerHTML='';box.innerHTML='<span>Du hast dein 5-Stunden-Limit erreicht. Es wird um 18:00 zurückgesetzt.</span>'") { _, _ in
                  later("erschöpft:") { exit(0) }
                }
              }
            }
          }
        }
      }
    }
  }
  }
  app.run()
  exit(1)
}
