import Foundation

private let isGerman = Locale.preferredLanguages.first?.hasPrefix("de") ?? false

/// German on a German Mac, English everywhere else.
func local(_ english: String, _ german: String) -> String { isGerman ? german : english }
