import AVFoundation

/// Reads a text aloud with the voice this Mac has. Nothing leaves it.
final class Voice {
  static let most = 20_000
  private let mouth = AVSpeechSynthesizer()
  var isReading: Bool { mouth.isSpeaking }

  func read(_ text: String) {
    stop()
    let one = AVSpeechUtterance(string: text)
    if let isGerman = Voice.isGerman(text) { one.voice = AVSpeechSynthesisVoice(language: isGerman ? "de-DE" : "en-US") }
    mouth.speak(one)
  }
  func stop() { mouth.stopSpeaking(at: .immediate) }

  /// As one would say it: no code, no addresses, no signs of layout.
  static func plain(_ text: String) -> String {
    var all = String(text.prefix(most))
    for (what, with) in [
      ("```[\\s\\S]*?(```|$)", " "), ("!?\\[([^\\]]*)\\]\\([^)]*\\)", "$1"), ("https?://\\S+", " "), ("(?m)^\\s*\\|?[\\s:|-]*-{3,}[\\s:|-]*$", ""),
      ("(?m)^\\s*(#{1,6}|[-*>])\\s+", ""), ("[*`]|__", ""), ("\\|", " "), ("[ \\t]+", " "), ("\\s*\\n\\s*", "\n"),
    ] { all = all.replacingOccurrences(of: what, with: with, options: .regularExpression) }
    return all.trimmingCharacters(in: .whitespacesAndNewlines)
  }
  /// Nil for another language: then the Mac's own voice has to do.
  static func isGerman(_ text: String) -> Bool? {
    let words = text.lowercased().components(separatedBy: CharacterSet.letters.inverted)
    func count(_ all: Set<String>) -> Int { words.filter(all.contains).count }
    let german = count(["der", "die", "das", "und", "ist", "nicht", "ein", "eine", "ich", "du", "mit", "zu", "den", "auf", "für"])
    let english = count(["the", "and", "is", "of", "to", "a", "in", "you", "that", "it", "for", "with", "not", "are", "this"])
    return german == english ? nil : german > english
  }
}
