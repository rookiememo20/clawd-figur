import Foundation

/// The message box: its text field and the buttons in a row with it. A preview
/// or another panel beside the chat has fields and buttons of its own, some at
/// the same height, so only what adjoins the field counts.
struct Composer {
  typealias Button = (name: String, frame: CGRect)
  let field: CGRect
  var buttons: [Button] = []
  var right: CGFloat
  /// The message boxes of chats opened beside this one.
  var side: [CGRect] = []

  static func find(_ fields: [CGRect], _ buttons: [Button]) -> Composer? {
    // Lowest first, but one with a send button of its own goes before.
    let all = fields.filter { $0.width > 200 }.sorted { $0.maxY > $1.maxY }
      .map { Composer(around: $0, buttons) }
    let open = all.filter { $0.buttons.contains { Words.isSend($0.name) } }
    var found = open.first ?? all.first
    found?.side = open.dropFirst().map { CGRect(x: $0.field.minX - 10, y: $0.field.minY - 10, width: $0.right - $0.field.minX + 20, height: $0.field.height + 20) }
    return found
  }

  /// The box itself, of all that is around its field from the inside out: the
  /// first to reach past the buttons. Pictures and more lines make it taller.
  func card(_ around: [CGRect]) -> CGRect? {
    around.first { $0.maxX > right + 4 && $0.maxX < right + 40 && $0.contains(field) }
  }

  /// A mod's bar right over the box, exactly as wide. What scrolls by there is not.
  static func isBar(_ one: CGRect, over card: CGRect) -> Bool {
    abs(one.minX - card.minX) < 6 && abs(one.maxX - card.maxX) < 6
      && one.maxY < card.minY + 2 && one.maxY > card.minY - 20 && one.height < 200
  }

  /// What he stands on: the box, or the highest of the bars piled up on it.
  static func top(_ card: CGRect, _ boxes: [CGRect]) -> CGRect {
    var top = card
    while let bar = boxes.first(where: { $0.minY < top.minY && isBar($0, over: top) }) { top = bar }
    return top
  }

  /// In the chat's own column, not in a sidebar or a panel beside it.
  func isInColumn(_ one: CGRect) -> Bool { one.maxX > field.minX - 70 && one.minX < right + 70 }

  /// What stands at the bottom of the window to the left and right of the message box.
  static func low(_ all: [CGRect], on ground: CGFloat, beside box: Composer) -> [CGRect] {
    all.filter {
      $0.maxY > ground - 60 && $0.maxY <= ground + 2 && $0.height < 80 && $0.width > 20
        && ($0.maxX < box.field.minX - 20 || $0.minX > box.right + 60)
    }
  }

  private init(around field: CGRect, _ all: [Button]) {
    self.field = field
    right = field.maxX
    for one in all.sorted(by: { $0.frame.minX < $1.frame.minX }) {
      // Level with the field, however many lines it has grown to.
      let middle = one.frame.midY
      if one.frame.minX < field.minX || middle < field.minY - 20 || middle > field.maxY + 60 { continue }
      if one.frame.minX > right + 40 { break }
      buttons.append(one)
      right = max(right, one.frame.maxX)
    }
  }
}
