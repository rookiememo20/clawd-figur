import AppKit

/// Long arms, lightning and the beam, around him wherever he is.
final class PowerView: NSView {
  var blocks: [Block] = []
  override var isFlipped: Bool { true }
  override func draw(_ dirtyRect: NSRect) { paint(blocks, 2, at: .zero) }
}

extension Extras {
  /// What a costume wears on its head itself needs the room there.
  func under(_ one: Costume) -> Extras {
    guard one.coreY < 0 else { return self }
    var rest = self
    rest.hasCrown = false
    if rest.accessory?.isOnHead == true { rest.accessory = nil }
    if rest.part == .night { rest.part = .day }
    return rest
  }
}
