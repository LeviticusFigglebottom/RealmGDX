"""Dialogue grammar expander (`realm-grammar/1`, docs/DIALOGUE.md section 3) for previews.

What it implements:
- `#sym#` / `#sym.mod#` (symbol names contain dots; trailing known modifiers are peeled off),
  `[key:#sym#]` bindings, `(?text?)` optional clauses, `##` literal hash;
- fragments `{t, w, tags, when, once}` with weight `w x product(voice multipliers)`
  (trait poles with the s/100 scaling, first matching mood band, first matching
  opinion band, knob multipliers), `min_weight`, and the `dialogue.variety` flattening;
- `when` predicates (`lhs op rhs`, `flag`, `!flag`, `has:set:value`) evaluated against
  the trait profile for trait / mood / opinion, and against a per-line *scenario
  sampler* for everything else (see Scenario);
- the empty-symbol fallback from voice.json; and the voice transforms whose ops are
  pure text (prefix, suffix, interject, end_ellipsis, end_exclaim, stutter, address).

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

    def add_file(self, area: str, doc: dict):
        names = []
        for name, value in doc.get("symbols", {}).items():
            if name in self.symbols:
                self.duplicates.append((name, self.source[name], area))
            self.symbols[name] = fragments(value)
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
                    for s in enum_text(rest, stack, {**bindings, key: apply_mods(v, mods)}):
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
                    pieces.append([apply_mods(bindings[base], mods)])
                else:
                    pieces.append([apply_mods(v, mods) for v in enum_sym(base, stack)])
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


def tidy(s: str) -> str:
    s = re.sub(r"[ \t]+", " ", s).strip()
    s = re.sub(r" +([,.!?;:])", r"\1", s)
    return s


def apply_mods(s: str, mods) -> str:
    for m in mods:
        if not s:
            continue
        if m == "cap":
            s = s[0].upper() + s[1:]
        elif m == "capall":
            s = " ".join(w[:1].upper() + w[1:] for w in s.split(" "))
        elif m == "lower":
            s = s.lower()
        elif m == "a":
            s = ("an " if s[0].lower() in "aeiou" else "a ") + s
        elif m == "s":
            if s.endswith(("s", "x", "ch", "sh")):
                s += "es"
            elif s.endswith("y") and len(s) > 1 and s[-2] not in "aeiou":
                s = s[:-1] + "ies"
            else:
                s += "s"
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


def parse_threshold(expr: str):
    """'mood >= 50' -> ('mood', '>=', 50)."""
    m = IN_RE.match(expr) or PRED_RE.match(expr)
    if not m:
        return None
    return m.group(1), m.group(2), m.group(3)


class Voice:
    def __init__(self, voice: dict, knobs: dict | None = None):
        self.voice = voice or {}
        self.knobs = {"content.whimsy": 1.0, "content.gore": "low", "dialogue.verbosity": "normal", "dialogue.variety": 1.0}
        self.knobs.update(knobs or {})
        sel = self.voice.get("selection", {})
        self.threshold = int(sel.get("trait_threshold", 20))
        self.min_weight = float(sel.get("min_weight", 0.02))
        verb = self.voice.get("knob_multipliers", {}).get("dialogue.verbosity", {})
        self.verbosity_keep = float(verb.get(self.knobs["dialogue.verbosity"], {}).get("verbosity_keep", 0.5))

    def tag_multipliers(self, profile: Profile) -> dict[str, float]:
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
        for band in self.voice.get("opinion_bands", []):
            if _band_holds(band.get("when", ""), {"opinion": profile.opinion}):
                mul(band.get("mult", {}))
                break
        knob = self.voice.get("knob_multipliers", {})
        if "content.whimsy" in knob:
            mul({knob["content.whimsy"].get("tag", "whimsy"): float(self.knobs["content.whimsy"])})
        gore = knob.get("content.gore", {}).get(self.knobs["content.gore"])
        if isinstance(gore, dict):
            mul(gore)
        return mult

    def weight(self, frag: dict, mult: dict[str, float]) -> float:
        w = frag["w"]
        for t in frag["tags"]:
            w *= mult.get(t, 1.0)
        if w <= 0:
            return 0.0
        w = max(w, self.min_weight)
        v = float(self.knobs.get("dialogue.variety", 1.0))
        return w ** (1.0 / (0.5 + v))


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
        e = expr.strip()
        if e.startswith("has:"):
            if e not in self.cache:
                self.cache[e] = self.rng.chance(self.p_flag)
            return self.cache[e]
        if e.startswith("!"):
            return not self.holds(e[1:])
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
    def __init__(self, theme: Theme, voice: Voice, domains: Domains, transforms: bool = True):
        self.theme = theme
        self.voice = voice
        self.domains = domains
        self.use_transforms = transforms
        self._mult_cache: dict[str, dict] = {}

    def mult(self, profile: Profile) -> dict:
        if profile.id not in self._mult_cache:
            self._mult_cache[profile.id] = self.voice.tag_multipliers(profile)
        return self._mult_cache[profile.id]

    def expand_line(self, root: str, profile: Profile, rng: SplitMix64) -> Line:
        sc = Scenario(profile, self.voice, self.domains, rng)
        line = Line(root=root, text="")
        text = self._expand_symbol(root, [], sc, line, profile, 0)
        if self.use_transforms:
            text = self._transform(text, sc, line, profile)
        line.text = tidy(text)
        return line

    def _pick(self, name, sc, line, profile):
        frags = self.theme.symbols[name]
        mult = self.mult(profile)
        ok = [i for i, f in enumerate(frags) if all(sc.holds(p) for p in f["when"])]
        weights = [self.voice.weight(frags[i], mult) for i in ok]
        if ok and sum(weights) > 0:
            return ok[sc.rng.pick_weighted(weights)]
        if ok:  # retry ignoring tags
            return ok[sc.rng.pick_weighted([max(frags[i]["w"], 1e-9) for i in ok])]
        for i, f in enumerate(frags):  # first fragment with no `when`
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
                bindings[key] = apply_mods(self._expand_symbol(base, via, sc, line, profile, depth), mods)
            return ""

        text = BIND_RE.sub(bind, text)
        text = OPT_RE.sub(lambda m: m.group(1) if sc.rng.chance(self.voice.verbosity_keep) else "", text)

        def ref(m):
            base, mods = self.theme.resolve(m.group(1), bindings)
            if base is None:
                line.failures.append(("unknown_symbol", m.group(1), "/".join(via)))
                return "[[" + m.group(1) + "]]"
            if base in bindings:
                return apply_mods(bindings[base], mods)
            return apply_mods(self._expand_symbol(base, via, sc, line, profile, depth), mods)

        text = REF_RE.sub(ref, text)
        # variables stay as readable placeholders: {path}
        text = VAR_RE.sub(lambda m: "{" + m.group(1).split("|")[0] + "}", text)
        return text.replace(HASH_SENTINEL, "#")

    def _sub(self, symbol, sc, line, profile):
        if symbol not in self.theme.symbols:
            line.failures.append(("unknown_symbol", symbol, "transform"))
            return "[[" + symbol + "]]"
        return tidy(self._expand_symbol(symbol, ["transform"], sc, line, profile, 1))

    def _transform(self, text, sc, line, profile):
        for t in self.voice.voice.get("transforms", {}).get("list", []):
            when = t.get("when")
            if when and not sc.holds(when):
                continue
            if t.get("unless") and sc.holds(t["unless"]):
                continue
            chance = float(t.get("chance", 0))
            if t.get("scale_by") in POLES:
                chance *= max(0, profile.pole(t["scale_by"])) / 100.0
            if not sc.rng.chance(chance):
                continue
            op = t.get("op")
            if op == "prefix" and t.get("symbol"):
                text = self._sub(t["symbol"], sc, line, profile) + " " + text
            elif op == "suffix" and t.get("symbol"):
                text = text + " " + self._sub(t["symbol"], sc, line, profile)
            elif op == "interject" and t.get("symbol"):
                word = self._sub(t["symbol"], sc, line, profile)
                if "," in text:
                    a, b = text.split(",", 1)
                    text = a + ", " + word + "," + b
                else:
                    text = word + " " + text
            elif op == "end_ellipsis":
                text = re.sub(r"[.!?]*$", "...", text.rstrip())
            elif op == "end_exclaim":
                text = re.sub(r"\.$", "!", text.rstrip())
            elif op == "stutter_first_word":
                m = re.match(r"(\W*)(\w)", text)
                if m:
                    text = text[: m.end()] + "-" + m.group(2).lower() + text[m.end():]
            elif op == "address":
                text = ("{listener.address}, " + text) if sc.rng.chance(0.5) else (text.rstrip(".!?") + ", {listener.address}.")
            else:  # slur, quirk_interject: need state this preview does not model
                continue
            line.transforms.append(t.get("id", op))
        return text


def learn_domains(theme: Theme, extra_exprs=()) -> Domains:
    d = Domains()
    for frags in theme.symbols.values():
        for f in frags:
            for p in f["when"]:
                d.learn(p)
    for e in extra_exprs:
        d.learn(e)
    return d
