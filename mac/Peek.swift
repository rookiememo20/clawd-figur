import AppKit

/// When he looks in from the side of the screen: there is news while Claude is
/// behind another window. Knows no window and no clock.
struct Peek {
  static let slide = 0.45, stay = 8.5
  /// How often to look at a window behind, and for how long without work in it:
  /// a message may have been sent just before.
  static let every = 0.8, again = 1.0, eager = 15.0, most = 4 * 3600.0
  /// A limit used up starts anew some time: a look now and then will do.
  static let patient = 60.0
  /// How he leans in, in degrees, and how far outside his middle stays, in his own pixels.
  static let angle = 22.0, out = -5.0, away = 16.0
  /// The room he takes there, in quarters of his pixels.
  static let wide = 76, half = 44, head = 34

  private(set) var since: Double?
  private(set) var isTrial = false
  private(set) var news = News.done
  /// How Claude's answer begins, or what it asks.
  private(set) var words = ""
  private var last: [News: Double] = [:], behindSince: Double?, looked = 0.0
  private var before = Counts(), doubts = 0
  var isBehind: Bool { behindSince != nil }

  /// Claude is in front: nothing to tell.
  mutating func front() {
    if !isTrial { since = nil }
    behindSince = nil
    doubts = 0
  }

  /// What was done up to now was seen by the person.
  mutating func behind(_ counts: Counts, at now: Double) {
    guard behindSince == nil else { return }
    (behindSince, looked, before) = (now, now, counts)
  }

  mutating func wantsLook(isBusy: Bool, isHigh: Bool = false, at now: Double) -> Bool {
    guard let from = behindSince, now - from < (isBusy || isHigh ? Peek.most : Peek.eager) else { return false }
    let isPatient = !isBusy && now - from >= Peek.eager
    guard now - looked >= (isPatient ? Peek.patient : Peek.every) else { return false }
    looked = now
    return true
  }

  /// The stop button can flicker between two steps, so the end has to be seen twice.
  mutating func believes(isIdle: Bool, isBusy: Bool) -> Bool {
    doubts = isIdle && isBusy ? doubts + 1 : 0
    // A pause between two steps is over by then.
    if doubts == 1 { looked += Peek.again - Peek.every }
    return doubts != 1
  }

  /// What happened since Claude went behind, each thing once.
  mutating func hears(_ counts: Counts) -> News? {
    guard isBehind else { return nil }
    defer { before = counts }
    return counts.asked > before.asked ? .asks : counts.failed > before.failed ? .failed : counts.done > before.done ? .done : nil
  }

  mutating func call(_ news: News = .done, _ words: String = "", at now: Double, isTrial: Bool = false) {
    guard isTrial || (isBehind && now - (last[news] ?? -.infinity) >= news.again) else { return }
    if since != nil {
      // Already there he only takes up what matters more.
      guard news.rawValue > self.news.rawValue else { return }
      since = now - Peek.slide
    } else {
      since = now
    }
    (self.news, self.words, self.isTrial) = (news, words, isTrial)
    if !isTrial { last[news] = now }
  }

  /// From 0, outside, to 1; nothing once he is gone again.
  mutating func shown(at now: Double, isStill: Bool) -> Double? {
    guard let since else { return nil }
    let t = now - since, all = Peek.slide * 2 + Peek.stay
    guard t < all else {
      leave()
      return nil
    }
    let way = isStill ? 1 : min(1, max(0, min(t, all - t) / Peek.slide))
    return 1 - (1 - way) * (1 - way)
  }

  /// He leaning in from the edge, as rows of quarters of his pixels: x below
  /// zero is on the screen, y is counted from his middle. Takes costume blocks,
  /// which are halves.
  static func lean(_ him: [Block], _ shown: Double) -> [Block] {
    let wide = 80, high = 60
    var grid = [Int](repeating: -1, count: wide * high)
    for one in him {
      for y in max(0, one.y + 8)..<max(0, one.y + 8, min(high, one.y + one.h + 8)) {
        for x in max(0, one.x + 12)..<max(0, one.x + 12, min(wide, one.x + one.w + 12)) { grid[y * wide + x] = one.color }
      }
    }
    let turn = angle * .pi / 180, c = cos(turn), s = sin(turn)
    let middle = (out + (1 - shown) * (away - out)) * 4
    var rows: [Block] = []
    for y in -64..<64 {
      for x in -88..<0 {
        let dx = Double(x) + 0.5 - middle, dy = Double(y) + 0.5
        let u = Int(((dx * c - dy * s) / 2 + 28).rounded(.down)) + 12
        let v = Int(((dx * s + dy * c) / 2 + 28).rounded(.down)) + 8
        guard u >= 0, u < wide, v >= 0, v < high, case let color = grid[v * wide + u], color >= 0 else { continue }
        if let last = rows.last, last.y == y, last.x + last.w == x, last.color == color { rows[rows.count - 1].w += 1 }
        else { rows.append(Block(x: x, y: y, w: 1, h: 1, color: color)) }
      }
    }
    return rows
  }

  mutating func leave() { (since, isTrial) = (nil, false) }
}

/// A note the mod in the Code tab leaves as there is news: its time, and under
/// it how the answer begins or what is asked. A window wholly covered cannot be read, this can.
struct Note {
  static let folder = NSString(string: "~/.claude/clawd-figur/").expandingTildeInPath + "/"
  private var known: Date?
  let at: String

  init(at: String) {
    self.at = at
    known = time
  }
  private var time: Date? { (try? FileManager.default.attributesOfItem(atPath: at))?[.modificationDate] as? Date }

  /// What stands under the time.
  var words: String {
    let text = (try? String(contentsOfFile: at, encoding: .utf8)) ?? ""
    return String(text.split(separator: "\n", maxSplits: 1).dropFirst().joined().prefix(160))
  }

  /// Whether one came since the last time asked.
  mutating func isNew(at now: Date = Date()) -> Bool {
    guard let time, time != known else { return false }
    known = time
    return now.timeIntervalSince(time) < 30
  }
}

/// He at the edge of the screen, cut off by it, and what he says.
final class PeekView: NSView {
  static let size = NSSize(width: 320, height: 190)
  var shown = 0.0, tick = 0
  var costume = Costume.original
  var news = News.done, words = ""
  var onPress: (() -> Void)?
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with event: NSEvent) { onPress?() }

  /// Where he is, counted from the left bottom of his window.
  var him: NSRect {
    let width = CGFloat(Double(Peek.wide) * shown)
    return NSRect(x: bounds.width - width, y: 0, width: width, height: CGFloat(Peek.half * 2))
  }

  override func draw(_ dirtyRect: NSRect) {
    let middle = bounds.height - CGFloat(Peek.half)
    paint(Peek.lean(costume.dress(Scene.blocks(news.mood, tick), tick), shown), 1, at: NSPoint(x: bounds.width, y: middle))
    guard shown == 1 else { return }
    let all = NSMutableAttributedString(
      string: news.text, attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor.white])
    if !words.isEmpty {
      all.append(NSAttributedString(
        string: "\n" + words, attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor(white: 0.85, alpha: 1)]))
    }
    let most = all.boundingRect(with: NSSize(width: bounds.width - 24, height: 80), options: .usesLineFragmentOrigin).size
    let size = NSSize(width: most.width.rounded(.up), height: most.height.rounded(.up))
    let box = NSRect(x: bounds.width - size.width - 20, y: middle - CGFloat(Peek.head) - size.height - 8, width: size.width + 14, height: size.height + 6)
    NSColor(white: 0.1, alpha: 0.9).setFill()
    NSBezierPath(roundedRect: box, xRadius: 6, yRadius: 6).fill()
    all.draw(with: NSRect(x: box.minX + 7, y: box.minY + 3, width: size.width, height: size.height), options: .usesLineFragmentOrigin)
  }
}
