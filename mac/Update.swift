import Foundation

/// Looks on GitHub for a newer version, only when asked to.
enum Update {
  static let page = URL(
    string: "https://github.com/rookiememo20/clawd-figur"
      + local("#download", "/blob/main/README.de.md#herunterladen"))!
  static let list = URL(
    string: "https://raw.githubusercontent.com/rookiememo20/clawd-figur/main/downloads/version.json")!

  static var mine: String {
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
  }

  static func isNewer(_ one: String, than other: String) -> Bool {
    one.compare(other, options: .numeric) == .orderedDescending
  }

  static func parse(_ data: Data?) -> String? {
    guard let data, let all = try? JSONSerialization.jsonObject(with: data) as? [String: [String: String]]
    else { return nil }
    return all["mac"]?["version"]
  }

  /// The newest version, or nil where it could not be read. Answers on the main thread.
  static func find(_ then: @escaping (String?) -> Void) {
    let request = URLRequest(url: list, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
    URLSession.shared.dataTask(with: request) { data, answer, _ in
      let isFound = (answer as? HTTPURLResponse)?.statusCode == 200
      DispatchQueue.main.async { then(isFound ? parse(data) : nil) }
    }.resume()
  }
}
