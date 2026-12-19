import CryptoKit
import Foundation
import Security

/// Looks on GitHub for a newer version and puts it in place, only when asked to.
/// The old one stays until the new one is complete and checked.
enum Update {
  static let page = URL(
    string: "https://github.com/rookiememo20/clawd-figur"
      + local("#download", "/blob/main/README.de.md#herunterladen"))!
  static let root = URL(string: "https://raw.githubusercontent.com/rookiememo20/clawd-figur/main/downloads/")!
  static let most = 50 * 1024 * 1024

  struct Found: Equatable { var version: String, hash: String? }
  struct Trouble: Error { var what: String }

  static var mine: String {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
  }

  static func isNewer(_ one: String, than other: String) -> Bool {
    one.compare(other, options: .numeric) == .orderedDescending
  }

  static func parse(_ data: Data?) -> Found? {
    guard let data, let all = try? JSONSerialization.jsonObject(with: data) as? [String: [String: String]],
      let version = all["mac"]?["version"], version.range(of: "^[0-9]+([.][0-9]+){1,3}$", options: .regularExpression) != nil
    else { return nil }
    let hash = all["mac"]?["sha256"]
    return Found(version: version, hash: hash?.range(of: "^[0-9a-f]{64}$", options: .regularExpression) == nil ? nil : hash)
  }

  /// The newest version, or nil where it could not be read. Answers on the main thread.
  static func find(_ then: @escaping (Found?) -> Void) {
    let request = URLRequest(url: root.appendingPathComponent("version.json"), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
    URLSession.shared.dataTask(with: request) { data, answer, _ in
      let isFound = (answer as? HTTPURLResponse)?.statusCode == 200
      DispatchQueue.main.async { then(isFound ? parse(data) : nil) }
    }.resume()
  }

  /// Downloads, checks and puts in place. Answers on the main thread, nil where
  /// all went well; the program runs on until it is started again.
  static func install(_ found: Found, over app: URL, mod: URL, _ then: @escaping (Error?) -> Void) {
    let request = URLRequest(url: root.appendingPathComponent("Clawd-Mac.zip"), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 60)
    URLSession.shared.dataTask(with: request) { data, answer, error in
      var trouble = error
      if trouble == nil {
        do {
          guard let data, (answer as? HTTPURLResponse)?.statusCode == 200 else { throw Trouble(what: "download") }
          try place(data, found, over: app, mod: mod)
        } catch { trouble = error }
      }
      DispatchQueue.main.async { then(trouble) }
    }.resume()
  }

  /// Takes only what the list names, and what the maker of this very program signed.
  static func place(_ zip: Data, _ found: Found, over app: URL, mod: URL) throws {
    guard zip.count < most, let hash = found.hash, SHA256.hash(data: zip).map({ String(format: "%02x", $0) }).joined() == hash
    else { throw Trouble(what: "checksum") }
    let files = FileManager.default
    let room = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
    defer { try? files.removeItem(at: room) }
    let packed = room.appendingPathComponent("new.zip")
    try zip.write(to: packed)
    let ditto = Process()
    ditto.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
    ditto.arguments = ["-x", "-k", packed.path, room.path]
    try ditto.run()
    ditto.waitUntilExit()
    let home = room.appendingPathComponent("Clawd-Mac"), next = home.appendingPathComponent("Clawd-Figur.app")
    guard ditto.terminationStatus == 0, isSame(next, as: app),
      let info = NSDictionary(contentsOf: next.appendingPathComponent("Contents/Info.plist")),
      info["CFBundleShortVersionString"] as? String == found.version
    else { throw Trouble(what: "signature") }
    _ = try files.replaceItemAt(app, withItemAt: next)
    // Of use but not needed, so a failure here is no failure.
    if files.fileExists(atPath: mod.path) { renew(mod, from: home.appendingPathComponent("Code-Mod/knolle")) }
  }

  /// The same signature as the one that runs: so it keeps its permission, too.
  static func isSame(_ one: URL, as other: URL) -> Bool {
    var mine: SecStaticCode?, theirs: SecStaticCode?, rule: SecRequirement?
    guard SecStaticCodeCreateWithPath(other as CFURL, [], &mine) == errSecSuccess, let mine,
      SecCodeCopyDesignatedRequirement(mine, [], &rule) == errSecSuccess, let rule,
      SecStaticCodeCreateWithPath(one as CFURL, [], &theirs) == errSecSuccess, let theirs
    else { return false }
    let strict = SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures | kSecCSCheckNestedCode)
    return SecStaticCodeCheckValidity(theirs, strict, rule) == errSecSuccess
  }

  private static func renew(_ mod: URL, from: URL) {
    let files = FileManager.default
    for part in (try? files.subpathsOfDirectory(atPath: from.path)) ?? [] {
      let one = from.appendingPathComponent(part), to = mod.appendingPathComponent(part)
      guard let data = try? Data(contentsOf: one) else { continue }
      try? files.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
      try? data.write(to: to, options: .atomic)
    }
  }
}
