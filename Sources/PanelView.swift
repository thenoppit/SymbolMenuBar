import AppKit
import SwiftUI

//  SymbolPanelView — the popover content.
//  Restyled with the shared "Stardew × Mole" tokens from Theme.swift:
//  warm-charcoal panel, cream ink, WARM AMBER primary accent (this app's
//  own colour in the Stardew family — Timber is leafy green, DailyTasks is
//  soft sky blue), berry for the degraded "clipboard only" state. All
//  behaviour (keyboard nav, favourites, expand/collapse, paste flow) is
//  unchanged.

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
                // Symbol glyphs stay on the system font — pixel fonts have
                // no coverage for arbitrary Unicode symbols.
                Text(symbol)
                    .font(Theme.symbol(isInvisible ? 11 : (prominent ? 26 : 22), .semibold))
                    // Cream on a bright amber fill is unreadable; prominent
                    // cells take the dark ink instead.
                    .foregroundStyle(prominent ? Theme.bgTop : Theme.cream)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .frame(height: 30)
                if isInvisible {
                    Text("(invisible)")
                        .font(Theme.body(9, .medium))
                        .foregroundStyle(Theme.creamFaint)
                }
            }
            .frame(width: prominent ? 62 : 56, height: 56)
            .background(cellFill)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radiusCard)
                    .strokeBorder(strokeColor, lineWidth: isFocused ? 2.5 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.radiusCard))
            .shadow(color: isFocused ? Theme.amber.opacity(0.4) : .clear, radius: 6, x: 0, y: 3)
            .scaleEffect(hovered ? 1.04 : 1.0)
            .animation(.easeOut(duration: 0.12), value: hovered)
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
                colors: [Theme.amber, Theme.amberDeep],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        } else {
            Theme.surface.opacity(hovered ? 1.0 : 0.72)
        }
    }

    private var strokeColor: Color {
        if isFocused { return Theme.amber }
        if hovered { return Theme.amber.opacity(0.55) }
        return Theme.stroke.opacity(0.6)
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
            content
            footer
        }
        .frame(width: 560, height: 640)
        .environment(\.colorScheme, .dark)
        .background(Theme.panelGradient)
        .clipShape(RoundedRectangle(cornerRadius: Theme.radiusPanel))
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
            // Pixel Σ logo — same glyph as the menu-bar icon, coloured here.
            Image(nsImage: PixelIcon.coloredIcon(PixelIcon.sigma,
                                                 color: NSColor(Theme.bgTop),
                                                 pointWidth: 22))
                .frame(width: 42, height: 42)
                .background(
                    LinearGradient(
                        colors: [Theme.amber, Theme.amberDeep],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: Theme.radiusCard))
            VStack(alignment: .leading, spacing: 2) {
                Text("Symbol Salad")
                    .font(Theme.display(19, .bold))
                    .foregroundStyle(Theme.cream)
                Text("\(library.categories.reduce(0) { $0 + $1.symbols.count }) symbols · \(library.categories.count) categories")
                    .font(Theme.body(11, .medium))
                    .foregroundStyle(Theme.creamDim)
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
            // Amber is the accent now, so the degraded state moves to berry
            // and stays unmistakably a warning.
            Circle()
                .fill(isTrusted ? Theme.amber : Theme.berry)
                .frame(width: 7, height: 7)
            Text(isTrusted ? "paste ready" : "clipboard only")
                .font(Theme.display(10, .medium))
        }
        .foregroundStyle(isTrusted ? Theme.amber : Theme.berry)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill((isTrusted ? Theme.amber : Theme.berry).opacity(0.16)))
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
                            .font(Theme.symbol(10, .bold))
                            .foregroundStyle(Theme.creamDim)
                            .frame(width: 18, height: 24)
                        Text(cat.name)
                            .font(Theme.body(15, .semibold))
                            .foregroundStyle(Theme.cream)
                        if prominent {
                            Text("★")
                                .font(Theme.body(11, .semibold))
                                .foregroundStyle(Theme.amber)
                        }
                        Text("\(cat.symbols.count)")
                            .font(Theme.body(10, .bold))
                            .foregroundStyle(Theme.cream.opacity(0.75))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Theme.cream.opacity(0.10)))
                        Spacer()
                    }
                    .contentShape(Rectangle())
                    .frame(height: 36)
                    .padding(.horizontal, 10)
                    .background(RoundedRectangle(cornerRadius: Theme.radiusCard)
                        .fill(Theme.surface.opacity(isExpanded ? 1.0 : 0.6)))
                }
                .buttonStyle(.plain)

                Button {
                    toggleFavorite(cat.name)
                } label: {
                    Image(systemName: isFavorite ? "star.fill" : "star")
                        .font(Theme.symbol(16, .semibold))
                        .foregroundStyle(isFavorite ? Theme.amber : Theme.creamFaint)
                        .contentShape(Rectangle())
                        .frame(width: 34, height: 34)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.radiusChip + 1)
                                .fill(isFavorite ? Theme.amber.opacity(0.16) : Theme.surface.opacity(0.6))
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
                    .font(Theme.body(11, .medium))
                    .foregroundStyle(Theme.amber)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else {
                Text("Click a symbol to copy & paste it into the app you're using")
                    .font(Theme.body(11))
                    // creamFaint (0.42) on a dark footer was too dim to read;
                    // creamDim (0.64) keeps it quiet but legible.
                    .foregroundStyle(Theme.creamDim)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Theme.surface.opacity(0.5))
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