class_name ArcaneAcademyVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Arcane Academies, Ley-Line Ritual Circles,
## Runic Ward-Brazier Gates & Forbidden Grimoire Scriptoria (`game/magic/academy/`).
##
## Exact 4 dark-fantasy medieval-arcane voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `collegium_orrery_lectern`     — Vaulted ashlar wizard's study with rotating-style brass
##                                       celestial orrery on marble plinth, glowing crystal focus,
##                                       slanted oak lectern with open star-chart folio, beeswax
##                                       candles & live `HeraldryGenerator` collegium tapestry.
##   2. `leyline_stone_ritual_circle`  — Circular carved granite dais inlaid with glowing turquoise
##                                       and amber runic ley-channels, 4 standing basalt obelisk
##                                       pylons, central copper focusing brazier & ritual chalk pentacle.
##   3. `runic_ward_brazier_gate`      — Fortified stone archway flanked by twin etched runic
##                                       ward-pillars crowned with sapphire/gold warding flames,
##                                       iron portcullis ribs & live `HeraldryGenerator` protector banner.
##   4. `forbidden_grimoire_scriptorium` — Candlelit obsidian-slate cellar with iron-chained grim
##                                       velvet lectern (STYLE_RULES §3.4 matte!), violet-glowing
##                                       containment bell-jar, copper distillation alembic & warded
##                                       salt circle.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact shared 8-bit `VoxelPalette` strictly < 255 entries (~172 entries incl. 7 heraldic tinctures)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `CLOTH_ROUGHNESS >= 0.85`,
##     `CLOTH_METALLIC == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture Collegium banners & tapestries
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"collegium_orrery_lectern",
	&"leyline_stone_ritual_circle",
	&"runic_ward_brazier_gate",
	&"forbidden_grimoire_scriptorium",
]

const LOT_SIZES := {
	&"collegium_orrery_lectern":       Vector3i(124, 90, 120),
	&"leyline_stone_ritual_circle":    Vector3i(128, 86, 128),
	&"runic_ward_brazier_gate":        Vector3i(124, 92, 112),
	&"forbidden_grimoire_scriptorium": Vector3i(120, 88, 116),
}

const DEFAULT_BIOME := {
	&"collegium_orrery_lectern":       &"karst",
	&"leyline_stone_ritual_circle":    &"highland_moor",
	&"runic_ward_brazier_gate":        &"temperate_meadow",
	&"forbidden_grimoire_scriptorium": &"coastal_cliffs",
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.74, 0.58)

## STYLE_RULES §3.4 matte cloth physical constants (never shiny, never swaying).
const CLOTH_ROUGHNESS := 0.90
const CLOTH_METALLIC := 0.0
const CLOTH_SWAY := 0.0

## Every cloth, tapestry, grim velvet, parchment, folio & heraldry group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"parchment",
	&"indigo_cloth",
	&"grim_velvet",
	&"book_crimson",
	&"book_indigo",
	&"book_obsidian",
	&"rope",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated dark-fantasy medieval-arcane shared palette (~151 base + 21 heraldic = ~172 < 255).
const _ACADEMY_PALETTE_GROUPS := [
	# Architectural masonry: carved ashlar, granite, slate, basalt, obsidian, marble & mortar
	[&"ashlar",         ["#a59c8e", "#90877a", "#7b7368", "#b6ada0"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",         ["#65615c", "#524e4a", "#403d3a", "#78736d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"granite",        ["#7b7d84", "#676970", "#54565d", "#8f9299"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",         ["#77746d", "#66635d", "#56534e", "#89857d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",         ["#363432", "#282625"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"marble",         ["#eeeae0", "#dcd6c8", "#c5bdb0", "#ada596"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"lapis",          ["#254896", "#1b3676", "#122656", "#3760b8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#454d5b", "#363d4a", "#282e39", "#555f70"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"basalt",         ["#2c2f3a", "#21242d", "#171921", "#3a3e4c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"obsidian",       ["#181924", "#222434", "#2e3147", "#11121a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",          ["#25272e", "#1d1f25", "#31343e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"chalk_salt",     ["#f4f0e4", "#dfd9c8", "#c7c0ae"],            0.0, false, VoxelPalette.Surface.STONE],

	# Highland turf, moss & earth
	[&"grass",          ["#4b6b2f", "#3e5926", "#587c37", "#32491f"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"heather",        ["#655470", "#52435b", "#455c37"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",           ["#3a682b", "#4b7d36", "#2c501f"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"dirt",           ["#58412c", "#483523", "#684d34"],            0.0, false, VoxelPalette.Surface.SOIL],

	# Carved collegium timber, walnut lecterns, ironwood & leather
	[&"oak",            ["#724f31", "#5e4027", "#4a321e", "#845d3b"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",           ["#422c1b", "#332114", "#24170d", "#523722"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut",         ["#5c3522", "#492919", "#371e12", "#6e422b"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"ironwood",       ["#32282a", "#251d1f", "#403437"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"leather",        ["#764526", "#5e361c", "#472713"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Arcane metals: wrought iron, patinated copper, celestial brass, 24k gold, silver
	[&"iron",           ["#525864", "#3f444e", "#2d3138", "#676e7c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",         ["#c67043", "#a45831", "#7f4022", "#dc8858"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"verdigris",      ["#4c9684", "#3a7b6c", "#2b5f53"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#e2b64e", "#be9232", "#926d20", "#f4ce70"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#ffec84", "#f0c642", "#c89b22", "#967012"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"silver",         ["#dce5f2", "#b8c6da", "#8f9eb4"],            0.0, false, VoxelPalette.Surface.METAL],

	# Beeswax candles, ink, alchemy glass, amethyst reagent & bone
	[&"wax_cream",      ["#f5e9cc", "#e2d1aa", "#cab78c"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"ink_black",      ["#1b1922", "#111016", "#2a2634"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"glass_jar",      ["#b8d4e6", "#8eaec4", "#d6eaf5"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"amethyst_liq",   ["#6a2c96", "#4e1d72", "#8a46bc"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"bone",           ["#dcd4be", "#c2b8a0", "#a69c84"],            0.0, false, VoxelPalette.Surface.STONE],

	# Matte Non-Swaying Cloth, Velvet, Tapestries, Folios & Fringe (STRICT STYLE_RULES §3.4)
	[&"parchment",      ["#f3ead2", "#e2d3b0", "#ccb990"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"indigo_cloth",   ["#243560", "#1a284a", "#31487e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"grim_velvet",    ["#521932", "#3b1024", "#6b2242"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book_crimson",   ["#882026", "#68161b", "#a42e34"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book_indigo",    ["#243a6e", "#192950", "#324e90"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"book_obsidian",  ["#26222e", "#1a1720", "#353042"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",           ["#b09664", "#927b50", "#76633e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#d4a632", "#efd26a", "#9c7418"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Luminous Light Cores & Runic Inlays ONLY (NEVER on large surfaces or cloth!)
	[&"candle_flame",   ["#fff6b8", "#ffc84a", "#ff841c"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ley_turquoise",  ["#46f4e4", "#18c8c4", "#98fff6"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ley_amber",      ["#ffcb54", "#ff9624", "#fff0a6"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ward_sapphire",  ["#4ca8ff", "#2674f0", "#9ed6ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"gold_rune",      ["#fff09a", "#ffd048", "#e8a422"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"void_violet",    ["#c664ff", "#8e2ce0", "#e6b4ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"void_core",      ["#f5dcff", "#d478ff", "#9c32f0"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"stained_amber",  ["#ffdc8a", "#eeb248", "#fff0c6"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_indigo", ["#5c8ef4", "#3864c8", "#8cb8ff"],            0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"orrery", "lectern", "collegium", "collegium_orrery", "orrery_lectern":
			return &"collegium_orrery_lectern"
		"leyline", "ley_line", "ritual_circle", "leyline_circle", "stone_circle":
			return &"leyline_stone_ritual_circle"
		"ward_gate", "brazier_gate", "runic_gate", "ward_brazier_gate":
			return &"runic_ward_brazier_gate"
		"grimoire", "scriptorium", "forbidden_grimoire", "forbidden_scriptorium":
			return &"forbidden_grimoire_scriptorium"
	return &"collegium_orrery_lectern"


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
		return int(v)
	if v is float:
		return int(v) if is_finite(v) else fallback
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	return fallback


static func _tincture_group(tincture_id: String) -> StringName:
	var t := tincture_id.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(t):
		return (HeraldryGenerator.TINCTURE_SPEC[t] as Dictionary)["palette_group"] as StringName
	return &"her_azure"


## Builds the shared compact deterministic 8-bit `VoxelPalette` strictly < 255 entries (~172),
## including all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_academy_palette(biome_id: StringName = &"karst") -> VoxelPalette:
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"karst"
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("arcane_academy_" + String(valid_b))
	for row: Array in _ACADEMY_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	# Register all 7 canonical medieval heraldic cloth tinctures (STRICT STYLE_RULES §3.4)!
	for t: String in HeraldryGenerator.ALL_TINCTURES:
		var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC[t]
		var gname: StringName = spec["palette_group"]
		pal.register_group(
			gname,
			[String(spec["hex"]), String(spec["light"]), String(spec["dark"])],
			CLOTH_SWAY,
			false,
			VoxelPalette.Surface.CLOTH
		)
	if valid_b == &"highland_moor":
		pal._tint_group(&"grass", ["#445e2c", "#384e23", "#516f34", "#2c3f1c"])
	elif valid_b == &"coastal_cliffs":
		pal._tint_group(&"slate", ["#3b4354", "#2e3544", "#222734", "#4d576c"])
	return pal


## Audits palette count < 255 and STYLE_RULES §3.4 matte non-swaying cloth compliance.
static func audit_palette(pal: VoxelPalette) -> Dictionary:
	var entries: Array = pal.get("_entries")
	var pal_count := maxi(0, entries.size() - 1)
	var sway_bad := 0
	var glow_bad := 0
	var surf_bad := 0
	var cloth_ids := 0
	for gn: StringName in CLOTH_GROUPS:
		if not pal.groups.has(gn):
			continue
		for id_v in (pal.groups[gn] as Array):
			var eid := int(id_v)
			if eid <= 0 or eid >= entries.size():
				continue
			cloth_ids += 1
			var row: Array = entries[eid]
			if absf(float(row[1])) > 1e-6:
				sway_bad += 1
			if bool(row[2]):
				glow_bad += 1
			if int(row[3]) != VoxelPalette.Surface.CLOTH:
				surf_bad += 1
	return {
		"ok": pal_count < 255 and sway_bad == 0 and glow_bad == 0 and surf_bad == 0 and CLOTH_ROUGHNESS >= 0.85 and CLOTH_METALLIC == 0.0,
		"palette_size": pal_count,
		"cloth_ids": cloth_ids,
		"cloth_roughness": CLOTH_ROUGHNESS,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_bad,
		"glow_violations": glow_bad,
		"surface_violations": surf_bad,
	}


static func _resolve_collegium_arms(spec: Dictionary, did: StringName, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)

	var defaults := {
		&"collegium_orrery_lectern": {
			"entity_name": "Order of the Brass Orrery",
			"division": "per_fess",
			"field_primary": "azure",
			"field_secondary": "sable",
			"charge": "star",
			"charge_tincture": "or",
			"banner_shape": "rectangular",
		},
		&"leyline_stone_ritual_circle": {
			"entity_name": "Aetheric Cartographers",
			"division": "chevron",
			"field_primary": "vert",
			"field_secondary": "or",
			"charge": "wave",
			"charge_tincture": "argent",
			"banner_shape": "swallowtail",
		},
		&"runic_ward_brazier_gate": {
			"entity_name": "Ward-Weavers of the Hearth",
			"division": "per_pale",
			"field_primary": "azure",
			"field_secondary": "gules",
			"charge": "tower",
			"charge_tincture": "or",
			"banner_shape": "swallowtail",
		},
		&"forbidden_grimoire_scriptorium": {
			"entity_name": "Sunken Cloister of Salt",
			"division": "plain",
			"field_primary": "purpure",
			"field_secondary": "sable",
			"charge": "crescent",
			"charge_tincture": "argent",
			"banner_shape": "rectangular",
		},
	}
	var drow: Dictionary = defaults.get(did, defaults[&"collegium_orrery_lectern"])
	var eid := _safe_int(spec.get("college_id", p_seed * 31 + 709), p_seed * 31 + 709)
	var opts := {
		"entity_kind": "collegium",
		"entity_name": String(spec.get("college_name", drow["entity_name"])),
		"division": String(spec.get("division", drow["division"])),
		"field_primary": String(spec.get("field_primary", drow["field_primary"])),
		"field_secondary": String(spec.get("field_secondary", drow["field_secondary"])),
		"charge": String(spec.get("charge", drow["charge"])),
		"charge_tincture": String(spec.get("charge_tincture", drow["charge_tincture"])),
		"banner_shape": String(spec.get("banner_shape", drow["banner_shape"])),
	}
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", "imperial")), opts)


## Pure deterministic planner for all 4 arcane medieval voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"collegium_orrery_lectern")))))
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"karst")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7101))), 7101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(124, 90, 120))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_collegium_arms(spec, did, p_seed)

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"biome": biome,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms,
		"college_name": String(arms.get("entity_name", "Arcane Collegium")),
	}


## Builds the planned arcane diorama into `world` anchored at `origin` (NW corner, origin.y = ground level).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	var vsz := world.get_size()
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	var norm := plan
	if not plan.has("version") or not plan.has("diorama_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	var did := canonical_diorama_id(norm["diorama_id"])
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[did]))
	var pal := make_academy_palette(biome)
	pal.apply_to(world)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[did])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear above-ground volume strictly inside destination lot
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	if facing == Vector3i(0, 0, 1):
		var st := _ArcaneBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _ArcaneBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _ArcaneBuildState) -> void:
	match did:
		&"collegium_orrery_lectern":
			_build_collegium_orrery_lectern(st)
		&"leyline_stone_ritual_circle":
			_build_leyline_stone_ritual_circle(st)
		&"runic_ward_brazier_gate":
			_build_runic_ward_brazier_gate(st)
		&"forbidden_grimoire_scriptorium":
			_build_forbidden_grimoire_scriptorium(st)


# ===================================================================== 1. collegium_orrery_lectern

static func _build_collegium_orrery_lectern(st: _ArcaneBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var ox := 58
	var oz := 54

	# Grounded Collegium study floor: honed marble & dark basalt checkerboard with inlaid brass meridian ring
	st.fill_ground_pad(&"slate", &"drock")
	for lz in range(4, st.lot.z - 4):
		for lx in range(4, st.lot.x - 4):
			var d := Vector2(float(lx - ox), float(lz - oz)).length()
			if d >= 29.0 and d <= 31.2:
				st.put_g(lx, -1, lz, &"brass", 0 if (posmod(lx + lz, 3) == 0) else 1)
			elif d >= 18.5 and d <= 20.0:
				st.put_g(lx, -1, lz, &"lapis", posmod(lx + lz, 3))
			elif posmod(lx, 8) == 0 or posmod(lz, 8) == 0:
				st.put_g(lx, -1, lz, &"mortar", 0)
			else:
				var checker := posmod((lx / 8) + (lz / 8), 2)
				if checker == 0:
					st.put_g(lx, -1, lz, &"ashlar", posmod((lx / 8) + (seed_v & 3), 4))
				else:
					st.put_g(lx, -1, lz, &"slate", posmod((lz / 8) + (seed_v & 3), 4))

	# L-Shaped Vaulted Ashlar Wizard's Study Backdrop Walls (open +Z/+X for commanding 3/4 view!)
	for ly in range(0, 74):
		# Back Wall (lx=8..116, lz=8..14)
		for lx in range(8, 116):
			for lz in range(8, 14):
				if ly <= 7:
					st.put_g(lx, ly, lz, &"basalt" if ly == 7 else &"dstone", posmod(lx + ly, 3))
				elif ly >= 70:
					st.put_g(lx, ly, lz, &"dstone", 0)
				else:
					st.put_ashlar(lx, ly, lz, &"ashlar")
		# Left Wall (lx=8..14, lz=14..104)
		for lz in range(14, 104):
			for lx in range(8, 14):
				if ly <= 7:
					st.put_g(lx, ly, lz, &"basalt" if ly == 7 else &"dstone", posmod(lz + ly, 3))
				elif ly >= 70:
					st.put_g(lx, ly, lz, &"dstone", 0)
				else:
					st.put_ashlar(lx, ly, lz, &"ashlar")

	# Vaulted Gothic Stone Pilasters & Overhead Corbel Arch Ribs (breaking top silhouette!)
	for px_col: int in [13, 46, 80, 111]:
		st.fill_box_g(Vector3i(px_col - 2, 0, 13), Vector3i(px_col + 2, 72, 17), &"dstone", 0)
		st.fill_box_g(Vector3i(px_col - 3, 0, 13), Vector3i(px_col + 3, 6, 18), &"basalt", 0)
		st.fill_box_g(Vector3i(px_col - 3, 68, 13), Vector3i(px_col + 3, 73, 19), &"dstone", 1)
		# Projecting vaulted ceiling rib springing forward from pier top!
		st.tube_g(Vector3(px_col, 68.0, 16.0), Vector3(px_col, 79.0, 34.0), 2.1, 1.5, &"dstone")
		st.put_g(px_col, 73, 21, &"brass", 0)
	for pz_col: int in [46, 76, 100]:
		st.fill_box_g(Vector3i(13, 0, pz_col - 2), Vector3i(17, 72, pz_col + 2), &"dstone", 0)
		st.fill_box_g(Vector3i(13, 0, pz_col - 3), Vector3i(18, 6, pz_col + 3), &"basalt", 0)
		st.fill_box_g(Vector3i(13, 68, pz_col - 3), Vector3i(19, 73, pz_col + 3), &"dstone", 1)
		st.tube_g(Vector3(16.0, 68.0, pz_col), Vector3(32.0, 78.0, pz_col), 2.0, 1.4, &"dstone")

	# Tall Pointed Gothic Leaded Lancet Window on Back Wall (center x=63, y=18..62)
	var wcx := 63
	for ly in range(18, 63):
		var hw := 10
		if ly >= 47:
			hw = maxi(1, roundi(10.0 * (1.0 - float(ly - 46) / 17.0)))
		for dx in range(-hw - 2, hw + 3):
			var wx := wcx + dx
			if absi(dx) <= hw:
				var is_tracery := (dx == 0 or absi(dx) == 5 or ly == 28 or ly == 38 or ly == 47)
				for lz in range(9, 14):
					if lz <= 10:
						var glass_g := &"iron" if is_tracery else (&"stained_indigo" if (ly >= 44 or absi(dx) >= 6) else &"stained_amber")
						st.put_g(wx, ly, lz, glass_g, posmod(wx + ly, 3))
					else:
						st.put_w(st.wp(wx, ly, lz), 0)
			else:
				st.fill_box_g(Vector3i(wx, ly, 12), Vector3i(wx, ly, 15), &"dstone", 1)
	st.fill_box_g(Vector3i(wcx - 12, 16, 12), Vector3i(wcx + 12, 18, 17), &"marble", 1)
	st.add_light(Vector3(st.wp(wcx, 38, 18)) + Vector3(0.5, 0.5, 0.5), &"WINDOW", 1.8, 14.0)

	# Live `HeraldryGenerator` Collegium Tapestry hanging on Back Wall Right Bay (center x=96, y=22..60, z=15..16)!
	_stamp_wall_tapestry_z(st, 96, 15, 60, 24, 19, arms)

	# Towering Oak & Walnut Grimoire Bookcase on Left Wall (lx=14..24, lz=20..42, y=0..56)
	st.fill_box_g(Vector3i(14, 0, 19), Vector3i(24, 56, 21), &"walnut", 0)
	st.fill_box_g(Vector3i(14, 0, 41), Vector3i(24, 56, 43), &"walnut", 0)
	st.fill_box_g(Vector3i(14, 0, 21), Vector3i(16, 56, 41), &"doak", 1)
	st.fill_box_g(Vector3i(14, 55, 18), Vector3i(26, 58, 44), &"walnut", 0)
	var b_groups: Array[StringName] = [&"book_crimson", &"book_indigo", &"book_obsidian", &"leather", &"grim_velvet"]
	for sh_i in 5:
		var sy := 6 + sh_i * 10
		st.fill_box_g(Vector3i(15, sy, 21), Vector3i(24, sy + 1, 41), &"oak", 0)
		var bz := 22
		while bz <= 39:
			var bh := 6 + posmod(bz * 3 + sh_i * 7 + seed_v, 3)
			var bg: StringName = b_groups[posmod(bz + sh_i * 2, b_groups.size())]
			st.fill_box_g(Vector3i(16, sy + 2, bz), Vector3i(23, sy + 1 + bh, bz + 1), bg, posmod(bz + sh_i, 3))
			st.put_g(23, sy + 3, bz, &"gold", 0)
			st.put_g(23, sy + bh, bz, &"gold", 1)
			bz += 2

	# =====================================================================
	# CENTERPIECE: Monumental Rotating-Style Brass Celestial Orrery on Marble Plinth (ox=58, oz=54)
	# =====================================================================
	# Stepped Octagonal Veined Marble & Lapis Plinth (y=0..20)
	for ly in range(0, 21):
		var r_oct := 15 if ly <= 3 else (12 if ly <= 17 else 14)
		for dz in range(-r_oct, r_oct + 1):
			for dx in range(-r_oct, r_oct + 1):
				if not _in_octagon(dx, dz, r_oct):
					continue
				if ly == 3 or ly == 17 or ly == 20:
					st.put_g(ox + dx, ly, oz + dz, &"brass" if (ly == 17 and (absi(dx) >= r_oct - 1 or absi(dz) >= r_oct - 1)) else &"marble", 0)
				elif ly >= 10 and ly <= 13 and not _in_octagon(dx, dz, r_oct - 2):
					# Inlaid lapis lazuli zodiac frieze with gold ticks
					var is_tick := (dx == 0 or dz == 0 or absi(dx) == absi(dz))
					st.put_g(ox + dx, ly, oz + dz, &"gold" if is_tick else &"lapis", posmod(dx + dz, 3))
				else:
					st.put_g(ox + dx, ly, oz + dz, &"marble", posmod((dx + dz) / 2 + ly, 4))

	# Heavy Turned Brass Central Spindle & Geared Drum Base (y=21..50)
	for ly in range(21, 51):
		var sr := 4 if ly <= 25 else (3 if ly <= 29 else 2)
		for dz in range(-sr, sr + 1):
			for dx in range(-sr, sr + 1):
				if dx * dx + dz * dz <= sr * sr:
					var g_sp := &"gold" if (ly == 24 or ly == 28 or ly == 49) else &"brass"
					st.put_g(ox + dx, ly, oz + dz, g_sp, 0 if dx <= 0 else 1)

	# 4 Curved Brass Support Brackets rising from plinth to Outer Horizon Ring (y=21..46)
	var orr_cy := 46.0
	var r_outer := 21.0
	for k in 4:
		var ang := float(k) * PI * 0.5 + PI * 0.25
		var p_base := Vector3(float(ox) + cos(ang) * 11.0, 21.0, float(oz) + sin(ang) * 11.0)
		var p_mid := Vector3(float(ox) + cos(ang) * 18.5, 31.0, float(oz) + sin(ang) * 18.5)
		var p_rim := Vector3(float(ox) + cos(ang) * r_outer, orr_cy, float(oz) + sin(ang) * r_outer)
		st.tube_g(p_base, p_mid, 1.3, 1.2, &"brass")
		st.tube_g(p_mid, p_rim, 1.2, 1.1, &"brass")

	# Concentric Brass & Gold Celestial Orrery Rings (Horizon, Meridian, Inclined Ecliptic & Inner Zodiac!)
	var center_v := Vector3(float(ox), orr_cy, float(oz))
	_stamp_ring3d(st, center_v, Vector3(1, 0, 0), Vector3(0, 0, 1), r_outer, 1.25, &"brass", &"gold")
	_stamp_ring3d(st, center_v, Vector3(1, 0, 0), Vector3(0, 1, 0), 18.5, 1.15, &"gold", &"brass")
	_stamp_ring3d(st, center_v, Vector3(0, 0, 1), Vector3(0, 1, 0), 17.5, 1.10, &"brass", &"gold")
	var ecl_u := Vector3(0.86, 0.51, 0.0).normalized()
	var ecl_v := Vector3(-0.32, 0.54, 0.78).normalized()
	_stamp_ring3d(st, center_v, ecl_u, ecl_v, 14.5, 1.05, &"copper", &"gold")
	# Radial brass gear spokes anchoring the inner ecliptic ring cleanly into the central spindle
	st.tube_g(center_v - ecl_u * 14.5, center_v + ecl_u * 14.5, 0.9, 0.9, &"brass")
	st.tube_g(center_v - ecl_v * 14.5, center_v + ecl_v * 14.5, 0.9, 0.9, &"brass")

	# Inclined Polar Spindle Axis running diagonally through entire orrery & anchoring rings cleanly!
	var axis_dir := Vector3(0.32, 0.88, -0.34).normalized()
	st.tube_g(center_v - axis_dir * 18.5, center_v + axis_dir * 21.5, 1.05, 0.95, &"brass")
	st.ell_g(center_v + axis_dir * 22.0, Vector3(1.8, 1.8, 1.8), &"gold")

	# Glowing Multifaceted Aether-Crystal Focus seated at exact center of Orrery (y=42..51)!
	for dy in range(-5, 6):
		var cr := 4.0 - absf(float(dy)) * 0.65
		var icr := ceili(cr)
		for dz in range(-icr, icr + 1):
			for dx in range(-icr, icr + 1):
				if absf(float(dx)) + absf(float(dz)) <= cr:
					var is_core := absi(dx) <= 1 and absi(dz) <= 1 and absi(dy) <= 2
					st.put_g(ox + dx, roundi(orr_cy) + dy, oz + dz, &"ley_turquoise", 2 if is_core else 0)
	st.add_light(Vector3(st.wp(ox, roundi(orr_cy), oz)) + Vector3(0.5, 0.5, 0.5), &"ARCANE_CYAN", 2.8, 16.0)

	# 3 Geared Planet Arms projecting off central spindle carrying miniature moons/worlds (6-connected!)
	var planets := [
		[Vector3(11.0, -3.0, 7.5), 2.4, &"lapis"],
		[Vector3(-10.0, 5.0, 9.5), 2.1, &"copper"],
		[Vector3(-7.0, -5.0, -11.0), 1.9, &"silver"],
	]
	for pl: Array in planets:
		var p_off: Vector3 = pl[0]
		var pr: float = float(pl[1])
		var pg: StringName = pl[2]
		var p_world := center_v + p_off
		st.tube_g(Vector3(float(ox), p_world.y, float(oz)), p_world, 0.85, 0.85, &"brass")
		st.ell_g(p_world, Vector3(pr, pr, pr), pg)

	# =====================================================================
	# SLANTED OAK SCHOLAR'S LECTERN WITH OPEN STAR-CHART FOLIO (Right-Front: lx=88, lz=76)
	# =====================================================================
	var lx0 := 88
	var lz0 := 76
	# Crossed carved walnut lectern pedestal base (y=0..4) + fluted shaft (y=4..22)
	st.fill_box_g(Vector3i(lx0 - 8, 0, lz0 - 2), Vector3i(lx0 + 8, 2, lz0 + 2), &"walnut", 0)
	st.fill_box_g(Vector3i(lx0 - 2, 0, lz0 - 8), Vector3i(lx0 + 2, 2, lz0 + 8), &"walnut", 0)
	st.fill_box_g(Vector3i(lx0 - 3, 3, lz0 - 3), Vector3i(lx0 + 3, 22, lz0 + 3), &"oak", 0)
	st.fill_box_g(Vector3i(lx0 - 4, 12, lz0 - 4), Vector3i(lx0 + 4, 13, lz0 + 4), &"brass", 1)
	# Matte Indigo Collegium Runner Cloth draped down the front of lectern (STYLE_RULES §3.4 matte!)
	for cy in range(10, 23):
		for cx_o in range(-4, 5):
			var is_trim := (cy == 10 or absi(cx_o) == 4)
			st.put_g(lx0 + cx_o, cy, lz0 + 4, &"her_fringe" if is_trim else &"indigo_cloth", 0 if (cy % 2 == 0) else 1)
	# Slanted Oak Desk Slope rising back-to-front (z=lz0-7..lz0+7, y=22..29) + Open Star-Chart Folio!
	for dz in range(-7, 8):
		var sy := 26 - int(round(float(dz) * 0.45))
		st.fill_box_g(Vector3i(lx0 - 11, sy - 2, lz0 + dz), Vector3i(lx0 + 11, sy, lz0 + dz), &"walnut", 0)
		if dz >= -5 and dz <= 5:
			# Leather folio cover + open cream parchment star-chart pages with lapis sky & gold starlines!
			st.fill_box_g(Vector3i(lx0 - 9, sy + 1, lz0 + dz), Vector3i(lx0 + 9, sy + 1, lz0 + dz), &"book_indigo", 0)
			for dx in range(-8, 9):
				if dx == 0:
					st.put_g(lx0 + dx, sy + 2, lz0 + dz, &"walnut", 1)
				else:
					var on_circle := absi((dx - 4) * (dx - 4) + dz * dz - 9) <= 2
					var on_star := (dx == -4 and dz == 0) or (dx == -6 and dz == -2) or (dx == -2 and dz == 2) or (dx == 4 and dz == 0)
					var pg: StringName = &"gold" if on_star else (&"lapis" if on_circle else &"parchment")
					st.put_g(lx0 + dx, sy + 2, lz0 + dz, pg, 0)
	st.fill_box_g(Vector3i(lx0 - 11, 23, lz0 + 7), Vector3i(lx0 + 11, 25, lz0 + 8), &"brass", 0)  # brass book-stop lip

	# =====================================================================
	# TALL WROUGHT-IRON BEESWAX CANDELABRUM & DESK CANDLES (Left-Front: lx=28, lz=76)
	# =====================================================================
	_stamp_candelabrum(st, 28, 76, 36)
	_stamp_single_candle(st, lx0 + 9, 28, lz0 - 5, 5)
	_stamp_single_candle(st, 24, 59, 25, 6)

	st.door_world_pos = st.wp(62, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(62, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(ox, 0, oz + 24)
	st.anchors["orrery_center"] = st.wp(ox, roundi(orr_cy), oz)
	st.anchors["star_lectern"] = st.wp(lx0, 27, lz0)
	st.anchors["collegium_tapestry"] = st.wp(96, 42, 16)
	st.anchors["candelabrum"] = st.wp(28, 38, 76)


# ===================================================================== 2. leyline_stone_ritual_circle

static func _build_leyline_stone_ritual_circle(st: _ArcaneBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var cx := 64
	var cz := 64

	# Grounded Highland Sanctuary Pad: mossy grass, heather tufts & slate earth
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var d := Vector2(float(lx - cx), float(lz - cz)).length()
			var n := VoxelVolume.hash3(lx + seed_v, 7, lz)
			if d <= 52.0 and d > 44.0:
				st.put_g(lx, -1, lz, &"cobble" if n < 0.65 else &"moss", posmod(lx + lz, 4))
			elif d > 52.0:
				if n < 0.22:
					st.put_g(lx, -1, lz, &"heather", posmod(lx + lz, 3))
				elif n < 0.45:
					st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 3))

	# 2-Tier Circular Carved Granite Dais (outer r=43 y=0..2, inner r=35 y=3..5) with glowing Ley-Channels & Chalk Pentacle!
	for ly in range(0, 6):
		var r_tier := 43.0 if ly <= 2 else 35.0
		var ir := ceili(r_tier)
		for dz in range(-ir, ir + 1):
			for dx in range(-ir, ir + 1):
				var dist := sqrt(float(dx * dx + dz * dz))
				if dist > r_tier:
					continue
				var lx := cx + dx
				var lz := cz + dz
				if ly == 5:
					# Inner sanctuary floor: carved granite wedges + glowing turquoise/amber ley-channels + chalk pentacle!
					var ang := atan2(float(dz), float(dx))
					var on_outer_ley := absf(dist - 29.5) <= 1.25
					var on_inner_ley := absf(dist - 15.0) <= 1.15
					# 4 Diagonal Ley-Conduits feeding straight into the 4 Obelisk Pylons & Center Brazier!
					var on_diag_ley := (absi(absi(dx) - absi(dz)) <= 1) and dist >= 9.0 and dist <= 34.0
					# 4 Cardinal Amber Energy Spokes
					var on_card_ley := (absi(dx) <= 1 or absi(dz) <= 1) and dist >= 10.0 and dist <= 29.5
					# Ritual Chalk Pentacle inscribed between r=15 and r=29!
					var on_pent := _on_pentacle_edge(float(dx), float(dz), 27.5) and dist >= 11.0 and dist <= 28.5
					if on_outer_ley or on_diag_ley:
						st.put_g(lx, ly, lz, &"ley_turquoise", 2 if (posmod(dx + dz, 4) == 0) else 0)
					elif on_inner_ley or on_card_ley:
						st.put_g(lx, ly, lz, &"ley_amber", 0 if (posmod(dx + dz, 3) != 0) else 2)
					elif on_pent:
						st.put_g(lx, ly, lz, &"chalk_salt", 0)
					elif dist >= 33.0:
						st.put_g(lx, ly, lz, &"basalt", posmod(dx + dz, 3))
					else:
						var seg := floori((ang + PI) * 8.0 / TAU)
						var is_seam := (absf(dist - 22.0) < 0.7) or (absi(dx) == 0 and dist > 29.5)
						st.put_g(lx, ly, lz, &"mortar" if is_seam else &"granite", posmod(seg + (dx / 6), 4))
				elif ly == 2 and dist >= 40.5:
					st.put_g(lx, ly, lz, &"basalt", posmod(dx + dz, 3))
				else:
					st.put_g(lx, ly, lz, &"granite" if (ly % 2 == 0) else &"dstone", posmod((dx / 4) + (dz / 4) + ly, 4))

	# Broad Ceremonial Approach Steps on +Z Front Leading Up to the Dais (z=cz+33..cz+47)
	for s_i in 3:
		var sy := s_i * 2
		var z_end := cz + 46 - s_i * 4
		st.fill_box_g(Vector3i(cx - 9 + s_i, sy, cz + 33), Vector3i(cx + 9 - s_i, sy + 1, z_end), &"granite", 0)
		# Flanking low carved stone cheek curbs with turquoise runic inlays
		st.fill_box_g(Vector3i(cx - 10 + s_i, sy, cz + 33), Vector3i(cx - 10 + s_i, sy + 2, z_end), &"basalt", 0)
		st.fill_box_g(Vector3i(cx + 10 - s_i, sy, cz + 33), Vector3i(cx + 10 - s_i, sy + 2, z_end), &"basalt", 0)

	# =====================================================================
	# 4 STANDING CARVED BASALT OBELISK PYLONS WITH GLOWING TURQUOISE RUNE GROOVES
	# =====================================================================
	var ob_offsets: Array[Vector2i] = [
		Vector2i(-25, -25),
		Vector2i(25, -25),
		Vector2i(-25, 25),
		Vector2i(25, 25),
	]
	for ob_i in ob_offsets.size():
		var ox := cx + ob_offsets[ob_i].x
		var oz := cz + ob_offsets[ob_i].y
		var ob_h := 54 + (ob_i % 2) * 5
		# Grounded stepped granite plinth + moss skirt (STYLE_RULES §6!)
		st.fill_box_g(Vector3i(ox - 6, 0, oz - 6), Vector3i(ox + 6, 7, oz + 6), &"granite", 1)
		st.fill_box_g(Vector3i(ox - 5, 8, oz - 5), Vector3i(ox + 5, 11, oz + 5), &"basalt", 0)
		for m_off: Vector2i in [Vector2i(-6, 5), Vector2i(6, -4), Vector2i(-5, -6), Vector2i(5, 6)]:
			st.put_g(ox + m_off.x, 3, oz + m_off.y, &"moss", posmod(ob_i + m_off.x, 3))
		# Tapering Chamfered Basalt Obelisk Shaft (y=12..ob_h) with Brass Binding Bands & Vertical Glowing Rune Channel!
		for ly in range(12, ob_h + 1):
			var t := float(ly - 12) / float(ob_h - 12)
			var half_w := 4 if t < 0.45 else (3 if t < 0.80 else (2 if t < 0.92 else 1))
			var is_band := (ly == 20 or ly == 36 or ly == ob_h - 8)
			for dz in range(-half_w, half_w + 1):
				for dx in range(-half_w, half_w + 1):
					# Chamfer sharp corners on lower shaft
					if half_w >= 3 and absi(dx) == half_w and absi(dz) == half_w:
						continue
					var on_face_mid := (dx == 0 and absi(dz) == half_w) or (dz == 0 and absi(dx) == half_w)
					var is_rune_seg := on_face_mid and ly >= 16 and ly <= ob_h - 10 and (posmod(ly, 3) != 0)
					if is_band and (absi(dx) == half_w or absi(dz) == half_w):
						st.put_g(ox + dx, ly, oz + dz, &"brass", 0)
					elif is_rune_seg:
						st.put_g(ox + dx, ly, oz + dz, &"ley_turquoise" if (ly % 6 != 0) else &"ley_amber", 0)
					elif ly >= ob_h - 4:
						st.put_g(ox + dx, ly, oz + dz, &"gold" if ly == ob_h else &"brass", 0)
					else:
						st.put_g(ox + dx, ly, oz + dz, &"basalt", posmod(ly + dx + dz, 4))
		# Inward-facing glowing crystal crown socket seated in brass claw setting on top obelisk collar
		var in_x := -signi(ob_offsets[ob_i].x)
		var in_z := -signi(ob_offsets[ob_i].y)
		st.tube_g(Vector3(ox, ob_h - 8, oz), Vector3(ox + in_x * 3, ob_h - 8, oz + in_z * 3), 1.1, 1.0, &"brass")
		st.fill_box_g(Vector3i(ox + in_x * 2, ob_h - 9, oz + in_z * 2), Vector3i(ox + in_x * 3, ob_h - 6, oz + in_z * 3), &"ley_turquoise", 2)
		st.add_light(Vector3(st.wp(ox + in_x * 4, ob_h - 7, oz + in_z * 4)) + Vector3(0.5, 0.5, 0.5), &"ARCANE_CYAN", 1.9, 14.0)

	# =====================================================================
	# CENTRAL COPPER FOCUSING BRAZIER & ARCANE FLAME CORE (cx=64, cz=64)
	# =====================================================================
	# Octagonal basalt altar drum (y=6..14)
	for ly in range(6, 15):
		var ar := 9 if ly <= 8 else (7 if ly <= 13 else 8)
		for dz in range(-ar, ar + 1):
			for dx in range(-ar, ar + 1):
				if _in_octagon(dx, dz, ar):
					var is_inlay := (ly == 11 and (dx == 0 or dz == 0))
					st.put_g(cx + dx, ly, cz + dz, &"ley_turquoise" if is_inlay else (&"copper" if ly == 14 else &"basalt"), posmod(dx + dz, 3))
	# Three sculpted copper tripod struts rising from altar drum to Flared Focusing Bowl (y=15..26)
	for k in 3:
		var ang := float(k) * TAU / 3.0 + PI * 0.16
		var pb := Vector3(float(cx) + cos(ang) * 6.5, 14.5, float(cz) + sin(ang) * 6.5)
		var pt := Vector3(float(cx) + cos(ang) * 8.0, 23.0, float(cz) + sin(ang) * 8.0)
		st.tube_g(pb, pt, 1.3, 1.2, &"copper")
	# Central copper conduit column supporting bowl center (rock-solid 6-connectivity!)
	st.fill_box_g(Vector3i(cx - 2, 14, cz - 2), Vector3i(cx + 2, 23, cz + 2), &"copper", 1)
	# Flared Hammered Copper Focusing Brazier Bowl (y=21..28)
	for ly in range(21, 29):
		var br := 5.0 + float(ly - 21) * 0.72
		var ibr := ceili(br)
		for dz in range(-ibr, ibr + 1):
			for dx in range(-ibr, ibr + 1):
				var dd := sqrt(float(dx * dx + dz * dz))
				if dd <= br:
					if ly <= 22 or dd >= br - 1.5:
						var is_rim := (ly == 28)
						st.put_g(cx + dx, ly, cz + dz, &"brass" if is_rim else (&"verdigris" if posmod(dx + dz + ly, 7) == 0 else &"copper"), 0 if dx < 0 else 1)
					elif ly <= 27:
						st.put_g(cx + dx, ly, cz + dz, &"ley_amber" if dd > 3.2 else &"ley_turquoise", posmod(dx + dz + ly, 3))
	# Rising Turquoise-and-Gold Arcane Conjunction Flame Spire seated squarely on brazier core (y=28..42)!
	for ly in range(28, 43):
		var fr := maxf(0.8, 4.6 - float(ly - 28) * 0.28)
		var ifr := ceili(fr)
		for dz in range(-ifr, ifr + 1):
			for dx in range(-ifr, ifr + 1):
				if float(dx * dx + dz * dz) <= fr * fr:
					var fg := &"ley_turquoise" if (ly < 35 or (dx * dx + dz * dz) > 2) else &"ley_amber"
					st.put_g(cx + dx, ly, cz + dz, fg, 2 if ly >= 36 else 0)
	st.add_light(Vector3(st.wp(cx, 35, cz)) + Vector3(0.5, 0.5, 0.5), &"ARCANE_CYAN", 3.4, 20.0)
	st.add_light(Vector3(st.wp(cx, 29, cz + 8)) + Vector3(0.5, 0.5, 0.5), &"AMBER", 1.8, 13.0)

	# Grounded Collegium Field Banner Standard at Back-Center of Circle (x=cx, z=cz-39)
	_stamp_freestanding_banner(st, cx, cz - 39, arms, 56)

	# Ritual Oak Scroll Stand & Reagent Chest on Dais Front-Right (x=cx+15, z=cz+17)
	st.fill_box_g(Vector3i(cx + 13, 6, cz + 15), Vector3i(cx + 17, 13, cz + 19), &"oak", 0)
	st.fill_box_g(Vector3i(cx + 14, 14, cz + 16), Vector3i(cx + 16, 15, cz + 18), &"parchment", 0)
	st.put_g(cx + 15, 16, cz + 17, &"gold", 0)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(cx, 6, cz + 22)
	st.anchors["focus_brazier"] = st.wp(cx, 28, cz)
	st.anchors["obelisk_nw"] = st.wp(cx - 25, 32, cz - 25)
	st.anchors["obelisk_ne"] = st.wp(cx + 25, 32, cz - 25)
	st.anchors["collegium_banner"] = st.wp(cx, 44, cz - 39)


# ===================================================================== 3. runic_ward_brazier_gate

static func _build_runic_ward_brazier_gate(st: _ArcaneBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var cx := 62
	var gz := 46

	# Grounded Fortified Gatehouse Causeway with Glowing Sapphire Warding Threshold Line!
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(2, st.lot.z - 2):
		for lx in range(2, st.lot.x - 2):
			var on_road := absi(lx - cx) <= 22
			if on_road:
				if lz == gz + 4 or lz == gz + 5:
					# Glowing sapphire runic city-ward threshold bar across the gate sill!
					var is_glyph := (posmod(lx, 3) != 0)
					st.put_g(lx, -1, lz, &"ward_sapphire" if is_glyph else &"gold_rune", 0)
				elif posmod(lx, 6) == 0 or posmod(lz, 6) == 0:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					st.put_g(lx, -1, lz, &"cobble", posmod((lx / 6) + (lz / 6) + (seed_v & 3), 4))
			elif absi(lx - cx) <= 25:
				st.put_g(lx, -1, lz, &"dstone", 0)
			else:
				var n := VoxelVolume.hash3(lx + seed_v, 11, lz)
				if n < 0.25:
					st.put_g(lx, -1, lz, &"moss", posmod(lx + lz, 3))

	# =====================================================================
	# FORTIFIED STONE ARCHWAY GATEHOUSE (lx=16..108, lz=gz-10..gz+10, y=0..68)
	# =====================================================================
	var arch_hw := 17
	var spring_y := 34
	var crown_y := 52
	for ly in range(0, 68):
		for lz in range(gz - 9, gz + 10):
			for lx in range(18, 106):
				var dx := absi(lx - cx)
				# Pointed gothic arch opening cutout
				var in_opening := false
				if ly < spring_y and dx <= arch_hw:
					in_opening = true
				elif ly >= spring_y and ly <= crown_y:
					var frac := float(ly - spring_y) / float(crown_y - spring_y)
					var cur_hw := roundi(float(arch_hw) * sqrt(maxf(0.0, 1.0 - frac * frac)))
					if dx <= cur_hw:
						in_opening = true
				if in_opening:
					continue
				# Wing walls taper down slightly outside main gate towers
				if dx > 34 and ly > 44:
					continue
				if ly <= 7:
					st.put_g(lx, ly, lz, &"basalt" if ly == 7 else &"dstone", posmod(lx + ly, 3))
				elif ly >= 60:
					# Machicolated crenellated gatehouse parapet battlements!
					var on_edge := (lz <= gz - 7 or lz >= gz + 7 or dx >= 32)
					if ly <= 62 or (on_edge and (ly <= 64 or posmod(lx / 5, 2) == 0)):
						st.put_g(lx, ly, lz, &"dstone" if ly == 62 else &"ashlar", posmod(lx + ly, 4))
				else:
					# Proud voussoir ring around arch edge & proud central keystone!
					var near_arch := false
					if ly >= spring_y and ly <= crown_y + 4:
						var frac2 := clampf(float(ly - spring_y) / float(crown_y - spring_y), 0.0, 1.0)
						var cur_hw2 := roundi(float(arch_hw) * sqrt(maxf(0.0, 1.0 - frac2 * frac2)))
						if dx >= cur_hw2 + 1 and dx <= cur_hw2 + 4:
							near_arch = true
					elif ly < spring_y and dx >= arch_hw + 1 and dx <= arch_hw + 3:
						near_arch = true
					if near_arch:
						st.put_g(lx, ly, lz, &"dstone" if (posmod(ly + dx, 4) < 2) else &"granite", 0)
					else:
						st.put_ashlar(lx, ly, lz, &"ashlar")

	# Proud Carved Keystone + Glowing Sapphire Runic Wardstone Socketed Above Arch Crown!
	st.fill_box_g(Vector3i(cx - 3, crown_y + 1, gz + 8), Vector3i(cx + 3, crown_y + 7, gz + 11), &"dstone", 0)
	st.fill_box_g(Vector3i(cx - 1, crown_y + 2, gz + 11), Vector3i(cx + 1, crown_y + 5, gz + 12), &"ward_sapphire", 2)
	st.put_g(cx, crown_y + 6, gz + 11, &"gold", 0)

	# Heavy Wrought-Iron Portcullis Ribs Descending From Upper Arch Throat (y=24..52, z=gz)!
	for px_bar: int in [-14, -9, -4, 0, 4, 9, 14]:
		var bx := cx + px_bar
		for ly in range(25, crown_y + 2):
			st.fill_box_g(Vector3i(bx, ly, gz - 1), Vector3i(bx + 1, ly, gz + 1), &"iron", 0 if (ly % 3 != 0) else 2)
		# Forged downward iron spike tips cleanly attached to bottom of each rib
		st.put_g(bx, 24, gz, &"iron", 3)
		st.put_g(bx, 23, gz, &"silver", 1)
	for ry: int in [28, 36, 44]:
		st.fill_box_g(Vector3i(cx - arch_hw - 1, ry, gz - 1), Vector3i(cx + arch_hw + 1, ry + 1, gz + 1), &"iron", 1)

	# =====================================================================
	# TWIN ETCHED RUNIC WARD-PILLARS CROWNED WITH SAPPHIRE & GOLD WARDING FLAMES!
	# =====================================================================
	for side: int in [-1, 1]:
		var px := cx + side * 27
		var pz := gz + 16
		# Massive stepped basalt-and-ashlar guardian pillar base (y=0..10)
		st.fill_box_g(Vector3i(px - 7, 0, pz - 7), Vector3i(px + 7, 4, pz + 7), &"dstone", 0)
		st.fill_box_g(Vector3i(px - 6, 5, pz - 6), Vector3i(px + 6, 9, pz + 6), &"basalt", 0)
		# Tie-masonry bridge linking pillar solidly back into gatehouse face
		st.fill_box_g(Vector3i(px - 4, 0, gz + 9), Vector3i(px + 4, 38, pz - 5), &"ashlar", 1)
		# Octagonal Etched Runic Ward-Pillar Shaft (y=10..48)
		for ly in range(10, 49):
			var pr := 5 if ly < 42 else 6
			var is_ring := (ly == 18 or ly == 30 or ly == 42 or ly == 47)
			for dz in range(-pr, pr + 1):
				for dx in range(-pr, pr + 1):
					if not _in_octagon(dx, dz, pr):
						continue
					var on_front_rune := (dz == pr and absi(dx) <= 1 and ly >= 14 and ly <= 40 and posmod(ly, 3) != 0)
					var on_side_rune := (dx == -side * pr and absi(dz) <= 1 and ly >= 14 and ly <= 40 and posmod(ly, 3) != 0)
					if is_ring and not _in_octagon(dx, dz, pr - 2):
						st.put_g(px + dx, ly, pz + dz, &"brass", 0)
					elif on_front_rune or on_side_rune:
						st.put_g(px + dx, ly, pz + dz, &"ward_sapphire" if (ly % 6 != 0) else &"gold_rune", 0)
					else:
						st.put_g(px + dx, ly, pz + dz, &"basalt" if (ly % 4 == 0) else &"granite", posmod(lx_hash(px + dx, ly, pz + dz), 4))
		# Sculpted Iron Brazier Bowl atop Pillar (y=49..55)
		for ly in range(49, 56):
			var br := 5.0 + float(ly - 49) * 0.45
			var ibr := ceili(br)
			for dz in range(-ibr, ibr + 1):
				for dx in range(-ibr, ibr + 1):
					var dd := sqrt(float(dx * dx + dz * dz))
					if dd <= br:
						if ly <= 50 or dd >= br - 1.5:
							st.put_g(px + dx, ly, pz + dz, &"gold" if ly == 55 else &"iron", 0)
						else:
							st.put_g(px + dx, ly, pz + dz, &"ward_sapphire" if dd > 2.5 else &"gold_rune", 0)
		# Roaring Sapphire & Gold Warding Flame Crown (y=55..70)!
		for ly in range(55, 71):
			var fr := maxf(0.8, 4.4 - float(ly - 55) * 0.25)
			var ifr := ceili(fr)
			for dz in range(-ifr, ifr + 1):
				for dx in range(-ifr, ifr + 1):
					if float(dx * dx + dz * dz) <= fr * fr:
						var fg := &"gold_rune" if (ly >= 62 or (dx * dx + dz * dz) <= 2) else &"ward_sapphire"
						st.put_g(px + dx, ly, pz + dz, fg, 2 if ly >= 64 else 0)
		st.add_light(Vector3(st.wp(px, 62, pz)) + Vector3(0.5, 0.5, 0.5), &"WARD_BLUE", 2.9, 18.0)

	# Live `HeraldryGenerator` Heraldic Protector Banner mounted on projecting Gatehouse Iron Arm (above arch left-center)!
	_stamp_wall_tapestry_z(st, cx, gz + 11, 61, 30, 17, arms)
	# Iron mounting struts bridging banner crossbar cleanly back to gatehouse parapet wall
	st.fill_box_g(Vector3i(cx - 10, 61, gz + 8), Vector3i(cx - 8, 62, gz + 12), &"iron", 0)
	st.fill_box_g(Vector3i(cx + 8, 61, gz + 8), Vector3i(cx + 10, 62, gz + 12), &"iron", 0)

	st.door_world_pos = st.wp(cx, 0, gz + 18)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(cx, 0, gz - 14)
	st.anchors["ward_arch_center"] = st.wp(cx, 20, gz)
	st.anchors["ward_pillar_west"] = st.wp(cx - 27, 56, gz + 16)
	st.anchors["ward_pillar_east"] = st.wp(cx + 27, 56, gz + 16)
	st.anchors["protector_banner"] = st.wp(cx, 48, gz + 12)


# ===================================================================== 4. forbidden_grimoire_scriptorium

static func _build_forbidden_grimoire_scriptorium(st: _ArcaneBuildState) -> void:
	var seed_v := int(st.plan["seed"])
	var arms: Dictionary = st.plan["arms"]
	var cx := 60
	var cz := 58

	# Grounded Obsidian-Slate Cellar Vault Floor with Crisp White Warded Salt Circle & Faint Violet Containment Glyphs!
	st.fill_ground_pad(&"obsidian", &"drock")
	for lz in range(4, st.lot.z - 4):
		for lx in range(4, st.lot.x - 4):
			var d := Vector2(float(lx - cx), float(lz - cz)).length()
			# Double-ringed Warded Salt Circle around the chained lectern (r=26 and r=29)!
			if absf(d - 28.0) <= 1.25:
				st.put_g(lx, -1, lz, &"chalk_salt", 0)
			elif absf(d - 23.0) <= 0.9:
				var is_glyph := (posmod(lx + lz, 4) == 0)
				st.put_g(lx, -1, lz, &"void_violet" if is_glyph else &"chalk_salt", 1)
			elif posmod(lx, 7) == 0 or posmod(lz, 7) == 0:
				st.put_g(lx, -1, lz, &"mortar", 1)
			else:
				st.put_g(lx, -1, lz, &"obsidian" if posmod((lx / 7) + (lz / 7), 2) == 0 else &"slate", posmod(lx + lz + seed_v, 4))

	# Raised Salt Dust Mound Rim at Cardinal Points of the Salt Circle (y=0)
	for deg_i in range(0, 360, 4):
		var rad := deg_to_rad(float(deg_i))
		var sx := cx + roundi(cos(rad) * 28.0)
		var sz := cz + roundi(sin(rad) * 28.0)
		st.put_g(sx, 0, sz, &"chalk_salt", 0 if (deg_i % 8 == 0) else 1)

	# L-Shaped Vaulted Obsidian-Slate Cellar Walls (open +Z/+X for dramatic chiaroscuro 3/4 view!)
	for ly in range(0, 70):
		for lx in range(8, 112):
			for lz in range(8, 14):
				if ly <= 6:
					st.put_g(lx, ly, lz, &"obsidian", posmod(lx + ly, 4))
				else:
					st.put_ashlar(lx, ly, lz, &"slate" if (ly % 5 != 0) else &"basalt")
		for lz in range(14, 102):
			for lx in range(8, 14):
				if ly <= 6:
					st.put_g(lx, ly, lz, &"obsidian", posmod(lz + ly, 4))
				else:
					st.put_ashlar(lx, ly, lz, &"slate" if (lz % 5 != 0) else &"basalt")

	# Heavy Dark Basalt Cellar Rib Piers & Overhead Vault Arch Stubs
	for px_c: int in [14, 46, 78, 108]:
		st.fill_box_g(Vector3i(px_c - 2, 0, 13), Vector3i(px_c + 2, 69, 17), &"basalt", 0)
		st.tube_g(Vector3(px_c, 64.0, 16.0), Vector3(px_c, 74.0, 31.0), 2.0, 1.5, &"basalt")
	for pz_c: int in [44, 72, 98]:
		st.fill_box_g(Vector3i(13, 0, pz_c - 2), Vector3i(17, 69, pz_c + 2), &"basalt", 0)
		st.tube_g(Vector3(16.0, 64.0, pz_c), Vector3(30.0, 74.0, pz_c), 2.0, 1.5, &"basalt")

	# Live `HeraldryGenerator` Sunken Cloister Banner on Back Wall Left Bay (center x=30, y=24..56, z=15)
	_stamp_wall_tapestry_z(st, 30, 15, 56, 24, 17, arms)

	# Recessed Forbidden Grimoire Wall Alcove Behind Center (x=52..72, y=16..52, z=11..15) with Skull-Clasped Tomes
	st.fill_box_g(Vector3i(51, 14, 13), Vector3i(73, 54, 16), &"basalt", 0)
	st.fill_box_g(Vector3i(53, 16, 12), Vector3i(71, 51, 16), &"obsidian", 0)
	for sh_y: int in [18, 29, 40]:
		st.fill_box_g(Vector3i(53, sh_y, 12), Vector3i(71, sh_y + 1, 16), &"ironwood", 0)
		for bx in range(54, 70, 3):
			var bg: StringName = &"book_obsidian" if (bx % 2 == 0) else &"grim_velvet"
			st.fill_box_g(Vector3i(bx, sh_y + 2, 13), Vector3i(bx + 1, sh_y + 8, 16), bg, posmod(bx + sh_y, 3))
			st.put_g(bx, sh_y + 5, 16, &"silver" if (bx % 4 == 0) else &"bone", 0)

	# =====================================================================
	# CENTERPIECE: Iron-Chained Grim Velvet Lectern & Open Forbidden Grimoire (cx=60, cz=58)
	# =====================================================================
	# Stepped octagonal obsidian lectern dais (y=0..4)
	for ly in range(0, 5):
		var dr := 11 if ly <= 2 else 9
		for dz in range(-dr, dr + 1):
			for dx in range(-dr, dr + 1):
				if _in_octagon(dx, dz, dr):
					st.put_g(cx + dx, ly, cz + dz, &"basalt" if ly == 4 else &"obsidian", posmod(dx + dz, 3))
	# Heavy Forged Iron & Ironwood Lectern Pillar (y=5..24)
	st.fill_box_g(Vector3i(cx - 4, 5, cz - 4), Vector3i(cx + 4, 24, cz + 4), &"ironwood", 0)
	for rib_y: int in [8, 15, 22]:
		st.fill_box_g(Vector3i(cx - 5, rib_y, cz - 5), Vector3i(cx + 5, rib_y + 1, cz + 5), &"iron", 1)
	# Matte Grim Velvet Altar Cloth Draped Over Lectern (STRICT STYLE_RULES §3.4: sway=0, glow=false, Surface.CLOTH!)
	for ly in range(11, 25):
		for dx in range(-6, 7):
			var is_hem := (ly == 11 or absi(dx) == 6)
			st.put_g(cx + dx, ly, cz + 5, &"her_fringe" if is_hem else &"grim_velvet", 0 if (ly % 2 == 0) else 1)
	# Slanted Grim Velvet Desk Slope (y=24..31, z=cz-7..cz+7)
	for dz in range(-7, 8):
		var sy := 28 - int(round(float(dz) * 0.42))
		st.fill_box_g(Vector3i(cx - 11, sy - 2, cz + dz), Vector3i(cx + 11, sy, cz + dz), &"ironwood", 0)
		st.fill_box_g(Vector3i(cx - 10, sy + 1, cz + dz), Vector3i(cx + 10, sy + 1, cz + dz), &"grim_velvet", 0)
		if dz >= -5 and dz <= 5:
			# Massive Iron-Cornered Bound Forbidden Grimoire Open to Violet-Inked Sigils!
			st.fill_box_g(Vector3i(cx - 9, sy + 2, cz + dz), Vector3i(cx + 9, sy + 2, cz + dz), &"book_obsidian", 0)
			for dx in range(-8, 9):
				if dx == 0:
					st.put_g(cx + dx, sy + 3, cz + dz, &"iron", 0)
				elif absi(dx) == 8 or absi(dz) == 5:
					st.put_g(cx + dx, sy + 3, cz + dz, &"iron", 1)
				else:
					var on_sigil := (dx == -4 and absi(dz) <= 2) or (dz == 0 and absi(dx + 4) <= 2) or (absi((dx - 4) * (dx - 4) + dz * dz - 6) <= 1)
					var pg: StringName = &"void_violet" if on_sigil else (&"ink_black" if (dz % 2 == 0 and dx > 0) else &"parchment")
					st.put_g(cx + dx, sy + 3, cz + dz, pg, 0)
	# Heavy Draped Wrought-Iron Chains Binding the Grimoire Down to 4 Grounded Iron Floor Rings!
	var chain_anchors := [
		[Vector3(cx - 9, 27, cz + 5), Vector3(cx - 16, 1, cz + 12)],
		[Vector3(cx + 9, 27, cz + 5), Vector3(cx + 16, 1, cz + 12)],
		[Vector3(cx - 9, 30, cz - 5), Vector3(cx - 15, 1, cz - 12)],
		[Vector3(cx + 9, 30, cz - 5), Vector3(cx + 15, 1, cz - 12)],
	]
	for ca: Array in chain_anchors:
		var p0: Vector3 = ca[0]
		var p1: Vector3 = ca[1]
		var mid := p0.lerp(p1, 0.5) - Vector3(0.0, 5.5, 0.0)
		st.tube_g(p0, mid, 0.95, 0.95, &"iron")
		st.tube_g(mid, p1, 0.95, 0.95, &"iron")
		var fi := Vector3i(roundi(p1.x), 0, roundi(p1.z))
		st.fill_box_g(fi - Vector3i(1, 0, 1), fi + Vector3i(1, 2, 1), &"iron", 0)

	# =====================================================================
	# VIOLET-GLOWING CONTAINMENT BELL-JAR ON BASALT PEDESTAL (Right-Back: lx=94, lz=42)
	# =====================================================================
	var bx := 94
	var bz := 42
	# Carved Basalt Pedestal (y=0..24) with Brass Containment Collar
	st.fill_box_g(Vector3i(bx - 7, 0, bz - 7), Vector3i(bx + 7, 4, bz + 7), &"obsidian", 0)
	st.fill_box_g(Vector3i(bx - 5, 5, bz - 5), Vector3i(bx + 5, 22, bz + 5), &"basalt", 0)
	st.fill_box_g(Vector3i(bx - 7, 23, bz - 7), Vector3i(bx + 7, 25, bz + 7), &"brass", 0)
	# Central Silver-Iron Containment Filament Stem rising from pedestal center up into top brass finial (0 floaters!)
	st.fill_box_g(Vector3i(bx, 25, bz), Vector3i(bx, 51, bz), &"silver", 0)
	# Pulsing Violet Void-Shard Core suspended on the filament inside the Bell-Jar (y=32..44)!
	for dy in range(-6, 7):
		var vr := 4.4 - absf(float(dy)) * 0.58
		var ivr := ceili(vr)
		for dz in range(-ivr, ivr + 1):
			for dx in range(-ivr, ivr + 1):
				if absf(float(dx)) + absf(float(dz)) <= vr:
					var is_heart := absi(dx) <= 1 and absi(dz) <= 1 and absi(dy) <= 2
					st.put_g(bx + dx, 38 + dy, bz + dz, &"void_core" if is_heart else &"void_violet", 0 if is_heart else 1)
	# Thick Blown-Glass Containment Bell-Jar Dome with Brass Straps & Open Front Viewing Window (y=26..51)!
	for ly in range(26, 52):
		var br := 6.6 if ly < 44 else sqrt(maxf(0.0, 49.0 - float((ly - 44) * (ly - 44))))
		var ibr := ceili(br)
		for dz in range(-ibr, ibr + 1):
			for dx in range(-ibr, ibr + 1):
				var dd := sqrt(float(dx * dx + dz * dz))
				var inner_r := 0.0 if ly >= 49 else (br - 1.65)
				if dd >= inner_r and dd <= br + 0.45:
					var is_strap := (ly == 26 or ly == 36 or ly == 44 or absi(dx) <= 0 or absi(dz) <= 0)
					if is_strap:
						st.put_g(bx + dx, ly, bz + dz, &"brass", 0)
					else:
						# Leave clean vertical front viewing panes open between ribs so the violet void-shard shines brightly!
						var is_front_pane := (ly >= 28 and ly <= 42 and dz > 0 and absi(dx) >= 2 and absi(dx) <= 4)
						if not is_front_pane:
							st.put_g(bx + dx, ly, bz + dz, &"glass_jar", 0 if (ly % 3 != 0) else 2)
	st.fill_box_g(Vector3i(bx - 1, 51, bz - 1), Vector3i(bx + 1, 55, bz + 1), &"brass", 0)
	st.add_light(Vector3(st.wp(bx, 38, bz)) + Vector3(0.5, 0.5, 0.5), &"VOID_VIOLET", 3.1, 17.0)

	# =====================================================================
	# COPPER DISTILLATION ALEMBIC BENCH & DRIPPING BEESWAX CANDLES (Left Wall: lx=18..34, lz=48..82)
	# =====================================================================
	# Heavy Dark Oak Alchemy Workbench (y=0..18)
	for lz_leg: int in [50, 78]:
		st.fill_box_g(Vector3i(18, 0, lz_leg), Vector3i(20, 16, lz_leg + 2), &"doak", 0)
		st.fill_box_g(Vector3i(31, 0, lz_leg), Vector3i(33, 16, lz_leg + 2), &"doak", 0)
	st.fill_box_g(Vector3i(17, 16, 48), Vector3i(34, 18, 82), &"walnut", 0)
	# Copper Retort Furnace & Bulbous Alembic Boiler (x=25, z=56, y=19..33)
	st.fill_box_g(Vector3i(21, 19, 52), Vector3i(29, 23, 60), &"iron", 1)
	st.fill_box_g(Vector3i(23, 21, 58), Vector3i(27, 22, 60), &"ley_amber", 0)  # furnace ember grate
	st.ell_g(Vector3(25.0, 27.5, 56.0), Vector3(4.2, 4.5, 4.2), &"copper")
	# Curved Brass/Glass Alembic Condenser Swan-Neck arching smoothly into Receiving Flask (z=56 -> z=70)!
	st.tube_g(Vector3(25.0, 31.5, 56.0), Vector3(25.0, 38.0, 62.0), 1.3, 1.1, &"copper")
	st.tube_g(Vector3(25.0, 38.0, 62.0), Vector3(25.0, 28.0, 70.0), 1.1, 1.0, &"glass_jar")
	# Glowing Amethyst Receiving Flask seated on wooden stand at (x=25, z=70, y=19..28)
	st.fill_box_g(Vector3i(22, 19, 67), Vector3i(28, 20, 73), &"doak", 0)
	st.ell_g(Vector3(25.0, 24.0, 70.0), Vector3(3.4, 3.6, 3.4), &"amethyst_liq")
	st.fill_box_g(Vector3i(24, 27, 69), Vector3i(26, 29, 71), &"glass_jar", 0)
	# Clustered Dripping Beeswax Candles around the Salt Circle & Bench!
	_stamp_candelabrum(st, 92, 76, 32)
	_stamp_single_candle(st, 30, 19, 77, 6)
	_stamp_single_candle(st, 27, 19, 79, 4)
	_stamp_single_candle(st, cx - 20, 0, cz + 20, 9)
	_stamp_single_candle(st, cx + 20, 0, cz + 20, 7)

	st.door_world_pos = st.wp(cx, 0, st.lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, st.lot.z - 6)
	st.walk_target_world = st.wp(cx, 0, cz + 24)
	st.anchors["grimoire_lectern"] = st.wp(cx, 30, cz)
	st.anchors["containment_bell_jar"] = st.wp(bx, 38, bz)
	st.anchors["alembic_bench"] = st.wp(25, 28, 62)
	st.anchors["salt_circle_center"] = st.wp(cx, 0, cz)


# ===================================================================== Shared Ornate Prop & Heraldry Helpers

static func lx_hash(x: int, y: int, z: int) -> int:
	return absi(x * 31 + y * 17 + z * 13)


static func _on_pentacle_edge(dx: float, dz: float, radius: float) -> bool:
	var verts: Array[Vector2] = []
	for k in 5:
		var a := -PI * 0.5 + float(k) * TAU / 5.0
		verts.append(Vector2(cos(a) * radius, sin(a) * radius))
	var p := Vector2(dx, dz)
	for k in 5:
		var a: Vector2 = verts[k]
		var b: Vector2 = verts[(k + 2) % 5]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
		if p.distance_to(a + ab * t) <= 0.95:
			return true
	return false


static func _stamp_ring3d(
	st: _ArcaneBuildState,
	center: Vector3,
	u_axis: Vector3,
	v_axis: Vector3,
	radius: float,
	tube_r: float,
	main_g: StringName,
	accent_g: StringName
) -> void:
	var steps := 72
	var prev_v := Vector3i(-9999, -9999, -9999)
	for i in range(steps + 1):
		var ang := float(i) * TAU / float(steps)
		var pt := center + (u_axis * cos(ang) + v_axis * sin(ang)) * radius
		var grp: StringName = accent_g if (i % 6 == 0) else main_g
		var ir := ceili(tube_r)
		var r2 := tube_r * tube_r
		for dy in range(-ir, ir + 1):
			for dz in range(-ir, ir + 1):
				for dx in range(-ir, ir + 1):
					if float(dx * dx + dy * dy + dz * dz) <= r2:
						st.put_g(roundi(pt.x) + dx, roundi(pt.y) + dy, roundi(pt.z) + dz, grp, 0 if dy >= 0 else 1)
		var cur_v := Vector3i(roundi(pt.x), roundi(pt.y), roundi(pt.z))
		if i > 0 and cur_v != prev_v:
			st.line6_g(prev_v, cur_v, main_g, 1)
		prev_v = cur_v


static func _stamp_candelabrum(st: _ArcaneBuildState, cx: int, cz: int, top_y: int) -> void:
	# Forged wrought-iron tripod foot + fluted stem + 3 curved candle branches + beeswax tapers!
	for off: Vector3i in [Vector3i(-4, 0, -2), Vector3i(4, 0, -2), Vector3i(0, 0, 4)]:
		st.line6_g(Vector3i(cx, 0, cz) + off, Vector3i(cx, 8, cz), &"iron", 0)
		st.fill_box_g(Vector3i(cx, 0, cz) + off, Vector3i(cx, 1, cz) + off, &"iron", 1)
	st.fill_box_g(Vector3i(cx - 1, 6, cz - 1), Vector3i(cx + 1, top_y, cz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 2, top_y - 12, cz - 2), Vector3i(cx + 2, top_y - 11, cz + 2), &"brass", 0)
	# 3 Candle Arms (center + left + right)
	st.tube_g(Vector3(cx, top_y - 6, cz), Vector3(cx - 6, top_y - 2, cz), 0.9, 0.85, &"iron")
	st.tube_g(Vector3(cx, top_y - 6, cz), Vector3(cx + 6, top_y - 2, cz), 0.9, 0.85, &"iron")
	for c_pos: Vector3i in [Vector3i(cx, top_y + 1, cz), Vector3i(cx - 6, top_y - 1, cz), Vector3i(cx + 6, top_y - 1, cz)]:
		st.fill_box_g(c_pos - Vector3i(1, 1, 1), c_pos + Vector3i(1, 0, 1), &"brass", 0)
		st.fill_box_g(c_pos, c_pos + Vector3i(0, 4, 0), &"wax_cream", 0)
		st.put_g(c_pos.x, c_pos.y + 5, c_pos.z, &"candle_flame", 0)
		st.put_g(c_pos.x, c_pos.y + 6, c_pos.z, &"candle_flame", 1)
	st.add_light(Vector3(st.wp(cx, top_y + 7, cz)) + Vector3(0.5, 0.5, 0.5), &"CANDLE", 2.4, 15.0)


static func _stamp_single_candle(st: _ArcaneBuildState, cx: int, base_y: int, cz: int, h: int) -> void:
	st.fill_box_g(Vector3i(cx - 1, base_y, cz - 1), Vector3i(cx + 1, base_y, cz + 1), &"brass", 0)
	st.fill_box_g(Vector3i(cx, base_y + 1, cz), Vector3i(cx, base_y + h, cz), &"wax_cream", 0)
	st.put_g(cx, base_y + h + 1, cz, &"candle_flame", 0)
	st.put_g(cx, base_y + h + 2, cz, &"candle_flame", 1)


## Stamps a matte non-swaying `HeraldryGenerator` Collegium wall tapestry facing +Z!
static func _stamp_wall_tapestry_z(
	st: _ArcaneBuildState,
	cx: int,
	z_face: int,
	y_top: int,
	y_bot: int,
	bw: int,
	arms: Dictionary
) -> void:
	var half_w := bw / 2
	var bx0 := cx - half_w
	var bh := y_top - y_bot + 1
	# Iron mounting rod & finial caps anchored cleanly into wall behind (z_face - 1..z_face)
	st.fill_box_g(Vector3i(bx0 - 2, y_top + 1, z_face - 1), Vector3i(bx0 + bw + 1, y_top + 2, z_face + 1), &"iron", 0)
	st.fill_box_g(Vector3i(bx0 - 3, y_top + 1, z_face), Vector3i(bx0 - 3, y_top + 2, z_face + 1), &"gold", 0)
	st.fill_box_g(Vector3i(bx0 + bw + 2, y_top + 1, z_face), Vector3i(bx0 + bw + 2, y_top + 2, z_face + 1), &"gold", 0)

	var div := String(arms.get("division", "plain")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", String(arms.get("field_primary", "azure")))))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var ch := String(arms.get("charge", "star")).to_lower()
	var b_shape := String(arms.get("banner_shape", "rectangular")).to_lower()

	var ch_w := mini(bw - 4, 13)
	var ch_h := ch_w
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := maxi(3, (bh - ch_h) / 3)

	for ly in range(y_bot, y_top + 1):
		var v := y_top - ly
		for u in range(bw):
			var lx := bx0 + u
			var notch_dist := absi(u - half_w)
			if b_shape == "swallowtail":
				var min_keep := v - (bh - 8)
				if min_keep > 0 and notch_dist < min_keep:
					continue
			var is_bot := (ly == y_bot) or (b_shape == "swallowtail" and v >= (bh - 8) and notch_dist == v - (bh - 8))
			var is_trim := (v == 0 or u == 0 or u == bw - 1)
			var fg: StringName
			var fsh := 0
			var proud := false

			if is_bot or is_trim:
				fg = &"her_fringe"
				fsh = 0 if ((u + v) % 2 == 0) else 1
			else:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (v * 1000) / maxi(1, bh - 4)
				var slot := HeraldryGenerator._division_slot_at(div, nx, ny)
				fg = g1 if slot == 0 else g2
				fsh = 1 if (u == 3 or u == bw - 4) else 0
				var cu := u - ch_u0
				var cv_i := v - ch_v0
				if cu >= 0 and cu < ch_w and cv_i >= 0 and cv_i < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv_i * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					if HeraldryGenerator.sample_charge_glyph(ch, gx, gy):
						fg = gc
						fsh = 0
						proud = true

			st.put_g(lx, ly, z_face, fg, fsh)
			if proud:
				st.put_g(lx, ly, z_face + 1, fg, 0)


static func _stamp_freestanding_banner(st: _ArcaneBuildState, sx: int, sz: int, arms: Dictionary, mast_h: int) -> void:
	st.fill_box_g(Vector3i(sx - 4, 0, sz - 4), Vector3i(sx + 4, 3, sz + 4), &"basalt", 0)
	st.fill_box_g(Vector3i(sx - 1, 3, sz - 1), Vector3i(sx, mast_h, sz), &"iron", 0)
	st.fill_box_g(Vector3i(sx - 1, mast_h + 1, sz - 1), Vector3i(sx, mast_h + 5, sz), &"gold", 0)
	st.fill_box_g(Vector3i(sx - 1, mast_h - 4, sz), Vector3i(sx, mast_h - 3, sz + 2), &"iron", 0)
	_stamp_wall_tapestry_z(st, sx, sz + 2, mast_h - 5, mast_h - 31, 15, arms)


# ===================================================================== Geometry & 4-Way Rotation Helpers

static func _in_octagon(dx: int, dz: int, r: int) -> bool:
	var ax := absi(dx)
	var az := absi(dz)
	if ax > r or az > r:
		return false
	return (ax + az) <= roundi(float(r) * 1.42)


static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)


static func _rot_world_pt(wp_src: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := wp_src - s_origin
	var rp := _rot_local_pt(lp, canon_lot, facing)
	return d_origin + rp


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


static func _blit_and_transform(
	src: VoxelVolume,
	s_origin: Vector3i,
	canon_lot: Vector3i,
	dst: VoxelVolume,
	d_origin: Vector3i,
	dest_lot: Vector3i,
	facing: Vector3i,
	res: Dictionary
) -> Dictionary:
	var ssz := src.get_size()
	var dsz := dst.get_size()
	var sdata := src.get_data()
	var ssx := ssz.x
	var sszz := ssz.z

	for ly in range(-GROUND_PAD_DEPTH, canon_lot.y):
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

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
	out["anchors"] = new_anchors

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
		"diorama_id": String(res["diorama_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
		"blazon": String((res["arms"] as Dictionary).get("blazon", "")),
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _ArcaneBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i

	var door_world_pos: Vector3i
	var door_facing := Vector3i(0, 0, 1)
	var walk_start_world: Vector3i
	var walk_target_world: Vector3i
	var anchors := {}
	var lights: Array = []

	func _init(v: VoxelVolume, p: VoxelPalette, pl: Dictionary, o: Vector3i, ls: Vector3i) -> void:
		vol = v
		pal = p
		plan = pl
		origin = o
		lot = ls
		door_world_pos = o + Vector3i(ls.x / 2, 0, ls.z - 8)
		walk_start_world = o + Vector3i(ls.x / 2, 0, ls.z - 10)
		walk_target_world = o + Vector3i(ls.x / 2, 0, ls.z / 2)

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
		var g: StringName = group if pal.groups.has(group) else &"ashlar"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func put_ashlar(lx: int, ly: int, lz: int, group := &"ashlar") -> void:
		var p := wp(lx, ly, lz)
		put_w(p, Masonry.ashlar(pal, p.x, p.y, p.z, group))

	func shade_for(n: Vector3, group: StringName) -> int:
		var g: StringName = group if pal.groups.has(group) else &"ashlar"
		var arr: Array = pal.groups[g]
		var d := n.normalized().dot(LIGHT_DIR.normalized()) if n.length_squared() > 1e-6 else 0.0
		var s := 0 if d > 0.48 else (1 if d > 0.05 else (2 if d > -0.35 else 3))
		return mini(s, arr.size() - 1)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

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

	func ell_g(c: Vector3, r: Vector3, group: StringName) -> void:
		var rx := maxf(0.65, r.x)
		var ry := maxf(0.65, r.y)
		var rz := maxf(0.65, r.z)
		var x0 := floori(c.x - rx)
		var x1 := ceili(c.x + rx)
		var y0 := floori(c.y - ry)
		var y1 := ceili(c.y + ry)
		var z0 := floori(c.z - rz)
		var z1 := ceili(c.z + rz)
		for y in range(y0, y1 + 1):
			var ny := (float(y) + 0.5 - c.y) / ry
			var ny2 := ny * ny
			if ny2 > 1.0:
				continue
			for z in range(z0, z1 + 1):
				var nz := (float(z) + 0.5 - c.z) / rz
				var nyz2 := ny2 + nz * nz
				if nyz2 > 1.0:
					continue
				for x in range(x0, x1 + 1):
					var nx := (float(x) + 0.5 - c.x) / rx
					if nx * nx + nyz2 <= 1.0:
						put_g(x, y, z, group, shade_for(Vector3(nx, ny, nz), group))

	func tube_g(a: Vector3, b: Vector3, ra: float, rb: float, group: StringName) -> void:
		var dist := a.distance_to(b)
		var steps := maxi(4, int(ceil(dist * 2.4)))
		var prev_v := Vector3i(roundi(a.x), roundi(a.y), roundi(a.z))
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var p := a.lerp(b, t)
			var r := maxf(0.82, lerpf(ra, rb, t))
			var x0 := floori(p.x - r)
			var x1 := ceili(p.x + r)
			var y0 := floori(p.y - r)
			var y1 := ceili(p.y + r)
			var z0 := floori(p.z - r)
			var z1 := ceili(p.z + r)
			var r2 := r * r
			for y in range(y0, y1 + 1):
				var dy := float(y) + 0.5 - p.y
				for z in range(z0, z1 + 1):
					var dz := float(z) + 0.5 - p.z
					var dyz := dy * dy + dz * dz
					if dyz > r2:
						continue
					for x in range(x0, x1 + 1):
						var dx := float(x) + 0.5 - p.x
						if dx * dx + dyz <= r2:
							put_g(x, y, z, group, shade_for(Vector3(dx, dy, dz), group))
			var cur_v := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
			if cur_v != prev_v:
				line6_g(prev_v, cur_v, group, 1)
				prev_v = cur_v

	func fill_ground_pad(surface_group := &"slate", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"ashlar"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"CANDLE", energy := 1.8, rng := 12.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"arms": (plan["arms"] as Dictionary).duplicate(true),
			"arms_validation": HeraldryGenerator.validate_arms(plan["arms"] as Dictionary),
			"volume": vol,
			"palette": pal,
			"palette_size": maxi(0, (pal.get("_entries") as Array).size() - 1),
			"palette_audit": ArcaneAcademyVoxelBuilder.audit_palette(pal),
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
			"anchors": anchors,
			"lights": lights,
		}
		res["hash"] = ArcaneAcademyVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
