import SwiftUI

// MARK: - Symbol cell

struct SymbolCell: View {
    let symbol: String
    let focused: FocusState<String?>.Binding
    let id: String
    let prominent: Bool
    let onPaste: () -> Void

    @State private var hovered = false

    static let invisibleScalars: Set<Unicode.Scalar> = {
        let chars = "\u{200B}\u{200C}\u{200D}\u{2060}\u{FEFF}\u{00AD}"
        return Set(chars.unicodeScalars)
    }()

    var isInvisible: Bool {
        guard !symbol.isEmpty else { return true }
        return symbol.unicodeScalars.allSatisfy { scalar in
            SymbolCell.invisibleScalars.contains(scalar)
                || scalar.properties.isWhitespace
                || scalar.properties.generalCategory == .nonspacingMark
                || scalar.properties.generalCategory == .spacingMark
        }
    }

    private var isFocused: Bool { focused.wrappedValue == id }

    var body: some View {
        Button(action: onPaste) {
            VStack(spacing: 3) {
                Text(symbol)
                    .font(.system(size: isInvisible ? 11 : (prominent ? 26 : 22), weight: .semibold))
                    .foregroundStyle(prominent ? .white : Color(red: 0.08, green: 0.35, blue: 0.18))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .frame(height: 30)
                if isInvisible {
                    Text("(invisible)")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(prominent ? .white.opacity(0.75) : .secondary)
                }
            }
            .frame(width: prominent ? 62 : 56, height: 56)
            .background(cellFill)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(strokeColor, lineWidth: isFocused ? 2.5 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: isFocused ? Color(red: 0.06, green: 0.72, blue: 0.38).opacity(0.5) : .clear, radius: 6, x: 0, y: 3)
        }
        .buttonStyle(.plain)
        .focused(focused, equals: id)
        .onHover { hovered = $0 }
        .help(isInvisible ? "Invisible character (U+\(symbol.unicodeScalars.compactMap { String(format: "%04X", Int($0.value)) }.joined(separator: " "))) — click to copy" : symbol)
    }

    @ViewBuilder
    private var cellFill: some View {
        if prominent {
            LinearGradient(
                colors: [Color(red: 0.20, green: 0.83, blue: 0.45), Color(red: 0.16, green: 0.72, blue: 0.55)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        } else {
            Color.white.opacity(hovered ? 0.55 : 0.75)
        }
    }

    private var strokeColor: Color {
        if isFocused { return Color(red: 0.06, green: 0.72, blue: 0.38) }
        if hovered { return Color(red: 0.30, green: 0.78, blue: 0.45) }
        return Color(red: 0.45, green: 0.72, blue: 0.56).opacity(0.5)
    }
}

// MARK: - Panel view

struct SymbolPanelView: View {

    struct Ref: Hashable {
        let category: String
        let symbol: String
        var id: String { "\(category)::\(symbol)" }
    }

    static let prominentCategories: Set<String> = ["Superscript", "Subscript"]
    static let favoritesKey = "favoriteCategories"

    let library: SymbolLibrary
    let onClose: () -> Void
    let onPaste: (String) -> Void

    @FocusState private var focusedId: String?
    @State private var expanded: Set<String> = ["Superscript", "Subscript", "Common"]
    @State private var statusMessage = ""
    @State private var bannerDismissed = false
    @State private var favorites: Set<String> = SymbolPanelView.loadFavorites()

    var isTrusted: Bool { PasteController.isTrusted() }

    static func loadFavorites() -> Set<String> {
        let stored = UserDefaults.standard.stringArray(forKey: favoritesKey) ?? []
        return Set(stored)
    }

    private func saveFavorites() {
        UserDefaults.standard.set(Array(favorites), forKey: SymbolPanelView.favoritesKey)
    }

    /// Favorited sections move to the top (original relative order preserved within each group).
    var sortedCategories: [SymbolCategory] {
        let favorited = library.categories.filter { favorites.contains($0.name) }
        let rest = library.categories.filter { !favorites.contains($0.name) }
        return favorited + rest
    }

    var visibleRefs: [Ref] {
        sortedCategories.flatMap { cat in
            expanded.contains(cat.name) ? cat.symbols.map { Ref(category: cat.name, symbol: $0) } : []
        }
    }

    var firstVisibleRef: Ref? { visibleRefs.first }

    // MARK: Body

    var body: some View {
        VStack(spacing: 0) {
            header
            if !isTrusted && !bannerDismissed { trustBanner }
            content
            footer
        }
        .frame(width: 560, height: 640)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.955, green: 0.985, blue: 0.960),
                    Color(red: 0.878, green: 0.949, blue: 0.905),
                    Color(red: 0.800, green: 0.910, blue: 0.855)
                ],
                startPoint: .top, endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .onKeyPress(.escape) { onClose(); return .handled }
        .onKeyPress(.upArrow) { moveSelection(by: -1); return .handled }
        .onKeyPress(.downArrow) { moveSelection(by: 1); return .handled }
        .onKeyPress(.leftArrow) { moveSelection(by: -1); return .handled }
        .onKeyPress(.rightArrow) { moveSelection(by: 1); return .handled }
        .onAppear { if focusedId == nil { focusedId = firstVisibleRef?.id } }
    }

    // MARK: Sections

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "sum")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.20, green: 0.83, blue: 0.45), Color(red: 0.16, green: 0.72, blue: 0.55)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text("Symbol Salad")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(Color(red: 0.06, green: 0.32, blue: 0.16))
                Text("\(library.categories.reduce(0) { $0 + $1.symbols.count }) symbols · \(library.categories.count) categories")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(red: 0.30, green: 0.42, blue: 0.34))
            }
            Spacer()
            statusPill
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }

    private var statusPill: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(isTrusted ? Color(red: 0.10, green: 0.72, blue: 0.38) : Color.orange)
                .frame(width: 7, height: 7)
            Text(isTrusted ? "paste ready" : "clipboard only")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(isTrusted ? Color(red: 0.06, green: 0.42, blue: 0.20) : Color(red: 0.62, green: 0.34, blue: 0.05))
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(isTrusted ? Color(red: 0.10, green: 0.72, blue: 0.38).opacity(0.14) : Color.orange.opacity(0.16)))
    }

    private var trustBanner: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "hand.raised.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Auto-paste needs Accessibility permission")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(red: 0.55, green: 0.28, blue: 0.02))
                Text("Symbols copy to the clipboard now. Allow this app in System Settings › Privacy & Security › Accessibility to paste them with Cmd+V.")
                    .font(.system(size: 10))
                    .foregroundStyle(Color(red: 0.50, green: 0.38, blue: 0.18))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Button("Open Settings") { PasteController.openAccessibilitySettings() }
                .controlSize(.small)
            Button("Dismiss") { bannerDismissed = true }
                .controlSize(.small)
                .buttonStyle(.borderless)
        }
        .padding(12)
        .background(Color.yellow.opacity(0.32))
        .overlay(Rectangle().frame(height: 1).foregroundStyle(Color.orange.opacity(0.4)), alignment: .bottom)
    }

    private var content: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(sortedCategories, id: \.name) { cat in
                        categorySection(cat)
                    }
                    Color.clear.frame(height: 12)
                }
                .padding(.horizontal, 12)
                .padding(.top, 4)
            }
            .onChange(of: focusedId) { _, newValue in
                if let newValue, !newValue.isEmpty {
                    withAnimation(.easeOut(duration: 0.18)) {
                        proxy.scrollTo(newValue, anchor: .center)
                    }
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func categorySection(_ cat: SymbolCategory) -> some View {
        let isExpanded = expanded.contains(cat.name)
        let prominent = SymbolPanelView.prominentCategories.contains(cat.name)
        let isFavorite = favorites.contains(cat.name)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Button {
                    toggleExpanded(cat.name)
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(red: 0.30, green: 0.42, blue: 0.34))
                            .frame(width: 18, height: 24)
                        Text(cat.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color(red: 0.06, green: 0.32, blue: 0.16))
                        if prominent {
                            Text("★")
                                .font(.system(size: 11))
                                .foregroundStyle(Color(red: 0.85, green: 0.61, blue: 0.12))
                        }
                        Text("\(cat.symbols.count)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(red: 0.28, green: 0.44, blue: 0.33))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color(red: 0.80, green: 0.87, blue: 0.84).opacity(0.6)))
                        Spacer()
                    }
                    .contentShape(Rectangle())
                    .frame(height: 36)
                    .padding(.horizontal, 10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(isExpanded ? 0.9 : 0.7)))
                }
                .buttonStyle(.plain)

                Button {
                    toggleFavorite(cat.name)
                } label: {
                    Image(systemName: isFavorite ? "star.fill" : "star")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(isFavorite ? Color(red: 0.85, green: 0.61, blue: 0.12) : Color(red: 0.55, green: 0.62, blue: 0.58))
                        .contentShape(Rectangle())
                        .frame(width: 34, height: 34)
                        .background(
                            RoundedRectangle(cornerRadius: 9)
                                .fill(isFavorite ? Color(red: 0.90, green: 0.72, blue: 0.24).opacity(0.18) : Color.white.opacity(0.55))
                        )
                }
                .buttonStyle(.plain)
                .help(isFavorite ? "Remove from favourites" : "Make favourite (moves to the top)")
                .animation(.spring(duration: 0.25), value: isFavorite)
            }

            if isExpanded {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60), spacing: 8)], spacing: 8) {
                    ForEach(cat.symbols, id: \.self) { symbol in
                        let refId = "\(cat.name)::\(symbol)"
                        SymbolCell(symbol: symbol, focused: $focusedId, id: refId, prominent: prominent) {
                            paste(symbol)
                        }
                        .id(refId)
                    }
                }
                .padding(.leading, 14)
                .padding(.bottom, 2)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: favorites)
    }

    private var footer: some View {
        HStack {
            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(red: 0.40, green: 0.30, blue: 0.14))
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else {
                Text("Click a symbol to copy & paste it into the app you're using")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(red: 0.40, green: 0.52, blue: 0.44))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.5))
    }

    // MARK: Actions

    private func toggleExpanded(_ name: String) {
        if expanded.contains(name) { expanded.remove(name) } else { expanded.insert(name) }
    }

    private func toggleFavorite(_ name: String) {
        if favorites.contains(name) { favorites.remove(name) } else { favorites.insert(name) }
        saveFavorites()
    }

    private func moveSelection(by delta: Int) {
        let refs = visibleRefs
        guard !refs.isEmpty else { return }
        guard let current = focusedId, let idx = refs.firstIndex(where: { $0.id == current }) else {
            focusedId = refs.first?.id
            return
        }
        let newIdx = (idx + delta + refs.count) % refs.count
        focusedId = refs[newIdx].id
    }

    private func paste(_ symbol: String) {
        if PasteController.isTrusted() {
            onPaste(symbol)
        } else {
            PasteController.copy(symbol)
            statusMessage = "Copied “\(symbol)” — grant Accessibility permission to auto-paste."
        }
    }
}
