"""Dialogue grammar expander (`realm-grammar/1`, docs/DIALOGUE.md section 3) for previews.

What it implements:
- `#sym#` / `#sym.mod#` (symbol names contain dots; trailing known modifiers are peeled off),
  `[key:#sym#]` bindings, `(?text?)` optional clauses, `##` literal hash;
- fragments `{t, w, tags, when, once}` with weight `w x product(voice multipliers)`
  (trait poles with the s/100 scaling, first matching mood band, first matching
  opinion band in the game's hostile/adoring/wary/friendly order, role and place
  multipliers, knob multipliers including `chatty`), then the `dialogue.variety`
  flattening, then the `min_weight` floor; and the time-of-day opener check;
- `when` predicates (`lhs op rhs`, `flag`, `!flag`, `has:set:value`, `true`, `false`,
  `a and b`, `a or b`) evaluated against the trait profile for trait / mood / opinion,
  and against a per-line *scenario sampler* for everything else (see Scenario);
- the game's empty-symbol fallback; and every voice transform op.

Fragment selection (`expand`, `fragment_weight`, `tag_mult`, `_time_ok`, `eval_pred`) follows
the game's realiser as well; `tests/test_game_parity.py` pins it with predicate, time-of-day
and weight rows next to the text-shaping rows.

The text-shaping half is a port of the game's realiser, `game/dialogue/text_grammar.gd`
(the reference): the modifiers (`_apply_mods`, `_article`, `_plural`), the transform ops
(`_transforms`: prefix, suffix, interject, stutter_first_word, end_ellipsis, end_exclaim,
slur, address, quirk_interject), the join helpers (`_join_prefix`, `_end_punct`,
`_lower_first`, `_sentence_case`) and the final `_tidy`, in the order `realise()` applies
them. `tests/test_game_parity.py` pins each one with input -> output pairs read off the
GDScript. Keep the two in step: change the GDScript, change this file and that table.

`{path}` variables are NOT filled: they render as `{path}` so the variety numbers
measure the grammar, not invented context values.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field

from .rng import SplitMix64

MODIFIERS = {"cap", "capall", "a", "s", "pos", "lower", "ed"}
TRAIT_AXES = [
    ("bold", "timid"),
    ("kind", "cruel"),
    ("honest", "deceitful"),
    ("greedy", "generous"),
    ("pious", "profane"),
    ("ambitious", "content"),
    ("loyal", "fickle"),
    ("hot", "calm"),
]
POLES = {}
for _i, (_pos, _neg) in enumerate(TRAIT_AXES):
    POLES[_pos] = (_i, 1)
    POLES[_neg] = (_i, -1)

ORDINALS = {"off": 0, "low": 1, "full": 2, "terse": 0, "normal": 1, "chatty": 2}
PRED_RE = re.compile(r"^\s*(\S+?)\s*(==|!=|>=|<=|>|<)\s*(.+?)\s*$")
IN_RE = re.compile(r"^\s*(\S+)\s+(in)\s+(.+?)\s*$")
REF_RE = re.compile(r"#([^#\s]+)#")
BIND_RE = re.compile(r"\[(\w+):#([^#\s]+)#\]")
OPT_RE = re.compile(r"\(\?(.*?)\?\)")
VAR_RE = re.compile(r"\{([^{}]+)\}")
SYMBOL_ID_RE = re.compile(r"^[a-z_][a-z0-9_]*(\.[a-z0-9_]+)+$")
MAX_DEPTH = 24
HASH_SENTINEL = "\x00HASH\x00"


# --------------------------------------------------------------------------- data


def fragments(value) -> list[dict]:
    """Symbol value -> list of fragment dicts with t, w, tags, when."""
    if isinstance(value, str):
        value = [value]
    out = []
    for f in value:
        if isinstance(f, str):
            out.append({"t": f, "w": 1.0, "tags": [], "when": []})
        elif isinstance(f, dict):
            when = f.get("when", [])
            if isinstance(when, str):
                when = [when]
            out.append(
                {
                    "t": str(f.get("t", "")),
                    "w": float(f.get("w", 1)),
                    "tags": list(f.get("tags", [])),
                    "when": list(when),
                    "once": bool(f.get("once", False)),
                }
            )
    return out


class Theme:
    """All grammar files of one theme's dialogue folder: one shared symbol namespace."""

    def __init__(self):
        self.symbols: dict[str, list[dict]] = {}
        self.source: dict[str, str] = {}
        self.duplicates: list[tuple[str, str, str]] = []
        self.by_file: dict[str, list[str]] = {}
        self.lexicon: dict = {}  # lexicon.json: articles and plural rules for the `a` / `s` modifiers
        self._appends: dict[str, list[dict]] = {}  # "+name" fragments waiting for (or added to) `name`

    def add_file(self, area: str, doc: dict):
        names = []
        for name, value in doc.get("symbols", {}).items():
            if name.startswith("+"):
                # "+name": fragments another file adds to a symbol it does not own (TextGrammar does the same)
                base = name[1:]
                self._appends.setdefault(base, []).extend(fragments(value))
                if base in self.symbols:
                    self.symbols[base] = self.symbols[base] + fragments(value)
                continue
            if name in self.symbols:
                self.duplicates.append((name, self.source[name], area))
            self.symbols[name] = fragments(value) + self._appends.get(name, [])
            self.source[name] = area
            names.append(name)
        self.by_file.setdefault(area, []).extend(names)

    # ---- references -------------------------------------------------------
    def resolve(self, ref: str, bindings=()) -> tuple[str | None, list[str]]:
        """`rumour.body.cap` -> ('rumour.body', ['cap']). None if unknown."""
        parts = ref.split(".")
        for i in range(len(parts), 0, -1):
            base = ".".join(parts[:i])
            mods = parts[i:]
            if all(m in MODIFIERS for m in mods) and (base in self.symbols or base in bindings):
                return base, mods
        return None, []

    def refs_of(self, text: str) -> list[str]:
        text = text.replace("##", "")
        bound = {b for b, _ in BIND_RE.findall(text)}
        out = []
        for _, sym in BIND_RE.findall(text):
            out.append(sym)
        for r in REF_RE.findall(BIND_RE.sub("", text)):
            base = r.split(".")[0]
            if base in bound and self.resolve(r, bound)[0] in bound:
                continue
            out.append(r)
        return out

    def children(self, name: str) -> set[str]:
        kids = set()
        for f in self.symbols.get(name, []):
            for r in self.refs_of(f["t"]):
                base, _ = self.resolve(r)
                if base:
                    kids.add(base)
        return kids

    def reachable(self, roots) -> set[str]:
        seen = set()
        todo = [r for r in roots if r in self.symbols]
        while todo:
            s = todo.pop()
            if s in seen:
                continue
            seen.add(s)
            todo.extend(self.children(s) - seen)
        return seen

    def unknown_refs(self) -> list[tuple[str, str]]:
        bad = []
        for name, frags in self.symbols.items():
            for f in frags:
                text = f["t"].replace("##", "")
                bound = {b for b, _ in BIND_RE.findall(text)}
                for r in self.refs_of(f["t"]):
                    if self.resolve(r, bound)[0] is None:
                        bad.append((name, r))
        return sorted(set(bad))

    def no_unconditioned(self) -> list[str]:
        """Symbols where every fragment has a `when` (a filter can empty them)."""
        return sorted(n for n, fr in self.symbols.items() if fr and all(f["when"] for f in fr))

    def empty_symbols(self) -> list[str]:
        return sorted(n for n, fr in self.symbols.items() if not fr)

    # ---- static form counting --------------------------------------------
    def forms(self, name: str, cap: int = 64) -> tuple[int, bool]:
        """Distinct surface forms of `name` after delegation, ignoring `when`.

        Variables count as one form, an optional clause doubles. Returns (count, capped).
        """
        memo: dict[str, list[str]] = {}

        def enum_sym(sym, stack):
            if sym in memo:
                return memo[sym]
            if sym in stack:
                return ["<cycle:" + sym + ">"]
            stack = stack | {sym}
            seen = {}
            for f in self.symbols.get(sym, []):
                if f["w"] <= 0:
                    continue
                for s in enum_text(f["t"], stack, {}):
                    seen[s] = None
                    if len(seen) >= cap:
                        break
                if len(seen) >= cap:
                    break
            memo[sym] = list(seen) or [""]
            return memo[sym]

        def enum_text(text, stack, bindings):
            text = text.replace("##", HASH_SENTINEL)
            binds = BIND_RE.findall(text)
            if binds:
                key, sym = binds[0]
                rest = BIND_RE.sub("", text, count=1)
                base, mods = self.resolve(sym)
                vals = enum_sym(base, stack) if base else ["[[" + sym + "]]"]
                out = {}
                for v in vals:
                    for s in enum_text(rest, stack, {**bindings, key: apply_mods(v, mods, self.lexicon)}):
                        out[s] = None
                        if len(out) >= cap:
                            return list(out)
                return list(out)
            m = OPT_RE.search(text)
            if m:
                out = {}
                for variant in (text[: m.start()] + m.group(1) + text[m.end():], text[: m.start()] + text[m.end():]):
                    for s in enum_text(variant, stack, bindings):
                        out[s] = None
                return list(out)[:cap]
            pieces = [[""]]
            pos = 0
            for mm in REF_RE.finditer(text):
                pieces.append([text[pos:mm.start()]])
                base, mods = self.resolve(mm.group(1), bindings)
                if base is None:
                    pieces.append(["[[" + mm.group(1) + "]]"])
                elif base in bindings:
                    pieces.append([apply_mods(bindings[base], mods, self.lexicon)])
                else:
                    pieces.append([apply_mods(v, mods, self.lexicon) for v in enum_sym(base, stack)])
                pos = mm.end()
            pieces.append([text[pos:]])
            acc = [""]
            for opts in pieces:
                nxt = {}
                for a in acc:
                    for o in opts:
                        nxt[a + o] = None
                        if len(nxt) >= cap:
                            break
                    if len(nxt) >= cap:
                        break
                acc = list(nxt)
            return [tidy(a.replace(HASH_SENTINEL, "#")) for a in acc]

        vals = enum_sym(name, frozenset())
        n = len(set(vals))
        return n, n >= cap


def core_symbol_ids(core_docs: dict[str, dict]) -> dict[str, list[str]]:
    """Symbol ids named in core files (keys symbol, symbols, *_symbol). id -> [files]."""
    found: dict[str, list[str]] = {}

    def add(val, fname):
        if isinstance(val, str) and SYMBOL_ID_RE.match(val):
            found.setdefault(val, [])
            if fname not in found[val]:
                found[val].append(fname)
        elif isinstance(val, list):
            for v in val:
                add(v, fname)
        elif isinstance(val, dict):
            for v in val.values():
                add(v, fname)

    def walk(o, fname):
        if isinstance(o, dict):
            for k, v in o.items():
                if k in ("symbol", "symbols") or k.endswith("_symbol") or k.endswith("_symbols"):
                    add(v, fname)
                walk(v, fname)
        elif isinstance(o, list):
            for v in o:
                walk(v, fname)

    for fname, doc in core_docs.items():
        walk(doc, fname)
    return found


# --------------------------------------------------------------------------- text helpers


_RE_SP_PUNCT = re.compile(r"[ ]+([,!?:;])")
_RE_SP_DOT = re.compile(r"[ ]+[.](?![.])")
_SENTENCE_SKIP = (" ", "*", '"', "(", ".")
_INNER_SENTENCE_SKIP = (" ", "*", '"', "(")
_TERMINAL = (".", "!", "?", "*", "...", '"')
_PREFIX_TERMINAL = (".", "!", "?", "...", "-", ":", "*")
_DEFAULT_LEXICON: dict = {}
NAME_PATHS = (
    "speaker.name", "speaker.first", "speaker.kin_name", "speaker.secret_target",
    "listener.name",
    "subject.name", "subject.first",
    "fact.agent", "fact.victim", "fact.target", "fact.source", "fact.place", "fact.far_place",
    "place.settlement", "place.ruler", "place.faction", "place.landmark", "place.region",
    "situation.subject", "situation.place", "situation.giver", "situation.rival", "situation.solver",
    "price.dear_place", "politics.enemy", "politics.plotter", "route.landmark",
)
_NON_NAME_FIRST = ("The", "A", "An", "My", "Our", "Your", "His", "Her", "Their", "Some")


def _upper1(c: str) -> str:
    """One character upper-cased, kept one character (Godot's to_upper of one char)."""
    u = c.upper()
    return u if len(u) == 1 else c


def _lower1(c: str) -> str:
    lo = c.lower()
    return lo if len(lo) == 1 else c


def _is_word_char(c: str) -> bool:
    if not c:
        return False
    return _upper1(c) != _lower1(c) or ("0" <= c <= "9") or c == "_"


def known_names(ctx: dict) -> list[str]:
    """text_grammar.gd `_known_names`: proper names in `ctx` that `_lower_first` preserves."""
    out: list[str] = []
    seen: set[str] = set()

    def add_val(v):
        if not isinstance(v, str):
            return
        s = v.strip()
        if not s:
            return
        if s[0] != _upper1(s[0]) or _upper1(s[0]) == _lower1(s[0]):
            return
        if s not in seen:
            seen.add(s)
            out.append(s)
        sp = s.find(" ")
        if sp > 0:
            first = s[:sp]
            if first not in _NON_NAME_FIRST and first not in seen:
                seen.add(first)
                out.append(first)

    def lookup(path: str):
        cur = ctx
        parts = path.split(".")
        i = 0
        while i < len(parts):
            if not isinstance(cur, dict):
                return None
            found = False
            for j in range(len(parts), i, -1):
                key = ".".join(parts[i:j])
                if key in cur:
                    cur = cur[key]
                    i = j
                    found = True
                    break
            if not found:
                return None
        return cur

    for path in NAME_PATHS:
        add_val(lookup(path))
    if isinstance(ctx.get("names"), list):
        for nm in ctx["names"]:
            add_val(nm)
    for k, val in ctx.items():
        ks = str(k)
        if ks == "name" or ks.endswith(".name") or ks.endswith("_name") or ks == "first" or ks.endswith(".first"):
            add_val(val)
        elif isinstance(val, dict):
            for subk, subv in val.items():
                sk = str(subk)
                if sk == "name" or sk.endswith(".name") or sk.endswith("_name") or sk == "first" or sk.endswith(".first"):
                    add_val(subv)
    return out


def tidy(s: str) -> str:
    """text_grammar.gd `_tidy`: spaces, space-before-punctuation, doubled commas, ellipsis runs, '. ...', '!.' / '?.'."""
    s = s.strip()
    while "  " in s:
        s = s.replace("  ", " ")
    s = _RE_SP_PUNCT.sub(r"\1", s)
    s = _RE_SP_DOT.sub(".", s)
    s = s.replace(",,", ",").replace(",.", ".").replace(":,", ":")
    while "... ..." in s:
        s = s.replace("... ...", "...")
    while "......" in s:
        s = s.replace("......", "...")
    while ". ..." in s:
        s = s.replace(". ...", "... ")
    while "  " in s:
        s = s.replace("  ", " ")
    s = s.strip()
    for pair, repl in (("!.", "!"), ("?.", "?")):
        i = s.find(pair)
        while i >= 0:
            if i + 2 < len(s) and s[i + 2] == ".":  # "!..." is a trailing-off exclamation: keep it
                i = s.find(pair, i + 3)
                continue
            s = s[:i] + repl + s[i + 2:]
            i = s.find(pair, i + 1)
    return s


def sentence_case(s: str) -> str:
    """text_grammar.gd `_sentence_case`: upper-case the first character (skipping leading spaces, *, ", ( and
    dots — pinned so standalone "...tell" becomes "...Tell") and the first character after any sentence-ending
    '.', '!' or '?' followed by a space (never after ellipses like "That's... kind.")."""
    n = len(s)
    if n == 0:
        return s
    i = 0
    while i < n and s[i] in _SENTENCE_SKIP:
        i += 1
    if i < n:
        s = s[:i] + _upper1(s[i]) + s[i + 1:]
    j = 0
    while j < n - 1:
        ch = s[j]
        is_end = ch in ("!", "?") or (ch == "." and not (j > 0 and s[j - 1] == ".") and not (j + 1 < n and s[j + 1] == "."))
        if is_end and s[j + 1] == " ":
            k = j + 1
            while k < n and s[k] in _INNER_SENTENCE_SKIP:
                k += 1
            if k < n:
                s = s[:k] + _upper1(s[k]) + s[k + 1:]
            j = k
            continue
        j += 1
    return s


def lower_first(s: str, names=()) -> str:
    """text_grammar.gd `_lower_first`: lower-case the first character unless the line opens with `{...}`,
    the pronoun "I" at a word boundary, or a known proper name."""
    if not s:
        return s
    if s[0] == "{":
        return s
    if s[0] == "I" and (len(s) == 1 or not _is_word_char(s[1])):
        return s
    for raw in names:
        nm = str(raw).strip()
        if not nm:
            continue
        if s.startswith(nm) and (len(s) == len(nm) or not _is_word_char(s[len(nm)])):
            return s
        sp = nm.find(" ")
        if sp > 0:
            first = nm[:sp]
            if first not in _NON_NAME_FIRST and s.startswith(first) and (len(s) == len(first) or not _is_word_char(s[len(first)])):
                return s
    return _lower1(s[0]) + s[1:]


def end_punct(s: str) -> str:
    """text_grammar.gd `_end_punct`: strip, then add "." unless the line already ends in . ! ? * ... or a quote."""
    s = s.strip()
    if s.endswith(_TERMINAL):
        return s
    return s + "."


def join_prefix(p: str, line: str, names=()) -> str:
    """text_grammar.gd `_join_prefix`: how a prefix or interjection meets the line.

    A prefix ending in "..." keeps the line as a continuation; one ending in . ! ? starts a new
    sentence (sentence-casing the line unless "." meets a leading "..." that `_tidy` folds into
    "... "); one ending in - : * joins with a space; "," joins with a space and lowers mid-sentence;
    anything else gets ", " and lowers mid-sentence (preserving "I", placeholders and known names).
    """
    p = p.strip()
    if p.endswith("..."):
        return p + " " + line
    if p.endswith((".", "!", "?")):
        if p.endswith(".") and line.startswith("..."):
            return p + " " + line
        return p + " " + sentence_case(line)
    if p.endswith(("-", ":", "*")):
        return p + " " + line
    if p.endswith(","):
        return p + " " + lower_first(line, names)
    return p + ", " + lower_first(line, names)


def godot_capitalize(s: str) -> str:
    """Godot `String.capitalize()` for the `capall` modifier (no shipped data uses it).

    Split camelCase, turn `_` into spaces, lower-case, then capitalise each word and
    join with single spaces. Godot 4.x versions differ on letter/digit boundaries;
    this follows the plain-word behaviour, which is all prose needs.
    """
    out = []
    for i, c in enumerate(s):
        if i > 0 and c.isupper() and s[i - 1].islower():
            out.append("_")
        out.append(c)
    words = "".join(out).lower().replace("_", " ").strip().split(" ")
    return " ".join(w[0].upper() + w[1:] for w in words if w)


def article(s: str, lexicon: dict | None = None) -> str:
    """text_grammar.gd `_article`: lexicon `articles.a_exceptions` first, then `an_before` prefixes."""
    low = s.lower()
    art = (lexicon or {}).get("articles", {})
    for ex in art.get("a_exceptions", []):
        if low.startswith(str(ex)):
            return "a"
    for an in art.get("an_before", ["a", "e", "i", "o", "u"]):
        if low.startswith(str(an)):
            return "an"
    return "a"


def plural(s: str, lexicon: dict | None = None) -> str:
    """text_grammar.gd `_plural`: lexicon `plural_irregular`, then `plural_rules` [match, also_match, suffix]."""
    lex = lexicon or {}
    irr = lex.get("plural_irregular", {})
    if s in irr:
        return irr[s]
    for rule in lex.get("plural_rules", []):
        if re.search(str(rule[0]), s) is None:
            continue
        if rule[1] is not None and re.search(str(rule[1]), s) is None:
            continue
        if rule[0] == "y$" or rule[0] == "f$":
            return s[:-1] + str(rule[2])
        if rule[0] == "fe$":
            return s[:-2] + str(rule[2])
        return s + str(rule[2])
    return s + "s"


def apply_mods(s: str, mods, lexicon: dict | None = None) -> str:
    """text_grammar.gd `_apply_mods`. Without a lexicon, `a` and `s` use the GDScript defaults."""
    for m in mods:
        if m == "cap":
            s = sentence_case(s)
        elif m == "capall":
            s = godot_capitalize(s)
        elif m == "lower":
            s = s.lower()
        elif m == "a":
            s = article(s, lexicon) + " " + s
        elif m == "s":
            s = plural(s, lexicon)
        elif m == "pos":
            s += "'" if s.endswith("s") else "'s"
        elif m == "ed":
            s += "d" if s.endswith("e") else "ed"
    return s


# --------------------------------------------------------------------------- voice


@dataclass
class Profile:
    """A speaker: 8 trait axis values (-100..100, positive pole first), mood, opinion."""

    id: str
    traits: list
    mood: int = 0
    opinion: int = 0
    doc: str = ""
    role: str = ""  # speaker.role ("role.guard"); "" = sampled per line like any other context path

    def pole(self, name: str) -> int:
        idx, sign = POLES[name]
        return int(self.traits[idx]) * sign

    def strong_poles(self, threshold: int = 20) -> dict[str, int]:
        out = {}
        for p in POLES:
            v = self.pole(p)
            if v >= threshold:
                out[p] = v
        return out


def eval_bool(expr: str, atom) -> bool:
    """text_grammar.gd `eval_pred`'s boolean layer, in the game's order.

    The expression is stripped; "" and "true" hold, "false" does not. Then it is split on
    " or " (any part holds) before " and " (every part holds), so `and` binds tighter:
    "a and b or c" is (a and b) or c. Parts run left to right and stop at the first part
    that decides, like the GDScript loops. As with Godot's `split`, empty parts are kept
    and an empty part holds ("a or " is always true, "a and " is just a). Anything else
    goes to `atom` (comparisons, flags, `!flag`, `has:`).
    """
    p = expr.strip()
    if p == "" or p == "true":
        return True
    if p == "false":
        return False
    if " or " in p:
        for part in p.split(" or "):
            if eval_bool(part, atom):
                return True
        return False
    if " and " in p:
        for part in p.split(" and "):
            if not eval_bool(part, atom):
                return False
        return True
    return atom(p)


_TIME_OPENERS = {"morning": ("dawn", "morning"), "good morning": ("dawn", "morning"),
                 "afternoon": ("noon", "afternoon"), "good afternoon": ("noon", "afternoon"),
                 "evening": ("dusk", "evening", "night"), "good evening": ("dusk", "evening", "night")}


def time_ok(frag: dict, now) -> bool:
    """text_grammar.gd `_time_ok`: a fragment with no `when` that opens with a time-of-day
    greeting ("Morning.", "Good evening, friend.") is only said at that time of day.

    `now` is the place's time ("dawn" .. "small_hours"), "" when unknown (always true), or a
    zero-argument callable that returns it, called only when the fragment opens with a greeting.
    """
    if frag.get("when"):
        return True
    t = frag["t"].lower()
    for k, times in _TIME_OPENERS.items():
        if t.startswith(k) and len(t) > len(k) and t[len(k)] in (".", "!", ",", " "):
            if k == "evening" and t.startswith("evening star"):
                continue
            cur = now() if callable(now) else now
            if cur == "":
                return True
            return cur in times
    return True


_OPINION_ORDER = {"hostile": 0, "adoring": 1, "wary": 2, "friendly": 3}


def ordered_opinion_bands(bands) -> list:
    """text_grammar.gd `_ordered_opinion_bands`: hostile before wary, adoring before friendly
    (first match wins, so opinion -80 is hostile, not wary)."""
    return sorted(bands, key=lambda b: _OPINION_ORDER.get(b.get("id", ""), 9))


def parse_threshold(expr: str):
    """'mood >= 50' -> ('mood', '>=', 50)."""
    m = IN_RE.match(expr) or PRED_RE.match(expr)
    if not m:
        return None
    return m.group(1), m.group(2), m.group(3)


class Voice:
    def __init__(self, voice: dict, knobs: dict | None = None):
        self.voice = voice or {}
        self.knobs = {"content.whimsy": 1.0, "content.gore": "low", "dialogue.verbosity": "normal", "dialogue.variety": 1.0,
                      "dialogue.quirk_tics": 1.0}
        self.knobs.update(knobs or {})
        sel = self.voice.get("selection", {})
        self.threshold = int(sel.get("trait_threshold", 20))
        self.min_weight = float(sel.get("min_weight", 0.02))
        verb = self.voice.get("knob_multipliers", {}).get("dialogue.verbosity", {})
        self.verbosity_keep = float(verb.get(self.knobs["dialogue.verbosity"], {}).get("verbosity_keep", 0.5))
        self.role_multipliers = self.voice.get("role_multipliers", {})
        self.place_multipliers = self.voice.get("place_multipliers", [])

    def tag_multipliers(self, profile: Profile) -> dict[str, float]:
        """The tag_mult factors that depend only on the profile and the knobs (cached per profile)."""
        mult: dict[str, float] = {}

        def mul(table):
            for tag, m in table.items():
                if isinstance(m, (int, float)):
                    mult[tag] = mult.get(tag, 1.0) * float(m)

        for pole, s in profile.strong_poles(self.threshold).items():
            table = self.voice.get("trait_multipliers", {}).get(pole, {})
            mul({t: 1 + (m - 1) * (s / 100.0) for t, m in table.items()})
        for band in self.voice.get("mood_bands", []):
            if _band_holds(band.get("when", ""), {"mood": profile.mood}):
                mul(band.get("mult", {}))
                break
        for band in ordered_opinion_bands(self.voice.get("opinion_bands", [])):
            if _band_holds(band.get("when", ""), {"opinion": profile.opinion}):
                mul(band.get("mult", {}))
                break
        knob = self.voice.get("knob_multipliers", {})
        if "content.whimsy" in knob:
            mul({knob["content.whimsy"].get("tag", "whimsy"): float(self.knobs["content.whimsy"])})
        gore = knob.get("content.gore", {}).get(self.knobs["content.gore"])
        if isinstance(gore, dict):
            mul(gore)
        # tag_mult: `chatty` x knob_multipliers["dialogue.verbosity"][verbosity]["chatty"] (terse 0.4, chatty 1.6)
        verb = knob.get("dialogue.verbosity", {}).get(self.knobs["dialogue.verbosity"], {})
        if isinstance(verb, dict) and isinstance(verb.get("chatty"), (int, float)):
            mul({"chatty": float(verb["chatty"])})
        return mult

    def line_multipliers(self, base: dict[str, float], role, holds) -> dict[str, float]:
        """`base` (tag_multipliers) times tag_mult's per-line factors: the speaker's role
        (`role_multipliers[speaker.role]`) and every `place_multipliers` entry whose `when`
        holds (all that hold apply, not only the first)."""
        mult = dict(base)

        def mul(table):
            for tag, m in table.items():
                if isinstance(m, (int, float)):
                    mult[tag] = mult.get(tag, 1.0) * float(m)

        table = self.role_multipliers.get(role, {}) if isinstance(role, str) else {}
        if isinstance(table, dict):
            mul(table)
        for pm in self.place_multipliers:
            if holds(str(pm.get("when", ""))):
                mul(pm.get("mult", {}))
        return mult

    def weight(self, frag: dict, mult: dict[str, float], now="") -> float:
        """text_grammar.gd `fragment_weight`: 0 when the time-of-day check drops the fragment or a
        tag multiplier takes it to 0; otherwise w x tags, flattened by `dialogue.variety`, and only
        then floored at `min_weight`. So the floor is not itself flattened, and a fragment with no
        tags and w 0 still gets the floor, as in the game."""
        if not time_ok(frag, now):
            return 0.0
        w = frag["w"]
        for t in frag["tags"]:
            w *= mult.get(t, 1.0)
            if w <= 0:
                return 0.0
        v = float(self.knobs.get("dialogue.variety", 1.0))
        w = max(w, 0.0) ** (1.0 / (0.5 + v))  # Godot: pow(negative, x) is NaN, and maxf(NaN, floor) is the floor
        return max(w, self.min_weight)


def _band_holds(expr: str, values: dict) -> bool:
    p = parse_threshold(expr)
    if not p:
        return False
    lhs, op, rhs = p
    if lhs not in values:
        return False
    return _compare(values[lhs], op, _parse_rhs(rhs))


def _parse_rhs(rhs: str):
    rhs = rhs.strip()
    if rhs.startswith("[") and rhs.endswith("]"):
        return [x.strip() for x in rhs[1:-1].split(",") if x.strip()]
    try:
        return float(rhs)
    except ValueError:
        return rhs


def _num(v):
    if isinstance(v, bool):
        return float(v)
    if isinstance(v, (int, float)):
        return float(v)
    if isinstance(v, str):
        if v in ORDINALS:
            return float(ORDINALS[v])
        try:
            return float(v)
        except ValueError:
            return None
    return None


def _compare(lv, op, rv) -> bool:
    if op == "in":
        return isinstance(rv, list) and lv is not None and str(lv) in rv
    if op in ("==", "!="):
        eq = (str(lv) == str(rv)) if not isinstance(rv, float) else (_num(lv) == rv)
        return eq if op == "==" else not eq
    a, b = _num(lv), _num(rv)
    if a is None or b is None:
        return False
    return {">=": a >= b, "<=": a <= b, ">": a > b, "<": a < b}[op]


# --------------------------------------------------------------------------- scenario


class Domains:
    """Values each predicate path can take, collected from every `when` in the theme + core."""

    def __init__(self):
        self.strings: dict[str, set] = {}
        self.numbers: dict[str, set] = {}
        self.flags: set = set()
        self.has: set = set()

    def learn(self, expr: str):
        e = expr.strip()
        if e in ("", "true", "false"):
            return
        for sep in (" or ", " and "):  # the same split eval_bool makes
            if sep in e:
                for part in e.split(sep):
                    self.learn(part)
                return
        if e.startswith("has:"):
            self.has.add(e)
            return
        if e.startswith("!"):
            self.flags.add(e[1:].strip())
            return
        p = parse_threshold(e)
        if not p:
            if re.fullmatch(r"[\w.]+", e):
                self.flags.add(e)
            return
        lhs, op, rhs = p
        val = _parse_rhs(rhs)
        if isinstance(val, list):
            self.strings.setdefault(lhs, set()).update(val)
        elif isinstance(val, float):
            self.numbers.setdefault(lhs, set()).add(val)
        else:
            self.strings.setdefault(lhs, set()).add(val)


class Scenario:
    """Per-line context. Trait / mood / opinion come from the profile; knobs from Voice;
    every other path is sampled lazily (once per line) from its learned domain:
    a string path with 4+ values picks one of them uniformly (or 'other'); a path with
    1-3 values is treated as a special state, set with total probability `p_flag`;
    a number picks a band around the thresholds; a flag or `has:` test is true with
    probability `p_flag`.
    """

    def __init__(self, profile: Profile, voice: Voice, domains: Domains, rng: SplitMix64, p_flag: float = 0.25):
        self.profile = profile
        self.voice = voice
        self.domains = domains
        self.rng = rng
        self.p_flag = p_flag
        self.cache: dict = {}

    def value(self, path: str):
        if path in POLES:
            return self.profile.pole(path)
        if path in ("mood", "speaker.mood"):
            return self.profile.mood
        if path in ("opinion", "rel.opinion"):
            return self.profile.opinion
        if path == "speaker.role" and self.profile.role:
            return self.profile.role
        if path in self.voice.knobs:
            return self.voice.knobs[path]
        if path in self.cache:
            return self.cache[path]
        strs = sorted(self.domains.strings.get(path, ()))
        nums = sorted(self.domains.numbers.get(path, ()))
        if len(strs) >= 4:  # categorical (fact.kind, speaker.role...): uniform, plus "other"
            v = self.rng.pick(strs + ["other"])
        elif strs:  # few values = a special state (health == dying): each p_flag / n
            v = self.rng.pick(strs) if self.rng.chance(self.p_flag) else "other"
        elif nums:
            step = 0.1 if any(n != int(n) for n in nums) else 1
            cands = [nums[0] - step] + [x for n in nums for x in (n - step, n, n + step)] + [nums[-1] + step]
            v = self.rng.pick(cands)
        else:
            v = self.rng.chance(self.p_flag)
        self.cache[path] = v
        return v

    def holds(self, expr: str) -> bool:
        """A `when` predicate: the game's boolean layer (eval_bool) over this scenario's atoms."""
        return eval_bool(expr, self._atom)

    def time_of_day(self) -> str:
        """place.time for the time-of-day opener check. "" (unknown, so the line is kept, as the
        game does with no place.time) when the data never tests place.time or the sampler drew
        its catch-all "other", which the game never has."""
        if not self.domains.strings.get("place.time"):
            return ""
        v = self.value("place.time")
        return v if isinstance(v, str) and v != "other" else ""

    def _atom(self, e: str) -> bool:
        e = e.strip()
        if e.startswith("has:"):
            if e not in self.cache:
                self.cache[e] = self.rng.chance(self.p_flag)
            return self.cache[e]
        if e.startswith("!"):
            rest = e[1:]
            if rest.strip() in ("true", "false"):
                return True  # the game reads "!true" as "not <the context path named true>", which is unset
            return not self._atom(rest)
        p = parse_threshold(e)
        if not p:
            v = self.value(e)
            return bool(v) and v != "other"
        lhs, op, rhs = p
        return _compare(self.value(lhs), op, _parse_rhs(rhs))


# --------------------------------------------------------------------------- expansion


@dataclass
class Line:
    root: str
    text: str
    failures: list = field(default_factory=list)  # (kind, symbol, via)
    fragments: list = field(default_factory=list)  # (symbol, fragment index)
    transforms: list = field(default_factory=list)


class Expander:
    def __init__(self, theme: Theme, voice: Voice, domains: Domains, transforms: bool = True,
                 state_transforms: bool = False):
        self.theme = theme
        self.voice = voice
        self.domains = domains
        self.use_transforms = transforms
        # slur (speaker.drunk) and quirk_interject (speaker.quirks) hang on rare speaker state that the
        # scenario sampler would switch on for about a quarter of all lines, which inflates the variety
        # figures. They are ported and tested either way; the sampling run uses them only when asked.
        self.skip_ops = () if state_transforms else STATE_OPS
        self._mult_cache: dict[str, dict] = {}

    def mult(self, profile: Profile) -> dict:
        if profile.id not in self._mult_cache:
            self._mult_cache[profile.id] = self.voice.tag_multipliers(profile)
        return self._mult_cache[profile.id]

    def line_mult(self, sc: "Scenario", profile: Profile) -> dict:
        """The profile's multipliers times this line's role and place multipliers, worked out once
        per line, the first time a tagged fragment is weighed."""
        key = "\x00line_mult"
        if key not in sc.cache:
            sc.cache[key] = self.voice.line_multipliers(self.mult(profile), sc.value("speaker.role"), sc.holds)
        return sc.cache[key]

    def expand_line(self, root: str, profile: Profile, rng: SplitMix64) -> Line:
        sc = Scenario(profile, self.voice, self.domains, rng)
        line = Line(root=root, text="")
        # text_grammar.gd realise(): expand, tidy, transforms, then tidy + sentence case + final tidy
        text = tidy(self._expand_symbol(root, [], sc, line, profile, 0))
        if self.use_transforms and text != "":
            text = self._transform(text, sc, line, profile)
        line.text = tidy(sentence_case(tidy(text)))
        return line

    def _pick(self, name, sc, line, profile):
        """text_grammar.gd `expand`: the candidates are the fragments whose `when` holds and whose
        fragment_weight is above 0; with none, the first fragment that has no `when`."""
        frags = self.theme.symbols[name]
        ok = [i for i, f in enumerate(frags) if all(sc.holds(p) for p in f["when"])]
        mult = self.line_mult(sc, profile) if any(frags[i]["tags"] for i in ok) else self.mult(profile)
        cands, weights = [], []
        for i in ok:
            w = self.voice.weight(frags[i], mult, sc.time_of_day)
            if w > 0:
                cands.append(i)
                weights.append(w)
        if cands:
            return cands[sc.rng.pick_weighted(weights)]
        for i, f in enumerate(frags):  # the game's fallback: the first fragment with no `when`
            if not f["when"]:
                return i
        return None

    def _expand_symbol(self, name, via, sc, line, profile, depth):
        if depth > MAX_DEPTH:
            line.failures.append(("recursion_limit", name, "/".join(via)))
            return ""
        if not self.theme.symbols.get(name):
            line.failures.append(("empty_symbol", name, "/".join(via)))
            return ""
        idx = self._pick(name, sc, line, profile)
        if idx is None:
            line.failures.append(("filtered_empty", name, "/".join(via)))
            return ""
        line.fragments.append((name, idx))
        return self._expand_text(self.theme.symbols[name][idx]["t"], via + [name], sc, line, profile, depth + 1, {})

    def _expand_text(self, text, via, sc, line, profile, depth, bindings):
        text = text.replace("##", HASH_SENTINEL)

        def bind(m):
            key, sym = m.group(1), m.group(2)
            base, mods = self.theme.resolve(sym, bindings)
            if base is None:
                line.failures.append(("unknown_symbol", sym, "/".join(via)))
                bindings[key] = "[[" + sym + "]]"
            else:
                bindings[key] = apply_mods(self._expand_symbol(base, via, sc, line, profile, depth), mods, self.theme.lexicon)
            return ""

        text = BIND_RE.sub(bind, text)
        text = OPT_RE.sub(lambda m: m.group(1) if sc.rng.chance(self.voice.verbosity_keep) else "", text)

        def ref(m):
            base, mods = self.theme.resolve(m.group(1), bindings)
            if base is None:
                line.failures.append(("unknown_symbol", m.group(1), "/".join(via)))
                return "[[" + m.group(1) + "]]"
            if base in bindings:
                return apply_mods(bindings[base], mods, self.theme.lexicon)
            return apply_mods(self._expand_symbol(base, via, sc, line, profile, depth), mods, self.theme.lexicon)

        text = REF_RE.sub(ref, text)
        # variables stay as readable placeholders: {path}
        text = VAR_RE.sub(lambda m: "{" + m.group(1).split("|")[0] + "}", text)
        return text.replace(HASH_SENTINEL, "#")

    def _sub(self, symbol, sc, line, profile):
        """A transform's symbol, expanded raw like the game's `expand(sym, ...)`; None if it does not exist."""
        if symbol not in self.theme.symbols:
            line.failures.append(("unknown_symbol", symbol, "transform"))
            return None
        return self._expand_symbol(symbol, ["transform"], sc, line, profile, 1)

    def _transform(self, text, sc, line, profile):
        """text_grammar.gd `_transforms`: voice.json's list in order, each at most once per line."""
        tics = float(self.voice.knobs.get("dialogue.quirk_tics", 1.0))
        for t in self.voice.voice.get("transforms", {}).get("list", []):
            when = str(t.get("when", "") or "")
            if when.strip() and not sc.holds(when):
                continue
            if t.get("unless") and sc.holds(t["unless"]):
                continue
            chance = float(t.get("chance", 1.0))
            if t.get("scale_by"):
                pole = profile.pole(t["scale_by"]) if t["scale_by"] in POLES else 0
                chance *= min(1.0, max(0.0, pole / 100.0))
            if t.get("scale_knob"):
                chance *= tics
            if sc.rng.unit() >= chance:
                continue
            op = str(t.get("op", ""))
            if op in self.skip_ops:
                continue
            sym = str(t.get("symbol", "") or "")
            sub = None
            unit = 0.0
            if op in ("prefix", "suffix", "interject", "slur"):
                sub = self._sub(sym, sc, line, profile)
            elif op == "quirk_interject":
                sub = self._sub("quirk.tic", sc, line, profile)
            elif op == "address":
                if ADDRESS_PLACEHOLDER.lower() not in text.lower():
                    unit = sc.rng.unit()
            if op == "slur":
                # The game slurs rendered text; keep the preview's {path} placeholders out of it
                # ("{listener.address}" must not become "{listener.addresh}").
                masked, vars_ = _mask_vars(text)
                new = _unmask_vars(apply_transform(op, masked, sub), vars_)
            else:
                new = apply_transform(op, text, sub, address=ADDRESS_PLACEHOLDER, unit=unit)
            if new != text:
                line.transforms.append(t.get("id", op))
            text = new
        return text


STATE_OPS = ("slur", "quirk_interject")

# The preview leaves {path} variables unfilled, so the address transform inserts this placeholder
# where the game inserts the rendered `listener.address`.
ADDRESS_PLACEHOLDER = "{listener.address}"


_MASK_RE = re.compile("\x01\x02*\x03")


def _mask_vars(text: str) -> tuple[str, list[str]]:
    """Swap each {path} placeholder for a same-length run with no spaces or letters (positions keep)."""
    found = []

    def sub(m):
        found.append(m.group(0))
        return "\x01" + "\x02" * (len(m.group(0)) - 2) + "\x03"

    return VAR_RE.sub(sub, text), found


def _unmask_vars(text: str, found: list[str]) -> str:
    it = iter(found)
    return _MASK_RE.sub(lambda m: next(it), text)


def append_clause(line: str, tail: str) -> str:
    """text_grammar.gd `_append_clause`: append a suffix or quirk tic after `_end_punct(line)`,
    preserving lowercase continuation when a period/ellipsis meets a leading `...`."""
    base = end_punct(line)
    if base.endswith(".") and tail.startswith("..."):
        if base.endswith("..."):
            rest = tail[3:].strip()
            return base if rest == "" else base + " " + rest
        return base + " " + tail
    return base + " " + sentence_case(tail)


def apply_transform(op: str, line: str, sub: str | None = None, *, address: str = "", unit: float = 0.0, names=()) -> str:
    """One transform op from text_grammar.gd `_transforms`, as pure text.

    `sub` is the op's symbol already expanded (None when the symbol does not exist, which
    makes prefix / suffix / interject / slur / quirk_interject do nothing, as in the game).
    `address` is `listener.address`; `unit` is the RNG draw the address op compares with 0.5
    (below 0.5 puts the address in front); `names` are known proper names preserved by `_lower_first`.
    """
    if op in ("prefix", "interject"):
        if sub is not None and sub != "":
            line = join_prefix(sub, line, names)
    elif op == "suffix":
        if sub is not None and sub != "":
            line = append_clause(line, sub)
    elif op == "stutter_first_word":
        w = line.split(" ", 1)[0]
        if len(w) > 1 and w[0].upper() != w[0].lower():
            line = w[0] + "-" + line
    elif op == "end_ellipsis":
        line = line.rstrip(".!?") + "..."
    elif op == "end_exclaim":
        if line.endswith(".") and not line.endswith("..."):
            line = line[:-1] + "!"
    elif op == "slur":
        line = line.replace("ss", "sh").replace("s ", "sh ")
        if sub is not None:
            sp = line.find(" ", len(line) // 2)
            if sp > 0:
                line = line[:sp] + " " + sub + line[sp:]
    elif op == "address":
        if address != "" and address.lower() not in line.lower():
            if unit < 0.5:
                line = sentence_case(address) + ", " + lower_first(line, names)
            else:
                core = line.rstrip(".!?")
                tail = line[len(core):]
                line = core + ", " + address + (tail if tail != "" else ".")
    elif op == "quirk_interject":
        if sub is not None and sub != "":
            line = append_clause(line, sub)
    return line


def learn_domains(theme: Theme, extra_exprs=()) -> Domains:
    d = Domains()
    for frags in theme.symbols.values():
        for f in frags:
            for p in f["when"]:
                d.learn(p)
    for e in extra_exprs:
        d.learn(e)
    return d
