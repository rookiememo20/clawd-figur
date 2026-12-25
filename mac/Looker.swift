import AppKit
import ApplicationServices

/// Reads the names and places of controls in the Claude window through macOS
/// accessibility, and compares its text with the app's own notices. Keeps
/// nothing and sends nothing.
final class Looker {
  private var area: AXUIElement?
  /// Where the field of the last look was, for a glance between two looks.
  /// Nil where only the long way finds it.
  private var lastField: CGRect?
  private var pid: pid_t = 0
  private var looks = 0
  private var noticesFor: String?
  private var notices = (isSpent: false, isCompacting: false, used: Int?.none, isAway: false)

  static var isTrusted: Bool { AXIsProcessTrusted() }

  static func askForTrust() {
    let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
  }

  /// Behind another window the page last in front counts, whatever the app says of its windows.
  func look(pid: pid_t, isOwn: Bool = false, isBehind: Bool = false) -> Sight? {
    guard isOwn || Looker.isTrusted else { return nil }
    if pid != self.pid {
      self.pid = pid
      area = nil
    }
    let app = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(app, 1)
    // An Electron app describes its page only once it is asked to.
    AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)

    // Chat and Code can be pages of their own, so look again now and then.
    looks += 1
    if area == nil || (looks % 4 == 0 && !isBehind) || frame(area!) == nil { area = findArea(app) }
    guard let area else { return Sight() }

    var sight = Sight()
    if let url: URL = value(area, kAXURLAttribute) {
      sight.page = url.path.isEmpty ? "/" : url.path
      if Bookmark.link(sight.page) != nil { sight.title = value(area, kAXTitleAttribute) ?? "" }
    }

    var texts = search(area, "AXTextFieldSearchKey", 20)
    var buttons = search(area, "AXButtonSearchKey", 400)
    let isQuick = !texts.isEmpty
    if texts.isEmpty || buttons.isEmpty {
      let all = walk(area, 3000)
      texts = all.filter { ["AXTextArea", "AXTextField"].contains(value($0, kAXRoleAttribute) ?? "") }
      buttons = all.filter { value($0, kAXRoleAttribute) == "AXButton" }
    }
    // A preview inside the chat's page brings fields of its own.
    texts = texts.filter { !isForeign($0, in: area) }
    let shown = buttons.compactMap { one -> (AXUIElement, Composer.Button)? in
      guard let box = frame(one), box.width > 0, box.height > 0 else { return nil }
      return (one, (name(one), box))
    }
    let seen = shown.map(\.1)
    if let ring = seen.first(where: { Words.used($0.name) != nil })?.name {
      (sight.used, sight.limit) = (Words.used(ring), Words.limit(ring))
    }
    let composer = Composer.find(texts.compactMap(frame), seen)
    lastField = isQuick ? composer?.field : nil
    // Chats in the sidebar can be named like these buttons.
    let near = seen.filter { composer?.isInColumn($0.frame) ?? true }
    sight.isWorking = near.contains { Words.isStop($0.name) }
    sight.isAsking = near.contains { $0.name.count < 60 && Words.isAllow($0.name) }
    let field = composer?.field
    if let composer {
      sight.nearby = composer.buttons.map(\.name).filter { !$0.isEmpty }
      if sight.nearby.contains(where: Words.isStopNearby) { sight.isWorking = true }
      // Under a mod's bar he would stand in it: he stands on it.
      let card = texts.first { frame($0) == composer.field }.flatMap { composer.card(around($0, 12)) }
      let ground = card.map { card in
        Composer.top(card, shown.filter { $0.1.frame.maxY < card.minY && $0.1.frame.maxY > card.minY - 200 }.flatMap { around($0.0, 5) })
      }
      sight.corner = CGPoint(x: composer.right + 10, y: ground.map { $0.minY + 2 } ?? composer.field.minY - 10)
      sight.side = composer.side
      sight.boxLeft = composer.field.minX - 10
      if let page = frame(area) { sight.low = Composer.low(seen.map(\.frame), on: page.maxY, beside: composer) }
    }

    sight.hasError = search(area, "AXLiveRegionSearchKey", 20).contains {
      value($0, kAXSubroleAttribute) == "AXApplicationAlert" && Words.isError(text($0, 5))
    }
    // What was read on another page says nothing about this one.
    if looks % 3 == 1 || sight.page != noticesFor { notices = readNotices(area, field) }
    noticesFor = sight.page
    sight.isSpent = notices.isSpent
    sight.isCompacting = notices.isCompacting
    sight.used = sight.used ?? notices.used
    sight.isAway = notices.isAway || near.contains { one in Words.isAway(one.name) && field.map { Composer.isUnder(one.frame, $0) } == true }

    return sight
  }

  /// In a page within this one that is no chat. By what holds it, not by place: the chat scrolls such pages under its box.
  private func isForeign(_ element: AXUIElement, in area: AXUIElement) -> Bool {
    var one = element
    for _ in 0..<80 {
      guard let above: AXUIElement = value(one, kAXParentAttribute), !CFEqual(above, area) else { return false }
      if value(above, kAXRoleAttribute) == "AXWebArea" {
        return !WebPage(url: value(above, kAXURLAttribute), frame: .zero).isChat
      }
      one = above
    }
    return false
  }

  /// The places of what holds it, from the inside out.
  private func around(_ element: AXUIElement, _ steps: Int) -> [CGRect] {
    var one = element, all: [CGRect] = []
    for _ in 0..<steps {
      guard let above: AXUIElement = value(one, kAXParentAttribute) else { break }
      if let box = frame(above) { all.append(box) }
      one = above
    }
    return all
  }

  /// Costs little: whether the field is still where the last look saw it.
  /// Searched anew, since one taken off the page goes on telling its old place.
  func stillSeesField() -> Bool {
    guard let area, let lastField else { return true }
    return search(area, "AXTextFieldSearchKey", 20).contains { frame($0) == lastField }
  }

  /// Limit notices count only at the message box: in a message they are talk.
  private func readNotices(_ area: AXUIElement, _ field: CGRect?) -> (Bool, Bool, Int?, Bool) {
    var used: Int?
    func has(_ words: [String], _ test: (String, CGRect) -> Bool) -> Bool {
      words.contains { word in
        search(area, "AXStaticTextSearchKey", 60, word).contains { one in
          let said: String = value(one, kAXValueAttribute) ?? name(one)
          guard let box = frame(one), box.width > 0, box.height > 0 else { return false }
          return test(said.trimmingCharacters(in: .whitespacesAndNewlines), box)
        }
      }
    }
    // One word of every notice, in each of the app's languages.
    let isSpent = has([
      "limit", "usage", "kontingent", "nutzung", "free", "kostenlos", "límite", "gratuit", "gratis", "épuisé", "utilisation", "agotado",
      "esgotado", "esaurit", "uso", "上限", "制限", "利用量", "使用量", "使用クレジット", "無料", "한도", "제한", "사용량", "소진", "무료",
      "batas", "kuota", "habis", "kehabisan", "सीमा", "उपयोग",
    ]) { said, box in
      guard let field, box.maxX > field.minX, box.minX < field.maxX, box.midY > field.minY - 170,
        box.midY < field.maxY + 80
      else { return false }
      used = used ?? Words.usedNotice(said)
      return Words.isLimit(said)
    }
    return (isSpent, has(["compact", "komprimier", "compatta", "compression", "圧縮", "압축", "memadatkan", "संक्षिप्त"]) { said, _ in Words.isCompacting(said) }, used,
      has(["remote control", "cloud", "ssh", "wsl"]) { said, box in Words.isAway(said) && field.map { Composer.isUnder(box, $0) } == true })
  }

  /// The text marked in the program in front, where that tells it.
  static func marked() -> String? {
    guard isTrusted else { return nil }
    let all = AXUIElementCreateSystemWide(), eyes = Looker()
    AXUIElementSetMessagingTimeout(all, 1)
    guard let one: AXUIElement = eyes.value(all, kAXFocusedUIElementAttribute) else { return nil }
    if let text: String = eyes.value(one, kAXSelectedTextAttribute), !text.isEmpty { return text }
    // A web page tells it another way.
    var range: CFTypeRef?, text: CFTypeRef?
    guard AXUIElementCopyAttributeValue(one, "AXSelectedTextMarkerRange" as CFString, &range) == .success, let range,
      AXUIElementCopyParameterizedAttributeValue(one, "AXStringForTextMarkerRange" as CFString, range, &text) == .success
    else { return nil }
    return (text as? String).flatMap { $0.isEmpty ? nil : $0 }
  }

  /// Where the things on the desktop lie, not what they are.
  static func desktop() -> [CGRect] {
    guard isTrusted, let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else { return [] }
    let app = AXUIElementCreateApplication(finder.processIdentifier), eyes = Looker()
    AXUIElementSetMessagingTimeout(app, 1)
    let sheets = eyes.children(app).filter { eyes.value($0, kAXRoleAttribute) == "AXScrollArea" }
    return sheets.flatMap(eyes.children).flatMap { one in
      eyes.value(one, kAXRoleAttribute) == "AXGroup" ? eyes.children(one) : [one]
    }.prefix(300).compactMap(eyes.frame).filter { $0.width > 0 && $0.width < 300 && $0.height < 300 }
  }

  private func value<T>(_ element: AXUIElement, _ name: String) -> T? {
    var out: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &out) == .success
    else { return nil }
    return out as? T
  }

  private func name(_ element: AXUIElement) -> String {
    for key in [kAXDescriptionAttribute, kAXTitleAttribute] {
      if let found: String = value(element, key), !found.isEmpty { return found }
    }
    return ""
  }

  private func frame(_ element: AXUIElement) -> CGRect? {
    var out: CFTypeRef?
    var rect = CGRect.zero
    guard AXUIElementCopyAttributeValue(element, "AXFrame" as CFString, &out) == .success,
      let out, CFGetTypeID(out) == AXValueGetTypeID(),
      AXValueGetValue(out as! AXValue, .cgRect, &rect)
    else { return nil }
    return rect
  }

  private func children(_ element: AXUIElement) -> [AXUIElement] {
    value(element, kAXChildrenAttribute) ?? []
  }

  private func text(_ element: AXUIElement, _ depth: Int) -> String {
    let own: String = value(element, kAXValueAttribute) ?? name(element)
    guard depth > 0 else { return own }
    return ([own] + children(element).prefix(10).map { text($0, depth - 1) })
      .joined(separator: " ")
  }

  private func walk(_ from: AXUIElement, _ limit: Int) -> [AXUIElement] {
    var all = [from], at = 0
    while at < all.count && all.count < limit {
      all += children(all[at])
      at += 1
    }
    return all
  }

  /// The chat's web page in the window; its title bar and a preview can be pages of their own.
  private func findArea(_ app: AXUIElement) -> AXUIElement? {
    guard
      let window: AXUIElement = value(app, kAXFocusedWindowAttribute)
        ?? value(app, kAXMainWindowAttribute)
    else { return nil }
    var queue = [window], seen = 0
    var found: [(element: AXUIElement, page: WebPage)] = []
    while !queue.isEmpty && seen < 600 {
      let one = queue.removeFirst()
      seen += 1
      if value(one, kAXRoleAttribute) == "AXWebArea" {
        if let box = frame(one), box.width * box.height > 0 { found.append((one, WebPage(url: value(one, kAXURLAttribute), frame: box))) }
      } else {
        queue += children(one)
      }
    }
    return WebPage.main(found.map(\.page)).map { found[$0].element }
  }

  private func search(
    _ area: AXUIElement, _ key: String, _ limit: Int, _ word: String? = nil
  ) -> [AXUIElement] {
    var query: [String: Any] = [
      "AXSearchKey": key, "AXDirection": "AXDirectionNext",
      "AXResultsLimit": limit, "AXImmediateDescendantsOnly": false,
      "AXVisibleOnly": false,
    ]
    if let word { query["AXSearchText"] = word }
    var out: CFTypeRef?
    guard
      AXUIElementCopyParameterizedAttributeValue(
        area, "AXUIElementsForSearchPredicate" as CFString, query as CFDictionary, &out)
        == .success
    else { return [] }
    return out as? [AXUIElement] ?? []
  }
}
