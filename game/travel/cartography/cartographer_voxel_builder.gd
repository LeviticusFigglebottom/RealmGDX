class_name CartographerVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Cartography & Exploration Dioramas natively inside
## `game/travel/cartography/` for REALM: Living World (`RealmGDX`).
##
## Exact 2 surveyor & cartographer voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `surveyors_watch_cairn`      — Stepped hilltop dressed-stone cairn monument with inset 8-point
##                                     compass rose stone slab, splayed oak-and-brass surveyor's
##                                     theodolite tripod with azure-lens sighting telescope, hooded
##                                     warm beacon brazier, fluttering crimson-and-gold signal pennon
##                                     & range-pole overlooking alpine/upland crags.
##   2. `cartographers_drafting_desk`— Cutaway guild cartographer's studio corner with herringbone oak
##                                     floor, arched mullioned studio window, hanging realm tapestry,
##                                     slanted oak master map-table unrolled with a miniature colored
##                                     illuminated realm chart, brass dividers, obsidian inkwell &
##                                     goose-quill feather, articulated glowing brass desk lamp,
##                                     scroll pigeonhole hutch with brass armillary sphere & stool.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (`<= 175`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"surveyors_watch_cairn",
	&"cartographers_drafting_desk",
]

const LOT_SIZES := {
	&"surveyors_watch_cairn":       Vector3i(116, 88, 104),
	&"cartographers_drafting_desk": Vector3i(116, 72, 100),
}

const DEFAULT_BIOME := {
	&"surveyors_watch_cairn":       &"pine_upland",
	&"cartographers_drafting_desk": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"carto_pennon_crimson",
	&"carto_pennon_gold",
	&"carto_rug_crimson",
	&"carto_rug_gold",
	&"carto_ribbon_azure",
	&"carto_ribbon_crimson",
	&"carto_tapestry_blue",
	&"carto_tapestry_green",
]

## Lean biome shade caps keeping the merged cartography palette strictly <= 175 / 255.
const _SHADE_CAPS := {
	&"grass": 3, &"path": 2, &"dirt": 3, &"sand": 2, &"soil": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 4, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2, &"pinebark": 2,
	&"iron": 3, &"dark": 1, &"plast": 2, &"whitewash": 2, &"slate": 2,
	&"moss": 3, &"deepmoss": 3, &"oakleaf": 3, &"pine": 3, &"bush": 2,
	&"tuft": 1, &"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
	&"lamp": 1, &"ember": 2,
}

## Curated cartographic metals, parchment, illuminated miniature map pigments, compass stone,
## book leather, optical lens, warm brass lamp glow, and matte non-swaying cloth groups.
const _CARTO_EXTRA_GROUPS := [
	# Matte non-swaying pennon, studio rug, ribbon & hanging tapestry cloths (STYLE_RULES §3.4!)
	[&"carto_pennon_crimson", ["#b42824", "#d63e34", "#7e1816"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"carto_pennon_gold",    ["#dca82e", "#f4ca58", "#a47818"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"carto_rug_crimson",    ["#8c2626", "#a83634", "#641818"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"carto_rug_gold",       ["#c69634", "#dfae4c", "#8e681c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"carto_ribbon_azure",   ["#245698", "#3872ba", "#183b6a"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"carto_ribbon_crimson", ["#9e2824", "#c23a32", "#6e1816"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"carto_tapestry_blue",  ["#284c78", "#3a6494", "#1b3658"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"carto_tapestry_green", ["#34643c", "#487e4e", "#224628"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Illuminated Parchment, Ivory Compass Stone, Map Pigments & Sealing Wax
	[&"carto_parchment",      ["#e6d6b0", "#f2e5c4", "#d2be92"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"carto_ivory",          ["#efe8d6", "#fcf8ec", "#d4cab4"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"map_sea",              ["#4e809e", "#6698b6", "#3a6680"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"map_forest",           ["#4c8444", "#629c56", "#386832"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"map_mountain",         ["#a88454", "#c29c68", "#88683e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"map_ink",              ["#34261c", "#4a382a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"sealing_wax",          ["#b62622", "#d63830", "#821816"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"leather_brown",        ["#6a3c20", "#824c2a", "#4e2a16"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"book_binding",         ["#6e2420", "#224634", "#2a3868", "#7a5222"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Precision Metals (Brass Theodolite, Gold Vernier, Steel, Obsidian Inkwell, Optical Glass)
	[&"brass",                ["#9a7428", "#c89b3e", "#e4bc62"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",                 ["#c89a24", "#eac044", "#fce27e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"obsidian",             ["#1a1c24", "#2c303c", "#101218"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"optical_lens",         ["#3ea6d8", "#74cef4", "#2476a4"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"upland_heather",       ["#7c5474", "#94688c", "#5e3e58"], 0.0, false, VoxelPalette.Surface.LEAF],
	# Warm Glowing Brass Desk Lamp, Signal Brazier & Daylight Studio Window Panes (NEVER cloth!)
	[&"carto_lamp",           ["#ffe696", "#ffc254"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"studio_window",        ["#d8e8f8", "#f6e8c8"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"surveyors_watch_cairn"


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


static func _safe_int(v: Variant, fallback: int) -> int:
	if v is int and not (v is bool):
		return v
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is bool:
		return 1 if v else 0
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	return fallback


## Builds a compact deterministic 8-bit `VoxelPalette` (strictly < 175 / 255 entries)
## combining M4BiomeData stone/timber/foliage ramps with curated cartography & matte cloth groups.
static func cartography_profile(biome_id: StringName = &"pine_upland", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("cartography_" + String(valid_b))
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		if not _SHADE_CAPS.has(gname):
			continue
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS[gname])
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		var is_cloth := gname in CLOTH_GROUPS
		for i in take:
			if dst_entries.size() >= 145:
				break
			var sid := int(ids[i])
			var entry: Array = (src_entries[sid] as Array).duplicate()
			if is_cloth:
				# Enforce STYLE_RULES §3.4 strictly on all inherited cloth groups!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _CARTO_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups exist across every biome
	var defaults := [
		[&"mortar",    ["#524d46"],                               0.0, false, VoxelPalette.Surface.STONE],
		[&"ashlar",    ["#9a9286", "#8a8276", "#7a7268", "#a69e90"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"dstone",    ["#4c4844", "#5c5750", "#3e3a36"],         0.0, false, VoxelPalette.Surface.STONE],
		[&"stone",     ["#78756e", "#68655e", "#88847c"],         0.0, false, VoxelPalette.Surface.STONE],
		[&"cobble",    ["#6e6a62", "#7e7a70", "#5e5a54"],         0.0, false, VoxelPalette.Surface.STONE],
		[&"slate",     ["#3c424c", "#4e5662"],                    0.0, false, VoxelPalette.Surface.STONE],
		[&"oak",       ["#684c32", "#563e28", "#463220"],         0.0, false, VoxelPalette.Surface.WOOD],
		[&"doak",      ["#3e2c1e", "#30221a", "#241a12"],         0.0, false, VoxelPalette.Surface.WOOD],
		[&"plank",     ["#865e3a", "#765232", "#946a44"],         0.0, false, VoxelPalette.Surface.WOOD],
		[&"iron",      ["#383a3e", "#4c4e54", "#26282c"],         0.0, false, VoxelPalette.Surface.METAL],
		[&"dark",      ["#242220"],                               0.0, false, VoxelPalette.Surface.STONE],
		[&"plast",     ["#dfd4be", "#cfc2aa"],                    0.0, false, VoxelPalette.Surface.STONE],
		[&"whitewash", ["#ece2cc", "#dcd0b8"],                    0.0, false, VoxelPalette.Surface.STONE],
		[&"grass",     ["#5c7c2c", "#66882f", "#4f6e26"],         0.0, false, VoxelPalette.Surface.GRASS],
		[&"moss",      ["#3c5a22", "#4a6a28", "#567a2e"],         0.0, false, VoxelPalette.Surface.GRASS],
		[&"deepmoss",  ["#264822", "#325c2c", "#1c381a"],         0.0, false, VoxelPalette.Surface.GRASS],
		[&"dirt",      ["#6b4a2b", "#5c3f24", "#7a5533"],         0.0, false, VoxelPalette.Surface.SOIL],
		[&"path",      ["#947e5c", "#826e4e"],                    0.0, false, VoxelPalette.Surface.SOIL],
		[&"bark",      ["#3e2d1e", "#4c3826"],                    0.0, false, VoxelPalette.Surface.WOOD],
		[&"pine",      ["#2a4a2c", "#365c36", "#1f3a22"],         0.0, false, VoxelPalette.Surface.LEAF],
		[&"canvas",    ["#d6cbab", "#c8bc9c"],                    0.0, false, VoxelPalette.Surface.CLOTH],
		[&"linen",     ["#eae0c8", "#d4c6a6"],                    0.0, false, VoxelPalette.Surface.CLOTH],
		[&"rope",      ["#a89264", "#8e7a52"],                    0.0, false, VoxelPalette.Surface.CLOTH],
		[&"rug",       ["#8e322c", "#a8443c"],                    0.0, false, VoxelPalette.Surface.CLOTH],
	]
	for drow: Array in defaults:
		var gn: StringName = drow[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, drow[1], float(drow[2]), bool(drow[3]), int(drow[4]))

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`) and palette < 255.
static func audit_cloth_palette(pal: VoxelPalette) -> Dictionary:
	var entries: Array = pal.get("_entries")
	var pal_count := maxi(0, entries.size() - 1)
	var cloth_ids := 0
	var sway_violations := 0
	var glow_violations := 0
	var surface_violations := 0
	var checked_groups: Array[StringName] = []
	for gn: StringName in CLOTH_GROUPS:
		if not pal.groups.has(gn):
			continue
		checked_groups.append(gn)
		for id_v in (pal.groups[gn] as Array):
			var id := int(id_v)
			cloth_ids += 1
			var e: Array = entries[id]
			if absf(float(e[1])) > 0.0001:
				sway_violations += 1
			if bool(e[2]):
				glow_violations += 1
			if int(e[3]) != VoxelPalette.Surface.CLOTH:
				surface_violations += 1
	return {
		"ok": sway_violations == 0 and glow_violations == 0 and surface_violations == 0 and pal_count < 255 and cloth_ids > 0,
		"palette_size": pal_count,
		"cloth_group_count": checked_groups.size(),
		"cloth_id_count": cloth_ids,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for both cartography voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"surveyors_watch_cairn"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 5101))), 5101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(116, 80, 100))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned cartography diorama into `world` anchored at `origin` (`origin.y` = walk base).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("assembly_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var aid := canonical_assembly_id(norm["assembly_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[aid]))
	var prof := cartography_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)
	var pal_audit := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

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
		var st := _CartoBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CartoBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _CartoBuildState) -> void:
	match aid:
		&"surveyors_watch_cairn":
			_build_surveyors_watch_cairn(st)
		&"cartographers_drafting_desk":
			_build_cartographers_drafting_desk(st)


# ==============================================================================
# 1. surveyors_watch_cairn (116 x 88 x 104)
#    Hilltop stone cairn + inset Compass Rose slab + Brass Surveyor's Theodolite
#    Tripod + Fluttering Crimson/Gold Signal Pennon + Warm Beacon Lantern
# ==============================================================================

static func _build_surveyors_watch_cairn(st: _CartoBuildState) -> void:
	st.fill_ground_pad(&"grass")

	var terr_cx := 58
	var terr_cz := 54
	var terr_y := 14

	# 1. Sculpted Rocky Hilltop Outcrop rising from grassy apron to flat stone overlook terrace (y = 0..14)
	for lz in range(4, 100):
		for lx in range(4, 112):
			var dx := float(lx - terr_cx) / 1.08
			var dz := float(lz - terr_cz)
			var dist := sqrt(dx * dx + dz * dz)
			var wobble := (VoxelVolume.hash3(lx / 4, 3, lz / 4) - 0.5) * 5.0
			var eff := dist + wobble
			var h := 0
			if eff <= 29.0:
				h = terr_y
			elif eff <= 46.0:
				var t := (46.0 - eff) / 17.0
				h = int(round(float(terr_y) * t * t))
			if h <= 0:
				continue
			for ly in range(0, h + 1):
				var p := st.wp(lx, ly, lz)
				if ly == h:
					if eff <= 28.0:
						# Dressed flagstone summit terrace with crisp mortar joints
						var seam := (posmod(lx, 7) == 0 or posmod(lz, 7) == 0)
						st.put_w(p, st.pal.groups[&"mortar"][0] if seam else st.pal.pick(&"cobble", p.x / 2, ly, p.z / 2))
					else:
						var rn := VoxelVolume.hash3(lx, ly, lz)
						if rn > 0.72:
							st.put_g(lx, ly, lz, &"upland_heather")
						elif rn > 0.34:
							st.put_g(lx, ly, lz, &"grass")
						else:
							st.put_g(lx, ly, lz, &"moss")
				elif ly >= h - 2 and eff > 27.5:
					st.put_g(lx, ly, lz, &"dirt")
				else:
					# Rugged outcrop bedrock using canonical Masonry.rubble!
					st.put_w(p, Masonry.rubble(st.pal, p.x, p.y, p.z, &"dstone"))

	# 2. Winding Stepped Flagstone Trail ascending the South-East hillside onto the terrace
	for step_i in range(0, 14):
		var sy := step_i
		var sz := 94 - step_i * 2
		var sx_mid := 66 + int(sin(float(step_i) * 0.35) * 4.0)
		for dz in range(0, 3):
			for dx in range(-5, 6):
				var tx := sx_mid + dx
				var tz := sz + dz
				# Solidly ground every step column down to y = 0 (zero floaters!)
				for fy in range(0, sy + 1):
					var p := st.wp(tx, fy, tz)
					if fy == sy:
						st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
					else:
						st.put_w(p, Masonry.rubble(st.pal, p.x, p.y, p.z, &"dstone"))
		# Low stone kerb boulders flanking the steps
		if step_i % 3 == 0:
			st.fill_box_g(Vector3i(sx_mid - 6, 0, sz), Vector3i(sx_mid - 5, sy + 2, sz + 1), &"dstone")
			st.fill_box_g(Vector3i(sx_mid + 5, 0, sz), Vector3i(sx_mid + 6, sy + 2, sz + 1), &"dstone")

	# 3. Low Dry-Stone Parapet curving along the North-West summit bluff edge
	for deg in range(190, 330, 3):
		var rad := deg_to_rad(float(deg))
		var bx := terr_cx + int(round(cos(rad) * 26.5))
		var bz := terr_cz + int(round(sin(rad) * 25.0))
		var ph := 4 + (1 if posmod(deg, 18) < 9 else 0)
		for dy in range(0, ph + 1):
			for oz in range(-1, 2):
				for ox in range(-1, 2):
					var p := st.wp(bx + ox, terr_y + dy, bz + oz)
					st.put_w(p, Masonry.rubble(st.pal, p.x, p.y, p.z, &"stone"))

	# 4. Inlaid Compass Rose Stone Plinth (front-center of terrace, centered at (61, 15, 65))
	var cr_x := 61
	var cr_z := 65
	var cr_y := terr_y + 1
	for dz in range(-11, 12):
		for dx in range(-11, 12):
			var d2 := dx * dx + dz * dz
			if d2 > 124:
				continue
			# Grounded stepped pedestal slab y = terr_y .. cr_y + 1
			st.put_g(cr_x + dx, cr_y, cr_z + dz, &"dstone")
			if d2 <= 104:
				var col_g: StringName = &"carto_ivory"
				if d2 >= 82:
					col_g = &"slate"  # outer dark compass bezel
				elif absi(dx) <= 1 and dz < 0 and dz >= -8:
					col_g = &"sealing_wax"  # vivid crimson North needle!
				elif (absi(dx) <= 1 and absi(dz) <= 8) or (absi(dz) <= 1 and absi(dx) <= 8):
					col_g = &"gold"  # gleaming cardinal gold points
				elif absi(absi(dx) - absi(dz)) <= 1 and absi(dx) <= 6:
					col_g = &"brass"  # diagonal ordinal points
				elif d2 <= 4:
					col_g = &"brass"
				st.put_g(cr_x + dx, cr_y + 1, cr_z + dz, col_g, 0)

	# 5. Central Stepped Dressed-Stone Watch Cairn Monument (centered at (43, 15, 45))
	var cn_x := 43
	var cn_z := 45
	# Tier A: Chamfered square ashlar plinth (y = 15..24, half-span 9)
	for ly in range(terr_y + 1, terr_y + 11):
		for dz in range(-9, 10):
			for dx in range(-9, 10):
				if absi(dx) + absi(dz) > 14:
					continue
				var p := st.wp(cn_x + dx, ly, cn_z + dz)
				st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
	# Decorative projecting plinth ledge & brass surveyor's benchmark tablet on South face!
	for dx in range(-5, 6):
		st.put_g(cn_x + dx, terr_y + 10, cn_z + 9, &"dstone")
	st.fill_box_g(Vector3i(cn_x - 3, terr_y + 5, cn_z + 9), Vector3i(cn_x + 3, terr_y + 8, cn_z + 10), &"brass", 1)
	st.fill_box_g(Vector3i(cn_x - 2, terr_y + 6, cn_z + 10), Vector3i(cn_x + 2, terr_y + 7, cn_z + 10), &"gold", 1)

	# Tier B: Tapered coursed cairn shaft (y = 25..40)
	for ly in range(terr_y + 11, terr_y + 27):
		var t_step := (ly - (terr_y + 11)) / 5
		var half := maxi(4, 7 - t_step)
		for dz in range(-half, half + 1):
			for dx in range(-half, half + 1):
				if absi(dx) + absi(dz) > half * 2 - 2:
					continue
				var p := st.wp(cn_x + dx, ly, cn_z + dz)
				var is_quoin := (absi(dx) >= half - 1 and absi(dz) >= half - 1)
				if is_quoin:
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
				else:
					st.put_w(p, Masonry.rubble(st.pal, p.x, p.y, p.z, &"stone"))
		# Moss accents tucked cleanly onto ledge steps
		if (ly - terr_y) in [11, 16]:
			st.put_g(cn_x - half, ly, cn_z + half - 1, &"moss")
			st.put_g(cn_x + half, ly, cn_z - half + 1, &"deepmoss")

	# Tier C: Carved Capstone Slab (y = 41..44) + Hooded Brass & Iron Signal Beacon Brazier (y = 45..55)
	for ly in range(terr_y + 27, terr_y + 30):
		var span := 6 if ly == terr_y + 28 else 5
		for dz in range(-span, span + 1):
			for dx in range(-span, span + 1):
				if absi(dx) + absi(dz) > span * 2 - 2:
					continue
				st.put_g(cn_x + dx, ly, cn_z + dz, &"ashlar")
	# Iron & brass signal brazier cradle + glowing amber fire core + pitched copper/iron weather hood!
	var br_y := terr_y + 30
	st.fill_box_g(Vector3i(cn_x - 3, br_y, cn_z - 3), Vector3i(cn_x + 3, br_y + 1, cn_z + 3), &"iron", 0)
	st.fill_box_g(Vector3i(cn_x - 2, br_y + 2, cn_z - 2), Vector3i(cn_x + 2, br_y + 5, cn_z + 2), &"carto_lamp", 0)
	st.fill_box_g(Vector3i(cn_x - 1, br_y + 6, cn_z - 1), Vector3i(cn_x + 1, br_y + 6, cn_z + 1), &"carto_lamp", 1)
	# 4 corner iron lantern stanchions connecting base solidly to weather hood!
	for sx: int in [-3, 3]:
		for sz: int in [-3, 3]:
			st.fill_box_g(Vector3i(cn_x + sx, br_y + 1, cn_z + sz), Vector3i(cn_x + sx, br_y + 7, cn_z + sz), &"iron", 1)
	# Beveled brass/iron pyramid lantern cap (y = br_y + 7 .. br_y + 10)
	st.fill_box_g(Vector3i(cn_x - 4, br_y + 7, cn_z - 4), Vector3i(cn_x + 4, br_y + 7, cn_z + 4), &"iron", 0)
	st.fill_box_g(Vector3i(cn_x - 3, br_y + 8, cn_z - 3), Vector3i(cn_x + 3, br_y + 8, cn_z + 3), &"brass", 0)
	st.fill_box_g(Vector3i(cn_x - 2, br_y + 9, cn_z - 2), Vector3i(cn_x + 2, br_y + 9, cn_z + 2), &"brass", 1)
	st.fill_box_g(Vector3i(cn_x - 1, br_y + 10, cn_z - 1), Vector3i(cn_x + 1, br_y + 10, cn_z + 1), &"gold", 1)
	st.put_g(cn_x, br_y + 11, cn_z, &"gold", 2)
	st.add_light(Vector3(st.wp(cn_x, br_y + 4, cn_z)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 2.2, 11.0)

	# 6. Tall Timber Signal Mast & Fluttering Crimson-and-Gold Swallowtail Pennon (matte Surface.CLOTH, sway=0!)
	var ms_x := cn_x - 9
	var ms_z := cn_z - 2
	# Solid stone mast socket hugging cairn base
	st.fill_box_g(Vector3i(ms_x - 2, terr_y + 1, ms_z - 2), Vector3i(ms_x + 2, terr_y + 8, ms_z + 2), &"ashlar")
	st.fill_box_g(Vector3i(ms_x - 1, terr_y + 9, ms_z - 1), Vector3i(ms_x + 1, terr_y + 10, ms_z + 1), &"iron", 0)
	# Timber mast rising to y = 78 (6-connected solid 2x2 pole with iron bands & gold finial!)
	st.fill_timber_box(Vector3i(ms_x, terr_y + 10, ms_z), Vector3i(ms_x + 1, 78, ms_z + 1), true, &"doak")
	for band_y: int in [30, 44, 58, 72]:
		st.fill_box_g(Vector3i(ms_x, band_y, ms_z), Vector3i(ms_x + 1, band_y, ms_z + 1), &"iron", 1)
	st.fill_box_g(Vector3i(ms_x, 79, ms_z), Vector3i(ms_x + 1, 80, ms_z + 1), &"gold", 1)
	st.put_g(ms_x, 81, ms_z, &"gold", 2)

	# Streaming Forked Swallowtail Pennon (length 28 vox along +X, gentle wind ripple in Z, 2-vox thick for strict 6-connectivity!)
	var prev_z := ms_z
	for dx in range(1, 29):
		var wave_z := ms_z + int(round(sin(float(dx) * 0.28) * 2.2))
		# Ensure strict 6-connection between dx-1 and dx even across wave bends!
		var z_lo := mini(prev_z, wave_z)
		var z_hi := maxi(prev_z, wave_z) + 1
		var half_h := maxi(2, 6 - dx / 6)
		var y_mid := 71 - dx / 10
		for ly in range(y_mid - half_h, y_mid + half_h + 1):
			# Forked swallowtail notch at trailing tip (dx >= 22)
			if dx >= 22 and absi(ly - y_mid) <= (dx - 21) / 2:
				continue
			var is_gold_trim := (ly == y_mid - half_h or ly == y_mid + half_h or (dx >= 5 and dx <= 10 and absi(ly - y_mid) <= 1))
			var cg: StringName = &"carto_pennon_gold" if is_gold_trim else &"carto_pennon_crimson"
			for fz in range(z_lo, z_hi + 1):
				st.put_g(ms_x + 1 + dx, ly, fz, cg, 0 if fz == wave_z else 1)
		prev_z = wave_z

	# 7. Brass Surveyor's Theodolite Tripod (planted right on the sunny SE terrace at (75, 15, 56))
	var th_x := 75
	var th_z := 56
	var th_base_y := terr_y + 1
	var th_head := Vector3i(th_x, terr_y + 21, th_z)
	var feet: Array[Vector3i] = [
		Vector3i(th_x - 8, th_base_y, th_z - 5),
		Vector3i(th_x + 8, th_base_y, th_z - 4),
		Vector3i(th_x + 0, th_base_y, th_z + 9),
	]
	for foot: Vector3i in feet:
		# Brass tripod foot shoe planted cleanly on stone terrace
		st.fill_box_g(foot + Vector3i(-1, 0, -1), foot + Vector3i(1, 1, 1), &"brass", 0)
		# Double-thick 6-connected splayed oak leg rising straight to central tripod crown!
		st.line6_g(foot + Vector3i(0, 1, 0), th_head, &"doak", 0)
		st.line6_g(foot + Vector3i(1, 1, 0), th_head + Vector3i(1, 0, 0), &"oak", 1)
		# Brass locking collar midway up each leg
		var mid := Vector3i((foot.x + th_head.x) / 2, (foot.y + th_head.y) / 2, (foot.z + th_head.z) / 2)
		st.fill_box_g(mid, mid + Vector3i(1, 1, 1), &"brass", 1)

	# Horizontal Brass Leveling & Azimuth Plate (7x7 octagonal brass vernier ring!)
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			if absi(dx) + absi(dz) > 5:
				continue
			var is_rim := absi(dx) == 3 or absi(dz) == 3
			st.put_g(th_head.x + dx, th_head.y, th_head.z + dz, &"gold" if is_rim else &"brass", 1)
			if absi(dx) <= 2 and absi(dz) <= 2:
				st.put_g(th_head.x + dx, th_head.y + 1, th_head.z + dz, &"brass", 0)
	# Twin U-frame trunnion standards + Brass Vertical Altitude Circle
	st.fill_box_g(th_head + Vector3i(-2, 2, -1), th_head + Vector3i(-2, 7, 1), &"brass", 1)
	st.fill_box_g(th_head + Vector3i(2, 2, -1), th_head + Vector3i(2, 7, 1), &"brass", 1)
	st.fill_box_g(th_head + Vector3i(-2, 5, 0), th_head + Vector3i(2, 6, 0), &"gold", 1)
	# Vertical graduated brass circle on East standard (strictly 6-connected via line6_g!)
	st.put_g(th_head.x + 3, th_head.y + 6, th_head.z, &"brass", 1)
	var prev_cp := Vector3i(th_head.x + 3, th_head.y + 6, th_head.z + 3)
	st.line6_g(Vector3i(th_head.x + 3, th_head.y + 6, th_head.z), prev_cp, &"gold", 1)
	for deg in range(20, 380, 20):
		var ar := deg_to_rad(float(deg))
		var cp := Vector3i(th_head.x + 3, th_head.y + 6 + int(round(sin(ar) * 3.0)), th_head.z + int(round(cos(ar) * 3.0)))
		st.line6_g(prev_cp, cp, &"gold", 1)
		prev_cp = cp
	# Polished Brass & Azure-Lens Optical Sighting Telescope aimed South-East (+Z/+X)!
	var scope_back := th_head + Vector3i(-2, 5, -6)
	var scope_front := th_head + Vector3i(3, 8, 8)
	st.line6_g(scope_back, scope_front, &"brass", 1)
	st.line6_g(scope_back + Vector3i(0, 1, 0), scope_front + Vector3i(0, 1, 0), &"gold", 1)
	st.line6_g(scope_back + Vector3i(1, 0, 0), scope_front + Vector3i(1, 0, 0), &"brass", 2)
	st.line6_g(scope_back + Vector3i(1, 1, 0), scope_front + Vector3i(1, 1, 0), &"brass", 0)
	# Flared brass objective lens hood + gleaming azure glass optical lens!
	st.fill_box_g(scope_front + Vector3i(-1, -1, 0), scope_front + Vector3i(2, 2, 1), &"gold", 1)
	st.fill_box_g(scope_front + Vector3i(0, 0, 1), scope_front + Vector3i(1, 1, 1), &"optical_lens", 0)
	# Brass eyepiece cup at rear
	st.fill_box_g(scope_back + Vector3i(0, 0, -1), scope_back + Vector3i(1, 1, -1), &"obsidian", 0)

	# 8. Surveyor's Field Supply Crate, Rolled Parchment Tubes, Range Pole & Warm Camp Lantern
	var cr2_x := 52
	var cr2_z := 54
	st.fill_timber_box(Vector3i(cr2_x, terr_y + 1, cr2_z), Vector3i(cr2_x + 7, terr_y + 6, cr2_z + 6), false, &"oak")
	st.fill_box_g(Vector3i(cr2_x, terr_y + 1, cr2_z), Vector3i(cr2_x + 7, terr_y + 1, cr2_z + 6), &"doak")
	st.fill_box_g(Vector3i(cr2_x, terr_y + 6, cr2_z), Vector3i(cr2_x + 7, terr_y + 6, cr2_z + 6), &"doak")
	# Unrolled parchment field chart & leather tube resting atop the crate!
	st.fill_box_g(Vector3i(cr2_x + 1, terr_y + 7, cr2_z + 1), Vector3i(cr2_x + 6, terr_y + 7, cr2_z + 5), &"carto_parchment", 1)
	st.put_g(cr2_x + 3, terr_y + 7, cr2_z + 3, &"map_sea", 0)
	st.put_g(cr2_x + 4, terr_y + 7, cr2_z + 3, &"map_forest", 0)
	st.put_g(cr2_x + 5, terr_y + 7, cr2_z + 2, &"sealing_wax", 0)
	st.fill_box_g(Vector3i(cr2_x + 8, terr_y + 1, cr2_z + 1), Vector3i(cr2_x + 10, terr_y + 5, cr2_z + 3), &"leather_brown", 0)
	st.fill_box_g(Vector3i(cr2_x + 9, terr_y + 6, cr2_z + 2), Vector3i(cr2_x + 9, terr_y + 9, cr2_z + 2), &"carto_parchment", 0)

	# Alternating Red & Ivory Surveyor's Sighting Range-Pole planted near trailhead!
	var rp_x := 82
	var rp_z := 66
	for ry in range(0, 26):
		var col_rp: StringName = &"sealing_wax" if ((ry / 4) % 2 == 0) else &"carto_ivory"
		st.put_g(rp_x, terr_y + 1 + ry, rp_z, col_rp, 0)
		st.put_g(rp_x + 1, terr_y + 1 + ry, rp_z, col_rp, 1)
	# Warm portable brass camp lantern beside compass rose stone
	var lan_x := 71
	var lan_z := 72
	st.fill_box_g(Vector3i(lan_x, terr_y + 1, lan_z), Vector3i(lan_x + 2, terr_y + 1, lan_z + 2), &"brass", 0)
	st.fill_box_g(Vector3i(lan_x, terr_y + 2, lan_z), Vector3i(lan_x + 2, terr_y + 4, lan_z + 2), &"carto_lamp", 0)
	st.fill_box_g(Vector3i(lan_x, terr_y + 5, lan_z), Vector3i(lan_x + 2, terr_y + 5, lan_z + 2), &"brass", 1)
	st.add_light(Vector3(st.wp(lan_x + 1, terr_y + 3, lan_z + 1)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 1.5, 6.5)

	# 9. Gnarled Upland Pine Trees & Mossy Boulders framing the lower flanks (strictly 6-connected!)
	_build_upland_pine(st, 18, 22, 28)
	_build_upland_pine(st, 98, 26, 24)
	_build_upland_pine(st, 20, 78, 22)

	# Anchors & interactables
	st.door_world_pos = st.wp(66, 0, 96)
	st.walk_start_world = st.wp(66, 0, 96)
	st.walk_target_world = st.wp(cr_x, terr_y + 2, cr_z)
	st.walk_waypoints_world = [st.wp(66, 6, 82), st.wp(cr_x, terr_y + 2, cr_z), st.wp(th_x - 4, terr_y + 1, th_z)]
	st.anchors = {
		"cairn_base": st.wp(cn_x, terr_y + 1, cn_z),
		"compass_rose": st.wp(cr_x, cr_y + 1, cr_z),
		"theodolite": st.wp(th_x, terr_y + 1, th_z),
		"signal_pennon_tip": st.wp(ms_x + 26, 70, ms_z),
	}
	st.interactables = [
		{"id": "theodolite_vantage", "kind": "survey_vantage", "world_pos": st.wp(th_x, terr_y + 1, th_z), "stand_pos": st.wp(th_x - 4, terr_y + 1, th_z)},
		{"id": "compass_rose_plinth", "kind": "compass_stone", "world_pos": st.wp(cr_x, cr_y + 1, cr_z), "stand_pos": st.wp(cr_x, cr_y + 1, cr_z + 6)},
	]


static func _build_upland_pine(st: _CartoBuildState, cx: int, cz: int, height: int) -> void:
	# Find grounded base y on the hillside so trunk plants seamlessly into earth (zero floaters!)
	var base_y := 0
	for ty in range(20, -1, -1):
		if st.get_local(cx, ty, cz) != 0:
			base_y = ty
			break
	# Root buttress grounded to y = 0
	st.fill_box_g(Vector3i(cx - 2, 0, cz - 2), Vector3i(cx + 2, base_y + 1, cz + 2), &"bark")
	st.fill_timber_box(Vector3i(cx - 1, base_y, cz - 1), Vector3i(cx + 1, base_y + height - 3, cz + 1), true, &"bark")
	# Layered conical evergreen pine boughs solidly connected to trunk
	for layer in range(0, 4):
		var ly0 := base_y + 7 + layer * 4
		var rad := maxi(2, 7 - layer)
		for dy in range(0, 4):
			var r_cur := maxi(1, rad - dy)
			for dz in range(-r_cur, r_cur + 1):
				for dx in range(-r_cur, r_cur + 1):
					if dx * dx + dz * dz <= r_cur * r_cur + 1:
						st.put_g(cx + dx, ly0 + dy, cz + dz, &"pine")
	st.fill_box_g(Vector3i(cx, base_y + height - 6, cz), Vector3i(cx, base_y + height, cz), &"pine", 1)


# ==============================================================================
# 2. cartographers_drafting_desk (116 x 72 x 100)
#    Cutaway Scriptorium Studio + Slanted Oak Master Map-Table + Illuminated
#    Realm Chart + Brass Dividers, Inkwell & Quill + Articulated Glowing Desk Lamp
#    + Scroll Pigeonhole Hutch & Brass Armillary Sphere + Draftsman's Stool
# ==============================================================================

static func _build_cartographers_drafting_desk(st: _CartoBuildState) -> void:
	st.fill_ground_pad(&"cobble")

	var fl_y := 4
	# 1. Raised Dressed-Stone Guildhall Plinth (y = 0..3) & Herringbone Oak Floor (y = 4)
	for ly in range(0, fl_y):
		for lz in range(8, 92):
			for lx in range(8, 108):
				var p := st.wp(lx, ly, lz)
				if lx <= 11 or lx >= 104 or lz <= 11 or lz >= 88:
					st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
				else:
					st.put_g(lx, ly, lz, &"dstone")

	for lz in range(10, 90):
		for lx in range(10, 106):
			var block_x := (lx - 10) / 6
			var block_z := (lz - 10) / 6
			var alt := ((block_x + block_z) % 2) == 0
			var plank_seam := (posmod(lx, 6) == 0 if alt else posmod(lz, 6) == 0)
			if plank_seam:
				st.put_g(lx, fl_y, lz, &"doak", 1)
			else:
				st.put_g(lx, fl_y, lz, &"plank" if alt else &"oak")

	# 2. Woven Crimson & Gold Cartographer's Studio Rug (y = 5, matte Surface.CLOTH, sway=0!)
	for lz in range(32, 86):
		for lx in range(28, 92):
			var bx := mini(lx - 28, 91 - lx)
			var bz := mini(lz - 32, 85 - lz)
			var edge := mini(bx, bz)
			var rg: StringName = &"carto_rug_crimson"
			if edge == 0 or edge == 3:
				rg = &"carto_rug_gold"
			elif edge == 1 or edge == 2:
				rg = &"carto_rug_crimson"
			elif ((lx + lz) % 9 == 0) or ((lx - lz + 256) % 9 == 0):
				rg = &"carto_rug_gold"
			st.put_g(lx, fl_y + 1, lz, rg, 0 if edge > 2 else 1)

	# 3. Cutaway North (z = 10..15) & West (x = 10..15) Guild Scriptorium Walls (y = 5..63)
	var wall_top := 62
	# North Wall
	for ly in range(fl_y + 1, wall_top + 1):
		for lz in range(10, 16):
			for lx in range(10, 106):
				var p := st.wp(lx, ly, lz)
				if ly <= 21:
					if lz == 15:
						st.put_g(lx, ly, lz, &"doak" if (ly == 21 or posmod(lx, 8) == 0) else &"oak")
					else:
						st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
				elif ly >= wall_top - 3:
					st.put_g(lx, ly, lz, &"doak")
				elif posmod(lx - 10, 24) <= 2:
					st.put_g(lx, ly, lz, &"doak")
				else:
					st.put_g(lx, ly, lz, &"whitewash" if lz == 15 else &"ashlar")
	# West Wall with Arched Mullioned Studio Window (z = 34..68, y = 24..52)
	for ly in range(fl_y + 1, wall_top + 1):
		for lz in range(16, 90):
			for lx in range(10, 16):
				var in_win := (lz >= 36 and lz <= 66 and ly >= 25 and ly <= 50)
				if in_win:
					# Curved Gothic/arched top corners of window
					var wz := lz - 51
					var wy := ly - 38
					if ly > 42 and (wz * wz + (wy - 4) * (wy - 4) * 2) > 225:
						in_win = false
				if in_win:
					# Solid timber mullions & leaded glass panes (strictly 6-connected to frame!)
					var is_mullion := (lz == 46 or lz == 56 or ly == 34 or ly == 43)
					if is_mullion and lx >= 12 and lx <= 14:
						st.put_g(lx, ly, lz, &"doak", 0)
					elif lx == 12:
						st.put_g(lx, ly, lz, &"studio_window", 0 if ly > 36 else 1)
				else:
					var p := st.wp(lx, ly, lz)
					if ly <= 21:
						if lx == 15:
							st.put_g(lx, ly, lz, &"doak" if (ly == 21 or posmod(lz, 8) == 0) else &"oak")
						else:
							st.put_w(p, Masonry.ashlar(st.pal, p.x, p.y, p.z, &"ashlar"))
					elif ly >= wall_top - 3:
						st.put_g(lx, ly, lz, &"doak")
					elif posmod(lz - 10, 24) <= 2:
						st.put_g(lx, ly, lz, &"doak")
					else:
						st.put_g(lx, ly, lz, &"whitewash" if lx == 15 else &"ashlar")
	# Projecting oak window sill + warm sunlight pool
	st.fill_timber_box(Vector3i(14, 24, 34), Vector3i(19, 25, 68), false, &"oak")
	st.add_light(Vector3(st.wp(24, 40, 51)) + Vector3(0.5, 0.5, 0.5), &"WINDOW", 1.15, 11.0)

	# 4. Framed Hanging Illuminated Realm Map Tapestry on North Wall (x = 20..54, y = 26..54, z = 16)
	st.fill_box_g(Vector3i(19, 54, 16), Vector3i(55, 55, 17), &"brass", 1)  # Gilded hanging rod
	st.fill_box_g(Vector3i(19, 25, 16), Vector3i(55, 26, 17), &"brass", 0)  # Bottom weighted rod
	for ly in range(27, 54):
		for lx in range(20, 55):
			var edge := (lx == 20 or lx == 54 or ly == 27 or ly == 53)
			if edge:
				st.put_g(lx, ly, 16, &"carto_rug_gold", 0)
			else:
				# Woven continental silhouette on matte cloth tapestry (Surface.CLOTH, sway=0!)
				var dx := lx - 37
				var dy := ly - 40
				var land := (dx * dx + dy * dy * 2) <= 165
				if land:
					var is_peak := (dx >= -4 and dx <= 4 and dy >= 2 and dy <= 7)
					st.put_g(lx, ly, 16, &"carto_rug_gold" if is_peak else &"carto_tapestry_green", 0)
				else:
					st.put_g(lx, ly, 16, &"carto_tapestry_blue", 0)
	# Tiny crimson heraldic compass star woven into lower-left of wall tapestry
	st.fill_box_g(Vector3i(23, 30, 16), Vector3i(27, 34, 16), &"carto_pennon_crimson", 0)
	st.put_g(25, 32, 16, &"carto_pennon_gold", 1)

	# 5. Tall Scroll Pigeonhole Hutch & Brass Armillary Sphere against North Wall (x = 62..100, z = 16..31)
	var hu_x0 := 62
	var hu_x1 := 100
	var hu_z0 := 16
	var hu_z1 := 30
	# Solid back panel, side cheeks, base plinth & lower map-folio drawers (y = 5..21)
	st.fill_timber_box(Vector3i(hu_x0, fl_y + 1, hu_z0), Vector3i(hu_x1, 46, hu_z0 + 1), true, &"doak")
	st.fill_timber_box(Vector3i(hu_x0, fl_y + 1, hu_z0), Vector3i(hu_x0 + 2, 46, hu_z1), true, &"doak")
	st.fill_timber_box(Vector3i(hu_x1 - 2, fl_y + 1, hu_z0), Vector3i(hu_x1, 46, hu_z1), true, &"doak")
	st.fill_timber_box(Vector3i(hu_x0, fl_y + 1, hu_z0), Vector3i(hu_x1, 21, hu_z1), false, &"oak")
	# 3 wide flat map-drawer fronts with gleaming brass pulls!
	for dy: int in [8, 13, 18]:
		st.fill_box_g(Vector3i(hu_x0 + 4, dy - 1, hu_z1), Vector3i(hu_x1 - 4, dy + 2, hu_z1), &"plank", 0)
		st.fill_box_g(Vector3i(hu_x0 + 11, dy, hu_z1 + 1), Vector3i(hu_x0 + 14, dy + 1, hu_z1 + 1), &"brass", 1)
		st.fill_box_g(Vector3i(hu_x1 - 14, dy, hu_z1 + 1), Vector3i(hu_x1 - 11, dy + 1, hu_z1 + 1), &"brass", 1)
	# Horizontal pigeonhole shelves & vertical dividers (4 columns x 3 rows, y = 22..45)
	for sy: int in [22, 30, 38, 45]:
		st.fill_timber_box(Vector3i(hu_x0, sy, hu_z0), Vector3i(hu_x1, sy + 1, hu_z1 + 1), false, &"doak")
	for vx: int in [71, 81, 91]:
		st.fill_timber_box(Vector3i(vx, 23, hu_z0), Vector3i(vx + 1, 45, hu_z1), true, &"doak")
	# Rolled cream parchment scrolls packed neatly into every pigeonhole, protruding forward with cloth ribbons!
	var col_starts: Array[int] = [65, 73, 83, 93]
	var row_starts: Array[int] = [24, 32, 40]
	for ri in row_starts.size():
		for ci in col_starts.size():
			var sx := col_starts[ci]
			var sy := row_starts[ri]
			# Two stacked rolled scrolls per cubby, anchored to cabinet back (`hu_z0 + 1`) and protruding to `hu_z1 + 3`!
			for s_idx in range(0, 2):
				var ox := sx + s_idx * 3
				var oy := sy + (s_idx % 2)
				var protrude := hu_z1 + 2 + ((ri + ci + s_idx) % 2)
				st.fill_box_g(Vector3i(ox, oy, hu_z0 + 1), Vector3i(ox + 2, oy + 2, protrude), &"carto_parchment", (ci + ri) % 3)
				# Hollow dark-ink scroll core tip
				st.put_g(ox + 1, oy + 1, protrude, &"map_ink", 0)
				# Matte cloth ribbon wrap around the scroll belly (Surface.CLOTH, sway=0!)
				var rib_g: StringName = &"carto_ribbon_crimson" if ((ci + ri + s_idx) % 2 == 0) else &"carto_ribbon_azure"
				st.fill_box_g(Vector3i(ox, oy, hu_z1), Vector3i(ox + 2, oy + 2, hu_z1), rib_g, 0)

	# Top Gallery of Hutch (y = 47..60): Gleaming Brass Armillary Sphere + Upright Leather Atlas Folios!
	var arm_x := 76
	var arm_z := 23
	st.fill_box_g(Vector3i(arm_x - 3, 47, arm_z - 3), Vector3i(arm_x + 3, 48, arm_z + 3), &"doak", 0)
	st.fill_box_g(Vector3i(arm_x - 1, 49, arm_z - 1), Vector3i(arm_x + 1, 51, arm_z + 1), &"brass", 1)
	# Concentric meridian & equatorial brass/gold armillary rings (strictly 6-connected via line6_g!)
	var arm_c := Vector3i(arm_x, 56, arm_z)
	st.line6_g(Vector3i(arm_x, 51, arm_z), arm_c + Vector3i(0, 5, 0), &"brass", 1)  # Polar axis rod
	for deg in range(0, 360, 12):
		var a0 := deg_to_rad(float(deg))
		var a1 := deg_to_rad(float(deg + 12))
		var p0 := arm_c + Vector3i(int(round(cos(a0) * 5.0)), int(round(sin(a0) * 5.0)), 0)
		var p1 := arm_c + Vector3i(int(round(cos(a1) * 5.0)), int(round(sin(a1) * 5.0)), 0)
		st.line6_g(p0, p1, &"gold", 1)
		var q0 := arm_c + Vector3i(int(round(cos(a0) * 5.0)), 0, int(round(sin(a0) * 5.0)))
		var q1 := arm_c + Vector3i(int(round(cos(a1) * 5.0)), 0, int(round(sin(a1) * 5.0)))
		st.line6_g(q0, q1, &"brass", 1)
	st.fill_box_g(arm_c + Vector3i(-1, -1, -1), arm_c + Vector3i(1, 1, 1), &"gold", 2)  # Central gilded earth orb!

	# Standing row of leather-bound Atlas volumes on right half of top shelf (x = 87..97, y = 47..56)
	for bi in range(0, 5):
		var bx := 87 + bi * 2
		var bh := 7 + (bi % 3)
		st.fill_box_g(Vector3i(bx, 47, 19), Vector3i(bx + 1, 47 + bh, 27), &"book_binding", bi % 4)
		st.put_g(bx, 47 + bh - 2, 27, &"gold", 1)  # Gold spine band

	# 6. CENTERPIECE: Slanted Master Oak Map-Table (x = 34..84, z = 40..72, y = 5..29)
	var tb_x0 := 34
	var tb_x1 := 84
	var tb_z0 := 40
	var tb_z1 := 71
	# Heavy mortise-and-tenon oak trestle legs & lower keyed stretcher beam (grounded at y = 5..6!)
	for tx: int in [tb_x0 + 3, tb_x1 - 6]:
		# Wide trestle foot runner
		st.fill_timber_box(Vector3i(tx, fl_y + 2, tb_z0 + 2), Vector3i(tx + 3, fl_y + 4, tb_z1 - 2), false, &"doak")
		# Front, central & back vertical trestle posts reaching cleanly from foot runner into table underside!
		st.fill_timber_box(Vector3i(tx, fl_y + 4, tb_z0 + 4), Vector3i(tx + 3, 27, tb_z0 + 7), true, &"doak")
		st.fill_timber_box(Vector3i(tx, fl_y + 4, 54), Vector3i(tx + 3, 25, 57), true, &"doak")
		st.fill_timber_box(Vector3i(tx, fl_y + 4, tb_z1 - 7), Vector3i(tx + 3, 22, tb_z1 - 4), true, &"doak")
		# Angled timber cross-braces
		st.line6_g(Vector3i(tx + 1, 10, tb_z0 + 6), Vector3i(tx + 1, 21, tb_z1 - 6), &"oak", 0)
		st.line6_g(Vector3i(tx + 2, 10, tb_z0 + 6), Vector3i(tx + 2, 21, tb_z1 - 6), &"oak", 0)
	# Heavy horizontal stretcher bar joining left & right trestles + iron mortise wedges
	st.fill_timber_box(Vector3i(tb_x0 + 2, 10, 54), Vector3i(tb_x1 - 2, 12, 57), false, &"doak")
	st.fill_box_g(Vector3i(tb_x0 + 2, 10, 55), Vector3i(tb_x0 + 2, 12, 56), &"iron", 0)
	st.fill_box_g(Vector3i(tb_x1 - 2, 10, 55), Vector3i(tb_x1 - 2, 12, 56), &"iron", 0)
	# Back apron & upper side rails connecting trestles cleanly beneath tabletop
	st.fill_timber_box(Vector3i(tb_x0 + 3, 23, tb_z0 + 2), Vector3i(tb_x1 - 3, 27, tb_z0 + 7), false, &"oak")

	# Slanted Oak Drafting Tabletop sloping smoothly down toward South (+Z):
	#   z = 40..44 -> flat rear tool ledge at y = 27..28
	#   z = 45..71 -> smooth gentle slant stepping from y = 27 down to y = 21 (thickness 3 vox -> 100% 6-connected!)
	st.fill_timber_box(Vector3i(tb_x0, 26, tb_z0), Vector3i(tb_x1, 28, tb_z0 + 4), false, &"oak")
	for lz in range(tb_z0 + 5, tb_z1 + 1):
		var drop := (lz - (tb_z0 + 5)) / 5   # 0..5 smoothly across 27 vox
		var top_y := 27 - drop
		for lx in range(tb_x0, tb_x1 + 1):
			var is_trim := (lx <= tb_x0 + 1 or lx >= tb_x1 - 1 or lz == tb_z1)
			st.put_g(lx, top_y - 2, lz, &"doak")
			st.put_g(lx, top_y - 1, lz, &"doak" if is_trim else &"oak")
			st.put_g(lx, top_y, lz, &"doak" if is_trim else &"plank")
	# Front raised oak retaining lip along z = tb_z1 so pens/dividers don't slide off!
	st.fill_timber_box(Vector3i(tb_x0, 23, tb_z1), Vector3i(tb_x1, 23, tb_z1), false, &"doak")

	# 7. Large Unrolled Illuminated Realm Chart draped flush on the slanted map-table (x = 39..79, z = 46..68)!
	for lz in range(46, 69):
		var drop := (lz - (tb_z0 + 5)) / 5
		var map_y := 28 - drop
		for lx in range(39, 80):
			# Curled rolled parchment scroll cylinders on left (x = 39..40) and right (x = 78..79)!
			if lx == 39 or lx == 79:
				st.put_g(lx, map_y, lz, &"carto_parchment", 0)
				st.put_g(lx, map_y + 1, lz, &"carto_parchment", 1)
				continue
			if lx == 40 or lx == 78:
				st.put_g(lx, map_y, lz, &"carto_parchment", 2)
				continue
			# Rich hand-painted voxel realm chart right on the parchment!
			var border := (lx == 41 or lx == 77 or lz == 46 or lz == 68)
			var mg: StringName = &"carto_parchment"
			var midx := 1
			if border:
				mg = &"map_ink"; midx = 0
			else:
				var cx := lx - 59
				var cz := lz - 57
				var rad2 := cx * cx + cz * cz * 2
				if rad2 > 220:
					# Uncharted sepia parchment outer margin / sea!
					mg = &"map_sea" if (cx < -6 or cz > 5) else &"carto_parchment"
					midx = 0 if mg == &"map_sea" else 2
				elif rad2 <= 185:
					# Charted colored continent: forest west, mountain spine north-center, meadow east!
					if cx >= -4 and cx <= 5 and cz >= -6 and cz <= -1:
						mg = &"map_mountain"; midx = 0
					elif cx < -2:
						mg = &"map_forest"; midx = 0 if ((lx + lz) % 2 == 0) else 1
					else:
						mg = &"carto_parchment"; midx = 1
					# Tiny coastline & road ink touches
					if rad2 >= 165:
						mg = &"map_ink"; midx = 0
			st.put_g(lx, map_y, lz, mg, midx)

	# Crimson capital wax-dots, gold compass rose & 4 polished brass map corner weights on the chart!
	var chart_marks := [
		[53, 55, &"sealing_wax"],
		[65, 58, &"sealing_wax"],
		[60, 51, &"gold"],
		[45, 64, &"gold"],
	]
	for cm: Array in chart_marks:
		var mx := int(cm[0]); var mz := int(cm[1])
		var my := 28 - ((mz - (tb_z0 + 5)) / 5)
		st.put_g(mx, my, mz, cm[2] as StringName, 1)
		st.put_g(mx + 1, my, mz, cm[2] as StringName, 0)
	for wc: Array in [[42, 47], [75, 47], [42, 66], [75, 66]]:
		var wx := int(wc[0]); var wz := int(wc[1])
		var wy := 28 - ((wz - (tb_z0 + 5)) / 5) + 1
		st.fill_box_g(Vector3i(wx, wy, wz), Vector3i(wx + 1, wy + 1, wz + 1), &"brass", 1)

	# 8. Precision Instruments on the Desk: Brass Dividers, Obsidian Inkwell & Goose-Quill, Wax Stamp & Glowing Brass Lamp!
	# Open V-shaped Brass Dividers resting flush on the right side of the map (x = 67..74, z = 56..63)
	var dv_tip := Vector3i(68, 28 - ((56 - (tb_z0 + 5)) / 5) + 1, 56)
	var dv_l := Vector3i(65, 28 - ((63 - (tb_z0 + 5)) / 5) + 1, 63)
	var dv_r := Vector3i(73, 28 - ((62 - (tb_z0 + 5)) / 5) + 1, 62)
	st.put_g(dv_tip.x, dv_tip.y - 1, dv_tip.z, &"brass", 1)
	st.line6_g(dv_tip, dv_l, &"gold", 1)
	st.line6_g(dv_tip, dv_r, &"brass", 1)
	st.put_g(dv_tip.x, dv_tip.y + 1, dv_tip.z, &"gold", 2)  # Hinge pivot knob

	# Obsidian & Brass Inkwell + Slanted White Goose-Quill Feather on rear-right tool shelf (x = 76, z = 42, y = 29)
	st.fill_box_g(Vector3i(75, 29, 41), Vector3i(77, 30, 43), &"obsidian", 0)
	st.put_g(76, 31, 42, &"brass", 1)
	st.line6_g(Vector3i(76, 31, 42), Vector3i(80, 39, 40), &"carto_ivory", 1)
	st.line6_g(Vector3i(78, 35, 41), Vector3i(81, 38, 40), &"carto_ivory", 0)  # Plume vane

	# Red Sealing-Wax Stick & Brass Signet Stamp on rear-center shelf
	st.fill_box_g(Vector3i(64, 29, 41), Vector3i(69, 29, 42), &"sealing_wax", 1)
	st.fill_box_g(Vector3i(71, 29, 41), Vector3i(72, 31, 42), &"brass", 0)
	st.put_g(71, 32, 41, &"doak", 0)

	# Articulated Warm Glowing Brass Desk Lamp on back-left shelf (x = 40, z = 42, y = 29..45)!
	var lp_x := 40
	var lp_z := 42
	st.fill_box_g(Vector3i(lp_x - 2, 29, lp_z - 2), Vector3i(lp_x + 2, 30, lp_z + 2), &"brass", 0)
	st.fill_box_g(Vector3i(lp_x - 1, 31, lp_z - 1), Vector3i(lp_x + 1, 31, lp_z + 1), &"gold", 1)
	# Curved gooseneck brass arm rising & curving smoothly out over the unrolled map!
	st.line6_g(Vector3i(lp_x, 31, lp_z), Vector3i(lp_x, 42, lp_z), &"brass", 1)
	st.line6_g(Vector3i(lp_x, 42, lp_z), Vector3i(lp_x + 5, 44, lp_z + 4), &"brass", 1)
	st.line6_g(Vector3i(lp_x + 5, 44, lp_z + 4), Vector3i(lp_x + 6, 42, lp_z + 6), &"gold", 1)
	# Hammered conical brass lamp shade + warm glowing filament core!
	var sh_x := lp_x + 6
	var sh_z := lp_z + 6
	st.fill_box_g(Vector3i(sh_x - 1, 42, sh_z - 1), Vector3i(sh_x + 1, 42, sh_z + 1), &"brass", 1)
	st.fill_box_g(Vector3i(sh_x - 2, 41, sh_z - 2), Vector3i(sh_x + 2, 41, sh_z + 2), &"brass", 0)
	st.fill_box_g(Vector3i(sh_x - 3, 40, sh_z - 3), Vector3i(sh_x + 3, 40, sh_z + 3), &"gold", 1)
	st.fill_box_g(Vector3i(sh_x - 2, 39, sh_z - 2), Vector3i(sh_x + 2, 40, sh_z + 2), &"carto_lamp", 0)
	st.fill_box_g(Vector3i(sh_x - 1, 38, sh_z - 1), Vector3i(sh_x + 1, 38, sh_z + 1), &"carto_lamp", 1)
	st.add_light(Vector3(st.wp(sh_x, 36, sh_z)) + Vector3(0.5, 0.5, 0.5), &"LAMP", 2.35, 9.5)

	# 9. Turned Oak Draftsman's Stool tucked in front of desk (x = 54..64, z = 75..85, y = 5..17)
	var st_x := 59
	var st_z := 80
	for leg: Array in [[-4, -4], [4, -4], [-4, 4], [4, 4]]:
		var lx := st_x + int(leg[0]); var lz := st_z + int(leg[1])
		st.line6_g(Vector3i(lx, fl_y + 1, lz), Vector3i(st_x + signi(int(leg[0])) * 3, 15, st_z + signi(int(leg[1])) * 3), &"doak", 0)
	# Horizontal footrest rungs
	st.fill_box_g(Vector3i(st_x - 3, 9, st_z - 3), Vector3i(st_x + 3, 9, st_z - 3), &"oak")
	st.fill_box_g(Vector3i(st_x - 3, 9, st_z + 3), Vector3i(st_x + 3, 9, st_z + 3), &"oak")
	st.fill_box_g(Vector3i(st_x - 3, 9, st_z - 3), Vector3i(st_x - 3, 9, st_z + 3), &"oak")
	st.fill_box_g(Vector3i(st_x + 3, 9, st_z - 3), Vector3i(st_x + 3, 9, st_z + 3), &"oak")
	# Round oak seat base & crimson leather cushion
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var d2 := dx * dx + dz * dz
			if d2 <= 28:
				st.put_g(st_x + dx, 15, st_z + dz, &"doak")
				st.put_g(st_x + dx, 16, st_z + dz, &"oak")
			if d2 <= 22:
				st.put_g(st_x + dx, 17, st_z + dz, &"carto_rug_crimson", 0)

	# 10. Wicker/Oak Floor Map-Tube Basket packed with protruding Trade-Map Scrolls (x = 89..99, z = 54..64)
	var bk_x := 94
	var bk_z := 59
	for ly in range(fl_y + 1, 17):
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				var d2 := dx * dx + dz * dz
				if d2 > 26:
					continue
				var is_rim := d2 >= 16 or ly <= fl_y + 2
				if is_rim:
					st.put_g(bk_x + dx, ly, bk_z + dz, &"doak" if (ly % 3 == 0) else &"oak")
	# 4 tall rolled trade-map scrolls standing inside basket, grounded cleanly onto basket floor!
	var bscrolls := [
		[-2, -2, 24, &"carto_ribbon_crimson"],
		[2, -1, 22, &"carto_ribbon_azure"],
		[-1, 2, 25, &"carto_pennon_gold"],
		[2, 2, 21, &"carto_ribbon_crimson"],
	]
	for bs: Array in bscrolls:
		var sx := bk_x + int(bs[0]); var sz := bk_z + int(bs[1]); var top_y := int(bs[2])
		st.fill_box_g(Vector3i(sx - 1, fl_y + 2, sz - 1), Vector3i(sx + 1, top_y, sz + 1), &"carto_parchment", 1)
		st.put_g(sx, top_y, sz, &"map_ink", 0)
		st.fill_box_g(Vector3i(sx - 1, top_y - 4, sz - 1), Vector3i(sx + 1, top_y - 3, sz + 1), bs[3] as StringName, 0)

	# Small stacked atlas folio chest on West wall beneath window (x = 18..28, z = 44..60)
	st.fill_timber_box(Vector3i(18, fl_y + 1, 44), Vector3i(26, 15, 60), false, &"doak")
	st.fill_box_g(Vector3i(18, 10, 44), Vector3i(26, 10, 60), &"iron", 0)
	st.fill_box_g(Vector3i(26, 11, 51), Vector3i(26, 13, 53), &"brass", 1)  # Brass chest clasp
	# Stacked bound trade folios resting on top of the chest!
	st.fill_box_g(Vector3i(19, 16, 47), Vector3i(25, 17, 57), &"book_binding", 0)
	st.fill_box_g(Vector3i(20, 18, 49), Vector3i(25, 19, 56), &"book_binding", 2)

	# Anchors & interactables
	st.door_world_pos = st.wp(59, fl_y + 1, 90)
	st.walk_start_world = st.wp(59, fl_y + 1, 90)
	st.walk_target_world = st.wp(59, fl_y + 1, 74)
	st.walk_waypoints_world = [st.wp(59, fl_y + 1, 88), st.wp(46, fl_y + 1, 76), st.wp(59, fl_y + 1, 74)]
	st.anchors = {
		"drafting_desk": st.wp(59, 25, 56),
		"desk_lamp": st.wp(sh_x, 40, sh_z),
		"scroll_hutch": st.wp(81, 30, 25),
		"armillary_sphere": st.wp(arm_x, 56, arm_z),
	}
	st.interactables = [
		{"id": "drafting_map_table", "kind": "bind_trade_map", "world_pos": st.wp(59, 25, 56), "stand_pos": st.wp(59, fl_y + 1, 74)},
		{"id": "scroll_archive_hutch", "kind": "share_charts", "world_pos": st.wp(81, 24, 30), "stand_pos": st.wp(81, fl_y + 1, 35)},
	]


# ==============================================================================
# 4-Way Cardinal Facing Transforms & Deterministic SHA-256 Voxel Hashing
# ==============================================================================

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_world_pt(pt: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := pt - s_origin
	return d_origin + _rot_local_pt(lp, canon_lot, facing)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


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

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing) if (av is Vector3i) else av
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
		"assembly_id": String(res["assembly_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ==============================================================================
# Internal Build State
# ==============================================================================

class _CartoBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var mats: Dictionary
	var pal_audit: Dictionary

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var walk_waypoints_world: Array[Vector3i] = []
	var anchors := {}
	var interactables: Array = []
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, ls: Vector3i, pa: Dictionary) -> void:
		vol = v
		pal = p
		prof = pr
		plan = pl
		origin = o
		lot = ls
		mats = pr.materials
		pal_audit = pa
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 6)
		walk_start_world = o + Vector3i(12, 0, ls.z - 8)
		walk_target_world = o + Vector3i(ls.x - 12, 0, ls.z - 8)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

	func get_local(lx: int, ly: int, lz: int) -> int:
		var p := wp(lx, ly, lz)
		if not in_lot(p):
			return 0
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return 0
		return vol.get_voxel(p.x, p.y, p.z)

	func put_w(p: Vector3i, id: int) -> void:
		if not in_lot(p):
			return
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else mats.get(group, &"stone")
		if not pal.groups.has(g):
			g = &"ashlar"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_timber_box(a: Vector3i, b: Vector3i, vertical: bool, group := &"oak") -> void:
		var g: StringName = group if pal.groups.has(group) else &"oak"
		var arr: Array = pal.groups[g]
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					var p := wp(x, y, z)
					var n := VoxelVolume.hash3(p.x, p.y / 5 if vertical else p.y, p.z) if vertical else VoxelVolume.hash3(p.x / 5, p.y, p.z / 5)
					var idx := 0 if n > 0.72 else (mini(2, arr.size() - 1) if n < 0.14 else mini(1, arr.size() - 1))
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

	func fill_ground_pad(surface_group := &"grass") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"grass"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.4, rng := 6.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"assembly_id": plan["assembly_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": int(pal_audit["palette_size"]),
			"palette_audit": pal_audit,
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
			"anchors": anchors,
			"interactables": interactables,
			"lights": lights,
		}
		res["hash"] = CartographerVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
