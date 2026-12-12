class_name VillagerRng
extends RefCounted
## Counter-based deterministic PRNG for NPC assembly (STYLE_RULES §0, SIM_CONTRACT §4).
## Uses pure 32-bit Murmur3 fmix32 arithmetic split into 16-bit halves so every operation stays
## strictly inside positive signed 64-bit integers with zero overflow or platform dependence.
## Each named stream (`draw(name, idx)`) is completely independent, so adding or reordering a
## feature decision never perturbs any other stream. Never calls global randf()/randi().

const FNV32_OFFSET := 2166136261
const FNV32_PRIME := 16777619
const MASK32 := 0xFFFFFFFF

var _seed_lo: int = 0
var _seed_hi: int = 0
var _cursors := {}


func _init(seed_val: int) -> void:
	_seed_lo = seed_val & MASK32
	_seed_hi = (seed_val >> 32) & MASK32


## 32-bit exact multiply mod 2^32 using 16-bit halves (max intermediate < 2^48, never overflows i64).
static func _mul32(a: int, b: int) -> int:
	a &= MASK32
	b &= MASK32
	var al := a & 0xFFFF
	var ah := (a >> 16) & 0xFFFF
	var bl := b & 0xFFFF
	var bh := (b >> 16) & 0xFFFF
	var lo := al * bl
	var mid := ((al * bh) + (ah * bl)) & 0xFFFF
	return (lo + (mid << 16)) & MASK32


## MurmurHash3 32-bit finaliser (full avalanche, deterministic everywhere).
static func mix32(h: int) -> int:
	h &= MASK32
	h = (h ^ (h >> 16)) & MASK32
	h = _mul32(h, 0x85EBCA6B)
	h = (h ^ (h >> 13)) & MASK32
	h = _mul32(h, 0xC2B2AE35)
	h = (h ^ (h >> 16)) & MASK32
	return h


## Deterministic FNV-1a 32-bit hash of UTF-8 string bytes (independent of Godot's String.hash).
static func hash_str32(s: String) -> int:
	var h := FNV32_OFFSET
	var bytes := s.to_utf8_buffer()
	for b in bytes:
		h = _mul32(h ^ int(b), FNV32_PRIME)
	return h


## Deterministic FNV-1a 64-bit hash (split into two mixed 32-bit words packed into signed 64-bit int
## with bit 63 cleared so it is always a clean non-negative GDScript int).
static func hash_bytes(data: PackedByteArray, salt: int = 0) -> int:
	var h1 := (FNV32_OFFSET ^ (salt & MASK32)) & MASK32
	var h2 := (0x9E3779B9 ^ (((salt >> 16) ^ (salt >> 32)) & MASK32)) & MASK32
	var n := data.size()
	for i in n:
		var b := int(data[i])
		h1 = _mul32(h1 ^ b, FNV32_PRIME)
		h2 = _mul32(h2 ^ (b + (i & 0xFF)), 0x85EBCA6B)
	h1 = mix32(h1 ^ n)
	h2 = mix32(h2 ^ (n * 31))
	return ((h1 & 0x7FFFFFFF) << 32) | h2


## Independent u32 draw for (stream_name, index).
func u32(stream: StringName, index: int = -1) -> int:
	var idx := index
	if idx < 0:
		idx = int(_cursors.get(stream, 0))
		_cursors[stream] = idx + 1
	var sh := hash_str32(String(stream))
	var h := mix32(_seed_lo ^ 0x52454C4D)
	h = mix32(h ^ _seed_hi ^ 0x9E3779B9)
	h = mix32(h ^ sh)
	h = mix32(h ^ (idx & MASK32))
	return h


## Uniform float in [0.0, 1.0).
func unit(stream: StringName, index: int = -1) -> float:
	return float(u32(stream, index)) / 4294967296.0


## True with probability p.
func chance(stream: StringName, p: float, index: int = -1) -> bool:
	if p <= 0.0:
		return false
	if p >= 1.0:
		return true
	return unit(stream, index) < p


## Inclusive integer range [lo, hi].
func range_i(stream: StringName, lo: int, hi: int, index: int = -1) -> int:
	if hi <= lo:
		return lo
	return lo + (u32(stream, index) % (hi - lo + 1))


## Pick uniformly from a non-empty Array.
func pick(stream: StringName, items: Array, index: int = -1) -> Variant:
	if items.is_empty():
		return null
	return items[u32(stream, index) % items.size()]


## Weighted pick from Dictionary {key: weight}. Keys are sorted lexicographically before
## accumulation so Dictionary insertion order can never affect determinism.
func pick_weighted(stream: StringName, weights: Dictionary, fallback: Variant = &"", index: int = -1) -> Variant:
	if weights.is_empty():
		return fallback
	var keys := weights.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var total := 0.0
	for k in keys:
		var w := float(weights[k])
		if w > 0.0:
			total += w
	if total <= 0.0:
		return fallback
	var target := unit(stream, index) * total
	var acc := 0.0
	var last_valid: Variant = fallback
	for k in keys:
		var w := float(weights[k])
		if w <= 0.0:
			continue
		last_valid = k
		acc += w
		if target < acc:
			return k
	return last_valid
