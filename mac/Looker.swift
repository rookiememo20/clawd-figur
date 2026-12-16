import AppKit
import ApplicationServices

/// Reads the names and places of controls in the Claude window through macOS
/// accessibility, and compares its text with the app's own notices. Keeps
/// nothing and sends nothing.
final class Looker {
  private var area: AXUIElement?
  private var pid: pid_t = 0
  private var looks = 0
  private var notices = (isSpent: false, isCompacting: false)

  static var isTrusted: Bool { AXIsProcessTrusted() }

  static func askForTrust() {
    let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
  }

  func look(pid: pid_t, isOwn: Bool = false) -> Sight? {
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
    if area == nil || looks % 4 == 0 || frame(area!) == nil { area = findArea(app) }
    guard let area else { return Sight() }

    var sight = Sight()
    if let url: URL = value(area, kAXURLAttribute) {
      sight.page = url.path.isEmpty ? "/" : url.path
    }

    var texts = search(area, "AXTextFieldSearchKey", 20)
    var buttons = search(area, "AXButtonSearchKey", 400)
    if texts.isEmpty || buttons.isEmpty {
      let all = walk(area, 3000)
      texts = all.filter { ["AXTextArea", "AXTextField"].contains(value($0, kAXRoleAttribute) ?? "") }
      buttons = all.filter { value($0, kAXRoleAttribute) == "AXButton" }
    }
    let fields = texts.compactMap(frame).filter { $0.width > 200 }
    let field = fields.max { $0.maxY < $1.maxY }

    var right = field?.maxX ?? 0
    for button in buttons {
      let name = self.name(button)
      let isStop = Words.isStop(name), isAllow = name.count < 60 && Words.isAllow(name)
      let box = frame(button)
      let isVisible = (box?.width ?? 0) > 0 && (box?.height ?? 0) > 0
      if isVisible && isStop { sight.isWorking = true }
      if isVisible && isAllow { sight.isAsking = true }
      if let field, let box, box.minX >= field.minX, abs(box.midY - field.midY) < 60 {
        right = max(right, box.maxX)
        if isVisible && !name.isEmpty { sight.nearby.append(name) }
        if isVisible && Words.isStopNearby(name) { sight.isWorking = true }
      }
    }
    if let field { sight.corner = CGPoint(x: right + 10, y: field.minY - 10) }

    sight.hasError = search(area, "AXLiveRegionSearchKey", 20).contains {
      value($0, kAXSubroleAttribute) == "AXApplicationAlert" && Words.isError(text($0, 5))
    }
    if looks % 3 == 1 { notices = readNotices(area, field) }
    sight.isSpent = notices.isSpent
    sight.isCompacting = notices.isCompacting

    return sight
  }

  /// Limit notices count only at the message box: in a message they are talk.
  private func readNotices(_ area: AXUIElement, _ field: CGRect?) -> (Bool, Bool) {
    func has(_ words: [String], _ test: (String, CGRect) -> Bool) -> Bool {
      words.contains { word in
        search(area, "AXStaticTextSearchKey", 60, word).contains { one in
          let said: String = value(one, kAXValueAttribute) ?? name(one)
          guard let box = frame(one), box.width > 0, box.height > 0 else { return false }
          return test(said.trimmingCharacters(in: .whitespacesAndNewlines), box)
        }
      }
    }
    let isSpent = has(["limit", "usage", "kontingent", "nutzung", "free", "kostenlos"]) { said, box in
      Words.isLimit(said)
        && (field.map { box.midY > $0.minY - 170 && box.midY < $0.maxY + 80 } ?? true)
    }
    return (isSpent, has(["compacting", "komprimier"]) { said, _ in Words.isCompacting(said) })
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

  /// The largest web page in the window; its title bar can be one of its own.
  private func findArea(_ app: AXUIElement) -> AXUIElement? {
    guard
      let window: AXUIElement = value(app, kAXFocusedWindowAttribute)
        ?? value(app, kAXMainWindowAttribute)
    else { return nil }
    var queue = [window], seen = 0
    var best: (element: AXUIElement, size: CGFloat)?
    while !queue.isEmpty && seen < 600 {
      let one = queue.removeFirst()
      seen += 1
      if value(one, kAXRoleAttribute) == "AXWebArea" {
        let size = frame(one).map { $0.width * $0.height } ?? 0
        if size > best?.size ?? 0 { best = (one, size) }
      } else {
        queue += children(one)
      }
    }
    return best?.element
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
