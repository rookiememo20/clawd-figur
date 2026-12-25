import AppKit
import Carbon

/// How long Claude's last answers took, to say how long this one may still take.
enum Waits {
  static let most = 60, needed = 5

  /// Of the answers that took longer than this one until now, the middle one.
  static func left(_ all: [Double], after passed: Double) -> Double? {
    let longer = all.filter { $0 > passed }.sorted()
    return longer.count >= needed ? longer[longer.count / 2] - passed : nil
  }
  static func text(_ left: Double) -> String {
    let minutes = max(1, Int((left / 60).rounded()))
    return minutes == 1 ? local("Mostly 1 more minute", "Meistens noch 1 Minute") : local("Mostly \(minutes) more minutes", "Meistens noch \(minutes) Minuten")
  }

  /// Chat and Code differ too much for one list.
  static func key(_ isCode: Bool) -> String { isCode ? "codeWaits" : "chatWaits" }
  static func all(_ isCode: Bool, in kept: UserDefaults = .standard) -> [Double] { kept.array(forKey: key(isCode)) as? [Double] ?? [] }
  static func keep(_ one: Double, _ isCode: Bool, in kept: UserDefaults = .standard) {
    kept.set(Array((all(isCode, in: kept) + [one]).suffix(most)), forKey: key(isCode))
  }
}

/// When the five hours are used up if it goes on like this.
enum Forecast {
  static let window = 5 * 3600.0

  /// Nothing where they last, or where it is too early to tell.
  /// shortcut: one even pace since the window began, use the last hour alone if that proves too calm.
  static func end(_ used: Int, ends: Double, at now: Double) -> Double? {
    let passed = now - (ends - window)
    guard used >= 10, used < 100, passed >= 900 else { return nil }
    let at = ends - window + passed * 100 / Double(used)
    return at < ends ? at : nil
  }
  static func text(_ end: Double) -> String {
    let time = DateFormatter.localizedString(from: Date(timeIntervalSince1970: end), dateStyle: .none, timeStyle: .short)
    return local("At this pace your limit ends at \(time)", "Bei dem Tempo ist um \(time) Schluss")
  }
}

/// A chat or a session of the Code tab to come back to. Kept only on this Mac.
struct Bookmark: Equatable {
  let link: String, name: String

  /// The app's own address for that page; nothing for a page it cannot open that way.
  static func link(_ page: String?) -> String? {
    guard let page else { return nil }
    if Words.matches("^/chat/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$", page) { return "claude://claude.ai" + page }
    return Words.session(page).map { "claude://code/" + $0 }
  }
  /// The page's title without the app's name, else the day and time.
  static func name(_ title: String, at now: Date = Date()) -> String {
    let own = plain(title)
    return own.isEmpty ? "Chat " + DateFormatter.localizedString(from: now, dateStyle: .short, timeStyle: .short) : own
  }
  static func plain(_ title: String) -> String {
    let own = title.replacingOccurrences(of: #"\s*[-–|·]\s*Claude$|^Claude$"#, with: "", options: .regularExpression)
      .components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
    return own.count > 40 ? own.prefix(40) + "…" : own
  }

  static func all(at key: String = "bookmarks", in kept: UserDefaults = .standard) -> [Bookmark] {
    (kept.stringArray(forKey: key) ?? []).compactMap {
      let parts = $0.split(separator: "\t", maxSplits: 1).map(String.init)
      return parts.count == 2 ? Bookmark(link: parts[0], name: parts[1]) : nil
    }
  }
  static func keep(_ all: [Bookmark], at key: String = "bookmarks", in kept: UserDefaults = .standard) { kept.set(all.map { $0.link + "\t" + $0.name }, forKey: key) }
}

/// What to do with a text marked anywhere. It opens as a draft in a new chat; the person sends it.
enum Asking: CaseIterable {
  case explain, shorten, translate, improve, own

  /// The app cuts a longer draft off.
  static let most = 14_000

  var title: String {
    switch self {
    case .explain: return local("Explain", "Erklären")
    case .shorten: return local("Summarize", "Zusammenfassen")
    case .translate: return local("Translate", "Übersetzen")
    case .improve: return local("Improve", "Verbessern")
    case .own: return local("Ask something else", "Etwas anderes fragen")
    }
  }
  func draft(_ text: String) -> String {
    switch self {
    case .explain: return local("Explain this to me in simple words:", "Erklär mir das in einfachen Worten:") + "\n\n" + text
    case .shorten: return local("Summarize this briefly:", "Fass das kurz zusammen:") + "\n\n" + text
    case .translate: return local("Translate this into English, or into German if it is English:", "Übersetz das ins Deutsche, oder ins Englische, falls es schon Deutsch ist:") + "\n\n" + text
    case .improve: return local("Improve this text without changing what it says:", "Verbessere diesen Text, ohne den Inhalt zu ändern:") + "\n\n" + text
    case .own: return text + "\n\n" + local("My question about it: ", "Meine Frage dazu: ")
    }
  }
  /// A new chat with that draft; none where it is too long for an address.
  static func link(_ draft: String) -> URL? {
    guard draft.count <= most, let text = draft.addingPercentEncoding(withAllowedCharacters: .alphanumerics) else { return nil }
    return URL(string: "claude://claude.ai/new?surface=chat&q=" + text)
  }
  static let empty = URL(string: "claude://claude.ai/new?surface=chat")!
}

extension News {
  /// What came while nobody was to be disturbed, in one line.
  static func summary(_ all: [News]) -> String? {
    let done = all.filter { $0 == .done }.count, failed = all.filter { $0 == .failed }.count
    var parts: [String] = []
    if done > 0 { parts.append(local("\(done)× done", "\(done)× fertig")) }
    if failed > 0 { parts.append(local("\(failed)× failed", "\(failed)× Fehler")) }
    switch all.last(where: { [.nearly, .spent, .fresh].contains($0) }) {
    case .nearly: parts.append(local("limit low", "Limit knapp"))
    case .spent: parts.append(local("limit used up", "Limit leer"))
    case .fresh: parts.append(local("limit fresh", "Limit frisch"))
    default: break
    }
    return parts.isEmpty ? nil : local("Break! ", "Pause! ") + parts.joined(separator: ", ")
  }
}

/// Control, Option and C, wherever the person is. Needs no permission.
final class Shortcut {
  static let name = "⌃⌥C"
  private var key: EventHotKeyRef?, handler: EventHandlerRef?
  private let onPress: () -> Void

  init(_ onPress: @escaping () -> Void) { self.onPress = onPress }

  func turn(_ isOn: Bool) {
    if let key, !isOn {
      UnregisterEventHotKey(key)
      self.key = nil
    }
    guard isOn, key == nil else { return }
    if handler == nil {
      var kind = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
      InstallEventHandler(GetApplicationEventTarget(), { _, _, me in
        Unmanaged<Shortcut>.fromOpaque(me!).takeUnretainedValue().onPress()
        return noErr
      }, 1, &kind, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }
    RegisterEventHotKey(UInt32(kVK_ANSI_C), UInt32(controlKey | optionKey), EventHotKeyID(signature: 0x434C_5744, id: 1), GetApplicationEventTarget(), 0, &key)
  }

  /// What was copied last, where a program does not tell what is marked. Not what a password manager put there.
  static func copied(_ board: NSPasteboard = .general) -> String? {
    board.types?.contains(NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")) == true ? nil : board.string(forType: .string)
  }
}
