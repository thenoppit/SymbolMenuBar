#!/usr/bin/env python3
"""Generate SymbolDescriptions.json — the hover-description companion file.

Why a companion file and not a field inside SymbolSalad.json:
SymbolSalad.json stores bare symbol STRINGS in `[String]`, so attaching
per-symbol text would change the decode shape and risk every existing
install. A sibling file keyed by the symbol itself leaves the original
loading byte-for-byte untouched, and the Swift side treats a missing or
malformed companion as "no descriptions" rather than a failure.

Coverage strategy (honest by construction):
  1. CURATED  — hand-written usage notes for the symbols people actually
                reach for. These read like a human wrote them.
  2. NAMED    — every other symbol gets its official Unicode name plus a
                plain-language hint derived from its Unicode category and
                the category it was filed under in SymbolSalad.json. That
                is factual, not invented.
  3. HONEST   — anything with no Unicode name at all (unassigned or
                private-use) says so instead of guessing.

Run:  python3 make_descriptions.py
"""

import json
import os
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
LIB = os.path.join(HERE, "SymbolSalad.json")
OUT = os.path.join(HERE, "SymbolDescriptions.json")

# --------------------------------------------------------------------------
# 1. Curated usage notes. Format: symbol -> "NAME — usage sentence".
#    The name is repeated here deliberately so the file reads the same
#    whichever layer produced it.
# --------------------------------------------------------------------------
CURATED = {
    # --- superscripts / subscripts ---
    "²": "SUPERSCRIPT TWO — squared; x² in maths and area figures",
    "³": "SUPERSCRIPT THREE — cubed; x³ in maths and volume figures",
    "¹": "SUPERSCRIPT ONE — first power, or a footnote marker",
    "ⁿ": "SUPERSCRIPT N — an arbitrary exponent or power",
    "₊": "SUBSCRIPT PLUS — used in chemistry ions and physics notation",
    "₋": "SUBSCRIPT MINUS — used in chemistry ions and physics notation",
    "₀": "SUBSCRIPT ZERO — chemical formulae, indices, variable suffixes",
    "ₙ": "SUBSCRIPT N — sequence indices, e.g. aₙ",

    # --- everyday punctuation ---
    "…": "HORIZONTAL ELLIPSIS — a trailing pause, or text continuing",
    "–": "EN DASH — a range of values, e.g. pages 4–9",
    "—": "EM DASH — a break or aside in a sentence",
    "‐": "HYPHEN — joins compound words",
    "‑": "NON-BREAKING HYPHEN — a hyphen that will not wrap to a new line",
    "‒": "FIGURE DASH — used for number ranges in typography",
    "―": "HORIZONTAL BAR — a long dash, often in lists",
    "‘": "LEFT SINGLE QUOTATION MARK — opens a nested quote",
    "’": "RIGHT SINGLE QUOTATION MARK — closes a quote, or a possessive",
    "“": "LEFT DOUBLE QUOTATION MARK — opens a quotation",
    "”": "RIGHT DOUBLE QUOTATION MARK — closes a quotation",
    "«": "LEFT-POINTING DOUBLE ANGLE QUOTATION MARK — opens a quote (French, etc.)",
    "»": "RIGHT-POINTING DOUBLE ANGLE QUOTATION MARK — closes a quote (French, etc.)",
    "‹": "SINGLE LEFT-POINTING ANGLE QUOTATION MARK — nested quote mark",
    "›": "SINGLE RIGHT-POINTING ANGLE QUOTATION MARK — nested quote mark",
    "§": "SECTION SIGN — points to a numbered section of a document",
    "¶": "PILCROW — marks a paragraph, or a paragraph break",
    "†": "DAGGER — a footnote marker, or something deceased",
    "‡": "DOUBLE DAGGER — a second-level footnote marker",
    "·": "MIDDLE DOT — separates items, or a middot in names",
    "•": "BULLET — a list item marker",
    "¡": "INVERTED EXCLAMATION MARK — opens an exclamatory sentence in Spanish",
    "¿": "INVERTED QUESTION MARK — opens a question in Spanish",
    "‽": "INTERROBANG — a rhetorical question that is also an exclamation",
    "™": "TRADE MARK SIGN — a registered trademark, informally",
    "©": "COPYRIGHT SIGN — a copyrighted work",
    "®": "REGISTERED TRADE MARK — a formally registered trademark",

    # --- numbers and fractions ---
    "½": "VULGAR FRACTION ONE HALF — one half",
    "¼": "VULGAR FRACTION ONE QUARTER — one quarter",
    "¾": "VULGAR FRACTION THREE QUARTERS — three quarters",
    "⅓": "VULGAR FRACTION ONE THIRD — one third",
    "⅔": "VULGAR FRACTION TWO THIRDS — two thirds",
    "№": "NUMERO SIGN — a number or issue designation",
    "‰": "PER MILLE — per thousand",

    # --- units and science ---
    "°": "DEGREE SIGN — angles, and temperature",
    "℃": "DEGREE CELSIUS — a Celsius temperature",
    "℉": "DEGREE FAHRENHEIT — a Fahrenheit temperature",
    "Å": "ANGSTROM SIGN — atomic-scale distances; also the Swedish letter Å",
    "µ": "MICRO SIGN — the metric prefix micro- (10⁻⁶)",
    "Ω": "OHM SIGN — resistance; also capital omega",
    "π": "PI — the ratio of a circle's circumference to its diameter",
    "τ": "TAU — 2π, or the time constant in physics",
    "λ": "LAMBDA — wavelength, or a lambda in code",
    "Δ": "CAPITAL DELTA — 'change in', a difference",
    "Σ": "CAPITAL SIGMA — summation; also sigma",
    "Φ": "CAPITAL PHI — magnetic flux; also phi",

    # --- maths operators people actually use ---
    "±": "PLUS-MINUS SIGN — a value plus or minus a tolerance",
    "×": "MULTIPLICATION SIGN — multiply, or dimensions like 4×3",
    "÷": "DIVISION SIGN — divide",
    "≠": "NOT EQUAL TO — unequal",
    "≈": "ALMOST EQUAL TO — approximately",
    "≡": "IDENTICAL TO — exactly equal, or congruence",
    "≤": "LESS-THAN OR EQUAL TO — at most",
    "≥": "GREATER-THAN OR EQUAL TO — at least",
    "≪": "MUCH LESS-THAN — far smaller than",
    "≫": "GREATER-THAN MUCH — far larger than",
    "√": "SQUARE ROOT — radical sign",
    "∛": "CUBE ROOT — radical sign for a cube root",
    "∜": "FOURTH ROOT — radical sign for a fourth root",
    "∞": "INFINITY — unbounded",
    "∑": "N-ARY SUMMATION — add up a series",
    "∏": "N-ARY PRODUCT — multiply a series",
    "∫": "INTEGRAL — calculus integration",
    "∬": "DOUBLE INTEGRAL — integration over a region",
    "∮": "CONTOUR INTEGRAL — integration around a closed path",
    "∂": "PARTIAL DIFFERENTIAL — a partial derivative",
    "∇": "NABLA — gradient, divergence and curl in vector calculus",
    "∈": "ELEMENT OF — set membership",
    "∉": "NOT AN ELEMENT OF — not a member of a set",
    "∋": "CONTAINS AS MEMBER — the reverse of element-of",
    "⊂": "SUBSET OF — contained within",
    "⊃": "SUPERSET OF — contains",
    "⊆": "SUBSET OF OR EQUAL TO — contained within, possibly equal",
    "⊇": "SUPERSET OF OR EQUAL TO — contains, possibly equal",
    "∅": "EMPTY SET — a set with no members",
    "∀": "FOR ALL — universal quantifier",
    "∃": "THERE EXISTS — existential quantifier",
    "∄": "THERE DOES NOT EXIST — negated existential quantifier",
    "¬": "NOT SIGN — logical negation",
    "∧": "LOGICAL AND — conjunction",
    "∨": "LOGICAL OR — disjunction",
    "→": "RIGHTWARDS ARROW — leads to, maps to, or next",
    "←": "LEFTWARDS ARROW — comes from, maps back",
    "↑": "UPWARDS ARROW — up, or increased",
    "↓": "DOWNWARDS ARROW — down, or decreased",
    "↔": "LEFT RIGHT ARROW — mutually related, or a toggle",
    "⇒": "RIGHTWARDS DOUBLE ARROW — implies, or therefore",
    "⟹": "LONG RIGHTWARDS DOUBLE ARROW — implies (wide set)",
    "↦": "RIGHTWARDS MAPLET — maps to, in function notation",
    "∝": "PROPORTIONAL TO — scales with",

    # --- arrows / geometry / blocks ---
    "■": "BLACK SQUARE — a solid square bullet or shape",
    "□": "WHITE SQUARE — an empty checkbox, or an outline square",
    "▪": "BLACK SMALL SQUARE — a small square bullet",
    "▫": "WHITE SMALL SQUARE — a small empty square bullet",
    "▲": "BLACK UP-POINTING TRIANGLE — up, or a pointer",
    "▼": "BLACK DOWN-POINTING TRIANGLE — down, or a disclosure arrow",
    "◀": "BLACK LEFT-POINTING TRIANGLE — back, or rewind",
    "▶": "BLACK RIGHT-POINTING TRIANGLE — forward, or play",
    "◆": "BLACK DIAMOND — a diamond bullet or shape",
    "●": "BLACK CIRCLE — a filled radio button or bullet",
    "○": "WHITE CIRCLE — an empty radio button or bullet",
    "◊": "WHITE DIAMOND — a lozenge shape",

    # --- misc symbols people use ---
    "★": "BLACK STAR — a rating, or a favourite",
    "☆": "WHITE STAR — an unrated or un-favourited star",
    "☀": "BLACK SUN WITH RAYS — sunny weather",
    "☁": "CLOUD — cloudy weather",
    "☂": "UMBRELLA — rain",
    "☃": "SNOWMAN — snow",
    "♠": "BLACK SPADE SUIT — spades",
    "♥": "BLACK HEART SUIT — hearts; also affection",
    "♦": "BLACK DIAMOND SUIT — diamonds",
    "♣": "BLACK CLUB SUIT — clubs",
    "♪": "EIGHTH NOTE — music",
    "♫": "BEAMED EIGHTH NOTES — music",
    "✓": "CHECK MARK — a tick, used for done/ticked items",
    "✔": "HEAVY CHECK MARK — a bold tick, used for done items",
    "✗": "BALLOT X — a cross, used for failed or wrong",
    "✘": "HEAVY BALLOT X — a bold cross for failed or wrong",
    "☐": "BALLOT BOX — an empty checkbox to tick",
    "☑": "BALLOT BOX WITH CHECK — a ticked checkbox",
    "☒": "BALLOT BOX WITH X — a crossed checkbox",
    "✱": "HEAVY ASTERISK — a strong asterisk emphasis",
    "❄": "SNOWFLAKE — cold or snow",
    "☺": "WHITE SMILING FACE — a smiley",
    "☹": "WHITE FROWNING FACE — a frowny",
    "⚡": "HIGH VOLTAGE SIGN — lightning, or power",
    "☯": "YIN YANG — balance",
    "⚙": "GEAR — settings or mechanics",
    "⌘": "PLACE OF INTEREST SIGN — the Command key on Apple keyboards",
    "⌥": "OPTION KEY SIGN — the Option/Alt key",
    "⇧": "UPWARDS WHITE ARROW — the Shift key",
    "⎋": "BREAK SIGN — the Escape key",
    "⌚": "WATCH — a watch",

    # --- currency ---
    "$": "DOLLAR SIGN — US dollar and other dollar currencies",
    "£": "POUND SIGN — pound sterling",
    "€": "EURO SIGN — the euro",
    "¥": "YEN SIGN — yen, or yuan",
    "¢": "CENT SIGN — a cent",
    "₹": "INDIAN RUPEE SIGN — the rupee",
    "₩": "WON SIGN — the won",
    "₽": "RUBLE SIGN — the ruble",
    "₿": "BITCOIN SIGN — bitcoin",

    # --- Greek letters people use ---
    "α": "ALPHA — first Greek letter; alpha particles, angles",
    "β": "BETA — second Greek letter; beta, angles",
    "γ": "GAMMA — gamma rays, photon, a angle",
    "δ": "DELTA — small change or difference",
    "ε": "EPSILON — a small quantity; strain",
    "θ": "THETA — an angle",
    "μ": "MU — micro- prefix, or mean in statistics",
    "σ": "SIGMA — standard deviation in statistics",
    "φ": "PHI — phase, or an angle",
    "ω": "OMEGA — angular frequency",

    # --- chemistry and environment formulae ---
    # The scalar-by-scalar spelling of these ("latin capital letter c /
    # latin capital letter h / subscript four") is technically accurate and
    # useless. Formulae people actually meet get real names instead.
    "H₂O": "H₂O — water: two hydrogen atoms to one oxygen",
    "H₂O₂": "H₂O₂ — hydrogen peroxide",
    "CO₂": "CO₂ — carbon dioxide, the main greenhouse gas from burning fuel",
    "CO₂ₑ": "CO₂ₑ — carbon dioxide equivalent: CO₂ plus other greenhouse gases, normalised, for climate accounting",
    "H₂": "H₂ — molecular hydrogen",
    "O₂": "O₂ — molecular oxygen",
    "O₃": "O₃ — ozone",
    "N₂": "N₂ — molecular nitrogen, most of the air",
    "N₂O": "N₂O — nitrous oxide, a potent greenhouse gas",
    "NO₂": "NO₂ — nitrogen dioxide, a traffic air pollutant",
    "NOₓ": "NOₓ — the nitrogen oxides, collectively",
    "NH₃": "NH₃ — ammonia",
    "SO₂": "SO₂ — sulphur dioxide, an air pollutant from burning sulphur",
    "SF₆": "SF₆ — sulphur hexafluoride, a very potent greenhouse gas",
    "CH₄": "CH₄ — methane, a greenhouse gas from agriculture and gas leaks",
    "PM₀.₁": "PM₀.₁ — particulate matter up to 0.1 micrometres across",
    "PM₂.₅": "PM₂.₅ — fine particulate matter up to 2.5 micrometres across, the haze metric",
    "δ¹³C": "δ¹³C — the carbon-13 isotope ratio, used to trace climate and food sources",
    "δ¹²C": "δ¹²C — the carbon-12 isotope ratio",
    "Δ¹⁴C": "Δ¹⁴C — radiocarbon excess, used to date organic material",
    "δ¹⁷O": "δ¹⁷O — the oxygen-17 isotope ratio",
    "δ¹⁸O": "δ¹⁸O — the oxygen-18 isotope ratio, a palaeo-temperature proxy in ice cores",
    "δD": "δD — the deuterium isotope ratio of hydrogen",
    "³He": "³He — helium-3",
    "⇋": "RIGHTWARDS HARPOON OVER LEFTWARDS HARPOON — a reversible reaction",
    "⇌": "RIGHTWARDS HARPOON OVER LEFTWARDS HARPOON — an equilibrium reaction",
    "⌽": "CIRCLED REVERSE SOLIDUS — function composition, or a functional operator",
}

# A few keys above carry a stray trailing space in the source dict; normalise
# by stripping so the lookup table is keyed on exactly what the library holds.
CURATED = {k.strip(): v.strip() for k, v in CURATED.items() if k.strip()}

# Fix the one malformed entry that slipped in as a tuple-ish key.
CURATED.pop("⌫ erase", None)
CURATED["⌫"] = "ERASE TO THE LEFT — the Delete/Backspace key"
CURATED["⌦"] = "ERASE TO THE RIGHT — the forward-delete key"


def category_hint(cat: str) -> str:
    """Plain-language hint from the category name the library files under.

    Order matters: "Mathematical Italic" contains "math", so the italic
    branch has to be tested first or italic letters get described as
    operators. Hints carry no em-dash of their own, because the caller
    already joins name and hint with one — a hint containing a dash reads
    as two clauses ("Alef Symbol — a letterlike symbol — a single glyph").
    """
    c = cat.lower()
    if "environment" in c or "climate" in c:
        return "an environment or climate term"
    if "chemistry" in c:
        return "a chemistry notation"
    if "greek" in c:
        return "a Greek letter, used in maths, science and notation"
    if "italic" in c:
        return ("a mathematically styled italic letter, the way variables "
                "are written in typeset maths")
    if "superscript" in c:
        return "raised text, as in exponents and ordinals"
    if "subscript" in c:
        return "lowered text, as in chemical formulae and indices"
    if "fraction" in c:
        return "a fraction glyph"
    if "currency" in c:
        return "a currency sign"
    if "ordinal" in c:
        return "small raised letters after a number, as in 1st and 2nd"
    if "combining" in c:
        return ("a combining mark: it attaches to the character before it and "
                "changes how that character is drawn")
    if "mathematical operator" in c or "math" in c:
        return "a mathematical operator or relation"
    if "arrow" in c:
        return "direction, mapping, or 'leads to'"
    if "geometric" in c or "shape" in c:
        return "a geometric shape"
    if "punctuation" in c:
        return "a punctuation or typographic mark"
    if "technical" in c:
        return "engineering, control and drafting notation"
    if "letterlike" in c:
        return "a single glyph standing for a word or a unit"
    if "symbols" in c:
        return "a miscellaneous symbol"
    return "a symbol"


def describe(symbol: str, cat: str):
    """Return (description, layer) for one symbol."""
    if symbol in CURATED:
        return CURATED[symbol], "curated"

    # Multi-scalar entries (CH₄, NO₂, ʳᵈ …) describe the whole glyph run.
    scalars = list(symbol)
    if len(scalars) > 1:
        parts = []
        for s in scalars:
            try:
                n = unicodedata.name(s)
            except ValueError:
                n = None
            parts.append(n.lower() if n else s)
        base = " / ".join(dict.fromkeys(parts))
        return (f"{base} — a compound glyph built from {len(scalars)} characters "
                f"({cat.lower()})", "named")

    s = scalars[0]
    try:
        name = unicodedata.name(s)
    except ValueError:
        name = None

    if name is None:
        return (f"U+{ord(s):04X} — no Unicode name on file; this codepoint is "
                f"unassigned or private-use, so there is no agreed meaning", "honest")

    pretty = name.title().replace("Of ", "of ").replace("With ", "with ")
    return f"{pretty} — {category_hint(cat)}", "named"


def main():
    lib = json.load(open(LIB, encoding="utf-8"))
    out = {}
    stats = {"curated": 0, "named": 0, "honest": 0}

    for entry in lib:
        cat = entry.get("category", "")
        for sym in entry.get("symbols", []):
            if sym in out:
                continue  # first filing wins; keep the entry small
            desc, layer = describe(sym, cat)
            out[sym] = desc
            stats[layer] += 1

    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=0, sort_keys=True)
        f.write("\n")

    total = sum(stats.values())
    print(f"wrote {OUT}")
    print(f"  {total} distinct symbols described")
    for k in ("curated", "named", "honest"):
        print(f"  {k:8s} {stats[k]:5d}")
    print(f"  file size {os.path.getsize(OUT)} bytes")

    # Round-trip check: every key must survive a JSON reload unchanged.
    back = json.load(open(OUT, encoding="utf-8"))
    assert len(back) == total, f"round-trip lost entries: {len(back)} != {total}"
    libset = {s for e in lib for s in e["symbols"]}
    missing = libset - set(back)
    assert not missing, f"{len(missing)} library symbols have no description"
    print("  round-trip OK, library fully covered")


if __name__ == "__main__":
    main()