class_name RegionDesign
extends ValleyLandscapeBuilder
## The design of the whole valley round Belorgard, read from the region plan (docs/slice/region/PLAN_FORMAT.md):
## heights, roads, the river and its water levels, woods and biomes as pure functions of world position.
## Any page (and any neighbour's border strip) samples the same functions, so pages never have to agree by hand.
## docs/slice/b1/PLAN_WORLD.md says what comes from the plan and what is added here.
##
##   inside Belorgard's square   Belorgard's own design, frozen (its field's 1 m design grid is the truth);
##   over the plan's skirt       a blend from Belorgard's border value to the region's own design;
##   to the plan's bounds        the plan's 20 m elevation lattice (smoothed), seeded detail under it, the river
##                               channel carved from the plan's river record, hamlet pads kept level;
##   past the bounds             the same ground climbing into foothills and mountains, with a pass where a
##                               highroad leaves and a gorge where the river does. The far ring samples it too.
##
## Every number is a double and every operation is + - * /, sqrt, floor or a comparison, in a fixed order:
## RegionDesignKernel (gdx/src/region) does the same arithmetic and must give the same bits (test_region_pages).

const RegionPlan := preload("res://world/region/region_plan.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")

const VERSION := 2                    # part of a page cache key, when pages are cached
const HALF_B := 256.0
const BK_M := 32.0                    # bucket size of road segments and river segments
const EDGE_MARGIN_M := 200.0          # open pages reach at least this far past the plan's bounds
const WALL_M := 72.0                  # the unseen wall stands this far past the bounds, in the first rise
const NO_WATER := -1000.0
const RIVER_REACH_M := 40.0           # river buckets answer this far from the bank
const CORNER_M := 260.0               # the climb past the bounds turns the valley's corners on this radius
const BLEND_MAX_M := 160.0            # the blend from Belorgard's border never runs further than this
const BANK_M := 3.0                   # the bank eases into the channel over this distance past the nominal edge
const FOOT_MAX_M := 300.0             # a shoulder of the mountains reaches at most this far in from the bounds
const FOOT_CELL_M := 40.0             # the lattice of `_foot`
const GAP_STEP_M := 16.0              # a pass's or gorge's table: an entry every 16 m along it,
const GAP_NT := 128                   # ... out past the far ring's corners
const COVER_NEAR_M := 36.0            # Belorgard's ground cover and woods run on outside its border at least this far,
const COVER_FAR_M := 150.0            # ... and this far at most (`node`)
const SCARP_M := 18.0                 # the last scarp before the unseen wall begins this far past the bounds (give or take 7 m),
const SCARP_W_M := 46.0               # ... and is this wide: it ends before the wall (WALL_M)
const BANK_FLOOR_M := 1.25            # ground within FLOOR_NEAR_M of the river lies at least this far over its surface
const FLOOR_NEAR_M := 150.0
const FLOOR_FAR_M := 240.0
const RIM_FROM_M := 300.0             # the far ring's closing rim begins this far past the open pages' edge,
const RIM_FULL_M := 640.0             # ... stands in full from here to the ring's end (768 m),
const RIM_Y := 230.0                  # ... and is this high at least (`sample_vista_height`),
const RIM_OVER_M := 12.0              # ... and at least this much over the highest ground inside the unseen wall (`rim_y`)
const HIGHROAD_GRADE := 0.145         # a highroad's bed between its points (see `_setup_roads`)
const REACH_DEPTH_M := 0.95           # water over the highest bed downstream, in Belorgard's own upper channel
const MIN_GRADE := 0.002              # the river above Belorgard falls at least this much (1 m in 500)
const LIFT_NEAR_M := 120.0            # the valley floor is lifted with the river this far from it in full,
const LIFT_FAR_M := 440.0             # ... and not at all from here on
const COUNTRY_REL := "world/region_country.json"
const NP := 9                         # numbers per biome in `bparam`
enum { P_FOREST, P_OAK, P_BIRCH, P_PINE, P_SPRUCE, P_ROCK, P_DRY, P_MOSS, P_ROUGH }
## What `node()` writes into its scratch array.
enum { O_EDGE, O_HW, O_S, O_WATER, O_FOREST, O_DRY, O_ROCK, O_MOSS, O_ROUGH, O_RISE, O_PAD, O_T, O_ROAD, O_BED, O_KIND, O_RHW, O_DIR, O_OAK, O_BIRCH, O_PINE, O_SPRUCE, O_COVER, O_N }

var bel: ValleyLandscapeBuilder
var plan := {}
var half := 1000.0                    # the plan's bounds: the playable valley is [-half, half]^2
var skirt := 64.0
var page_min := -2                    # open pages, on both axes
var page_max := 2
var ext := 1280.0                     # the open pages are [-ext, ext]^2
var depth := 2.25
var data := {}                        # everything below as one dictionary: what RegionDesignKernel.setup takes
var native: Object = null             # RegionDesignKernel, or null (GDScript)

# The plan's lattices.
var _el := PackedFloat32Array()
var _en := 0
var _ecell := 20.0
var _eorg := -1000.0
var _bio := PackedByteArray()
var _bn := 0
var _bcell := 20.0
var _borg := -1000.0
var _bk := 0
var bparam := PackedFloat64Array()
var biome_ids: Array = []
# Belorgard's own design heights on its 1 m nodes (513 x 513, float32): the frozen truth inside the square.
var _bel_h := PackedFloat32Array()
# River: points, half widths, surfaces; buckets as start/items.
var _rx := PackedFloat64Array()
var _rz := PackedFloat64Array()
var _rw := PackedFloat64Array()
var _rs := PackedFloat64Array()
var _s_mid := 0.0
var _s_in := 0.0
var _s_out := 0.0
var _up_base := 10.95
var _dn_base := -1.6
var _rb_start := PackedInt32Array()
var _rb_items := PackedInt32Array()
## Belorgard's own river above its falls, from its border to where its own water begins: stations every 0.5 m
## along its course with the level of the water the region runs down it (`_setup_bel_reach`). Empty when there is
## no such reach. {"x", "z", "level": PackedFloat64Array per station, "top": the level on the border, "rect": Rect2}
var bel_reach := {}
var _lift := PackedFloat32Array()     # how far the plan's elevation lattice is lifted with the river, per node (empty: not)
var _floor := PackedFloat32Array()    # the least height of the ground beside the river, on the elevation lattice (`_floor_ground`)
# Roads: segments; buckets.
var _sax := PackedFloat64Array()
var _saz := PackedFloat64Array()
var _sbx := PackedFloat64Array()
var _sbz := PackedFloat64Array()
var _shw := PackedFloat64Array()
var _sha := PackedFloat64Array()
var _shb := PackedFloat64Array()
var _skind := PackedByteArray()
var _sb_start := PackedInt32Array()
var _sb_items := PackedInt32Array()
var _bk0 := -1344.0
var _bkn := 84
# Hamlet pads [x, z, radius, ground y] and gaps in the mountain ring [px, pz, dx, dz, inner, outer, open]: the
# passes, the river's gorges and blind side valleys. A gap winds and changes width: `_gtab` holds, for each gap,
# GAP_NT entries of [offset of its middle to the side, inner width, outer width, strength] along its ray. `open` is 1
# for a pass or a gorge, which also open the scarp before the unseen wall, and 0 for a side valley, which does not.
var _pads := PackedFloat64Array()
var _gaps := PackedFloat64Array()
var _gtab := PackedFloat64Array()
# How far in from the bounds the mountains' foot stands (m), on a FOOT_CELL_M lattice over the bounds: seeded
# shoulders, held off the plan's roads, hamlets, sites and river (`_setup_foot`).
var _foot := PackedFloat32Array()
var _fn := 0
var _forg := 0.0
var hamlets: Array = []               # the plan's outlying hamlets (Dictionary each), for later lanes
var bridges: Array = []               # the plan's region bridges: {pos, dir, half_len, half_width, deck_y, water_y}
var road_ids: Array[String] = []      # region roads, in plan order (ids in road_splines)
var road_kinds := {}                  # id -> 1 highroad, 2 lane or trail
var setup_ms := 0
var _use_native := true
var setup_split := {}                 # ms of setup's parts: foot, river (its lift and Belorgard's reach in it), roads, sites
## The sites that stand outside Belorgard (RegionSites, docs/slice/b1/PADS.md) and the level pads under them, as
## world data: every page field takes its pads from here, so both sides of a border level the same cells.
var sites: Array = []
var site_pads := PackedFloat64Array()
## The outlying settlements (SettlementPlanner records, SETTLEMENTS.md), planned with the sites.
var settlement_recs: Array = []
## The dungeon sites' entrances (SettlementPlanner.plan_entrances): [{id, plan_site, poi, pos, rot, y, mouth, seed}].
var entrances: Array = []
## Set before setup when a journey has them: settlement id -> Chronicle facts; resolved settlement.* knobs.
var settlement_facts := {}
var settlement_knobs := {}


## A plan for `seed_v` from default inputs (no session), or from a journey's settlements and overrides.
static func make_plan(seed_v: int, settlements: Array = [], focus_id := 0, overrides: Dictionary = {}) -> Dictionary:
	return RegionPlanner.plan(RegionPlanInputs.build(seed_v, settlements, focus_id, overrides))


## `p_plan`: a region plan (PLAN_FORMAT.md); empty makes one from the seed and default inputs.
func setup(p_bel: ValleyLandscapeBuilder, p_seed: int, p_plan: Dictionary = {}, use_native := true) -> void:
	var t0 := Time.get_ticks_msec()
	bel = p_bel
	_use_native = use_native
	seed_val = p_seed
	biome_id = p_bel.biome_id
	plan = p_plan if not p_plan.is_empty() else make_plan(p_seed)
	assert(not plan.has("error"), "region plan: %s" % str(plan.get("error", "")))
	assert(int(plan["version"]) == RegionPlan.VERSION)
	half = float(plan["bounds"]["half_m"])
	skirt = float(plan["basin"]["skirt_m"])
	page_max = int(ceil((half + EDGE_MARGIN_M - HALF_B) / RegionGrid.PAGE_M))
	page_min = -page_max
	ext = float(page_max) * RegionGrid.PAGE_M + HALF_B
	_bk0 = -(ext + 64.0)
	_bkn = int(ceil((ext + 64.0) * 2.0 / BK_M))
	var e: Dictionary = plan["elevation"]
	_el = e["data"]
	_en = int(e["n"])
	_ecell = float(e["cell_m"])
	_eorg = float(e["origin"])
	var b: Dictionary = plan["biomes"]
	_bio = b["data"]
	_bn = int(b["n"])
	_bcell = float(b["cell_m"])
	_borg = float(b["origin"])
	biome_ids = b["ids"]
	_bk = biome_ids.size()
	_country_params()
	_bel_h = bel.voxel_field.d_h
	assert(_bel_h.size() == 513 * 513)
	_gap_rays = []
	_gtab = PackedFloat64Array()
	road_beds = {}
	var t1 := Time.get_ticks_usec()
	_setup_foot()
	setup_split["foot"] = (Time.get_ticks_usec() - t1) / 1000.0
	t1 = Time.get_ticks_usec()
	_setup_river()
	setup_split["river"] = (Time.get_ticks_usec() - t1) / 1000.0
	_setup_pads()
	t1 = Time.get_ticks_usec()
	_setup_roads()
	setup_split["roads"] = (Time.get_ticks_usec() - t1) / 1000.0
	data = _kernel_data()
	native = null
	if use_native and RegionPageField.kernel_ok():
		native = ClassDB.instantiate(&"RegionDesignKernel")
		native.call(&"setup", data)
	# The sites and their pads, from the plan and the seed (RegionSites.plan): before any page or strip is built.
	t1 = Time.get_ticks_usec()
	RegionSites.plan(self)
	setup_split["sites"] = (Time.get_ticks_usec() - t1) / 1000.0
	t1 = Time.get_ticks_usec()
	_setup_rim()
	setup_split["rim"] = (Time.get_ticks_usec() - t1) / 1000.0
	setup_ms = Time.get_ticks_msec() - t0


## Everything the kernel takes, as it stands (RegionDesignKernel.setup).
func _kernel_data() -> Dictionary:
	return {"seed": seed_val, "half": half, "skirt": skirt, "depth": depth,
		"el": _el, "en": _en, "ecell": _ecell, "eorg": _eorg,
		"bio": _bio, "bn": _bn, "bcell": _bcell, "borg": _borg, "bk": _bk, "bparam": bparam, "bel_h": _bel_h,
		"rx": _rx, "rz": _rz, "rw": _rw, "rs": _rs, "s_mid": _s_mid, "s_in": _s_in, "s_out": _s_out,
		"up_base": _up_base, "dn_base": _dn_base, "rb_start": _rb_start, "rb_items": _rb_items,
		"sax": _sax, "saz": _saz, "sbx": _sbx, "sbz": _sbz, "shw": _shw, "sha": _sha, "shb": _shb, "skind": _skind,
		"sb_start": _sb_start, "sb_items": _sb_items, "bk0": _bk0, "bkn": _bkn, "pads": _pads, "gaps": _gaps,
		"gtab": _gtab, "gnt": GAP_NT, "gstep": GAP_STEP_M, "foot": _foot, "fn": _fn, "forg": _forg, "fcell": FOOT_CELL_M, "foot_max": FOOT_MAX_M, "floor": _floor}


## The open pages: every page the plan's bounds touch (and one more ring when the bounds end near a page border),
## without Belorgard's own.
func open_pages() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for pz in range(page_min, page_max + 1):
		for px in range(page_min, page_max + 1):
			if px != 0 or pz != 0:
				out.append(Vector2i(px, pz))
	return out


## The ground a player may stand on: the plan's bounds and the first rise behind them, up to the unseen wall.
func playable() -> Rect2:
	var h := half + WALL_M
	return Rect2(-h, -h, h * 2.0, h * 2.0)


## The union of the open pages.
func extent() -> Rect2:
	return Rect2(-ext, -ext, ext * 2.0, ext * 2.0)


# ------------------------------------------------------------------ setup

## Per biome: forest, the mix of trees, rock, dryness, moss, roughness. From data/world/region_country.json where
## the biome is listed, otherwise derived from its registry file.
func _country_params() -> void:
	bparam.resize(_bk * NP)
	var table: Dictionary = {}
	var raw: Variant = DataRoot.load_json(COUNTRY_REL)
	if raw is Dictionary:
		table = (raw as Dictionary).get("biomes", {})
	for k in _bk:
		var id := String(biome_ids[k])
		var p := {}
		if table.has(id):
			p = table[id]
		else:
			p = _derive_country(id)
		var keys := ["forest", "oak", "birch", "pine", "spruce", "rock", "dry", "moss", "rough"]
		for q in NP:
			bparam[k * NP + q] = float(p.get(keys[q], 0.0))


static func _derive_country(id: String) -> Dictionary:
	var raw: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join(id + ".json"))
	if not (raw is Dictionary):
		return {"forest": 0.3, "oak": 1.0, "rock": 0.15, "rough": 0.7}
	var d: Dictionary = raw
	var oak := 0.0
	var birch := 0.0
	var pine := 0.0
	var boulder := 0.0
	var fern := 0.0
	for f: Variant in d.get("flora", []):
		var op := String((f as Dictionary).get("op", ""))
		var n := float((f as Dictionary).get("density_per_ha", 0.0))
		match op:
			"oak": oak += n
			"birch": birch += n
			"pine": pine += n
			"boulder": boulder += n
			"fern": fern += n
			"dead": pine += n * 0.5
			_:
				if op.begins_with("planned:") and not (op.contains("reeds") or op.contains("hang") or op.contains("grass") or op.contains("crystal") or op.contains("spike") or op.contains("cart") or op.contains("spear") or op.contains("thicket")):
					oak += n * 0.5
	var terrain: Dictionary = d.get("terrain", {})
	var rain: Array = (d.get("placement", {}) as Dictionary).get("rainfall", [0.5, 0.7])
	var rain_mid := (float(rain[0]) + float(rain[1])) * 0.5
	var trees := oak + birch + pine
	var cold := String(d.get("family", "")) == "cold"
	var tot := maxf(trees, 0.001)
	return {"forest": clampf(0.05 + trees / 52.0 + fern / 1500.0, 0.0, 0.92),
		"oak": oak / tot, "birch": birch / tot, "pine": 0.0 if cold else pine / tot, "spruce": pine / tot if cold else 0.0,
		"rock": clampf(0.06 + boulder / 14.0 + float(terrain.get("ridge", 0.0)) * 0.5, 0.0, 0.85),
		"dry": clampf((0.62 - rain_mid) * 3.0, -1.0, 1.0), "moss": clampf((rain_mid - 0.6) * 2.5, 0.0, 1.0),
		"rough": clampf(float(terrain.get("roughness", 0.4)) * 2.0 - 0.2 + float(terrain.get("ridge", 0.0)) * 0.6, 0.3, 1.5)}


func _setup_pads() -> void:
	_pads = PackedFloat64Array()
	hamlets = []
	for h: Dictionary in plan["hamlets"]:
		if bool(h["hub"]):
			continue
		var p: Vector2 = h["pos"]
		# Where the valley floor was lifted with the river (`_lift_ground`) the pad rises with the ground under it.
		var up := roundf(_lattice(_lift, _en, _eorg, _ecell, float(p.x), float(p.y)) * 4.0) * 0.25 if not _lift.is_empty() else 0.0
		if up > 0.0:
			h = h.duplicate()
			h["ground_y"] = float(h["ground_y"]) + up
		hamlets.append(h)
		_pads.append_array(PackedFloat64Array([p.x, p.y, float(h["radius_m"]), float(h["ground_y"])]))


func _bucket(v: float) -> int:
	return clampi(int(floor((v - _bk0) / BK_M)), 0, _bkn - 1)


## start/items arrays of a bucket grid from [segment, min x, min z, max x, max z] boxes.
func _csr(boxes: Array) -> Array:
	var counts := PackedInt32Array()
	counts.resize(_bkn * _bkn + 1)
	for bx: Array in boxes:
		for bz in range(_bucket(bx[2]), _bucket(bx[4]) + 1):
			for bi in range(_bucket(bx[1]), _bucket(bx[3]) + 1):
				counts[bz * _bkn + bi + 1] += 1
	for k in range(1, counts.size()):
		counts[k] += counts[k - 1]
	var items := PackedInt32Array()
	items.resize(counts[counts.size() - 1])
	var fill := counts.duplicate()
	for bx: Array in boxes:
		for bz in range(_bucket(bx[2]), _bucket(bx[4]) + 1):
			for bi in range(_bucket(bx[1]), _bucket(bx[3]) + 1):
				var key := bz * _bkn + bi
				items[fill[key]] = int(bx[0])
				fill[key] += 1
	return [counts, items]


## The plan's river, with Belorgard's own widths on Belorgard's own points, carried on past the bounds: up into a
## gorge in the north and down through one in the south.
func _setup_river() -> void:
	var r: Dictionary = plan["river"]
	depth = float(r["depth_m"])
	var pts: PackedVector2Array = r["points"]
	var hw: PackedFloat32Array = r["half_width"]
	var sy: PackedFloat32Array = r["surface_y"]
	var br: Array = r["basin_range"]
	var first := int(br[0])
	var last := int(br[1])
	var n := pts.size()
	_s_in = float(sy[first])
	_s_out = float(sy[last])
	_s_mid = (_s_in + _s_out) * 0.5
	_up_base = VoxelOverworld.UPPER_WATER_Y
	_dn_base = ValleyLandscapeBuilder.WATER_LEVEL
	# Belorgard's own bed at its border may stand over the level the plan gives the river there (its rim lifts the
	# channel into a chute just inside the border). Water only falls: the river above then comes in at the level that
	# covers that bed, falls at MIN_GRADE at least, and the valley floor beside it is lifted with it.
	var s2: Array[float] = []
	for i in n:
		s2.append(float(sy[i]))
	_lift = PackedFloat32Array()
	var tq := Time.get_ticks_usec()
	_setup_bel_reach()
	setup_split["river_reach"] = (Time.get_ticks_usec() - tq) / 1000.0
	tq = Time.get_ticks_usec()
	if not bel_reach.is_empty() and float(bel_reach["top"]) > _up_base + 0.3 and first > 0:
		var top := float(bel_reach["top"])
		for i in range(first, last + 1):
			if s2[i] >= _s_mid:
				s2[i] = top
		for i in range(first - 1, -1, -1):
			s2[i] = maxf(s2[i], s2[i + 1] + MIN_GRADE * float(pts[i].distance_to(pts[i + 1])))
		_lift_ground(pts, sy, s2, first)
		_up_base = top
		_s_in = top
	setup_split["river_lift"] = (Time.get_ticks_usec() - tq) / 1000.0
	tq = Time.get_ticks_usec()
	_floor_ground(pts, s2, first, last)
	setup_split["river_floor"] = (Time.get_ticks_usec() - tq) / 1000.0
	var xs: Array[float] = []
	var zs: Array[float] = []
	var ws: Array[float] = []
	var ss: Array[float] = []
	for i in n:
		xs.append(float(pts[i].x))
		zs.append(float(pts[i].y))
		var w := float(hw[i])
		if i >= first and i <= last and i - first < bel.river_widths.size():
			w = float(bel.river_widths[i - first])
		ws.append(w)
		ss.append(s2[i])
	# Past the bounds: straight on, 16 m a point, at the grade of the last stretch inside.
	var reach := ext - half + 96.0
	var steps := int(ceil(reach / 16.0))
	for end in 2:
		var a := 0 if end == 0 else n - 1
		var b := 1 if end == 0 else n - 2
		var dx := float(pts[a].x) - float(pts[b].x)
		var dz := float(pts[a].y) - float(pts[b].y)
		var l := sqrt(dx * dx + dz * dz)
		var grade := clampf(absf(s2[a] - s2[b]) / maxf(l, 0.001), 0.002, 0.02)
		dx /= maxf(l, 0.001)
		dz /= maxf(l, 0.001)
		var out_z := -1.0 if end == 0 else 1.0
		if dz * out_z < 0.6:
			dx = 0.0
			dz = out_z
		# The gorge the river runs in: [point on the bounds, direction out, inner, outer, strength]. It winds, and
		# the river with it.
		var gi := _add_gap(float(pts[a].x), float(pts[a].y), dx, dz, 22.0, 150.0, 0.94, 70.0, -1.0)
		var w_end := float(hw[a])
		for k in range(1, steps + 1):
			var d := float(k) * 16.0
			var off := _gap_off(gi, d)
			var px := float(pts[a].x) + dx * d + dz * off
			var pz := float(pts[a].y) + dz * d - dx * off
			if end == 0:
				xs.push_front(px)
				zs.push_front(pz)
				ws.push_front(w_end)
				ss.push_front(s2[a] + grade * d)
			else:
				xs.append(px)
				zs.append(pz)
				ws.append(w_end)
				ss.append(s2[a] - grade * d)
	_rx = PackedFloat64Array(xs)
	_rz = PackedFloat64Array(zs)
	_rw = PackedFloat64Array(ws)
	_rs = PackedFloat64Array(ss)
	var boxes: Array = []
	for i in _rx.size() - 1:
		var pad := maxf(_rw[i], _rw[i + 1]) + RIVER_REACH_M + 2.0
		boxes.append([i, minf(_rx[i], _rx[i + 1]) - pad, minf(_rz[i], _rz[i + 1]) - pad, maxf(_rx[i], _rx[i + 1]) + pad, maxf(_rz[i], _rz[i + 1]) + pad])
	var c := _csr(boxes)
	_rb_start = c[0]
	_rb_items = c[1]
	# For callers of the builder's own tables.
	river_spline = PackedVector2Array()
	river_widths = PackedFloat32Array()
	for i in _rx.size():
		river_spline.append(Vector2(_rx[i], _rz[i]))
		river_widths.append(_rw[i])


## Belorgard's own river above its falls. Its channel there is a dry bed in Belorgard's frozen cells (its own water
## begins at the lip), and just inside the border the rim lifts that bed into a chute. The region runs water down it:
## at each station the level that covers the highest bed from there to the lip by REACH_DEPTH_M, so the water only
## falls. Reads Belorgard's cells, changes none.
func _setup_bel_reach() -> void:
	bel_reach = {}
	var f: VoxelTerrainField = bel.voxel_field
	var sp := bel.river_spline
	var sx := PackedFloat64Array()
	var sz := PackedFloat64Array()
	var bed := PackedInt32Array()
	var carry := 0.0
	var done := false
	for i in sp.size() - 1:
		var a := sp[i]
		var b := sp[i + 1]
		var l := a.distance_to(b)
		if l < 0.001:
			continue
		var dir := (b - a) / l
		var t := carry
		while t < l:
			var p := a + dir * t
			t += 0.5
			if maxf(absf(p.x), absf(p.y)) >= HALF_B:
				continue
			# The highest cell within 1.5 m of the middle: the water covers the middle of the channel.
			var hi := -(1 << 30)
			var lo := 1 << 30
			for q in range(-3, 4):
				var c := p + Vector2(-dir.y, dir.x) * (float(q) * 0.5)
				var ch := f.cell_h(int(floor((c.x - f.x0) * 4.0)), int(floor((c.y - f.z0) * 4.0)))
				hi = maxi(hi, ch)
				lo = mini(lo, ch)
			if float(lo) * 0.25 < _up_base - 0.1 or p.y >= ValleyLandscapeBuilder.FALLS_LIP_Z:
				done = true                 # Belorgard's own water from here on
				break
			sx.append(p.x)
			sz.append(p.y)
			bed.append(hi)
		if done:
			break
		carry = t - l
	if sx.size() < 4:
		return
	var level := PackedFloat64Array()
	level.resize(sx.size())
	var run := -(1 << 30)
	for k in range(sx.size() - 1, -1, -1):
		run = maxi(run, bed[k])
		level[k] = float(run) * 0.25 + REACH_DEPTH_M
	var r := Rect2(sx[0], sz[0], 0.0, 0.0)
	for k in sx.size():
		r = r.expand(Vector2(sx[k], sz[k]))
	bel_reach = {"x": sx, "z": sz, "level": level, "top": level[0], "rect": r.grow(16.0).intersection(Rect2(-HALF_B, -HALF_B, HALF_B * 2.0, HALF_B * 2.0))}


## The level of the region's water in Belorgard's upper channel over a point inside Belorgard's square (the nearest
## station's), or NO_WATER away from that reach. Whether a cell is wet is the mesher's question (RegionWater.reach).
func bel_reach_level(x: float, z: float) -> float:
	if bel_reach.is_empty() or not (bel_reach["rect"] as Rect2).has_point(Vector2(x, z)):
		return NO_WATER
	var sx: PackedFloat64Array = bel_reach["x"]
	var sz: PackedFloat64Array = bel_reach["z"]
	# The nearest station: every eighth first (4 m apart, the course bends slowly), then the ones round the best.
	var n := sx.size()
	var best := INF
	var at := 0
	for k in range(0, n, 8):
		var d2 := (x - sx[k]) * (x - sx[k]) + (z - sz[k]) * (z - sz[k])
		if d2 < best:
			best = d2
			at = k
	for k in range(maxi(at - 8, 0), mini(at + 9, n)):
		var d2b := (x - sx[k]) * (x - sx[k]) + (z - sz[k]) * (z - sz[k])
		if d2b < best or (d2b == best and k < at):      # of two as near, the one upstream
			best = d2b
			at = k
	if best >= 144.0:
		return NO_WATER
	var last := sx.size() - 1
	if at == last and (x - sx[last]) * (sx[last] - sx[last - 1]) + (z - sz[last]) * (sz[last] - sz[last - 1]) > 0.125:
		return NO_WATER                    # past the reach's foot: Belorgard's own water
	return (bel_reach["level"] as PackedFloat64Array)[at]


## Lifts the plan's elevation lattice with the river above Belorgard: by what the river's surface was raised at the
## nearest point of its course, in full within LIFT_NEAR_M of it and not at all LIFT_FAR_M away, smoothed. `_el`
## becomes a copy; the plan is not touched.
func _lift_ground(pts: PackedVector2Array, sy: PackedFloat32Array, s2: Array[float], first: int) -> void:
	var n := _en
	var idx: Array[int] = []
	var ups := PackedFloat64Array()
	for i in range(0, first, 4):
		idx.append(i)
	idx.append(first)
	for i in idx:
		ups.append(s2[i] - float(sy[i]))
	var dist := PackedFloat32Array()
	dist.resize(n * n)
	dist.fill(LIFT_FAR_M)
	var lift := PackedFloat32Array()
	lift.resize(n * n)
	_course_field(pts, idx, ups, LIFT_FAR_M, dist, lift)
	for k in n * n:
		if float(lift[k]) > 0.0:
			lift[k] = float(lift[k]) * (1.0 - _ss(LIFT_NEAR_M, LIFT_FAR_M, float(dist[k])))
		else:
			lift[k] = 0.0
	# Smoothed twice, over the rows the lift reaches (two more each side; the rest is 0 and stays 0).
	var ja := n
	var jb := -1
	for j in n:
		for i in n:
			if float(lift[j * n + i]) > 0.0:
				ja = mini(ja, j)
				jb = j
				break
	for _pass in 2:
		var src := lift.duplicate()
		for j in range(maxi(ja - 2, 0), mini(jb + 3, n)):
			var j0 := maxi(j - 1, 0)
			var j1 := mini(j + 1, n - 1)
			for i in n:
				var i0 := maxi(i - 1, 0)
				var i1 := mini(i + 1, n - 1)
				lift[j * n + i] = (float(src[j0 * n + i0]) + float(src[j0 * n + i1]) + float(src[j1 * n + i0]) + float(src[j1 * n + i1])) * 0.0625 \
					+ (float(src[j0 * n + i]) + float(src[j1 * n + i]) + float(src[j * n + i0]) + float(src[j * n + i1])) * 0.125 + float(src[j * n + i]) * 0.25
	# Under a hamlet the lift is one number, a whole count of 0.25 m cells: the pad and the ground round it rise
	# together, so the pad keeps the fit the plan gave it.
	for h: Dictionary in plan["hamlets"]:
		if bool(h["hub"]):
			continue
		var c: Vector2 = h["pos"]
		var up := roundf(_lattice(lift, n, _eorg, _ecell, float(c.x), float(c.y)) * 4.0) * 0.25
		var r0 := float(h["radius_m"]) + 60.0
		for j in n:
			var dz := _eorg + float(j) * _ecell - float(c.y)
			if absf(dz) > r0 + 80.0:
				continue
			for i in n:
				var dx := _eorg + float(i) * _ecell - float(c.x)
				var dd := sqrt(dx * dx + dz * dz)
				if dd < r0 + 80.0:
					lift[j * n + i] = up + (float(lift[j * n + i]) - up) * _ss(r0, r0 + 80.0, dd)
	var el2 := _el.duplicate()
	for k in n * n:
		el2[k] = float(_el[k]) + float(lift[k])
	_el = el2
	_lift = lift


## For every node of the elevation lattice nearer than `reach` (and nearer than `dist` already says) to the course
## through river points `idx`: its distance into `dist` and `vals` (one per index) at the nearest place into `out`.
## A row of the lattice looks only at the stretches that pass within `reach` of it.
func _course_field(pts: PackedVector2Array, idx: Array[int], vals: PackedFloat64Array, reach: float, dist: PackedFloat32Array, out: PackedFloat32Array) -> void:
	var n := _en
	var m := idx.size() - 1
	for j in n:
		var z := _eorg + float(j) * _ecell
		var near := PackedInt32Array()
		var lo := INF
		var hi := -INF
		for q in m:
			var az := float(pts[idx[q]].y)
			var bz := float(pts[idx[q + 1]].y)
			if z >= minf(az, bz) - reach and z <= maxf(az, bz) + reach:
				near.append(q)
				lo = minf(lo, minf(float(pts[idx[q]].x), float(pts[idx[q + 1]].x)))
				hi = maxf(hi, maxf(float(pts[idx[q]].x), float(pts[idx[q + 1]].x)))
		if near.is_empty():
			continue
		var i0 := clampi(int(ceil((lo - reach - _eorg) / _ecell)), 0, n)
		var i1 := clampi(int(floor((hi + reach - _eorg) / _ecell)) + 1, 0, n)
		for i in range(i0, i1):
			var x := _eorg + float(i) * _ecell
			var best := float(dist[j * n + i])
			best *= best
			var val := 0.0
			var hit := false
			for q: int in near:
				var ax := float(pts[idx[q]].x)
				var az := float(pts[idx[q]].y)
				var abx := float(pts[idx[q + 1]].x) - ax
				var abz := float(pts[idx[q + 1]].y) - az
				var t := clampf(((x - ax) * abx + (z - az) * abz) / maxf(abx * abx + abz * abz, 0.000001), 0.0, 1.0)
				var dx := x - (ax + abx * t)
				var dz := z - (az + abz * t)
				var d2 := dx * dx + dz * dz
				if d2 < best:
					best = d2
					val = vals[q] + (vals[q + 1] - vals[q]) * t
					hit = true
			if hit:
				dist[j * n + i] = sqrt(best)
				out[j * n + i] = val


## The least height of the ground beside the river outside Belorgard: BANK_FLOOR_M over the river's surface at the
## nearest place of its course within FLOOR_NEAR_M of it, falling away at 1 in 4 from there and nothing FLOOR_FAR_M off.
## The plan's lattice has hollows under the river's level beside it; the design fills them to a low bank (no
## water is drawn outside the channel, so nothing floods either way). A lattice on the elevation's grid.
func _floor_ground(pts: PackedVector2Array, s2: Array[float], first: int, last: int) -> void:
	var n := _en
	var dist := PackedFloat32Array()
	dist.resize(n * n)
	dist.fill(FLOOR_FAR_M)
	var surf := PackedFloat32Array()
	surf.resize(n * n)
	for part in 2:
		var idx: Array[int] = []
		var vals := PackedFloat64Array()
		var a := 0 if part == 0 else last
		var b := first if part == 0 else pts.size() - 1
		for i in range(a, b, 4):
			idx.append(i)
		idx.append(b)
		for i in idx:
			vals.append(s2[i])
		if idx.size() >= 2:
			_course_field(pts, idx, vals, FLOOR_FAR_M, dist, surf)
	_floor = PackedFloat32Array()
	_floor.resize(n * n)
	for k in n * n:
		var dd := float(dist[k])
		_floor[k] = float(surf[k]) + BANK_FLOOR_M - maxf(dd - FLOOR_NEAR_M, 0.0) * 0.25 if dd < FLOOR_FAR_M else -200.0


var _gap_rays: Array = []


func _setup_gaps() -> void:
	_gaps = PackedFloat64Array()
	for g: Array in _gap_rays:
		for v: Variant in g:
			_gaps.append(float(v))


## A gap in the mountains from (px, pz) on the bounds out along (dx, dz): its ray, and its table. The middle wanders
## up to `wind` metres to either side (never turning more than 1 in 2 off the ray), the widths run from about half
## to one and a half times `inner` and `outer`, and a gap with a `length` closes at its head (a blind side valley).
## Seeded noise only: the same on every machine.
func _add_gap(px: float, pz: float, dx: float, dz: float, inner: float, outer: float, strength: float, wind: float, length: float) -> int:
	var gi := _gap_rays.size()
	_gap_rays.append([px, pz, dx, dz, inner, outer, 0.0 if length > 0.0 else 1.0])
	var prev := 0.0
	var row := float(gi) * 7.3
	for k in GAP_NT:
		var a := float(k) * GAP_STEP_M
		var m := (_vnoise(a * 0.0042 + 3.1, row + 0.5, seed_val + 421) - 0.5) * 2.0 * wind + (_vnoise(a * 0.011 - 1.7, row + 2.5, seed_val + 431) - 0.5) * 0.5 * wind
		m *= _ss(0.0, 220.0, a)
		m = clampf(m, prev - 0.5 * GAP_STEP_M, prev + 0.5 * GAP_STEP_M)
		prev = m
		var wf := 1.0 + (_vnoise(a * 0.0063 + 11.9, row - 4.5, seed_val + 433) * 1.1 - 0.45) * _ss(0.0, 120.0, a)
		var st := strength
		if length > 0.0:
			st *= 1.0 - _ss(length - 180.0, length, a)
		_gtab.append_array(PackedFloat64Array([m, inner * wf, outer * wf, st]))
	return gi


## How far to the side of its ray gap `gi`'s middle runs, `along` metres out (the table, as `_rise` reads it).
func _gap_off(gi: int, along: float) -> float:
	var u := clampf(along / GAP_STEP_M, 0.0, float(GAP_NT - 1))
	var i := int(floor(u))
	var i1 := mini(i + 1, GAP_NT - 1)
	var a := _gtab[(gi * GAP_NT + i) * 4]
	return a + (_gtab[(gi * GAP_NT + i1) * 4] - a) * (u - float(i))


## Distance outside the plan's bounds (negative inside): a square with corners rounded on CORNER_M.
func _out(x: float, z: float) -> float:
	var ux := absf(x) - (half - CORNER_M)
	var uz := absf(z) - (half - CORNER_M)
	var qx := maxf(ux, 0.0)
	var qz := maxf(uz, 0.0)
	return sqrt(qx * qx + qz * qz) + minf(maxf(ux, uz), 0.0) - CORNER_M


## Blind side valleys: up to three, seeded, each leaving the bounds well away from the passes, the gorges and one
## another, winding off between the mountains and closing some hundreds of metres out.
func _setup_side_valleys() -> void:
	var made := 0
	for c in 10:
		if made >= 3:
			break
		var side := int(floor(_hash2(c, 11, seed_val + 449) * 4.0)) % 4
		var k := (_hash2(c, 12, seed_val + 449) - 0.5) * 2.0 * (half - CORNER_M - 40.0)
		var dir := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)][side] as Vector2
		var base := dir * half + Vector2(absf(dir.y), absf(dir.x)) * k
		var clear := true
		for g: Array in _gap_rays:
			if base.distance_to(Vector2(float(g[0]), float(g[1]))) < 420.0:
				clear = false
		if not clear:
			continue
		# Slantwise by up to 1 in 2.
		var slant := (_hash2(c, 13, seed_val + 449) - 0.5)
		var d := Vector2(dir.x + absf(dir.y) * slant, dir.y + absf(dir.x) * slant)
		var l := sqrt(float(d.x) * float(d.x) + float(d.y) * float(d.y))
		var length := 380.0 + _hash2(c, 14, seed_val + 449) * 420.0
		_add_gap(float(base.x), float(base.y), float(d.x) / l, float(d.y) / l, 26.0 + _hash2(c, 15, seed_val + 449) * 24.0, 150.0 + _hash2(c, 16, seed_val + 449) * 90.0, 0.8, 110.0, length)
		made += 1


## Where the mountains' foot stands: a lattice of how far in from the bounds the climb begins. Seeded shoulders
## some 600 m across reach up to FOOT_MAX_M into the valley, but never onto what the plan put there: a shoulder
## stops short of every road, hamlet, site and the river.
func _setup_foot() -> void:
	_fn = int(ceil((half * 2.0 + FOOT_CELL_M * 2.0) / FOOT_CELL_M)) + 1
	_forg = -(half + FOOT_CELL_M)
	_foot = PackedFloat32Array()
	_foot.resize(_fn * _fn)
	# What the plan put near the bounds, as points some 50 m apart with a radius.
	var fx := PackedFloat64Array()
	var fz := PackedFloat64Array()
	var fr := PackedFloat64Array()
	var reach := FOOT_MAX_M + 100.0 + 260.0
	for rd: Dictionary in plan["roads"]:
		if bool(rd["basin"]):
			continue
		var src: PackedVector2Array = rd["points"]
		for q in src.size():
			if (q % 5 == 0 or q == src.size() - 1) and _out(float(src[q].x), float(src[q].y)) > -reach:
				fx.append(float(src[q].x))
				fz.append(float(src[q].y))
				fr.append(float(rd["half_width"]))
	var rp: PackedVector2Array = plan["river"]["points"]
	for q in rp.size():
		if (q % 5 == 0 or q == rp.size() - 1) and _out(float(rp[q].x), float(rp[q].y)) > -reach:
			fx.append(float(rp[q].x))
			fz.append(float(rp[q].y))
			fr.append(30.0)
	for key: String in ["hamlets", "sites"]:
		for h: Dictionary in plan.get(key, []):
			if h.get("pos") is Vector2 and _out(float((h["pos"] as Vector2).x), float((h["pos"] as Vector2).y)) > -reach:
				fx.append(float((h["pos"] as Vector2).x))
				fz.append(float((h["pos"] as Vector2).y))
				fr.append(float(h.get("radius_m", 20.0)) + 30.0)
	for j in _fn:
		var z := _forg + float(j) * FOOT_CELL_M
		for i in _fn:
			var x := _forg + float(i) * FOOT_CELL_M
			var inside := -_out(x, z)
			if inside > FOOT_MAX_M + 100.0:
				continue
			var want := FOOT_MAX_M * _ss(0.42, 0.7, _fb(x * 0.0016 + 17.1, z * 0.0016 - 9.4, 2, 379))
			if want <= 0.0:
				continue
			var cl := 9999.0
			for q in fx.size():
				var ddx := x - fx[q]
				var ddz := z - fz[q]
				var dd := sqrt(ddx * ddx + ddz * ddz) - fr[q]
				if dd < cl:
					cl = dd
			_foot[j * _fn + i] = clampf(minf(want, inside - 110.0 + 1.5 * maxf(cl - 60.0, 0.0)), 0.0, FOOT_MAX_M)
	var src2 := _foot.duplicate()
	var n := _fn
	for j in n:
		var j0 := maxi(j - 1, 0)
		var j1 := mini(j + 1, n - 1)
		for i in n:
			var i0 := maxi(i - 1, 0)
			var i1 := mini(i + 1, n - 1)
			_foot[j * n + i] = (float(src2[j0 * n + i0]) + float(src2[j0 * n + i1]) + float(src2[j1 * n + i0]) + float(src2[j1 * n + i1])) * 0.0625 \
				+ (float(src2[j0 * n + i]) + float(src2[j1 * n + i]) + float(src2[j * n + i0]) + float(src2[j * n + i1])) * 0.125 + float(src2[j * n + i]) * 0.25


## Region roads from the plan, Belorgard's own roads as Belorgard built them (their beds too), and each highroad
## that reaches the bounds carried on up its pass.
func _setup_roads() -> void:
	road_splines = bel.road_splines.duplicate()
	_road_segments = bel._road_segments.duplicate()
	_road_buckets = {}
	var ax: Array[float] = []
	var az: Array[float] = []
	var bx: Array[float] = []
	var bz: Array[float] = []
	var hw: Array[float] = []
	var ha: Array[float] = []
	var hb: Array[float] = []
	var kind := PackedByteArray()
	var bf: VoxelTerrainField = bel.voxel_field
	for si in bel._road_segments.size():
		var seg: Dictionary = bel._road_segments[si]
		ax.append(float((seg["a"] as Vector2).x))
		az.append(float((seg["a"] as Vector2).y))
		bx.append(float((seg["b"] as Vector2).x))
		bz.append(float((seg["b"] as Vector2).y))
		hw.append(float(seg["hw"]))
		ha.append(float(bf._seg_ha[si]))
		hb.append(float(bf._seg_hb[si]))
		kind.append(int(seg["kind"]))
	# Which kind is the highroad: the kind of a region road that starts on a basin gate.
	var gates := {}
	for ex: Dictionary in plan["basin"]["exits"]:
		if String(ex["kind"]) == "road":
			gates[String(ex["id"])] = ex["pos"]
	var trunk := "highroad"
	for rd: Dictionary in plan["roads"]:
		if not bool(rd["basin"]) and (gates.has(String(rd["from"])) or gates.has(String(rd["to"]))):
			trunk = String(rd["kind"])
			break
	bridges = []
	var bridge_by_road := {}
	for bg: Dictionary in plan["bridges"]:
		if bool(bg["basin"]):
			continue
		var rec := {"pos": bg["pos"], "dir": (bg["dir"] as Vector2).normalized(), "half_len": float(bg["length_m"]) * 0.5,
			"half_width": float(bg["half_width"]), "deck_y": float(bg["deck_y"]), "water_y": float(bg["water_y"]), "id": String(bg["id"])}
		if not _lift.is_empty():
			# A bridge over the lifted river keeps its clearance over the water.
			var bo := PackedFloat64Array()
			bo.resize(O_N)
			_river(float((bg["pos"] as Vector2).x), float((bg["pos"] as Vector2).y), bo)
			if bo[O_EDGE] < 12.0 and bo[O_S] >= _s_mid:
				var up := maxf(_level(bo[O_S]) - float(rec["water_y"]), 0.0)
				rec["deck_y"] = float(rec["deck_y"]) + up
				rec["water_y"] = float(rec["water_y"]) + up
		bridges.append(rec)
		if not bridge_by_road.has(String(bg["road"])):
			bridge_by_road[String(bg["road"])] = []
		(bridge_by_road[String(bg["road"])] as Array).append(rec)
	road_ids = []
	road_kinds = {}
	var edge_nodes := {}
	for nd: Dictionary in plan["nodes"]:
		if String(nd["id"]).begins_with("edge_"):
			edge_nodes[String(nd["id"])] = true
	for rd: Dictionary in plan["roads"]:
		if bool(rd["basin"]):
			continue
		var id := String(rd["id"])
		# The plan's points are some 10 m apart but a straight stretch can be two points 100 m apart: a bed height every
		# 6 m at most, so the road follows the ground instead of bridging or trenching it.
		var src: PackedVector2Array = rd["points"]
		var poly := PackedVector2Array()
		for q in src.size() - 1:
			var parts := maxi(int(ceil(src[q].distance_to(src[q + 1]) / 6.0)), 1)
			for u in parts:
				poly.append(src[q].lerp(src[q + 1], float(u) / float(parts)))
		poly.append(src[src.size() - 1])
		var k := 1 if String(rd["kind"]) == trunk else 2
		# A highroad that reaches the bounds runs on up its pass, to past the last open page.
		for end in 2:
			var nid := String(rd["to"]) if end == 0 else String(rd["from"])
			if not edge_nodes.has(nid):
				continue
			if end == 1:
				poly.reverse()
			var pe := poly[poly.size() - 1]
			var d := Vector2(pe - poly[poly.size() - 2])
			var dx := float(d.x)
			var dz := float(d.y)
			var l := sqrt(dx * dx + dz * dz)
			dx /= maxf(l, 0.001)
			dz /= maxf(l, 0.001)
			# Out of the valley, square to the side it leaves by when it comes at the bounds too slantwise.
			var nx := (1.0 if pe.x > 0.0 else -1.0) if absf(absf(pe.x) - half) < 1.0 else 0.0
			var nz := (1.0 if pe.y > 0.0 else -1.0) if absf(absf(pe.y) - half) < 1.0 and nx == 0.0 else 0.0
			if dx * nx + dz * nz < 0.7:
				dx = nx
				dz = nz
			# The pass winds, and the road with it.
			var gi := _add_gap(float(pe.x), float(pe.y), dx, dz, 16.0, 96.0, 0.86, 80.0, -1.0)
			for q in range(1, int(ceil((ext - half + 48.0) / 6.0)) + 1):
				var off := _gap_off(gi, float(q) * 6.0)
				poly.append(Vector2(float(pe.x) + dx * float(q) * 6.0 + dz * off, float(pe.y) + dz * float(q) * 6.0 - dx * off))
			if end == 1:
				poly.reverse()
		road_splines[id] = poly
		road_ids.append(id)
		road_kinds[id] = k
	_setup_side_valleys()
	_setup_gaps()
	# Bed heights: the ground under each point, never under water, level over a bridge, then eased along the road.
	var bed_kernel: Object = null
	if _use_native and RegionPageField.kernel_ok():
		bed_kernel = ClassDB.instantiate(&"RegionDesignKernel")
		bed_kernel.call(&"setup", _kernel_data())
	for id in road_ids:
		var poly: PackedVector2Array = road_splines[id]
		var k := int(road_kinds[id])
		var w := 0.0
		for rd: Dictionary in plan["roads"]:
			if String(rd["id"]) == id:
				w = float(rd["half_width"])
		var n := poly.size()
		var hs := PackedFloat64Array()
		hs.resize(n)
		var pin := PackedByteArray()
		pin.resize(n)
		var o := PackedFloat64Array()
		o.resize(O_N)
		for q in n:
			var p := poly[q]
			var px := float(p.x)
			var pz := float(p.y)
			var y := 0.0
			if bed_kernel != null:
				# The same numbers as `_height` (the parity the test holds), without the road tables it does not read.
				var hv: PackedFloat64Array = bed_kernel.call(&"height_values", px, pz)
				y = hv[0]
				o[O_EDGE] = hv[1]
				o[O_S] = hv[2]
				o[O_PAD] = hv[3]
			else:
				y = _height(px, pz, o)
			if o[O_EDGE] < 6.0:
				y = maxf(y, _level(o[O_S]) + 0.7)
			if o[O_PAD] >= 1.0:
				pin[q] = 1                  # across a hamlet's pad the bed is the pad
			for bg: Dictionary in bridge_by_road.get(id, []):
				var rel := Vector2(px, pz) - (bg["pos"] as Vector2)
				var bd: Vector2 = bg["dir"]
				if absf(rel.dot(bd)) <= float(bg["half_len"]) + 0.5 and absf(rel.cross(bd)) < 8.0:
					y = float(bg["deck_y"])
					pin[q] = 1
			hs[q] = y
		# A road that starts on a gate takes Belorgard's own bed height there.
		for end: int in [0, n - 1]:
			pin[end] = 1
			for si in bel._road_segments.size():
				var sb: Vector2 = bel._road_segments[si]["b"]
				if sb.distance_to(poly[end]) < 0.01:
					hs[end] = float(bf._seg_hb[si])
		for _pass in 10:
			var prev := hs.duplicate()
			for q in range(1, n - 1):
				if pin[q] == 0:
					hs[q] = prev[q - 1] * 0.25 + prev[q] * 0.5 + prev[q + 1] * 0.25
		# No stretch steeper than a cart can take (a highroad 1 in 6, a lane or trail 1 in 4): where the ground is
		# steeper the road cuts into it or is banked up, as roads are. A highroad's bed is held to HIGHROAD_GRADE, under
		# 1 in 6 by the cells' rounding: the bed is cut in 0.25 m cells, each end of a 10 m stretch may round 0.125 m
		# the wrong way, and 1.5 m in 10 is the steepest the cells can then show.
		var grade := HIGHROAD_GRADE if k == 1 else 0.25
		for _pass in 12:
			_hold_grade(poly, hs, pin, grade)
		for _pass in 2:
			var prev2 := hs.duplicate()
			for q in range(1, n - 1):
				if pin[q] == 0:
					hs[q] = prev2[q - 1] * 0.25 + prev2[q] * 0.5 + prev2[q + 1] * 0.25
		# The easing moves points that are not evenly spaced: hold the grade once more.
		for _pass in 4:
			_hold_grade(poly, hs, pin, grade)
		for q in n - 1:
			var a := poly[q]
			var b := poly[q + 1]
			_road_segments.append({"a": a, "b": b, "hw": w, "kind": k})
			ax.append(float(a.x))
			az.append(float(a.y))
			bx.append(float(b.x))
			bz.append(float(b.y))
			hw.append(w)
			ha.append(hs[q])
			hb.append(hs[q + 1])
			kind.append(k)
		road_beds[id] = hs
	_sax = PackedFloat64Array(ax)
	_saz = PackedFloat64Array(az)
	_sbx = PackedFloat64Array(bx)
	_sbz = PackedFloat64Array(bz)
	_shw = PackedFloat64Array(hw)
	_sha = PackedFloat64Array(ha)
	_shb = PackedFloat64Array(hb)
	_skind = kind
	var boxes: Array = []
	for i in _sax.size():
		var pad := _shw[i] + 14.0
		boxes.append([i, minf(_sax[i], _sbx[i]) - pad, minf(_saz[i], _sbz[i]) - pad, maxf(_sax[i], _sbx[i]) + pad, maxf(_saz[i], _sbz[i]) + pad])
	var c := _csr(boxes)
	_sb_start = c[0]
	_sb_items = c[1]


var road_beds := {}                   # region road id -> PackedFloat64Array of bed heights, one per point


## One pass up the road and one back: no point further above or below its neighbour than `grade` allows. Pinned
## points (a bridge, a pad, the road's ends) stay.
static func _hold_grade(poly: PackedVector2Array, hs: PackedFloat64Array, pin: PackedByteArray, grade: float) -> void:
	var n := poly.size()
	for q in range(1, n - 1):
		if pin[q] == 0:
			var reach := grade * float(poly[q].distance_to(poly[q - 1]))
			hs[q] = clampf(hs[q], hs[q - 1] - reach, hs[q - 1] + reach)
	for q in range(n - 2, 0, -1):
		if pin[q] == 0:
			var reach2 := grade * float(poly[q].distance_to(poly[q + 1]))
			hs[q] = clampf(hs[q], hs[q + 1] - reach2, hs[q + 1] + reach2)


# ------------------------------------------------------------------ pure pieces (mirrored in RegionDesignKernel)

static func _ss(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _fb(x: float, z: float, octaves: int, s_off: int) -> float:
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
	return val / norm


## The plan's elevation lattice through a quadratic B-spline (nine samples): smooth across lattice lines, so the
## 20 m grid never shows as creases. Clamped to the bounds.
func _elev(x: float, z: float) -> float:
	return _lattice(_el, _en, _eorg, _ecell, x, z)


## A square lattice (`n` nodes a side from `org`, `cell` metres apart) through the quadratic B-spline, clamped at
## its edges.
func _lattice(el: PackedFloat32Array, n: int, org: float, cell: float, x: float, z: float) -> float:
	var gx := clampf((x - org) / cell, 0.0, float(n - 1))
	var gz := clampf((z - org) / cell, 0.0, float(n - 1))
	var i := int(floor(gx + 0.5))
	var j := int(floor(gz + 0.5))
	var fx := gx - float(i)
	var fz := gz - float(j)
	var i0 := maxi(i - 1, 0)
	var i2 := mini(i + 1, n - 1)
	var j0 := maxi(j - 1, 0)
	var j2 := mini(j + 1, n - 1)
	var wx0 := 0.5 * (0.5 - fx) * (0.5 - fx)
	var wx1 := 0.75 - fx * fx
	var wx2 := 0.5 * (0.5 + fx) * (0.5 + fx)
	var wz0 := 0.5 * (0.5 - fz) * (0.5 - fz)
	var wz1 := 0.75 - fz * fz
	var wz2 := 0.5 * (0.5 + fz) * (0.5 + fz)
	var r0 := float(el[j0 * n + i0]) * wx0 + float(el[j0 * n + i]) * wx1 + float(el[j0 * n + i2]) * wx2
	var r1 := float(el[j * n + i0]) * wx0 + float(el[j * n + i]) * wx1 + float(el[j * n + i2]) * wx2
	var r2 := float(el[j2 * n + i0]) * wx0 + float(el[j2 * n + i]) * wx1 + float(el[j2 * n + i2]) * wx2
	return r0 * wz0 + r1 * wz1 + r2 * wz2


## Belorgard's design height: its field's 1 m nodes, bilinear, clamped to its square.
func _bel_height(x: float, z: float) -> float:
	var gx := clampf(x + HALF_B, 0.0, 512.0)
	var gz := clampf(z + HALF_B, 0.0, 512.0)
	var i := int(floor(gx))
	var j := int(floor(gz))
	var fx := gx - float(i)
	var fz := gz - float(j)
	var i1 := mini(i + 1, 512)
	var j1 := mini(j + 1, 512)
	var a := float(_bel_h[j * 513 + i])
	var b := float(_bel_h[j * 513 + i1])
	var c := float(_bel_h[j1 * 513 + i])
	var d := float(_bel_h[j1 * 513 + i1])
	var top := a + (b - a) * fx
	var bot := c + (d - c) * fx
	return top + (bot - top) * fz


## 0 at Belorgard's border, 1 where the region's own design holds alone (the plan's skirt).
func own_weight(x: float, z: float) -> float:
	var o := PackedFloat64Array()
	o.resize(O_N)
	_height(x, z, o)
	return o[O_T]


## The water level of the stretch of river whose surface the plan puts at `s`: the river comes down in 0.25 m
## steps from Belorgard's upper river and from its lower river, so every level is a pure function of the place.
func _level(s: float) -> float:
	if s >= _s_mid:
		return _up_base + 0.25 * floor((s - _s_in) * 4.0 + 0.5)
	return _dn_base + 0.25 * floor((s - _s_out) * 4.0 + 0.5)


## Nearest river bank: o[O_EDGE] (m, negative in the water, 999 far off), o[O_HW], o[O_S] (the plan's surface).
func _river(x: float, z: float, o: PackedFloat64Array) -> void:
	var key := _bucket(z) * _bkn + _bucket(x)
	var best := 999.0
	var bw := 9.0
	var bs := 0.0
	for q in range(_rb_start[key], _rb_start[key + 1]):
		var i := _rb_items[q]
		var ax := _rx[i]
		var az := _rz[i]
		var abx := _rx[i + 1] - ax
		var abz := _rz[i + 1] - az
		var t := clampf(((x - ax) * abx + (z - az) * abz) / maxf(abx * abx + abz * abz, 0.000001), 0.0, 1.0)
		var dx := x - (ax + abx * t)
		var dz := z - (az + abz * t)
		var w := _rw[i] + (_rw[i + 1] - _rw[i]) * t
		var edge := sqrt(dx * dx + dz * dz) - w
		if edge < best:
			best = edge
			bw = w
			bs = _rs[i] + (_rs[i + 1] - _rs[i]) * t
	o[O_EDGE] = best
	o[O_HW] = bw
	o[O_S] = bs


## Nearest road: o[O_ROAD] edge distance (99 none near), o[O_BED], o[O_KIND], o[O_RHW], o[O_DIR].
func _road(x: float, z: float, o: PackedFloat64Array) -> void:
	var key := _bucket(z) * _bkn + _bucket(x)
	var best := 99.0
	var bed := 0.0
	var kind := 0.0
	var hw := 3.0
	var along_z := 0.0
	for q in range(_sb_start[key], _sb_start[key + 1]):
		var i := _sb_items[q]
		var ax := _sax[i]
		var az := _saz[i]
		var abx := _sbx[i] - ax
		var abz := _sbz[i] - az
		var t := clampf(((x - ax) * abx + (z - az) * abz) / maxf(abx * abx + abz * abz, 0.000001), 0.0, 1.0)
		var dx := x - (ax + abx * t)
		var dz := z - (az + abz * t)
		var edge := sqrt(dx * dx + dz * dz) - _shw[i]
		if edge < best:
			best = edge
			bed = _sha[i] + (_shb[i] - _sha[i]) * t
			kind = float(_skind[i])
			hw = _shw[i]
			along_z = 1.0 if absf(abz) > absf(abx) else 0.0
	o[O_ROAD] = best
	o[O_BED] = bed
	o[O_KIND] = kind
	o[O_RHW] = hw
	o[O_DIR] = along_z


## What the biomes make of the place: o[O_FOREST] .. o[O_ROUGH] and the tree mix o[O_OAK] .. o[O_SPRUCE]. The plan's
## weights are read a little off the point (a slow wander), so biome borders do not follow the 20 m lattice.
func _country(x: float, z: float, o: PackedFloat64Array) -> void:
	# Past the bounds the plan has no samples (its edge value would streak straight outward): the wander widens with
	# the distance, so the foothills carry the valley's biomes on in broken patches.
	var amp := 36.0 + maxf(maxf(absf(x), absf(z)) - half, 0.0) * 0.9
	var wx := x + (_vnoise(x * 0.017 + 13.0, z * 0.017 - 31.0, seed_val + 641) - 0.5) * amp
	var wz := z + (_vnoise(x * 0.017 - 57.0, z * 0.017 + 19.0, seed_val + 643) - 0.5) * amp
	var n := _bn
	var k := _bk
	var gx := clampf((wx - _borg) / _bcell, 0.0, float(n - 1))
	var gz := clampf((wz - _borg) / _bcell, 0.0, float(n - 1))
	var i0 := mini(int(floor(gx)), n - 2)
	var j0 := mini(int(floor(gz)), n - 2)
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
	var acc0 := 0.0
	var acc1 := 0.0
	var acc2 := 0.0
	var acc3 := 0.0
	var acc4 := 0.0
	var acc5 := 0.0
	var acc6 := 0.0
	var acc7 := 0.0
	var acc8 := 0.0
	for b in k:
		var w := (float(_bio[o00 + b]) * w00 + float(_bio[o10 + b]) * w10 + float(_bio[o01 + b]) * w01 + float(_bio[o11 + b]) * w11) / 255.0
		var pb := b * NP
		acc0 += w * bparam[pb]
		acc1 += w * bparam[pb + 1]
		acc2 += w * bparam[pb + 2]
		acc3 += w * bparam[pb + 3]
		acc4 += w * bparam[pb + 4]
		acc5 += w * bparam[pb + 5]
		acc6 += w * bparam[pb + 6]
		acc7 += w * bparam[pb + 7]
		acc8 += w * bparam[pb + 8]
	o[O_FOREST] = acc0
	o[O_OAK] = acc1
	o[O_BIRCH] = acc2
	o[O_PINE] = acc3
	o[O_SPRUCE] = acc4
	o[O_ROCK] = acc5
	o[O_DRY] = acc6
	o[O_MOSS] = acc7
	o[O_ROUGH] = acc8


## How far the ground has climbed toward the mountains. The climb starts along a line that wanders some 50 m either
## side of the plan's bounds (a square with rounded corners) and, where `_foot` says so, as a shoulder up to
## FOOT_MAX_M inside them; first a foothill, then the alpine part, whose height (`crest`) and whose distance behind
## the foot (`bay`: an embayment holds it back) change with the direction. A pass where a highroad leaves, a gorge
## where the river does and a few blind side valleys stay low, each winding and changing width along its table.
func _rise(x: float, z: float) -> float:
	var ux := absf(x) - (half - CORNER_M)
	var uz := absf(z) - (half - CORNER_M)
	var qx := maxf(ux, 0.0)
	var qz := maxf(uz, 0.0)
	var out := sqrt(qx * qx + qz * qz) + minf(maxf(ux, uz), 0.0) - CORNER_M      # as `_out`
	if out <= -(FOOT_MAX_M + 100.0):
		return 0.0
	var foot := _lattice(_foot, _fn, _forg, FOOT_CELL_M, x, z)
	if out + foot <= -100.0:
		return 0.0
	var wander := (_fb(x * 0.0061 + 9.3, z * 0.0061 - 4.1, 2, 331) - 0.5) * 140.0
	var o2 := out + 30.0 + wander + foot
	if o2 <= 0.0 and out <= SCARP_M - 10.0:
		return 0.0
	var gap := 0.0
	var open := 0.0
	var gi := 0
	for g in range(0, _gaps.size(), 7):
		var tb := gi * GAP_NT
		gi += 1
		var rx := x - _gaps[g]
		var rz := z - _gaps[g + 1]
		var along := rx * _gaps[g + 2] + rz * _gaps[g + 3]
		if along <= -140.0:
			continue
		var u := clampf(along / GAP_STEP_M, 0.0, float(GAP_NT - 1))
		var i := int(floor(u))
		var f := u - float(i)
		var b0 := (tb + i) * 4
		var b1 := (tb + mini(i + 1, GAP_NT - 1)) * 4
		var off := _gtab[b0] + (_gtab[b1] - _gtab[b0]) * f
		var inner := _gtab[b0 + 1] + (_gtab[b1 + 1] - _gtab[b0 + 1]) * f
		var outer := _gtab[b0 + 2] + (_gtab[b1 + 2] - _gtab[b0 + 2]) * f
		var strength := _gtab[b0 + 3] + (_gtab[b1 + 3] - _gtab[b0 + 3]) * f
		var lat := absf(rx * _gaps[g + 3] - rz * _gaps[g + 2] - off)
		var wide := (1.0 - _ss(inner, outer, lat)) * _ss(-140.0, -60.0, along)
		var v := wide * strength
		if v > gap:
			gap = v
		if _gaps[g + 6] > 0.0 and wide > open:
			open = wide
	var n1 := _fb(x * 0.0045, z * 0.0045, 3, 73)
	var spur := _fb(x * 0.0064 - 2.7, z * 0.0064 + 6.9, 2, 347)
	var first := _ss(0.0, 96.0, o2) * (38.0 + n1 * 32.0 + (spur - 0.5) * 26.0)
	# Behind a shoulder the ground steps up once more where the foot would stand without it: a shoulder is a bench
	# before the mountain's own front, and the unseen wall stands on a slope there as everywhere.
	# It stands on the bounds or up to 150 m inside them (never past the middle of the shoulder), and is 28 to 54 m high.
	var bay := _fb(x * 0.0019 - 8.1, z * 0.0019 + 2.6, 2, 367)
	first += _ss(0.0, 96.0, o2 - foot + minf(150.0 * _ss(0.3, 0.7, bay), foot * 0.6)) * (28.0 + 26.0 * spur) * _ss(20.0, 120.0, foot)
	var r1 := 1.0 - absf(_fb(x * 0.0022 + 3.7, z * 0.0022 - 1.9, 4, 97) * 2.0 - 1.0)
	var r2 := 1.0 - absf(_fb(x * 0.0052 - 5.1, z * 0.0052 + 8.3, 3, 131) * 2.0 - 1.0)
	var ridged := r1 * sqrt(r1) * 150.0 + r2 * sqrt(r2) * 40.0
	var crest := _fb(x * 0.0009 + 5.3, z * 0.0009 - 7.7, 2, 359)
	var alpine := _ss(110.0, 720.0, o2 - 260.0 * _ss(0.52, 0.8, bay)) * (58.0 + ridged) * (0.45 + 1.25 * _ss(0.3, 0.72, crest))
	# The last scarp: all round, just inside the unseen wall, the ground climbs 22 to 28 m in SCARP_W_M, too steeply to
	# walk; only a pass or a gorge opens it. The wall never stands on ground that can be walked onto, but where a road
	# or the river leaves (test_region_pages walks to it).
	var sc0 := SCARP_M + wander * 0.1
	var scarp := _ss(sc0, sc0 + SCARP_W_M, out) * (22.0 + n1 * 6.0) * (1.0 - open)
	return (first + alpine) * (1.0 - gap) + scarp


## How far a pass or a gorge opens the last scarp at a point: 1 in its middle, 0 away from every one (the `open` of
## `_rise`, for tests and tools).
func pass_at(x: float, z: float) -> float:
	var open := 0.0
	var gi := 0
	for g in range(0, _gaps.size(), 7):
		var tb := gi * GAP_NT
		gi += 1
		if _gaps[g + 6] <= 0.0:
			continue
		var rx := x - _gaps[g]
		var rz := z - _gaps[g + 1]
		var along := rx * _gaps[g + 2] + rz * _gaps[g + 3]
		if along <= -140.0:
			continue
		var u := clampf(along / GAP_STEP_M, 0.0, float(GAP_NT - 1))
		var i := int(floor(u))
		var f := u - float(i)
		var b0 := (tb + i) * 4
		var b1 := (tb + mini(i + 1, GAP_NT - 1)) * 4
		var lat := absf(rx * _gaps[g + 3] - rz * _gaps[g + 2] - (_gtab[b0] + (_gtab[b1] - _gtab[b0]) * f))
		open = maxf(open, (1.0 - _ss(_gtab[b0 + 1] + (_gtab[b1 + 1] - _gtab[b0 + 1]) * f, _gtab[b0 + 2] + (_gtab[b1 + 2] - _gtab[b0 + 2]) * f, lat)) * _ss(-140.0, -60.0, along))
	return open


## The region's design height at a point outside Belorgard's square. Fills o[O_EDGE .. O_T] on the way.
func _height(x: float, z: float, o: PackedFloat64Array) -> float:
	_river(x, z, o)
	_country(x, z, o)
	var edge := o[O_EDGE]
	var h := _elev(x, z)
	# The blend from Belorgard's border value: over the plan's skirt, or wider where Belorgard's border stands far
	# above or below the plan's ground, so that the join is never steeper than about 1 in 7 (the plan's own skirt
	# would make a 20 m bank of Belorgard's west hills).
	var t := 1.0
	var bh := 0.0
	var bdx := maxf(absf(x) - HALF_B, 0.0)
	var bdz := maxf(absf(z) - HALF_B, 0.0)
	var bd := sqrt(bdx * bdx + bdz * bdz)              # distance outside Belorgard's square (round at its corners)
	if bd < BLEND_MAX_M:
		bh = _bel_height(x, z)
		t = _ss(0.0, clampf(absf(bh - h) * 7.0, skirt, BLEND_MAX_M), bd)
	o[O_T] = t
	# Detail under the lattice: rolling ground some 140 m and 50 m across, and a ripple; calmer by the river.
	var meso := _fb(x * 0.0071 + 41.0, z * 0.0071 - 23.0, 3, 211) - 0.5
	var med := _fb(x * 0.019 + 7.4, z * 0.019 - 5.2, 3, 229) - 0.5
	var fine := _fb(x * 0.048 - 1.8, z * 0.048 + 9.1, 2, 253) - 0.5
	var det := o[O_ROUGH] * (meso * 6.0 + med * 2.4) + fine * 0.35
	if edge < RIVER_REACH_M:
		det *= 0.3 + 0.7 * _ss(4.0, RIVER_REACH_M, edge)
	# Hamlet pads stay level.
	var pad := 0.0
	var pad_y := 0.0
	for p in range(0, _pads.size(), 4):
		var px := x - _pads[p]
		var pz := z - _pads[p + 1]
		var r := _pads[p + 2]
		var d2 := px * px + pz * pz
		if d2 < (r + 26.0) * (r + 26.0):
			var w := 1.0 - _ss(r, r + 26.0, sqrt(d2))
			if w > pad:
				pad = w
				pad_y = _pads[p + 3]
	o[O_PAD] = pad
	h += det * (1.0 - pad)
	# The climb to the mountains past the bounds.
	var rise := _rise(x, z)
	o[O_RISE] = rise
	h += rise
	# Beside the river the ground never lies under its surface (`_floor_ground`); a hamlet's pad wins over it (the pad
	# is the plan's level; its skirt eases from the pad to the floor).
	var fl := -200.0
	if not _floor.is_empty():
		fl = _lattice(_floor, _en, _eorg, _ecell, x, z)
		if h < fl:
			h += (fl - h) * (1.0 - pad)
	# The river: banks never under its surface, then the channel.
	o[O_WATER] = NO_WATER
	if edge < RIVER_REACH_M:
		var s := o[O_S]
		var keep := s + 0.7 - maxf(edge - 10.0, 0.0) * 0.2
		if h < keep:
			h = keep
		if edge < 12.0:
			var level := _level(s)
			o[O_WATER] = level
			if edge < BANK_M:
				var bed := level - depth
				h = bed + (h - bed) * _ss(-o[O_HW] * 0.5, BANK_M, edge)
	if t < 1.0:
		# Over the skirt: from Belorgard's border value to the region's own. Along the river the region's channel
		# holds to within 14 m of the border (Belorgard's north rim stands over its own river: the stream ends at a
		# rock step at the rim's foot rather than in sixty metres of dry gully).
		var tr := t
		if edge < 18.0:
			tr = t + (_ss(0.0, 14.0, bd) - t) * (1.0 - _ss(BANK_M, 18.0, edge))
		h = bh + (h - bh) * tr
		# ... and outside the channel the floor beside the river holds over the skirt too, eased in from the border.
		if edge >= BANK_M:
			var fs := bh + (fl - bh) * t
			if h < fs:
				h = fs
	if pad > 0.0:
		h = h + (pad_y - h) * pad
	return h


## One design node, everything a page needs of it: returns the height, fills `o` (O_N numbers).
func node(x: float, z: float, o: PackedFloat64Array) -> float:
	var h := _height(x, z, o)
	_road(x, z, o)
	# Woods: the biomes' forest in broad stands with glades; none on a pad, thinning on the climb.
	var f := o[O_FOREST]
	var patch := _fb(x * 0.0085 - 3.0, z * 0.0085 + 17.0, 3, 307)
	var w := clampf(f + (patch - 0.5) * 1.6 * (4.0 * f * (1.0 - f) + 0.15), 0.0, 1.0)
	var bare := _ss(50.0, 170.0, o[O_RISE])
	w = w * (1.0 - bare) * (1.0 - o[O_PAD])
	var rock := clampf(o[O_ROCK] + bare * 0.5, 0.0, 1.0)
	# Outside Belorgard the ground cover eases from Belorgard's own (its woodland floor, plain turf) to the region's
	# over a distance that changes from place to place, COVER_NEAR_M to COVER_FAR_M: Belorgard's woods end in tongues
	# and bays out in the country, not along a line beside its border. o[O_COVER]: 0 on the border, 1 where the
	# region's own cover holds alone (the flora scatter eases by it too).
	var bdx := maxf(absf(x) - HALF_B, 0.0)
	var bdz := maxf(absf(z) - HALF_B, 0.0)
	var bd := sqrt(bdx * bdx + bdz * bdz)
	var tc := 1.0
	if bd < COVER_FAR_M:
		tc = _ss(0.0, COVER_NEAR_M + (COVER_FAR_M - COVER_NEAR_M) * _ss(0.3, 0.7, _fb(x * 0.011 + 31.0, z * 0.011 - 47.0, 2, 461)), bd)
		if tc < 1.0:
			var bf := _bel_floor(x, z)
			w = bf + (w - bf) * tc
			rock *= tc
			o[O_DRY] = o[O_DRY] * tc
			o[O_MOSS] = o[O_MOSS] * tc
	o[O_COVER] = tc
	o[O_FOREST] = w
	o[O_ROCK] = rock
	return h


## VoxelTerrainField._forest_floor: where Belorgard's ground is woodland floor (its woods are drawn by hand).
static func _bel_floor(x: float, z: float) -> float:
	var dw := _ss(58.0, 108.0, x) * _ss(74.0, 122.0, z)
	var n := _ss(-85.0, -140.0, z) * 0.85
	var w := _ss(-115.0, -165.0, x) * 0.8
	var m := dw if dw > n else n
	return m if m > w else w


## The plan for a journey: `opts.region_plan` when given, else planned from the session's Chronicle settlements and
## New Journey overrides, else (no session, or the planner refused) from the seed and default inputs.
static func plan_for(session: Object, settlement_id: int, seed_v: int, opts: Dictionary) -> Dictionary:
	if opts.get("region_plan") is Dictionary and not (opts["region_plan"] as Dictionary).is_empty():
		return opts["region_plan"]
	if session != null:
		var ch: Variant = session.get("chronicle")
		var gs: Variant = session.get("game_session")
		if ch is Object and (ch as Object).has_method(&"get_settlements"):
			var over: Dictionary = {}
			if gs is Object and (gs as Object).get("config_overrides") is Dictionary:
				over = (gs as Object).get("config_overrides")
			var p := make_plan(seed_v, (ch as Object).call(&"get_settlements"), settlement_id, over)
			if not p.has("error"):
				return p
			push_warning("region plan from the journey failed (%s); planning from the seed alone" % str(p["error"]))
	return make_plan(seed_v)


# ------------------------------------------------------------------ what the game asks

## The ground's height where no page field is built: the design's own, levelled by the sites' pads as the cell pass
## levels them (`pads_height`), so a body, an AI or a held arrival over a site reads the yard's level before its page
## is built (docs/slice/b1/PADS.md section 9).
func sample_height(x: float, z: float) -> float:
	var h := design_height(x, z)
	if _pad_box.has_point(Vector2(x, z)):
		return pads_height(x, z, h)
	return h


## The design's own height, without the sites' pads: what every page's design grid holds (the cell pass levels the
## pads itself), what the far ring draws and what the site search reads.
func design_height(x: float, z: float) -> float:
	if maxf(absf(x), absf(z)) <= HALF_B:
		return bel.sample_height(x, z)
	if native != null:
		return native.call(&"height_at", x, z)
	var o := PackedFloat64Array()
	o.resize(O_N)
	return _height(x, z, o)


## design_height at many points in one call (the kernel's `heights` when it is there: the same bits).
func design_heights(xs: PackedFloat64Array, zs: PackedFloat64Array) -> PackedFloat64Array:
	var inside := false
	for k in xs.size():
		if maxf(absf(xs[k]), absf(zs[k])) <= HALF_B:
			inside = true
			break
	if native != null and not inside:
		return native.call(&"heights", xs, zs)
	var out := PackedFloat64Array()
	out.resize(xs.size())
	for k in xs.size():
		out[k] = design_height(xs[k], zs[k])
	return out


## The far ring samples the same ground: it climbs from the bounds on, out to the horizon. (The design's own: a
## farmstead's yard is a few far-ring cells at most and is not drawn there.) Toward its end the ring's ground is held
## over a rim, RIM_Y and more: a gorge or a pass that ran out low to the ring's end left a slot through which a viewer
## on high ground looked down past the end of the world. The rim (`rim_y`, `_setup_rim`) is higher than any ground inside
## the unseen wall, so every sight line from ground a player can stand on ends on ground (region_shape_measure sky=1). Nothing changes within RIM_FROM_M of the
## open pages, so the ring still meets them without a step.
func sample_vista_height(x: float, z: float) -> float:
	var h := design_height(x, z)
	var d := maxf(absf(x), absf(z)) - ext
	if d > RIM_FROM_M:
		var rim := _ss(RIM_FROM_M, RIM_FULL_M, d) * (rim_y + 70.0 * _fb(x * 0.0031 + 1.7, z * 0.0031 - 6.2, 2, 383))
		if h < rim:
			h = rim
	return h


## The rim's least height (`rim_y`): RIM_Y, or RIM_OVER_M over the highest ground inside the unseen wall if that is
## more. A player who climbs (jumps and mantles up the 1 m terraces) stands on ground the wall walk calls too steep,
## up to some 300 m at the wall (seed 1); a rim at 230 m left him a band of the sky's green ground under the horizon
## (PLAN_WORLD.md section 5f). The highest ground is taken on a 16 m lattice over the playable square outside
## Belorgard and every 2 m along the wall's line, where the rise is highest; RIM_OVER_M holds the eye, the ring's 4 m
## rounding and what the lattice misses between its points.
var rim_y := RIM_Y
var top_y := 0.0                      # the highest ground found inside the wall (`_setup_rim`)


func _setup_rim() -> void:
	var lim := half + WALL_M
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var n := int(ceil(lim * 2.0 / 16.0))
	for j in n + 1:
		var z := minf(-lim + float(j) * 16.0, lim)
		for i in n + 1:
			var x := minf(-lim + float(i) * 16.0, lim)
			if maxf(absf(x), absf(z)) > HALF_B + 8.0:
				xs.append(x)
				zs.append(z)
	var m := int(ceil(lim * 2.0 / 2.0))
	for k in m + 1:
		var t := minf(-lim + float(k) * 2.0, lim)
		for xz: Vector2 in [Vector2(t, -lim), Vector2(t, lim), Vector2(-lim, t), Vector2(lim, t)]:
			xs.append(xz.x)
			zs.append(xz.y)
	top_y = 0.0
	var hs := design_heights(xs, zs)
	for h in hs:
		top_y = maxf(top_y, h)
	rim_y = maxf(RIM_Y, top_y + RIM_OVER_M)


## The far plane a camera needs so that the ground that closes its view is never cut off: the furthest the ring's rim
## lies from any place a player can stand (corner to corner). 4,231 m for the default valley.
func view_far_m() -> float:
	return sqrt(2.0) * (half + WALL_M + ext + RIM_FULL_M)


# ------------------------------------------------------------------ the sites' pads, off a built page

## Where any site pad can change the ground (the union of their reaches; empty with no sites). RegionSites.plan
## calls `index_site_pads` once it has filled `site_pads`.
var _pad_box := Rect2()


func index_site_pads() -> void:
	_pad_box = Rect2()
	for p in range(0, site_pads.size(), RegionPageField.PAD_N):
		var r := RegionSites.pad_reach(site_pads, p)
		var b := Rect2(site_pads[p] - r.x, site_pads[p + 1] - r.y, r.x * 2.0, r.y * 2.0)
		_pad_box = b if _pad_box.size == Vector2.ZERO else _pad_box.merge(b)


## The cell pass's pad rule (RegionPageField._cells_gd) for the cell under (x, z), over the design height `h`: the
## distance on the 0.5 m lattice from the cell's centre, a pad's own height inside it (in 0.25 m steps), eased back to
## `h` over its apron, later pads laid over earlier ones, and none on a road's bed. What it cannot copy is the field's
## road grading under an apron and its bump passes, which move an apron cell by centimetres; on a pad it is exact.
func pads_height(x: float, z: float, h: float) -> float:
	var hit := _pads_at(x, z)
	if hit.is_empty():
		return h
	var unit1 := false
	for k in range(0, hit.size(), 3):
		h = lerpf(site_pads[int(hit[k]) + 3], h, hit[k + 1])
		unit1 = unit1 or hit[k + 2] > 0.0
	return roundf(h * 4.0) * 0.25 if unit1 else h


## The material a site's pad gives the cell under (x, z) (VoxelTerrainField.Mat), -1 where no pad sets one: the cell
## pass's rule (a pad's material inside it, not within 0.4 m of a road's edge).
func pads_mat(x: float, z: float) -> int:
	if not _pad_box.has_point(Vector2(x, z)):
		return -1
	var hit := _pads_at(x, z)
	var mat := -1
	for k in range(0, hit.size(), 3):
		if hit[k + 2] > 1.0:
			mat = int(site_pads[int(hit[k]) + 4])         # a later pad's, -1 included, as the cell pass has it
	if mat < 0:
		return -1
	var o := PackedFloat64Array()
	o.resize(O_N)
	_road((floorf(x * 4.0) + 0.5) * 0.25, (floorf(z * 4.0) + 0.5) * 0.25, o)
	return mat if o[O_ROAD] > 0.4 else -1


## The pads that reach the cell under (x, z), in laying order, 3 numbers each: [index in site_pads, the apron's
## weight of the ground under it (0 on the pad, 1 past the apron), 0 in the apron / 1 on the pad / 2 on the pad where
## its material shows]. Empty on a road's bed or away from every pad.
func _pads_at(x: float, z: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	if not _pad_box.has_point(Vector2(x, z)):
		return out
	var cx := (floorf(x * 4.0) + 0.5) * 0.25          # the cell's centre (cells are 0.25 m from world 0)
	var cz := (floorf(z * 4.0) + 0.5) * 0.25
	var lx := (floorf(cx * 2.0) + 0.5) * 0.5           # ... on the pads' 0.5 m lattice
	var lz := (floorf(cz * 2.0) + 0.5) * 0.5
	var road_checked := false
	for p in range(0, site_pads.size(), RegionPageField.PAD_N):
		var pdx := lx - site_pads[p]
		var pdz := lz - site_pads[p + 1]
		var dd := 0.0
		var pr := site_pads[p + 2]
		if site_pads[p + 5] > 0.0:
			var ox := maxf(absf(pdx) - site_pads[p + 5], 0.0)
			var oz := maxf(absf(pdz) - site_pads[p + 6], 0.0)
			dd = sqrt(ox * ox + oz * oz)
			pr = 0.0
		else:
			dd = sqrt(pdx * pdx + pdz * pdz)
		var ap := site_pads[p + 7]
		if dd >= pr + ap:
			continue
		if not road_checked:
			# On a road's bed (the field's `on_road`: under 0.9 m from its edge, clear of the river) no pad applies.
			road_checked = true
			var o := PackedFloat64Array()
			o.resize(O_N)
			_road(cx, cz, o)
			if o[O_ROAD] < 0.9:
				_river(cx, cz, o)
				if o[O_EDGE] > 2.0:
					return PackedFloat64Array()
		var on := 0.0
		if dd <= pr:
			on = 2.0 if (dd <= pr - 0.5 or pr == 0.0) else 1.0
		out.append_array(PackedFloat64Array([float(p), _ss(pr, pr + ap, dd), on]))
	return out


## Water surface (m) of the river at a point, or NO_WATER away from it.
func water_at(x: float, z: float) -> float:
	var o := PackedFloat64Array()
	o.resize(O_N)
	_river(x, z, o)
	return _level(o[O_S]) if o[O_EDGE] < 12.0 else NO_WATER


func _query_river_info(x: float, z: float) -> Vector2:
	var o := PackedFloat64Array()
	o.resize(O_N)
	_river(x, z, o)
	return Vector2(o[O_EDGE], o[O_HW])


func _query_road_info(x: float, z: float) -> Vector2:
	var o := PackedFloat64Array()
	o.resize(O_N)
	_road(x, z, o)
	return Vector2(999.0 if o[O_ROAD] >= 99.0 else o[O_ROAD], o[O_KIND])


func road_bucket_key(x: float, z: float) -> int:
	return _bucket(z) * _bkn + _bucket(x)


## The highroad from a basin gate (a plan exit id such as "gate_east") out to where it leaves the valley and on up
## its pass: the region's highroads joined end to end, as one polyline that starts on the gate.
func highroad_from(gate_id: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	var node := gate_id
	var used := {}
	for _hop in 64:
		var found := false
		for rd: Dictionary in plan["roads"]:
			var id := String(rd["id"])
			if bool(rd["basin"]) or used.has(id) or int(road_kinds.get(id, 0)) != 1:
				continue
			if String(rd["from"]) != node and String(rd["to"]) != node:
				continue
			var poly: PackedVector2Array = (road_splines[id] as PackedVector2Array).duplicate()
			if String(rd["to"]) == node:
				poly.reverse()
				node = String(rd["from"])
			else:
				node = String(rd["to"])
			used[id] = true
			out.append_array(poly if out.is_empty() else poly.slice(1))
			found = true
			break
		if not found or node.begins_with("edge_"):
			break
	return out


## Deck height (m) of a region bridge over a point, or -INF.
func deck_y_at(x: float, z: float) -> float:
	for bg: Dictionary in bridges:
		var rel := Vector2(x, z) - (bg["pos"] as Vector2)
		var bd: Vector2 = bg["dir"]
		if absf(rel.dot(bd)) <= float(bg["half_len"]) and absf(rel.cross(bd)) <= float(bg["half_width"]):
			return float(bg["deck_y"])
	return -INF


## How wooded the country is, 0..1.
func woods(x: float, z: float) -> float:
	var o := PackedFloat64Array()
	o.resize(O_N)
	node(x, z, o)
	return o[O_FOREST]


## The biome query of the flora scatter (ValleyLandscapeBuilder.sample_biome's keys), driven by the plan's biomes.
func sample_biome(x: float, z: float) -> Dictionary:
	var o := PackedFloat64Array()
	o.resize(O_N)
	node(x, z, o)
	var t := o[O_COVER]
	var r_edge := o[O_EDGE]
	var rd := o[O_ROAD]
	var w := o[O_FOREST]
	var forest := lerpf(0.03, 0.92, w)
	var rock := o[O_ROCK]
	# The mix of trees, drawn per tree: stands gather by species over some 40 m, with strays.
	var mix := _vnoise(x * 0.024 + 8.0, z * 0.024 - 2.0, seed_val + 19) * 0.7 + _hash2(int(floor(x * 4.0)), int(floor(z * 4.0)), seed_val + 23) * 0.3
	var total := maxf(o[O_OAK] + o[O_BIRCH] + o[O_PINE] + o[O_SPRUCE], 0.0001)
	var pick := mix * total
	var sp := "oak"
	if pick < o[O_PINE]:
		sp = "pine"
	elif pick < o[O_PINE] + o[O_SPRUCE]:
		sp = "spruce"
	elif pick < o[O_PINE] + o[O_SPRUCE] + o[O_BIRCH]:
		sp = "birch"
	var dry := o[O_DRY]
	var grass := clampf(0.9 - 0.35 * w - 0.2 * maxf(dry, 0.0), 0.2, 0.95)
	var flower := clampf(0.5 - 0.3 * w - 0.25 * dry, 0.05, 0.9)
	var reed := 0.0
	if r_edge < 4.5:
		forest = 0.0
		reed = 0.92
	elif r_edge < 18.0 and o[O_RISE] < 20.0:
		forest = maxf(forest, 0.45)
		sp = "willow"
	if t < 1.0:
		var b := bel.sample_biome(clampf(x, -255.0, 255.0), clampf(z, -255.0, 255.0))
		forest = lerpf(float(b["forest_weight"]), forest, t)
		rock = lerpf(float(b["rock_weight"]), rock, t)
		if _hash2(int(floor(x * 4.0)), int(floor(z * 4.0)), seed_val + 29) > t:
			sp = String(b["tree_species"])
	# Open country gathers its few trees in copses; how many of those stand follows the woods (a moor has few).
	return {"forest_weight": forest, "rock_weight": rock, "tree_species": sp, "road_clear": rd > 1.8 and r_edge > 0.4,
		"copse": lerpf(1.0, clampf(w * 6.0, 0.04, 1.0), t), "building_clear": o[O_PAD] < 0.5, "grass_weight": grass, "flower_weight": flower, "reed_weight": reed}


## The dominant biome's id at a point (the plan's own sampling; the HUD and later lanes ask).
func biome_at(x: float, z: float) -> String:
	if maxf(absf(x), absf(z)) <= HALF_B:
		return String(plan["basin"]["biome"])
	return RegionPlan.dominant_biome_at(plan, x, z)
