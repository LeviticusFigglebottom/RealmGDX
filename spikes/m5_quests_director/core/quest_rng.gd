class_name M5QuestRng
extends RefCounted
## Deterministic counter-based SplitMix64 RNG and canonical 64-bit state hasher
## for M5 Quests, Beat Engine, and Situation Density Director.
## Follows SIM_CONTRACT §4.3 strictly:
##   - ZERO global RNG state; ZERO raw randf()/randi()/randomize().
##   - Stream constants match SIM_CONTRACT §4.3 (0x0A QST domain) bit-for-bit.

const STREAM_QST_DETECT := 0x0A01
const STREAM_QST_BEAT := 0x0A02
const STREAM_QST_TWIST := 0x0A03
const STREAM_QST_DIRECTOR := 0x0A04
const STREAM_QST_REWARD := 0x0A05
const STREAM_QST_MOOT := 0x0A06
const STREAM_QST_COMPLICATION := 0x0A07
const STREAM_QST_CALLBACK := 0x0A08

const FNV_OFFSET := 1469598103934665603
const FNV_PRIME := 1099511628211
const MASK_53 := 0x1fffffffffffff
const MASK_32 := 0xffffffff


## Logical (unsigned) right shift for GDScript signed 64-bit int.
static func ushr(x: int, n: int) -> int:
	if n <= 0:
		return x
	if n >= 64:
		return 0
	return ((x >> 1) & 0x7fffffffffffffff) >> (n - 1)


## SplitMix64 mixing finaliser (Steele/Vigna; identical across platforms).
static func splitmix64(x: int) -> int:
	var z: int = x + -7046029254386353131         # 0x9e3779b97f4a7c15 signed int64
	z = (z ^ ushr(z, 30)) * -4658895280553007687   # 0xbf58476d1ce4e5b9 signed int64
	z = (z ^ ushr(z, 27)) * -7723592293110705685   # 0x94d049bb133111eb signed int64
	return z ^ ushr(z, 31)


## Counter-based 64-bit hash: rng(world_seed, entity_id, stream, key, n).
static func draw_u64(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	var h := splitmix64(world_seed ^ 0x52454c4d5f524e47)  # "RELM_RNG"
	h = splitmix64(h ^ entity_id)
	h = splitmix64(h ^ ((stream << 32) ^ (stream * 0x9e3779b1)))
	h = splitmix64(h ^ key)
	return splitmix64(h ^ n)


## Deterministic uniform float in [0.0, 1.0).
static func draw_float01(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> float:
	var u := draw_u64(world_seed, entity_id, stream, key, n)
	var top53 := ushr(u, 11) & MASK_53
	return float(top53) / float(MASK_53 + 1)


## Deterministic integer in [lo, hi] inclusive.
static func draw_int_range(world_seed: int, entity_id: int, stream: int, key: int, n: int, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	var span: int = hi - lo + 1
	var u := draw_u64(world_seed, entity_id, stream, key, n)
	var pos := u & 0x7fffffffffffffff
	return lo + (pos % span)


## Deterministic boolean draw against probability p in [0.0, 1.0].
static func draw_chance(world_seed: int, entity_id: int, stream: int, key: int, n: int, p: float) -> bool:
	if is_nan(p) or p <= 0.0:
		return false
	if p >= 1.0:
		return true
	return draw_float01(world_seed, entity_id, stream, key, n) < p


## Irwin-Hall bell distribution in [-2*spread, +2*spread] (SIM_CONTRACT §4.2).
static func draw_bell(world_seed: int, entity_id: int, stream: int, key: int, spread: float, n: int = 0) -> float:
	if is_nan(spread) or is_inf(spread) or spread <= 0.0:
		return 0.0
	var s := 0.0
	for i in 4:
		s += draw_float01(world_seed, entity_id, stream, key, n * 4 + i)
	return (s - 2.0) * spread


## Deterministic weighted pick over an Array of positive finite floats; returns chosen index (or -1 if empty, 0 if all non-positive/non-finite).
static func pick_weighted_index(weights: Array, world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	if weights.is_empty():
		return -1
	var clean_weights: Array[float] = []
	var total := 0.0
	for w_v in weights:
		var w := 0.0
		if (w_v is float or w_v is int) and not (w_v is bool):
			var wf := float(w_v)
			if not is_nan(wf) and not is_inf(wf) and wf > 0.0:
				w = wf
		clean_weights.append(w)
		total += w
	if total <= 0.0 or is_nan(total) or is_inf(total):
		return 0
	var target := draw_float01(world_seed, entity_id, stream, key, n) * total
	var acc := 0.0
	for i in clean_weights.size():
		var w := clean_weights[i]
		if w <= 0.0:
			continue
		acc += w
		if target < acc:
			return i
	for i in range(clean_weights.size() - 1, -1, -1):
		if clean_weights[i] > 0.0:
			return i
	return 0


## Picks one item deterministically from a non-empty Array.
static func pick_from(items: Array, world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> Variant:
	if items.is_empty():
		return null
	var idx := draw_int_range(world_seed, entity_id, stream, key, n, 0, items.size() - 1)
	return items[idx]


## Canonical 64-bit hash of any UTF-8 String.
static func hash_string(s: String, init_hash: int = FNV_OFFSET) -> int:
	var h := init_hash
	var bytes := s.to_utf8_buffer()
	for b: int in bytes:
		h = (h ^ b) * FNV_PRIME
	return splitmix64(h)


## Canonical 64-bit hash of an arbitrary JSON-compatible Variant (sorted dictionary keys!).
static func hash_variant(v: Variant, init_hash: int = FNV_OFFSET) -> int:
	var h := init_hash
	if v == null:
		return hash_string("null", h)
	if v is bool:
		return hash_string("b:1" if v else "b:0", h)
	if v is int:
		return splitmix64(h ^ (int(v) + 0x517cc1b7))
	if v is float:
		var fv := float(v)
		if is_nan(fv):
			return hash_string("f:nan", h)
		if is_inf(fv):
			return hash_string("f:+inf" if fv > 0.0 else "f:-inf", h)
		if absf(fv) < 1e15 and absf(fv - round(fv)) < 1e-9:
			return splitmix64(h ^ (int(round(fv)) + 0x517cc1b7))
		if absf(fv) >= 9e12:
			return hash_string("f:%s" % str(fv), h)
		var q := int(round(fv * 1000000.0))
		return splitmix64(h ^ (q + 0x243f6a88))
	if v is String or v is StringName:
		return hash_string("s:" + String(v), h)
	if v is Array:
		h = hash_string("arr:%d" % (v as Array).size(), h)
		for item: Variant in (v as Array):
			h = hash_variant(item, h)
		return h
	if v is Dictionary:
		var d: Dictionary = v
		var keys: Array = d.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		h = hash_string("dict:%d" % keys.size(), h)
		for k: Variant in keys:
			h = hash_string("k:" + String(k), h)
			h = hash_variant(d[k], h)
		return h
	return hash_string(str(v), h)


## Format a 64-bit int as a 16-character unsigned lowercase hex string (lossless across JSON!).
static func to_hex64(x: int) -> String:
	var hi: int = ushr(x, 32) & MASK_32
	var lo: int = x & MASK_32
	return "%08x%08x" % [hi, lo]


## Parse a 16-character hex string back into the exact signed 64-bit int.
static func from_hex64(hex: String) -> Dictionary:
	var s := hex.strip_edges().to_lower()
	if s.begins_with("0x"):
		s = s.substr(2)
	if s.length() != 16:
		return {"ok": false, "value": 0, "error": "invalid hex64 length: %s" % hex}
	for i in 16:
		var c := s.unicode_at(i)
		var is_hex := (c >= 48 and c <= 57) or (c >= 97 and c <= 102)
		if not is_hex:
			return {"ok": false, "value": 0, "error": "non-hex character in hex64: %s" % hex}
	var hi := ("0x" + s.substr(0, 8)).hex_to_int()
	var lo := ("0x" + s.substr(8, 8)).hex_to_int()
	return {"ok": true, "value": (hi << 32) | (lo & MASK_32), "error": ""}
