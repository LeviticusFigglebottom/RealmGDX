"""Bit-exact Python mirror of the counter-based draws in game/core/rng.gd (RealmRng).

GDScript ints are signed 64-bit and wrap on overflow. Here every value is kept as an unsigned 64-bit
int (masked), which gives the same bits. Use to_signed() to compare with a value printed by Godot.

Only the calls the world grammar needs are mirrored: splitmix64, draw_u64, draw_f01, draw_chance,
pick_weighted (alias pick_weighted_index) and hash_string. hash_string keeps rng.gd's own FNV offset
constant (1469598103934665603), which is not the textbook FNV-1a offset; mirror it, do not "fix" it here.
"""
from __future__ import annotations

import math

MASK64 = (1 << 64) - 1
MASK_53 = (1 << 53) - 1
FNV_OFFSET = 1469598103934665603  # as written in rng.gd
FNV_PRIME = 1099511628211
RELM_RNG = 0x52454C4D5F524E47  # "RELM_RNG"
STREAM_WG_POI = 0x010B


def u64(x: int) -> int:
    return x & MASK64


def to_signed(x: int) -> int:
    x &= MASK64
    return x - (1 << 64) if x >> 63 else x


def to_hex64(x: int) -> str:
    """Same text as RealmRng.to_hex64: 16 lowercase hex digits of the unsigned value."""
    return f"{x & MASK64:016x}"


def splitmix64(x: int) -> int:
    z = u64(x + 0x9E3779B97F4A7C15)
    z = u64((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9)
    z = u64((z ^ (z >> 27)) * 0x94D049BB133111EB)
    return z ^ (z >> 31)


def draw_u64(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
    h = splitmix64(u64(world_seed) ^ RELM_RNG)
    h = splitmix64(h ^ u64(entity_id))
    h = splitmix64(h ^ u64((stream << 32) ^ (stream * 0x9E3779B1)))
    h = splitmix64(h ^ u64(key))
    return splitmix64(h ^ u64(n))


def draw_f01(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> float:
    u = draw_u64(world_seed, entity_id, stream, key, n)
    return float((u >> 11) & MASK_53) / float(MASK_53 + 1)


def draw_chance(world_seed: int, entity_id: int, stream: int, key: int, n: int, p: float) -> bool:
    if math.isnan(p) or p <= 0.0:
        return False
    if p >= 1.0:
        return True
    return draw_f01(world_seed, entity_id, stream, key, n) < p


def pick_weighted(weights, world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
    if not weights:
        return -1
    clean: list[float] = []
    total = 0.0
    max_w = 0.0
    for w_v in weights:
        w = 0.0
        if isinstance(w_v, (int, float)) and not isinstance(w_v, bool):
            wf = float(w_v)
            if math.isfinite(wf) and wf > 0.0:
                w = wf
                max_w = max(max_w, wf)
        clean.append(w)
        total += w
    if max_w <= 0.0:
        return 0
    if not math.isfinite(total):
        total = 0.0
        for i, w in enumerate(clean):
            if w > 0.0:
                clean[i] = w / max_w
                total += clean[i]
    if not math.isfinite(total) or total <= 0.0:
        return 0
    target = draw_f01(world_seed, entity_id, stream, key, n) * total
    acc = 0.0
    for i, w in enumerate(clean):
        if w <= 0.0:
            continue
        acc += w
        if target < acc:
            return i
    for i in range(len(clean) - 1, -1, -1):
        if clean[i] > 0.0:
            return i
    return 0


pick_weighted_index = pick_weighted


def hash_string(s: str, init_hash: int = FNV_OFFSET) -> int:
    h = u64(init_hash)
    for b in s.encode("utf-8"):
        h = u64((h ^ b) * FNV_PRIME)
    return splitmix64(h)
