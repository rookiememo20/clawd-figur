import Foundation

/// A web page in the window. A preview beside the chat is one of its own, and can be the larger one.
struct WebPage {
  let url: URL?, frame: CGRect
  private var isContent: Bool { url != nil && url?.isFileURL == false }
  private var isClaude: Bool { isContent && (url?.host == "claude.ai" || url?.host?.hasSuffix(".claude.ai") == true) }
  var isChat: Bool { isClaude && (Words.isChat(url?.path ?? "") || Words.isCode(url?.path ?? "")) }

  /// The chat, unless another page hides all of it; without one the largest. Tells its place in the list.
  static func main(_ pages: [WebPage]) -> Int? {
    func largest(_ all: [Int]) -> Int? {
      all.reduce(nil as Int?) { best, one in
        best.map { pages[$0].frame.width * pages[$0].frame.height >= pages[one].frame.width * pages[one].frame.height } == true ? best : one
      }
    }
    guard let chat = largest(pages.indices.filter { pages[$0].isChat }) else { return largest(Array(pages.indices)) }
    // The app's own frame, a file, holds the chat and hides nothing.
    guard let over = largest(pages.indices.filter { pages[$0].isContent }) else { return chat }
    return pages[over].frame.insetBy(dx: -2, dy: -2).contains(pages[chat].frame) ? over : chat
  }
}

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
    // Of two beside each other the chat's is the left one, however low a panel's is.
    var found = open.first ?? all.first
    if let last = found { found = open.filter { $0.right < last.field.minX }.min { $0.field.minX < $1.field.minX } ?? last }
    let own = found?.field
    found?.side = open.filter { $0.field != own }.map { CGRect(x: $0.field.minX - 10, y: $0.field.minY - 10, width: $0.right - $0.field.minX + 20, height: $0.field.height + 20) }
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

  /// Right below the message box, not in a panel beside it.
  static func isUnder(_ one: CGRect, _ field: CGRect) -> Bool {
    one.midY > field.maxY && one.midY < field.maxY + 90 && one.minX > field.minX - 70 && one.maxX < field.maxX + 150
  }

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
