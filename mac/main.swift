import AppKit
import ServiceManagement

let claudeId = "com.anthropic.claudefordesktop"
let pixel: CGFloat = 4
let costumeKey = "costume"
let size = NSSize(width: CGFloat(Scene.width) * pixel, height: CGFloat(Scene.height) * pixel)

/// A line over the figure, shown only while something keeps him from seeing.
final class HintView: NSTextField {
  static func make() -> HintView {
    let one = HintView(labelWithString: "")
    one.font = .systemFont(ofSize: 11, weight: .medium)
    one.textColor = .white
    one.alignment = .center
    one.wantsLayer = true
    one.layer?.backgroundColor = NSColor(white: 0.1, alpha: 0.9).cgColor
    one.layer?.cornerRadius = 5
    one.maximumNumberOfLines = 1
    return one
  }
}

final class Delegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  private let view = FigureView(frame: NSRect(origin: .zero, size: size))
  private let eyes = DispatchQueue(label: "look", qos: .utility)
  private let looker = Looker()
  private let hint = HintView.make()
  private let room = NSSize(width: 230, height: size.height + 20)
  private var blindSince: Double?
  private var panel: NSPanel!
  private var item: NSStatusItem!
  private var timer: Timer?
  private var brain = Brain(now: Date().timeIntervalSince1970)
  private var isLooking = false
  private var isHidden = false
  private var sight: Sight?
  private var place = Place()
  /// From the window's top left to the message box's top right corner.
  private var offset: (window: CGSize, corner: CGPoint)?
  private var tick = 0

  func applicationDidFinishLaunching(_ note: Notification) {
    panel = NSPanel(
      contentRect: NSRect(origin: .zero, size: room),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.ignoresMouseEvents = true
    panel.hidesOnDeactivate = false
    panel.level = .floating
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    let all = NSView(frame: NSRect(origin: .zero, size: room))
    view.setFrameOrigin(NSPoint(x: room.width - size.width, y: 0))
    all.addSubview(view)
    all.addSubview(hint)
    panel.contentView = all

    view.costume = Costume.named(UserDefaults.standard.string(forKey: costumeKey))

    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.title = "▞▚"
    item.button?.toolTip = "Clawd-Figur"
    item.menu = NSMenu()
    item.menu?.delegate = self

    let timer = Timer(timeInterval: 0.15, repeats: true) { [weak self] _ in self?.step() }
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer

    if !Looker.isTrusted { Looker.askForTrust() }
  }

  private func step() {
    tick += 1
    if tick % 7 == 1 { item.button?.title = Looker.isTrusted ? "▞▚" : "▞▚ !" }
    let now = Date().timeIntervalSince1970
    guard !isHidden, let app = NSWorkspace.shared.frontmostApplication,
      app.bundleIdentifier == claudeId, let window = window(of: app.processIdentifier)
    else { return panel.orderOut(nil) }

    if tick % 5 == 0 { look(app.processIdentifier, window) }
    guard place.isChat(at: now) else { return panel.orderOut(nil) }

    move(over: window)
    tell(now)
    brain.canSee = sight != nil
    view.mood = brain.mood(at: now)
    view.tick = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : tick
    view.needsDisplay = true
    panel.orderFrontRegardless()
  }

  private func tell(_ now: Double) {
    var text = ""
    if sight?.corner == nil {
      // Pages change; only a lasting miss is worth a word.
      blindSince = blindSince ?? now
      if now - blindSince! > 8 { text = local("I cannot find the message box", "Ich finde das Eingabefeld nicht") }
    } else {
      blindSince = nil
    }
    hint.isHidden = text.isEmpty
    guard hint.stringValue != text else { return }
    hint.stringValue = text
    hint.sizeToFit()
    let width = hint.frame.width + 12
    hint.frame = NSRect(x: room.width - width, y: size.height * 0.65 + 6, width: width, height: 17)
  }

  private func look(_ pid: pid_t, _ window: CGRect) {
    guard !isLooking else { return }
    isLooking = true
    eyes.async { [weak self] in
      guard let self else { return }
      let found = self.looker.look(pid: pid)
      DispatchQueue.main.async {
        self.isLooking = false
        self.sight = found
        self.place.see(found?.page, at: Date().timeIntervalSince1970)
        guard let found else { return }
        self.brain.see(found, at: Date().timeIntervalSince1970)
        self.offset = found.corner.map {
          (window.size, CGPoint(x: $0.x - window.minX, y: $0.y - window.minY))
        }
      }
    }
  }

  /// The frontmost real window; its place needs no permission.
  private func window(of pid: pid_t) -> CGRect? {
    let list =
      CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
      as? [[String: Any]] ?? []
    for one in list where one[kCGWindowOwnerPID as String] as? pid_t == pid {
      guard one[kCGWindowLayer as String] as? Int == 0,
        let bounds = one[kCGWindowBounds as String] as? NSDictionary,
        let rect = CGRect(dictionaryRepresentation: bounds), rect.width > 400, rect.height > 300
      else { continue }
      return rect
    }
    return nil
  }

  private func move(over window: CGRect) {
    var corner: CGPoint
    if let offset, offset.window == window.size {
      corner = offset.corner
    } else {
      // Not seen: the box is 768 points wide at most, centered beside the sidebar.
      let sidebar: CGFloat = window.width > 900 ? 287 : 0
      let middle = sidebar + (window.width - sidebar) / 2
      corner = CGPoint(x: min(middle + 384, window.width - 16), y: window.height - 84)
    }
    corner.x += window.minX - 12
    corner.y += window.minY
    let top = NSScreen.screens.first?.frame.height ?? 0
    panel.setFrameOrigin(NSPoint(x: (corner.x - room.width).rounded(), y: (top - corner.y).rounded()))
  }

  // MARK: menu

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    add(menu, local("Show figure", "Figur zeigen"), #selector(toggle)).state = isHidden ? .off : .on
    if Looker.isTrusted { add(menu, local("Show all poses", "Alle Posen zeigen"), #selector(demo)) }
    let costumes = NSMenu()
    for one in Costume.all {
      let row = add(costumes, title(of: one), #selector(wear))
      row.representedObject = one.id
      row.state = one.id == view.costume.id ? .on : .off
    }
    menu.addItem(withTitle: local("Costume", "Kostüm"), action: nil, keyEquivalent: "").submenu = costumes
    menu.addItem(.separator())
    if Looker.isTrusted {
      menu.addItem(withTitle: local("Reactions are on", "Reaktionen sind an"), action: nil, keyEquivalent: "")
      menu.addItem(withTitle: report(), action: nil, keyEquivalent: "")
      let names = sight?.nearby.joined(separator: ", ") ?? ""
      menu.addItem(
        withTitle: local("Buttons there: \(names.prefix(120))", "Knöpfe dort: \(names.prefix(120))"), action: nil, keyEquivalent: "")
    } else {
      add(menu, local("Permission missing: open Accessibility …", "Freigabe fehlt: Bedienungshilfen öffnen …"), #selector(trust))
    }
    add(menu, local("Start at login", "Beim Anmelden starten"), #selector(login)).state =
      SMAppService.mainApp.status == .enabled ? .on : .off
    menu.addItem(.separator())
    add(menu, local("Check for updates", "Nach Update suchen"), #selector(update))
    add(menu, local("Quit", "Beenden"), #selector(quit))
  }

  @discardableResult
  private func add(_ menu: NSMenu, _ title: String, _ action: Selector) -> NSMenuItem {
    let one = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
    one.target = self
    return one
  }

  private func title(of one: Costume) -> String {
    switch one.id {
    case "mathe": return local("Math", one.title)
    case "mechanik": return local("Mechanic", one.title)
    default: return one.title
    }
  }

  /// Only the first part of the address: the rest names the conversation.
  private func report() -> String {
    let page = sight?.page?.split(separator: "/").first.map(String.init) ?? "?"
    let box = sight?.corner == nil ? local("no", "nein") : local("yes", "ja")
    return local("Page: \(page) · Message box found: \(box)", "Seite: \(page) · Eingabefeld erkannt: \(box)")
  }

  @objc private func toggle() { isHidden.toggle() }
  @objc private func wear(_ from: NSMenuItem) {
    view.costume = Costume.named(from.representedObject as? String)
    isHidden = false
    UserDefaults.standard.set(view.costume.id, forKey: costumeKey)
  }
  @objc private func demo() {
    isHidden = false
    brain.pose(Mood.allCases)
  }
  /// Asks GitHub, and only now: nothing goes out unless the person asks for it.
  @objc private func update() {
    Update.find { found in
      let mine = Update.mine
      let alert = NSAlert()
      if let found, Update.isNewer(found, than: mine) {
        alert.messageText = local("Clawd \(found) is here", "Clawd \(found) ist da")
        alert.informativeText =
          local("You have \(mine). After replacing the app, allow Clawd again under Accessibility.", "Du hast \(mine). Nach dem Austauschen musst du Clawd in den Bedienungshilfen neu freigeben.")
      } else if found != nil {
        alert.messageText = local("You already have the latest version", "Du hast schon die neueste Version")
        alert.informativeText = "Version \(mine)"
      } else {
        alert.messageText = local("I could not check", "Ich konnte nicht nachsehen")
        alert.informativeText = local("Check your internet connection or have a look on GitHub.", "Prüfe deine Internetverbindung oder sieh auf GitHub nach.")
      }
      let isCurrent = found.map { !Update.isNewer($0, than: mine) } ?? false
      if !isCurrent { alert.addButton(withTitle: local("View on GitHub", "Auf GitHub ansehen")) }
      alert.addButton(withTitle: isCurrent ? "OK" : local("Later", "Später"))
      NSApp.activate(ignoringOtherApps: true)
      if alert.runModal() == .alertFirstButtonReturn && !isCurrent { NSWorkspace.shared.open(Update.page) }
    }
  }
  @objc private func trust() { Looker.askForTrust() }
  @objc private func login() {
    let service = SMAppService.mainApp
    do {
      if service.status == .enabled { try service.unregister() } else { try service.register() }
    } catch {
      NSAlert(error: error).runModal()
    }
  }
  @objc private func quit() { NSApp.terminate(nil) }
}

if CommandLine.arguments.contains("--selftest") {
  selfTest()
  exit(0)
}
if let at = CommandLine.arguments.firstIndex(of: "--snapshot") {
  snapshot(to: CommandLine.arguments[at + 1])
  exit(0)
}

if CommandLine.arguments.contains("--looktest") { lookTest() }

let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
