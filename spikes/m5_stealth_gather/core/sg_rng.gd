class_name SgRng
extends RefCounted
## Counter-based deterministic SplitMix64 RNG & canonical 64-bit sorted-key state hasher
## for M5 Track 6 (Digging, Mining, Foraging, Hunting, Stealth, Pickpocketing).
## Follows SIM_CONTRACT §4:
##   - ZERO global RNG state; ZERO raw randf()/randi()/RandomNumberGenerator calls.
##   - Stream constants match SIM_CONTRACT §4.3 (PLR_Gather 0x0F01, PPL_Witness 0x0508, MON_Hunt 0x0906).
##   - Bit-exact 64-bit unsigned-shift arithmetic in GDScript int64.

const STREAM_PLR_GATHER := 0x0F01
const STREAM_PPL_WITNESS := 0x0508
const STREAM_MON_SPAWN := 0x0904
const STREAM_MON_HUNT := 0x0906
const STREAM_CNT_FLORA := 0x0B0A

const FNV_OFFSET := 1469598103934665603
const FNV_PRIME := 1099511628211
const MASK_53 := 0x1fffffffffffff
const MASK_32 := 0xffffffff


static func ushr(x: int, n: int) -> int:
	if n <= 0:
		return x
	if n >= 64:
		return 0
	return ((x >> 1) & 0x7fffffffffffffff) >> (n - 1)


static func splitmix64(x: int) -> int:
	var z: int = x + -7046029254386353131         # 0x9e3779b97f4a7c15
	z = (z ^ ushr(z, 30)) * -4658895280553007687   # 0xbf58476d1ce4e5b9
	z = (z ^ ushr(z, 27)) * -7723592293110705685   # 0x94d049bb133111eb
	return z ^ ushr(z, 31)


static func draw_u64(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> int:
	var h := splitmix64(world_seed ^ 0x52454c4d5f524e47) # "RELM_RNG"
	h = splitmix64(h ^ entity_id)
	h = splitmix64(h ^ (stream * 0x9e3779b1))
	h = splitmix64(h ^ key)
	h = splitmix64(h ^ n)
	return h


static func draw_float01(world_seed: int, entity_id: int, stream: int, key: int, n: int = 0) -> float:
	var u := draw_u64(world_seed, entity_id, stream, key, n)
	var top53 := ushr(u, 11) & MASK_53
	return float(top53) / float(MASK_53 + 1)


static func draw_int_range(world_seed: int, entity_id: int, stream: int, key: int, n: int, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	var span: int = hi - lo + 1
	var u := draw_u64(world_seed, entity_id, stream, key, n)
	var pos := u & 0x7fffffffffffffff
	return lo + (pos % span)


static func hash_string(s: String, init_hash: int = FNV_OFFSET) -> int:
	var h := init_hash
	var bytes := s.to_utf8_buffer()
	for b: int in bytes:
		h = (h ^ b) * FNV_PRIME
	return splitmix64(h)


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
		if absf(fv) < 1e15 and absf(fv - round(fv)) < 1e-9:
			return splitmix64(h ^ (int(round(fv)) + 0x517cc1b7))
		if absf(fv) >= 9e12:
			return hash_string("f:%s" % str(fv), h)
		var q := int(round(fv * 1000000.0))
		return splitmix64(h ^ (q + 0x243f6a88))
	if v is String or v is StringName:
		return hash_string("s:" + String(v), h)
	if v is Vector3:
		var v3: Vector3 = v
		return hash_variant([v3.x, v3.y, v3.z], hash_string("v3", h))
	if v is Vector3i:
		var vi: Vector3i = v
		return hash_variant([vi.x, vi.y, vi.z], hash_string("v3i", h))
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


static func to_hex64(x: int) -> String:
	var hi: int = ushr(x, 32) & MASK_32
	var lo: int = x & MASK_32
	return "%08x%08x" % [hi, lo]


static func from_hex64(hex: String) -> Dictionary:
	var s := hex.strip_edges().to_lower()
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


## Strict JSON-safe integer coercion (rejects Dict/Array/null/bool/String/NaN/Inf/huge floats with 0 script errors).
static func as_int(v: Variant) -> Dictionary:
	if v is int:
		return {ok = true, value = int(v)}
	if v is float:
		var fv := float(v)
		if is_finite(fv) and absf(fv) <= 9007199254740991.0 and absf(fv - round(fv)) < 1e-6:
			return {ok = true, value = int(round(fv))}
	return {ok = false, value = 0}


## Strict finite float coercion (rejects Dict/Array/null/bool/String/NaN/Inf with 0 script errors).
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


## Validates strict RFC-4648 base64 syntax before calling Marshalls.base64_to_raw (prevents C++ engine error spam).
static func is_valid_base64(s: String) -> bool:
	var n := s.length()
	if n == 0 or (n % 4) != 0:
		return false
	var pad := 0
	for i in n:
		var c := s.unicode_at(i)
		if c == 61: # '='
			if i < n - 2:
				return false
			pad += 1
			continue
		if pad > 0:
			return false
		var ok_char := (
			(c >= 65 and c <= 90)      # A-Z
			or (c >= 97 and c <= 122)  # a-z
			or (c >= 48 and c <= 57)   # 0-9
			or c == 43 or c == 47      # '+' or '/'
		)
		if not ok_char:
			return false
	return pad <= 2


## Recursively detects any NaN or Inf float inside nested Dictionaries/Arrays/Vector3s.
static func has_non_finite(v: Variant) -> bool:
	if v is float:
		return not is_finite(float(v))
	if v is Vector3:
		var v3: Vector3 = v
		return not (is_finite(v3.x) and is_finite(v3.y) and is_finite(v3.z))
	if v is Array:
		for item: Variant in (v as Array):
			if has_non_finite(item):
				return true
	elif v is Dictionary:
		for k: Variant in (v as Dictionary).keys():
			if has_non_finite((v as Dictionary)[k]):
				return true
	return false
