"""Variety statistics shared by the name and dialogue previews."""

from __future__ import annotations

import re
from collections import Counter

VOWELS = "aeiouyàáâäåæèéêëìíîïòóôöøùúûüý"
SYL_RE = re.compile(rf"[^{VOWELS}\W\d_]*[{VOWELS}]+(?:[^{VOWELS}\W\d_]+$)?", re.IGNORECASE)
WORD_RE = re.compile(r"[\w'{}.\-]+")


def collision_stats(items: list[str]) -> dict:
    n = len(items)
    counts = Counter(items)
    unique = len(counts)
    dup = n - unique
    top = [{"text": t, "count": c} for t, c in _top(counts, 5) if c > 1]
    # chance two random draws are identical, and its inverse ("effective" pool size)
    p2 = sum((c / n) ** 2 for c in counts.values()) if n else 0.0
    return {
        "n": n,
        "unique": unique,
        "unique_ratio": round(unique / n, 4) if n else 0.0,
        "collisions_per_1000": round(dup * 1000.0 / n, 1) if n else 0.0,
        "most_repeated": top,
        "same_pair_chance": round(p2, 5),
        "effective_pool": round(1.0 / p2, 1) if p2 else 0.0,
    }


def syllables(word: str) -> list[str]:
    return [s.lower() for s in SYL_RE.findall(word)]


def top_syllables(names: list[str], k: int = 5) -> list[dict]:
    """Syllables by share of names that contain them."""
    df = Counter()
    for name in names:
        seen = set()
        for w in re.split(r"[\s\-']+", name):
            seen.update(syllables(w))
        df.update(seen)
    n = max(1, len(names))
    return [{"syllable": s, "share": round(c / n, 3)} for s, c in _top(df, k)]


def top_terminals(terminals: list[tuple[str, str]], draws: int, k: int = 5) -> list[dict]:
    """Most-picked terminal fragments (rule, text) by share of draws that used them."""
    c = Counter(terminals)
    n = max(1, draws)
    return [{"rule": r, "text": t, "share": round(v / n, 3)} for (r, t), v in _top(c, k)]


def extremes(items: list[str], k: int = 3) -> dict:
    uniq = sorted({s for s in items if s.strip()}, key=lambda s: (len(s), s))
    return {"shortest": uniq[:k], "longest": list(reversed(uniq[-k:]))}


def top_ngrams(lines: list[str], n: int = 3, k: int = 5) -> list[dict]:
    """Word n-grams by the share of lines containing them (placeholders count as words)."""
    df = Counter()
    for line in set(lines):
        words = [w.lower() for w in WORD_RE.findall(line)]
        grams = {" ".join(words[i:i + n]) for i in range(len(words) - n + 1)}
        df.update(grams)
    total = max(1, len(set(lines)))
    return [{"ngram": g, "share": round(c / total, 3)} for g, c in _top(df, k) if c > 1]


def _top(counter, k):
    """most_common with a stable tie order (count desc, then key), so reports don't depend on hash seeds."""
    return sorted(counter.items(), key=lambda kv: (-kv[1], str(kv[0])))[:k]
