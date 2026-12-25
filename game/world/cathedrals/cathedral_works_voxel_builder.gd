class_name CathedralWorksVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Grand Cathedral Mason Lodges, Limestone Quarries,
## Flying-Buttress Vaulting, Treadwheel Cranes & Master Masons' Tracing Floors
## (`game/world/cathedrals/`).
##
## Exact 4 monumental medieval stone-masonry & cathedral-building voxel dioramas
## (1/16 m Barony voxel scale, 4-way cardinal facing):
##   1. `ashlar_limestone_quarry_face`     — Stepped cream-white terraced limestone quarry cliff
##                                           with iron-wedge splitting seams, dressed ashlar blocks
##                                           incised with mason banker-mark glyphs, heavy ox-wain
##                                           loading sled, wooden shear-legs hoist & quarryman's
##                                           chisel rack.
##   2. `treadwheel_crane_and_scaffolding` — Towering rising Gothic limestone nave wall encased in
##                                           lashed timber putlog scaffolding crowned by an iconic
##                                           giant wooden Double-Spoked Treadwheel Crane hoisting
##                                           a cut limestone keystone block aloft on taut hemp ropes.
##   3. `flying_buttress_vault_centering`  — Dramatic cutaway Gothic choir bay showcasing curved
##                                           wooden arched Vault Centering Rib Scaffolds, soaring
##                                           exterior limestone Flying Buttress arches topped with
##                                           carved pinnacles & glowing ruby/cobalt rose-window
##                                           tracery frame.
##   4. `master_masons_tracing_floor`      — Timber mason-lodge drafting shed with a wide white
##                                           plaster-of-Paris Tracing Floor incised with crisp
##                                           geometric Gothic compass-arch blueprints, giant wooden
##                                           dividers, plumb-bob, try-square, carved stone gargoyle
##                                           study & live HeraldryGenerator guild lodge banner.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/facing transforms & 4/4 hashes
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`,
##     `metallic == 0.0`, STYLE_RULES §3.4)
##   - Live `HeraldryGenerator` integration for 100% Rule-of-Tincture Mason Lodge banners & standards
##   - 100% deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"ashlar_limestone_quarry_face",
	&"treadwheel_crane_and_scaffolding",
	&"flying_buttress_vault_centering",
	&"master_masons_tracing_floor",
]

const LOT_SIZES := {
	&"ashlar_limestone_quarry_face":     Vector3i(132, 96, 118),
	&"treadwheel_crane_and_scaffolding": Vector3i(134, 118, 120),
	&"flying_buttress_vault_centering":  Vector3i(138, 114, 122),
	&"master_masons_tracing_floor":      Vector3i(128, 86, 114),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.34, 0.74, 0.58)
const CLOTH_SHADER_ROUGHNESS := 0.92   # voxel.gdshader Surface.CLOTH baseline roughness (>= 0.85)
const CLOTH_SHADER_METALLIC := 0.0     # voxel.gdshader non-metallic matte cloth (STYLE_RULES §3.4)

## Every cloth, rope, straw frost-cap, tarp, velvet & heraldic fabric group strictly audited
## against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"rope",
	&"canvas_tarp",
	&"straw_cap",
	&"velvet_crimson",
	&"velvet_royal",
	&"linen_cloth",
	&"her_fringe",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
]

## Curated monumental medieval cathedral-masonry palette (~155 entries incl. 7 HeraldryGenerator tinctures, < 255).
const _CATHEDRAL_PALETTE_GROUPS := [
	# Limestone quarry, Gothic ashlar, mortar, plaster tracing floor, slate & ground (47)
	[&"grass",           ["#547836", "#46672b", "#638a40", "#3a5624"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",            ["#3c5e26", "#4b702f", "#2f4b1d"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"packed_earth",    ["#7a6349", "#69533c", "#8a7256", "#564330"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"quarry_dust",     ["#d9cfb8", "#cabfa6", "#e4dcc8", "#b9ad94"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"cream_ashlar",    ["#ede5d2", "#e0d6be", "#cfc3a8", "#f6f0e2"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",       ["#d8ceb8", "#c8bca4", "#b5a88e", "#e5ddc9"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",          ["#c4baa4", "#b2a790", "#9e937d", "#d4cab4"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone_dark",  ["#9a907d", "#867c6a", "#726858"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"quarry_vein",     ["#b7a68a", "#a39175", "#8f7e64"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",          ["#8e8576", "#7a7264"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"cobble",          ["#7b766c", "#69655c", "#8c877c", "#58544c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",           ["#46515c", "#38414b", "#576370", "#2c343d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",           ["#302d29", "#252320", "#3b3833"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster_white",   ["#f6f2e8", "#ebe5d7", "#dfd8c8", "#fcfaf4"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"incised_line",    ["#2f2c2a", "#45403c"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"ochre_chalk",     ["#c4782e", "#d89242"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"glyph_cut",       ["#4c443a", "#3a342c"],                       0.0, false, VoxelPalette.Surface.STONE],

	# Medieval scaffolding, treadwheel oak, centering ribs, ox-wain timber & templates (22)
	[&"oak",             ["#765232", "#624327", "#4e341d", "#8b633f"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",            ["#462f1c", "#362314", "#28190d"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",           ["#a27748", "#8d653c", "#785430", "#b68a58"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"scaff_pole",      ["#b69262", "#9e7c50", "#866740", "#c8a574"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wattle",          ["#8c6e44", "#785d38", "#9e7f52"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"pine_center",     ["#d0a76c", "#bc9358", "#a57e46", "#e0ba80"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"wax",             ["#f5ecd6", "#dfd2b4"],                       0.0, false, VoxelPalette.Surface.SKIN],

	# Iron wedges, chisels, lewis-tongs, brass compasses, plumb-bobs, bronze bell & lead cames (21)
	[&"iron",            ["#464a52", "#363940", "#26282e", "#5b606a"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",           ["#b6c2d0", "#94a2b4", "#707e90", "#d8e2ee"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",           ["#e0b242", "#c2922a", "#98701a", "#f2ca62"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",            ["#fce272", "#e6bb36", "#bc8e18", "#fff0a4"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"lead",            ["#2d3034", "#3d4146"],                       0.0, false, VoxelPalette.Surface.METAL],
	[&"water",           ["#3a88b2", "#286e96", "#60acd0"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Matte Non-Swaying Cloth, Hemp Hoist Ropes, Winter Straw Thatch Caps & Banners (§3.4!) (20)
	[&"rope",            ["#bfa472", "#a28858", "#887046"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"canvas_tarp",     ["#eae0c8", "#d6cab0", "#beb296"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"straw_cap",       ["#dec05e", "#c9a846", "#b29034"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson",  ["#9c2026", "#ba2f34", "#701418"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_royal",    ["#1e3e7a", "#2e5498", "#122854"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen_cloth",     ["#f4efe2", "#e2dac6", "#cbc2ae"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",      ["#d4a62e", "#eed468", "#9c7618"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Small Emissive Cores ONLY: Crown Stained-Glass Rose Window, Lancets & Work Braziers (14)
	[&"stained_ruby",    ["#cf1d2c", "#ee3d4a"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_cobalt",  ["#1d50d2", "#447cf4"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_gold",    ["#ebae20", "#fbd452"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"stained_emerald", ["#189e48", "#3ec86e"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"candle_flame",    ["#ffec8e", "#ff9e24"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"ember",           ["#ff7c1c", "#d63c10"],                       0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lamp",            ["#ffe47c", "#ffb63a"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"quarry", "limestone_quarry", "ashlar_quarry", "quarry_face":
			return &"ashlar_limestone_quarry_face"
		"treadwheel", "crane", "treadwheel_crane", "scaffolding":
			return &"treadwheel_crane_and_scaffolding"
		"flying_buttress", "buttress", "vault_centering", "choir_bay":
			return &"flying_buttress_vault_centering"
		"tracing_floor", "mason_lodge", "masons_lodge", "drafting_shed":
			return &"master_masons_tracing_floor"
	return &"ashlar_limestone_quarry_face"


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


## Builds a compact deterministic 8-bit `VoxelPalette` strictly < 255 entries,
## registering all 7 canonical `HeraldryGenerator` matte non-swaying cloth tinctures.
static func make_cathedral_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"cathedral_works"
	for row: Array in _CATHEDRAL_PALETTE_GROUPS:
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


static func _resolve_lodge_arms(spec: Dictionary, p_seed: int, key_name: String = "arms", fallback_idx: int = 0) -> Dictionary:
	var raw_arms: Variant = spec.get(key_name, null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val["rule_of_tincture_ok"]):
			return (raw_arms as Dictionary).duplicate(true)
	var defaults := [
		{"name": "Lodge of the High Choir", "culture": "imperial", "division": "chevron", "f1": "azure", "f2": "or", "charge": "tower", "ct": "argent"},
		{"name": "Archbishopric of Aurelia", "culture": "imperial", "division": "cross", "f1": "gules", "f2": "argent", "charge": "crown", "ct": "or"},
		{"name": "Quarrymen of Whitecrag", "culture": "hearthfolk", "division": "quarterly", "f1": "sable", "f2": "or", "charge": "tower", "ct": "gules"},
	]
	var df: Dictionary = defaults[posmod(fallback_idx, defaults.size())]
	var eid := _safe_int(spec.get("cathedral_id", p_seed * 31 + 709 + fallback_idx * 43), p_seed * 31 + 709 + fallback_idx * 43)
	return HeraldryGenerator.generate_arms(p_seed, eid, String(spec.get("culture_id", df["culture"])), {
		"entity_kind": "mason_lodge",
		"entity_name": String(spec.get("lodge_name", df["name"])),
		"banner_shape": String(spec.get("banner_shape", "swallowtail")),
		"division": String(spec.get("division", df["division"])),
		"field_primary": String(spec.get("field_primary", df["f1"])),
		"field_secondary": String(spec.get("field_secondary", df["f2"])),
		"charge": String(spec.get("charge", df["charge"])),
		"charge_tincture": String(spec.get("charge_tincture", df["ct"])),
	})


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_azure"


## Pure deterministic planner for all 4 cathedral-building & stone-masonry voxel dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"ashlar_limestone_quarry_face")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 7401))), 7401)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(132, 96, 118))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_lodge_arms(spec, p_seed, "arms", 0)
	var arms_bishop := _resolve_lodge_arms(spec, p_seed + 19, "arms_bishop", 1)
	var arms_quarry := _resolve_lodge_arms(spec, p_seed + 37, "arms_quarry", 2)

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
		"arms_bishop": arms_bishop,
		"arms_quarry": arms_quarry,
		"lodge_name": String(arms.get("entity_name", "Lodge of the High Choir")),
		"winter_straw_capped": bool(spec.get("winter_straw_capped", false)),
	}


## Builds the planned cathedral masonry diorama into `world` anchored at `origin` (origin.y = ground level).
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
	var pal := make_cathedral_palette()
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
		var st := _CathedralBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CathedralBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _CathedralBuildState) -> void:
	match did:
		&"ashlar_limestone_quarry_face":
			_build_ashlar_limestone_quarry_face(st)
		&"treadwheel_crane_and_scaffolding":
			_build_treadwheel_crane_and_scaffolding(st)
		&"flying_buttress_vault_centering":
			_build_flying_buttress_vault_centering(st)
		&"master_masons_tracing_floor":
			_build_master_masons_tracing_floor(st)


# ===================================================================== Shared Architectural, Heraldic & Mason Stamps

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
			return 1 if absi(ny - vy) <= 145 else 0
		"bend":
			return 1 if absi(ny - (500 + (nx * 450) / 1000)) <= 135 else 0
		"saltire":
			var d1 := absi(ny - (500 + (nx * 450) / 1000))
			var d2 := absi(ny - (500 - (nx * 450) / 1000))
			return 1 if (d1 <= 125 or d2 <= 125) else 0
		"cross":
			return 1 if (absi(nx) <= 215 or absi(ny - 470) <= 135) else 0
	return 0


static func _stamp_heraldic_wall_banner(
	st: _CathedralBuildState,
	cx: int,
	top_y: int,
	z_wall: int,
	arms: Dictionary,
	half_w: int = 7,
	cloth_h: int = 24
) -> void:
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

	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "argent")))
	var charge := String(arms.get("charge", "tower")).to_lower()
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
				var ny := (clampi(v, 0, maxi(1, field_h)) * 1000) / maxi(1, field_h)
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


static func _stamp_freestanding_standard(
	st: _CathedralBuildState,
	px: int,
	pz: int,
	pole_h: int,
	arms: Dictionary,
	half_w: int = 5,
	cloth_h: int = 18
) -> void:
	st.fill_box_g(Vector3i(px - 3, 0, pz - 3), Vector3i(px + 3, 2, pz + 3), &"cream_ashlar", 1)
	st.fill_box_g(Vector3i(px - 2, 3, pz - 2), Vector3i(px + 2, 4, pz + 2), &"limestone_dark", 0)
	for ly in range(5, pole_h + 1):
		var is_band := (ly == 12 or ly == 24 or ly == pole_h - 4)
		st.fill_box_g(Vector3i(px, ly, pz), Vector3i(px + 1, ly, pz + 1), &"iron" if is_band else &"oak", 0)
	st.fill_box_g(Vector3i(px, pole_h + 1, pz), Vector3i(px + 1, pole_h + 3, pz + 1), &"gold", 0)
	st.put_g(px, pole_h + 4, pz, &"gold", 3)
	var bar_y := pole_h - 3
	st.fill_box_g(Vector3i(px, bar_y, pz + 1), Vector3i(px + 1, bar_y + 1, pz + 2), &"iron", 1)
	for lx in range(px - half_w - 1, px + half_w + 3):
		st.put_g(lx, bar_y, pz + 2, &"iron", 0)
		st.put_g(lx, bar_y + 1, pz + 2, &"iron", 1)
	st.put_g(px - half_w - 2, bar_y, pz + 2, &"gold", 0)
	st.put_g(px + half_w + 3, bar_y, pz + 2, &"gold", 0)

	var div := String(arms.get("division", "chevron")).to_lower()
	var g1 := _tincture_group(String(arms.get("field_primary", "azure")))
	var g2 := _tincture_group(String(arms.get("field_secondary", "or")))
	var gc := _tincture_group(String(arms.get("charge_tincture", "argent")))
	var charge := String(arms.get("charge", "tower")).to_lower()
	var bw := half_w * 2 + 1
	var field_h := cloth_h - 4
	var ch_w := mini(bw - 2, 9)
	var ch_h := mini(field_h - 2, 9)
	var ch_u0 := (bw - ch_w) / 2
	var ch_v0 := (field_h - ch_h) / 2

	for v in range(cloth_h):
		var ly := bar_y - 1 - v
		for u in range(bw):
			var lx := px - half_w + u
			var nd := absi(u - half_w)
			if v >= field_h and nd < (v - field_h + 1):
				continue
			var is_trim := (v == 0 or u == 0 or u == bw - 1 or v == cloth_h - 1 or (v >= field_h and nd == v - field_h + 1))
			var grp: StringName = &"her_fringe"
			var sh := 0
			if not is_trim:
				var nx := ((u - half_w) * 1000) / maxi(1, half_w)
				var ny := (v * 1000) / maxi(1, field_h)
				var dslot := _heraldic_division_slot(div, nx, ny)
				grp = g1 if dslot == 0 else g2
				var cu := u - ch_u0
				var cv := v - ch_v0
				if cu >= 0 and cu < ch_w and cv >= 0 and cv < ch_h:
					var gx := (cu * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_w)
					var gy := (cv * HeraldryGenerator.CHARGE_RES) / maxi(1, ch_h)
					var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, [])
					if gy >= 0 and gy < bmp.size():
						var row_s := String(bmp[gy])
						if gx >= 0 and gx < row_s.length() and row_s.substr(gx, 1) != ".":
							grp = gc
							sh = 0
			st.put_g(lx, ly, pz + 2, grp, sh)


static func _stamp_dressed_ashlar_block(
	st: _CathedralBuildState,
	x0: int,
	y0: int,
	z0: int,
	w: int,
	h: int,
	d: int,
	glyph_kind: int = 0
) -> void:
	# Cut cream-white limestone ashlar monolith with crisp chamfered top edges & incised mason banker-mark!
	for ly in range(y0, y0 + h):
		for lz in range(z0, z0 + d):
			for lx in range(x0, x0 + w):
				var is_edge := (lx == x0 or lx == x0 + w - 1 or ly == y0 or ly == y0 + h - 1 or lz == z0 or lz == z0 + d - 1)
				var sh := 3 if ly == y0 + h - 1 else (1 if is_edge else 0)
				st.put_g(lx, ly, lz, &"cream_ashlar", sh)
	# Incised mason banker-mark glyph on front face (z = z0 + d - 1) & top face (y = y0 + h - 1)
	var cx := x0 + w / 2
	var cy := y0 + h / 2
	var fz := z0 + d - 1
	var ty := y0 + h - 1
	var cz := z0 + d / 2
	match posmod(glyph_kind, 4):
		0: # Freemason Saltire + Crown Bar
			for k in range(-2, 3):
				st.put_g(cx + k, cy + k, fz, &"glyph_cut", 0)
				st.put_g(cx + k, cy - k, fz, &"glyph_cut", 0)
				st.put_g(cx + k, ty, cz + k, &"glyph_cut", 0)
				st.put_g(cx + k, ty, cz - k, &"glyph_cut", 0)
			for k in range(-2, 3):
				st.put_g(cx + k, cy + 2, fz, &"glyph_cut", 1)
		1: # Pointed Compass-Arch Glyph
			for k in range(0, 4):
				st.put_g(cx - k, cy + 2 - k, fz, &"glyph_cut", 0)
				st.put_g(cx + k, cy + 2 - k, fz, &"glyph_cut", 0)
			for k in range(-2, 3):
				st.put_g(cx + k, cy, fz, &"glyph_cut", 1)
				st.put_g(cx + k, ty, cz, &"glyph_cut", 0)
			st.put_g(cx, ty, cz - 2, &"glyph_cut", 0)
			st.put_g(cx, ty, cz + 2, &"glyph_cut", 0)
		2: # Hourglass / Double-Delta Mason Mark
			for k in range(-2, 3):
				st.put_g(cx + k, cy + 2, fz, &"glyph_cut", 0)
				st.put_g(cx + k, cy - 2, fz, &"glyph_cut", 0)
				st.put_g(cx + k, cy + k, fz, &"glyph_cut", 1)
				st.put_g(cx + k, cy - k, fz, &"glyph_cut", 1)
			st.put_g(cx, ty, cz, &"glyph_cut", 0)
			for k in range(-2, 3):
				st.put_g(cx + k, ty, cz - 1, &"glyph_cut", 1)
				st.put_g(cx + k, ty, cz + 1, &"glyph_cut", 1)
		_: # Star-Plumb Cross Mark
			for k in range(-2, 3):
				st.put_g(cx, cy + k, fz, &"glyph_cut", 0)
				st.put_g(cx + k, cy, fz, &"glyph_cut", 0)
				st.put_g(cx + k, ty, cz, &"glyph_cut", 0)
				st.put_g(cx, ty, cz + k, &"glyph_cut", 0)
			st.put_g(cx - 1, cy + 1, fz, &"glyph_cut", 1)
			st.put_g(cx + 1, cy + 1, fz, &"glyph_cut", 1)


static func _stamp_work_brazier(st: _CathedralBuildState, cx: int, cz: int) -> void:
	for dx: int in [-2, 2]:
		for dz: int in [-2, 2]:
			st.line6_g(Vector3i(cx + dx, 0, cz + dz), Vector3i(cx + signi(dx), 10, cz + signi(dz)), &"iron", 2)
	st.fill_box_g(Vector3i(cx - 3, 10, cz - 3), Vector3i(cx + 3, 13, cz + 3), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 2, 13, cz - 2), Vector3i(cx + 2, 14, cz + 2), &"ember", 0)
	st.fill_box_g(Vector3i(cx - 1, 15, cz - 1), Vector3i(cx + 1, 16, cz + 1), &"candle_flame", 0)
	st.add_light(Vector3(st.wp(cx, 18, cz)), &"BRAZIER", 2.0, 15.0)


static func _stamp_gothic_arch_wall_z(
	st: _CathedralBuildState,
	x0: int,
	x1: int,
	y_spring: int,
	arch_rise: int,
	z_front: int,
	z_back: int,
	wall_top_y: int,
	stone_g: StringName = &"limestone"
) -> void:
	var mid := float(x0 + x1) * 0.5
	var half_span := maxf(1.0, float(x1 - x0) * 0.5)
	for lx in range(x0, x1 + 1):
		var u := absf(float(lx) - mid) / half_span
		var profile := clampf(1.0 - pow(u, 1.55), 0.0, 1.0)
		var arch_y := y_spring + int(round(profile * float(arch_rise)))
		for ly in range(arch_y, wall_top_y + 1):
			var is_voussoir := (ly <= arch_y + 2)
			for lz in range(mini(z_front, z_back), maxi(z_front, z_back) + 1):
				if is_voussoir:
					st.put_g(lx, ly, lz, &"cream_ashlar", posmod(lx + ly, 3))
				else:
					st.put_ashlar(lx, ly, lz, stone_g)


static func _stamp_gothic_pinnacle(st: _CathedralBuildState, cx: int, cz: int, base_y: int, spire_h: int) -> void:
	# Heavy moulded pinnacle pedestal + chamfered octagonal shaft + crockets + finial cross!
	st.fill_box_g(Vector3i(cx - 4, base_y, cz - 4), Vector3i(cx + 4, base_y + 3, cz + 4), &"cream_ashlar", 0)
	st.fill_box_g(Vector3i(cx - 3, base_y + 4, cz - 3), Vector3i(cx + 3, base_y + 9, cz + 3), &"limestone", 0)
	# Chamfer corners & carved lancet niches on pedestal
	for ly in range(base_y + 4, base_y + 10):
		for sx: int in [-3, 3]:
			for sz: int in [-3, 3]:
				st.put_g(cx + sx, ly, cz + sz, &"cream_ashlar", 3)
	# Tapering spirelet with carved Gothic crocket buds along corners
	var top_y := base_y + 10 + spire_h
	for ly in range(base_y + 10, top_y + 1):
		var t := float(ly - (base_y + 10)) / maxf(1.0, float(spire_h))
		var r := int(round(lerpf(2.8, 0.4, t)))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) + absi(dz) <= r + 1:
					st.put_g(cx + dx, ly, cz + dz, &"cream_ashlar", 0 if (dx + dz) >= 0 else 2)
		if posmod(ly - base_y, 4) == 0 and r >= 1:
			# Gothic stone crockets projecting 1 voxel out on cardinal ribs (6-connected!)
			st.put_g(cx - r - 1, ly, cz, &"cream_ashlar", 3)
			st.put_g(cx + r + 1, ly, cz, &"cream_ashlar", 3)
			st.put_g(cx, ly, cz - r - 1, &"cream_ashlar", 3)
			st.put_g(cx, ly, cz + r + 1, &"cream_ashlar", 3)
	# Carved fleur-de-lis finial at apex
	st.fill_box_g(Vector3i(cx, top_y + 1, cz), Vector3i(cx, top_y + 4, cz), &"cream_ashlar", 3)
	st.put_g(cx - 1, top_y + 2, cz, &"gold", 0)
	st.put_g(cx + 1, top_y + 2, cz, &"gold", 0)
	st.put_g(cx, top_y + 2, cz - 1, &"gold", 0)
	st.put_g(cx, top_y + 2, cz + 1, &"gold", 0)


# ===================================================================== 1. Ashlar Limestone Quarry Face

static func _build_ashlar_limestone_quarry_face(st: _CathedralBuildState) -> void:
	# Ground apron: pale limestone quarry dust + wheel ruts + mossy hill shoulder
	st.fill_ground_pad(&"quarry_dust", &"drock")
	for lz in range(0, st.lot.z):
		for lx in range(0, st.lot.x):
			if lz < 18 or lx > 118 or lx < 6:
				st.put_g(lx, -1, lz, &"grass", -1)
			elif lz >= 88 and lx >= 52 and lx <= 96 and (absi(lx - 63) <= 2 or absi(lx - 83) <= 2):
				st.put_g(lx, -1, lz, &"packed_earth", 1)

	# 1. Stepped Cream-White Terraced Limestone Quarry Cliff (4 geologic cut benches rising to y = 74!)
	for lx in range(6, 126):
		var edge_jitter := int(round(sin(float(lx) * 0.11) * 2.4 + cos(float(lx) * 0.23) * 1.4))
		# Tier 4 (Crown Ridge): z = 4..18, y = 0..74
		var z_t4 := clampi(18 + edge_jitter, 14, 22)
		var h_t4 := 70 + int(round(sin(float(lx) * 0.08) * 3.5))
		for lz in range(4, z_t4 + 1):
			for ly in range(0, h_t4 + 1):
				var grp := _quarry_strata_group(lx, ly, lz, h_t4)
				st.put_g(lx, ly, lz, grp, _quarry_strata_shade(lx, ly, lz, ly == h_t4))
			# Grass & moss crown capping top of quarry rim
			st.put_g(lx, h_t4 + 1, lz, &"grass" if posmod(lx + lz, 5) != 0 else &"moss", -1)
			if posmod(lx * 7 + lz * 3, 13) == 0 and lz < z_t4 - 1:
				st.put_g(lx, h_t4 + 2, lz, &"grass", 2)

		# Tier 3 (Upper Cut Bench): z = 18..31, y = 0..52
		var z_t3 := clampi(31 + (edge_jitter / 2), 28, 34)
		var h_t3 := 52 if (lx < 46 or lx > 94) else 50
		for lz in range(z_t4, z_t3 + 1):
			for ly in range(0, h_t3 + 1):
				var grp := _quarry_strata_group(lx, ly, lz, h_t3)
				st.put_g(lx, ly, lz, grp, _quarry_strata_shade(lx, ly, lz, ly == h_t3))

		# Tier 2 (Working Extraction Bench): z = 31..43, y = 0..32
		var z_t2 := clampi(43 + (edge_jitter / 3), 40, 46)
		var h_t2 := 32 if lx < 88 else 35
		for lz in range(z_t3, z_t2 + 1):
			for ly in range(0, h_t2 + 1):
				var grp := _quarry_strata_group(lx, ly, lz, h_t2)
				st.put_g(lx, ly, lz, grp, _quarry_strata_shade(lx, ly, lz, ly == h_t2))

		# Tier 1 (Lower Freshly Stepped Ashlar Shelf on left & right wings): z = 43..52, y = 0..16
		if lx < 48 or lx > 96:
			var h_t1 := 15
			for lz in range(z_t2, 53):
				for ly in range(0, h_t1 + 1):
					st.put_g(lx, ly, lz, &"cream_ashlar" if posmod(ly, 6) != 0 else &"limestone", 0 if ly < h_t1 else 3)

	# 2. Iron-Wedge Splitting Seams ("Plug & Feathers") cut into fresh cream limestone ledges!
	# Upper cliff seam at x = 56..84, y = 33..49, z = 34
	for sx: int in [56, 70, 84]:
		for ly in range(33, 50):
			st.put_g(sx, ly, 33, &"glyph_cut", 0)
			st.put_g(sx, ly, 34, &"glyph_cut", 1)
		for wy: int in [36, 41, 46]:
			st.fill_box_g(Vector3i(sx, wy, 34), Vector3i(sx, wy + 1, 36), &"iron", 0)
			st.put_g(sx, wy, 37, &"steel", 0)
	# Massive Raw Split Monolith right in front of Tier 2 (x = 52..78, y = 0..15, z = 46..58) with active iron wedge row!
	st.fill_box_g(Vector3i(52, 0, 46), Vector3i(78, 15, 58), &"cream_ashlar", 0)
	# Crisp dark split channel straight along x = 65 through the monolith with 5 iron splitting wedges!
	for lz in range(46, 59):
		st.put_g(65, 15, lz, &"glyph_cut", 0)
		st.put_g(65, 14, lz, &"glyph_cut", 1)
	for ly in range(2, 16):
		st.put_g(65, ly, 58, &"glyph_cut", 0)
	for wz: int in [48, 50, 52, 54, 56]:
		st.fill_box_g(Vector3i(65, 15, wz), Vector3i(65, 18, wz), &"iron", 0)
		st.put_g(65, 19, wz, &"steel", 3)
	# Heavy iron quarry sledgehammer leaning on top of monolith
	st.line6_g(Vector3i(56, 16, 53), Vector3i(62, 17, 53), &"oak", 0)
	st.fill_box_g(Vector3i(61, 16, 51), Vector3i(63, 18, 55), &"iron", 1)

	# 3. Dressed Ashlar Blocks Marked with Mason Banker-Mark Glyphs (Front-Left Banker's Yard!)
	# Bottom row of 3 huge squared ashlar blocks (x = 10..46, z = 62..78) + 2 stacked blocks on top!
	_stamp_dressed_ashlar_block(st, 10, 0, 62, 11, 9, 10, 0)
	_stamp_dressed_ashlar_block(st, 23, 0, 62, 11, 9, 10, 1)
	_stamp_dressed_ashlar_block(st, 36, 0, 62, 11, 9, 10, 2)
	_stamp_dressed_ashlar_block(st, 16, 9, 63, 11, 9, 9, 3)
	_stamp_dressed_ashlar_block(st, 29, 9, 63, 11, 9, 9, 0)
	# Front Banker's Dressing Bench (x = 12..42, z = 84..96) with cut keystone & mason's mallet/chisel
	for lx: int in [14, 27, 40]:
		st.fill_box_g(Vector3i(lx, 0, 86), Vector3i(lx + 2, 7, 94), &"doak", 0)
	st.fill_box_g(Vector3i(12, 8, 84), Vector3i(43, 9, 96), &"plank", 0)
	_stamp_dressed_ashlar_block(st, 16, 10, 86, 12, 8, 8, 1)
	# Wooden mason's mallet, iron square & steel chisel laid right beside the block
	st.fill_box_g(Vector3i(31, 10, 88), Vector3i(35, 10, 88), &"oak", 0)
	st.fill_box_g(Vector3i(35, 10, 87), Vector3i(37, 12, 89), &"doak", 0)
	st.fill_box_g(Vector3i(32, 10, 92), Vector3i(39, 10, 92), &"iron", 0)
	st.fill_box_g(Vector3i(39, 10, 87), Vector3i(39, 10, 92), &"iron", 0)
	st.fill_box_g(Vector3i(30, 10, 94), Vector3i(35, 10, 94), &"steel", 0)

	# 4. Towering Wooden Shear-Legs Hoist (A-Frame Quarry Derrick) suspending a dressed keystone!
	# Heavy timber sole-plates grounded at y = 0..2
	st.fill_box_g(Vector3i(50, 0, 58), Vector3i(56, 2, 66), &"doak", 0)
	st.fill_box_g(Vector3i(88, 0, 58), Vector3i(94, 2, 66), &"doak", 0)
	var apex := Vector3i(72, 68, 78)
	# Twin heavy oak shear-leg spars leaning forward over the loading sled!
	for dx in range(-1, 2):
		for dz in range(-1, 1):
			st.line6_g(Vector3i(53 + dx, 2, 62 + dz), Vector3i(apex.x + dx, apex.y, apex.z + dz), &"oak", 0 if dx == 0 else 1)
			st.line6_g(Vector3i(91 + dx, 2, 62 + dz), Vector3i(apex.x + dx, apex.y, apex.z + dz), &"oak", 0 if dx == 0 else 1)
	# Cross-bracing ladder rails between the two A-frame legs
	for by: int in [18, 34, 50]:
		var t := float(by - 2) / float(apex.y - 2)
		var lx_l := int(round(lerpf(53.0, float(apex.x), t)))
		var lx_r := int(round(lerpf(91.0, float(apex.x), t)))
		var lz_b := int(round(lerpf(62.0, float(apex.z), t)))
		st.fill_box_g(Vector3i(lx_l, by, lz_b - 1), Vector3i(lx_r, by + 1, lz_b + 1), &"scaff_pole", 0)
	# Iron-banded shear-legs apex lashings & wooden pulley block
	st.fill_box_g(Vector3i(apex.x - 3, apex.y - 2, apex.z - 2), Vector3i(apex.x + 3, apex.y + 3, apex.z + 2), &"rope", 0)
	st.fill_box_g(Vector3i(apex.x - 2, apex.y - 6, apex.z - 1), Vector3i(apex.x + 2, apex.y - 2, apex.z + 2), &"iron", 0)
	# Back-stay guy-rope anchored solidly into the Tier 2 rock bench (x = 72, y = 32, z = 42)!
	st.line6_g(Vector3i(apex.x, apex.y + 1, apex.z - 1), Vector3i(72, 33, 41), &"rope", 0)
	st.fill_box_g(Vector3i(70, 32, 39), Vector3i(74, 36, 43), &"iron", 1)
	# Windlass capstan drum at base right leg (x = 82..94, z = 54..60) with taut hoist rope up to apex!
	st.fill_box_g(Vector3i(82, 0, 56), Vector3i(84, 10, 58), &"doak", 0)
	st.fill_box_g(Vector3i(92, 0, 56), Vector3i(94, 10, 58), &"doak", 0)
	st.fill_box_g(Vector3i(82, 6, 56), Vector3i(94, 8, 58), &"rope", 1)
	st.line6_g(Vector3i(88, 8, 57), Vector3i(apex.x, apex.y - 4, apex.z), &"rope", 0)

	# Vertical hoist rope from apex down to suspended Dressed Limestone Block in Iron Scissor-Tongs!
	for ly in range(34, apex.y - 4):
		st.put_g(apex.x, ly, apex.z, &"rope", 0)
		st.put_g(apex.x + 1, ly, apex.z, &"rope", 1)
	# Iron scissor-tongs gripping the suspended block (y = 24..34)
	st.fill_box_g(Vector3i(apex.x - 1, 32, apex.z - 1), Vector3i(apex.x + 1, 34, apex.z + 1), &"iron", 0)
	st.line6_g(Vector3i(apex.x, 33, apex.z), Vector3i(apex.x - 6, 26, apex.z), &"iron", 1)
	st.line6_g(Vector3i(apex.x, 33, apex.z), Vector3i(apex.x + 6, 26, apex.z), &"iron", 1)
	st.fill_box_g(Vector3i(apex.x - 6, 22, apex.z - 1), Vector3i(apex.x - 5, 26, apex.z + 1), &"steel", 0)
	st.fill_box_g(Vector3i(apex.x + 5, 22, apex.z - 1), Vector3i(apex.x + 6, 26, apex.z + 1), &"steel", 0)
	# Suspended dressed limestone ashlar block (6-connected via iron tongs -> rope -> shear-legs -> ground!)
	_stamp_dressed_ashlar_block(st, apex.x - 5, 19, apex.z - 4, 11, 8, 9, 2)

	# 5. Heavy Ox-Wain Loading Sled directly beneath the Shear-Legs Hoist (x = 56..89, z = 72..100)!
	# Twin heavy iron-shod oak sled runners grounded at y = 0..3
	for rx: int in [60, 82]:
		st.fill_box_g(Vector3i(rx, 0, 72), Vector3i(rx + 3, 2, 102), &"doak", 0)
		# Curved upturned sled prows at front (z = 102..106)
		st.fill_box_g(Vector3i(rx, 1, 102), Vector3i(rx + 3, 4, 105), &"doak", 1)
		st.fill_box_g(Vector3i(rx, 3, 105), Vector3i(rx + 3, 5, 107), &"iron", 0)
	# Cross bolsters & plank deck (y = 3..5)
	for bz: int in [74, 82, 90, 98]:
		st.fill_box_g(Vector3i(57, 3, bz), Vector3i(88, 4, bz + 2), &"oak", 0)
	st.fill_box_g(Vector3i(58, 5, 73), Vector3i(87, 5, 100), &"plank", 0)
	# Timber corner stakes
	for sx: int in [58, 86]:
		for sz: int in [74, 86, 98]:
			st.fill_box_g(Vector3i(sx, 6, sz), Vector3i(sx + 1, 13, sz + 1), &"oak", 1)
	# Two massive dressed ashlar blocks already loaded & rope-lashed on the ox-wain sled!
	_stamp_dressed_ashlar_block(st, 61, 6, 75, 11, 8, 10, 0)
	_stamp_dressed_ashlar_block(st, 74, 6, 75, 11, 8, 10, 3)
	_stamp_dressed_ashlar_block(st, 67, 6, 87, 12, 7, 10, 1)
	# Hemp lashing ropes across the loaded stone blocks
	for rz: int in [79, 91]:
		st.line6_g(Vector3i(59, 6, rz), Vector3i(61, 14, rz), &"rope", 0)
		st.fill_box_g(Vector3i(61, 14, rz), Vector3i(84, 14, rz), &"rope", 0)
		st.line6_g(Vector3i(84, 14, rz), Vector3i(86, 6, rz), &"rope", 0)
	# Ox-wain wooden draft pole & twin yoke bar extending forward (z = 100..113)
	st.fill_box_g(Vector3i(71, 3, 100), Vector3i(73, 4, 113), &"oak", 0)
	st.fill_box_g(Vector3i(61, 3, 110), Vector3i(83, 5, 112), &"doak", 0)
	st.fill_box_g(Vector3i(64, 0, 111), Vector3i(65, 3, 111), &"iron", 0)
	st.fill_box_g(Vector3i(79, 0, 111), Vector3i(80, 3, 111), &"iron", 0)

	# 6. Quarryman's Chisel Rack & Tool Bench (Right Forecourt: x = 98..120, z = 62..82)
	st.fill_box_g(Vector3i(99, 0, 64), Vector3i(101, 14, 66), &"doak", 0)
	st.fill_box_g(Vector3i(117, 0, 64), Vector3i(119, 14, 66), &"doak", 0)
	st.fill_box_g(Vector3i(99, 0, 74), Vector3i(101, 10, 76), &"doak", 0)
	st.fill_box_g(Vector3i(117, 0, 74), Vector3i(119, 10, 76), &"doak", 0)
	# Back board & angled slatted chisel rack holding forged steel chisels, wedges & hammers!
	st.fill_box_g(Vector3i(99, 10, 65), Vector3i(119, 15, 66), &"plank", 0)
	st.fill_box_g(Vector3i(99, 6, 66), Vector3i(119, 7, 75), &"oak", 0)
	for cx in range(102, 117, 3):
		# Iron-shanked quarry point-chisels & pitched wedges standing in rack slots!
		st.fill_box_g(Vector3i(cx, 8, 68), Vector3i(cx, 14, 68), &"steel", 0)
		st.put_g(cx, 15, 68, &"iron", 0)
		st.fill_box_g(Vector3i(cx + 1, 8, 72), Vector3i(cx + 1, 11, 72), &"iron", 1)
	# Iron-banded wooden quench tub of water beside the chisel rack
	st.fill_box_g(Vector3i(102, 0, 79), Vector3i(108, 6, 85), &"oak", 1)
	st.fill_box_g(Vector3i(103, 5, 80), Vector3i(107, 6, 84), &"water", 0)
	st.fill_box_g(Vector3i(102, 2, 79), Vector3i(108, 2, 85), &"iron", 0)

	# 7. Mason Lodge Standard & Warm Work Braziers
	_stamp_freestanding_standard(st, 114, 96, 38, st.plan["arms_quarry"], 5, 18)
	_stamp_work_brazier(st, 48, 96)
	_stamp_work_brazier(st, 96, 94)

	st.door_world_pos = st.wp(72, 0, 112)
	st.walk_start_world = st.wp(72, 0, 114)
	st.walk_target_world = st.wp(72, 0, 84)
	st.anchors["quarry_cliff"] = st.wp(65, 32, 42)
	st.anchors["hoist_apex"] = st.wp(apex.x, apex.y, apex.z)
	st.anchors["ox_wain"] = st.wp(72, 6, 86)
	st.anchors["chisel_rack"] = st.wp(109, 8, 70)


static func _quarry_strata_group(lx: int, ly: int, lz: int, top_y: int) -> StringName:
	if ly >= top_y - 2:
		return &"cream_ashlar"
	var band := posmod(ly + int(sin(float(lx) * 0.07) * 2.0), 11)
	if band == 0:
		return &"quarry_vein"
	if band <= 4:
		return &"cream_ashlar"
	if band <= 8:
		return &"limestone"
	return &"ashlar"


static func _quarry_strata_shade(lx: int, ly: int, lz: int, is_top: bool) -> int:
	if is_top:
		return 3
	return posmod((lx / 5) + (ly / 4) + (lz / 6), 3)


# ===================================================================== 2. Treadwheel Crane & Putlog Scaffolding

static func _build_treadwheel_crane_and_scaffolding(st: _CathedralBuildState) -> void:
	# Ground apron: cathedral mason's close (quarry dust + ashlar apron flagstones)
	st.fill_ground_pad(&"quarry_dust", &"drock")
	for lz in range(14, 62):
		for lx in range(12, 122):
			st.put_g(lx, -1, lz, &"ashlar", posmod((lx / 6) + (lz / 6), 3))

	# 1. Towering Rising Gothic Limestone Nave Wall (x = 16..118, z = 20..50, rising to y = 72!)
	# Broad stepped chamfered plinth (y = 0..9)
	st.fill_masonry_box(Vector3i(14, 0, 18), Vector3i(120, 4, 52), &"limestone")
	st.fill_masonry_box(Vector3i(16, 5, 20), Vector3i(118, 9, 50), &"cream_ashlar")

	# 4 monumental buttressed bay piers dividing 3 soaring Gothic bays!
	var pier_xs := [18, 50, 84, 116]
	for px: int in pier_xs:
		# Main structural nave pier + forward-projecting stepped buttress pilaster
		st.fill_masonry_box(Vector3i(px - 4, 10, 20), Vector3i(px + 4, 70, 50), &"limestone")
		st.fill_masonry_box(Vector3i(px - 3, 10, 50), Vector3i(px + 3, 44, 55), &"cream_ashlar")
		st.fill_masonry_box(Vector3i(px - 2, 45, 50), Vector3i(px + 2, 66, 53), &"cream_ashlar")
		# Weathered stone drip-mouldings on piers
		st.fill_box_g(Vector3i(px - 4, 44, 49), Vector3i(px + 4, 45, 56), &"cream_ashlar", 3)
		st.fill_box_g(Vector3i(px - 4, 66, 49), Vector3i(px + 4, 67, 54), &"cream_ashlar", 3)

	# 3 Gothic Nave Bays (between piers: 22..46, 54..80, 88..112)
	var bays := [[22, 46], [54, 80], [88, 112]]
	for bi in bays.size():
		var bx0: int = bays[bi][0]
		var bx1: int = bays[bi][1]
		var bmid := (bx0 + bx1) / 2
		# Back choir interior wall (z = 20..26) with recessed lancet glows
		st.fill_masonry_box(Vector3i(bx0, 10, 20), Vector3i(bx1, 68, 26), &"limestone")
		# Front Gothic pointed aisle portal/window arcade (z = 42..50)
		_stamp_gothic_arch_wall_z(st, bx0, bx1, 24, 16, 42, 50, 68, &"limestone")
		# Mullions & recessed leaded stained-glass lancets inside each Gothic bay (z = 44)
		for ly in range(10, 38):
			st.put_g(bmid, ly, 45, &"cream_ashlar", 0)
			st.put_g(bmid, ly, 46, &"cream_ashlar", 1)
			for gx in range(bx0 + 3, bx1 - 2):
				if gx == bmid or absi(gx - bmid) == 6:
					continue
				if ly <= 24 + int((1.0 - absf(float(gx - bmid)) / 13.0) * 12.0):
					var is_lead := (posmod(ly, 6) == 0 or posmod(gx, 4) == 0)
					var gcol: StringName = &"lead" if is_lead else (&"stained_cobalt" if bi == 1 else &"stained_gold")
					st.put_g(gx, ly, 43, gcol, 0)
		# Triforium blind-arcade recesses (y = 46..56, z = 47..50)
		for ax in range(bx0 + 4, bx1 - 3, 6):
			st.fill_box_g(Vector3i(ax, 47, 48), Vector3i(ax + 3, 55, 50), &"limestone_dark", 1)
			st.fill_box_g(Vector3i(ax + 1, 48, 49), Vector3i(ax + 2, 53, 50), &"drock", 0)
		# Upper Clerestory — VISIBLY UNDER CONSTRUCTION with stepped toothed cream ashlar courses!
		var top_step := 72 if bi == 1 else (70 if bi == 0 else 66)
		st.fill_masonry_box(Vector3i(bx0, 58, 26), Vector3i(bx1, top_step, 46), &"cream_ashlar")
		# Open notched keystone gap on center bay top waiting for the hoisted stone!
		if bi == 1:
			for ly in range(67, 73):
				for lz in range(40, 47):
					for lx in range(bmid - 5, bmid + 6):
						st.put_w(st.wp(lx, ly, lz), 0)
		# Optional winter straw-thatch frost cover over masonry crest!
		if bool(st.plan.get("winter_straw_capped", false)):
			st.fill_box_g(Vector3i(bx0, top_step + 1, 26), Vector3i(bx1, top_step + 2, 46), &"straw_cap", -1)

	# Solid nave wall-walk crown decking connecting all piers at y = 68..71
	st.fill_masonry_box(Vector3i(16, 68, 22), Vector3i(118, 70, 40), &"cream_ashlar")

	# 2. Iconic Giant Wooden Double-Spoked Treadwheel Crane crowning the rising Nave Wall (y = 71..116)!
	var cx := 67
	var cz := 34
	# Heavy timber crane gantry floor spanning the top of the nave wall (y = 71..73)
	st.fill_box_g(Vector3i(46, 71, 22), Vector3i(88, 72, 46), &"oak", 0)
	st.fill_box_g(Vector3i(48, 73, 24), Vector3i(86, 73, 44), &"plank", 0)
	# Heavy central vertical Oak King-Post Mast (x = 65..69, z = 32..36, y = 71..104)
	st.fill_box_g(Vector3i(cx - 2, 71, cz - 2), Vector3i(cx + 2, 104, cz + 2), &"doak", 0)
	# 4 heavy diagonal timber knee-braces locking the king-post to the gantry deck
	for sx: int in [-14, 14]:
		for sz: int in [-9, 9]:
			st.line6_g(Vector3i(cx + sx, 73, cz + sz), Vector3i(cx + signi(sx) * 2, 86, cz + signi(sz) * 2), &"oak", 1)
			st.line6_g(Vector3i(cx + sx, 74, cz + sz), Vector3i(cx + signi(sx) * 2, 87, cz + signi(sz) * 2), &"oak", 0)

	# GIANT DOUBLE-SPOKED TREADWHEEL (center = cx, wheel_y = 92, radius = 16 voxels -> spans y = 76..108!)
	# Twin oak circular rims at z_r1 = 29..30 and z_r2 = 38..39 with interior horizontal stepping treads!
	var wy := 92
	var wr := 16
	var zr1 := 29
	var zr2 := 39
	# Central heavy iron-banded horizontal oak windlass axle running front-to-back (z = 26..44)
	st.fill_box_g(Vector3i(cx - 2, wy - 2, 26), Vector3i(cx + 2, wy + 2, 44), &"doak", 0)
	st.fill_box_g(Vector3i(cx - 2, wy - 2, 41), Vector3i(cx + 2, wy + 2, 43), &"rope", 0)
	st.fill_box_g(Vector3i(cx - 3, wy - 2, 32), Vector3i(cx + 3, wy + 2, 36), &"iron", 0)

	# Double circular rims & horizontal interior wooden stepping treads (6-connected solid wheel!)
	for a_deg in range(0, 360, 2):
		var rad := deg_to_rad(float(a_deg))
		var rx_out := int(round(cos(rad) * float(wr)))
		var ry_out := int(round(sin(rad) * float(wr)))
		var rx_in := int(round(cos(rad) * float(wr - 2)))
		var ry_in := int(round(sin(rad) * float(wr - 2)))
		# Twin outer/inner oak rims at zr1 and zr2
		for r_step in range(wr - 2, wr + 1):
			var px := cx + int(round(cos(rad) * float(r_step)))
			var py := wy + int(round(sin(rad) * float(r_step)))
			var rim_g: StringName = &"doak" if r_step == wr else &"oak"
			st.put_g(px, py, zr1, rim_g, 0)
			st.put_g(px, py, zr1 + 1, rim_g, 1)
			st.put_g(px, py, zr2 - 1, rim_g, 1)
			st.put_g(px, py, zr2, rim_g, 0)
		# Horizontal interior wooden stepping treads every 15 degrees spanning zr1..zr2!
		if posmod(a_deg, 15) == 0:
			st.fill_box_g(Vector3i(cx + rx_in, wy + ry_in, zr1 + 1), Vector3i(cx + rx_in, wy + ry_in, zr2 - 1), &"pine_center", 0)
			st.fill_box_g(Vector3i(cx + rx_out, wy + ry_out, zr1), Vector3i(cx + rx_out, wy + ry_out, zr2), &"plank", 0)

	# 8 Twin Double-Spokes radiating crisply from the central axle hub out to BOTH rims!
	for sp_i in range(8):
		var ang := deg_to_rad(float(sp_i) * 45.0)
		var tx := cx + int(round(cos(ang) * float(wr - 1)))
		var ty := wy + int(round(sin(ang) * float(wr - 1)))
		st.line6_g(Vector3i(cx, wy, zr1 + 1), Vector3i(tx, ty, zr1 + 1), &"oak", 0)
		st.line6_g(Vector3i(cx, wy, zr2 - 1), Vector3i(tx, ty, zr2 - 1), &"oak", 0)
		# Cross-ties on cardinal spokes for dramatic double-spoke depth
		if sp_i % 2 == 0:
			st.line6_g(Vector3i(cx, wy, zr1), Vector3i(tx, ty, zr1), &"scaff_pole", 0)
			st.line6_g(Vector3i(cx, wy, zr2), Vector3i(tx, ty, zr2), &"scaff_pole", 0)

	# Projecting Crane Jib Boom extending boldly out forward over the scaffolding (z = 36..86, y = 84..115)!
	var jib_tip := Vector3i(cx, 114, 86)
	for dx in range(-1, 2):
		st.line6_g(Vector3i(cx + dx, 84, 36), Vector3i(jib_tip.x + dx, jib_tip.y, jib_tip.z), &"doak", 0)
		st.line6_g(Vector3i(cx + dx, 86, 36), Vector3i(jib_tip.x + dx, jib_tip.y + 1, jib_tip.z), &"oak", 0)
	# Upper back-stay tie-beam & iron brace from King-Post crown (y = 104) to Jib Boom
	st.line6_g(Vector3i(cx, 104, cz), Vector3i(cx, 114, 85), &"oak", 1)
	st.line6_g(Vector3i(cx - 1, 103, cz), Vector3i(cx - 1, 113, 85), &"iron", 0)
	st.line6_g(Vector3i(cx + 1, 103, cz), Vector3i(cx + 1, 113, 85), &"iron", 0)
	# Iron pulley sheave at Jib Boom tip (y = 110..115, z = 84..88)
	st.fill_box_g(Vector3i(cx - 2, 111, 84), Vector3i(cx + 2, 115, 88), &"iron", 0)
	st.fill_box_g(Vector3i(cx - 1, 112, 85), Vector3i(cx + 1, 114, 87), &"brass", 0)
	# Taut hoist hemp rope from windlass drum (y = 92, z = 43) up to jib pulley & straight down to hoisted Keystone!
	st.line6_g(Vector3i(cx, 94, 43), Vector3i(cx, 113, 86), &"rope", 0)
	for ly in range(42, 112):
		st.put_g(cx, ly, 86, &"rope", 0)
		st.put_g(cx + 1, ly, 86, &"rope", 1)
	# Iron Lewis-Pin & Scissor Tongs gripping a carved Limestone Vault Keystone mid-hoist (y = 30..42, z = 81..91)!
	st.fill_box_g(Vector3i(cx - 1, 40, 85), Vector3i(cx + 1, 42, 87), &"iron", 0)
	st.line6_g(Vector3i(cx, 41, 86), Vector3i(cx - 6, 35, 86), &"iron", 1)
	st.line6_g(Vector3i(cx, 41, 86), Vector3i(cx + 6, 35, 86), &"iron", 1)
	st.fill_box_g(Vector3i(cx - 6, 32, 85), Vector3i(cx - 5, 35, 87), &"steel", 0)
	st.fill_box_g(Vector3i(cx + 5, 32, 85), Vector3i(cx + 6, 35, 87), &"steel", 0)
	_stamp_dressed_ashlar_block(st, cx - 5, 29, 82, 11, 9, 9, 1)
	# Taut stabilizing guide-rope down to timber snubbing post on forecourt (y = 0..29, z = 96)
	st.fill_box_g(Vector3i(cx + 8, 0, 96), Vector3i(cx + 10, 9, 98), &"doak", 0)
	st.line6_g(Vector3i(cx + 5, 33, 86), Vector3i(cx + 9, 7, 97), &"rope", 1)

	# 3. Lashed Timber Putlog Scaffolding Wrapping the Rising Nave Wall (z = 50..69, 4 Working Tiers!)
	var scaff_xs := [16, 34, 52, 82, 100, 118]
	var tier_ys := [17, 34, 51, 67]
	# Vertical oak scaffold standards (y = 0..76 so top guardrails at y = 74 stay 100% grounded!) at outer face z = 67 & inner face z = 56
	for sx: int in scaff_xs:
		st.fill_box_g(Vector3i(sx, 0, 67), Vector3i(sx + 1, 76, 68), &"scaff_pole", 0)
		st.fill_box_g(Vector3i(sx, 0, 56), Vector3i(sx + 1, 74, 57), &"scaff_pole", 1)
	# Horizontal ledgers, putlogs socketed into the Gothic limestone wall (z = 48..69), hemp rope lashings & plank decks!
	for ty: int in tier_ys:
		# Continuous ledgers across left wing (16..53) and right wing (82..119), plus bridge ledger at ty <= 51
		var spans := [[16, 53], [82, 119]] if ty > 51 else [[16, 119]]
		for sp: Array in spans:
			var x0: int = sp[0]
			var x1: int = sp[1]
			st.fill_box_g(Vector3i(x0, ty, 67), Vector3i(x1, ty + 1, 68), &"oak", 0)
			st.fill_box_g(Vector3i(x0, ty, 56), Vector3i(x1, ty + 1, 57), &"oak", 0)
			# Guardrail 7 voxels above each working platform
			st.fill_box_g(Vector3i(x0, ty + 7, 67), Vector3i(x1, ty + 7, 68), &"scaff_pole", 0)
			# Woven wattle/timber working deck boards
			st.fill_box_g(Vector3i(x0, ty + 1, 57), Vector3i(x1, ty + 1, 67), &"plank", -1)
		# Putlog cross-beams socketed directly into the limestone wall every pole + hemp rope lashings!
		for sx: int in scaff_xs:
			st.fill_box_g(Vector3i(sx, ty, 48), Vector3i(sx + 1, ty + 1, 69), &"doak", 0)
			st.fill_box_g(Vector3i(sx - 1, ty, 66), Vector3i(sx + 2, ty + 1, 69), &"rope", 0)
	# Diagonal timber wind-braces across left & right scaffold bays!
	for bi_pair: Array in [[16, 34], [34, 52], [82, 100], [100, 118]]:
		var bx0: int = bi_pair[0]
		var bx1: int = bi_pair[1]
		st.line6_g(Vector3i(bx0, 1, 68), Vector3i(bx1, 34, 68), &"scaff_pole", 1)
		st.line6_g(Vector3i(bx1, 34, 68), Vector3i(bx0, 67, 68), &"scaff_pole", 1)
	# Inclined timber rung-ladders linking ground -> tier 1 -> tier 2 -> tier 3 on left & right wings
	for lad_x: int in [24, 108]:
		st.line6_g(Vector3i(lad_x, 0, 74), Vector3i(lad_x, 35, 67), &"oak", 0)
		st.line6_g(Vector3i(lad_x + 4, 0, 74), Vector3i(lad_x + 4, 35, 67), &"oak", 0)
		for step_y in range(3, 34, 4):
			var lz := int(round(lerpf(74.0, 67.0, float(step_y) / 35.0)))
			st.fill_box_g(Vector3i(lad_x, step_y, lz), Vector3i(lad_x + 4, step_y, lz), &"scaff_pole", 0)
	# Cut ashlar stones & lime mortar buckets staged right on the upper scaffold platforms!
	_stamp_dressed_ashlar_block(st, 20, 53, 59, 9, 6, 7, 0)
	_stamp_dressed_ashlar_block(st, 92, 53, 59, 9, 6, 7, 2)
	_stamp_dressed_ashlar_block(st, 38, 69, 59, 8, 6, 7, 3)

	# 4. Forecourt Lime-Mortar Slaking Trough, Stacked Ashlar Supply & Lodge Banner!
	st.fill_box_g(Vector3i(14, 0, 82), Vector3i(38, 5, 98), &"oak", 0)
	st.fill_box_g(Vector3i(16, 4, 84), Vector3i(36, 5, 96), &"plaster_white", 0)
	# Wooden mortar-slaking hoe resting across the lime trough
	st.line6_g(Vector3i(20, 6, 90), Vector3i(36, 9, 86), &"scaff_pole", 0)
	st.fill_box_g(Vector3i(19, 5, 88), Vector3i(21, 7, 92), &"iron", 0)
	# Stacked dressed voussoirs waiting for the crane on right forecourt
	_stamp_dressed_ashlar_block(st, 92, 0, 84, 11, 8, 9, 0)
	_stamp_dressed_ashlar_block(st, 105, 0, 84, 11, 8, 9, 1)
	_stamp_dressed_ashlar_block(st, 98, 8, 85, 11, 8, 8, 2)
	# Mason Lodge Heraldic Standard + warm work braziers
	_stamp_freestanding_standard(st, 118, 102, 40, st.plan["arms"], 5, 18)
	_stamp_work_brazier(st, 48, 98)
	_stamp_work_brazier(st, 88, 100)

	st.door_world_pos = st.wp(67, 0, 112)
	st.walk_start_world = st.wp(67, 0, 115)
	st.walk_target_world = st.wp(67, 0, 88)
	st.anchors["treadwheel_hub"] = st.wp(cx, wy, cz)
	st.anchors["hoisted_keystone"] = st.wp(cx, 33, 86)
	st.anchors["mortar_trough"] = st.wp(26, 5, 90)


# ===================================================================== 3. Flying Buttress & Vault Centering

static func _build_flying_buttress_vault_centering(st: _CathedralBuildState) -> void:
	# Ground pad: cathedral close grass outside, dressed limestone & slate checker choir pavement inside!
	st.fill_ground_pad(&"grass", &"drock")
	for lz in range(10, 108):
		for lx in range(6, 132):
			if lx >= 34 and lx <= 104 and lz >= 14 and lz <= 92:
				var chk := ((lx / 6) + (lz / 6)) % 2 == 0
				st.put_g(lx, -1, lz, &"cream_ashlar" if chk else &"slate", 0)
			elif lz >= 88 and lx >= 52 and lx <= 86:
				st.put_g(lx, -1, lz, &"cobble", -1)
			else:
				st.put_g(lx, -1, lz, &"quarry_dust" if (lx >= 10 and lx <= 128 and lz >= 16 and lz <= 96) else &"grass", -1)

	# 1. Cutaway High Gothic Choir Walls & Clustered Piers (x_left = 34..42, x_right = 96..104, z = 14..82)
	var x_l := 38
	var x_r := 100
	var cx := 69
	# Continuous lower choir plinth & aisle walls
	st.fill_masonry_box(Vector3i(34, 0, 14), Vector3i(42, 74, 82), &"limestone")
	st.fill_masonry_box(Vector3i(96, 0, 14), Vector3i(104, 74, 82), &"limestone")
	# Carve tall recessed Gothic clerestory arcade bays in both side walls so interior light & depth sing!
	for bay_z0: int in [26, 54]:
		var bz1 := bay_z0 + 18
		for lz in range(bay_z0, bz1 + 1):
			var u := absf(float(lz) - float(bay_z0 + bz1) * 0.5) / 9.0
			var arch_y := 34 + int(round((1.0 - pow(u, 1.55)) * 12.0))
			for ly in range(12, arch_y):
				# Hollow outer window reveal on left & right walls, leaving recessed stained lancet!
				for lx in range(36, 41):
					st.put_w(st.wp(lx, ly, lz), 0)
				for lx in range(98, 103):
					st.put_w(st.wp(lx, ly, lz), 0)
				var is_mull := (lz == bay_z0 + 9 or posmod(ly, 6) == 0)
				var col_l: StringName = &"lead" if is_mull else (&"stained_cobalt" if posmod(ly + lz, 3) != 0 else &"stained_ruby")
				st.put_g(37, ly, lz, col_l, 0)
				st.put_g(101, ly, lz, col_l, 0)
	# Clustered interior engaged Gothic vaulting shafts at z = 20, 48, 76
	for pz: int in [20, 48, 76]:
		st.fill_box_g(Vector3i(42, 0, pz - 2), Vector3i(44, 52, pz + 2), &"cream_ashlar", 0)
		st.fill_box_g(Vector3i(94, 0, pz - 2), Vector3i(96, 52, pz + 2), &"cream_ashlar", 0)
		# Carved foliage capital corbels at springing height y = 50..53
		st.fill_box_g(Vector3i(42, 50, pz - 3), Vector3i(46, 53, pz + 3), &"cream_ashlar", 3)
		st.fill_box_g(Vector3i(92, 50, pz - 3), Vector3i(96, 53, pz + 3), &"cream_ashlar", 3)

	# 2. Back Choir Wall with Glowing Ruby/Cobalt Rose-Window Tracery Frame (z = 14..22, y = 0..92)!
	st.fill_masonry_box(Vector3i(34, 0, 14), Vector3i(104, 92, 21), &"limestone")
	# Gable crown above the back choir wall (y = 92..106)
	for ly in range(92, 107):
		var inset := (ly - 92) * 2
		if 34 + inset <= 104 - inset:
			st.fill_masonry_box(Vector3i(34 + inset, ly, 14), Vector3i(104 - inset, ly, 21), &"cream_ashlar")
	# Three glowing lower stained-glass choir lancets beneath the Rose Window (y = 14..34)
	for lx_c: int in [53, 69, 85]:
		for lx in range(lx_c - 4, lx_c + 5):
			var u := absf(float(lx - lx_c)) / 4.5
			var top_ly := 28 + int(round((1.0 - pow(u, 1.5)) * 7.0))
			for ly in range(14, top_ly + 1):
				for lz in range(17, 22):
					st.put_w(st.wp(lx, ly, lz), 0)
				var is_frame := (lx == lx_c - 4 or lx == lx_c + 4 or ly == top_ly or ly == 14)
				if is_frame:
					st.put_g(lx, ly, 17, &"cream_ashlar", 1)
					st.put_g(lx, ly, 18, &"cream_ashlar", 1)
					st.put_g(lx, ly, 19, &"cream_ashlar", 1)
					st.put_g(lx, ly, 20, &"cream_ashlar", 0)
				else:
					var is_lead := (lx == lx_c or posmod(ly, 5) == 0)
					var gcol: StringName = &"lead" if is_lead else (&"stained_ruby" if lx_c == 69 else &"stained_cobalt")
					st.put_g(lx, ly, 17, gcol, 0)
	# GRAND GLOWING RUBY & COBALT ROSE WINDOW TRACERY FRAME (center = (69, 58), radius = 19!)
	var ry_c := 58
	var r_out := 19
	for dy in range(-r_out - 2, r_out + 3):
		for dx in range(-r_out - 2, r_out + 3):
			var dist := sqrt(float(dx * dx + dy * dy))
			var lx := cx + dx
			var ly := ry_c + dy
			if dist <= float(r_out) + 1.6 and dist >= float(r_out) - 1.2:
				# Deeply moulded cream limestone rose-window surround ring
				st.fill_box_g(Vector3i(lx, ly, 15), Vector3i(lx, ly, 22), &"cream_ashlar", 3 if dy > 0 else 1)
			elif dist < float(r_out) - 1.2:
				# Carve back wall recess (z = 17..21) leaving solid backing at z = 16 so stained glass glows cleanly & is 100% grounded!
				for lz in range(17, 22):
					st.put_w(st.wp(lx, ly, lz), 0)
				var ang := atan2(float(dy), float(dx))
				var spoke_phase := fmod(absf(ang * 12.0 / PI), 2.0)
				var is_oculus_ring := absf(dist - 5.2) < 1.05
				var is_mid_ring := absf(dist - 12.2) < 1.05
				var is_spoke := (spoke_phase < 0.22 or spoke_phase > 1.78) and dist >= 4.5
				if is_oculus_ring or is_mid_ring or is_spoke:
					# Carved stone bar-tracery colonnettes & rings proud of the glass!
					st.put_g(lx, ly, 17, &"cream_ashlar", 1)
					st.put_g(lx, ly, 18, &"cream_ashlar", 0)
					st.put_g(lx, ly, 19, &"cream_ashlar", 1)
					st.put_g(lx, ly, 20, &"cream_ashlar", 3)
				else:
					# Jewel-toned Crown Stained Glass (Ruby heart, Gold inner petals, Cobalt & Emerald outer petals!)
					var gcol: StringName = &"stained_gold"
					if dist < 4.5:
						gcol = &"stained_gold" if dist < 2.2 else &"stained_ruby"
					elif dist < 11.5:
						var sec := int(floor((ang + PI) * 6.0 / PI))
						gcol = &"stained_ruby" if (sec % 2 == 0) else &"stained_cobalt"
					else:
						var sec2 := int(floor((ang + PI) * 6.0 / PI))
						gcol = &"stained_cobalt" if (sec2 % 3 == 0) else (&"stained_ruby" if (sec2 % 3 == 1) else &"stained_emerald")
					st.put_g(lx, ly, 17, gcol, 0)
	st.add_light(Vector3(st.wp(cx, ry_c, 28)), &"STAINED", 2.0, 22.0)

	# 3. Curved Wooden Arched Vault Centering Rib Scaffolds & Half-Completed Stone Ribbed Vault!
	# Heavy timber tie-beams at springing level (y = 50..52) spanning the choir bay (x = 42..96) at z = 48 & z = 76
	for cz_b: int in [48, 76]:
		st.fill_box_g(Vector3i(42, 50, cz_b - 1), Vector3i(96, 52, cz_b + 1), &"oak", 0)
		# Central timber king-post rising from tie-beam up to the pointed Gothic vault apex (y = 87)!
		st.fill_box_g(Vector3i(cx - 1, 52, cz_b - 1), Vector3i(cx + 1, 87, cz_b + 1), &"doak", 0)
		# Symmetrical curved wooden arched centering rib (pointed Gothic arch profile from x = 43..95, y = 52..88)!
		var prev_pt := Vector3i(43, 52, cz_b)
		for lx in range(43, 96):
			var u := absf(float(lx - cx)) / 26.0
			var ay := 52 + int(round((1.0 - pow(u, 1.42)) * 35.0))
			var pt := Vector3i(lx, ay, cz_b)
			st.line6_g(prev_pt, pt, &"pine_center", 0)
			st.line6_g(prev_pt + Vector3i(0, -1, 0), pt + Vector3i(0, -1, 0), &"plank", 0)
			st.line6_g(prev_pt + Vector3i(0, 0, -1), pt + Vector3i(0, 0, -1), &"pine_center", 1)
			st.line6_g(prev_pt + Vector3i(0, 0, 1), pt + Vector3i(0, 0, 1), &"pine_center", 1)
			prev_pt = pt
		# Fanning diagonal timber centering struts from tie-beam center & quarter-points up into the wooden arch!
		for strut_x: int in [49, 55, 62, 76, 83, 89]:
			var u2 := absf(float(strut_x - cx)) / 26.0
			var ay2 := 52 + int(round((1.0 - pow(u2, 1.42)) * 35.0))
			st.line6_g(Vector3i(cx, 53, cz_b), Vector3i(strut_x, ay2 - 1, cz_b), &"scaff_pole", 0)
			if absi(strut_x - cx) >= 12:
				st.line6_g(Vector3i(strut_x, 52, cz_b), Vector3i(strut_x, ay2 - 1, cz_b), &"oak", 1)

	# Horizontal wooden lagging slats & diagonal stone vaulting ribs connecting rear bay (z = 21..48)!
	for lx in range(43, 96, 3):
		var u := absf(float(lx - cx)) / 26.0
		var ay := 52 + int(round((1.0 - pow(u, 1.42)) * 35.0))
		# Timber laggings running z = 48..76 (open front bay showing wooden centering!)
		if posmod(lx, 6) == 0:
			st.fill_box_g(Vector3i(lx, ay, 48), Vector3i(lx + 1, ay, 76), &"plank", 0)
		# Finished cream limestone ribbed vaulting & stone web laid atop the rear bay (z = 21..48)!
		st.fill_box_g(Vector3i(lx, ay + 1, 21), Vector3i(mini(95, lx + 2), ay + 3, 49), &"cream_ashlar", 0)
	# Diagonal Gothic cross-vault stone ribs meeting at the sculpted golden Keystone Boss (x = 69, y = 88, z = 35)!
	st.line6_g(Vector3i(43, 53, 22), Vector3i(cx, 88, 35), &"cream_ashlar", 3)
	st.line6_g(Vector3i(95, 53, 22), Vector3i(cx, 88, 35), &"cream_ashlar", 3)
	st.line6_g(Vector3i(43, 53, 48), Vector3i(cx, 88, 35), &"cream_ashlar", 3)
	st.line6_g(Vector3i(95, 53, 48), Vector3i(cx, 88, 35), &"cream_ashlar", 3)
	st.fill_box_g(Vector3i(cx - 2, 86, 33), Vector3i(cx + 2, 89, 37), &"gold", 0)
	# Stone transverse arch voussoirs already laid HALFWAY up the front centering rib (z = 76) to show live masonry!
	for lx in range(43, 59):
		var u := absf(float(lx - cx)) / 26.0
		var ay := 52 + int(round((1.0 - pow(u, 1.42)) * 35.0))
		st.fill_box_g(Vector3i(lx, ay + 1, 75), Vector3i(lx, ay + 4, 77), &"cream_ashlar", posmod(lx, 3))
	for lx in range(80, 96):
		var u := absf(float(lx - cx)) / 26.0
		var ay := 52 + int(round((1.0 - pow(u, 1.42)) * 35.0))
		st.fill_box_g(Vector3i(lx, ay + 1, 75), Vector3i(lx, ay + 4, 77), &"cream_ashlar", posmod(lx, 3))

	# 4. SOARING EXTERIOR LIMESTONE FLYING BUTTRESSES & HEAVY CARVED PINNACLES (Left & Right Flanks!)
	for bz: int in [22, 48, 76]:
		# Left Outer Buttress Pier (x = 6..18) + Double-Tier Curved Stone Flyers arcing inward to x = 35!
		st.fill_masonry_box(Vector3i(6, 0, bz - 5), Vector3i(18, 42, bz + 5), &"limestone")
		st.fill_masonry_box(Vector3i(8, 43, bz - 4), Vector3i(17, 74, bz + 4), &"cream_ashlar")
		st.fill_box_g(Vector3i(6, 42, bz - 5), Vector3i(18, 43, bz + 5), &"cream_ashlar", 3)
		_stamp_gothic_pinnacle(st, 12, bz, 75, 22)

		# Right Outer Buttress Pier (x = 120..132) + Double-Tier Curved Stone Flyers arcing inward to x = 103!
		st.fill_masonry_box(Vector3i(120, 0, bz - 5), Vector3i(132, 42, bz + 5), &"limestone")
		st.fill_masonry_box(Vector3i(121, 43, bz - 4), Vector3i(130, 74, bz + 4), &"cream_ashlar")
		st.fill_box_g(Vector3i(120, 42, bz - 5), Vector3i(132, 43, bz + 5), &"cream_ashlar", 3)
		_stamp_gothic_pinnacle(st, 126, bz, 75, 22)

		# Double-Tier Soaring Curved Stone Flyers on BOTH flanks!
		for tier_pair: Array in [[32, 52], [54, 72]]:
			var y_outer: int = tier_pair[0]
			var y_inner: int = tier_pair[1]
			# Left flyer (x = 17..35)
			var prev_l := Vector3i(17, y_outer, bz)
			for lx in range(17, 36):
				var t := float(lx - 17) / 18.0
				var arc_y := int(round(lerpf(float(y_outer), float(y_inner), pow(t, 0.72))))
				var p_l := Vector3i(lx, arc_y, bz)
				for dz in range(-2, 3):
					for dy in range(0, 5):
						st.line6_g(prev_l + Vector3i(0, dy, dz), p_l + Vector3i(0, dy, dz), &"cream_ashlar" if dy >= 3 else &"limestone", 0 if dy == 4 else 1)
				prev_l = p_l
			# Right flyer (x = 121 down to 103)
			var prev_r := Vector3i(121, y_outer, bz)
			for step_i in range(0, 19):
				var lx := 121 - step_i
				var t := float(step_i) / 18.0
				var arc_y := int(round(lerpf(float(y_outer), float(y_inner), pow(t, 0.72))))
				var p_r := Vector3i(lx, arc_y, bz)
				for dz in range(-2, 3):
					for dy in range(0, 5):
						st.line6_g(prev_r + Vector3i(0, dy, dz), p_r + Vector3i(0, dy, dz), &"cream_ashlar" if dy >= 3 else &"limestone", 0 if dy == 4 else 1)
				prev_r = p_r

		# Slender gothic spandrel colonnettes between lower & upper flyers (6-connected decorative arcade!)
		for col_x: int in [23, 29, 109, 115]:
			st.fill_box_g(Vector3i(col_x, 42, bz - 1), Vector3i(col_x + 1, 66, bz + 1), &"cream_ashlar", 1)

	# 5. Choir High Altar Pedestal, Mason's Plumb-Line Tripod & Heraldic Bishopric Standards!
	st.fill_box_g(Vector3i(57, 0, 24), Vector3i(81, 2, 38), &"cream_ashlar", 0)
	st.fill_box_g(Vector3i(61, 3, 26), Vector3i(77, 10, 34), &"limestone", 0)
	st.fill_box_g(Vector3i(60, 11, 25), Vector3i(78, 12, 35), &"linen_cloth", 0)
	st.fill_box_g(Vector3i(68, 13, 28), Vector3i(70, 19, 30), &"gold", 0)
	st.fill_box_g(Vector3i(66, 16, 29), Vector3i(72, 17, 29), &"gold", 0)
	# Twin Bishopric & Mason Lodge Standards framing the cutaway entrance
	_stamp_freestanding_standard(st, 28, 98, 36, st.plan["arms_bishop"], 5, 18)
	_stamp_freestanding_standard(st, 110, 98, 36, st.plan["arms"], 5, 18)
	_stamp_work_brazier(st, 52, 86)
	_stamp_work_brazier(st, 86, 86)

	st.door_world_pos = st.wp(cx, 0, 112)
	st.walk_start_world = st.wp(cx, 0, 116)
	st.walk_target_world = st.wp(cx, 0, 56)
	st.anchors["rose_window"] = st.wp(cx, ry_c, 20)
	st.anchors["vault_centering"] = st.wp(cx, 72, 62)
	st.anchors["left_pinnacle"] = st.wp(12, 92, 48)
	st.anchors["right_pinnacle"] = st.wp(126, 92, 48)


# ===================================================================== 4. Master Mason's Tracing Floor

static func _build_master_masons_tracing_floor(st: _CathedralBuildState) -> void:
	# Ground pad: cobbled mason-lodge courtyard
	st.fill_ground_pad(&"cobble", &"drock")
	for lz in range(12, 96):
		for lx in range(10, 118):
			st.put_g(lx, -1, lz, &"limestone", 1)

	# 1. Timber Mason-Lodge Drafting Shed (Cutaway front & right roof so Tracing Floor shines clearly!)
	# Stone plinth perimeter (back wall z = 14..18, left wall x = 10..15, right rear stub x = 112..117, z = 14..52)
	st.fill_masonry_box(Vector3i(10, 0, 14), Vector3i(117, 7, 18), &"limestone")
	st.fill_masonry_box(Vector3i(10, 0, 14), Vector3i(15, 7, 92), &"limestone")
	st.fill_masonry_box(Vector3i(112, 0, 14), Vector3i(117, 7, 48), &"limestone")

	# Half-timbered oak posts, sill beams, wall plates & lime-plaster infill on back wall & left wall (y = 8..44)
	st.fill_box_g(Vector3i(10, 8, 14), Vector3i(117, 44, 17), &"plaster_white", 1)
	st.fill_box_g(Vector3i(11, 8, 18), Vector3i(14, 44, 90), &"plaster_white", 1)
	st.fill_box_g(Vector3i(113, 8, 18), Vector3i(116, 44, 46), &"plaster_white", 1)

	# Proud oak timber frame posts & horizontal rails (STYLE_RULES D1!)
	for px: int in [11, 32, 54, 74, 96, 115]:
		st.fill_box_g(Vector3i(px - 1, 0, 13), Vector3i(px + 1, 46, 19), &"oak", 0)
	for pz: int in [16, 40, 64, 90]:
		st.fill_box_g(Vector3i(10, 0, pz - 1), Vector3i(16, 46, pz + 1), &"oak", 0)
	# Front right corner open post supporting cutaway roof eaves
	st.fill_box_g(Vector3i(113, 0, 46), Vector3i(116, 46, 49), &"oak", 0)
	st.fill_box_g(Vector3i(113, 0, 89), Vector3i(116, 46, 92), &"oak", 0)
	# Horizontal sill, mid-rail & wall-plate beams
	for hy: int in [8, 25, 44]:
		st.fill_box_g(Vector3i(10, hy, 13), Vector3i(117, hy + 1, 19), &"doak", 0)
		st.fill_box_g(Vector3i(10, hy, 14), Vector3i(16, hy + 1, 92), &"doak", 0)
	# Overhead tie-beam across front open bay (y = 44..46, z = 89..91) & right wall plate
	st.fill_box_g(Vector3i(113, 44, 14), Vector3i(116, 46, 92), &"doak", 0)
	st.fill_box_g(Vector3i(12, 44, 46), Vector3i(116, 46, 49), &"oak", 0)
	# Diagonal oak corner knee-braces
	for px: int in [32, 96]:
		st.line6_g(Vector3i(px, 36, 18), Vector3i(px + 8, 44, 18), &"oak", 1)
		st.line6_g(Vector3i(px, 36, 18), Vector3i(px - 8, 44, 18), &"oak", 1)
	for pz: int in [40, 64]:
		st.line6_g(Vector3i(15, 36, pz), Vector3i(15, 44, pz + 8), &"oak", 1)

	# Glowing Leaded-Glass Drafting Windows on Left Wall (z = 22..36 & z = 46..60, y = 13..34)
	for wz0: int in [22, 46, 70]:
		for lz in range(wz0, wz0 + 13):
			for ly in range(13, 35):
				var is_mull := (lz == wz0 or lz == wz0 + 12 or lz == wz0 + 6 or ly == 13 or ly == 34 or ly == 24)
				if is_mull:
					st.fill_box_g(Vector3i(11, ly, lz), Vector3i(15, ly, lz), &"doak", 0)
				else:
					for lx in range(11, 16):
						st.put_w(st.wp(lx, ly, lz), 0)
					var lead_dia := (posmod(ly + lz, 4) == 0 or posmod(ly - lz, 4) == 0)
					st.put_g(12, ly, lz, &"lead" if lead_dia else &"lamp", 0)
		st.add_light(Vector3(st.wp(24, 26, wz0 + 6)), &"LAMP", 1.5, 16.0)

	# Pitched Slate-Shingled Shed Roof covering Rear Half (z = 11..50, rising from y = 46 to apex y = 74)
	# with exposed king-post oak roof trusses!
	for truss_x: int in [12, 38, 64, 90, 114]:
		st.fill_box_g(Vector3i(truss_x, 46, 14), Vector3i(truss_x + 1, 48, 49), &"oak", 0)
		st.fill_box_g(Vector3i(truss_x, 48, 30), Vector3i(truss_x + 1, 72, 32), &"doak", 0)
		st.line6_g(Vector3i(truss_x, 47, 13), Vector3i(truss_x, 73, 31), &"oak", 0)
		st.line6_g(Vector3i(truss_x, 47, 49), Vector3i(truss_x, 73, 31), &"oak", 0)
	for lx in range(8, 120):
		for d_step in range(0, 20):
			var ly := 47 + (d_step * 26) / 19
			var sh := posmod(lx / 4 + d_step, 3)
			st.put_g(lx, ly, 12 + d_step, &"slate", sh)
			st.put_g(lx, ly + 1, 12 + d_step, &"slate", sh)
			st.put_g(lx, ly, 50 - d_step, &"slate", sh)
			st.put_g(lx, ly + 1, 50 - d_step, &"slate", sh)
		st.fill_box_g(Vector3i(lx, 73, 30), Vector3i(lx, 75, 32), &"slate", 3)

	# 2. WIDE WHITE PLASTER-OF-PARIS TRACING FLOOR incised with Crisp Gothic Blueprints! (x = 22..90, z = 26..86)
	# Dark oak curb border framing the drafting slab
	st.fill_box_g(Vector3i(20, 0, 24), Vector3i(92, 2, 88), &"doak", 0)
	# Luminous smooth white gypsum plaster-of-Paris slab (y = 0..2, top surface at y = 2!)
	st.fill_box_g(Vector3i(22, 0, 26), Vector3i(90, 2, 86), &"plaster_white", 0)
	# Subtle square proportion grid incised faintly across plaster floor
	for gx in range(28, 86, 14):
		for lz in range(28, 84):
			if posmod(lz, 3) == 0:
				st.put_g(gx, 2, lz, &"plaster_white", 2)
	for gz in range(32, 82, 14):
		for lx in range(24, 88):
			if posmod(lx, 3) == 0:
				st.put_g(lx, 2, gz, &"plaster_white", 2)

	# Incised Blueprint A: Full-Scale Pointed Gothic Cathedral Arch & Flying Buttress Profile (left/center)!
	var arch_cx := 44
	var arch_z0 := 78
	for dz in range(0, 44):
		var lz := arch_z0 - dz
		var t := float(dz) / 43.0
		var half_w := int(round(17.0 * pow(maxf(0.0, 1.0 - t), 0.68)))
		st.put_g(arch_cx - half_w, 2, lz, &"incised_line", 0)
		st.put_g(arch_cx + half_w, 2, lz, &"incised_line", 0)
		# Inner concentric lancet archivolt line in warm ochre chalk!
		var half_in := maxi(0, half_w - 4)
		if dz < 36:
			st.put_g(arch_cx - half_in, 2, lz, &"ochre_chalk", 0)
			st.put_g(arch_cx + half_in, 2, lz, &"ochre_chalk", 0)
	# Baseline chord & vertical centerline of the pointed arch blueprint
	st.fill_box_g(Vector3i(arch_cx - 18, 2, arch_z0), Vector3i(arch_cx + 18, 2, arch_z0), &"incised_line", 0)
	st.fill_box_g(Vector3i(arch_cx, 2, 34), Vector3i(arch_cx, 2, arch_z0), &"ochre_chalk", 1)

	# Incised Blueprint B: Full-Scale Geometric Gothic Rose-Window Compass Blueprint (right half: center = (72, 56))!
	var rcx := 72
	var rcz := 56
	for a_deg in range(0, 360, 2):
		var rad := deg_to_rad(float(a_deg))
		for rr: float in [14.0, 9.5, 4.5]:
			var bx := rcx + int(round(cos(rad) * rr))
			var bz := rcz + int(round(sin(rad) * rr))
			st.put_g(bx, 2, bz, &"incised_line" if rr != 9.5 else &"ochre_chalk", 0)
	# 8 radial geometric compass division lines inside the Rose-Window blueprint
	for sp_i in range(8):
		var ang := deg_to_rad(float(sp_i) * 45.0)
		var ex := rcx + int(round(cos(ang) * 14.0))
		var ez := rcz + int(round(sin(ang) * 14.0))
		st.line6_g(Vector3i(rcx, 2, rcz), Vector3i(ex, 2, ez), &"incised_line", 1)

	# 3. GIANT MASTER MASON'S WOODEN DIVIDERS, TRY-SQUARE & STANDING PLUMB-BOB LEVEL!
	# Giant Wooden Dividers (Compasses) resting across the Rose-Window Blueprint (hinge at (62, 3, 44))!
	var hing := Vector3i(62, 4, 44)
	st.fill_box_g(Vector3i(hing.x - 1, 3, hing.z - 1), Vector3i(hing.x + 1, 5, hing.z + 1), &"brass", 0)
	st.line6_g(Vector3i(hing.x, 4, hing.z), Vector3i(76, 3, 64), &"oak", 0)
	st.line6_g(Vector3i(hing.x + 1, 4, hing.z), Vector3i(77, 3, 64), &"oak", 1)
	st.line6_g(Vector3i(hing.x, 4, hing.z), Vector3i(82, 3, 48), &"oak", 0)
	st.line6_g(Vector3i(hing.x, 4, hing.z + 1), Vector3i(82, 3, 49), &"oak", 1)
	# Iron caliper tips & curved brass measuring quadrant arc between divider legs
	st.put_g(77, 3, 65, &"steel", 0)
	st.put_g(83, 3, 48, &"steel", 0)
	st.line6_g(Vector3i(69, 4, 54), Vector3i(74, 4, 47), &"brass", 1)

	# Large Carved Oak & Brass Mason's Try-Square laid near the front edge of the Tracing Floor (x = 28..44, z = 68..82)
	st.fill_box_g(Vector3i(26, 3, 81), Vector3i(46, 3, 83), &"oak", 0)
	st.fill_box_g(Vector3i(26, 3, 66), Vector3i(28, 3, 83), &"oak", 0)
	st.fill_box_g(Vector3i(26, 3, 81), Vector3i(29, 4, 83), &"brass", 0)

	# Standing Wooden A-Frame Mason's Plumb-Level (with taut hemp plumb-line & hanging brass Plumb-Bob!)
	# Grounded upright along rear-left edge of Tracing Floor (x = 26..40, z = 30, y = 3..19)
	st.line6_g(Vector3i(26, 3, 30), Vector3i(33, 19, 30), &"oak", 0)
	st.line6_g(Vector3i(40, 3, 30), Vector3i(33, 19, 30), &"oak", 0)
	st.fill_box_g(Vector3i(28, 10, 30), Vector3i(38, 11, 30), &"plank", 0)
	st.fill_box_g(Vector3i(33, 6, 30), Vector3i(33, 18, 30), &"rope", 0)
	st.fill_box_g(Vector3i(32, 5, 29), Vector3i(34, 7, 31), &"brass", 0)
	st.put_g(33, 4, 30, &"gold", 0)

	# Wooden Voussoir Mould Template Rack standing against Left Wall (x = 16..20, z = 36..62)
	st.fill_box_g(Vector3i(16, 0, 38), Vector3i(18, 22, 40), &"doak", 0)
	st.fill_box_g(Vector3i(16, 0, 60), Vector3i(18, 22, 62), &"doak", 0)
	st.fill_box_g(Vector3i(16, 12, 38), Vector3i(18, 14, 62), &"oak", 0)
	# Cut curved wooden arch-voussoir profile templates leaning neatly on rack!
	for tz: int in [42, 49, 56]:
		st.fill_box_g(Vector3i(17, 1, tz), Vector3i(19, 17, tz + 3), &"pine_center", 0)
		st.put_g(19, 8, tz + 1, &"incised_line", 0)

	# 4. CARVED STONE GARGOYLE STUDY ON SCULPTOR'S BANKER PEDESTAL (Right Foreground: x = 96..114, z = 56..78)!
	# Heavy oak & ashlar sculptor's banker plinth (y = 0..11)
	st.fill_box_g(Vector3i(96, 0, 58), Vector3i(114, 10, 76), &"limestone", 1)
	st.fill_box_g(Vector3i(95, 10, 57), Vector3i(115, 11, 77), &"oak", 0)
	# Crouching Carved Cream-Limestone Gothic Gargoyle Chimera (facing front-left toward viewer!)
	# Haunches & crouched hind legs (y = 12..21)
	st.fill_box_g(Vector3i(100, 12, 61), Vector3i(110, 19, 68), &"cream_ashlar", 0)
	st.fill_box_g(Vector3i(99, 12, 68), Vector3i(103, 17, 73), &"cream_ashlar", 1)
	st.fill_box_g(Vector3i(107, 12, 68), Vector3i(111, 17, 73), &"cream_ashlar", 1)
	# Muscular arched chest & snarling horned dragon-lion head projecting forward (z = 69..76, y = 18..27)
	st.fill_box_g(Vector3i(101, 18, 65), Vector3i(109, 24, 72), &"cream_ashlar", 0)
	st.fill_box_g(Vector3i(102, 21, 71), Vector3i(108, 26, 76), &"cream_ashlar", 3)
	# Carved open rain-spout maw & fierce brow ridge + swept stone horns!
	st.fill_box_g(Vector3i(103, 22, 75), Vector3i(107, 23, 76), &"glyph_cut", 0)
	st.line6_g(Vector3i(102, 26, 72), Vector3i(99, 30, 68), &"cream_ashlar", 3)
	st.line6_g(Vector3i(108, 26, 72), Vector3i(111, 30, 68), &"cream_ashlar", 3)
	# Swept ribbed Gothic bat-wings rising dramatically behind the shoulders (y = 22..34)!
	for wing_s: int in [-1, 1]:
		var wx0 := 105 + wing_s * 4
		var wx1 := 105 + wing_s * 10
		st.line6_g(Vector3i(wx0, 22, 66), Vector3i(wx1, 33, 60), &"cream_ashlar", 0)
		st.line6_g(Vector3i(wx0, 20, 65), Vector3i(wx1, 29, 59), &"limestone", 0)
		st.line6_g(Vector3i(wx0, 18, 64), Vector3i(wx1 - wing_s * 2, 25, 59), &"limestone", 1)
		# Fill wing membrane smoothly between ribs (6-connected!)
		for k in range(1, 7):
			var lx := wx0 + wing_s * k
			var lz := 66 - k
			var y_lo := 19 + k
			var y_hi := 22 + (k * 11) / 6
			st.fill_box_g(Vector3i(lx, y_lo, lz), Vector3i(lx, y_hi, lz), &"cream_ashlar", 1)
	# Curled stone tail wrapping around the rear plinth
	st.line6_g(Vector3i(105, 14, 61), Vector3i(108, 13, 58), &"limestone", 0)
	# Sculptor's mallet & steel claw-chisels laid beside the gargoyle
	st.fill_box_g(Vector3i(97, 12, 73), Vector3i(97, 12, 76), &"steel", 0)
	st.fill_box_g(Vector3i(112, 12, 74), Vector3i(114, 14, 76), &"oak", 0)

	# 5. Live HeraldryGenerator Freemason Guild Lodge Banner hung proudly on the back wall (x = 64, y = 40, z = 18)!
	_stamp_heraldic_wall_banner(st, 64, 40, 18, st.plan["arms"], 8, 26)
	# Master Mason's Drafting Desk & Parchment Elevation Scroll on Rear-Right (x = 86..108, z = 22..34)
	for dx: int in [87, 106]:
		st.fill_box_g(Vector3i(dx, 0, 23), Vector3i(dx + 1, 10, 33), &"doak", 0)
	st.fill_box_g(Vector3i(86, 11, 22), Vector3i(108, 12, 34), &"plank", 0)
	st.fill_box_g(Vector3i(89, 13, 24), Vector3i(103, 13, 32), &"linen_cloth", 0)
	st.line6_g(Vector3i(91, 13, 30), Vector3i(96, 13, 25), &"ochre_chalk", 0)
	st.line6_g(Vector3i(101, 13, 30), Vector3i(96, 13, 25), &"ochre_chalk", 0)
	# Glowing brass desk lantern
	st.fill_box_g(Vector3i(105, 13, 24), Vector3i(107, 14, 26), &"brass", 0)
	st.put_g(106, 15, 25, &"lamp", 0)
	st.fill_box_g(Vector3i(105, 16, 24), Vector3i(107, 17, 26), &"brass", 1)
	st.add_light(Vector3(st.wp(106, 19, 25)), &"LAMP", 1.8, 16.0)
	# Warm floor brazier near entrance
	_stamp_work_brazier(st, 22, 98)
	_stamp_work_brazier(st, 106, 96)

	st.door_world_pos = st.wp(64, 0, 106)
	st.walk_start_world = st.wp(64, 0, 110)
	st.walk_target_world = st.wp(64, 2, 64)
	st.anchors["tracing_floor"] = st.wp(56, 3, 56)
	st.anchors["gargoyle_study"] = st.wp(105, 20, 68)
	st.anchors["lodge_banner"] = st.wp(64, 28, 20)


# ===================================================================== 4-Way Cardinal Rotation & Deterministic Hashing

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return p
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(0, 0, 1):
		return d
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	return Vector3i(-d.z, d.y, d.x)


static func _rot_world_pt(wp_src: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_src - s_origin, canon_lot, facing)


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

class _CathedralBuildState:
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

	func fill_ground_pad(surface_group := &"quarry_dust", sub_group := &"drock") -> void:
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

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 2.0, rng := 14.0) -> void:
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
			"palette_audit": CathedralWorksVoxelBuilder.audit_palette(pal),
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
		res["hash"] = CathedralWorksVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
