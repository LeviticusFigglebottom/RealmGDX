class_name M8Rng
extends RefCounted
## Deterministic counter-based SplitMix64 RNG, canonical 64-bit state hasher, and lossless
## hex64 int64 encoding for M8 Track 1 (Scale & Travel).
## Follows SIM_CONTRACT.md v0.4 §4.3 strictly:
##   - ZERO global RNG state; ZERO raw randf()/randi()/randomize().
##   - Stream constants match SIM_CONTRACT.md §4.3 and chronicle/src/streams.h bit-for-bit.

const STREAM_WG_BIOMES := 0x0105
const STREAM_WG_ROADS := 0x010A
const STREAM_GEN_ANIMAL_TRAITS := 0x020B
const STREAM_ECO_TRADE := 0x0406
const STREAM_PPL_SCHEDULE := 0x0505
const STREAM_PPL_CATCHUP := 0x0506
const STREAM_POL_BATTLE := 0x0606
const STREAM_POL_JUSTICE := 0x0608
const STREAM_CNT_SETTLEMENT_PLAN := 0x0B01
const STREAM_CNT_TEXT := 0x0B0B
const STREAM_TRV_ENCOUNTER := 0x0C01
const STREAM_TRV_WEATHER := 0x0C02
const STREAM_TRV_NEWS := 0x0C04

const FNV_OFFSET := 1469598103934665603
const FNV_PRIME := 1099511628211
const MASK_53 := 0x1fffffffffffff
const MASK_32 := 0xffffffff
const HEX64_TAG := "$i64"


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


## Deterministic integer in [lo, hi] inclusive (overflow-safe across full signed int64).
static func draw_int_range(world_seed: int, entity_id: int, stream: int, key: int, n: int, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	var u := draw_u64(world_seed, entity_id, stream, key, n)
	var pos := u & 0x7fffffffffffffff
	var diff: int = hi - lo
	if diff <= 0 or diff == 0x7fffffffffffffff:
		var half_lo := lo >> 1
		var half_hi := hi >> 1
		var half_span: int = half_hi - half_lo + 1
		if half_span <= 0:
			if u >= lo and u <= hi:
				return u
			return lo if (u & 1) == 0 else hi
		var pick := (half_lo + (pos % half_span)) << 1
		var candidate := pick | (u & 1)
		if candidate < lo:
			return lo
		if candidate > hi:
			return hi
		return candidate
	var span: int = diff + 1
	return lo + (pos % span)


## Deterministic boolean draw against probability p in [0.0, 1.0].
static func draw_chance(world_seed: int, entity_id: int, stream: int, key: int, n: int, p: float) -> bool:
	if is_nan(p) or p <= 0.0:
		return false
	if p >= 1.0:
		return true
	return draw_float01(world_seed, entity_id, stream, key, n) < p


## Deterministic weighted pick over positive finite floats; returns chosen index (-1 if empty).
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


## Canonical 64-bit hash of any UTF-8 String.
static func hash_string(s: String, init_hash: int = FNV_OFFSET) -> int:
	var h := init_hash
	var bytes := s.to_utf8_buffer()
	for b: int in bytes:
		h = (h ^ b) * FNV_PRIME
	return splitmix64(h)


## Canonical 64-bit hash of an arbitrary Variant (sorted dictionary keys, int64-exact).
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
	if v is Vector2:
		var vv: Vector2 = v
		h = hash_variant(vv.x, hash_string("v2", h))
		return hash_variant(vv.y, h)
	if v is Vector3:
		var v3: Vector3 = v
		h = hash_variant(v3.x, hash_string("v3", h))
		h = hash_variant(v3.y, h)
		return hash_variant(v3.z, h)
	if v is PackedByteArray:
		var pba: PackedByteArray = v
		h = hash_string("pba:%d" % pba.size(), h)
		for x: int in pba:
			h = splitmix64(h ^ (x + 0x9e3779b1))
		return h
	if v is PackedInt32Array:
		var pia: PackedInt32Array = v
		h = hash_string("pia:%d" % pia.size(), h)
		for x: int in pia:
			h = splitmix64(h ^ (x + 0x517cc1b7))
		return h
	if v is PackedInt64Array:
		var pi64: PackedInt64Array = v
		h = hash_string("pi64:%d" % pi64.size(), h)
		for x: int in pi64:
			h = splitmix64(h ^ (x + 0x517cc1b7))
		return h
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


## Format a signed 64-bit int as a 16-character unsigned lowercase hex string (lossless across JSON).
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


## Recursively encode a Variant into JSON-safe canonical form where every int64 is preserved losslessly
## via {"$i64": "<16-hex>"} (preventing float64 truncation on live Chronicle EntityIds >= 2^56).
static func encode_json_lossless(v: Variant) -> Variant:
	if v == null or v is bool or v is String or v is StringName:
		return String(v) if v is StringName else v
	if v is int:
		return {HEX64_TAG: to_hex64(int(v))}
	if v is float:
		var fv := float(v)
		if is_nan(fv) or is_inf(fv):
			return 0.0
		return snappedf(fv, 0.000001)
	if v is PackedByteArray:
		var arr_b: Array = []
		for x: int in (v as PackedByteArray):
			arr_b.append({HEX64_TAG: to_hex64(x)})
		return arr_b
	if v is PackedInt32Array:
		var arr: Array = []
		for x: int in (v as PackedInt32Array):
			arr.append({HEX64_TAG: to_hex64(x)})
		return arr
	if v is PackedInt64Array:
		var arr64: Array = []
		for x: int in (v as PackedInt64Array):
			arr64.append({HEX64_TAG: to_hex64(x)})
		return arr64
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			out_a.append(encode_json_lossless(item))
		return out_a
	if v is Dictionary:
		var d: Dictionary = v
		var keys: Array = d.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		var out_d: Dictionary = {}
		for k: Variant in keys:
			out_d[str(k)] = encode_json_lossless(d[k])
		return out_d
	return str(v)


## Recursively decode a JSON-parsed Variant produced by encode_json_lossless, restoring exact int64s.
static func decode_json_lossless(v: Variant) -> Dictionary:
	if v == null or v is bool or v is String or v is int:
		return {"ok": true, "value": v, "error": ""}
	if v is float:
		var fv := float(v)
		if is_nan(fv) or is_inf(fv):
			return {"ok": false, "value": null, "error": "non-finite float in snapshot"}
		return {"ok": true, "value": fv, "error": ""}
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			var dec := decode_json_lossless(item)
			if not bool(dec["ok"]):
				return dec
			out_a.append(dec["value"])
		return {"ok": true, "value": out_a, "error": ""}
	if v is Dictionary:
		var d: Dictionary = v
		if d.size() == 1 and d.has(HEX64_TAG):
			if not (d[HEX64_TAG] is String):
				return {"ok": false, "value": null, "error": "hex64 tag must be String"}
			var parsed := from_hex64(String(d[HEX64_TAG]))
			if not bool(parsed["ok"]):
				return {"ok": false, "value": null, "error": String(parsed["error"])}
			return {"ok": true, "value": int(parsed["value"]), "error": ""}
		var out_d: Dictionary = {}
		for k: Variant in d.keys():
			var dec_v := decode_json_lossless(d[k])
			if not bool(dec_v["ok"]):
				return dec_v
			out_d[str(k)] = dec_v["value"]
		return {"ok": true, "value": out_d, "error": ""}
	return {"ok": false, "value": null, "error": "unsupported variant type in snapshot"}


## Check if a numeric value is finite int or float (rejecting bool/String/NaN/Inf).
static func is_finite_number(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		var f := float(v)
		return not is_nan(f) and not is_inf(f)
	return false


## Sorted integer keys of a Dictionary (int or numeric string keys).
static func sorted_int_keys(d: Dictionary) -> Array[int]:
	var keys: Array[int] = []
	for k in d.keys():
		keys.append(int(k))
	keys.sort()
	return keys
