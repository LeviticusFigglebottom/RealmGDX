class_name ValleyLandscapeBuilder
extends RefCounted
## The Belorgard valley's design: a deterministic 512 m x 512 m heightfield with north-to-south hydrology,
## six Catmull-Rom roads, landmarks, districts and combat anchors, and the 2 km mountain ring's heights.
##
## The ground the player sees and stands on is the voxel field built from this design
## (`VoxelTerrainField`, 0.25 m terraces) and drawn by `VoxelOverworld`; the town and every landmark are voxel
## craft placed by `ValleySitePlan`. This class answers the ground queries (`sample_grid_height`, `ground_y_at`),
## builds the terrain collision, and keeps the records other systems read: `landmarks`, `doors`,
## `building_records`, `fire_sources`, `campfires`, clearances. The smooth PBR heightfield, river ribbon and box
## architecture that used to live here were deleted in the World track's second round.
##
## Strictly MULTIPLAYER_READY & hygiene-compliant:
##   - ZERO raw RNG / RandomNumberGenerator calls (pure deterministic math & hashes only).
##   - ZERO player singletons, ZERO raw input keys, ZERO var_to_bytes/store_var.

const _SitePlanT := preload("res://world/grammar/valley_site_plan.gd")
const _VoxelFieldT := preload("res://world/grammar/voxel_terrain_field.gd")
const _CraftJobT := preload("res://world/grammar/voxel_craft_job.gd")

const PLAYABLE_HALF_EXTENT := 256.0
const PLAYABLE_SIZE := 512.0
const WORLD_BOUNDS := Rect2(-256.0, -256.0, 512.0, 512.0)
const VISTA_HALF_EXTENT := 1024.0
const WATER_LEVEL := -1.6

const CHUNK_GRID := 4
const CELLS_PER_CHUNK := 64
const GRID_CELLS := CHUNK_GRID * CELLS_PER_CHUNK  # 256 cells -> 257 vertices
const GRID_VERTS := GRID_CELLS + 1                 # 257
const CELL_SIZE := PLAYABLE_SIZE / float(GRID_CELLS)  # 2.0 m

const BRIDGE_CENTER := Vector2(-66.0, 6.0)
const BRIDGE_HALF_LEN := 14.5
const BRIDGE_HALF_W := 3.1
const BRIDGE_END_Y := 1.75
const BRIDGE_CROWN_Y := 2.35

const MILLPOND_CENTER := Vector2(-80.0, 28.0)
const WATERFALL_CENTER := Vector2(-82.0, -170.0)

var seed_val: int = 1
var biome_id: StringName = &"temperate_meadow"

## Precomputed shared 257 x 257 terrain fields (zero chunk-edge normal seams, fast sampling).
var height_grid := PackedFloat32Array()
var normal_grid := PackedVector3Array()
var river_dist_grid := PackedFloat32Array()
var road_dist_grid := PackedFloat32Array()
var road_kind_grid := PackedByteArray()  # 0=none, 1=cobble highroad, 2=dirt lane/switchback

var min_height: float = 0.0
var max_height: float = 0.0

## The voxel ground: every ground query answers from it once prepare() has run.
var voxel_field: _VoxelFieldT
var land_rev := _VoxelFieldT.NEWEST_REV      # the ground number its cells are made by (ValleySession.home_land_rev)
var site_plan: _SitePlanT = null
var _has_decks := false
var _decks_x0 := INF
var _decks_x1 := -INF
var _decks_z0 := INF
var _decks_z1 := -INF
var burnt: Array = []                          # site ids to stand burnt out; set before prepare()
var craft_job: _CraftJobT = null       # prefabs growing on worker threads since prepare() (VoxelOverworld takes them)

## Pre-sampled Catmull-Rom polylines for river and roads.
var river_spline := PackedVector2Array()
var river_widths := PackedFloat32Array()
var road_splines: Dictionary = {}  # road_id -> PackedVector2Array

## Spatial bucket grids (16x16 over [-256, 256]^2, 32 m per cell) for O(1) segment lookup.
var _river_buckets: Dictionary = {}
var _road_buckets: Dictionary = {}
var _road_segments: Array[Dictionary] = []

## Grounded landmark positions, building clearance footprints, and Phase 6B combat anchors.
var landmarks: Dictionary = {}
var combat_anchors: Dictionary = {}
var building_records: Array[Dictionary] = []
var clearance_rects: Array[Dictionary] = []
var clearance_circles: Array[Dictionary] = []
var doors: Array[Dictionary] = []
var fire_sources: Array[Vector3] = []
var campfires: Array[Vector3] = []
var shrines: Array[Vector3] = []
var npc_spawns: Array[Vector3] = []
var light_specs: Array[Dictionary] = []
var nav_boxes: Array[Dictionary] = []      # one box per building body, for build_nav_footprints()
## The Sunken Flagon's real doorway and taproom (filled by _register_tavern_entry; empty when the plan has no
## walkable hall). This is World's half of the interior hand-off: WS2 reads it to enter the inn scene through the
## door. Keys (metres, world space):
##   site_id, name          the site plan id ("tavern") and the record name ("sunken_flagon_tavern")
##   interior               the interior's id for the transition: "sunken_flagon" (scenes/inn/inn_evening.tscn)
##   door                   centre of the doorway on its threshold (mid-wall, at the taproom floor)
##   outside                where to stand a hero who leaves: on the forecourt 1.15 m out from the door
##   inside                 a standing point just inside: on the taproom floor 1.05 m in from the door
##   out_dir                unit vector out of the door (horizontal); yaw_out = atan2(-out_dir.x, -out_dir.z), the
##                          rotation.y that turns a node's forward (-Z) out of the door (face it when you come out)
##   door_width, door_height  the clear opening (1.25 m by 2.375 m)
##   floor_y, loft_y        taproom floor and loft floor heights
##   room_center, room_half the taproom inside its walls (centre at floor level; half extents x, height, z)
##   rot                    the hall's quarter turn
var tavern_entry: Dictionary = {}


## A landscape freed (or its scene torn down) before a VoxelOverworld collected its craft job waits for the job's
## worker tasks first: they run on the job, which goes with this object (lane valley-crash).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and craft_job != null:
		craft_job.wait_quiet()
		craft_job = null


# ===================================================================== Preparation & Determinism

## Prepares deterministic splines, spatial buckets, height/normal grids, landmarks, and combat anchors.
## `grow_craft`: start growing the site plan's voxel prefabs on worker threads now, alongside the terrain (the
## overworld collects them); pass it when a VoxelOverworld will be built from this landscape.
func prepare(p_seed: int = 1, p_biome: StringName = &"temperate_meadow", grow_craft := false, p_land_rev := _VoxelFieldT.NEWEST_REV) -> void:
	land_rev = p_land_rev
	seed_val = p_seed
	biome_id = p_biome
	landmarks.clear()
	combat_anchors.clear()
	building_records.clear()
	clearance_rects.clear()
	clearance_circles.clear()
	doors.clear()
	tavern_entry = {}
	fire_sources.clear()
	campfires.clear()
	shrines.clear()
	npc_spawns.clear()
	light_specs.clear()

	var lt := Time.get_ticks_usec()
	_build_splines_and_buckets()
	LoadTrace.add("prepare.splines", lt)
	lt = Time.get_ticks_usec()
	_precompute_terrain_grid()
	LoadTrace.add("prepare.terrain_grid", lt)
	lt = Time.get_ticks_usec()
	# Landmarks first (on the design ground), then the site plan, then the voxel ground with the plan's pads cut
	# in one pass; every ground query answers from the voxel field from here on.
	voxel_field = null
	_populate_landmarks_and_anchors()
	LoadTrace.add("prepare.landmarks_design", lt)
	lt = Time.get_ticks_usec()
	site_plan = _SitePlanT.new()
	site_plan.compute(self, seed_val)
	_has_decks = not site_plan.decks.is_empty()
	_decks_x0 = INF
	_decks_x1 = -INF
	_decks_z0 = INF
	_decks_z1 = -INF
	if _has_decks:
		for d: Dictionary in site_plan.decks:
			var r: Rect2 = d["rect"]
			_decks_x0 = minf(_decks_x0, r.position.x)
			_decks_x1 = maxf(_decks_x1, r.end.x)
			_decks_z0 = minf(_decks_z0, r.position.y)
			_decks_z1 = maxf(_decks_z1, r.end.y)
	for st: Dictionary in site_plan.sites:         # houses a siege burnt (ValleySiege.burnt_sites): grown as shells
		if burnt.has(String(st.get("id", ""))):
			st["style"] = {"state": "burnt"}
	LoadTrace.add("prepare.site_plan", lt)
	lt = Time.get_ticks_usec()
	craft_job = null
	if grow_craft:
		craft_job = _CraftJobT.new()
		craft_job.start(site_plan.sites)
	LoadTrace.add("prepare.craft_job_start", lt)
	lt = Time.get_ticks_usec()
	voxel_field = _VoxelFieldT.new()
	voxel_field.build(self, seed_val, site_plan.pads())
	LoadTrace.add("prepare.voxel_field", lt)
	lt = Time.get_ticks_usec()
	min_height = minf(min_height, voxel_field.min_h)
	max_height = maxf(max_height, voxel_field.max_h)
	_populate_landmarks_and_anchors()
	_register_site_records()
	LoadTrace.add("prepare.landmarks_voxel", lt)

static func _hash2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


## Value noise. _hash2 is written out four times here (same integer and float operations in the same order, so
## the result is bit-identical): the field computes this ~12 million times per cold load and a GDScript call
## costs more than the hash itself (b-load).
static func _vnoise(x: float, z: float, s: int) -> float:
	var ix := int(floor(x))
	var iz := int(floor(z))
	var fx := x - float(ix)
	var fz := z - float(iz)
	var ux := fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0)
	var uz := fz * fz * fz * (fz * (fz * 6.0 - 15.0) + 10.0)
	var hx0: int = ix * 374761393
	var hx1: int = (ix + 1) * 374761393
	var hz0: int = iz * 668265263 + s * 1442695041
	var hz1: int = (iz + 1) * 668265263 + s * 1442695041
	var n: int = hx0 + hz0
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	var a := float(n & 0x7FFFFFFF) / 2147483647.0
	n = hx1 + hz0
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	var b := float(n & 0x7FFFFFFF) / 2147483647.0
	n = hx0 + hz1
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	var c := float(n & 0x7FFFFFFF) / 2147483647.0
	n = hx1 + hz1
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	var d := float(n & 0x7FFFFFFF) / 2147483647.0
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


func _fbm(x: float, z: float, octaves: int = 4, s_off: int = 0) -> float:
	var val := 0.0
	var amp := 0.5
	var freq := 1.0
	var norm := 0.0
	var s := seed_val * 31 + s_off
	for i in octaves:
		val += _vnoise(x * freq, z * freq, s + i * 1013) * amp
		norm += amp
		amp *= 0.5
		freq *= 2.07
	return val / maxf(norm, 0.0001)


static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if is_equal_approx(edge0, edge1):
		return 1.0 if x >= edge1 else 0.0
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _sample_catmull_rom(ctrl: Array[Vector2], segs_per_span: int = 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	if ctrl.size() < 2:
		return out
	var n := ctrl.size()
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


static func _point_segment_dist_sq(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return p.distance_squared_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	var proj := a + ab * t
	return p.distance_squared_to(proj)


func _build_splines_and_buckets() -> void:
	# 1. Winding valley river flowing from Northern Pine Uplands waterfall through bridge & millpond to SW exit.
	var river_ctrl: Array[Vector2] = [
		Vector2(-82.0, -258.0),
		Vector2(-82.0, -214.0),
		Vector2(-82.0, -176.0),
		Vector2(-82.0, -156.0),
		Vector2(-76.0, -110.0),
		Vector2(-70.0, -54.0),
		Vector2(-66.0, 6.0),
		Vector2(-80.0, 28.0),
		Vector2(-98.0, 66.0),
		Vector2(-118.0, 120.0),
		Vector2(-134.0, 186.0),
		Vector2(-144.0, 258.0),
	]
	river_spline = _sample_catmull_rom(river_ctrl, 8)
	river_widths.resize(river_spline.size())
	for i in river_spline.size():
		var rp := river_spline[i]
		var hw := 9.2
		if rp.y < -174.0:
			hw = 5.4
		elif rp.y < -148.0:
			# Plunge pool widens naturally below Northern Waterfall Cascade.
			var p_t := 1.0 - clampf(absf(rp.y - (-159.0)) / 18.0, 0.0, 1.0)
			hw = lerpf(8.5, 13.5, p_t)
		else:
			# Serene wide millpond basin around (-80, +28) for swimming & fishing jetty.
			var mp_d := rp.distance_to(MILLPOND_CENTER)
			var mp_t := 1.0 - _smoothstep(8.0, 28.0, mp_d)
			hw = lerpf(9.4, 15.6, mp_t)
			# Narrow gently right under the 3-arch bridge for crisp masonry spans.
			var br_d := rp.distance_to(BRIDGE_CENTER)
			var br_t := 1.0 - _smoothstep(4.0, 16.0, br_d)
			hw = lerpf(hw, 9.0, br_t)
		river_widths[i] = hw

	_river_buckets.clear()
	for i in range(river_spline.size() - 1):
		var a := river_spline[i]
		var b := river_spline[i + 1]
		var pad := maxf(river_widths[i], river_widths[i + 1]) + 18.0
		_insert_bucket_segment(_river_buckets, i, a, b, pad)

	# 2. Six organic curved Catmull-Rom roads linking all districts logically across the 512 m shire.
	var road_defs: Array[Dictionary] = [
		{
			"id": "west_bridge_mill",
			"kind": 1,
			"hw": 3.3,
			"pts": [
				Vector2(0.0, 0.0), Vector2(-24.0, 2.0), Vector2(-46.0, 5.0),
				Vector2(-66.0, 6.0), Vector2(-88.0, 9.0), Vector2(-104.0, 24.0),
				Vector2(-148.0, 38.0), Vector2(-204.0, 48.0), Vector2(-254.0, 56.0),
			],
		},
		{
			"id": "east_caravan_highroad",
			"kind": 1,
			"hw": 3.5,
			"pts": [
				Vector2(0.0, 0.0), Vector2(28.0, -2.0), Vector2(64.0, -6.0),
				Vector2(96.0, -6.0), Vector2(142.0, -11.0), Vector2(198.0, -16.0),
				Vector2(254.0, -18.0),
			],
		},
		{
			"id": "north_quarry_road",
			"kind": 1,
			"hw": 3.0,
			"pts": [
				Vector2(0.0, 0.0), Vector2(0.0, -26.0), Vector2(5.0, -66.0),
				Vector2(-2.0, -108.0), Vector2(12.0, -148.0), Vector2(18.0, -206.0),
			],
		},
		{
			"id": "south_watchtower_switchback",
			"kind": 2,
			"hw": 2.6,
			"pts": [
				Vector2(0.0, 0.0), Vector2(6.0, 24.0), Vector2(4.0, 60.0),
				Vector2(-6.0, 96.0), Vector2(-14.0, 126.0), Vector2(-46.0, 138.0),
				Vector2(-66.0, 156.0), Vector2(-56.0, 174.0), Vector2(-42.0, 172.0),
			],
		},
		{
			"id": "east_farmland_lane",
			"kind": 2,
			"hw": 2.3,
			"pts": [
				Vector2(88.0, -6.0), Vector2(104.0, 12.0), Vector2(124.0, 34.0),
				Vector2(142.0, 64.0), Vector2(146.0, 92.0),
			],
		},
		{
			"id": "deepwood_glade_trail",
			"kind": 2,
			"hw": 2.2,
			"pts": [
				Vector2(4.0, 62.0), Vector2(44.0, 88.0), Vector2(92.0, 120.0),
				Vector2(128.0, 146.0),
			],
		},
	]

	road_splines.clear()
	_road_segments.clear()
	_road_buckets.clear()
	for rdef: Dictionary in road_defs:
		var ctrl: Array[Vector2] = []
		for p_v: Variant in (rdef["pts"] as Array):
			ctrl.append(p_v as Vector2)
		var poly := _sample_catmull_rom(ctrl, 8)
		road_splines[String(rdef["id"])] = poly
		var kind := int(rdef["kind"])
		var hw := float(rdef["hw"])
		for i in range(poly.size() - 1):
			var seg_idx := _road_segments.size()
			var a := poly[i]
			var b := poly[i + 1]
			_road_segments.append({"a": a, "b": b, "hw": hw, "kind": kind})
			_insert_bucket_segment(_road_buckets, seg_idx, a, b, hw + 6.0)


static func _bucket_coord(v: float) -> int:
	return clampi(int(floor((v + 256.0) / 32.0)), 0, 15)


## Key of the road bucket at a world point (a region design has its own grid: RegionDesign).
func road_bucket_key(x: float, z: float) -> int:
	return _bucket_coord(z) * 16 + _bucket_coord(x)


func _insert_bucket_segment(buckets: Dictionary, seg_idx: int, a: Vector2, b: Vector2, pad: float) -> void:
	var x0 := _bucket_coord(minf(a.x, b.x) - pad)
	var x1 := _bucket_coord(maxf(a.x, b.x) + pad)
	var z0 := _bucket_coord(minf(a.y, b.y) - pad)
	var z1 := _bucket_coord(maxf(a.y, b.y) + pad)
	for bz in range(z0, z1 + 1):
		for bx in range(x0, x1 + 1):
			var key := bz * 16 + bx
			if not buckets.has(key):
				buckets[key] = PackedInt32Array()
			var arr: PackedInt32Array = buckets[key]
			arr.append(seg_idx)
			buckets[key] = arr


## Queries nearest river centerline signed edge distance (negative inside water channel, positive outside).
func _query_river_info(x: float, z: float) -> Vector2:
	# Returns Vector2(edge_dist, river_half_width)
	var key := _bucket_coord(z) * 16 + _bucket_coord(x)
	if not _river_buckets.has(key):
		return Vector2(999.0, 9.0)
	var p := Vector2(x, z)
	var segs: PackedInt32Array = _river_buckets[key]
	var best_edge := 999.0
	var best_hw := 9.0
	for si in segs:
		var a := river_spline[si]
		var b := river_spline[si + 1]
		var ab := b - a
		var l2 := ab.length_squared()
		var t := clampf((p - a).dot(ab) / maxf(l2, 1e-6), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		var hw := lerpf(river_widths[si], river_widths[si + 1], t)
		var edge := d - hw
		if edge < best_edge:
			best_edge = edge
			best_hw = hw
	return Vector2(best_edge, best_hw)


## Queries nearest road edge distance (negative on road, positive outside) and road kind (1=cobble, 2=dirt).
func _query_road_info(x: float, z: float) -> Vector2:
	var key := _bucket_coord(z) * 16 + _bucket_coord(x)
	if not _road_buckets.has(key):
		return Vector2(999.0, 0.0)
	var p := Vector2(x, z)
	var segs: PackedInt32Array = _road_buckets[key]
	var best_edge := 999.0
	var best_kind := 0.0
	for si in segs:
		var seg: Dictionary = _road_segments[si]
		var d := sqrt(_point_segment_dist_sq(p, seg["a"] as Vector2, seg["b"] as Vector2))
		var edge := d - float(seg["hw"])
		if edge < best_edge:
			best_edge = edge
			best_kind = float(seg["kind"])
	return Vector2(best_edge, best_kind)


# ===================================================================== Analytical Sculpted Heightfield

## Continuous deterministic terrain heightfield across the 512 m x 512 m valley basin.
func sample_height(x: float, z: float) -> float:
	var n_macro := _fbm(x * 0.0065 + 4.1, z * 0.0065 - 2.3, 4, 11) - 0.5
	var n_med := _fbm(x * 0.019 - 7.4, z * 0.019 + 5.2, 3, 29) - 0.5
	var n_fine := _fbm(x * 0.048 + 1.8, z * 0.048 - 9.1, 2, 53) - 0.5

	# 1. Gentle sunlit shire valley baseline sloping softly toward the western river axis.
	var h := 2.45 + n_macro * 4.4 + n_med * 1.45 + n_fine * 0.35

	# 2. Northern Pine Uplands & Quarry Ridge (z < -85 -> climbs smoothly to +13 m .. +22 m).
	var north_t := _smoothstep(-80.0, -215.0, z)
	var north_ridge := (13.8 + n_macro * 5.2 + n_med * 2.1) * north_t
	h += north_ridge

	# Steep stepped granite face right at Northern Waterfall Cliff (z = -176 -> -164 near x = -82).
	var wf_x_t := 1.0 - _smoothstep(18.0, 62.0, absf(x - WATERFALL_CENTER.x))
	var wf_step := _smoothstep(-162.0, -178.0, z)
	h += wf_x_t * wf_step * 4.6

	# Flattened Old Quarry working bench around (+12, -148) backed by a quarried cliff wall north.
	var q_d := Vector2(x - 12.0, z - (-148.0)).length()
	var q_flat := 1.0 - _smoothstep(10.0, 24.0, q_d)
	h = lerpf(h, 12.2, q_flat * 0.88)
	var q_wall := (1.0 - _smoothstep(16.0, 36.0, absf(x - 12.0))) * _smoothstep(-158.0, -172.0, z) * (1.0 - _smoothstep(-188.0, -210.0, z))
	h += q_wall * 6.2

	# 3. East Terraced Farmlands (x > 52, z in [-60, +95] -> gentle 3-step agricultural terraces +3.5..+9.2 m).
	var east_x := _smoothstep(52.0, 198.0, x)
	var east_z := 1.0 - _smoothstep(62.0, 128.0, absf(z - 18.0))
	var raw_terrace := east_x * 6.4
	# Subtle smoothed agricultural contour shelves for golden wheat terraces!
	var step_f := raw_terrace / 1.9
	var step_i := floorf(step_f)
	var step_frac := step_f - step_i
	var stepped := (step_i + _smoothstep(0.32, 0.72, step_frac)) * 1.9
	h += lerpf(raw_terrace, stepped, east_z * 0.68) * (0.45 + 0.55 * east_z)

	# 4. Forested Deepwood Glade & Elder Standing Stones (x > 65, z > 88 -> +7.5..+14.5 m hills).
	var dw_t := _smoothstep(58.0, 138.0, x) * _smoothstep(78.0, 152.0, z)
	h += dw_t * (5.6 + n_macro * 4.2 + n_med * 1.6)
	# Soft mossy glade clearing around Elder Standing Stones (+136, +152) at y ~ +10.4 m.
	var ss_d := Vector2(x - 136.0, z - 152.0).length()
	var ss_t := 1.0 - _smoothstep(13.0, 28.0, ss_d)
	h = lerpf(h, 10.4 + n_fine * 0.25, ss_t * 0.90)

	# 5. Watchtower Crag & Hollowbone Barrow Cliff (x in [-130, +35], z in [+112, +232] -> dramatic +18..+23.5 m granite massif!).
	var crag_dx := (x - (-44.0)) / 78.0
	var crag_dz := (z - 178.0) / 56.0
	var crag_r := sqrt(crag_dx * crag_dx + crag_dz * crag_dz)
	var crag_mass := 1.0 - _smoothstep(0.28, 1.18, crag_r)
	var crag_peak := pow(crag_mass, 1.15) * (18.8 + n_med * 3.4)
	h += crag_peak

	# Flat summit plateau right at the Ruined Stone Watchtower (-42, +172) at y ~ +20.6 m.
	var wt_d := Vector2(x - (-42.0), z - 172.0).length()
	var wt_t := 1.0 - _smoothstep(10.0, 20.0, wt_d)
	h = lerpf(h, 20.6 + n_fine * 0.18, wt_t * 0.92)

	# Carved recessed cliff shelf for the Hollowbone Barrow's Stone Archway (-14, +136) at y ~ +11.6 m.
	var brw_d := Vector2(x - (-14.0), z - 136.0).length()
	var brw_t := 1.0 - _smoothstep(7.5, 16.5, brw_d)
	h = lerpf(h, 11.6, brw_t * 0.92)

	# 6. Belorgard Crossroads & Village Green Knoll (r < 54 m around (0, 0), gentle sunlit crown +2.7..+3.7 m).
	# Keep inner [-24, +24]^2 smoothly between +2.65 m and +3.65 m so all village plazas, waystones & stations
	# sit cleanly above the floodplain with natural subtle relief (NEVER a sterile flat slab!).
	var vil_r := Vector2(x, z).length()
	var vil_t := 1.0 - _smoothstep(24.0, 56.0, vil_r)
	var knoll := 3.35 - (vil_r * vil_r) * 0.00055 + n_med * 0.36 + n_fine * 0.12
	h = lerpf(h, knoll, vil_t)

	# 7. West rolling hills past the river (x < -120 -> climbs gently into western pine slopes +7..+16 m).
	var west_t := _smoothstep(-115.0, -238.0, x)
	h += west_t * (10.5 + n_macro * 5.0 + n_med * 1.8)

	# 8. River & Millpond Hydrology Carving (carves continuous riverbed & gentle gravel banks).
	var rinfo := _query_river_info(x, z)
	var r_edge := rinfo.x
	var r_hw := rinfo.y
	if r_edge < 18.0:
		if z < -176.0:
			# Upper mountain stream above Northern Waterfall Cliff.
			var up_t := 1.0 - _smoothstep(-2.0, 8.0, r_edge)
			# (Before ground 4 its bed lay up to a metre higher than the lip, and the river came down to it over a straight step.)
			var level := _smoothstep(-196.0, -181.0, z) if land_rev >= _VoxelFieldT.SPRAY_REV else 0.0
			h = lerpf(h, 10.2 + n_fine * 0.2 * (1.0 - level), up_t * lerpf(0.85, 1.0, level))
		elif z < -162.0:
			# The falls: the river drops off the lip in three steps (two rock ledges, then the plunge pool), and two
			# rock ribs stand out of the water and split it into three chutes.
			var target_y := falls_bed(z, x)
			var chan_t := 1.0 - _smoothstep(-1.5, 9.0, r_edge)
			h = lerpf(h, target_y, chan_t)
			if r_edge < 0.5:
				h = maxf(h, falls_rib_top(x, z))
		else:
			# Main valley river channel & deep millpond basin!
			var mp_d := Vector2(x - MILLPOND_CENTER.x, z - MILLPOND_CENTER.y).length()
			var mp_boost := 1.0 - _smoothstep(8.0, 26.0, mp_d)
			var bed_y := lerpf(-3.75, -4.30, mp_boost)
			# Smooth curved river cross-section from channel bed up to meadow banks.
			var bank_t := _smoothstep(-r_hw * 0.45, 13.5, r_edge)
			var channel_h := lerpf(bed_y, h, bank_t)
			# Keep bridge approach embankments cleanly aligned to BRIDGE_END_Y (~1.75 m) at x=-80.5 & x=-51.5!
			var br_z_t := 1.0 - _smoothstep(3.5, 9.5, absf(z - BRIDGE_CENTER.y))
			var br_abut_l := 1.0 - _smoothstep(2.5, 8.5, absf(x - (BRIDGE_CENTER.x - BRIDGE_HALF_LEN)))
			var br_abut_r := 1.0 - _smoothstep(2.5, 8.5, absf(x - (BRIDGE_CENTER.x + BRIDGE_HALF_LEN)))
			var abut_t := br_z_t * maxf(br_abut_l, br_abut_r)
			h = lerpf(channel_h, BRIDGE_END_Y, abut_t * 0.90)

	# 9. Gentle perimeter foothill rise near playable edges (except East Caravan Pass & SW River Exit).
	var edge_d := maxf(absf(x), absf(z))
	var rim_t := _smoothstep(224.0, 256.0, edge_d)
	if rim_t > 0.001:
		var pass_e := _smoothstep(180.0, 230.0, x) * (1.0 - _smoothstep(18.0, 52.0, absf(z - (-18.0))))
		var pass_sw := _smoothstep(180.0, 230.0, z) * (1.0 - _smoothstep(18.0, 48.0, absf(x - (-144.0))))
		var pass_cut := maxf(pass_e, pass_sw)
		h += rim_t * (1.0 - pass_cut) * (6.5 + n_macro * 4.5)

	return h


## Bed height (m) of the falls channel at `z`: the upper river, two ledges, the plunge pool. Each step is a sheer
## drop at a fixed z, so the water pours over it as a face and lands on the ledge below.
const FALLS_LIP_Z := -175.0
const FALLS_LEDGE2_Z := -171.0
const FALLS_POOL_Z := -167.0
const FALLS_LEDGE1_Y := 6.0
const FALLS_LEDGE2_Y := 2.0


static func falls_bed(z: float, x := WATERFALL_CENTER.x) -> float:
	# Each lip wanders half a metre back or forward per metre of its length, and each chute (split by the ribs)
	# has its own ledge heights, so the falls read as water over broken rock, not a weir.
	var dx := x - WATERFALL_CENTER.x
	var col := floorf(dx)
	var chute := 0 if dx < -4.0 else (2 if dx > 4.5 else 1)
	var j1 := (floorf(_fhash(col, 1.0) * 3.0) - 1.0) * 0.5
	var j2 := (floorf(_fhash(col, 2.0) * 3.0) - 1.0) * 0.5
	var j3 := (floorf(_fhash(col, 3.0) * 3.0) - 1.0) * 0.5
	if z < FALLS_LIP_Z + j1 * 0.5:
		return 10.2
	if z < FALLS_LEDGE2_Z + j2:
		return [6.5, 6.0, 5.25][chute]
	if z < FALLS_POOL_Z + j3:
		return [2.25, 1.75, 2.5][chute]
	return -3.6


## Integer hash of two whole numbers to [0, 1). Integer only: a sin()-based hash rounds differently between
## C libraries, and the falls' ledges feed the field cache key and the terrain digests.
static func _fhash(a: float, b: float) -> float:
	var n: int = int(a) * 374761393 + int(b) * 668265263 + 1013904223
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFFFF) / 16777216.0


## Top (m) of the rock ribs that split the falls, or -1000 off them. Two ribs, 1.5 to 2.5 m wide with ragged
## sides, each a stair one step behind the water so it stands a metre and more proud of every tier.
static func falls_rib_top(x: float, z: float) -> float:
	if z < FALLS_LIP_Z - 1.5 or z >= FALLS_POOL_Z + 1.0:
		return -1000.0
	var dx := x - WATERFALL_CENTER.x
	var row := floorf(z)
	var w1 := floorf(_fhash(row, 5.0) * 2.0) * 0.5
	var w2 := floorf(_fhash(row, 6.0) * 2.0) * 0.5
	var on_rib := (dx > -4.75 - w1 and dx < -3.0) or (dx > 3.25 and dx < 5.5 + w2)
	if not on_rib:
		return -1000.0
	return falls_bed(z - 1.25, x) + 1.25 + floorf(_fhash(row, 7.0 + floorf(dx)) * 3.0) * 0.25


## Returns analytical height extended seamlessly out to the 2 km ([-1024, +1024]^2) ringed mountain horizon!
func sample_vista_height(x: float, z: float) -> float:
	var edge_d := maxf(absf(x), absf(z))
	if edge_d <= PLAYABLE_HALF_EXTENT + 0.01:
		return sample_height(clampf(x, -PLAYABLE_HALF_EXTENT, PLAYABLE_HALF_EXTENT), clampf(z, -PLAYABLE_HALF_EXTENT, PLAYABLE_HALF_EXTENT))

	# Exact border height at perimeter projection so ring 0 has ZERO seam!
	var cx := clampf(x, -PLAYABLE_HALF_EXTENT, PLAYABLE_HALF_EXTENT)
	var cz := clampf(z, -PLAYABLE_HALF_EXTENT, PLAYABLE_HALF_EXTENT)
	var border_h := sample_height(cx, cz)

	var out_d := edge_d - PLAYABLE_HALF_EXTENT  # 0 .. 768 m
	var foothill_t := _smoothstep(0.0, 260.0, out_d)
	var alpine_t := _smoothstep(180.0, 720.0, out_d)

	# Ridged alpine mountain peaks ringing all 4 cardinal horizons!
	var r1 := 1.0 - absf(_fbm(x * 0.0022 + 3.7, z * 0.0022 - 1.9, 4, 97) * 2.0 - 1.0)
	var r2 := 1.0 - absf(_fbm(x * 0.0052 - 5.1, z * 0.0052 + 8.3, 3, 131) * 2.0 - 1.0)
	var ridged := pow(clampf(r1, 0.0, 1.0), 1.45) * 145.0 + pow(clampf(r2, 0.0, 1.0), 1.6) * 48.0
	var foothills := (22.0 + _fbm(x * 0.0045, z * 0.0045, 3, 73) * 38.0) * foothill_t

	# Natural low mountain passes along the East Caravan Highroad and Southwest River Gorge.
	var dir_e := _smoothstep(220.0, 340.0, x) * (1.0 - _smoothstep(38.0, 145.0, absf(z - (-24.0))))
	var dir_sw := _smoothstep(220.0, 340.0, z) * (1.0 - _smoothstep(36.0, 130.0, absf(x - (-158.0))))
	var pass_att := 1.0 - clampf(maxf(dir_e * 0.72, dir_sw * 0.85), 0.0, 0.88)

	return border_h + (foothills + alpine_t * (55.0 + ridged)) * pass_att


## Fast terrain grid lookup (matches HeightMapShape3D and visual mesh vertices cleanly).
func sample_grid_height(x: float, z: float) -> float:
	if is_instance_valid(voxel_field):
		return voxel_field.surface_at(x, z)
	if height_grid.is_empty():
		return sample_height(x, z)
	var fx := clampf((x + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS) - 0.0001)
	var fz := clampf((z + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS) - 0.0001)
	var ix := int(floor(fx))
	var iz := int(floor(fz))
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var row0 := iz * GRID_VERTS
	var row1 := (iz + 1) * GRID_VERTS
	var h00 := height_grid[row0 + ix]
	var h10 := height_grid[row0 + ix + 1]
	var h01 := height_grid[row1 + ix]
	var h11 := height_grid[row1 + ix + 1]
	# Match standard quad diagonal split for tight agreement with HeightMapShape3D raycasts!
	if tx + tz <= 1.0:
		return h00 + tx * (h10 - h00) + tz * (h01 - h00)
	return h11 + (1.0 - tx) * (h01 - h11) + (1.0 - tz) * (h10 - h11)


## Returns bridge deck elevation when (x, z) lies on the walkable 3-Arch Stone Bridge, else -INF.
func sample_bridge_deck_y(x: float, z: float) -> float:
	var dx := absf(x - BRIDGE_CENTER.x)
	var dz := absf(z - BRIDGE_CENTER.y)
	if dx > BRIDGE_HALF_LEN or dz > BRIDGE_HALF_W:
		return -INF
	var u := clampf(dx / BRIDGE_HALF_LEN, 0.0, 1.0)
	# Smooth arched deck camber matching the solid bridge deck colliders.
	var arch := cos(u * PI * 0.5)
	return lerpf(BRIDGE_END_Y, BRIDGE_CROWN_Y, arch * arch)


## Authoritative walkable ground elevation at (x, z), accounting for the 3-Arch Stone Bridge deck.
func ground_y_at(x: float, z: float) -> float:
	var terr_y := voxel_field.surface_at(x, z) if is_instance_valid(voxel_field) else sample_grid_height(x, z)
	var bdx := absf(x - BRIDGE_CENTER.x)
	if bdx <= BRIDGE_HALF_LEN and absf(z - BRIDGE_CENTER.y) <= BRIDGE_HALF_W:
		var u := clampf(bdx / BRIDGE_HALF_LEN, 0.0, 1.0)
		var arch := cos(u * PI * 0.5)
		return maxf(lerpf(BRIDGE_END_Y, BRIDGE_CROWN_Y, arch * arch), terr_y)
	if _has_decks and x >= _decks_x0 and x < _decks_x1 and z >= _decks_z0 and z < _decks_z1 and is_instance_valid(site_plan):
		for d: Dictionary in site_plan.decks:
			var r: Rect2 = d["rect"]
			if x >= r.position.x and x < r.end.x and z >= r.position.y and z < r.end.y:
				return maxf(float(d["y"]), terr_y)
	return terr_y


## Finite-difference smooth terrain normal (interpolated from shared border-safe normal grid when prepared).
func sample_normal(x: float, z: float) -> Vector3:
	if not normal_grid.is_empty():
		var fx := clampf((x + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS) - 0.0001)
		var fz := clampf((z + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS) - 0.0001)
		var ix := int(floor(fx))
		var iz := int(floor(fz))
		var tx := fx - float(ix)
		var tz := fz - float(iz)
		var r0 := iz * GRID_VERTS
		var r1 := (iz + 1) * GRID_VERTS
		var n0 := normal_grid[r0 + ix].lerp(normal_grid[r0 + ix + 1], tx)
		var n1 := normal_grid[r1 + ix].lerp(normal_grid[r1 + ix + 1], tx)
		var n := n0.lerp(n1, tz)
		return n.normalized() if n.length_squared() > 1e-6 else Vector3.UP
	const EPS := 1.0
	var hl := sample_height(x - EPS, z)
	var hr := sample_height(x + EPS, z)
	var hd := sample_height(x, z - EPS)
	var hu := sample_height(x, z + EPS)
	return Vector3(hl - hr, 2.0 * EPS, hd - hu).normalized()


func _precompute_terrain_grid() -> void:
	var total := GRID_VERTS * GRID_VERTS
	height_grid.resize(total)
	normal_grid.resize(total)
	river_dist_grid.resize(total)
	road_dist_grid.resize(total)
	road_kind_grid.resize(total)

	min_height = 1e9
	max_height = -1e9

	# Rows on worker threads (b-load). Each task fills arrays of its own (shared packed arrays are copy-on-write, so
	# workers never write into them); the main thread copies the rows in and takes min/max in the serial loop's
	# order from the same double values it compared. sample_height and the river and road queries only read the
	# splines and buckets built before this.
	var rows: Array = []
	rows.resize(GRID_VERTS)
	var grp := WorkerThreadPool.add_group_task(_terrain_grid_row.bind(rows), GRID_VERTS, -1, true, "valley terrain grid")
	LoadTrace.wait_group(grp)
	for iz in GRID_VERTS:
		var r: Array = rows[iz]
		var rh: PackedFloat64Array = r[0]
		var rv: PackedFloat32Array = r[1]
		var rd: PackedFloat32Array = r[2]
		var rk: PackedByteArray = r[3]
		var row := iz * GRID_VERTS
		for ix in GRID_VERTS:
			var h := rh[ix]
			height_grid[row + ix] = h
			if h < min_height:
				min_height = h
			if h > max_height:
				max_height = h
			river_dist_grid[row + ix] = rv[ix]
			road_dist_grid[row + ix] = rd[ix]
			road_kind_grid[row + ix] = rk[ix]

	# Compute smooth central-difference normals ONCE on the shared grid -> ZERO chunk seams!
	for iz in GRID_VERTS:
		var iz_m := maxi(0, iz - 1)
		var iz_p := mini(GRID_VERTS - 1, iz + 1)
		var dz_span := float(iz_p - iz_m) * CELL_SIZE
		var row := iz * GRID_VERTS
		for ix in GRID_VERTS:
			var ix_m := maxi(0, ix - 1)
			var ix_p := mini(GRID_VERTS - 1, ix + 1)
			var dx_span := float(ix_p - ix_m) * CELL_SIZE
			var hl := height_grid[row + ix_m]
			var hr := height_grid[row + ix_p]
			var hd := height_grid[iz_m * GRID_VERTS + ix]
			var hu := height_grid[iz_p * GRID_VERTS + ix]
			normal_grid[row + ix] = Vector3((hl - hr) / dx_span, 1.0, (hd - hu) / dz_span).normalized()


func _terrain_grid_row(iz: int, rows: Array) -> void:
	var rh := PackedFloat64Array()
	var rv := PackedFloat32Array()
	var rd := PackedFloat32Array()
	var rk := PackedByteArray()
	rh.resize(GRID_VERTS)
	rv.resize(GRID_VERTS)
	rd.resize(GRID_VERTS)
	rk.resize(GRID_VERTS)
	var wz := -PLAYABLE_HALF_EXTENT + float(iz) * CELL_SIZE
	for ix in GRID_VERTS:
		var wx := -PLAYABLE_HALF_EXTENT + float(ix) * CELL_SIZE
		rh[ix] = sample_height(wx, wz)
		rv[ix] = _query_river_info(wx, wz).x
		var rdinfo := _query_road_info(wx, wz)
		rd[ix] = rdinfo.x
		rk[ix] = int(rdinfo.y)
	rows[iz] = [rh, rv, rd, rk]


## Biome query callback for `OrganicFoliageScatter.populate_region(...)`.
func sample_biome(x: float, z: float) -> Dictionary:
	var fx := clampf((x + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS))
	var fz := clampf((z + PLAYABLE_HALF_EXTENT) / CELL_SIZE, 0.0, float(GRID_CELLS))
	var ix := clampi(int(round(fx)), 0, GRID_VERTS - 1)
	var iz := clampi(int(round(fz)), 0, GRID_VERTS - 1)
	var gidx := iz * GRID_VERTS + ix
	var r_edge := river_dist_grid[gidx] if not river_dist_grid.is_empty() else 99.0
	var rd_edge := road_dist_grid[gidx] if not road_dist_grid.is_empty() else 99.0
	var h := height_grid[gidx] if not height_grid.is_empty() else sample_height(x, z)

	var road_clear := rd_edge > 1.8 and r_edge > 0.4
	var bldg_clear := _is_building_clear(x, z)

	# Keep inner Belorgard Village Green core (-22..+22) uncluttered so square, waystones & stations breathe!
	var vil_r := Vector2(x, z).length()
	if vil_r < 22.0:
		road_clear = false
	# Keep Training Yard, Wheat Field strips, Quarry floor & Standing Stone inner circle clear of trees.
	var in_training := Vector2(x - 34.0, z - 16.0).length() < 10.5
	var in_wheat := x > 74.0 and x < 176.0 and z > 22.0 and z < 84.0
	var in_quarry := Vector2(x - 12.0, z - (-148.0)).length() < 19.0
	var in_stone_ring := Vector2(x - 136.0, z - 152.0).length() < 18.0
	if in_training or in_wheat or in_quarry:
		bldg_clear = false

	var grass_w := 0.88
	var flower_w := 0.52
	var forest_w := 0.14
	var reed_w := 0.0
	var rock_w := 0.10
	var tree_sp := "oak"

	# Riverbank & Millpond lush willow groves and shoreline reeds.
	if r_edge >= -0.4 and r_edge < 4.5 and z > -165.0:
		reed_w = 0.92
		flower_w = 0.42
		forest_w = 0.0
	elif r_edge >= 4.5 and r_edge < 18.0 and z > -160.0:
		forest_w = 0.56
		tree_sp = "willow"
		flower_w = 0.65

	# Northern Pine Uplands.
	if z < -92.0:
		var nt := _smoothstep(-92.0, -145.0, z)
		forest_w = maxf(forest_w, lerpf(0.32, 0.86, nt))
		rock_w = maxf(rock_w, lerpf(0.24, 0.72, nt))
		grass_w = lerpf(0.75, 0.42, nt)
		flower_w = lerpf(0.35, 0.14, nt)
		tree_sp = "spruce" if (h > 15.5 or _hash2(ix, iz, seed_val + 7) > 0.62) else "pine"

	# Deepwood Glade (SE oak & spruce ancient forest surrounding the Elder Standing Stones!).
	if x > 62.0 and z > 88.0:
		var dt := _smoothstep(62.0, 108.0, x) * _smoothstep(88.0, 128.0, z)
		if in_stone_ring:
			forest_w = 0.0
			grass_w = 0.85
			flower_w = 0.78
		else:
			forest_w = maxf(forest_w, lerpf(0.35, 0.90, dt))
			grass_w = lerpf(0.72, 0.46, dt)
			flower_w = lerpf(0.45, 0.25, dt)
			rock_w = maxf(rock_w, 0.28 * dt)
			tree_sp = "spruce" if _hash2(ix, iz, seed_val + 19) > 0.56 else "oak"

	# Watchtower Crag southern granite slopes.
	if z > 112.0 and x < 34.0 and x > -128.0:
		var wt_t := _smoothstep(112.0, 152.0, z)
		rock_w = maxf(rock_w, lerpf(0.35, 0.82, wt_t))
		forest_w = maxf(forest_w, 0.44 * wt_t)
		grass_w = lerpf(0.78, 0.45, wt_t)
		tree_sp = "pine"
		# Keep summit watchtower courtyard clear of trees so sightlines stay commanding!
		if Vector2(x - (-42.0), z - 172.0).length() < 18.0:
			forest_w = 0.0
			rock_w = 0.12

	# West woods beyond the river.
	if x < -124.0:
		var wwt := _smoothstep(-124.0, -172.0, x)
		forest_w = maxf(forest_w, lerpf(0.36, 0.82, wwt))
		tree_sp = "oak" if z > -40.0 else "pine"

	# East Apple/Oak Orchard rows (x in [72, 128], z in [-46, -12]).
	if x > 72.0 and x < 128.0 and z > -46.0 and z < -12.0:
		forest_w = 0.52
		tree_sp = "oak"
		flower_w = 0.82
		grass_w = 0.94

	# Keep outer village belt (r in [22, 54]) open and pastoral with meadow wildflowers and sparse shade oaks.
	if vil_r >= 22.0 and vil_r < 54.0:
		forest_w = minf(forest_w, 0.14)
		flower_w = 0.78
		grass_w = 0.92
		rock_w = 0.06

	return {
		"grass_weight": grass_w,
		"flower_weight": flower_w,
		"forest_weight": forest_w,
		"reed_weight": reed_w,
		"rock_weight": rock_w,
		"tree_species": tree_sp,
		"road_clear": road_clear,
		"building_clear": bldg_clear,
	}


func _register_clearance_rect(cx: float, cz: float, hx: float, hz: float) -> void:
	clearance_rects.append({"cx": cx, "cz": cz, "hx": hx, "hz": hz})


func _register_clearance_circle(cx: float, cz: float, r: float) -> void:
	clearance_circles.append({"cx": cx, "cz": cz, "r2": r * r})


func _is_building_clear(x: float, z: float) -> bool:
	for rc: Dictionary in clearance_rects:
		if absf(x - float(rc["cx"])) < float(rc["hx"]) and absf(z - float(rc["cz"])) < float(rc["hz"]):
			return false
	for cc: Dictionary in clearance_circles:
		var dx := x - float(cc["cx"])
		var dz := z - float(cc["cz"])
		if dx * dx + dz * dz < float(cc["r2"]):
			return false
	return true


# ===================================================================== Landmarks, Districts & Phase 6B Combat Anchors

func _populate_landmarks_and_anchors() -> void:
	var g := func(x: float, z: float) -> Vector3:
		return Vector3(x, ground_y_at(x, z), z)

	# The world-grammar and AI tools parse this table as text: one `"name": g.call(x, z),` per line, no trailing
	# comments. wayside_shrine equals ValleySitePlan.SHRINE_POS.
	landmarks = {
		"village_center": g.call(0.0, 0.0),
		"belorgard_crossroads": g.call(0.0, 0.0),
		"market_cross": g.call(-6.0, -22.0),
		"tavern": g.call(-23.0, -23.25),
		"tavern_door": g.call(-14.5, -14.5),
		"smithy": g.call(22.0, 16.0),
		"training_yard": g.call(34.0, 16.0),
		"granary": g.call(28.0, -26.0),
		"village_well": g.call(-8.5, 6.5),
		"stone_bridge": Vector3(BRIDGE_CENTER.x, BRIDGE_CROWN_Y, BRIDGE_CENTER.y),
		"watermill": g.call(-102.0, 26.0),
		"millpond_water": Vector3(MILLPOND_CENTER.x, WATER_LEVEL, MILLPOND_CENTER.y),
		"fishing_jetty": g.call(-66.0, 29.0),
		"waterfall_cascade": g.call(WATERFALL_CENTER.x, WATERFALL_CENTER.y),
		"old_quarry": g.call(12.0, -148.0),
		"farmland_barn": g.call(112.0, 18.0),       # the farm: on its lane, before the barn (ValleySitePlan has the barn beside it)
		# North of the east highroad, clear of the carriageway (it used to stand on the centre line).
		"wayside_shrine": g.call(88.0, -16.0),
		"wheat_terraces": g.call(136.0, 48.0),
		"standing_stones": g.call(136.0, 152.0),
		"watchtower_crag": g.call(-42.0, 172.0),
		"sunken_barrow": g.call(-14.0, 136.0),
	}

	# Exact ground-snapped combat & wildlife anchors for Phase 6B!
	combat_anchors = {
		"village_training_yard": {
			"district": "Belorgard Village",
			"center": g.call(34.0, 16.0),
			"duelist_pos": g.call(35.5, 16.0),
			"radius": 8.0,
			"faction": "hearthguard_spar",
		},
		"watchtower_bandit_camp": {
			"district": "Watchtower Crag",
			"center": g.call(-42.0, 172.0),
			"patrol_points": [
				g.call(-42.0, 164.0),
				g.call(-34.0, 172.0),
				g.call(-48.0, 178.0),
			],
			"radius": 18.0,
			"faction": "crag_bandits",
		},
		"deepwood_wolf_pack": {
			"district": "Deepwood Glade",
			# 4 m back along the trail from (108, 136): 26 m from the fallen-tree detour and from the standing
			# stones, so the road_vignettes spacing rule (25 m near a settlement) holds on the Deepwood trail.
			"center": g.call(105.0, 133.3),
			"patrol_points": [
				g.call(98.0, 130.0),
				g.call(114.0, 142.0),
				g.call(106.0, 152.0),
			],
			"radius": 24.0,
			"faction": "deepwood_wolves",
		},
		"woodland_stags": {
			"district": "Deepwood Glade",
			"center": g.call(158.0, 108.0),
			"patrol_points": [
				g.call(150.0, 98.0),
				g.call(168.0, 114.0),
				g.call(148.0, 122.0),
			],
			"radius": 28.0,
			"faction": "woodland_deer",
		},
	}

	npc_spawns = [
		g.call(-4.0, -4.0),
		g.call(5.0, -6.0),
		g.call(-12.0, -11.0),
		g.call(14.0, -12.0),
		g.call(12.0, 10.0),
	]

	shrines = [
		landmarks["wayside_shrine"] as Vector3,
		landmarks["standing_stones"] as Vector3,
	]


## Resolves the human-readable valley district name for any world position.
func get_district_at(pos: Vector3) -> String:
	var x := pos.x
	var z := pos.z
	if Vector2(x, z).length() <= 54.0:
		return "Belorgard Village"
	if Vector2(x - (-42.0), z - 172.0).length() <= 62.0 or Vector2(x - (-14.0), z - 136.0).length() <= 36.0:
		return "Watchtower Crag & Hollowbone Barrow"
	if x >= 62.0 and z >= 90.0:
		return "Deepwood Glade & Standing Stones"
	if z <= -95.0:
		return "Northern Pine Uplands & Quarry"
	if x <= -52.0 and x >= -154.0 and z > -150.0 and z < 150.0:
		return "West River Bend & Watermill"
	if x >= 52.0 and z > -60.0 and z < 95.0:
		return "East Terraced Farmlands"
	return "Belorgard Valley"


# ===================================================================== Chunked Smooth Terrain & Collision

func build_terrain_collision(parent: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "ValleyTerrainCollision"
	body.collision_layer = 1
	body.collision_mask = 0

	# Voxel ground: a 0.5 m node grid, so a 0.25 m terrace is a short ramp and a cliff is a wall. In 8 x 16 pieces of
	# 129 x 65 nodes that share their edge rows, as the country's blocks are (RegionPager._quarters): the same ground to
	# a ray or a body, and a dug plot (lane DG, ValleyEarth) changes one small piece and never a million nodes.
	# Uniform scale with heights / cell, so GodotPhysics and Jolt never meet a non-uniform scale.
	const NODES := 1025
	const PIECE_W := 128
	const PIECE_D := 64
	var col_cell := 0.5
	var src := voxel_field.collision_heights()
	for i in src.size():
		src[i] /= col_cell
	for qz in (NODES - 1) / PIECE_D:
		for qx in (NODES - 1) / PIECE_W:
			var data := PackedFloat32Array()
			for j in PIECE_D + 1:
				var row := (qz * PIECE_D + j) * NODES + qx * PIECE_W
				data.append_array(src.slice(row, row + PIECE_W + 1))
			var shape := HeightMapShape3D.new()
			shape.map_width = PIECE_W + 1
			shape.map_depth = PIECE_D + 1
			shape.map_data = data
			var cs := CollisionShape3D.new()
			cs.name = "ValleyHeightMapShape_%d_%d" % [qx, qz]
			cs.shape = shape
			cs.scale = Vector3(col_cell, col_cell, col_cell)
			cs.position = Vector3((float(qx) + 0.5) * PIECE_W * col_cell - PLAYABLE_HALF_EXTENT, 0.0, (float(qz) + 0.5) * PIECE_D * col_cell - PLAYABLE_HALF_EXTENT)
			body.add_child(cs)

	# Perimeter boundary walls around [-256, +256]^2 so players stay smoothly inside the playable valley.
	var half := PLAYABLE_HALF_EXTENT
	var wall_h := 90.0
	var wall_y := 22.0
	var wt := 2.0
	for spec: Array in [
		[Vector3(-half - wt * 0.5, wall_y, 0.0), Vector3(wt, wall_h, PLAYABLE_SIZE + 2.0 * wt)],
		[Vector3(half + wt * 0.5, wall_y, 0.0), Vector3(wt, wall_h, PLAYABLE_SIZE + 2.0 * wt)],
		[Vector3(0.0, wall_y, -half - wt * 0.5), Vector3(PLAYABLE_SIZE + 2.0 * wt, wall_h, wt)],
		[Vector3(0.0, wall_y, half + wt * 0.5), Vector3(PLAYABLE_SIZE + 2.0 * wt, wall_h, wt)],
	]:
		var wp := spec[0] as Vector3
		if voxel_field.border.has(Vector2i(int(signf(wp.x)), int(signf(wp.z)))):
			continue                  # an open border: the region's pager fences what is not loaded (RegionPager)
		var wcs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = spec[1] as Vector3
		wcs.shape = box
		wcs.position = spec[0] as Vector3
		body.add_child(wcs)

	parent.add_child(body)
	return body


# ===================================================================== Records of the built valley

## Body footprints (half extents along local x and z, m), wall height (m) and district of each craft type that
## other systems need a record of. The geometry itself is voxel craft (VoxelCraft, placed by ValleySitePlan).
const SITE_RECORDS := {
	"tavern": [3.1, 2.1, 9.5, "Belorgard Village"],
	"tavern_hall": [6.0, 4.5, 10.6, "Belorgard Village"],
	"smithy": [2.6, 1.6, 6.5, "Belorgard Village"],
	"granary": [2.6, 1.6, 8.0, "Belorgard Village"],
	"market_cross": [0.9, 0.9, 3.9, "Belorgard Village"],
	"cottage": [3.0, 2.6, 7.8, "Belorgard Village"],
	"farmstead": [3.4, 3.2, 7.5, "East Terraced Farmlands"],
	"watchtower": [2.2, 2.2, 8.5, "Watchtower Crag & Hollowbone Barrow"],
	"watermill": [2.6, 1.6, 8.5, "West River Bend & Watermill"],
	"market_stall": [1.75, 0.35, 2.9, "Belorgard Village"],
	"forge_yard": [0.7, 0.8, 5.5, "Belorgard Village"],
	"standing_stones_or_fairy_ring": [4.4, 4.4, 3.2, "Deepwood Glade & Standing Stones"],
	"barrow_arch": [4.0, 2.2, 6.5, "Watchtower Crag & Hollowbone Barrow"],
	"waygate": [2.7, 0.6, 3.4, "Belorgard Village"],
	"quarry_crane": [3.8, 3.8, 9.4, "Northern Pine Uplands & Quarry"],
	"village_well": [0.9, 0.9, 2.9, "Belorgard Village"],
	"market_fountain": [2.2, 2.2, 1.0, "Belorgard Village"],
	"tree_ring": [1.3, 1.3, 3.0, "Belorgard Village"],
	"notice_board": [1.2, 0.3, 2.7, "Belorgard Village"],
}
## Record names other tracks look up (AI homes, the P4 gates, the dungeon door).
const SITE_NAMES := {
	"tavern": "sunken_flagon_tavern", "smithy": "village_smithy", "granary": "tithe_granary",
	"farmstead_barn": "farmstead_barn", "watchtower": "ruined_watchtower", "watermill": "undershot_watermill",
	"standing_stones": "elder_standing_stones", "barrow_arch": "sunken_barrow_archway",
}
## The walkable tavern's obstacles for town navigation (local centre, half extents; m): back wall, the two halves of
## the front wall either side of the door, side walls, the hearth, the bar and its return, the stair.
const TAVERN_NAV: Array = [
	[Vector2(0.0, -4.375), Vector2(6.0, 0.25)], [Vector2(-3.4, 4.375), Vector2(2.6, 0.25)],
	[Vector2(3.4, 4.375), Vector2(2.6, 0.25)], [Vector2(-5.875, 0.0), Vector2(0.25, 4.5)],
	[Vector2(5.875, 0.0), Vector2(0.25, 4.5)], [Vector2(0.0, -3.9), Vector2(1.6, 0.35)],
	[Vector2(3.35, 0.125), Vector2(0.25, 2.1)], [Vector2(4.6, 2.0), Vector2(1.1, 0.25)],
	[Vector2(-5.3, 0.25), Vector2(0.5, 2.8)],
]
## Local position of the door (m, from the site's centre; +Z is the front).
const SITE_DOORS := {
	"tavern": Vector2(-0.45, 2.3), "tavern_hall": Vector2(0.0, 4.85), "smithy": Vector2(-1.05, 1.8), "granary": Vector2(-1.0, 1.6),
	"cottage": Vector2(0.0, 3.2), "farmstead": Vector2(0.0, 3.8), "watermill": Vector2(-2.05, 1.6),
	"barrow_arch": Vector2(0.0, 1.5),
}


## Fills doors, building_records, clearances, fire sources and the nav footprints from the site plan. Runs at the
## end of prepare(), before anything scatters flora, so trees keep off every lot.
func _register_site_records() -> void:
	nav_boxes.clear()
	for st: Dictionary in site_plan.sites:
		var type := String(st["type"])
		var pos: Vector2 = st["pos"]
		var rot := int(st["rot"])
		var id := String(st["id"])
		var half: Vector2 = st.get("half", Vector2.ZERO)
		if half != Vector2.ZERO:
			_register_clearance_rect(pos.x, pos.y, half.x + 1.0, half.y + 1.0)
		elif float(st["radius"]) > 0.0:
			_register_clearance_circle(pos.x, pos.y, float(st["radius"]) + 0.5)
		# B5: a building of the active theme's own carries its door, size and obstacles itself (ThemeTown).
		var door_v: Variant = st.get("door", SITE_DOORS.get(type))
		var rec_v: Variant = st.get("rec", SITE_RECORDS.get(type))
		if door_v is Vector2:
			var dw := pos + _SitePlanT.turn(rot, door_v as Vector2)
			doors.append({"name": String(SITE_NAMES.get(id, id)), "district": String((rec_v as Array)[3]),
				"pos": Vector3(dw.x, ground_y_at(dw.x, dw.y), dw.y)})
		if not (rec_v is Array):
			continue
		var rec: Array = rec_v
		var bh := Vector2(float(rec[0]), float(rec[1]))
		if (rot & 1) == 1:
			bh = Vector2(bh.y, bh.x)
		var gy := float(st["y"]) if st.has("y") else voxel_field.height_at(pos.x, pos.y)      # as VoxelOverworld stands it: the cell it was planned on
		var lo := _min_corner_y(pos.x, pos.y, bh.x, bh.y)
		if st.has("y"):
			lo = gy      # placed by height on pads made for it (the mill on its quay; the race under its wheel is not footing)
		var hi := maxf(_max_corner_y(pos.x, pos.y, bh.x, bh.y), gy)
		building_records.append({
			"name": String(SITE_NAMES.get(id, id)), "district": String(rec[3]), "pos": Vector3(pos.x, gy, pos.y),
			# Craft footings run 0.75 m (structures) or 0.5 m (props) below their origin.
			"footprint_min_y": gy - (0.75 if String(st["kind"]) == "structure" else 0.5),
			"terrain_min_y": lo, "terrain_max_y": hi, "size": Vector3(bh.x * 2.0, float(rec[2]), bh.y * 2.0),
			# Sites placed by height (the mill on its quay) are footed by design.
			"grounded": st.has("y") or gy - (0.75 if String(st["kind"]) == "structure" else 0.5) <= lo + 0.001,
		})
		if type == "tavern_hall":
			_register_tavern_entry(st, gy)
			# The Flagon is walked into: its walls, hearth, bar and stair are the obstacles, the door a gap.
			for wb: Array in TAVERN_NAV:
				var wc := pos + _SitePlanT.turn(rot, wb[0] as Vector2)
				var wh: Vector2 = wb[1]
				if (rot & 1) == 1:
					wh = Vector2(wh.y, wh.x)
				nav_boxes.append({"pos": Vector3(wc.x, gy + 1.5, wc.y), "size": Vector3(wh.x * 2.0, 3.0, wh.y * 2.0)})
		elif st.has("nav"):
			for nb: Array in st["nav"]:
				var nc := pos + _SitePlanT.turn(rot, Vector2(float(nb[0]), float(nb[1])))
				var nh := Vector2(float(nb[2]), float(nb[3])) if (rot & 1) == 0 else Vector2(float(nb[3]), float(nb[2]))
				nav_boxes.append({"pos": Vector3(nc.x, gy + 1.0, nc.y), "size": Vector3(nh.x * 2.0, 2.0, nh.y * 2.0)})
		elif type != "standing_stones_or_fairy_ring":
			nav_boxes.append({"pos": Vector3(pos.x, gy + float(rec[2]) * 0.5, pos.y), "size": Vector3(bh.x * 2.0, float(rec[2]), bh.y * 2.0)})
		match type:
			"forge_yard":
				var hw := pos + _SitePlanT.turn(rot, Vector2(2.9, -0.95))
				fire_sources.append(Vector3(hw.x, gy + 0.9, hw.y))
			"watchtower":
				var bf := Vector3(pos.x + 4.5, ground_y_at(pos.x + 4.5, pos.y - 6.0), pos.y - 6.0)
				campfires.append(bf)
				fire_sources.append(bf)
			"watermill":
				var cf := Vector3(pos.x - 3.0, ground_y_at(pos.x - 3.0, pos.y + 6.5), pos.y + 6.5)
				campfires.append(cf)
				fire_sources.append(cf)
			"barrow_arch":
				for sx: float in [-3.75, 3.75]:
					var bw := pos + _SitePlanT.turn(rot, Vector2(sx, 6.0))
					fire_sources.append(Vector3(bw.x, gy + 1.1, bw.y))
	# The bridge is a record too (its deck is craft collision; ground_y_at answers for it).
	_register_clearance_rect(BRIDGE_CENTER.x, BRIDGE_CENTER.y, BRIDGE_HALF_LEN + 3.0, BRIDGE_HALF_W + 3.0)
	building_records.append({
		"name": "three_arch_stone_bridge", "district": "West River Bend & Watermill",
		"pos": Vector3(BRIDGE_CENTER.x, BRIDGE_CROWN_Y, BRIDGE_CENTER.y), "footprint_min_y": -5.0,
		"terrain_min_y": -3.8, "terrain_max_y": BRIDGE_END_Y,
		"size": Vector3(BRIDGE_HALF_LEN * 2.0, 8.5, BRIDGE_HALF_W * 2.0), "grounded": true,
	})


## Local geometry of the walkable hall (VoxelCraft._tavern_hall; 1/16 m voxels from the site's centre, +Z out
## of the front door): the doorway is cut through the front wall at voxel z 68..71 (its plane mid-wall at 4.44 m),
## x -10..9 wide and 38 voxels tall over the plank floor; the ground walls' inner faces are at x +-5.75 m and
## z +-4.25 m; the joists start 3.25 m up and the loft floor is 3.75 m up.
const TAVERN_DOOR_Z := 4.4375
const TAVERN_DOOR_W := 1.25
const TAVERN_DOOR_H := 2.375
const TAVERN_ROOM_HALF := Vector3(5.75, 3.25, 4.25)
const TAVERN_LOFT_Y := 3.75
const TAVERN_FLOOR_T := 1.0 / 16.0           # the plank floor stands one voxel over the pad
const TAVERN_FIRE := Vector3(0.0, 0.4, -3.85)   # the logs on its hearth (_tavern_hall's flames)


## Fills `tavern_entry` from the hall's site (see the var's doc). `gy` is the ground height at its centre.
func _register_tavern_entry(st: Dictionary, gy: float) -> void:
	var pos: Vector2 = st["pos"]
	var rot := int(st["rot"])
	var od := _SitePlanT.turn(rot, Vector2(0.0, 1.0))
	var floor_y := gy + TAVERN_FLOOR_T
	var dw := pos + _SitePlanT.turn(rot, Vector2(0.0, TAVERN_DOOR_Z))
	var ow := pos + _SitePlanT.turn(rot, Vector2(0.0, TAVERN_DOOR_Z + 1.15))
	var iw := pos + _SitePlanT.turn(rot, Vector2(0.0, TAVERN_DOOR_Z - 1.05))
	var fw := pos + _SitePlanT.turn(rot, Vector2(TAVERN_FIRE.x, TAVERN_FIRE.z))
	var half := TAVERN_ROOM_HALF
	if (rot & 1) == 1:
		half = Vector3(half.z, half.y, half.x)
	var id := String(st["id"])
	tavern_entry = {
		"site_id": id, "name": String(SITE_NAMES.get(id, id)), "interior": "sunken_flagon",
		"door": Vector3(dw.x, floor_y, dw.y),
		"outside": Vector3(ow.x, ground_y_at(ow.x, ow.y), ow.y),
		"inside": Vector3(iw.x, floor_y, iw.y),
		"out_dir": Vector3(od.x, 0.0, od.y), "yaw_out": atan2(-od.x, -od.y),
		"door_width": TAVERN_DOOR_W, "door_height": TAVERN_DOOR_H,
		"fire": Vector3(fw.x, gy + TAVERN_FIRE.y, fw.y),        # for the ear (SoundFacts); what warms is another matter: fire_sources
		"floor_y": floor_y, "loft_y": gy + TAVERN_LOFT_Y,
		"room_center": Vector3(pos.x, floor_y, pos.y), "room_half": half, "top_y": gy + TAVERN_LOFT_Y + 3.0, "rot": rot,
	}


## The rooms of this landscape one can walk into, for RoomSight (their walls, and what can be looked through: the door
## stands open, the panes are solid).
func walled_rooms() -> Array:
	return [] if tavern_entry.is_empty() else [tavern_entry]


## True when `p` (a hero's feet) is inside the Flagon's taproom walls, either floor.
func in_tavern(p: Vector3) -> bool:
	if tavern_entry.is_empty():
		return false
	var c: Vector3 = tavern_entry["room_center"]
	var h: Vector3 = tavern_entry["room_half"]
	return absf(p.x - c.x) <= h.x and absf(p.z - c.z) <= h.z and p.y >= c.y - 0.3 and p.y <= float(tavern_entry["loft_y"]) + 3.0


## True when `p` (a hero's feet) stands in or just before the Flagon's doorway: within `reach` m of the door's
## plane on either side and within the opening's width. WS2's door interact and the transition trigger use it.
func at_tavern_door(p: Vector3, reach := 1.25) -> bool:
	if tavern_entry.is_empty():
		return false
	var d: Vector3 = tavern_entry["door"]
	var od: Vector3 = tavern_entry["out_dir"]
	var rel := Vector2(p.x - d.x, p.z - d.z)
	var along := rel.dot(Vector2(od.x, od.z))
	var across := absf(rel.dot(Vector2(-od.z, od.x)))
	return absf(along) <= reach and across <= float(tavern_entry["door_width"]) * 0.5 + 0.35 and absf(p.y - d.y) < 1.0


## A body with one box per building, on no physics layer: the AI track's TownNav reads its boxes to route people
## round the houses (the voxel craft's own collision is triangle soup, which it cannot read).
func build_nav_footprints(col_root: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "ArchitectureCollision"
	body.collision_layer = 0
	body.collision_mask = 0
	for nb: Dictionary in nav_boxes:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = nb["size"]
		cs.shape = box
		cs.position = nb["pos"]
		body.add_child(cs)
	col_root.add_child(body)
	return body


func _min_corner_y(cx: float, cz: float, hx: float, hz: float) -> float:
	return voxel_field.height_range(cx, cz, hx, hz).x


func _max_corner_y(cx: float, cz: float, hx: float, hz: float) -> float:
	return voxel_field.height_range(cx, cz, hx, hz).y

## Computes a deterministic SHA-256 digest of the sculpted valley landscape, landmarks & architecture.
func compute_digest(foliage_digest: String = "") -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(("seed=%d|biome=%s|min=%.3f|max=%.3f|bldgs=%d|" % [
		seed_val, String(biome_id), min_height, max_height, building_records.size(),
	]).to_utf8_buffer())
	# Sample 64 grid checkpoints across the entire 512 m x 512 m basin
	var hbuf := PackedInt32Array()
	hbuf.resize(64)
	var idx := 0
	for iz in range(16, GRID_VERTS, 32):
		for ix in range(16, GRID_VERTS, 32):
			if idx < 64:
				hbuf[idx] = int(round(height_grid[iz * GRID_VERTS + ix] * 1000.0))
				idx += 1
	hc.update(hbuf.to_byte_array())
	var lkeys := landmarks.keys()
	lkeys.sort()
	for lk: Variant in lkeys:
		var lv: Vector3 = landmarks[lk] as Vector3
		hc.update(("%s:%.2f,%.2f,%.2f|" % [String(lk), lv.x, lv.y, lv.z]).to_utf8_buffer())
	if foliage_digest != "":
		hc.update(("flora=" + foliage_digest).to_utf8_buffer())
	return hc.finish().hex_encode()
