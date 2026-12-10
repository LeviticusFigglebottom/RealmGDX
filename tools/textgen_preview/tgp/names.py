"""Culture name grammar realiser (docs/CULTURES.md section 5.1, preview flavour).

Follows the documented steps: weighted rules, `<symbol>` expansion depth-first left
to right, `{key}` context fill with a `default` fallback for missing rules,
finishing (whitespace, triple letters, capitalisation, `~` particles, `_` spaces)
and reject-and-redraw on `forbid` / length, up to 8 attempts.

The RNG is the preview SplitMix64, not ChronicleRng, so outputs differ from the
golden `samples` in the theme files. That is expected: this tool measures variety.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field

from .rng import SplitMix64

SYM_RE = re.compile(r"<([^<>]+)>")
KEY_RE = re.compile(r"\{(\w+)\}")
MAX_ATTEMPTS = 8
MAX_DEPTH = 24


class NameGrammarError(Exception):
    pass


@dataclass
class Draw:
    """One realised name plus bookkeeping for the variety report."""

    text: str
    attempts: int
    accepted: bool  # False = all attempts rejected, last attempt kept
    raw: str = ""  # expansion before finishing (for composing full names)
    terminals: list = field(default_factory=list)  # (rule, terminal text) picked
    failures: list = field(default_factory=list)  # (kind, detail)


def normalise_rule(value):
    """Rule value -> list of (text, weight, gloss)."""
    if isinstance(value, str):
        return [(value, 1.0, None)]
    out = []
    for alt in value:
        if isinstance(alt, str):
            out.append((alt, 1.0, None))
        elif isinstance(alt, (list, tuple)) and alt:
            text = alt[0]
            w = alt[1] if len(alt) > 1 else 1
            gloss = alt[2] if len(alt) > 2 else None
            out.append((str(text), float(w), gloss))
        elif isinstance(alt, dict) and "t" in alt:
            out.append((str(alt["t"]), float(alt.get("w", 1)), alt.get("gloss")))
    return out


def finish(raw: str, capitalize: str | None) -> str:
    s = raw.replace("_", " ")
    s = re.sub(r"\s+", " ", s).strip()
    # runs of three or more identical letters are cut to two
    s = re.sub(r"([^\W\d_])\1{2,}", r"\1\1", s)
    if capitalize == "words":
        chars = list(s)
        for i, ch in enumerate(chars):
            if i == 0 or chars[i - 1] in (" ", "-"):
                chars[i] = ch.upper()
        s = "".join(chars)
    # ~x: lower-case x and drop the ~
    s = re.sub(r"~(.)", lambda m: m.group(1).lower(), s)
    s = s.replace("~", "")
    return s


def letter_count(s: str) -> int:
    return sum(1 for ch in s if ch.isalpha())


class NameGrammar:
    """A culture's `names` block from its theme file."""

    def __init__(self, names_block: dict, culture: str = "?"):
        self.culture = culture
        self.min_len = int(names_block.get("min_len", 1))
        self.max_len = int(names_block.get("max_len", 64))
        self.capitalize = names_block.get("capitalize")
        self.forbid_src = list(names_block.get("forbid", []))
        self.forbid = []
        self.bad_forbid = []
        self.forbid_pairs = []
        for pat in self.forbid_src:
            try:
                self.forbid.append(re.compile(pat))
                self.forbid_pairs.append((pat, self.forbid[-1]))
            except re.error as e:  # data bug, report instead of crashing
                self.bad_forbid.append((pat, str(e)))
        self.rules = {k: normalise_rule(v) for k, v in names_block.get("rules", {}).items()}

    # ---- context helpers -------------------------------------------------
    def context_values(self, key: str) -> list[str]:
        """Values a `{key}` can take, inferred from rule names like `cpre_{found}` -> cpre_ford."""
        token = "{" + key + "}"
        vals = set()
        for alts in self.rules.values():
            for text, _, _ in alts:
                for inner in SYM_RE.findall(text):
                    if inner.count(token) != 1 or len(KEY_RE.findall(inner)) != 1:
                        continue
                    pre, post = inner.split(token)
                    for name in self.rules:
                        if len(name) > len(pre) + len(post) and name.startswith(pre) and name.endswith(post):
                            mid = name[len(pre):len(name) - len(post)]
                            if re.fullmatch(r"\w+", mid):
                                vals.add(mid)
        return sorted(vals)

    def resolve_symbol(self, inner: str, ctx: dict):
        """`cpre_{found}` -> rule name, with the documented `default` fallback."""
        filled = KEY_RE.sub(lambda m: str(ctx.get(m.group(1), "default")), inner)
        if filled in self.rules:
            return filled
        fallback = KEY_RE.sub("default", inner)
        if fallback in self.rules:
            return fallback
        return None

    # ---- expansion -------------------------------------------------------
    def _expand(self, text: str, ctx: dict, rng: SplitMix64, draw: Draw, depth: int) -> str:
        if depth > MAX_DEPTH:
            draw.failures.append(("recursion_limit", text))
            return ""
        out = []
        pos = 0
        for m in SYM_RE.finditer(text):
            out.append(KEY_RE.sub(lambda k: str(ctx.get(k.group(1), "{" + k.group(1) + "}")), text[pos:m.start()]))
            inner = m.group(1)
            name = self.resolve_symbol(inner, ctx)
            if name is None:
                draw.failures.append(("unknown_symbol", inner))
                out.append("[[" + inner + "]]")
            else:
                alts = self.rules[name]
                idx = rng.pick_weighted([a[1] for a in alts])
                if idx < 0:
                    draw.failures.append(("empty_rule", name))
                else:
                    t = alts[idx][0]
                    if not SYM_RE.search(t):
                        draw.terminals.append((name, t))
                    out.append(self._expand(t, ctx, rng, draw, depth + 1))
            pos = m.end()
        out.append(KEY_RE.sub(lambda k: str(ctx.get(k.group(1), "{" + k.group(1) + "}")), text[pos:]))
        return "".join(out)

    def rejected(self, name: str) -> bool:
        low = name.lower()
        n = letter_count(name)
        if n < self.min_len or n > self.max_len:
            return True
        return any(rx.search(low) for rx in self.forbid)

    def realise(self, symbol: str, rng: SplitMix64, ctx: dict | None = None, check: bool = True) -> Draw:
        """Realise one name from `symbol`, with reject-and-redraw."""
        ctx = ctx or {}
        if symbol not in self.rules:
            raise NameGrammarError(f"{self.culture}: no rule {symbol!r}")
        last = None
        for attempt in range(1, MAX_ATTEMPTS + 1):
            draw = Draw(text="", attempts=attempt, accepted=True)
            raw = self._expand("<" + symbol + ">", ctx, rng, draw, 0)
            draw.raw = raw
            draw.text = finish(raw, self.capitalize)
            last = draw
            if not check or not self.rejected(draw.text):
                return draw
        last.accepted = False
        return last

    def realise_template(self, template: str, rng: SplitMix64, ctx: dict | None = None) -> Draw:
        """Realise free text containing `<symbol>` references (no reject loop)."""
        ctx = ctx or {}
        draw = Draw(text="", attempts=1, accepted=True)
        raw = self._expand(template, ctx, rng, draw, 0)
        draw.text = finish(raw, self.capitalize)
        return draw

    # ---- static ------------------------------------------------------------
    def form_space(self, symbol: str, ctx: dict | None = None, cap: int = 10**9) -> int:
        """Upper bound on distinct raw forms of `symbol` (before finishing and dedupe)."""
        ctx = ctx or {}
        memo: dict = {}

        def count_text(text, stack):
            total = 1
            for m in SYM_RE.finditer(text):
                name = self.resolve_symbol(m.group(1), ctx)
                if name is None:
                    continue
                total = min(cap, total * count_sym(name, stack))
            return total

        def count_sym(name, stack):
            if name in memo:
                return memo[name]
            if name in stack:
                return 1
            stack = stack | {name}
            n = 0
            for text, w, _ in self.rules[name]:
                if w <= 0:
                    continue
                n = min(cap, n + count_text(text, stack))
            memo[name] = max(1, n)
            return memo[name]

        if symbol not in self.rules:
            return 0
        return count_sym(symbol, frozenset())

    def enumerate_forms(self, symbol: str, ctx: dict | None = None, cap: int = 200_000):
        """Every finished form of `symbol` (ignoring forbid/length), or None above `cap`."""
        ctx = ctx or {}
        if self.form_space(symbol, ctx, cap=cap + 1) > cap:
            return None
        memo: dict = {}

        def enum_text(text, stack):
            acc = [""]
            pos = 0
            for m in SYM_RE.finditer(text):
                lit = text[pos:m.start()]
                name = self.resolve_symbol(m.group(1), ctx)
                opts = enum_sym(name, stack) if name else ["[[" + m.group(1) + "]]"]
                acc = [a + lit + o for a in acc for o in opts]
                pos = m.end()
            return [a + text[pos:] for a in acc]

        def enum_sym(name, stack):
            if name in memo:
                return memo[name]
            if name in stack:
                return [""]
            out = []
            for text, w, _ in self.rules[name]:
                if w > 0:
                    out.extend(enum_text(text, stack | {name}))
            memo[name] = out
            return out

        return {finish(KEY_RE.sub(lambda k: str(ctx.get(k.group(1), "")), s), self.capitalize)
                for s in enum_sym(symbol, frozenset())}

    def dead_terminals(self) -> list[tuple[str, str, str]]:
        """(rule, terminal, forbid pattern): terminals that match an unanchored `forbid`
        pattern on their own, so every name that uses them is rejected and redrawn."""
        out = []
        unanchored = [(src, rx) for src, rx in self.forbid_pairs if "^" not in src and "$" not in src]
        for rule, alts in self.rules.items():
            for text, w, _ in alts:
                if w <= 0 or SYM_RE.search(text) or not text.strip():
                    continue
                low = re.sub(r"~(.)", r"\1", text.replace("_", " ")).lower()
                for src, rx in unanchored:
                    if rx.search(low):
                        out.append((rule, text, src))
                        break
        return out

    def unknown_refs(self) -> list[tuple[str, str]]:
        """(rule, reference) pairs that resolve to no rule under any context value."""
        keys = set()
        for alts in self.rules.values():
            for text, _, _ in alts:
                for inner in SYM_RE.findall(text):
                    keys.update(KEY_RE.findall(inner))
        values = {k: self.context_values(k) or ["default"] for k in keys}
        bad = []
        for rule, alts in self.rules.items():
            for text, _, _ in alts:
                for inner in SYM_RE.findall(text):
                    ks = KEY_RE.findall(inner)
                    if not ks:
                        if inner not in self.rules:
                            bad.append((rule, inner))
                        continue
                    # every value of the context key must resolve (directly or via default)
                    for k in ks:
                        for v in values[k]:
                            if self.resolve_symbol(inner, {k: v}) is None:
                                bad.append((rule, inner.replace("{" + k + "}", v)))
        return sorted(set(bad))
