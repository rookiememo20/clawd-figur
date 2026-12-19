import AppKit

/// What of the tops of these windows can be seen, the front one first.
func tops(_ boxes: [CGRect]) -> [CGRect] {
  var out: [CGRect] = []
  for (i, box) in boxes.enumerated() where box.width > 160 {
    var parts = [(from: box.minX, to: box.maxX)]
    for over in boxes[..<i] where over.minY <= box.minY && over.maxY > box.minY {
      parts = parts.flatMap { one -> [(from: CGFloat, to: CGFloat)] in
        guard over.minX < one.to, over.maxX > one.from else { return [one] }
        return [(one.from, over.minX), (over.maxX, one.to)].filter { $0.0 < $0.1 }
      }
    }
    out += parts.filter { $0.to - $0.from > 90 }.map { CGRect(x: $0.from, y: box.minY, width: $0.to - $0.from, height: 1) }
  }
  return out
}

/// The part of a screen he moves in, y up. The system keeps room for the Dock
/// even where a window fills the screen and hides it; `boxes` count y down from `top`.
func openPart(of screen: CGRect, visible: CGRect, under boxes: [CGRect], top: CGFloat) -> CGRect {
  let bottom = top - screen.minY
  let isFull = boxes.contains {
    $0.minX <= screen.minX + 1 && $0.maxX >= screen.maxX - 1 && abs($0.maxY - bottom) <= 1 && $0.height > screen.height * 0.6
  }
  return isFull ? CGRect(x: screen.minX, y: screen.minY, width: screen.width, height: visible.maxY - screen.minY) : visible
}

/// A picture of him as he is right now. It shows him alone, nothing of the screen.
enum Photo {
  static let side: CGFloat = 1080
  static let papers = [0x2f3e64, 0x5b3a6e, 0x23605a, 0x8a3f3a, 0x3c4a2f]

  static func take(_ him: FigureView, level: Int) -> URL? {
    let folder = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0].appendingPathComponent("Clawd")
    let format = DateFormatter()
    format.locale = Locale(identifier: "en_US_POSIX")
    format.dateFormat = "yyyy-MM-dd HH.mm.ss"
    let file = folder.appendingPathComponent("Clawd \(format.string(from: Date())).png")
    let sheet = picture(him, level: level)
    guard let image = bitmap(sheet), let data = image.representation(using: .png, properties: [:]) else { return nil }
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      try data.write(to: file, options: .withoutOverwriting)
      return file
    } catch { return nil }
  }

  static func picture(_ him: FigureView, level: Int) -> NSView {
    let sheet = PaperView(frame: NSRect(x: 0, y: 0, width: side, height: side))
    sheet.level = level
    let pixel: CGFloat = 30, width = CGFloat(Scene.width) * pixel
    let one = FigureView(frame: NSRect(x: 0, y: 270, width: (side + width) / 2, height: side - 270))
    (one.pixel, one.mood, one.tick, one.beat, one.costume, one.extras) = (pixel, him.mood, him.tick, him.beat, him.costume, him.extras)
    sheet.addSubview(one)
    return sheet
  }

  /// One dot of the file for one point, whatever screen is there.
  private static func bitmap(_ sheet: NSView) -> NSBitmapImageRep? {
    guard
      let image = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(side), pixelsHigh: Int(side), bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
    else { return nil }
    sheet.cacheDisplay(in: sheet.bounds, to: image)
    return image
  }
}

final class PaperView: NSView {
  var level = 1
  override func draw(_ dirtyRect: NSRect) {
    func color(_ hex: Int) -> NSColor {
      NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
    color(Photo.papers[level % Photo.papers.count]).setFill()
    bounds.fill()
    NSColor(white: 1, alpha: 0.08).setFill()
    for x in stride(from: CGFloat(36), to: bounds.width, by: 72) {
      for y in stride(from: CGFloat(36), to: bounds.height, by: 72) { NSRect(x: x - 6, y: y - 6, width: 12, height: 12).fill() }
    }
    // What he stands on: the message box.
    color(0xf7f3ec).setFill()
    NSBezierPath(roundedRect: NSRect(x: 110, y: 130, width: bounds.width - 220, height: 140), xRadius: 34, yRadius: 34).fill()
    let words = NSAttributedString(
      string: "Clawd · Level \(level)",
      attributes: [.font: NSFont.systemFont(ofSize: 46, weight: .semibold), .foregroundColor: color(0x6b6459)])
    words.draw(at: NSPoint(x: 160, y: 200 - words.size().height / 2))
  }
}
