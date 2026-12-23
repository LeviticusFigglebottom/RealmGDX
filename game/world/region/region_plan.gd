extends RefCounted
## The region plan's constants, pure sampling functions, digest and JSON codec.
## Format: docs/slice/region/PLAN_FORMAT.md. Everything here is static and reads only the plan it is given:
## no scene tree, no clock, no RNG. Use: const RegionPlan := preload("res://world/region/region_plan.gd").

const FORMAT := "realm-region-plan"
const VERSION := 1
## Planner revision (additive key `planner_rev`, PLAN_FORMAT.md section 1): goes up when the planner's output for the
## same inputs changes while the layout (VERSION) stays the same. 1 = plans without the key (commit ad0d6ad7).
## 4: the river opens into a great water on its way south, a harbour town on its shore (rules "great_water"). The planner
## still makes revision 3 when its inputs ask for it: a journey keeps the land it began in (RegionLay "land").
const PLANNER_REV := 4
const REV_GREAT_WATER := 4

## Belorgard's reach above its falls (planner_rev 3): the water covers the bed by REACH_DEPTH_M; the bed is sampled
## every REACH_STEP_M along the river, the highest ground within REACH_PROBE_M of its middle. Defaults in code, not in
## data/world/region_rules.json: every data/world/*.json is part of the shipped caches' key (core/shipped_cache.gd
## DATA_DIRS), so a new key there would rename every shipped cache although the region is off. A rules file may
## still override them as `river.reach_depth_m`, `reach_step_m`, `reach_probe_m` (then data_digest moves too).
const REACH_DEPTH_M := 0.95
const REACH_STEP_M := 0.5
const REACH_PROBE_M := 1.5

## Quantisation steps (PLAN_FORMAT.md section 3).
const Q_POS := 16.0        # positions, lengths, heights: 1/16 m
const Q_DIR := 1024.0      # unit directions and shares: 1/1024
const DIGEST_SCALE := 1024.0
const WEIGHT_SUM := 255


static func q16(v: float) -> float:
	return roundf(v * Q_POS) / Q_POS


static func q1024(v: float) -> float:
	return roundf(v * Q_DIR) / Q_DIR


static func qv(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x * Q_POS) / Q_POS, roundf(p.y * Q_POS) / Q_POS)


static func qdir(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x * Q_DIR) / Q_DIR, roundf(p.y * Q_DIR) / Q_DIR)


# ===================================================================== Sampling

static func in_bounds(plan: Dictionary, x: float, z: float) -> bool:
	var half := float(plan["bounds"]["half_m"])
	return absf(x) <= half and absf(z) <= half


## True inside the basin square, where the Belorgard design is the truth.
static func in_basin(plan: Dictionary, x: float, z: float, grow_m := 0.0) -> bool:
	var half := float(plan["basin"]["half_m"]) + grow_m
	return absf(x) <= half and absf(z) <= half


## Bilinear design ground height (m) at (x, z), clamped to the bounds.
static func elevation_at(plan: Dictionary, x: float, z: float) -> float:
	var f: Dictionary = plan["elevation"]
	var n := int(f["n"])
	var cell := float(f["cell_m"])
	var origin := float(f["origin"])
	var data: PackedFloat32Array = f["data"]
	var gx := clampf((x - origin) / cell, 0.0, float(n - 1))
	var gz := clampf((z - origin) / cell, 0.0, float(n - 1))
	var i0 := mini(int(floorf(gx)), n - 2)
	var j0 := mini(int(floorf(gz)), n - 2)
	var fx := gx - float(i0)
	var fz := gz - float(j0)
	var a := float(data[j0 * n + i0])
	var b := float(data[j0 * n + i0 + 1])
	var c := float(data[(j0 + 1) * n + i0])
	var d := float(data[(j0 + 1) * n + i0 + 1])
	return (a * (1.0 - fx) + b * fx) * (1.0 - fz) + (c * (1.0 - fx) + d * fx) * fz


## The pure biome sampling function: K weights (order of plan.biomes.ids) that add up to 1.
static func biome_weights_at(plan: Dictionary, x: float, z: float) -> PackedFloat32Array:
	var f: Dictionary = plan["biomes"]
	var n := int(f["n"])
	var k := (f["ids"] as Array).size()
	var cell := float(f["cell_m"])
	var origin := float(f["origin"])
	var data: PackedByteArray = f["data"]
	var gx := clampf((x - origin) / cell, 0.0, float(n - 1))
	var gz := clampf((z - origin) / cell, 0.0, float(n - 1))
	var i0 := mini(int(floorf(gx)), n - 2)
	var j0 := mini(int(floorf(gz)), n - 2)
	var fx := gx - float(i0)
	var fz := gz - float(j0)
	var w00 := (1.0 - fx) * (1.0 - fz)
	var w10 := fx * (1.0 - fz)
	var w01 := (1.0 - fx) * fz
	var w11 := fx * fz
	var o00 := (j0 * n + i0) * k
	var o10 := o00 + k
	var o01 := ((j0 + 1) * n + i0) * k
	var o11 := o01 + k
	var out := PackedFloat32Array()
	out.resize(k)
	for b in k:
		out[b] = (float(data[o00 + b]) * w00 + float(data[o10 + b]) * w10 + float(data[o01 + b]) * w01
				+ float(data[o11 + b]) * w11) / float(WEIGHT_SUM)
	return out


## Index (into plan.biomes.ids) of the largest weight at (x, z); ties go to the earlier id.
static func dominant_biome_index_at(plan: Dictionary, x: float, z: float) -> int:
	var w := biome_weights_at(plan, x, z)
	var best := 0
	for b in range(1, w.size()):
		if w[b] > w[best]:
			best = b
	return best


static func dominant_biome_at(plan: Dictionary, x: float, z: float) -> String:
	var ids: Array = plan["biomes"]["ids"]
	if ids.is_empty():
		return ""
	return String(ids[dominant_biome_index_at(plan, x, z)])


## Nearest river point data at (x, z): {edge_m (negative in the water), half_width, surface_y, index, dist_m}.
## Brute force over the river's segments: bucket the polyline yourself if you call this per cell.
static func river_at(plan: Dictionary, x: float, z: float) -> Dictionary:
	var r: Dictionary = plan["river"]
	var pts: PackedVector2Array = r["points"]
	var hw: PackedFloat32Array = r["half_width"]
	var sy: PackedFloat32Array = r["surface_y"]
	var best_e := 1.0e30                 # the nearest bank, not the nearest middle: a great water is wide here and narrow there
	var best_d := 1.0e30
	var best_i := 0
	var best_t := 0.0
	for i in range(pts.size() - 1):
		var ax := float(pts[i].x)
		var az := float(pts[i].y)
		var bx := float(pts[i + 1].x) - ax
		var bz := float(pts[i + 1].y) - az
		var l2 := bx * bx + bz * bz
		var t := 0.0
		if l2 > 1.0e-9:
			t = clampf(((x - ax) * bx + (z - az) * bz) / l2, 0.0, 1.0)
		var dx := x - (ax + bx * t)
		var dz := z - (az + bz * t)
		var d1 := sqrt(dx * dx + dz * dz)
		var e1 := d1 - (float(hw[i]) * (1.0 - t) + float(hw[i + 1]) * t)
		if e1 < best_e:
			best_e = e1
			best_d = d1
			best_i = i
			best_t = t
	if pts.size() < 2:
		return {"edge_m": 1.0e9, "half_width": 0.0, "surface_y": 0.0, "index": 0, "dist_m": 1.0e9}
	var w := float(hw[best_i]) * (1.0 - best_t) + float(hw[best_i + 1]) * best_t
	var s := float(sy[best_i]) * (1.0 - best_t) + float(sy[best_i + 1]) * best_t
	var d := best_d
	return {"edge_m": d - w, "half_width": w, "surface_y": s, "index": best_i, "dist_m": d}


## Distance (m) from (x, z) to the nearest point of a polyline.
static func polyline_distance(pts: PackedVector2Array, x: float, z: float) -> float:
	var best_d2 := 1.0e30
	if pts.size() == 1:
		return Vector2(x - pts[0].x, z - pts[0].y).length()
	for i in range(pts.size() - 1):
		var ax := float(pts[i].x)
		var az := float(pts[i].y)
		var bx := float(pts[i + 1].x) - ax
		var bz := float(pts[i + 1].y) - az
		var l2 := bx * bx + bz * bz
		var t := 0.0
		if l2 > 1.0e-9:
			t = clampf(((x - ax) * bx + (z - az) * bz) / l2, 0.0, 1.0)
		var dx := x - (ax + bx * t)
		var dz := z - (az + bz * t)
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
	return sqrt(best_d2)


static func polyline_length(pts: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(pts.size() - 1):
		var dx := float(pts[i + 1].x) - float(pts[i].x)
		var dz := float(pts[i + 1].y) - float(pts[i].y)
		total += sqrt(dx * dx + dz * dz)
	return total


## Uniform Catmull-Rom through `ctrl` with clamped ends: the same sampling as
## ValleyLandscapeBuilder._sample_catmull_rom, so the basin's splines come out point for point.
static func catmull_rom(ctrl: PackedVector2Array, segs_per_span: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := ctrl.size()
	if n < 2:
		return out
	for i in range(n - 1):
		var p0 := ctrl[maxi(0, i - 1)]
		var p1 := ctrl[i]
		var p2 := ctrl[i + 1]
		var p3 := ctrl[mini(n - 1, i + 2)]
		var steps := segs_per_span if i < n - 2 else segs_per_span + 1
		for s in steps:
			var t := float(s) / float(segs_per_span)
			var t2 := t * t
			var t3 := t2 * t
			var pt := 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(pt)
	return out


static func find_by_id(list: Array, id: String) -> Dictionary:
	for e: Variant in list:
		if e is Dictionary and String((e as Dictionary).get("id", "")) == id:
			return e
	return {}


# ===================================================================== Digest

static func _sha256_hex(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		ctx.update(bytes)
	return ctx.finish().hex_encode()


static func _scaled_i32(values: PackedFloat32Array) -> PackedByteArray:
	var ints := PackedInt32Array()
	ints.resize(values.size())
	for i in values.size():
		ints[i] = int(roundf(float(values[i]) * DIGEST_SCALE))
	return ints.to_byte_array()


## Canonical text of any plan value (PLAN_FORMAT.md section 3).
static func canonical_text(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_INT:
			return str(int(v))
		TYPE_FLOAT:
			return "f%d" % int(roundf(float(v) * DIGEST_SCALE))
		TYPE_STRING, TYPE_STRING_NAME:
			return JSON.stringify(String(v))
		TYPE_VECTOR2:
			var p: Vector2 = v
			return "v(%d,%d)" % [int(roundf(float(p.x) * DIGEST_SCALE)), int(roundf(float(p.y) * DIGEST_SCALE))]
		TYPE_ARRAY:
			var parts := PackedStringArray()
			for e: Variant in (v as Array):
				parts.append(canonical_text(e))
			return "[" + ",".join(parts) + "]"
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var keys: Array = []
			for k: Variant in d.keys():
				keys.append(String(k))
			keys.sort()
			var parts2 := PackedStringArray()
			for k: String in keys:
				parts2.append(JSON.stringify(k) + ":" + canonical_text(d[k]))
			return "{" + ",".join(parts2) + "}"
		TYPE_PACKED_VECTOR2_ARRAY:
			var pv: PackedVector2Array = v
			var flat := PackedFloat32Array()
			flat.resize(pv.size() * 2)
			for i in pv.size():
				flat[i * 2] = pv[i].x
				flat[i * 2 + 1] = pv[i].y
			return "v2a:%d:%s" % [pv.size(), _sha256_hex(_scaled_i32(flat))]
		TYPE_PACKED_FLOAT32_ARRAY:
			var pf: PackedFloat32Array = v
			return "f32:%d:%s" % [pf.size(), _sha256_hex(_scaled_i32(pf))]
		TYPE_PACKED_BYTE_ARRAY:
			var pb: PackedByteArray = v
			return "u8:%d:%s" % [pb.size(), _sha256_hex(pb)]
	return "?%d" % typeof(v)


static func compute_digest(plan: Dictionary) -> String:
	var copy := plan.duplicate(false)
	copy.erase("digest")
	return _sha256_hex(canonical_text(copy).to_utf8_buffer())


static func verify_digest(plan: Dictionary) -> bool:
	return String(plan.get("digest", "")) == compute_digest(plan)


# ===================================================================== JSON codec

static func _to_json_value(v: Variant) -> Variant:
	match typeof(v):
		TYPE_INT:
			return {"_t": "i", "v": str(int(v))}
		TYPE_VECTOR2:
			var p: Vector2 = v
			return {"_t": "v2", "v": [float(p.x), float(p.y)]}
		TYPE_PACKED_VECTOR2_ARRAY:
			var pv: PackedVector2Array = v
			var flat: Array = []
			flat.resize(pv.size() * 2)
			for i in pv.size():
				flat[i * 2] = float(pv[i].x)
				flat[i * 2 + 1] = float(pv[i].y)
			return {"_t": "v2a", "v": flat}
		TYPE_PACKED_FLOAT32_ARRAY:
			var pf: PackedFloat32Array = v
			var fl: Array = []
			fl.resize(pf.size())
			for i in pf.size():
				fl[i] = float(pf[i])
			return {"_t": "f32", "v": fl}
		TYPE_PACKED_BYTE_ARRAY:
			return {"_t": "u8", "hex": (v as PackedByteArray).hex_encode()}
		TYPE_ARRAY:
			var out: Array = []
			for e: Variant in (v as Array):
				out.append(_to_json_value(e))
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = v
			var keys: Array = d.keys()
			keys.sort()
			var od := {}
			for k: Variant in keys:
				od[String(k)] = _to_json_value(d[k])
			return od
		TYPE_STRING_NAME:
			return String(v)
	return v


static func _from_json_value(v: Variant) -> Variant:
	match typeof(v):
		TYPE_INT, TYPE_FLOAT:
			return float(v)
		TYPE_ARRAY:
			var out: Array = []
			for e: Variant in (v as Array):
				out.append(_from_json_value(e))
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if d.has("_t"):
				match String(d["_t"]):
					"i":
						return String(d["v"]).to_int()
					"v2":
						return Vector2(float(d["v"][0]), float(d["v"][1]))
					"v2a":
						var src: Array = d["v"]
						var pv := PackedVector2Array()
						pv.resize(src.size() >> 1)
						for i in pv.size():
							pv[i] = Vector2(float(src[i * 2]), float(src[i * 2 + 1]))
						return pv
					"f32":
						var srcf: Array = d["v"]
						var pf := PackedFloat32Array()
						pf.resize(srcf.size())
						for i in srcf.size():
							pf[i] = float(srcf[i])
						return pf
					"u8":
						return String(d["hex"]).hex_decode()
			var od := {}
			for k: Variant in d.keys():
				od[String(k)] = _from_json_value(d[k])
			return od
	return v


static func to_json_text(plan: Dictionary) -> String:
	return JSON.stringify(_to_json_value(plan), "", true, true)


## Returns {} when the text is not a plan.
static func from_json_text(text: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK or not (parser.data is Dictionary):
		return {}
	var out: Variant = _from_json_value(parser.data)
	return out if out is Dictionary else {}
