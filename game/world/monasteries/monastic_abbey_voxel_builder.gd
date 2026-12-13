class_name MonasticAbbeyVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Monastic Abbeys, Cloister Physic Gardens,
## Illuminated Reliquary High Altars, Hospitalier Infirmaries & Abbey Brewhouses
## (`game/world/monasteries/`).
##
## Exact 4 serene medieval monastic voxel dioramas (1/16 m Barony voxel scale, 4-way cardinal facing):
##   1. `cloister_physic_garden_garth` — Vaulted limestone cloister arcade framing a sunlit
##                                       symmetrical four-quadrant medicinal herb garden with
##                                       carved central octagonal stone fountain, lavender/sage/
##                                       feverfew/sunbloom beds, timber garden bench & abbey banner.
##   2. `abbey_reliquary_high_altar`   — Soaring Gothic ashlar apse with stained-glass lancet
##                                       triptych, crimson-and-gold matte altar cloth (STYLE_RULES
##                                       §3.4), gilded gem-set Saint's Reliquary casket flanked by
##                                       tall beeswax altar tapers, kneeling pilgrims' rail & banner.
##   3. `hospitalier_infirmary_ward`   — Bright timber-beamed abbey hospice hall with rows of neat
##                                       linen sickbeds, apothecary poultice & mortar table, herb
##                                       drying bundles hanging from the eaves & warm brazier.
##   4. `monastic_apiary_and_brewhouse`— Woven straw bee-skep hives sheltered under a mossy timber
##                                       lean-to beside copper brewing mash-tun, oak fermentation
##                                       casks & honey-press bench.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (169/255)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture abbey order banners
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"cloister_physic_garden_garth",
	&"abbey_reliquary_high_altar",
	&"hospitalier_infirmary_ward",
	&"monastic_apiary_and_brewhouse",
]

const LOT_SIZES := {
	&"cloister_physic_garden_garth": Vector3i(128, 86, 120),
	&"abbey_reliquary_high_altar":   Vector3i(124, 96, 114),
	&"hospitalier_infirmary_ward":   Vector3i(124, 84, 112),
	&"monastic_apiary_and_brewhouse": Vector3i(124, 84, 112),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.74, 0.58)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, altar frontal, linen sheet, blanket, kneeler, banner & heraldic fabric group strictly
## audited against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"altar_crimson",
	&"altar_gold",
	&"linen_cloth",
	&"wool_blanket",
	&"velvet_kneeler",
	&"canvas",
	&"rope",
	&"burlap",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated serene medieval monastic palette (169 entries including 7 HeraldryGenerator tinctures, < 255).
const _MONASTIC_PALETTE_GROUPS := [
	# Abbey limestone, ashlar, roofs, plaster & garden earth (37)
	[&"grass",          ["#547b34", "#466a2a", "#638d3e", "#3a5922"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",           ["#3e6d2c", "#4f8238", "#2f5621"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"soil",           ["#5e4328", "#4d361f", "#6e5032", "#3e2b18"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"gravel",         ["#b8ae9c", "#a69c8a", "#c8bfae"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",      ["#d8ceb8", "#c8bca4", "#b5a890", "#e6decb"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",         ["#aba294", "#988f82", "#847c70", "#bdb4a6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",         ["#5f5a53", "#4e4a44", "#716b63"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#4b545e", "#3d454e", "#5c6672", "#30373f"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"clay_tile",      ["#b65f3e", "#9f4f32", "#c8704e", "#874027"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",         ["#968d7d", "#837b6c"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster",        ["#efe6d2", "#dfd4bc", "#ccc0a6"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",          ["#2c2926", "#22201d", "#373430"],            0.0, false, VoxelPalette.Surface.STONE],

	# Monastic oak joinery, bee-skep straw, golden honey, beeswax & pottery (25)
	[&"oak",            ["#765232", "#624328", "#4e351e", "#8a623e"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",           ["#462f1c", "#362314", "#27180d"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",          ["#986e44", "#835d38", "#6e4d2d", "#aa8054"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"shingle",        ["#604832", "#4d3927", "#72573e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"straw",          ["#e2c05c", "#cea846", "#b69034", "#f0d276"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"honey",          ["#f2b024", "#d68d14", "#ffd258"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"wax",            ["#f6edd4", "#e0d5b6"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"terracotta",     ["#b4613d", "#944d2f"],                       0.0, false, VoxelPalette.Surface.STONE],

	# Metals, hammered copper mash-tun, gilded reliquary & fountain water (21)
	[&"iron",           ["#4a4e56", "#393c43", "#282b31", "#5e636e"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",         ["#cc6e3e", "#ad562b", "#e38754", "#85401f"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#e4b646", "#c6962f", "#9e741e", "#f6ce68"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#fde67a", "#e8be3a", "#c0921c"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"water",          ["#3a8ab6", "#28709a", "#5eaad0", "#8ad0e6"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"ale_foam",       ["#f8eed0", "#d89a2c"],                       0.0, false, VoxelPalette.Surface.MATTE],

	# Cloister Physic Garden medicinal flora, apothecary vials & illuminated codices (24)
	[&"herb_leaf",      ["#3a6e2a", "#4e8438", "#2c5820", "#629648"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"sage_leaf",      ["#709074", "#5a785e", "#88a88c"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"lavender",       ["#7e54b4", "#9a70d0", "#603a92"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"feverfew",       ["#faf6e8", "#f2c634", "#e2dcd0"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"sunbloom",       ["#f4b826", "#e09018", "#ffd65c"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"dried_herb",     ["#6e663a", "#58522d", "#867a4a"],            0.0, false, VoxelPalette.Surface.LEAF],
	[&"glass_vial",     ["#2e6ea8", "#388c4e", "#ba6a1e"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"parchment",      ["#f6edd4", "#daceb2"],                       0.0, false, VoxelPalette.Surface.MATTE],

	# Matte Non-Swaying Cloth, Altar Frontal, Infirmary Linen & Banners (STRICT STYLE_RULES §3.4!) (25)
	[&"altar_crimson",  ["#a02024", "#be3032", "#741216"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"altar_gold",     ["#dab03a", "#eec85c", "#a8801e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_cloth",    ["#f6f0e2", "#e4dcc9", "#cdc4b0"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wool_blanket",   ["#4c6e56", "#3a5644", "#62866c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_kneeler", ["#7a1e2e", "#962e3e", "#5a121e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canvas",         ["#e0d4b8", "#c9bb9d", "#b0a283"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",           ["#ae9464", "#90784c"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"burlap",         ["#a48a5e", "#887048"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#d6a830", "#f0d66a", "#9e7818"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: Stained-Glass Lancets, Altar Candle Flames, Brazier Embers & Reliquary Halo (16)
	[&"stained_ruby",   ["#c81a28", "#e83440"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_cobalt", ["#1c50cc", "#3e78ee"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_gold",   ["#e6aa1e", "#f6ce4c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_emerald",["#189e48", "#3ac86c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"candle_flame",   ["#ffea8a", "#ff9e24"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ember",          ["#ff7c1c", "#d63e10"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",           ["#ffe47e", "#ffb83c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"halo_gold",      ["#f5c838", "#e0a21c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"cloister", "physic_garden", "garth", "cloister_garth", "herb_garden":
			return &"cloister_physic_garden_garth"
		"altar", "reliquary", "high_altar", "shrine", "apse", "reliquary_altar":
			return &"abbey_reliquary_high_altar"
		"infirmary", "hospitalier", "hospice", "infirmary_ward", "ward":
			return &"hospitalier_infirmary_ward"
		"apiary", "brewhouse", "skep", "brewery", "monastic_brewhouse":
			return &"monastic_apiary_and_brewhouse"
	return &"cloister_physic_garden_garth"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries (169/255),
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_monastic_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"monastic_abbeys"
	for row: Array in _MONASTIC_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	for t: String in HeraldryGenerator.ALL_TINCTURES:
		var spec: Dictionary = HeraldryGenerator.TINCTURE_SPEC[t]
		var gname: StringName = spec["palette_group"]
		pal.register_group(
			gname,
			[String(spec["hex"]), String(spec["light"]), String(spec["dark"])],
			0.0,
			false,
			VoxelPalette.Surface.CLOTH
		)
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
		"ok": pal_count < 255 and sway_bad == 0 and glow_bad == 0 and surf_bad == 0 \
			and CLOTH_SHADER_ROUGHNESS >= 0.85 and CLOTH_SHADER_METALLIC == 0.0,
		"palette_size": pal_count,
		"cloth_ids": cloth_ids,
		"sway_violations": sway_bad,
		"glow_violations": glow_bad,
		"surface_violations": surf_bad,
		"cloth_roughness": CLOTH_SHADER_ROUGHNESS,
		"cloth_metallic": CLOTH_SHADER_METALLIC,
	}


static func _resolve_abbey_arms(spec: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var eid := _safe_int(spec.get("abbey_id", p_seed * 23 + 409), p_seed * 23 + 409)
	var cid := String(spec.get("culture_id", "imperial"))
	var opts := {
		"entity_kind": "monastic_abbey",
		"entity_name": String(spec.get("abbey_name", "Abbey of the Silver Cloister")),
		"banner_shape": String(spec.get("banner_shape", "swallowtail")),
		"division": String(spec.get("division", "cross")),
		"field_primary": String(spec.get("field_primary", "azure")),
		"field_secondary": String(spec.get("field_secondary", "argent")),
		"charge": String(spec.get("charge", "crown")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
	}
	return HeraldryGenerator.generate_arms(p_seed, eid, cid, opts)


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_azure"


## Pure deterministic planner for all 4 serene medieval monastic voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"cloister_physic_garden_garth")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8101))), 8101)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(124, 84, 112))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_abbey_arms(spec, p_seed)

	return {
		"version": 1,
		"diorama_id": did,
		"assembly_id": did,
		"seed": p_seed,
		"facing": facing,
		"lot_size": rot_lot,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms,
		"abbey_name": String(arms.get("entity_name", "Abbey of the Silver Cloister")),
	}


## Builds the planned monastic diorama into `world` anchored at `origin` (origin.y = ground level).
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
	var pal := make_monastic_palette()
	pal.apply_to(world)

	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[did])
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	if facing == Vector3i(0, 0, 1):
		var st := _MonasticBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _MonasticBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


## Combined abbey courtyard vignette for Showcase Panel 3 placing Hospitalier Infirmary Ward (left)
## and Monastic Apiary & Brewhouse (right) side-by-side on a unified stone abbey courtyard (0 floaters!).
static func build_infirmary_and_brewhouse_vignette(
	world: VoxelVolume,
	origin: Vector3i,
	arms_infirmary: Dictionary,
	arms_brewhouse: Dictionary,
	seed_v: int = 8301
) -> Dictionary:
	var lot := Vector3i(236, 84, 112)
	var pal := make_monastic_palette()
	pal.apply_to(world)

	var base_plan := {
		"version": 1,
		"diorama_id": &"infirmary_and_brewhouse_courtyard",
		"seed": seed_v,
		"facing": Vector3i(0, 0, 1),
		"lot_size": lot,
		"canon_lot_size": lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"arms": arms_infirmary,
	}
	var st_all := _MonasticBuildState.new(world, pal, base_plan, origin, lot)
	st_all.fill_ground_pad(&"limestone", &"drock")

	var plan_inf := plan_for({"diorama_id": &"hospitalier_infirmary_ward", "seed": seed_v, "arms": arms_infirmary})
	var st_inf := _MonasticBuildState.new(world, pal, plan_inf, origin, Vector3i(124, 84, 112))
	_build_hospitalier_infirmary_ward(st_inf)

	var plan_brw := plan_for({"diorama_id": &"monastic_apiary_and_brewhouse", "seed": seed_v + 41, "arms": arms_brewhouse})
	var st_brw := _MonasticBuildState.new(world, pal, plan_brw, origin + Vector3i(112, 0, 0), Vector3i(124, 84, 112))
	_build_monastic_apiary_and_brewhouse(st_brw)

	# Seamlessly blend abbey limestone courtyard flags across the dividing lane (x = 110..124)
	for lz in range(4, 108):
		for lx in range(110, 124):
			if world.get_voxel(origin.x + lx, origin.y, origin.z + lz) == 0:
				var chk := posmod(lx / 6 + lz / 6, 2)
				st_all.put_g(lx, -1, lz, &"limestone" if chk == 0 else &"ashlar", posmod(lx + lz, 3))

	st_all.lights.append_array(st_inf.lights)
	st_all.lights.append_array(st_brw.lights)
	st_all.anchors["infirmary_brazier"] = st_inf.anchors.get("infirmary_brazier", origin + Vector3i(62, 12, 54))
	st_all.anchors["brewhouse_mashtun"] = st_brw.anchors.get("brewhouse_mashtun", origin + Vector3i(184, 18, 44))
	return st_all.finalize()


static func _dispatch_diorama(did: StringName, st: _MonasticBuildState) -> void:
	match did:
		&"cloister_physic_garden_garth":
			_build_cloister_physic_garden_garth(st)
		&"abbey_reliquary_high_altar":
			_build_abbey_reliquary_high_altar(st)
		&"hospitalier_infirmary_ward":
			_build_hospitalier_infirmary_ward(st)
		&"monastic_apiary_and_brewhouse":
			_build_monastic_apiary_and_brewhouse(st)


# ===================================================================== Shared Architectural & Heraldry Stamps

static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			var left := nx < 0
			var top := ny < 500
			return 0 if (left == top) else 1
		"chevron":
			var vy := 450 + (absi(nx) * 350) / 1000
			return 1 if absi(ny - vy) <= 130 else 0
		"bend":
			return 1 if absi(ny - (500 + (nx * 450) / 1000)) <= 135 else 0
		"saltire":
			var d1 := absi(ny - (500 + (nx * 450) / 1000))
			var d2 := absi(ny - (500 - (nx * 450) / 1000))
			return 1 if (d1 <= 125 or d2 <= 125) else 0
		"cross":
			return 1 if (absi(nx) <= 210 or absi(ny - 470) <= 130) else 0
	return 0


static func _stamp_heraldic_wall_banner(
	st: _MonasticBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 8,
	cloth_h: int = 24
) -> void:
	# Forged iron crossbar & wall brackets anchored directly into solid wall at z_wall
	for lx in range(cx - half_w - 2, cx + half_w + 3):
		st.put_g(lx, top_y + 1, z_wall + 1, &"iron", 0)
		st.put_g(lx, top_y + 1, z_wall + 2, &"iron", 1)
		st.put_g(lx, top_y + 2, z_wall + 2, &"iron", 0)
	for bx: int in [cx - half_w, cx + half_w]:
		st.fill_box_g(Vector3i(bx, top_y, z_wall), Vector3i(bx, top_y + 2, z_wall + 2), &"iron", 2)
		st.put_g(bx, top_y - 1, z_wall + 1, &"iron", 2)
	for fx: int in [cx - half_w - 3, cx + half_w + 3]:
		st.fill_box_g(Vector3i(fx, top_y + 1, z_wall + 2), Vector3i(fx, top_y + 2, z_wall + 2), &"gold", 0)
	for rx: int in [cx - half_w + 1, cx - half_w / 2, cx, cx + half_w / 2, cx + half_w - 1]:
		st.put_g(rx, top_y, z_wall + 2, &"brass", 0)

	var div := String(arms.get("division", "cross")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "argent")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "or")))
	var charge := String(arms.get("charge", "crown")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 6
	var ch_w := mini(bw - 4, 13)
	var ch_h := mini(field_h - 3, 13)
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := (field_h - ch_h) / 2

	for v in range(cloth_h):
		var ly := top_y - 1 - v
		for u in range(bw):
			var lx := cx - half_w + u
			var nd := absi(u - half_w)
			if v >= field_h and nd < (v - field_h + 1):
				continue
			var is_trim := (v == 0 or u == 0 or u == bw - 1 or v == cloth_h - 1 or (v >= field_h and nd == v - field_h + 1))
			var grp: StringName = &"her_fringe"
			var sh := 0
			var proud := false
			if not is_trim:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (v * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				sh = 1 if (u == 3 or u == bw - 4) else 0
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
					if gy >= 0 and gy < bmp.size():
						var row_s := String(bmp[gy])
						if gx >= 0 and gx < row_s.length():
							var ch_c := row_s.substr(gx, 1)
							if ch_c != ".":
								grp = gc
								sh = 1 if ch_c == "+" else (2 if ch_c == "-" else 0)
								proud = true
			st.put_g(lx, ly, z_wall + 2, grp, sh)
			if proud:
				st.put_g(lx, ly, z_wall + 3, grp, sh)


static func _stamp_iron_lantern(st: _MonasticBuildState, px: int, py: int, pz: int, dx: int, dz: int) -> void:
	# Wall-mounted bracket extending from solid post/wall at (px, py, pz) in direction (dx, dz)
	var lx := px + dx * 3
	var lz := pz + dz * 3
	st.line6_g(Vector3i(px, py + 4, pz), Vector3i(lx, py + 4, lz), &"iron", 0)
	st.line6_g(Vector3i(px, py + 1, pz), Vector3i(px + dx * 2, py + 3, pz + dz * 2), &"iron", 1)
	st.put_g(lx, py + 3, lz, &"iron", 1)
	st.fill_box_g(Vector3i(lx - 1, py + 2, lz - 1), Vector3i(lx + 1, py + 2, lz + 1), &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, py - 2, lz - 1), Vector3i(lx + 1, py - 2, lz + 1), &"iron", 0)
	for cx: int in [lx - 1, lx + 1]:
		for cz: int in [lz - 1, lz + 1]:
			st.fill_box_g(Vector3i(cx, py - 1, cz), Vector3i(cx, py + 1, cz), &"iron", 1)
	st.fill_box_g(Vector3i(lx, py - 1, lz), Vector3i(lx, py + 1, lz), &"lamp", 0)
	st.add_light(Vector3(st.wp(lx, py, lz)), &"LANTERN", 1.9, 12.0)


static func _stamp_gothic_pointed_arch_z(
	st: _MonasticBuildState,
	x0: int,
	x1: int,
	y_spring: int,
	arch_rise: int,
	z_front: int,
	z_back: int,
	wall_top_y: int,
	stone_g: StringName = &"limestone"
) -> void:
	# Fills spandrel masonry above a pointed lancet arch between x0..x1 along X-axis
	var mid := float(x0 + x1) * 0.5
	var half_span := maxf(1.0, float(x1 - x0) * 0.5)
	for lx in range(x0, x1 + 1):
		var u := absf(float(lx) - mid) / half_span
		# Pointed Gothic profile: steeper crown than semicircular
		var profile := clampf(1.0 - pow(u, 1.55), 0.0, 1.0)
		var arch_y := y_spring + int(round(profile * float(arch_rise)))
		for ly in range(arch_y, wall_top_y + 1):
			var is_voussoir := (ly <= arch_y + 2)
			for lz in range(mini(z_front, z_back), maxi(z_front, z_back) + 1):
				if is_voussoir:
					var sh := 3 if (lx == int(round(mid)) and ly == arch_y + 1) else (posmod(lx + ly, 3))
					st.put_g(lx, ly, lz, stone_g, sh)
				else:
					st.put_ashlar(lx, ly, lz, stone_g)


static func _stamp_gothic_pointed_arch_x(
	st: _MonasticBuildState,
	z0: int,
	z1: int,
	y_spring: int,
	arch_rise: int,
	x_lo: int,
	x_hi: int,
	wall_top_y: int,
	stone_g: StringName = &"limestone"
) -> void:
	var mid := float(z0 + z1) * 0.5
	var half_span := maxf(1.0, float(z1 - z0) * 0.5)
	for lz in range(z0, z1 + 1):
		var u := absf(float(lz) - mid) / half_span
		var profile := clampf(1.0 - pow(u, 1.55), 0.0, 1.0)
		var arch_y := y_spring + int(round(profile * float(arch_rise)))
		for ly in range(arch_y, wall_top_y + 1):
			var is_voussoir := (ly <= arch_y + 2)
			for lx in range(mini(x_lo, x_hi), maxi(x_lo, x_hi) + 1):
				if is_voussoir:
					st.put_g(lx, ly, lz, stone_g, posmod(lz + ly, 3))
				else:
					st.put_ashlar(lx, ly, lz, stone_g)


# ===================================================================== 1. Cloister Physic Garden Garth

static func _build_cloister_physic_garden_garth(st: _MonasticBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var lot := st.lot
	var cx := lot.x / 2        # 64
	var cz := lot.z / 2 + 4    # 64 (garth center)

	# Ground pad: lush cloister meadow grass underneath, stone flagstones over walks
	st.fill_ground_pad(&"grass", &"drock")

	# Cloister outer perimeter flags & cruciform garth walkways
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			var in_ambulatory := (lz <= 24 or lx <= 24 or lx >= lot.x - 25 or lz >= lot.z - 16)
			var in_cross_walk := (absi(lx - cx) <= 6 or absi(lz - cz) <= 6)
			var in_fountain_plaza := ((lx - cx) * (lx - cx) + (lz - cz) * (lz - cz)) <= 225
			if in_ambulatory or in_cross_walk or in_fountain_plaza:
				var is_joint := (posmod(lx, 8) == 0 or posmod(lz, 8) == 0)
				if is_joint:
					st.put_g(lx, -1, lz, &"mortar", 0)
				else:
					var sh := posmod((lx / 8) * 3 + (lz / 8) * 5, 4)
					st.put_g(lx, -1, lz, &"limestone" if (in_cross_walk or in_fountain_plaza) else &"ashlar", sh)

	# 1. Back (North) & Side (West, East) Cloister Outer Stone Walls (solid masonry backing)
	var wall_top := 48
	# Back wall z = 6..10, x = 6..121
	st.fill_masonry_box(Vector3i(6, 0, 6), Vector3i(121, wall_top, 10), &"limestone")
	# Darker stone plinth base + moulded cornice
	st.fill_box_g(Vector3i(6, 0, 11), Vector3i(121, 5, 11), &"dstone", 0)
	st.fill_box_g(Vector3i(5, wall_top - 2, 5), Vector3i(122, wall_top, 11), &"limestone", 3)
	# Recessed Gothic blind niches along back cloister walk
	for nx: int in [26, 46, 82, 102]:
		st.fill_box_g(Vector3i(nx - 4, 10, 10), Vector3i(nx + 4, 30, 10), &"dstone", 1)
		st.fill_box_g(Vector3i(nx - 3, 12, 10), Vector3i(nx + 3, 28, 10), &"plaster", 1)
		st.fill_box_g(Vector3i(nx - 5, 9, 10), Vector3i(nx + 5, 10, 11), &"limestone", 3)

	# West cloister outer wall x = 6..10, z = 10..102
	st.fill_masonry_box(Vector3i(6, 0, 10), Vector3i(10, wall_top, 102), &"limestone")
	st.fill_box_g(Vector3i(11, 0, 10), Vector3i(11, 5, 102), &"dstone", 0)
	# East cloister outer wall x = 117..121, z = 10..102
	st.fill_masonry_box(Vector3i(117, 0, 10), Vector3i(121, wall_top, 102), &"limestone")
	st.fill_box_g(Vector3i(116, 0, 10), Vector3i(116, 5, 102), &"dstone", 0)

	# 2. Inner Cloister Arcade (dwarf wall + slender Gothic colonnettes + pointed lancet arches)
	var arc_top := 38
	var y_spring := 26
	var arch_rise := 9

	# North arcade line along z = 23..26, spanning x = 23..104 (with central garth doorway x = 57..71!)
	# Dwarf wall on left & right of central arch
	st.fill_masonry_box(Vector3i(23, 0, 23), Vector3i(56, 9, 26), &"limestone")
	st.fill_box_g(Vector3i(22, 9, 22), Vector3i(57, 10, 27), &"limestone", 3)  # coping sill
	st.fill_masonry_box(Vector3i(72, 0, 23), Vector3i(104, 9, 26), &"limestone")
	st.fill_box_g(Vector3i(71, 9, 22), Vector3i(105, 10, 27), &"limestone", 3)

	# Arcade piers along North walk
	var north_piers := [23, 40, 56, 72, 88, 104]
	for px: int in north_piers:
		var is_corner := (px == 23 or px == 104 or px == 56 or px == 72)
		var pw := 3 if is_corner else 2
		st.fill_masonry_box(Vector3i(px - 1, 0, 23), Vector3i(px + pw - 1, arc_top, 26), &"limestone")
		# Carved base & capital
		st.fill_box_g(Vector3i(px - 2, 0, 22), Vector3i(px + pw, 3, 27), &"dstone", 0)
		st.fill_box_g(Vector3i(px - 2, y_spring - 1, 22), Vector3i(px + pw, y_spring, 27), &"limestone", 3)
	# Twin slender colonnettes inside non-door bays
	for bx_pair: Array in [[26, 39], [42, 55], [75, 87], [90, 103]]:
		var bmid := (int(bx_pair[0]) + int(bx_pair[1])) / 2
		st.fill_box_g(Vector3i(bmid, 10, 24), Vector3i(bmid + 1, y_spring - 2, 25), &"limestone", 0)
		st.fill_box_g(Vector3i(bmid - 1, y_spring - 2, 23), Vector3i(bmid + 2, y_spring - 1, 26), &"limestone", 3)
		_stamp_gothic_pointed_arch_z(st, int(bx_pair[0]), int(bx_pair[1]), y_spring, arch_rise, 23, 26, arc_top, &"limestone")
	# Central tall entrance arch to North walk (x = 59..71)
	_stamp_gothic_pointed_arch_z(st, 58, 70, y_spring, arch_rise + 1, 23, 26, arc_top, &"limestone")
	# Molded cornice above North arcade
	st.fill_box_g(Vector3i(21, arc_top + 1, 22), Vector3i(106, arc_top + 2, 27), &"limestone", 3)

	# West arcade line along x = 23..26, z = 26..102 (4 open Gothic bays facing garth)
	st.fill_masonry_box(Vector3i(23, 0, 26), Vector3i(26, 9, 57), &"limestone")
	st.fill_box_g(Vector3i(22, 9, 26), Vector3i(27, 10, 58), &"limestone", 3)
	st.fill_masonry_box(Vector3i(23, 0, 71), Vector3i(26, 9, 100), &"limestone")
	st.fill_box_g(Vector3i(22, 9, 70), Vector3i(27, 10, 101), &"limestone", 3)
	for pz: int in [41, 57, 71, 86, 100]:
		st.fill_masonry_box(Vector3i(23, 0, pz - 1), Vector3i(26, arc_top, pz + 1), &"limestone")
		st.fill_box_g(Vector3i(22, y_spring - 1, pz - 2), Vector3i(27, y_spring, pz + 2), &"limestone", 3)
	for bz_pair: Array in [[27, 39], [43, 55], [59, 69], [73, 84], [88, 98]]:
		_stamp_gothic_pointed_arch_x(st, int(bz_pair[0]), int(bz_pair[1]), y_spring, arch_rise, 23, 26, arc_top, &"limestone")
	st.fill_box_g(Vector3i(22, arc_top + 1, 25), Vector3i(27, arc_top + 2, 102), &"limestone", 3)

	# East arcade line along x = 101..104, z = 26..102
	st.fill_masonry_box(Vector3i(101, 0, 26), Vector3i(104, 9, 57), &"limestone")
	st.fill_box_g(Vector3i(100, 9, 26), Vector3i(105, 10, 58), &"limestone", 3)
	st.fill_masonry_box(Vector3i(101, 0, 71), Vector3i(104, 9, 100), &"limestone")
	st.fill_box_g(Vector3i(100, 9, 70), Vector3i(105, 10, 101), &"limestone", 3)
	for pz: int in [41, 57, 71, 86, 100]:
		st.fill_masonry_box(Vector3i(101, 0, pz - 1), Vector3i(104, arc_top, pz + 1), &"limestone")
		st.fill_box_g(Vector3i(100, y_spring - 1, pz - 2), Vector3i(105, y_spring, pz + 2), &"limestone", 3)
	for bz_pair: Array in [[27, 39], [43, 55], [59, 69], [73, 84], [88, 98]]:
		_stamp_gothic_pointed_arch_x(st, int(bz_pair[0]), int(bz_pair[1]), y_spring, arch_rise, 101, 104, arc_top, &"limestone")
	st.fill_box_g(Vector3i(100, arc_top + 1, 25), Vector3i(105, arc_top + 2, 102), &"limestone", 3)

	# 3. Sloped Terracotta Clay-Tile Cloister Roofs (North, West & East walks — grounded on walls & arcades!)
	# Timber tie-beams across cloister walks every 12 voxels
	for bx in range(14, 114, 12):
		st.fill_box_g(Vector3i(bx, arc_top - 1, 10), Vector3i(bx + 1, arc_top, 24), &"oak", 1)
	for bz in range(28, 101, 14):
		st.fill_box_g(Vector3i(10, arc_top - 1, bz), Vector3i(24, arc_top, bz + 1), &"oak", 1)
		st.fill_box_g(Vector3i(103, arc_top - 1, bz), Vector3i(117, arc_top, bz + 1), &"oak", 1)

	# North pent roof sloping from outer wall (z = 5, y = 51) down to garth eave (z = 28, y = 40)
	for step in range(24):
		var lz := 5 + step
		var ry := 52 - (step * 12) / 23
		st.fill_box_g(Vector3i(5, ry - 1, lz), Vector3i(122, ry - 1, lz), &"oak", 2)
		for lx in range(5, 123):
			var tile_sh := posmod((lx / 3) + (step % 2), 4)
			st.put_g(lx, ry, lz, &"clay_tile", tile_sh)
			if step % 4 == 0:
				st.put_g(lx, ry + 1, lz, &"clay_tile", 2 if (lx % 6 < 3) else 1)

	# West pent roof sloping from outer wall (x = 5, y = 51) down to garth eave (x = 28, y = 40)
	for step in range(24):
		var lx := 5 + step
		var ry := 52 - (step * 12) / 23
		st.fill_box_g(Vector3i(lx, ry - 1, 26), Vector3i(lx, ry - 1, 103), &"oak", 2)
		for lz in range(26, 104):
			st.put_g(lx, ry, lz, &"clay_tile", posmod((lz / 3) + (step % 2), 4))
			if step % 4 == 0:
				st.put_g(lx, ry + 1, lz, &"clay_tile", 1)

	# East pent roof sloping from outer wall (x = 122, y = 51) down to garth eave (x = 99, y = 40)
	for step in range(24):
		var lx := 122 - step
		var ry := 52 - (step * 12) / 23
		st.fill_box_g(Vector3i(lx, ry - 1, 26), Vector3i(lx, ry - 1, 103), &"oak", 2)
		for lz in range(26, 104):
			st.put_g(lx, ry, lz, &"clay_tile", posmod((lz / 3) + (step % 2), 4))
			if step % 4 == 0:
				st.put_g(lx, ry + 1, lz, &"clay_tile", 1)

	# 4. Carved Central Octagonal Stone Fountain at (cx, cz) = (64, 64)
	var f_r := 11
	for dz in range(-f_r, f_r + 1):
		for dx in range(-f_r, f_r + 1):
			var adx := absi(dx)
			var adz := absi(dz)
			var oct := maxi(adx, adz) + mini(adx, adz) / 2
			if oct <= f_r:
				# Stepped stone plinth (y = 0..1)
				st.put_g(cx + dx, 0, cz + dz, &"limestone", 1)
				if oct >= f_r - 2:
					# Carved octagonal rim basin wall (y = 1..8)
					for ly in range(1, 9):
						st.put_g(cx + dx, ly, cz + dz, &"limestone", 3 if ly == 8 else posmod(dx + dz + ly, 3))
				else:
					# Sparkling fountain pool water (y = 1..7)
					for ly in range(1, 7):
						st.put_g(cx + dx, ly, cz + dz, &"water", 1 if ly < 5 else 0)
					st.put_g(cx + dx, 7, cz + dz, &"water", 3 if ((dx + dz) % 3 == 0) else 2)
	# Central fluted stone pedestal & tiered fountain bowl (y = 1..25)
	st.fill_box_g(Vector3i(cx - 2, 1, cz - 2), Vector3i(cx + 2, 14, cz + 2), &"limestone", 0)
	st.fill_box_g(Vector3i(cx - 3, 1, cz - 3), Vector3i(cx + 3, 4, cz + 3), &"dstone", 0)
	# Upper bowl at y = 14..17
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var d2 := dx * dx + dz * dz
			if d2 <= 25:
				st.put_g(cx + dx, 14, cz + dz, &"limestone", 1)
				if d2 >= 14:
					st.put_g(cx + dx, 15, cz + dz, &"limestone", 3)
					st.put_g(cx + dx, 16, cz + dz, &"limestone", 3)
				else:
					st.put_g(cx + dx, 15, cz + dz, &"water", 2)
					st.put_g(cx + dx, 16, cz + dz, &"water", 3)
	# Sculpted finial spire + 4 shimmering water jets descending solidly into the lower basin!
	st.fill_box_g(Vector3i(cx - 1, 16, cz - 1), Vector3i(cx + 1, 22, cz + 1), &"limestone", 0)
	st.put_g(cx, 23, cz, &"limestone", 3)
	st.put_g(cx, 24, cz, &"gold", 0)
	for dir_v: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		# Upper jet from finial to upper bowl
		st.put_g(cx + dir_v.x * 2, 20, cz + dir_v.z * 2, &"water", 3)
		st.put_g(cx + dir_v.x * 2, 19, cz + dir_v.z * 2, &"water", 3)
		st.put_g(cx + dir_v.x * 2, 18, cz + dir_v.z * 2, &"water", 2)
		st.put_g(cx + dir_v.x * 2, 17, cz + dir_v.z * 2, &"water", 2)
		st.put_g(cx + dir_v.x, 20, cz + dir_v.z, &"water", 3)
		# Lower cascade from upper bowl lip (r=5) down into lower basin water (y=7..15)
		var sx := cx + dir_v.x * 6
		var sz := cz + dir_v.z * 6
		st.put_g(cx + dir_v.x * 5, 16, cz + dir_v.z * 5, &"water", 3)
		st.put_g(sx, 16, sz, &"water", 3)
		for wy in range(7, 16):
			st.put_g(sx, wy, sz, &"water", 3 if (wy % 2 == 0) else 2)
		# Splash foam ring on basin surface
		st.put_g(sx + dir_v.x, 7, sz + dir_v.z, &"water", 3)

	# 5. Four Symmetrical Raised Medicinal Physic Herb Beds (NW Lavender, NE Feverfew, SW Sage, SE Sunbloom)
	var beds := [
		{"x0": 32, "z0": 32, "x1": 54, "z1": 54, "kind": "lavender"},
		{"x0": 74, "z0": 32, "x1": 96, "z1": 54, "kind": "feverfew"},
		{"x0": 32, "z0": 74, "x1": 54, "z1": 96, "kind": "sage"},
		{"x0": 74, "z0": 74, "x1": 96, "z1": 96, "kind": "sunbloom"},
	]
	for b: Dictionary in beds:
		var bx0 := int(b["x0"])
		var bz0 := int(b["z0"])
		var bx1 := int(b["x1"])
		var bz1 := int(b["z1"])
		var kind := String(b["kind"])
		# Cut corner near fountain plaza cleanly
		for lz in range(bz0, bz1 + 1):
			for lx in range(bx0, bx1 + 1):
				if ((lx - cx) * (lx - cx) + (lz - cz) * (lz - cz)) <= 225:
					continue
				var on_edge := (lx == bx0 or lx == bx1 or lz == bz0 or lz == bz1)
				if on_edge:
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 3, lz), &"limestone", 1 if ((lx + lz) % 2 == 0) else 2)
					if ((lx + lz) % 5 == 0):
						st.put_g(lx, 3, lz, &"moss", 0)
				else:
					st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 2, lz), &"soil", posmod(lx * 3 + lz, 4))
					# Plant lush neat rows of grounded medicinal herbs!
					var row_u := posmod(lx - bx0, 5)
					var row_v := posmod(lz - bz0, 5)
					if row_u >= 1 and row_u <= 3 and row_v >= 1 and row_v <= 3:
						var is_ctr := (row_u == 2 and row_v == 2)
						if kind == "lavender":
							st.put_g(lx, 3, lz, &"sage_leaf", 0)
							st.put_g(lx, 4, lz, &"sage_leaf", 1)
							if is_ctr or ((lx + lz) % 3 == 0):
								st.put_g(lx, 5, lz, &"herb_leaf", 0)
								st.put_g(lx, 6, lz, &"lavender", 0)
								st.put_g(lx, 7, lz, &"lavender", 1)
								if is_ctr:
									st.put_g(lx, 8, lz, &"lavender", 1)
						elif kind == "feverfew":
							st.put_g(lx, 3, lz, &"herb_leaf", 0)
							st.put_g(lx, 4, lz, &"herb_leaf", 1)
							if is_ctr:
								st.put_g(lx, 5, lz, &"herb_leaf", 3)
								st.put_g(lx, 6, lz, &"feverfew", 1) # golden center
							elif (row_u == 2 or row_v == 2):
								st.put_g(lx, 5, lz, &"feverfew", 0) # crisp white petals
						elif kind == "sage":
							st.put_g(lx, 3, lz, &"sage_leaf", 1)
							st.put_g(lx, 4, lz, &"sage_leaf", 0)
							if is_ctr or (row_u == 2):
								st.put_g(lx, 5, lz, &"sage_leaf", 2)
								if is_ctr:
									st.put_g(lx, 6, lz, &"lavender", 1)
						else: # sunbloom
							st.put_g(lx, 3, lz, &"herb_leaf", 1)
							st.put_g(lx, 4, lz, &"herb_leaf", 0)
							if is_ctr:
								st.put_g(lx, 5, lz, &"herb_leaf", 3)
								st.put_g(lx, 6, lz, &"sunbloom", 2)
								st.put_g(lx, 7, lz, &"sunbloom", 0)
							elif (row_u == 2 or row_v == 2):
								st.put_g(lx, 5, lz, &"sunbloom", 0)

	# 6. Timber Cloister Garden Bench (East garth walkway edge, x = 82..98, z = 60..68) + Open Herbal Codex!
	for lx: int in [84, 96]:
		st.fill_box_g(Vector3i(lx, 0, 61), Vector3i(lx + 1, 7, 66), &"oak", 1)
	st.fill_box_g(Vector3i(82, 7, 61), Vector3i(98, 8, 67), &"plank", 0)
	# Backrest
	for lx: int in [84, 96]:
		st.fill_box_g(Vector3i(lx, 9, 61), Vector3i(lx + 1, 16, 62), &"oak", 1)
	st.fill_box_g(Vector3i(82, 12, 61), Vector3i(98, 15, 62), &"plank", 1)
	# Open illuminated herbal codex resting on bench
	st.fill_box_g(Vector3i(87, 9, 62), Vector3i(93, 9, 66), &"doak", 0)
	st.fill_box_g(Vector3i(88, 10, 63), Vector3i(92, 10, 65), &"parchment", 0)
	st.put_g(90, 10, 64, &"altar_crimson", 0)

	# Terracotta herb planters perched solidly on the North dwarf parapet
	for px: int in [34, 48, 80, 94]:
		st.fill_box_g(Vector3i(px - 1, 11, 23), Vector3i(px + 1, 14, 25), &"terracotta", 0)
		st.put_g(px, 15, 24, &"herb_leaf", 0)
		st.put_g(px, 16, 24, &"lavender" if px < 64 else &"sunbloom", 1)

	# 7. Live HeraldryGenerator Abbey Banner hung prominently in front of the North Cloister Garth Gable
	_stamp_heraldic_wall_banner(st, cx, 38, 25, arms, 6, 18)

	# Warm cloister iron-cage lanterns flanking central arch & side piers
	_stamp_iron_lantern(st, 55, 22, 26, 0, 1)
	_stamp_iron_lantern(st, 73, 22, 26, 0, 1)
	_stamp_iron_lantern(st, 26, 22, 71, 1, 0)
	_stamp_iron_lantern(st, 101, 22, 71, -1, 0)

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, cz + 14)
	st.anchors["cloister_fountain"] = st.wp(cx, 16, cz)
	st.anchors["garden_bench"] = st.wp(90, 9, 64)
	st.anchors["abbey_banner"] = st.wp(cx, 32, 12)


# ===================================================================== 2. Abbey Reliquary High Altar

static func _build_abbey_reliquary_high_altar(st: _MonasticBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var lot := st.lot
	var cx := lot.x / 2  # 62

	# Ground pad: checkered cream limestone & dark abbey slate chancel floor
	st.fill_ground_pad(&"limestone", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			var chk := posmod((lx / 7) + (lz / 7), 2)
			if posmod(lx, 7) == 0 or posmod(lz, 7) == 0:
				st.put_g(lx, -1, lz, &"mortar", 0)
			else:
				st.put_g(lx, -1, lz, &"limestone" if chk == 0 else &"slate", posmod(lx + lz, 3))

	# 1. Soaring Gothic Ashlar Apse (back wall z = 8..16, chamfered polygonal side walls up to y = 86)
	var apse_top := 84
	# Back sanctuary wall (x = 20..104, z = 8..14)
	st.fill_masonry_box(Vector3i(20, 0, 8), Vector3i(104, apse_top, 14), &"limestone")
	# Chamfered polygonal wings angling forward (left x = 8..22, right x = 102..116, z = 14..82)
	st.fill_masonry_box(Vector3i(8, 0, 14), Vector3i(14, apse_top - 6, 84), &"limestone")
	st.fill_masonry_box(Vector3i(110, 0, 14), Vector3i(116, apse_top - 6, 84), &"limestone")
	# Diagonal apse corner piers tying back wall to side walls seamlessly
	st.fill_masonry_box(Vector3i(14, 0, 10), Vector3i(22, apse_top - 2, 22), &"limestone")
	st.fill_masonry_box(Vector3i(102, 0, 10), Vector3i(110, apse_top - 2, 22), &"limestone")

	# Tall engaged Gothic rib columns & buttress piers with bases & carved capitals
	for rx: int in [22, 46, 78, 102]:
		st.fill_box_g(Vector3i(rx - 2, 0, 14), Vector3i(rx + 2, 6, 18), &"dstone", 0)
		st.fill_box_g(Vector3i(rx - 1, 6, 14), Vector3i(rx + 1, apse_top - 8, 17), &"limestone", 3)
		st.fill_box_g(Vector3i(rx - 2, 34, 14), Vector3i(rx + 2, 36, 18), &"limestone", 3)  # stringcourse band
		st.fill_box_g(Vector3i(rx - 2, apse_top - 10, 14), Vector3i(rx + 2, apse_top - 8, 18), &"limestone", 3)
	for rz: int in [38, 64]:
		st.fill_box_g(Vector3i(14, 0, rz - 2), Vector3i(18, apse_top - 10, rz + 2), &"limestone", 3)
		st.fill_box_g(Vector3i(106, 0, rz - 2), Vector3i(110, apse_top - 10, rz + 2), &"limestone", 3)

	# Carved Gothic Ribbed Apse Canopy Vaulting (arching overhead from z = 14..52, strictly connected!)
	for ly in range(apse_top - 12, apse_top + 1):
		var inset := (ly - (apse_top - 12)) * 2
		var z_reach := clampi(44 - inset, 14, 44)
		st.fill_masonry_box(Vector3i(12, ly, 8), Vector3i(112, ly, 15), &"limestone")
		# Transverse vault ribs on left/right walls extending inward
		st.fill_box_g(Vector3i(14, ly, 14), Vector3i(14 + inset + 6, ly, z_reach), &"ashlar", 0)
		st.fill_box_g(Vector3i(110 - inset - 6, ly, 14), Vector3i(110, ly, z_reach), &"ashlar", 0)
	# Overhead sanctuary transverse arch spanning across at z = 15..20, y = 76..86
	_stamp_gothic_pointed_arch_z(st, 16, 108, 62, 18, 15, 19, apse_top + 2, &"limestone")

	# 2. Luminous Stained-Glass Lancet Triptych (3 tall leaded Gothic windows in back apse wall!)
	var lancets := [
		{"cx": 32, "hw": 6, "y0": 24, "y1": 62, "primary": &"stained_cobalt", "accent": &"stained_gold"},
		{"cx": cx, "hw": 8, "y0": 22, "y1": 70, "primary": &"stained_ruby",   "accent": &"stained_gold"},
		{"cx": 92, "hw": 6, "y0": 24, "y1": 62, "primary": &"stained_emerald","accent": &"stained_gold"},
	]
	for lw: Dictionary in lancets:
		var wcx := int(lw["cx"])
		var hw := int(lw["hw"])
		var wy0 := int(lw["y0"])
		var wy1 := int(lw["y1"])
		var prim_g: StringName = lw["primary"]
		var acc_g: StringName = lw["accent"]
		# Stone window sill projecting slightly proud
		st.fill_box_g(Vector3i(wcx - hw - 2, wy0 - 2, 13), Vector3i(wcx + hw + 2, wy0 - 1, 15), &"limestone", 3)
		for ly in range(wy0, wy1 + 1):
			var frac := float(ly - wy0) / maxf(1.0, float(wy1 - wy0))
			var cur_hw := hw
			if frac > 0.72:
				var tf := (frac - 0.72) / 0.28
				cur_hw = maxi(0, int(round(float(hw) * (1.0 - tf * tf))))
			for lx in range(wcx - cur_hw, wcx + cur_hw + 1):
				var is_mullion := (lx == wcx - cur_hw or lx == wcx + cur_hw or lx == wcx or posmod(ly - wy0, 8) == 0)
				# Recess glass slightly into z = 12..13, clear front stone at z = 14 for rich depth!
				st.put_w(st.wp(lx, ly, 14), 0)
				if is_mullion:
					st.put_g(lx, ly, 13, &"iron", 2)
					st.put_g(lx, ly, 12, &"iron", 2)
				else:
					var pat := posmod(absi(lx - wcx) + (ly - wy0) / 2, 5)
					var g_use: StringName = acc_g if (pat == 0 or (frac > 0.65 and absi(lx - wcx) <= 2)) else prim_g
					st.put_g(lx, ly, 12, g_use, 0 if pat < 3 else 1)
					st.put_g(lx, ly, 13, g_use, 1 if pat < 3 else 0)
		# Stained glass light pool anchor (STYLE_RULES §5.1)
		st.add_light(Vector3(st.wp(wcx, (wy0 + wy1) / 2, 20)), &"STAINED", 1.85 if wcx == cx else 1.25, 16.0)

	# 3. Stepped Limestone Chancel Dais (3 broad ascending steps)
	st.fill_masonry_box(Vector3i(24, 0, 15), Vector3i(100, 2, 66), &"limestone")
	st.fill_masonry_box(Vector3i(28, 3, 15), Vector3i(96, 5, 58), &"limestone")
	st.fill_masonry_box(Vector3i(32, 6, 15), Vector3i(92, 8, 50), &"limestone")
	# Crimson sanctuary runner carpet ascending the central chancel steps (matte cloth §3.4!)
	for lz in range(44, 102):
		var cy_step := 9 if lz <= 50 else (6 if lz <= 58 else (3 if lz <= 66 else 0))
		for lx in range(cx - 8, cx + 9):
			var is_gold_trim := (absi(lx - cx) == 7 or absi(lx - cx) == 8)
			st.put_g(lx, cy_step, lz, &"altar_gold" if is_gold_trim else &"altar_crimson", 0 if not is_gold_trim else 1)

	# 4. High Altar Mensa + Crimson-and-Gold Matte Altar Cloth (STYLE_RULES §3.4!)
	var ay := 9
	# Solid limestone altar core (x = 42..82, y = 9..23, z = 24..38)
	st.fill_masonry_box(Vector3i(42, ay, 24), Vector3i(82, ay + 13, 38), &"limestone")
	# Carved overhanging stone Mensa tabletop
	st.fill_box_g(Vector3i(40, ay + 14, 23), Vector3i(84, ay + 15, 39), &"limestone", 3)
	# Crisp white fair-linen altar top cloth (matte Surface.CLOTH!)
	st.fill_box_g(Vector3i(40, ay + 16, 23), Vector3i(84, ay + 16, 39), &"linen_cloth", 0)
	# Crimson-and-Gold Antependium Frontal draped across front face (z = 39) & side skirts (x = 40, 84)
	for ly in range(ay + 1, ay + 16):
		for lx in range(41, 84):
			var is_top_border := (ly == ay + 15 or ly == ay + 14)
			var is_hem := (ly == ay + 1 or ly == ay + 2)
			var is_cross := ((absi(lx - cx) <= 1 and ly >= ay + 4 and ly <= ay + 12) or (ly == ay + 9 and absi(lx - cx) <= 5))
			var is_side_band := (lx == 43 or lx == 44 or lx == 80 or lx == 81)
			var g_c: StringName = &"altar_gold" if (is_top_border or is_hem or is_cross or is_side_band) else &"altar_crimson"
			st.put_g(lx, ly, 39, g_c, 0 if ly % 2 == 0 else 1)
		for lz in range(24, 39):
			var g_s: StringName = &"altar_gold" if (ly <= ay + 2 or ly >= ay + 14) else &"altar_crimson"
			st.put_g(40, ly, lz, g_s, 1)
			st.put_g(84, ly, lz, g_s, 1)

	# 5. Gilded Gem-Set Saint's Reliquary Casket atop Carved Retable Plinth (x = 53..71, y = 26..42)
	var ry0 := ay + 17  # 26
	# Carved stepped retable plinth
	st.fill_box_g(Vector3i(49, ry0, 26), Vector3i(75, ry0 + 2, 34), &"limestone", 3)
	st.fill_box_g(Vector3i(52, ry0 + 3, 27), Vector3i(72, ry0 + 4, 33), &"brass", 1)
	# Gilded Chasse Reliquary Casket body (x = 54..70, y = 31..38, z = 28..33)
	var cy_rel := ry0 + 5  # 31
	st.fill_box_g(Vector3i(54, cy_rel, 28), Vector3i(70, cy_rel + 6, 33), &"gold", 1)
	# Miniature gold blind-arcade columns & sparkling cabochon gems on front face (z = 33)
	for gx: int in [55, 59, 65, 69]:
		st.fill_box_g(Vector3i(gx, cy_rel, 33), Vector3i(gx, cy_rel + 6, 33), &"gold", 0)
	# Central crystal reliquary viewing aperture glowing with saintly halo gold!
	st.fill_box_g(Vector3i(60, cy_rel + 1, 33), Vector3i(64, cy_rel + 5, 33), &"halo_gold", 0)
	st.put_g(62, cy_rel + 3, 33, &"stained_ruby", 0)  # Sacred heart cabochon jewel
	# Flanking ruby & sapphire jewels
	st.put_g(57, cy_rel + 3, 33, &"stained_cobalt", 0)
	st.put_g(67, cy_rel + 3, 33, &"stained_cobalt", 0)
	st.put_g(57, cy_rel + 1, 33, &"stained_emerald", 0)
	st.put_g(67, cy_rel + 1, 33, &"stained_emerald", 0)
	# Pitched Gothic gable reliquary roof & gold finial cresting (y = 38..43)
	for step in range(4):
		st.fill_box_g(Vector3i(54 + step, cy_rel + 7 + step, 28 + mini(step, 2)), Vector3i(70 - step, cy_rel + 7 + step, 33 - mini(step, 2)), &"gold", 0 if step % 2 == 0 else 1)
	st.fill_box_g(Vector3i(62, cy_rel + 11, 30), Vector3i(62, cy_rel + 14, 30), &"gold", 0)
	st.fill_box_g(Vector3i(60, cy_rel + 13, 30), Vector3i(64, cy_rel + 13, 30), &"gold", 0)
	st.add_light(Vector3(st.wp(cx, cy_rel + 5, 35)), &"CANDLE", 2.2, 11.0)

	# 6. Six Tall Beeswax Altar Tapers in Fluted Brass Candlesticks (3 left, 3 right of Reliquary!)
	for c_spec: Array in [[43, 10], [47, 12], [51, 14], [73, 14], [77, 12], [81, 10]]:
		var tx := int(c_spec[0])
		var th := int(c_spec[1])
		# Brass candlestick foot & drip pan
		st.fill_box_g(Vector3i(tx - 1, ry0, 31), Vector3i(tx + 1, ry0 + 1, 33), &"brass", 1)
		st.fill_box_g(Vector3i(tx, ry0 + 2, 32), Vector3i(tx, ry0 + 5, 32), &"brass", 0)
		st.fill_box_g(Vector3i(tx - 1, ry0 + 5, 31), Vector3i(tx + 1, ry0 + 5, 33), &"brass", 3)
		# Cream beeswax taper column
		st.fill_box_g(Vector3i(tx, ry0 + 6, 32), Vector3i(tx, ry0 + 6 + th, 32), &"wax", 0)
		# Warm glowing candle flame tip
		st.put_g(tx, ry0 + 7 + th, 32, &"candle_flame", 0)
		st.put_g(tx, ry0 + 8 + th, 32, &"candle_flame", 1)
	st.add_light(Vector3(st.wp(47, ry0 + 19, 34)), &"CANDLE", 1.8, 12.0)
	st.add_light(Vector3(st.wp(77, ry0 + 19, 34)), &"CANDLE", 1.8, 12.0)

	# 7. Kneeling Pilgrims' Carved Oak Rail + Velvet Kneelers (z = 74..82) & Gospel Lectern
	for rx: int in [26, 38, 50, 74, 86, 98]:
		st.fill_box_g(Vector3i(rx, 0, 75), Vector3i(rx + 1, 14, 76), &"oak", 1)
	# Left & Right rail wings (leaving central pilgrimage aisle x = 53..71 open!)
	st.fill_box_g(Vector3i(24, 14, 74), Vector3i(52, 15, 77), &"plank", 0)
	st.fill_box_g(Vector3i(72, 14, 74), Vector3i(100, 15, 77), &"plank", 0)
	# Turned oak balusters between posts
	for bx in range(29, 50, 4):
		st.fill_box_g(Vector3i(bx, 1, 75), Vector3i(bx, 13, 76), &"oak", 0)
	for bx in range(77, 98, 4):
		st.fill_box_g(Vector3i(bx, 1, 75), Vector3i(bx, 13, 76), &"oak", 0)
	# Cushioned crimson velvet kneeling benches (matte Surface.CLOTH!)
	st.fill_box_g(Vector3i(25, 0, 78), Vector3i(51, 2, 83), &"oak", 1)
	st.fill_box_g(Vector3i(26, 3, 79), Vector3i(50, 4, 82), &"velvet_kneeler", 0)
	st.fill_box_g(Vector3i(73, 0, 78), Vector3i(99, 2, 83), &"oak", 1)
	st.fill_box_g(Vector3i(74, 3, 79), Vector3i(98, 4, 82), &"velvet_kneeler", 0)

	# Brass Eagle Gospel Lectern on left chancel step (x = 30..36, z = 54..60)
	st.fill_box_g(Vector3i(31, 3, 55), Vector3i(35, 5, 59), &"brass", 2)
	st.fill_box_g(Vector3i(32, 6, 56), Vector3i(34, 18, 58), &"brass", 0)
	st.fill_box_g(Vector3i(30, 19, 55), Vector3i(36, 20, 60), &"brass", 3)
	st.fill_box_g(Vector3i(31, 21, 56), Vector3i(35, 21, 59), &"parchment", 0)

	# Standing Brass Incense Thurible Brazier on right chancel step (x = 90..94, z = 55..59)
	st.fill_box_g(Vector3i(91, 3, 56), Vector3i(93, 15, 58), &"brass", 1)
	st.fill_box_g(Vector3i(90, 16, 55), Vector3i(94, 18, 59), &"brass", 0)
	st.fill_box_g(Vector3i(91, 18, 56), Vector3i(93, 19, 58), &"ember", 0)

	# 8. Twin Live HeraldryGenerator Abbey Banners framing the sanctuary on the solid corner piers (z = 22)
	_stamp_heraldic_wall_banner(st, 20, 56, 22, arms, 4, 22)
	_stamp_heraldic_wall_banner(st, 104, 56, 22, arms, 4, 22)

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, 86)
	st.anchors["reliquary_casket"] = st.wp(cx, cy_rel + 4, 31)
	st.anchors["high_altar"] = st.wp(cx, ay + 16, 31)
	st.anchors["pilgrim_rail"] = st.wp(cx, 10, 76)


# ===================================================================== 3. Hospitalier Infirmary Ward

static func _build_hospitalier_infirmary_ward(st: _MonasticBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var lot := st.lot
	var cx := lot.x / 2  # 62

	# Warm abbey limestone flagstone ward floor
	st.fill_ground_pad(&"limestone", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(4, lot.x - 4):
			if posmod(lx, 10) == 0 or posmod(lz, 10) == 0:
				st.put_g(lx, -1, lz, &"mortar", 0)
			else:
				st.put_g(lx, -1, lz, &"limestone", posmod((lx / 10) * 3 + (lz / 10), 4))

	# 1. Bright Limewashed Plaster & Ashlar Hospice Hall Walls (back + left + right, open front cutaway!)
	var wall_h := 56
	# Stone plinth course (y = 0..10) + sunlit limewashed plaster upper walls (y = 11..56)
	st.fill_masonry_box(Vector3i(8, 0, 8), Vector3i(115, 10, 13), &"limestone")
	st.fill_box_g(Vector3i(8, 11, 8), Vector3i(115, wall_h, 13), &"plaster", 0)
	st.fill_masonry_box(Vector3i(8, 0, 13), Vector3i(13, 10, 96), &"limestone")
	st.fill_box_g(Vector3i(8, 11, 13), Vector3i(13, wall_h, 96), &"plaster", 0)
	st.fill_masonry_box(Vector3i(110, 0, 13), Vector3i(115, 10, 96), &"limestone")
	st.fill_box_g(Vector3i(110, 11, 13), Vector3i(115, wall_h, 96), &"plaster", 0)

	# Tall sunlit arched clerestory windows on West & East walls (z = 32..44, z = 64..76)
	for wz0: int in [32, 64]:
		for wx_side: int in [8, 110]:
			st.fill_box_g(Vector3i(wx_side, 22, wz0 - 1), Vector3i(wx_side + 5, 24, wz0 + 13), &"limestone", 3)
			st.fill_box_g(Vector3i(wx_side, 45, wz0 - 1), Vector3i(wx_side + 5, 46, wz0 + 13), &"limestone", 3)
			for ly in range(25, 45):
				for lz in range(wz0, wz0 + 12):
					var is_frame := (lz == wz0 or lz == wz0 + 11 or lz == wz0 + 5 or lz == wz0 + 6 or ly == 35)
					for lx in range(wx_side, wx_side + 6):
						st.put_w(st.wp(lx, ly, lz), 0)
					if is_frame:
						st.put_g(wx_side + 2, ly, lz, &"oak", 1)
						st.put_g(wx_side + 3, ly, lz, &"oak", 1)
					else:
						st.put_g(wx_side + 2, ly, lz, &"stained_gold", 1)
						st.put_g(wx_side + 3, ly, lz, &"stained_gold", 0)

	# 2. Sturdy Oak Hammer-Beam Roof Trusses & Eave Crossbeams (y = 52..72)
	for tz: int in [16, 40, 64, 88]:
		# Wall posts
		st.fill_box_g(Vector3i(13, 0, tz - 1), Vector3i(16, wall_h, tz + 1), &"oak", 1)
		st.fill_box_g(Vector3i(107, 0, tz - 1), Vector3i(110, wall_h, tz + 1), &"oak", 1)
		# Curved diagonal knee braces up to tie-beam
		st.line6_g(Vector3i(16, 40, tz), Vector3i(28, 52, tz), &"oak", 0)
		st.line6_g(Vector3i(107, 40, tz), Vector3i(95, 52, tz), &"oak", 0)
		# Heavy horizontal oak tie-beam spanning ward
		st.fill_box_g(Vector3i(13, 52, tz - 1), Vector3i(110, 55, tz + 1), &"oak", 0)
		# King-post rising to ridge purlin
		st.fill_box_g(Vector3i(cx - 1, 56, tz - 1), Vector3i(cx + 1, 72, tz + 1), &"oak", 1)
		# Principal rafters climbing cleanly to ridge
		st.line6_g(Vector3i(12, 55, tz), Vector3i(cx, 72, tz), &"oak", 0)
		st.line6_g(Vector3i(111, 55, tz), Vector3i(cx, 72, tz), &"oak", 0)
	# Longitudinal wall plates & ridge beam tying trusses together
	st.fill_box_g(Vector3i(12, 55, 10), Vector3i(16, 57, 96), &"doak", 0)
	st.fill_box_g(Vector3i(107, 55, 10), Vector3i(111, 57, 96), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 1, 71, 10), Vector3i(cx + 1, 74, 90), &"doak", 0)
	# Back half roof slope so front cutaway stays sunlit & open!
	for step in range(52):
		var ry := 56 + (step * 18) / 51
		st.fill_box_g(Vector3i(8 + step, ry, 8), Vector3i(8 + step, ry + 1, 32), &"slate", posmod(step, 4))
		st.fill_box_g(Vector3i(115 - step, ry, 8), Vector3i(115 - step, ry + 1, 32), &"slate", posmod(step, 4))

	# 3. Hanging Medicinal Herb Drying Bundles Suspended from Overhead Beams (100% 6-connected!)
	for b_pos: Array in [
		[30, 40, &"lavender"], [44, 40, &"dried_herb"], [80, 40, &"feverfew"], [94, 40, &"sage_leaf"],
		[34, 64, &"dried_herb"], [90, 64, &"lavender"],
	]:
		var hx := int(b_pos[0])
		var hz := int(b_pos[1])
		var hgrp: StringName = b_pos[2]
		# Hemp cord dropping straight from tie-beam (y = 52) down to bundle (y = 46)
		st.fill_box_g(Vector3i(hx, 45, hz), Vector3i(hx, 52, hz), &"rope", 0)
		# Inverted conical herb sheaf hanging cleanly (y = 45 down to y = 39)
		st.fill_box_g(Vector3i(hx - 1, 42, hz - 1), Vector3i(hx + 1, 45, hz + 1), &"dried_herb", 0)
		st.fill_box_g(Vector3i(hx - 2, 39, hz - 1), Vector3i(hx + 2, 42, hz + 1), hgrp, 0)
		st.fill_box_g(Vector3i(hx - 1, 39, hz - 2), Vector3i(hx + 1, 42, hz + 2), hgrp, 1)
		st.put_g(hx, 38, hz, hgrp, 2)

	# 4. Four Neat Hospitalier Linen Sickbeds (2 on West aisle, 2 on East aisle) + Bedside Stools
	var bed_specs := [
		{"x0": 17, "z0": 32, "head_west": true,  "blanket": &"wool_blanket"},
		{"x0": 17, "z0": 64, "head_west": true,  "blanket": &"altar_crimson"},
		{"x0": 81, "z0": 32, "head_west": false, "blanket": &"wool_blanket"},
		{"x0": 81, "z0": 64, "head_west": false, "blanket": &"wool_blanket"},
	]
	for bs: Dictionary in bed_specs:
		var bx0 := int(bs["x0"])
		var bz0 := int(bs["z0"])
		var bx1 := bx0 + 25
		var bz1 := bz0 + 15
		var head_w := bool(bs["head_west"])
		var blk_g: StringName = bs["blanket"]
		# Four turned oak bedposts grounded at y = 0
		for px: int in [bx0, bx1 - 1]:
			for pz: int in [bz0, bz1 - 1]:
				var post_h := 16 if ((head_w and px == bx0) or ((not head_w) and px == bx1 - 1)) else 12
				st.fill_box_g(Vector3i(px, 0, pz), Vector3i(px + 1, post_h, pz + 1), &"oak", 1)
		# Headboard
		var hbx := bx0 if head_w else (bx1 - 1)
		st.fill_box_g(Vector3i(hbx, 5, bz0), Vector3i(hbx + 1, 15, bz1), &"plank", 1)
		# Bed frame slats
		st.fill_box_g(Vector3i(bx0, 5, bz0), Vector3i(bx1, 6, bz1), &"oak", 0)
		# Crisp ivory linen mattress & sheet (matte Surface.CLOTH!)
		st.fill_box_g(Vector3i(bx0 + 1, 7, bz0 + 1), Vector3i(bx1 - 1, 9, bz1 - 1), &"linen_cloth", 0)
		# Plump linen bolster pillow at head end
		var pil_x0 := (bx0 + 2) if head_w else (bx1 - 7)
		var pil_x1 := pil_x0 + 5
		st.fill_box_g(Vector3i(pil_x0, 10, bz0 + 2), Vector3i(pil_x1, 11, bz1 - 2), &"linen_cloth", 1)
		# Neatly folded wool hospitalier blanket over lower 60% of bed (matte Surface.CLOTH!)
		var bl_x0 := (bx0 + 9) if head_w else (bx0 + 1)
		var bl_x1 := (bx1 - 1) if head_w else (bx1 - 9)
		st.fill_box_g(Vector3i(bl_x0, 9, bz0 + 1), Vector3i(bl_x1, 10, bz1 - 1), blk_g, 0)
		# Folded white linen turnback strip
		var tb_x := bl_x0 if head_w else bl_x1
		st.fill_box_g(Vector3i(tb_x, 10, bz0 + 1), Vector3i(tb_x, 10, bz1 - 1), &"linen_cloth", 0)

		# Small oak bedside stool holding pewter healing cup & poultice bowl
		var st_x := bx0 + 4 if head_w else bx1 - 9
		var st_z := bz1 + 3
		st.fill_box_g(Vector3i(st_x, 0, st_z), Vector3i(st_x, 6, st_z), &"oak", 1)
		st.fill_box_g(Vector3i(st_x + 4, 0, st_z), Vector3i(st_x + 4, 6, st_z), &"oak", 1)
		st.fill_box_g(Vector3i(st_x, 0, st_z + 4), Vector3i(st_x, 6, st_z + 4), &"oak", 1)
		st.fill_box_g(Vector3i(st_x + 4, 0, st_z + 4), Vector3i(st_x + 4, 6, st_z + 4), &"oak", 1)
		st.fill_box_g(Vector3i(st_x, 7, st_z), Vector3i(st_x + 4, 7, st_z + 4), &"plank", 0)
		st.fill_box_g(Vector3i(st_x + 1, 8, st_z + 1), Vector3i(st_x + 2, 10, st_z + 2), &"terracotta", 0)
		st.put_g(st_x + 3, 8, st_z + 3, &"herb_leaf", 0)

	# 5. Apothecary Poultice & Mortar Table (back center, x = 40..84, z = 16..28)
	for lx: int in [42, 81]:
		for lz: int in [17, 26]:
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx + 1, 13, lz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(40, 13, 16), Vector3i(84, 15, 28), &"plank", 0)
	# Under-shelf with linen bandage rolls & terracotta salve jars
	st.fill_box_g(Vector3i(43, 4, 18), Vector3i(81, 5, 26), &"plank", 2)
	for jx: int in [48, 56, 72]:
		st.fill_box_g(Vector3i(jx, 6, 20), Vector3i(jx + 3, 10, 23), &"terracotta", 0)
	st.fill_box_g(Vector3i(62, 6, 19), Vector3i(68, 8, 25), &"linen_cloth", 0)

	# Stone Mortar & Pestle with green feverfew poultice paste (x = 45..51, z = 20..25)
	st.fill_box_g(Vector3i(46, 16, 20), Vector3i(50, 19, 24), &"ashlar", 0)
	st.fill_box_g(Vector3i(47, 19, 21), Vector3i(49, 19, 23), &"herb_leaf", 3)
	st.line6_g(Vector3i(48, 19, 22), Vector3i(51, 23, 21), &"limestone", 3)
	# Brass Apothecary Balance Scale (x = 57..65, z = 20..24)
	st.fill_box_g(Vector3i(60, 16, 21), Vector3i(62, 17, 23), &"brass", 2)
	st.fill_box_g(Vector3i(61, 18, 22), Vector3i(61, 24, 22), &"brass", 0)
	st.fill_box_g(Vector3i(57, 23, 22), Vector3i(65, 23, 22), &"brass", 0)
	st.fill_box_g(Vector3i(57, 19, 22), Vector3i(57, 22, 22), &"rope", 0)
	st.fill_box_g(Vector3i(65, 19, 22), Vector3i(65, 22, 22), &"rope", 0)
	st.fill_box_g(Vector3i(56, 19, 21), Vector3i(58, 19, 23), &"brass", 3)
	st.fill_box_g(Vector3i(64, 19, 21), Vector3i(66, 19, 23), &"brass", 3)
	# Row of colorful glass tincture vials & open Physician's Herbal Grimoire (x = 69..82)
	for vi in range(4):
		var vx := 69 + vi * 3
		st.fill_box_g(Vector3i(vx, 16, 19), Vector3i(vx + 1, 20, 20), &"glass_vial", vi % 3)
		st.put_g(vx, 21, 19, &"oak", 0)
	st.fill_box_g(Vector3i(70, 16, 23), Vector3i(80, 17, 27), &"doak", 0)
	st.fill_box_g(Vector3i(71, 18, 24), Vector3i(79, 18, 26), &"parchment", 0)

	# 6. Central Forged-Iron Warm Healing Brazier + Copper Decoction Kettle (x = 56..68, z = 54..66)
	# Stone hearth safety slab
	st.fill_masonry_box(Vector3i(55, 0, 53), Vector3i(69, 1, 67), &"dstone")
	# Iron tripod legs rising to brazier firebowl (y = 2..11)
	for leg: Vector2i in [Vector2i(58, 56), Vector2i(66, 56), Vector2i(62, 64)]:
		st.line6_g(Vector3i(leg.x, 2, leg.y), Vector3i(cx, 10, 60), &"iron", 1)
	# Iron brazier basket rim
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			var d2 := dx * dx + dz * dz
			if d2 <= 18:
				st.put_g(cx + dx, 10, 60 + dz, &"iron", 2)
				if d2 >= 10:
					st.fill_box_g(Vector3i(cx + dx, 11, 60 + dz), Vector3i(cx + dx, 13, 60 + dz), &"iron", 0)
				else:
					st.put_g(cx + dx, 11, 60 + dz, &"ember", 0)
					st.put_g(cx + dx, 12, 60 + dz, &"ember", 1 if ((dx + dz) % 2 == 0) else 0)
	# Glowing flame core + iron tripod arch holding simmering copper tisane kettle!
	st.put_g(cx, 13, 60, &"candle_flame", 1)
	st.line6_g(Vector3i(58, 12, 60), Vector3i(58, 22, 60), &"iron", 0)
	st.line6_g(Vector3i(66, 12, 60), Vector3i(66, 22, 60), &"iron", 0)
	st.fill_box_g(Vector3i(58, 22, 60), Vector3i(66, 22, 60), &"iron", 0)
	st.fill_box_g(Vector3i(cx, 19, 60), Vector3i(cx, 21, 60), &"iron", 1)
	st.fill_box_g(Vector3i(cx - 2, 15, 58), Vector3i(cx + 2, 18, 62), &"copper", 0)
	st.fill_box_g(Vector3i(cx - 1, 19, 59), Vector3i(cx + 1, 19, 61), &"copper", 2)
	st.add_light(Vector3(st.wp(cx, 16, 60)), &"BRAZIER", 2.4, 15.0)

	# 7. Live HeraldryGenerator Hospitalier Banner on Back Gable Wall + Warm Lanterns
	_stamp_heraldic_wall_banner(st, cx, 49, 13, arms, 8, 22)
	_stamp_iron_lantern(st, 32, 30, 13, 0, 1)
	_stamp_iron_lantern(st, 92, 30, 13, 0, 1)

	st.door_world_pos = st.wp(cx, 0, lot.z - 8)
	st.walk_start_world = st.wp(cx, 0, lot.z - 4)
	st.walk_target_world = st.wp(cx, 0, 74)
	st.anchors["infirmary_brazier"] = st.wp(cx, 15, 60)
	st.anchors["apothecary_table"] = st.wp(cx, 16, 22)
	st.anchors["sickbed_nw"] = st.wp(30, 9, 40)


# ===================================================================== 4. Monastic Apiary & Brewhouse

static func _build_monastic_apiary_and_brewhouse(st: _MonasticBuildState) -> void:
	var arms: Dictionary = st.plan["arms"]
	var lot := st.lot

	# Ground pad: sunlit garden turf under apiary (left x < 58), cobbled stone brewhouse floor (right x >= 58)
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(4, lot.z - 4):
		for lx in range(54, lot.x - 4):
			var is_mortar := (posmod(lx, 7) == 0 or posmod(lz, 7) == 0)
			st.put_g(lx, -1, lz, &"mortar" if is_mortar else &"ashlar", posmod(lx + lz, 4))
	# Stepping stone path from front yard to apiary & brewhouse
	for lz in range(66, lot.z - 4):
		for lx in range(28, 56):
			if ((lx + lz) % 5 < 3):
				st.put_g(lx, -1, lz, &"gravel", posmod(lx + lz, 3))

	# 1. LEFT WING: Mossy Timber Apiary Lean-To Sheltering 6 Woven Straw Bee-Skep Hives (x = 8..54, z = 12..62)
	# Back stone garden wall behind apiary & brewhouse (x = 8..116, z = 8..13)
	st.fill_masonry_box(Vector3i(8, 0, 8), Vector3i(116, 46, 13), &"ashlar")
	st.fill_box_g(Vector3i(8, 46, 7), Vector3i(116, 47, 14), &"limestone", 3)

	# Four weathered oak lean-to posts grounded at y = 0
	for px: int in [11, 31, 51]:
		st.fill_box_g(Vector3i(px, 0, 14), Vector3i(px + 2, 42, 16), &"oak", 1)
		st.fill_box_g(Vector3i(px, 0, 44), Vector3i(px + 2, 32, 46), &"oak", 1)
		# Diagonal timber roof struts
		st.line6_g(Vector3i(px + 1, 26, 44), Vector3i(px + 1, 33, 38), &"oak", 0)
	# Horizontal eave & back plates
	st.fill_box_g(Vector3i(10, 41, 14), Vector3i(54, 43, 16), &"doak", 0)
	st.fill_box_g(Vector3i(10, 31, 44), Vector3i(54, 33, 46), &"doak", 0)
	# Sloping mossy timber-shingle lean-to roof (z = 12..50, sloping y = 45 -> 32)
	for step in range(38):
		var lz := 12 + step
		var ry := 45 - (step * 13) / 37
		st.fill_box_g(Vector3i(9, ry - 1, lz), Vector3i(55, ry - 1, lz), &"oak", 2)
		for lx in range(9, 56):
			var mossy := (VoxelVolume.hash3(lx, ry, lz) > 0.62)
			st.put_g(lx, ry, lz, &"moss" if mossy else &"shingle", posmod(lx + step, 3))
			if mossy and (lx + lz) % 7 == 0:
				st.put_g(lx, ry + 1, lz, &"moss", 1)

	# Double-tiered timber skep benches (lower bench z = 28..40, upper bench z = 17..26)
	for b_tier: Array in [[18, 25, 14], [29, 39, 8]]:
		var bz0 := int(b_tier[0])
		var bz1 := int(b_tier[1])
		var by := int(b_tier[2])
		for lx: int in [14, 32, 49]:
			st.fill_box_g(Vector3i(lx, 0, bz0 + 1), Vector3i(lx + 1, by, bz1 - 1), &"oak", 1)
		st.fill_box_g(Vector3i(13, by, bz0), Vector3i(52, by + 1, bz1), &"plank", 0)
		# 3 Sculpted Dome-Shaped Woven Straw Bee-Skeps per tier (6 hives total!)
		for sk_cx: int in [20, 32, 44]:
			var sk_cz := (bz0 + bz1) / 2
			var sy0 := by + 2
			# Woven straw dome layers (radius 4 -> 4 -> 3 -> 3 -> 2 -> 1 -> top knot)
			var radii := [4, 4, 4, 3, 3, 3, 2, 2, 1]
			for dy in radii.size():
				var r := int(radii[dy])
				for dz in range(-r, r + 1):
					for dx in range(-r, r + 1):
						if dx * dx + dz * dz <= r * r + 1:
							var is_door := (dy <= 1 and dz == r and absi(dx) <= 1)
							if is_door:
								st.put_g(sk_cx + dx, sy0 + dy, sk_cz + dz, &"doak", 2)
							else:
								var coil_sh := 0 if (dy % 2 == 0) else 2
								st.put_g(sk_cx + dx, sy0 + dy, sk_cz + dz, &"straw", coil_sh)
			# Golden honey drip accent & top straw twist finial
			st.put_g(sk_cx, sy0 + radii.size(), sk_cz, &"straw", 3)
			st.put_g(sk_cx + 1, sy0, sk_cz + 4, &"honey", 0)

	# Flowering Lavender & Sunbloom Pollinator Strip in front of apiary (z = 48..58)
	for lz in range(49, 58):
		for lx in range(12, 50):
			if (lx == 12 or lx == 49 or lz == 49 or lz == 57):
				st.put_g(lx, 0, lz, &"limestone", 1)
			elif ((lx + lz) % 3 == 0):
				st.put_g(lx, 0, lz, &"herb_leaf", 0)
				st.put_g(lx, 1, lz, &"herb_leaf", 1)
				st.put_g(lx, 2, lz, &"lavender" if (lx % 6 < 3) else &"sunbloom", 1)

	# 2. RIGHT WING: Abbey Brewhouse Bay — Copper Mash-Tun & Banded Oak Fermentation Casks (x = 58..116)
	# Right stone side wall (x = 111..116, z = 13..74) & architectural cutaway brewhouse timber canopy
	st.fill_masonry_box(Vector3i(111, 0, 13), Vector3i(116, 46, 74), &"ashlar")
	for px: int in [58, 84, 110]:
		st.fill_box_g(Vector3i(px, 0, 56), Vector3i(px + 2, 36, 58), &"oak", 1)
		# Exposed overhead oak tie-rafters spanning cleanly from back wall (z = 13) to front beam (z = 56)
		st.line6_g(Vector3i(px + 1, 46, 13), Vector3i(px + 1, 37, 56), &"oak", 0)
	st.fill_box_g(Vector3i(58, 36, 56), Vector3i(112, 38, 58), &"doak", 0)
	# Tiled cutaway canopy covering rear half (z = 12..29) so copper mash-tun & oak casks shine cleanly in view!
	for step in range(18):
		var lz := 12 + step
		var ry := 48 - (step * 10) / 45
		st.fill_box_g(Vector3i(57, ry - 1, lz), Vector3i(116, ry - 1, lz), &"oak", 2)
		for lx in range(57, 117):
			st.put_g(lx, ry, lz, &"clay_tile", posmod((lx / 3) + (step % 2), 4))

	# Brick-Arched Brewing Furnace & Gleaming Riveted Copper Mash-Tun (cx = 74, cz = 34)
	var mcx := 74
	var mcz := 34
	# Circular stone/terracotta masonry hearth pedestal (y = 0..11, radius 10)
	for dy in range(0, 12):
		for dz in range(-10, 11):
			for dx in range(-10, 11):
				var d2 := dx * dx + dz * dz
				if d2 <= 104:
					# Open firebox mouth facing front (+Z) glowing with brewing embers!
					var in_mouth := (dz >= 6 and absi(dx) <= 4 and dy >= 1 and dy <= 7)
					if in_mouth:
						if dy <= 3:
							st.put_g(mcx + dx, dy, mcz + dz, &"ember", 0 if (dx + dy) % 2 == 0 else 1)
						else:
							st.put_w(st.wp(mcx + dx, dy, mcz + dz), 0)
					else:
						st.put_g(mcx + dx, dy, mcz + dz, &"terracotta" if (dy % 2 == 0) else &"clay_tile", posmod(dx + dz, 2))
	st.add_light(Vector3(st.wp(mcx, 4, mcz + 11)), &"BRAZIER", 2.3, 13.0)

	# Huge Riveted Copper Brewing Mash-Tun resting atop furnace (y = 12..28, radius 10)
	for dy in range(12, 29):
		var r := 10 if dy < 27 else 11  # flared lip rim at top
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 2:
					var is_wall := (d2 >= (r - 2) * (r - 2) or dy == 12)
					if is_wall:
						var is_band := (dy == 16 or dy == 23 or dy == 28)
						st.put_g(mcx + dx, dy, mcz + dz, &"brass" if is_band else &"copper", 2 if (dx < 0 and dy % 3 == 0) else posmod(dx + dy, 3))
					elif dy <= 25:
						# Frothing amber abbey ale wort inside mash-tun!
						st.put_g(mcx + dx, dy, mcz + dz, &"ale_foam", 0 if (dy == 25 and (dx + dz) % 2 == 0) else 1)
	# Long wooden mash stirring oar leaning diagonally out of wort over rim
	st.line6_g(Vector3i(mcx - 3, 24, mcz), Vector3i(mcx + 9, 37, mcz + 5), &"plank", 0)
	st.fill_box_g(Vector3i(mcx - 4, 24, mcz - 1), Vector3i(mcx - 2, 26, mcz + 1), &"plank", 1)
	# Copper condensing pipe running from mash-tun into rear wall cistern
	st.line6_g(Vector3i(mcx, 26, mcz - 9), Vector3i(mcx, 34, 15), &"copper", 2)
	st.fill_box_g(Vector3i(mcx - 1, 14, 14), Vector3i(mcx + 1, 34, 16), &"copper", 0)

	# 3. Four Banded Oak Fermentation & Aging Casks on Heavy Timber Stillage Racks (x = 90..110, z = 20..52)
	# Four vertical stillage rack corner & mid uprights grounded cleanly from y = 0..21
	for px: int in [92, 108]:
		for pz: int in [22, 34, 46]:
			st.fill_box_g(Vector3i(px, 0, pz), Vector3i(px + 1, 21, pz + 2), &"doak", 0)
	for ry_top: int in [6, 19]:
		# Crossbars tying left/right uprights together
		for lz: int in [22, 34, 46]:
			st.fill_box_g(Vector3i(92, ry_top - 2, lz), Vector3i(109, ry_top, lz + 2), &"doak", 0)
		# Longitudinal cradle rails running directly beneath both barrel bellies (y = ry_top - 1 .. ry_top)!
		st.fill_box_g(Vector3i(94, ry_top - 1, 22), Vector3i(96, ry_top, 48), &"oak", 1)
		st.fill_box_g(Vector3i(104, ry_top - 1, 22), Vector3i(106, ry_top, 48), &"oak", 1)
		# Two horizontal oak fermentation casks per tier (barrels aligned along X, resting solidly on cradle rails!)
		for c_z: int in [28, 40]:
			var c_cy := ry_top + 4
			for dx in range(-7, 8):
				var bulge := 4 if absi(dx) <= 4 else 3
				for dy in range(-bulge, bulge + 1):
					for dz in range(-bulge, bulge + 1):
						if dy * dy + dz * dz <= bulge * bulge + 1:
							var is_hoop := (absi(dx) == 2 or absi(dx) == 5)
							st.put_g(100 + dx, c_cy + dy, c_z + dz, &"iron" if is_hoop else &"oak", 0 if is_hoop else posmod(dy + dz, 3))
			# Brass tapping spigot protruding on left end of barrel
			st.fill_box_g(Vector3i(91, c_cy - 1, c_z), Vector3i(93, c_cy - 1, c_z), &"brass", 0)
			st.put_g(91, c_cy - 2, c_z, &"brass", 3)

	# 4. Front Honey-Press Workbench, Honey Crocks, Barley Sacks & Trappist Ale Flagons (x = 24..88, z = 68..94)
	# Timber Honey-Press Bench (x = 28..56, z = 72..86)
	for lx: int in [30, 53]:
		for lz: int in [74, 83]:
			st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx + 1, 12, lz + 1), &"oak", 1)
	st.fill_box_g(Vector3i(28, 12, 72), Vector3i(56, 14, 86), &"plank", 0)
	# Twin oak press uprights + crosshead + wooden press screw over golden honeycomb vat!
	st.fill_box_g(Vector3i(32, 15, 78), Vector3i(34, 28, 80), &"oak", 1)
	st.fill_box_g(Vector3i(46, 15, 78), Vector3i(48, 28, 80), &"oak", 1)
	st.fill_box_g(Vector3i(31, 27, 77), Vector3i(49, 29, 81), &"doak", 0)
	st.fill_box_g(Vector3i(39, 20, 78), Vector3i(41, 32, 80), &"oak", 0)
	st.fill_box_g(Vector3i(35, 31, 79), Vector3i(45, 32, 79), &"plank", 0)  # turning bar
	# Honey press trough brimming with golden amber honey!
	st.fill_box_g(Vector3i(36, 15, 75), Vector3i(44, 19, 83), &"oak", 0)
	st.fill_box_g(Vector3i(37, 19, 76), Vector3i(43, 20, 82), &"honey", 0)
	st.put_g(40, 20, 83, &"honey", 2)
	# Glazed honey crocks & stoneware Trappist ale flagons on right end of press bench
	st.fill_box_g(Vector3i(50, 15, 75), Vector3i(53, 19, 78), &"terracotta", 0)
	st.fill_box_g(Vector3i(51, 19, 76), Vector3i(52, 20, 77), &"honey", 2)
	st.fill_box_g(Vector3i(50, 15, 81), Vector3i(52, 20, 83), &"terracotta", 1)

	# Plump Burlap Barley & Malted Grain Sacks beside Brewhouse (x = 64..78, z = 72..86) (matte cloth §3.4!)
	for sack_c: Vector2i in [Vector2i(68, 78), Vector2i(75, 80)]:
		st.ell_g(Vector3(sack_c.x, 5.5, sack_c.y), Vector3(4.0, 5.8, 4.0), &"burlap")
		st.fill_box_g(Vector3i(sack_c.x - 2, 10, sack_c.y - 2), Vector3i(sack_c.x + 2, 11, sack_c.y + 2), &"rope", 0)
		st.fill_box_g(Vector3i(sack_c.x - 1, 12, sack_c.y - 1), Vector3i(sack_c.x + 1, 13, sack_c.y + 1), &"burlap", 0)

	# 5. Live HeraldryGenerator Golden Skep Banner on Brewhouse Wall + Warm Lantern
	_stamp_heraldic_wall_banner(st, 82, 41, 13, arms, 6, 18)
	_stamp_iron_lantern(st, 58, 28, 58, 0, 1)

	st.door_world_pos = st.wp(60, 0, lot.z - 8)
	st.walk_start_world = st.wp(60, 0, lot.z - 4)
	st.walk_target_world = st.wp(60, 0, 66)
	st.anchors["apiary_skeps"] = st.wp(32, 14, 32)
	st.anchors["brewhouse_mashtun"] = st.wp(mcx, 26, mcz)
	st.anchors["honey_press"] = st.wp(40, 20, 79)


# ===================================================================== 4-Way Cardinal Facing Transform & SHA-256 Hash

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)


static func _rot_world_pt(wp_v: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_v - s_origin, canon_lot, facing)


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
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _MonasticBuildState:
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
		var g: StringName = group if pal.groups.has(group) else &"limestone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func put_ashlar(lx: int, ly: int, lz: int, group := &"limestone") -> void:
		var p := wp(lx, ly, lz)
		put_w(p, Masonry.ashlar(pal, p.x, p.y, p.z, group))

	func shade_for(n: Vector3, group: StringName) -> int:
		var g: StringName = group if pal.groups.has(group) else &"limestone"
		var arr: Array = pal.groups[g]
		var d := n.normalized().dot(LIGHT_DIR.normalized()) if n.length_squared() > 1e-6 else 0.0
		var s := 0 if d > 0.48 else (1 if d > 0.05 else (2 if d > -0.35 else 3))
		return mini(s, arr.size() - 1)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	func fill_masonry_box(a: Vector3i, b: Vector3i, group := &"limestone") -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_ashlar(x, y, z, group)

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

	func fill_ground_pad(surface_group := &"grass", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"limestone"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 2.0, rng := 12.0) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"seed": int(plan["seed"]),
			"volume": vol,
			"palette": pal,
			"palette_size": maxi(0, (pal.get("_entries") as Array).size() - 1),
			"palette_audit": MonasticAbbeyVoxelBuilder.audit_palette(pal),
			"arms": (plan.get("arms", {}) as Dictionary).duplicate(true),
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
		res["hash"] = MonasticAbbeyVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
