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
    let category: String
    let descriptions: SymbolDescriptions
    /// Reports the symbol under the cursor (or nil on exit) so the panel's
    /// footer can show what it is. A tooltip alone is not enough: it has a
    /// hover delay, and the brief asks for the description to be readable.
    var onDescribe: ((String?, String) -> Void)? = nil
    /// Per-symbol favourite state. Keyed by the glyph alone, not by
    /// "category::symbol" — the same character in two categories is one
    /// favourite, because what the user reaches for is the glyph.
    let isFavorite: Bool
    var onToggleFavorite: (() -> Void)? = nil
    let onPaste: () -> Void

    @State private var hovered = false

    // The invisibility test lives in Descriptions.swift as String.isInvisibleGlyph
    // so the cell and the tooltip agree on what "invisible" means.
    var isInvisible: Bool { symbol.isInvisibleGlyph }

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
            // Favourite marker. Small and top-right so it never competes with
            // the glyph — a 2,281-cell grid where every cell could carry one.
            .overlay(alignment: .topTrailing) {
                if isFavorite {
                    Text("★")
                        .font(Theme.body(9, .bold))
                        .foregroundStyle(Theme.amber)
                        .padding(.top, 3)
                        .padding(.trailing, 4)
                }
            }
            .shadow(color: glowColor, radius: glowRadius, x: 0, y: 2)
            .scaleEffect(hovered ? 1.05 : 1.0)
            .animation(.easeOut(duration: 0.16), value: hovered)
        }
        .buttonStyle(SymbolPressStyle())
        .focused(focused, equals: id)
        .onHover { inside in
            hovered = inside
            onDescribe?(inside ? symbol : nil, category)
        }
        .help(descriptions.tooltip(for: symbol, category: category))
        // Right-click, so the primary click stays "paste it". A favourites
        // toggle on the main click would fire on every stray tap in a grid
        // this dense.
        .contextMenu {
            Button {
                onToggleFavorite?()
            } label: {
                Label(isFavorite ? "Remove from favourites" : "Add to favourites",
                      systemImage: isFavorite ? "star.slash" : "star")
            }
            Divider()
            Button {
                onPaste()
            } label: {
                Label("Copy & paste", systemImage: "doc.on.clipboard")
            }
        }
    }

    /// Hover warms the accent, focus glows harder. Stardew-ish rather than
    /// corporate: the cell warms up, it does not get drawn a border.
    private var glowColor: Color {
        if isFocused { return Theme.amber.opacity(0.42) }
        if hovered { return Theme.amber.opacity(0.26) }
        return .clear
    }

    private var glowRadius: CGFloat {
        if isFocused { return 7 }
        if hovered { return 5 }
        return 0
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
    /// Per-symbol favourites. An ordered list, not a Set: the row reads
    /// left-to-right as "most recently starred first", and a Set has no order
    /// to give. Category favourites stay a Set because they only sort.
    static let symbolFavoritesKey = "favoriteSymbols"
    static let symbolFavoriteLimit = 24

    let library: SymbolLibrary
    let onClose: () -> Void
    let onPaste: (String) -> Void

    /// Hover descriptions from the companion file. Defaults so an existing call
    /// site keeps compiling; a missing file means no descriptions, not a failure.
    var descriptions: SymbolDescriptions = SymbolDescriptions.load()

    @FocusState private var focusedId: String?
    @State private var expanded: Set<String> = ["Superscript", "Subscript", "Common"]
    @State private var statusMessage = ""
    @State private var favorites: Set<String> = SymbolPanelView.loadFavorites()
    @State private var favSymbols: [String] = SymbolPanelView.loadSymbolFavorites()
    @State private var hoveredSymbol: String? = nil
    @State private var hoveredCategory: String = ""
    @State private var recents: [String] = RecentPastes.load()

    var isTrusted: Bool { PasteController.isTrusted() }

    static func loadFavorites() -> Set<String> {
        let stored = UserDefaults.standard.stringArray(forKey: favoritesKey) ?? []
        return Set(stored)
    }

    private func saveFavorites() {
        UserDefaults.standard.set(Array(favorites), forKey: SymbolPanelView.favoritesKey)
    }

    static func loadSymbolFavorites() -> [String] {
        let stored = UserDefaults.standard.stringArray(forKey: symbolFavoritesKey) ?? []
        // Tolerant on the way in: a list written by a larger limit, or one
        // holding a glyph the library no longer has, must not break the row.
        return Array(stored.prefix(symbolFavoriteLimit))
    }

    private func saveSymbolFavorites() {
        UserDefaults.standard.set(Array(favSymbols.prefix(SymbolPanelView.symbolFavoriteLimit)),
                                  forKey: SymbolPanelView.symbolFavoritesKey)
    }

    /// Star / unstar a glyph. Most recent first, so the row's left edge is
    /// always the thing the user just decided they like.
    private func toggleSymbolFavorite(_ symbol: String) {
        if let idx = favSymbols.firstIndex(of: symbol) {
            favSymbols.remove(at: idx)
        } else {
            favSymbols.insert(symbol, at: 0)
            if favSymbols.count > SymbolPanelView.symbolFavoriteLimit {
                favSymbols = Array(favSymbols.prefix(SymbolPanelView.symbolFavoriteLimit))
            }
        }
        saveSymbolFavorites()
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

    /// Set view of the ordered list. The grid asks "is this glyph starred?"
    /// for up to 2,281 cells on every render pass; the array keeps the row's
    /// order, the Set keeps the lookup flat.
    private var favSet: Set<String> { Set(favSymbols) }

    var firstVisibleRef: Ref? { visibleRefs.first }

    // MARK: Body

    var body: some View {
        VStack(spacing: 0) {
            header
            if !favSymbols.isEmpty { favRow }
            if !recents.isEmpty { recentRow }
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
            symbolOfDayChip
            statusPill
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }

    /// Symbol of the day — a small Stardew-ish "today's crop" chip. The pick is
    /// deterministic per calendar day and the date is injectable, so a fixture
    /// can pin it instead of depending on when it ran.
    @ViewBuilder
    private var symbolOfDayChip: some View {
        if let sym = SymbolOfDay.pick(library: library) {
            Button {
                paste(sym)
            } label: {
                HStack(spacing: 6) {
                    Text("Today")
                        .font(Theme.body(10, .semibold))
                    Text(sym)
                        .font(Theme.symbol(15, .semibold))
                }
                .foregroundStyle(Theme.bgTop)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    LinearGradient(
                        colors: [Theme.amber, Theme.amberDeep],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .clipShape(Capsule())
            }
            .buttonStyle(SymbolPressStyle())
            .help(descriptions.tooltip(for: sym, category: "Symbol of the day"))
        }
    }

    /// Recent pastes — the symbols actually used, so a twice-a-day glyph is one
    /// click away instead of a search. The whole row hides when empty, so a
    /// first run sees no new chrome.
    private var recentRow: some View {
        HStack(spacing: 6) {
            Text("Recent")
                .font(Theme.body(10, .semibold))
                .foregroundStyle(Theme.creamFaint)
            ForEach(recents, id: \.self) { sym in
                Button {
                    paste(sym)
                } label: {
                    Text(sym)
                        .font(Theme.symbol(16, .semibold))
                        .foregroundStyle(Theme.cream)
                        .frame(width: 32, height: 30)
                        .background(Theme.surface.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.radiusCard))
                }
                .buttonStyle(SymbolPressStyle())
                .help(descriptions.tooltip(for: sym, category: "Recent"))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(Theme.bgMid.opacity(0.55))
    }

    /// Favourited glyphs — the user's own shortlist, most recently starred
    /// first. Sits above Recent because a deliberate favourite outranks a
    /// thing that merely happened to be pasted. Hidden entirely when empty.
    private var favRow: some View {
        HStack(spacing: 6) {
            Text("Favourites")
                .font(Theme.body(10, .semibold))
                .foregroundStyle(Theme.creamFaint)
            ForEach(favSymbols, id: \.self) { sym in
                Button {
                    paste(sym)
                } label: {
                    Text(sym)
                        .font(Theme.symbol(16, .semibold))
                        .foregroundStyle(Theme.amber)
                        .frame(width: 32, height: 30)
                        .background(Theme.amber.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.radiusCard))
                }
                .buttonStyle(SymbolPressStyle())
                .contextMenu {
                    Button {
                        toggleSymbolFavorite(sym)
                    } label: {
                        Label("Remove from favourites", systemImage: "star.slash")
                    }
                }
                .help(descriptions.tooltip(for: sym, category: "Favourites"))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(Theme.bgMid.opacity(0.55))
    }

    private var statusPill: some View {
        HStack(spacing: 5) {
            // Amber is the accent now, so the degraded state moves to berry
            // and stays unmistakably a warning.
            Circle()
                .fill(isTrusted ? Theme.amber : Theme.berry)
                .frame(width: 7, height: 7)
            Text(isTrusted ? "paste ready" : "clipboard only")
                // Was Theme.display(10, .medium): the bundled pixel family is
                // 400/700 only, so a 500 request is synthesised by overlaying a
                // second strike — at 10px that smears into a ghost that reads
                // like a render bug. System rounded has a real semibold.
                .font(Theme.body(10, .semibold))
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
                        SymbolCell(symbol: symbol, focused: $focusedId, id: refId,
                                   prominent: prominent, category: cat.name,
                                   descriptions: descriptions,
                                   onDescribe: describe,
                                   isFavorite: favSet.contains(symbol),
                                   onToggleFavorite: { toggleSymbolFavorite(symbol) }) {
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
        HStack(spacing: 8) {
            // The hovered symbol wins. That is the description the brief asks
            // for, and it appears the instant the cursor lands — a .help()
            // tooltip waits out a hover delay before saying anything.
            if let sym = hoveredSymbol,
               let line = descriptions.footerLine(for: sym, category: hoveredCategory) {
                Text(sym)
                    .font(Theme.symbol(15, .semibold))
                    .foregroundStyle(Theme.amber)
                Text(line)
                    .font(Theme.body(11, .medium))
                    .foregroundStyle(Theme.cream)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(Theme.body(11, .medium))
                    .foregroundStyle(Theme.amber)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else {
                Text("Click to paste · right-click to favourite")
                    .font(Theme.body(11))
                    // creamFaint (0.42) on a dark footer was too dim to read;
                    // creamDim (0.64) keeps it quiet but legible.
                    .foregroundStyle(Theme.creamDim)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Theme.surface.opacity(0.5))
        .animation(.easeOut(duration: 0.14), value: hoveredSymbol)
    }

    /// Called by every cell on hover enter/exit.
    private func describe(_ symbol: String?, _ category: String) {
        hoveredSymbol = symbol
        hoveredCategory = category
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
        // Record before pasting: the recent row should update whether or not
        // the paste succeeds, because the clipboard copy happens either way.
        recents = RecentPastes.recording(symbol, in: recents)
        RecentPastes.save(recents)

        if PasteController.isTrusted() {
            onPaste(symbol)
        } else {
            PasteController.copy(symbol)
            statusMessage = "Copied “\(symbol)” — it's on your clipboard. Grant Accessibility permission to auto-paste."
        }
    }
}