import CoreAudio
import Foundation

/// Whether music plays on this Mac. Asks the system which programs play sound,
/// not what they play; that needs no permission.
enum Music {
  struct Program {
    var id: String
    var plays = false, records = false
  }

  /// Players and browsers. Calls, games and the sounds of the system are none.
  static let players = [
    "com.spotify.client", "com.apple.music", "com.apple.webkit.gpu", "com.apple.safari", "com.google.chrome",
    "org.chromium.chromium", "org.mozilla.", "com.microsoft.edgemac", "com.brave.browser",
    "com.operasoftware.opera", "company.thebrowser.", "com.vivaldi.vivaldi", "org.videolan.vlc", "com.tidal.",
    "com.deezer.", "com.amazon.music", "tv.plex.plexamp", "sh.cider.", "com.github.th-ch.youtube-music",
  ]

  static func isPlaying(_ all: [Program]) -> Bool {
    // Somebody talks: a call is nothing to dance to. The system's own
    // listeners, for Siri and the like, are not a call; FaceTime is.
    let isCall = all.contains { $0.records && (!$0.id.hasPrefix("com.apple.") || $0.id == "com.apple.avconferenced") }
    return !isCall
      && all.contains { one in one.plays && players.contains { one.id.lowercased().hasPrefix($0) } }
  }

  /// Empty before macOS 14.2, which cannot tell the programs apart.
  static func programs() -> [Program] {
    guard #available(macOS 14.2, *) else { return [] }
    let system = AudioObjectID(kAudioObjectSystemObject)
    var at = address(kAudioHardwarePropertyProcessObjectList)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(system, &at, 0, nil, &size) == noErr, size > 0 else { return [] }
    var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
    guard AudioObjectGetPropertyData(system, &at, 0, nil, &size, &ids) == noErr else { return [] }
    return ids.prefix(Int(size) / MemoryLayout<AudioObjectID>.size).compactMap { one in
      let plays = isOn(one, kAudioProcessPropertyIsRunningOutput)
      let records = isOn(one, kAudioProcessPropertyIsRunningInput)
      return plays || records ? Program(id: name(one), plays: plays, records: records) : nil
    }
  }

  private static func address(_ of: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(
      mSelector: of, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
  }
  private static func isOn(_ one: AudioObjectID, _ what: AudioObjectPropertySelector) -> Bool {
    var at = address(what), value: UInt32 = 0, size = UInt32(MemoryLayout<UInt32>.size)
    return AudioObjectGetPropertyData(one, &at, 0, nil, &size, &value) == noErr && value != 0
  }
  @available(macOS 14.2, *)
  private static func name(_ one: AudioObjectID) -> String {
    var at = address(kAudioProcessPropertyBundleID)
    var value: Unmanaged<CFString>?
    var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
    guard AudioObjectGetPropertyData(one, &at, 0, nil, &size, &value) == noErr, let value else { return "" }
    return value.takeRetainedValue() as String
  }
}

extension Music {
  /// As `pmset -g assertions` tells the programs that play sound, by number;
  /// none while somebody talks. For a Mac too old to be asked directly.
  static func playing(_ text: String) -> [Int32] {
    if text.range(of: "webrtc", options: .caseInsensitive) != nil { return [] }
    var found: [Int32] = [], isSound = false
    for line in text.split(separator: "\n") {
      let line = line.trimmingCharacters(in: .whitespaces)
      if line.hasPrefix("Created for PID:") {
        let number = line.dropFirst(16).drop { $0 == " " }.prefix { $0.isNumber }
        if isSound, let id = Int32(number) { found.append(id) }
        continue
      }
      isSound = line.range(of: "^pid [0-9]+[(]coreaudiod[)]", options: .regularExpression) != nil
      if isSound && line.range(of: "microphone|input", options: [.regularExpression, .caseInsensitive]) != nil { return [] }
    }
    return found
  }

  static func isPlayer(_ path: String) -> Bool {
    let names = "Spotify|Music|Safari|Google Chrome|Chromium|Firefox|Microsoft Edge|Brave Browser|Opera|Arc|Dia|Vivaldi|VLC|TIDAL|Deezer|Amazon Music|Plexamp|Cider|YouTube Music"
    return path.range(of: "/(\(names))[.]app/|com[.]apple[.]WebKit[.]GPU", options: [.regularExpression, .caseInsensitive]) != nil
  }

  static func isPlayingOnOlder() -> Bool {
    let ask = Process(), said = Pipe()
    ask.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
    ask.arguments = ["-g", "assertions"]
    (ask.standardOutput, ask.standardError) = (said, FileHandle.nullDevice)
    guard (try? ask.run()) != nil else { return false }
    let text = String(decoding: said.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    ask.waitUntilExit()
    return playing(text).contains { id in
      var path = [CChar](repeating: 0, count: 4096)
      return proc_pidpath(id, &path, UInt32(path.count)) > 0 && isPlayer(String(cString: path))
    }
  }

  static func isOn() -> Bool {
    if #available(macOS 14.2, *) { return isPlaying(programs()) }
    return isPlayingOnOlder()
  }
}

/// Believes it only once it went on for a while, either way.
struct Ear {
  static let after = 3.0
  private(set) var hasMusic = false
  private var since: Double?

  mutating func hear(_ isOn: Bool, at now: Double) {
    guard isOn != hasMusic else { return since = nil }
    let from = since ?? now
    since = from
    if now - from >= Ear.after { (hasMusic, since) = (isOn, nil) }
  }
  mutating func close() { (hasMusic, since) = (false, nil) }
}
