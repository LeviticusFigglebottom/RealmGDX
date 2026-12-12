class_name M7Rng
extends RefCounted
## Deterministic counter-based SplitMix64 RNG, canonical 64-bit Variant hasher,
## and lossless signed int64 hex64 serialization for M7 Progression & Companions.
## Follows SIM_CONTRACT §4 strictly: ZERO global RNG state, ZERO unseeded draws.

# Canonical SIM_CONTRACT §4.3 stream constants used by M7 Progression
const STREAM_GEN_SKILLS := 0x0208
const STREAM_PPL_DECISION := 0x0501
const STREAM_PPL_OPINION := 0x0502
const STREAM_POL_POLICY := 0x0601
const STREAM_POL_SUCCESSION := 0x0602
const STREAM_CNT_BUILDING := 0x0B02
const STREAM_CNT_TEXT := 0x0B0B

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


## SplitMix64 mixing finaliser (Steele/Vigna; platform-identical).
static func splitmix64(x: int) -> int:
	var z: int = x + -7046029254386353131         # 0x9e3779b97f4a7c15
	z = (z ^ ushr(z, 30)) * -4658895280553007687   # 0xbf58476d1ce4e5b9
	z = (z ^ ushr(z, 27)) * -7723592293110705685   # 0x94d049bb133111eb
	return z ^ ushr(z, 31)


## Counter-based 64-bit draw: rng(world_seed, entity_id, stream, key, n).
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


## Deterministic Irwin-Hall bell sample in [-2*spread, +2*spread] (NaN/Inf safe).
static func draw_bell(world_seed: int, entity_id: int, stream: int, key: int, spread: float, n: int = 0) -> float:
	if is_nan(spread) or is_inf(spread) or spread <= 0.0:
		return 0.0
	var s := 0.0
	for i in 4:
		s += draw_float01(world_seed, entity_id, stream, key, n * 4 + i)
	return (s - 2.0) * spread


## Canonical 64-bit hash of any UTF-8 string.
static func hash_string(s: String, init_hash: int = FNV_OFFSET) -> int:
	var h := init_hash
	var bytes := s.to_utf8_buffer()
	for b: int in bytes:
		h = (h ^ b) * FNV_PRIME
	return splitmix64(h)


## Canonical 64-bit hash of an arbitrary JSON-compatible Variant (sorted dictionary keys).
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
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		h = hash_string("dict:%d" % keys.size(), h)
		for k: Variant in keys:
			h = hash_string("k:" + str(k), h)
			h = hash_variant(d[k], h)
		return h
	return hash_string(str(v), h)


## Format signed 64-bit int as 16-char lowercase unsigned hex (lossless across JSON).
static func to_hex64(x: int) -> String:
	var hi: int = ushr(x, 32) & MASK_32
	var lo: int = x & MASK_32
	return "%08x%08x" % [hi, lo]


## Parse 16-char hex string back into the exact signed 64-bit int.
static func from_hex64(hex: Variant) -> Dictionary:
	if not (hex is String):
		return {"ok": false, "value": 0, "error": "hex64 must be a String"}
	var s := String(hex).strip_edges().to_lower()
	if s.begins_with("0x"):
		s = s.substr(2)
	if s.length() != 16:
		return {"ok": false, "value": 0, "error": "invalid hex64 length: %s" % String(hex)}
	for i in 16:
		var c := s.unicode_at(i)
		var is_hex := (c >= 48 and c <= 57) or (c >= 97 and c <= 102)
		if not is_hex:
			return {"ok": false, "value": 0, "error": "non-hex character in hex64: %s" % String(hex)}
	var hi := ("0x" + s.substr(0, 8)).hex_to_int()
	var lo := ("0x" + s.substr(8, 8)).hex_to_int()
	return {"ok": true, "value": (hi << 32) | (lo & MASK_32), "error": ""}


## Strict finite-float validation (rejects bool, String, NaN, Inf).
static func is_valid_finite_number(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		var f := float(v)
		return (not is_nan(f)) and (not is_inf(f))
	return false


## Strict whole-integer validation (rejects bool, NaN, Inf, fractional float, String).
static func is_valid_int(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		var f := float(v)
		if is_nan(f) or is_inf(f):
			return false
		return absf(f - round(f)) < 1e-9 and absf(f) <= 9007199254740991.0
	return false


## Validate a non-negative player_slot integer (MULTIPLAYER_READY.md: 0..N-1).
static func is_valid_slot(v: Variant) -> bool:
	if not is_valid_int(v):
		return false
	return int(v) >= 0


const INT64_MAX := 9223372036854775807
const INT64_MIN := -9223372036854775807 - 1
const INT64_MAX_STR := "9223372036854775807"


## Checked signed 64-bit integer addition (rejects overflow/underflow without wrap).
static func add_int_safe(a: int, b: int) -> Dictionary:
	if b > 0 and a > INT64_MAX - b:
		return {"ok": false, "value": 0, "error": "int64 overflow"}
	if b < 0 and a < INT64_MIN - b:
		return {"ok": false, "value": 0, "error": "int64 underflow"}
	return {"ok": true, "value": a + b, "error": ""}


## Parse a JSON dictionary key as a non-negative integer slot (rejects negative, leading zeros, alpha, or int64 overflow without engine errors).
static func parse_slot_key(k: Variant) -> Dictionary:
	if not (k is String or k is int):
		return {"ok": false, "slot": -1, "error": "slot key must be String or int"}
	var s := str(k).strip_edges()
	if s.is_empty():
		return {"ok": false, "slot": -1, "error": "empty slot key"}
	if s.length() > 1 and s.unicode_at(0) == 48:
		return {"ok": false, "slot": -1, "error": "non-canonical leading zero in slot key: %s" % s}
	if s.length() > 19:
		return {"ok": false, "slot": -1, "error": "slot key int64 overflow: %s" % s}
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return {"ok": false, "slot": -1, "error": "non-digit slot key: %s" % s}
	if s.length() == 19 and s > INT64_MAX_STR:
		return {"ok": false, "slot": -1, "error": "slot key int64 overflow: %s" % s}
	var val := s.to_int()
	if val < 0 or str(val) != s:
		return {"ok": false, "slot": -1, "error": "invalid slot key: %s" % s}
	return {"ok": true, "slot": val, "error": ""}
