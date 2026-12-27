import Foundation

/// What he does under the pointer, and his ball game. Knows no window and no
/// clock: all places are points, counted to the left and up from his place at
/// the message box.
struct Toy {
  static let width = 112.0, height = 88.0
  static let frame = 1.0 / 30
  static let gravity = 1230.0, walk = 90.0
  // Waits in ticks of 0.15 seconds, and how much stroking he needs to feel it.
  static let petTicks = 9, dizzyTicks = 8, angryTicks = 18, clicksIn = 20, tooMany = 5
  // Once there the cookie stays for a while, so it can be reached.
  static let lingerTicks = 14
  static let offerTicks = 4, eatTicks = 11, fullIn = 200, full = 5, roundTicks = 42
  static let stroke = 72.0
  /// From this speed on letting go is a throw, and none is faster than the last.
  static let thrown = 650.0, fastest = 2400.0, trailFor = 0.12
  /// So high over the ground the parachute opens, and how fast he comes down on it.
  static let chuteFrom = 260.0, chuteSpeed = 150.0
  static let jetSpeed = 700.0, wingSpeed = 450.0
  /// On a window he sits for a while, his legs hanging over its edge.
  static let sitTicks = 40, hang = 12.0
  /// Leaping: how far past the border of a screen, how high, and how far before a hurdle.
  static let over = 60.0, leap = 60.0, gap = 30.0
  /// His body within his width, from the right.
  static let body = (right: 14.0, left: 98.0)
  static let ball = 20.0, foot = CGPoint(x: 104, y: 10.5)

  enum Phase { case home, held, fall, sit, dizzy, walk, homing }
  /// The ball goes to the person, and back as it is clicked.
  struct Game {
    enum Phase { case ready, out, lies, back, over }
    var phase = Phase.ready
    var time = 0.0, lasts = 1.0, score = 0
    var at = Toy.foot, from = Toy.foot, to = Toy.foot.x, high = 18.0
    var isOpen: Bool { phase == .out || phase == .lies }
  }
  /// How far he may be carried on the screen under the pointer.
  struct Limits {
    var left: Double, right: Double, up: Double, down: Double
    /// The place on it nearest to his own.
    var edge: Double { min(max(0, right), max(left, right)) }
  }
  /// What stands in his way on the ground, counted like his own place.
  struct Hurdle {
    var left: Double, right: Double, top: Double, bottom: Double
    /// The wider it is, the longer his run-up.
    var gap: Double { Toy.gap + (left - right) / 6 }
  }
  /// The top of a window as far as it can be seen, counted like his own place.
  struct Ledge { var left: Double, right: Double, y: Double }

  private(set) var phase = Phase.home
  private(set) var dx = 0.0, dy = 0.0
  private(set) var game: Game?
  private(set) var tick = 0
  /// Taken by whoever shows them: a finished game, a cookie eaten.
  var score: Int?
  private var speed = 0.0, pace = 0.0, high = 0.0
  /// Sideways, to the left, in points a second.
  private var push = 0.0
  private var trail: [(x: Double, y: Double, at: Double)] = []
  /// The screen he is on, his own, and whether these are two.
  private var walls: Limits?, own: Limits?, isAway = false
  /// How far to the left the message box reaches that he walks on; not known, it has no end.
  var boxLeft: Double?
  /// What stands on the ground of the screens.
  var hurdles: [Hurdle] = []
  /// What he stands on: the message box, or the bottom of a screen.
  private(set) var floor = 0.0
  /// Where a leap of his own ends.
  private var target: (x: Double, y: Double)?
  /// Where his own way leads, over the border first.
  private var goal: Double { isAway ? walls?.edge ?? 0 : 0 }
  private(set) var hasChute = false
  /// What he has to come down with.
  var flight: Flight? = .chute
  /// What of it is out right now.
  var flying: Flight? {
    let isLetGo = phase == .fall && target == nil && canThrow && flight == .wings && !power.isBouncing
    return phase == .homing || hasChute || isLetGo ? flight : nil
  }
  private var hasBumped = false, hasSat = false
  private var sitUntil = 0
  /// Where he could land, as his window's owner sees them now.
  var ledges: [Ledge] = []
  private var grab: (x: Double, y: Double, isMoved: Bool)?
  private var hasCookie = false
  /// What he can by now: strokes and cookies, and flying.
  var canPlay = true, canThrow = true
  /// Where the cookie is in the hand, once it was pulled away from its place.
  private(set) var cookieAt: CGPoint?
  private var lastAt: CGPoint?
  private var stroked = 0.0
  private var clicks: [Int] = [], eaten: [Int] = []
  private var petUntil = 0, angryUntil = 0, dizzyUntil = 0, kickUntil = 0, roundUntil = 0
  private var eatFrom = -Toy.eatTicks
  private var overSince: Int?, leftAt: Int?

  var isHeld: Bool { phase == .held }
  var isGrabbed: Bool { grab != nil || hasCookie }
  /// What his costume lets him do, and whether that needs the quick clock too.
  var power = Power()
  var needsClock: Bool { isMoving || power.isBusy || (power.isRubber && phase == .held) }
  /// Pressed and not moved: held for a while it is meant for his menu.
  var isPressed: Bool { grab?.isMoved == false && !hasCookie }
  mutating func letBe() { grab = nil }
  /// Whether he needs the quick clock. Dizzy he stands still, but walks on after.
  var isMoving: Bool { (phase != .home && phase != .held) || game != nil }
  var beat: Int { tick - eatFrom }
  var isWalkingLeft: Bool { dx < goal }
  /// Away from home on his own, so it matters what he could land on.
  var isOut: Bool { phase == .fall || phase == .sit }

  func isOnHim(_ at: CGPoint) -> Bool {
    at.x >= dx + 8 && at.x <= dx + Toy.width - 8 && at.y >= dy && at.y <= dy + 56
  }
  func isOnCookie(_ at: CGPoint, _ mood: Mood) -> Bool {
    isOffering(mood) && at.x > 78 && at.x < 120 && at.y > 52 && at.y < Toy.height + 10
  }
  /// Whether a press there is meant for him, not for what lies under him.
  func wants(_ at: CGPoint, _ mood: Mood) -> Bool {
    isGrabbed || (game == nil && (isOnHim(at) || isOnCookie(at, mood)))
  }
  /// The cookie shows as the pointer rests with him.
  func isOffering(_ mood: Mood) -> Bool {
    guard canPlay, game == nil, phase == .home, mood != .wave, let overSince else { return false }
    return tick - overSince >= Toy.offerTicks && beat >= Toy.eatTicks && tick >= roundUntil
  }

  func pose(over mood: Mood) -> Mood {
    if let game {
      if game.phase == .over { return game.score > 0 ? .cheer : .shock }
      return tick < kickUntil ? .kick : .idle
    }
    switch phase {
    case .held: return .held
    case .fall: return flying == nil ? .held : flying == .chute ? .glide : .soar
    case .homing: return .soar
    case .sit: return .perch
    case .dizzy: return .dizzy
    case .walk: return .walk
    case .home: break
    }
    // A question to the person is more important than a cuddle.
    if mood == .wave { return mood }
    if power.blast != nil { return .idle }
    if beat < Toy.eatTicks { return .eat }
    if tick < angryUntil { return .angry }
    if tick < roundUntil { return .round }
    if power.isTired(tick) { return .pant }
    return tick < petUntil ? .petted : mood
  }

  // MARK: pointer

  mutating func point(_ at: CGPoint, _ mood: Mood) {
    guard game == nil, isOnHim(at) || isOnCookie(at, mood) else {
      if game == nil && isOffering(mood) { leftAt = leftAt ?? tick } else { overSince = nil }
      lastAt = nil
      return
    }
    overSince = overSince ?? tick
    leftAt = nil
    // Stroked by the pointer going to and fro over him, not by one pass.
    if let lastAt, grab == nil, isOnHim(at) {
      stroked += abs(at.x - lastAt.x) + abs(at.y - lastAt.y)
      if canPlay && stroked > Toy.stroke && tick >= angryUntil {
        stroked = Toy.stroke
        petUntil = tick + Toy.petTicks
      }
    }
    lastAt = at
  }

  mutating func press(_ at: CGPoint, _ mood: Mood) {
    guard game == nil else { return }
    hasCookie = isOnCookie(at, mood)
    if !hasCookie && isOnHim(at) { grab = (at.x - dx, at.y - dy, false) }
  }

  /// `now` only tells how fast he is moved; the seconds may start anywhere.
  /// `own` is given only where he is over another screen than his own.
  mutating func drag(_ at: CGPoint, _ limits: Limits, own: Limits? = nil, at now: Double = 0) {
    if hasCookie {
      let isPulled = cookieAt != nil || abs(at.x - 100) > 22 || abs(at.y - 77) > 18
      if isPulled { cookieAt = at }
      return
    }
    guard var one = grab else { return }
    let x = at.x - one.x, y = at.y - one.y
    if !one.isMoved {
      guard abs(x - dx) > 6 || abs(y - dy) > 6 else { return }
      one.isMoved = true
      grab = one
      phase = .held
      (hasChute, target) = (false, nil)
      trail = []
      power.stop()
    }
    dx = min(max(x, limits.right), max(limits.left, limits.right))
    dy = min(max(y, limits.down), max(limits.up, limits.down))
    (walls, self.own, isAway) = (limits, own ?? limits, own != nil)
    floor = ground(under: dx + Toy.width / 2)
    trail = trail.filter { now - $0.at < Toy.trailFor } + [(dx, dy, now)]
  }

  mutating func release(_ at: CGPoint, _ mood: Mood, isStill: Bool, at now: Double = 0) {
    if hasCookie {
      // A click gives it, and so does letting go of it over him. Anywhere else
      // it goes back to its place.
      let isGiven = phase == .home && (cookieAt == nil || isOnHim(at))
      hasCookie = false
      cookieAt = nil
      if isGiven { feed() }
      return
    }
    guard let one = grab else { return }
    grab = nil
    if one.isMoved { return isStill ? settle() : drop(at: now) }
    guard canPlay else { return }
    clicks = clicks.filter { tick - $0 < Toy.clicksIn } + [tick]
    if clicks.count >= Toy.tooMany {
      angryUntil = tick + Toy.angryTicks
      petUntil = 0
      clicks = []
    } else if tick >= angryUntil {
      petUntil = tick + Toy.petTicks
      power.fire()
    }
  }

  mutating func feed() {
    eaten = eaten.filter { tick - $0 < Toy.fullIn } + [tick]
    eatFrom = tick
    petUntil = 0
    angryUntil = 0
    if eaten.count >= Toy.full {
      roundUntil = tick + Toy.eatTicks + Toy.roundTicks
      eaten = []
    }
  }

  /// Taken out of the hand, as his window goes away.
  mutating func settle() {
    phase = .home
    grab = nil
    hasCookie = false
    cookieAt = nil
    (dx, dy, speed, high, push, floor) = (0, 0, 0, 0, 0, 0)
    (hasChute, hasBumped, hasSat, isAway) = (false, false, false, false)
    (walls, own, target) = (nil, nil, nil)
    trail = []
    power.stop()
  }

  private mutating func drop(at now: Double) {
    phase = .fall
    high = dy
    (push, speed) = (0, 0)
    (hasChute, hasBumped, hasSat) = (false, false, false)
    // Thrown only by a hand still moving as it lets go.
    let recent = trail.filter { now - $0.at < Toy.trailFor }
    if canThrow, let from = recent.first, let to = recent.last, to.at - from.at >= 0.02 {
      let x = (to.x - from.x) / (to.at - from.at), y = (to.y - from.y) / (to.at - from.at)
      let fast = (x * x + y * y).squareRoot()
      if fast >= Toy.thrown {
        let part = min(1, Toy.fastest / fast)
        (push, speed) = (x * part, -y * part)
        power.throwOff(tick)
        if power.isBouncing { (push, speed) = (x / fast * power.speed(tick), -y / fast * power.speed(tick)) }
      }
    }
    trail = []
    // From under his place he leaps up to it.
    if dy < 0 && !isAway && !power.isBouncing && isAtBox(dx + Toy.width / 2) { speed = min(speed, -(2 * Toy.gravity * (40 - dy)).squareRoot()) }
  }

  // MARK: his way home

  /// The bottom of his own screen; about as high as the message box, it is none.
  private var low: Double {
    guard boxLeft != nil, let own, own.down < -20 else { return 0 }
    return own.down
  }
  private func isAtBox(_ middle: Double) -> Bool {
    boxLeft.map { middle >= 0 && middle <= $0 + Toy.width } ?? true
  }
  /// What lies there under him, or under his pet.
  func ground(under middle: Double) -> Double {
    if isAway { return walls?.down ?? 0 }
    return dy >= -1 && isAtBox(middle) ? 0 : low
  }

  /// The next hurdle ahead, with all that stand too close behind it to land between.
  private func hurdle(_ isLeft: Bool, from x: Double, on ground: Double, in screen: Limits) -> Hurdle? {
    let ahead = hurdles.filter {
      $0.bottom < ground + 100 && $0.top > ground + 12 && $0.top < ground + 260 && $0.left - $0.right < 500
        && $0.left > screen.right && $0.right < max(screen.left, screen.right) + Toy.width
        // One he stands in already is behind him.
        && (isLeft ? $0.right >= x + Toy.body.left - 20 : $0.left <= x + Toy.body.right + 20)
    }.sorted { isLeft ? $0.right < $1.right : $0.left > $1.left }
    guard var all = ahead.first else { return nil }
    let room = 2 * Toy.gap + Toy.body.left - Toy.body.right
    for one in ahead.dropFirst() where isLeft ? one.right < all.left + room : one.left > all.right - room {
      all = Hurdle(
        left: max(all.left, one.left), right: min(all.right, one.right), top: max(all.top, one.top),
        bottom: min(all.bottom, one.bottom))
    }
    return all
  }
  /// Where he leaves the ground before it, and where he is back on it.
  private func around(_ one: Hurdle, _ isLeft: Bool) -> (before: Double, behind: Double) {
    let left = one.left + one.gap - Toy.body.right, right = one.right - one.gap - Toy.body.left
    return isLeft ? (right, left) : (left, right)
  }

  private struct Leap { var x: Double, y: Double, over = -Double.infinity, gap = Toy.gap, isCrossing = false }

  /// Over to his own screen, just past the border.
  private func crossing(from edge: Double) -> Leap {
    guard let own else { return Leap(x: 0, y: 0, isCrossing: true) }
    let border = min(max(edge, own.right), max(own.left, own.right))
    var to = Leap(x: border + max(-Toy.over, min(Toy.over, -border)), y: low, isCrossing: true)
    let isLeft = border < 0
    if low < 0, !isAtBox(to.x + Toy.width / 2), let one = hurdle(isLeft, from: isLeft ? -.infinity : .infinity, on: low, in: own) {
      let (before, behind) = around(one, isLeft)
      if isLeft ? to.x > before : to.x < before { (to.x, to.over, to.gap) = (behind, one.top, one.gap) }
    }
    if let boxLeft, isAtBox(to.x + Toy.width / 2) { (to.x, to.y) = (min(max(to.x, 0), max(boxLeft, 0)), 0) }
    return to
  }

  /// Where he walks to now, and the leap from there; none where he is home then.
  private func stage() -> (stop: Double, leap: Leap?) {
    guard let walls, isAway || floor < -1 else { return (0, nil) }
    var stop = walls.edge, to = Leap(x: 0, y: 0)
    if isAway {
      to = crossing(from: stop)
    } else if isAtBox(dx + Toy.width / 2) {
      // From right under the message box.
      return (dx, Leap(x: min(max(dx, 0), max(boxLeft ?? 0, 0)), y: 0))
    } else if dx > 0, let boxLeft {
      (stop, to.x) = (min(dx, boxLeft + 110), max(0, boxLeft - 10))
    } else {
      stop = max(dx, -Toy.width - 20)
    }
    let isLeft = isAway ? stop > dx : dx < 0
    if let one = hurdle(isLeft, from: dx, on: floor, in: walls) {
      let (before, behind) = around(one, isLeft)
      if isLeft ? before < stop : before > stop {
        // Right before the end of his way one leap takes him over both.
        if isLeft ? behind < stop : behind > stop { to = Leap(x: behind, y: floor) }
        stop = isLeft ? max(dx, before) : min(dx, before)
        // Come down close before it, he has less of a run-up.
        let gap = max(8, one.gap - abs(stop - before))
        (to.over, to.gap) = (max(to.over, one.top), to.over == -.infinity ? gap : min(gap, to.gap))
      }
    }
    return (stop, to)
  }

  private mutating func leap(_ to: Leap) {
    var top = max(dy, to.y) + (to.y == dy ? 24 : Toy.leap)
    if to.over > -.infinity {
      // High enough over both its ends, not only in the middle.
      let part = min(0.5, to.gap / max(1, abs(to.x - dx)))
      top = max(top, dy + min(480, (to.over + 12 - dy) / (4 * part * (1 - part))))
    }
    speed = -(2 * Toy.gravity * (top - dy)).squareRoot()
    push = (to.x - dx) / (-speed / Toy.gravity + (2 * (top - to.y) / Toy.gravity).squareRoot())
    (phase, target) = (.fall, (to.x, to.y))
    if to.isCrossing { (walls, isAway) = (own, false) }
  }

  private mutating func walkOn() {
    // From far off he hurries, so that nobody waits for him.
    (phase, push) = (.walk, 0)
    pace = max(Toy.walk, abs(dx - goal) / 5)
  }

  private mutating func headHome() {
    // Home, wherever that is: no border between him and there is in his way. Held to
    // the other screen alone, he was set back to it each time he flew past his place.
    if let there = walls, let own {
      walls = Limits(left: max(0, there.left, own.left), right: min(0, there.right, own.right), up: max(0, there.up, own.up), down: min(0, there.down, own.down))
    }
    (phase, hasChute, isAway) = (.homing, false, false)
  }

  /// Straight to his place, in an arc from above, and gently down on it.
  private mutating func flyHome(_ dt: Double) {
    let x = -dx, y = min(120, abs(dx) / 3) - dy, far = (x * x + y * y).squareRoot()
    if far < 4 { return settle() }
    let fast = max(60, min(flight == .wings ? Toy.wingSpeed : Toy.jetSpeed, far * 2.5)), part = min(1, 6 * dt)
    push += (x / far * fast - push) * part
    speed += (-y / far * fast - speed) * part
    dx += push * dt
    dy -= speed * dt
    // Carried on by the throw he bounces off the sides and the top, never off the ground.
    guard let walls else { return }
    if dx > 0 && dx > walls.left && push > 0 { (dx, push) = (walls.left, push * -0.6) }
    if dx < 0 && dx < walls.right && push < 0 { (dx, push) = (walls.right, push * -0.6) }
    if dy > 0 && dy > walls.up && speed < 0 { (dy, speed) = (walls.up, speed * -0.3) }
    if dy < 0 && dy < walls.down && speed > 0 { (dy, speed) = (walls.down, 0) }
  }

  /// Made of rubber he keeps his speed off every side, as long as it lasts.
  private mutating func bounce(_ dt: Double) {
    guard let walls else { return }
    let fast = power.speed(tick)
    speed += Toy.gravity * 0.4 * dt
    dx += push * dt
    dy -= speed * dt
    floor = ground(under: dx + Toy.width / 2)
    let left = max(walls.left, walls.right), up = max(walls.up, floor)
    var side: Power.Side?
    if dx > left && push > 0 { (dx, push, side) = (left, -push, .left) } else if dx < walls.right && push < 0 { (dx, push, side) = (walls.right, -push, .right) }
    if dy > up && speed < 0 { (dy, speed, side) = (up, -speed, .top) } else if dy < floor && speed > 0 { (dy, speed, side) = (floor, -speed, .bottom) }
    high = dy
    guard let side else { return }
    // Always aslant, so that he comes around everywhere.
    push = (push < 0 ? -1 : 1) * max(abs(push), fast * 0.4)
    speed = (speed < 0 ? -1 : 1) * max(abs(speed), fast * 0.5)
    let part = fast / (push * push + speed * speed).squareRoot()
    (push, speed) = (push * part, speed * part)
    power.bump(side)
  }

  /// One step through the air: off the edges of the screen, on a parachute from
  /// high up, and onto the first window top on his way.
  private mutating func fly(_ dt: Double) {
    if power.isBouncing && target == nil { return bounce(dt) }
    speed += Toy.gravity * dt
    if let to = target {
      dy -= speed * dt
      dx += push * dt
      if speed > 0 && dy <= to.y {
        (dx, dy, floor, target) = (to.x, to.y, to.y, nil)
        walkOn()
      }
      return
    }
    floor = ground(under: dx + Toy.width / 2)
    let flies = canThrow && (flight == .wings || flight == .jet)
    if flies && speed > 0 {
      // Right before he comes down anywhere he turns for home. The faster he is, the earlier; a jetpack starts as the throw is over.
      let near = flight == .jet && speed > 240 && abs(push) < Toy.thrown ? .infinity : 30 + speed * 0.2
      if dy - floor < near || ledge(from: dy, to: dy - near) != nil { return headHome() }
    }
    if canThrow && flight != nil && !hasChute && speed > 240 && dy - floor > Toy.chuteFrom && abs(push) < Toy.thrown { hasChute = true }
    if hasChute {
      speed = max(Toy.chuteSpeed * (flight == .wings ? 2 : 1), speed - 3600 * dt)
      // He steers for home, gently.
      let aim = max(-70, min(70, goal - dx))
      push += (aim - push) * min(1, 2 * dt)
    }
    let before = dy
    dy -= speed * dt
    dx += push * dt
    high = max(high, dy)
    if let walls {
      let left = max(walls.left, walls.right)
      if (dx > left && push > 0) || (dx < walls.right && push < 0) {
        dx = min(max(dx, walls.right), left)
        push *= -0.6
        // On the parachute he only brushes it.
        hasBumped = hasBumped || !hasChute
      }
      if dy > walls.up && speed < 0 {
        dy = max(walls.up, floor)
        speed *= -0.3
      }
    }
    guard speed > 0 else { return }
    if canThrow, !hasSat, !flies, let one = ledge(from: before, to: dy) {
      (phase, dy, push, speed) = (.sit, one.y - Toy.hang, 0, 0)
      (hasChute, hasSat) = (false, true)
      sitUntil = tick + Toy.sitTicks
      return
    }
    guard dy <= floor else { return }
    dy = floor
    if speed > 210 {
      speed *= -0.35
      push *= 0.6
      return
    }
    walkOn()
    if canThrow && (hasBumped || (high - floor > 70 && !hasChute && !hasSat)) {
      phase = .dizzy
      dizzyUntil = tick + Toy.dizzyTicks
    }
    (hasChute, hasBumped) = (false, false)
  }

  private func ledge(from: Double, to: Double) -> Ledge? {
    let middle = dx + Toy.width / 2
    return ledges.filter {
      $0.y > floor + 60 && $0.y <= from + 1 && $0.y >= to && middle > $0.right + 12 && middle < $0.left - 12
        && $0.y <= walls?.up ?? .infinity
    }.max { $0.y < $1.y }
  }

  /// The window he sits on may be moved, and he with it, or be gone.
  private mutating func sitOn() {
    let middle = dx + Toy.width / 2, y = dy + Toy.hang
    let under = ledges.filter { middle > $0.right && middle < $0.left && abs($0.y - y) < 60 }
      .min { abs($0.y - y) < abs($1.y - y) }
    if let under, tick < sitUntil {
      dy = under.y - Toy.hang
    } else {
      // Down again with a hop, this time all the way.
      (phase, high, speed) = (.fall, 0, under == nil ? 0 : -260)
    }
  }

  // MARK: clocks

  mutating func beatOn() {
    tick += 1
    stroked = max(0, stroked - 4)
    if let one = leftAt, tick - one >= Toy.lingerTicks, !hasCookie { (overSince, leftAt) = (nil, nil) }
    if phase == .dizzy && tick >= dizzyUntil { phase = .walk }
    if phase == .sit { sitOn() }
  }

  /// One step of the quick clock. `room` is the width left of him to play in.
  mutating func move(_ dt: Double, room: Double) {
    defer {
      let wasBouncing = power.isBouncing
      power.move(dt, dx, dy, isLoose: phase == .held || (phase == .fall && wasBouncing))
      // Spent, he comes down like after any throw.
      if wasBouncing && !power.isBouncing && phase == .fall { (push, speed) = (push * 0.25, speed * 0.25) }
    }
    if game != nil { return play(dt, room) }
    if phase == .fall {
      fly(dt)
    } else if phase == .homing {
      flyHome(dt)
    } else if phase == .walk {
      let (stop, next) = stage(), far = stop - dx
      dx = abs(far) <= pace * dt ? stop : dx + (far < 0 ? -pace : pace) * dt
      guard dx == stop else { return }
      if let next { leap(next) } else { settle() }
    }
  }

  // MARK: ball

  mutating func kickOff() {
    guard phase == .home, game == nil else { return }
    grab = nil
    game = Game()
  }

  func isOnBall(_ at: CGPoint) -> Bool {
    guard let game, game.isOpen else { return false }
    return abs(at.x - game.at.x) <= 24 && abs(at.y - game.at.y) <= 26
  }

  mutating func hit(_ at: CGPoint) {
    guard var one = game, isOnBall(at) else { return }
    one.score += 1
    one.phase = .back
    (one.time, one.lasts, one.from, one.to) = (0, 0.5, one.at, Toy.foot.x)
    game = one
  }

  /// Each shot goes elsewhere, and is faster than the last.
  private mutating func kick(_ one: inout Game, _ room: Double) {
    kickUntil = tick + 3
    one.phase = .out
    one.time = 0
    one.lasts = max(0.75, 1.7 - Double(one.score) * 0.07)
    one.from = Toy.foot
    one.to = Toy.width + 40 + Double((one.score * 7 + 3) % 11) / 10 * max(0, min(420, room - 24) - 40)
    one.high = 88 + Double(one.score * 5 % 7) * 18
  }

  private mutating func play(_ dt: Double, _ room: Double) {
    guard var one = game else { return }
    one.time += dt
    let part = min(1, one.time / one.lasts)
    switch one.phase {
    case .ready:
      // A window too narrow to play in.
      if one.time >= 0.6 && room >= 104 { kick(&one, room) } else if one.time >= 3 { return game = nil }
    case .out, .back:
      let high = one.phase == .out ? one.high : 35
      one.at = CGPoint(
        x: one.from.x + (one.to - one.from.x) * part,
        y: one.from.y + (Toy.foot.y - one.from.y) * part + 4 * high * part * (1 - part))
      if part == 1 && one.phase == .back {
        kick(&one, room)
      } else if part == 1 {
        (one.phase, one.time) = (.lies, 0)
      }
    case .lies:
      one.at.y = Toy.foot.y + abs(sin(one.time * 9)) * 18 * max(0, 1 - one.time * 2)
      if one.time >= 0.8 { (one.phase, one.time) = (.over, 0) }
    case .over:
      if one.time >= 2.2 {
        score = one.score
        return game = nil
      }
    }
    game = one
  }
}
