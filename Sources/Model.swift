import Foundation

struct SymbolCategory: Codable {
    var category: String
    var symbols: [String]

    var name: String { category }
}

struct SymbolLibrary {
    let categories: [SymbolCategory]

    static func load() -> SymbolLibrary {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: "SymbolSalad", withExtension: "json"),
            Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/SymbolSalad.json"),
            Bundle.main.executableURL?.deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("Resources/SymbolSalad.json")
        ]
        for url in candidates.compactMap({ $0 }) {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode([SymbolCategory].self, from: data) {
                return SymbolLibrary(categories: decoded)
            }
        }
        return SymbolLibrary(categories: [])
    }
}
