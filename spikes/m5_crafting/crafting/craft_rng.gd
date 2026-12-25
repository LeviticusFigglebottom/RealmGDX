class_name CraftRng
extends RefCounted
## Deterministic counter-based RNG (SplitMix64) and canonical 64-bit state hasher
## for M5 Crafting, CraftProfiles, LootRoller, and ItemLedger.
## Follows SIM_CONTRACT §4 & CRAFTING.md §15:
##   - ZERO global RNG state; ZERO raw randf()/randi().
##   - Named stream constants matching data/crafting/_index.json.
##   - Bit-exact 64-bit unsigned-shift arithmetic in GDScript int64.

const STREAM_CRF_VARIANCE := 0x0E01
const STREAM_CRF_PROFILE := 0x0E02
const STREAM_CRF_REPERTOIRE := 0x0E03
const STREAM_CRF_FEAST := 0x0E04
const STREAM_CNT_LOOT := 0x0B06
const STREAM_CNT_ITEM_LOOK := 0x0B0F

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


## SplitMix64 mixing finaliser (deterministic across all platforms).
static func splitmix64(x: int) -> int:
	var z: int = x + -7046029254386353131         # 0x9e3779b97f4a7c15 signed int64
	z = (z ^ ushr(z, 30)) * -4658895280553007687   # 0xbf58476d1ce4e5b9 signed int64
	z = (z ^ ushr(z, 27)) * -7723592293110705685   # 0x94d049bb133111eb signed int64
	return z ^ ushr(z, 31)


## Counter-based 64-bit hash: rng(world_seed, entity_id, stream, key, n).
static func draw_u64(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	var h := splitmix64(world_seed ^ 0x517cc1b727220a95)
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


## Deterministic integer in [lo, hi] inclusive.
static func draw_int_range(world_seed: int, entity_id: int, stream: int, key: int, n: int, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	var span: int = hi - lo + 1
	var u := draw_u64(world_seed, entity_id, stream, key, n)
	var pos := u & 0x7fffffffffffffff
	return lo + (pos % span)


## Triangular/bell distribution in [-2*spread, +2*spread], mean 0 (sum of 2 uniform draws - 1).
static func draw_bell(world_seed: int, entity_id: int, stream: int, key: int, spread: float, n: int = 0) -> float:
	if spread <= 0.0:
		return 0.0
	var a := draw_float01(world_seed, entity_id, stream, key, n * 2)
	var b := draw_float01(world_seed, entity_id, stream, key, n * 2 + 1)
	return ((a + b) - 1.0) * 2.0 * spread


## Deterministic 32-bit unsigned value (e.g. Item.look_seed).
static func draw_u32(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	return ushr(draw_u64(world_seed, entity_id, stream, key, n), 32) & MASK_32


## Canonical 64-bit hash of any String (UTF-8 bytes).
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
		# JSON parses numbers as float; treat integral floats identically to ints for bit-exact save/load hashing.
		if v is int:
			return splitmix64(h ^ (int(v) + 0x517cc1b7))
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
		return {ok = false, value = 0, error = "invalid hex64 length: %s" % hex}
	for i in 16:
		var c := s.unicode_at(i)
		var is_hex := (c >= 48 and c <= 57) or (c >= 97 and c <= 102)
		if not is_hex:
			return {ok = false, value = 0, error = "non-hex character in hex64: %s" % hex}
	var hi := ("0x" + s.substr(0, 8)).hex_to_int()
	var lo := ("0x" + s.substr(8, 8)).hex_to_int()
	return {ok = true, value = (hi << 32) | (lo & MASK_32), error = ""}
