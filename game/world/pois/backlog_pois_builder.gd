class_name BacklogPoisBuilder
extends RefCounted
## Native voxel builder for all 5 planned backlog Biome POIs (`docs/BACKLOG.md` lines 38-44,
## `data/biomes/_pois.json`) built on canonical `VoxelVolume`, `VoxelPalette`, `Masonry`,
## `M4BiomeData`, `M4Ops`, `M5Ops`, `M5StructureBuilder`, `Flora`, and `RealmRng`.
##
## Exact 5 POIs:
##   1. `woodcutters_camp`          (`mixed_forest`, non-dark)
##   2. `charcoal_burners_clearing` (`mixed_forest`, non-dark, live MatterSim smoulder/flare hook)
##   3. `hunting_lodge`             (`mixed_forest`, dark, strict content.gore off/low/full isolation)
##   4. `sand_swallowed_caravan`    (`desert_dunes`, dark, migrating_dunes bury/reveal + Chronicle cargo + gore)
##   5. `mirage_shrine`             (`desert_dunes`, non-dark, dawn/dusk solidity + heat-haze + water_bowl)
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded foundation pad)
##   - 0 lot overflow (strictly within lot bounds horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `-Z`, `+X`, `-X`) with exact anchor/slot/dark_anchor transforms
##   - Palette strictly < 255 entries (`<= 225`) and compatible with shared `VoxelVolume` binding
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons)

const ALL_POIS: Array[StringName] = [
	&"woodcutters_camp",
	&"charcoal_burners_clearing",
	&"hunting_lodge",
	&"sand_swallowed_caravan",
	&"mirage_shrine",
]

const DARK_POIS: Array[StringName] = [
	&"hunting_lodge",
	&"sand_swallowed_caravan",
]

const NON_DARK_POIS: Array[StringName] = [
	&"woodcutters_camp",
	&"charcoal_burners_clearing",
	&"mirage_shrine",
]

const DEFAULT_BIOME := {
	&"woodcutters_camp": &"mixed_forest",
	&"charcoal_burners_clearing": &"mixed_forest",
	&"hunting_lodge": &"mixed_forest",
	&"sand_swallowed_caravan": &"desert_dunes",
	&"mirage_shrine": &"desert_dunes",
}

const LOT_SIZES := {
	&"woodcutters_camp":          Vector3i(136, 92, 128),
	&"charcoal_burners_clearing": Vector3i(136, 92, 128),
	&"hunting_lodge":             Vector3i(152, 168, 136),
	&"sand_swallowed_caravan":    Vector3i(136, 72, 128),
	&"mirage_shrine":             Vector3i(116, 96, 116),
}

const GORE_LEVELS: Array[StringName] = [&"off", &"low", &"full"]
const GROUND_PAD_DEPTH := 12

## Dawn & dusk solidity windows for `mirage_shrine` (docs/BACKLOG.md line 44 & _pois.json).
const MIRAGE_DAWN_START := 6.0
const MIRAGE_DAWN_END := 7.0
const MIRAGE_DUSK_START := 18.0
const MIRAGE_DUSK_END := 19.0

## Lean palette shade caps preserving CottageBuilder's 4-shade roof groups (`straw`, `reedthatch`,
## `shingle`, `slate`, `tile`, `turf`) and 4-shade `ashlar`, so all POIs stay strictly <= 225/255.
const _POI_SHADE_CAPS := {
	&"wood": 2, &"goak": 2, &"ochre": 2, &"brick": 2, &"sridge": 1, &"pot": 2, &"paint": 1, &"quilt": 2,
	&"ash": 2, &"sand": 2, &"mud": 1, &"pebble": 1, &"soil": 1,
	&"moss": 3, &"fern": 1, &"leaf": 1, &"reed": 1, &"bush": 1,
	&"tuft": 1, &"stained": 2, &"fish": 1, &"bread": 1, &"cheese": 1,
	&"meat": 1, &"ale": 1, &"clay": 1, &"granite": 2,
	&"deepmoss": 2, &"lakegrass": 2, &"goldlitter": 2, &"willowbark": 2, &"beechbark": 2,
	&"rug": 3,
}

const _POI_DARK_GROUPS := [
	[&"cstone", ["#5e5a54", "#4e4a45", "#706b64"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"rag",    ["#5a5244", "#464036"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"chalk",  ["#e8e4d8"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"seep",   ["#2a2824"],                       0.0, false, VoxelPalette.Surface.SEEP],
	[&"stain",  ["#3a1410", "#521c14"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"gore",   ["#2a0a08", "#3e100c", "#521812"], 0.0, false, VoxelPalette.Surface.SEEP],
]

## Forest flora extras needed by canonical `Flora.stump()` & `Flora.fallen_log()`.
const _FOREST_FLORA_GROUPS := [
	[&"deadwood", ["#7c7264", "#665c50"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"capred",   ["#b83428", "#94261c"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"capbrown", ["#7c5838", "#5e4028"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"stem",     ["#ded4be", "#c4b89e"], 0.0, false, VoxelPalette.Surface.SKIN],
]

## Desert dunes palette extras sourced from `data/biomes/desert_dunes.json` & `_shared_palette.json`.
const _DESERT_GROUPS := [
	[&"dunesand",      ["#e0b870", "#d4a860", "#ecc888", "#c89850"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"sandstone",     ["#c8a070", "#b89060", "#d8b084"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"adobe",         ["#c09a6a", "#b08a5a"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"desertvarnish", ["#5a3a2a", "#4a2e20"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"tilework",      ["#2a6a9a", "#e8e0c8", "#c8a040", "#1a4a6a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"deadwood",      ["#8c8070", "#766a5c"],                       0.0, false, VoxelPalette.Surface.WOOD],
	[&"oasiswater",    ["#4a8a9a", "#5aa0b0"],                       0.0, false, VoxelPalette.Surface.GLASS],
	[&"haze",          ["#f4dfa0", "#e8cc88"],                       0.45, true, VoxelPalette.Surface.GLASS],
]

## Caravan chest definitions ordered from shallowest to deepest sand reveal threshold.
const CARAVAN_CHESTS := [
	{"id": "chest_lead_wagon",      "max_bury_depth": 0.85, "local_pos": Vector3i(50, 4, 52), "label": "Lead Wagon Trade Chest"},
	{"id": "chest_spice_crate",     "max_bury_depth": 0.60, "local_pos": Vector3i(88, 2, 70), "label": "Spiced Silk Crate"},
	{"id": "chest_guild_strongbox", "max_bury_depth": 0.30, "local_pos": Vector3i(74, 0, 84), "label": "Sunken Guild Strongbox"},
]


static func _safe_int(v: Variant, fallback: int) -> int:
	if v is int:
		return v
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is bool:
		return 1 if v else 0
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
		if s.is_valid_float():
			var fv := s.to_float()
			return int(fv) if is_finite(fv) else fallback
	return fallback


static func _safe_float(v: Variant, fallback: float) -> float:
	if v is float:
		return float(v) if is_finite(float(v)) else fallback
	if v is int:
		return float(v)
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			var fv := s.to_float()
			return fv if is_finite(fv) else fallback
	return fallback


static func canonical_poi_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	if s.begins_with("planned:"):
		s = s.substr(8)
	var sn := StringName(s)
	if sn in ALL_POIS:
		return sn
	return &"woodcutters_camp"


static func _quantize_facing(raw: Variant) -> Vector3i:
	if raw is Vector3i:
		var v: Vector3i = raw
		if absi(v.x) >= absi(v.z) and v.x != 0:
			return Vector3i(signi(v.x), 0, 0)
		if v.z != 0:
			return Vector3i(0, 0, signi(v.z))
	elif raw is Vector3:
		var vf: Vector3 = raw
		if absf(vf.x) >= absf(vf.z) and absf(vf.x) > 0.01:
			return Vector3i(1 if vf.x > 0.0 else -1, 0, 0)
		if absf(vf.z) > 0.01:
			return Vector3i(0, 0, 1 if vf.z > 0.0 else -1)
	return Vector3i(0, 0, 1)


static func _resolve_gore(raw: Variant) -> StringName:
	var s := str(raw).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in GORE_LEVELS:
		return sn
	return &"low"


## Deterministic time-of-day solidity gate for `mirage_shrine`.
## Solid ONLY in the hour after dawn [06:00, 07:00) and the hour before dusk [18:00, 19:00).
static func mirage_phase_for_hour(hour_of_day: float) -> Dictionary:
	var h := DayLight.sun_hour(hour_of_day) if is_finite(hour_of_day) else 12.0
	if h >= MIRAGE_DAWN_START and h < MIRAGE_DAWN_END:
		return {
			"hour": h,
			"phase": &"solid_dawn",
			"window_id": &"dawn",
			"is_solid": true,
			"is_visible": true,
			"heat_haze": false,
			"haze_intensity": 0.0,
		}
	if h >= MIRAGE_DUSK_START and h < MIRAGE_DUSK_END:
		return {
			"hour": h,
			"phase": &"solid_dusk",
			"window_id": &"dusk",
			"is_solid": true,
			"is_visible": true,
			"heat_haze": false,
			"haze_intensity": 0.0,
		}
	# Heat-haze shimmer intensity peaks at scorching desert noon (12:00..15:00) and dims at night.
	var noon_dist := minf(absf(h - 13.0), 24.0 - absf(h - 13.0))
	var haze_i := clampf(1.0 - noon_dist / 8.0, 0.20, 1.0)
	return {
		"hour": h,
		"phase": &"heat_haze",
		"window_id": &"none",
		"is_solid": false,
		"is_visible": false,
		"heat_haze": true,
		"haze_intensity": snappedf(haze_i, 0.01),
	}


## Deterministic seasonal migrating-dunes bury depth [0.0..1.0] for `sand_swallowed_caravan`.
## 0.0 = fully uncovered trough (all chests reachable), 1.0 = dune-swallowed (0 chests reachable).
static func migrating_dunes_depth(day_index: int, world_seed: int, poi_instance_id: int) -> float:
	var phase_off := RealmRng.draw_f01(world_seed, poi_instance_id, RealmRng.STREAM_CNT_BIOME_QUIRK, 1, 0) * TAU
	# 90-day seasonal migration cycle matching desert_dunes.json `migrating_dunes` quirk.
	var wave := 0.5 - 0.5 * cos(float(day_index) * (TAU / 90.0) + phase_off)
	return snappedf(clampf(wave, 0.0, 1.0), 0.001)


## Returns which caravan chests are uncovered at a given `dune_bury_depth`.
static func reachable_caravan_chests(dune_bury_depth: float) -> Array[String]:
	var d := clampf(dune_bury_depth, 0.0, 1.0)
	var out: Array[String] = []
	for ch: Dictionary in CARAVAN_CHESTS:
		if d <= float(ch["max_bury_depth"]) + 1e-6:
			out.append(String(ch["id"]))
	return out


## Builds a lean, deterministic 8-bit `VoxelPalette` (< 225/255 entries) & biome profile for
## `mixed_forest` or `desert_dunes` directly from `data/biomes/*.json` & canonical M5 dark groups.
static func poi_profile(biome_id: StringName, culture: Variant = &"", data_dir := "") -> Dictionary:
	var is_desert := biome_id == &"desert_dunes"
	var base_biome: StringName = &"temperate_meadow" if is_desert else (&"mixed_forest" if biome_id == &"mixed_forest" else biome_id)
	var prof := M4BiomeData.profile(base_biome, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("poi_" + String(biome_id))
	var dst_entries: Array = compact.get("_entries")
	var desert_caps := {
		&"oakleaf": 1, &"pine": 1, &"grass": 1, &"flower": 1, &"bark": 1,
		&"pinebark": 1, &"dtimber": 2, &"dplank": 2, &"doak": 2, &"oak": 2,
	}
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_POI_SHADE_CAPS.get(gname, ids.size()))
		if is_desert and desert_caps.has(gname):
			cap = mini(cap, int(desert_caps[gname]))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 255:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for ditem: Array in _POI_DARK_GROUPS:
		if not compact.groups.has(ditem[0]):
			compact.register_group(ditem[0], ditem[1], float(ditem[2]), bool(ditem[3]), int(ditem[4]))
	var bmats: Dictionary = prof.materials
	bmats[&"cstone"] = &"cstone"
	bmats[&"bone"] = &"bone"
	bmats[&"rag"] = &"rag"
	bmats[&"chalk"] = &"chalk"
	bmats[&"stain"] = &"stain"
	bmats[&"gore"] = &"gore"
	bmats[&"seep"] = &"seep"

	if is_desert:
		var djson_v: Variant = DataRoot.load_json("biomes/desert_dunes.json")
		var sjson_v: Variant = DataRoot.load_json("biomes/_shared_palette.json")
		var dgroups: Dictionary = ((djson_v as Dictionary).get("palette", {}) as Dictionary).get("groups", {}) if djson_v is Dictionary else {}
		var sgroups: Dictionary = (sjson_v as Dictionary).get("groups", {}) if sjson_v is Dictionary else {}
		for item: Array in _DESERT_GROUPS:
			var gn: StringName = item[0]
			if compact.groups.has(gn):
				continue
			var hexes: Array = item[1]
			if dgroups.has(String(gn)):
				var dh: Array = (dgroups[String(gn)] as Dictionary).get("hex", hexes)
				if not dh.is_empty():
					hexes = dh.slice(0, mini(dh.size(), 4))
			elif sgroups.has(String(gn)):
				var sh: Array = (sgroups[String(gn)] as Dictionary).get("hex", hexes)
				if not sh.is_empty():
					hexes = sh.slice(0, mini(sh.size(), 4))
			compact.register_group(gn, hexes, float(item[2]), bool(item[3]), int(item[4]))
		prof.biome = &"desert_dunes"
		prof.biome_name = "Desert Dunes"
		if djson_v is Dictionary:
			prof.biome_json = djson_v
		var mats: Dictionary = prof.materials
		mats[&"ground"] = &"dunesand"
		mats[&"sub"] = &"dunesand"
		mats[&"path"] = &"sandstone"
		mats[&"stone"] = &"sandstone"
		mats[&"plinth"] = &"sandstone"
		mats[&"plaster"] = &"adobe"
		mats[&"timber"] = &"deadwood"
		mats[&"bark"] = &"deadwood"
		mats[&"tilework"] = &"tilework"
		mats[&"desertvarnish"] = &"desertvarnish"
		mats[&"water"] = &"oasiswater"
		mats[&"haze"] = &"haze"
		prof.masonry = &"ashlar"
		prof.roof_style = &"tile"
		prof.sky_tint = Color.html("#8ac0f8")
		prof.light_tint = Color.html("#fff0d0")
	else:
		for item: Array in _FOREST_FLORA_GROUPS:
			var gn: StringName = item[0]
			if not compact.groups.has(gn):
				compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))
		var mats: Dictionary = prof.materials
		mats[&"deadwood"] = &"deadwood"
		mats[&"capred"] = &"capred"
		mats[&"capbrown"] = &"capbrown"
		mats[&"stem"] = &"stem"

	prof.palette = compact
	return prof


## Pure deterministic planner for all 5 backlog POIs.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var poi_id := canonical_poi_id(spec.get("id", spec.get("poi_id", spec.get("type", &"woodcutters_camp"))))
	var def_biome: StringName = DEFAULT_BIOME.get(poi_id, &"mixed_forest")
	var raw_biome: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if raw_biome != null else def_biome
	if biome != &"mixed_forest" and biome != &"desert_dunes":
		biome = def_biome

	var world_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 101))), 101)
	var poi_inst_id := _safe_int(spec.get("poi_instance_id", ctx.get("poi_instance_id", 1)), 1)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var gore_level := _resolve_gore(spec.get("gore_level", spec.get("gore", ctx.get("gore_level", ctx.get("gore", &"low")))))
	var hour_of_day := _safe_float(spec.get("hour_of_day", ctx.get("hour_of_day", 18.5)), 18.5)
	var day_index := _safe_int(spec.get("day_index", ctx.get("day_index", 0)), 0)

	var dune_depth: float
	if spec.has("dune_bury_depth"):
		dune_depth = clampf(_safe_float(spec["dune_bury_depth"], 0.5), 0.0, 1.0)
	elif ctx.has("dune_bury_depth"):
		dune_depth = clampf(_safe_float(ctx["dune_bury_depth"], 0.5), 0.0, 1.0)
	else:
		dune_depth = migrating_dunes_depth(day_index, world_seed, poi_inst_id)

	var timber_consumed := clampi(_safe_int(spec.get("timber_consumed", ctx.get("timber_consumed", 2)), 2), 0, 10)
	var clamp_mode := StringName(str(spec.get("clamp_mode", ctx.get("clamp_mode", &"smouldering"))).strip_edges().to_lower())
	if clamp_mode != &"flaring":
		clamp_mode = &"smouldering"

	var canon_lot: Vector3i = LOT_SIZES.get(poi_id, Vector3i(136, 92, 128))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var mirage_info := mirage_phase_for_hour(hour_of_day) if poi_id == &"mirage_shrine" else {}

	return {
		"version": 1,
		"poi_id": poi_id,
		"poi_instance_id": poi_inst_id,
		"builder": "planned:" + String(poi_id),
		"dark": poi_id in DARK_POIS,
		"biome": biome,
		"seed": world_seed,
		"facing": facing,
		"gore_level": gore_level,
		"hour_of_day": hour_of_day,
		"day_index": day_index,
		"dune_bury_depth": dune_depth,
		"timber_consumed": timber_consumed,
		"clamp_mode": clamp_mode,
		"mirage_phase": mirage_info.get("phase", &"solid") if poi_id == &"mirage_shrine" else &"always_solid",
		"is_solid": bool(mirage_info.get("is_solid", true)) if poi_id == &"mirage_shrine" else true,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned POI into `world` anchored at `origin` (lot NW corner, origin.y = ground walk air level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm_plan := plan
	if not plan.has("version") or not plan.has("poi_id") or not plan.has("canon_lot_size"):
		norm_plan = plan_for(plan, {})

	var poi_id: StringName = canonical_poi_id(norm_plan["poi_id"])
	var biome: StringName = StringName(norm_plan.get("biome", DEFAULT_BIOME[poi_id]))
	var data_dir: String = str(norm_plan.get("data_dir", ""))
	var prof := poi_profile(biome, &"", data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing: Vector3i = _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm_plan.get("canon_lot_size", LOT_SIZES[poi_id])
	var dest_lot: Vector3i = norm_plan.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear pre-existing above-ground volume strictly inside destination lot
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := facing != Vector3i(0, 0, 1)
	if not need_stage:
		var st := _PoiBuildState.new(world, pal, prof, norm_plan, origin, canon_lot)
		_dispatch_poi(poi_id, st)
		_apply_poi_gore_dressing(st)
		return st.finalize()

	var pad := 12
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _PoiBuildState.new(stage_vol, pal, prof, norm_plan, s_origin, canon_lot)
	_dispatch_poi(poi_id, st)
	_apply_poi_gore_dressing(st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_poi(poi_id: StringName, st: _PoiBuildState) -> void:
	match poi_id:
		&"woodcutters_camp":
			_build_woodcutters_camp(st)
		&"charcoal_burners_clearing":
			_build_charcoal_burners_clearing(st)
		&"hunting_lodge":
			_build_hunting_lodge(st)
		&"sand_swallowed_caravan":
			_build_sand_swallowed_caravan(st)
		&"mirage_shrine":
			_build_mirage_shrine(st)


# ===================================================================== 1. woodcutters_camp

static func _build_woodcutters_camp(st: _PoiBuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var bark_g: StringName = st.mats.bark
	var roof_g: StringName = &"shingle"
	var seed_v: int = int(st.plan["seed"])
	var clearing_grow: int = int(st.plan.get("timber_consumed", 2))

	# Felling clearing dirt yard (radius grows subtly with Chronicle timber_consumed quirk!)
	var clear_r := 36.0 + float(clearing_grow) * 1.4
	for lz in range(8, st.lot.z - 6):
		for lx in range(8, st.lot.x - 8):
			var d := Vector2(float(lx - 68), float(lz - 66)).length()
			if d <= clear_r:
				var h := VoxelVolume.hash3(lx + seed_v, 11, lz)
				st.put_g(lx, -1, lz, &"path" if h > 0.35 else &"dirt")
	# Wide unobstructed south hauling track straight into the yard
	st.paint_path(54, 78, 76, st.lot.z - 2)
	# Sawdust scatter beneath the saw-pit
	for lz in range(46, 72):
		for lx in range(38, 68):
			if Vector2(lx - 52, lz - 58).length() <= 11.5:
				if VoxelVolume.hash3(lx + seed_v, 7, lz) > 0.32:
					st.put_g(lx, -1, lz, &"straw", 1)

	# 1) Timber Lean-To Shelter (NW: lx=14..52, lz=14..40, open south front with H1 >= 34!)
	var lx0 := 14
	var lx1 := 52
	var lz0 := 14
	var lz1 := 40
	st.paint_path(lx0, lz0, lx1, lz1, &"dirt")
	# Heavy corner timber posts (back y=-1..32, front y=-1..42 -> pitched upward toward wide open south front!)
	for px: int in [lx0, lx1 - 1]:
		st.fill_timber_box(Vector3i(px, -1, lz0), Vector3i(px + 1, 32, lz0 + 1), true, tim_g)
		st.fill_timber_box(Vector3i(px, -1, lz1 - 1), Vector3i(px + 1, 42, lz1), true, tim_g)
	st.fill_timber_box(Vector3i(lx0 + 19, -1, lz0), Vector3i(lx0 + 20, 32, lz0 + 1), true, tim_g)
	# Horizontal log back wall (lz=lz0..lz0+1, y=0..31) & west windbreak log wall (lx=lx0..lx0+1, y=0..33)
	st.fill_timber_box(Vector3i(lx0, 0, lz0), Vector3i(lx1, 31, lz0 + 1), false, bark_g)
	for lz in range(lz0, lz1 + 1):
		var wall_h := 31 + ((lz - lz0) * 10) / maxi(1, lz1 - lz0)
		st.fill_timber_box(Vector3i(lx0, 0, lz), Vector3i(lx0 + 1, wall_h, lz), false, bark_g)
	# Top purlins & pitched sloped shingle lean-to roof (6-connected solid courses, 0 floaters!)
	st.fill_timber_box(Vector3i(lx0 - 2, 32, lz0 - 2), Vector3i(lx1 + 2, 33, lz0 + 1), false, tim_g)
	st.fill_timber_box(Vector3i(lx0 - 2, 41, lz1 - 1), Vector3i(lx1 + 2, 42, lz1 + 2), false, tim_g)
	for lz in range(lz0 - 3, lz1 + 4):
		var t := clampf(float(lz - (lz0 - 3)) / float((lz1 + 3) - (lz0 - 3)), 0.0, 1.0)
		var ry := 32 + roundi(t * 11.0)
		for lx in range(lx0 - 3, lx1 + 4):
			st.put_g(lx, ry, lz, tim_g, 1)
			st.put_g(lx, ry + 1, lz, roof_g, posmod(lz + (lx / 4), 3))
			st.put_g(lx, ry + 2, lz, roof_g, posmod(lz, 2))
	# Interior lean-to furnishings: tool bench, supply barrels, stacked planks, woodcutter's cot & hanging lamp
	st.fill_timber_box(Vector3i(lx0 + 4, 0, lz0 + 3), Vector3i(lx0 + 20, 10, lz0 + 9), false, plk_g)
	st.put_g(lx0 + 9, 11, lz0 + 6, &"iron", 1)   # whetstone / saw blade
	st.put_g(lx0 + 10, 11, lz0 + 6, &"iron", 0)
	st.put_g(lx0 + 15, 11, lz0 + 5, &"lamp", 0)   # bench lantern
	st.kit.barrel(st.wp(lx0 + 26, 0, lz0 + 6), 3, 8)
	st.kit.crate(st.wp(lx1 - 12, 0, lz0 + 4), Vector3i(8, 7, 7))
	# Hanging warm lantern on right front post (y=36..39 -> bottom 36 >= 32!)
	st.fill_box_g(Vector3i(lx1 - 2, 39, lz1 + 1), Vector3i(lx1, 39, lz1 + 3), &"iron", 0)
	st.fill_box_g(Vector3i(lx1 - 2, 36, lz1 + 2), Vector3i(lx1, 38, lz1 + 4), &"iron", 0)
	st.put_g(lx1 - 1, 37, lz1 + 3, &"lamp", 0)
	st.add_light(Vector3(st.wp(lx1 - 1, 37, lz1 + 3)), &"LAMP", 1.35, 6.0)

	# 2) Canonical Saw-Pit & Sash-Saw Trestle (reuses M4Ops.saw_frame!)
	var sf := st.place_m4_op(&"saw_frame", Vector3i(48, 0, 58), {facing = Vector3i(0, 0, 1)})
	st.anchors[&"sawpit"] = sf.origin

	# 3) Timber X-Frame Sawbuck & Chopping Block (East-South clearing: lx=94, lz=78)
	_build_sawbuck(st, 94, 0, 78, tim_g, bark_g, plk_g)
	_build_chopping_block(st, 82, 0, 92, bark_g, plk_g, tim_g)
	st.anchors[&"sawbuck"] = st.wp(94, 0, 78)

	# 4) Stacked Log Piles (NE heavy timber rick + SW seasoned plank stack)
	_build_log_stack(st, 82, 0, 22, 28, 4, bark_g, plk_g, tim_g, false)
	_build_log_stack(st, 14, 0, 82, 24, 3, bark_g, plk_g, tim_g, true)
	# Neat sawn plank lumber pile beside sawpit (lx=86..110, lz=48..58)
	for row in 4:
		var py := row * 2
		for lx in range(86, 111):
			for lz in range(48, 59):
				if row % 2 == 0 or (lx % 6 < 2):
					st.put_g(lx, py, lz, plk_g, posmod(row + lx, 3))
					if row % 2 == 0:
						st.put_g(lx, py + 1, lz, plk_g, posmod(row + 1, 3))

	# 5) Authentic Cut Stumps & Fallen Trunks via canonical `Flora` ops (BACKLOG line 40!)
	var fl := Flora.new(st.vol, st.pal)
	fl.v2 = true
	var stump_spots: Array[Vector2i] = [
		Vector2i(118, 36),
		Vector2i(118, 66),
		Vector2i(112, 98),
		Vector2i(22, 110),
		Vector2i(40, 108),
		Vector2i(74, 20),
	]
	for si in stump_spots.size():
		var sp: Vector2i = stump_spots[si]
		var w := st.wp(sp.x, -1, sp.y)
		fl.stump(w.x, w.y, w.z, seed_v + 301 + si * 37)
	# Two fallen felled trunks along outer clearing fringes (clamped comfortably inside lot!)
	var log_spots: Array = [
		[Vector2i(94, 112), 26.0],
		[Vector2i(18, 62), 22.0],
	]
	for li in log_spots.size():
		var lp_v: Vector2i = log_spots[li][0]
		var llen: float = float(log_spots[li][1])
		var w := st.wp(lp_v.x, 0, lp_v.y)
		fl.fallen_log(w.x, w.y, w.z, seed_v + 601 + li * 53, llen)
	# Clamp any rare fringe spore outside lot & prune any single detached flora voxel if generated
	_sanitize_flora_region(st)

	# 6) Walkability, Door & Slots
	st.door_world_pos = st.wp(68, 0, 88)
	st.walk_start_world = st.wp(68, 0, 118)
	st.walk_target_world = st.wp(34, 0, 32)
	st.walk_waypoints_world = [
		st.wp(68, 0, 118),
		st.wp(70, 0, 82),
		st.wp(72, 0, 56),
		st.wp(66, 0, 44),
		st.wp(34, 0, 44),
		st.wp(34, 0, 32),
	]
	st.floors = [
		{id = &"clearing", name = &"felling_clearing", y = st.origin.y, rect = Rect2i(st.origin.x + 14, st.origin.z + 16, 104, 96), rooms = [&"felling_clearing", &"leanto_shelter"]},
	]
	st.add_slot(&"work", &"woodcutter_sawpit", st.wp(48, 0, 74), &"clearing", &"felling_clearing", Vector3i(0, 0, -1), &"saw_frame")
	st.add_slot(&"work", &"woodcutter_sawbuck", st.wp(94, 0, 92), &"clearing", &"felling_clearing", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"woodcutter_leanto", st.wp(34, 0, 32), &"clearing", &"leanto_shelter", Vector3i(0, 0, 1))
	st.anchors[&"leanto"] = st.wp(34, 0, 28)
	st.cutaway_y = 48


# ===================================================================== 2. charcoal_burners_clearing

static func _build_charcoal_burners_clearing(st: _PoiBuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var bark_g: StringName = st.mats.bark
	var seed_v: int = int(st.plan["seed"])
	var is_flaring: bool = st.plan.get("clamp_mode", &"smouldering") == &"flaring"

	# Darkened soot-and-earth charcoal burning ring + south path
	for lz in range(12, st.lot.z - 8):
		for lx in range(52, st.lot.x - 8):
			var d := Vector2(float(lx - 90), float(lz - 60)).length()
			if d <= 36.0:
				var h := VoxelVolume.hash3(lx + seed_v, 19, lz)
				if d <= 22.0 and h > 0.45:
					st.put_g(lx, -1, lz, &"ash" if h > 0.7 else &"char")
				else:
					st.put_g(lx, -1, lz, &"dirt")
	st.paint_path(24, 72, 76, st.lot.z - 2)
	st.paint_path(52, 68, 76, 86, &"dirt")

	# 1) Turf-Roofed Charcoal Burner's Hut (west: lx=10..58, lz=18..66, reuses M4 cottage shell with turf roof!)
	var ox := 10
	var oz := 18
	var bp := st.make_cottage_plan(3, 3, 1.0, {
		south = ["window", "door", "brace_r"],
		north = ["brace_l", "window", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}, {
		plate = 46,
		roof_style = &"turf",
		chimney = {side = &"west", breast_half = 5, breast_depth = 6, stack_half = 3, stack_depth = 4, shoulder = 18, above_apex = 7},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := cb.y0 + 7
	st.kit.bed(Vector3i(cb.x1 - 17, g_y, cb.z0 + 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 14, 24, &"plain", seed_v)
	st.kit.chest(Vector3i(cb.x0 + 8, g_y, cb.z0 + 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)
	st.kit.barrel(Vector3i(cb.x1 - 7, g_y, cb.z1 - 7), 3, 8)
	st.kit.candle(Vector3i(cb.x0 + 14, g_y + 10, cb.z0 + 7), 3)

	# 2) Primary Earth-Covered Domed Charcoal Clamp (reuses canonical M4Ops.charcoal_clamp!)
	var clamp_origin := Vector3i(94, 0, 52)
	var cc1 := st.place_m4_op(&"charcoal_clamp", clamp_origin, {facing = Vector3i(0, 0, 1), radius = 16, height = 21})
	# If in active flare visual mode, brighten the open draft vent & top crown with hot flame tongues!
	if is_flaring:
		for dy in range(18, 25):
			var r := 2 if dy < 22 else 1
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if absi(dx) + absi(dz) <= r + 1:
						st.put_g(clamp_origin.x + dx, dy, clamp_origin.z + dz, &"hot" if dy >= 21 else &"ember", 0)
		for dy in range(1, 5):
			st.put_g(clamp_origin.x, dy, clamp_origin.z + 15, &"hot", 0)
			st.put_g(clamp_origin.x - 1, dy, clamp_origin.z + 15, &"ember", 0)
			st.put_g(clamp_origin.x + 1, dy, clamp_origin.z + 15, &"ember", 0)
	st.add_light(Vector3(st.wp(clamp_origin.x, 22, clamp_origin.z)), &"FIRE", 2.1 if is_flaring else 1.25, 8.0)

	# 3) Secondary Smaller Cooling / Billet Clamp (SE: lx=106, lz=94, r=10, h=13)
	var cc2 := st.place_m4_op(&"charcoal_clamp", Vector3i(106, 0, 94), {facing = Vector3i(0, 0, 1), radius = 10, height = 13})

	# 4) Wooden Inspection Ladders leaning cleanly onto primary clamp shoulder (6-connected!)
	_build_inspection_ladder(st, clamp_origin.x - 16, 0, clamp_origin.z + 4, 1, 0, 18, tim_g, plk_g)
	_build_inspection_ladder(st, clamp_origin.x + 2, 0, clamp_origin.z + 17, 0, -1, 18, tim_g, plk_g)

	# 5) Stacked Billet Cordwood Ricks, Water Quench Trough, Charcoal Sacks & Chopping Stump
	_build_log_stack(st, 66, 0, 16, 22, 3, bark_g, plk_g, tim_g, false)
	# Water quench trough (dousing flares!) at lx=66..78, lz=84..90
	st.fill_timber_box(Vector3i(66, -1, 84), Vector3i(78, 6, 90), false, tim_g)
	st.clear_box(Vector3i(68, 3, 86), Vector3i(76, 6, 88))
	st.fill_box_g(Vector3i(68, 3, 86), Vector3i(76, 5, 88), &"dwater", 0)
	# Charcoal sacks lined along hut east wall
	st.kit.sack(st.wp(63, 0, 44), 4)
	st.kit.sack(st.wp(63, 0, 54), 4)
	st.kit.sack(st.wp(63, 0, 64), 4)
	_build_chopping_block(st, 82, 0, 102, bark_g, plk_g, tim_g)
	# Two forest stumps framing outer corners via canonical Flora
	var fl := Flora.new(st.vol, st.pal)
	fl.v2 = true
	var ws1 := st.wp(118, -1, 18)
	fl.stump(ws1.x, ws1.y, ws1.z, seed_v + 401)
	var ws2 := st.wp(20, -1, 108)
	fl.stump(ws2.x, ws2.y, ws2.z, seed_v + 439)
	_sanitize_flora_region(st)

	# 6) Export MatterSim fire & smoke emitter anchors!
	st.anchors[&"smoke_emitter"] = cc1.anchors.get(&"smoke", st.wp(clamp_origin.x, 22, clamp_origin.z))
	st.anchors[&"clamp_core"] = st.wp(clamp_origin.x, 12, clamp_origin.z)
	st.anchors[&"clamp_vent"] = st.wp(clamp_origin.x, 2, clamp_origin.z + 15)
	st.anchors[&"secondary_smoke"] = cc2.anchors.get(&"smoke", st.wp(106, 14, 94))
	st.anchors[&"quench_trough"] = st.wp(72, 4, 87)

	var d0: Dictionary = cb.anchors.doors[0]
	st.door_world_pos = d0.at
	st.door_facing = d0.n
	st.walk_start_world = st.wp(46, 0, 114)
	st.walk_target_world = Vector3i(cb.x0 + 24, g_y, cb.z0 + 24)
	st.walk_waypoints_world = [
		st.wp(46, 0, 114),
		st.wp(46, 0, 92),
		st.wp(34, 0, 82),
		Vector3i(cb.x0 + 24, g_y, cb.z1 - 4),
		Vector3i(cb.x0 + 24, g_y, cb.z0 + 24),
	]
	st.floors = [
		{id = &"hut", name = &"burner_hut", y = g_y, rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1), rooms = [&"burner_hut"]},
		{id = &"clearing", name = &"charcoal_clearing", y = st.origin.y, rect = Rect2i(st.origin.x + 56, st.origin.z + 20, 70, 92), rooms = [&"charcoal_clearing"]},
	]
	st.add_slot(&"work", &"charcoal_clamp_tend", st.wp(80, 0, 72), &"clearing", &"charcoal_clearing", Vector3i(1, 0, -1), &"charcoal_clamp")
	st.add_slot(&"work", &"charcoal_quench_post", st.wp(72, 0, 96), &"clearing", &"charcoal_clearing", Vector3i(0, 0, -1))
	st.add_slot(&"sleep", &"burner_hut_cot", Vector3i(cb.x0 + 24, g_y, cb.z0 + 22), &"hut", &"burner_hut", Vector3i(1, 0, 0))
	st.cutaway_y = 44


# ===================================================================== 3. hunting_lodge (dark)

static func _build_hunting_lodge(st: _PoiBuildState) -> void:
	st.fill_ground_pad()
	var tim_g: StringName = st.mats.timber
	var plk_g: StringName = st.mats.plank
	var bark_g: StringName = st.mats.bark
	var seed_v: int = int(st.plan["seed"])

	# 1) Two-Storey Timber Hunting Lodge (reuses M8 hunting_lodge architecture on M4 cottage shell!)
	var bx := 6
	var bz := 3
	var ox := 28
	var oz := 14
	var bp := st.make_cottage_plan(bx, bz, 2.0, {
		south = ["brace_l", "window", "door", "window", "window", "brace_r"],
		north = ["brace_l", "window", "plain", "window", "plain", "brace_r"],
		west = ["brace_l", "plain", "brace_r"],
		east = ["brace_l", "window", "brace_r"],
	}, {
		plate = 44,
		upper_h = 38,
		jetty_s = 2,
		chimney = {side = &"west", breast_half = 6, breast_depth = 7, stack_half = 3, stack_depth = 4, shoulder = 22, above_apex = 8},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		porch = {style = &"hood"},
		flower_boxes = false,
	})
	var cb := st.build_cottage_shell(bp, Vector3i(ox, 0, oz))
	var g_y := 7
	var door_x := ox + 2 * 16 + 8  # 68
	var door_z := oz + bz * 16 + 1 # 63

	# Broad approach road & forecourt gravel yard
	st.paint_path(door_x - 10, door_z + 1, door_x + 10, st.lot.z - 2)
	st.paint_path(18, door_z + 8, st.lot.x - 16, door_z + 24, st.mats.path)

	# 2) Iconic Mounted Antler Racks on Lodge South Gable & Flanking Trophy Plaques!
	_build_antler_rack(st, door_x, 45, door_z + 3)
	_build_antler_rack(st, ox + 18, 30, door_z + 1, 5)
	_build_antler_rack(st, ox + 78, 30, door_z + 1, 5)
	# Interior great hall furnishings (clear of doorway & central hall path!)
	st.kit.table(st.wp(ox + 64, g_y, oz + 24), 20, 12, 12)
	st.kit.stool(st.wp(ox + 68, g_y, oz + 20))
	st.kit.stool(st.wp(ox + 76, g_y, oz + 20))
	st.kit.barrel(st.wp(ox + 86, g_y, oz + 6), 3, 8)
	st.kit.chest(st.wp(ox + 8, g_y, oz + 6), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)
	st.add_light(Vector3(st.wp(door_x, g_y + 24, oz + 24)), &"FIRE", 1.35, 6.5)

	# 3) Fenced Hound Kennel Yard (SW forecourt: lx=10..52, lz=84..122, open east gate lz=94..112!)
	_build_hound_kennel(st, 10, 84, 52, 122, tim_g, plk_g, bark_g)

	# 4) Timber Skinning & Game Rack (East yard: lx=116..140, lz=76..94)
	_build_skinning_rack(st, 128, 0, 84, tim_g, plk_g)

	# 5) Poacher's Gibbet at the Gate (SE forecourt: lx=96, lz=108, reuses canonical M5Ops.gibbet!)
	# Placed openly beside the south gate road with clear camera line-of-sight to BOTH cage & ground beneath!
	var gib := st.place_m5_op(&"gibbet", Vector3i(96, 0, 108), {facing = Vector3i(0, 0, 1)})
	var cage_ctr: Vector3i = gib.anchors.get(&"cage_center", st.wp(110, 21, 108))
	var cage_loc := cage_ctr - st.origin

	# 6) Strict `dark_anchors` for `content.gore` (`off` / `low` / `full`) isolation (0 leaks outside!):
	# Anchor A: Inside iron gibbet cage (y = 21..36, centered at cage_loc)
	st.register_dark_anchor(
		&"lodge_poacher_gibbet_cage",
		&"poacher_gibbet_cage",
		Vector3i(cage_loc.x - 3, 21, cage_loc.z - 3),
		Vector3i(cage_loc.x + 3, 36, cage_loc.z + 3),
		Vector3i(cage_loc.x, 21, cage_loc.z)
	)
	# Anchor B: Ground verge right below/in front of gibbet cage (deer carcass / gnawed bones in full!)
	st.register_dark_anchor(
		&"lodge_gibbet_ground",
		&"gibbet_ground_carcass",
		Vector3i(cage_loc.x - 4, -1, cage_loc.z + 6),
		Vector3i(cage_loc.x + 6, 4, cage_loc.z + 14),
		Vector3i(cage_loc.x + 1, 0, cage_loc.z + 10)
	)
	# Anchor C: Tamped earth directly under skinning rack (lx=122..134, ly=-1, lz=80..88)
	st.register_dark_anchor(
		&"lodge_skinning_drip",
		&"floor_stain",
		Vector3i(122, -1, 80),
		Vector3i(134, -1, 88),
		Vector3i(128, -1, 84)
	)

	var _unused_seed := seed_v
	st.anchors[&"antler_gable"] = st.wp(door_x, 47, door_z + 4)
	st.anchors[&"kennel_gate"] = st.wp(52, 0, 103)
	st.anchors[&"skinning_rack"] = st.wp(128, 0, 84)
	st.anchors[&"gibbet_gate"] = st.wp(96, 0, 108)

	st.door_world_pos = st.wp(door_x, g_y, door_z)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(door_x, 0, 124)
	st.walk_target_world = st.wp(door_x, g_y, oz + 26)
	st.walk_waypoints_world = [
		st.wp(door_x, 0, 124),
		st.wp(door_x, 0, 88),
		st.wp(door_x, 0, 76),
		st.wp(door_x, g_y, door_z - 2),
		st.wp(door_x, g_y, oz + 26),
	]
	st.floors = [
		{id = &"forecourt", name = &"kennel_forecourt", y = st.origin.y, rect = Rect2i(st.origin.x + 14, st.origin.z + 72, 120, 56), rooms = [&"kennel_yard", &"gibbet_gate"]},
		{id = &"ground", name = &"lodge_great_hall", y = st.origin.y + g_y, rect = Rect2i(cb.x0 + 2, cb.z0 + 2, cb.x1 - cb.x0 - 4, cb.z1 - cb.z0 - 4), rooms = [&"great_hall"]},
	]
	st.add_slot(&"hall", &"lodge_great_hall", st.wp(door_x, g_y, oz + 26), &"ground", &"great_hall", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"lodge_kennel_keeper", st.wp(58, 0, 103), &"forecourt", &"kennel_yard", Vector3i(-1, 0, 0))
	st.add_slot(&"work", &"lodge_skinning_post", st.wp(128, 0, 98), &"forecourt", &"kennel_yard", Vector3i(0, 0, -1))
	st.add_slot(&"execution", &"lodge_poacher_gibbet", st.wp(84, 0, 118), &"forecourt", &"gibbet_gate", Vector3i(1, 0, -1), &"gibbet")
	st.cutaway_y = 40


# ===================================================================== 4. sand_swallowed_caravan (dark + migrating_dunes)

static func _build_sand_swallowed_caravan(st: _PoiBuildState) -> void:
	st.fill_ground_pad(&"dunesand")
	var sand_g: StringName = &"dunesand"
	var wood_g: StringName = &"deadwood"
	var plk_g: StringName = &"plank"
	var can_g: StringName = &"canvas"
	var iron_g: StringName = &"iron"
	var brass_g: StringName = &"brass"
	var bone_g: StringName = &"bone"
	var seed_v: int = int(st.plan["seed"])
	var bury: float = clampf(float(st.plan.get("dune_bury_depth", 0.5)), 0.0, 1.0)

	# 1) Sculpted outer barchan dune ridges framing a walkable wind-scoured caravan trough
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			# Distance outside central caravan trough corridor
			var edge_n := maxf(0.0, 22.0 - float(lz)) / 22.0
			var edge_w := maxf(0.0, 20.0 - float(lx)) / 20.0
			var edge_e := maxf(0.0, float(lx - (st.lot.x - 20))) / 20.0
			var ridge := maxf(edge_n, maxf(edge_w, edge_e))
			if ridge > 0.02:
				var ripple := 0.5 + 0.5 * sin(float(lx) * 0.22 + float(lz) * 0.14 + float(seed_v % 17))
				var h := int(round(ridge * ridge * 11.0 + ridge * ripple * 2.5))
				for y in range(0, h):
					st.put_g(lx, y, lz, sand_g, posmod(y + (lx / 4), 4))

	# 2) Lead Half-Buried Covered Merchant Wagon (lx=28..64, lz=34..58)
	_build_caravan_wagon(st, 28, 0, 34, 36, 24, wood_g, plk_g, can_g, iron_g, true)
	# Splintered wheel spokes & tilted broken wagon wheel beside lead wagon (lx=22..32, lz=62..74)
	_build_splintered_wheel(st, 26, 0, 68, wood_g, iron_g)

	# 3) Rear Tilted Supply Cart & Spilled Trade Crates/Amphorae (lx=78..108, lz=56..78)
	_build_caravan_wagon(st, 78, 0, 56, 30, 20, wood_g, plk_g, can_g, iron_g, false)
	# Spilled crates & terracotta trade amphorae around rear wagon
	st.kit.crate(st.wp(68, 0, 66), Vector3i(7, 6, 7))
	st.kit.crate(st.wp(110, 0, 62), Vector3i(6, 5, 6))
	for amp_p: Vector2i in [Vector2i(74, 54), Vector2i(112, 74), Vector2i(60, 74)]:
		for y in range(0, 6):
			var rr := 2 if (y >= 1 and y <= 3) else 1
			for dz in range(-rr, rr + 1):
				for dx in range(-rr, rr + 1):
					if absi(dx) + absi(dz) <= rr + 1:
						st.put_g(amp_p.x + dx, y, amp_p.y + dz, &"pot", y % 2)

	# 4) Three Salvageable Caravan Trade Chests (hooked into migrating_dunes bury/reveal!)
	for ch: Dictionary in CARAVAN_CHESTS:
		var lp: Vector3i = ch["local_pos"]
		_build_trade_chest(st, lp.x, lp.y, lp.z, plk_g, brass_g, iron_g)
		st.anchors[StringName(ch["id"])] = st.wp(lp.x, lp.y, lp.z)

	# 5) Sun-Bleached Animal Skull & Ribcage emerging from sand trough (non-gore base per _pois.json!)
	_build_bleached_animal_bones(st, 44, 0, 82, bone_g)

	# 6) Register Strict `dark_anchors` BEFORE sand drift so migrating_dunes NEVER overlaps them!
	# Anchor A: Drover's pocket beside lead wagon (lx=66..76, ly=-1..12, lz=38..48)
	st.register_dark_anchor(
		&"caravan_drover_remains",
		&"caravan_drover",
		Vector3i(66, -1, 38),
		Vector3i(76, 12, 48),
		Vector3i(71, 0, 43)
	)
	# Anchor B: Scavenged camel/vulture verge east of rear cart (lx=98..110, ly=-1..10, lz=36..48)
	st.register_dark_anchor(
		&"caravan_beast_site",
		&"caravan_beast",
		Vector3i(98, -1, 36),
		Vector3i(110, 10, 48),
		Vector3i(104, 0, 42)
	)

	# 7) Deterministic `migrating_dunes` Sand Drift Coverage Pass (bury 0.0..1.0!)
	# Smoothly buries wagon beds, axles, and trade chests as `bury` rises from 0.0 -> 1.0,
	# while keeping the central walk-in approach corridor walkable (slope <= 1 per 3) and NEVER
	# touching dark_anchors (preserving 0-leak gore isolation at EVERY dune phase!).
	var drift_max_h := int(round(bury * 13.0))
	if drift_max_h > 0:
		for lz in range(20, 102):
			for lx in range(18, 122):
				# Skip dark_anchors so gore isolation stays 100% invariant!
				if st.in_any_dark_anchor(st.wp(lx, 0, lz)):
					continue
				# Keep south walk-in landing zone (lz >= 96, lx = 50..72) gently sloped!
				var south_fade := clampf((100.0 - float(lz)) / 14.0, 0.0, 1.0)
				# Windward dune wave sweeping diagonally across wagons & chests
				var wave := 0.58 + 0.42 * sin(float(lx) * 0.09 - float(lz) * 0.07 + float(seed_v % 23))
				# Extra sand mounding directly over each chest once `bury > chest.max_bury_depth`!
				var chest_boost := 0.0
				for ch: Dictionary in CARAVAN_CHESTS:
					var cp: Vector3i = ch["local_pos"]
					var dc := Vector2(float(lx - cp.x), float(lz - cp.z)).length()
					if dc <= 9.0:
						var thr := float(ch["max_bury_depth"])
						if bury > thr:
							var over := clampf((bury - thr) / maxf(0.10, 1.0 - thr), 0.0, 1.0)
							chest_boost = maxf(chest_boost, (1.0 - dc / 9.0) * (float(cp.y) + 6.0) * over)
				var h := int(round(float(drift_max_h) * wave * south_fade + chest_boost))
				# Gentle central walk aisle (lx = 56..64, lz = 76..102) stays gently stepped (max 3 vox)
				if lx >= 56 and lx <= 64 and lz >= 76:
					h = mini(h, 3)
				for y in range(0, h):
					if not st.in_any_dark_anchor(st.wp(lx, y, lz)):
						st.put_g(lx, y, lz, sand_g, posmod(y + (lx / 5), 4))

	var revealed := reachable_caravan_chests(bury)
	st.extra_meta["dune_bury_depth"] = bury
	st.extra_meta["reachable_chest_ids"] = revealed
	st.extra_meta["buried_chest_count"] = CARAVAN_CHESTS.size() - revealed.size()

	st.anchors[&"lead_wagon"] = st.wp(46, 4, 46)
	st.anchors[&"rear_wagon"] = st.wp(92, 2, 66)
	st.anchors[&"animal_bones"] = st.wp(44, 0, 82)

	st.door_world_pos = st.wp(60, 0, 96)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(60, 0, 118)
	st.walk_target_world = st.wp(60, 0, 84)
	st.walk_waypoints_world = [
		st.wp(60, 0, 118),
		st.wp(60, 0, 102),
		st.wp(60, 0, 84),
	]
	st.floors = [
		{id = &"trough", name = &"dune_trough", y = st.origin.y, rect = Rect2i(st.origin.x + 20, st.origin.z + 24, 96, 88), rooms = [&"caravan_wreck"]},
	]
	st.add_slot(&"work", &"caravan_salvage_spot", st.wp(60, 0, 96), &"trough", &"caravan_wreck", Vector3i(0, 0, -1))
	st.add_slot(&"work", &"caravan_trough_lookout", st.wp(60, 0, 112), &"trough", &"caravan_wreck", Vector3i(0, 0, -1))
	st.cutaway_y = 40


# ===================================================================== 5. mirage_shrine (whimsy + dawn/dusk gate)

static func _build_mirage_shrine(st: _PoiBuildState) -> void:
	st.fill_ground_pad(&"dunesand")
	var sand_g: StringName = &"dunesand"
	var stone_g: StringName = &"sandstone"
	var tile_g: StringName = &"tilework"
	var brass_g: StringName = &"brass"
	var gold_g: StringName = &"gold"
	var water_g: StringName = &"oasiswater"
	var haze_g: StringName = &"haze"
	var seed_v: int = int(st.plan["seed"])
	var hour: float = float(st.plan.get("hour_of_day", 18.5))
	var phase_info := mirage_phase_for_hour(hour)
	var is_solid: bool = bool(phase_info["is_solid"])

	var cx := 58
	var cz := 58

	# Gentle wind-rippled desert sand dunes around lot rim (present in BOTH solid & heat-haze phases!)
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			var d := Vector2(float(lx - cx), float(lz - cz)).length()
			if d > 42.0:
				var rim := clampf((d - 42.0) / 18.0, 0.0, 1.0)
				var h := int(round(rim * rim * 6.0))
				for y in range(0, h):
					st.put_g(lx, y, lz, sand_g, posmod(y + (lx / 4), 4))

	if not is_solid:
		# Heat-Haze Mirage Phase (non-solid visual shimmer only — ZERO solid collision above desert floor!)
		# Grounded non-solid `haze` wisps (sway = 0.45 -> solid_id = 0 in build_collision!) trace the vanished shrine ring.
		for k in 16:
			var ang := float(k) * TAU / 16.0
			var hx := cx + roundi(cos(ang) * 18.0)
			var hz := cz + roundi(sin(ang) * 18.0)
			st.put_g(hx, 0, hz, haze_g, k % 2)
			if k % 2 == 0:
				st.put_g(hx, 1, hz, haze_g, 1)
		# Shimmer ring around empty center sand
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if absi(dx) + absi(dz) == 2:
					st.put_g(cx + dx, 0, cz + dz, haze_g, 0)

		st.extra_meta["mirage_phase"] = phase_info["phase"]
		st.extra_meta["is_solid"] = false
		st.extra_meta["hour_of_day"] = phase_info["hour"]
		st.extra_meta["heat_haze_fx"] = {
			"enabled": true,
			"intensity": float(phase_info["haze_intensity"]),
			"center": st.wp(cx, 8, cz),
			"radius_vox": 24,
		}
		st.anchors[&"water_bowl"] = st.wp(cx, 0, cz)
		st.anchors[&"shrine_center"] = st.wp(cx, 0, cz)
		st.door_world_pos = st.wp(cx, 0, cz + 24)
		st.door_facing = Vector3i(0, 0, 1)
		st.walk_start_world = st.wp(cx, 0, st.lot.z - 12)
		st.walk_target_world = st.wp(cx, 0, cz)  # Walks straight through empty mirage center!
		st.walk_waypoints_world = [
			st.wp(cx, 0, st.lot.z - 12),
			st.wp(cx, 0, cz),
			st.wp(cx, 0, 20),
		]
		st.floors = [
			{id = &"mirage_sand", name = &"empty_mirage_sand", y = st.origin.y, rect = Rect2i(st.origin.x + 20, st.origin.z + 20, 76, 76), rooms = [&"mirage_haze"]},
		]
		st.add_slot(&"shrine", &"mirage_haze_spot", st.wp(cx, 0, cz + 24), &"mirage_sand", &"mirage_haze", Vector3i(0, 0, -1))
		st.cutaway_y = 40
		return

	# ---------------- SOLID DAWN / DUSK OASIS SHRINE ----------------
	# 1) Two-tier stepped octagonal sandstone & glazed tilework sanctuary terrace (y = -1..5 -> stand y = 6!)
	# Step 1 (r <= 24, y = -1..2 -> stand y = 3, riser = 3 <= 4!)
	for lz in range(cz - 25, cz + 26):
		for lx in range(cx - 25, cx + 26):
			var dx := absi(lx - cx)
			var dz := absi(lz - cz)
			if dx <= 24 and dz <= 24 and (dx + dz <= 36):
				var rim := (dx == 24 or dz == 24 or dx + dz == 36)
				for y in range(-1, 3):
					if y == 2 and not rim and (posmod(lx + lz, 6) == 0):
						st.put_g(lx, y, lz, tile_g, 0)
					else:
						st.put_g(lx, y, lz, stone_g, 2 if rim else posmod(lx + lz, 2))
	# Step 2 (r <= 19, y = 3..5 -> stand y = 6, riser = 3 <= 4, wide 5-vox going!)
	for lz in range(cz - 20, cz + 21):
		for lx in range(cx - 20, cx + 21):
			var dx := absi(lx - cx)
			var dz := absi(lz - cz)
			if dx <= 19 and dz <= 19 and (dx + dz <= 29):
				var rim := (dx == 19 or dz == 19 or dx + dz == 29)
				for y in range(3, 6):
					if y == 5:
						if rim:
							st.put_g(lx, y, lz, tile_g, 2)  # gold tilework border!
						else:
							var pat := posmod(dx, 4) == 0 or posmod(dz, 4) == 0
							st.put_g(lx, y, lz, tile_g, 0 if pat else 1)  # azure & cream mosaic floor!
					else:
						st.put_g(lx, y, lz, stone_g, 0)

	# 2) Four Slender Carved Sandstone & Glazed-Tile Corner Piers (at +-14, y = 6..46 -> huge open portals!)
	for sx: int in [-14, 14]:
		for sz: int in [-14, 14]:
			var px := cx + sx
			var pz := cz + sz
			# Moulded plinth base (y=6..9)
			st.fill_box_g(Vector3i(px - 2, 6, pz - 2), Vector3i(px + 2, 9, pz + 2), stone_g, 1)
			# Fluted column shaft (y=10..42, 3x3 with alternating glazed azure/gold collar bands)
			for y in range(10, 43):
				var band := (y == 16 or y == 28 or y == 40)
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						if band:
							st.put_g(px + dx, y, pz + dz, tile_g, 2 if y == 40 else 0)
						else:
							st.put_g(px + dx, y, pz + dz, stone_g, 2 if (dx == 0 or dz == 0) else 0)
			# Carved capital corbel (y=43..46, 5x5)
			st.fill_box_g(Vector3i(px - 2, 43, pz - 2), Vector3i(px + 2, 46, pz + 2), tile_g, 1)
			st.fill_box_g(Vector3i(px - 2, 46, pz - 2), Vector3i(px + 2, 46, pz + 2), tile_g, 2)
			# High corner brass oasis oil lanterns (mounted on outer capital face at y=39..43 -> clear of walk!)
			var lx_lamp := px + signi(sx) * 3
			var lz_lamp := pz + signi(sz) * 3
			st.fill_box_g(Vector3i(mini(px, lx_lamp), 43, mini(pz, lz_lamp)), Vector3i(maxi(px, lx_lamp), 43, maxi(pz, lz_lamp)), brass_g, 1)
			st.fill_box_g(Vector3i(lx_lamp, 40, lz_lamp), Vector3i(lx_lamp, 42, lz_lamp), &"lamp", 0)
			st.put_g(lx_lamp, 39, lz_lamp, brass_g, 0)
			st.add_light(Vector3(st.wp(lx_lamp, 41, lz_lamp)), &"LAMP", 1.5, 7.5)

	# 3) Four High Pointed Horseshoe Oasis Arches & Glazed Entablature (y = 43..52, central opening >= 24 x 38!)
	# Top cornice ring around +-15 at y = 47..51
	for y in range(47, 52):
		for lz in range(cz - 16, cz + 17):
			for lx in range(cx - 16, cx + 17):
				var ax := absi(lx - cx)
				var az := absi(lz - cz)
				if ax >= 13 or az >= 13:
					if y == 49:
						st.put_g(lx, y, lz, tile_g, 0 if posmod(lx + lz, 2) == 0 else 2)
					elif y == 51:
						st.put_g(lx, y, lz, tile_g, 2)
					else:
						st.put_g(lx, y, lz, stone_g, posmod(lx + y, 3))
	# Stepped graceful arch spandrels bridging each pier corner (high y = 41..46 -> >= 35 headroom over floor y = 6!)
	for side: int in [-14, 14]:
		for k in range(2, 9):
			var sp_y := 41 + (k - 2) / 2
			st.fill_box_g(Vector3i(cx - 14 + k, sp_y, cz + side - 1), Vector3i(cx - 14 + k, 46, cz + side + 1), tile_g, 0 if k % 2 == 0 else 1)
			st.fill_box_g(Vector3i(cx + 14 - k, sp_y, cz + side - 1), Vector3i(cx + 14 - k, 46, cz + side + 1), tile_g, 0 if k % 2 == 0 else 1)
			st.fill_box_g(Vector3i(cx + side - 1, sp_y, cz - 14 + k), Vector3i(cx + side + 1, 46, cz - 14 + k), tile_g, 0 if k % 2 == 0 else 1)
			st.fill_box_g(Vector3i(cx + side - 1, sp_y, cz + 14 - k), Vector3i(cx + side + 1, 46, cz + 14 - k), tile_g, 0 if k % 2 == 0 else 1)

	# 4) Glazed Turquoise & Gold Ribbed Oasis Dome + Brass Finial Spire (y = 52..78)
	# Octagonal drum base (y=52..55)
	for y in range(52, 56):
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				var d := Vector2(dx, dz).length()
				if d >= 11.2 and d <= 14.2:
					st.put_g(cx + dx, y, cz + dz, tile_g, 3 if y == 52 else 0)
	# Ribbed hemispherical turquoise-and-gold dome shell (y=56..70, strictly 6-connected layer-to-layer!)
	for y in range(56, 71):
		var t := float(y - 56) / 14.0
		var r_out := 13.5 * sqrt(maxf(0.0, 1.0 - t * t * 0.92))
		var t_next := float(mini(y + 1, 70) - 56) / 14.0
		var r_next := 13.5 * sqrt(maxf(0.0, 1.0 - t_next * t_next * 0.92))
		var r_in := 0.0 if y >= 67 else maxf(0.0, minf(r_out - 2.3, r_next - 1.6))
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				var d := Vector2(dx, dz).length()
				if d <= r_out and d >= r_in:
					var is_rib := (absi(dx) <= 1 or absi(dz) <= 1 or absi(absi(dx) - absi(dz)) <= 1)
					st.put_g(cx + dx, y, cz + dz, tile_g, 2 if is_rib else (0 if y % 2 == 0 else 3))
	# Gleaming Brass & Gold Crescent Spire Finial (y = 70..81)
	st.fill_box_g(Vector3i(cx - 1, 70, cz - 1), Vector3i(cx + 1, 72, cz + 1), brass_g, 1)
	for y in range(73, 79):
		st.put_g(cx, y, cz, gold_g, y % 2)
	# Crescent horns at top (6-connected!)
	st.fill_box_g(Vector3i(cx - 2, 78, cz), Vector3i(cx + 2, 78, cz), gold_g, 1)
	st.fill_box_g(Vector3i(cx - 2, 79, cz), Vector3i(cx - 2, 81, cz), gold_g, 1)
	st.fill_box_g(Vector3i(cx + 2, 79, cz), Vector3i(cx + 2, 81, cz), gold_g, 1)

	# 5) Cross-Tie Beam & Hanging Bronze/Brass Bell (y = 40..51, bottom y = 40 -> 34 vox above floor y = 6!)
	st.fill_box_g(Vector3i(cx - 14, 50, cz - 1), Vector3i(cx + 14, 51, cz + 1), brass_g, 0)
	# Bell hanger yoke & flared bronze bell body (y = 40..49, 6-connected stepped shoulders + clapper!)
	st.fill_box_g(Vector3i(cx, 47, cz), Vector3i(cx, 50, cz), &"iron", 0)
	for y in range(40, 48):
		var br := 3 if y <= 41 else (2 if y <= 44 else 1)
		var inner_keep := 2 if y == 41 else (1 if y == 44 else br)
		for dz in range(-br, br + 1):
			for dx in range(-br, br + 1):
				if absi(dx) + absi(dz) <= br + 1:
					var shell := absi(dx) >= inner_keep or absi(dz) >= inner_keep or y >= 45
					if shell:
						st.put_g(cx + dx, y, cz + dz, gold_g if y == 40 else brass_g, 1 if y % 2 == 0 else 0)
	# Central clapper rod descending solidly from crown (y=46) down to clapper bob (y=39)!
	for y in range(39, 47):
		st.put_g(cx, y, cz, &"iron", 1 if y == 39 else 0)
	st.anchors[&"bell"] = st.wp(cx, 44, cz)

	# 6) Carved `water_bowl` Oasis Basin Pedestal at Center (cx, cz, y = 6..15, brimming with oasis water!)
	for y in range(6, 12):
		var pr := 3 if y <= 7 else 2
		for dz in range(-pr, pr + 1):
			for dx in range(-pr, pr + 1):
				if absi(dx) + absi(dz) <= pr + 1:
					st.put_g(cx + dx, y, cz + dz, tile_g if y == 11 else stone_g, 2 if y == 11 else 1)
	# Wide scalloped basin bowl (y = 12..15, radius 5) filled with turquoise oasis water & glowing glint!
	for y in range(12, 16):
		var br := 4 if y == 12 else 5
		for dz in range(-br, br + 1):
			for dx in range(-br, br + 1):
				var d := Vector2(dx, dz).length()
				if d <= float(br) + 0.2:
					var wall := (y == 12) or (d >= float(br) - 1.2)
					if wall:
						st.put_g(cx + dx, y, cz + dz, tile_g, 2 if y == 15 else 0)
					elif y <= 14:
						st.put_g(cx + dx, y, cz + dz, water_g, 1 if (dx == 0 and dz == 0) else 0)
	st.add_light(Vector3(st.wp(cx, 17, cz)), &"LAMP", 1.15, 5.5)

	# 7) Four small sandstone offering bollards flanking south approach steps
	for sx: int in [-12, 12]:
		st.fill_box_g(Vector3i(cx + sx - 1, -1, cz + 29), Vector3i(cx + sx + 1, 9, cz + 31), stone_g, 1)
		st.put_g(cx + sx, 10, cz + 30, tile_g, 2)

	var _unused_s := seed_v
	st.extra_meta["mirage_phase"] = phase_info["phase"]
	st.extra_meta["is_solid"] = true
	st.extra_meta["hour_of_day"] = phase_info["hour"]
	st.extra_meta["heat_haze_fx"] = {
		"enabled": false,
		"intensity": 0.0,
		"center": st.wp(cx, 15, cz),
		"radius_vox": 24,
	}
	st.anchors[&"water_bowl"] = st.wp(cx, 14, cz)
	st.anchors[&"shrine_center"] = st.wp(cx, 6, cz)
	st.interactables.append({
		"id": &"water_bowl",
		"poi_id": &"mirage_shrine",
		"command_op": &"poi_mirage_offer_water",
		"world_pos": st.wp(cx, 14, cz),
		"stand_pos": st.wp(cx, 6, cz + 10),
		"requires_solid": true,
	})

	st.door_world_pos = st.wp(cx, 6, cz + 14)
	st.door_facing = Vector3i(0, 0, 1)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 12)
	st.walk_target_world = st.wp(cx, 6, cz + 10)  # Steps cleanly onto tilework terrace right in front of water_bowl!
	st.walk_waypoints_world = [
		st.wp(cx, 0, st.lot.z - 12),
		st.wp(cx, 0, cz + 28),
		st.wp(cx, 6, cz + 10),
	]
	st.floors = [
		{id = &"terrace", name = &"mirage_terrace", y = st.origin.y + 6, rect = Rect2i(st.origin.x + cx - 18, st.origin.z + cz - 18, 36, 36), rooms = [&"oasis_shrine"]},
	]
	st.add_slot(&"shrine", &"mirage_water_bowl", st.wp(cx, 6, cz + 10), &"terrace", &"oasis_shrine", Vector3i(0, 0, -1))
	st.add_slot(&"shrine", &"mirage_bell_stand", st.wp(cx + 10, 6, cz), &"terrace", &"oasis_shrine", Vector3i(-1, 0, 0))
	st.cutaway_y = 52


# ===================================================================== Shared Architectural Sub-Builders

static func _build_sawbuck(st: _PoiBuildState, cx: int, fy: int, cz: int, tim_g: StringName, bark_g: StringName, plk_g: StringName) -> void:
	# Twin crossed timber X-trestles at cx-6 and cx+6 (6-connected!) supporting a horizontal timber log!
	for sx: int in [cx - 6, cx + 6]:
		st.line6_g(Vector3i(sx, fy - 1, cz - 5), Vector3i(sx, fy + 10, cz + 4), tim_g, 0)
		st.line6_g(Vector3i(sx, fy - 1, cz + 5), Vector3i(sx, fy + 10, cz - 4), tim_g, 1)
	# Longitudinal tie-bar connecting the two X-frames
	st.fill_timber_box(Vector3i(cx - 6, fy + 4, cz), Vector3i(cx + 6, fy + 5, cz), false, tim_g)
	# Log cradled cleanly in the X-notches (y = fy+6..fy+9, lx = cx-10..cx+10)
	for lx in range(cx - 10, cx + 11):
		for dy in range(0, 4):
			for dz in range(-2, 3):
				if absi(dy - 1) + absi(dz) <= 2:
					var end_g := (lx == cx - 10 or lx == cx + 10)
					st.put_g(lx, fy + 6 + dy, cz + dz, plk_g if end_g else bark_g, -1)


static func _build_chopping_block(st: _PoiBuildState, cx: int, fy: int, cz: int, bark_g: StringName, plk_g: StringName, tim_g: StringName) -> void:
	for y in range(fy - 1, fy + 8):
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var d := Vector2(dx, dz).length()
				if d <= 3.3:
					st.put_g(cx + dx, y, cz + dz, bark_g if d > 2.2 else plk_g)
	# Iron axe blade wedged solidly into top + angled wooden handle (6-connected!)
	st.fill_box_g(Vector3i(cx, fy + 8, cz - 1), Vector3i(cx + 1, fy + 11, cz + 1), &"iron", 1)
	st.line6_g(Vector3i(cx, fy + 11, cz), Vector3i(cx, fy + 15, cz + 6), tim_g, 0)


static func _build_log_stack(st: _PoiBuildState, x0: int, fy: int, z0: int, length: int, tiers: int,
		bark_g: StringName, plk_g: StringName, tim_g: StringName, along_z: bool) -> void:
	# Grounded timber retaining stakes flanking the log rick
	var base_logs := tiers + 1
	var width := base_logs * 5
	if not along_z:
		for sz: int in [z0 - 1, z0 + width]:
			st.fill_timber_box(Vector3i(x0 + 3, fy - 1, sz), Vector3i(x0 + 4, fy + tiers * 4 + 2, sz), true, tim_g)
			st.fill_timber_box(Vector3i(x0 + length - 4, fy - 1, sz), Vector3i(x0 + length - 3, fy + tiers * 4 + 2, sz), true, tim_g)
		for t in tiers:
			var n_logs := base_logs - t
			var z_off := t * 2 + 2
			var y_base := fy + t * 4
			for li in n_logs:
				var cz := z0 + z_off + li * 5
				for lx in range(x0, x0 + length):
					var is_end := (lx == x0 or lx == x0 + length - 1)
					for dy in range(0, 4):
						for dz in range(-2, 3):
							if Vector2(float(dy) - 1.5, float(dz)).length() <= 2.35:
								st.put_g(lx, y_base + dy, cz + dz, plk_g if is_end else bark_g, -1)
	else:
		for sx: int in [x0 - 1, x0 + width]:
			st.fill_timber_box(Vector3i(sx, fy - 1, z0 + 3), Vector3i(sx, fy + tiers * 4 + 2, z0 + 4), true, tim_g)
			st.fill_timber_box(Vector3i(sx, fy - 1, z0 + length - 4), Vector3i(sx, fy + tiers * 4 + 2, z0 + length - 3), true, tim_g)
		for t in tiers:
			var n_logs := base_logs - t
			var x_off := t * 2 + 2
			var y_base := fy + t * 4
			for li in n_logs:
				var cx := x0 + x_off + li * 5
				for lz in range(z0, z0 + length):
					var is_end := (lz == z0 or lz == z0 + length - 1)
					for dy in range(0, 4):
						for dx in range(-2, 3):
							if Vector2(float(dy) - 1.5, float(dx)).length() <= 2.35:
								st.put_g(cx + dx, y_base + dy, lz, plk_g if is_end else bark_g, -1)


static func _build_inspection_ladder(st: _PoiBuildState, x0: int, y0: int, z0: int, dx_in: int, dz_in: int,
		hgt: int, tim_g: StringName, plk_g: StringName) -> void:
	# Leaning 6-connected wooden inspection ladder climbing from ground up into the charcoal clamp shoulder!
	var perp_x := -dz_in
	var perp_z := dx_in
	var top_in := 6
	var p_a0 := Vector3i(x0 - perp_x * 2, y0 - 1, z0 - perp_z * 2)
	var p_a1 := Vector3i(x0 - perp_x * 2 + dx_in * top_in, y0 + hgt, z0 - perp_z * 2 + dz_in * top_in)
	var p_b0 := Vector3i(x0 + perp_x * 2, y0 - 1, z0 + perp_z * 2)
	var p_b1 := Vector3i(x0 + perp_x * 2 + dx_in * top_in, y0 + hgt, z0 + perp_z * 2 + dz_in * top_in)
	st.line6_g(p_a0, p_a1, tim_g, 0)
	st.line6_g(p_b0, p_b1, tim_g, 0)
	for step in range(2, hgt, 3):
		var frac := float(step) / float(hgt)
		var off := roundi(frac * float(top_in))
		var rx := x0 + dx_in * off
		var rz := z0 + dz_in * off
		for u in range(-2, 3):
			st.put_g(rx + perp_x * u, y0 + step, rz + perp_z * u, plk_g, 0)


static func _build_antler_rack(st: _PoiBuildState, cx: int, ay: int, az: int, span: int = 8) -> void:
	# Carved wooden trophy shield + branching bone stag antlers (strictly 6-connected to wall at az-1!)
	st.fill_box_g(Vector3i(cx - 2, ay - 1, az - 1), Vector3i(cx + 2, ay + 4, az), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 1, ay + 1, az), Vector3i(cx + 1, ay + 3, az + 1), &"bone", 1)
	for side: int in [-1, 1]:
		for k in range(1, span + 1):
			var ax := cx + side * (1 + k)
			var ty := ay + 2 + k / 2
			st.put_g(ax, ty, az + 1, &"bone", 0)
			st.put_g(ax, ty + 1, az + 1, &"bone", 1)
			if k == 3 or k == span - 1:
				st.put_g(ax, ty + 2, az + 1, &"bone", 1)
				st.put_g(ax, ty + 3, az + 1, &"bone", 1)


static func _build_hound_kennel(st: _PoiBuildState, x0: int, z0: int, x1: int, z1: int,
		tim_g: StringName, plk_g: StringName, bark_g: StringName) -> void:
	st.paint_path(x0 + 2, z0 + 2, x1 - 2, z1 - 2, &"dirt")
	# Perimeter timber post-and-rail fence (leaving wide open east gate at lz=z0+10..z1-10!)
	for lx in range(x0, x1 + 1):
		if posmod(lx - x0, 7) == 0 or lx == x1:
			st.fill_timber_box(Vector3i(lx, -1, z0), Vector3i(lx + 1, 13, z0 + 1), true, tim_g)
			st.fill_timber_box(Vector3i(lx, -1, z1 - 1), Vector3i(lx + 1, 13, z1), true, tim_g)
		else:
			st.put_g(lx, 5, z0, plk_g, 0)
			st.put_g(lx, 10, z0, plk_g, 1)
			st.put_g(lx, 5, z1, plk_g, 0)
			st.put_g(lx, 10, z1, plk_g, 1)
	for lz in range(z0, z1 + 1):
		if posmod(lz - z0, 7) == 0 or lz == z1:
			st.fill_timber_box(Vector3i(x0, -1, lz), Vector3i(x0 + 1, 13, lz + 1), true, tim_g)
		else:
			st.put_g(x0, 5, lz, plk_g, 0)
			st.put_g(x0, 10, lz, plk_g, 1)
		# East fence with wide gate opening (z0+10..z1-10 open!)
		if lz < z0 + 10 or lz > z1 - 10:
			if posmod(lz - z0, 7) == 0 or lz == z0 + 9 or lz == z1 - 9:
				st.fill_timber_box(Vector3i(x1 - 1, -1, lz), Vector3i(x1, 15, lz + 1), true, tim_g)
			else:
				st.put_g(x1, 5, lz, plk_g, 0)
				st.put_g(x1, 10, lz, plk_g, 1)
	# Covered kennel dog-shelter along west fence (x0+2..x0+16, z0+4..z0+24, pitched shingle roof!)
	st.fill_timber_box(Vector3i(x0 + 2, 0, z0 + 4), Vector3i(x0 + 15, 13, z0 + 5), false, plk_g)
	st.fill_timber_box(Vector3i(x0 + 2, 0, z0 + 23), Vector3i(x0 + 15, 13, z0 + 24), false, plk_g)
	st.fill_timber_box(Vector3i(x0 + 2, 0, z0 + 4), Vector3i(x0 + 3, 16, z0 + 24), false, bark_g)
	for lx in range(x0 + 2, x0 + 18):
		var ry := 16 - ((lx - (x0 + 2)) * 3) / 15
		for lz in range(z0 + 3, z0 + 26):
			st.put_g(lx, ry, lz, &"shingle", posmod(lx + lz, 3))
			st.put_g(lx, ry + 1, lz, &"shingle", posmod(lx, 2))
	# Straw hound bedding & wooden water dish
	st.fill_box_g(Vector3i(x0 + 5, 0, z0 + 8), Vector3i(x0 + 13, 1, z0 + 20), &"straw", 0)
	st.fill_timber_box(Vector3i(x0 + 24, 0, z0 + 6), Vector3i(x0 + 32, 3, z0 + 11), false, tim_g)
	st.fill_box_g(Vector3i(x0 + 25, 2, z0 + 7), Vector3i(x0 + 31, 3, z0 + 10), &"dwater", 0)
	# Grounded sculpted hound resting inside yard
	st.fill_box_g(Vector3i(x0 + 22, 0, z0 + 22), Vector3i(x0 + 28, 3, z0 + 25), &"fur", 1)
	st.fill_box_g(Vector3i(x0 + 27, 4, z0 + 22), Vector3i(x0 + 30, 6, z0 + 25), &"fur", 1)


static func _build_skinning_rack(st: _PoiBuildState, cx: int, fy: int, cz: int, tim_g: StringName, plk_g: StringName) -> void:
	# Grounded A-frame timber gambrel rack (lx=cx-9..cx+9, y=0..26) + rope loops + pelt drying rack!
	for sx: int in [cx - 8, cx + 8]:
		st.line6_g(Vector3i(sx, fy - 1, cz - 5), Vector3i(sx, fy + 25, cz), tim_g, 0)
		st.line6_g(Vector3i(sx, fy - 1, cz + 5), Vector3i(sx, fy + 25, cz), tim_g, 1)
	st.fill_timber_box(Vector3i(cx - 10, fy + 24, cz - 1), Vector3i(cx + 10, fy + 26, cz + 1), false, tim_g)
	# Hanging ropes & stretched tanned hide on right half of rack
	for rx: int in [cx - 4, cx + 3]:
		for y in range(fy + 16, fy + 24):
			st.put_g(rx, y, cz, &"rope", y % 2)
	st.fill_box_g(Vector3i(cx + 1, fy + 10, cz), Vector3i(cx + 5, fy + 17, cz), &"fur", 0)
	# Butcher's block & curing barrel beside rack
	st.fill_timber_box(Vector3i(cx - 12, fy - 1, cz + 4), Vector3i(cx - 7, fy + 7, cz + 9), true, plk_g)
	st.kit.barrel(st.wp(cx + 10, fy, cz + 6), 3, 7)


static func _build_caravan_wagon(st: _PoiBuildState, x0: int, fy: int, z0: int, w_x: int, w_z: int,
		wood_g: StringName, plk_g: StringName, can_g: StringName, iron_g: StringName, with_hoops: bool) -> void:
	# Grounded wooden wagon chassis resting half-sunk in desert sand
	st.fill_timber_box(Vector3i(x0, fy - 1, z0), Vector3i(x0 + w_x, fy + 3, z0 + w_z), false, wood_g)
	st.fill_box_g(Vector3i(x0 + 2, fy + 3, z0 + 2), Vector3i(x0 + w_x - 2, fy + 3, z0 + w_z - 2), plk_g, 1)
	# Slatted broken sideboards (y = fy+4..fy+11)
	for lx in range(x0, x0 + w_x + 1):
		var h_n := fy + (11 if (lx < x0 + w_x - 8 or lx % 3 != 0) else 7)
		var h_s := fy + (10 if (lx > x0 + 6 or lx % 4 != 0) else 6)
		st.fill_timber_box(Vector3i(lx, fy + 4, z0), Vector3i(lx, h_n, z0 + 1), false, wood_g)
		st.fill_timber_box(Vector3i(lx, fy + 4, z0 + w_z - 1), Vector3i(lx, h_s, z0 + w_z), false, wood_g)
	st.fill_timber_box(Vector3i(x0, fy + 4, z0), Vector3i(x0 + 1, fy + 11, z0 + w_z), false, wood_g)
	# Broken draft tongue pole jutting out +X
	st.fill_timber_box(Vector3i(x0 + w_x, fy + 1, z0 + w_z / 2 - 1), Vector3i(x0 + w_x + 12, fy + 2, z0 + w_z / 2 + 1), false, wood_g)
	# Partial iron-rimmed wagon wheels half-buried along south/north axles (6-connected thick rim + spokes!)
	for wx: int in [x0 + 7, x0 + w_x - 7]:
		for wz_side: int in [z0 - 1, z0 + w_z + 1]:
			for dy in range(-1, 8):
				for dx in range(-5, 6):
					var d := Vector2(float(dx), float(dy - 2)).length()
					if d >= 3.5 and d <= 5.3:
						st.put_g(wx + dx, fy + dy, wz_side, iron_g if d >= 4.5 else wood_g, 0)
					elif d < 3.5 and (absi(dx) <= 1 or absi(dy - 2) <= 1 or absi(absi(dx) - absi(dy - 2)) <= 1):
						st.put_g(wx + dx, fy + dy, wz_side, wood_g, 1)
	if with_hoops:
		# Bent wooden tilt hoops & torn sun-bleached canvas awning ribs (100% 6-connected arches via line6_g!)
		var hz_mid := z0 + w_z / 2
		var half_z := w_z / 2
		var hoop_xs: Array[int] = [x0 + 3, x0 + 13, x0 + 23, x0 + 32]
		# Anchor hoop feet solidly into sideboards from fy+4..fy+11 so hoops are 100% grounded!
		for hx: int in hoop_xs:
			st.fill_timber_box(Vector3i(hx, fy + 4, z0), Vector3i(hx, fy + 11, z0 + 1), true, wood_g)
			st.fill_timber_box(Vector3i(hx, fy + 4, z0 + w_z - 1), Vector3i(hx, fy + 11, z0 + w_z), true, wood_g)
			var prev_p := Vector3i(hx, fy + 11, hz_mid - half_z)
			for dz in range(-half_z + 1, half_z + 1):
				var t := float(dz) / float(maxi(1, half_z))
				var hy := fy + 11 + roundi(12.0 * sqrt(maxf(0.0, 1.0 - t * t)))
				var cur_p := Vector3i(hx, hy, hz_mid + dz)
				st.line6_g(prev_p, cur_p, wood_g, 0)
				st.line6_g(prev_p + Vector3i(0, -1, 0), cur_p + Vector3i(0, -1, 0), wood_g, 1)
				prev_p = cur_p
		# Torn canvas strips draped solidly between front 3 hoops (6-connected along both X and Z!)
		for lx in range(x0 + 3, x0 + 24):
			var prev_cp := Vector3i(lx, fy + 11, hz_mid - half_z)
			for dz in range(-half_z, half_z + 1):
				if lx > x0 + 15 and dz > 2:
					continue
				var t := float(dz) / float(maxi(1, half_z))
				var hy := fy + 12 + roundi(12.0 * sqrt(maxf(0.0, 1.0 - t * t)))
				var cur_cp := Vector3i(lx, hy, hz_mid + dz)
				st.line6_g(prev_cp, cur_cp, can_g, posmod(lx + dz, 2))
				prev_cp = cur_cp


static func _build_splintered_wheel(st: _PoiBuildState, cx: int, fy: int, cz: int, wood_g: StringName, iron_g: StringName) -> void:
	# Broken wagon wheel lying half-buried at an angle with splintered spoke stubs!
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			var d := Vector2(dx, dz).length()
			if d >= 4.6 and d <= 6.2 and not (dx > 2 and dz > 2):
				st.put_g(cx + dx, fy, cz + dz, iron_g if d >= 5.5 else wood_g, 0)
				st.put_g(cx + dx, fy + 1, cz + dz, wood_g, 1)
			elif d < 4.6 and (dx == 0 or dz == 0 or (absi(dx) == absi(dz) and dx < 3)):
				st.put_g(cx + dx, fy, cz + dz, wood_g, 1)
	# Hub boss rising cleanly from center
	st.fill_box_g(Vector3i(cx - 1, fy, cz - 1), Vector3i(cx + 1, fy + 4, cz + 1), iron_g, 0)


static func _build_trade_chest(st: _PoiBuildState, cx: int, fy: int, cz: int, plk_g: StringName, brass_g: StringName, iron_g: StringName) -> void:
	for y in range(fy, fy + 6):
		for dz in range(-3, 4):
			for dx in range(-4, 5):
				var strap := (dx == -3 or dx == 3 or y == fy + 5)
				st.put_g(cx + dx, y, cz + dz, brass_g if (y == fy + 3 and dz == 3 and absi(dx) <= 1) else (iron_g if strap else plk_g), 0)
	# Ensure chest base connects solidly down to y=-1 even when sitting on wagon deck
	for y in range(-1, fy):
		st.fill_box_g(Vector3i(cx - 3, y, cz - 2), Vector3i(cx + 3, y, cz + 2), plk_g, 1)


static func _build_bleached_animal_bones(st: _PoiBuildState, cx: int, fy: int, cz: int, bone_g: StringName) -> void:
	# Grounded spine + curved pale bleached ox/camel ribs + horned skull
	st.fill_box_g(Vector3i(cx - 6, fy, cz), Vector3i(cx + 7, fy + 1, cz + 1), bone_g, 0)
	for rx: int in [cx - 4, cx - 1, cx + 2, cx + 5]:
		st.line6_g(Vector3i(rx, fy, cz), Vector3i(rx, fy + 5, cz - 3), bone_g, 1)
		st.line6_g(Vector3i(rx, fy, cz + 1), Vector3i(rx, fy + 4, cz + 4), bone_g, 1)
	# Bleached horned skull at west end (cx - 8)
	st.fill_box_g(Vector3i(cx - 9, fy, cz - 1), Vector3i(cx - 6, fy + 3, cz + 2), bone_g, 1)
	st.put_g(cx - 9, fy + 2, cz - 1, &"dark", 0)
	st.put_g(cx - 9, fy + 2, cz + 2, &"dark", 0)
	st.line6_g(Vector3i(cx - 8, fy + 3, cz - 1), Vector3i(cx - 7, fy + 6, cz - 4), bone_g, 0)
	st.line6_g(Vector3i(cx - 8, fy + 3, cz + 2), Vector3i(cx - 7, fy + 6, cz + 5), bone_g, 0)


## Safety net removing any rare floating leaf/spore voxel created by external `Flora` ops inside lot bounds.
static func _sanitize_flora_region(st: _PoiBuildState) -> void:
	var vsz := st.vol.get_size()
	var ox := st.origin.x
	var oy := st.origin.y - GROUND_PAD_DEPTH
	var oz := st.origin.z
	var lx := st.lot.x
	var ly := st.lot.y + GROUND_PAD_DEPTH
	var lz := st.lot.z
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz
	var data := st.vol.get_data()

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var vis := PackedByteArray()
	vis.resize(n)
	vis.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0

	for y in range(ly):
		var wy := oy + y
		if wy < 0 or wy >= vsz.y:
			continue
		var grounded := wy <= st.origin.y - 1
		var vy := wy * vsz.z
		var y_off := y * stride_y
		for z in range(lz):
			var wz := oz + z
			if wz < 0 or wz >= vsz.z:
				continue
			var row := vsz.x * (wz + vy)
			var z_off := y_off + z * stride_z
			for x in range(lx):
				var wx := ox + x
				if wx < 0 or wx >= vsz.x:
					continue
				if data[wx + row] != 0:
					var idx := z_off + x
					is_s[idx] = 1
					if grounded:
						vis[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var cy := idx / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0 and vis[idx - 1] == 0 and is_s[idx - 1] == 1:
			vis[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if cx + 1 < lx and vis[idx + 1] == 0 and is_s[idx + 1] == 1:
			vis[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if cz > 0 and vis[idx - stride_z] == 0 and is_s[idx - stride_z] == 1:
			vis[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if cz + 1 < lz and vis[idx + stride_z] == 0 and is_s[idx + stride_z] == 1:
			vis[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if cy > 0 and vis[idx - stride_y] == 0 and is_s[idx - stride_y] == 1:
			vis[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if cy + 1 < ly and vis[idx + stride_y] == 0 and is_s[idx + stride_y] == 1:
			vis[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	for idx in range(n):
		if is_s[idx] == 1 and vis[idx] == 0:
			var rem := idx % stride_y
			st.vol.set_voxel(ox + (rem % stride_z), oy + (idx / stride_y), oz + (rem / stride_z), 0)


# ===================================================================== Strict Gore Dressing (STYLE_RULES §7.2)

## Writes ONLY inside declared `dark_anchors`! Guarantees 0 voxel diffs outside `dark_anchors`
## across `off` / `low` / `full`, and 0 diffs on non-dark POIs (`woodcutters_camp`,
## `charcoal_burners_clearing`, `mirage_shrine`).
static func _apply_poi_gore_dressing(st: _PoiBuildState) -> void:
	if st.dark_anchors.is_empty():
		return
	var gore: StringName = _resolve_gore(st.plan.get("gore_level", &"low"))
	var seed_v: int = _safe_int(st.plan.get("seed", 101), 101)
	for da: Dictionary in st.dark_anchors:
		match da["kind"]:
			&"poacher_gibbet_cage":
				_dress_poacher_gibbet_cage(st, da, gore)
			&"gibbet_ground_carcass":
				_dress_gibbet_ground_carcass(st, da, gore, seed_v)
			&"floor_stain":
				_dress_floor_stain(st, da, gore, seed_v)
			&"caravan_drover":
				_dress_caravan_drover(st, da, gore)
			&"caravan_beast":
				_dress_caravan_beast(st, da, gore)


static func _dress_floor_stain(st: _PoiBuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	var mn: Vector3i = da["min_p"]
	var mx: Vector3i = da["max_p"]
	var floor_y: int = mn.y
	for z in range(mn.z, mx.z + 1):
		for x in range(mn.x, mx.x + 1):
			if st.vol.get_voxel(x, floor_y, z) == 0:
				continue
			var n := VoxelVolume.value_noise(float(x + seed_v) / 3.2, float(z) / 3.2, 27)
			if gore == &"off":
				if n > 0.62:
					st.put_dark(da, Vector3i(x, floor_y, z), st.pal.groups[&"seep"][0])
			elif gore == &"low":
				if n > 0.54:
					var sh := int(VoxelVolume.hash3(x, z, 4) * 1.99)
					st.put_dark(da, Vector3i(x, floor_y, z), st.pal.groups[&"stain"][sh])
			else:
				if n > 0.50:
					var sh := int(VoxelVolume.hash3(x, z, 9) * 2.99)
					st.put_dark(da, Vector3i(x, floor_y, z), st.pal.groups[&"gore"][clampi(sh, 0, st.pal.groups[&"gore"].size() - 1)])
				elif n > 0.40:
					st.put_dark(da, Vector3i(x, floor_y, z), st.pal.groups[&"stain"][0])


static func _dress_poacher_gibbet_cage(st: _PoiBuildState, da: Dictionary, gore: StringName) -> void:
	var c: Vector3i = da["center"]
	var fy: int = da["min_p"].y
	if gore == &"off":
		# Empty cage with only a folded burlap rag resting on iron grate
		for y in range(fy, fy + 3):
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					st.put_dark(da, Vector3i(c.x + dx, y, c.z + dz), st.pal.groups[&"canvas"][posmod(dx + y, 2)])
		return
	# Low: dry poacher bone & rag remains with a rope snare loop around neck (0 gore!)
	for y in range(fy, fy + 9):
		st.put_dark(da, Vector3i(c.x, y, c.z), st.pal.groups[&"bone"][y % 2])
	for dx in range(-2, 3):
		st.put_dark(da, Vector3i(c.x + dx, fy + 5, c.z), st.pal.groups[&"bone"][1])
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			st.put_dark(da, Vector3i(c.x + dx, fy, c.z + dz), st.pal.groups[&"rag"][0])
			st.put_dark(da, Vector3i(c.x + dx, fy + 1, c.z + dz), st.pal.groups[&"rag"][1])
	# Poacher's snare loop around neck (fy + 8)
	st.put_dark(da, Vector3i(c.x - 1, fy + 8, c.z), st.pal.groups[&"rope"][0])
	st.put_dark(da, Vector3i(c.x + 1, fy + 8, c.z), st.pal.groups[&"rope"][1])
	st.put_dark(da, Vector3i(c.x, fy + 8, c.z + 1), st.pal.groups[&"rope"][0])
	# Skull
	for y in range(fy + 9, fy + 12):
		for dx in range(-1, 2):
			st.put_dark(da, Vector3i(c.x + dx, y, c.z), st.pal.groups[&"bone"][1])
	if gore == &"full":
		# Hooded poacher left in own clothes + gore/stain detail on cage floor
		for y in range(fy + 2, fy + 8):
			for dx in range(-1, 2):
				st.put_dark(da, Vector3i(c.x + dx, y, c.z + 1), st.pal.groups[&"rpaint"][y % 2])
		for y in range(fy + 9, fy + 12):
			st.put_dark(da, Vector3i(c.x, y, c.z + 1), st.pal.groups[&"rag"][0])
		st.put_dark(da, Vector3i(c.x - 1, fy, c.z + 2), st.pal.groups[&"gore"][0])
		st.put_dark(da, Vector3i(c.x, fy, c.z + 2), st.pal.groups[&"gore"][1])
		st.put_dark(da, Vector3i(c.x + 1, fy, c.z + 2), st.pal.groups[&"gore"][2])


static func _dress_gibbet_ground_carcass(st: _PoiBuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	_dress_floor_stain(st, da, gore, seed_v)
	var c: Vector3i = da["center"]
	if gore == &"off":
		return
	if gore == &"low":
		# Dry shed bone & weathered stain on ground (0 gore!)
		st.put_dark(da, Vector3i(c.x - 1, c.y, c.z), st.pal.groups[&"bone"][0])
		st.put_dark(da, Vector3i(c.x, c.y, c.z), st.pal.groups[&"bone"][1])
		st.put_dark(da, Vector3i(c.x + 1, c.y, c.z), st.pal.groups[&"bone"][0])
		st.put_dark(da, Vector3i(c.x, c.y - 1, c.z + 1), st.pal.groups[&"stain"][1])
		return
	# Full: deer carcass gnawed by hounds beneath gibbet (strictly grounded on c.y - 1!)
	for dz in range(-2, 3):
		for dx in range(-3, 4):
			if absi(dx) + absi(dz) <= 4:
				st.put_dark(da, Vector3i(c.x + dx, c.y, c.z + dz), st.pal.groups[&"gore"][posmod(dx + dz, 3)] if (dx + dz) % 2 == 0 else st.pal.groups[&"fur"][1])
	for dx in range(-2, 3):
		st.put_dark(da, Vector3i(c.x + dx, c.y + 1, c.z), st.pal.groups[&"bone"][1] if dx % 2 == 0 else st.pal.groups[&"gore"][1])
		st.put_dark(da, Vector3i(c.x + dx, c.y + 2, c.z), st.pal.groups[&"bone"][0])


static func _dress_caravan_drover(st: _PoiBuildState, da: Dictionary, gore: StringName) -> void:
	var c: Vector3i = da["center"]
	var fy: int = c.y
	if gore == &"off":
		# Only empty discarded harness & satchel resting on desert sand (0 stain, 0 gore!)
		for dx in range(-2, 3):
			st.put_dark(da, Vector3i(c.x + dx, fy, c.z), st.pal.groups[&"rope"][posmod(dx, 2)])
		for dx in range(-1, 2):
			for dz in range(1, 3):
				st.put_dark(da, Vector3i(c.x + dx, fy, c.z + dz), st.pal.groups[&"canvas"][0])
				st.put_dark(da, Vector3i(c.x + dx, fy + 1, c.z + dz), st.pal.groups[&"canvas"][1])
		return
	# Low: drover's dry skeleton in rag & harness beside wagon (0 gore!)
	for dx in range(-3, 4):
		st.put_dark(da, Vector3i(c.x + dx, fy, c.z), st.pal.groups[&"bone"][posmod(dx, 2)])
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			st.put_dark(da, Vector3i(c.x + dx, fy, c.z + dz), st.pal.groups[&"rag"][posmod(dx + dz, 2)])
			st.put_dark(da, Vector3i(c.x + dx, fy + 1, c.z + dz), st.pal.groups[&"bone"][1] if dx == 0 else st.pal.groups[&"rag"][0])
	st.put_dark(da, Vector3i(c.x - 3, fy + 1, c.z), st.pal.groups[&"bone"][1])
	st.put_dark(da, Vector3i(c.x + 2, fy - 1, c.z + 1), st.pal.groups[&"stain"][0])
	st.put_dark(da, Vector3i(c.x + 1, fy - 1, c.z - 1), st.pal.groups[&"stain"][1])
	if gore == &"full":
		# Sun-dried clothed caravan folk + gore stain + perched dark vulture silhouette on stake!
		for dz in range(-1, 2):
			for dx in range(-2, 3):
				st.put_dark(da, Vector3i(c.x + dx, fy + 1, c.z + dz), st.pal.groups[&"rpaint"][posmod(dx + dz, 2)])
		for dx in range(-2, 3):
			st.put_dark(da, Vector3i(c.x + dx, fy - 1, c.z + 2), st.pal.groups[&"gore"][posmod(dx, 3)])
		st.put_dark(da, Vector3i(c.x, fy, c.z + 2), st.pal.groups[&"gore"][1])
		# Short weathered hitch post inside anchor with perched dark vulture (6-connected!)
		for y in range(fy, fy + 6):
			st.put_dark(da, Vector3i(c.x + 4, y, c.z - 3), st.pal.groups[&"deadwood"][0])
		st.put_dark(da, Vector3i(c.x + 4, fy + 6, c.z - 3), st.pal.groups[&"dark"][0])
		st.put_dark(da, Vector3i(c.x + 3, fy + 6, c.z - 3), st.pal.groups[&"dark"][0])
		st.put_dark(da, Vector3i(c.x + 4, fy + 7, c.z - 3), st.pal.groups[&"bone"][0])


static func _dress_caravan_beast(st: _PoiBuildState, da: Dictionary, gore: StringName) -> void:
	var c: Vector3i = da["center"]
	var fy: int = c.y
	if gore == &"off":
		# Bleached ox skull only (0 stain, 0 gore!)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				st.put_dark(da, Vector3i(c.x + dx, fy, c.z + dz), st.pal.groups[&"bone"][1])
		st.put_dark(da, Vector3i(c.x, fy + 1, c.z), st.pal.groups[&"bone"][0])
		st.put_dark(da, Vector3i(c.x, fy - 1, c.z + 2), st.pal.groups[&"seep"][0])
		return
	# Low: dry ribs & stained sand (strictly 6-connected to spine & ground!)
	for dx in range(-3, 4):
		st.put_dark(da, Vector3i(c.x + dx, fy, c.z), st.pal.groups[&"bone"][posmod(dx, 2)])
		if dx % 2 == 0:
			st.put_dark(da, Vector3i(c.x + dx, fy, c.z - 1), st.pal.groups[&"bone"][0])
			st.put_dark(da, Vector3i(c.x + dx, fy + 1, c.z - 1), st.pal.groups[&"bone"][1])
			st.put_dark(da, Vector3i(c.x + dx, fy, c.z + 1), st.pal.groups[&"bone"][0])
			st.put_dark(da, Vector3i(c.x + dx, fy + 1, c.z + 1), st.pal.groups[&"bone"][1])
		st.put_dark(da, Vector3i(c.x + dx, fy - 1, c.z + 2), st.pal.groups[&"stain"][posmod(dx, 2)])
	if gore == &"full":
		# Half-eaten camel remains + gore + perched dark vulture
		for dz in range(-2, 3):
			for dx in range(-3, 4):
				if absi(dx) + absi(dz) <= 4:
					st.put_dark(da, Vector3i(c.x + dx, fy, c.z + dz), st.pal.groups[&"gore"][posmod(dx + dz, 3)])
		for dx in range(-2, 3):
			st.put_dark(da, Vector3i(c.x + dx, fy + 1, c.z), st.pal.groups[&"bone"][1] if dx % 2 == 0 else st.pal.groups[&"gore"][0])
		st.put_dark(da, Vector3i(c.x, fy + 2, c.z), st.pal.groups[&"dark"][0])
		st.put_dark(da, Vector3i(c.x + 1, fy + 2, c.z), st.pal.groups[&"dark"][0])
		st.put_dark(da, Vector3i(c.x, fy + 3, c.z), st.pal.groups[&"bone"][0])


# ===================================================================== Facing Rotation & Deterministic Hashing

static func _rot_local_pt(lp: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(lp.z, lp.y, canon_lot.x - 1 - lp.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - lp.x, lp.y, canon_lot.z - 1 - lp.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - lp.z, lp.y, lp.x)
	return lp


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


static func _rot_world_pt(wp_in: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_in - s_origin, canon_lot, facing)


static func _rot_rect(r: Rect2i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Rect2i:
	var p0 := _rot_world_pt(Vector3i(r.position.x, s_origin.y, r.position.y), s_origin, canon_lot, d_origin, facing)
	var p1 := _rot_world_pt(Vector3i(r.position.x + r.size.x - 1, s_origin.y, r.position.y + r.size.y - 1), s_origin, canon_lot, d_origin, facing)
	var x0 := mini(p0.x, p1.x)
	var z0 := mini(p0.z, p1.z)
	return Rect2i(x0, z0, maxi(p0.x, p1.x) - x0 + 1, maxi(p0.z, p1.z) - z0 + 1)


static func _blit_and_transform(src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
		dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary) -> Dictionary:
	var sdata := src.get_data()
	var ssz := src.get_size()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z

	var y_end := mini(canon_lot.y, dest_lot.y)
	for ly in range(-GROUND_PAD_DEPTH, y_end):
		var sy := s_origin.y + ly
		var dy := d_origin.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var sy_base := sy * sszz
		for lz in range(0, canon_lot.z):
			var sz := s_origin.z + lz
			var row_s := ssx * (sz + sy_base)
			for lx in range(0, canon_lot.x):
				var id := sdata[s_origin.x + lx + row_s]
				if id == 0:
					continue
				var rl := _rot_local_pt(Vector3i(lx, ly, lz), canon_lot, facing)
				if rl.x < 0 or rl.x >= dest_lot.x or rl.z < 0 or rl.z >= dest_lot.z:
					continue
				var wx := d_origin.x + rl.x
				var wz := d_origin.z + rl.z
				if wx >= 0 and wx < dsz.x and wz >= 0 and wz < dsz.z:
					dst.set_voxel(wx, dy, wz, id)

	var out := res.duplicate(false)
	out["volume"] = dst
	out["lot_origin"] = d_origin
	out["lot_size"] = dest_lot
	out["footprint"] = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out["bounds"] = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out["door_world_pos"] = _rot_world_pt(res["door_world_pos"], s_origin, canon_lot, d_origin, facing)
	out["door_facing"] = _rot_dir(res["door_facing"], facing)
	out["walk_start_world"] = _rot_world_pt(res["walk_start_world"], s_origin, canon_lot, d_origin, facing)
	out["walk_target_world"] = _rot_world_pt(res["walk_target_world"], s_origin, canon_lot, d_origin, facing)

	var nwp: Array[Vector3i] = []
	for pt: Vector3i in res["walk_waypoints_world"]:
		nwp.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
	out["walk_waypoints_world"] = nwp

	var new_floors: Array = []
	for fl: Dictionary in res["floors"]:
		var nf := fl.duplicate(true)
		nf["y"] = d_origin.y + (int(fl["y"]) - s_origin.y)
		nf["rect"] = _rot_rect(fl["rect"], s_origin, canon_lot, d_origin, facing)
		new_floors.append(nf)
	out["floors"] = new_floors

	var new_slots := {}
	for sk in res["room_slots"]:
		var arr: Array = []
		for s: Dictionary in res["room_slots"][sk]:
			var ns := s.duplicate(true)
			ns["pos"] = _rot_world_pt(s["pos"], s_origin, canon_lot, d_origin, facing)
			ns["facing"] = _rot_dir(s["facing"], facing)
			arr.append(ns)
		new_slots[sk] = arr
	out["room_slots"] = new_slots

	var new_dark: Array = []
	for da: Dictionary in res["dark_anchors"]:
		var p0 := _rot_world_pt(da["min_p"], s_origin, canon_lot, d_origin, facing)
		var p1 := _rot_world_pt(da["max_p"], s_origin, canon_lot, d_origin, facing)
		var mn := Vector3i(mini(p0.x, p1.x), mini(p0.y, p1.y), mini(p0.z, p1.z))
		var mx := Vector3i(maxi(p0.x, p1.x), maxi(p0.y, p1.y), maxi(p0.z, p1.z))
		new_dark.append({
			"id": da["id"],
			"kind": da["kind"],
			"min_p": mn,
			"max_p": mx,
			"center": _rot_world_pt(da["center"], s_origin, canon_lot, d_origin, facing),
			"bounds": AABB(Vector3(mn), Vector3(mx - mn + Vector3i.ONE)),
		})
	out["dark_anchors"] = new_dark

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
	out["anchors"] = new_anchors

	var new_inter: Array = []
	for it: Dictionary in res["interactables"]:
		var ni := it.duplicate(true)
		if ni.has("world_pos") and ni["world_pos"] is Vector3i:
			ni["world_pos"] = _rot_world_pt(ni["world_pos"], s_origin, canon_lot, d_origin, facing)
		if ni.has("stand_pos") and ni["stand_pos"] is Vector3i:
			ni["stand_pos"] = _rot_world_pt(ni["stand_pos"], s_origin, canon_lot, d_origin, facing)
		new_inter.append(ni)
	out["interactables"] = new_inter

	var new_lights: Array = []
	for ld: Dictionary in res["lights"]:
		var nl := ld.duplicate(true)
		var lp_i := Vector3i(floori((ld["pos"] as Vector3).x), floori((ld["pos"] as Vector3).y), floori((ld["pos"] as Vector3).z))
		var rp_i := _rot_world_pt(lp_i, s_origin, canon_lot, d_origin, facing)
		nl["pos"] = Vector3(rp_i) + Vector3(0.5, 0.5, 0.5)
		new_lights.append(nl)
	out["lights"] = new_lights

	out["hash"] = _compute_world_hash(dst, d_origin, dest_lot, out)
	return out


static func _compute_world_hash(vol: VoxelVolume, origin: Vector3i, lot: Vector3i, res: Dictionary) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := clampi(origin.x, 0, sz.x)
	var x1 := clampi(origin.x + lot.x, 0, sz.x)
	var y0 := clampi(origin.y - GROUND_PAD_DEPTH, 0, sz.y)
	var y1 := clampi(origin.y + lot.y, 0, sz.y)
	var z0 := clampi(origin.z, 0, sz.z)
	var z1 := clampi(origin.z + lot.z, 0, sz.z)
	var sx := sz.x
	var szz := sz.z
	for y in range(y0, y1):
		var ybase := y * szz
		for z in range(z0, z1):
			var start_i := x0 + sx * (z + ybase)
			ctx.update(data.slice(start_i, start_i + (x1 - x0)))
	var meta := {
		"poi_id": String(res["poi_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
		"is_solid": bool(res.get("is_solid", true)),
		"mirage_phase": String(res.get("mirage_phase", "always_solid")),
		"dark_anchors": (res["dark_anchors"] as Array).map(func(d: Dictionary) -> Array:
			return [String(d["id"]), d["min_p"].x, d["min_p"].y, d["min_p"].z, d["max_p"].x, d["max_p"].y, d["max_p"].z]),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _PoiBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var host: InteriorHost
	var kit: BedroomKit
	var mats: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var walk_waypoints_world: Array[Vector3i] = []
	var floors: Array = []
	var room_slots := {
		work = [],
		sleep = [],
		shrine = [],
		hall = [],
		execution = [],
	}
	var dark_anchors: Array = []
	var anchors := {}
	var interactables: Array = []
	var ops_placed: Array = []
	var lights: Array = []
	var extra_meta := {}
	var cutaway_y := 44

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		host = InteriorHost.new(v, M4BiomeData.aliased_palette(p))
		kit = M4StructureBuilder._M4Kit.new(host)
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 8)
		walk_start_world = o + Vector3i(ls.x / 2, 0, ls.z - 6)
		walk_target_world = o + Vector3i(ls.x / 2, 0, ls.z / 2)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func in_any_dark_anchor(p: Vector3i) -> bool:
		for da: Dictionary in dark_anchors:
			var mn: Vector3i = da["min_p"]
			var mx: Vector3i = da["max_p"]
			if p.x >= mn.x and p.x <= mx.x and p.y >= mn.y and p.y <= mx.y and p.z >= mn.z and p.z <= mx.z:
				return true
		return false

	func put_w(p: Vector3i, id: int) -> void:
		if not in_lot(p):
			return
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_dark(da: Dictionary, p: Vector3i, id: int) -> void:
		var mn: Vector3i = da["min_p"]
		var mx: Vector3i = da["max_p"]
		if p.x < mn.x or p.x > mx.x or p.y < mn.y or p.y > mx.y or p.z < mn.z or p.z > mx.z:
			return
		put_w(p, id)

	func register_dark_anchor(id: StringName, kind: StringName, local_min: Vector3i, local_max: Vector3i, local_center: Vector3i) -> Dictionary:
		var p0 := wp(mini(local_min.x, local_max.x), mini(local_min.y, local_max.y), mini(local_min.z, local_max.z))
		var p1 := wp(maxi(local_min.x, local_max.x), maxi(local_min.y, local_max.y), maxi(local_min.z, local_max.z))
		var da := {
			"id": id,
			"kind": kind,
			"min_p": p0,
			"max_p": p1,
			"center": wp(local_center.x, local_center.y, local_center.z),
			"bounds": AABB(Vector3(p0), Vector3(p1 - p0 + Vector3i.ONE)),
		}
		dark_anchors.append(da)
		return da

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
		if not pal.groups.has(g):
			g = &"stone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(wp(x, y, z), 0)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		var g: StringName = group if (group != &"" and pal.groups.has(group)) else mats.timber
		var arr: Array = pal.groups[g]
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
					var idx := 0 if n > 0.75 else (mini(2, arr.size() - 1) if n < 0.12 else mini(1, arr.size() - 1))
					put_w(p, arr[idx])

	func line6_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		var cur := a
		var steps := absi(b.x - a.x) + absi(b.y - a.y) + absi(b.z - a.z)
		put_g(cur.x, cur.y, cur.z, group, idx)
		if steps == 0:
			return
		for i in range(1, steps + 1):
			var t := float(i) / float(steps)
			var tgt := Vector3i(roundi(lerpf(a.x, b.x, t)), roundi(lerpf(a.y, b.y, t)), roundi(lerpf(a.z, b.z, t)))
			while cur != tgt:
				if cur.y != tgt.y:
					cur.y += signi(tgt.y - cur.y)
				elif cur.x != tgt.x:
					cur.x += signi(tgt.x - cur.x)
				elif cur.z != tgt.z:
					cur.z += signi(tgt.z - cur.z)
				put_g(cur.x, cur.y, cur.z, group, idx)

	func fill_ground_pad(surface_group := &"") -> void:
		var top_g: StringName = surface_group if surface_group != &"" else mats.ground
		var sub_g: StringName = mats.sub
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_path(x0: int, z0: int, x1: int, z1: int, group := &"") -> void:
		var pg: StringName = group if group != &"" else mats.path
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				put_w(p, pal.ppick(pg, p.x, p.y, p.z, 5.0))

	func add_slot(kind: StringName, id: StringName, world_pos: Vector3i, floor_id: StringName, room_name: StringName, facing := Vector3i(0, 0, 1), op_ref := &"") -> void:
		if not room_slots.has(kind):
			room_slots[kind] = []
		room_slots[kind].append({
			"id": id,
			"pos": world_pos,
			"floor": floor_id,
			"room": room_name,
			"facing": facing,
			"op": op_ref,
		})

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func place_m4_op(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan["seed"]) + ops_placed.size() * 97
		var res := M4Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		return res

	func place_m5_op(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan["seed"]) + ops_placed.size() * 97
		var res := M5Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		return res

	func make_cottage_plan(bays_x: int, bays_z: int, storeys: float, facade: Dictionary, opts: Dictionary = {}) -> BuildingPlan:
		var bp := BuildingPlan.new()
		bp.type = plan["poi_id"]
		bp.seed = int(plan["seed"])
		bp.culture = prof.culture
		bp.kit = pal._kit
		bp.v2 = true
		bp.bay = 16
		bp.bays_x = bays_x
		bp.bays_z = bays_z
		bp.plate = int(opts.get("plate", 44 if storeys > 1.0 else 48))
		bp.plinth_top = int(opts.get("plinth_top", 6))
		bp.eave = int(opts.get("eave", prof.proportions.eave))
		bp.verge = int(opts.get("verge", prof.proportions.verge))
		bp.pitch = float(opts.get("pitch", prof.proportions.pitch))
		bp.masonry = StringName(opts.get("masonry", prof.masonry))
		var rstyle: StringName = StringName(opts.get("roof_style", prof.roof_style))
		bp.roof = {style = rstyle}
		bp.thatch = 4 if rstyle in [&"thatch", &"turf"] else 2
		bp.facade = facade
		bp.storeys = storeys
		bp.flower_boxes = bool(opts.get("flower_boxes", false))
		bp.gable_window = opts.get("gable_window", {west = false, east = false, lo = 16, width = 10})
		var ch_ovr: Dictionary = opts.get("chimney", {side = &""})
		var ch := bp.chimney.duplicate()
		for ck in ch_ovr:
			ch[ck] = ch_ovr[ck]
		bp.chimney = ch
		bp.entrance = opts.get("entrance", {steps = true, steps_depth = 12, lamp = true, lamp_side = 1})
		bp.porch = opts.get("porch", {})
		bp.dormers = opts.get("dormers", [])
		if storeys > 1.0:
			var up_h: int = int(opts.get("upper_h", 38))
			var js: int = int(opts.get("jetty_s", 0))
			var jn: int = int(opts.get("jetty_n", 0))
			var ufac: Dictionary = {
				south = ["brace_l", "window", "plain", "window", "plain", "brace_r"].slice(0, bays_x),
				north = ["brace_l", "plain", "window", "plain", "plain", "brace_r"].slice(0, bays_x),
				west = ["brace_l", "plain", "brace_r"].slice(0, bays_z),
				east = ["brace_l", "window", "brace_r"].slice(0, bays_z),
			}
			bp.upper = {h = up_h, jetty_s = js, jetty_n = jn, facade = ufac}
		bp.materials = bp.materials.duplicate()
		for k: StringName in bp.materials:
			if mats.has(k) and pal.groups.has(mats[k]):
				bp.materials[k] = mats[k]
		if rstyle == &"turf" and pal.groups.has(&"turf"):
			bp.materials[&"thatch"] = &"turf"
		return bp

	func build_cottage_shell(bp: BuildingPlan, local_origin: Vector3i) -> M4StructureBuilder._M4CottageShell:
		var cb := M4StructureBuilder._M4CottageShell.new(vol, pal, bp, wp(local_origin.x, local_origin.y, local_origin.z))
		cb.auto_interior = false
		cb.wall_infill_mode = prof.wall_mode
		cb.window_slit_mode = false
		cb.build()
		if cb.anchors.has(&"lamp") and cb.anchors[&"lamp"] is Vector3i:
			add_light(Vector3(cb.anchors[&"lamp"]), &"LAMP", 1.2, 5.0)
		return cb

	func finalize() -> Dictionary:
		for lp: Variant in host.anchors.get(&"lamps", []):
			if lp is Vector3:
				add_light(lp, &"LAMP", 1.1, 5.0)
		for cp: Variant in host.anchors.get(&"candles", []):
			if cp is Vector3:
				add_light(cp, &"LAMP", 0.55, 3.0)
		var res := {
			"ok": true,
			"poi_id": plan["poi_id"],
			"poi_instance_id": int(plan["poi_instance_id"]),
			"builder": plan["builder"],
			"dark": bool(plan["dark"]),
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"gore_level": plan["gore_level"],
			"volume": vol,
			"palette": pal,
			"palette_size": (pal.get("_entries") as Array).size(),
			"lot_origin": origin,
			"lot_size": lot,
			"ground_pad_depth": GROUND_PAD_DEPTH,
			"ground_y": origin.y - 1,
			"footprint": Rect2i(origin.x, origin.z, lot.x, lot.z),
			"bounds": AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			"door_world_pos": door_world_pos,
			"door_facing": door_facing,
			"walk_start_world": walk_start_world,
			"walk_target_world": walk_target_world,
			"walk_waypoints_world": walk_waypoints_world,
			"floors": floors,
			"room_slots": room_slots,
			"dark_anchors": dark_anchors,
			"anchors": anchors,
			"interactables": interactables,
			"ops_placed": ops_placed.size(),
			"lights": lights,
			"cutaway_y": cutaway_y,
			"is_solid": bool(plan.get("is_solid", true)),
			"mirage_phase": plan.get("mirage_phase", &"always_solid"),
		}
		for ek in extra_meta:
			res[ek] = extra_meta[ek]
		res["hash"] = BacklogPoisBuilder._compute_world_hash(vol, origin, lot, res)
		return res
