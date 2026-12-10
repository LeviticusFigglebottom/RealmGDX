"""Deterministic RNG for previews (SplitMix64).

This is NOT the contract ChronicleRng: it only has to be deterministic so two
runs with the same seed produce the same report. Every (area, key) gets its own
stream derived from the seed and a stable string hash, so adding a culture or a
topic never shifts the output of the others.
"""

MASK64 = (1 << 64) - 1


def mix64(z: int) -> int:
    """SplitMix64 finaliser."""
    z = (z + 0x9E3779B97F4A7C15) & MASK64
    z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & MASK64
    z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & MASK64
    return z ^ (z >> 31)


def fnv1a64(text: str) -> int:
    h = 0xCBF29CE484222325
    for b in text.encode("utf-8"):
        h ^= b
        h = (h * 0x100000001B3) & MASK64
    return h


class SplitMix64:
    __slots__ = ("state",)

    def __init__(self, seed: int):
        self.state = seed & MASK64

    @classmethod
    def stream(cls, seed: int, *keys: str) -> "SplitMix64":
        s = mix64(seed & MASK64)
        for k in keys:
            s = mix64(s ^ fnv1a64(str(k)))
        return cls(s)

    def next_u64(self) -> int:
        self.state = (self.state + 0x9E3779B97F4A7C15) & MASK64
        z = self.state
        z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & MASK64
        z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & MASK64
        return z ^ (z >> 31)

    def unit(self) -> float:
        """Uniform float in [0, 1)."""
        return (self.next_u64() >> 11) * (1.0 / (1 << 53))

    def chance(self, p: float) -> bool:
        return self.unit() < p

    def below(self, n: int) -> int:
        return int(self.unit() * n) if n > 0 else 0

    def pick(self, seq):
        return seq[self.below(len(seq))]

    def pick_weighted(self, weights) -> int:
        """Index of a weighted pick; first index whose cumulative weight exceeds the target."""
        total = 0.0
        for w in weights:
            total += max(0.0, float(w))
        if total <= 0.0:
            return -1
        target = self.unit() * total
        acc = 0.0
        last = -1
        for i, w in enumerate(weights):
            w = max(0.0, float(w))
            if w <= 0.0:
                continue
            acc += w
            last = i
            if acc > target:
                return i
        return last
