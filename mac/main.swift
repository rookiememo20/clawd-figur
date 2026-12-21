import AppKit
import ServiceManagement

let claudeId = "com.anthropic.claudefordesktop"
let pixel: CGFloat = 4
let costumeKey = "costume"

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
  /// High enough for a battery over a hat.
  private static let room = NSSize(width: 230, height: 148)
  private static let usageFor = 1800.0, sayFor = 3.5

  private let view = FigureView(frame: NSRect(origin: .zero, size: Delegate.room))
  private let yard = YardView(frame: NSRect(origin: .zero, size: YardView.size))
  private let ball = BallView(frame: NSRect(x: 0, y: 0, width: BallView.side, height: BallView.side))
  private let eyes = DispatchQueue(label: "look", qos: .utility)
  private let looker = Looker()
  private let hint = HintView.make()
  private var blindSince: Double?
  private var chatBox = ChatBox()
  /// The window he stands in, as long as he does.
  private var front: (pid: pid_t, window: CGRect)?
  private var panel: Pane!, yardPanel: Pane!, ballPanel: Pane!, peekPanel: Pane!, crewPanel: Pane!
  private let lead = LeashView(frame: NSRect(x: 0, y: 0, width: Leash.side, height: Leash.side))
  private var leash = Leash(), leashPanel: Pane!
  /// Without his pet, and until when one is here to try.
  private var isAlone = UserDefaults.standard.bool(forKey: "isAlone"), petUntil = 0.0
  private let crew = CrewView(frame: NSRect(origin: .zero, size: CrewView.size))
  /// What the mod says of the session in front, and the last command heard.
  private var told: Told?, toldOf: String?
  private var heardAt = Date().timeIntervalSince1970
  private var claim = Claim(), footing = Footing()
  /// Tried on for a moment: what he wore before, and until when.
  private var trying: (before: Costume, until: Double)?
  private let guest = PeekView(frame: NSRect(origin: .zero, size: Delegate.room))
  private var peek = Peek(), meter = Meter()
  private var notes = News.allCases.map { (news: $0, note: Note(at: Note.folder + $0.file)) }
  private var isSilent = UserDefaults.standard.bool(forKey: "isSilent")
  private var item: NSStatusItem!
  private var timer: Timer?, quick: Timer?, slide: Timer?
  private var watcher: Any?
  private var brain = Brain(now: Date().timeIntervalSince1970)
  private var toy = Toy()
  private var progress = Progress(from: .standard)
  private var hours = Hours(from: .standard)
  private var extras = Extras()
  private var isPlain = UserDefaults.standard.bool(forKey: "isPlain")
  private var isBare = UserDefaults.standard.bool(forKey: "isBare")
  private var focusEnds = UserDefaults.standard.double(forKey: "focusEnds")
  private var counted = 0
  private var ear = Ear()
  private var isDeaf = UserDefaults.standard.bool(forKey: "isDeaf")
  private var isHearing = false
  private var mood = Mood.idle, moodFrom = 0
  private var hop = 0
  /// How much of which limit is used in percent, and when that was read.
  private var usage: (percent: Int, limit: String, at: Double)?
  /// The five hours as the Code tab knows them, looked up now and then.
  private var fiveHours: Int?, fiveHoursAt = 0.0
  private var batteryUntil = 0.0
  private var speech: (text: String, until: Double?)?
  private var isLooking = false
  private var icons: [CGRect] = [], isFindingIcons = false
  /// All windows as he was taken by the hand.
  private var boxes: [CGRect] = []
  private var isHidden = false, isUpdating = false
  private var sight: Sight?
  private var place = Place()
  /// From the window's top left to the message box's top right corner.
  private var offset: (window: CGSize, corner: CGPoint, boxLeft: CGFloat)?
  /// His place: the bottom right corner of him at the message box, y up.
  private var home = NSPoint.zero
  private var playRoom = 0.0
  private var tick = 0

  private var now: Double { Date().timeIntervalSince1970 }
  private var isStill: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

  func applicationDidFinishLaunching(_ note: Notification) {
    let all = NSView(frame: NSRect(origin: .zero, size: Delegate.room))
    all.addSubview(view)
    all.addSubview(hint)
    panel = Pane(all)
    yardPanel = Pane(yard)
    ballPanel = Pane(ball)
    peekPanel = Pane(guest)
    crewPanel = Pane(crew)
    leashPanel = Pane(lead)
    yard.hasLeash = true
    Told.tidy()
    guest.onPress = { [weak self] in self?.toClaude() }

    view.costume = Costume.named(UserDefaults.standard.string(forKey: costumeKey))
    if view.costume.needs > progress.level || !view.costume.isOpen() { view.costume = .original }
    listen()

    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.title = "▞▚"
    item.button?.toolTip = "Clawd-Figur"
    item.menu = NSMenu()
    item.menu?.delegate = self

    let timer = Timer(timeInterval: 0.15, repeats: true) { [weak self] _ in self?.step() }
    RunLoop.main.add(timer, forMode: .common)
    self.timer = timer
    let blink = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
      guard let self, let front = self.front, !self.toy.isHeld else { return }
      self.glance(front.pid, front.window)
    }
    blink.tolerance = 0.01
    RunLoop.main.add(blink, forMode: .common)

    if !Looker.isTrusted { Looker.askForTrust() }
  }

  func applicationWillTerminate(_ note: Notification) { claim.drop() }

  // MARK: pointer

  private func listen() {
    view.onMove = { [weak self] in self?.point() }
    view.onPress = { [weak self] in
      guard let self else { return }
      boxes = windows()
      toy.press(spot(), mood)
    }
    view.onDrag = { [weak self] in
      guard let self else { return }
      let (here, own) = limits(), wasHeld = toy.isHeld
      toy.drag(spot(), here, own: own, at: ProcessInfo.processInfo.systemUptime)
      if toy.isHeld && !wasHeld { findIcons() }
      hurry()
      show()
    }
    view.onRelease = { [weak self] in
      guard let self else { return }
      letGo()
      brain.wake(at: now)
      hurry()
      show()
      point()
    }
    view.onMenu = { [weak self] event in
      guard let self else { return }
      let menu = NSMenu()
      menu.delegate = self
      NSMenu.popUpContextMenu(menu, with: event, for: view)
    }
    yard.onPress = { [weak self] one in
      switch one {
      case .gift: self?.unwrap()
      case .pet: if self?.leash.isAtRest == true { self?.hop = 8 }
      case .pumpkin: break
      }
    }
    ball.onPress = { [weak self] in
      guard let self else { return }
      toy.hit(spot())
    }
    view.updateTrackingAreas()
    // Only where the pointer is, as it moves over other windows.
    watcher = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in self?.point() }
  }

  /// The pointer, counted to the left and up from his place.
  private func spot() -> CGPoint {
    let at = NSEvent.mouseLocation
    return CGPoint(x: home.x - at.x, y: at.y - home.y)
  }

  /// Lets a press through to Claude wherever it is not meant for him.
  private func point() {
    guard panel.isVisible, !toy.isGrabbed, NSEvent.pressedMouseButtons == 0 else { return }
    let at = spot()
    toy.point(at, mood)
    panel.hears(toy.wants(at, mood))
    yardPanel.hears(yardPanel.isVisible && yard.thing(x: at.x - Toy.width, y: at.y).map { $0 != .pet || leash.isAtRest } == true)
  }

  /// Anywhere on the screen the pointer is on, his battery with him; and his own screen, where that is another.
  private func limits() -> (Toy.Limits, Toy.Limits?) {
    let at = NSEvent.mouseLocation
    let top = NSScreen.screens.first?.frame.height ?? 0
    func part(_ one: NSScreen) -> NSRect { openPart(of: one.frame, visible: one.visibleFrame, under: boxes, top: top) }
    func on(_ at: NSPoint) -> NSRect? { NSScreen.screens.first { NSMouseInRect(at, $0.frame, false) }.map(part) }
    let own = on(NSPoint(x: home.x - Toy.width / 2, y: home.y + 20)) ?? (panel.screen ?? NSScreen.main).map(part) ?? .zero
    let tall = used == nil ? Toy.height : CGFloat(14 + Scene.batteryHeight) * pixel
    func limits(_ all: NSRect) -> Toy.Limits {
      Toy.Limits(
        left: home.x - Toy.width - all.minX, right: home.x - all.maxX, up: all.maxY - tall - home.y,
        down: all.minY - home.y)
    }
    let here = on(at) ?? own
    return (limits(here), here == own ? nil : limits(own))
  }

  private func letGo() {
    (toy.ledges, toy.hurdles) = (ledges(), hurdles())
    toy.release(spot(), mood, isStill: isStill, at: ProcessInfo.processInfo.systemUptime)
  }

  /// Looked up anew each time he is lifted; Finder may take a moment to answer.
  private func findIcons() {
    guard !isFindingIcons else { return }
    isFindingIcons = true
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let found = Looker.desktop()
      DispatchQueue.main.async {
        guard let self else { return }
        (self.icons, self.isFindingIcons) = (found, false)
        self.toy.hurdles = self.hurdles()
      }
    }
  }

  /// What stands in his way: icons on the desktop no window covers, and what is
  /// at the bottom of the Claude window.
  private func hurdles() -> [Toy.Hurdle] {
    let boxes = windows(), top = NSScreen.screens.first?.frame.height ?? 0
    let open = icons.filter { one in !boxes.contains { $0.contains(CGPoint(x: one.midX, y: one.midY)) } }
    return (open + (sight?.low ?? [])).map {
      Toy.Hurdle(left: home.x - $0.minX, right: home.x - $0.maxX, top: top - $0.minY - home.y, bottom: top - $0.maxY - home.y)
    }
  }

  /// The tops of all windows, as far as nothing in front hides them.
  private func ledges() -> [Toy.Ledge] {
    let top = NSScreen.screens.first?.frame.height ?? 0
    return (tops(windows()) + (sight?.side ?? [])).map {
      Toy.Ledge(left: home.x - $0.minX, right: home.x - $0.maxX, y: top - $0.minY - home.y)
    }
  }

  private func windows() -> [CGRect] {
    let list =
      CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
      as? [[String: Any]] ?? []
    return list.compactMap { one -> CGRect? in
      guard one[kCGWindowLayer as String] as? Int == 0, one[kCGWindowOwnerPID as String] as? pid_t != getpid(),
        one[kCGWindowAlpha as String] as? Double ?? 1 > 0.1,
        let bounds = one[kCGWindowBounds as String] as? NSDictionary,
        let box = CGRect(dictionaryRepresentation: bounds), box.height > 40
      else { return nil }
      return box
    }
  }

  /// Off his place, or in the hand.
  private var isOut: Bool { toy.isGrabbed || toy.phase != .home }

  private var used: (percent: Int, limit: String)? {
    if let told, told.isFresh(at: now), let used = told.used { return Told.shown((used, told.limit), fiveHours) }
    let last = usage.flatMap { now - $0.at < Delegate.usageFor ? ($0.percent, $0.limit) : nil }
    return sight?.isSpent == true ? (100, last?.1 ?? "") : Told.shown(last, fiveHours)
  }

  // MARK: clocks

  /// Still, the pet waits at home for him.
  private var isLeashMoving: Bool { extras.pet > 0 && !isStill && leash.isMoving(toy) }

  /// The quick clock runs only while he or his pet falls, walks or plays.
  private func hurry() {
    guard toy.isMoving || isLeashMoving, quick == nil else { return }
    let quick = Timer(timeInterval: Toy.frame, repeats: true) { [weak self] _ in
      guard let self else { return }
      toy.move(Toy.frame, room: playRoom)
      if isLeashMoving { leash.move(Toy.frame, toy) }
      if let score = toy.score {
        toy.score = nil
        let isBest = score > progress.best
        if isBest { remember { $0.best = score } }
        say(isBest ? local("\(score)! New record!", "\(score)! Neuer Rekord!") : local("\(score)! Best: \(progress.best)", "\(score)! Rekord: \(progress.best)"))
      }
      if !toy.isMoving && !isLeashMoving {
        self.quick?.invalidate()
        self.quick = nil
      }
      show()
    }
    RunLoop.main.add(quick, forMode: .common)
    self.quick = quick
  }

  private func leave() {
    front = nil
    if toy.isMoving || toy.phase != .home { toy.settle() }
    leash.settle()
    for one in [panel, yardPanel, ballPanel, crewPanel, leashPanel] { one?.orderOut(nil) }
  }

  private func step() {
    tick += 1
    if tick % 7 == 1 { item.button?.title = Looker.isTrusted ? "▞▚" : "▞▚ !" }
    let now = now
    focus(now)
    offer(now)
    count(now)
    // Let go of, though nobody told him so.
    if toy.isGrabbed && NSEvent.pressedMouseButtons == 0 {
      letGo()
      hurry()
    }
    (toy.canPlay, toy.canThrow) = (Feature.play.isOpen(), Feature.throwing.isOpen())
    toy.flight = .own(progress.level, chosen: UserDefaults.standard.object(forKey: "flight") as? Int)
    // In the hand he stays, whatever comes to the front.
    if !toy.isHeld {
      guard let app = NSWorkspace.shared.frontmostApplication else { return leave() }
      guard app.bundleIdentifier == claudeId else {
        leave()
        return behind(now)
      }
      peek.front()
      if tick % 7 == 5 { readNotes() }
      guard !isHidden, let window = window(of: app.processIdentifier) else { return leave() }

      // Hidden, he looks out for the box more often, to be back at once.
      if tick % 5 == 0 || chatBox.isUnsure || (chatBox.isGone && tick % 2 == 0) {
        look(app.processIdentifier, window)
      }
      let session = place.code(at: now)
      told = session.flatMap(tale)
      toldOf = session
      guard place.isChat(at: now) || told?.isHere(isOut: isOut, at: now) == true else { return leave() }
      // The chat is hidden behind a file: he does not stand on the file.
      if place.isChat(at: now) && chatBox.isGone { return leave() }
      front = (app.processIdentifier, window)
      move(over: window)
    }
    if let told { listen(to: told, now) }
    if toy.isOut { toy.ledges = ledges() }
    toy.beatOn()
    // Never left standing on his way.
    hurry()
    hop = max(0, hop - 1)
    brain.canSee = sight != nil
    brain.getsBored = Feature.alone.isOpen()
    brain.isStudying = focusEnds > now
    brain.told = told.flatMap { $0.isFresh(at: now) ? $0.mood : nil }
    brain.outside = Feature.outside.isOpen() ? extras.season.map { Mood.outside[Season.allCases.firstIndex(of: $0)!] } : nil
    let next = brain.mood(at: now)
    if next != mood { moodFrom = tick }
    mood = next
    if brain.done > counted { reward(now) }
    if tick % 7 == 3 { hear() }
    if tick % 7 == 1 { dressUp(now) }
    tell(now)
    show()
    point()
  }

  /// The time with Claude in front; after five minutes without mouse and keyboard nobody is there.
  private func count(_ now: Double) {
    let isThere = !isHidden && NSWorkspace.shared.frontmostApplication?.bundleIdentifier == claudeId
      && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) < 300
    let words = hours.pass(isCode: isThere ? sight?.page.map(Words.isCode) : nil, at: now)
    if let words, Feature.hours.isOpen() { say(words) }
    if tick % 420 == 0 || words != nil { hours.keep(in: .standard) }
  }

  /// A file just being written is no news: what was known of it holds on.
  private func tale(of session: String) -> Told? { Told.of(session) ?? (toldOf == session ? told : nil) }

  /// Tells the mod that he is here, as long as he can be.
  private func offer(_ now: Double) {
    if isHidden || footing.isLost || !Looker.isTrusted { claim.drop() } else { claim.hold(isOut: isOut, progress, at: now) }
    if let trying, trying.until < now {
      view.costume = trying.before
      self.trying = nil
    }
  }

  /// Tasks done there count here, and the commands are for him.
  private func listen(to told: Told, _ now: Double) {
    let level = progress.level
    if told.tasks != progress.code {
      remember { _ = $0.learn(told.tasks, on: Progress.day(Date())) }
      if progress.level > level && !isPlain && Feature.play.isOpen() { brain.react(.levelup, for: 5, at: now) }
    }
    guard let word = told.word, word.at > heardAt else { return }
    heardAt = word.at
    guard now - word.at < 10 else { return }
    let parts = word.text.split(separator: " ").map(String.init), isOn = parts.last == "on"
    switch parts.first {
    case "wear":
      guard let one = Costume.all.first(where: { $0.id == parts.last }), one.isOpen() else { return }
      if one.needs <= progress.level { return wear(one) }
      trying = (trying?.before ?? view.costume, now + 10)
      view.costume = one
    case "ball": kickOff()
    case "cookie": feed()
    case "battery": battery()
    case "gift": unwrap()
    case "bare": if isBare != isOn { undress() }
    case "alone": goAlone(isOn)
    case "plain": if isPlain != isOn { plain() }
    case "deaf": if isDeaf != isOn { listens() }
    case "focus": if let ends = parts.last.flatMap(Double.init) { setFocus(ends / 1000) }
    default: break
    }
  }

  /// What the mod wrote down since the last time, the most important last.
  @discardableResult
  private func readNotes() -> [News] {
    notes.indices.compactMap { notes[$0].note.isNew() ? notes[$0].news : nil }
  }

  /// Claude is behind another window: he looks in from the side if there is news.
  private func behind(_ now: Double) {
    if isHidden || isSilent || !Feature.peek.isOpen() { return peek.front() }
    // A note that came while Claude was in front was seen there.
    if !peek.isBehind { readNotes() }
    peek.behind(brain.counts, at: now)
    if tick % 5 == 0 { readNotes().forEach { lookIn($0) } }
    if let news = peek.hears(brain.counts) { lookIn(news) }
    if peek.wantsLook(isBusy: brain.isBusy, isHigh: meter.isHigh, at: now),
      let app = NSRunningApplication.runningApplications(withBundleIdentifier: claudeId).first
    { look(app.processIdentifier, nil) }
  }

  private func lookIn(_ news: News, isTrial: Bool = false) {
    // Not into a game or a talk before people.
    if !isTrial && !NSApp.currentSystemPresentationOptions.isDisjoint(with: [.hideDock, .hideMenuBar, .disableProcessSwitching]) { return }
    peek.call(news, at: now, isTrial: isTrial)
    guard peek.since != nil, slide == nil else { return }
    let at = NSEvent.mouseLocation
    let screen = NSScreen.screens.first { NSMouseInRect(at, $0.frame, false) } ?? NSScreen.main
    guard let all = screen?.visibleFrame else { return peek.leave() }
    guest.costume = view.costume
    let size = Delegate.room
    peekPanel.setFrameOrigin(NSPoint(x: all.maxX - size.width, y: (all.minY + all.height * 0.4).rounded()))
    let slide = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.slideIn() }
    RunLoop.main.add(slide, forMode: .common)
    self.slide = slide
    slideIn()
  }

  private func slideIn() {
    guard let since = peek.since, let shown = peek.shown(at: now, isStill: isStill) else {
      slide?.invalidate()
      slide = nil
      peekPanel.orderOut(nil)
      return
    }
    guest.shown = shown
    guest.news = peek.news
    guest.tick = isStill ? 0 : Int((now - since) / 0.15)
    guest.needsDisplay = true
    let at = NSEvent.mouseLocation, corner = peekPanel.frame.origin
    peekPanel.hears(guest.him.contains(NSPoint(x: at.x - corner.x, y: at.y - corner.y)))
    if !peekPanel.isVisible { peekPanel.orderFrontRegardless() }
  }

  /// Opened like from the Dock, so a minimized window comes back as well.
  private func toClaude() {
    peek.leave()
    guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: claudeId) else { return }
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
  }

  /// Off the main thread: the sound system may take its time.
  private func hear() {
    guard !isDeaf, !isHearing, Feature.music.isOpen() else { return }
    isHearing = true
    DispatchQueue.global(qos: .utility).async { [weak self] in
      let isOn = Music.isOn()
      DispatchQueue.main.async {
        guard let self else { return }
        self.isHearing = false
        if !self.isDeaf { self.ear.hear(isOn, at: self.now) }
        self.brain.hasMusic = self.ear.hasMusic
        self.extras.hasMusic = self.ear.hasMusic
      }
    }
  }

  private func dressUp(_ now: Double) {
    extras = isPlain ? Extras() : progress.extras(at: Date(timeIntervalSince1970: now))
    extras.level = progress.level
    extras.hide()
    extras.hasMusic = ear.hasMusic
    extras.isBare = isBare
    extras.minutes = focusEnds > now ? Int(((focusEnds - now) / 60).rounded(.up)) : 0
    if isAlone { extras.pet = 0 }
    if petUntil > now { extras.pet = max(2, extras.pet) }
    // A season or a pet to look at for a moment.
    guard let told, told.isFresh(at: now) else { return }
    if let season = told.look.season { extras.season = season }
    if let part = told.look.part { extras.part = part }
    if let pet = told.look.pet { extras.pet = pet }
    if told.look.hasPumpkin == true { extras.hasPumpkin = true }
  }

  private func show() {
    let beat = isStill ? 0 : tick
    view.mood = toy.pose(over: mood)
    // What he builds he starts from the beginning.
    view.tick = !isStill && Mood.outside.contains(view.mood) ? tick - moodFrom + (brain.isPosing ? 0 : Scene.built) : beat
    view.beat = toy.beat
    view.isLeft = toy.isWalkingLeft
    view.extras = toy.game == nil ? extras : nil
    view.score = toy.game?.score
    view.flying = toy.flying
    view.hasCookie = toy.isOffering(mood)
    view.cookieAt = toy.cookieAt
    let isUp = toy.phase == .home && toy.game == nil && batteryUntil > now
    view.battery = used.flatMap { toy.isHeld ? ($0.percent, $0.limit, 14) : isUp ? ($0.percent, $0.limit, 20) : nil }
    hint.isHidden = hint.stringValue.isEmpty || view.battery != nil || toy.phase != .home || toy.game != nil
    view.needsDisplay = true
    let room = Delegate.room
    panel.setFrameOrigin(
      NSPoint(x: (home.x - toy.dx - room.width).rounded(), y: (home.y + toy.dy).rounded()))
    if !panel.isVisible { panel.orderFrontRegardless() }

    yard.things = extras.yard
    yard.stage = extras.pet
    yard.tick = beat
    yard.hop = hop
    yard.isAsleep = mood == .asleep
    yard.needsDisplay = true
    if yard.things.isEmpty {
      yardPanel.orderOut(nil)
    } else {
      yardPanel.setFrameOrigin(NSPoint(x: home.x - Toy.width - YardView.size.width, y: home.y))
      if !yardPanel.isVisible { yardPanel.orderFrontRegardless() }
    }

    if extras.pet > 0 {
      lead.blocks = leash.blocks(toy, beat, stage: extras.pet, hop: hop, isAsleep: mood == .asleep)
      lead.needsDisplay = true
      leashPanel.setFrameOrigin(NSPoint(x: (home.x - leash.at.x - Leash.toLeft).rounded(), y: (home.y + leash.at.y + Leash.toTop - Leash.side).rounded()))
      // Behind him, so that the leash comes from under him.
      if !leashPanel.isVisible { leashPanel.order(.below, relativeTo: panel.windowNumber) }
    } else {
      leash.settle()
      leashPanel.orderOut(nil)
    }

    let beside = Toy.width + CGFloat(yard.things.count) * YardView.room
    crew.crew.see(told.map { $0.isFresh(at: now) ? $0.helpers : [] } ?? [], room: Int((playRoom + Toy.width - beside - 24) / CrewView.step), at: tick)
    crew.costume = view.costume
    (crew.tick, crew.isStill) = (tick, isStill)
    crew.needsDisplay = true
    if crew.crew.all.isEmpty && crew.crew.extra == 0 {
      crewPanel.orderOut(nil)
    } else {
      crewPanel.setFrameOrigin(NSPoint(x: home.x - beside - CrewView.size.width, y: home.y))
      if !crewPanel.isVisible { crewPanel.orderFrontRegardless() }
    }

    if let game = toy.game, game.phase != .over {
      ball.turn = Int(max(0, game.at.x) / 16)
      ballPanel.setFrameOrigin(
        NSPoint(x: (home.x - game.at.x - BallView.side / 2).rounded(), y: (home.y + game.at.y - BallView.side / 2).rounded()))
      ballPanel.hears(game.isOpen)
      if !ballPanel.isVisible { ballPanel.orderFrontRegardless() }
    } else {
      ballPanel.orderOut(nil)
    }
  }

  // MARK: what he keeps

  private func remember(_ change: (inout Progress) -> Void) {
    change(&progress)
    progress.keep(in: .standard)
    dressUp(now)
  }

  private func reward(_ now: Double) {
    counted = brain.done
    let level = progress.level
    remember { $0.finish(on: Progress.day(Date())) }
    if progress.level > level && !isPlain && Feature.play.isOpen() { brain.react(.levelup, for: 5, at: now) }
  }

  private func unwrap() {
    guard Feature.gifts.isOpen() else { return }
    var found: Accessory?
    remember { found = $0.unwrap(on: Progress.day(Date())) }
    guard let found else { return }
    // What is new he puts on.
    if isBare { undress() }
    brain.react(.cheer, for: Brain.cheerFor, at: now)
    say(local("In it: \(found.title)!", "Drin ist \(found.title)!"))
  }

  /// Said as soon as he is there to say it.
  private func say(_ text: String) { speech = (text, nil) }

  private func focus(_ now: Double) {
    guard focusEnds > 0, focusEnds <= now else { return }
    setFocus(0)
    NSSound(named: "Glass")?.play()
    brain.react(.cheer, for: 5, at: now)
    say(local("Time for a break!", "Zeit für eine Pause!"))
  }
  private func setFocus(_ ends: Double) {
    focusEnds = ends
    UserDefaults.standard.set(ends, forKey: "focusEnds")
    dressUp(now)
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
    if let one = speech {
      let until = one.until ?? now + Delegate.sayFor
      speech = now < until ? (one.text, until) : nil
      if text.isEmpty && speech != nil { text = one.text }
    }
    if text.isEmpty, let told, told.isFresh(at: now) { text = told.words }
    guard hint.stringValue != text else { return }
    hint.stringValue = text
    hint.sizeToFit()
    let width = hint.frame.width + 12
    // Over his middle, or as far to the right as it goes.
    let x = min(Delegate.room.width - Toy.width / 2 - width / 2, Delegate.room.width - width)
    hint.frame = NSRect(x: max(0, x), y: Toy.height + 4, width: width, height: 17)
  }

  /// Between two looks: gone the field, he looks at once.
  private func glance(_ pid: pid_t, _ window: CGRect) {
    guard !isLooking, sight?.corner != nil else { return }
    isLooking = true
    eyes.async { [weak self] in
      guard let self else { return }
      let isThere = self.looker.stillSeesField()
      DispatchQueue.main.async {
        self.isLooking = false
        if !isThere { self.look(pid, window) }
      }
    }
  }

  private func look(_ pid: pid_t, _ window: CGRect?) {
    guard !isLooking else { return }
    isLooking = true
    eyes.async { [weak self] in
      guard let self else { return }
      let found = self.looker.look(pid: pid, isBehind: window == nil)
      DispatchQueue.main.async {
        self.isLooking = false
        if window == nil {
          guard let found, found.page != nil, self.peek.isBehind,
            self.peek.believes(isIdle: !found.isWorking && !found.isAsking && !found.isCompacting, isBusy: self.brain.isBusy)
          else { return }
        }
        self.sight = found
        self.place.see(found?.page, at: Date().timeIntervalSince1970)
        if let window {
          self.chatBox.see(found)
          // The second look right after the first, and off without waiting for the next step.
          if self.chatBox.isUnsure && self.chatBox.isSamePage { self.look(pid, window) }
          if self.chatBox.isGone && !self.toy.isHeld && self.place.isChat(at: Date().timeIntervalSince1970) { self.leave() }
        }
        guard let found else { return }
        let time = Date().timeIntervalSince1970
        if abs(time - self.fiveHoursAt) > 5 { (self.fiveHours, self.fiveHoursAt) = (Told.hours(at: time), time) }
        if let used = found.used { self.usage = (used, found.limit, Date().timeIntervalSince1970) }
        if let used = found.isSpent ? 100 : found.used, let news = self.meter.read(used, at: Date().timeIntervalSince1970) {
          if window == nil {
            self.lookIn(news)
          } else if self.place.isChat(at: Date().timeIntervalSince1970) {
            self.say(news.text)
          }
        }
        let page = found.page ?? "", isCode = Words.isCode(page)
        let mod = Words.session(page).flatMap(self.tale)
        self.brain.see(found, at: Date().timeIntervalSince1970, isTold: mod?.isHis == true)
        guard let window else { return }
        if let mod, mod.isHis {
          self.footing.see(isCode: true, hasBox: found.corner != nil, isAsking: mod.isAsking, at: Date().timeIntervalSince1970)
        } else if isCode && found.corner != nil {
          self.footing.see(isCode: true, hasBox: true, isAsking: false, at: Date().timeIntervalSince1970)
        }
        // A question hides the box for a while; he comes back to the same place.
        if isCode && found.corner == nil { return }
        self.offset = found.corner.map {
          (window.size, CGPoint(x: $0.x - window.minX, y: $0.y - window.minY), (found.boxLeft ?? $0.x - 768) - window.minX)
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
    let boxLeft = offset?.window == window.size ? offset?.boxLeft : nil
    corner.x += window.minX - 12
    corner.y += window.minY
    let top = NSScreen.screens.first?.frame.height ?? 0
    home = NSPoint(x: corner.x.rounded(), y: (top - corner.y).rounded())
    // The message box is 768 points wide at most: that is his field.
    playRoom = min(768, corner.x - window.minX - 16) - Toy.width
    toy.boxLeft = max(0, boxLeft.map { corner.x - window.minX - $0 - Toy.width } ?? playRoom)
  }

  // MARK: menu

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    add(menu, local("Show figure", "Figur zeigen"), #selector(toggle)).state = isHidden ? .off : .on
    if Looker.isTrusted { play(menu) }
    let costumes = NSMenu(), colors = NSMenu()
    for one in Costume.inTurn + Costume.paints {
      let isOpen = one.needs <= progress.level && one.isOpen()
      let name = isOpen ? title(of: one) : !one.isOpen() ? one.riddle : local("\(title(of: one)) (from level \(one.needs))", "\(title(of: one)) (ab Level \(one.needs))")
      let row = add(one.shades == nil ? costumes : colors, name, #selector(choose))
      if !isOpen { row.action = nil }
      row.representedObject = one.id
      row.state = one.id == view.costume.id ? .on : .off
    }
    menu.addItem(withTitle: local("Costume", "Kostüm"), action: nil, keyEquivalent: "").submenu = costumes
    if Feature.play.isOpen() {
      menu.addItem(withTitle: local("Color", "Farbe"), action: nil, keyEquivalent: "").submenu = colors
      menu.addItem(withTitle: standing(), action: nil, keyEquivalent: "")
    }
    if Feature.hours.isOpen() { menu.addItem(withTitle: hours.text, action: nil, keyEquivalent: "") }
    if Feature.throwing.isOpen() {
      let flights = NSMenu()
      for one in Flight.allCases where one.comes.isOpen() {
        let isOpen = one.needs <= progress.level
        let row = add(flights, isOpen ? one.title : local("\(one.title) (from level \(one.needs))", "\(one.title) (ab Level \(one.needs))"), #selector(fly))
        if !isOpen { row.action = nil }
        row.representedObject = one.rawValue
        row.state = one == toy.flight ? .on : .off
      }
      menu.addItem(withTitle: local("Flying", "Fliegen"), action: nil, keyEquivalent: "").submenu = flights
    }
    if Feature.gifts.isOpen() {
      let hat = add(menu, local("Wear hat and present", "Mütze und Geschenk tragen"), #selector(undress))
      hat.state = isBare || isPlain ? .off : .on
      if isPlain { hat.action = nil }
    }
    let pets = NSMenu()
    if progress.pet == 0 {
      pets.addItem(withTitle: local("Comes at level 3", "Kommt mit Level 3"), action: nil, keyEquivalent: "")
      add(pets, local("Try one for a minute", "Eine Minute ausprobieren"), #selector(tryPet)).state = petUntil > now ? .on : .off
    } else {
      add(pets, local("On the leash", "An der Leine"), #selector(takePet)).state = isAlone || isPlain ? .off : .on
      add(pets, local("Without a pet", "Ohne Haustier"), #selector(leavePet)).state = isAlone || isPlain ? .on : .off
    }
    if Feature.pet.isOpen() { menu.addItem(withTitle: local("Pet", "Haustier"), action: nil, keyEquivalent: "").submenu = pets }
    if Feature.gifts.isOpen() {
      let name = Feature.pet.isOpen() ? local("Weather, pet and hats", "Wetter, Haustier und Hüte") : local("Weather and hats", "Wetter und Hüte")
      add(menu, name, #selector(plain)).state = isPlain ? .off : .on
    }
    if let ahead = Feature.ahead() { menu.addItem(withTitle: ahead, action: nil, keyEquivalent: "") }
    menu.addItem(.separator())
    if Looker.isTrusted {
      menu.addItem(withTitle: local("Reactions are on", "Reaktionen sind an"), action: nil, keyEquivalent: "")
      menu.addItem(withTitle: report(), action: nil, keyEquivalent: "")
      let names = sight?.nearby.joined(separator: ", ") ?? ""
      menu.addItem(
        withTitle: local("Buttons there: \(names.prefix(120))", "Knöpfe dort: \(names.prefix(120))"), action: nil, keyEquivalent: "")
      add(menu, local("Copy diagnostics", "Diagnose kopieren"), #selector(copyReport))
    } else {
      add(menu, local("Permission missing: open Accessibility …", "Freigabe fehlt: Bedienungshilfen öffnen …"), #selector(trust))
    }
    if Feature.peek.isOpen() {
      add(menu, local("Look in when Claude is done or needs me", "Reingucken, wenn Claude fertig ist oder mich braucht"), #selector(silence)).state = isSilent ? .off : .on
    }
    add(menu, local("Start at login", "Beim Anmelden starten"), #selector(login)).state =
      SMAppService.mainApp.status == .enabled ? .on : .off
    menu.addItem(.separator())
    let newer = add(menu, isUpdating ? local("Updating …", "Update läuft …") : local("Check for updates", "Nach Update suchen"), #selector(update))
    if isUpdating { newer.action = nil }
    add(menu, local("Quit", "Beenden"), #selector(quit))
  }

  private func play(_ menu: NSMenu) {
    let more = NSMenu()
    if extras.hasGift { add(more, local("Open the present", "Geschenk öffnen"), #selector(open)) }
    if Feature.play.isOpen() {
      add(more, local("Play ball", "Ball spielen"), #selector(kickOff))
      add(more, local("Give a cookie", "Keks geben"), #selector(feed))
    }
    if Feature.music.isOpen() {
      add(more, local("Dance", "Tanzen"), #selector(dance)).state = brain.isDancing(at: now) ? .on : .off
      add(more, local("Dance to my music", "Zu meiner Musik tanzen"), #selector(listens)).state = isDeaf ? .off : .on
    }
    add(more, local("Show battery", "Akku zeigen"), #selector(battery))
    if Feature.photo.isOpen() { add(more, local("Take his photo", "Foto machen"), #selector(photo)) }
    if Feature.peek.isOpen() { add(more, local("Look in from the side", "Am Rand reinschauen"), #selector(trial)) }
    add(more, local("Show all poses", "Alle Posen zeigen"), #selector(demo))
    menu.addItem(withTitle: local("Play", "Spielen"), action: nil, keyEquivalent: "").submenu = more
    guard Feature.play.isOpen() else { return }
    let times = NSMenu()
    for minutes in [15, 25, 45, 60] {
      add(times, local("\(minutes) minutes", "\(minutes) Minuten"), #selector(study)).representedObject = minutes
    }
    if focusEnds > now { add(times, local("Stop", "Beenden"), #selector(study)).representedObject = 0 }
    menu.addItem(withTitle: local("Study together", "Zusammen lernen"), action: nil, keyEquivalent: "").submenu = times
  }

  private func standing() -> String {
    let days = progress.streak(on: Progress.day(Date()))
    let left = Progress.tasks(for: progress.level + 1) - progress.tasks
    return local(
      "Level \(progress.level) · \(left) more to the next · Days in a row: \(days)",
      "Level \(progress.level) · noch \(left) bis zum nächsten · Tage in Folge: \(days)")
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
    case "weihnachten": return local("Santa", one.title)
    case "silvester": return local("New Year", one.title)
    case "pirat": return local("Pirate", one.title)
    case "detektiv": return local("Detective", one.title)
    case _ where one.shades != nil: return local(one.id.capitalized, one.title)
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
  @objc private func choose(_ from: NSMenuItem) {
    isHidden = false
    wear(Costume.named(from.representedObject as? String))
  }
  private func wear(_ one: Costume) {
    trying = nil
    view.costume = one
    UserDefaults.standard.set(view.costume.id, forKey: costumeKey)
  }
  @objc private func fly(_ from: NSMenuItem) { UserDefaults.standard.set(from.representedObject, forKey: "flight") }
  @objc private func demo() {
    isHidden = false
    brain.pose(Mood.showing())
  }
  @objc private func trial() { lookIn(.done, isTrial: true) }
  @objc private func photo() {
    isHidden = false
    let isTaken = Photo.take(view, level: progress.level) != nil
    if isTaken { brain.react(.cheer, for: 2, at: now) }
    say(isTaken ? local("Saved in Pictures/Clawd!", "Liegt in Bilder/Clawd!") : local("That did not work", "Das hat nicht geklappt"))
  }
  @objc private func silence() {
    isSilent.toggle()
    UserDefaults.standard.set(isSilent, forKey: "isSilent")
  }
  @objc private func open() { unwrap() }
  @objc private func kickOff() {
    isHidden = false
    if isStill { return say(local("Too much motion for now", "Bewegung ist am Mac ausgeschaltet")) }
    toy.kickOff()
    hurry()
  }
  @objc private func feed() {
    isHidden = false
    toy.feed()
  }
  @objc private func dance() {
    isHidden = false
    brain.dance(at: now)
  }
  @objc private func tryPet() {
    isHidden = false
    petUntil = petUntil > now ? 0 : now + 60
    dressUp(now)
  }
  @objc private func takePet() {
    isHidden = false
    if isPlain { plain() }
    goAlone(false)
  }
  @objc private func leavePet() { goAlone(true) }
  private func goAlone(_ does: Bool) {
    isAlone = does
    UserDefaults.standard.set(does, forKey: "isAlone")
    dressUp(now)
  }
  @objc private func listens() {
    isDeaf.toggle()
    UserDefaults.standard.set(isDeaf, forKey: "isDeaf")
    if isDeaf { ear.close() }
    brain.hasMusic = ear.hasMusic
    extras.hasMusic = ear.hasMusic
  }
  @objc private func battery() {
    isHidden = false
    if used == nil { return say(local("Claude shows no usage right now", "Claude zeigt gerade keine Nutzung")) }
    batteryUntil = now + 12
  }
  @objc private func study(_ from: NSMenuItem) {
    isHidden = false
    let minutes = from.representedObject as? Int ?? 0
    setFocus(minutes > 0 ? now + Double(minutes) * 60 : 0)
  }
  @objc private func undress() {
    isBare.toggle()
    UserDefaults.standard.set(isBare, forKey: "isBare")
    dressUp(now)
  }
  @objc private func plain() {
    isPlain.toggle()
    UserDefaults.standard.set(isPlain, forKey: "isPlain")
    dressUp(now)
  }
  /// Asks GitHub, and only now: nothing goes out unless the person asks for it.
  @objc private func copyReport() {
    let parts = ProcessInfo.processInfo.operatingSystemVersion
    func word(_ isSo: Bool) -> String { isSo ? local("yes", "ja") : local("no", "nein") }
    let mod = FileManager.default.fileExists(atPath: Delegate.mod.path)
    let lines = [
      "Clawd-Figur \(Update.mine), macOS \(parts.majorVersion).\(parts.minorVersion).\(parts.patchVersion)",
      report(),
      local("Buttons there: ", "Knöpfe dort: ") + (sight?.nearby.prefix(12).joined(separator: ", ") ?? ""),
      local("Code mod installed: ", "Code-Mod installiert: ") + word(mod) + local(", hands him over: ", ", gibt ihn ab: ") + word(told?.isHis == true),
      local("Permission: ", "Freigabe: ") + word(Looker.isTrusted) + local(", usage read: ", ", Nutzung gelesen: ") + word(usage != nil)
        + local(", music: ", ", Musik: ") + word(ear.hasMusic),
    ]
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
  }

  static let mod = URL(fileURLWithPath: Note.folder).deletingLastPathComponent().appendingPathComponent("skills/knolle")

  @objc private func update() {
    isUpdating = true
    Update.find { [weak self] found in
      guard let self else { return }
      isUpdating = false
      let mine = Update.mine
      guard let found else {
        return ask(local("I could not check", "Ich konnte nicht nachsehen"), local("Check your internet connection or have a look on GitHub.", "Prüfe deine Internetverbindung oder sieh auf GitHub nach."),
          [(local("View on GitHub", "Auf GitHub ansehen"), openPage), (local("Later", "Später"), {})])
      }
      guard Update.isNewer(found.version, than: mine) else {
        return ask(local("You already have the latest version", "Du hast schon die neueste Version"), "Version \(mine)", [("OK", {})])
      }
      let view = (local("View on GitHub", "Auf GitHub ansehen"), openPage), later = (local("Later", "Später"), {})
      // Started out of the download folder, the system runs a copy that cannot be replaced.
      let app = Bundle.main.bundleURL
      let canPlace = found.hash != nil && !app.path.contains("/AppTranslocation/")
        && FileManager.default.isWritableFile(atPath: app.deletingLastPathComponent().path)
      ask(local("Clawd \(found.version) is here", "Clawd \(found.version) ist da"),
        canPlace ? local("You have \(mine). He downloads it and starts anew.", "Du hast \(mine). Er lädt sie und startet dann neu.")
          : local("You have \(mine). Move Clawd to your Applications folder, then he can do this himself.", "Du hast \(mine). Leg Clawd in den Ordner Programme, dann kann er das selbst."),
        (canPlace ? [(local("Update now", "Jetzt aktualisieren"), { self.install(found, over: app) })] : []) + [view, later])
    }
  }

  private func install(_ found: Update.Found, over app: URL) {
    isUpdating = true
    Update.install(found, over: app, mod: Delegate.mod) { [weak self] trouble in
      guard let self else { return }
      isUpdating = false
      if trouble != nil {
        return ask(local("The update did not work", "Das Update hat nicht geklappt"), local("The old version stays.", "Die alte Version bleibt."),
          [(local("View on GitHub", "Auf GitHub ansehen"), openPage), (local("Later", "Später"), {})])
      }
      // Started by somebody who waits until this one is gone.
      let next = Process()
      next.executableURL = URL(fileURLWithPath: "/bin/sh")
      next.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; exec /usr/bin/open \"$2\"", "sh", String(getpid()), app.path]
      try? next.run()
      NSApp.terminate(nil)
    }
  }

  private func openPage() { NSWorkspace.shared.open(Update.page) }

  private func ask(_ title: String, _ text: String, _ choices: [(String, () -> Void)]) {
    let alert = NSAlert()
    (alert.messageText, alert.informativeText) = (title, text)
    choices.forEach { alert.addButton(withTitle: $0.0) }
    NSApp.activate(ignoringOtherApps: true)
    let i = alert.runModal().rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
    if choices.indices.contains(i) { choices[i].1() }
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

if let at = CommandLine.arguments.firstIndex(of: "--photo") {
  let one = FigureView(frame: .zero)
  (one.mood, one.costume) = (.wave, .named(CommandLine.arguments[at + 2]))
  save(Photo.picture(one, level: 7), to: CommandLine.arguments[at + 1])
  exit(0)
}

if let at = CommandLine.arguments.firstIndex(of: "--extras") {
  snapshotExtras(to: CommandLine.arguments[at + 1])
  exit(0)
}

if let at = CommandLine.arguments.firstIndex(of: "--leash") {
  snapshotLeash(to: CommandLine.arguments[at + 1])
  exit(0)
}

if let at = CommandLine.arguments.firstIndex(of: "--peek") {
  snapshotPeek(to: CommandLine.arguments[at + 1])
  exit(0)
}

if CommandLine.arguments.contains("--looktest") { lookTest() }

let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
