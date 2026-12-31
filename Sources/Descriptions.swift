import Foundation

// MARK: - Hover descriptions
//
// Descriptions live in a COMPANION file (SymbolDescriptions.json, keyed by the
// symbol itself) rather than inside SymbolSalad.json, for one reason:
// SymbolSalad.json stores bare symbol STRINGS in `[String]`, so attaching
// per-symbol text would change the decode shape and break every existing
// install. A sibling file leaves the original loading byte-for-byte untouched.
//
// Tolerance rules, in order of how likely they are to bite:
//   · file absent        -> empty map, panel shows its old bare-glyph tooltip
//   · file malformed     -> empty map, same degradation
//   · symbol not listed  -> nil, and the caller falls back to the category
// None of these is an error path. The library must render either way.

struct SymbolDescriptions {

    private(set) var bySymbol: [String: String] = [:]

    var count: Int { bySymbol.count }
    var isEmpty: Bool { bySymbol.isEmpty }

    /// The same candidate-URL walk SymbolLibrary.load() uses, so the two files
    /// are always found together or missing together.
    private static func candidateURLs() -> [URL] {
        var urls: [URL] = []
        if let u = Bundle.main.url(forResource: "SymbolDescriptions", withExtension: "json") {
            urls.append(u)
        }
        urls.append(Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/SymbolDescriptions.json"))
        if let exe = Bundle.main.executableURL {
            urls.append(exe.deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("Resources/SymbolDescriptions.json"))
        }
        return urls
    }

    static func load() -> SymbolDescriptions {
        for url in candidateURLs() {
            guard let data = try? Data(contentsOf: url) else { continue }
            // A plain [String: String] — tolerant by construction, because any
            // decode failure just means "no descriptions" and we try the next
            // candidate rather than throwing.
            if let decoded = try? JSONDecoder().decode([String: String].self, from: data),
               !decoded.isEmpty {
                return SymbolDescriptions(bySymbol: decoded)
            }
        }
        return SymbolDescriptions(bySymbol: [:])
    }

    func description(for symbol: String) -> String? { bySymbol[symbol] }

    // MARK: Tooltip text

    /// "U+2714" for a single scalar, or the full scalar list for a compound
    /// glyph like CH₄ — prefixing a formula with one codepoint would be a lie.
    static func codepointLabel(_ symbol: String) -> String {
        let scalars = Array(symbol.unicodeScalars)
        guard !scalars.isEmpty else { return "U+—" }
        if scalars.count == 1 {
            return String(format: "U+%04X", scalars[0].value)
        }
        return scalars.map { String(format: "U+%04X", $0.value) }.joined(separator: " ")
    }

    /// The hover text: codepoint, name and usage, then what clicking does.
    /// Shape follows the brief — "U+2714 CHECK MARK — commonly used for
    /// done/ticked items".
    func tooltip(for symbol: String, category: String) -> String {
        let cp = SymbolDescriptions.codepointLabel(symbol)
        let action = symbol.isInvisibleGlyph ? "click to copy" : "click to paste"
        if let d = bySymbol[symbol] {
            return "\(cp)  \(d)  ·  \(action)"
        }
        // No description on file. Say where it lives rather than inventing.
        return "\(cp)  \(category)  ·  \(action)"
    }

    /// The footer line: the description alone, for the panel's info strip.
    func footerLine(for symbol: String, category: String) -> String? {
        guard let d = bySymbol[symbol] else { return nil }
        return "\(SymbolDescriptions.codepointLabel(symbol))  \(d)"
    }
}

// MARK: - Invisible-glyph test, shared by the cell and the tooltip

extension String {
    /// True when every scalar is zero-width, whitespace or a mark — i.e. the
    /// glyph will draw nothing (or nothing of its own) on screen.
    var isInvisibleGlyph: Bool {
        if isEmpty { return true }
        let invisible: Set<Unicode.Scalar> = Set("\u{200B}\u{200C}\u{200D}\u{2060}\u{FEFF}\u{00AD}".unicodeScalars)
        return unicodeScalars.allSatisfy { scalar in
            invisible.contains(scalar)
                || scalar.properties.isWhitespace
                || scalar.properties.generalCategory == .nonspacingMark
                || scalar.properties.generalCategory == .spacingMark
        }
    }
}