class_name RegionDesign
extends ValleyLandscapeBuilder
## The design of the country round Belorgard: heights, roads, water and woods as pure functions of world position.
## Any page (and any neighbour's border strip) samples the same functions, so pages never have to agree by hand.
## Belorgard keeps its own design; the first BLEND_M past its border ease from that design into this one.
##
## B1 S0 spike: one open page, east of Belorgard (page (1, 0)): the caravan highroad runs on through a meadow vale,
## past Larkmere. The region plan (lane L-REGION) replaces the constants; the interface stays.

const BLEND_M := 96.0
const OPEN := Rect2(-256.0, -256.0, 1024.0, 512.0)      # the union of the open pages: Belorgard and the east vale
const MERE_C := Vector2(500.0, 74.0)
const MERE_R := 46.0
const MERE_LEVEL := 6.5
const VALE_Y := 9.0
const BK := 64                                            # road buckets: 32 m cells from world -1024

var bel: ValleyLandscapeBuilder


func setup(p_bel: ValleyLandscapeBuilder, p_seed: int) -> void:
	bel = p_bel
	seed_val = p_seed
	biome_id = p_bel.biome_id
	# The highroad picks up Belorgard's last points, so the bed heights run through the border.
	var hr: PackedVector2Array = p_bel.road_splines["east_caravan_highroad"]
	var ctrl: Array[Vector2] = [Vector2(254.0, -18.0), Vector2(312.0, -16.0), Vector2(372.0, -2.0), Vector2(430.0, 10.0),
		Vector2(498.0, 6.0), Vector2(562.0, -16.0), Vector2(630.0, -30.0), Vector2(700.0, -24.0), Vector2(766.0, -20.0)]
	var poly := hr.slice(hr.size() - 5, hr.size() - 1)
	poly.append_array(_sample_catmull_rom(ctrl, 8))
	var lane: Array[Vector2] = [Vector2(430.0, 10.0), Vector2(418.0, -40.0), Vector2(436.0, -96.0), Vector2(470.0, -150.0), Vector2(520.0, -190.0)]
	_add_road("vale_highroad", poly, 1, 3.5)
	_add_road("vale_wood_lane", _sample_catmull_rom(lane, 8), 2, 2.3)


func _add_road(id: String, poly: PackedVector2Array, kind: int, hw: float) -> void:
	road_splines[id] = poly
	for i in poly.size() - 1:
		var si := _road_segments.size()
		var a := poly[i]
		var b := poly[i + 1]
		_road_segments.append({"a": a, "b": b, "hw": hw, "kind": kind})
		var pad := hw + 14.0
		for bz in range(_bk(minf(a.y, b.y) - pad), _bk(maxf(a.y, b.y) + pad) + 1):
			for bx in range(_bk(minf(a.x, b.x) - pad), _bk(maxf(a.x, b.x) + pad) + 1):
				var key := bz * BK + bx
				var arr: PackedInt32Array = _road_buckets.get(key, PackedInt32Array())
				arr.append(si)
				_road_buckets[key] = arr


static func _bk(v: float) -> int:
	return clampi(int(floor((v + 1024.0) / 32.0)), 0, BK - 1)


func road_bucket_key(x: float, z: float) -> int:
	return _bk(z) * BK + _bk(x)


func _query_road_info(x: float, z: float) -> Vector2:
	var key := road_bucket_key(x, z)
	if not _road_buckets.has(key):
		return Vector2(999.0, 0.0)
	var p := Vector2(x, z)
	var best := Vector2(999.0, 0.0)
	for si: int in (_road_buckets[key] as PackedInt32Array):
		var seg: Dictionary = _road_segments[si]
		var d := sqrt(_point_segment_dist_sq(p, seg["a"], seg["b"])) - float(seg["hw"])
		if d < best.x:
			best = Vector2(d, float(seg["kind"]))
	return best


## 0 at Belorgard's border, 1 where the region's own design holds alone.
static func own_weight(x: float, _z: float) -> float:
	return _smoothstep(HALF_B, HALF_B + BLEND_M, x)

const HALF_B := 256.0


## Edge distance (m) to open water, negative in it: Larkmere, a pond with an uneven shore.
func _query_river_info(x: float, z: float) -> Vector2:
	var d := Vector2(x - MERE_C.x, (z - MERE_C.y) * 1.25)
	var l := d.length()
	if l > MERE_R + 70.0:
		return Vector2(999.0, 9.0)
	var shore := MERE_R + (_vnoise(x * 0.045 + 5.0, z * 0.045 - 3.0, seed_val + 71) - 0.5) * 26.0
	return Vector2(l - shore, 12.0)


func sample_height(x: float, z: float) -> float:
	var t := own_weight(x, z)
	if t <= 0.0:
		return bel.sample_height(x, z)
	var macro := _fbm(x * 0.0062 + 41.0, z * 0.0062 - 23.0, 4, 211) - 0.5
	var med := _fbm(x * 0.019 + 7.4, z * 0.019 - 5.2, 3, 229) - 0.5
	var fine := _fbm(x * 0.048 - 1.8, z * 0.048 + 9.1, 2, 253) - 0.5
	var h := VALE_Y + macro * 8.0 + med * 2.2 + fine * 0.35
	# A wooded hill in the north-east, and the foothill rise along the page's closed borders.
	var hill := 1.0 - _smoothstep(30.0, 130.0, Vector2(x - 600.0, (z + 150.0) * 1.2).length())
	h += hill * (16.0 + med * 6.0)
	var edge := minf(OPEN.end.x - x, minf(z - OPEN.position.y, OPEN.end.y - z))
	var rim := _smoothstep(34.0, 0.0, edge)
	if rim > 0.001:
		var gap := _smoothstep(690.0, 730.0, x) * (1.0 - _smoothstep(18.0, 52.0, absf(z + 20.0)))
		h += rim * (1.0 - gap) * (6.5 + macro * 4.5)
	# The mere's bowl; dry ground never dips under its level.
	var r := _query_river_info(x, z).x
	var dry := maxf(h, MERE_LEVEL + 0.9)
	h = lerpf(MERE_LEVEL - 2.4, dry, _smoothstep(-9.0, 15.0, r)) if r < 15.0 else dry
	return h if t >= 1.0 else lerpf(bel.sample_height(x, z), h, t)


## How wooded the country is, 0..1.
func woods(x: float, z: float) -> float:
	var w := _smoothstep(0.50, 0.64, _fbm(x * 0.0085 - 3.0, z * 0.0085 + 17.0, 3, 307))
	var hill := 1.0 - _smoothstep(40.0, 140.0, Vector2(x - 600.0, (z + 150.0) * 1.2).length())
	return clampf(maxf(w * 0.9, hill), 0.0, 1.0)


func sample_biome(x: float, z: float) -> Dictionary:
	var t := own_weight(x, z)
	var r_edge := _query_river_info(x, z).x
	var rd := _query_road_info(x, z).x
	var forest := lerpf(0.10, 0.86, woods(x, z))
	var rock := 0.10 + 0.25 * woods(x, z)
	var sp := "pine" if _vnoise(x * 0.012 + 8.0, z * 0.012 - 2.0, seed_val + 19) > 0.56 else "oak"
	if r_edge < 4.5:
		forest = 0.0
	elif r_edge < 18.0:
		forest = maxf(forest, 0.45)
		sp = "willow"
	if t < 1.0:
		var b := bel.sample_biome(minf(x, 255.0), z)
		forest = lerpf(float(b["forest_weight"]), forest, t)
		rock = lerpf(float(b["rock_weight"]), rock, t)
		if _hash2(int(x * 4.0), int(z * 4.0), seed_val + 23) > t:
			sp = String(b["tree_species"])
	return {"forest_weight": forest, "rock_weight": rock, "tree_species": sp, "road_clear": rd > 1.8 and r_edge > 0.4,
		"building_clear": true, "grass_weight": 0.88, "flower_weight": 0.5, "reed_weight": 0.92 if r_edge < 4.5 else 0.0}


## The mountain ring, rising from the open pages' outer border instead of Belorgard's.
func sample_vista_height(x: float, z: float) -> float:
	var cx := clampf(x, OPEN.position.x, OPEN.end.x)
	var cz := clampf(z, OPEN.position.y, OPEN.end.y)
	var out_d := maxf(absf(x - cx), absf(z - cz))
	var border_h := bel.sample_height(cx, cz) if cx <= HALF_B else sample_height(cx, cz)
	if out_d <= 0.01:
		return border_h
	var foothill_t := _smoothstep(0.0, 260.0, out_d)
	var alpine_t := _smoothstep(180.0, 720.0, out_d)
	# bel's noise (its seed), so the ring north, west and south of Belorgard is the one the owner knows.
	var r1 := 1.0 - absf(bel._fbm(x * 0.0022 + 3.7, z * 0.0022 - 1.9, 4, 97) * 2.0 - 1.0)
	var r2 := 1.0 - absf(bel._fbm(x * 0.0052 - 5.1, z * 0.0052 + 8.3, 3, 131) * 2.0 - 1.0)
	var ridged := pow(clampf(r1, 0.0, 1.0), 1.45) * 145.0 + pow(clampf(r2, 0.0, 1.0), 1.6) * 48.0
	var foothills := (22.0 + bel._fbm(x * 0.0045, z * 0.0045, 3, 73) * 38.0) * foothill_t
	var dir_e := _smoothstep(OPEN.end.x - 36.0, OPEN.end.x + 84.0, x) * (1.0 - _smoothstep(38.0, 145.0, absf(z + 24.0)))
	var dir_sw := _smoothstep(220.0, 340.0, z) * (1.0 - _smoothstep(36.0, 130.0, absf(x + 158.0)))
	return border_h + (foothills + alpine_t * (55.0 + ridged)) * (1.0 - clampf(maxf(dir_e * 0.72, dir_sw * 0.85), 0.0, 0.88))
