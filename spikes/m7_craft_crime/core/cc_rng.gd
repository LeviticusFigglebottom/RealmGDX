class_name CcRng
extends RefCounted
## Counter-based deterministic SplitMix64 RNG, canonical 64-bit sorted-key state hasher,
## lossless hex64 int64 codec, and strict zero-crash Variant validators for M7 Track 2.
## Follows SIM_CONTRACT §4 & MULTIPLAYER_READY.md:
##   - ZERO global RNG state; ZERO unseeded engine RNG calls.
##   - Canonical stream constants matching SIM_CONTRACT §4.3.

const STREAM_ECO_TRADE := 0x0406
const STREAM_PPL_WITNESS := 0x0508
const STREAM_POL_JUSTICE := 0x0608
const STREAM_POL_VERDICT := 0x060B
const STREAM_CRF_VARIANCE := 0x0E01
const STREAM_CRF_FEAST := 0x0E04

const FNV_OFFSET := 1469598103934665603
const FNV_PRIME := 1099511628211
const MASK_53 := 0x1fffffffffffff
const MASK_32 := 0xffffffff
const MAX_SAFE_JSON_INT := 9007199254740991
const INT64_MAX := 9223372036854775807


## Logical (unsigned) right shift for GDScript signed 64-bit int.
static func ushr(x: int, n: int) -> int:
	if n <= 0:
		return x
	if n >= 64:
		return 0
	return ((x >> 1) & 0x7fffffffffffffff) >> (n - 1)


## SplitMix64 mixing finaliser (bit-exact across platforms).
static func splitmix64(x: int) -> int:
	var z: int = x + -7046029254386353131         # 0x9e3779b97f4a7c15
	z = (z ^ ushr(z, 30)) * -4658895280553007687   # 0xbf58476d1ce4e5b9
	z = (z ^ ushr(z, 27)) * -7723592293110705685   # 0x94d049bb133111eb
	return z ^ ushr(z, 31)


## Counter-based 64-bit hash: rng(world_seed, entity_id, stream, key, n).
static func draw_u64(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	var h := splitmix64(world_seed ^ 0x52454c4d5f524e47) # "RELM_RNG"
	h = splitmix64(h ^ entity_id)
	h = splitmix64(h ^ (stream * 0x9e3779b1))
	h = splitmix64(h ^ key)
	h = splitmix64(h ^ n)
	return h


## Deterministic uniform float in [0.0, 1.0).
static func draw_float01(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> float:
	var u := draw_u64(world_seed, entity_id, stream, key, n)
	var top53 := ushr(u, 11) & MASK_53
	return float(top53) / float(MASK_53 + 1)


## Deterministic integer in [lo, hi] inclusive (overflow-safe across full int64 range).
static func draw_int_range(world_seed: int, entity_id: int, stream: int, key: int, n: int, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	var diff: int = hi - lo
	if diff >= 0 and diff < INT64_MAX:
		var span: int = diff + 1
		var u := draw_u64(world_seed, entity_id, stream, key, n)
		var pos := u & 0x7fffffffffffffff
		return lo + (pos % span)
	# Huge range >= 2^63 spanning across 0: exact uniform rejection sampling over int64 (>= 50% hit rate per draw).
	for attempt in 64:
		var u := draw_u64(world_seed, entity_id, stream, key, n + attempt)
		if u >= lo and u <= hi:
			return u
	var fallback := draw_u64(world_seed, entity_id, stream, key, n + 64)
	return lo if (fallback & 1) == 0 else hi


## Deterministic triangular/bell distribution in [-2*spread, +2*spread], mean 0.
static func draw_bell(world_seed: int, entity_id: int, stream: int, key: int, spread: float, n: int = 0) -> float:
	if not is_finite(spread) or spread <= 0.0:
		return 0.0
	var a := draw_float01(world_seed, entity_id, stream, key, n * 2)
	var b := draw_float01(world_seed, entity_id, stream, key, n * 2 + 1)
	return ((a + b) - 1.0) * 2.0 * spread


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
	if v is int or v is float:
		if v is int:
			return splitmix64(h ^ (int(v) + 0x517cc1b7))
		var fv := float(v)
		if is_nan(fv):
			return hash_string("f:nan", h)
		if is_inf(fv):
			return hash_string("f:+inf" if fv > 0.0 else "f:-inf", h)
		if absf(fv) <= float(MAX_SAFE_JSON_INT) and absf(fv - round(fv)) < 1e-9:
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
static func from_hex64(hex: Variant) -> Dictionary:
	if not (hex is String or hex is StringName):
		return {ok = false, value = 0, error = "hex64_not_string"}
	var s := String(hex).strip_edges().to_lower()
	if s.begins_with("0x"):
		s = s.substr(2)
	if s.length() != 16:
		return {ok = false, value = 0, error = "invalid_hex64_length"}
	for i in 16:
		var c := s.unicode_at(i)
		var is_hex := (c >= 48 and c <= 57) or (c >= 97 and c <= 102)
		if not is_hex:
			return {ok = false, value = 0, error = "invalid_hex64_char"}
	var hi := ("0x" + s.substr(0, 8)).hex_to_int()
	var lo := ("0x" + s.substr(8, 8)).hex_to_int()
	return {ok = true, value = (hi << 32) | (lo & MASK_32), error = ""}


## Strict JSON-safe integer coercion (rejects Dict/Array/null/bool/String/NaN/Inf/huge floats with 0 errors).
static func as_int(v: Variant) -> Dictionary:
	if v is int:
		return {ok = true, value = int(v)}
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv) <= 9007199254740991.0 and absf(fv - round(fv)) < 1e-6:
			return {ok = true, value = int(round(fv))}
	return {ok = false, value = 0}


## Strict finite float coercion (rejects Dict/Array/null/bool/String/NaN/Inf with 0 errors).
static func as_float(v: Variant) -> Dictionary:
	if v is int:
		return {ok = true, value = float(int(v))}
	if v is float:
		var fv := float(v)
		if is_finite(fv):
			return {ok = true, value = fv}
	return {ok = false, value = 0.0}


## Strict bool coercion.
static func as_bool(v: Variant) -> Dictionary:
	if v is bool:
		return {ok = true, value = bool(v)}
	return {ok = false, value = false}


## Strict String coercion.
static func as_string(v: Variant) -> Dictionary:
	if v is String or v is StringName:
		return {ok = true, value = String(v)}
	return {ok = false, value = ""}


## Strict canonical non-negative integer dictionary key check (rejects "-1", "+0", "01", " 0 ").
static func is_canonical_slot_key(k: Variant) -> bool:
	if not (k is String or k is StringName):
		return false
	var s := String(k)
	if not s.is_valid_int():
		return false
	var iv := s.to_int()
	return iv >= 0 and str(iv) == s


## Recursively detects any NaN or Inf float inside nested Dictionaries/Arrays.
static func has_non_finite(v: Variant) -> bool:
	if v is float:
		return not is_finite(float(v))
	if v is Array:
		for item: Variant in (v as Array):
			if has_non_finite(item):
				return true
	elif v is Dictionary:
		for k: Variant in (v as Dictionary).keys():
			if has_non_finite((v as Dictionary)[k]):
				return true
	return false
