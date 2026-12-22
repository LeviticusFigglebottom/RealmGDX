class_name CottageGrammar
extends RefCounted
## The M3 house grammar (docs/COTTAGE_GRAMMAR.md). A building entry of a Chronicle SiteDescriptor plus its
## context (culture, biome, wealth, era) becomes a frozen BuildingPlan; `build` stamps the plan into a world,
## rotated to face its road, and says where the door, floors and stairs are.
##
## Pure and static: no state, no world seed, no player. Every draw flows through canonical RealmRng
## (STREAM_CNT_BUILDING_PLAN), one named stream per decision (SIM_CONTRACT §4.4), so the same entry gives
## the same plan on every machine and every run. Data: data/cultures/<id>.json (architecture),
## data/biomes/<id>.json (settlement block) via canonical DataRoot. Precedence: STRUCTURES §7.1.

const ARCHETYPE_VERSION := 1
const TYPES := [&"cottage", &"longhouse", &"croft", &"townhouse", &"smithy_house", &"shop_house"]
## STRUCTURES types that resolve to one of ours.
const TYPE_ALIASES := {farmstead = &"longhouse", smithy = &"smithy_house", trading_post = &"shop_house",
		general_store = &"shop_house", house = &"cottage", dwelling = &"cottage"}
const CULTURE_ORDER := [&"hearthfolk", &"fjordfolk", &"imperial", &"clanfolk", &"fenfolk", &"steppe_riders",
		&"wellfolk", &"canopy_kin", &"hedgefolk", &"forgefolk", &"goblin_warren"]   # data/cultures/_index.json
const WEALTH := [&"poor", &"common", &"wealthy", &"noble"]
const FACINGS := {south = Vector3i(0, 0, 1), north = Vector3i(0, 0, -1), east = Vector3i(1, 0, 0), west = Vector3i(-1, 0, 0)}
const SETBACK := 20          # voxels from the lot's road edge to the front of the steps (the street apron)
const MARGIN := 6            # voxels kept clear inside the other lot edges

## Type programs: the massing ranges and the household's trade (STRUCTURES §4 rural/urban rows, lite).
const PROGRAM := {
	cottage = {bays_x = [4, 6], bays_z = [3, 4], storeys = {1.0: 0.55, 1.5: 0.35, 2.0: 0.10}, wing = 0.35, t_plan = 0.0,
			lean_to = 0.4, porch = 0.45, jetty = 0.3, close = 0.1, roles = [&"farmer", &"carpenter", &"weaver", &"cooper", &"baker", &"fisher"],
			household = [1, 4]},
	longhouse = {bays_x = [7, 8], bays_z = [3, 3], storeys = {1.0: 0.8, 1.5: 0.2}, wing = 0.0, t_plan = 0.0, lean_to = 0.55,
			porch = 0.25, jetty = 0.0, close = 0.0, roles = [&"farmer", &"farmer", &"fisher"], household = [2, 5]},
	croft = {bays_x = [4, 4], bays_z = [3, 3], storeys = {1.0: 1.0}, wing = 0.0, t_plan = 0.0, lean_to = 0.6, porch = 0.1,
			jetty = 0.0, close = 0.0, roles = [&"farmer"], household = [1, 3], wealth_max = 1, window = &"small"},
	townhouse = {bays_x = [5, 5], bays_z = [3, 4], storeys = {2.0: 1.0}, wing = 0.0, t_plan = 0.0, lean_to = 0.0, porch = 0.35,
			jetty = 0.85, close = 0.6, roles = [&"weaver", &"carpenter", &"cooper", &"baker"], household = [2, 4], urban = true},
	smithy_house = {bays_x = [5, 6], bays_z = [3, 3], storeys = {1.0: 0.55, 1.5: 0.45}, wing = 0.0, t_plan = 0.0, lean_to = 1.0,
			porch = 0.2, jetty = 0.0, close = 0.0, roles = [&"smith"], household = [1, 3]},
	shop_house = {bays_x = [5, 6], bays_z = [3, 4], storeys = {1.5: 0.25, 2.0: 0.75}, wing = 0.0, t_plan = 0.0, lean_to = 0.25,
			porch = 0.3, jetty = 0.6, close = 0.3, roles = [&"shopkeeper"], household = [1, 3], urban = true, shopfront = true},
}

## Data tokens -> palette groups of the `cottage` kit (world/voxel_palette.gd).
const INFILL := {
	plast = &"plast", oak = &"plank", plank = &"plank", logwall = &"logwall", drystone = &"drystone",
	found = &"found", basalt = &"basalt", whitewash = &"whitewash", mud = &"daub", flintwall = &"flint",
	pinebark = &"logwall", daub = &"daub", ashlar = &"ashlar", limewash_ochre = &"ochre", limewash_pink = &"rosewash",
	ochre = &"ochre", rosewash = &"rosewash", bluewash = &"bluewash", brick = &"brick", adobe = &"daub",
	sod = &"turf", sandstone = &"sand", mudbrick = &"daub", limestone = &"whitewash", dstone = &"drystone",
	dtimber = &"doak", obsidian = &"basalt", redrock = &"brick", redpaint = &"rpaint", canvas = &"canvas",
	felt = &"canvas", hide = &"canvas", bamboo = &"plank", fstem = &"plast", bone = &"whitewash",
	char = &"char", quartz = &"whitewash", slab = &"slab", tuff = &"ashlar", tombstone = &"drystone",
	termiteclay = &"daub", tilework = &"ochre", iceblock = &"bluewash", reed = &"reedthatch",
	carved_plank = &"plank", screen = &"plank", stolen_ashlar = &"ashlar",
}
const STONE_INFILL := [&"drystone", &"found", &"basalt", &"flint", &"ashlar", &"brick", &"slab"]
const MASONRY_INFILL := [&"drystone", &"found", &"basalt", &"flint", &"ashlar", &"brick", &"slab", &"sand", &"daub", &"whitewash", &"ochre"]
const FRAME := {
	oak = &"oak", pinebark = &"pinebark", crookbark = &"goak", iron = &"doak", bamboo = &"goak",
	whalebone = &"goak", deadwood = &"goak", palmtrunk = &"wood", wood = &"wood", dtimber = &"doak",
	char = &"char", slag = &"doak", blightbark = &"goak", proproot = &"goak", plank = &"plank",
	bone = &"ashlar", fstem = &"plast",
}
## roof style token -> [builder style, covering group (4 shades in cottage palette), ridge group, pitch bias]
const ROOF := {
	thatch_steep = [&"thatch", &"straw", &"ridge", 0.15], thatch = [&"thatch", &"straw", &"ridge", 0.0],
	thatch_hipped = [&"thatch", &"thatch", &"ridge", 0.0], thatch_roped = [&"thatch", &"thatch", &"ridge", 0.05],
	thatch_ragged = [&"thatch", &"hay", &"ridge", 0.1], reed_thatch = [&"thatch", &"reedthatch", &"straw", 0.1],
	reed = [&"thatch", &"reedthatch", &"straw", 0.1], palm_thatch = [&"thatch", &"reedthatch", &"straw", 0.1],
	palmthatch = [&"thatch", &"reedthatch", &"straw", 0.1], round_thatch_cone = [&"thatch", &"reedthatch", &"straw", 0.15],
	shingle = [&"shingle", &"shingle", &"", 0.0], shingle_warped = [&"shingle", &"shingle", &"", 0.1],
	slate = [&"slate", &"slate", &"sridge", 0.0], stolen_slate = [&"slate", &"slate", &"sridge", 0.0],
	turf = [&"thatch", &"turf", &"moss", -0.1], turf_dome = [&"thatch", &"turf", &"moss", -0.15],
	bark = [&"shingle", &"bark", &"", 0.0], capbrown = [&"shingle", &"bark", &"", 0.0], cap_roof = [&"shingle", &"bark", &"", 0.0],
	tile_terracotta = [&"tile", &"tile", &"tile", -0.1], terracotta = [&"tile", &"tile", &"tile", -0.1],
	stone_slab_low = [&"slate", &"slab", &"slab", -0.2], slab = [&"slate", &"slab", &"slab", -0.2],
	dome = [&"slate", &"slab", &"slab", -0.2], copper_sheet = [&"slate", &"slab", &"slab", -0.2],
	flat_mud = [&"slate", &"slab", &"slab", -0.25], adobe = [&"slate", &"slab", &"slab", -0.25],
	vigas_flat = [&"slate", &"slab", &"slab", -0.25], none = [&"slate", &"slab", &"slab", -0.25],
	canvas_patch = [&"thatch", &"hay", &"ridge", -0.05],
	felt = [&"thatch", &"hay", &"ridge", -0.15], felt_yurt = [&"thatch", &"hay", &"ridge", -0.15],
	hide = [&"thatch", &"hay", &"ridge", -0.1], hide_tent = [&"thatch", &"hay", &"ridge", -0.1],
	crystal_shingle = [&"slate", &"slate", &"sridge", -0.1], ice_dome = [&"slate", &"slate", &"sridge", -0.15],
	iceblock = [&"slate", &"slate", &"sridge", -0.15],
}
const PLINTH := {
	stone_footing = [&"found", &"ashlar"], plinth = [&"ashlar", &"ashlar"], stilts = [&"found", &"ashlar"],
	stilts_shore = [&"found", &"ashlar"], raised_mound = [&"cobble", &"ashlar"],
	dug_in = [&"drystone", &"ashlar"], cliff_cut = [&"ashlar", &"ashlar"], none = [&"found", &"ashlar"],
	chained_isle = [&"ashlar", &"ashlar"],
}
## Door / shutter colour tokens -> 3-shade palette groups (never 2-shade `"paint"` which mixes red+blue).
const COLOUR := {
	paint = &"dpaint", redpaint = &"rpaint", tunic = &"tunic", plank = &"plank", dpaint = &"dpaint",
	rpaint = &"rpaint", tar = &"doak", woad = &"tunic", indigo = &"tunic", madder = &"rpaint",
	hibiscus = &"rpaint", plum = &"rpaint", moss_dye = &"dpaint", saffron = &"ochre",
	brass = &"ochre", copper = &"brick", rust = &"brick",
}

static var _data_cache := {}
static var _data_dir_cache := ""
## Guards the two caches above: plan_for() runs on WorkerThreadPool tasks (VoxelCraftJob grows the valley's
## cottages in parallel), and two threads filling _data_cache at once corrupted it (docs/slice/valley-crash/README.md).
static var _data_lock := Mutex.new()


# =====================================================================================  plan metadata helpers

## Grammar/hamlet metadata attached via Object meta so canonical game/world/plans/building_plan.gd stays untouched.
static func set_plan_meta(p: BuildingPlan, key: StringName, val: Variant) -> void:
	p.set_meta(key, val)


static func get_plan_meta(p: BuildingPlan, key: StringName, default_val: Variant) -> Variant:
	return p.get_meta(key, default_val)


static func plan_role(p: BuildingPlan) -> StringName:
	return StringName(p.get_meta(&"role", &"cottage"))


static func plan_condition(p: BuildingPlan) -> StringName:
	return StringName(p.get_meta(&"condition", &"new"))


static func plan_facing(p: BuildingPlan) -> StringName:
	return StringName(p.get_meta(&"facing", &"south"))


static func plan_era(p: BuildingPlan) -> StringName:
	return StringName(p.get_meta(&"era", &"growth"))


static func plan_generation(p: BuildingPlan) -> int:
	return int(p.get_meta(&"generation", 0))


static func plan_biome(p: BuildingPlan) -> StringName:
	return StringName(p.get_meta(&"biome", &"temperate_meadow"))


static func plan_wealth(p: BuildingPlan) -> int:
	return int(p.get_meta(&"wealth", 1))


static func plan_lot(p: BuildingPlan) -> Rect2i:
	var v: Variant = p.get_meta(&"lot", Rect2i())
	return v if v is Rect2i else Rect2i()


static func plan_shape(p: BuildingPlan) -> StringName:
	return StringName(p.get_meta(&"shape", &"rect"))


static func plan_window_style(p: BuildingPlan) -> StringName:
	return StringName(p.get_meta(&"window_style", &"leaded"))


static func plan_shutter(p: BuildingPlan) -> StringName:
	return StringName(p.get_meta(&"shutter", &"dpaint"))


static func plan_band(p: BuildingPlan) -> Dictionary:
	var v: Variant = p.get_meta(&"band", {})
	return v if v is Dictionary else {}


static func plan_damage(p: BuildingPlan) -> Dictionary:
	var v: Variant = p.get_meta(&"damage", {})
	return v if v is Dictionary else {}


static func plan_history(p: BuildingPlan) -> Array:
	var v: Variant = p.get_meta(&"history", [])
	return v if v is Array else []


static func plan_extensions(p: BuildingPlan) -> Array:
	var v: Variant = p.get_meta(&"extensions", [])
	return v if v is Array else []


static func plan_refused(p: BuildingPlan) -> String:
	return String(p.get_meta(&"refused", ""))


static func plan_trace(p: BuildingPlan) -> Array:
	if not p.has_meta(&"trace"):
		var t: Array[String] = []
		p.set_meta(&"trace", t)
		return t
	return p.get_meta(&"trace") as Array


static func plan_state_info(p: BuildingPlan) -> Dictionary:
	var v: Variant = p.get_meta(&"state_info", {})
	return v if v is Dictionary else {}


static func wing_bay0(p: BuildingPlan) -> int:
	if p.wing.is_empty():
		return -1
	if p.wing.has("bay0"):
		return int(p.wing.bay0)
	return 0 if str(p.wing.side) == "west" else p.bays_x - int(p.wing.bays)


# =====================================================================================  RealmRng facade

class _PlanDraw extends RefCounted:
	var _seed: int
	var _stream: int

	func _init(plan_seed: int, stream: int = RealmRng.STREAM_CNT_BUILDING_PLAN) -> void:
		_seed = plan_seed
		_stream = stream

	func _key(name: String) -> int:
		return RealmRng.hash_string(name)

	func u(name: String, n := 0) -> int:
		return RealmRng.draw_u64(0, _seed, _stream, _key(name), n)

	func f(name: String, n := 0) -> float:
		return RealmRng.draw_f01(0, _seed, _stream, _key(name), n)

	func i(name: String, lo: int, hi: int, n := 0) -> int:
		return RealmRng.draw_int_range(0, _seed, _stream, _key(name), n, lo, hi)

	func chance(name: String, p: float, n := 0) -> bool:
		return RealmRng.draw_chance(0, _seed, _stream, _key(name), n, p)

	func pick(name: String, items: Array, n := 0) -> Variant:
		return RealmRng.pick_from(items, 0, _seed, _stream, _key(name), n)

	func wpick(name: String, weights: Dictionary, n := 0) -> Variant:
		if weights.is_empty():
			return null
		var keys := weights.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		var ws: Array = []
		for k in keys:
			ws.append(float(weights[k]))
		var idx := RealmRng.pick_weighted(ws, 0, _seed, _stream, _key(name), n)
		return keys[idx] if idx >= 0 else keys[0]


# =====================================================================================  plan_for

## One building entry of a SiteDescriptor + context -> a frozen BuildingPlan (v2, human scale).
static func plan_for(b: Dictionary, ctx: Dictionary) -> BuildingPlan:
	var p := BuildingPlan.new()
	var seed := int(b.get("plan_seed", 0))
	var R := _PlanDraw.new(seed)
	var tname := StringName(str(b.get("type", "cottage")))
	var home := _culture_id(ctx.get("culture", "hearthfolk"))
	var sc_raw: Variant = b.get("style_culture", null)
	var use_sc := typeof(sc_raw) != TYPE_NIL and not ((sc_raw is String or sc_raw is StringName) and String(sc_raw).strip_edges() == "")
	var cult := _culture_id(sc_raw) if use_sc else home
	var biome := StringName(str(ctx.get("biome", "temperate_meadow")))
	var C: Dictionary = _load("cultures/%s.json" % cult)
	var B: Dictionary = _load("biomes/%s.json" % biome)
	var arch: Dictionary = C.get("architecture", {})
	var t: StringName
	if tname == &"farmstead":
		var ps: Dictionary = arch.get("plan_shape", {})
		t = &"longhouse" if float(ps.get("long", 0)) >= float(ps.get("rect", 1)) else &"cottage"
	else:
		t = TYPE_ALIASES.get(String(tname), tname)
	p.seed = seed
	p.type = &"house"
	p.kit = &"cottage"
	var raw_hist: Variant = b.get("history", [])
	var hist: Array = (raw_hist as Array).duplicate(true) if raw_hist is Array else []
	var extensions: Array = []
	var trace: Array[String] = []
	set_plan_meta(p, &"history", hist)
	set_plan_meta(p, &"extensions", extensions)
	set_plan_meta(p, &"trace", trace)
	set_plan_meta(p, &"refused", "")
	set_plan_meta(p, &"band", {})
	set_plan_meta(p, &"damage", {})
	set_plan_meta(p, &"state_info", {})
	if not t in TYPES:
		set_plan_meta(p, &"refused", "type %s is not a dwelling this grammar builds" % tname)
		return p
	var lot := _lot(b)
	set_plan_meta(p, &"lot", lot)
	if lot.size.x <= 0 or lot.size.y <= 0:
		set_plan_meta(p, &"refused", "lot %s has non-positive area" % str(lot))
		return p
	set_plan_meta(p, &"role", t)
	var prog: Dictionary = PROGRAM[t]
	var shared: Dictionary = _load("cultures/_shared.json").get("architecture", {})
	var era := StringName(str(ctx.get("era", "growth")))
	var generation := int(ctx.get("generation", 0))
	p.culture = cult
	set_plan_meta(p, &"biome", biome)
	set_plan_meta(p, &"era", era)
	set_plan_meta(p, &"generation", generation)
	var v: float = clampf(float(ctx.get("variety", 1.0)), 0.0, 1.0)
	trace.append("type %s (%s) culture %s%s biome %s era %s gen %d" % [t, tname, cult, "" if cult == home else " in %s land" % home, biome, era, generation])

	# ---- wealth (STRUCTURES §7.7), era boom lifts it one step, the type caps it ----
	var w := _wealth(ctx.get("wealth", 1))
	if era == &"boom":
		w = mini(3, w + 1)
	w = mini(w, int(prog.get("wealth_max", 3)))
	set_plan_meta(p, &"wealth", w)

	# ---- condition (from the descriptor; a String overrides) ----
	var is_abandoned := _is_abandoned(b)
	var cond := _condition(b, is_abandoned)
	set_plan_meta(p, &"condition", cond)
	var c_tr: Variant = b.get("condition", 255)
	var c_str := str(int(c_tr)) if (c_tr is int or c_tr is float) else str(c_tr)
	trace.append("condition %s (descriptor condition %s burn %d flags %s abandoned %s)" % [cond, c_str, int(b.get("burn", 0)), str(b.get("flags", [])), str(is_abandoned)])

	# ---- proportions: culture (CULTURES §7.1 effective value), then v2 human scale (SCALE.md) ----
	var ref: Dictionary = shared.get("reference", {bay = 16, plate = 42, eave = 7, verge = 5, roof_pitch_deg = 45, plinth_h = 6, roof_thickness = 4, jetty = 0})
	var legal: Dictionary = shared.get("legal_ranges", {})
	# culture.style_spread: how far a culture's proportions stand from the common ones; content.variety: how far one house
	# strays from the next. Both 1 unless a journey moved them.
	var sv: float = v * clampf(float(ctx.get("style_spread", 1.0)), 0.0, 2.0)
	var jk: float = clampf(float(ctx.get("jitter", 1.0)), 0.0, 2.0)
	var prop: Dictionary = arch.get("proportions", ref)
	var eff := func(k: String) -> int:
		var r: float = float(ref.get(k, 0))
		var c: float = float(prop.get(k, r))
		var e := roundi(r + (c - r) * sv)
		var lr: Array = legal.get(k, [-1000, 1000])
		return clampi(e, int(lr[0]), int(lr[1]))
	var jit: Dictionary = arch.get("jitter", {})
	p.bay = maxi(16, int(eff.call("bay")) + R.i("bay_jitter", -int(float(jit.get("bay", 0)) * jk), int(float(jit.get("bay", 0)) * jk)))   # door clear >= 12 (D1)
	if ctx.has("wealth"):
		# A region settlement's house (Belorgard passes no wealth): rooms to walk round in, fight in and frame a talk in, and a
		# front door 1.25 m clear (bay - 4) (SETTLEMENTS.md 22).
		p.bay = maxi(p.bay, REGION_BAY)
	var plate_c: int = int(eff.call("plate")) + R.i("plate_jitter", -int(float(jit.get("plate", 0)) * jk), int(float(jit.get("plate", 0)) * jk))
	p.plate = clampi(plate_c + 6, 44, 52)
	p.eave = eff.call("eave")
	p.verge = eff.call("verge")
	p.plinth_top = clampi(eff.call("plinth_h"), 2, 6)     # the floor line is at +6: a taller plinth would block the door
	var pitch_deg: float = float(eff.call("roof_pitch_deg"))
	var crooked: float = float(jit.get("crooked", 0.0))

	# ---- facing & lot (needed early so storeys can downshift to 1.5 loft on small lots) ----
	var facing := _facing(b, ctx)
	set_plan_meta(p, &"facing", facing)
	var along := lot.size.x if facing in [&"south", &"north"] else lot.size.y     # lot frontage (plan x)
	var deep := lot.size.y if facing in [&"south", &"north"] else lot.size.x      # lot depth (plan z)

	# ---- storeys ----
	var st_w: Dictionary = prog.storeys
	var want := float(b.get("storeys", 0.0))
	var storeys: float = float(R.wpick("storeys", st_w))
	var small_lot := along < 120 or deep < 110
	if want > 0.0:
		if want <= 1.0:
			storeys = 1.0
		elif want >= 2.0 and storeys < 1.5 and (prog.storeys.has(2.0) or prog.storeys.has(1.5)):
			if small_lot or not bool(prog.storeys.has(2.0)):
				storeys = 1.5
			else:
				storeys = 2.0 if R.chance("storeys_ask", 0.65) else 1.5
		storeys = minf(storeys, want)
	if small_lot and storeys >= 2.0:
		storeys = 1.5
	storeys = minf(storeys, float(ctx.get("storeys_max", 2.0)))
	p.storeys = storeys

	# ---- massing on the bay grid, fitted to the lot ----
	p.bays_x = R.i("bays_x", prog.bays_x[0], prog.bays_x[1])
	p.bays_z = R.i("bays_z", prog.bays_z[0], prog.bays_z[1])
	var req_hh_raw: Variant = b.get("household", null)
	if t != &"croft" and (req_hh_raw is int or req_hh_raw is float) and int(req_hh_raw) >= 3 and not small_lot:
		p.bays_x = maxi(p.bays_x, 5)
	if ctx.has("wealth"):
		p.bays_x = maxi(p.bays_x, 5)                       # the hearth, the door and three metres of open floor between them
	if storeys > 1.0:
		p.bays_x = maxi(p.bays_x, 5)                       # a stair beside the hearth and the hall (SCALE.md R2)
		if p.bays_x <= 5 and p.bays_z <= 3:
			p.plate = 44                                   # 9 treads x 4 = 36 run so W=16 stair always fits compact 5x3
		else:
			p.plate = mini(52, ceili(p.plate / 4.0) * 4)   # uniform 4.00 risers (SCALE.md S1)

	# ---- materials: biome (chance culture.biome_adaptation) or culture default; biome_variants override ----
	var adapt: float = float(ctx.get("biome_adaptation", 0.8))
	var from_biome := R.chance("biome_adaptation", adapt)
	var rs := _roof_style(R, arch, B, biome, cult, w, era, cond, from_biome, trace)
	# A region settlement's house may carry its look {walls, roof} (SETTLEMENTS.md 18): the planner keeps the houses of
	# one place apart by it. Only with ctx.look; every draw above and below is taken as before.
	var look: Dictionary = ctx.get("look", {}) if ctx.get("look") is Dictionary else {}
	if ROOF.has(str(look.get("roof", ""))) and not (_is_alpine_biome(biome) and str(look.get("roof", "")) in ["tile_terracotta", "terracotta"]):
		rs = str(look["roof"])
		trace.append("look roof %s" % rs)
	var raw_pitch := tan(deg_to_rad(pitch_deg)) + float(ROOF[rs][3]) + R.f("pitch_jitter") * 0.1 - 0.05
	if jk != 1.0:
		raw_pitch += (R.f("pitch_jitter") * 0.1 - 0.05) * (jk - 1.0) * 2.0
	var flat_roof := rs in ["flat_mud", "adobe", "vigas_flat", "dome", "stone_slab_low", "slab", "none", "ice_dome", "iceblock", "turf_dome"]
	var min_pitch := 1.15 if storeys == 1.5 else (0.20 if flat_roof else 0.50)
	p.pitch = snappedf(clampf(raw_pitch, min_pitch, 1.70), 0.05)
	if storeys == 1.5 and p.pitch < 1.15:
		p.pitch = 1.15

	var mats: Dictionary = (B.get("settlement", {}).get("materials", {}) as Dictionary).duplicate() if from_biome else (arch.get("materials_default", {}) as Dictionary).duplicate()
	var found_t: String = str(B.get("settlement", {}).get("foundation_type", "stone_footing")) if from_biome else str(arch.get("materials_default", {}).get("foundation_type", "stone_footing"))
	var bv: Dictionary = C.get("biome_variants", {}).get(String(biome), {})
	for k: String in ["walls", "frame", "roof"]:
		if bv.has(k):
			mats[k] = bv[k]
	if bv.has("foundation_type"):
		found_t = str(bv.foundation_type)
	var cols: Dictionary = (arch.get("colours", {}) as Dictionary).duplicate(true)
	if bv.has("colours") and bv.colours is Dictionary:
		cols.merge(bv.colours, true)
	trace.append("materials from %s%s: walls %s frame %s roof %s foundation %s" % ["biome" if from_biome else "culture",
			" + %s variant" % cult if not bv.is_empty() else "", str(mats.get("walls")), str(mats.get("frame")), rs, found_t])
	p.materials = p.materials.duplicate()
	var walls: Array = mats.get("walls", ["plast", "oak"])
	var infill_t: String = str(walls[0] if R.chance("walls_primary", 0.75) or walls.size() < 2 else walls[1])
	# Honor culture wealth_ladder.infill (STRUCTURES §7.7): poor drops to tier 0, noble upgrades to tier 2.
	var infill_ladder: Array = arch.get("wealth_ladder", {}).get("infill", [])
	if not infill_ladder.is_empty() and not bv.has("walls"):
		if w == 0 and not from_biome:
			infill_t = str(infill_ladder[0])
			trace.append("wealth ladder infill step 0: %s" % infill_t)
		elif w >= 3 and era != &"founding" and (not from_biome or cult in [&"imperial", &"clanfolk", &"wellfolk", &"fenfolk", &"forgefolk"]):
			var istep := mini(infill_ladder.size() - 1, 2)
			infill_t = str(infill_ladder[istep])
			trace.append("wealth ladder infill step %d: %s" % [istep, infill_t])
	if INFILL.has(str(look.get("walls", ""))):
		infill_t = str(look["walls"])
		trace.append("look walls %s" % infill_t)
	var infill: StringName = INFILL.get(infill_t, &"plast")
	# Plaster is limewashed in the culture's colours; a poor household's is bare daub (wealth_ladder.infill).
	if infill == &"plast":
		var lw: Array = cols.get("limewash", ["plast"])
		if not lw.is_empty():
			infill = INFILL.get(str(R.pick("limewash", lw)), &"plast")
		if w == 0 and R.chance("poor_daub", 0.6):
			infill = &"daub"
	var frame: StringName = FRAME.get(str(mats.get("frame", "oak")), &"oak")
	var braces: Dictionary = arch.get("motifs", {}).get("brace", {curved = 1})
	var no_brace := str(R.wpick("brace", braces)) == "none"
	# Monolithic stone / plastered-masonry cultures (no braces): never apply dark English half-timbering.
	var monolithic := false
	if infill in STONE_INFILL and (no_brace or braces.has("none")):
		frame = infill
		no_brace = true
		monolithic = true
	elif infill in MASONRY_INFILL and (no_brace or cult in [&"wellfolk", &"imperial", &"clanfolk", &"forgefolk"]):
		frame = &"ashlar" if (cult == &"imperial" and infill == &"whitewash") else infill
		no_brace = true
		monolithic = true
	if not monolithic:
		if era == &"founding" or cond == &"worn":
			frame = &"goak" if frame == &"oak" else frame       # silvered, never painted
		elif (era == &"boom" or w >= 2) and frame == &"oak" and R.chance("tarred_frame", 0.5):
			frame = &"doak"
	p.materials.timber = frame
	p.materials.plaster = infill
	# Culture-authentic interior flooring material.
	p.materials.floor = {
		clanfolk = &"drystone", imperial = &"ashlar" if w >= 2 else &"found",
		forgefolk = &"basalt", wellfolk = &"sand", fjordfolk = &"wood",
		steppe_riders = &"daub", goblin_warren = &"goak",
	}.get(String(cult), &"plank")
	var pl: Array = PLINTH.get(found_t, [&"found", &"ashlar"])
	var plinth_g: StringName = pl[0]
	var bond: StringName = pl[1]
	if infill in [&"drystone", &"basalt", &"flint", &"brick", &"sand", &"ashlar"]:
		plinth_g = infill
		bond = &"flint" if infill == &"flint" else (&"brick" if infill == &"brick" else &"ashlar")
	elif (era in [&"boom", &"conquest"] or generation >= 2 or bool(prog.get("urban", false))) and not cult in [&"clanfolk", &"forgefolk", &"wellfolk"] and R.chance("brick_plinth", 0.55):
		plinth_g = &"brick"
		bond = &"brick"
	p.materials.plinth = plinth_g
	p.masonry = bond
	var rr: Array = ROOF[rs]
	var gable_m: String = str(R.wpick("gable_motif", arch.get("motifs", {}).get("gable", {plain = 1})))
	var finial_m: String = str(R.wpick("finial_motif", arch.get("motifs", {}).get("finial", {none = 1})))
	var roof_form := &"gable"
	if storeys != 1.5:
		if rs == "thatch_hipped" or gable_m in ["hipped_end", "dome_end"]:
			roof_form = &"hipped"
		elif gable_m == "half_hip":
			roof_form = &"half_hip"
		elif str(rr[0]) != "thatch" and (str(gable_m) == "stepped" or (bool(prog.get("urban", false)) and R.chance("urban_stepped", 0.75 if str(cult) == "fenfolk" else 0.25))):
			roof_form = &"stepped"
			p.verge = 1
	if roof_form == &"hipped" and not flat_roof and p.pitch < 0.55:
		p.pitch = 0.55
	var roof_finial := StringName(finial_m) if finial_m in ["cross_ridge", "beast_head", "horns", "orb", "spike", "bundle"] else &"none"
	p.roof = {style = rr[0], form = roof_form, finial = roof_finial}
	p.materials.thatch = rr[1]
	if str(rr[0]) != "thatch":
		p.thatch = 2
		p.materials.ridge = rr[2] if str(rr[2]) != "" else frame
	else:
		p.thatch = clampi(eff.call("roof_thickness"), 3, 6)
		p.materials.ridge = rr[2]
	var doors_c: Array = cols.get("door", ["plank"])
	var door_tok: String = str(R.pick("door_colour", doors_c)) if not doors_c.is_empty() else "plank"
	if door_tok == "paint":
		p.materials.door = &"dpaint" if R.chance("door_paint_hue", 0.55) else &"rpaint"
	else:
		p.materials.door = COLOUR.get(door_tok, &"plank")
	var shut_c: Array = cols.get("shutters", ["paint"])
	var shut_tok: String = str(R.pick("shutter_colour", shut_c)) if not shut_c.is_empty() else "dpaint"
	var shutter_g: StringName
	if shut_tok == "paint":
		shutter_g = &"dpaint" if R.chance("shutter_paint_hue", 0.6) else &"rpaint"
	else:
		shutter_g = COLOUR.get(shut_tok, &"dpaint")
	set_plan_meta(p, &"shutter", shutter_g)
	var win: String = str(R.wpick("window", arch.get("motifs", {}).get("window", {leaded_diamond = 1})))
	var window_style: StringName = {leaded_diamond = &"leaded", lattice = &"shuttered", arched = &"shuttered", screen_open = &"shuttered",
			small_square = &"small", slit = &"small", round_porthole = &"small", shuttered = &"shuttered", none = &"small"}.get(win, &"leaded")
	if prog.has("window"):
		window_style = prog.window
	if bool(prog.get("shopfront", false)):
		window_style = &"shuttered"                    # the shop's front lights open as shutters
	if era == &"founding" and window_style == &"leaded":
		window_style = &"small"
	set_plan_meta(p, &"window_style", window_style)
	var orn: Dictionary = arch.get("ornament_rates", {})
	p.flower_boxes = R.chance("flower_box", float(orn.get("flower_box", 0.3)) * jk) and cond in [&"new", &"rebuilt"] and not is_abandoned

	# ---- facade, upper storey (spaced windows, no glasshouses) ----
	var full := storeys >= 2.0
	var sparse_win := win in ["none", "slit", "small_square", "round_porthole"] or cult in [&"clanfolk", &"forgefolk", &"steppe_riders", &"goblin_warren"]
	p.facade = _grammar_facade(R, "facade", p.bays_x, p.bays_z, no_brace, sparse_win)
	if storeys > 1.0:
		var js := R.i("jetty_s", 3, 4) if full and R.chance("jetty", float(prog.jetty) * (1.0 if float(eff.call("jetty")) > 0 or bool(prog.get("urban", false)) else 0.5)) else 0
		var close: bool = full and not no_brace and R.chance("close_studding", float(prog.close))
		var loft_h := R.i("upper_h", 14, 16) + 8 if p.bays_z <= 3 else R.i("upper_h", 10, 13) + 8
		p.upper = {h = R.i("upper_h", 32, 36) + 3 if full else loft_h, jetty_s = js, jetty_n = 0,
				facade = _grammar_upper_facade(R, "upper_facade", p, full, close, no_brace, sparse_win)}

	# ---- annexes: the base draw, then one per `expanded` in the history ----
	var door := p.door_bay()
	var expanded := 0
	for h_raw: Variant in hist:
		if h_raw is Dictionary and str((h_raw as Dictionary).get("change", "")) == "expanded":
			expanded += 1
	var want_wing := R.chance("wing", float(prog.wing) * v * jk)
	var want_lean := R.chance("lean_to", float(prog.lean_to) * (1.0 if t == &"smithy_house" else v * jk))
	var want_porch := R.chance("porch", float(prog.porch) * v * jk)
	var order := [&"lean_to", &"wing", &"porch"]
	for k in expanded:
		for o: StringName in order:
			var have: bool = {lean_to = want_lean, wing = want_wing, porch = want_porch}[o]
			if have:
				continue
			if o == &"wing" and (float(prog.wing) <= 0.0 and float(prog.t_plan) <= 0.0):
				continue
			if o == &"lean_to":
				want_lean = true
			elif o == &"wing":
				want_wing = true
			else:
				want_porch = true
			extensions.append({kind = o, year = _nth_year(hist, "expanded", k)})
			break
	# Chimney first (the lean-to keeps off its gable).
	_chimney(p, R, arch, era, cond, w, generation, trace)
	if want_wing and (p.storeys < 2.0 or p.jetty_s() == 0) and p.bays_x >= 4:
		_wing(p, R, prog, v)
		door = p.door_bay()
	if want_lean:
		_lean_to(p, R, t)
	# Compact 5x3 1.5-storey dwellings with BOTH wing + lean-to + ridge chimney starve main-hall stair runs:
	# give the main hall room for a W=16 stair by switching to a gable chimney (or dropping conflicting lean-to).
	if p.storeys > 1.0 and p.bays_x <= 5 and p.bays_z <= 3 and not p.wing.is_empty() and not p.lean_to.is_empty():
		if str(p.chimney.get("style", &"gable")) == "ridge" and str(p.roof.get("form", &"gable")) != "hipped":
			p.chimney.style = &"gable"
			p.chimney.side = &"west" if str(p.lean_to.side) == "east" else &"east"
			p.chimney.erase("bay_line")
			trace.append("compact 1.5st annex guard: moved ridge stack to %s gable so stair fits" % str(p.chimney.side))
		else:
			p.lean_to = {}
			trace.append("compact 1.5st annex guard: dropped lean-to on 5x3 winged loft so stair fits")
	if want_porch and door >= 0:
		_porch(p, R)
	# Gable windows (as BuildingPlan.generate) and dormers.
	_gable_windows(p, R)
	_dormers(p, R)
	p.entrance = {steps = true, steps_depth = 5, lamp = R.chance("lamp", 0.6 if w >= 1 else 0.3), lamp_side = 1 if R.chance("lamp_side", 0.5) else -1}

	# ---- fit the lot (shrink in bays, drop annexes, downshift storeys; refuse if still too small) ----
	_fit(p, along, deep, no_brace, sparse_win, trace)
	if plan_refused(p) != "":
		return p
	if p.storeys > 1.0 and p.bays_x <= 5 and p.bays_z <= 3:
		p.plate = mini(p.plate, 44)
	if p.storeys > 1.0 and p.storeys < 2.0 and p.bays_z <= 3:
		p.upper.h = maxi(int(p.upper.get("h", 18)), 22)
	if p.storeys > 1.0 and p.bays_x < 5:
		p.storeys = 1.0
		p.upper = {}
		p.dormers = []

	# ---- rebuilt band, wear and damage parameters ----
	var ladder: Array = arch.get("wealth_ladder", {}).get("roof", [])
	if cond == &"rebuilt":
		# The rebuild after the fire: fresh timber, a newer infill above the mid rail, the next ladder roof
		# (CULTURES fire_customs.rebuild_upgrade; STRUCTURES §8.6 "fresh shades, one ladder step up").
		p.materials.timber = &"freshoak" if not STONE_INFILL.has(p.materials.timber) else p.materials.timber
		var band_d := {h = 34 if p.storeys < 2.0 else p.plate + 3, infill = &"plank" if infill != &"plank" else &"whitewash"}
		set_plan_meta(p, &"band", band_d)
		if not ladder.is_empty():
			var step := mini(ladder.size() - 1, 1 + mini(1, w))
			var nr: String = _roof_token(str(ladder[step]))
			if _is_alpine_biome(biome) and nr in ["tile_terracotta", "terracotta"]:
				nr = "slate"
			if ROOF.has(nr):
				var r2: Array = ROOF[nr]
				p.roof.style = r2[0]
				p.materials.thatch = &"freshthatch" if str(r2[1]) in ["straw", "thatch"] else r2[1]
				p.thatch = 2 if str(r2[0]) != "thatch" else p.thatch
				p.materials.ridge = r2[2] if str(r2[2]) != "" else p.materials.timber
				if str(p.roof.form) == "stepped" and str(r2[0]) == "thatch":
					p.roof.form = &"gable"
				if p.storeys != 1.5 and p.pitch < 0.50:
					p.pitch = 0.55 if str(p.roof.form) == "hipped" else 0.50
				trace.append("rebuilt: roof %s (ladder step %d), fresh timber, %s band from h %d" % [nr, step, band_d.infill, band_d.h])
	if bool(ctx.get("fresh", false)) and cond == &"new":
		# content.age_bias below 0: a house just raised, its oak not yet silvered and its straw still yellow.
		if not p.materials.timber in STONE_INFILL and not monolithic:
			p.materials.timber = &"freshoak"
		if p.materials.thatch in [&"straw", &"thatch", &"hay"]:
			p.materials.thatch = &"freshthatch"
	var c_raw: Variant = b.get("condition", 255)
	var wear_val: float = 1.0 - clampf(float(c_raw) / 255.0, 0.0, 1.0) if (c_raw is int or c_raw is float) else 0.4
	var burn_val := clampf(float(b.get("burn", 0)) / 255.0, 0.0, 1.0)
	if cond == &"burned" and burn_val <= 0.0:
		burn_val = 0.85
	elif cond == &"ruined" and burn_val <= 0.0 and _was_burned_unrebuilt(b):
		burn_val = 0.70
	set_plan_meta(p, &"damage", {seed = R.u("damage"), burn = burn_val, wear = wear_val, crooked = crooked, abandoned = is_abandoned})
	# ---- household (v2 interior), unless nobody lives here ----
	p.v2 = true
	var lives := cond in [&"new", &"worn", &"rebuilt"] and not is_abandoned
	p.interior = {}
	if lives:
		var owner_id := int(b.get("owner", 0))
		var hr := _PlanDraw.new((owner_id if owner_id != 0 else seed) ^ seed, RealmRng.STREAM_CNT_INTERIOR)
		var role_rng := _PlanDraw.new(owner_id, RealmRng.STREAM_CNT_INTERIOR) if owner_id != 0 else hr
		var allow_fisher := _is_water_biome(biome)
		var valid_roles: Array = []
		for r_opt: Variant in prog.roles:
			if StringName(r_opt) == &"fisher" and not allow_fisher:
				continue
			valid_roles.append(r_opt)
		if valid_roles.is_empty():
			valid_roles = [&"farmer"]
		var role: StringName = role_rng.pick("trade", valid_roles)
		var hh_raw: Variant = b.get("household", null)
		var explicit_hh := (hh_raw is int or hh_raw is float) and int(hh_raw) > 0
		var hh := int(hh_raw) if explicit_hh else hr.i("household", int(prog.household[0]), int(prog.household[1]))
		if p.storeys > 1.0 and p.bays_z <= 3 and p.bays_x <= 5:
			hh = mini(hh, 4 if explicit_hh else (3 if p.storeys >= 2.0 else 2))     # SCALE.md R6
		if p.storeys == 1.0:
			var area_bays := p.bays_x * p.bays_z
			var cap1 := 4 if (explicit_hh and area_bays >= 21) else (3 if (area_bays >= (15 if explicit_hh else 18) or not p.wing.is_empty()) else 2)
			hh = mini(hh, cap1)
		hh = clampi(hh, 1, 6)
		p.interior = {wealth = [&"poor", &"common", &"wealthy", &"wealthy"][w], role = role, household = hh, seed = hr.u("interior") & 0x7FFFFFFF}
		if ctx.has("wealth"):
			# A region settlement's house (only they pass wealth; Belorgard none): the way in from its front door is kept
			# clear 2 m deep, not 0.9 m (CottageInterior keep-clear; the walk test goes 1.9 m in, settle round four).
			p.interior["door_clear"] = 32
			p.interior["clear"] = REGION_CLEAR
			p.interior["way"] = REGION_WAY
		if float(ctx.get("clutter", 1.0)) != 1.0:
			p.interior["clutter"] = clampf(float(ctx["clutter"]), 0.0, 2.0)      # content.clutter (CottageInterior)
		trace.append("household %d, %s %s" % [hh, p.interior.wealth, role])
	else:
		trace.append("nobody lives here (%s%s)" % [cond, ", abandoned" if is_abandoned else ""])
	var shape := &"L" if not p.wing.is_empty() else &"rect"
	set_plan_meta(p, &"shape", shape)
	trace.append("massing %s %dx%d bays of %d, storeys %.1f, plate %d, pitch %.2f, roof %s/%s, walls %s on %s frame, windows %s%s%s" % [
			shape, p.bays_x, p.bays_z, p.bay, p.storeys, p.plate, p.pitch, p.roof.style, p.materials.thatch, p.materials.plaster,
			p.materials.timber, window_style, ", lean-to %s" % str(p.lean_to.side) if not p.lean_to.is_empty() else "",
			", porch %s" % str(p.porch.style) if not p.porch.is_empty() else ""])
	return p


# ---- plan_for parts ----

static func _culture_id(c: Variant) -> StringName:
	if c is int or c is float:
		return CULTURE_ORDER[clampi(int(c), 0, CULTURE_ORDER.size() - 1)]
	var s := StringName(str(c))
	return s if s in CULTURE_ORDER else &"hearthfolk"


static func _wealth(x: Variant) -> int:
	if x is String or x is StringName:
		return maxi(0, WEALTH.find(StringName(str(x))))
	return clampi(int(x), 0, 3)


static func _history_indices(b: Dictionary) -> Dictionary:
	var out := {burn = -1, rebuilt = -1, abandoned = -1, reoccupied = -1}
	var raw: Variant = b.get("history", [])
	if not (raw is Array):
		return out
	var hist: Array = raw
	for i in hist.size():
		if not (hist[i] is Dictionary):
			continue
		var ch := str((hist[i] as Dictionary).get("change", ""))
		if ch == "burned":
			out.burn = i
		elif ch == "rebuilt":
			out.rebuilt = i
		elif ch == "abandoned":
			out.abandoned = i
		elif ch == "reoccupied":
			out.reoccupied = i
	return out


static func _is_abandoned(b: Dictionary) -> bool:
	var flags_raw: Variant = b.get("flags", [])
	var flags: Array = flags_raw if flags_raw is Array else []
	var idx := _history_indices(b)
	var ab := flags.has("abandoned")
	if int(idx.abandoned) >= 0 and int(idx.abandoned) > int(idx.reoccupied):
		ab = true
	elif int(idx.reoccupied) >= 0 and int(idx.reoccupied) > int(idx.abandoned):
		ab = false
	return ab


static func _was_burned_unrebuilt(b: Dictionary) -> bool:
	var idx := _history_indices(b)
	return int(idx.burn) >= 0 and int(idx.rebuilt) < int(idx.burn)


## new | worn | burned | ruined | rebuilt, from the descriptor (SIM_CONTRACT §6.5 condition/burn/flags/history).
static func _condition(b: Dictionary, is_abandoned: bool) -> StringName:
	var c: Variant = b.get("condition", 255)
	if c is String or c is StringName:
		var cs := StringName(str(c))
		if cs in [&"new", &"worn", &"burned", &"ruined", &"rebuilt"]:
			return cs
	var flags_raw: Variant = b.get("flags", [])
	var flags: Array = flags_raw if flags_raw is Array else []
	if flags.has("ruined") or int(c) == 0:
		return &"ruined"
	var idx := _history_indices(b)
	var last_burn := int(idx.burn)
	var last_rebuilt := int(idx.rebuilt)
	if int(b.get("burn", 0)) > 0 and (last_rebuilt < 0 or last_rebuilt < last_burn):
		return &"burned"
	if is_abandoned:
		return &"worn"
	if last_burn >= 0 and last_rebuilt > last_burn:
		return &"rebuilt"
	if int(c) < 200:
		return &"worn"
	return &"new"


## The lot side facing the road: valid b.facing, else the nearest road segment, else the site centre, else south.
static func _facing(b: Dictionary, ctx: Dictionary) -> StringName:
	if b.has("facing") and typeof(b.facing) != TYPE_NIL:
		var f := StringName(str(b.facing).strip_edges().to_lower())
		if FACINGS.has(f):
			return f
	var lot := _lot(b)
	var c := Vector2(lot.get_center())
	var best := Vector2.ZERO
	var bd := INF
	for r: Dictionary in ctx.get("roads", []):
		var a := Vector2(float(r.from[0]), float(r.from[1]))
		var e := Vector2(float(r.end[0]), float(r.end[1]))
		var q := Geometry2D.get_closest_point_to_segment(c, a, e)
		if c.distance_to(q) < bd:
			bd = c.distance_to(q)
			best = q - c
	if bd == INF and ctx.has("centre"):
		best = Vector2(float(ctx.centre[0]), float(ctx.centre[1])) - c
	if best == Vector2.ZERO:
		return &"south"
	if absf(best.x) > absf(best.y):
		return &"east" if best.x > 0 else &"west"
	return &"south" if best.y > 0 else &"north"


const REGION_BAY := 24           # voxels: 1.5 m
const REGION_CLEAR := 48         # the main room's open floor, 3 by 3 m
const REGION_WAY := 16           # the way from the door to the hearth, the beds and the stairs, 1 m (at 18 the furniture is pushed onto the stair foot)


static func _lot(b: Dictionary) -> Rect2i:
	var raw: Variant = b.get("lot", [0, 0, 224, 224])
	if raw is Rect2i:
		return raw
	if raw is Array and (raw as Array).size() >= 4:
		var l: Array = raw
		return Rect2i(int(l[0]), int(l[1]), int(l[2]) - int(l[0]), int(l[3]) - int(l[1]))
	return Rect2i(0, 0, 0, 0)


static func _nth_year(hist: Array, change: String, n: int) -> int:
	var k := 0
	for h_raw: Variant in hist:
		if not (h_raw is Dictionary):
			continue
		var h: Dictionary = h_raw
		if str(h.get("change", "")) == change:
			if k == n:
				return int(h.get("year", 0))
			k += 1
	return 0


static func _roof_token(s: String) -> String:
	return {thatch = "thatch", reed_thatch = "reed_thatch", shingle = "shingle", slate = "slate", turf = "turf", bark = "bark",
			thatch_roped = "thatch_roped", tile_terracotta = "tile_terracotta", stone_slab_low = "stone_slab_low",
			copper_sheet = "copper_sheet", shingle_warped = "shingle_warped", thatch_ragged = "thatch_ragged",
			thatch_steep = "thatch_steep"}.get(s, s)


static func _is_alpine_biome(biome: StringName) -> bool:
	var s := String(biome).to_lower()
	return s in ["alpine", "tundra", "glacier", "snow_peak", "mountain", "frost_peak", "ice_waste", "taiga_mountain"] \
			or s.find("alpine") >= 0 or s.find("glacier") >= 0 or s.find("tundra") >= 0 or s.find("snow") >= 0


static func _is_water_biome(biome: StringName) -> bool:
	var s := String(biome).to_lower()
	for tok: String in ["coast", "shore", "beach", "fjord", "island", "archipelago", "delta", "river",
			"lake", "fen", "marsh", "swamp", "wetland", "bog", "mangrove", "lagoon", "estuary", "bay", "sea", "port"]:
		if s.find(tok) >= 0:
			return true
	return false


## The covering: the materials source's weighted roof_styles; a wealthy or noble owner climbs the culture's
## wealth ladder (STRUCTURES §7.7: wealthy step 1-2, noble 2); founding era keeps the cheapest.
static func _roof_style(R: _PlanDraw, arch: Dictionary, B: Dictionary, biome: StringName, cult: StringName, w: int, era: StringName, _cond: StringName, from_biome: bool, trace: Array) -> String:
	if biome == &"underdeep":
		trace.append("underdeep subterranean ceiling: none (slab)")
		return "none"
	var src: Array = B.get("settlement", {}).get("roof_styles", []) if from_biome else arch.get("materials_default", {}).get("roof_styles", [])
	var bv: Dictionary = _load("cultures/%s.json" % cult).get("biome_variants", {}).get(String(biome), {})
	var weights := {}
	for e: Dictionary in src:
		weights[str(e.style)] = float(e.weight)
	if weights.is_empty():
		weights = {thatch_steep = 1.0}
	var rs: String = str(R.wpick("roof_style", weights))
	if bv.has("roof"):
		rs = _roof_token(str(bv.roof))
	var ladder: Array = arch.get("wealth_ladder", {}).get("roof", [])
	if w >= 2 and not ladder.is_empty() and era != &"founding":
		var step := mini(ladder.size() - 1, (2 if w >= 3 else R.i("ladder_step", 1, 2)))
		rs = _roof_token(str(ladder[step]))
		trace.append("wealth ladder roof step %d: %s" % [step, rs])
	if _is_alpine_biome(biome) and rs in ["tile_terracotta", "terracotta"]:
		rs = "slate" if w >= 1 else "shingle"
		trace.append("alpine roof adaptation: terracotta -> %s" % rs)
	if not ROOF.has(rs):
		trace.append("roof style %s not built yet: thatch" % rs)
		rs = "thatch"
	return rs


## Balanced grammar facade solve: avoids glasshouses (caps windows at <= ~50%, no 3+ consecutive
## windows), keeps solid wall bays for tall interior furniture, and honors culture brace/window density.
static func _grammar_facade(R: _PlanDraw, tag: String, nx: int, nz: int, no_brace: bool, sparse_win: bool) -> Dictionary:
	var seq := [0]
	var next_f := func() -> float:
		var k: int = seq[0]
		seq[0] = k + 1
		return R.f(tag, k)
	var wall := func(n: int, door_at: int, is_side: bool) -> Array:
		var a: Array = []
		var max_w := 1 if is_side else maxi(1, (n - (1 if door_at >= 0 else 0)) / 2 + (0 if sparse_win else (1 if n >= 6 else 0)))
		if is_side and sparse_win and n <= 3 and float(next_f.call()) < 0.4:
			max_w = 0
		var w_cnt := 0
		for i in n:
			if i == door_at:
				a.append("door")
				continue
			var end := i == 0 or i == n - 1
			var prev_two_w: bool = i >= 2 and str(a[i - 1]) == "window" and str(a[i - 2]) == "window"
			var r: float = float(next_f.call())
			if end and r < (0.72 if not sparse_win else 0.80):
				a.append("plain" if no_brace else ("brace_l" if i == 0 else "brace_r"))
			elif w_cnt < max_w and not prev_two_w and r < (0.45 if sparse_win else 0.62):
				a.append("window")
				w_cnt += 1
			else:
				a.append("plain")
		if not is_side and w_cnt == 0 and n >= 2:
			for i in n:
				if i != door_at and (i > 0 and i < n - 1 or n <= 2):
					a[i] = "window"
					w_cnt += 1
					break
			if w_cnt == 0:
				for i in n:
					if i != door_at:
						a[i] = "window"
						break
		if is_side and w_cnt == 0 and not sparse_win and n >= 3:
			a[n / 2] = "window"
		return a
	var door := R.i(tag + "_door", 1, nx - 2) if nx >= 3 else 0
	return {
		south = wall.call(nx, door, false),
		north = wall.call(nx, -1, false),
		west = wall.call(nz, -1, true),
		east = wall.call(nz, -1, true),
	}


static func _grammar_upper_facade(R: _PlanDraw, tag: String, p: BuildingPlan, full: bool, close: bool, no_brace: bool, sparse_win: bool) -> Dictionary:
	var seq := [0]
	var next_f := func() -> float:
		var k: int = seq[0]
		seq[0] = k + 1
		return R.f(tag, k)
	var out := {}
	for side: String in ["south", "north", "west", "east"]:
		var below: Array = p.facade[side]
		var n := below.size()
		var is_side := side == "west" or side == "east"
		var a: Array = []
		if not full:
			for i in n:
				var end := i == 0 or i == n - 1
				a.append("plain" if (no_brace or not end or float(next_f.call()) >= 0.6) else ("brace_l" if i == 0 else "brace_r"))
			out[side] = a
			continue
		var max_w := 1 if is_side else maxi(1, mini(ceili(n * 0.5), 3 if n >= 5 else 2))
		var w_cnt := 0
		for i in n:
			var end := i == 0 or i == n - 1
			var prev_w: bool = i >= 1 and str(a[i - 1]) == "window"
			var prev_two_w: bool = i >= 2 and str(a[i - 1]) == "window" and str(a[i - 2]) == "window"
			var no_adj := n >= 4 and not is_side
			var want_w: bool = (str(below[i]) == "window" or str(below[i]) == "door") and not (prev_w if no_adj else prev_two_w)
			if is_side:
				want_w = (i == n / 2) and (not sparse_win or float(next_f.call()) < 0.7)
			if want_w and w_cnt < max_w and (not end or n <= 3 or float(next_f.call()) < 0.35):
				a.append("window")
				w_cnt += 1
			elif close and not no_brace:
				a.append("close")
			elif end and not no_brace:
				a.append("brace_l" if i == 0 else "brace_r")
			else:
				a.append("plain")
		if not is_side and w_cnt == 0:
			a[n / 2] = "window"
		out[side] = a
	return out


static func _ridge_bay_line(p: BuildingPlan, R: _PlanDraw) -> int:
	var door := p.door_bay()
	var cands: Array = []
	var compact_2st := p.storeys > 1.0 and p.bays_x <= 5 and p.bays_z <= 3
	for bl in range(1, p.bays_x):
		if door >= 0 and (bl == door or bl == door + 1):
			continue
		if compact_2st and bl > 1 and bl < p.bays_x - 1:
			continue                                       # keep ridge stack at an end bay on compact 5x3 multi-storey
		cands.append(bl)
	if cands.is_empty():
		for bl in range(1, p.bays_x):
			if door >= 0 and (bl == door or bl == door + 1):
				continue
			cands.append(bl)
	if not cands.is_empty():
		return int(R.pick("chimney_line_clear", cands))
	var best := 1
	var bd := -1.0
	for bl in range(1, p.bays_x):
		var dist := absf(float(bl) - (float(door) + 0.5))
		if dist > bd:
			bd = dist
			best = bl
	return best


static func _chimney(p: BuildingPlan, R: _PlanDraw, arch: Dictionary, era: StringName, _cond: StringName, w: int, generation: int, trace: Array) -> void:
	var motif: String = str(R.wpick("chimney", arch.get("motifs", {}).get("chimney", {gable_end = 1})))
	var side := &"east" if R.chance("chimney_side", 0.5) else &"west"
	var half := clampi(roundi(p.length_z() * 0.14) + R.i("chimney_half", -1, 1), 5, 8)
	p.chimney = {side = side, breast_half = half, breast_depth = half + 1, stack_half = maxi(3, half - 3),
			stack_depth = maxi(4, half - 2), shoulder = 20, above_apex = R.i("chimney_above", 7, 11), style = &"gable"}
	# v2: every household has a hearth with a flue. Hipped roofs always use a ridge stack (no lopsided half-hips).
	var hipped := StringName(p.roof.get("form", &"gable")) == &"hipped"
	if (hipped or motif in ["central_stack", "smoke_hole", "vent_tower", "none"]) and p.bays_x >= 3:
		p.chimney.style = &"ridge"
		p.chimney.bay_line = _ridge_bay_line(p, R)
		p.chimney.above_apex = {smoke_hole = R.i("chimney_above", 2, 4), vent_tower = R.i("chimney_above", 10, 14)}.get(motif, R.i("chimney_above", 5, 9))
	# Stone/masonry cultures keep stone chimneys (no English red brick atop volcanic basalt or desert sandstone).
	if str(p.materials.plinth) in ["drystone", "basalt", "flint", "sand"] or str(p.culture) in ["forgefolk", "clanfolk", "wellfolk"]:
		p.chimney.material = p.materials.plinth
		p.chimney.bond = &"flint" if str(p.materials.plinth) == "flint" else &"ashlar"
	elif (era in [&"boom", &"rebuild"] or generation >= 1 or w >= 2) and R.chance("chimney_brick", 0.6):
		p.chimney.material = &"brick"
		p.chimney.bond = &"brick"
	if w >= 1 and not p.culture in [&"forgefolk", &"clanfolk", &"wellfolk", &"steppe_riders"] and R.chance("pots", 0.35 + 0.2 * generation):
		p.chimney.pots = R.i("pots_n", 1, 2)
	trace.append("chimney %s %s (%s)" % [p.chimney.style, p.chimney.side, motif])


## A cross wing on a front corner (L-plan, matching canonical CottageBuilder/CottageInterior bounds), with the door beside it.
static func _wing(p: BuildingPlan, R: _PlanDraw, _prog: Dictionary, _v: float) -> void:
	var wb := 2 if p.bays_x >= 4 else 1
	var door := p.door_bay()
	var west := R.chance("wing_west", 0.5)
	if (west and door < wb) or (not west and door >= p.bays_x - wb):
		west = not west
	if (west and door < wb) or (not west and door >= p.bays_x - wb):
		return
	var side: StringName = &"west" if west else &"east"
	var bay0: int = 0 if west else p.bays_x - wb
	# Keep the front door at least 1 full bay clear of the wing's side eave so the approach stays open (D3).
	if door == bay0 - 1 or door == bay0 + wb:
		var clear_bays: Array = []
		for i in range(1, p.bays_x - 1):
			if i < bay0 - 1 or i > bay0 + wb:
				clear_bays.append(i)
		if clear_bays.is_empty():
			for i in range(0, p.bays_x):
				if i < bay0 - 1 or i > bay0 + wb:
					clear_bays.append(i)
		if not clear_bays.is_empty():
			door = clear_bays[clear_bays.size() / 2]
	# Re-solve the front wall with the door where it now is; wing-covered bays are interior partitions (plain).
	var f: Array = p.facade.south
	for i in f.size():
		if str(f[i]) == "door":
			f[i] = "window"
		if i >= bay0 and i < bay0 + wb:
			f[i] = "plain"
	f[door] = "door"
	if str(p.chimney.get("style", &"gable")) == "ridge":
		p.chimney.bay_line = _ridge_bay_line(p, R)
	var wf: Array = []
	for i in wb:
		wf.append("window" if wb == 1 or i == 0 else ("plain" if R.chance("wing_plain", 0.5, i) else "window"))
	# depth = 2 stays strictly inside canonical CottageInterior's 2*bay grid bound.
	var depth := 2
	var sf: Array = []
	for i in depth:
		sf.append("window" if i == 1 else "plain")
	p.wing = {side = side, bays = wb, depth = depth, bay0 = bay0, facade = {south = wf, side = sf}, gable_window = R.chance("wing_gw", 0.6)}
	if p.storeys > 1.0:
		var uf: Array = p.upper.facade.south
		uf[door] = "window"


static func _lean_to(p: BuildingPlan, R: _PlanDraw, t: StringName) -> void:
	var sides: Array = [&"west", &"east"]
	if str(p.chimney.side) != "" and str(p.chimney.get("style", &"gable")) == "gable":
		sides.erase(p.chimney.side)
	if not p.wing.is_empty() and str(p.wing.side) != "centre":
		sides.erase(p.wing.side)
	if sides.is_empty():
		return
	var side: StringName = R.pick("lean_side", sides)
	var n := p.bays_z
	var out: Array = []
	for i in n:
		out.append(R.pick("lean_out", ["window", "plain", "brace_l", "brace_r"], i))
	if not out.has("window"):
		out[n / 2] = "window"
	# depth = p.bay stays strictly inside canonical CottageInterior's gx0 = c.x0 - plan.bay - 2 grid bound.
	p.lean_to = {side = side, depth = p.bay, z_lo_bays = 0, plate = 36,
			facade = {out = out, south = ["window" if R.chance("lean_front", 0.6) else "plain"], north = ["plain"]}}
	if t == &"smithy_house":
		p.lean_to.facade.south = ["window"]


static func _porch(p: BuildingPlan, _R: _PlanDraw) -> void:
	var door := p.door_bay()
	if not p.wing.is_empty():
		var b0 := wing_bay0(p)
		if door >= b0 - 1 and door <= b0 + int(p.wing.bays):
			return                                        # the wing's wall stands where the porch posts would
	p.porch = {style = &"gabled" if p.storeys >= 1.5 and p.jetty_s() == 0 else &"hood"}
	if str(p.porch.style) == "hood" and float(p.storeys) >= 2.0 and float(p.jetty_s()) > 0:
		p.porch = {}                                      # the jetty already shelters the door


static func _gable_windows(p: BuildingPlan, R: _PlanDraw) -> void:
	var span := p.length_z() + p.jetty_s() + p.jetty_n()
	var gw := mini(10, p.bay - 4)
	var glo := (span - gw + 1) / 2
	var has_gw := span >= 33
	for u in range(glo, glo + gw):
		if posmod(u - p.jetty_n(), p.bay) <= 1:
			has_gw = false
	if not has_gw and span >= 33:
		glo = (span + 1) / 2 + 2
		has_gw = glo + gw < span - 4
		for u in range(glo, glo + gw):
			if posmod(u - p.jetty_n(), p.bay) <= 1:
				has_gw = false
	p.gable_window = {west = has_gw and R.chance("gw_west", 0.8), east = has_gw and R.chance("gw_east", 0.8), lo = glo, width = gw}
	if str(p.chimney.get("style", &"gable")) == "gable" and str(p.chimney.side) != "":
		p.gable_window[p.chimney.side] = false


static func _dormers(p: BuildingPlan, R: _PlanDraw) -> void:
	p.dormers = []
	# Dormers belong ONLY on 1.5-storey lofts (real upstairs rooms) and NEVER on hipped roofs.
	if p.storeys != 1.5:
		return
	if StringName(p.roof.get("form", &"gable")) == &"hipped":
		return
	var th := 2 if StringName(p.roof.get("style", &"thatch")) != &"thatch" else 3
	var half_span := (p.length_z() + p.jetty_s() + p.jetty_n()) / 2 + p.eave
	var roof_apex_rel := -3 + (half_span if p.pitch == 1.0 else int(half_span * p.pitch))
	var max_dh := roof_apex_rel - 6 - th + 2
	if max_dh < 12:
		return
	var door := p.door_bay()
	var cands: Array = []
	var b0 := wing_bay0(p)
	var chim_ridge: bool = StringName(p.chimney.get("style", &"gable")) == &"ridge"
	var chim_bl := int(p.chimney.get("bay_line", -10))
	for i in p.bays_x:
		if i == door and not p.porch.is_empty() and str(p.porch.style) == "gabled":
			continue
		if chim_ridge and (i == chim_bl or i == chim_bl - 1):
			continue                                      # keep dormers clear of ridge chimney stacks
		if not p.wing.is_empty() and i >= b0 and i < b0 + int(p.wing.bays):
			continue
		cands.append(i)
	var want := 2 if p.bays_x >= 4 and cands.size() >= 2 and R.chance("dormer2", 0.6) else 1
	for k in want:
		if cands.is_empty():
			break
		var bb: int = R.pick("dormer_bay", cands, k)
		cands.erase(bb)
		cands.erase(bb - 1)
		cands.erase(bb + 1)
		var dh := mini(R.i("dormer_h", 15, 18, k), max_dh)
		if dh >= 12:
			p.dormers.append({bay = bb, h = dh})


## Plan-local extents (x along the front, z from the back to the front of the steps), generous.
static func extents(p: BuildingPlan) -> Vector2i:
	var x := p.length_x() + 2 * p.verge + 4
	if not p.lean_to.is_empty():
		x += int(p.lean_to.depth) + 4
	if str(p.chimney.side) != "" and str(p.chimney.get("style", &"gable")) == "gable":
		x += int(p.chimney.breast_depth) + 3
	var z := p.length_z() + p.jetty_s() + p.jetty_n() + 2 * p.eave + 12 + 2
	if not p.wing.is_empty():
		z = maxi(z, p.length_z() + int(p.wing.depth) * p.bay + p.verge + 14)
	if not p.porch.is_empty():
		z = maxi(z, p.length_z() + 12 + 8 + p.eave)
	return Vector2i(x, z)


## Shrink the plan in whole bays (then drop annexes / downshift storeys) until it fits the lot with its
## margins and setback. If even a minimal walkable 4x3 single-storey dwelling cannot fit, refuse cleanly.
static func _fit(p: BuildingPlan, along: int, deep: int, no_brace: bool, sparse_win: bool, trace: Array) -> void:
	var ax := along - 2 * MARGIN
	var az := deep - MARGIN - SETBACK
	var R := _PlanDraw.new(p.seed)
	var guard := 0
	while guard < 36:
		guard += 1
		var e := extents(p)
		if e.x <= ax and e.y <= az:
			return
		if e.x > ax and not p.lean_to.is_empty():
			p.lean_to = {}
			trace.append("fit: lean-to dropped (lot frontage %d)" % along)
		elif e.x > ax and p.bays_x > (5 if p.storeys > 1.0 else 4) and p.wing.is_empty():
			p.bays_x -= 1
			p.facade = _grammar_facade(R, "facade_fit%d" % p.bays_x, p.bays_x, p.bays_z, no_brace, sparse_win)
			if not p.upper.is_empty():
				p.upper.facade = _grammar_upper_facade(R, "upper_fit%d" % p.bays_x, p, p.storeys >= 2.0, false, no_brace, sparse_win)
			if str(p.chimney.get("style", &"gable")) == "ridge":
				p.chimney.bay_line = _ridge_bay_line(p, R)
			p.dormers = []
			trace.append("fit: %d bays along" % p.bays_x)
		elif e.y > az and not p.porch.is_empty():
			p.porch = {}
			trace.append("fit: porch dropped")
		elif not p.wing.is_empty():
			p.wing = {}
			trace.append("fit: wing dropped")
		elif e.y > az and p.bays_z > 3:
			p.bays_z -= 1
			p.facade = _grammar_facade(R, "facade_fitz%d" % p.bays_z, p.bays_x, p.bays_z, no_brace, sparse_win)
			if not p.upper.is_empty():
				p.upper.facade = _grammar_upper_facade(R, "upper_fitz%d" % p.bays_z, p, p.storeys >= 2.0, false, no_brace, sparse_win)
			if not p.lean_to.is_empty():
				(p.lean_to.facade.out as Array).resize(p.bays_z)
			_gable_windows(p, R)
			trace.append("fit: %d bays deep" % p.bays_z)
		elif e.x > ax and str(p.chimney.get("style", &"gable")) == "gable":
			p.chimney.style = &"ridge"
			p.chimney.bay_line = _ridge_bay_line(p, R)
			trace.append("fit: chimney moved to the ridge")
		elif p.bay > 16:
			p.bay = maxi(16, p.bay - 2)
			_gable_windows(p, R)
			trace.append("fit: bay reduced to %d" % p.bay)
		elif e.x > ax and p.verge > 2:
			p.verge = 2
			trace.append("fit: verge trimmed to 2")
		elif e.y > az and p.eave > 3:
			p.eave = 3
			trace.append("fit: eave trimmed to 3")
		elif p.storeys > 1.0 and (p.jetty_s() > 0 or p.jetty_n() > 0):
			p.upper.jetty_s = 0
			p.upper.jetty_n = 0
			trace.append("fit: jetties dropped")
		elif p.storeys > 1.0:
			# Downshift to 1.0 storey so bays_x can shrink to 4 and the house fits cleanly inside tight lots.
			p.storeys = 1.0
			p.upper = {}
			p.dormers = []
			trace.append("fit: downshifted to 1.0 storey to fit lot")
		else:
			var msg := "lot (%dx%d) too small for walkable %s (available %s, needs %s)" % [along, deep, plan_role(p), Vector2i(ax, az), e]
			set_plan_meta(p, &"refused", msg)
			trace.append("fit: refused — " + msg)
			return


# =====================================================================================  build

## Stamp the plan into `world`: level a pad, build the prefab (plan-local, front = +z), rotate it to the
## facing, write it inside the lot. origin = (lot_x0, ground_y, lot_z0). Returns door/floor/stair info.
static func build(plan: BuildingPlan, world: VoxelVolume, origin: Vector3i, opts := {}) -> Dictionary:
	var ref_msg := plan_refused(plan)
	if ref_msg != "":
		return {refused = ref_msg}
	var pf := prefab(plan, opts)
	return stamp(plan, pf, world, origin, opts)


## The house alone in its own volume, from the plan alone (cacheable). Keys: vol, c (CottageBuilder), lo/hi
## (bbox of written voxels, local), y0 (local floor line), hash.
static func prefab(plan: BuildingPlan, opts := {}) -> Dictionary:
	var pal := VoxelPalette.new(&"cottage")
	var pad_w := plan.verge + 8
	var pad_e := plan.verge + 8
	if not plan.lean_to.is_empty():
		if str(plan.lean_to.side) == "west":
			pad_w = maxi(pad_w, int(plan.lean_to.depth) + 8)
		else:
			pad_e = maxi(pad_e, int(plan.lean_to.depth) + 8)
	if str(plan.chimney.side) != "" and str(plan.chimney.get("style", &"gable")) == "gable":
		var ch_ext := int(plan.chimney.breast_depth) + 8
		if str(plan.chimney.side) == "west":
			pad_w = maxi(pad_w, ch_ext)
		else:
			pad_e = maxi(pad_e, ch_ext)
	var pad_n := plan.jetty_n() + plan.eave + 8
	var pad_s := plan.jetty_s() + maxi(plan.eave + 16, 24)
	if not plan.wing.is_empty():
		pad_s = maxi(pad_s, int(plan.wing.depth) * plan.bay + plan.verge + 14)
	var ox := pad_w
	var oz := pad_n
	var oy := 12
	var span := plan.length_z() + plan.jetty_s() + plan.jetty_n() + 2 * plan.eave
	var up := int(plan.upper.get("h", 0)) + 3 if plan.storeys > 1.0 else 0
	var top := oy + plan.plate + up + int(span * 0.5 * plan.pitch) + 32
	var size := Vector3i(plan.length_x() + pad_w + pad_e + 4, top, plan.length_z() + pad_n + pad_s + 4)
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	# Preserve frozen plan.interior against CottageInterior household bounding mutation.
	var saved_interior: Dictionary = plan.interior.duplicate(true)
	var c := CottageBuilder.new(vol, pal, plan, Vector3i(ox, oy, oz))
	c.build()
	plan.interior = saved_interior
	var cond := CottageCondition.new(c, plan)
	cond.apply(opts)
	var data := vol.get_data()
	var lo := Vector3i(size.x, size.y, size.z)
	var hi := Vector3i(-1, -1, -1)
	var sx := size.x
	var sz := size.z
	var stride_y := sx * sz
	for z in sz:
		for x in sx:
			var top_y := vol.get_column_top(x, z)
			if top_y < 0:
				continue
			lo.x = mini(lo.x, x)
			hi.x = maxi(hi.x, x)
			lo.z = mini(lo.z, z)
			hi.z = maxi(hi.z, z)
			hi.y = maxi(hi.y, top_y)
			var col_off := x + sx * z
			var lim := mini(lo.y, top_y + 1)
			for y in lim:
				if data[col_off + y * stride_y] != 0:
					lo.y = y
					break
	return {vol = vol, pal = pal, c = c, lo = lo, hi = hi, y0 = oy, size = size, hash = hash64(data), cond = cond}


## Fast C++ SHA-256 over raw prefab bytes, folded to a deterministic 64-bit int (determinism gate).
static func hash64(data: PackedByteArray) -> int:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(data)
	var d := hc.finish()
	return d.decode_s64(0)


## FNV-1a 64 over bytes (kept for small buffers).
static func fnv64(data: PackedByteArray) -> int:
	var h := -3750763034362895579          # 0xcbf29ce484222325
	for b in data:
		h = (h ^ b) * 1099511628211
	return h


## Local (prefab) column -> world column for a facing; W, D = the local bbox size (x, z).
static func rot(facing: StringName, lx: int, lz: int, W: int, D: int) -> Vector2i:
	match facing:
		&"north":
			return Vector2i(W - 1 - lx, D - 1 - lz)
		&"east":
			return Vector2i(lz, W - 1 - lx)
		&"west":
			return Vector2i(D - 1 - lz, lx)
	return Vector2i(lx, lz)


static func rot_dir(facing: StringName, d: Vector3i) -> Vector3i:
	var a := rot(facing, d.x, d.z, 1, 1) - rot(facing, 0, 0, 1, 1)
	return Vector3i(a.x, d.y, a.y)


static func stamp(plan: BuildingPlan, pf: Dictionary, world: VoxelVolume, origin: Vector3i, opts := {}) -> Dictionary:
	var ref_msg := plan_refused(plan)
	if ref_msg != "":
		return {refused = ref_msg}
	var lot_r := plan_lot(plan)
	if lot_r.size.x <= 0 or lot_r.size.y <= 0:
		return {refused = "lot has non-positive area"}
	var vol: VoxelVolume = pf.vol
	var c: CottageBuilder = pf.c
	var lo: Vector3i = pf.lo
	var hi: Vector3i = pf.hi
	var W := hi.x - lo.x + 1
	var D := hi.z - lo.z + 1
	var p_facing := plan_facing(plan)
	var raw_facing := StringName(str(opts.get("force_facing", p_facing)).strip_edges().to_lower())
	var facing: StringName = raw_facing if FACINGS.has(raw_facing) else (p_facing if FACINGS.has(p_facing) else &"south")
	var lot := Rect2i(origin.x, origin.z, lot_r.size.x, lot_r.size.y)
	# Where the rotated bbox goes: centred along the road edge, its front SETBACK inside the road edge.
	var RW := W if facing in [&"south", &"north"] else D
	var RD := D if facing in [&"south", &"north"] else W
	var base := Vector2i.ZERO
	match facing:
		&"south":
			base = Vector2i(lot.position.x + (lot.size.x - RW) / 2, lot.end.y - SETBACK - RD)
		&"north":
			base = Vector2i(lot.position.x + (lot.size.x - RW) / 2, lot.position.y + SETBACK)
		&"east":
			base = Vector2i(lot.end.x - SETBACK - RW, lot.position.y + (lot.size.y - RD) / 2)
		&"west":
			base = Vector2i(lot.position.x + SETBACK, lot.position.y + (lot.size.y - RD) / 2)
	if RW <= lot.size.x:
		base.x = clampi(base.x, lot.position.x, lot.end.x - RW)
	if RD <= lot.size.y:
		base.y = clampi(base.y, lot.position.y, lot.end.y - RD)
	var dy := origin.y - int(pf.y0)
	var L := func(p: Vector3i) -> Vector3i:            # local voxel -> world voxel
		var q := rot(facing, p.x - lo.x, p.z - lo.z, W, D)
		return Vector3i(base.x + q.x, p.y + dy, base.y + q.y)
	var fdir := rot_dir(facing, Vector3i(0, 0, 1))
	# Pad: the rotated footprint grown by 4 and the approach to the road edge: solid 10 deep (no hollow
	# cavities under thin crusts), clear all the way up (no overhanging rock shelves).
	var foot := Rect2i(base, Vector2i(RW, RD))
	var pad := foot.grow(4)
	var doors: Array = c.anchors.get(&"doors", [])
	var door_l: Vector3i = doors[0].at if not doors.is_empty() else Vector3i((c.x0 + c.x1) / 2, c.y0 + 7, c.z1)
	var door_w: Vector3i = L.call(door_l)
	var lat := Vector3i(absi(fdir.z), 0, absi(fdir.x))
	var appr := Rect2i(Vector2i(door_w.x, door_w.z) - Vector2i(lat.x, lat.z) * 10, Vector2i.ONE).expand(
			Vector2i(door_w.x, door_w.z) + Vector2i(lat.x, lat.z) * 10 + Vector2i(fdir.x, fdir.z) * (SETBACK + RD))
	appr = appr.intersection(lot)
	var ground: int = int(opts.get("ground_id", (pf.pal as VoxelPalette).groups[&"dirt"][0]))
	var wsz := world.get_size()
	var clear_top := wsz.y - 1
	var y_lo := maxi(0, origin.y - 10)
	for r: Rect2i in [pad.intersection(lot), appr]:
		var rx0 := maxi(0, r.position.x)
		var rz0 := maxi(0, r.position.y)
		var rx1 := mini(wsz.x - 1, r.end.x - 1)
		var rz1 := mini(wsz.z - 1, r.end.y - 1)
		if rx0 > rx1 or rz0 > rz1:
			continue
		if origin.y <= clear_top:
			world.fill_box(Vector3i(rx0, origin.y, rz0), Vector3i(rx1, clear_top, rz1), 0)
		if y_lo <= origin.y - 1:
			world.fill_box(Vector3i(rx0, y_lo, rz0), Vector3i(rx1, origin.y - 1, rz1), ground)
	# The house (strictly clipped to lot AND world bounds).
	var data := vol.get_data()
	var size: Vector3i = pf.size
	var sx := size.x
	var sz := size.z
	var clip_x0 := maxi(0, lot.position.x)
	var clip_x1 := mini(wsz.x, lot.end.x)
	var clip_z0 := maxi(0, lot.position.y)
	var clip_z1 := mini(wsz.z, lot.end.y)
	for y in range(lo.y, hi.y + 1):
		var wy := y + dy
		if wy < 0 or wy >= wsz.y:
			continue
		for z in range(lo.z, hi.z + 1):
			var row := sx * (z + sz * y)
			for x in range(lo.x, hi.x + 1):
				var id := data[row + x]
				if id != 0:
					var q := rot(facing, x - lo.x, z - lo.z, W, D)
					var wx := base.x + q.x
					var wz := base.y + q.y
					if wx >= clip_x0 and wx < clip_x1 and wz >= clip_z0 and wz < clip_z1:
						world.set_voxel(wx, wy, wz, id)
	# Info, in world voxels.
	var G := c.y0 + 7
	var floors: Array = []
	var rooms := room_rects(plan, c)
	var floor_rects := {g = Rect2i()}
	for k: String in rooms:
		if k != "up":
			floor_rects.g = rooms[k] if (floor_rects.g as Rect2i).size == Vector2i.ZERO else floor_rects.g.merge(rooms[k])
	var cond: CottageCondition = pf.cond
	var levels := [[G, floor_rects.g]]
	if c._up_h > 0 and not cond.upper_gone:
		levels.append([c._y_up, rooms.up])
	for lv: Array in levels:
		var r: Rect2i = lv[1]
		var a: Vector3i = L.call(Vector3i(r.position.x, 0, r.position.y))
		var bq: Vector3i = L.call(Vector3i(r.end.x - 1, 0, r.end.y - 1))
		floors.append({y = int(lv[0]) + dy, walkable_cells_bbox = Rect2i(Vector2i(mini(a.x, bq.x), mini(a.z, bq.z)), Vector2i(absi(a.x - bq.x) + 1, absi(a.z - bq.z) + 1))})
	var links: Array = []
	for s: Dictionary in c.anchors.get(&"stairs", []):
		if cond.upper_gone or s.is_empty():
			continue
		var f0: Vector2i = s.foot[0]
		var t0: Vector2i = s.top
		links.append({from = L.call(Vector3i(f0.x, G, f0.y)), to = L.call(Vector3i(t0.x, c._y_up, t0.y))})
	var wrote := Rect2i(base, Vector2i(RW, RD))
	var street: Vector3i = door_w + fdir * 24
	street.y = origin.y
	return {door_world_pos = Vector3i(door_w.x, G + dy, door_w.z), door_facing = fdir, facing = facing, floors = floors,
			stair_links = links, street = street, footprint = wrote, lot = lot, hash = pf.hash, anchors = _world_anchors(c.anchors, L, facing),
			rooms = _world_rooms(rooms, L), local = {lo = lo, hi = hi, W = W, D = D, base = base, dy = dy}, condition = plan_condition(plan)}


## Room rects in plan-local voxels (as CottageInterior/walkability compute them).
static func room_rects(plan: BuildingPlan, c: CottageBuilder) -> Dictionary:
	var rooms := {main = Rect2i(c.x0 + 1, c.z0 + 1, c.x1 - c.x0 - 1, c.z1 - c.z0 - 1)}
	if not plan.wing.is_empty():
		var wl: int = int(plan.wing.bays) * plan.bay
		var wx0 := c.x0 + wing_bay0(plan) * plan.bay
		rooms.wing = Rect2i(wx0 + 1, c.z1 + 2, wl - 1, int(plan.wing.depth) * plan.bay - 2)
	if not plan.lean_to.is_empty():
		var l: Dictionary = plan.lean_to
		var dep: int = l.depth
		var xlo := c.x1 if str(l.side) == "east" else c.x0 - dep
		var lz0 := c.z0 + int(l.z_lo_bays) * plan.bay
		rooms.lean = Rect2i(xlo + 1, lz0 + 1, dep - 1, c.z1 - lz0 - 1)
	if c._up_h > 0:
		rooms.up = Rect2i(c.x0 + 1, c.rz0 + 1, c.x1 - c.x0 - 1, c.rz1 - c.rz0 - 1)
	return rooms


static func _world_rooms(rooms: Dictionary, L: Callable) -> Dictionary:
	var out := {}
	for k: String in rooms:
		var r: Rect2i = rooms[k]
		var a: Vector3i = L.call(Vector3i(r.position.x, 0, r.position.y))
		var b: Vector3i = L.call(Vector3i(r.end.x - 1, 0, r.end.y - 1))
		out[k] = Rect2i(Vector2i(mini(a.x, b.x), mini(a.z, b.z)), Vector2i(absi(a.x - b.x) + 1, absi(a.z - b.z) + 1))
	return out


static func _world_anchors(a: Dictionary, L: Callable, facing: StringName) -> Dictionary:
	var out := {}
	var tv := func(p: Variant) -> Variant:
		if p is Vector3i:
			return L.call(p)
		if p is Vector3:
			var qv: Vector3i = L.call(Vector3i(int(floorf(p.x)), int(floorf(p.y)), int(floorf(p.z))))
			return Vector3(qv) + Vector3(0.5, 0.0, 0.5)
		if p is Vector2i:
			var q: Vector3i = L.call(Vector3i(p.x, 0, p.y))
			return Vector2i(q.x, q.z)
		return p
	var rot2 := func(d: Variant) -> Vector2i:
		var dv := Vector3i(d.x, 0, d.y) if d is Vector2i else Vector3i(d)
		var r := rot_dir(facing, dv)
		return Vector2i(r.x, r.z)
	for k: StringName in a:
		var v: Variant = a[k]
		match k:
			&"doors":
				out[k] = (v as Array).map(func(d: Dictionary) -> Dictionary:
					var e := d.duplicate()
					e.at = L.call(d.at)
					e.n = rot_dir(facing, d.n)
					if d.has("hinge"):
						e.hinge = L.call(d.hinge)
					return e)
			&"uses":
				out[k] = (v as Array).map(func(u: Dictionary) -> Dictionary:
					var e := u.duplicate()
					e.at = (u.at as Array).map(tv)
					return e)
			&"pieces":
				out[k] = (v as Array).map(func(pc: Dictionary) -> Dictionary:
					var e := pc.duplicate()
					e.o = L.call(pc.o)
					e.a = rot2.call(pc.a)
					e.d = rot2.call(pc.d)
					return e)
			&"stairs":
				out[k] = (v as Array).map(func(s: Dictionary) -> Dictionary:
					if s.is_empty():
						return s
					var e := s.duplicate()
					e.foot = (s.foot as Array).map(tv)
					e.top = tv.call(s.top)
					e.path = (s.get("path", []) as Array).map(tv)
					return e)
			&"windows":
				out[k] = (v as Array).map(func(wv: Array) -> Array: return [L.call(wv[0]), rot_dir(facing, wv[1])])
			_:
				if v is Vector3i:
					out[k] = L.call(v)
				elif v is Array:
					out[k] = (v as Array).map(tv)
				else:
					out[k] = v
	return out


# =====================================================================================  data

static func reset_cache() -> void:
	_data_lock.lock()
	_data_dir_cache = ""
	_data_cache.clear()
	_data_lock.unlock()


static func data_dir() -> String:
	if DataRoot.has_override():
		return DataRoot.dir()
	_data_lock.lock()
	var out := _data_dir_locked()
	_data_lock.unlock()
	return out


static func _data_dir_locked() -> String:
	if _data_dir_cache != "" and DirAccess.dir_exists_absolute(_data_dir_cache.path_join("cultures")):
		return _data_dir_cache
	var resolved := DataRoot.dir()
	if DirAccess.dir_exists_absolute(resolved.path_join("cultures")) or FileAccess.file_exists(resolved.path_join("cultures/hearthfolk.json")):
		_data_dir_cache = resolved
		return _data_dir_cache
	push_error("CottageGrammar: data/ directory not found at %s" % resolved)
	return resolved


## The parsed file is shared by every caller (read it, never write it). Thread-safe.
static func _load(rel: String) -> Dictionary:
	_data_lock.lock()
	var out := _load_locked(rel)
	_data_lock.unlock()
	return out


static func _load_locked(rel: String) -> Dictionary:
	if _data_cache.has(rel):
		return _data_cache[rel]
	var path := DataRoot.biome_file(data_dir().path_join(rel))
	var d := {}
	var layered := DataPacks.overlaid_rel(path)
	if layered != "":
		# Layered read (docs/prod/packs/DESIGN.md): a theme override or a data pack touches this file.
		var merged: Variant = DataPacks.load_json(layered)
		if merged is Dictionary:
			d = merged
		else:
			push_warning("CottageGrammar: missing data file %s" % path)
	elif FileAccess.file_exists(path):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if j is Dictionary:
			d = j
		else:
			push_warning("CottageGrammar: invalid JSON object in %s" % path)
	else:
		push_warning("CottageGrammar: missing data file %s" % path)
	_data_cache[rel] = d
	return d
