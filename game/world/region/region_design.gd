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
const PlanShelf := preload("res://world/region/region_plan_shelf.gd")

const VERSION := 7                    # part of a page cache key, when pages are cached (4: mesa caps, shoulders; 7: broken sides of gaps)
const FIRST_KEPT := 6                  # the shape the country had when the first journeys were saved in it (a save without a number)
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
const FOOT_RUN := 1.0                 # how fast the line the mountains' climb runs along may come in, a metre of ground
const MIRE_RISE_M := 1.5              # the climb may come in over a mire's shore by this much, no more
const GAP_STEP_M := 16.0              # a pass's or gorge's table: an entry every 16 m along it,
const GAP_NT := 128                   # ... out past the far ring's corners
const COVER_NEAR_M := 36.0            # Belorgard's ground cover and woods run on outside its border at least this far,
const COVER_FAR_M := 150.0            # ... and this far at most (`node`)
const SCARP_M := 18.0                 # the last scarp before the unseen wall begins this far past the bounds (give or take 7 m),
const SCARP_W_M := 46.0               # ... and is this wide: it ends before the wall (WALL_M)
const BANK_FLOOR_M := 1.25            # ground within FLOOR_NEAR_M of the river lies at least this far over its surface
const FLOOR_NEAR_M := 150.0
const FLOOR_FAR_M := 240.0
const CRAG_ALONG0 := 90.0              # the sides of a pass, a gorge or a side valley are broken from here along it, and never inside the unseen wall,
const CRAG_ALONG1 := 220.0             # ... and in full from here:
const CRAG_M := 55.0                   # they go in and out by buttresses and gullies up to about this deep, never into the floor,
const BENCH_M := 27.0                  # ... and stand in uneven benches about this high (`_rise`; RegionDesignKernel::rise alike)
const RIM_FROM_M := 300.0             # the far ring's closing rim begins this far past the open pages' edge,
const RIM_FULL_M := 640.0             # ... stands in full from here to the ring's end (768 m),
const RIM_Y := 230.0                  # ... and is this high at least (`sample_vista_height`),
const RIM_PEAK_M := 110.0             # ... with peaks up to this much higher,
const RIM_OVER_M := 12.0              # ... and at least this much over the highest ground inside the unseen wall (`rim_y`)
const HIGHROAD_GRADE := 0.145         # a highroad's bed between its points (see `_setup_roads`)
const REACH_EVEN := 14                 # stations (0.5 m) to each side its drawn fall is evened over
const REACH_OFF_M := 0.15              # the drawn fall keeps so near the level the cells are asked for
const REACH_FOOT_M := 3.0              # and so long before its foot it comes to the level of Belorgard's own water (ground 4)
const REACH_JOIN_M := 8.0              # to each side of Belorgard's border the drawn fall sets in over this
const REACH_DEPTH_M := 0.95           # water over the highest bed downstream, in Belorgard's own upper channel
const MIN_GRADE := 0.002              # the river above Belorgard falls at least this much (1 m in 500)
const LIFT_NEAR_M := 120.0            # the valley floor is lifted with the river this far from it in full,
const LIFT_FAR_M := 440.0             # ... and not at all from here on
const COUNTRY_REL := "world/region_country.json"
const LANDFORMS_REL := "lands/landforms.json"   # under the active theme (ThemeData)
const NC := 9                         # country numbers per biome at the head of its `bparam` block
const NL := 14                        # landform kinds; each biome has [amplitude, scale] per kind after its country
const NP := NC + NL * 2               # numbers per biome in `bparam`
enum { P_FOREST, P_OAK, P_BIRCH, P_PINE, P_SPRUCE, P_ROCK, P_DRY, P_MOSS, P_ROUGH }
## Landform kinds, in the order of landforms.json "kinds".
enum { LF_MESA, LF_CANYON, LF_DUNE, LF_CRAG, LF_TOR, LF_HOLLOW, LF_HUMMOCK, LF_POOL, LF_CONE, LF_LAVA, LF_TERRACE, LF_CLIFF, LF_BENCH, LF_MIRE }
const LF_NAMES: Array[String] = ["mesa", "canyon", "dune", "crag", "tor", "hollow", "hummock", "pool", "cone", "lava", "terrace", "cliff", "bench", "mire"]
## The landforms' global numbers (`_lfk`), from landforms.json.
const TOR_DOME := 1.62                   # metres up for a metre in, where a stack's noise climbs fastest (LF_TOR)
enum { K_WIND_X, K_WIND_Z, K_ROAD0, K_ROAD1, K_RIV0, K_RIV1, K_POOL_DEPTH, K_POOL_RIM, K_POOL_CELL, K_CONE_CHANCE,
	K_CRATER, K_CRATER_DEPTH, K_MESA_CAP, K_MESA_BUTTE, K_DUNE_SLIP, K_CANYON_FLOOR, K_TOR, K_LF_ON, K_POOL_MAX,
	K_MIRE_CELL, K_MIRE_DEPTH, K_MIRE_ISLE, K_MIRE_MAX, K_CANYON_WALL, K_MESA_LEDGE, K_RISE0, K_RISE1, K_RISE_KEEP, K_N }
const LAKE_N := 5                     # numbers per lake in `_lakes`: x, z, radius, level, depth
## What `node()` writes into its scratch array. O_LF: the landforms' relief before it fades (m); O_PA / O_PS: the
## pools' blended density and density x radius; O_TA / O_TS: the river terraces' strength and strength x step;
## O_BA / O_BS: the hillside benches' (field terraces') strength and strength x step; O_MA / O_MS: the mires'
## density and density x radius; O_COVER: how far the ground cover is the region's own (`node`);
## O_CA: how far the point lies on a mesa's cap rock.
enum { O_EDGE, O_HW, O_S, O_WATER, O_FOREST, O_DRY, O_ROCK, O_MOSS, O_ROUGH, O_RISE, O_PAD, O_T, O_ROAD, O_BED, O_KIND, O_RHW, O_DIR, O_OAK, O_BIRCH, O_PINE, O_SPRUCE, O_LF, O_PA, O_PS, O_TA, O_TS, O_BA, O_BS, O_MA, O_MS, O_COVER, O_CA, O_N }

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
# Landforms (landforms.json): the global numbers, which biomes have any, the lakes [x, z, radius, level, depth].
var _lfk := PackedFloat64Array()
var _lf_has := PackedByteArray()
var _lakes := PackedFloat64Array()
var _falls_s := PackedFloat64Array()     # [the plan's river surface at a lip, the drop (m)] per falls
var lake_liking := PackedFloat64Array()  # per biome, 0..1
var landform_data := {}
## The lakes as records for later lanes: {pos: Vector2, radius, level, depth}.
var lakes: Array = []
## Where the river falls more than landforms.json falls.min_drop_m within falls.within_m: {pos, top_y, foot_y, dir}.
var falls: Array = []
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
# Whether the sides of passes and gorges are broken (`_rise`): a journey begun before ground 4 keeps the smooth ones it has walked.
var broken_sides := true
## A pool lies level: how far (m) the ground round it may lie over or under its water before it grows smaller, and no pool on a steep slope;
## its uphill bank is a slope and not a cut. And it is laid into the ground the great water has shaped, clear of the strand. 0: as in the
## countries before QUARTERED, where a pool on a hillside was cut in as a pit with walls up to 9 m.
var pool_lean := 0.0
const POOL_LEAN_M := 1.2
const POOL_LEAST_M := 2.0                # a pool that would be smaller than this is none
const POOL_BANK := 0.6                   # its uphill bank rises so much a metre
const POOL_SEA_M := 110.0                # from a pool's bank to the great water's edge
var _gtab := PackedFloat64Array()
# How far in from the bounds the mountains' foot stands (m), on a FOOT_CELL_M lattice over the bounds: seeded
# shoulders, held off the plan's roads, hamlets, sites and river (`_setup_foot`).
var _foot := PackedFloat32Array()
var _fn := 0
var _forg := 0.0
var hamlets: Array = []               # the plan's outlying hamlets (Dictionary each), for later lanes
var bridges: Array = []               # the plan's region bridges: {pos, dir, half_len, half_width, deck_y, water_y}
var jetties: Array = []               # the landings' jetties, the same record with one end over the water (Quarter.jetty)
var road_ids: Array[String] = []      # region roads, in plan order (ids in road_splines)
var road_kinds := {}                  # id -> 1 highroad, 2 lane or trail
var setup_ms := 0
var _use_native := true
var setup_split := {}                 # ms of setup's parts: foot, river (its lift and Belorgard's reach in it), roads, sites
## The sites that stand outside Belorgard (RegionSites, docs/slice/b1/PADS.md) and the level pads under them, as
## world data: every page field takes its pads from here, so both sides of a border level the same cells.
var sites: Array = []
var site_pads := PackedFloat64Array()
## The country's places of the 88 kinds (WildCountry.design_rows): rows {id, poi, pos, ground (PlaceGround.fit) ...}, their pads in
## `site_pads`. `place_why`: what was refused and why.
var places: Array = []
var place_why := {}
var kept_places: Variant = null                    # the rows a journey has written down (RegionLay "places"), null while it has none

## Everything in the country that has ground of its own: the sites and the places. (What only keeps off, or counts, reads this.)
func grounds() -> Array:
	if _grounds_n != sites.size() + places.size():
		_grounds_n = sites.size() + places.size()
		_grounds = sites.duplicate()
		for row: Dictionary in places:
			var g: Dictionary = row.get("ground", {})
			_grounds.append(g if not g.is_empty() and (g["parts"] as Array).is_empty() else NO_GROUND)      # (one of craft is a site already)
			for other: Dictionary in row.get("grounds", []):       # where a camp stands in the other seasons
				if String(other["id"]) != String(g.get("id", "")):
					_grounds.append(other)
	return _grounds

const NO_GROUND := {"id": "", "kind": "", "pos": Vector2.INF, "keep_rects": [], "keep_clear": [], "parts": []}
var _grounds: Array = []
var _grounds_n := -1
## The outlying settlements (SettlementPlanner records, SETTLEMENTS.md), planned with the sites.
var settlement_recs: Array = []
## The dungeon sites' entrances (RegionSites.plan_mouths, docs/slice/b1/ENTRANCES.md): one per dungeon site,
## [{id, plan_site, poi, slot, pos, rot, y, mouth, out, seed, piece}].
var entrances: Array = []
## The dungeon roster of this country (DungeonRoster.plan over the plan's sites and the seed): one spec per dungeon
## site, each with its own dungeon slot (slot 0 stays the Hollowbone Barrow).
var dungeon_roster: Dictionary = {}
## Set before setup when a journey has them: settlement id -> Chronicle facts; resolved settlement.* knobs.
var settlement_facts := {}
var settlement_knobs := {}
## Which country the journey has (RegionSwitch), given before setup.
var country_rev := RegionSwitch.NEW_JOURNEYS
## What has befallen houses (settlement id, house id) -> "" or a state (TownMarks.variant_of; SettlementPlanner.apply_marks).
## Read once, on the thread that calls setup (the main one in the game).
var variant_of := Callable()
## Settlement id -> the share of its homes that lies in ruins today (SettlementPlanner.ruined_of), in the wide country.
var ruined := {}
static var tool_no_sites := false      # tools only (niche_table): the land and its ways, and no site or town on it
static var tool_sheer_foot := false    # for the test that plants the fault: shoulders that stop short as walls
## The great water to the south (GreatWater, plan "great_water"): its record (GreatWater.lay); {} when this country has none.
var great_water := {}
var _gw := PackedFloat32Array()         # its numbers (GreatWater.G_*), empty without one
var _gwt := PackedFloat32Array()        # its grid of distances and kinds (GreatWater.field)
var home_land := ""                    # the land Belorgard's basin wears in this world's climate (HomeLand), "" its own meadow


## A plan for `seed_v` from default inputs (no session), or from a journey's settlements and overrides.
static func make_plan(seed_v: int, settlements: Array = [], focus_id := 0, overrides: Dictionary = {}, home_land := "?", country_rev := RegionSwitch.NEW_JOURNEYS, home_rev := VoxelTerrainField.NEWEST_REV) -> Dictionary:
	var inputs := RegionPlanInputs.build(seed_v, settlements, focus_id, overrides, home_land, country_rev, home_rev)
	var out: Dictionary = PlanShelf.plan(inputs) if RegionSwitch.wide(country_rev) else RegionPlanner.plan(inputs)      # a wide one takes seconds: kept on disk
	if not RegionSwitch.first(country_rev):
		for site: Dictionary in out.get("sites", []):         # said once, when the country is laid out, and kept with it: a place laid before never changes its ground
			if PoiBody.holds_mouth(String(site.get("poi", ""))):
				site["in_body"] = true
		if out.has("digest"):
			out["digest"] = preload("res://world/region/region_plan.gd").compute_digest(out)      # the seal is of the plan with this word in it
	return out


## `p_plan`: a region plan (PLAN_FORMAT.md); empty makes one from the seed and default inputs.
func setup(p_bel: ValleyLandscapeBuilder, p_seed: int, p_plan: Dictionary = {}, use_native := true) -> void:
	var t0 := Time.get_ticks_msec()
	bel = p_bel
	_use_native = use_native
	seed_val = p_seed
	broken_sides = p_bel.land_rev >= VoxelTerrainField.SPRAY_REV
	pool_lean = POOL_LEAN_M if country_rev >= RegionSwitch.QUARTERED else 0.0
	biome_id = p_bel.biome_id
	plan = p_plan if not p_plan.is_empty() else make_plan(p_seed, [], 0, {}, "?", country_rev, p_bel.land_rev)
	assert(not plan.has("error"), "region plan: %s" % str(plan.get("error", "")))
	assert(int(plan["version"]) == RegionPlan.VERSION)
	home_land = String(plan["basin"]["biome"])
	if home_land == "temperate_meadow":
		home_land = ""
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
	_edge_ways = []
	_gtab = PackedFloat64Array()
	road_beds = {}
	_lakes = PackedFloat64Array()
	_falls_s = PackedFloat64Array()
	great_water = plan.get("great_water", {})
	var gwf: Dictionary = {} if great_water.is_empty() else GreatWater.field(great_water)
	_gw = gwf.get("num", PackedFloat32Array())
	_gwt = gwf.get("tab", PackedFloat32Array())
	_lfk[K_LF_ON] = 0.0                   # the roads' beds are laid on the ground without landforms
	var t1 := Time.get_ticks_usec()
	_setup_foot()
	setup_split["foot"] = (Time.get_ticks_usec() - t1) / 1000.0
	LoadTrace.add("region.foot", t1)
	t1 = Time.get_ticks_usec()
	_setup_river()
	_choose_falls()
	setup_split["river"] = (Time.get_ticks_usec() - t1) / 1000.0
	LoadTrace.add("region.river", t1)
	_setup_pads()
	t1 = Time.get_ticks_usec()
	_setup_roads()
	setup_split["roads"] = (Time.get_ticks_usec() - t1) / 1000.0
	LoadTrace.add("region.roads", t1)
	t1 = Time.get_ticks_usec()
	_lfk[K_LF_ON] = 1.0
	_clear_mires()
	_setup_lakes()
	_setup_falls()
	setup_split["lakes"] = (Time.get_ticks_usec() - t1) / 1000.0
	LoadTrace.add("region.lakes", t1)
	data = _kernel_data()
	native = null
	if use_native and RegionPageField.kernel_ok() and (_gw.is_empty() or ClassDB.class_has_method(&"RegionDesignKernel", &"great_edge")) and (pool_lean <= 0.0 or ClassDB.class_has_method(&"RegionDesignKernel", &"pool_lean")):
		native = ClassDB.instantiate(&"RegionDesignKernel")
		native.call(&"setup", data)
	_end_landings()
	# The sites and their pads, from the plan and the seed (RegionSites.plan): before any page or strip is built.
	t1 = Time.get_ticks_usec()
	if not tool_no_sites:
		RegionSites.plan(self)
	setup_split["sites"] = (Time.get_ticks_usec() - t1) / 1000.0
	LoadTrace.add("region.sites", t1)
	t1 = Time.get_ticks_usec()
	_setup_rim()
	setup_split["rim"] = (Time.get_ticks_usec() - t1) / 1000.0
	LoadTrace.add("region.rim", t1)
	setup_ms = Time.get_ticks_msec() - t0


const LANDING_STEP := 1.0             # a landing's ground climbs no more than this in a metre
const LANDING_BACK := 6                # m: so far before such a step it ends (its round end reaches on)
const LANDING_LEAST := 8               # m: one shorter than this leads nowhere

## A landing (GreatWater._landings) ends before the ground breaks off in it. The plan lays it by the shore alone; that a pool lies in its way with
## a hill's cut side behind it, or another shore crosses it, only the ground itself knows. Nor does it run on into the water behind a neck of land, or lead to an isle that
## another water has drowned.
func _end_landings() -> void:
	if great_water.is_empty():
		return
	for _again in 4:
		var ls: PackedFloat32Array = great_water["landings"]
		var xs := PackedFloat64Array()
		var zs := PackedFloat64Array()
		for k in range(0, ls.size(), 5):
			for q in range(-6, int(ls[k + 4]) + 1):
				xs.append(ls[k] + ls[k + 2] * float(q))
				zs.append(ls[k + 1] + ls[k + 3] * float(q))
		var hs := design_heights(xs, zs)
		var out := PackedFloat32Array()
		var n := 0
		for k in range(0, ls.size(), 5):
			var long := int(ls[k + 4])
			var ends := ls[k + 4]
			if maxf(absf(ls[k]), absf(ls[k + 1])) <= half - 30.0:      # (past the bounds nobody lands)
				for q in range(1, long + 7):
					if hs[n + q] - hs[n + q - 1] > LANDING_STEP:
						ends = float(q - 6 - LANDING_BACK)
						break
				var dry := -1                                          # the first metre of it that is land
				for q in range(0, int(ends) + 1):
					var over := hs[n + q + 6] - float(great_water["level"])
					if dry < 0 and over > 0.3:
						dry = q
					elif dry >= 0 and over < 0.0:
						ends = maxf(float(q + dry) * 0.5, minf(float(LANDING_LEAST), float(q - 2)))
						break
				if dry < 0:
					ends = 0.0
			n += long + 7
			if ends >= float(LANDING_LEAST):
				out.append_array(ls.slice(k, k + 4))
				out.append(ends)
		if out == ls:
			return
		great_water = great_water.duplicate()
		great_water["landings"] = out
		_gwt = GreatWater.landed_anew(_gw, _gwt, out)
		data["gwt"] = _gwt
		if native != null:
			native.call(&"setup", data)


## Everything the kernel takes, as it stands (RegionDesignKernel.setup).
func _kernel_data() -> Dictionary:
	return {"seed": seed_val, "half": half, "skirt": skirt, "depth": depth,
		"el": _el, "en": _en, "ecell": _ecell, "eorg": _eorg,
		"bio": _bio, "bn": _bn, "bcell": _bcell, "borg": _borg, "bk": _bk, "bparam": bparam, "bel_h": _bel_h,
		"rx": _rx, "rz": _rz, "rw": _rw, "rs": _rs, "s_mid": _s_mid, "s_in": _s_in, "s_out": _s_out,
		"up_base": _up_base, "dn_base": _dn_base, "rb_start": _rb_start, "rb_items": _rb_items,
		"sax": _sax, "saz": _saz, "sbx": _sbx, "sbz": _sbz, "shw": _shw, "sha": _sha, "shb": _shb, "skind": _skind,
		"sb_start": _sb_start, "sb_items": _sb_items, "bk0": _bk0, "bkn": _bkn, "pads": _pads, "gaps": _gaps,
		"broken": broken_sides, "pool_lean": pool_lean, "gtab": _gtab, "gnt": GAP_NT, "gstep": GAP_STEP_M, "foot": _foot, "fn": _fn, "forg": _forg, "fcell": FOOT_CELL_M, "foot_max": FOOT_MAX_M, "floor": _floor,
		"lfk": _lfk, "lf_has": _lf_has, "lakes": _lakes, "falls_s": _falls_s, "gw": _gw, "gwt": _gwt}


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
		for q in NC:
			bparam[k * NP + q] = float(p.get(keys[q], 0.0))
	_landform_params()


## Per biome: [amplitude, scale] of each landform kind (landforms.json), after its country numbers in `bparam`; the
## landforms' global numbers in `_lfk`; which biomes have any (`_lf_has`) and their liking for a lake.
func _landform_params() -> void:
	var lf: Dictionary = {}
	var raw: Variant = ThemeData.load_json(LANDFORMS_REL)
	if raw is Dictionary:
		lf = raw
	var table: Dictionary = lf.get("biomes", {})
	_lf_has = PackedByteArray()
	_lf_has.resize(_bk)
	lake_liking = PackedFloat64Array()
	lake_liking.resize(_bk)
	var pool_max := 0.0
	var mire_max := 0.0
	for k in _bk:
		var p: Dictionary = table.get(String(biome_ids[k]), {})
		lake_liking[k] = float(p.get("lake", 0.0))
		if p.has("rough"):
			bparam[k * NP + P_ROUGH] = float(p["rough"])     # the plain between the landforms (a mesa field's flats)
		for q in NL:
			var v: Variant = p.get(LF_NAMES[q], [0.0, 1.0])
			var a := float((v as Array)[0]) if v is Array and (v as Array).size() >= 2 else 0.0
			var sc := maxf(float((v as Array)[1]), 0.5) if v is Array and (v as Array).size() >= 2 else 1.0
			bparam[k * NP + NC + q * 2] = a
			bparam[k * NP + NC + q * 2 + 1] = sc
			if a > 0.0:
				_lf_has[k] = 1
				if q == LF_POOL:
					pool_max = maxf(pool_max, a)
				if q == LF_MIRE:
					mire_max = maxf(mire_max, a)
	var fade: Dictionary = lf.get("fade", {})
	var road_m: Array = fade.get("road_m", [6.0, 30.0])
	var riv_m: Array = fade.get("river_m", [14.0, 40.0])
	var pool: Dictionary = lf.get("pool", {})
	var shp: Dictionary = lf.get("shape", {})
	var wind := deg_to_rad(float(lf.get("dune_wind_deg", 62.0)))
	_lfk = PackedFloat64Array()
	_lfk.resize(K_N)
	_lfk[K_WIND_X] = cos(wind)
	_lfk[K_WIND_Z] = sin(wind)
	_lfk[K_ROAD0] = float(road_m[0])
	_lfk[K_ROAD1] = float(road_m[1])
	_lfk[K_RIV0] = float(riv_m[0])
	_lfk[K_RIV1] = float(riv_m[1])
	_lfk[K_POOL_DEPTH] = float(pool.get("depth_m", 0.9))
	_lfk[K_POOL_RIM] = float(pool.get("rim_m", 2.5))
	_lfk[K_POOL_CELL] = float(pool.get("cell_m", 40.0))
	_lfk[K_CONE_CHANCE] = float(shp.get("cone_chance", 0.6))
	_lfk[K_CRATER] = float(shp.get("crater_share", 0.35))
	_lfk[K_CRATER_DEPTH] = float(shp.get("crater_depth", 0.45))
	_lfk[K_MESA_CAP] = float(shp.get("mesa_cap", 0.53))
	_lfk[K_MESA_BUTTE] = float(shp.get("mesa_butte", 0.67))
	_lfk[K_DUNE_SLIP] = float(shp.get("dune_slip", 0.78))
	_lfk[K_CANYON_FLOOR] = float(shp.get("canyon_floor", 0.05))
	_lfk[K_TOR] = float(shp.get("tor", 0.8))
	_lfk[K_LF_ON] = 0.0
	_lfk[K_POOL_MAX] = minf(pool_max * 1.7, 1.0)     # (the densest clump's)
	var mire: Dictionary = lf.get("mire", {})
	_lfk[K_MIRE_CELL] = float(mire.get("cell_m", 130.0))
	_lfk[K_MIRE_DEPTH] = float(mire.get("depth_m", 0.6))
	_lfk[K_MIRE_ISLE] = float(mire.get("isle", 0.62))
	_lfk[K_MIRE_MAX] = mire_max
	_lfk[K_CANYON_WALL] = float(shp.get("canyon_wall", 0.05))
	_lfk[K_MESA_LEDGE] = float(shp.get("mesa_ledge", 6.0))
	var rise_m: Array = fade.get("rise_m", [0.0, 14.0])
	_lfk[K_RISE0] = float(rise_m[0])
	_lfk[K_RISE1] = float(rise_m[1])
	_lfk[K_RISE_KEEP] = float(fade.get("rise_keep", 0.2))
	landform_data = lf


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
		if not _gw.is_empty() and float(pts[i].y) > (great_water["mouth"] as Vector2).y + 60.0:
			break                          # the great water has it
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
		if end == 1 and not _gw.is_empty():
			continue
		_edge_ways.append([pts[a], Vector2(dx, dz), gi, s2[a], grade if end == 0 else -grade, w_end, false])
		# One that leaves the bounds at a slant needs more of them to come past the pages' edge.
		var more := steps
		while more < steps + 24 and absf(float(pts[a].y) + dz * float(more) * 16.0 - dx * _gap_off(gi, float(more) * 16.0)) < ext + 32.0:
			more += 1
		for k in range(1, more + 1):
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


var _edge_ways: Array = []             # the river and the highroads where they leave the bounds: [point, direction out, gap, level, grade out, half width, a road]


## Where the river and the highroads run beyond the open pages, for the far ring: [line of (x, z, the water's level), half width, is
## it a road] each, from just inside the pages' edge to where the closing mountains stand. The design's own ground knows the river
## only 96 m past the edge and a road 48 m.
func ways_past_edge() -> Array:
	var out: Array = []
	for e: Array in _edge_ways:
		var from: Vector2 = e[0]
		var dir: Vector2 = e[1]
		var line := PackedVector3Array()
		for k in int(ceil((ext - half + RIM_FROM_M + 100.0) / 16.0)) + 1:
			var d := float(k) * 16.0
			var off := _gap_off(int(e[2]), d)
			var at := Vector2(from.x + dir.x * d + dir.y * off, from.y + dir.y * d - dir.x * off)
			if maxf(absf(at.x), absf(at.y)) > ext - 32.0:
				line.append(Vector3(at.x, at.y, 0.0 if bool(e[6]) else _level_f(float(e[3]) + float(e[4]) * d)))
		out.append([line, float(e[5]), e[6]])
	return out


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
			var own := p.y >= VoxelOverworld.UPPER_FOOT_Z if bel.land_rev >= VoxelTerrainField.SPRAY_REV else float(lo) * 0.25 < _up_base - 0.1
			if own or p.y >= ValleyLandscapeBuilder.FALLS_LIP_Z:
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
	var least := PackedFloat64Array()       # the least level at each station where the riffles wander: over its own bed
	if bel.land_rev >= VoxelTerrainField.SPRAY_REV:
		for k in sx.size():
			least.append(float(bed[k]) * 0.25 + 0.55)
		# It comes down to Belorgard's own water by low riffles, one every three metres, not over one straight step before the falls.
		for k in range(sx.size() - 1, -1, -1):
			var eased := _up_base + 0.04 + 0.25 * ceilf(float(sx.size() - 1 - k) / 6.0)
			level[k] = maxf(minf(level[k], eased), least[k])
			if k + 1 < sx.size():
				level[k] = maxf(level[k], level[k + 1])
	var r := Rect2(sx[0], sz[0], 0.0, 0.0)
	for k in sx.size():
		r = r.expand(Vector2(sx[k], sz[k]))
	# The same fall without its steps, for the water that is drawn and swum in (river_fall): each station the mean of its
	# neighbours, fewer of them toward the ends, which keep their own level: the border's and the lip's. Where the bed drops by
	# a metre at a time it keeps near the level, over the bed and under the banks, and shoots down from the one to the other.
	var fall := PackedFloat64Array()
	fall.resize(sx.size())
	for k in sx.size():
		var m := mini(REACH_EVEN, mini(k, sx.size() - 1 - k))
		var sum := 0.0
		for q in range(k - m, k + m + 1):
			sum += level[q]
		fall[k] = clampf(sum / float(2 * m + 1), level[k] - REACH_OFF_M, level[k] + REACH_OFF_M)
	bel_reach = {"x": sx, "z": sz, "level": level, "fall": fall, "least": least, "top": level[0], "rect": r.grow(16.0).intersection(Rect2(-HALF_B, -HALF_B, HALF_B * 2.0, HALF_B * 2.0))}


## The level of the region's water in Belorgard's upper channel over a point inside Belorgard's square (the nearest
## station's), or NO_WATER away from that reach. Whether a cell is wet is the mesher's question (RegionWater.reach).
func bel_reach_level(x: float, z: float) -> float:
	var at := _reach_station(x, z)
	if at < 0:
		return NO_WATER
	var level: PackedFloat64Array = bel_reach["level"]
	var least: PackedFloat64Array = bel_reach["least"]
	if least.is_empty():
		return level[at]
	return maxf(level[clampi(at + roundi(_riffled(at, x, z)), 0, level.size() - 1)], least[at] - 0.25)


## The station of that reach nearest to a point, or -1 away from it.
func _reach_station(x: float, z: float) -> int:
	if bel_reach.is_empty() or not (bel_reach["rect"] as Rect2).has_point(Vector2(x, z)):
		return -1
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
		return -1
	var last := sx.size() - 1
	var least: PackedFloat64Array = bel_reach["least"]
	if not least.is_empty() and z >= VoxelOverworld.UPPER_FOOT_Z:
		return -1
	if least.is_empty() and at == last and (x - sx[last]) * (sx[last] - sx[last - 1]) + (z - sz[last]) * (sz[last] - sz[last - 1]) > 0.125:
		return -1                          # past the reach's foot: Belorgard's own water
	return at


## A riffle is no stair: beside the middle of the stream it lies up to two metres higher up or lower down, tongue by tongue: so many
## stations of the reach (ground 4; none before).
func _riffled(at: int, x: float, z: float) -> float:
	if (bel_reach["least"] as PackedFloat64Array).is_empty():
		return 0.0
	var dx: float = x - (bel_reach["x"] as PackedFloat64Array)[at]
	var dz: float = z - (bel_reach["z"] as PackedFloat64Array)[at]
	return VoxelTerrainField.riffle(x, z) * 2.0 * smoothstep(0.4, 1.2, sqrt(dx * dx + dz * dz))


## The river's surface without its steps: where `w`, the level its cells are cut to (water_at, bel_reach_level), goes down by
## a quarter of a metre at a time, this goes down evenly between. Never more than an eighth off `w` in the open country, and
## nothing but `w` in a lake, a pool or a falls' foot. The one height of the river for whoever draws it, swims, wades, floats
## or freezes it (RegionWater.level); the ground knows only `w`.
func river_fall(x: float, z: float, w: float) -> float:
	if w <= NO_WATER:
		return w
	var inside := HALF_B - maxf(absf(x), absf(z))
	if inside > 0.0:
		var at := _reach_station(x, z)
		if at < 0:                             # at the reach's foot and past it Belorgard's own level, to the last corner of its sheet
			var foot: bool = not bel_reach.is_empty() and not (bel_reach["least"] as PackedFloat64Array).is_empty() and z >= VoxelOverworld.UPPER_FOOT_Z \
				and (z < VoxelOverworld.UPPER_FOOT_Z + 0.01 or absf(w - VoxelOverworld.UPPER_WATER_Y) < 0.5)      # (the foot's own line whatever the last riffle lies at)
			return VoxelOverworld.UPPER_WATER_Y if foot else w
		# Between the two stations it lies between. At the border it is the open country's level, wherever the course is crossed.
		var sx: PackedFloat64Array = bel_reach["x"]
		var sz: PackedFloat64Array = bel_reach["z"]
		var fall: PackedFloat64Array = bel_reach["fall"]
		var a := maxi(at - 1, 0)
		var b := mini(at + 1, sx.size() - 1)
		var bx := sx[b] - sx[a]
		var bz := sz[b] - sz[a]
		var t := clampf(((x - sx[a]) * bx + (z - sz[a]) * bz) / maxf(bx * bx + bz * bz, 0.000001), 0.0, 1.0)
		var y0 := lerpf(fall[a], fall[b], t)
		var least: PackedFloat64Array = bel_reach["least"]
		if not least.is_empty():
			# As far up or down the stream as the riffle lies here, and over the bed it was cut for. It meets Belorgard's own water at its foot.
			var q := clampf(lerpf(float(a), float(b), t) + _riffled(at, x, z), 0.0, float(fall.size() - 1))
			var k0 := mini(int(q), fall.size() - 2)
			y0 = maxf(lerpf(fall[k0], fall[k0 + 1], q - float(k0)), lerpf(least[a], least[b], t) - 0.25)
			y0 = lerpf(VoxelOverworld.UPPER_WATER_Y, y0, _ss(0.0, REACH_FOOT_M, VoxelOverworld.UPPER_FOOT_Z - z))
		return lerpf(_up_base, y0, _ss(0.0, REACH_JOIN_M, inside))
	var o := PackedFloat64Array()
	o.resize(O_N)
	_river(x, z, o)
	if o[O_EDGE] >= 12.0:
		return w
	var s := o[O_S]
	var y := (_up_base + s - _s_in) if s >= _s_mid else (_dn_base + s - _s_out)
	for k in range(0, _falls_s.size(), 2):
		var lip: float = _falls_s[k]
		var top := _level(lip)
		if s < lip:
			y = minf(y, top - _falls_s[k + 1])
		elif s < lip + 1.0:                    # it comes to the lip at the height the falls pour from
			y += (top - ((_up_base + lip - _s_in) if lip >= _s_mid else (_dn_base + lip - _s_out))) * (1.0 - _ss(0.0, 1.0, s - lip))
	var own := y                               # what the cells were cut by: by the border the drawn river may lie further off them than elsewhere
	y = lerpf(_up_base if s >= _s_mid else _dn_base, y, _ss(0.0, REACH_JOIN_M, -inside))      # Belorgard's level all along its border
	if absf(y - w) > 0.2 and (absf(own - w) > 0.2 or bel.land_rev < VoxelTerrainField.SPRAY_REV):      # (a journey of an older ground keeps its river)
		return w
	return lerpf(y, w, _ss(5.0, 11.0, o[O_EDGE]))       # beside the river its level is a lake's, or nobody's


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
	if not tool_sheer_foot:
		_ease_foot()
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


## A shoulder that stops short of a road or a hamlet went from nothing to its full reach within some 100 m, and the climb that
## follows it stood there as a wall: 9 m up in 2 m. The way in from the bounds and the reach together (what the climb runs along)
## may change by FOOT_RUN a metre at most; a shoulder is only ever held back for it, so it still keeps off all the plan put there.
func _ease_foot() -> void:
	var n := _fn
	var near := FOOT_RUN * FOOT_CELL_M
	var aslant := near * 1.41421356
	var u := PackedFloat64Array()
	u.resize(n * n)
	for j in n:
		for i in n:
			u[j * n + i] = float(_foot[j * n + i]) + _out(_forg + float(i) * FOOT_CELL_M, _forg + float(j) * FOOT_CELL_M)
	for back in 2:
		for j1 in n:
			var j := n - 1 - j1 if back == 1 else j1
			var pj := j + 1 if back == 1 else j - 1
			for i1 in n:
				var i := n - 1 - i1 if back == 1 else i1
				var pi := i + 1 if back == 1 else i - 1
				var v := u[j * n + i]
				if pi >= 0 and pi < n:
					v = minf(v, u[j * n + pi] + near)
				if pj >= 0 and pj < n:
					v = minf(v, u[pj * n + i] + near)
					if i > 0:
						v = minf(v, u[pj * n + i - 1] + aslant)
					if i < n - 1:
						v = minf(v, u[pj * n + i + 1] + aslant)
				u[j * n + i] = v
	for j in n:
		for i in n:
			_foot[j * n + i] = maxf(u[j * n + i] - _out(_forg + float(i) * FOOT_CELL_M, _forg + float(j) * FOOT_CELL_M), 0.0)


## A mire lies where its middle is clear of the climb, but it is up to 39 m wide on every side: where the climb came in over its
## far shore the level water was cut into it and the climb stood behind as a wall of 17 m. The climb is held back there until
## the whole mire is clear of it. Ground that is freed so may hold the next mire: asked again, three times over.
func _clear_mires() -> void:
	if _lfk[K_LF_ON] <= 0.0 or _lfk[K_MIRE_MAX] <= 0.0:
		return
	var mc := _lfk[K_MIRE_CELL]
	var last := int(half / mc) + 1
	for _again in 3:
		var held := false
		for mj in range(-last, last):
			for mi in range(-last, last):
				var mg := _hash2(mi, mj, seed_val + 511)
				if mg >= _lfk[K_MIRE_MAX]:
					continue
				var mx := (float(mi) + 0.3 + 0.4 * _hash2(mi, mj, seed_val + 513)) * mc
				var mz := (float(mj) + 0.3 + 0.4 * _hash2(mi, mj, seed_val + 515)) * mc
				var from_edge := _out(mx, mz)
				if absf(mx) > half - 160.0 or absf(mz) > half - 160.0 or from_edge < -(FOOT_MAX_M + 140.0):
					continue
				if _pool_centre(mx, mz)[3] <= mg:
					continue
				for _back in 12:
					var most := 0.0
					for q in 8:
						var a := TAU * float(q) / 8.0
						most = maxf(most, _rise(mx + cos(a) * mc * 0.3, mz + sin(a) * mc * 0.3))
					if most <= MIRE_RISE_M:
						break
					if not _hold_foot(mx, mz, mc * 0.3 + FOOT_CELL_M, 25.0):
						break
					held = true
		if not held:
			return
		if not tool_sheer_foot:
			_ease_foot()


## The climb's line held `by` metres further back at every node within `r` of a place; false when none was left to hold.
func _hold_foot(x: float, z: float, r: float, by: float) -> bool:
	var any := false
	for j in range(maxi(int((z - r - _forg) / FOOT_CELL_M), 0), mini(int((z + r - _forg) / FOOT_CELL_M) + 2, _fn)):
		for i in range(maxi(int((x - r - _forg) / FOOT_CELL_M), 0), mini(int((x + r - _forg) / FOOT_CELL_M) + 2, _fn)):
			var was := float(_foot[j * _fn + i])
			if was > 0.0 and Vector2(_forg + float(i) * FOOT_CELL_M - x, _forg + float(j) * FOOT_CELL_M - z).length() < r + FOOT_CELL_M:
				_foot[j * _fn + i] = maxf(was - by, 0.0)
				any = true
	return any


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
		rec["deck_y"] = ceilf(float(rec["deck_y"]) * 4.0) * 0.25      # on the ground's own steps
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
			_edge_ways.append([pe, Vector2(dx, dz), gi, 0.0, 0.0, 3.0, true])
			var qn := int(ceil((ext - half + 48.0) / 6.0))
			for more in 40:                 # one that leaves at a slant needs more to come past the pages' edge
				var last := float(qn) * 6.0
				var lo := _gap_off(gi, last)
				if maxf(absf(float(pe.x) + dx * last + dz * lo), absf(float(pe.y) + dz * last - dx * lo)) >= ext + 12.0:
					break
				qn += 1
			for q in range(1, qn + 1):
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
	var first := {}                      # road id -> [heights, pins] before any easing
	var node_y := {}                     # where a road ends -> [height, does it stay]
	for id in road_ids:
		var poly: PackedVector2Array = road_splines[id]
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
				y = maxf(y, _level_f(o[O_S]) + 0.7)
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
			var stays := pin[end] == 1
			if not stays:
				_river(float(poly[end].x), float(poly[end].y), o)
				stays = o[O_EDGE] < 6.0
			pin[end] = 1
			for si in bel._road_segments.size():
				var sb: Vector2 = bel._road_segments[si]["b"]
				if sb.distance_to(poly[end]) < 0.01:
					hs[end] = float(bf._seg_hb[si])
					stays = true
			var at := _node_key(poly[end])
			var had: Array = node_y.get(at, [hs[end], false])
			node_y[at] = [hs[end] if stays or not bool(had[1]) else float(had[0]), stays or bool(had[1])]
		first[id] = [hs, pin]
	_ease_nodes(first, node_y)
	for id in road_ids:
		var poly: PackedVector2Array = road_splines[id]
		var k := int(road_kinds[id])
		var w := 0.0
		for rd: Dictionary in plan["roads"]:
			if String(rd["id"]) == id:
				w = float(rd["half_width"])
		var n := poly.size()
		var hs: PackedFloat64Array = first[id][0]
		var pin: PackedByteArray = first[id][1]
		for _pass in 10:
			var prev := hs.duplicate()
			for q in range(1, n - 1):
				if pin[q] == 0:
					hs[q] = prev[q - 1] * 0.25 + prev[q] * 0.5 + prev[q + 1] * 0.25
		# No stretch steeper than a cart can take (a highroad 1 in 6, a lane or trail 1 in 4): where the ground is
		# steeper the road cuts into it or is banked up, as roads are. A highroad's bed is held to HIGHROAD_GRADE, under
		# 1 in 6 by the cells' rounding: the bed is cut in 0.25 m cells, each end of a 10 m stretch may round 0.125 m
		# the wrong way, and 1.5 m in 10 is the steepest the cells can then show.
		var grade := _grades(poly, hs, pin, HIGHROAD_GRADE if k == 1 else LANE_GRADE)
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
	_index_roads()


func _index_roads() -> void:
	var boxes: Array = []
	for i in _sax.size():
		var pad := _shw[i] + 14.0
		boxes.append([i, minf(_sax[i], _sbx[i]) - pad, minf(_saz[i], _sbz[i]) - pad, maxf(_sax[i], _sbx[i]) + pad, maxf(_saz[i], _sbz[i]) + pad])
	var c := _csr(boxes)
	_sb_start = c[0]
	_sb_items = c[1]


## The ground inside a town's wall is the town's (SettlementCity "own_ground"): its streets are laid as its own pads, paved and
## level with its houses, so the region's roads stop at its gates. Bridges and their banks stay the region's. The plan's roads,
## which journeys and maps follow, are not touched. After the settlements are planned, before any page is built.
## `town_roads` keeps what was given: to whoever asks where the road is (a horse, a deer, an arrival) it is a road still.
var town_roads: Array = []            # [a, b, half width, kind]


## From `gates_from` on the grounds are the gates' own strips: a road ends there in a point, not in a round head as wide as itself.
func give_ground(towns: Array[PackedVector2Array], gates_from := 1 << 30) -> void:
	town_roads = []
	var o := PackedFloat64Array()
	o.resize(O_N)
	var ax := PackedFloat64Array()
	var az := PackedFloat64Array()
	var bx := PackedFloat64Array()
	var bz := PackedFloat64Array()
	var hw := PackedFloat64Array()
	var ha := PackedFloat64Array()
	var hb := PackedFloat64Array()
	var kind := PackedByteArray()
	var segs: Array[Dictionary] = []
	var cut := false
	var ends: Array[Vector2] = []
	for i in _sax.size():
		var a := Vector2(_sax[i], _saz[i])
		var b := Vector2(_sbx[i], _sbz[i])
		var ts: Array[float] = [0.0, 1.0]
		for n in towns.size():
			var poly := towns[n]
			for k in poly.size():
				var x: Variant = Geometry2D.segment_intersects_segment(a, b, poly[k], poly[(k + 1) % poly.size()])
				if x != null:
					if n >= gates_from:
						ends.append(x)
					ts.append(clampf(a.distance_to(x) / maxf(a.distance_to(b), 0.001), 0.0, 1.0))
		ts.sort()
		for q in range(1, ts.size()):
			var t0: float = ts[q - 1]
			var t1: float = ts[q]
			if t1 - t0 < 0.0005:
				continue
			var mid := a.lerp(b, (t0 + t1) * 0.5)
			if towns.any(func(poly2: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(mid, poly2)):
				_river(mid.x, mid.y, o)
				if o[O_EDGE] > 10.0:
					cut = true
					town_roads.append([a.lerp(b, t0), a.lerp(b, t1), _shw[i], int(_skind[i])])
					continue
			var pa := a.lerp(b, t0)
			var pb := a.lerp(b, t1)
			ax.append(_sax[i] if t0 <= 0.0 else float(pa.x))
			az.append(_saz[i] if t0 <= 0.0 else float(pa.y))
			bx.append(_sbx[i] if t1 >= 1.0 else float(pb.x))
			bz.append(_sbz[i] if t1 >= 1.0 else float(pb.y))
			hw.append(_shw[i])
			ha.append(lerpf(_sha[i], _shb[i], t0))
			hb.append(lerpf(_sha[i], _shb[i], t1))
			kind.append(int(_skind[i]))
			segs.append({"a": pa, "b": pb, "hw": _shw[i], "kind": int(_skind[i])})
	if not cut:
		return
	for e in ends:
		_point_end(e, ax, az, bx, bz, hw, ha, hb, kind, segs)
	_sax = ax
	_saz = az
	_sbx = bx
	_sbz = bz
	_shw = hw
	_sha = ha
	_shb = hb
	_skind = kind
	_road_segments.assign(segs)
	_index_roads()
	data.merge({"sax": _sax, "saz": _saz, "sbx": _sbx, "sbz": _sbz, "shw": _shw, "sha": _sha, "shb": _shb, "skind": _skind,
		"sb_start": _sb_start, "sb_items": _sb_items}, true)
	if native != null:
		native.call(&"setup", data)


const END_STEP_M := 0.5
const END_VERGE_M := 0.9               # a road's cells reach this far past its half width

## A road that ends at `at` comes to a point there. With its full width it ended in a round head of cells, level at the end's
## height, that no gate's way may lie on: four metres flat with a step before them. What it leaves is the way's (RegionSites).
static func _point_end(at: Vector2, ax: PackedFloat64Array, az: PackedFloat64Array, bx: PackedFloat64Array, bz: PackedFloat64Array,
		hw: PackedFloat64Array, ha: PackedFloat64Array, hb: PackedFloat64Array, kind: PackedByteArray, segs: Array[Dictionary]) -> void:
	var from := at
	var gone := 0.0
	var last := -1
	while true:
		var i := -1
		var many := 0
		for k in ax.size():
			if k != last and (Vector2(ax[k], az[k]).distance_to(from) < 0.02 or Vector2(bx[k], bz[k]).distance_to(from) < 0.02):
				i = k
				many += 1
		if many != 1:
			return                                         # the road's end, or a junction: there it keeps its width
		var w := hw[i]
		var full := w + END_VERGE_M
		var turned := Vector2(ax[i], az[i]).distance_to(from) >= 0.02
		var p := Vector2(bx[i], bz[i]) if turned else Vector2(ax[i], az[i])
		var q := Vector2(ax[i], az[i]) if turned else Vector2(bx[i], bz[i])
		var yp := hb[i] if turned else ha[i]
		var yq := ha[i] if turned else hb[i]
		var l := p.distance_to(q)
		var k0 := 0.0
		var first := true
		while k0 < l - 0.001:
			var k1 := l if gone + k0 >= full or l - k0 < END_STEP_M * 1.5 else k0 + END_STEP_M
			var u := p.lerp(q, k0 / l)
			var v := p.lerp(q, k1 / l)
			var row := {"a": u, "b": v, "hw": clampf(gone + k0 - END_VERGE_M, 0.05, w), "kind": int(kind[i])}
			if first:
				ax[i] = u.x
				az[i] = u.y
				bx[i] = v.x
				bz[i] = v.y
				ha[i] = lerpf(yp, yq, k0 / l)
				hb[i] = lerpf(yp, yq, k1 / l)
				hw[i] = row["hw"]
				segs[i] = row
				last = i
				first = false
			else:
				ax.append(u.x)
				az.append(u.y)
				bx.append(v.x)
				bz.append(v.y)
				ha.append(lerpf(yp, yq, k0 / l))
				hb.append(lerpf(yp, yq, k1 / l))
				hw.append(row["hw"])
				kind.append(int(kind[i]))
				segs.append(row)
				last = ax.size() - 1
			k0 = k1
		gone += l
		if gone >= full:
			return
		from = q


var road_beds := {}                   # region road id -> PackedFloat64Array of bed heights, one per point


## Nearest distance (m) from (x, z) to any road's edge, every segment asked (setup only: the buckets answer near).
func _road_clear(x: float, z: float) -> float:
	var best := INF
	for i in _sax.size():
		var abx := _sbx[i] - _sax[i]
		var abz := _sbz[i] - _saz[i]
		var t := clampf(((x - _sax[i]) * abx + (z - _saz[i]) * abz) / maxf(abx * abx + abz * abz, 0.000001), 0.0, 1.0)
		var dx := x - (_sax[i] + abx * t)
		var dz := z - (_saz[i] + abz * t)
		best = minf(best, sqrt(dx * dx + dz * dz) - _shw[i])
	return best


## Nearest distance (m) from (x, z) to the river's bank, every point asked.
func _river_clear(x: float, z: float) -> float:
	var best := INF
	for i in _rx.size() - 1:
		var abx := _rx[i + 1] - _rx[i]
		var abz := _rz[i + 1] - _rz[i]
		var t := clampf(((x - _rx[i]) * abx + (z - _rz[i]) * abz) / maxf(abx * abx + abz * abz, 0.000001), 0.0, 1.0)
		var dx := x - (_rx[i] + abx * t)
		var dz := z - (_rz[i] + abz * t)
		best = minf(best, sqrt(dx * dx + dz * dz) - (_rw[i] + (_rw[i + 1] - _rw[i]) * t))
	return best


## Lakes where the biomes like them (landforms.json lakes, biomes' "lake"): clear of Belorgard and its skirt, roads, the
## river, hamlets and each other, on ground whose rim is even enough to hold a level; the level just under the rim's
## lowest point. Candidates from a hash of the seed, in a fixed order.
func _setup_lakes() -> void:
	_lakes = PackedFloat64Array()
	lakes = []
	var cfg: Dictionary = landform_data.get("lakes", {})
	if cfg.is_empty() or _bk == 0:
		return
	var rr: Array = cfg.get("radius_m", [34.0, 86.0])
	var depth_m := float(cfg.get("depth_m", 3.2))
	var o := PackedFloat64Array()
	o.resize(O_N)
	var s := seed_val + 5101
	for k in int(cfg.get("tries", 60)):
		if lakes.size() >= int(cfg.get("max", 4)):
			break
		var rad := lerpf(float(rr[0]), float(rr[1]), _hash2(k, 3, s))
		var reach := rad * 1.3
		var span := half - float(cfg.get("margin_bounds_m", 60.0)) - reach
		if span <= 0.0:
			continue
		var x := (_hash2(k, 1, s) * 2.0 - 1.0) * span
		var z := (_hash2(k, 2, s) * 2.0 - 1.0) * span
		var w := biome_weights(x, z)
		var like := 0.0
		for b in w.size():
			like += float(w[b]) * lake_liking[b]
		if _hash2(k, 4, s) >= like:
			continue
		var bx := maxf(absf(x) - HALF_B, 0.0)
		var bz := maxf(absf(z) - HALF_B, 0.0)
		if sqrt(bx * bx + bz * bz) < maxf(float(cfg.get("clear_belorgard_m", 120.0)), BLEND_MAX_M) + reach:
			continue
		if _river_clear(x, z) < float(cfg.get("clear_river_m", 46.0)) + reach:
			continue
		if _road_clear(x, z) < float(cfg.get("clear_road_m", 34.0)) + reach:
			continue
		var bad := false
		for p in range(0, _pads.size(), 4):
			if Vector2(x - _pads[p], z - _pads[p + 1]).length() < _pads[p + 2] + float(cfg.get("clear_pad_m", 40.0)) + reach:
				bad = true
		for l: Dictionary in lakes:
			if (l["pos"] as Vector2).distance_to(Vector2(x, z)) < float(cfg.get("min_gap_m", 140.0)) + reach + float(l["radius"]) * 1.3:
				bad = true
		if bad:
			continue
		var lo := INF
		var hi := -INF
		for a in 32:
			var ang := TAU * float(a) / 32.0
			for rf: float in [1.0, 1.25]:
				var hh := _height(x + cos(ang) * rad * rf, z + sin(ang) * rad * rf, o)
				lo = minf(lo, hh)
				hi = maxf(hi, hh)
		if hi - lo > float(cfg.get("max_rim_relief_m", 7.0)):
			continue
		var level := floorf((lo - 0.3) * 4.0) * 0.25
		_lakes.append_array(PackedFloat64Array([x, z, rad, level, depth_m]))
		lakes.append({"pos": Vector2(x, z), "radius": rad, "level": level, "depth": depth_m})


## Falls where the plan's river runs steepest (landforms.json falls): the steepest stretch of falls.window_m inside
## the bounds and clear of Belorgard's blend, bridges and the bounds' rise, if it drops at least
## falls.min_window_drop_m; the drop from a seeded hash in falls.height_m. The gorge below the lip, where the water runs
## lower (_level_f), must stay inside the same clear ground. At most falls.per_river, falls.min_gap_m apart.
func _choose_falls() -> void:
	_falls_s = PackedFloat64Array()
	var cfg: Dictionary = landform_data.get("falls", {})
	var want := int(cfg.get("per_river", 1))
	var win := float(cfg.get("window_m", 80.0))
	var min_drop := float(cfg.get("min_window_drop_m", 0.75))
	var hr: Array = cfg.get("height_m", [2.0, 3.5])
	var clear := float(cfg.get("clear_belorgard_m", 60.0))
	var gap := float(cfg.get("min_gap_m", 300.0))
	var n := _rx.size()
	if want <= 0 or n < 3:
		return
	# Downstream order (the plan's surface falls along it).
	var order: Array[int] = []
	for i in n:
		order.append(i if _rs[0] >= _rs[n - 1] else n - 1 - i)
	var ok_at := func(i: int) -> bool:
		var x := _rx[i]
		var z := _rz[i]
		if maxf(absf(x), absf(z)) > half - 40.0:
			return false
		var bx := maxf(absf(x) - HALF_B, 0.0)
		var bz := maxf(absf(z) - HALF_B, 0.0)
		if sqrt(bx * bx + bz * bz) < BLEND_MAX_M + clear:
			return false
		for bp: Vector2 in bridges_plan():
			if bp.distance_to(Vector2(x, z)) < 60.0:
				return false
		return true
	var cands: Array = []
	for a in n:
		var i: int = order[a]
		if not ok_at.call(i):
			continue
		var run := 0.0
		for b in range(a + 1, n):
			run += Vector2(_rx[order[b]], _rz[order[b]]).distance_to(Vector2(_rx[order[b - 1]], _rz[order[b - 1]]))
			if run > win:
				var drop: float = _rs[i] - _rs[order[b]]
				if drop >= min_drop:
					cands.append([drop, a])
				break
	cands.sort_custom(func(p: Array, q: Array) -> bool:
		return p[0] > q[0] if p[0] != q[0] else int(p[1]) < int(q[1]))
	var lips: Array[Vector2] = []
	for cd: Array in cands:
		if _falls_s.size() / 2 >= want:
			break
		var a: int = cd[1]
		var i: int = order[a]
		var lip := Vector2(_rx[i], _rz[i])
		var near := false
		for l in lips:
			if l.distance_to(lip) < gap:
				near = true
		if near:
			continue
		var dh := floorf(lerpf(float(hr[0]), float(hr[1]), _hash2(a, 7, seed_val + 531)) * 4.0) * 0.25
		var cap := _level(_rs[i]) - dh
		var fine := true
		for b in range(a + 1, n):
			if _level(_rs[order[b]]) <= cap:
				break
			if not ok_at.call(order[b]):
				fine = false
				break
		if not fine:
			continue
		lips.append(lip)
		_falls_s.append(_rs[i])
		_falls_s.append(dh)


## The plan's region bridges' positions (Vector2 each): _choose_falls runs before _setup_roads records them.
func bridges_plan() -> Array:
	var out: Array = []
	for bg: Dictionary in plan["bridges"]:
		if not bool(bg["basin"]):
			out.append(bg["pos"])
	return out


## A record for each falls `_choose_falls` made: {pos (the lip's middle), dir (downstream), top_y, foot_y, drop,
## half_width (the river's)}. The pages draw them (RegionFeatures); later lanes read them.
func _setup_falls() -> void:
	falls = []
	var n := _rx.size()
	for k in range(0, _falls_s.size(), 2):
		for i in n:
			if _rs[i] != _falls_s[k]:
				continue
			var dn := i + 1 if (i + 1 < n and _rs[i + 1] < _rs[i]) else i - 1
			var dir := Vector2(_rx[dn] - _rx[i], _rz[dn] - _rz[i]).normalized()
			var top := _level(_falls_s[k])
			falls.append({"pos": Vector2(_rx[i], _rz[i]), "dir": dir, "top_y": top, "foot_y": top - _falls_s[k + 1],
				"drop": _falls_s[k + 1], "half_width": _rw[i]})
			break


var _caves: Array = []
var _caves_done := false


## Cave mouths on cliff faces (steep design slope with real relief), as data for the dungeons and points of interest
## to dress: {pos: Vector2 at the cliff's foot, y, facing: Vector2 out of the cliff, size (m), relief (m), biome}.
## Clear of roads, water, hamlets and sites; spaced; the highest cliffs first. Built on first call; pure: the same
## list for the same plan and seed.
func cave_mouths() -> Array:
	if _caves_done:
		return _caves
	_caves_done = true
	var cfg: Dictionary = landform_data.get("caves", {})
	var g := float(cfg.get("grid_m", 14.0))
	var min_slope := float(cfg.get("min_slope", 1.1))
	var min_rel := float(cfg.get("min_relief_m", 5.0))
	var px := PackedFloat64Array()
	var pz := PackedFloat64Array()
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	var c := -half + g * 0.5
	var z := c
	while z < half:
		var x := c
		while x < half:
			var bx := maxf(absf(x) - HALF_B, 0.0)
			var bz := maxf(absf(z) - HALF_B, 0.0)
			if bx * bx + bz * bz >= BLEND_MAX_M * BLEND_MAX_M:
				px.append(x)
				pz.append(z)
				xs.append_array(PackedFloat64Array([x + 3.0, x - 3.0, x, x]))
				zs.append_array(PackedFloat64Array([z, z, z + 3.0, z - 3.0]))
			x += g
		z += g
	var hs := design_heights(xs, zs)
	var cand: Array = []
	var fx := PackedFloat64Array()
	var fz := PackedFloat64Array()
	for k in px.size():
		var gx := (hs[k * 4] - hs[k * 4 + 1]) / 6.0
		var gz := (hs[k * 4 + 2] - hs[k * 4 + 3]) / 6.0
		var sl := sqrt(gx * gx + gz * gz)
		if sl < min_slope:
			continue
		var d := Vector2(-gx, -gz) / sl
		cand.append([k, d])
		fx.append_array(PackedFloat64Array([px[k] + d.x * 7.0, px[k] - d.x * 7.0]))
		fz.append_array(PackedFloat64Array([pz[k] + d.y * 7.0, pz[k] - d.y * 7.0]))
	var hf := design_heights(fx, fz)
	var keep: Array = []
	for ci in cand.size():
		var k: int = cand[ci][0]
		var d: Vector2 = cand[ci][1]
		var rel := hf[ci * 2 + 1] - hf[ci * 2]
		if rel < min_rel:
			continue
		keep.append({"pos": Vector2(px[k], pz[k]) + d * 7.0, "y": hf[ci * 2], "facing": d, "relief": rel})
	keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: float = a["relief"]
		var rb: float = b["relief"]
		if ra != rb:
			return ra > rb
		var pa: Vector2 = a["pos"]
		var pb: Vector2 = b["pos"]
		return pa.x < pb.x if pa.x != pb.x else pa.y < pb.y)
	var gap := float(cfg.get("min_gap_m", 110.0))
	for cv: Dictionary in keep:
		if _caves.size() >= int(cfg.get("max", 24)):
			break
		var p: Vector2 = cv["pos"]
		var ok := true
		for q: Dictionary in _caves:
			if (q["pos"] as Vector2).distance_to(p) < gap:
				ok = false
				break
		if not ok or _road_clear(p.x, p.y) < float(cfg.get("clear_road_m", 24.0)):
			continue
		if _query_river_info(p.x, p.y).x < float(cfg.get("clear_water_m", 20.0)) or water_at(p.x, p.y) > NO_WATER:
			continue
		for pd in range(0, site_pads.size(), RegionPageField.PAD_N):
			if Vector2(site_pads[pd], site_pads[pd + 1]).distance_to(p) < site_pads[pd + 2] + maxf(site_pads[pd + 5], site_pads[pd + 6]) + 30.0:
				ok = false
		for hm: Dictionary in hamlets:
			if (hm["pos"] as Vector2).distance_to(p) < float(hm["radius_m"]) + 40.0:
				ok = false
		if not ok:
			continue
		cv["size"] = clampf(float(cv["relief"]) * 0.35, 2.0, 6.0)
		cv["biome"] = biome_at(p.x, p.y)
		_caves.append(cv)
	return _caves


const LANE_GRADE := 0.225             # a lane or trail. Drawn, a way's cells stand in quarter metres and are graded over 2.8 m, which adds up to 0.09: a cart takes 0.32


static func _node_key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * 8.0), roundi(p.y * 8.0))


## Where roads meet, the ground may stand higher than the road between two such places can climb: held to it at both ends, a road
## of twenty metres made all it lacked in one step (a cliff of five metres at a junction, found on horseback). So those places give
## way first, over the whole net: the high one is cut, the low one banked up, until every road has room for its climb. A gate of
## Belorgard, a hamlet's pad, a bridge and a river's bank stay.
func _ease_nodes(first: Dictionary, node_y: Dictionary) -> void:
	var held: Array = []                                    # [key or null, height, key or null, height, most it may climb]
	for id: String in road_ids:
		var poly: PackedVector2Array = road_splines[id]
		var hs: PackedFloat64Array = first[id][0]
		var pin: PackedByteArray = first[id][1]
		var grade := (HIGHROAD_GRADE if int(road_kinds[id]) == 1 else LANE_GRADE) * 0.96
		var n := poly.size()
		var from := 0
		var run := 0.0
		for q in range(1, n):
			run += float(poly[q].distance_to(poly[q - 1]))
			if pin[q] == 1:
				var ka: Variant = _node_key(poly[0]) if from == 0 else null
				var kb: Variant = _node_key(poly[n - 1]) if q == n - 1 else null
				if ka != null or kb != null:
					held.append([ka, hs[from], kb, hs[q], run * grade])
				from = q
				run = 0.0
	for _turn in 200:
		var moved := false
		for h: Array in held:
			var ya: float = float(node_y[h[0]][0]) if h[0] != null else float(h[1])
			var yb: float = float(node_y[h[2]][0]) if h[2] != null else float(h[3])
			var over := absf(ya - yb) - float(h[4])
			if over <= 0.001:
				continue
			var fa := h[0] != null and not bool(node_y[h[0]][1])
			var fb := h[2] != null and not bool(node_y[h[2]][1])
			if not fa and not fb:
				continue
			var up := signf(ya - yb)
			if fa:
				node_y[h[0]][0] = ya - up * over * (0.5 if fb else 1.0)
			if fb:
				node_y[h[2]][0] = yb + up * over * (0.5 if fa else 1.0)
			moved = true
		if not moved:
			break
	for id2: String in road_ids:
		var poly2: PackedVector2Array = road_splines[id2]
		var hs2: PackedFloat64Array = first[id2][0]
		hs2[0] = float(node_y[_node_key(poly2[0])][0])
		hs2[hs2.size() - 1] = float(node_y[_node_key(poly2[poly2.size() - 1])][0])
		first[id2][0] = hs2


## The grade each stretch of a road is held to: `grade`, or where what stands at both its ends leaves no room for that, the one even
## slope between them, never a step.
static func _grades(poly: PackedVector2Array, hs: PackedFloat64Array, pin: PackedByteArray, grade: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(poly.size())
	var from := 0
	var run := 0.0
	for q in range(1, poly.size()):
		run += float(poly[q].distance_to(poly[q - 1]))
		if pin[q] == 1:
			var g := maxf(grade, absf(hs[q] - hs[from]) / maxf(run, 0.01) * 1.001)
			for i in range(from + 1, q + 1):
				out[i] = g
			from = q
			run = 0.0
	return out


## Places where a road's own bed climbs faster than a cart can, in words: none should.
func road_cliffs(most := 0.3) -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in road_ids:
		var poly: PackedVector2Array = road_splines[id]
		var hs: PackedFloat64Array = road_beds[id]
		for q in range(1, poly.size()):
			var l := float(poly[q].distance_to(poly[q - 1]))
			if absf(hs[q] - hs[q - 1]) > most * l + 0.02:
				out.append("%s climbs %.2f m in %.1f m at (%.0f, %.0f)" % [id, absf(hs[q] - hs[q - 1]), l, poly[q].x, poly[q].y])
	return out


## One pass up the road and one back: no point further above or below its neighbour than the stretch's grade allows. Pinned
## points (a bridge, a pad, the road's ends) stay.
static func _hold_grade(poly: PackedVector2Array, hs: PackedFloat64Array, pin: PackedByteArray, grade: PackedFloat64Array) -> void:
	var n := poly.size()
	for q in range(1, n - 1):
		if pin[q] == 0:
			var reach := grade[q] * float(poly[q].distance_to(poly[q - 1]))
			hs[q] = clampf(hs[q], hs[q - 1] - reach, hs[q - 1] + reach)
	for q in range(n - 2, 0, -1):
		if pin[q] == 0:
			var reach2 := grade[q + 1] * float(poly[q].distance_to(poly[q + 1]))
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
## The river's level with its falls (`_falls_s`: [the plan's surface at the lip, the drop] each): below a lip the
## water runs lower by the drop, in a gorge that shallows out downstream until the river's own level meets it again.
func _level_f(s: float) -> float:
	var lv := _level(s)
	for k in range(0, _falls_s.size(), 2):
		if s < _falls_s[k]:
			var cap := _level(_falls_s[k]) - _falls_s[k + 1]
			if lv > cap:
				lv = cap
	return lv


func _level(s: float) -> float:
	if s >= _s_mid:
		return _up_base + 0.25 * floorf((s - _s_in) * 4.0 + 0.5)
	return _dn_base + 0.25 * floorf((s - _s_out) * 4.0 + 0.5)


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
	var lf := 0.0
	var pa := 0.0
	var ps := 0.0
	var ta := 0.0
	var ts := 0.0
	var ba := 0.0
	var bs := 0.0
	var ma := 0.0
	var ms := 0.0
	var ca := 0.0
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
		# The biome's landforms, each at the biome's own scale, weighted by the biome: two biomes' mesas of different
		# sizes fade into each other rather than into a stretched noise.
		if w > 0.0 and _lf_has[b] != 0:
			for q in NL:
				var a := bparam[pb + NC + q * 2]
				if a > 0.0:
					var sc := bparam[pb + NC + q * 2 + 1]
					if q == LF_POOL:
						pa += w * a
						ps += w * a * sc
					elif q == LF_TERRACE:
						ta += w * a
						ts += w * a * sc
					elif q == LF_BENCH:
						ba += w * a
						bs += w * a * sc
					elif q == LF_MIRE:
						ma += w * a
						ms += w * a * sc
					else:
						var shp := _lf_shape(q, x, z, a, sc)
						lf += w * shp
						if q == LF_MESA:
							ca += w * _ss(0.3, 0.6, shp / a)
	o[O_LF] = lf
	o[O_PA] = pa
	o[O_PS] = ps
	o[O_TA] = ta
	o[O_TS] = ts
	o[O_BA] = ba
	o[O_BS] = bs
	o[O_MA] = ma
	o[O_MS] = ms
	o[O_CA] = ca
	o[O_FOREST] = acc0
	o[O_OAK] = acc1
	o[O_BIRCH] = acc2
	o[O_PINE] = acc3
	o[O_SPRUCE] = acc4
	o[O_ROCK] = acc5
	o[O_DRY] = acc6
	o[O_MOSS] = acc7
	o[O_ROUGH] = acc8


## One landform kind's relief (m) at a point, for amplitude `a` and scale `sc` (m). Pure; no fade.
func _lf_shape(q: int, x: float, z: float, a: float, sc: float) -> float:
	var f := 1.0 / sc
	if q == LF_MESA:
		# Flat-topped tables over a talus apron, buttes standing higher on the tables' cores.
		var n := _fb(x * f + 17.3, z * f - 8.1, 3, 401)
		var cap := _lfk[K_MESA_CAP]
		var butte := _lfk[K_MESA_BUTTE]
		return a * (_ss(cap - 0.09, cap - 0.01, n) * 0.12 + _ss(cap - 0.01, cap + 0.015, n) * 0.53 + _ss(butte, butte + 0.02, n) * 0.35)
	if q == LF_CANYON:
		# Flat floors some tens of metres wide between steep walls, along a noise's middle line; shallowing out in
		# places, so a canyon can be walked into and out of.
		var r := absf(_fb(x * f - 3.3, z * f + 5.9, 3, 419) * 2.0 - 1.0)
		var fl := _lfk[K_CANYON_FLOOR]
		var deep := _ss(0.25, 0.6, _vnoise(x * f * 0.5 + 2.1, z * f * 0.5 - 7.7, seed_val + 421))
		return -a * (1.0 - _ss(fl, fl + _lfk[K_CANYON_WALL], r)) * deep
	if q == LF_DUNE:
		# Long ridges across the wind: a long gentle back, a short steep slip face downwind; crests wander and rise
		# and fall along their length.
		var u := (x * _lfk[K_WIND_X] + z * _lfk[K_WIND_Z]) * f + (_fb(x * 0.0041 + 3.0, z * 0.0041 - 6.0, 2, 433) - 0.5) * 3.0
		var fr := u - floorf(u)
		var sl := _lfk[K_DUNE_SLIP]
		var p := 0.0
		if fr < sl:
			p = _ss(0.0, sl, fr)
		else:
			p = 1.0 - _ss(sl, 1.0, fr)
		var m := 0.35 + 0.65 * _vnoise(x * 0.013 - 4.4, z * 0.013 + 1.7, seed_val + 437)
		return a * m * p
	if q == LF_CRAG:
		# Ridged noise, cubed: knife-edge aretes between hollows, a finer set of crags on them.
		var r1 := 1.0 - absf(_fb(x * f + 5.5, z * f - 2.2, 4, 443) * 2.0 - 1.0)
		var r2 := 1.0 - absf(_fb(x * f * 2.3 - 1.1, z * f * 2.3 + 4.4, 3, 449) * 2.0 - 1.0)
		return a * (r1 * r1 * r1 * 0.8 + r2 * r2 * r2 * r1 * 0.35)
	if q == LF_TOR:
		# Steep-sided stacks where a noise peaks, a second tier on the highest.
		var n := _vnoise(x * f + 9.9, z * f - 3.1, seed_val + 451)
		var th := _lfk[K_TOR]
		var n2 := _vnoise(x * f * 3.1 - 2.0, z * f * 3.1 + 8.0, seed_val + 453)
		# Joints: the stack's outline breaks into blocks and clefts; a clean contour stood like a tiered cake.
		var n3 := _vnoise(x * f * 6.7 + 4.0, z * f * 6.7 - 6.0, seed_val + 455)
		var m := n + (n2 - 0.5) * 0.13 + (n3 - 0.5) * 0.08
		var up := _ss(th, th + 0.05, m) * (0.55 + 0.45 * n2) + _ss(th + 0.09, th + 0.12, m + (n3 - 0.5) * 0.06) * (0.3 + 0.4 * n3)
		if not broken_sides:
			return a * up
		# A stack rises no higher than its own breadth carries: a dome over the broad noise caps it, as steep in metres in every land.
		# Where the noise only just passed the threshold there stood a spike instead, and a tree on its tip.
		var dome := TOR_DOME * sc / a * maxf(n + (n2 - 0.5) * 0.13 - th, 0.0)
		if up <= 0.0 or dome <= 0.0:
			return 0.0
		var up2 := up * up
		var dome2 := dome * dome
		return a * (up * dome / sqrt(sqrt(up2 * up2 + dome2 * dome2)))
	if q == LF_HOLLOW:
		var n := _vnoise(x * f - 6.6, z * f + 2.4, seed_val + 457)
		return -a * _ss(0.55, 0.85, n)
	if q == LF_HUMMOCK:
		var n := _vnoise(x * f + 1.3, z * f + 7.1, seed_val + 461)
		return a * _ss(0.35, 0.75, n)
	if q == LF_CONE:
		# A cone in some cells of a `sc` grid, a crater in its top; each stands inside its own cell.
		var gx := x * f
		var gz := z * f
		var ci := floorf(gx)
		var cj := floorf(gz)
		var ii := int(ci)
		var jj := int(cj)
		if _hash2(ii, jj, seed_val + 467) >= _lfk[K_CONE_CHANCE]:
			return 0.0
		var dx := gx - (ci + 0.5 + (_hash2(ii, jj, seed_val + 469) - 0.5) * 0.24)
		var dz := gz - (cj + 0.5 + (_hash2(ii, jj, seed_val + 471) - 0.5) * 0.24)
		var rr := 0.26 + 0.1 * _hash2(ii, jj, seed_val + 473)
		var cq := sqrt(dx * dx + dz * dz) / rr
		if cq >= 1.0:
			return 0.0
		var cr := _lfk[K_CRATER]
		var hg := a * (0.6 + 0.4 * _hash2(ii, jj, seed_val + 479))
		if cq < cr:
			var u2 := cq / cr
			return hg - hg * _lfk[K_CRATER_DEPTH] * (1.0 - u2 * u2)
		return hg * _ss(0.0, 1.0, (1.0 - cq) / (1.0 - cr))
	if q == LF_LAVA:
		var v := _vnoise(x * f + 4.2, z * f - 9.3, seed_val + 481)
		var w2 := _vnoise(x * f * 2.3 - 7.0, z * f * 2.3 + 1.0, seed_val + 483)
		return a * (_ss(0.35, 0.65, v) * 0.6 + _ss(0.4, 0.6, w2) * 0.4)
	if q == LF_CLIFF:
		# One long scarp along a noise's middle contour.
		var n := _fb(x * f - 8.8, z * f + 3.3, 2, 487)
		return a * _ss(0.48, 0.52, n)
	return 0.0


## Lakes and pools: a flat water level over a bowl, a low rim round it so the water never stands above dry ground.
## Fills o[O_WATER] and folds the shore's distance into o[O_EDGE] (so shores take the river's sand, silt and reeds).
func _basins(x: float, z: float, h: float, o: PackedFloat64Array) -> float:
	for l in range(0, _lakes.size(), LAKE_N):
		var dx := x - _lakes[l]
		var dz := z - _lakes[l + 1]
		var rad := _lakes[l + 2]
		var d2 := dx * dx + dz * dz
		var ro := rad * 1.3
		var rs := ro + 8.0
		if d2 >= rs * rs:
			continue
		var r := sqrt(d2)
		if r >= ro:
			# Past the rim the ground eases down from it, never under the water beside it.
			var sk := _lakes[l + 3] + 0.3 - (r - ro) * 0.5
			if h < sk:
				h = sk
		else:
			var re := rad * (0.8 + 0.4 * _vnoise(x * 0.031 + 3.3, z * 0.031 - 1.1, seed_val + 491))
			var lv := _lakes[l + 3]
			if r < re:
				var bot := lv - _lakes[l + 4] * (1.0 - _ss(0.45, 1.0, r / re))
				if h > bot:
					h = bot
			elif h < lv + 0.3:
				h = lv + 0.3
			o[O_WATER] = lv
			if r - re < o[O_EDGE]:
				o[O_EDGE] = r - re
	var in_mire := false
	if _lfk[K_MIRE_MAX] > 0.0:
		# A mire: one wide sheet of shallow water in a cell of the mire grid, broken by hummock islands.
		var mc := _lfk[K_MIRE_CELL]
		var mi := floorf(x / mc)
		var mj := floorf(z / mc)
		var mii := int(mi)
		var mjj := int(mj)
		var mg := _hash2(mii, mjj, seed_val + 511)
		if mg < _lfk[K_MIRE_MAX]:
			var mx := (mi + 0.3 + 0.4 * _hash2(mii, mjj, seed_val + 513)) * mc
			var mz := (mj + 0.3 + 0.4 * _hash2(mii, mjj, seed_val + 515)) * mc
			var qx := x - mx
			var qz := z - mz
			var mlim := mc * 0.3
			var md2 := qx * qx + qz * qz
			var mbx := maxf(absf(mx) - HALF_B, 0.0)
			var mbz := maxf(absf(mz) - HALF_B, 0.0)
			if md2 < mlim * mlim and absf(mx) <= half - 160.0 and absf(mz) <= half - 160.0 and mbx * mbx + mbz * mbz >= BLEND_MAX_M * BLEND_MAX_M:
				var mcen := _pool_centre(mx, mz)
				if pool_lean > 0.0 and _sea_near(mx, mz, POOL_SEA_M + mlim):
					mcen[3] = 0.0
				if mcen[3] > mg:
					var mrim := _lfk[K_POOL_RIM]
					var mrad := mcen[4] / mcen[3]
					if mrad * 1.25 > mlim - mrim * 2.0:
						mrad = (mlim - mrim * 2.0) / 1.25
					var mro := mrad * 1.25
					var mre := mrad * (0.75 + 0.5 * _vnoise(x * 0.045 + 7.7, z * 0.045 - 3.9, seed_val + 517))
					var mlv := floorf(mcen[2] * 4.0) * 0.25
					var mr := sqrt(md2)
					if mr < mro + mrim * 2.0:
						in_mire = true
						if pool_lean > 0.0 and mr >= mre:
							h = minf(h, mlv + 0.25 + (mr - mre) * POOL_BANK)
					if mr < mre:
						var isl := _vnoise(x * 0.11 + 5.1, z * 0.11 - 2.3, seed_val + 519) * 0.7 + _vnoise(x * 0.31 - 1.4, z * 0.31 + 6.6, seed_val + 521) * 0.3
						var th := _lfk[K_MIRE_ISLE]
						if isl > th:
							h = mlv + 0.1 + (isl - th) * 3.0
						else:
							var mbot := mlv - _lfk[K_MIRE_DEPTH] * (1.0 - _ss(0.7, 1.0, mr / mre))
							if h > mbot:
								h = mbot
						o[O_WATER] = mlv
						if mr - mre < o[O_EDGE]:
							o[O_EDGE] = mr - mre
					elif mr < mro + mrim:
						if h < mlv + 0.25:
							h = mlv + 0.25
						o[O_WATER] = mlv
						if mr - mre < o[O_EDGE]:
							o[O_EDGE] = mr - mre
					elif mr < mro + mrim * 2.0:
						var msk := mlv + 0.25 - (mr - mro - mrim) * 0.5
						if h < msk:
							h = msk
	if _lfk[K_POOL_MAX] <= 0.0 or in_mire:
		return h
	# Pools: at most one in a cell of the pool grid, wholly inside it; whether it is there, how big and how high its
	# water stands are read at its centre, so every point of a pool agrees.
	var pc := _lfk[K_POOL_CELL]
	var ci := floorf(x / pc)
	var cj := floorf(z / pc)
	var ii := int(ci)
	var jj := int(cj)
	var gate := _hash2(ii, jj, seed_val + 495)
	if gate >= _lfk[K_POOL_MAX]:
		return h
	var cx := (ci + 0.3 + 0.4 * _hash2(ii, jj, seed_val + 497)) * pc
	var cz := (cj + 0.3 + 0.4 * _hash2(ii, jj, seed_val + 499)) * pc
	var px := x - cx
	var pz := z - cz
	var lim := pc * 0.3
	var pd2 := px * px + pz * pz
	if pd2 >= lim * lim:
		return h
	if absf(cx) > half - 160.0 or absf(cz) > half - 160.0:
		return h
	var cbx := maxf(absf(cx) - HALF_B, 0.0)
	var cbz := maxf(absf(cz) - HALF_B, 0.0)
	if cbx * cbx + cbz * cbz < BLEND_MAX_M * BLEND_MAX_M:
		return h
	var c := _pool_centre(cx, cz)
	# Pools gather in clumps (a density that wanders over some 90 m) and differ in size and outline.
	if c[0] * (0.3 + 1.4 * _vnoise(cx * 0.011 + 1.7, cz * 0.011 - 4.2, seed_val + 501)) <= gate:
		return h
	var rim := _lfk[K_POOL_RIM]
	var rad2 := c[1] / c[0] * (0.55 + 0.7 * _hash2(ii, jj, seed_val + 503))
	if rad2 * 1.25 > lim - rim * 2.0:
		rad2 = (lim - rim * 2.0) / 1.25
	if pool_lean > 0.0:
		if _sea_near(cx, cz, POOL_SEA_M + lim):
			return h
		var q := rad2 * 1.25 + rim
		var off := absf(_pool_ground(cx - q, cz, c[5]) - c[2])
		off = maxf(off, absf(_pool_ground(cx + q, cz, c[5]) - c[2]))
		off = maxf(off, absf(_pool_ground(cx, cz - q, c[5]) - c[2]))
		off = maxf(off, absf(_pool_ground(cx, cz + q, c[5]) - c[2]))
		if off > pool_lean:
			rad2 = rad2 * (pool_lean / off)
			if rad2 < POOL_LEAST_M:
				return h
	var ro2 := rad2 * 1.25
	var re2 := rad2 * (0.75 + 0.5 * _vnoise(x * 0.23 + 2.2, z * 0.23 - 6.1, seed_val + 505))
	var lv2 := floorf(c[2] * 4.0) * 0.25
	var r2 := sqrt(pd2)
	if pool_lean > 0.0 and r2 >= re2 and r2 < ro2 + rim * 2.0:
		h = minf(h, lv2 + 0.25 + (r2 - re2) * POOL_BANK)
	if r2 < re2:
		var bot2 := lv2 - _lfk[K_POOL_DEPTH] * (1.0 - _ss(0.3, 1.0, r2 / re2))
		if h > bot2:
			h = bot2
	elif r2 < ro2 + rim:
		if h < lv2 + 0.25:
			h = lv2 + 0.25
	elif r2 < ro2 + rim * 2.0:
		# Past the rim the ground eases down from it, never under the water beside it.
		var sk2 := lv2 + 0.25 - (r2 - ro2 - rim) * 0.5
		if h < sk2:
			h = sk2
		return h
	else:
		return h
	o[O_WATER] = lv2
	if r2 - re2 < o[O_EDGE]:
		o[O_EDGE] = r2 - re2
	return h


## A pool's or a mire's centre: [pool density, pool density x radius, the ground's height without landforms, mire
## density, mire density x radius], or densities 0 where a road,
## the river or a hamlet's pad is too near for a pool.
func _pool_centre(cx: float, cz: float) -> PackedFloat64Array:
	var out := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var o := PackedFloat64Array()
	o.resize(O_N)
	_river(cx, cz, o)
	if o[O_EDGE] < _lfk[K_RIV1]:
		return out
	_road(cx, cz, o)
	if o[O_ROAD] < _lfk[K_ROAD1]:
		return out
	for p in range(0, _pads.size(), 4):
		var qx := cx - _pads[p]
		var qz := cz - _pads[p + 1]
		var rr := _pads[p + 2] + 26.0
		if qx * qx + qz * qz < rr * rr:
			return out
	if _rise(cx, cz) > 1.0:
		return out                        # no pools on the mountains' shoulders
	_country(cx, cz, o)
	var meso := _fb(cx * 0.0071 + 41.0, cz * 0.0071 - 23.0, 3, 211) - 0.5
	var med := _fb(cx * 0.019 + 7.4, cz * 0.019 - 5.2, 3, 229) - 0.5
	var fine := _fb(cx * 0.048 - 1.8, cz * 0.048 + 9.1, 2, 253) - 0.5
	out[0] = o[O_PA]
	out[1] = o[O_PS]
	out[2] = _elev(cx, cz) + o[O_ROUGH] * (meso * 6.0 + med * 2.4) + fine * 0.35
	# Beside the river the ground stands on its floor (`_height`): a pool's water with it.
	if not _floor.is_empty():
		out[2] = maxf(out[2], _lattice(_floor, _en, _eorg, _ecell, cx, cz))
	out[3] = o[O_MA]
	out[4] = o[O_MS]
	out[5] = o[O_ROUGH]
	if pool_lean > 0.0:
		out[2] = _pool_ground(cx, cz, out[5])
	return out


## The ground a pool is laid into (`pool_lean`): `_height`'s without landforms, as the great water has shaped it.
func _pool_ground(x: float, z: float, rough: float) -> float:
	var meso := _fb(x * 0.0071 + 41.0, z * 0.0071 - 23.0, 3, 211) - 0.5
	var med := _fb(x * 0.019 + 7.4, z * 0.019 - 5.2, 3, 229) - 0.5
	var fine := _fb(x * 0.048 - 1.8, z * 0.048 + 9.1, 2, 253) - 0.5
	var g := _elev(x, z) + rough * (meso * 6.0 + med * 2.4) + fine * 0.35
	if not _floor.is_empty():
		g = maxf(g, _lattice(_floor, _en, _eorg, _ecell, x, z))
	if not _gw.is_empty():
		var gf := PackedFloat64Array()
		gf.resize(GreatWater.T_N)
		var ge := GreatWater.edge(_gw, _gwt, x, z, gf)
		if ge < GreatWater.NEAR_M:
			g = GreatWater.shape(_gw, gf, g, ge, _vnoise(x * 0.022 + 6.1, z * 0.022 - 2.9, seed_val + 601), _vnoise(x * 0.09 - 4.4, z * 0.09 + 1.3, seed_val + 603), 1.0)
	return g


func _sea_near(x: float, z: float, m: float) -> bool:
	if _gw.is_empty():
		return false
	var gf := PackedFloat64Array()
	gf.resize(GreatWater.T_N)
	return GreatWater.edge(_gw, _gwt, x, z, gf) < m


## Has the ground at a point changed since the country had shape `v`? Every change of shape says here where; one that says nothing
## may be anywhere. ValleyWorld.settled asks when a journey is opened that was saved on an older shape.
func moved_since(_x: float, _z: float, v: int) -> bool:
	return v < VERSION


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
	var crag := 0.0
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
		var amp := minf((outer - inner) * 0.5, CRAG_M)
		var rough := _ss(CRAG_ALONG0, CRAG_ALONG1, along) * _ss(WALL_M, WALL_M + 80.0, out) if broken_sides else 0.0
		if rough > 0.0 and lat > inner and lat < outer + amp * 1.3:
			# One smooth sheet with a ruled upper edge, a kilometre long, is no mountain's side.
			lat += (_fb(x * 0.0115 + 3.3, z * 0.0115 - 7.1, 3, 397) - 0.5) * 2.6 * amp * rough * _ss(inner, inner + (outer - inner) * 0.3, lat)
		var wide := (1.0 - _ss(inner, outer, lat)) * _ss(-140.0, -60.0, along)
		var v := wide * strength
		if v > gap:
			gap = v
			crag = rough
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
	var up := (first + alpine) * (1.0 - gap)
	var side := crag * _ss(0.02, 0.18, gap) * (1.0 - _ss(0.82, 0.98, gap))
	if side > 0.0:
		var bn := (up + (_vnoise(x * 0.0061 + 2.9, z * 0.0061 - 3.7, seed_val + 409) - 0.5) * 34.0) / BENCH_M
		var bf := bn - floorf(bn)
		up = maxf(up + (_ss(0.30, 0.95, bf) - bf) * BENCH_M * 0.75 * side, 0.0)
	return up + scarp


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
	var rise := _rise(x, z)
	# The great water's shore: no mountain stands in it, nor close over its strand, but where the shore is a fjord's.
	var ge := GreatWater.FAR_M
	var by_shore := 1.0                    # its shore has a shape of its own: no field's benches, tors or river terraces run down into it
	var gf := PackedFloat64Array()
	if not _gw.is_empty():
		gf.resize(GreatWater.T_N)
		ge = GreatWater.edge(_gw, _gwt, x, z, gf)
		if ge < 460.0:
			rise *= _ss(40.0 - 30.0 * gf[GreatWater.T_FJORD], 460.0, ge)
		by_shore = _ss(50.0, 190.0, ge)
	o[O_RISE] = rise
	# The biome's landforms, faded out by roads, the river, pads, the mountains' shoulders and over the skirt.
	var lf_on := _lfk[K_LF_ON] > 0.0
	var road_fade := 1.0
	if lf_on:
		_road(x, z, o)
		road_fade = _ss(_lfk[K_ROAD0], _lfk[K_ROAD1], o[O_ROAD])
		# On the mountains' shoulders the slope is relief enough: a tor or a crag at full height there was a wall of
		# blocks (7 m in 2 m).
		var lf_fade := road_fade * _ss(_lfk[K_RIV0], _lfk[K_RIV1], edge) * (1.0 - pad) * t * (1.0 - (1.0 - _lfk[K_RISE_KEEP]) * _ss(_lfk[K_RISE0], _lfk[K_RISE1], rise)) * by_shore
		if o[O_CA] > 0.0:
			# A mesa's cap rock lies level whatever the plain under it does: the ground under the cap goes in ledges.
			var cl := _lfk[K_MESA_LEDGE]
			var crel := h / cl
			var ck := floorf(crel)
			var cth := (ck + _ss(0.86, 1.0, crel - ck)) * cl
			h = h + (cth - h) * (o[O_CA] * lf_fade)
		h += o[O_LF] * lf_fade
		if o[O_BA] > 0.0:
			# Field terraces: the hillside cut into level benches of `step` metres, a short bank between each.
			var bst := o[O_BS] / o[O_BA]
			var bw := o[O_BA] * lf_fade
			var brel := h / bst
			var bk := floorf(brel)
			var bth := (bk + _ss(0.7, 1.0, brel - bk)) * bst
			h = h + (bth - h) * bw
	# The climb to the mountains past the bounds.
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
		if lf_on and o[O_TA] > 0.0:
			# Terraces up the valley's sides: flat treads and short risers above the river's surface.
			var st := o[O_TS] / o[O_TA]
			var tw := o[O_TA] * _ss(6.0, 12.0, edge) * (1.0 - _ss(30.0, RIVER_REACH_M, edge)) * road_fade * (1.0 - pad) * t * by_shore
			var rel := (h - s) / st
			var kq := floorf(rel)
			var th := s + (kq + _ss(0.62, 1.0, rel - kq)) * st
			h = h + (th - h) * tw
		var keep := s + 0.7 - maxf(edge - 10.0, 0.0) * 0.2
		if h < keep:
			h = keep
		# Banks that lie back here and stand up there, 3 to 13 m wide, so the river is no canal between two walls; and a
		# waterline that wanders in by up to 2.6 m (never out: bridges and fords keep their span).
		var lie := 3.0 + 10.0 * _ss(0.3, 0.7, _vnoise(x * 0.021 + 2.7, z * 0.021 - 8.3, seed_val + 571))
		if edge < lie and h > s + 0.7:
			h = s + 0.7 + (h - s - 0.7) * _ss(-1.0, lie, edge)
		var bar := maxf(_vnoise(x * 0.085 - 3.1, z * 0.085 + 6.4, seed_val + 573) - 0.42, 0.0) * 4.5
		if edge < 12.0:
			var level := _level_f(s)
			o[O_WATER] = level
			if edge < BANK_M:
				var bed := level - depth
				h = bed + (h - bed) * _ss(-o[O_HW] * 0.5 - bar, BANK_M - bar, edge)
	if lf_on and pool_lean <= 0.0:
		h = _basins(x, z, h, o)
	if ge < GreatWater.NEAR_M:
		var n1 := _vnoise(x * 0.022 + 6.1, z * 0.022 - 2.9, seed_val + 601)
		h = GreatWater.shape(_gw, gf, h, ge, n1, _vnoise(x * 0.09 - 4.4, z * 0.09 + 1.3, seed_val + 603), _ss(0.0, 14.0, edge))
		if ge < 8.0 or gf[GreatWater.T_MARSH] > 0.4 and ge < 95.0 and h < float(_gw[GreatWater.G_LEVEL]):
			o[O_WATER] = float(_gw[GreatWater.G_LEVEL])
		if ge < o[O_EDGE]:
			o[O_EDGE] = ge
		# A beach's sand: dryness over 1 (RegionPageField._page_material); no wood stands on it.
		var strand := gf[GreatWater.T_BEACH] * _ss(-6.0, 0.0, ge) * (1.0 - _ss(34.0, 62.0, ge))
		o[O_DRY] = o[O_DRY] + (3.0 - o[O_DRY]) * strand
		if ge > 0.0:                          # bare rock on a cliff's edge, scree on a fjord's fans
			o[O_ROCK] = o[O_ROCK] + (1.0 - o[O_ROCK]) * (gf[GreatWater.T_CLIFF] * (1.0 - _ss(14.0, 30.0, ge)) + 0.6 * gf[GreatWater.T_FJORD] * GreatWater.scree(n1) * (1.0 - _ss(26.0, 46.0, ge)))
	if lf_on and pool_lean > 0.0:
		h = _basins(x, z, h, o)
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
	if _lfk[K_LF_ON] <= 0.0:
		_road(x, z, o)                    # (with landforms on, _height has read the road)
	# Woods: the biomes' forest in broad stands with glades; none on a pad, thinning on the climb.
	var f := o[O_FOREST]
	var patch := _fb(x * 0.0085 - 3.0, z * 0.0085 + 17.0, 3, 307)
	var w := clampf(f + (patch - 0.5) * 1.6 * (4.0 * f * (1.0 - f) + 0.15), 0.0, 1.0)
	var bare := _ss(50.0, 170.0, o[O_RISE])
	w = w * (1.0 - bare) * (1.0 - o[O_PAD]) * (1.0 - _ss(1.1, 1.7, o[O_DRY]))      # (no wood in a beach's sand)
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
			var water: Variant = session.get("great_water")
			if water is String and String(water) != "":      # the journey's own word; one from before it has none
				over = over.duplicate()
				over["world.great_water"] = String(water)
			var rows: Array = (ch as Object).call(&"get_settlements")
			var lay := RegionLay.register(session)            # the numbers this journey's country was first laid from
			if lay != null:
				rows = lay.rows(RegionLay.key_of(seed_v, settlement_id), rows)
			var worn: Variant = session.get("home_land")
			var begun: Variant = session.get("country_rev")
			var rev := int(begun) if begun is int else RegionSwitch.NEW_JOURNEYS
			var ground: Variant = session.get("home_land_rev")
			var bed := int(ground) if ground is int else VoxelTerrainField.NEWEST_REV
			var make := func() -> Dictionary: return make_plan(seed_v, rows, settlement_id, over, String(worn) if worn is String else "?", rev, bed)
			var p: Dictionary = lay.plan(RegionLay.key_of(seed_v, settlement_id), make) if lay != null else make.call()
			if not p.has("error"):
				if RegionSwitch.first(rev):                    # what lies behind its mouths is drawn as it was then (SiteDungeonRoster.rows_of)
					for site: Dictionary in p.get("sites", []):
						site["first"] = true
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
	if is_instance_valid(native):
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
	if is_instance_valid(native) and not inside:
		return native.call(&"heights", xs, zs)
	var out := PackedFloat64Array()
	out.resize(xs.size())
	for k in xs.size():
		out[k] = design_height(xs[k], zs[k])
	return out


## sample_height at many points in one call: the same answers.
func sample_heights(xs: PackedFloat64Array, zs: PackedFloat64Array) -> PackedFloat64Array:
	var out := design_heights(xs, zs)
	for k in xs.size():
		if _pad_box.has_point(Vector2(xs[k], zs[k])):
			out[k] = pads_height(xs[k], zs[k], out[k])
	return out


## How far a hamlet's pad levels the ground here, 0..1: o[O_PAD] of `_height` (the same sum), for whoever asks nothing else.
func pad_weight(x: float, z: float) -> float:
	var pad := 0.0
	for p in range(0, _pads.size(), 4):
		var px := x - _pads[p]
		var pz := z - _pads[p + 1]
		var r := _pads[p + 2]
		var d2 := px * px + pz * pz
		if d2 < (r + 26.0) * (r + 26.0):
			pad = maxf(pad, 1.0 - _ss(r, r + 26.0, sqrt(d2)))
	return pad


## The far ring samples the same ground: it climbs from the bounds on, out to the horizon. (The design's own: a
## farmstead's yard is a few far-ring cells at most and is not drawn there.) Toward its end the ring's ground is held
## over a rim, RIM_Y and more: a gorge or a pass that ran out low to the ring's end left a slot through which a viewer
## on high ground looked down past the end of the world. The rim (`rim_y`, `_setup_rim`) is higher than any ground inside
## the unseen wall, so every sight line from ground a player can stand on ends on ground (region_shape_measure sky=1). Nothing changes within RIM_FROM_M of the
## open pages, so the ring still meets them without a step.
func sample_vista_height(x: float, z: float) -> float:
	var h := design_height(x, z)
	var d := maxf(absf(x), absf(z)) - ext
	if not _gw.is_empty():
		d *= _ss(60.0, 700.0, great_edge(x, z))          # over the great water the world ends in open water and haze
	if d > RIM_FROM_M:
		# Peaks and saddles stand on it, so that the end of the world has a mountain's outline and never a wall's.
		var ridge := 1.0 - absf(2.0 * _fb(x * 0.0052 - 3.1, z * 0.0052 + 8.4, 3, 389) - 1.0)
		var rim := _ss(RIM_FROM_M, RIM_FULL_M, d) * (rim_y + 70.0 * _fb(x * 0.0031 + 1.7, z * 0.0031 - 6.2, 2, 383) + RIM_PEAK_M * ridge * ridge)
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


var pad_cells := {}                   # RegionPageField.pad_index of site_pads


func index_site_pads() -> void:
	_pad_box = Rect2()
	pad_cells = RegionPageField.pad_index(site_pads)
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
	var on_way := false                                # a way is the topmost thing here: it stands at the mean of its pads (RegionPageField._ways)
	var sw := 0.0
	var sy := 0.0
	var lx := (floorf((floorf(x * 4.0) + 0.5) * 0.5) + 0.5) * 0.5
	var lz := (floorf((floorf(z * 4.0) + 0.5) * 0.5) + 0.5) * 0.5
	for k in range(0, hit.size(), 3):
		var p := int(hit[k])
		h = lerpf(site_pads[p + 3], h, hit[k + 1])
		unit1 = unit1 or hit[k + 2] > 0.0
		if hit[k + 2] > 0.0:
			on_way = RegionPageField.is_way(site_pads, p)
			if on_way:
				var w := RegionPageField.way_weight(Vector2(lx - site_pads[p], lz - site_pads[p + 1]).length(), site_pads[p + 2])
				sw += w
				sy += w * site_pads[p + 3]
	if on_way:
		h = sy / sw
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


## The bed of a road at `p` as it is drawn and trodden: the cells stand in quarter metres and a way is graded over the three
## metres round (VoxelTerrainMesher._road_grade), so what lies on it must take that height, not the plan's. INF off a road.
func graded_bed(p: Vector2) -> float:
	var o := PackedFloat64Array()
	o.resize(O_N)
	var sum := 0.0
	var n := 0
	for i in 7:
		for j in 7:
			var q := p + Vector2(float(i) - 3.0, float(j) - 3.0) * 0.46
			_road(q.x, q.y, o)
			if o[O_ROAD] < 0.9:
				sum += roundf(o[O_BED] * 4.0) * 0.25
				n += 1
	return sum / float(n) if n > 0 else INF


## Is the ground at (x, z) a way (a road's bed, or a town's street laid as one), and how high: [is, height].
func way_at(x: float, z: float) -> Array:
	x = floorf(x * 4.0) * 0.25 + 0.125                 # the cell it falls in, as the ground is made
	z = floorf(z * 4.0) * 0.25 + 0.125
	var hit := _pads_at(x, z)
	for k in range(0, hit.size(), 3):                   # as RegionPageField._ways: whatever lies over the street, its cells are way
		var p := int(hit[k])
		if RegionPageField.is_way(site_pads, p) and Vector2(x - site_pads[p], z - site_pads[p + 1]).length() < RegionPageField.smooth_r(site_pads, p):
			return [true, sample_height(x, z)]
	var o := PackedFloat64Array()
	o.resize(O_N)
	_road(x, z, o)
	return [true, o[O_BED]] if o[O_ROAD] < 0.9 else [false, sample_height(x, z)]      # sample_height is the hill, not the road's bed on it


## A way's height at `p` as it is drawn and trodden, streets included: the mean of its quarter-metre cells three metres round.
func graded_way(p: Vector2) -> float:
	var sum := 0.0
	var n := 0
	for i in 7:
		for j in 7:
			var here := way_at(p.x + (float(i) - 3.0) * 0.46, p.y + (float(j) - 3.0) * 0.46)
			if bool(here[0]):
				sum += roundf(float(here[1]) * 4.0) * 0.25
				n += 1
	return sum / float(n) if n > 0 else INF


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
	if int(pad_cells.get("n", -1)) != site_pads.size():
		index_site_pads()                       # pads laid since (a test's, a tool's)
	for p: int in pad_cells.get(Vector2i(int(floor(x / RegionPageField.PAD_CELL)), int(floor(z / RegionPageField.PAD_CELL))), PackedInt32Array()):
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
	if not _gw.is_empty() and great_edge(x, z) < 0.0:
		return float(_gw[GreatWater.G_LEVEL])
	var o := PackedFloat64Array()
	o.resize(O_N)
	_river(x, z, o)
	if o[O_EDGE] < 12.0:
		return _level_f(o[O_S])
	if maxf(absf(x), absf(z)) <= HALF_B:
		return NO_WATER
	# A lake or a pool: the design node's own water (the kernel's when it is there: the same bits).
	if is_instance_valid(native):
		var nv: PackedFloat64Array = native.call(&"node_values", x, z)
		return nv[O_WATER + 1]
	_height(x, z, o)
	return o[O_WATER]


## [distance to the nearest water's edge (the river's bank, or a lake's shore), the river's half width there].
func _query_river_info(x: float, z: float) -> Vector2:
	var o := PackedFloat64Array()
	o.resize(O_N)
	_river(x, z, o)
	var e := o[O_EDGE]
	for l in range(0, _lakes.size(), LAKE_N):
		var dl := Vector2(x - _lakes[l], z - _lakes[l + 1]).length() - _lakes[l + 2] * 1.2
		e = minf(e, dl)
	if not _gw.is_empty():
		e = minf(e, great_edge(x, z))
	return Vector2(e, o[O_HW])


## Is no water within `m` metres of here, nor any standing on it: `_query_river_info` says `m` or more and `water_at` none. For whoever asks
## thousands of points. The kernel's edge is the river's or a pool's, whichever is nearer: where it is far enough the river is too.
func is_dry(x: float, z: float, m: float) -> bool:
	if is_instance_valid(native) and maxf(absf(x), absf(z)) > HALF_B:
		var nv: PackedFloat64Array = native.call(&"node_values", x, z)
		if nv[O_WATER + 1] > NO_WATER:
			return false
		if nv[O_EDGE + 1] >= maxf(m, 12.0):
			for l in range(0, _lakes.size(), LAKE_N):
				if Vector2(x - _lakes[l], z - _lakes[l + 1]).length() - _lakes[l + 2] * 1.2 < m:
					return false
			return true
	return _query_river_info(x, z).x >= m and water_at(x, z) <= NO_WATER


## Metres to the great water's shoreline, negative on the water; GreatWater.FAR_M in a country without one. True out to its far haze,
## two kilometres and more past the pages.
func great_edge(x: float, z: float) -> float:
	if _gw.is_empty():
		return GreatWater.FAR_M
	var form := PackedFloat64Array()
	form.resize(GreatWater.T_N)
	return GreatWater.edge(_gw, _gwt, x, z, form)


## The shore at a place, for what dresses it: {edge (as `great_edge`), form, second (GreatWater.FORM_NAMES), weight (the first's
## share, 1 inside a stretch), high (how tall its rock stands, m)}. {} without a great water.
func shore_at(x: float, z: float) -> Dictionary:
	if _gw.is_empty():
		return {}
	var form := PackedFloat64Array()
	form.resize(GreatWater.T_N)
	var e := GreatWater.edge(_gw, _gwt, x, z, form)
	var a := 0
	var b := -1
	for f in range(1, GreatWater.FORMS):
		if form[GreatWater.T_BEACH + f] > form[GreatWater.T_BEACH + a]:
			b = a
			a = f
		elif b < 0 or form[GreatWater.T_BEACH + f] > form[GreatWater.T_BEACH + b]:
			b = f
	return {"edge": e, "form": GreatWater.FORM_NAMES[a], "second": GreatWater.FORM_NAMES[b], "weight": form[GreatWater.T_BEACH + a], "high": form[GreatWater.T_HIGH]}


func _query_road_info(x: float, z: float) -> Vector2:
	var o := PackedFloat64Array()
	o.resize(O_N)
	_road(x, z, o)
	var out := Vector2(999.0 if o[O_ROAD] >= 99.0 else o[O_ROAD], o[O_KIND])
	if out.x > 0.0:
		for tr: Array in town_roads:
			var e := SettlementPlanner.seg_dist(Vector2(x, z), tr[0], tr[1]) - float(tr[2])
			if e < out.x and e < 14.0:
				out = Vector2(e, float(tr[3]))
	return out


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


## Every deck one can stand on over water.
func decks() -> Array:
	return bridges if jetties.is_empty() else bridges + jetties


## Deck height (m) of a region bridge or a jetty over a point, or -INF.
func deck_y_at(x: float, z: float) -> float:
	for bg: Dictionary in decks():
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
	return o[O_FOREST] * (1.0 - cleared(x, z))


# ---- a town's clearing (the wide country): its people have cut the woods back round the wall, and along the last stretch of highroad, so
# that the town is seen from afar, over fields and between trees that stand back, and not first at its gate.
const LANE_CELL_M := 64.0
const LANE_STEP_M := 8.0
var _clearings: Array = []            # [middle, reach of its ground, its outline, how far the woods stand back]
var _lanes := {}                      # Vector2i (LANE_CELL_M) -> Array of points of a highroad near its town
var _clear_box := Rect2()             # where any of it can matter


## Once the towns are laid (RegionSites.plan), before anything is set among them.
func _setup_clearings() -> void:
	_clearings = []
	_lanes = {}
	_clear_box = Rect2()
	var by: Dictionary = (plan.get("wide", {}) as Dictionary).get("clearing", {})
	if by.is_empty():
		return
	var part := {}
	for h: Dictionary in plan["hamlets"]:
		part[String(h["id"])] = String(h.get("part", ""))
	for rec: Dictionary in settlement_recs:
		var back := float(by.get(part.get(String(rec["hamlet_id"]), ""), 0.0))
		if back <= 0.0:
			continue
		var c: Vector2 = rec["pos"]
		var ground: PackedVector2Array = rec.get("own_ground", PackedVector2Array())
		var reach := 0.0
		for g in ground:
			reach = maxf(reach, g.distance_to(c))
		_clearings.append([c, reach, ground, back])
		var box := Rect2(c, Vector2.ZERO).grow(reach + back * 1.4)
		var lane_m := reach + float(by["lane_m"])
		for rd: Dictionary in plan["roads"]:
			if int(road_kinds.get(String(rd["id"]), 0)) != 1 or bool(rd["basin"]):
				continue
			var pts: PackedVector2Array = rd["points"]
			for i in range(1, pts.size()):
				var n := maxi(int(ceilf(pts[i].distance_to(pts[i - 1]) / LANE_STEP_M)), 1)
				for q in n:
					var p := pts[i - 1].lerp(pts[i], float(q) / float(n))
					if p.distance_to(c) < lane_m:
						(_lanes.get_or_add(Vector2i((p / LANE_CELL_M).floor()), []) as Array).append(p)
						box = box.expand(p)
		_clear_box = box.grow(LANE_CELL_M) if _clear_box.size == Vector2.ZERO else _clear_box.merge(box.grow(LANE_CELL_M))


## How far the woods are cleared at a point, 0..1; 1 in a town and on the first ground round it. Ragged at its edge.
func cleared(x: float, z: float) -> float:
	var p := Vector2(x, z)
	if _clearings.is_empty() or not _clear_box.has_point(p):
		return 0.0
	var rag := _vnoise(x * 0.021 + 5.0, z * 0.021 - 9.0, seed_val + 811) - 0.5
	var out := 0.0
	for t: Array in _clearings:
		var back := float(t[3])
		var d := p.distance_to(t[0]) - float(t[1])
		if d > back * 1.4:
			continue
		var ground: PackedVector2Array = t[2]
		if ground.size() > 2:
			d = 0.0
			if not Geometry2D.is_point_in_polygon(p, ground):
				d = INF
				for i in ground.size():
					d = minf(d, Geometry2D.get_closest_point_to_segment(p, ground[i], ground[(i + 1) % ground.size()]).distance_to(p))
		out = maxf(out, 1.0 - _ss(back * 0.7, back * 1.15, d + rag * back * 0.5))
	if out < 1.0 and not _lanes.is_empty():
		var at := Vector2i((p / LANE_CELL_M).floor())
		var near := INF
		for cz in range(at.y - 1, at.y + 2):
			for cx in range(at.x - 1, at.x + 2):
				if _lanes.has(Vector2i(cx, cz)):
					for q: Vector2 in _lanes[Vector2i(cx, cz)]:
						near = minf(near, q.distance_squared_to(p))
		if near < INF:
			out = maxf(out, 1.0 - _ss(24.0, 46.0, sqrt(near) + rag * 22.0))
	return out


## The biome query of the flora scatter (ValleyLandscapeBuilder.sample_biome's keys), driven by the plan's biomes.
func sample_biome(x: float, z: float) -> Dictionary:
	var o := PackedFloat64Array()
	o.resize(O_N)
	node(x, z, o)
	var t := o[O_COVER]
	var r_edge := o[O_EDGE]
	var rd := o[O_ROAD]
	var bare := cleared(x, z)
	var w := o[O_FOREST] * (1.0 - bare)
	var forest := lerpf(0.03, 0.92, w) * (1.0 - bare)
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
	var dry := minf(o[O_DRY], 1.0)                        # (over 1: a beach's sand)
	var grass := clampf(0.9 - 0.35 * w - 0.2 * maxf(dry, 0.0), 0.2, 0.95)
	var flower := clampf(0.5 - 0.3 * w - 0.25 * dry, 0.05, 0.9)
	var reed := 0.0
	var sea := shore_at(x, z) if r_edge < 18.0 and not _gw.is_empty() else {}
	if not sea.is_empty() and float(sea["edge"]) <= r_edge + 0.01 and String(sea["form"]) != "marsh":
		if r_edge < 4.5:                                  # the great water's own shore: no river's willows and reeds, but fallen blocks under its rock
			forest = 0.0
		if String(sea["form"]) != "beach":
			rock = maxf(rock, 0.9)
	elif r_edge < 4.5:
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
		"copse": lerpf(1.0, clampf(w * 6.0, 0.04, 1.0), t) * (1.0 - bare), "building_clear": o[O_PAD] < 0.5, "grass_weight": grass, "flower_weight": flower, "reed_weight": reed}


## Every biome's weight at a point, 0..1 each (the plan's lattice read through `_country`'s own wander, so the
## weights change exactly where the ground's woods, rock and dryness do). Index = `biome_ids`. Sums to about 1.
## Inside Belorgard's square: the basin biome alone. Pure: any thread, any page.
func biome_weights(x: float, z: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_bk)
	if _bk == 0:
		return out
	if maxf(absf(x), absf(z)) <= HALF_B:
		var bid := String(plan["basin"]["biome"])
		var bi := biome_ids.find(bid)
		out[maxi(bi, 0)] = 1.0
		return out
	var amp := 36.0 + maxf(maxf(absf(x), absf(z)) - half, 0.0) * 0.9
	var wx := x + (_vnoise(x * 0.017 + 13.0, z * 0.017 - 31.0, seed_val + 641) - 0.5) * amp
	var wz := z + (_vnoise(x * 0.017 - 57.0, z * 0.017 + 19.0, seed_val + 643) - 0.5) * amp
	var n := _bn
	var gx := clampf((wx - _borg) / _bcell, 0.0, float(n - 1))
	var gz := clampf((wz - _borg) / _bcell, 0.0, float(n - 1))
	var i0 := mini(int(floor(gx)), n - 2)
	var j0 := mini(int(floor(gz)), n - 2)
	var fx := gx - float(i0)
	var fz := gz - float(j0)
	var o00 := (j0 * n + i0) * _bk
	var o10 := o00 + _bk
	var o01 := ((j0 + 1) * n + i0) * _bk
	var o11 := o01 + _bk
	for b in _bk:
		out[b] = (float(_bio[o00 + b]) * (1.0 - fx) * (1.0 - fz) + float(_bio[o10 + b]) * fx * (1.0 - fz)
			+ float(_bio[o01 + b]) * (1.0 - fx) * fz + float(_bio[o11 + b]) * fx * fz) / 255.0
	return out


## One biome drawn at a point from `biome_weights`, dithered so a border between two biomes interfingers in clumps
## (a stand of one biome's ground reaching into the other's), never along a line. The weights are read after a
## two-scale wander (30 m and 9 m) and the draw is one uniform number per ~10 m clump (cells whose edges wander too):
## a uniform draw keeps the transition as wide as the plan's own blend, where a value-noise draw (which bunches round
## 0.5) would squeeze it into a step. `salt` separates independent draws (ground, trees, cover). Returns an index into
## `biome_ids`, or -1 with no biomes.
func biome_pick(x: float, z: float, salt := 0) -> int:
	var wx := x + (_vnoise(x / 30.0 + 3.0, z / 30.0 - 1.0, seed_val + 4901) - 0.5) * 36.0 \
			+ (_vnoise(x / 9.0 - 6.0, z / 9.0 + 2.0, seed_val + 4903) - 0.5) * 8.0
	var wz := z + (_vnoise(x / 30.0 - 8.0, z / 30.0 + 5.0, seed_val + 4907) - 0.5) * 36.0 \
			+ (_vnoise(x / 9.0 + 4.0, z / 9.0 - 7.0, seed_val + 4909) - 0.5) * 8.0
	var w := biome_weights(wx, wz)
	if w.is_empty():
		return -1
	var tot := 0.0
	for v in w:
		tot += v
	if tot <= 0.0:
		return 0
	const CLUMP := 10.0
	var cx := x + (_vnoise(x / 7.0 + 1.0, z / 7.0 + 9.0, seed_val + 4913) - 0.5) * CLUMP
	var cz := z + (_vnoise(x / 7.0 - 3.0, z / 7.0 - 4.0, seed_val + 4917) - 0.5) * CLUMP
	var u := _hash2(int(floor(cx / CLUMP)), int(floor(cz / CLUMP)), seed_val + 4919 + salt * 7) * tot
	var acc := 0.0
	for b in w.size():
		acc += w[b]
		if u < acc:
			return b
	return w.size() - 1


## The dominant biome's id at a point (the plan's own sampling; the HUD and later lanes ask).
func biome_at(x: float, z: float) -> String:
	if maxf(absf(x), absf(z)) <= HALF_B:
		return String(plan["basin"]["biome"])
	return RegionPlan.dominant_biome_at(plan, x, z)
