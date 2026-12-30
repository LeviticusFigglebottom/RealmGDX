class_name M7StructureBuilder
extends RefCounted
## M7 Civic & Seat Structures Builder — all 16 M7 structure types (seats, civic buildings, temples, the bakery,
## and execution_scaffold with strict off/low/full gore isolation) across all 6 biomes
## (docs/STRUCTURES.md §11, docs/GAME_PLAN.md §6 M7, docs/SCALE.md, docs/WALKABILITY.md, docs/STYLE_RULES.md §7.2).
##
## SiteDescriptor-compatible contract:
##   plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary
##   build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary

const ALL_TYPES: Array[StringName] = [
	&"toll_house",
	&"moot_hall",
	&"courthouse",
	&"gaol",
	&"barracks",
	&"bakery",
	&"guildhall",
	&"temple",
	&"manor_house",
	&"fortified_manor",
	&"motte_and_bailey",
	&"stone_keep",
	&"hillfort",
	&"clan_hall",
	&"council_hall",
	&"execution_scaffold",
]

const DARK_TYPES: Array[StringName] = [
	&"execution_scaffold",
]

const GORE_LEVELS: Array[StringName] = [&"off", &"low", &"full"]

const TYPE_ALIASES := {
	&"jail": &"gaol",
	&"keep": &"stone_keep",
	&"manor": &"manor_house",
	&"mead_hall": &"clan_hall",
	&"scaffold": &"execution_scaffold",
}

const TYPE_META := {
	&"toll_house": {group = &"rural", role = &"gate", setting = &"rural", dark = false, tall = false, label = "Toll House"},
	&"moot_hall": {group = &"urban_civic", role = &"hall", setting = &"both", dark = false, tall = false, label = "Moot Hall"},
	&"courthouse": {group = &"urban_civic", role = &"hall", setting = &"urban", dark = false, tall = false, label = "Courthouse"},
	&"gaol": {group = &"urban_civic", role = &"jail", setting = &"urban", dark = false, tall = false, label = "Gaol"},
	&"barracks": {group = &"urban_civic", role = &"barracks", setting = &"both", dark = false, tall = false, label = "Barracks"},
	&"bakery": {group = &"craft", role = &"workshop", setting = &"both", dark = false, tall = false, label = "Bakery"},
	&"guildhall": {group = &"craft", role = &"hall", setting = &"urban", dark = false, tall = false, label = "Guildhall"},
	&"temple": {group = &"religious", role = &"temple", setting = &"urban", dark = false, tall = true, label = "Temple"},
	&"manor_house": {group = &"seat", role = &"seat", setting = &"rural", dark = false, tall = false, label = "Manor House"},
	&"fortified_manor": {group = &"seat", role = &"seat", setting = &"rural", dark = false, tall = false, label = "Fortified Manor"},
	&"motte_and_bailey": {group = &"seat", role = &"seat", setting = &"both", dark = false, tall = true, label = "Motte & Bailey"},
	&"stone_keep": {group = &"seat", role = &"seat", setting = &"both", dark = false, tall = true, label = "Stone Keep"},
	&"hillfort": {group = &"seat", role = &"seat", setting = &"wild", dark = false, tall = false, label = "Hillfort"},
	&"clan_hall": {group = &"seat", role = &"seat", setting = &"both", dark = false, tall = false, label = "Clan Hall"},
	&"council_hall": {group = &"seat", role = &"seat", setting = &"urban", dark = false, tall = true, label = "Council Hall"},
	&"execution_scaffold": {group = &"dark", role = &"gallows", setting = &"urban", dark = true, tall = false, label = "Execution Scaffold"},
}

## Canonical (+Z south-facing) per-type lot dimensions (x, height, z) in voxels (1/16 m).
const LOT_SIZES := {
	&"toll_house": Vector3i(124, 112, 108),
	&"moot_hall": Vector3i(132, 164, 120),
	&"courthouse": Vector3i(140, 160, 124),
	&"gaol": Vector3i(128, 132, 116),
	&"barracks": Vector3i(144, 156, 132),
	&"bakery": Vector3i(116, 148, 108),
	&"guildhall": Vector3i(140, 168, 124),
	&"temple": Vector3i(148, 176, 124),
	&"manor_house": Vector3i(144, 164, 128),
	&"fortified_manor": Vector3i(152, 160, 140),
	&"motte_and_bailey": Vector3i(152, 152, 148),
	&"stone_keep": Vector3i(136, 164, 132),
	&"hillfort": Vector3i(148, 120, 144),
	&"clan_hall": Vector3i(152, 128, 116),
	&"council_hall": Vector3i(152, 176, 132),
	&"execution_scaffold": Vector3i(104, 92, 104),
}

const GROUND_PAD_DEPTH := 12
const STAIR_WIDTH := 16
const STAIR_RISER := 4
const STAIR_GOING := 5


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


static func _resolve_lot_size(raw: Variant, default_lot: Vector3i) -> Vector3i:
	if raw is Vector3i:
		var cl: Vector3i = raw
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			return cl
	elif raw is Vector3:
		var vf: Vector3 = raw
		if is_finite(vf.x) and is_finite(vf.y) and is_finite(vf.z):
			var vi := Vector3i(int(vf.x), int(vf.y), int(vf.z))
			if vi.x > 0 and vi.y > 0 and vi.z > 0:
				return vi
	elif raw is Array:
		var arr: Array = raw
		if arr.size() == 2:
			var wx := _safe_int(arr[0], 0)
			var wz := _safe_int(arr[1], 0)
			if wx > 0 and wz > 0:
				return Vector3i(wx, default_lot.y, wz)
		elif arr.size() >= 3:
			var wx := _safe_int(arr[0], 0)
			var wy := _safe_int(arr[1], 0)
			var wz := _safe_int(arr[2], 0)
			if wx > 0 and wy > 0 and wz > 0:
				return Vector3i(wx, wy, wz)
	return default_lot


static func canonical_type(raw_type: Variant) -> StringName:
	var s := str(raw_type).strip_edges().to_lower()
	var sn := StringName(s)
	if TYPE_ALIASES.has(sn):
		return TYPE_ALIASES[sn]
	if sn in ALL_TYPES:
		return sn
	return &"bakery"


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


## Generates a pure, deterministic structure plan from a Chronicle SiteDescriptor building entry `b`
## and settlement context `ctx`. Supports Chronicle integer CultureId, `plan_seed`, `wealth`, `condition`,
## `gore_level`, custom `lot_size`, and all 4 cardinal facings.
static func plan_for(b: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var raw_t: Variant = b.get("type", b.get("role", &"bakery"))
	var requested_type := StringName(str(raw_t).strip_edges().to_lower())
	var stype := canonical_type(raw_t)
	var raw_biome: Variant = ctx.get("biome", b.get("biome", &"temperate_meadow"))
	var biome := StringName(str(raw_biome).strip_edges().to_lower())
	if not biome in M7BiomeData.M7_BIOMES:
		biome = &"temperate_meadow"

	var raw_culture: Variant = ctx.get("culture", b.get("culture", b.get("style_culture", null)))
	var raw_cmap: Variant = ctx.get("culture_map", {})
	var cmap: Dictionary = raw_cmap if raw_cmap is Dictionary else {}
	var culture_ovr := M7BiomeData.resolve_culture_id(raw_culture, biome, cmap)
	var data_dir := str(ctx.get("data_dir", "")) if typeof(ctx.get("data_dir", null)) != TYPE_NIL else ""
	var prof := M7BiomeData.profile(biome, culture_ovr, data_dir)

	var base_seed: int = _safe_int(ctx.get("seed", ctx.get("plan_seed", 101)), 101)
	var b_id: int = _safe_int(b.get("id", 0), 0)
	var b_seed: int = base_seed + b_id * 7919
	if b.has("seed") and typeof(b["seed"]) != TYPE_NIL:
		b_seed = _safe_int(b["seed"], b_seed)
	elif b.has("plan_seed") and typeof(b["plan_seed"]) != TYPE_NIL:
		b_seed = _safe_int(b["plan_seed"], b_seed)

	var raw_var: Variant = b.get("variant", ctx.get("variant", &""))
	var variant := StringName(str(raw_var).strip_edges().to_lower()) if typeof(raw_var) != TYPE_NIL else &""
	if variant == &"":
		variant = _default_variant(stype, biome)

	var raw_wealth: Variant = b.get("wealth", ctx.get("wealth", &"common"))
	var wealth := StringName(str(raw_wealth).strip_edges().to_lower()) if typeof(raw_wealth) != TYPE_NIL else &""
	if wealth == &"" or not (wealth in [&"poor", &"common", &"wealthy"]):
		var wtier: int = _safe_int(ctx.get("wealth_tier", 1), 1)
		wealth = &"poor" if wtier <= 0 else (&"wealthy" if wtier >= 2 else &"common")

	var condition: int = clampi(_safe_int(b.get("condition", ctx.get("condition", 100)), 100), 0, 100)
	var gore_level := _resolve_gore(b.get("gore_level", b.get("gore", ctx.get("gore_level", ctx.get("gore", &"low")))))
	var facing := _quantize_facing(b.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))

	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(132, 148, 116))
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var custom_lot: Variant = b.get("lot_size", ctx.get("lot_size", null))
	var lot_sz: Vector3i = _resolve_lot_size(custom_lot, rotated_default)

	var tmeta: Dictionary = TYPE_META.get(stype, {group = &"urban_civic", role = &"hall", dark = false, tall = false})
	var raw_role: Variant = b.get("role", tmeta.role)
	var role_sn := StringName(str(raw_role).strip_edges().to_lower()) if typeof(raw_role) != TYPE_NIL else StringName(tmeta.role)
	if role_sn == &"":
		role_sn = StringName(tmeta.role)

	return {
		version = 2,
		id = b_id,
		type = stype,
		requested_type = requested_type,
		group = tmeta.group,
		role = role_sn,
		dark = bool(tmeta.dark),
		tall = bool(tmeta.tall),
		biome = biome,
		culture = prof.culture,
		variant = variant,
		seed = b_seed,
		facing = facing,
		wealth = wealth,
		condition = condition,
		gore_level = gore_level,
		lot_size = lot_sz,
		canon_lot_size = canon_lot,
		ground_pad_depth = GROUND_PAD_DEPTH,
		data_dir = data_dir,
		staffed = true,
		meta = {
			chronicle_lot = b.get("lot", []) if (b.get("lot", null) is Array) else [],
			storeys = _safe_int(b.get("storeys", 0), 0),
			flags = b.get("flags", []) if (b.get("flags", null) is Array) else [],
		},
	}


static func _default_variant(stype: StringName, biome: StringName) -> StringName:
	match stype:
		&"clan_hall":
			if biome == &"pine_upland": return &"mead_hall"
			if biome == &"deepwood": return &"moot_tree_house"
			if biome == &"lakeland": return &"polder_hall"
		&"stone_keep":
			if biome == &"underdeep": return &"hold_hall"
			if biome == &"pine_upland": return &"granite"
		&"gaol":
			if biome == &"underdeep": return &"pit_prison"
		&"fortified_manor":
			if biome == &"lakeland": return &"moated"
		&"council_hall":
			if biome == &"pine_upland": return &"thing_stead"
		&"execution_scaffold":
			return &"block_and_axe"
	return &"standard"


## Builds the planned M7 structure into `world` anchored at `origin` (NW ground corner; origin.y = first air above ground).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if not is_instance_valid(world):
		return {}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {}
	var norm_plan: Dictionary = plan
	if not plan.has("version") or not plan.has("seed") or not plan.has("dark") or not plan.has("variant"):
		norm_plan = plan_for(plan, {})

	var stype := canonical_type(norm_plan.get("type", &"bakery"))
	var raw_biome: Variant = norm_plan.get("biome", &"temperate_meadow")
	var biome := StringName(str(raw_biome).strip_edges().to_lower()) if typeof(raw_biome) != TYPE_NIL else &"temperate_meadow"
	if not biome in M7BiomeData.M7_BIOMES:
		biome = &"temperate_meadow"
	var culture: Variant = norm_plan.get("culture", &"")
	var data_dir: String = str(norm_plan.get("data_dir", "")) if typeof(norm_plan.get("data_dir", null)) != TYPE_NIL else ""
	var prof := M7BiomeData.profile(biome, culture, data_dir)

	var bound := M7BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials
	_apply_wealth_adaptation(prof, norm_plan)

	var facing := _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = LOT_SIZES.get(stype, Vector3i(132, 148, 116))
	var default_rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var dest_lot: Vector3i = _resolve_lot_size(norm_plan.get("lot_size", null), default_rot_lot)

	# Clear pre-existing dirty above-ground terrain strictly inside destination lot!
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := (facing != Vector3i(0, 0, 1)) \
		or dest_lot.x < canon_lot.x or dest_lot.y < canon_lot.y or dest_lot.z < canon_lot.z

	if not need_stage:
		var st := BuildState.new(world, pal, prof, norm_plan, origin, canon_lot)
		_dispatch_build(stype, st)
		_apply_condition_weathering(st)
		_seed_approach_pebbles(st)
		_apply_gore_dressing(st)
		return st.finalize()

	var pad := 12
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := BuildState.new(stage_vol, pal, prof, norm_plan, s_origin, canon_lot)
	_dispatch_build(stype, st)
	_apply_condition_weathering(st)
	_seed_approach_pebbles(st)
	_apply_gore_dressing(st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_build(stype: StringName, st: BuildState) -> void:
	match stype:
		&"toll_house": M7CivicBuilders.build_toll_house(st)
		&"moot_hall": M7CivicBuilders.build_moot_hall(st)
		&"courthouse": M7CivicBuilders.build_courthouse(st)
		&"gaol": M7CivicBuilders.build_gaol(st)
		&"barracks": M7CivicBuilders.build_barracks(st)
		&"bakery": M7CivicBuilders.build_bakery(st)
		&"guildhall": M7CivicBuilders.build_guildhall(st)
		&"temple": M7CivicBuilders.build_temple(st)
		&"execution_scaffold": M7CivicBuilders.build_execution_scaffold(st)
		&"manor_house": M7SeatBuilders.build_manor_house(st)
		&"fortified_manor": M7SeatBuilders.build_fortified_manor(st)
		&"motte_and_bailey": M7SeatBuilders.build_motte_and_bailey(st)
		&"stone_keep": M7SeatBuilders.build_stone_keep(st)
		&"hillfort": M7SeatBuilders.build_hillfort(st)
		&"clan_hall": M7SeatBuilders.build_clan_hall(st)
		&"council_hall": M7SeatBuilders.build_council_hall(st)


static func _apply_wealth_adaptation(prof: Dictionary, plan: Dictionary) -> void:
	var wealth: StringName = plan.get("wealth", &"common")
	if wealth == &"common":
		return
	var pal: VoxelPalette = prof.palette
	var mats: Dictionary = prof.materials
	if wealth == &"wealthy":
		if not bool(prof.is_underground):
			if str(mats.plaster) == "plast" and pal.groups.has(&"whitewash"):
				mats.plaster = &"whitewash"
			if str(mats.door) == "plank" and pal.groups.has(&"rpaint"):
				mats.door = &"rpaint"
			if str(mats.thatch) in ["straw", "reedthatch", "shingle"] and pal.groups.has(&"slate"):
				mats.thatch = &"slate"
				mats.roof = &"slate"
				mats.ridge = &"sridge"
				prof.roof_style = &"slate"
	elif wealth == &"poor":
		if not bool(prof.is_underground):
			if str(mats.plinth) == "ashlar" and pal.groups.has(&"cobble"):
				mats.plinth = &"cobble"
				mats.stone = &"cobble"
			if str(mats.door) in ["rpaint", "dpaint"]:
				mats.door = &"wood"
			if str(mats.plaster) == "whitewash":
				mats.plaster = &"plast"


static func _apply_condition_weathering(st: BuildState) -> void:
	var cond: int = clampi(_safe_int(st.plan.get("condition", 100), 100), 0, 100)
	if cond >= 60:
		return
	var s: int = _safe_int(st.plan.get("seed", 101), 101)
	var severity := clampf(float(60 - cond) / 60.0, 0.15, 1.0)
	var moss_g: StringName = st.mats.moss
	var sub_g: StringName = st.mats.sub
	var count := int(22.0 + severity * 40.0)
	for k in count:
		var lx := 4 + posmod(int(VoxelVolume.hash3(s, k * 19 + 5, cond) * 997.0), st.lot.x - 8)
		var lz := 4 + posmod(int(VoxelVolume.hash3(s, k * 23 + 11, cond + 3) * 991.0), st.lot.z - 8)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and not st.in_any_dark_anchor(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0 and st.vol.get_voxel(p.x, p.y + 1, p.z) == 0:
			st.put_w(p, st.pal.pick(moss_g if k % 2 == 0 else sub_g, p.x, p.y, p.z))


static func _seed_approach_pebbles(st: BuildState) -> void:
	var s: int = _safe_int(st.plan.get("seed", 101), 101)
	var pg: StringName = st.mats.cobble
	for k in range(0, 8):
		var lx := 8 + posmod(int(VoxelVolume.hash3(s, k * 13 + 7, 3) * 997.0), st.lot.x - 16)
		var lz := st.lot.z - 5 + posmod(k, 4)
		var p := st.wp(lx, -1, lz)
		if st.in_lot(p) and not st.in_any_dark_anchor(p) and st.vol.get_voxel(p.x, p.y, p.z) != 0 and st.vol.get_voxel(p.x, p.y + 1, p.z) == 0:
			st.put_w(p, st.pal.pick(pg, p.x + s, p.y, p.z))


## Strict gore_level dressing pass (docs/STYLE_RULES.md §7.2): writes ONLY inside declared `dark_anchors`!
## Guarantees 0 voxel differences outside `dark_anchors` between `off`, `low`, and `full`, and
## 0 differences on all 15 non-dark M7 structures.
static func _apply_gore_dressing(st: BuildState) -> void:
	if st.dark_anchors.is_empty():
		return
	var gore: StringName = _resolve_gore(st.plan.get("gore_level", &"low"))
	var seed_v: int = _safe_int(st.plan.get("seed", 101), 101)
	for da: Dictionary in st.dark_anchors:
		var kind: StringName = da.kind
		match kind:
			&"floor_stain":
				_dress_floor_stain(st, da, gore, seed_v)
			&"block_stain":
				_dress_block_stain(st, da, gore, seed_v)


static func _dress_floor_stain(st: BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	var mn: Vector3i = da.min_p
	var mx: Vector3i = da.max_p
	var floor_y: int = mn.y
	var ctr: Vector3i = da.center
	var seep_arr: Array = st.pal.groups[&"seep"]
	var stain_arr: Array = st.pal.groups[&"stain"]
	var gore_arr: Array = st.pal.groups[&"gore"]
	for z in range(mn.z, mx.z + 1):
		for x in range(mn.x, mx.x + 1):
			var d := Vector2(x - ctr.x, z - ctr.z).length()
			if d > 6.8:
				continue
			var cur := st.vol.get_voxel(x, floor_y, z)
			if cur == 0:
				continue
			var p := Vector3i(x, floor_y, z)
			var n := VoxelVolume.value_noise(float(x + seed_v) / 3.5, float(z) / 3.5, 21)
			if gore == &"off":
				if n > 0.58:
					st.put_dark(da, p, seep_arr[0])
			elif gore == &"low":
				if n > 0.52:
					var sh := int(VoxelVolume.hash3(x, z, 4) * float(stain_arr.size() - 0.01))
					st.put_dark(da, p, stain_arr[clampi(sh, 0, stain_arr.size() - 1)])
			else: # full
				if n > 0.48:
					var sh := int(VoxelVolume.hash3(x, z, 9) * float(gore_arr.size() - 0.01))
					st.put_dark(da, p, gore_arr[clampi(sh, 0, gore_arr.size() - 1)])
				elif n > 0.38:
					st.put_dark(da, p, stain_arr[0])


static func _dress_block_stain(st: BuildState, da: Dictionary, gore: StringName, seed_v: int) -> void:
	var ctr: Vector3i = da.center
	var top_y: int = ctr.y
	var seep_arr: Array = st.pal.groups[&"seep"]
	var stain_arr: Array = st.pal.groups[&"stain"]
	var gore_arr: Array = st.pal.groups[&"gore"]
	var mn: Vector3i = da.min_p
	var mx: Vector3i = da.max_p
	for z in range(mn.z, mx.z + 1):
		for x in range(mn.x, mx.x + 1):
			# Preserve the bitten iron axe head at z == ctr.z, x >= ctr.x
			if z == ctr.z and x >= ctr.x:
				continue
			var cur_top := st.vol.get_voxel(x, top_y, z)
			if cur_top == 0:
				continue
			var n := VoxelVolume.hash3(x + seed_v, top_y, z)
			var p_top := Vector3i(x, top_y, z)
			if gore == &"off":
				if n > 0.55:
					st.put_dark(da, p_top, seep_arr[0])
			elif gore == &"low":
				if n > 0.45:
					st.put_dark(da, p_top, stain_arr[0 if n > 0.72 else mini(1, stain_arr.size() - 1)])
			else: # full
				if n > 0.30:
					var sh := int(VoxelVolume.hash3(x, z, 13) * float(gore_arr.size() - 0.01))
					st.put_dark(da, p_top, gore_arr[clampi(sh, 0, gore_arr.size() - 1)])
					# Subtle dried trickle on existing upper rim voxel directly below (strictly 6-connected!)
					if z >= ctr.z + 2 and st.vol.get_voxel(x, top_y - 1, z) != 0:
						st.put_dark(da, Vector3i(x, top_y - 1, z), stain_arr[0])


# ===================================================================== facing rotation & hashing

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
	out.lot_origin = d_origin
	out.lot_size = dest_lot
	out.footprint = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out.bounds = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out.door_world_pos = _rot_world_pt(res.door_world_pos, s_origin, canon_lot, d_origin, facing)
	out.door_facing = _rot_dir(res.door_facing, facing)

	var new_floors: Array = []
	for fl: Dictionary in res.floors:
		var nf := fl.duplicate(true)
		nf.y = d_origin.y + (int(fl.y) - s_origin.y)
		nf.rect = _rot_rect(fl.rect, s_origin, canon_lot, d_origin, facing)
		new_floors.append(nf)
	out.floors = new_floors

	var new_stairs: Array = []
	for sl: Dictionary in res.stair_links:
		var ns := sl.duplicate(true)
		ns.foot = _rot_world_pt(sl.foot, s_origin, canon_lot, d_origin, facing)
		ns.top = _rot_world_pt(sl.top, s_origin, canon_lot, d_origin, facing)
		ns.dir = _rot_dir(sl.dir, facing)
		ns.well = _rot_rect(sl.well, s_origin, canon_lot, d_origin, facing)
		var npath: Array = []
		for pt: Vector3i in sl.path:
			npath.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
		ns.path = npath
		new_stairs.append(ns)
	out.stair_links = new_stairs

	var new_slots := {}
	for sk in res.room_slots:
		var arr: Array = []
		for s: Dictionary in res.room_slots[sk]:
			var ns := s.duplicate(true)
			ns.pos = _rot_world_pt(s.pos, s_origin, canon_lot, d_origin, facing)
			ns.facing = _rot_dir(s.facing, facing)
			arr.append(ns)
		new_slots[sk] = arr
	out.room_slots = new_slots

	var new_dark: Array = []
	for da: Dictionary in res.dark_anchors:
		var p0 := _rot_world_pt(da.min_p, s_origin, canon_lot, d_origin, facing)
		var p1 := _rot_world_pt(da.max_p, s_origin, canon_lot, d_origin, facing)
		var mn := Vector3i(mini(p0.x, p1.x), mini(p0.y, p1.y), mini(p0.z, p1.z))
		var mx := Vector3i(maxi(p0.x, p1.x), maxi(p0.y, p1.y), maxi(p0.z, p1.z))
		new_dark.append({
			id = da.id,
			kind = da.kind,
			min_p = mn,
			max_p = mx,
			center = _rot_world_pt(da.center, s_origin, canon_lot, d_origin, facing),
			bounds = AABB(Vector3(mn), Vector3(mx - mn + Vector3i.ONE)),
		})
	out.dark_anchors = new_dark

	var new_anchors := {}
	for ak in res.anchors:
		var av: Variant = res.anchors[ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		elif str(ak) == "stair" and not new_stairs.is_empty():
			new_anchors[ak] = new_stairs[0]
		else:
			new_anchors[ak] = av
	out.anchors = new_anchors

	var new_lights: Array = []
	for ld: Dictionary in res.lights:
		var nl := ld.duplicate(true)
		var lp_i := Vector3i(floori((ld.pos as Vector3).x), floori((ld.pos as Vector3).y), floori((ld.pos as Vector3).z))
		var rp_i := _rot_world_pt(lp_i, s_origin, canon_lot, d_origin, facing)
		nl.pos = Vector3(rp_i) + Vector3(0.5, 0.5, 0.5)
		new_lights.append(nl)
	out.lights = new_lights

	out.hash = _compute_world_hash(dst, d_origin, dest_lot, out)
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
	var slots_canon := {}
	var keys := (res.room_slots as Dictionary).keys()
	keys.sort()
	for k in keys:
		var arr: Array = []
		for s: Dictionary in res.room_slots[k]:
			arr.append([String(s.id), s.pos.x, s.pos.y, s.pos.z, String(s.floor), String(s.room)])
		slots_canon[String(k)] = arr
	var meta := {
		type = String(res.type),
		biome = String(res.biome),
		culture = String(res.culture),
		variant = String(res.variant),
		door = [res.door_world_pos.x, res.door_world_pos.y, res.door_world_pos.z],
		facing = [res.door_facing.x, res.door_facing.y, res.door_facing.z],
		floors = (res.floors as Array).map(func(f: Dictionary) -> Array: return [String(f.id), f.y, f.rect.position.x, f.rect.position.y, f.rect.size.x, f.rect.size.y]),
		stairs = (res.stair_links as Array).map(func(s: Dictionary) -> Array: return [String(s.from_floor), String(s.to_floor), s.foot.x, s.foot.y, s.foot.z, s.top.x, s.top.y, s.top.z, s.width]),
		slots = slots_canon,
		dark_anchors = (res.dark_anchors as Array).map(func(d: Dictionary) -> Array: return [String(d.id), d.min_p.x, d.min_p.y, d.min_p.z, d.max_p.x, d.max_p.y, d.max_p.z]),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== 6-connected kit extension

## Extends canonical `M4StructureBuilder._M4Kit` with a 6-connected `bedroll` spiral fix
## without editing canonical `game/world/bedroom_kit.gd`.
class _M7Kit extends M4StructureBuilder._M4Kit:
	func _init(host_in: InteriorHost) -> void:
		super(host_in)

	func bedroll(o: Vector3i, a: Vector3i, d: Vector3i, seed: int) -> void:
		(b as InteriorHost).open(&"bedroll")
		for i in 14:
			for j in range(-3, 4):
				for k in range(0, 6):
					if Vector2(j, k - 2.5).length() > 3.0:
						continue
					var strap := i == 3 or i == 10
					vox(o, a, d, i, j + 3, k, &"belt" if strap else &"quilt", 0 if strap else (seed % 5))
		# Spiral end-cap spans j=1..5 (strictly 6-connected to cylinder at i=0, zero diagonal floaters!)
		for j in range(1, 6):
			vox(o, a, d, -1, j, 2 + (1 if j == 3 else 0), &"canvas", 1)
		(b as InteriorHost).close()


# ===================================================================== build state

class BuildState:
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
	var floors: Array = []
	var stair_links: Array = []
	var room_slots := {
		work = [],
		sleep = [],
		sit = [],
		shop = [],
		shrine = [],
		guard = [],
		council = [],
		court = [],
		seat = [],
		store = [],
	}
	var dark_anchors: Array = []
	var anchors := {}
	var ops_placed: Array = []
	var lights: Array = []
	var cutaway_y := 32

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		var ap := M4BiomeData.aliased_palette(p)
		for extra_k: StringName in [&"belt", &"boot", &"trous"]:
			if not ap.groups.has(extra_k):
				ap.groups[extra_k] = ap.groups.get(&"doak", ap.groups.get(&"oak", ap.groups.get(&"wood", [1])))
		if not ap.groups.has(&"tunic"):
			ap.groups[&"tunic"] = ap.groups.get(&"rug", ap.groups.get(&"rpaint", [1]))
		host = InteriorHost.new(v, ap)
		host.pieces = pl.get("pieces")
		kit = _M7Kit.new(host)
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func in_any_dark_anchor(p: Vector3i) -> bool:
		for da: Dictionary in dark_anchors:
			var mn: Vector3i = da.min_p
			var mx: Vector3i = da.max_p
			if p.x >= mn.x and p.x <= mx.x and p.y >= mn.y and p.y <= mx.y and p.z >= mn.z and p.z <= mx.z:
				return true
		return false

	func put_w(p: Vector3i, id: int) -> void:
		if not in_lot(p):
			return
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return
		if is_instance_valid(host.pieces):
			host.pieces.note(p, vol.get_voxel(p.x, p.y, p.z), id)
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_dark(da: Dictionary, p: Vector3i, id: int) -> void:
		var mn: Vector3i = da.min_p
		var mx: Vector3i = da.max_p
		if p.x < mn.x or p.x > mx.x or p.y < mn.y or p.y > mx.y or p.z < mn.z or p.z > mx.z:
			return
		put_w(p, id)

	func register_dark_anchor(id: StringName, kind: StringName, local_min: Vector3i, local_max: Vector3i, local_center: Vector3i) -> Dictionary:
		var p0 := wp(mini(local_min.x, local_max.x), mini(local_min.y, local_max.y), mini(local_min.z, local_max.z))
		var p1 := wp(maxi(local_min.x, local_max.x), maxi(local_min.y, local_max.y), maxi(local_min.z, local_max.z))
		var da := {
			id = id,
			kind = kind,
			min_p = p0,
			max_p = p1,
			center = wp(local_center.x, local_center.y, local_center.z),
			bounds = AABB(Vector3(p0), Vector3(p1 - p0 + Vector3i.ONE)),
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

	func put_wg(p: Vector3i, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
		if not pal.groups.has(g):
			g = &"stone"
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func clear_box(a: Vector3i, b: Vector3i) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(wp(x, y, z), 0)

	func clear_world_box(a: Vector3i, b: Vector3i) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_w(Vector3i(x, y, z), 0)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func stone_id(p: Vector3i, group := &"") -> int:
		var g: StringName = group if group != &"" else mats.stone
		if not pal.groups.has(g):
			g = &"stone"
		if str(prof.masonry) == "rubble":
			return Masonry.rubble(pal, p.x, p.y, p.z, g)
		if str(prof.masonry) == "brick" and str(g) == "brick":
			return Masonry.brick(pal, p.x, p.y, p.z, g)
		if pal.groups.has(&"mortar"):
			return Masonry.ashlar(pal, p.x, p.y, p.z, g)
		return pal.pick(g, p.x, p.y, p.z)

	func fill_stone_box(a: Vector3i, b: Vector3i, group := &"") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					put_w(p, stone_id(p, group))

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"") -> void:
		var g: StringName = group if group != &"" else mats.timber
		var arr: Array = pal.groups[g]
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
					var idx := 0 if n > 0.75 else (mini(2, arr.size() - 1) if n < 0.12 else mini(1, arr.size() - 1))
					put_w(p, arr[idx])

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
			id = id,
			pos = world_pos,
			floor = floor_id,
			room = room_name,
			facing = facing,
			op = op_ref,
		})

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
		lights.append({pos = world_pos, kind = kind, energy = energy, range = rng})

	func place_op(op_name: StringName, local_pos: Vector3i, opts: Dictionary = {}) -> Dictionary:
		var o := opts.duplicate(true)
		if not o.has("materials"):
			o["materials"] = mats
		if not o.has("seed"):
			o["seed"] = int(plan.seed) + ops_placed.size() * 97
		var res := M7Ops.place(op_name, vol, pal, wp(local_pos.x, local_pos.y, local_pos.z), o)
		ops_placed.append(res)
		if res.has("anchors"):
			var a: Dictionary = res.anchors
			if a.has(&"light"):
				var lt: Dictionary = a[&"light"]
				add_light(Vector3(lt.pos), lt.kind, 1.8, 6.5)
			elif a.has(&"lamp"):
				add_light(Vector3(a[&"lamp"]), &"COLD" if prof.is_underground else &"LAMP", 1.2, 5.0)
			elif a.has(&"hearth"):
				add_light(Vector3(a[&"hearth"]), &"FIRE", 1.5, 5.5)
		return res

	func make_cottage_plan(bays_x: int, bays_z: int, storeys: float, facade: Dictionary, opts: Dictionary = {}) -> BuildingPlan:
		var bp := BuildingPlan.new()
		bp.type = plan.type
		bp.seed = int(plan.seed)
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
		bp.flower_boxes = bool(opts.get("flower_boxes", not bool(prof.is_underground) and str(prof.window_style) != "slit" and str(plan.type) in ["bakery", "manor_house", "guildhall"]))
		bp.gable_window = opts.get("gable_window", {west = true, east = true, lo = 16, width = 10})
		var ch_ovr: Dictionary = opts.get("chimney", {side = &""})
		var ch := bp.chimney.duplicate()
		for ck in ch_ovr:
			ch[ck] = ch_ovr[ck]
		bp.chimney = ch
		bp.entrance = opts.get("entrance", {steps = true, steps_depth = 12, lamp = true, lamp_side = 1})
		bp.porch = opts.get("porch", {})
		bp.wing = opts.get("wing", {})
		bp.lean_to = opts.get("lean_to", {})
		bp.dormers = opts.get("dormers", [])
		if str(bp.chimney.get("side", &"")) == "west":
			bp.gable_window = {west = false, east = bool(bp.gable_window.get("east", true)), lo = int(bp.gable_window.get("lo", 16)), width = int(bp.gable_window.get("width", 10))}
		elif str(bp.chimney.get("side", &"")) == "east":
			bp.gable_window = {west = bool(bp.gable_window.get("west", true)), east = false, lo = int(bp.gable_window.get("lo", 16)), width = int(bp.gable_window.get("width", 10))}
		if storeys > 1.0:
			var up_h: int = int(opts.get("upper_h", 40))
			var js: int = int(opts.get("jetty_s", 0))
			var jn: int = int(opts.get("jetty_n", 0))
			var ufac: Dictionary = opts.get("upper_facade", _default_upper_facade(bays_x, bays_z, bp.chimney.get("side", &"")))
			bp.upper = {h = up_h, jetty_s = js, jetty_n = jn, facade = ufac}
		bp.materials = bp.materials.duplicate()
		for k: StringName in bp.materials:
			if mats.has(k) and pal.groups.has(mats[k]):
				bp.materials[k] = mats[k]
		if opts.has("materials_override"):
			for k: StringName in opts.materials_override:
				var g: StringName = opts.materials_override[k]
				if pal.groups.has(g):
					bp.materials[k] = g
		return bp

	static func _default_upper_facade(bx: int, bz: int, chim_side := &"") -> Dictionary:
		var s: Array = []
		var n: Array = []
		for i in bx:
			if i == 0:
				s.append("brace_l")
				n.append("brace_l")
			elif i == bx - 1:
				s.append("brace_r")
				n.append("brace_r")
			else:
				s.append("window" if (i % 2 == 1) else "plain")
				n.append("window" if (i == bx / 2) else "plain")
		var w: Array = []
		var e: Array = []
		for i in bz:
			var end_tok := "brace_l" if i == 0 else ("brace_r" if i == bz - 1 else "plain")
			w.append(end_tok if (chim_side == &"west" or i != bz / 2) else "window")
			e.append(end_tok if (chim_side == &"east" or i != bz / 2) else "window")
		return {south = s, north = n, west = w, east = e}

	func build_cottage_shell(bp: BuildingPlan, local_origin: Vector3i, wall_mode_ovr := &"", stilt_found := false) -> M4StructureBuilder._M4CottageShell:
		var cb := M4StructureBuilder._M4CottageShell.new(vol, pal, bp, wp(local_origin.x, local_origin.y, local_origin.z))
		cb.auto_interior = false
		cb.wall_infill_mode = wall_mode_ovr if wall_mode_ovr != &"" else prof.wall_mode
		cb.stilt_foundation = stilt_found
		cb.window_slit_mode = str(prof.window_style) == "slit"
		cb.build()
		if cb.anchors.has(&"lamp") and cb.anchors[&"lamp"] is Vector3i:
			add_light(Vector3(cb.anchors[&"lamp"]), &"COLD" if prof.is_underground else &"LAMP", 1.1, 4.5)
		return cb

	func finalize() -> Dictionary:
		for lp: Variant in host.anchors.get(&"lamps", []):
			if lp is Vector3:
				add_light(lp, &"COLD" if prof.is_underground else &"LAMP", 1.1, 5.0)
		for cp: Variant in host.anchors.get(&"candles", []):
			if cp is Vector3:
				add_light(cp, &"LAMP", 0.55, 3.0)
		var fp := Rect2i(origin.x, origin.z, lot.x, lot.z)
		var bnd := AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z))
		var res := {
			type = plan.type,
			group = plan.group,
			role = plan.role,
			dark = bool(plan.get("dark", false)),
			tall = bool(plan.get("tall", false)),
			gore_level = plan.get("gore_level", &"low"),
			biome = plan.biome,
			culture = prof.culture,
			variant = plan.variant,
			seed = int(plan.seed),
			wealth = plan.wealth,
			condition = int(plan.condition),
			door_world_pos = door_world_pos,
			door_facing = door_facing,
			floors = floors,
			stair_links = stair_links,
			room_slots = room_slots,
			dark_anchors = dark_anchors,
			footprint = fp,
			bounds = bnd,
			lot_origin = origin,
			lot_size = lot,
			anchors = anchors,
			ops_placed = ops_placed,
			lights = lights,
			palette = pal,
			cutaway_y = cutaway_y,
		}
		res["hash"] = M7StructureBuilder._compute_world_hash(vol, origin, lot, res)
		return res


# ===================================================================== shared architectural primitives

## Builds a 17-vox open-balustrade straight stair running along +X or -X inside any CottageBuilder or stone shell!
static func build_boxed_stair(st: BuildState, x0: int, x1: int, z0: int, z1: int, rz0: int, rz1: int,
		g_y: int, u_y: int, foot_x: int, z_lo: int, dir_x: int,
		from_floor := &"ground", to_floor := &"upper", going := STAIR_GOING) -> Dictionary:
	if is_instance_valid(st.host.pieces):
		st.host.pieces.foot(Vector3i(foot_x - dir_x * 8, g_y, z_lo + 8))
	var rise_total := u_y - g_y
	var n_risers := ceili(float(rise_total) / float(STAIR_RISER))
	var riser := float(rise_total) / float(n_risers)
	var m_treads := n_risers - 1
	var eff_z_lo := z0 + 1 if z_lo == z0 + 2 else z_lo
	var W := STAIR_WIDTH + (z_lo - eff_z_lo)
	z_lo = eff_z_lo
	var z_hi := z_lo + W - 1
	var run := m_treads * going
	var end_x := foot_x + dir_x * (run - 1)
	var x_lo := mini(foot_x, end_x)
	var x_hi := maxi(foot_x, end_x)
	var timber_g: StringName = st.mats.timber
	var plank_g: StringName = st.mats.plank

	var cut_x0 := maxi(mini(x_lo, foot_x - dir_x * 4), x0 + 1)
	var cut_x1 := mini(maxi(x_hi, foot_x - dir_x * 4), x1 - 1)
	for y in range(u_y - 2, u_y + 34):
		for z in range(z_lo, z_hi + 1):
			for x in range(cut_x0, cut_x1 + 1):
				st.put_w(Vector3i(x, y, z), 0)

	var path: Array = []
	for k in range(0, m_treads):
		var ty := g_y + roundi(float(k + 1) * riser)
		for g in range(0, going):
			var tx := foot_x + dir_x * (k * going + g)
			if g == going / 2:
				path.append(Vector3i(tx, ty, z_lo + W / 2))
			for z in range(z_lo, z_hi + 1):
				for y in range(g_y, ty):
					var is_top := y == ty - 1
					var is_side := z == z_lo or z == z_hi
					var grp := plank_g if is_top else timber_g
					var p := Vector3i(tx, y, z)
					st.put_w(p, st.pal.pick(grp, p.x, p.y, p.z) if is_top else st.pal.groups[grp][0 if is_side else 1])

	for side_z: int in [z_lo - 1, z_hi + 1]:
		if side_z <= z0 or side_z >= z1:
			continue
		var prev_rail_y := -1
		var prev_mid_y := -1
		for x in range(x_lo, x_hi + 1):
			var dist_f := absi(x - foot_x)
			if dist_f <= 1:
				continue
			var k_step := clampi(dist_f / going, 0, m_treads - 1)
			var tread_y := g_y + roundi(float(k_step + 1) * riser)
			var rail_y := mini(u_y - 1, tread_y + 9)
			var mid_y := mini(u_y - 2, tread_y + 4)
			var is_post := dist_f == 2 or posmod(dist_f, going) == 0 or x == x_hi or x == x_lo
			for y in range(g_y, tread_y):
				var trim := y == tread_y - 1 or y == g_y
				st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0 if trim else 1])
			if is_post:
				for y in range(tread_y, rail_y + 1):
					st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
			else:
				st.put_w(Vector3i(x, rail_y, side_z), st.pal.groups[timber_g][0])
				st.put_w(Vector3i(x, mid_y, side_z), st.pal.groups[plank_g][1])
				if prev_rail_y >= 0 and prev_rail_y != rail_y:
					for y in range(mini(prev_rail_y, rail_y), maxi(prev_rail_y, rail_y) + 1):
						st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
				if prev_mid_y >= 0 and prev_mid_y != mid_y:
					for y in range(mini(prev_mid_y, mid_y), maxi(prev_mid_y, mid_y) + 1):
						st.put_w(Vector3i(x, y, side_z), st.pal.groups[plank_g][1])
			prev_rail_y = rail_y
			prev_mid_y = mid_y

	var arr_x := foot_x + dir_x * run
	for side_z: int in [z_lo - 1, z_hi + 1]:
		if side_z <= rz0 or side_z >= rz1:
			continue
		for x in range(cut_x0, cut_x1 + 1):
			var post := x == cut_x0 or x == cut_x1 or posmod(x - cut_x0, 8) == 0
			if post:
				for y in range(u_y, u_y + 14):
					st.put_w(Vector3i(x, y, side_z), st.pal.groups[timber_g][0])
			else:
				st.put_w(Vector3i(x, u_y + 7, side_z), st.pal.groups[plank_g][1])
				st.put_w(Vector3i(x, u_y + 13, side_z), st.pal.groups[timber_g][0])
	var back_rail_x := cut_x0 - 1 if dir_x > 0 else cut_x1 + 1
	if back_rail_x > x0 and back_rail_x < x1:
		for z in range(z_lo - 1, z_hi + 2):
			if z <= rz0 or z >= rz1:
				continue
			var post := z == z_lo - 1 or z == z_hi + 1 or posmod(z - z_lo, 8) == 0
			if post:
				for y in range(u_y, u_y + 14):
					st.put_w(Vector3i(back_rail_x, y, z), st.pal.groups[timber_g][0])
			else:
				st.put_w(Vector3i(back_rail_x, u_y + 7, z), st.pal.groups[plank_g][1])
				st.put_w(Vector3i(back_rail_x, u_y + 13, z), st.pal.groups[timber_g][0])

	var foot_pos := Vector3i(foot_x - dir_x * 5, g_y, z_lo + W / 2)
	var top_pos := Vector3i(arr_x + dir_x * 4, u_y, z_lo + W / 2)
	var link := {
		from_floor = from_floor,
		to_floor = to_floor,
		foot = foot_pos,
		top = top_pos,
		width = W,
		riser = riser,
		going = going,
		steps = n_risers,
		dir = Vector3i(dir_x, 0, 0),
		well = Rect2i(cut_x0, z_lo, cut_x1 - cut_x0 + 1, W),
		path = path,
	}
	st.stair_links.append(link)
	return link


static func build_cottage_stair(st: BuildState, cb: CottageBuilder, foot_x: int, z_lo: int, dir_x: int,
		from_floor := &"ground", to_floor := &"upper", going := STAIR_GOING) -> Dictionary:
	return build_boxed_stair(st, cb.x0, cb.x1, cb.z0, cb.z1, cb.rz0, cb.rz1,
			cb.y0 + 7, cb._y_up, foot_x, z_lo, dir_x, from_floor, to_floor, going)


## Grounded 17-vox wide exterior/causeway stair running along -Z or +Z (e.g. motte mound or raised scaffold!).
static func build_stair_z(st: BuildState, x_lo: int, W: int, foot_z: int, g_y: int, u_y: int, dir_z: int,
		from_floor := &"ground", to_floor := &"upper", going := STAIR_GOING) -> Dictionary:
	var rise_total := u_y - g_y
	var n_risers := ceili(float(rise_total) / float(STAIR_RISER))
	var riser := float(rise_total) / float(n_risers)
	var m_treads := n_risers - 1
	var x_hi := x_lo + W - 1
	var run := m_treads * going
	var end_z := foot_z + dir_z * (run - 1)
	var z_lo := mini(foot_z, end_z)
	var z_hi := maxi(foot_z, end_z)
	var timber_g: StringName = st.mats.timber
	var plank_g: StringName = st.mats.plank
	var path: Array = []

	for k in range(0, m_treads):
		var ty := g_y + roundi(float(k + 1) * riser)
		for g in range(0, going):
			var tz := foot_z + dir_z * (k * going + g)
			if g == going / 2:
				path.append(Vector3i(x_lo + W / 2, ty, tz))
			for x in range(x_lo, x_hi + 1):
				for y in range(g_y, ty):
					var is_top := y == ty - 1
					var is_side := x == x_lo or x == x_hi
					var grp := plank_g if is_top else timber_g
					var p := Vector3i(x, y, tz)
					st.put_w(p, st.pal.pick(grp, p.x, p.y, p.z) if is_top else st.pal.groups[grp][0 if is_side else 1])
				for y in range(ty, ty + 38):
					st.put_w(Vector3i(x, y, tz), 0)

	for side_x: int in [x_lo - 1, x_hi + 1]:
		var prev_rail_y := -1
		var prev_mid_y := -1
		for z in range(z_lo, z_hi + 1):
			var dist_f := absi(z - foot_z)
			if dist_f <= 1:
				continue
			var k_step := clampi(dist_f / going, 0, m_treads - 1)
			var tread_y := g_y + roundi(float(k_step + 1) * riser)
			var rail_y := tread_y + 9
			var mid_y := tread_y + 4
			var is_post := dist_f == 2 or posmod(dist_f, going) == 0 or z == z_lo or z == z_hi
			for y in range(g_y, tread_y):
				st.put_w(Vector3i(side_x, y, z), st.pal.groups[timber_g][0 if y == tread_y - 1 else 1])
			if is_post:
				for y in range(tread_y, rail_y + 1):
					st.put_w(Vector3i(side_x, y, z), st.pal.groups[timber_g][0])
			else:
				st.put_w(Vector3i(side_x, rail_y, z), st.pal.groups[timber_g][0])
				st.put_w(Vector3i(side_x, mid_y, z), st.pal.groups[plank_g][1])
				if prev_rail_y >= 0 and prev_rail_y != rail_y:
					for y in range(mini(prev_rail_y, rail_y), maxi(prev_rail_y, rail_y) + 1):
						st.put_w(Vector3i(side_x, y, z), st.pal.groups[timber_g][0])
				if prev_mid_y >= 0 and prev_mid_y != mid_y:
					for y in range(mini(prev_mid_y, mid_y), maxi(prev_mid_y, mid_y) + 1):
						st.put_w(Vector3i(side_x, y, z), st.pal.groups[plank_g][1])
			prev_rail_y = rail_y
			prev_mid_y = mid_y

	var arr_z := foot_z + dir_z * run
	var foot_pos := Vector3i(x_lo + W / 2, g_y, foot_z - dir_z * 5)
	var top_pos := Vector3i(x_lo + W / 2, u_y, arr_z + dir_z * 5)
	var link := {
		from_floor = from_floor,
		to_floor = to_floor,
		foot = foot_pos,
		top = top_pos,
		width = W,
		riser = riser,
		going = going,
		steps = n_risers,
		dir = Vector3i(0, 0, dir_z),
		well = Rect2i(x_lo, z_lo, W, z_hi - z_lo + 1),
		path = path,
	}
	st.stair_links.append(link)
	return link


## Walkable stone/timber exterior entrance steps rising from ground `base_y` up to threshold `top_y` (rises <= 4, going 6!).
static func build_exterior_steps(st: BuildState, cx: int, base_y: int, top_y: int, z_threshold: int, half_w := 8, stone_g := &"") -> void:
	var rise := top_y - base_y
	if rise <= 0:
		return
	var steps := ceili(float(rise) / 4.0)
	var going := 6
	var sg: StringName = stone_g if stone_g != &"" else st.mats.stone
	for s in range(0, steps):
		var sy := base_y + roundi(float(steps - s) * float(rise) / float(steps)) - 1
		var z0 := z_threshold + 1 + s * going
		var z1 := z0 + going - 1
		for z in range(z0, z1 + 1):
			for x in range(cx - half_w, cx + half_w + 1):
				for y in range(base_y - 2, sy + 1):
					var p := Vector3i(x, y, z)
					st.put_w(p, st.stone_id(p, sg))
				for y in range(sy + 1, sy + 36):
					st.put_w(Vector3i(x, y, z), 0)


## Builds a dressed-stone / biome-masonry square bell tower or keep turret with arrow slits, belfry arches,
## bronze bell, and optional pitched spire + cross finial!
static func build_square_tower(st: BuildState, lx0: int, lx1: int, lz0: int, lz1: int, base_y: int, tower_h: int, opts: Dictionary = {}) -> void:
	var sg: StringName = opts.get("stone", st.mats.stone)
	var roof_g: StringName = opts.get("roof", st.mats.roof if str(st.mats.roof) != "drock" else &"slate")
	var has_belfry: bool = bool(opts.get("belfry", true))
	var has_spire: bool = bool(opts.get("spire", true))
	var has_crenels: bool = bool(opts.get("crenels", not has_spire))
	var thick: int = int(opts.get("thick", 3))
	var w := lx1 - lx0
	var d := lz1 - lz0
	var cx := (lx0 + lx1) / 2
	var cz := (lz0 + lz1) / 2
	var top_y := base_y + tower_h

	for y in range(base_y - 4, top_y + 1):
		var rel := y - base_y
		var is_plinth := rel <= 10
		var is_belfry := has_belfry and rel >= tower_h - 24 and rel <= tower_h - 6
		var is_cornice := rel == tower_h or rel == tower_h - 26
		for lz in range(lz0 - (1 if (is_plinth or is_cornice) else 0), lz1 + (1 if (is_plinth or is_cornice) else 0) + 1):
			for lx in range(lx0 - (1 if (is_plinth or is_cornice) else 0), lx1 + (1 if (is_plinth or is_cornice) else 0) + 1):
				var shell := lx < lx0 + thick or lx > lx1 - thick or lz < lz0 + thick or lz > lz1 - thick or rel <= 0
				if not shell:
					continue
				if rel > 18 and rel < tower_h - 30 and posmod(rel - 18, 22) < 9:
					if (absi(lx - cx) <= 1 and (lz <= lz0 + thick or lz >= lz1 - thick)) or (absi(lz - cz) <= 1 and (lx <= lx0 + thick or lx >= lx1 - thick)):
						if absi(lx - cx) == 0 or absi(lz - cz) == 0:
							st.put_g(lx, y, lz, &"dark", 0)
							continue
				if is_belfry:
					var arch_hw := mini(w, d) / 4
					var arch_h := (tower_h - 6) - rel
					var cut_x := absi(lx - cx) <= arch_hw and (arch_h >= 4 or absi(lx - cx) <= arch_hw - (4 - arch_h))
					var cut_z := absi(lz - cz) <= arch_hw and (arch_h >= 4 or absi(lz - cz) <= arch_hw - (4 - arch_h))
					if cut_x or cut_z:
						continue
				var p := st.wp(lx, y, lz)
				st.put_w(p, st.stone_id(p, sg))

	if has_belfry:
		var by := top_y - 25
		st.fill_stone_box(Vector3i(lx0 + 1, by, lz0 + 1), Vector3i(lx1 - 1, by + 1, lz1 - 1), sg)
		var yoke_y := top_y - 4
		st.fill_timber_box(Vector3i(lx0 + 1, yoke_y, cz - 1), Vector3i(lx1 - 1, yoke_y + 1, cz + 1), false)
		for y in range(yoke_y - 9, yoke_y):
			var br := 4 if y <= yoke_y - 7 else (3 if y <= yoke_y - 4 else 2)
			for dz in range(-br, br + 1):
				for dx in range(-br, br + 1):
					if absi(dx) + absi(dz) <= br + 1:
						st.put_g(cx + dx, y, cz + dz, &"brass", 1 if y <= yoke_y - 7 else 0)
		st.put_g(cx, yoke_y - 10, cz, &"iron", 0)
		st.add_light(Vector3(st.wp(cx, yoke_y - 5, cz)), &"LAMP", 0.9, 5.5)

	if has_crenels:
		st.fill_stone_box(Vector3i(lx0, top_y - 1, lz0), Vector3i(lx1, top_y, lz1), sg)
		for lx in range(lx0, lx1 + 1):
			for lz: int in [lz0, lz0 + 1, lz1 - 1, lz1]:
				var merlon := posmod(lx - lx0, 6) < 3 or lx <= lx0 + 2 or lx >= lx1 - 2
				for dy in range(1, 7 if merlon else 4):
					var p := st.wp(lx, top_y + dy, lz)
					st.put_w(p, st.stone_id(p, sg))
		for lz in range(lz0, lz1 + 1):
			for lx: int in [lx0, lx0 + 1, lx1 - 1, lx1]:
				var merlon := posmod(lz - lz0, 6) < 3 or lz <= lz0 + 2 or lz >= lz1 - 2
				for dy in range(1, 7 if merlon else 4):
					var p := st.wp(lx, top_y + dy, lz)
					st.put_w(p, st.stone_id(p, sg))

	if has_spire:
		var spire_h: int = int(opts.get("spire_h", 34))
		var rx0 := lx0 - 1
		var rx1 := lx1 + 1
		var rz0 := lz0 - 1
		var rz1 := lz1 + 1
		for dy in range(0, spire_h + 1):
			var t := float(dy) / float(spire_h)
			var hw := maxi(0, roundi(float(rx1 - rx0) * 0.5 * (1.0 - t)))
			var hd := maxi(0, roundi(float(rz1 - rz0) * 0.5 * (1.0 - t)))
			for lz in range(cz - hd, cz + hd + 1):
				for lx in range(cx - hw, cx + hw + 1):
					var edge := lx <= cx - hw + 1 or lx >= cx + hw - 1 or lz <= cz - hd + 1 or lz >= cz + hd - 1 or dy == 0 or hw <= 2
					if edge:
						st.put_g(lx, top_y + dy, lz, roof_g, 0 if dy % 3 != 0 else 1)
		var fy := top_y + spire_h + 1
		var fin_g: StringName = opts.get("finial_group", &"gold")
		for dy in range(0, 9):
			st.put_g(cx, fy + dy, cz, fin_g, 1)
		if bool(opts.get("cross_finial", true)):
			for dx in range(-3, 4):
				st.put_g(cx + dx, fy + 5, cz, fin_g, 1)


## Builds a walkable pillared ground-floor stone arcade loggia along south front (H1 >= 34 under every arch!).
static func build_stone_arcade(st: BuildState, lx0: int, lx1: int, lz0: int, lz1: int, base_y: int, arch_top_rel: int, n_bays: int, opts: Dictionary = {}) -> void:
	var sg: StringName = opts.get("stone", st.mats.stone)
	var cob_g: StringName = st.mats.cobble
	var bay_w := float(lx1 - lx0) / float(n_bays)
	for lz in range(lz0, lz1 + 1):
		for lx in range(lx0, lx1 + 1):
			for y in range(base_y - 3, base_y):
				st.put_g(lx, y, lz, cob_g if y == base_y - 1 else sg)
			for y in range(base_y, base_y + arch_top_rel - 2):
				st.put_w(st.wp(lx, y, lz), 0)
	for i in range(0, n_bays + 1):
		var px := lx0 + roundi(float(i) * bay_w)
		var px0 := clampi(px - 2, lx0, lx1 - 3)
		var px1 := clampi(px + 2, lx0 + 3, lx1)
		st.fill_stone_box(Vector3i(px0, base_y - 2, lz1 - 2), Vector3i(px1, base_y + arch_top_rel, lz1), sg)
		st.fill_stone_box(Vector3i(px0 - 1, base_y, lz1 - 3), Vector3i(px1 + 1, base_y + 2, lz1 + 1), sg)
		st.fill_stone_box(Vector3i(px0 - 1, base_y + arch_top_rel - 5, lz1 - 3), Vector3i(px1 + 1, base_y + arch_top_rel - 3, lz1 + 1), sg)
	var arch_clear := maxi(34, arch_top_rel - 7)
	for i in range(0, n_bays):
		var bx0 := lx0 + roundi(float(i) * bay_w) + 2
		var bx1 := lx0 + roundi(float(i + 1) * bay_w) - 2
		var bcx := float(bx0 + bx1) * 0.5
		var half_s := maxf(3.0, float(bx1 - bx0) * 0.5)
		for lx in range(bx0, bx1 + 1):
			var dx := absf(float(lx) - bcx) / half_s
			var arch_y := base_y + arch_clear + roundi((1.0 - sqrt(maxf(0.0, 1.0 - dx * dx))) * 4.0)
			for y in range(arch_y, base_y + arch_top_rel + 2):
				for lz in range(lz1 - 2, lz1 + 1):
					var p := st.wp(lx, y, lz)
					st.put_w(p, st.stone_id(p, sg))
	st.fill_stone_box(Vector3i(lx0, base_y + arch_top_rel, lz0), Vector3i(lx1, base_y + arch_top_rel + 2, lz1), sg)
	for lx in range(lx0, lx1 + 1):
		var post := posmod(lx - lx0, 8) < 2 or lx == lx0 or lx == lx1
		for dy in range(3, 11 if post else 9):
			if post or dy == 8 or posmod(lx, 3) == 0:
				var p := st.wp(lx, base_y + arch_top_rel + dy, lz1)
				st.put_w(p, st.stone_id(p, sg))
	for lz in range(lz0, lz1 + 1):
		for lx: int in [lx0, lx1]:
			var post := posmod(lz - lz0, 6) < 2 or lz == lz0 or lz == lz1
			for dy in range(3, 11 if post else 9):
				if post or dy == 8 or posmod(lz, 3) == 0:
					var p := st.wp(lx, base_y + arch_top_rel + dy, lz)
					st.put_w(p, st.stone_id(p, sg))


## Solid wooden counter/workbench (w along X, d along Z, top at y = top_h - 1).
static func counter(st: BuildState, world_o: Vector3i, w: int, d: int, top_h := 12) -> void:
	st.host.open(&"counter")
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	for y in range(0, top_h):
		for dz in range(0, d):
			for dx in range(0, w):
				var top := y >= top_h - 2
				var wall := dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1 or y == 0
				if top or wall:
					var grp := pg if (y == top_h - 1 and not (dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1)) else tg
					var p := world_o + Vector3i(dx, y, dz)
					st.put_w(p, st.pal.pick(grp, p.x, p.y, p.z))
	st.host.close()


## Grounded solid oak trestle banquet / hall table with optional bench alongside.
static func trestle_table(st: BuildState, world_o: Vector3i, w: int, d: int, with_benches := true) -> void:
	st.host.open(&"trestle_table")
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	for sx: int in [2, w - 4]:
		for y in range(0, 11):
			for dz in range(1, d - 1):
				st.put_wg(world_o + Vector3i(sx, y, dz), tg, 0)
				st.put_wg(world_o + Vector3i(sx + 1, y, dz), tg, 1)
	for x in range(2, w - 2):
		st.put_wg(world_o + Vector3i(x, 3, d / 2), tg, 0)
	for dz in range(0, d):
		for dx in range(0, w):
			st.put_wg(world_o + Vector3i(dx, 11, dz), pg, 0 if dz % 3 == 0 else 1)
	if with_benches:
		for bz: int in [-4, d + 1]:
			for sx: int in [3, w - 5]:
				for y in range(0, 6):
					st.put_wg(world_o + Vector3i(sx, y, bz), tg, 0)
					st.put_wg(world_o + Vector3i(sx, y, bz + 2), tg, 0)
			for dz in range(0, 3):
				for dx in range(2, w - 2):
					st.put_wg(world_o + Vector3i(dx, 6, bz + dz), pg, 1)
	st.host.close()


## Solid grounded wooden chapel/courthouse/assembly pew (w along X, faces -Z or +Z).
static func pew(st: BuildState, world_o: Vector3i, w: int, back_z := 5) -> void:
	st.host.open(&"pew")
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	for sx: int in [0, w - 2]:
		for y in range(0, 14):
			for dz in range(0, 6):
				if y <= 7 or dz == back_z:
					st.put_wg(world_o + Vector3i(sx, y, dz), tg, 0)
					st.put_wg(world_o + Vector3i(sx + 1, y, dz), tg, 1)
	for dx in range(1, w - 1):
		for dz in range(1, 5):
			st.put_wg(world_o + Vector3i(dx, 6, dz), pg, 0)
		for y in range(7, 13):
			st.put_wg(world_o + Vector3i(dx, y, back_z), pg, 1 if y < 12 else 0)
	st.host.close()


## Solid iron-bound guild/keep treasury strongbox chest (12x8x8).
static func strongbox(st: BuildState, world_o: Vector3i) -> void:
	st.host.open(&"strongbox")
	var tg: StringName = st.mats.timber
	for y in range(0, 8):
		for dz in range(0, 8):
			for dx in range(0, 12):
				var strap := dx == 0 or dx == 11 or dx == 4 or dx == 7 or y == 0 or y == 7
				var lock := dz == 7 and dx >= 5 and dx <= 6 and y >= 4 and y <= 6
				st.put_wg(world_o + Vector3i(dx, y, dz), &"gold" if lock else (&"iron" if strap else tg), 1 if lock else 0)
	st.host.close()


## Grounded wooden barracks bunk bed (w=14 along X, d=18 along Z, 2 tiers!).
static func bunk_bed(st: BuildState, world_o: Vector3i, seed_val: int) -> void:
	st.host.open(&"bunk_bed")
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	var qg: StringName = &"quilt"
	for sx: int in [0, 12]:
		for sz: int in [0, 16]:
			for y in range(0, 26):
				st.put_wg(world_o + Vector3i(sx, y, sz), tg, 0)
				st.put_wg(world_o + Vector3i(sx + 1, y, sz + 1), tg, 1)
	for by: int in [4, 16]:
		for dz in range(0, 18):
			for dx in range(0, 14):
				st.put_wg(world_o + Vector3i(dx, by, dz), pg, 1)
				if dx >= 1 and dx <= 12 and dz >= 1 and dz <= 16:
					var pillow := dz <= 4
					st.put_wg(world_o + Vector3i(dx, by + 1, dz), &"linen" if pillow else qg, 0 if pillow else posmod(seed_val + by, 2))
					if not pillow and dz >= 6:
						st.put_wg(world_o + Vector3i(dx, by + 2, dz), qg, posmod(seed_val + by + 1, 2))
	st.host.close()


## Solid 6-connected grounded tall wooden wall shelf unit stocked with books/jars.
static func stocked_shelf(st: BuildState, world_o: Vector3i, a: Vector3i, d: Vector3i, w: int, h: int, seed_val: int, items: Array) -> void:
	st.host.open(&"stocked_shelf")
	var tg: StringName = st.mats.timber
	var pg: StringName = st.mats.plank
	var dep := 6
	for y in range(0, h):
		for j in range(0, dep):
			for i in range(0, w):
				var side := i == 0 or i == w - 1
				var back := j == dep - 1
				var shelf := y == 1 or y == 10 or y == 19 or y == h - 1
				if side or back or shelf:
					var p := world_o + a * i + d * j + Vector3i(0, y, 0)
					st.put_w(p, st.pal.groups[tg if side else pg][0 if (side or back) else 1])
	for tier_idx in 3:
		var sy: int = [2, 11, 20][tier_idx]
		if sy + 6 >= h:
			continue
		var cur := 2
		var k := 0
		while cur < w - 6:
			var kind: StringName = items[(seed_val + tier_idx * 3 + k) % items.size()]
			var iw: int
			if kind == &"bottle":
				iw = st.kit.bottle(world_o + a * cur + d * 1 + Vector3i(0, sy, 0), a, d, 4, (seed_val + k) % 2)
			else:
				iw = st.kit.item(kind, world_o + a * cur + d * 1 + Vector3i(0, sy, 0), a, d, seed_val + tier_idx * 17 + k)
			cur += maxi(iw + 1, 4)
			k += 1
	st.host.close()


static func open_ledger(st: BuildState, p: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for j in 6:
		for i in 9:
			st.kit.vox(p, a, d, i, j, 0, &"book", 0)
			if i != 4:
				st.kit.vox(p, a, d, i, j, 1, &"linen", 0 if posmod(j, 2) == 0 or i == 0 or i == 8 else 1)
	st.kit.vox(p, a, d, 10, 3, 0, &"dark", 0)
	st.kit.vox(p, a, d, 10, 3, 1, &"dark", 0)
	st.kit.vox(p, a, d, 10, 3, 2, &"linen", 0)


static func scales6(st: BuildState, p: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for j in range(1, 4):
		for i in range(2, 5):
			st.kit.vox(p, a, d, i, j, 0, &"brass", 0)
	for k in range(1, 8):
		st.kit.vox(p, a, d, 3, 2, k, &"brass", 1)
	for i in range(0, 7):
		st.kit.vox(p, a, d, i, 2, 7, &"brass", 1)
	for e: int in [0, 6]:
		for k in range(3, 7):
			st.kit.vox(p, a, d, e, 2, k, &"iron", 0)
		for j in range(1, 4):
			for i in range(e - 1, e + 2):
				st.kit.vox(p, a, d, i, j, 3, &"brass", 1)
		st.kit.vox(p, a, d, e, 2, 4, &"gold", 1)


## Oriented wall-mounted heraldic shield (flat against interior wall, bridged solidly to wall with ZERO exterior penetration!).
static func wall_shield(st: BuildState, center: Vector3i, inward: Vector3i, seed_val: int) -> void:
	var along := Vector3i(inward.z, 0, -inward.x)
	for dy in range(-5, 6):
		for du in range(-5, 6):
			var r := Vector2(du, dy).length()
			if r > 5.2:
				continue
			var g := &"iron" if r > 4.2 else (&"brass" if r < 1.5 else &"rug")
			var s := 1 if g == &"rug" else (1 if g == &"brass" else 0)
			if g == &"rug":
				s = 0 if (du > 0) == (seed_val % 2 == 0) else 1
				if absi(du) < 1 or absi(dy) < 1:
					s = 2
			var face := center + along * du + Vector3i(0, dy, 0)
			st.put_w(face, st.pal.groups[g][clampi(s, 0, (st.pal.groups[g] as Array).size() - 1)])
			st.put_w(face - inward, st.pal.groups[st.mats.timber][1])


## Matte non-swaying hanging wall banner / tapestry mounted flush against a wall (STYLE_RULES §3.4!).
static func wall_banner(st: BuildState, top_center: Vector3i, inward: Vector3i, half_w := 3, length := 14, col_idx := 0) -> void:
	var along := Vector3i(inward.z, 0, -inward.x)
	var rg: Array = st.pal.groups[&"rug"]
	for du in range(-half_w - 1, half_w + 2):
		var p := top_center + along * du
		st.put_w(p, st.pal.groups[st.mats.timber][0])
		st.put_w(p - inward, st.pal.groups[st.mats.timber][0])
	for dy in range(1, length + 1):
		var trim := dy == length
		for du in range(-half_w, half_w + 1):
			if trim and absi(du) == half_w:
				continue
			var edge := absi(du) == half_w or dy == 1 or dy == length - 1
			var idx := 2 if edge else (col_idx % rg.size())
			st.put_w(top_center + along * du - Vector3i(0, dy, 0), rg[idx % rg.size()])


static func rug(st: BuildState, x0: int, y_floor: int, z0: int, w: int, d: int, primary := 0, border := 2) -> void:
	st.host.open(&"rug")
	var rg: Array = st.pal.groups[&"rug"]
	for dz in range(0, d):
		for dx in range(0, w):
			var edge := dx == 0 or dx == w - 1 or dz == 0 or dz == d - 1
			var pat := posmod(dx + dz, 4) == 0 and dx > 1 and dx < w - 2 and dz > 1 and dz < d - 2
			var idx := border if edge else (1 if pat else primary)
			st.put_w(Vector3i(x0 + dx, y_floor - 1, z0 + dz), rg[idx % rg.size()])
	st.host.close()


## Compact H4-compliant hanging lantern attached to ceiling `ceiling_p` (bottom = ceiling_p.y - drop - 4 >= floor + 32!).
static func hanging_lantern(st: BuildState, ceiling_p: Vector3i, drop := 1, cold := false) -> void:
	while drop >= 0 and int(st.plan.get("rooms", 0)) >= 1 and RoomFit.low(st.vol, ceiling_p - Vector3i(0, drop + 5, 0)):
		drop -= 1
	st.host.open(&"lantern")
	var lamp_g: StringName = &"coldlamp" if (cold or st.prof.is_underground) else st.mats.lamp
	for k in range(0, drop + 1):
		st.put_w(ceiling_p - Vector3i(0, k, 0), st.pal.groups[&"iron"][0])
	var y0 := ceiling_p.y - drop - 4
	for y in range(y0, y0 + 4):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cap := y == y0 or y == y0 + 3
				var corner := absi(dx) == 1 and absi(dz) == 1
				if cap or corner:
					st.put_w(Vector3i(ceiling_p.x + dx, y, ceiling_p.z + dz), st.pal.groups[&"iron"][1 if cap else 0])
				elif dx == 0 and dz == 0:
					st.put_w(Vector3i(ceiling_p.x, y, ceiling_p.z), st.pal.groups[lamp_g][0])
	st.host.close()
	st.add_light(Vector3(ceiling_p.x + 0.5, y0 + 2.0, ceiling_p.z + 0.5), &"COLD" if (cold or st.prof.is_underground) else &"LAMP", 1.2, 5.8)


static func hanging_lantern_beam(st: BuildState, cb: CottageBuilder, x: int, z: int, y_beam: int, drop := 1, use_upper := true) -> void:
	var za := cb.rz0 if use_upper else cb.z0
	var zb := cb.rz1 if use_upper else cb.z1
	var tg: StringName = st.mats.timber
	for zz in range(za, zb + 1):
		for dy in 2:
			st.put_w(Vector3i(x, y_beam + dy, zz), st.pal.groups[tg][0])
			st.put_w(Vector3i(x + 1, y_beam + dy, zz), st.pal.groups[tg][1])
	hanging_lantern(st, Vector3i(x, y_beam - 1, z), drop)


static func interior_hearth(st: BuildState, wx: int, g_y: int, wz: int, facing: Vector3i, top_h := 34, half_w := 6) -> void:
	st.host.open(&"interior_hearth")
	var sg: StringName = st.mats.hearth_stone
	var tg: StringName = st.mats.timber
	var r := Vector3i(facing.z, 0, -facing.x)
	var lp := func(lx: int, ly: int, lz: int) -> Vector3i:
		st.host.close()
		return Vector3i(wx, g_y, wz) + r * lx + Vector3i(0, ly, 0) + facing * lz
	for y in range(-1, top_h):
		for lz in range(0, 6):
			for lx in range(-half_w, half_w + 1):
				var back := lz <= 1
				var cheek := absi(lx) >= half_w - 2 and lz <= 5
				var hood := y >= 17 and lz <= maxi(1, 5 - (y - 17) / 3)
				if y == -1 or (y < 17 and (back or cheek)) or hood:
					var p: Vector3i = lp.call(lx, y, lz)
					var mantel := y >= 17 and y <= 18 and lz == 5
					st.put_w(p, st.pal.groups[tg][0] if mantel else st.stone_id(p, sg))
				elif y >= 0 and y < 17:
					st.put_w(lp.call(lx, y, lz), 0)
	for lx in range(-half_w + 3, half_w - 2):
		for lz in range(2, 5):
			var p: Vector3i = lp.call(lx, 0, lz)
			var h := VoxelVolume.hash3(p.x, p.y, p.z)
			st.put_w(p, st.pal.groups[&"wood"][0] if lz == 3 else st.pal.groups[&"char"][0])
			if absi(lx) <= half_w - 3 and lz == 3 and h > 0.3:
				st.put_w(lp.call(lx, 1, lz), st.pal.groups[&"ember"][0 if h > 0.6 else 1])
	st.add_light(Vector3(lp.call(0, 6, 4)), &"FIRE", 1.7, 6.5)
	st.host.close()


static func street_lantern_post(st: BuildState, lx: int, ly: int, lz: int, arm_dir := Vector3i(1, 0, 0), cold := false) -> void:
	var tg: StringName = st.mats.timber
	var lamp_g: StringName = &"coldlamp" if (cold or st.prof.is_underground) else st.mats.lamp
	var stone_g: StringName = st.mats.stone
	for y in range(-2, 3):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				st.put_g(lx + dx, ly + y, lz + dz, stone_g)
	for y in range(2, 39):
		st.put_g(lx, ly + y, lz, tg, 0)
		st.put_g(lx + 1, ly + y, lz, tg, 1)
	for k in range(0, 6):
		st.put_g(lx + arm_dir.x * k, ly + 38, lz + arm_dir.z * k, &"iron", 0)
	st.put_g(lx + arm_dir.x * 2, ly + 37, lz + arm_dir.z * 2, &"iron", 0)
	var cx := lx + arm_dir.x * 5
	var cz := lz + arm_dir.z * 5
	for y in range(33, 38):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var cap := y == 33 or y == 37
				var corner := absi(dx) == 1 and absi(dz) == 1
				if cap or corner:
					st.put_g(cx + dx, ly + y, cz + dz, &"iron", 1 if cap else 0)
				elif dx == 0 and dz == 0:
					st.put_g(cx, ly + y, cz, lamp_g, 0)
	st.add_light(Vector3(st.wp(cx, ly + 35, cz)), &"COLD" if (cold or st.prof.is_underground) else &"LAMP", 1.25, 6.0)


## Striped timber & cloth shop awning attached solidly to south wall (`bottom_y >= floor + 33` for H4 clearance!).
static func shop_awning(st: BuildState, x0: int, x1: int, wall_z: int, top_y: int, proj := 7, col_a := &"rpaint", col_b := &"linen") -> void:
	var tg: StringName = st.mats.timber
	var prev_y := top_y
	for dz in range(0, proj + 1):
		var y := top_y - dz / 2
		for x in range(x0, x1 + 1):
			var stripe := posmod((x - x0) / 3, 2) == 0
			var cg: StringName = col_a if stripe else col_b
			st.put_wg(Vector3i(x, y, wall_z + dz), cg, 0)
			if y < prev_y:
				st.put_wg(Vector3i(x, prev_y, wall_z + dz), cg, 0)
			if dz == 0:
				st.put_wg(Vector3i(x, y - 1, wall_z + 1), tg, 0)
		if dz == proj:
			for x in range(x0, x1 + 1):
				if posmod(x, 2) == 0:
					st.put_wg(Vector3i(x, y - 1, wall_z + dz), col_a if posmod((x - x0) / 3, 2) == 0 else col_b, 0)
		prev_y = y
	for sx: int in [x0, x1]:
		for k in range(1, proj):
			st.put_wg(Vector3i(sx, top_y - k / 2 - 1, wall_z + k), tg, 0)
