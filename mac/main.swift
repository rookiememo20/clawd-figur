import AppKit
import ServiceManagement
import UniformTypeIdentifiers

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
  /// High enough for a battery over a hat, and wide enough for what he says, however small he is.
  private var room: NSSize { NSSize(width: 300 / min(1, zoom), height: 148) }
  /// How large he is; all lengths of his are counted in his own points.
  private var zoom = CGFloat(UserDefaults.standard.object(forKey: "zoom") as? Double ?? 1)
  static let zooms: [(CGFloat, String)] = [(0.75, local("Small", "Klein")), (1, local("Normal", "Normal")), (1.5, local("Large", "Groß"))]
  private static let usageFor = 1800.0, sayFor = 3.5

  private let view = FigureView(frame: .zero)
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
  private let aura = PowerView(frame: NSRect(origin: .zero, size: Power.room))
  private var auraPanel: Pane!
  /// Without his pet, and until when one is here to try.
  private var isAlone = UserDefaults.standard.bool(forKey: "isAlone"), petUntil = 0.0
  private let crew = CrewView(frame: NSRect(origin: .zero, size: CrewView.size))
  /// What the mod says of the session in front, and the last command heard.
  private var told: Told?, toldOf: String?
  private var heardAt = Date().timeIntervalSince1970
  private var claim = Claim(), footing = Footing()
  /// Tried on for a moment: what he wore before, and until when.
  private var trying: (before: Costume, until: Double)?
  private let guest = PeekView(frame: NSRect(origin: .zero, size: PeekView.size))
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
  private var fiveHours: (used: Int, ends: Double)?, week: (used: Int, ends: Double)?, fiveHoursAt = 0.0
  /// Whether his battery shows the week and not the five hours.
  private var isWeek = UserDefaults.standard.bool(forKey: "isWeek")
  /// The five hours he has warned of, and whether he has said how long this answer may take.
  private var warnedFor = 0.0, hasGuessed = false
  private var share = Share(kept: UserDefaults.standard.string(forKey: "weekShare")), sessions = Sessions(), long = Long()
  /// The titles of the Code tab's sessions as they were in front.
  private var names = UserDefaults.standard.dictionary(forKey: "chatNames") as? [String: String] ?? [:]
  private var statusAt = 0.0, failed = 0, isQuizzing = false
  /// What he holds out, and until when; and whether the session in front was at work.
  private var sheet: (file: String?, until: Double) = (nil, 0), wasBusy: String?
  /// News kept back while the person studies.
  private var missed: [News] = []
  private var shortcut: Shortcut!, isKeyOff = UserDefaults.standard.bool(forKey: "isKeyOff"), asked = ""
  private var batteryUntil = 0.0
  private var speech: (text: String, until: Double?)?
  private let voice = Voice()
  /// What a new person is told, one after the other; and whether his menu outlived the hand that opened it.
  private var tour: [String] = [], isLetGo = false
  private static let tour = [
    local("Hi, I am Clawd!", "Hallo, ich bin Clawd!"), local("Hold me down: my menu", "Halt mich gedrückt: mein Menü"),
    local("Right-click: costumes and more", "Rechtsklick: Kostüme und mehr"), local("Drag me up and let go", "Zieh mich hoch und lass los"),
  ]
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
    // Without it ⌘V does nothing where he asks for a text.
    let bar = NSMenu(), edit = NSMenu()
    for (name, what, key) in [("Cut", "cut:", "x"), ("Copy", "copy:", "c"), ("Paste", "paste:", "v"), ("Select all", "selectAll:", "a")] {
      edit.addItem(withTitle: name, action: Selector((what)), keyEquivalent: key)
    }
    bar.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
    NSApp.mainMenu = bar
    let all = NSView(frame: NSRect(origin: .zero, size: room))
    all.autoresizesSubviews = false
    all.addSubview(view)
    all.addSubview(hint)
    panel = Pane(all)
    yardPanel = Pane(yard)
    ballPanel = Pane(ball)
    peekPanel = Pane(guest)
    crewPanel = Pane(crew)
    leashPanel = Pane(lead)
    auraPanel = Pane(aura)
    yard.hasLeash = true
    fit()
    // Who has him already is told only what is new.
    if !UserDefaults.standard.bool(forKey: "hasTour") { tour = UserDefaults.standard.integer(forKey: "tasks") == 0 ? Delegate.tour : [Delegate.tour[1]] }
    Told.tidy()
    guest.onPress = { [weak self] in
      guard let self else { return }
      let link = peek.news == .fresh && Kit.resume.isOn() ? lastChat?.link : nil
      toClaude()
      if let link { openFile(link) }
    }

    view.costume = Costume.named(UserDefaults.standard.string(forKey: costumeKey))
    if view.costume.needs > progress.level || !view.costume.isOpen() { view.costume = .original }
    listen()

    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.title = "▞▚"
    item.button?.toolTip = "Clawd-Figur"
    item.menu = NSMenu()
    item.menu?.delegate = self

    shortcut = Shortcut { [weak self] in self?.offerToAsk() }
    shortcut.turn(!isKeyOff)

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

  /// Every window of his as large as he is.
  private func fit() {
    let sizes = [(panel!, room), (yardPanel!, YardView.size), (ballPanel!, NSSize(width: BallView.side, height: BallView.side)), (crewPanel!, CrewView.size), (leashPanel!, NSSize(width: Leash.side, height: Leash.side)), (auraPanel!, Power.room)]
    for (one, size) in sizes {
      one.setContentSize(NSSize(width: size.width * zoom, height: size.height * zoom))
      one.contentView?.setBoundsSize(size)
    }
    view.setFrameSize(room)
  }

  // MARK: pointer

  private func listen() {
    view.onMove = { [weak self] in self?.point() }
    view.onPress = { [weak self] in
      guard let self else { return }
      boxes = windows()
      toy.press(spot(), mood)
      perform(#selector(openHeld), with: nil, afterDelay: 0.5, inModes: [.common])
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
      NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(openHeld), object: nil)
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
      case .paper: self?.takeSheet()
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
    return CGPoint(x: (home.x - at.x) / zoom, y: (at.y - home.y) / zoom)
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
    let own = on(NSPoint(x: home.x - Toy.width * zoom / 2, y: home.y + 20 * zoom)) ?? (panel.screen ?? NSScreen.main).map(part) ?? .zero
    let tall = used == nil ? Toy.height : CGFloat(14 + Scene.batteryHeight) * pixel
    func limits(_ all: NSRect) -> Toy.Limits {
      Toy.Limits(
        left: (home.x - all.minX) / zoom - Toy.width, right: (home.x - all.maxX) / zoom, up: (all.maxY - home.y) / zoom - tall,
        down: (all.minY - home.y) / zoom)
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
      Toy.Hurdle(left: (home.x - $0.minX) / zoom, right: (home.x - $0.maxX) / zoom, top: (top - $0.minY - home.y) / zoom, bottom: (top - $0.maxY - home.y) / zoom)
    }
  }

  /// The tops of all windows, as far as nothing in front hides them.
  private func ledges() -> [Toy.Ledge] {
    let top = NSScreen.screens.first?.frame.height ?? 0
    return (tops(windows()) + (sight?.side ?? [])).map {
      Toy.Ledge(left: (home.x - $0.minX) / zoom, right: (home.x - $0.maxX) / zoom, y: (top - $0.minY - home.y) / zoom)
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
    if let told, told.isFresh(at: now), let used = told.used { return shown((used, told.limit), isWeek) }
    let last = usage.flatMap { now - $0.at < Delegate.usageFor ? ($0.percent, $0.limit) : nil }
    return sight?.isSpent == true ? (100, last?.1 ?? "") : shown(last, isWeek)
  }
  private func shown(_ last: (percent: Int, limit: String)?, _ isWeek: Bool) -> (percent: Int, limit: String)? {
    Told.shown(last, hours: fiveHours?.used, week: week?.used, isWeek: isWeek)
  }

  // MARK: clocks

  /// Still, the pet waits at home for him.
  private var isLeashMoving: Bool { extras.pet > 0 && !isStill && leash.isMoving(toy) }

  /// The quick clock runs only while he or his pet falls, walks or plays.
  private func hurry() {
    guard toy.needsClock || isLeashMoving, quick == nil else { return }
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
      if !toy.needsClock && !isLeashMoving {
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
    if toy.needsClock || toy.phase != .home { toy.settle() }
    leash.settle()
    for one in [panel, yardPanel, ballPanel, crewPanel, leashPanel, auraPanel] { one?.orderOut(nil) }
  }

  private func step() {
    tick += 1
    if tick % 7 == 1 { item.button?.title = Looker.isTrusted ? "▞▚" : "▞▚ !" }
    let now = now
    focus(now)
    offer(now)
    count(now)
    inquire(now)
    if tick % 33 == 2 { watch(now) }
    if NSEvent.pressedMouseButtons == 0 { isLetGo = true }
    // Let go of, though nobody told him so.
    if toy.isGrabbed && NSEvent.pressedMouseButtons == 0 {
      letGo()
      hurry()
    }
    (toy.canPlay, toy.canThrow) = (Feature.play.isOpen(), Feature.throwing.isOpen())
    toy.power.worn = isStill ? .none : Power.kind(of: view.costume.id)
    toy.flight = .own(progress.level, chosen: UserDefaults.standard.object(forKey: "flight") as? Int)
    // In the hand he stays, whatever comes to the front.
    if !toy.isHeld {
      guard let app = NSWorkspace.shared.frontmostApplication else { return leave() }
      guard app.bundleIdentifier == claudeId else {
        leave()
        return behind(now)
      }
      peek.front()
      if tick % 7 == 5, readNotes().contains(where: { $0.news == .fresh }) { goOn() }
      guard !isHidden, let window = window(of: app.processIdentifier) else { return leave() }

      // Hidden, he looks out for the box more often, to be back at once.
      if tick % 5 == 0 || chatBox.isUnsure || (chatBox.isGone && tick % 2 == 0) {
        look(app.processIdentifier, window)
      }
      let session = place.code(at: now)
      told = session.flatMap(tale)
      toldOf = session
      guard place.isChat(at: now) || told?.isHere(isOut: isOut, at: now) == true else { return leave() }
      // The chat is hidden behind a file or a picture: he does not stand on it.
      if chatBox.isGone { return leave() }
      front = (app.processIdentifier, window)
      move(over: window)
    }
    if let told { listen(to: told, now) }
    if let told, told.isFresh(at: now) {
      if !told.isBusy, wasBusy == toldOf { serve(Result.best(told)) }
      wasBusy = told.isBusy ? toldOf : nil
    }
    if tick % 7 == 4 { follow() }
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
    if brain.done > counted {
      reward(now)
      serve(nil)
    }
    if tick % 7 == 3 { hear() }
    if tick % 7 == 1 { dressUp(now) }
    if tick % 7 == 2 { foretell(now) }
    guide()
    tell(now)
    show()
    point()
  }

  /// The time with Claude in front; after five minutes without mouse and keyboard nobody is there.
  private func count(_ now: Double) {
    let isThere = !isHidden && NSWorkspace.shared.frontmostApplication?.bundleIdentifier == claudeId
      && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) < 300
    let words = hours.pass(isCode: isThere ? sight?.page.map(Words.isCode) : nil, at: now)
    if let words, Feature.hours.isOpen(), !isStudying { say(words) }
    if tick % 420 == 0 || words != nil { hours.keep(in: .standard) }
  }

  /// A file just being written is no news: what was known of it holds on.
  private func tale(of session: String) -> Told? { Told.of(session) ?? (toldOf == session ? told : nil) }

  /// Tells the mod that he is here, as long as he can be.
  private func offer(_ now: Double) {
    if isHidden || footing.isLost || !Looker.isTrusted { claim.drop() } else { claim.hold(isOut: isOut, progress, off: Kit.modded.filter { !$0.isOn() }, at: now) }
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
    case "week": showWeek(isOn)
    case "focus": if let ends = parts.last.flatMap(Double.init) { setFocus(ends / 1000) }
    default: break
    }
  }

  /// What the mod wrote down since the last time, the most important last.
  @discardableResult
  private func readNotes() -> [(news: News, words: String)] {
    notes.indices.compactMap { notes[$0].note.isNew() ? (notes[$0].news, notes[$0].note.words) : nil }
  }

  /// Claude is behind another window: he looks in from the side if there is news.
  private func behind(_ now: Double) {
    if isHidden || isSilent || !Feature.peek.isOpen() { return peek.front() }
    // A note that came while Claude was in front was seen there.
    if !peek.isBehind { readNotes() }
    peek.behind(brain.counts, at: now)
    if tick % 5 == 0 { readNotes().forEach { lookIn($0.news, $0.words) } }
    if let news = peek.hears(brain.counts) { lookIn(news) }
    if peek.wantsLook(isBusy: brain.isBusy, isHigh: meter.isHigh, at: now),
      let app = NSRunningApplication.runningApplications(withBundleIdentifier: claudeId).first
    { look(app.processIdentifier, nil) }
  }

  private func lookIn(_ news: News, _ words: String = "", isTrial: Bool = false) {
    // Whoever studies is only called where Claude cannot go on alone.
    if !isTrial && isStudying && news != .asks { return missed.append(news) }
    // Not into a game or a talk before people.
    if !isTrial && !NSApp.currentSystemPresentationOptions.isDisjoint(with: [.hideDock, .hideMenuBar, .disableProcessSwitching]) { return }
    var words = words
    if news == .fresh, Kit.resume.isOn(), let last = lastChat {
      words = local("Go on: ", "Weiter mit: ") + last.name
      goOn(isSaid: false)
    }
    peek.call(news, words, at: now, isTrial: isTrial)
    guard peek.since != nil, slide == nil else { return }
    let at = NSEvent.mouseLocation
    let screen = NSScreen.screens.first { NSMouseInRect(at, $0.frame, false) } ?? NSScreen.main
    guard let all = screen?.visibleFrame else { return peek.leave() }
    guest.costume = view.costume
    let size = PeekView.size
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
    guest.words = peek.words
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

  /// One of Claude's own addresses, and only in Claude.
  private func visit(_ link: URL) {
    guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: claudeId) else { return }
    NSWorkspace.shared.open([link], withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration())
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
    extras.hasPaper = hasPaper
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
    view.power = toy.power
    view.look = toy.power.disguise(toy.tick).map { Costume.named($0) }
    view.extras = toy.game == nil && !toy.power.isBouncing ? extras.under(view.look ?? view.costume) : nil
    view.score = toy.game?.score
    view.flying = toy.flying
    view.hasCookie = toy.isOffering(mood)
    view.cookieAt = toy.cookieAt
    let isUp = toy.phase == .home && toy.game == nil && batteryUntil > now
    view.battery = used.flatMap { toy.isHeld ? ($0.percent, $0.limit, 14) : isUp ? ($0.percent, $0.limit, 20) : nil }
    hint.isHidden = hint.stringValue.isEmpty || view.battery != nil || toy.phase != .home || toy.game != nil
    view.needsDisplay = true
    panel.setFrameOrigin(
      NSPoint(x: (home.x - (toy.dx + room.width) * zoom).rounded(), y: (home.y + toy.dy * zoom).rounded()))
    if !panel.isVisible { panel.orderFrontRegardless() }

    aura.blocks = toy.power.isBusy ? toy.power.blocks(toy.dx, toy.dy, toy.tick) : []
    if aura.blocks.isEmpty {
      auraPanel.orderOut(nil)
    } else {
      aura.needsDisplay = true
      auraPanel.setFrameOrigin(NSPoint(x: (home.x - (toy.dx - Power.corner.x + Power.room.width) * zoom).rounded(), y: (home.y + (toy.dy - Power.corner.y) * zoom).rounded()))
      if !auraPanel.isVisible { auraPanel.order(.below, relativeTo: panel.windowNumber) }
    }

    yard.things = extras.yard
    yard.stage = extras.pet
    yard.tick = beat
    yard.hop = hop
    yard.isAsleep = mood == .asleep
    yard.needsDisplay = true
    if yard.things.isEmpty {
      yardPanel.orderOut(nil)
    } else {
      yardPanel.setFrameOrigin(NSPoint(x: home.x - (Toy.width + YardView.size.width) * zoom, y: home.y))
      if !yardPanel.isVisible { yardPanel.orderFrontRegardless() }
    }

    if extras.pet > 0 {
      lead.blocks = leash.blocks(toy, beat, stage: extras.pet, hop: hop, isAsleep: mood == .asleep)
      lead.needsDisplay = true
      leashPanel.setFrameOrigin(NSPoint(x: (home.x - (leash.at.x + Leash.toLeft) * zoom).rounded(), y: (home.y + (leash.at.y + Leash.toTop - Leash.side) * zoom).rounded()))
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
      crewPanel.setFrameOrigin(NSPoint(x: home.x - (beside + CrewView.size.width) * zoom, y: home.y))
      if !crewPanel.isVisible { crewPanel.orderFrontRegardless() }
    }

    if let game = toy.game, game.phase != .over {
      ball.turn = Int(max(0, game.at.x) / 16)
      ballPanel.setFrameOrigin(
        NSPoint(x: (home.x - (game.at.x + BallView.side / 2) * zoom).rounded(), y: (home.y + (game.at.y - BallView.side / 2) * zoom).rounded()))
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
    say(local("Time for a break!", "Zeit für eine Pause!"))
    setFocus(0)
    NSSound(named: "Glass")?.play()
    brain.react(.cheer, for: 5, at: now)
  }
  private var isStudying: Bool { focusEnds > now }
  private func setFocus(_ ends: Double) {
    focusEnds = ends
    UserDefaults.standard.set(ends, forKey: "focusEnds")
    dressUp(now)
    guard !isStudying, let most = missed.max(by: { $0.rawValue < $1.rawValue }) else { return }
    News.summary(missed).map(say)
    missed = []
    lookIn(most)
  }

  /// Once in an answer how much longer it may take, and once in five hours that they will not last.
  private func foretell(_ now: Double) {
    guard !isStudying else { return }
    if let busy = brain.busy(at: now) {
      if !hasGuessed, busy > 30, Kit.waits.isOn(), let left = left(after: busy), left >= 60 {
        hasGuessed = true
        say(Waits.text(left))
      }
    } else {
      hasGuessed = false
    }
    if let fiveHours, Kit.forecast.isOn(), fiveHours.used >= 50, abs(fiveHours.ends - warnedFor) > 600, let end = Forecast.end(fiveHours.used, ends: fiveHours.ends, at: now) {
      warnedFor = fiveHours.ends
      say(Forecast.text(end))
    } else if let week, Kit.share.isOn(), week.used >= 50, week.used < 100, !share.hasTold, let left = todayLeft(now), left <= 0 {
      share.hasTold = true
      UserDefaults.standard.set(share.kept, forKey: "weekShare")
      say(Share.text(left, ends: week.ends))
    } else if Kit.long.isOn(), let told, told.isFresh(at: now), let id = Words.session(sight?.page ?? ""), long.wantsWord(id, told.context) {
      say(Long.text)
    } else if Kit.hang.isOn(), sessions.wantsWord() {
      say(local("A Code chat may be stuck", "Ein Code-Chat hängt vielleicht"))
    } else if Kit.dates.isOn(), case let today = Progress.day(Date(timeIntervalSince1970: now)), UserDefaults.standard.integer(forKey: "dueTold") != today,
      let due = Due.all(on: today).first, due.day <= today + 1
    {
      UserDefaults.standard.set(today, forKey: "dueTold")
      say(due.text(on: today))
    }
  }

  /// How much of the week is left for today.
  private func todayLeft(_ now: Double) -> Int? {
    guard let week else { return nil }
    let before = share.kept, today = Date(timeIntervalSince1970: now)
    share.see(week, on: Progress.day(today))
    if share.kept != before { UserDefaults.standard.set(share.kept, forKey: "weekShare") }
    return share.left(week.used, dayBegan: Calendar.current.startOfDay(for: today).timeIntervalSince1970)
  }

  /// All sessions of the Code tab, also while Claude is not in front.
  private func watch(_ now: Double) {
    let told = Told.all(), here = Words.session(sight?.page ?? "")
    sessions.see(told, front: front == nil ? nil : here, at: now)
    guard let here, let title = sight.map({ Bookmark.plain($0.title) }), !title.isEmpty, names[here] != title else { return }
    names = names.filter { told[$0.key] != nil }
    names[here] = title
    UserDefaults.standard.set(names, forKey: "chatNames")
  }

  /// Claude showed an error: is it Claude itself? Only trouble is worth a word.
  private func inquire(_ now: Double) {
    guard brain.counts.failed != failed else { return }
    failed = brain.counts.failed
    guard Kit.status.isOn(), now - statusAt > Status.again else { return }
    statusAt = now
    Status.find { [weak self] in if $0 == true { self?.say(Status.text(true)) } }
  }
  private func left(after busy: Double) -> Double? { Waits.left(Waits.all(Words.isCode(sight?.page ?? "")), after: busy) }

  private func tell(_ now: Double) {
    var text = ""
    if sight?.corner == nil {
      // Pages change; only a lasting miss is worth a word.
      blindSince = blindSince ?? now
      if now - blindSince! > 8 { text = local("I cannot find the message box", "Ich finde das Eingabefeld nicht") }
    } else {
      blindSince = nil
    }
    // The mod has the first word: what a turn came to, then what he holds out.
    let isTold = told.map { $0.isFresh(at: now) && !$0.isAsking && !$0.words.isEmpty } == true && !isStudying
    if let one = speech, one.until != nil || !isTold {
      let until = one.until ?? now + Delegate.sayFor
      speech = now < until ? (one.text, until) : nil
      if text.isEmpty && speech != nil { text = one.text }
    }
    // Studying, only a question counts, and the answer to a command of the person's.
    if text.isEmpty, let told, told.isFresh(at: now), !isStudying || told.isAsking || now - heardAt < 5 { text = told.words }
    guard hint.stringValue != text else { return }
    hint.stringValue = text
    // However small he is, his words can be read.
    let small = min(1, zoom)
    hint.font = .systemFont(ofSize: 11 / small, weight: .medium)
    hint.sizeToFit()
    let width = hint.frame.width + 12 / small
    // Over his middle, or as far to the right as it goes.
    let x = min(room.width - Toy.width / 2 - width / 2, room.width - width)
    hint.frame = NSRect(x: max(0, x), y: Toy.height + 4, width: width, height: 17 / small)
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
        self.place.see(found?.page, isAway: found?.isAway == true, at: Date().timeIntervalSince1970)
        if let window {
          self.chatBox.see(found, isAsking: found?.page.flatMap(Words.session).flatMap(self.tale)?.isAsking == true)
          // The second look right after the first, and off without waiting for the next step.
          if self.chatBox.isUnsure && self.chatBox.isSamePage { self.look(pid, window) }
          if self.chatBox.isGone && !self.toy.isHeld { self.leave() }
        }
        guard let found else { return }
        let time = Date().timeIntervalSince1970
        if abs(time - self.fiveHoursAt) > 5 { (self.fiveHours, self.week, self.fiveHoursAt) = (Told.hours(at: time), Told.hours(at: time, isWeek: true), time) }
        if let used = found.used { self.usage = (used, found.limit, Date().timeIntervalSince1970) }
        if let used = found.isSpent ? 100 : found.used, let news = self.meter.read(used, at: Date().timeIntervalSince1970) {
          if window == nil {
            self.lookIn(news)
          } else if self.place.isChat(at: Date().timeIntervalSince1970) {
            if self.isStudying { self.missed.append(news) } else { self.say(news.text) }
            if news == .fresh { self.goOn(isSaid: false) }
          }
        }
        let page = found.page ?? "", isCode = Words.isCode(page)
        let mod = Words.session(page).flatMap(self.tale)
        self.brain.see(found, at: Date().timeIntervalSince1970, isTold: mod?.isHis == true)
        if let took = self.brain.took { Waits.keep(took, isCode) }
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
    playRoom = min(768, corner.x - window.minX - 16) / zoom - Toy.width
    toy.boxLeft = max(0, boxLeft.map { (corner.x - window.minX - $0) / zoom - Toy.width } ?? playRoom)
  }

  // MARK: menu

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    add(menu, local("Show figure", "Figur zeigen"), #selector(toggle)).state = isHidden ? .off : .on
    if !Looker.isTrusted { add(menu, local("Permission missing: open Accessibility …", "Freigabe fehlt: Bedienungshilfen öffnen …"), #selector(trust)) }
    if let busy = brain.busy(at: now), busy >= 60 {
      let minutes = Int(busy / 60), left = left(after: busy).map { " · " + Waits.text($0) } ?? ""
      menu.addItem(withTitle: local("Claude has worked for \(minutes) min", "Claude arbeitet seit \(minutes) min") + left, action: nil, keyEquivalent: "")
    }
    if let fiveHours, Kit.forecast.isOn(), let end = Forecast.end(fiveHours.used, ends: fiveHours.ends, at: now) {
      menu.addItem(withTitle: Forecast.text(end), action: nil, keyEquivalent: "")
    }
    if let week, Kit.share.isOn(), let left = todayLeft(now) { menu.addItem(withTitle: Share.text(left, ends: week.ends), action: nil, keyEquivalent: "") }
    let top = Kit.top(), rest = NSMenu()
    for one in Kit.rows where one.isOn() { row(one, top.contains(one) ? menu : rest) }
    if rest.numberOfItems > 0 { menu.addItem(withTitle: local("More", "Mehr"), action: nil, keyEquivalent: "").submenu = rest }
    menu.addItem(.separator())
    if Looker.isTrusted { play(menu) }
    looks(menu)
    settings(menu)
    if let ahead = Feature.ahead() { menu.addItem(withTitle: ahead, action: nil, keyEquivalent: "") }
    menu.addItem(.separator())
    let newer = add(menu, isUpdating ? local("Updating …", "Update läuft …") : local("Check for updates", "Nach Update suchen"), #selector(update))
    if isUpdating { newer.action = nil }
    add(menu, local("Quit", "Beenden"), #selector(quit))
  }

  /// He is held down: only what helps, all of it at once, and the switches for it.
  private func held() -> NSMenu {
    let menu = NSMenu()
    for one in Kit.rows where one.isOn() { row(one, menu) }
    if menu.numberOfItems > 0 { menu.addItem(.separator()) }
    menu.addItem(withTitle: local("On and off", "An und aus"), action: nil, keyEquivalent: "").submenu = switches()
    sizes(menu)
    add(menu, local("Show me around", "Kurze Tour"), #selector(showAround))
    return menu
  }
  @objc private func openHeld() {
    guard toy.isPressed, NSEvent.pressedMouseButtons == 1 else { return }
    toy.letBe()
    let menu = held()
    // Beside him: under the pointer, letting go would choose something.
    let left = home.x - (toy.dx + Toy.width) * zoom - menu.size.width - 6, edge = panel.screen?.visibleFrame.minX ?? 0
    let at = NSPoint(x: left < edge ? home.x - toy.dx * zoom + 6 : left, y: home.y + toy.dy * zoom + menu.size.height)
    isLetGo = false
    // Closed by the very hand that opened it, it comes once more, to stay.
    if !menu.popUp(positioning: nil, at: at, in: nil), !isLetGo { menu.popUp(positioning: nil, at: at, in: nil) }
  }

  private func row(_ one: Kit, _ menu: NSMenu) {
    switch one {
    case .study: times(menu)
    case .chats: chats(menu)
    case .stack: stack(menu)
    case .results: results(menu)
    case .checks: checks(menu)
    case .dates: dates(menu)
    case .cards: cards(menu)
    case .marks: marks(menu)
    case .resume:
      if let last = lastChat, last.link != Bookmark.link(sight?.page) { add(menu, one.title + ": " + last.name, #selector(goTo)).representedObject = last.link }
    case .voice: voices(menu)
    default: break
    }
  }

  private func looks(_ all: NSMenu) {
    let menu = NSMenu()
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
    sizes(menu)
    all.addItem(withTitle: local("Looks", "Aussehen"), action: nil, keyEquivalent: "").submenu = menu
  }

  private func sizes(_ menu: NSMenu) {
    let list = NSMenu()
    for (one, name) in Delegate.zooms {
      let row = add(list, name, #selector(resize))
      row.representedObject = Double(one)
      row.state = one == zoom ? .on : .off
    }
    menu.addItem(withTitle: local("Size", "Größe"), action: nil, keyEquivalent: "").submenu = list
  }
  @objc private func resize(_ from: NSMenuItem) {
    guard let one = from.representedObject as? Double else { return }
    if toy.isMoving || toy.phase != .home { toy.settle() }
    leash.settle()
    zoom = CGFloat(one)
    UserDefaults.standard.set(one, forKey: "zoom")
    fit()
    hint.stringValue = ""
  }

  private func switches() -> NSMenu {
    let switches = NSMenu()
    func turn(_ one: Kit) {
      let row = add(switches, one.title, #selector(turnHelp))
      row.representedObject = one.rawValue
      row.state = one.isOn() ? .on : .off
    }
    Kit.rows.forEach(turn)
    switches.addItem(.separator())
    switches.addItem(withTitle: local("He tells me:", "Er sagt mir Bescheid:"), action: nil, keyEquivalent: "")
    Kit.words.forEach(turn)
    if Feature.peek.isOpen() {
      add(switches, local("Look in when Claude is done or needs me", "Reingucken, wenn Claude fertig ist oder mich braucht"), #selector(silence)).state = isSilent ? .off : .on
    }
    switches.addItem(.separator())
    add(switches, local("Ask Claude about marked text (\(Shortcut.name))", "Markierten Text an Claude geben (\(Shortcut.name))"), #selector(turnKey)).state = isKeyOff ? .off : .on
    return switches
  }

  private func settings(_ all: NSMenu) {
    let menu = NSMenu(), top = NSMenu(), chosen = Kit.top()
    menu.addItem(withTitle: local("On and off", "An und aus"), action: nil, keyEquivalent: "").submenu = switches()

    add(top, local("For studying", "Für Lernen"), #selector(arrange)).representedObject = Kit.learning.map(\.rawValue)
    add(top, local("For coding", "Für Programmieren"), #selector(arrange)).representedObject = Kit.coding.map(\.rawValue)
    add(top, local("As it was", "Wie am Anfang"), #selector(arrange)).representedObject = Kit.first.map(\.rawValue)
    top.addItem(.separator())
    for one in Kit.rows {
      let row = add(top, one.title, #selector(lift))
      row.representedObject = one.rawValue
      row.state = chosen.contains(one) ? .on : .off
    }
    menu.addItem(withTitle: local("At the top of the menu", "Oben im Menü"), action: nil, keyEquivalent: "").submenu = top
    limits(menu)
    add(menu, local("Start at login", "Beim Anmelden starten"), #selector(login)).state =
      SMAppService.mainApp.status == .enabled ? .on : .off
    add(menu, local("Show me around", "Kurze Tour"), #selector(showAround))
    if Looker.isTrusted {
      menu.addItem(.separator())
      menu.addItem(withTitle: local("Reactions are on", "Reaktionen sind an"), action: nil, keyEquivalent: "")
      menu.addItem(withTitle: report(), action: nil, keyEquivalent: "")
      let names = sight?.nearby.joined(separator: ", ") ?? ""
      menu.addItem(
        withTitle: local("Buttons there: \(names.prefix(120))", "Knöpfe dort: \(names.prefix(120))"), action: nil, keyEquivalent: "")
      add(menu, local("Copy diagnostics", "Diagnose kopieren"), #selector(copyReport))
    }
    all.addItem(withTitle: local("Settings", "Einstellungen"), action: nil, keyEquivalent: "").submenu = menu
  }
  @objc private func turnHelp(_ from: NSMenuItem) {
    (from.representedObject as? String).flatMap(Kit.init)?.turn()
    dressUp(now)
  }
  @objc private func lift(_ from: NSMenuItem) { (from.representedObject as? String).flatMap(Kit.init)?.lift() }
  @objc private func arrange(_ from: NSMenuItem) { Kit.keepTop((from.representedObject as? [String] ?? []).compactMap(Kit.init)) }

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
  }

  private func times(_ menu: NSMenu) {
    guard Looker.isTrusted, Feature.play.isOpen() else { return }
    let times = NSMenu()
    for minutes in [15, 25, 45, 60] {
      add(times, local("\(minutes) minutes", "\(minutes) Minuten"), #selector(study)).representedObject = minutes
    }
    if focusEnds > now { add(times, local("Stop", "Beenden"), #selector(study)).representedObject = 0 }
    menu.addItem(withTitle: local("Study together", "Zusammen lernen"), action: nil, keyEquivalent: "").submenu = times
  }

  /// Which limit his battery shows, each with its figure where it is known.
  private func limits(_ menu: NSMenu) {
    let list = NSMenu()
    for (title, week, used) in [(local("5 hours", "5 Stunden"), false, fiveHours?.used), (local("Week", "Woche"), true, week?.used)] {
      let one = add(list, title + (used.map { " (\($0) %)" } ?? ""), #selector(pickLimit))
      one.state = isWeek == week ? .on : .off
      one.representedObject = week
    }
    menu.addItem(withTitle: local("Battery shows", "Akku zeigt"), action: nil, keyEquivalent: "").submenu = list
  }
  @objc private func pickLimit(_ from: NSMenuItem) {
    showWeek(from.representedObject as? Bool == true)
    battery()
  }
  private func showWeek(_ does: Bool) {
    isWeek = does
    UserDefaults.standard.set(does, forKey: "isWeek")
  }

  private func chats(_ menu: NSMenu) {
    watch(now)
    guard !sessions.all.isEmpty else { return }
    let list = NSMenu()
    for one in sessions.all {
      let name = names[one.id] ?? (one.folder.isEmpty ? local("Chat without a name", "Chat ohne Namen") : local("Chat in ", "Chat in ") + one.folder)
      add(list, name + ": " + Sessions.text(one.state, quiet: one.quiet), #selector(goTo)).representedObject = Bookmark.link("/code/" + one.id)
    }
    menu.addItem(withTitle: Sessions.title(sessions.all.map(\.state)), action: nil, keyEquivalent: "").submenu = list
  }

  private func checks(_ menu: NSMenu) {
    let list = NSMenu()
    for (at, one) in Again.allCases.enumerated() {
      if one == .move { list.addItem(.separator()) }
      add(list, one.title, #selector(askAgain)).tag = at
    }
    add(list, local("Move, 2: new chat with what I copied", "Umziehen, 2: neuer Chat mit dem Kopierten"), #selector(moveOver))
    list.addItem(.separator())
    add(list, local("Does Claude have trouble right now?", "Hat Claude gerade eine Störung?"), #selector(askStatus))
    menu.addItem(withTitle: local("Check and move", "Prüfen und umziehen"), action: nil, keyEquivalent: "").submenu = list
  }
  @objc private func askAgain(_ from: NSMenuItem) { copy(Again.allCases[from.tag].draft) }
  private func copy(_ text: String) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
    say(local("Copied: paste it with ⌘V", "Kopiert: mit ⌘V einfügen"))
  }
  @objc private func moveOver() {
    let text = (Shortcut.copied() ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    // Still the request itself: Claude's answer was not copied yet.
    if text.isEmpty || text == Again.move.draft { return say(local("First copy Claude's summary", "Erst Claudes Zusammenfassung kopieren")) }
    hand(text)
  }
  @objc private func askStatus() { Status.find { [weak self] in self?.say(Status.text($0)) } }

  private func stack(_ menu: NSMenu) {
    let list = NSMenu(), all = Stack.all()
    add(list, local("Write down a task …", "Aufgabe aufschreiben …"), #selector(writeTask))
    add(list, local("Add the text I copied", "Kopierten Text aufnehmen"), #selector(addCopied))
    if let last = Stack.taken() { add(list, local("Put back: ", "Zurücklegen: ") + Stack.short(last), #selector(putBack)) }
    if !all.isEmpty { list.addItem(.separator()) }
    for one in all {
      let ways = NSMenu()
      add(ways, local("Copy and take off", "Kopieren und abhaken"), #selector(takeTask)).representedObject = one
      add(ways, local("Open in a new chat", "In neuem Chat öffnen"), #selector(openTask)).representedObject = one
      add(ways, local("Delete the task", "Aufgabe löschen"), #selector(dropTask)).representedObject = one
      list.addItem(withTitle: Stack.short(one), action: nil, keyEquivalent: "").submenu = ways
    }
    menu.addItem(withTitle: Kit.stack.title + (all.isEmpty ? "" : " (\(all.count))"), action: nil, keyEquivalent: "").submenu = list
  }
  @objc private func writeTask() {
    let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 320, height: 66))
    field.usesSingleLineMode = false
    guard enter(local("What should Claude do next?", "Was soll Claude als Nächstes machen?"), "", field, field) else { return }
    put(field.stringValue)
  }
  @objc private func addCopied() { put(Shortcut.copied() ?? "") }
  private func put(_ text: String) {
    say(Stack.add(text) ? local("Noted!", "Notiert!") : local("Nothing new to note", "Nichts Neues zum Notieren"))
  }
  @objc private func putBack() { Stack.taken().map { _ = Stack.add($0, isFirst: true) } }
  @objc private func takeTask(_ from: NSMenuItem) { (from.representedObject as? String).map(take) }
  private func take(_ task: String) {
    Stack.take(task)
    copy(task)
  }
  @objc private func openTask(_ from: NSMenuItem) {
    guard let task = from.representedObject as? String else { return }
    Stack.take(task)
    hand(task)
  }
  @objc private func dropTask(_ from: NSMenuItem) { (from.representedObject as? String).map { Stack.take($0) } }

  /// A small window to type in; false where the person left it.
  private func enter(_ title: String, _ text: String, _ all: NSView, _ first: NSTextField) -> Bool {
    var isDone = false
    ask(title, text, [(local("Save", "Speichern"), { isDone = true }), (local("Cancel", "Abbrechen"), {})], over: (all, first))
    return isDone
  }

  private func dates(_ menu: NSMenu) {
    let list = NSMenu(), away = NSMenu(), today = Progress.day(Date(timeIntervalSince1970: now)), all = Due.all(on: today)
    add(list, local("Enter a date …", "Termin eintragen …"), #selector(enterDate))
    if !all.isEmpty { list.addItem(.separator()) }
    for one in all {
      list.addItem(withTitle: one.text(on: today), action: nil, keyEquivalent: "")
      add(away, one.name, #selector(dropDate)).representedObject = "\(one.day)\t\(one.name)"
    }
    if !all.isEmpty {
      list.addItem(.separator())
      list.addItem(withTitle: local("Remove", "Entfernen"), action: nil, keyEquivalent: "").submenu = away
    }
    menu.addItem(withTitle: Kit.dates.title + (all.first.map { " · " + $0.text(on: today) } ?? ""), action: nil, keyEquivalent: "").submenu = list
  }
  @objc private func enterDate() {
    let box = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 62))
    let field = NSTextField(frame: NSRect(x: 0, y: 36, width: 280, height: 24)), picker = NSDatePicker(frame: NSRect(x: 0, y: 2, width: 280, height: 26))
    field.placeholderString = local("Math exam", "Matheklausur")
    picker.datePickerElements = .yearMonthDay
    picker.dateValue = Date(timeIntervalSince1970: now)
    picker.minDate = picker.dateValue
    [field, picker].forEach(box.addSubview)
    guard enter(local("What is due, and when?", "Was steht an, und wann?"), "", box, field) else { return }
    let name = Stack.short(field.stringValue), today = Progress.day(Date(timeIntervalSince1970: now))
    guard !name.isEmpty else { return }
    let one = Due(day: Progress.day(picker.dateValue), name: name), old = Due.all(on: today)
    if !old.contains(one) { Due.keep(old + [one]) }
    say(one.text(on: today))
  }
  @objc private func dropDate(_ from: NSMenuItem) {
    let today = Progress.day(Date(timeIntervalSince1970: now))
    Due.keep(Due.all(on: today).filter { "\($0.day)\t\($0.name)" != from.representedObject as? String })
  }

  private func results(_ menu: NSMenu) {
    let all = Result.all(Array(Told.all().values))
    guard !all.isEmpty else { return }
    let list = NSMenu()
    for path in all {
      let row = add(list, (path as NSString).lastPathComponent, #selector(openResult))
      row.representedObject = path
      row.toolTip = path
    }
    menu.addItem(withTitle: Kit.results.title, action: nil, keyEquivalent: "").submenu = list
  }
  // The last chat Claude worked in, to come back to.
  private var lastChat: Bookmark? { Bookmark.all(at: "lastChat").first }
  private func follow() {
    guard brain.isBusy, let sight, let link = Bookmark.link(sight.page) else { return }
    let one = Bookmark(link: link, name: Bookmark.name(sight.title))
    // Without a title its name is the time: that of its start is enough.
    guard let last = lastChat, last.link == link, last.name == one.name || Bookmark.plain(sight.title).isEmpty else { return Bookmark.keep([one], at: "lastChat") }
  }
  /// The limit is fresh: he holds out the chat it stopped in.
  private func goOn(isSaid: Bool = true) {
    guard Kit.resume.isOn(), let last = lastChat, last.link != Bookmark.link(sight?.page) else { return }
    sheet = (last.link, now + 600)
    dressUp(now)
    if isSaid && !isStudying { offerSheet() }
  }

  private func voices(_ menu: NSMenu) {
    let list = NSMenu()
    if voice.isReading { add(list, local("Stop reading", "Aufhören"), #selector(hush)) }
    if let toldOf, Told.answer(toldOf) != nil { add(list, local("Claude's last answer here", "Claudes letzte Antwort hier"), #selector(readAnswer)) }
    add(list, local("The text I copied", "Den kopierten Text"), #selector(readCopied))
    menu.addItem(withTitle: Kit.voice.title, action: nil, keyEquivalent: "").submenu = list
  }
  @objc private func hush() { voice.stop() }
  @objc private func readAnswer() { read(toldOf.flatMap { Told.answer($0) }) }
  @objc private func readCopied() { read(Shortcut.copied()) }
  @objc private func readMarked() { read(asked) }
  private func read(_ text: String?) {
    let words = Voice.plain(text ?? "")
    if words.isEmpty { say(local("Copy a text first", "Erst einen Text kopieren")) } else { voice.read(words) }
  }

  @objc private func showAround() {
    isHidden = false
    tour = Delegate.tour
  }
  /// One line at a time, and only where he can be seen saying it.
  private func guide() {
    guard speech == nil, !isStudying, sight?.corner != nil, let one = tour.first else { return }
    tour.removeFirst()
    UserDefaults.standard.set(true, forKey: "hasTour")
    say(one)
  }

  @objc private func openResult(_ from: NSMenuItem) { (from.representedObject as? String).map(openFile) }
  /// A file, or a chat by its address.
  private func openFile(_ path: String) {
    if path.hasPrefix("claude://") { return URL(string: path).map(visit) ?? () }
    guard Result.isThere(path) else { return say(local("The file is gone", "Die Datei ist weg")) }
    let file = URL(fileURLWithPath: path)
    if Result.isShown(path) { NSWorkspace.shared.open(file) } else { NSWorkspace.shared.activateFileViewerSelecting([file]) }
  }

  /// Claude is done: he holds out what was made, and after it the next task.
  private func serve(_ file: String?) {
    sheet = (Kit.results.isOn() ? file : nil, now + 120)
    dressUp(now)
    if !isStudying { offerSheet() }
  }
  private func offerSheet() {
    if let file = sheet.file, file.hasPrefix("claude://") {
      say(local("Click: on with ", "Klick: weiter mit ") + Stack.short(lastChat?.name ?? "", 20))
    } else if let file = sheet.file {
      say(local("Click opens ", "Klick öffnet ") + Stack.short((file as NSString).lastPathComponent, 20))
    } else if hasPaper {
      say(local("Next task: click copies it", "Nächste Aufgabe: Klick kopiert sie"))
    }
  }
  private var hasPaper: Bool { sheet.until > now && (sheet.file != nil || Kit.stack.isOn() && !Stack.all().isEmpty) }
  private func takeSheet() {
    if let file = sheet.file {
      sheet.file = nil
      openFile(file)
      offerSheet()
    } else if let task = Stack.all().first {
      sheet.until = 0
      take(task)
    }
    dressUp(now)
  }

  private func cards(_ menu: NSMenu) {
    let list = NSMenu(), count = Card.all().count
    for (at, one) in Paper.allCases.enumerated() { add(list, one.title, #selector(openPaper)).tag = at }
    list.addItem(.separator())
    add(list, local("Take over copied cards", "Kopierte Karten übernehmen"), #selector(takeCards))
    if count > 0 {
      add(list, local("Quiz me (\(count) cards, 25 minutes)", "Abfragen (\(count) Karten, 25 Minuten)"), #selector(quiz))
      add(list, local("Delete all cards …", "Alle Karten löschen …"), #selector(dropCards))
    }
    menu.addItem(withTitle: local("PDF and study cards", "PDF und Lernkarten"), action: nil, keyEquivalent: "").submenu = list
  }
  /// The file goes to the clipboard, the task into a new chat; the person pastes and sends.
  @objc private func openPaper(_ from: NSMenuItem) {
    guard let file = pickPaper(), let link = Asking.link(Paper.allCases[from.tag].draft) else { return }
    NSPasteboard.general.clearContents()
    NSPasteboard.general.writeObjects([file as NSURL])
    visit(link)
    say(local("Paste the PDF with ⌘V, then send", "PDF mit ⌘V einfügen, dann senden"))
  }
  private func pickPaper() -> URL? {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.pdf]
    NSApp.activate(ignoringOtherApps: true)
    return panel.runModal() == .OK ? panel.url : nil
  }
  @objc private func takeCards() {
    let old = Card.all(), all = Card.join(old, Card.read(Shortcut.copied() ?? ""))
    Card.keep(all)
    let new = all.count - old.count
    say(new == 0 ? local("No new cards in what you copied", "Keine neuen Karten kopiert") : local("\(new) new cards!", new == 1 ? "1 neue Karte!" : "\(new) neue Karten!"))
  }
  @objc private func dropCards() {
    ask(local("Delete all cards?", "Alle Karten löschen?"), local("They cannot be brought back.", "Sie lassen sich nicht zurückholen."), [(local("Keep", "Behalten"), {}), (local("Delete", "Löschen"), { Card.keep([]) })])
  }
  @objc private func quiz() {
    guard !isQuizzing else { return }
    isQuizzing = true
    defer { isQuizzing = false }
    var round = Round(Card.all()), goesOn = true
    let isOwn = !isStudying
    if isOwn { setFocus(now + 25 * 60) }
    while goesOn, isStudying, let one = round.ahead.first {
      let stop = (local("Stop", "Aufhören"), { goesOn = false })
      ask(one.front, local("\(round.right) of \(round.count) known", "\(round.right) von \(round.count) gewusst"), [(local("Show the answer", "Antwort zeigen"), {}), stop])
      guard goesOn else { break }
      var isKnown = false
      ask(one.front, one.back, [(local("I knew it", "Gewusst"), { isKnown = true }), (local("Again later", "Nochmal"), {}), stop])
      guard goesOn else { break }
      let now = round.answer(isKnown)
      Card.keep(Card.all().map { $0.front == now.front ? now : $0 })
    }
    if isOwn && isStudying { setFocus(0) }
    if round.ahead.isEmpty { brain.react(.cheer, for: Brain.cheerFor, at: now) }
    say(local("\(round.right) of \(round.count) known!", "\(round.right) von \(round.count) gewusst!"))
  }

  private func marks(_ menu: NSMenu) {
    let all = Bookmark.all(), here = Bookmark.link(sight?.page), list = NSMenu(), away = NSMenu()
    let this = add(list, local("Remember this chat", "Diesen Chat merken"), #selector(mark))
    this.state = all.contains { $0.link == here } ? .on : .off
    if here == nil { this.action = nil }
    if !all.isEmpty { list.addItem(.separator()) }
    for one in all {
      add(list, one.name, #selector(goTo)).representedObject = one.link
      add(away, one.name, #selector(forget)).representedObject = one.link
    }
    if !all.isEmpty {
      list.addItem(.separator())
      list.addItem(withTitle: local("Remove", "Entfernen"), action: nil, keyEquivalent: "").submenu = away
    }
    menu.addItem(withTitle: local("Bookmarks", "Lesezeichen"), action: nil, keyEquivalent: "").submenu = list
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
    case _ where Costume.english[one.id] != nil: return local(Costume.english[one.id]!, one.title)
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
  @objc private func mark() {
    guard let sight, let link = Bookmark.link(sight.page) else { return }
    let all = Bookmark.all(), rest = all.filter { $0.link != link }
    let isNew = rest.count == all.count
    Bookmark.keep(isNew ? all + [Bookmark(link: link, name: Bookmark.name(sight.title))] : rest)
    say(isNew ? local("Remembered!", "Gemerkt!") : local("Removed", "Entfernt"))
  }
  @objc private func goTo(_ from: NSMenuItem) { (from.representedObject as? String).flatMap { URL(string: $0) }.map(visit) }
  @objc private func forget(_ from: NSMenuItem) { Bookmark.keep(Bookmark.all().filter { $0.link != from.representedObject as? String }) }
  @objc private func turnKey() {
    isKeyOff.toggle()
    UserDefaults.standard.set(isKeyOff, forKey: "isKeyOff")
    shortcut.turn(!isKeyOff)
  }

  /// At the pointer: what to do with the marked text. Another program may take a moment to tell it.
  private func offerToAsk() {
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let marked = Looker.marked()
      DispatchQueue.main.async {
        guard let self else { return }
        self.asked = (marked ?? Shortcut.copied() ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let menu = NSMenu(), start = self.asked.prefix(40).replacingOccurrences(of: "\n", with: " ")
        let kind = marked == nil ? local("Copied: ", "Kopiert: ") : local("Marked: ", "Markiert: ")
        menu.addItem(withTitle: self.asked.isEmpty ? local("Mark or copy a text first", "Erst einen Text markieren oder kopieren") : kind + start + (self.asked.count > 40 ? "…" : ""), action: nil, keyEquivalent: "")
        if !self.asked.isEmpty {
          menu.addItem(.separator())
          for (at, one) in Asking.allCases.enumerated() { self.add(menu, one.title, #selector(self.askClaude)).tag = at }
          if Kit.voice.isOn() { self.add(menu, Kit.voice.title, #selector(self.readMarked)) }
        }
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
      }
    }
  }
  @objc private func askClaude(_ from: NSMenuItem) {
    hand(Asking.allCases[from.tag].draft(asked))
  }
  private func hand(_ draft: String) {
    if let link = Asking.link(draft) { return visit(link) }
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(draft, forType: .string)
    visit(Asking.empty)
    say(local("Too long: paste it with ⌘V", "Zu lang: mit ⌘V einfügen"))
  }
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

  private func ask(_ title: String, _ text: String, _ choices: [(String, () -> Void)], over: (all: NSView, first: NSView)? = nil) {
    let alert = NSAlert()
    (alert.messageText, alert.informativeText) = (title, text)
    choices.forEach { alert.addButton(withTitle: $0.0) }
    if let over {
      alert.accessoryView = over.all
      alert.window.initialFirstResponder = over.first
    }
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
