import SwiftUI

// MARK: - Press animation
//
// The cell already lifts and glows on hover; a press needs the opposite
// gesture so the click feels physical rather than instantaneous. Kept short
// (0.14 s) and modest (0.94) — this fires on every symbol in a 2,251-glyph
// grid, so anything showier would read as jumpy.

struct SymbolPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

// MARK: - Symbol of the day
//
// Deterministic from the calendar day, and the day is a PARAMETER so a test
// can pin it. A fixture that reads the wall clock would pass or fail depending
// on when it ran, which is how you get a green build that lies.

enum SymbolOfDay {

    /// Symbols worth featuring. Only ones actually present in the library are
    /// used, so this stays honest if the library is ever edited — a pool entry
    /// that does not exist is simply skipped rather than shown as a blank.
    static let pool: [String] = [
        "★", "☆", "☀", "☁", "❄", "☂", "☃", "♠", "♥", "♦", "♣",
        "♪", "♫", "☺", "☯", "⚡", "⚙", "☕", "☘", "⌘", "ℵ",
        "π", "Σ", "Δ", "Ω", "✓", "✔",
    ]

    /// The symbol to feature today. Returns nil only for an empty library.
    static func pick(library: SymbolLibrary,
                     date: Date = Date(),
                     calendar: Calendar = Calendar(identifier: .gregorian)) -> String? {
        let all = library.categories.flatMap { $0.symbols }
        guard !all.isEmpty else { return nil }

        let present = Set(all)
        let candidates = pool.filter { present.contains($0) }
        let source = candidates.isEmpty ? all : candidates
        let day = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        return source[day % source.count]
    }
}

// MARK: - Recent pastes
//
// The last few symbols you actually used, so a symbol you reach for twice a
// day is one click away instead of a search. Plain UserDefaults — no schema,
// no migration, and an empty list on first run is the correct state.

enum RecentPastes {

    static let key = "recentPastes"
    static let limit = 12

    static func load() -> [String] {
        let stored = UserDefaults.standard.stringArray(forKey: key) ?? []
        // Trim on the way in: a list grown by an older, larger limit should
        // shrink quietly rather than overflow the row.
        return Array(stored.prefix(limit))
    }

    static func save(_ list: [String]) {
        UserDefaults.standard.set(Array(list.prefix(limit)), forKey: key)
    }

    /// Most-recent-first, deduped, capped. Pure, so it can be asserted.
    static func recording(_ symbol: String, in list: [String]) -> [String] {
        var out = [symbol]
        out.append(contentsOf: list.filter { $0 != symbol })
        return Array(out.prefix(limit))
    }
}