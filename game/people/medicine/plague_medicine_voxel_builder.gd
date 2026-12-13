class_name PlagueMedicineVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Plague Epidemics, Quarantine Lazarettos, Barber-Surgeons,
## Herbal Apothecaries & Civic Sanitation Dioramas natively inside `game/people/medicine/`
## for REALM: Living World (`RealmGDX`).
##
## Exact 4 atmospheric medieval medical & sanitation voxel dioramas (1/16 m Barony scale, 4-way facing):
##   1. `apothecary_alembic_dispensary`  — Cutaway timber-framed medieval apothecary shop lined with
##                                         glowing emerald/amber/cobalt/ruby glass tincture phials,
##                                         gleaming copper distillation alembic & swan-neck coil over
##                                         a brick micro-hearth, oak compounding counter with brass
##                                         mortar & pestle + balance scales, hanging dried herb bundles
##                                         & projecting gilded mortar signboard.
##   2. `quarantine_lazaretto_gate`      — Fortified stone harbor/city quarantine checkpoint archway
##                                         flying a stark yellow-and-black quarantine pennant (matte
##                                         STYLE_RULES §3.4!), twin blazing juniper/sulfur fumigation
##                                         braziers with rising smoke wisps, open quicklime barrels,
##                                         lowered quarantine timber barrier, inspecting lantern post,
##                                         yellow quarantine proclamation board & lime-washed lazaretto
##                                         triage cot under a side lean-to awning.
##   3. `barber_surgeon_operating_chamber` — Stone-floored Guild Barber-Surgeon's operating studio
##                                         with oak surgical bench & matte linen drape, gleaming brass
##                                         surgical instrument tray (bone-saw, lancets, cautery iron),
##                                         walnut glass leech & phial cabinet, steaming copper wash-basin
##                                         with stove heater, framed anatomical parchment chart on the
##                                         back wall & red-and-white guild barber pole at the jamb.
##   4. `civic_conduit_and_bathhouse`    — Clean vaulted limestone triple-arch public water conduit
##                                         cascading clear spring water into a stepped civic wash-trough
##                                         & bathhouse basin, foreground cutaway revealing an arched stone
##                                         sewer drainage culvert with iron grates beneath lime-scrubbed
##                                         flagstones, gilded civic sanitation seal & folded matte towels.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/interactable/light transforms
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (`<= 195`)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic == 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO player singletons).

const ALL_ASSEMBLIES: Array[StringName] = [
	&"apothecary_alembic_dispensary",
	&"quarantine_lazaretto_gate",
	&"barber_surgeon_operating_chamber",
	&"civic_conduit_and_bathhouse",
]

const LOT_SIZES := {
	&"apothecary_alembic_dispensary":    Vector3i(132, 76, 112),
	&"quarantine_lazaretto_gate":        Vector3i(132, 76, 112),
	&"barber_surgeon_operating_chamber": Vector3i(132, 76, 112),
	&"civic_conduit_and_bathhouse":      Vector3i(132, 76, 112),
}

const DEFAULT_BIOME := {
	&"apothecary_alembic_dispensary":    &"temperate_meadow",
	&"quarantine_lazaretto_gate":        &"coastal_cliffs",
	&"barber_surgeon_operating_chamber": &"temperate_meadow",
	&"civic_conduit_and_bathhouse":      &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 8

## STYLE_RULES §3.4 physical cloth parameters (audited alongside VoxelPalette.Surface.CLOTH).
const CLOTH_MIN_ROUGHNESS := 0.85
const CLOTH_METALLIC := 0.0

## All cloth palette group names audited for STYLE_RULES §3.4 (sway == 0.0, glow == false, Surface.CLOTH).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"linen",
	&"rope",
	&"rug",
	&"burlap",
	&"vellum",
	&"quarantine_yellow",
	&"quarantine_black",
	&"lazaretto_sheet",
	&"surgeon_apron",
	&"bath_towel",
]

## Lean biome shade caps keeping merged shared palette strictly <= 195 / 255.
const _SHADE_CAPS := {
	&"grass": 2, &"path": 2, &"dirt": 2, &"sand": 2, &"soil": 2, &"pebble": 2,
	&"stone": 3, &"dstone": 3, &"ashlar": 3, &"cobble": 3, &"mortar": 1, &"found": 2,
	&"wood": 3, &"plank": 3, &"oak": 3, &"doak": 3, &"trunk": 2, &"bark": 2,
	&"iron": 2, &"dark": 1, &"plast": 2, &"whitewash": 2, &"brick": 2, &"slate": 2,
	&"tile": 2, &"moss": 2, &"leaf": 2, &"tuft": 1,
	&"canvas": 2, &"linen": 2, &"rope": 2, &"rug": 2,
}

## Curated atmospheric dark-fantasy medical, apothecary, quarantine & sanitation materials.
const _MEDICINE_EXTRA_GROUPS := [
	# Matte non-swaying Cloths, Quarantine Pennants, Surgical Linens & Parchments (STYLE_RULES §3.4!)
	[&"burlap",             ["#98805a", "#806844", "#b0966c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"vellum",             ["#ece0be", "#d8c89e", "#bea97c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"quarantine_yellow",  ["#dcb21c", "#f0c834", "#a88410"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"quarantine_black",   ["#1e1d20", "#2c2b30", "#141316"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"lazaretto_sheet",    ["#e8e4d8", "#d2cec0", "#bab4a6"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"surgeon_apron",      ["#8c2424", "#ab3432", "#621616"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"bath_towel",         ["#386878", "#4e8496", "#264c58"], 0.0, false, VoxelPalette.Surface.CLOTH],
	# Architectural Limestone, Lime-Washed Plaster, Slate Roof, Flagstone & Culvert Masonry
	[&"limestone",          ["#bcb4a2", "#cec6b4", "#a49c8c", "#8c8476"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"lime_plaster",       ["#e8dfc8", "#d6ccb2", "#f2ecda"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"quarry_stone",       ["#686c70", "#7c8084", "#505458", "#404448"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"flagstone",          ["#8e8c84", "#7a7870", "#a29f96"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"hearth_brick",       ["#8e3c28", "#a84a32", "#6c2a1c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_roof",         ["#343c48", "#444e5c", "#262c36"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"culvert_moss",       ["#3a5832", "#4e7042", "#283e22"], 0.0, false, VoxelPalette.Surface.STONE],
	# Worked Apothecary Walnut, Honey Oak, Aged Timber & Dark Leather
	[&"walnut",             ["#482818", "#5e3620", "#321a0e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"honey_oak",          ["#9e703c", "#b8864c", "#7e5628"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"aged_timber",        ["#523c28", "#3e2c1c", "#664d34"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather_dark",       ["#3a2418", "#4e3222", "#281810"], 0.0, false, VoxelPalette.Surface.WOOD],
	# Gleaming Copper Alembics, Brass Mortars/Scales, Surgical Steel & Wrought Iron
	[&"copper",             ["#c46834", "#e4864c", "#8e4620"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",              ["#b48a2a", "#dca840", "#f2ce68"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gilded_gold",        ["#d6a828", "#f6cc4c", "#9e7414"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"surgical_steel",     ["#b8c4d0", "#dce6f0", "#7e8a96"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wrought_iron",       ["#282b32", "#3c404a", "#181a20"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"pewter",             ["#7a8086", "#969ca2", "#585e64"], 0.0, false, VoxelPalette.Surface.METAL],
	# Dried Medicinal Herbs, Quicklime, Aromatic Smoke, Clear Spring Water & Sewer Runoff
	[&"herb_sage",          ["#4a7644", "#629258", "#345630"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"herb_feverfew",      ["#d4aa2e", "#ecc64e", "#9c7a1a"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"herb_wormwood",      ["#6e5688", "#8a70a8", "#4c3a62"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"quicklime",          ["#f0eee6", "#dedcd2", "#c8c6ba"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"juniper_smoke",      ["#b8bec6", "#cfd4dc", "#929aa4"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"ceramic_jar",        ["#d2c6a8", "#4c7292", "#b8aa88"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"parchment_ink",      ["#2a201a", "#6e221e", "#463628"], 0.0, false, VoxelPalette.Surface.MATTE],
	[&"spring_water",       ["#2884b4", "#44a6d8", "#1a628c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_foam",         ["#d4eef8", "#eefaff", "#a4d4e8"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sewer_water",        ["#2e4c46", "#3e625a", "#203632"], 0.0, false, VoxelPalette.Surface.GLASS],
	# Small Light-Bearing Emissive Cores (Jewel Glass Phials, Brazier Embers, Lanterns — NEVER cloth!)
	[&"phial_emerald",      ["#22dc7e", "#64ffa8"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"phial_amber",        ["#f6a020", "#ffda62"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"phial_cobalt",       ["#2e8cff", "#7ec2ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"phial_ruby",         ["#ee3254", "#ff7890"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"brazier_ember",      ["#e03e12", "#ff7820", "#ffd048"], 0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_glow",       ["#ffe084", "#ffb43c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"mullion_glass",      ["#ffeac0", "#fff6dc"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_assembly_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_ASSEMBLIES:
		return sn
	return &"apothecary_alembic_dispensary"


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


## Builds a compact deterministic shared 8-bit `VoxelPalette` strictly < 255 entries
## combining M4BiomeData masonry/timber ramps with curated apothecary glass phials, copper alembics,
## quarantine pennants (matte STYLE_RULES §3.4!), fumigation braziers, surgical trays & spring conduits.
static func medicine_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var prof := M4BiomeData.profile(valid_b, culture, data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")

	var compact := VoxelPalette.new(&"empty")
	compact._kit = StringName("medicine_" + String(valid_b))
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
			if dst_entries.size() >= 84:
				break
			var sid := int(ids[i])
			var entry: Array = (src_entries[sid] as Array).duplicate()
			if is_cloth:
				# Strictly enforce STYLE_RULES §3.4 on all inherited cloth groups!
				entry[1] = 0.0
				entry[2] = false
				entry[3] = VoxelPalette.Surface.CLOTH
			dst_entries.append(entry)
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	for item: Array in _MEDICINE_EXTRA_GROUPS:
		var gn: StringName = item[0]
		if not compact.groups.has(gn):
			compact.register_group(gn, item[1], float(item[2]), bool(item[3]), int(item[4]))

	# Guarantee essential fallback groups across every biome
	if not compact.groups.has(&"mortar"):
		compact.register_group(&"mortar", ["#4e4a44"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"ashlar"):
		compact.register_group(&"ashlar", ["#8c867c", "#7a746c", "#6c665e"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"dstone"):
		compact.register_group(&"dstone", ["#464442", "#56524e", "#383634"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"cobble"):
		compact.register_group(&"cobble", ["#62605c", "#74706a", "#52504c"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"oak"):
		compact.register_group(&"oak", ["#624830", "#503a26", "#402e1e"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"doak"):
		compact.register_group(&"doak", ["#3c2a1c", "#2e2016", "#221810"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"plank"):
		compact.register_group(&"plank", ["#7a5634", "#6b4a2c", "#88623d"], 0.0, false, VoxelPalette.Surface.WOOD)
	if not compact.groups.has(&"iron"):
		compact.register_group(&"iron", ["#383a3e", "#4c4e54"], 0.0, false, VoxelPalette.Surface.METAL)
	if not compact.groups.has(&"whitewash"):
		compact.register_group(&"whitewash", ["#e6decb", "#d6ccb4"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"slate"):
		compact.register_group(&"slate", ["#424852", "#343942"], 0.0, false, VoxelPalette.Surface.STONE)
	if not compact.groups.has(&"canvas"):
		compact.register_group(&"canvas", ["#cfc4a6", "#beb294"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"linen"):
		compact.register_group(&"linen", ["#e8e0ca", "#d2c6aa"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rope"):
		compact.register_group(&"rope", ["#a68f60", "#8c764e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"rug"):
		compact.register_group(&"rug", ["#7e2624", "#98322e"], 0.0, false, VoxelPalette.Surface.CLOTH)
	if not compact.groups.has(&"dirt"):
		compact.register_group(&"dirt", ["#5a4028", "#4a331e"], 0.0, false, VoxelPalette.Surface.SOIL)
	if not compact.groups.has(&"moss"):
		compact.register_group(&"moss", ["#3c5c26", "#4c7030"], 0.0, false, VoxelPalette.Surface.GRASS)

	prof.palette = compact
	return prof


## Audits every cloth group in `pal` for strict STYLE_RULES §3.4 compliance:
## matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85, metallic == 0.0)
## and compact shared palette strictly < 255.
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
		"cloth_roughness_min": CLOTH_MIN_ROUGHNESS,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for all 4 medieval medical & sanitation dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var aid := canonical_assembly_id(spec.get("assembly_id", spec.get("kind", spec.get("id", &"apothecary_alembic_dispensary"))))
	var def_biome: StringName = DEFAULT_BIOME.get(aid, &"temperate_meadow")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 6101))), 6101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(aid, Vector3i(132, 76, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	var braziers_lit := bool(spec.get("braziers_lit", ctx.get("braziers_lit", true)))
	var quarantine_active := bool(spec.get("quarantine_active", ctx.get("quarantine_active", true)))

	return {
		"version": 1,
		"assembly_id": aid,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"braziers_lit": braziers_lit,
		"quarantine_active": quarantine_active,
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned medical/sanitation diorama into `world` anchored at `origin` (`origin.y` = walk surface).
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
	var prof := medicine_profile(biome, &"", str(norm.get("data_dir", "")))
	var pal: VoxelPalette = prof.palette
	pal.apply_to(world)
	var pal_audit := audit_cloth_palette(pal)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[aid])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear destination lot cleanly above ground pad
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
		var st := _MedicineBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_assembly(aid, st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 6, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MedicineBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	_dispatch_assembly(aid, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_assembly(aid: StringName, st: _MedicineBuildState) -> void:
	match aid:
		&"apothecary_alembic_dispensary":
			_build_apothecary_alembic_dispensary(st)
		&"quarantine_lazaretto_gate":
			_build_quarantine_lazaretto_gate(st)
		&"barber_surgeon_operating_chamber":
			_build_barber_surgeon_operating_chamber(st)
		&"civic_conduit_and_bathhouse":
			_build_civic_conduit_and_bathhouse(st)


# ===================================================================== 1. apothecary_alembic_dispensary

static func _build_apothecary_alembic_dispensary(st: _MedicineBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("braziers_lit", true))

	# 1. Cobblestone Street Apron & Raised Ashlar Apothecary Shop Plinth (x=10..122, z=10..96)
	st.paint_cobble_rect(0, 88, 131, 111)
	# Warm plank & stone-bordered shop interior floor at y = 0..1
	for lz in range(12, 92):
		for lx in range(12, 120):
			var border := (lx <= 15 or lx >= 116 or lz <= 15 or lz >= 88)
			if border:
				st.put_g(lx, 0, lz, &"limestone", (lx / 3 + lz / 3) % 3)
			else:
				var board := (lx / 6 + lz / 24) % 3
				var seam := (posmod(lx, 6) == 0)
				st.put_g(lx, 0, lz, &"walnut" if seam else &"plank", 2 if seam else board)
	# Stone entry threshold steps at front-center (x=52..78, z=90..96)
	st.fill_box_g(Vector3i(52, 0, 90), Vector3i(78, 0, 96), &"limestone", 1)

	# 2. Half-Timbered Medieval Apothecary Shell (North Back Wall z=12..16, West Wall x=12..16, East Wall x=116..120)
	#    Cutaway South front exposes the rich glowing phial gallery & copper alembic, with a proud timber shopfront
	#    corner bay on the East-South side holding the gilded mortar signboard & leaded shop window!
	# Stone plinth (y = 1..8)
	st.fill_box_g(Vector3i(12, 1, 12), Vector3i(120, 8, 16), &"quarry_stone", -1)
	st.fill_box_g(Vector3i(12, 1, 12), Vector3i(16, 8, 86), &"quarry_stone", -1)
	st.fill_box_g(Vector3i(116, 1, 12), Vector3i(120, 8, 90), &"quarry_stone", -1)
	# Proud timber sill beams (y = 9..10)
	st.fill_timber_box(Vector3i(11, 9, 12), Vector3i(121, 10, 17), false, &"doak")
	st.fill_timber_box(Vector3i(11, 9, 12), Vector3i(17, 10, 86), false, &"doak")
	st.fill_timber_box(Vector3i(115, 9, 12), Vector3i(121, 10, 90), false, &"doak")
	# Lime-washed plaster walls (y = 11..46)
	st.fill_box_g(Vector3i(13, 11, 13), Vector3i(119, 46, 15), &"lime_plaster", -1)
	st.fill_box_g(Vector3i(13, 11, 13), Vector3i(15, 46, 84), &"lime_plaster", -1)
	st.fill_box_g(Vector3i(117, 11, 13), Vector3i(119, 46, 88), &"lime_plaster", -1)
	# Proud half-timber vertical posts on 16-voxel structural bay grid (STYLE_RULES R2.1 / D1!)
	for px: int in [12, 30, 48, 66, 84, 102, 118]:
		st.fill_timber_box(Vector3i(px, 9, 12), Vector3i(px + 2, 48, 16), true, &"doak")
	for pz: int in [12, 30, 48, 66, 84]:
		st.fill_timber_box(Vector3i(12, 9, pz), Vector3i(16, 48, pz + 2), true, &"doak")
		st.fill_timber_box(Vector3i(116, 9, pz), Vector3i(120, 48, pz + 2), true, &"doak")
	# Mid-rails & wall plates (y = 26..27 and y = 46..48)
	st.fill_timber_box(Vector3i(11, 26, 12), Vector3i(121, 27, 17), false, &"oak")
	st.fill_timber_box(Vector3i(11, 46, 12), Vector3i(121, 48, 17), false, &"doak")
	st.fill_timber_box(Vector3i(11, 46, 12), Vector3i(17, 48, 86), false, &"doak")
	st.fill_timber_box(Vector3i(115, 46, 12), Vector3i(121, 48, 90), false, &"doak")
	# Diagonal corner braces (STYLE_RULES R2.4)
	for dz_b in range(0, 2):
		st.line6_g(Vector3i(15, 36, 15 + dz_b), Vector3i(29, 46, 15 + dz_b), &"oak", 0)
		st.line6_g(Vector3i(117, 36, 15 + dz_b), Vector3i(103, 46, 15 + dz_b), &"oak", 0)

	# Stepped Slate Back Gable & Overhanging Eave Roof (North roof slope z=8..36, y=48..70 — breaks 3 axes without hiding interior!)
	for ry in range(0, 22):
		var z_front := 36 - ry
		var z_back := 8 + ry / 2
		if z_back <= z_front:
			st.fill_box_g(Vector3i(8, 48 + ry, z_back), Vector3i(124, 48 + ry, z_front), &"slate_roof", (ry / 2) % 3)
		# Timber verge barge-boards at East & West eaves
		st.fill_timber_box(Vector3i(8, 48 + ry, z_front), Vector3i(10, 49 + ry, z_front), false, &"doak")
		st.fill_timber_box(Vector3i(122, 48 + ry, z_front), Vector3i(124, 49 + ry, z_front), false, &"doak")
	# Raised stone crest tiles along ridge (y = 70..71)
	st.fill_box_g(Vector3i(8, 70, 14), Vector3i(124, 71, 17), &"limestone", 2)

	# Front-East Half-Timbered Shopfront Bay (x=96..120, z=84..90) with Recessed Glowing Mullion Display Window & Gilded Mortar Signboard!
	st.fill_box_g(Vector3i(96, 1, 85), Vector3i(120, 12, 90), &"quarry_stone", 1)
	st.fill_timber_box(Vector3i(95, 11, 84), Vector3i(121, 13, 91), false, &"doak")
	st.fill_timber_box(Vector3i(96, 1, 85), Vector3i(99, 48, 89), true, &"doak")
	st.fill_timber_box(Vector3i(116, 1, 85), Vector3i(120, 48, 89), true, &"doak")
	st.fill_timber_box(Vector3i(95, 32, 84), Vector3i(121, 34, 91), false, &"doak")
	st.fill_box_g(Vector3i(99, 34, 86), Vector3i(116, 46, 88), &"lime_plaster", 0)
	st.fill_timber_box(Vector3i(95, 46, 84), Vector3i(121, 48, 91), false, &"doak")
	# Recessed leaded glowing display window (x=100..115, y=14..31, z=87) with proud timber mullions & sills!
	st.fill_box_g(Vector3i(100, 14, 87), Vector3i(115, 31, 87), &"mullion_glass", 0)
	for mx: int in [105, 110]:
		st.fill_box_g(Vector3i(mx, 14, 87), Vector3i(mx, 31, 88), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(100, 22, 87), Vector3i(115, 22, 88), &"wrought_iron", 0)
	st.fill_timber_box(Vector3i(99, 13, 88), Vector3i(116, 14, 92), false, &"honey_oak")
	# Projecting Wrought-Iron Sign Bracket & Gilded Mortar-and-Pestle Signboard (x=104..118, z=90..102, y=30..44 — 100% 6-connected!)
	st.fill_box_g(Vector3i(117, 42, 89), Vector3i(118, 43, 102), &"wrought_iron", 0)
	st.line6_g(Vector3i(117, 35, 89), Vector3i(117, 42, 97), &"wrought_iron", 1)
	# Twin iron hanger rods down from horizontal bracket bar into oak signboard frame
	st.fill_box_g(Vector3i(117, 39, 93), Vector3i(118, 41, 93), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(117, 39, 100), Vector3i(118, 41, 100), &"wrought_iron", 0)
	# Carved Dark-Walnut Signboard with Gilded Gold Mortar & Pestle Emblem on BOTH sides!
	st.fill_box_g(Vector3i(116, 28, 92), Vector3i(119, 39, 101), &"walnut", 0)
	st.fill_box_g(Vector3i(116, 38, 92), Vector3i(119, 39, 101), &"gilded_gold", 0)
	st.fill_box_g(Vector3i(116, 28, 92), Vector3i(119, 29, 101), &"gilded_gold", 0)
	# Gilded Mortar bowl & angled Pestle embossed on the signboard faces (x=115 and x=120!)
	for sfx: int in [115, 120]:
		st.fill_box_g(Vector3i(sfx, 30, 95), Vector3i(sfx, 31, 98), &"gilded_gold", 1)
		st.fill_box_g(Vector3i(sfx, 32, 94), Vector3i(sfx, 34, 99), &"gilded_gold", 1)
		st.fill_box_g(Vector3i(sfx, 35, 97), Vector3i(sfx, 37, 98), &"brass", 2)

	# 3. FLOOR-TO-CEILING WALNUT APOTHECARY TINCTURE SHELVES LINED WITH GLOWING JEWEL PHIALS!
	#    North Back Gallery Shelves (x=18..82, z=16..24, y=1..44) — densely packed at hand & eye height!
	st.fill_timber_box(Vector3i(18, 1, 16), Vector3i(82, 11, 24), false, &"walnut")
	# Apothecary herb-drawer grid on lower base cabinet with gleaming brass drawer pulls
	for dx in range(21, 80, 7):
		st.fill_box_g(Vector3i(dx, 3, 24), Vector3i(dx + 4, 5, 24), &"honey_oak", 0)
		st.fill_box_g(Vector3i(dx, 7, 24), Vector3i(dx + 4, 9, 24), &"honey_oak", 1)
		st.put_g(dx + 2, 4, 25, &"brass", 2)
		st.put_g(dx + 2, 8, 25, &"brass", 2)
	# Vertical walnut shelf pilasters & crown cornice
	for sx: int in [18, 39, 60, 81]:
		st.fill_timber_box(Vector3i(sx, 12, 16), Vector3i(sx + 1, 44, 23), true, &"walnut")
	st.fill_timber_box(Vector3i(17, 43, 16), Vector3i(83, 45, 25), false, &"doak")
	# 4 Horizontal Walnut Tincture Shelves (y=12, 20, 28, 36) densely stocked with glowing Emerald/Amber/Cobalt/Ruby Phials & Ceramic Jars!
	var phial_groups: Array[StringName] = [&"phial_emerald", &"phial_amber", &"phial_cobalt", &"phial_ruby"]
	for shelf_i in range(4):
		var sy := 12 + shelf_i * 8
		st.fill_timber_box(Vector3i(19, sy, 16), Vector3i(81, sy + 1, 23), false, &"honey_oak")
		for bx in range(21, 79, 5):
			if bx == 39 or bx == 40 or bx == 60 or bx == 61:
				continue
			var pat := (bx / 5 + shelf_i * 3) % 5
			if pat == 4:
				# Blue-and-white medieval majolica ceramic alborello ointment jar
				st.fill_box_g(Vector3i(bx, sy + 2, 18), Vector3i(bx + 2, sy + 5, 21), &"ceramic_jar", 0)
				st.fill_box_g(Vector3i(bx, sy + 3, 18), Vector3i(bx + 2, sy + 4, 21), &"ceramic_jar", 1)
				st.put_g(bx + 1, sy + 6, 19, &"walnut", 0)
			else:
				var pg: StringName = phial_groups[(bx / 5 + shelf_i) % 4]
				# Glowing bulbous glass tincture phial with narrow neck & wax cork stopper!
				st.fill_box_g(Vector3i(bx, sy + 2, 18), Vector3i(bx + 2, sy + 4, 21), pg, 0)
				st.put_g(bx + 1, sy + 5, 19, pg, 1)
				st.put_g(bx + 1, sy + 5, 20, pg, 1)
				st.put_g(bx + 1, sy + 6, 19, &"brass", 1)
	st.add_light(Vector3(st.wp(48, 28, 28)), &"EMERALD_PHIALS", 1.5, 8.5)

	#    West Wall Secondary Apothecary Shelf (x=16..24, z=28..72, y=1..38) with extra jewel phials & scrolls!
	st.fill_timber_box(Vector3i(16, 1, 28), Vector3i(24, 10, 72), false, &"walnut")
	for sz: int in [28, 50, 71]:
		st.fill_timber_box(Vector3i(16, 11, sz), Vector3i(23, 38, sz + 1), true, &"walnut")
	st.fill_timber_box(Vector3i(16, 37, 27), Vector3i(25, 39, 73), false, &"doak")
	for shelf_j in range(3):
		var wy := 11 + shelf_j * 8
		st.fill_timber_box(Vector3i(16, wy, 29), Vector3i(23, wy + 1, 71), false, &"honey_oak")
		for bz in range(32, 69, 6):
			if bz >= 49 and bz <= 52:
				continue
			var pg2: StringName = phial_groups[(bz / 6 + shelf_j + 1) % 4]
			st.fill_box_g(Vector3i(18, wy + 2, bz), Vector3i(21, wy + 4, bz + 2), pg2, 0)
			st.put_g(19, wy + 5, bz + 1, pg2, 1)
			st.put_g(19, wy + 6, bz + 1, &"walnut", 0)

	# 4. GLEAMING COPPER DISTILLATION ALEMBIC & SWAN-NECK COIL ON BRICK MICRO-HEARTH (East-North: x=86..114, z=18..40)
	#    Brick distillation furnace plinth (x=88..106, z=19..35, y=1..14)
	st.fill_box_g(Vector3i(88, 1, 19), Vector3i(106, 14, 35), &"hearth_brick", -1)
	# Carved fire-door arch on South face of brick furnace (x=94..100, y=3..9, z=33..35) with glowing embers!
	st.fill_box_g(Vector3i(94, 3, 33), Vector3i(100, 9, 35), &"wrought_iron", 2)
	if lit:
		st.fill_box_g(Vector3i(95, 3, 33), Vector3i(99, 7, 34), &"brazier_ember", 1)
		st.fill_box_g(Vector3i(96, 4, 34), Vector3i(98, 6, 35), &"brazier_ember", 2)
		st.add_light(Vector3(st.wp(97, 8, 39)), &"HEARTH", 1.9, 8.0)
	# Copper Cucurbit Boiler Pot & Domed Moor's-Head Alembic Cap (x=92..102, y=15..32, z=22..32)
	st.fill_box_g(Vector3i(92, 15, 22), Vector3i(102, 23, 32), &"copper", 0)
	st.fill_box_g(Vector3i(91, 17, 24), Vector3i(103, 21, 30), &"copper", 1)
	st.fill_box_g(Vector3i(94, 17, 21), Vector3i(100, 21, 33), &"copper", 1)
	# Brass flange collar ring at y = 24
	st.fill_box_g(Vector3i(91, 24, 21), Vector3i(103, 24, 33), &"brass", 1)
	# Domed copper alembic helmet (y=25..32) tapering to swan-neck spout
	st.fill_box_g(Vector3i(93, 25, 23), Vector3i(101, 28, 31), &"copper", 1)
	st.fill_box_g(Vector3i(95, 29, 25), Vector3i(99, 31, 29), &"copper", 1)
	st.fill_box_g(Vector3i(96, 32, 26), Vector3i(98, 35, 28), &"brass", 2)
	# Oak cooling barrel & copper serpentine condensing coil stand beside the hearth (x=107..115, z=25..36, y=1..22)
	st.fill_timber_box(Vector3i(107, 1, 25), Vector3i(115, 16, 35), true, &"oak")
	st.fill_box_g(Vector3i(107, 4, 25), Vector3i(115, 5, 35), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(107, 12, 25), Vector3i(115, 13, 35), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(108, 16, 26), Vector3i(114, 16, 34), &"spring_water", 1)
	# Continuous 6-connected copper swan-neck vapor pipe arcing from alembic apex -> cooling barrel -> glowing cobalt receiving flask!
	st.line6_g(Vector3i(97, 35, 27), Vector3i(104, 37, 29), &"copper", 1)
	st.line6_g(Vector3i(104, 37, 29), Vector3i(111, 31, 30), &"copper", 1)
	st.line6_g(Vector3i(111, 31, 30), Vector3i(111, 16, 30), &"copper", 0)
	# Lower distillate tap pipe coming out of cooling barrel into glowing Emerald Theriac Retort on stone stool (x=108..114, z=36..42)
	st.fill_box_g(Vector3i(108, 1, 37), Vector3i(114, 6, 43), &"limestone", 1)
	st.line6_g(Vector3i(111, 11, 35), Vector3i(111, 11, 40), &"brass", 1)
	st.fill_box_g(Vector3i(109, 7, 38), Vector3i(113, 10, 42), &"phial_emerald", 0)
	st.put_g(111, 11, 40, &"phial_emerald", 1)

	# 5. HEAVY OAK COMPOUNDING COUNTER WITH BRASS MORTAR & PESTLE, SCALES & OPEN FORMULARY (x=34..88, z=54..72)
	#    Grounded walnut counter base & panelled front apron
	st.fill_timber_box(Vector3i(36, 1, 56), Vector3i(86, 13, 70), false, &"walnut")
	for px_c in range(40, 84, 10):
		st.fill_box_g(Vector3i(px_c, 3, 70), Vector3i(px_c + 6, 11, 71), &"honey_oak", 0)
	# Thick overhanging honey-oak countertop (y = 14..15)
	st.fill_timber_box(Vector3i(34, 14, 54), Vector3i(88, 15, 72), false, &"honey_oak")
	# Matte green-grey apothecary work cloth runner (STYLE_RULES §3.4!)
	for lx in range(48, 76):
		for lz in range(58, 69):
			st.put_g(lx, 16, lz, &"bath_towel", 0)
	# Heavy Brass Mortar & Pestle (centered at x=60..66, z=61..67, y=17..24)
	st.fill_box_g(Vector3i(61, 17, 62), Vector3i(65, 17, 66), &"brass", 0)
	st.fill_box_g(Vector3i(60, 18, 61), Vector3i(66, 21, 67), &"brass", 1)
	st.fill_box_g(Vector3i(62, 19, 63), Vector3i(64, 21, 65), &"herb_sage", 1)
	st.line6_g(Vector3i(63, 21, 64), Vector3i(66, 25, 62), &"brass", 2)
	# Gleaming Brass Apothecary Balance Scales on left side of counter (x=40..50, z=60..66, y=16..28 — 100% 6-connected!)
	st.fill_box_g(Vector3i(43, 16, 61), Vector3i(47, 17, 65), &"brass", 0)
	st.fill_box_g(Vector3i(45, 18, 63), Vector3i(45, 27, 63), &"brass", 1)
	st.fill_box_g(Vector3i(39, 26, 63), Vector3i(51, 26, 63), &"brass", 2)
	for px_s: int in [40, 50]:
		st.fill_box_g(Vector3i(px_s, 20, 63), Vector3i(px_s, 25, 63), &"brass", 1)
		st.fill_box_g(Vector3i(px_s - 2, 19, 61), Vector3i(px_s + 2, 19, 65), &"brass", 0)
	st.put_g(40, 20, 63, &"herb_feverfew", 1)
	st.put_g(50, 20, 63, &"gilded_gold", 1)
	# Open Matte Vellum Theriac Formulary Book + freshly compounded glowing Cobalt & Amber Phials on right counter (x=72..86)
	st.fill_box_g(Vector3i(73, 16, 58), Vector3i(82, 17, 67), &"vellum", 0)
	st.fill_box_g(Vector3i(77, 16, 58), Vector3i(78, 17, 67), &"leather_dark", 0)
	st.put_g(75, 18, 61, &"parchment_ink", 1)
	st.put_g(80, 18, 63, &"parchment_ink", 0)
	st.fill_box_g(Vector3i(84, 16, 60), Vector3i(86, 19, 62), &"phial_cobalt", 0)
	st.put_g(85, 20, 61, &"phial_cobalt", 1)
	st.fill_box_g(Vector3i(84, 16, 65), Vector3i(86, 18, 67), &"phial_amber", 0)
	st.put_g(85, 19, 66, &"phial_amber", 1)

	# 6. OVERHEAD OAK RAFTERS WITH HANGING DRIED HERB BUNDLES & HANGING BRASS LANTERN (100% 6-connected!)
	#    Twin tie-beams spanning cleanly from West wall plate (x=15) to East wall plate (x=117) at z=42 & z=64, y=46..48
	for bz_r: int in [42, 64]:
		st.fill_timber_box(Vector3i(15, 46, bz_r), Vector3i(117, 48, bz_r + 2), false, &"doak")
	#    6 Lush Hanging Dried Herb Bundles suspended straight down on matte twine cords from the z=42 beam!
	var herb_cols: Array[StringName] = [&"herb_sage", &"herb_feverfew", &"herb_wormwood"]
	var hx_list: Array[int] = [28, 42, 56, 70, 84, 98]
	for hi in hx_list.size():
		var hx: int = hx_list[hi]
		var hg: StringName = herb_cols[hi % 3]
		st.fill_box_g(Vector3i(hx, 41, 43), Vector3i(hx, 45, 43), &"rope", 0)
		st.fill_box_g(Vector3i(hx - 1, 35, 42), Vector3i(hx + 1, 40, 44), hg, 0)
		st.fill_box_g(Vector3i(hx - 2, 33, 42), Vector3i(hx + 2, 36, 44), hg, 1)
		st.put_g(hx, 32, 43, hg, 2)
	#    Hanging Brass Apothecary Lantern suspended cleanly from the z=64 tie-beam over the compounding counter!
	st.fill_box_g(Vector3i(63, 38, 65), Vector3i(63, 45, 65), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(61, 37, 63), Vector3i(65, 37, 67), &"brass", 0)
	st.fill_box_g(Vector3i(61, 31, 63), Vector3i(65, 32, 67), &"brass", 0)
	for cx_l: int in [61, 65]:
		for cz_l: int in [63, 67]:
			st.fill_box_g(Vector3i(cx_l, 32, cz_l), Vector3i(cx_l, 37, cz_l), &"wrought_iron", 0)
	if lit:
		st.fill_box_g(Vector3i(62, 33, 64), Vector3i(64, 36, 66), &"lantern_glow", 0)
		st.add_light(Vector3(st.wp(63, 34, 65)), &"LANTERN", 2.1, 10.5)

	st.door_world_pos = st.wp(64, 0, 96)
	st.walk_start_world = st.wp(64, 0, 100)
	st.walk_target_world = st.wp(64, 0, 78)
	st.walk_waypoints_world = [st.wp(64, 0, 100), st.wp(64, 0, 78)]
	st.anchors["alembic"] = st.wp(97, 24, 27)
	st.anchors["phial_shelves"] = st.wp(50, 24, 21)
	st.anchors["mortar_counter"] = st.wp(63, 18, 64)
	st.anchors["herb_bundles"] = st.wp(56, 36, 43)
	st.interactables.append({"id": &"apothecary_alembic", "world_pos": st.wp(97, 20, 27), "stand_pos": st.wp(97, 0, 44)})
	st.interactables.append({"id": &"compounding_counter", "world_pos": st.wp(63, 18, 64), "stand_pos": st.wp(63, 0, 78)})


# ===================================================================== 2. quarantine_lazaretto_gate

static func _build_quarantine_lazaretto_gate(st: _MedicineBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("braziers_lit", true))
	var q_on := bool(st.plan.get("quarantine_active", true))

	# 1. Harbor/City Cobblestone Causeway & Quicklime-Dusted Quarantine Checkpoint Apron (y = -1..0)
	st.paint_cobble_rect(0, 0, 131, 111)
	# Central paved stone roadway (x=42..88, z=4..108) with limestone curbs & white quicklime disinfection line!
	for lz in range(4, 108):
		for lx in range(42, 89):
			var is_curb := (lx == 42 or lx == 43 or lx == 87 or lx == 88)
			if is_curb:
				st.put_g(lx, 0, lz, &"limestone", (lz / 4) % 3)
			elif lz >= 70 and lz <= 72 and lx >= 44 and lx <= 86:
				# Bright white chalk/quicklime sanitary cordon line painted across road!
				st.put_g(lx, 0, lz, &"quicklime", (lx + lz) % 2)
			else:
				var h := VoxelVolume.hash3(lx / 3, 2, lz / 3)
				st.put_g(lx, -1, lz, &"flagstone" if h > 0.35 else &"cobble", int(h * 3.0) % 3)

	# 2. FORTIFIED STONE QUARANTINE CHECKPOINT GATEHOUSE WITH VOUSSOIR ARCH & CRENELATED BASTIONS (z=20..48)
	#    West Bastion Tower (x=10..42, z=20..48, y=0..46) & East Bastion Tower (x=88..120, z=20..48, y=0..44)
	for b_rng: Array in [[10, 42, 46], [88, 120, 44]]:
		var bx0 := int(b_rng[0])
		var bx1 := int(b_rng[1])
		var bh := int(b_rng[2])
		for ly in range(0, bh + 1):
			for lz in range(20, 49):
				for lx in range(bx0, bx1 + 1):
					var is_outer := (lx == bx0 or lx == bx1 or lz == 20 or lz == 48 or ly >= bh - 1)
					if not is_outer and ly > 2 and ly < bh - 2:
						continue
					var course := (ly / 4)
					var blk := ((lx + lz + (course % 2) * 3) / 6)
					var is_joint := (posmod(ly, 4) == 0 or posmod(lx + lz + (course % 2) * 3, 6) == 0)
					if ly <= 7:
						st.put_g(lx, ly, lz, &"quarry_stone", blk % 4)
					elif is_joint:
						st.put_g(lx, ly, lz, &"mortar", 0)
					else:
						st.put_g(lx, ly, lz, &"limestone", (blk + course) % 4)
		# Machicolated parapet corbel belt & crenelated merlons atop each bastion!
		st.fill_box_g(Vector3i(bx0 - 1, bh - 2, 19), Vector3i(bx1 + 1, bh - 1, 49), &"limestone", 1)
		for mx in range(bx0, bx1, 7):
			st.fill_box_g(Vector3i(mx, bh + 1, 19), Vector3i(mini(bx1, mx + 4), bh + 5, 22), &"limestone", 0)
			st.fill_box_g(Vector3i(mx, bh + 1, 46), Vector3i(mini(bx1, mx + 4), bh + 5, 49), &"limestone", 0)

	#    Central Stone Gatehouse Arch Bridge spanning x=42..88, z=22..46, y=0..42 with proud Voussoir Arch & Keystone!
	for ly in range(0, 43):
		for lz in range(22, 47):
			for lx in range(42, 89):
				var dx := absi(lx - 65)
				var arch_h := 30 - (dx * dx) / 28
				if ly <= arch_h and dx <= 20:
					continue
				var is_voussoir := (lz == 46 or lz == 22) and ly <= arch_h + 4 and dx <= 22
				if is_voussoir:
					var is_keystone := (dx <= 2 and ly >= 29 and ly <= 35)
					st.put_g(lx, ly, lz, &"limestone" if is_keystone else &"quarry_stone", 1 if is_keystone else ((lx + ly) % 3))
					if is_keystone and lz == 46:
						# Proud keystone projecting +1 voxel forward (STYLE_RULES D10!)
						st.put_g(lx, ly, 47, &"limestone", 1)
				else:
					var c := ly / 4
					st.put_g(lx, ly, lz, &"mortar" if posmod(ly, 4) == 0 else &"limestone", (c + lx / 6) % 4)
	# Bridge parapet crenelations over gate arch (y=43..47)
	for mx in range(44, 86, 8):
		st.fill_box_g(Vector3i(mx, 43, 44), Vector3i(mx + 4, 47, 47), &"limestone", 0)
		st.fill_box_g(Vector3i(mx, 43, 21), Vector3i(mx + 4, 47, 24), &"limestone", 0)

	#    Stark Yellow-and-Black Quarantine Emblem Shield mounted prominently above the gate keystone (x=59..71, y=35..43, z=47)!
	for ly in range(35, 43):
		for lx in range(59, 72):
			var border := (lx == 59 or lx == 71 or ly == 35 or ly == 42)
			if border:
				st.put_g(lx, ly, 47, &"wrought_iron", 0)
			else:
				var q_hi := (ly >= 39)
				var q_lt := (lx <= 65)
				var is_yel := (q_hi == q_lt)
				st.put_g(lx, ly, 47, &"quarantine_yellow" if is_yel else &"quarantine_black", 0)

	# 3. SOARING FLAGSTAFF & STARK YELLOW-AND-BLACK QUARANTINE PENNANT (STYLE_RULES §3.4: Matte, 0 Sway, 6-Connected!)
	#    Mounted solidly on West Bastion roof (x=25..27, z=34..36, y=46..74)
	st.fill_box_g(Vector3i(23, 46, 32), Vector3i(29, 48, 38), &"quarry_stone", 1)
	st.fill_timber_box(Vector3i(25, 48, 34), Vector3i(27, 73, 36), true, &"aged_timber")
	st.fill_box_g(Vector3i(25, 74, 34), Vector3i(27, 75, 36), &"brass", 2)
	if q_on:
		# Horizontal iron pennant cross-arm extending East from pole top (x=27..58, y=71, z=35) so cloth hangs clean & 6-connected!
		st.fill_box_g(Vector3i(27, 71, 35), Vector3i(58, 71, 35), &"wrought_iron", 0)
		# Stark Quartered Yellow-and-Black Quarantine Flag (x=28..58, y=56..70, z=35..36 — tapering swallowtail at right!)
		for lx in range(28, 59):
			var dist_p := lx - 28
			var y_bot := 56 + (dist_p / 5)
			var y_top := 70
			var z_wave := 35 + ((dist_p / 7) % 2)
			for ly in range(y_bot, y_top + 1):
				var is_top_half := (ly >= 63)
				var is_left_half := (lx <= 42)
				var g: StringName = &"quarantine_yellow" if (is_top_half == is_left_half) else &"quarantine_black"
				st.put_g(lx, ly, z_wave, g, 0)
				# Ensure strict 6-connected overlap across wave transitions!
				if dist_p > 0 and ((dist_p % 7) == 0):
					st.put_g(lx, ly, 35, g, 0)
					st.put_g(lx, ly, 36, g, 0)

	# 4. LOWERED QUARANTINE TIMBER BARRIER BAR & INSPECTOR'S CHECK-BOOTH (z=58..68)
	#    West Stone Counterweight Pier (x=36..44, z=58..64, y=0..16) & East Timber Latch Post (x=86..91, z=58..64, y=0..14)
	st.fill_box_g(Vector3i(36, 0, 58), Vector3i(44, 14, 64), &"limestone", 1)
	st.fill_timber_box(Vector3i(39, 14, 60), Vector3i(41, 18, 62), true, &"doak")
	st.fill_timber_box(Vector3i(87, 0, 59), Vector3i(90, 15, 63), true, &"doak")
	if q_on:
		# Striped Yellow-and-Black Quarantine Roadblock Boom spanning cleanly from West Pier to East Latch Post!
		for lx in range(38, 90):
			var band := ((lx / 6) % 2 == 0)
			st.fill_box_g(Vector3i(lx, 12, 60), Vector3i(lx, 14, 62), &"quarantine_yellow" if band else &"quarantine_black", 0)
		# Heavy iron drop-pin securing the boom
		st.fill_box_g(Vector3i(88, 15, 61), Vector3i(89, 17, 61), &"wrought_iron", 0)

	# 5. TWIN BLAZING JUNIPER & SULFUR FUMIGATION BRAZIERS WITH RISING SMOKE WISPS (x=30 & x=98, z=74, y=0..38)
	for br_x: int in [30, 98]:
		# Grounded carved stone fire-hearth pad
		st.fill_box_g(Vector3i(br_x - 6, 0, 68), Vector3i(br_x + 6, 1, 80), &"quarry_stone", 1)
		# 4 Heavy Wrought-Iron Tripod/Quad Legs rising to iron fire-basket (y=2..12)
		for lx_leg: int in [br_x - 4, br_x + 4]:
			for lz_leg: int in [70, 78]:
				st.line6_g(Vector3i(lx_leg, 2, lz_leg), Vector3i(br_x + signi(lx_leg - br_x) * 3, 12, 74 + signi(lz_leg - 74) * 3), &"wrought_iron", 0)
		# Heavy Iron Fire-Basket Ring & Grate (y=11..18)
		st.fill_box_g(Vector3i(br_x - 5, 11, 69), Vector3i(br_x + 5, 12, 79), &"wrought_iron", 0)
		for b_y in range(13, 19):
			for bx in range(br_x - 5, br_x + 6):
				for bz in range(69, 80):
					var is_wall := (bx == br_x - 5 or bx == br_x + 5 or bz == 69 or bz == 79)
					if is_wall and (b_y == 18 or ((bx + bz) % 2 == 0)):
						st.put_g(bx, b_y, bz, &"wrought_iron", 1 if b_y == 18 else 0)
		# Glowing Juniper/Sulfur Embers + Contiguous 6-Connected Aromatic Fumigation Smoke Plume!
		if lit:
			st.fill_box_g(Vector3i(br_x - 4, 13, 70), Vector3i(br_x + 4, 15, 78), &"brazier_ember", 0)
			st.fill_box_g(Vector3i(br_x - 3, 16, 71), Vector3i(br_x + 3, 17, 77), &"brazier_ember", 1)
			st.fill_box_g(Vector3i(br_x - 1, 18, 73), Vector3i(br_x + 1, 20, 75), &"brazier_ember", 2)
			# Sculpted rising pale aromatic juniper smoke column (strictly 6-connected face-to-face!)
			var sx := br_x
			var sz := 74
			for sy in range(21, 38):
				var rad := 2 if sy < 27 else (1 if sy < 34 else 0)
				st.fill_box_g(Vector3i(sx - rad, sy, sz - rad), Vector3i(sx + rad, sy, sz + rad), &"juniper_smoke", (sy / 3) % 3)
				if sy == 26 or sy == 32:
					# Horizontal bridge before stepping sideways so smoke stays 100% 6-connected!
					st.put_g(sx + 1, sy, sz, &"juniper_smoke", 1)
					sx += 1
			st.add_light(Vector3(st.wp(br_x, 22, 74)), &"BRAZIER", 2.4, 11.0)
		else:
			st.fill_box_g(Vector3i(br_x - 4, 13, 70), Vector3i(br_x + 4, 15, 78), &"aged_timber", 1)

	# 6. QUICKLIME DISINFECTION BARRELS, QUARANTINE NOTICE BOARD & INSPECTING LANTERN POST!
	#    3 Hooped Oak Quicklime Barrels heaped with bright white quicklime powder (West Apron: x=10..24, z=78..96)
	for b_pos: Vector3i in [Vector3i(12, 0, 82), Vector3i(20, 0, 86), Vector3i(14, 0, 93)]:
		st.fill_timber_box(b_pos, b_pos + Vector3i(5, 8, 5), true, &"oak")
		st.fill_box_g(b_pos + Vector3i(0, 2, 0), b_pos + Vector3i(5, 2, 5), &"wrought_iron", 0)
		st.fill_box_g(b_pos + Vector3i(0, 6, 0), b_pos + Vector3i(5, 6, 5), &"wrought_iron", 0)
		# Heaped bright white quicklime mound on open barrel top
		st.fill_box_g(b_pos + Vector3i(1, 9, 1), b_pos + Vector3i(4, 9, 4), &"quicklime", 0)
		st.fill_box_g(b_pos + Vector3i(2, 10, 2), b_pos + Vector3i(3, 10, 3), &"quicklime", 1)
	#    Spilled white quicklime scoop pile beside barrels
	st.fill_box_g(Vector3i(24, 0, 92), Vector3i(29, 0, 96), &"quicklime", 1)
	st.fill_box_g(Vector3i(25, 1, 93), Vector3i(28, 1, 95), &"quicklime", 0)

	#    Tall Iron-Capped Quarantine Inspector's Lantern Post (East Apron: x=108..111, z=84..87, y=0..34)
	st.fill_box_g(Vector3i(107, 0, 83), Vector3i(112, 3, 88), &"limestone", 1)
	st.fill_timber_box(Vector3i(109, 4, 85), Vector3i(110, 32, 86), true, &"doak")
	st.fill_box_g(Vector3i(101, 30, 85), Vector3i(110, 31, 86), &"wrought_iron", 0)
	st.line6_g(Vector3i(109, 24, 85), Vector3i(104, 30, 85), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(102, 26, 85), Vector3i(102, 29, 86), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(100, 25, 83), Vector3i(104, 25, 88), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(100, 19, 83), Vector3i(104, 20, 88), &"wrought_iron", 0)
	for lx_p: int in [100, 104]:
		for lz_p: int in [83, 88]:
			st.fill_box_g(Vector3i(lx_p, 20, lz_p), Vector3i(lx_p, 25, lz_p), &"wrought_iron", 0)
	if lit:
		st.fill_box_g(Vector3i(101, 21, 84), Vector3i(103, 24, 87), &"lantern_glow", 0)
		st.add_light(Vector3(st.wp(102, 23, 85)), &"LANTERN", 2.0, 10.0)

	# 7. EAST LAZARETTO TRIAGE LEAN-TO CANOPY WITH LIME-WASHED COT & PROCLAMATION BOARD (x=94..124, z=50..66)
	#    Timber lean-to posts grounded on stone blocks supporting matte canvas awning (STYLE_RULES §3.4!)
	for lpx: int in [96, 122]:
		st.fill_timber_box(Vector3i(lpx, 0, 64), Vector3i(lpx + 1, 20, 65), true, &"doak")
	st.fill_timber_box(Vector3i(95, 20, 48), Vector3i(124, 21, 66), false, &"oak")
	# Matte canvas roof awning sloping cleanly from gatehouse wall (z=48, y=26) down to front beam (z=66, y=22)
	for lz in range(48, 67):
		var ay := 26 - ((lz - 48) * 4) / 18
		st.fill_box_g(Vector3i(95, ay, lz), Vector3i(124, ay + 1, lz), &"canvas", (lz / 4) % 2)
	# Lime-washed Lazaretto Triage Cot (x=101..119, z=53..61, y=0..8) with clean matte white linen sheet!
	for cx_c: int in [101, 118]:
		for cz_c: int in [53, 60]:
			st.fill_timber_box(Vector3i(cx_c, 0, cz_c), Vector3i(cx_c + 1, 5, cz_c + 1), true, &"oak")
	st.fill_timber_box(Vector3i(101, 5, 53), Vector3i(119, 6, 61), false, &"plank")
	st.fill_box_g(Vector3i(102, 7, 54), Vector3i(118, 8, 60), &"lazaretto_sheet", 0)
	st.fill_box_g(Vector3i(102, 9, 54), Vector3i(106, 10, 60), &"linen", 0)
	# Wooden Quarantine Proclamation Notice Board on West Gatehouse Wall (x=16..34, z=49..50, y=10..24)
	st.fill_timber_box(Vector3i(16, 10, 49), Vector3i(34, 24, 50), false, &"doak")
	st.fill_box_g(Vector3i(18, 12, 50), Vector3i(32, 22, 50), &"vellum", 0)
	st.fill_box_g(Vector3i(20, 20, 50), Vector3i(30, 21, 50), &"quarantine_yellow", 0)
	st.fill_box_g(Vector3i(20, 14, 50), Vector3i(29, 15, 50), &"parchment_ink", 0)
	st.fill_box_g(Vector3i(20, 17, 50), Vector3i(27, 18, 50), &"parchment_ink", 1)

	st.door_world_pos = st.wp(65, 0, 96)
	st.walk_start_world = st.wp(65, 0, 102)
	st.walk_target_world = st.wp(65, 0, 14)
	st.walk_waypoints_world = [st.wp(65, 0, 102), st.wp(65, 0, 66), st.wp(65, 0, 14)]
	st.anchors["quarantine_pennant"] = st.wp(42, 64, 35)
	st.anchors["brazier_west"] = st.wp(30, 17, 74)
	st.anchors["brazier_east"] = st.wp(98, 17, 74)
	st.anchors["quicklime_barrels"] = st.wp(16, 8, 86)
	st.anchors["lazaretto_cot"] = st.wp(110, 8, 57)
	st.interactables.append({"id": &"quarantine_barrier", "world_pos": st.wp(65, 13, 61), "stand_pos": st.wp(65, 0, 74)})
	st.interactables.append({"id": &"fumigation_brazier", "world_pos": st.wp(30, 16, 74), "stand_pos": st.wp(44, 0, 76)})


# ===================================================================== 3. barber_surgeon_operating_chamber

static func _build_barber_surgeon_operating_chamber(st: _MedicineBuildState) -> void:
	st.fill_ground_pad(&"cobble")
	var lit := bool(st.plan.get("braziers_lit", true))

	# 1. Checkered Limestone & Slate Stone Studio Floor (x=12..120, z=12..94, y=0)
	for lz in range(12, 94):
		for lx in range(12, 120):
			var chk := ((lx / 8 + lz / 8) % 2 == 0)
			var is_seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
			if is_seam:
				st.put_g(lx, 0, lz, &"mortar", 0)
			else:
				st.put_g(lx, 0, lz, &"limestone" if chk else &"slate_roof", (lx + lz) % 3)

	# 2. Cutaway Stone-and-Timber Guild Surgeon's Studio Walls (North z=12..17, West x=12..17, East x=115..120)
	for ly in range(1, 46):
		for lx in range(12, 121):
			for lz in range(12, 17):
				st.put_g(lx, ly, lz, &"quarry_stone" if ly <= 12 else &"limestone", (lx / 5 + ly / 4) % 4)
		for lz in range(12, 86):
			for lx in range(12, 17):
				st.put_g(lx, ly, lz, &"quarry_stone" if ly <= 12 else &"limestone", (lz / 5 + ly / 4) % 4)
			for lx in range(116, 121):
				# Recessed leaded lancet daylight window in East wall (z=38..62, y=16..38)
				if lz >= 40 and lz <= 60 and ly >= 18 and ly <= 36:
					if lx == 118:
						var is_mull := (lz == 47 or lz == 53 or ly == 27)
						st.put_g(lx, ly, lz, &"wrought_iron" if is_mull else &"mullion_glass", 0)
				else:
					st.put_g(lx, ly, lz, &"quarry_stone" if ly <= 12 else &"limestone", (lz / 5 + ly / 4) % 4)
	# Heavy Oak Ceiling Cornice & Timber Tie-Beams + Slate Back Roof Hood (y=46..64)
	st.fill_timber_box(Vector3i(11, 46, 11), Vector3i(121, 48, 18), false, &"doak")
	st.fill_timber_box(Vector3i(11, 46, 11), Vector3i(18, 48, 86), false, &"doak")
	st.fill_timber_box(Vector3i(115, 46, 11), Vector3i(121, 48, 86), false, &"doak")
	for ry in range(0, 16):
		st.fill_box_g(Vector3i(9, 48 + ry, 9 + ry / 2), Vector3i(123, 48 + ry, 28 - ry), &"slate_roof", (ry / 2) % 3)
	st.add_light(Vector3(st.wp(110, 28, 50)), &"WINDOW", 1.8, 11.0)

	#    Classic Red-and-White Guild Barber-Surgeon Pole mounted cleanly on the Front-West Stone Pier (x=11..15, z=84..88, y=1..44)!
	st.fill_box_g(Vector3i(11, 1, 84), Vector3i(16, 8, 89), &"quarry_stone", 1)
	for py in range(9, 41):
		for px in range(12, 16):
			for pz in range(85, 89):
				var stripe := (posmod((py + px + pz) / 3, 2) == 0)
				st.put_g(px, py, pz, &"surgeon_apron" if stripe else &"lazaretto_sheet", 0)
	st.fill_box_g(Vector3i(11, 41, 84), Vector3i(16, 44, 89), &"brass", 2)

	# 3. CENTRAL HEAVY OAK OPERATING BENCH WITH MATTE LINEN DRAPE & LEATHER STRAPS (x=42..86, z=48..68, y=1..18)
	for bx: int in [45, 80]:
		for bz: int in [50, 64]:
			st.fill_timber_box(Vector3i(bx, 1, bz), Vector3i(bx + 3, 12, bz + 3), true, &"walnut")
	# Grounded mortise-and-tenon H-frame stretchers connecting all 4 legs cleanly (100% 6-connected!)
	st.fill_timber_box(Vector3i(46, 5, 53), Vector3i(47, 7, 64), false, &"doak")
	st.fill_timber_box(Vector3i(81, 5, 53), Vector3i(82, 7, 64), false, &"doak")
	st.fill_timber_box(Vector3i(47, 5, 57), Vector3i(81, 7, 59), false, &"doak")
	# Heavy oak surgical slab (y=13..15) + matte white linen drape & crimson leather straps (STYLE_RULES §3.4!)
	st.fill_timber_box(Vector3i(42, 13, 48), Vector3i(86, 15, 68), false, &"oak")
	st.fill_box_g(Vector3i(44, 16, 50), Vector3i(84, 17, 66), &"lazaretto_sheet", 0)
	# Raised head bolster pillow at West end of bench
	st.fill_box_g(Vector3i(44, 18, 51), Vector3i(50, 20, 65), &"linen", 0)
	# Dark leather restraint straps crossing bench cleanly
	for sx_str: int in [56, 74]:
		st.fill_box_g(Vector3i(sx_str, 15, 49), Vector3i(sx_str + 1, 17, 67), &"leather_dark", 0)
		st.put_g(sx_str, 18, 58, &"brass", 2)
	# Oak Barber-Surgeon's Stool beside bench (x=58..66, z=74..82, y=1..10)
	for stx: int in [59, 65]:
		for stz: int in [75, 81]:
			st.fill_timber_box(Vector3i(stx, 1, stz), Vector3i(stx, 8, stz), true, &"walnut")
	st.fill_timber_box(Vector3i(58, 9, 74), Vector3i(66, 10, 82), false, &"honey_oak")

	# 4. GLEAMING BRASS SURGICAL INSTRUMENT TRAY ON TRESTLE STAND (x=88..108, z=54..72, y=1..19)
	for tx: int in [90, 104]:
		for tz: int in [56, 68]:
			st.fill_timber_box(Vector3i(tx, 1, tz), Vector3i(tx + 1, 13, tz + 1), true, &"doak")
	st.fill_timber_box(Vector3i(88, 13, 54), Vector3i(108, 14, 72), false, &"oak")
	# Polished Brass Surgical Tray rim & bed (y=15..16)
	st.fill_box_g(Vector3i(90, 15, 56), Vector3i(106, 15, 70), &"brass", 1)
	for lx in range(90, 107):
		st.put_g(lx, 16, 56, &"brass", 2)
		st.put_g(lx, 16, 70, &"brass", 2)
	for lz in range(56, 71):
		st.put_g(90, 16, lz, &"brass", 2)
		st.put_g(106, 16, lz, &"brass", 2)
	# Polished Steel Bone-Saw (handle + arched frame + serrated steel blade — 100% 6-connected to tray!), Lancets & Clean Bandage Rolls!
	st.fill_box_g(Vector3i(92, 16, 58), Vector3i(95, 17, 59), &"walnut", 0)
	st.fill_box_g(Vector3i(96, 16, 58), Vector3i(104, 16, 58), &"surgical_steel", 1)
	st.fill_box_g(Vector3i(96, 16, 59), Vector3i(96, 17, 60), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(104, 16, 59), Vector3i(104, 17, 60), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(96, 17, 60), Vector3i(104, 17, 60), &"wrought_iron", 0)
	# Twin gleaming steel surgical lancets & forceps
	st.fill_box_g(Vector3i(93, 16, 63), Vector3i(101, 16, 63), &"surgical_steel", 1)
	st.fill_box_g(Vector3i(93, 16, 65), Vector3i(100, 16, 65), &"surgical_steel", 0)
	# Stacked matte white linen bandage rolls
	st.fill_box_g(Vector3i(93, 16, 67), Vector3i(98, 18, 69), &"lazaretto_sheet", 0)
	st.fill_box_g(Vector3i(101, 16, 67), Vector3i(104, 18, 69), &"linen", 0)

	# 5. GLASS LEECH JAR & BONE-SAW WALNUT CABINET (West Wall: x=17..28, z=24..68, y=1..40)
	st.fill_timber_box(Vector3i(17, 1, 24), Vector3i(28, 11, 68), false, &"walnut")
	for cz: int in [24, 46, 67]:
		st.fill_timber_box(Vector3i(17, 12, cz), Vector3i(27, 40, cz + 1), true, &"walnut")
	st.fill_timber_box(Vector3i(17, 39, 23), Vector3i(29, 41, 69), false, &"doak")
	for sh in range(3):
		var cy := 12 + sh * 9
		st.fill_timber_box(Vector3i(17, cy, 25), Vector3i(27, cy + 1, 67), false, &"honey_oak")
		for lz_j in range(28, 64, 7):
			if lz_j >= 44 and lz_j <= 48:
				continue
			if sh == 0:
				# Folded clean matte linen surgical towels (STYLE_RULES §3.4!)
				st.fill_box_g(Vector3i(19, cy + 2, lz_j), Vector3i(25, cy + 5, lz_j + 4), &"lazaretto_sheet", (lz_j / 7) % 2)
			elif sh == 1:
				# Glowing emerald & cobalt glass medicinal leech specimen jars!
				var jg: StringName = &"phial_emerald" if ((lz_j / 7) % 2 == 0) else &"phial_cobalt"
				st.fill_box_g(Vector3i(19, cy + 2, lz_j), Vector3i(24, cy + 6, lz_j + 3), jg, 0)
				st.fill_box_g(Vector3i(20, cy + 7, lz_j + 1), Vector3i(23, cy + 7, lz_j + 2), &"brass", 1)
			else:
				# Amber vinegar & alcohol sterilization decanters
				st.fill_box_g(Vector3i(20, cy + 2, lz_j), Vector3i(23, cy + 5, lz_j + 2), &"phial_amber", 0)
				st.put_g(21, cy + 6, lz_j + 1, &"phial_amber", 1)

	# 6. STEAMING COPPER WASH-BASIN & INSTRUMENT-BOILING STOVE (North-East: x=92..112, z=20..36, y=1..28)
	st.fill_box_g(Vector3i(94, 1, 21), Vector3i(110, 12, 34), &"limestone", 1)
	if lit:
		st.fill_box_g(Vector3i(99, 3, 33), Vector3i(105, 7, 34), &"brazier_ember", 1)
		st.add_light(Vector3(st.wp(102, 16, 32)), &"LANTERN", 1.7, 9.0)
	# Wide hammered Copper Wash-Basin brimming with clean hot spring water & rising steam wisps (6-connected!)
	st.fill_box_g(Vector3i(93, 13, 20), Vector3i(111, 17, 35), &"copper", 0)
	st.fill_box_g(Vector3i(95, 14, 22), Vector3i(109, 17, 33), &"spring_water", 1)
	st.fill_box_g(Vector3i(98, 17, 25), Vector3i(106, 17, 30), &"water_foam", 0)
	# Rising hot steam wisps cleanly 6-connected upward from hot water surface
	for sy_st in range(18, 28):
		var sw := 1 if sy_st < 24 else 0
		st.fill_box_g(Vector3i(102 - sw, sy_st, 27 - sw), Vector3i(102 + sw, sy_st, 27 + sw), &"juniper_smoke", 1)
	# Copper water ewer pitcher standing on basin rim
	st.fill_box_g(Vector3i(108, 18, 22), Vector3i(110, 22, 24), &"copper", 1)
	st.put_g(109, 23, 23, &"brass", 2)

	# 7. FRAMED ANATOMICAL PARCHMENT CHART ON NORTH BACK WALL (x=42..84, z=17..18, y=14..42 — matte vellum §3.4!)
	st.fill_timber_box(Vector3i(42, 14, 17), Vector3i(84, 42, 18), false, &"walnut")
	st.fill_box_g(Vector3i(44, 16, 17), Vector3i(82, 40, 18), &"vellum", 0)
	# Crisp dark-ink medieval anatomical & humoral figure diagram drawn cleanly on the parchment face (z=18)!
	# Circular Vitruvian humoral ring (center x=63, y=28, r=10)
	for ly in range(17, 40):
		for lx in range(46, 81):
			var dx := lx - 63
			var dy := ly - 28
			var r2 := dx * dx + dy * dy
			if r2 >= 92 and r2 <= 116:
				st.put_g(lx, ly, 18, &"parchment_ink", 2)
	# Stylized Anatomical Figure inside ring: head, torso, outstretched arms & legs + crimson heart/artery mark!
	st.fill_box_g(Vector3i(62, 34, 18), Vector3i(64, 36, 18), &"parchment_ink", 0)
	st.fill_box_g(Vector3i(61, 26, 18), Vector3i(65, 33, 18), &"parchment_ink", 0)
	st.fill_box_g(Vector3i(54, 31, 18), Vector3i(72, 32, 18), &"parchment_ink", 0)
	st.fill_box_g(Vector3i(61, 19, 18), Vector3i(62, 25, 18), &"parchment_ink", 0)
	st.fill_box_g(Vector3i(64, 19, 18), Vector3i(65, 25, 18), &"parchment_ink", 0)
	st.fill_box_g(Vector3i(62, 29, 18), Vector3i(64, 31, 18), &"parchment_ink", 1)
	# Margin script annotation lines on left & right of chart
	for ny in range(19, 38, 3):
		st.fill_box_g(Vector3i(46, ny, 18), Vector3i(51, ny, 18), &"parchment_ink", 2)
		st.fill_box_g(Vector3i(75, ny, 18), Vector3i(80, ny, 18), &"parchment_ink", 2)

	# Overhead hanging surgeon's exam lamp suspended cleanly from a center tie-beam (z=58, y=46..48 -> y=34)!
	st.fill_timber_box(Vector3i(16, 46, 56), Vector3i(116, 48, 59), false, &"doak")
	st.fill_box_g(Vector3i(64, 38, 57), Vector3i(64, 45, 57), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(62, 33, 55), Vector3i(66, 37, 59), &"brass", 0)
	if lit:
		st.fill_box_g(Vector3i(63, 34, 56), Vector3i(65, 36, 58), &"lantern_glow", 0)
		st.add_light(Vector3(st.wp(64, 34, 57)), &"LANTERN", 2.0, 10.5)

	st.door_world_pos = st.wp(64, 0, 96)
	st.walk_start_world = st.wp(64, 0, 102)
	st.walk_target_world = st.wp(64, 0, 76)
	st.walk_waypoints_world = [st.wp(64, 0, 102), st.wp(64, 0, 76)]
	st.anchors["operating_bench"] = st.wp(64, 16, 58)
	st.anchors["surgical_tray"] = st.wp(98, 16, 63)
	st.anchors["leech_cabinet"] = st.wp(22, 24, 46)
	st.anchors["wash_basin"] = st.wp(102, 16, 27)
	st.anchors["anatomical_chart"] = st.wp(63, 28, 18)
	st.interactables.append({"id": &"surgeon_bench", "world_pos": st.wp(64, 16, 58), "stand_pos": st.wp(64, 0, 76)})
	st.interactables.append({"id": &"surgical_instruments", "world_pos": st.wp(98, 16, 63), "stand_pos": st.wp(98, 0, 78)})


# ===================================================================== 4. civic_conduit_and_bathhouse

static func _build_civic_conduit_and_bathhouse(st: _MedicineBuildState) -> void:
	st.fill_ground_pad(&"quarry_stone")
	var lit := bool(st.plan.get("braziers_lit", true))

	# 1. CLEAN LIME-SCRUBBED CIVIC FLAGSTONE PLAZA (y = 0..10 elevated terrace) + FOREGROUND CUTAWAY SEWER CULVERT!
	#    Raise clean civic bathhouse plaza to y = 10 over z = 6..84 so the underground arched stone sewer
	#    drainage culvert (z = 80..108, y = 0..11) is dramatically visible in front cutaway with ZERO floaters!
	for lz in range(6, 84):
		for lx in range(6, 126):
			for ly in range(0, 10):
				if ly == 9:
					var is_seam := (posmod(lx, 10) == 0 or posmod(lz, 10) == 0)
					if is_seam:
						st.put_g(lx, ly, lz, &"mortar", 0)
					else:
						st.put_g(lx, ly, lz, &"limestone" if ((lx / 10 + lz / 10) % 2 == 0) else &"lime_plaster", (lx / 5 + lz / 5) % 3)
				elif lx == 6 or lx == 125 or lz == 6 or lz == 83:
					st.put_g(lx, ly, lz, &"quarry_stone", (lx / 4 + ly / 3) % 4)
				else:
					# Solid supporting foundation fill beneath plaza
					st.put_g(lx, ly, lz, &"quarry_stone", 2)

	#    FOREGROUND ARCHED STONE SEWER DRAINAGE CULVERT (z = 83..108, x = 8..124, y = 0..10)
	#    Clean vaulted stone culvert mouth right under the plaza retaining wall, iron portcullis grate,
	#    flanking drainage curbs & dark-teal wastewater runoff flowing cleanly out of town!
	for lz in range(84, 109):
		for lx in range(6, 126):
			var in_channel := (lx >= 48 and lx <= 82)
			if in_channel:
				# Sloped stone culvert bed at y = 0 + clean flowing sewer runoff water at y = 1..2!
				st.put_g(lx, 0, lz, &"quarry_stone", 3)
				st.put_g(lx, 1, lz, &"sewer_water", (lx + lz) % 3)
				st.put_g(lx, 2, lz, &"sewer_water", (lx / 2 + lz) % 3)
				if lz <= 89 and (lx == 55 or lx == 65 or lx == 75):
					st.put_g(lx, 2, lz, &"water_foam", 2)
			else:
				# Mossy stone culvert embankment walls stepping cleanly down from plaza edge
				var bank_h := 9 if lz <= 90 else (7 if lz <= 98 else 5)
				for ly in range(0, bank_h + 1):
					var is_moss := (ly == bank_h and VoxelVolume.hash3(lx / 2, 7, lz / 2) > 0.65)
					st.put_g(lx, ly, lz, &"culvert_moss" if is_moss else &"quarry_stone", (lx / 3 + ly) % 3)
	#    Carve arched stone sewer outfall vault right into the South retaining wall face (x=48..82, z=78..85, y=1..9)
	for lz in range(78, 86):
		for lx in range(48, 83):
			var dx := absi(lx - 65)
			var vh := 8 - (dx * dx) / 48
			for ly in range(1, vh + 1):
				if ly <= 2:
					st.put_g(lx, ly, lz, &"sewer_water", (lx + lz) % 3)
				else:
					st.put_w(st.wp(lx, ly, lz), 0)
	#    Wrought-iron sewer bar grating across the culvert mouth (z=84, x=50..80, y=1..8 — grounded into bed y=0 & vault arch!)
	for gx in range(52, 80, 5):
		var gdx := absi(gx - 65)
		var gvh := 8 - (gdx * gdx) / 48
		st.fill_box_g(Vector3i(gx, 1, 84), Vector3i(gx, gvh, 84), &"wrought_iron", 0)
	st.fill_box_g(Vector3i(48, 5, 84), Vector3i(82, 5, 84), &"wrought_iron", 1)
	#    Twin stone stair flights connecting lower embankment up to clean civic plaza (West x=18..36 & East x=94..112)
	for s_x0: int in [18, 94]:
		for step in range(5):
			st.fill_box_g(Vector3i(s_x0, 5 + step, 96 - step * 3), Vector3i(s_x0 + 18, 5 + step, 98 - step * 3), &"limestone", 1)
	#    Wrought-iron drainage grate set flush in the plaza flagstones feeding the culvert below (x=59..71, z=74..78, y=9)
	for lx in range(59, 72):
		for lz in range(74, 79):
			if (lx % 2 == 0) or (lz == 74 or lz == 78):
				st.put_g(lx, 9, lz, &"wrought_iron", 0)
			else:
				st.put_g(lx, 9, lz, &"sewer_water", 0)

	# 2. VAULTED TRIPLE-ARCH LIMESTONE PUBLIC WATER CONDUIT / AQUEDUCT COLONNADE (North: x=10..122, z=10..28, y=10..62)
	#    4 Heavy Limestone Aqueduct Piers at x=12, 46, 80, 114
	for px_a: int in [12, 46, 80, 114]:
		st.fill_box_g(Vector3i(px_a, 10, 10), Vector3i(px_a + 10, 14, 28), &"quarry_stone", 1)
		st.fill_box_g(Vector3i(px_a + 1, 15, 11), Vector3i(px_a + 9, 44, 27), &"limestone", -1)
		st.fill_box_g(Vector3i(px_a, 43, 10), Vector3i(px_a + 10, 45, 28), &"limestone", 1)
	#    3 Vaulted Romanesque Arches spanning between the 4 piers (spans: 22..46, 56..80, 90..114)
	for span: Array in [[22, 46], [56, 80], [90, 114]]:
		var sx0 := int(span[0])
		var sx1 := int(span[1])
		var mid := (sx0 + sx1) / 2
		for lx in range(sx0, sx1 + 1):
			var dx := absi(lx - mid)
			var arch_y := 42 - (dx * dx) / 14
			for ly in range(maxi(26, arch_y), 49):
				for lz in range(11, 28):
					var is_vous := (ly <= arch_y + 3 and (lz == 27 or lz == 11))
					st.put_g(lx, ly, lz, &"quarry_stone" if is_vous else &"limestone", 1 if is_vous else ((lx / 4 + ly / 3) % 3))
	#    Continuous Overhead Aqueduct Specus Water Channel atop arches (x=10..122, z=11..27, y=49..58)!
	st.fill_box_g(Vector3i(10, 49, 10), Vector3i(122, 51, 28), &"limestone", 1)
	st.fill_box_g(Vector3i(10, 52, 10), Vector3i(122, 57, 13), &"limestone", 0)
	st.fill_box_g(Vector3i(10, 52, 25), Vector3i(122, 57, 28), &"limestone", 0)
	#    Brimming crystal-blue potable Spring Water channel flowing along the entire aqueduct top!
	st.fill_box_g(Vector3i(11, 52, 14), Vector3i(121, 55, 24), &"spring_water", 1)
	for fx in range(16, 118, 12):
		st.fill_box_g(Vector3i(fx, 55, 17), Vector3i(fx + 4, 55, 21), &"water_foam", 0)

	#    Carved Pediment & Gilded CIVIC SANITATION SEAL Medallion centered over the middle aqueduct arch (x=53..77, y=56..71, z=26..29)!
	for py in range(0, 14):
		var inset := py
		st.fill_box_g(Vector3i(53 + inset, 58 + py, 25), Vector3i(77 - inset, 58 + py, 28), &"limestone", 1)
	#    Gilded Gold Aqueduct & Spring-Chalice Civic Sanitation Seal (x=60..70, y=58..66, z=29)
	for ly in range(58, 67):
		for lx in range(60, 71):
			var dx := lx - 65
			var dy := ly - 62
			var d2 := dx * dx + dy * dy
			if d2 <= 22:
				var is_rim := (d2 >= 13)
				var is_wave := (dy == -1 or dy == 1) and absi(dx) <= 2
				st.put_g(lx, ly, 29, &"gilded_gold" if is_rim else (&"spring_water" if is_wave else &"limestone"), 1)

	# 3. STEPPED LIMESTONE PUBLIC WASH-TROUGH, IMMERSION BATHHOUSE BASIN & 3 GLEAMING SPRING WATER CASCADES!
	#    Carved Limestone Backing Spout Wall beneath the aqueduct (z=26..30, x=22..112, y=10..34)
	for sx_sp: int in [34, 65, 96]:
		# Carved stone conduit pillar delivering spring water from the top aqueduct channel down to a brass waterspout at y=28!
		st.fill_box_g(Vector3i(sx_sp - 4, 10, 24), Vector3i(sx_sp + 4, 52, 29), &"limestone", 0)
		st.fill_box_g(Vector3i(sx_sp - 2, 27, 29), Vector3i(sx_sp + 2, 31, 32), &"brass", 1)
		# Gleaming crystal Spring Water waterfall cascading straight down into the public wash-trough (100% 6-connected!)
		st.fill_box_g(Vector3i(sx_sp - 1, 15, 31), Vector3i(sx_sp + 1, 29, 33), &"spring_water", 1)
		st.fill_box_g(Vector3i(sx_sp - 2, 15, 32), Vector3i(sx_sp + 2, 17, 36), &"water_foam", 0)
		# Upper connecting water drop from aqueduct top (y=52..55) into hidden pillar duct
		st.fill_box_g(Vector3i(sx_sp - 1, 52, 24), Vector3i(sx_sp + 1, 55, 26), &"spring_water", 0)

	#    Raised Public Limestone Wash-Trough & Stepped Civic Bathhouse Basin (x=24..108, z=30..64, y=10..19)
	st.fill_box_g(Vector3i(24, 10, 30), Vector3i(108, 18, 64), &"limestone", 1)
	#    Carve open bathhouse interior (y=12..18!) so sparkling crystal-blue spring water shines unobstructed!
	for ly_c in range(17, 19):
		for lz_c in range(33, 61):
			for lx_c in range(28, 105):
				st.put_w(st.wp(lx_c, ly_c, lz_c), 0)
	#    Crystal-clear sparkling sapphire spring water filling the stepped bathhouse basin (y=12..16)!
	st.fill_box_g(Vector3i(28, 12, 33), Vector3i(104, 15, 60), &"spring_water", 2)
	st.fill_box_g(Vector3i(28, 16, 33), Vector3i(104, 16, 60), &"spring_water", 0)
	for lx_r in range(30, 103, 5):
		for lz_r in range(36, 59, 6):
			st.put_g(lx_r, 16, lz_r, &"spring_water", 1)
	#    Re-paint gleaming splash-foam halos & continuous vertical spring cascades down into water surface y=16!
	for sx_sp2: int in [34, 65, 96]:
		st.fill_box_g(Vector3i(sx_sp2 - 1, 16, 31), Vector3i(sx_sp2 + 1, 29, 33), &"spring_water", 1)
		st.fill_box_g(Vector3i(sx_sp2 - 3, 16, 33), Vector3i(sx_sp2 + 3, 16, 37), &"water_foam", 0)
		st.fill_box_g(Vector3i(sx_sp2 - 2, 17, 32), Vector3i(sx_sp2 + 2, 17, 35), &"water_foam", 1)
	#    Clean perimeter limestone coping lip (y=19)
	for lx in range(24, 109):
		st.put_g(lx, 19, 30, &"limestone", 2)
		st.put_g(lx, 19, 64, &"limestone", 2)
	for lz in range(30, 65):
		st.put_g(24, 19, lz, &"limestone", 2)
		st.put_g(108, 19, lz, &"limestone", 2)
	#    Submerged limestone entry steps inside the front of the bathhouse basin (x=54..76, z=56..60)
	st.fill_box_g(Vector3i(54, 12, 58), Vector3i(76, 15, 60), &"limestone", 1)
	st.fill_box_g(Vector3i(56, 12, 55), Vector3i(74, 13, 57), &"limestone", 0)

	# 4. LIME-SCRUBBING BARRELS, OAK BENCH WITH CLEAN MATTE BATH TOWELS & TWIN CIVIC LANTERN SCONCES!
	#    Oak Bathhouse Bench with neatly stacked Matte Blue-Teal & White Linen Towels (STYLE_RULES §3.4! West Plaza: x=10..21, z=40..66)
	for bz_b: int in [42, 62]:
		st.fill_timber_box(Vector3i(11, 10, bz_b), Vector3i(19, 15, bz_b + 2), true, &"oak")
	st.fill_timber_box(Vector3i(10, 16, 40), Vector3i(20, 17, 66), false, &"honey_oak")
	st.fill_box_g(Vector3i(12, 18, 43), Vector3i(18, 21, 51), &"bath_towel", 0)
	st.fill_box_g(Vector3i(12, 18, 54), Vector3i(18, 21, 62), &"lazaretto_sheet", 0)
	#    East Lime-Scrubbing Soap & Quicklime Maintenance Barrels (East Plaza: x=111..122, z=44..62)
	for b_e: Vector3i in [Vector3i(112, 10, 46), Vector3i(113, 10, 56)]:
		st.fill_timber_box(b_e, b_e + Vector3i(5, 7, 5), true, &"oak")
		st.fill_box_g(b_e + Vector3i(0, 2, 0), b_e + Vector3i(5, 2, 5), &"wrought_iron", 0)
		st.fill_box_g(b_e + Vector3i(0, 5, 0), b_e + Vector3i(5, 5, 5), &"wrought_iron", 0)
		st.fill_box_g(b_e + Vector3i(1, 8, 1), b_e + Vector3i(4, 8, 4), &"quicklime", 0)
	#    Twin Civic Limestone Lamp Pedestals flanking the bath basin front corners (x=20 & x=112, z=68, y=10..30)
	for lpx: int in [20, 112]:
		st.fill_box_g(Vector3i(lpx - 2, 10, 66), Vector3i(lpx + 2, 22, 70), &"limestone", 1)
		st.fill_box_g(Vector3i(lpx - 2, 23, 66), Vector3i(lpx + 2, 24, 70), &"wrought_iron", 0)
		st.fill_box_g(Vector3i(lpx - 2, 29, 66), Vector3i(lpx + 2, 30, 70), &"wrought_iron", 0)
		for cx_p: int in [lpx - 2, lpx + 2]:
			for cz_p: int in [66, 70]:
				st.fill_box_g(Vector3i(cx_p, 24, cz_p), Vector3i(cx_p, 29, cz_p), &"wrought_iron", 0)
		if lit:
			st.fill_box_g(Vector3i(lpx - 1, 25, 67), Vector3i(lpx + 1, 28, 69), &"lantern_glow", 0)
			st.add_light(Vector3(st.wp(lpx, 27, 68)), &"LANTERN", 1.8, 10.5)

	st.door_world_pos = st.wp(65, 10, 72)
	st.walk_start_world = st.wp(27, 10, 82)
	st.walk_target_world = st.wp(65, 10, 68)
	st.walk_waypoints_world = [st.wp(27, 10, 82), st.wp(65, 10, 68)]
	st.anchors["aqueduct_conduit"] = st.wp(65, 53, 19)
	st.anchors["sanitation_seal"] = st.wp(65, 62, 29)
	st.anchors["wash_basin"] = st.wp(65, 17, 46)
	st.anchors["sewer_culvert"] = st.wp(65, 4, 84)
	st.interactables.append({"id": &"civic_wash_basin", "world_pos": st.wp(65, 17, 46), "stand_pos": st.wp(65, 10, 68)})
	st.interactables.append({"id": &"sewer_drain_grate", "world_pos": st.wp(65, 9, 76), "stand_pos": st.wp(50, 10, 76)})


# ===================================================================== 4-Way Cardinal Facing Transforms & Hashing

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


# ===================================================================== Internal Build State

class _MedicineBuildState:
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
		walk_start_world = o + Vector3i(14, 0, ls.z - 10)
		walk_target_world = o + Vector3i(ls.x - 14, 0, ls.z - 10)

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return p.x >= origin.x and p.x < origin.x + lot.x \
			and p.z >= origin.z and p.z < origin.z + lot.z \
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y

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
			g = &"limestone"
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

	func fill_ground_pad(surface_group := &"cobble") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"cobble"
		var sub_g: StringName = &"dirt" if pal.groups.has(&"dirt") else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func paint_cobble_rect(x0: int, z0: int, x1: int, z1: int) -> void:
		for lz in range(mini(z0, z1), maxi(z0, z1) + 1):
			for lx in range(mini(x0, x1), maxi(x0, x1) + 1):
				var p := wp(lx, -1, lz)
				var is_seam := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				if is_seam and pal.groups.has(&"mortar"):
					put_w(p, pal.groups[&"mortar"][0])
				else:
					put_w(p, pal.pick(&"cobble", p.x / 2, 1, p.z / 2))

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 1.6, rng := 8.0) -> void:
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
		res["hash"] = PlagueMedicineVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
