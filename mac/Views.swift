import AppKit

func paint(_ blocks: [Block], _ pixel: CGFloat, at origin: NSPoint) {
  for one in blocks {
    NSColor(
      srgbRed: CGFloat(one.color >> 16 & 255) / 255, green: CGFloat(one.color >> 8 & 255) / 255,
      blue: CGFloat(one.color & 255) / 255, alpha: 1
    ).setFill()
    NSRect(
      x: origin.x + CGFloat(one.x) * pixel, y: origin.y + CGFloat(one.y) * pixel,
      width: CGFloat(one.w) * pixel, height: CGFloat(one.h) * pixel
    ).fill()
  }
}

/// He himself, at the bottom right of whatever room he is given.
final class FigureView: NSView {
  var mood = Mood.idle
  var tick = 0, beat = 0
  var isLeft = false, hasCookie = false
  /// The cookie in the hand, counted to the left and up from his place.
  var cookieAt: CGPoint?
  var costume = Costume.original
  var extras: Extras?
  var score: Int?
  /// The battery, and how many pixels over the ground he holds it.
  var battery: (used: Int, limit: String, over: Int)?
  var flying: Flight?
  /// What he looks like for a while instead, and what his costume lets him do.
  var look: Costume?, power = Power()
  /// One of his pixels in points.
  var pixel: CGFloat = 4
  override var isFlipped: Bool { true }

  var onPress: (() -> Void)?, onDrag: (() -> Void)?, onRelease: (() -> Void)?, onMove: (() -> Void)?
  var onMenu: ((NSEvent) -> Void)?
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with event: NSEvent) {
    if event.modifierFlags.contains(.control) { onMenu?(event) } else { onPress?() }
  }
  override func mouseDragged(with event: NSEvent) { onDrag?() }
  override func mouseUp(with event: NSEvent) { onRelease?() }
  override func rightMouseDown(with event: NSEvent) { onMenu?(event) }
  override func mouseMoved(with event: NSEvent) { onMove?() }
  override func mouseExited(with event: NSEvent) { onMove?() }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    trackingAreas.forEach(removeTrackingArea)
    guard onMove != nil else { return }
    addTrackingArea(
      NSTrackingArea(rect: bounds, options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited], owner: self))
  }

  override func draw(_ dirtyRect: NSRect) {
    let origin = NSPoint(
      x: bounds.width - CGFloat(Scene.width) * pixel, y: bounds.height - CGFloat(Scene.height) * pixel)
    if let season = extras?.season { paint(Scene.weather(mood, tick, season), pixel, at: origin) }
    // Worn out he has a small battery of his own, which gives way.
    let him = Scene.blocks(mood, tick, beat: beat, isLeft: isLeft)
      .filter { mood != .spent || battery == nil || $0.y + $0.h > 7 }
    if flying == .chute { paint(Scene.chute(tick), pixel, at: origin) }
    if flying == .jet { paint(Scene.jetpack(him, tick), pixel, at: origin) }
    if flying == .wings { paint(Scene.wings(him, tick), pixel, at: origin) }
    // Costumes are drawn on a grid twice as fine as the scene.
    paint(power.squash((look ?? costume).dress(power.bare(him), tick, mood)), pixel / 2, at: origin)
    // As he dances he wears them anyway; they would hide his arms held up.
    if extras?.hasMusic == true && ![.dance, .wave, .cheer].contains(mood) { paint(Scene.headphones(him), pixel, at: origin) }
    if let extras { paint(Scene.adorn(mood, tick, extras), pixel, at: origin) }
    if let score { paint(Scene.written(String(score), Scene.white), pixel, at: origin) }
    if let cookieAt {
      // Whole, however far it is pulled.
      let x = min(max(0, bounds.width - cookieAt.x - 12), bounds.width - 24)
      let y = min(max(0, bounds.height - cookieAt.y - 10), bounds.height - 20)
      paint(Scene.cookie(0, 0), pixel, at: NSPoint(x: x.rounded(), y: y.rounded()))
    } else if hasCookie {
      paint(Scene.cookie(0, tick / 4 % 2), pixel, at: origin)
    }
    if let battery {
      let up = CGFloat(Scene.height - battery.over - Scene.batteryHeight) * pixel
      paint(Scene.battery(battery.used, battery.limit), pixel, at: NSPoint(x: origin.x, y: origin.y + up))
    }
  }
}

/// What stands beside him, the first thing nearest to him.
final class YardView: NSView {
  static let room: CGFloat = 32, size = NSSize(width: room * 3, height: 88)
  var things: [Thing] = []
  var tick = 0, stage = 0, hop = 0
  var isAsleep = false
  /// It has a window of its own, to come along on its leash.
  var hasLeash = false
  var onPress: ((Thing) -> Void)?
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

  /// `x` is counted from the right edge, `y` from the ground.
  func thing(x: CGFloat, y: CGFloat) -> Thing? {
    let i = Int((x / YardView.room).rounded(.down))
    return y >= 0 && y <= 44 && things.indices.contains(i) ? things[i] : nil
  }
  override func mouseDown(with event: NSEvent) {
    let at = convert(event.locationInWindow, from: nil)
    if let one = thing(x: bounds.width - at.x, y: bounds.height - at.y) { onPress?(one) }
  }
  override func draw(_ dirtyRect: NSRect) {
    for (i, one) in things.enumerated() where one != .pet || !hasLeash {
      paint(
        Scene.standing(one, tick, stage: stage, hop: hop, isAsleep: isAsleep), 4,
        at: NSPoint(x: bounds.width - CGFloat(i + 1) * YardView.room, y: 0))
    }
  }
}

/// His pet and its leash, wherever the two of them are.
final class LeashView: NSView {
  var blocks: [Block] = []
  override var isFlipped: Bool { true }
  override func draw(_ dirtyRect: NSRect) { paint(blocks, 4, at: .zero) }
}

/// The helpers' small Clawds in a row, the first at the right. He at half his size.
final class CrewView: NSView {
  static let step: CGFloat = 48, size = NSSize(width: step * 4 + 60, height: 56)
  var crew = Crew()
  var costume = Costume.original
  var tick = 0, isStill = false
  override var isFlipped: Bool { true }

  override func draw(_ dirtyRect: NSRect) {
    for (slot, one) in crew.all {
      let size = Crew.size(one, at: tick, isStill: isStill)
      guard size > 0 else { continue }
      // Each taps in his own time, and grows from the ground up.
      let beat = isStill ? 0 : tick + slot * 3
      let middle = bounds.width - CGFloat(slot) * CrewView.step - 28
      paint(costume.dress(Scene.blocks(one.mood, beat), beat, one.mood), size, at: NSPoint(x: middle - 28 * size, y: bounds.height - 44 * size))
    }
    guard crew.extra > 0 else { return }
    let words = NSAttributedString(
      string: "+\(crew.extra)", attributes: [.font: NSFont.boldSystemFont(ofSize: 12), .foregroundColor: NSColor.labelColor])
    words.draw(at: NSPoint(x: bounds.width - CGFloat(crew.all.count) * CrewView.step - words.size().width - 8, y: bounds.height - 20))
  }
}

final class BallView: NSView {
  static let side: CGFloat = 56
  var turn = 0 { didSet { if turn != oldValue { needsDisplay = true } } }
  var onPress: (() -> Void)?
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with event: NSEvent) { onPress?() }
  override func draw(_ dirtyRect: NSRect) {
    paint(Scene.ball(turn), 2, at: NSPoint(x: bounds.midX - 10, y: bounds.midY - 10))
  }
}

/// A window of his: over Claude, see-through, and never the one that types.
final class Pane: NSPanel {
  init(_ content: NSView) {
    super.init(
      contentRect: NSRect(origin: .zero, size: content.frame.size),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    ignoresMouseEvents = true
    hidesOnDeactivate = false
    level = .floating
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    contentView = content
  }
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  /// He may hang over an edge; that is for his own rules to say.
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
  func hears(_ does: Bool) { if ignoresMouseEvents == does { ignoresMouseEvents = !does } }
}

func snapshot(to path: String) {
  let moods = Mood.allCases.filter { $0 != .levelup }
  let wide = 12, rows = (moods.count + wide - 1) / wide
  let some = CommandLine.arguments.contains("--all") ? Costume.all : [.original, .named("pirat"), .named("gold")]
  let sheet = NSView(frame: NSRect(x: 0, y: 0, width: wide * 130, height: 110 * rows * some.count))
  for (at, costume) in some.reversed().enumerated() {
    for (i, mood) in moods.enumerated() {
      let row = at * rows + (rows - 1 - i / wide)
      let one = FigureView(frame: NSRect(x: 9 + i % wide * 130, y: 11 + row * 110, width: 112, height: 88))
      one.mood = mood
      one.costume = costume
      sheet.addSubview(one)
    }
  }
  save(sheet, to: path)
}

func save(_ sheet: NSView, to path: String) {
  let image = sheet.bitmapImageRepForCachingDisplay(in: sheet.bounds)!
  sheet.cacheDisplay(in: sheet.bounds, to: image)
  try? image.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
}

/// The same for what a level, a day and a season add.
func snapshotExtras(to path: String) {
  let sheet = NSView(frame: NSRect(x: 0, y: 0, width: 6 * 230, height: 4 * 160))
  for i in 0..<24 {
    var extras = Extras()
    let one = FigureView(frame: NSRect(x: i % 6 * 230 + 100, y: (3 - i / 6) * 160 + 8, width: 112, height: 148))
    one.tick = 3
    switch i {
    case 0..<8: extras.accessory = Accessory(rawValue: i)
    case 8..<12: extras.season = Season.allCases[i - 8]
    case 12: extras.part = .night
    case 13: extras.part = .morning
    case 14: (extras.hasFlame, extras.hasCrown) = (true, true)
    case 15: (one.mood, one.battery) = (.held, (23, "5H", 14))
    case 16: (one.mood, one.battery) = (.idle, (100, "WEEK", 20))
    case 17: (one.mood, one.battery, one.costume) = (.held, (0, "5H", 14), .named("pirat"))
    case 18: (one.mood, extras.minutes) = (.study, 25)
    case 19: (one.mood, extras.level) = (.levelup, 12)
    case 20: one.hasCookie = true
    case 21: (one.mood, one.score) = (.kick, 12)
    case 22: (one.mood, one.beat, one.tick) = (.eat, 3, 3)
    default: (one.mood, one.flying) = (.glide, .chute)
    }
    one.extras = extras
    sheet.addSubview(one)
    let yard = YardView(frame: NSRect(x: i % 6 * 230 + 4, y: (3 - i / 6) * 160 + 8, width: 96, height: 88))
    yard.things = [[.pet], [.gift], [.pumpkin], [.pet, .gift, .pumpkin]][i % 4]
    yard.stage = i % 3 + 1
    if i > 11 { sheet.addSubview(yard) }
  }
  save(sheet, to: path)
}

/// His pet on its way: at home, carried, thrown, on a window and behind him.
func snapshotLeash(to path: String) {
  let ways: [(x: Double, y: Double, steps: Int, isHeld: Bool)] = [
    (0, 0, 0, false), (0, 200, 40, true), (300, 250, 4, true), (300, 30, 60, true), (-200, 150, 50, true), (500, 0, 12, false), (-500, 0, 12, false), (200, 160, 60, false),
  ]
  let sheet = NSView(frame: NSRect(x: 0, y: 0, width: ways.count * 300, height: 3 * 260))
  for stage in 1...3 {
    for (i, way) in ways.enumerated() {
      var toy = Toy(), leash = Leash()
      if i > 0 {
        toy.press(CGPoint(x: 50, y: 20), .idle)
        toy.drag(CGPoint(x: 50 + way.x, y: 20 + way.y), Toy.Limits(left: 2000, right: -2000, up: 1500, down: -500), at: 0)
        if !way.isHeld { toy.ledges = i == 7 ? [Toy.Ledge(left: 900, right: -200, y: 120)] : []; toy.release(CGPoint(x: 50 + way.x, y: 20 + way.y), .idle, isStill: false, at: 1) }
        for _ in 0..<way.steps { toy.move(Toy.frame, room: 500); leash.move(Toy.frame, toy) }
      }
      let left = CGFloat(i * 300) + 290, ground = CGFloat((3 - stage) * 260) + 70
      let one = FigureView(frame: NSRect(x: left - 112 - 70, y: ground, width: 112, height: 88))
      one.mood = toy.pose(over: .idle)
      let room = LeashView(frame: NSRect(x: left - 70 - (leash.at.x - toy.dx) - Leash.toLeft + 0, y: ground + (leash.at.y - toy.dy) + Leash.toTop - Leash.side, width: Leash.side, height: Leash.side))
      room.blocks = leash.blocks(toy, 8, stage: stage, hop: 0, isAsleep: false)
      sheet.addSubview(room)
      sheet.addSubview(one)
    }
  }
  save(sheet, to: path)
}

/// How he looks in from the side, on his way and there.
func snapshotPeek(to path: String) {
  let worn = [Costume.original, .named("gogh"), .named("code"), .named("mechanik"), .named("mathe"), .named("gold")]
  let sheet = NSView(frame: NSRect(x: 0, y: 0, width: worn.count * 330, height: 2 * 198))
  for (i, costume) in worn.enumerated() {
    for row in 0..<2 {
      let one = PeekView(frame: NSRect(origin: NSPoint(x: i * 330, y: row * 198), size: PeekView.size))
      (one.costume, one.news, one.shown, one.tick) = (costume, News(rawValue: i)!, row == 1 ? 1 : 0.5, row * 2)
      one.words = i == 5 ? "Soll ich die alte Datei löschen?" : i == 0 ? "Alle Tests laufen durch. Ich habe die Rechnung in der Tabelle geprüft und zwei Zahlen verbessert, die vorher nicht zur Summe gepasst haben. Schau bitte noch …" : ""
      sheet.addSubview(one)
    }
  }
  save(sheet, to: path)
}
