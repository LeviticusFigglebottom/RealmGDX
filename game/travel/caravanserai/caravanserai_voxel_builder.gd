class_name CaravanseraiVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Medieval Silk-Road Caravanserais, Qanat Oasis Cisterns,
## Badgir Windcatchers, Twilight Astrolabe Camel Camps & Hawala Silk Bazaars (`game/travel/caravanserai/`).
##
## Exact 4 sunlit & starlit Silk-Road medieval voxel dioramas (1/16 m voxel scale, 4-way cardinal facing):
##   1. `walled_iwan_caravanserai_courtyard`   — Fortified warm ochre sandstone courtyard entered through
##      a soaring cobalt-and-turquoise tiled Pointed Iwan Portal, central octagonal fountain basin, arched
##      vaulted merchant bays, kneeling Bactrian camels beside damask silk bales & 100% RoT standard (§3.4).
##   2. `qanat_oasis_cistern_and_windcatcher`  — Cutaway desert oasis sanctuary featuring a towering
##      louvered sandstone Badgir Windcatcher Tower channeling cool air over a stepped turquoise
##      Underground Qanat Water Cistern, date palms loaded with amber dates, terracotta cooling amphorae &
##      striped woven sun-canopy (§3.4 matte).
##   3. `desert_astrolabe_night_camel_camp`    — Twilight erg dune-ridge night-march camp with glowing
##      amber camp-brazier, navigator sighting the pole-star with a gilded Brass Planispheric Astrolabe,
##      striped nomadic silk tent (§3.4 matte), strapped leather waterskins & tethered saddle-camels.
##   4. `hawala_moneychangers_silk_bazaar`     — Vaulted stone Silk-Road bazaar alcove with rolled damask
##      silk bolts (§3.4 matte), cobalt lapis-lazuli & blue-white porcelain display crates, carved cedar
##      banking table with brass balance scales, wax-sealed Hawala Bill-of-Exchange Ledger & iron strongbox.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with 4/4 unique SHA-256 hashes & identical counts
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (including all 7 `HeraldryGenerator` tinctures)
##   - Strictly matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`,
##     `roughness >= 0.85`, `metallic == 0.0` per STYLE_RULES §3.4)
##   - 100% deterministic via `RealmRng` & `VoxelVolume` (ZERO raw RNG, ZERO player singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"walled_iwan_caravanserai_courtyard",
	&"qanat_oasis_cistern_and_windcatcher",
	&"desert_astrolabe_night_camel_camp",
	&"hawala_moneychangers_silk_bazaar",
]

const ALL_ASSEMBLIES: Array[StringName] = ALL_DIORAMAS

const LOT_SIZES := {
	&"walled_iwan_caravanserai_courtyard":  Vector3i(140, 88, 120),
	&"qanat_oasis_cistern_and_windcatcher": Vector3i(140, 94, 120),
	&"desert_astrolabe_night_camel_camp":   Vector3i(136, 78, 116),
	&"hawala_moneychangers_silk_bazaar":    Vector3i(132, 82, 112),
}

const GROUND_PAD_DEPTH := 10
const LIGHT_DIR := Vector3(-0.32, 0.78, 0.54)
const CLOTH_SHADER_ROUGHNESS := 0.92   # Strictly >= 0.85 per STYLE_RULES §3.4
const CLOTH_SHADER_METALLIC := 0.0     # Strictly == 0.0 per STYLE_RULES §3.4

## Every cloth, silk bolt, tent fabric, awning, carpet, parchment, rope & heraldic tincture group
## strictly audited against STYLE_RULES §3.4 (`sway == 0.0`, `glow == false`, `Surface.CLOTH`).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"silk_crimson",
	&"silk_indigo",
	&"silk_gold",
	&"silk_emerald",
	&"carpet_crimson",
	&"parchment",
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

## Curated Silk-Road Caravanserai, Qanat Oasis & Hawala Bazaar palette (~178 / 255 entries).
const _CARAVANSERAI_PALETTE_GROUPS := [
	# Sunlit Ochre Sandstone, Desert Erg Sand, Flagstones, Adobe Plaster & Cistern Bedrock
	[&"sandstone",      ["#dfb97c", "#cca466", "#efd098", "#b58c52"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"sandstone_dark", ["#9c7644", "#856336", "#b08a56", "#6e502a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dune_sand",      ["#e8c682", "#d8b26a", "#f3d99d", "#c29b54"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"dune_night",     ["#a68658", "#8f7046", "#bb9a6a", "#785c38"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"adobe_plaster",  ["#f2e4c4", "#e4d3ae", "#d3bf96"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"flagstone",      ["#c8b594", "#b39f7e", "#d8c8a8", "#9c896a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"terracotta",     ["#b85634", "#9e4426", "#cc6a46", "#84351c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"drock",          ["#4e4234", "#3e3428", "#5e5040"],            0.0, false, VoxelPalette.Surface.STONE],

	# Iconic Persianate Cobalt-Blue, Turquoise & Gold Glazed Ceramic Tilework, Lapis & Porcelain!
	[&"cobalt_tile",    ["#1642a6", "#2458ca", "#0e2d78", "#3a72e6"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"turquoise_tile", ["#16a6ac", "#2ac4ca", "#0e8088", "#4cdcd8"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mosaic_gold",    ["#e8b836", "#f8d45c", "#c08f1c"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"porcelain_white",["#f4f2ec", "#e4e0d4", "#ffffff"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"lapis_ore",      ["#1c48cc", "#3468f0", "#102e94"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"saffron_spice",  ["#d84418", "#f06224", "#b42c0c"],            0.0, false, VoxelPalette.Surface.SOIL],

	# Turquoise Qanat Aquifer Water, Shimmer & Lush Oasis Date Palms!
	[&"qanat_water",    ["#16a4b4", "#2ac2d0", "#48dce6", "#0e7e8e"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_shimmer",  ["#96eff4", "#c4fafa", "#6ad8e0"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"palm_trunk",     ["#7c5636", "#66452a", "#926844", "#52361f"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"palm_frond",     ["#2d7a36", "#3c9444", "#1f5e26", "#52ad56"], 0.0, false, VoxelPalette.Surface.LEAF],
	[&"date_amber",     ["#d47a1e", "#ea942c", "#a85c12"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"oasis_grass",    ["#4a8832", "#5ea040", "#386c24"],            0.0, false, VoxelPalette.Surface.GRASS],

	# Carved Cedar, Crate Planks, Bactrian Camels, Navigator Skin & Strapped Leather Waterskins
	[&"cedar",          ["#6e3e22", "#583018", "#844e2c", "#422210"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",          ["#a27042", "#8c5e34", "#b68452", "#744c28"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"camel_coat",     ["#c89c60", "#b0844a", "#dab276", "#946c38"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"camel_dark",     ["#7e5830", "#684624", "#946a3c"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"leather",        ["#5a321a", "#442412", "#704224", "#321a0c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"skin_warm",      ["#cfa076", "#b8865e", "#e0b48a"],            0.0, false, VoxelPalette.Surface.SKIN],

	# Burnished Planispheric Brass Astrolabe, Gold Florins, Iron Strongbox & Crimson Hawala Wax Seals
	[&"brass",          ["#c89428", "#e6b43e", "#f8d468", "#946a16"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#f0be28", "#ffde58", "#fff098", "#c49214"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"iron",           ["#363a42", "#4a505a", "#262930", "#5e6672"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"wax_crimson",    ["#c01e24", "#e4343a", "#881216"],            0.0, false, VoxelPalette.Surface.SKIN],

	# Strictly Matte Non-Swaying Cloth, Damask Silk Bolts, Canopies, Tent Stripes, Parchment & Rope (STYLE_RULES §3.4!)
	[&"canvas",         ["#efe5cc", "#ddd0b2", "#f8f1e0", "#c8baa0"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"silk_crimson",   ["#a82228", "#cc343a", "#7c1418"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"silk_indigo",    ["#1e428a", "#2e5cb0", "#142c60"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"silk_gold",      ["#d49e2a", "#ecbc44", "#a6781a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"silk_emerald",   ["#1d724c", "#2d9064", "#125236"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"carpet_crimson", ["#8e1c22", "#b22830", "#681216"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",      ["#f4e8ca", "#e2d4ae", "#faf2dc"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",           ["#b89c68", "#9e8454", "#cca876"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#d8aa32", "#f2d86c", "#9e7818"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Emissive Light Cores ONLY (Twilight Camp Brazier Coals, Hanging Brass Lanterns & Astrolabe Star Glint)
	[&"brazier_ember",  ["#e64612", "#ff8c24", "#ffe46a"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"lantern_warm",   ["#ffe88e", "#ffc044", "#fff6cc"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"star_glint",     ["#fff8c8", "#ffd874"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var s := str(raw_id).strip_edges().to_lower()
	var sn := StringName(s)
	if sn in ALL_DIORAMAS:
		return sn
	match s:
		"courtyard", "iwan", "caravanserai", "waystation":
			return &"walled_iwan_caravanserai_courtyard"
		"qanat", "oasis", "windcatcher", "badgir", "cistern":
			return &"qanat_oasis_cistern_and_windcatcher"
		"astrolabe", "night_camp", "camel_camp", "camp":
			return &"desert_astrolabe_night_camel_camp"
		"hawala", "bazaar", "silk_bazaar", "moneychanger":
			return &"hawala_moneychangers_silk_bazaar"
	return &"walled_iwan_caravanserai_courtyard"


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


## Builds compact 8-bit `VoxelPalette` strictly < 255 entries, registering all 7 `HeraldryGenerator` tinctures.
static func make_caravanserai_palette() -> VoxelPalette:
	var pal := VoxelPalette.new(&"empty")
	pal._kit = &"caravanserai_silk_road"
	for row: Array in _CARAVANSERAI_PALETTE_GROUPS:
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
			and cloth_ids > 0 and CLOTH_SHADER_ROUGHNESS >= 0.85 and CLOTH_SHADER_METALLIC == 0.0,
		"palette_size": pal_count,
		"cloth_ids": cloth_ids,
		"sway_violations": sway_bad,
		"glow_violations": glow_bad,
		"surface_violations": surf_bad,
		"cloth_roughness_min": CLOTH_SHADER_ROUGHNESS,
		"cloth_metallic": CLOTH_SHADER_METALLIC,
	}


static func _resolve_arms(spec: Dictionary, p_seed: int) -> Dictionary:
	var raw_arms: Variant = spec.get("arms", null)
	if raw_arms is Dictionary and not (raw_arms as Dictionary).is_empty():
		var val := HeraldryGenerator.validate_arms(raw_arms as Dictionary)
		if bool(val.get("rule_of_tincture_ok", false)):
			return (raw_arms as Dictionary).duplicate(true)
	var eid := _safe_int(spec.get("station_id", p_seed * 41 + 861), p_seed * 41 + 861)
	return HeraldryGenerator.generate_arms(p_seed, eid, "imperial", {
		"entity_kind": "caravanserai",
		"entity_name": String(spec.get("station_name", "Silk-Road Caravanserai Syndicate")),
		"banner_shape": "swallowtail",
		"division": String(spec.get("division", "chevron")),
		"field_primary": String(spec.get("field_primary", "azure")),
		"field_secondary": String(spec.get("field_secondary", "or")),
		"charge": String(spec.get("charge", "crescent")),
		"charge_tincture": String(spec.get("charge_tincture", "or")),
	})


static func _tincture_group(tincture: String) -> StringName:
	var key := tincture.strip_edges().to_lower()
	if HeraldryGenerator.TINCTURE_SPEC.has(key):
		return (HeraldryGenerator.TINCTURE_SPEC[key] as Dictionary)["palette_group"] as StringName
	return &"her_azure"


static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"walled_iwan_caravanserai_courtyard")))))
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8601))), 8601)
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(140, 88, 120))
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var arms := _resolve_arms(spec, p_seed)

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
		"night_lit": bool(spec.get("night_lit", did == &"desert_astrolabe_night_camel_camp")),
	}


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
	var pal := make_caravanserai_palette()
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
		var st := _CaravanseraiBuildState.new(world, pal, norm, origin, canon_lot)
		_dispatch_diorama(did, st)
		return st.finalize()

	var pad := 10
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CaravanseraiBuildState.new(stage_vol, pal, norm, s_origin, canon_lot)
	_dispatch_diorama(did, st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _CaravanseraiBuildState) -> void:
	match did:
		&"walled_iwan_caravanserai_courtyard":
			_build_walled_iwan_courtyard(st)
		&"qanat_oasis_cistern_and_windcatcher":
			_build_qanat_oasis_windcatcher(st)
		&"desert_astrolabe_night_camel_camp":
			_build_astrolabe_night_camp(st)
		&"hawala_moneychangers_silk_bazaar":
			_build_hawala_silk_bazaar(st)


# ==============================================================================
# Shared Silk-Road Architectural, Heraldic, Camel, Palm & Prop Stamps
# ==============================================================================

static func _heraldic_division_slot(div: String, nx: int, ny: int) -> int:
	match div:
		"per_pale":
			return 0 if nx < 0 else 1
		"per_fess":
			return 0 if ny < 500 else 1
		"quarterly":
			return 0 if ((nx < 0) == (ny < 500)) else 1
		"chevron":
			var vy := 450 + (absi(nx) * 350) / 1000
			return 1 if absi(ny - vy) <= 135 else 0
		"bend":
			return 1 if absi(ny - (500 + (nx * 450) / 1000)) <= 135 else 0
		"saltire":
			var d1 := absi(ny - (500 + (nx * 450) / 1000))
			var d2 := absi(ny - (500 - (nx * 450) / 1000))
			return 1 if (d1 <= 125 or d2 <= 125) else 0
		"cross":
			return 1 if (absi(nx) <= 210 or absi(ny - 470) <= 130) else 0
	return 0


## Grounded Caravanserai Banner Standard flying a 100% Rule-of-Tincture `HeraldryGenerator` swallowtail flag (§3.4 matte).
static func _stamp_heraldic_standard(st: _CaravanseraiBuildState, px: int, pz: int, height: int, fly_dir_x: int = 1) -> void:
	var arms: Dictionary = st.plan.get("arms", {})
	var div := String(arms.get("division", "chevron"))
	var g_p := _tincture_group(String(arms.get("field_primary", "azure")))
	var g_s := _tincture_group(String(arms.get("field_secondary", "or")))
	var g_c := _tincture_group(String(arms.get("charge_tincture", "or")))
	var charge := String(arms.get("charge", "crescent"))
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(charge, HeraldryGenerator.CHARGE_BITMAPS["crescent"])

	# Carved stone plinth & cedar banner pole crowned with a brass crescent finial
	st.fill_box_g(Vector3i(px - 2, 0, pz - 2), Vector3i(px + 2, 3, pz + 2), &"sandstone_dark")
	st.fill_box_g(Vector3i(px - 1, 4, pz - 1), Vector3i(px + 1, 5, pz + 1), &"cobalt_tile")
	st.fill_box_g(Vector3i(px, 0, pz), Vector3i(px, height, pz), &"cedar", 1)
	st.put_g(px, height + 1, pz, &"brass", 1)
	st.put_g(px, height + 2, pz, &"gold", 0)
	st.put_g(px - 1, height + 3, pz, &"gold", 1)
	st.put_g(px + 1, height + 3, pz, &"gold", 1)
	st.put_g(px, height + 2, pz, &"gold", 0)
	# Connect crescent tips to stem (6-connected!)
	st.put_g(px - 1, height + 2, pz, &"gold", 0)
	st.put_g(px + 1, height + 2, pz, &"gold", 0)

	# Crossbar at top of flag
	var fw := 16
	var fh := 12
	var y_top := height - 2
	for dx in range(1, fw + 1):
		st.put_g(px + fly_dir_x * dx, y_top + 1, pz, &"iron", 1)

	# Strictly matte non-swaying swallowtail heraldic cloth (§3.4) attached to crossbar & pole!
	for dy in range(0, fh):
		var ny := (dy * 1000) / maxi(1, fh - 1)
		for dx in range(1, fw + 1):
			# Swallowtail notch at outer edge
			var dist_mid := absi(dy - fh / 2)
			if dx > fw - 3 and dist_mid < (dx - (fw - 3)):
				continue
			var nx := ((dx - fw / 2) * 1000) / maxi(1, fw / 2)
			var g_use := g_p if _heraldic_division_slot(div, nx, ny) == 0 else g_s
			# Sample 24x24 HeraldryGenerator charge bitmap cleanly onto banner center
			var bx := clampi(((dx - 2) * 24) / maxi(1, fw - 4), 0, 23)
			var by := clampi((dy * 24) / maxi(1, fh), 0, 23)
			if dx >= 2 and dx <= fw - 3 and by >= 0 and by < bmp.size():
				var row_s := String(bmp[by])
				if bx < row_s.length() and row_s[bx] != ".":
					g_use = g_c
			if dy == 0 or dy == fh - 1:
				g_use = &"her_fringe"
			st.put_g(px + fly_dir_x * dx, y_top - dy, pz, g_use, 0)


## Sculpted Kneeling or Standing Bactrian Camel (2-humped Silk-Road pack beast, 100% 6-connected to y=0!).
static func _stamp_bactrian_camel(
	st: _CaravanseraiBuildState,
	cx: int,
	cz: int,
	facing_x: int = 1,
	kneeling: bool = false,
	blanket_group: StringName = &"silk_crimson",
	laden: bool = true
) -> void:
	var body_y := 5 if kneeling else 10
	if kneeling:
		# Folded legs & chest cushion directly grounded at y = 0..4
		st.fill_box_g(Vector3i(cx - 7, 0, cz - 3), Vector3i(cx + 7, 4, cz + 3), &"camel_dark")
		st.fill_box_g(Vector3i(cx - 6, 1, cz - 4), Vector3i(cx - 2, 3, cz + 4), &"camel_coat")
		st.fill_box_g(Vector3i(cx + 2, 1, cz - 4), Vector3i(cx + 6, 3, cz + 4), &"camel_coat")
	else:
		# 4 tall grounded legs (y = 0..10) with broad desert hoof-pads
		for lx: int in [cx - 5, cx + 5]:
			for lz: int in [cz - 3, cz + 3]:
				st.fill_box_g(Vector3i(lx - 1, 0, lz - 1), Vector3i(lx + 1, 1, lz + 1), &"camel_dark")
				st.fill_box_g(Vector3i(lx, 1, lz), Vector3i(lx + 1, body_y, lz), &"camel_coat")

	# Barrel torso & iconic twin Bactrian humps!
	st.ell_g(Vector3(cx, body_y + 3, cz), Vector3(8.5, 4.2, 4.4), &"camel_coat")
	st.ell_g(Vector3(cx - 3.5, body_y + 7.5, cz), Vector3(3.0, 3.2, 2.8), &"camel_coat")
	st.ell_g(Vector3(cx + 3.5, body_y + 7.5, cz), Vector3(3.0, 3.2, 2.8), &"camel_coat")

	# Curved upright camel neck, muzzle & small ears facing `facing_x`
	var neck_x := cx + facing_x * 8
	st.line6_g(Vector3i(cx + facing_x * 6, body_y + 2, cz), Vector3i(neck_x + facing_x * 3, body_y + 1, cz), &"camel_coat")
	st.fill_box_g(Vector3i(neck_x + facing_x * 1, body_y + 1, cz - 1), Vector3i(neck_x + facing_x * 4, body_y + 4, cz + 1), &"camel_coat")
	st.fill_box_g(Vector3i(neck_x + facing_x * 3, body_y + 4, cz - 1), Vector3i(neck_x + facing_x * 5, body_y + 11, cz + 1), &"camel_coat")
	# Head & snout (guaranteed 6-connected to ears at hx for BOTH facing_x = +1 and -1!)
	var hx := neck_x + facing_x * 5
	var hy := body_y + 11
	st.fill_box_g(Vector3i(hx - facing_x, hy - 1, cz - 1), Vector3i(hx + facing_x * 4, hy + 1, cz + 1), &"camel_coat")
	st.put_g(hx + facing_x * 4, hy, cz, &"camel_dark", 0)
	st.put_g(hx, hy + 2, cz - 1, &"camel_dark", 0)
	st.put_g(hx, hy + 2, cz + 1, &"camel_dark", 0)
	# Leather halter bridle
	st.fill_box_g(Vector3i(hx + facing_x * 2, hy - 1, cz - 1), Vector3i(hx + facing_x * 2, hy + 1, cz + 1), &"leather", 0)

	# Tail
	st.line6_g(Vector3i(cx - facing_x * 8, body_y + 3, cz), Vector3i(cx - facing_x * 9, body_y - 1, cz), &"camel_dark")

	# Woven Silk-Road Saddle Blanket (§3.4 matte!) & Strapped Silk Bales / Leather Waterskins
	st.fill_box_g(Vector3i(cx - 5, body_y + 4, cz - 5), Vector3i(cx + 5, body_y + 7, cz + 5), blanket_group)
	st.fill_box_g(Vector3i(cx - 5, body_y + 4, cz - 5), Vector3i(cx + 5, body_y + 4, cz + 5), &"silk_gold")
	if laden:
		# Twin strapped silk bales & water amphorae slung across flanks
		st.fill_box_g(Vector3i(cx - 4, body_y + 3, cz - 7), Vector3i(cx + 4, body_y + 7, cz - 5), &"silk_indigo")
		st.fill_box_g(Vector3i(cx - 4, body_y + 3, cz + 5), Vector3i(cx + 4, body_y + 7, cz + 7), &"silk_emerald")
		st.fill_box_g(Vector3i(cx - 1, body_y + 3, cz - 7), Vector3i(cx + 1, body_y + 8, cz + 7), &"rope")


## Sculpted Desert Oasis Date Palm Tree with curved ringed trunk, lush emerald fronds & hanging amber dates!
static func _stamp_date_palm(st: _CaravanseraiBuildState, bx: int, bz: int, height: int, lean_x: int, lean_z: int) -> void:
	# Root mound & ringed trunk
	st.ell_g(Vector3(bx, 1, bz), Vector3(3.2, 2.0, 3.2), &"oasis_grass")
	var prev := Vector3i(bx, 0, bz)
	var top := prev
	for step in range(1, height + 1):
		var t := float(step) / float(height)
		var cx := bx + roundi(float(lean_x) * t * t)
		var cz := bz + roundi(float(lean_z) * t * t)
		var cur := Vector3i(cx, step, cz)
		st.line6_g(prev, cur, &"palm_trunk", step % 2)
		var rad := 2 if step < 8 else 1
		st.fill_box_g(Vector3i(cx - rad, step, cz - rad), Vector3i(cx + rad, step, cz + rad), &"palm_trunk", (step / 2) % 3)
		prev = cur
		top = cur

	# Hanging golden-amber date clusters directly beneath the palm crown!
	for ddir: Vector3i in [Vector3i(2, 0, 1), Vector3i(-2, 0, 1), Vector3i(1, 0, -2), Vector3i(-1, 0, -2)]:
		st.line6_g(top, top + Vector3i(ddir.x, -1, ddir.z), &"palm_trunk", 0)
		st.fill_box_g(
			Vector3i(top.x + ddir.x - 1, top.y - 5, top.z + ddir.z - 1),
			Vector3i(top.x + ddir.x + 1, top.y - 1, top.z + ddir.z + 1),
			&"date_amber"
		)

	# 8 sweeping arching emerald date-palm fronds (strictly 6-connected to trunk crown!)
	var dirs: Array[Vector2] = [
		Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0),
		Vector2(0.72, 0.72), Vector2(-0.72, 0.72), Vector2(0.72, -0.72), Vector2(-0.72, -0.72),
	]
	for d: Vector2 in dirs:
		var fprev := top
		for k in range(1, 16):
			var fk := float(k)
			var fx := top.x + roundi(d.x * fk)
			var fz := top.z + roundi(d.y * fk)
			var fy := top.y + roundi(4.8 * sin(fk * 0.22) - 0.036 * fk * fk)
			var fp := Vector3i(fx, fy, fz)
			st.line6_g(fprev, fp, &"palm_frond", k % 3)
			# Leaflet thickness along frond rib
			if k >= 3 and k <= 13:
				st.put_g(fx, fy - 1, fz, &"palm_frond", 2)
				if absf(d.x) > 0.5:
					st.put_g(fx, fy, fz + 1, &"palm_frond", 1)
					st.put_g(fx, fy, fz - 1, &"palm_frond", 1)
				else:
					st.put_g(fx + 1, fy, fz, &"palm_frond", 1)
					st.put_g(fx - 1, fy, fz, &"palm_frond", 1)
			fprev = fp


## Sculpted ribbed terracotta cooling amphora (grounded on floor_y).
static func _stamp_amphora(st: _CaravanseraiBuildState, cx: int, floor_y: int, cz: int) -> void:
	st.fill_box_g(Vector3i(cx - 1, floor_y, cz - 1), Vector3i(cx + 1, floor_y + 1, cz + 1), &"terracotta", 1)
	st.ell_g(Vector3(cx, floor_y + 4, cz), Vector3(2.5, 3.2, 2.5), &"terracotta")
	st.fill_box_g(Vector3i(cx - 1, floor_y + 7, cz - 1), Vector3i(cx + 1, floor_y + 9, cz + 1), &"terracotta", 0)
	st.fill_box_g(Vector3i(cx - 2, floor_y + 9, cz - 1), Vector3i(cx + 2, floor_y + 9, cz + 1), &"terracotta", 2)
	# Twin clay handles (6-connected)
	st.line6_g(Vector3i(cx - 2, floor_y + 5, cz), Vector3i(cx - 3, floor_y + 7, cz), &"terracotta", 3)
	st.line6_g(Vector3i(cx - 3, floor_y + 7, cz), Vector3i(cx - 1, floor_y + 8, cz), &"terracotta", 3)
	st.line6_g(Vector3i(cx + 2, floor_y + 5, cz), Vector3i(cx + 3, floor_y + 7, cz), &"terracotta", 3)
	st.line6_g(Vector3i(cx + 3, floor_y + 7, cz), Vector3i(cx + 1, floor_y + 8, cz), &"terracotta", 3)


## Pointed Islamic/Persianate Arch cutout inside a wall running along X (depth along Z).
static func _carve_pointed_arch_z(st: _CaravanseraiBuildState, cx: int, y_base: int, spring_y: int, apex_y: int, half_w: int, z0: int, z1: int) -> void:
	for y in range(y_base, apex_y + 1):
		var span := half_w
		if y > spring_y:
			var t := float(y - spring_y) / float(maxi(1, apex_y - spring_y))
			# Pointed ogee/Persian two-centered arch profile!
			span = floori(float(half_w) * (1.0 - t * t * 0.85 - t * 0.15))
		if span < 0:
			continue
		for z in range(z0, z1 + 1):
			for x in range(cx - span, cx + span + 1):
				st.put_w(st.wp(x, y, z), 0)


## Hanging brass bazaar/courtyard lantern attached by solid iron chain to ceiling_y.
static func _stamp_hanging_lantern(st: _CaravanseraiBuildState, lx: int, ceiling_y: int, lantern_y: int, lz: int) -> void:
	st.line6_g(Vector3i(lx, ceiling_y, lz), Vector3i(lx, lantern_y + 2, lz), &"iron", 0)
	st.fill_box_g(Vector3i(lx - 1, lantern_y + 2, lz - 1), Vector3i(lx + 1, lantern_y + 2, lz + 1), &"brass", 0)
	st.fill_box_g(Vector3i(lx - 1, lantern_y - 1, lz - 1), Vector3i(lx + 1, lantern_y + 1, lz + 1), &"lantern_warm", 0)
	st.fill_box_g(Vector3i(lx - 1, lantern_y - 2, lz - 1), Vector3i(lx + 1, lantern_y - 2, lz + 1), &"brass", 1)
	st.put_g(lx, lantern_y - 3, lz, &"brass", 2)
	st.add_light(Vector3(st.wp(lx, lantern_y, lz)), &"LANTERN", 1.8, 14.0)


# ==============================================================================
# Diorama 1: `walled_iwan_caravanserai_courtyard`
# ==============================================================================

static func _build_walled_iwan_courtyard(st: _CaravanseraiBuildState) -> void:
	# Warm desert sand apron around paved sandstone courtyard
	st.fill_ground_pad(&"dune_sand", &"drock")
	st.fill_box_g(Vector3i(10, -1, 10), Vector3i(129, -1, 108), &"flagstone")
	# Turquoise & cobalt tiled courtyard walk border
	for x in range(18, 122):
		st.put_g(x, -1, 44, &"turquoise_tile", x % 2)
		st.put_g(x, -1, 96, &"turquoise_tile", x % 2)
	for z in range(44, 97):
		st.put_g(42, -1, z, &"turquoise_tile", z % 2)
		st.put_g(98, -1, z, &"turquoise_tile", z % 2)

	# 1. Fortified Perimeter Rear Curtain Wall (z=10..18, y=0..40) + Corner Bastion Towers
	st.fill_box_g(Vector3i(10, 0, 10), Vector3i(129, 38, 17), &"sandstone")
	# Crenellated desert merlons along parapet
	for x in range(10, 130, 5):
		st.fill_box_g(Vector3i(x, 39, 10), Vector3i(mini(129, x + 2), 42, 17), &"sandstone")
	# Twin Corner Cylindrical Watch-Bastions (NW & NE)
	for bx: int in [14, 125]:
		for y in range(0, 48):
			for dz in range(-6, 7):
				for dx in range(-6, 7):
					if dx * dx + dz * dz <= 38:
						var g: StringName = &"turquoise_tile" if y in [36, 37] else (&"cobalt_tile" if y == 35 else &"sandstone")
						st.put_g(bx + dx, y, 16 + dz, g)
		# Bastion crenellations
		for ang in range(0, 8):
			var ax := bx + roundi(5.0 * cos(float(ang) * PI * 0.25))
			var az := 16 + roundi(5.0 * sin(float(ang) * PI * 0.25))
			st.fill_box_g(Vector3i(ax - 1, 48, az - 1), Vector3i(ax + 1, 51, az + 1), &"sandstone")

	# 2. Towering Cobalt-and-Turquoise Tiled POINTED IWAN PORTAL (Centerpiece x=44..96, z=12..34, y=0..68!)
	st.fill_box_g(Vector3i(44, 0, 12), Vector3i(96, 66, 33), &"sandstone")
	# Front Monumental Pishtaq Glazed Mosaic Facade (z=33..34)
	st.fill_box_g(Vector3i(45, 0, 33), Vector3i(95, 65, 34), &"cobalt_tile")
	# Inner Turquoise & Gold Calligraphic Frame
	st.fill_box_g(Vector3i(47, 2, 34), Vector3i(93, 63, 34), &"turquoise_tile")
	st.fill_box_g(Vector3i(49, 4, 34), Vector3i(91, 61, 34), &"cobalt_tile")
	st.fill_box_g(Vector3i(47, 56, 34), Vector3i(93, 59, 34), &"mosaic_gold")
	# Gold geometric diamond inlay along iwan spandrels
	for x in range(50, 91, 4):
		st.put_g(x, 57, 34, &"cobalt_tile", 0)
		st.put_g(x + 2, 58, 34, &"turquoise_tile", 0)
	# Twin Fluted Turquoise Glazed Minaret-Pinnacles crowning the Iwan Portal!
	for mx: int in [46, 94]:
		st.fill_box_g(Vector3i(mx - 2, 66, 29), Vector3i(mx + 2, 76, 33), &"sandstone")
		st.fill_box_g(Vector3i(mx - 2, 71, 29), Vector3i(mx + 2, 74, 33), &"turquoise_tile")
		st.ell_g(Vector3(mx, 78, 31), Vector3(2.8, 3.2, 2.8), &"cobalt_tile")
		st.fill_box_g(Vector3i(mx, 80, 31), Vector3i(mx, 84, 31), &"gold")
	# Crown parapet tile frieze
	st.fill_box_g(Vector3i(45, 66, 31), Vector3i(95, 68, 34), &"turquoise_tile")
	for x in range(46, 95, 4):
		st.fill_box_g(Vector3i(x, 69, 32), Vector3i(x + 1, 71, 34), &"sandstone")

	# Carve Deep Pointed Iwan Vault Niche (x=54..86, y=0..50, z=20..34)
	_carve_pointed_arch_z(st, 70, 0, 28, 50, 16, 21, 34)
	# Tile the recessed iwan vault back wall & frame iron-studded cedar Caravan Gate!
	st.fill_box_g(Vector3i(54, 0, 20), Vector3i(86, 48, 20), &"sandstone_dark")
	st.fill_box_g(Vector3i(58, 28, 21), Vector3i(82, 42, 21), &"cobalt_tile")
	st.fill_box_g(Vector3i(62, 32, 21), Vector3i(78, 38, 21), &"mosaic_gold")
	# Monumental Cedar & Iron-Studded Double Portal Gates
	st.fill_box_g(Vector3i(61, 0, 21), Vector3i(79, 26, 22), &"cedar")
	for y in range(4, 24, 5):
		st.fill_box_g(Vector3i(62, y, 22), Vector3i(78, y, 22), &"iron")
	st.fill_box_g(Vector3i(70, 0, 22), Vector3i(70, 26, 22), &"iron")
	# Hanging warm brass lantern inside the vaulted iwan apex!
	_stamp_hanging_lantern(st, 70, 51, 39, 27)

	# 3. Flanking Arched Vaulted Merchant Bays (West Wing x=10..34, East Wing x=106..130, z=22..96)
	for side: int in [0, 1]:
		var wx0 := 10 if side == 0 else 106
		var wx1 := 32 if side == 0 else 128
		var inner_x := 32 if side == 0 else 106
		st.fill_box_g(Vector3i(wx0, 0, 22), Vector3i(wx1, 30, 92), &"sandstone")
		# Roof domes & turquoise frieze over merchant bays
		st.fill_box_g(Vector3i(wx0, 28, 22), Vector3i(wx1, 29, 92), &"turquoise_tile")
		for bz: int in [34, 56, 78]:
			# Carve open pointed arcade bays facing into the courtyard
			for y in range(0, 23):
				var half_s := 7
				if y > 13:
					var t := float(y - 13) / 10.0
					half_s = floori(7.0 * (1.0 - t * t))
				for z in range(bz - half_s, bz + half_s + 1):
					for x in range(wx0 + 4 if side == 0 else wx0, wx1 + 1 if side == 0 else wx1 - 3):
						st.put_w(st.wp(x, y, z), 0)
			# Shallow white adobe cupola dome over each bay!
			st.ell_g(Vector3((wx0 + wx1) / 2.0, 31.0, float(bz)), Vector3(8.5, 5.8, 8.5), &"adobe_plaster")
			st.put_g((wx0 + wx1) / 2, 37, bz, &"brass", 0)
			# Warm lantern hanging inside each merchant arcade bay
			var lx := (wx0 + wx1) / 2
			_stamp_hanging_lantern(st, lx, 24, 17, bz)
			# Cobalt tile spandrel accents on courtyard arch face
			st.fill_box_g(Vector3i(inner_x, 22, bz - 8), Vector3i(inner_x, 26, bz - 5), &"cobalt_tile")
			st.fill_box_g(Vector3i(inner_x, 22, bz + 5), Vector3i(inner_x, 26, bz + 8), &"cobalt_tile")
		# Courtyard merlons along wings
		for z in range(24, 92, 5):
			st.fill_box_g(Vector3i(inner_x - 1 if side == 0 else inner_x, 31, z), Vector3i(inner_x if side == 0 else inner_x + 1, 33, z + 2), &"sandstone")

	# 4. Central Octagonal Turquoise-Tiled Fountain Basin (x=57..83, z=51..77)
	var fcx := 70
	var fcz := 64
	for dz in range(-13, 14):
		for dx in range(-13, 14):
			var manh := absi(dx) + absi(dz)
			var cheb := maxi(absi(dx), absi(dz))
			if cheb <= 12 and manh <= 17:
				var is_rim := (cheb >= 10 or manh >= 15)
				if is_rim:
					st.fill_box_g(Vector3i(fcx + dx, 0, fcz + dz), Vector3i(fcx + dx, 4, fcz + dz), &"sandstone")
					st.put_g(fcx + dx, 5, fcz + dz, &"turquoise_tile", (dx + dz) & 1)
				else:
					st.put_g(fcx + dx, 0, fcz + dz, &"cobalt_tile", 0)
					st.fill_box_g(Vector3i(fcx + dx, 1, fcz + dz), Vector3i(fcx + dx, 3, fcz + dz), &"qanat_water")
					if ((dx * 3 + dz * 5) & 7) == 0:
						st.put_g(fcx + dx, 3, fcz + dz, &"water_shimmer", 0)
	# Carved central fountain spout column & tiered basin
	st.fill_box_g(Vector3i(fcx - 2, 0, fcz - 2), Vector3i(fcx + 2, 9, fcz + 2), &"sandstone")
	st.fill_box_g(Vector3i(fcx - 4, 8, fcz - 4), Vector3i(fcx + 4, 9, fcz + 4), &"turquoise_tile")
	st.fill_box_g(Vector3i(fcx - 3, 9, fcz - 3), Vector3i(fcx + 3, 9, fcz + 3), &"water_shimmer")
	st.fill_box_g(Vector3i(fcx - 1, 10, fcz - 1), Vector3i(fcx + 1, 14, fcz + 1), &"brass")
	st.fill_box_g(Vector3i(fcx, 15, fcz), Vector3i(fcx, 18, fcz), &"water_shimmer")

	# 5. Kneeling Laden Bactrian Camels, Stacked Damask Silk Bales & Amphorae in Foreground Courtyard!
	_stamp_bactrian_camel(st, 48, 92, 1, true, &"silk_crimson", true)
	_stamp_bactrian_camel(st, 92, 92, -1, true, &"silk_indigo", true)

	# Stacked damask silk bales & cobalt porcelain crates beside camels
	st.fill_box_g(Vector3i(61, 0, 96), Vector3i(69, 4, 102), &"silk_crimson")
	st.fill_box_g(Vector3i(63, 0, 96), Vector3i(67, 5, 102), &"rope")
	st.fill_box_g(Vector3i(71, 0, 96), Vector3i(79, 4, 102), &"silk_gold")
	st.fill_box_g(Vector3i(65, 5, 97), Vector3i(75, 9, 101), &"silk_indigo")
	_stamp_amphora(st, 34, 0, 98)
	_stamp_amphora(st, 106, 0, 98)

	# 6. Fluttering 100% RoT Caravanserai Heraldic Standard (§3.4 matte) flanking Iwan entrance!
	_stamp_heraldic_standard(st, 38, 42, 46, 1)

	st.door_world_pos = st.wp(70, 0, 108)
	st.anchors["iwan_portal"] = st.wp(70, 20, 32)
	st.anchors["fountain"] = st.wp(70, 6, 64)
	st.anchors["camel_west"] = st.wp(48, 6, 92)


# ==============================================================================
# Diorama 2: `qanat_oasis_cistern_and_windcatcher`
# ==============================================================================

static func _build_qanat_oasis_windcatcher(st: _CaravanseraiBuildState) -> void:
	# Desert erg perimeter with central subterranean carved Qanat basin cutaway!
	st.fill_ground_pad(&"dune_sand", &"drock")
	# Flagstone sanctuary terrace around the sunken cistern
	st.fill_box_g(Vector3i(12, -1, 10), Vector3i(126, -1, 108), &"flagstone")
	# Lush emerald oasis grass around palm bases
	st.ell_g(Vector3(20, -1, 46), Vector3(11.0, 1.5, 11.0), &"oasis_grass")
	st.ell_g(Vector3(116, -1, 36), Vector3(11.0, 1.5, 11.0), &"oasis_grass")
	st.ell_g(Vector3(118, -1, 86), Vector3(10.0, 1.5, 10.0), &"oasis_grass")

	# 1. Cutaway Stepped Turquoise UNDERGROUND QANAT WATER CISTERN (x=24..88, z=48..104, recessed y=-8..-1!)
	# Carve stepped cistern pit directly into the ground pad (stays >= y=-8 inside GROUND_PAD_DEPTH=10!)
	for y in range(-7, 0):
		for z in range(52, 100):
			for x in range(28, 84):
				st.put_w(st.wp(x, y, z), 0)
	# Line cistern floor & walls with dressed sandstone & cobalt/turquoise waterproof ceramic tiles!
	st.fill_box_g(Vector3i(27, -8, 51), Vector3i(85, -8, 101), &"cobalt_tile")
	st.fill_box_g(Vector3i(27, -7, 51), Vector3i(85, -1, 51), &"sandstone_dark")
	st.fill_box_g(Vector3i(27, -7, 101), Vector3i(85, -1, 101), &"sandstone_dark")
	st.fill_box_g(Vector3i(27, -7, 51), Vector3i(27, -1, 101), &"sandstone_dark")
	st.fill_box_g(Vector3i(85, -7, 51), Vector3i(85, -1, 101), &"sandstone_dark")
	# Turquoise tile waterline rim
	st.fill_box_g(Vector3i(26, 0, 50), Vector3i(86, 2, 51), &"sandstone")
	st.fill_box_g(Vector3i(26, 0, 100), Vector3i(86, 2, 102), &"sandstone")
	st.fill_box_g(Vector3i(26, 0, 50), Vector3i(28, 2, 102), &"sandstone")
	st.fill_box_g(Vector3i(84, 0, 50), Vector3i(86, 2, 102), &"sandstone")
	st.fill_box_g(Vector3i(27, 2, 51), Vector3i(85, 2, 51), &"turquoise_tile")
	st.fill_box_g(Vector3i(27, 2, 101), Vector3i(85, 2, 101), &"turquoise_tile")
	# Stepped Stone Water-Stairs descending into the cool Qanat pool from the East side (x=72..83)
	for step_i in range(6):
		var sx := 83 - step_i * 2
		var sy := -1 - step_i
		st.fill_box_g(Vector3i(sx - 1, -7, 66), Vector3i(sx, sy, 86), &"sandstone")
	# Fill Crystalline Turquoise Qanat Water Pool (y=-7..-3) with sparkling ripples!
	for y in range(-7, -2):
		for z in range(52, 100):
			for x in range(28, 74):
				st.put_g(x, y, z, &"qanat_water")
	for z in range(54, 98, 4):
		for x in range(30, 72, 6):
			st.put_g(x, -3, z, &"water_shimmer", 0)
	# Subterranean Qanat Aqueduct Inflow Arch on North cistern wall feeding cool mountain water!
	st.fill_box_g(Vector3i(48, -2, 50), Vector3i(64, 14, 53), &"sandstone")
	_carve_pointed_arch_z(st, 56, -7, 3, 10, 6, 50, 53)
	st.fill_box_g(Vector3i(50, -7, 49), Vector3i(62, -2, 52), &"qanat_water")
	st.fill_box_g(Vector3i(52, -2, 52), Vector3i(60, -2, 54), &"water_shimmer")

	# 2. Towering Louvered Sandstone BADGIR WINDCATCHER TOWER & Vaulted Cooling Dome (x=38..78, z=12..48, y=0..86!)
	# Vaulted domed cistern pavilion base (`y=0..30`)
	st.fill_box_g(Vector3i(36, 0, 14), Vector3i(78, 28, 48), &"sandstone")
	_carve_pointed_arch_z(st, 57, 0, 14, 24, 13, 44, 49)
	# Cool shaded interior chamber behind the pointed arch
	st.fill_box_g(Vector3i(42, 0, 20), Vector3i(72, 23, 45), &"sandstone_dark")
	for y in range(0, 22):
		for z in range(22, 46):
			for x in range(44, 70):
				st.put_w(st.wp(x, y, z), 0)
	st.fill_box_g(Vector3i(46, 0, 24), Vector3i(68, 0, 44), &"qanat_water")
	_stamp_hanging_lantern(st, 57, 24, 16, 36)
	# Flanking whitewashed adobe half-dome & turquoise-tiled spandrel
	st.ell_g(Vector3(57, 29, 34), Vector3(17.0, 10.5, 14.0), &"adobe_plaster")
	st.fill_box_g(Vector3i(36, 26, 48), Vector3i(78, 28, 48), &"turquoise_tile")
	st.fill_box_g(Vector3i(36, 24, 48), Vector3i(78, 25, 48), &"cobalt_tile")

	# Iconic Tall Rectangular Persianate BADGIR Windcatcher Shaft (x=42..72, z=14..32, rising y=28..84!)
	st.fill_box_g(Vector3i(42, 28, 14), Vector3i(72, 82, 32), &"sandstone")
	# Turquoise & Cobalt tiled architectural collar band at y=50..53 and cornice at y=79..81
	st.fill_box_g(Vector3i(41, 50, 13), Vector3i(73, 52, 33), &"turquoise_tile")
	st.fill_box_g(Vector3i(41, 53, 13), Vector3i(73, 53, 33), &"cobalt_tile")
	st.fill_box_g(Vector3i(41, 79, 13), Vector3i(73, 81, 33), &"turquoise_tile")
	st.fill_box_g(Vector3i(40, 82, 12), Vector3i(74, 84, 34), &"sandstone")
	# 5 Deep Vertical Louvered Air-Intake Channels (catching cool desert breezes down onto the Qanat water!)
	for lx: int in [46, 51, 57, 63, 68]:
		st.fill_box_g(Vector3i(lx - 1, 56, 26), Vector3i(lx + 1, 77, 32), &"drock")
		# Carve outer wind-scoop opening while backing with shadowed shaft
		for y in range(56, 78):
			for x in range(lx - 1, lx + 2):
				st.put_w(st.wp(x, y, 32), 0)
				st.put_w(st.wp(x, y, 31), 0)
		# Pointed mini-arch top inside each windcatcher louver!
		st.put_g(lx - 1, 77, 32, &"sandstone", 0)
		st.put_g(lx + 1, 77, 32, &"sandstone", 0)
	# Side ventilation louvers on East & West faces
	for lz: int in [19, 25]:
		for y in range(56, 77):
			for z in range(lz - 1, lz + 2):
				st.put_w(st.wp(42, y, z), 0)
				st.put_w(st.wp(72, y, z), 0)
	# Authentic protruding cedar timber scaffolding poles embedded into solid Badgir masonry fins!
	for py: int in [42, 60, 74]:
		for px: int in [43, 54, 60, 71]:
			st.fill_box_g(Vector3i(px, py, 31), Vector3i(px, py, 35), &"cedar", 1)
	# Crenellated Badgir crown parapet
	for x in range(40, 75, 4):
		st.fill_box_g(Vector3i(x, 85, 12), Vector3i(x + 1, 87, 14), &"sandstone")
		st.fill_box_g(Vector3i(x, 85, 32), Vector3i(x + 1, 87, 34), &"sandstone")

	# 3. Three Swaying-Silhouette Date Palms Loaded with Golden-Amber Dates!
	_stamp_date_palm(st, 20, 46, 38, 6, 4)
	_stamp_date_palm(st, 118, 36, 42, -7, 5)
	_stamp_date_palm(st, 120, 92, 32, -5, -4)

	# 4. Striped Woven Sun-Canopy Pavilion (§3.4 matte!), Cooling Amphorae & Travelers' Rest Rugs (x=90..124, z=54..84)
	for cx: int in [92, 122]:
		for cz: int in [56, 82]:
			st.fill_box_g(Vector3i(cx, 0, cz), Vector3i(cx + 1, 22, cz + 1), &"cedar", 0)
	# Sloped striped matte woven canopy roof (alternating canvas cream & indigo/crimson stripes, §3.4!)
	for z in range(55, 84):
		var y_can := 22 + (84 - z) / 8
		for x in range(91, 124):
			var stripe := ((x - 91) / 3) % 3
			var cg: StringName = &"canvas" if stripe == 0 else (&"silk_indigo" if stripe == 1 else &"silk_crimson")
			st.put_g(x, y_can, z, cg, 0)
			if x == 91 or x == 123 or z == 55 or z == 83:
				st.put_g(x, y_can - 1, z, &"silk_gold", 0)
				st.put_g(x, y_can - 2, z, &"silk_gold", 1)
	# Woven rest carpet, cushions & clustered terracotta water cooling amphorae beneath canopy!
	st.fill_box_g(Vector3i(96, 0, 62), Vector3i(118, 0, 78), &"carpet_crimson")
	st.fill_box_g(Vector3i(98, 0, 64), Vector3i(116, 0, 76), &"silk_indigo")
	st.fill_box_g(Vector3i(100, 1, 66), Vector3i(104, 2, 72), &"silk_gold")
	st.fill_box_g(Vector3i(112, 1, 66), Vector3i(116, 2, 72), &"silk_crimson")
	# Brass tea ewer & tray
	st.fill_box_g(Vector3i(106, 1, 69), Vector3i(109, 1, 72), &"brass", 0)
	st.fill_box_g(Vector3i(107, 2, 70), Vector3i(108, 4, 71), &"gold", 0)
	# Clustered clay evaporative cooling amphorae beside the Qanat stairs!
	_stamp_amphora(st, 92, 0, 92)
	_stamp_amphora(st, 100, 0, 95)
	_stamp_amphora(st, 96, 0, 102)
	_stamp_amphora(st, 20, 0, 88)

	# 5. Oasis Caravanserai 100% RoT Heraldic Standard
	_stamp_heraldic_standard(st, 14, 18, 42, 1)

	st.door_world_pos = st.wp(56, 0, 108)
	st.anchors["badgir_tower"] = st.wp(57, 65, 24)
	st.anchors["qanat_cistern"] = st.wp(52, -3, 74)
	st.anchors["sun_canopy"] = st.wp(107, 4, 70)


# ==============================================================================
# Diorama 3: `desert_astrolabe_night_camel_camp`
# ==============================================================================

static func _build_astrolabe_night_camp(st: _CaravanseraiBuildState) -> void:
	# Twilight golden-ochre erg desert floor & sculpted rolling wind-carved dune ridge!
	st.fill_ground_pad(&"dune_night", &"drock")
	for z in range(0, 116):
		for x in range(0, 136):
			# Sweeping crescent dune ridge across the northern backdrop (z=0..46), sloping smoothly to camp basin!
			var h := 0
			if z < 44:
				var crest := 20.0 + 9.0 * sin(float(x) * 0.045)
				var dz := absf(float(z) - crest)
				h = maxi(0, roundi(12.0 - dz * 0.55))
			elif x < 18 or x > 118:
				var edge_d := mini(x, 135 - x)
				h = maxi(0, 6 - edge_d / 3)
			if h > 0:
				for y in range(0, h):
					st.put_g(x, y, z, &"dune_sand" if y >= h - 2 else &"dune_night")
			elif ((x + z) & 3) == 0:
				st.put_g(x, -1, z, &"dune_sand", 1)

	# 1. Glowing Amber Twilight Camp-Brazier (Central Warm Focus x=58..68, z=62..72)
	var bcx := 63
	var bcz := 67
	# Stone fire-ring & wrought-iron tripod
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var r2 := dx * dx + dz * dz
			if r2 >= 14 and r2 <= 25:
				st.fill_box_g(Vector3i(bcx + dx, 0, bcz + dz), Vector3i(bcx + dx, 1, bcz + dz), &"sandstone_dark")
	# Iron brazier bowl supported on 3 sturdy grounded legs
	for leg: Vector3i in [Vector3i(-3, 0, -2), Vector3i(3, 0, -2), Vector3i(0, 0, 3)]:
		st.line6_g(Vector3i(bcx + leg.x, 0, bcz + leg.z), Vector3i(bcx + leg.x / 2, 4, bcz + leg.z / 2), &"iron", 0)
	st.ell_g(Vector3(bcx, 4.5, bcz), Vector3(3.8, 2.2, 3.8), &"brass")
	# Blazing amber coals & rising flame tip!
	st.ell_g(Vector3(bcx, 6.2, bcz), Vector3(2.8, 2.0, 2.8), &"brazier_ember")
	st.fill_box_g(Vector3i(bcx - 1, 7, bcz - 1), Vector3i(bcx + 1, 9, bcz + 1), &"brazier_ember", 2)
	st.put_g(bcx, 10, bcz, &"lantern_warm", 0)
	st.add_light(Vector3(st.wp(bcx, 10, bcz)), &"BRAZIER", 2.8, 24.0)

	# 2. Star-Navigator Sighting the Pole-Star with Gilded BRASS PLANISPHERIC ASTROLABE (x=36..58, z=36..58!)
	# Carved sandstone & brass astronomical tripod sighting stand on the high central-left dune crest
	var ax := 44
	var az := 46
	var base_y := 0
	for y in range(20, -1, -1):
		if st.vol.get_voxel(st.wp(ax, y, az).x, st.wp(ax, y, az).y, st.wp(ax, y, az).z) != 0:
			base_y = y + 1
			break
	# Sturdy grounded brass tripod & cedar plinth
	st.fill_box_g(Vector3i(ax - 4, 0, az - 4), Vector3i(ax + 4, base_y + 1, az + 4), &"sandstone")
	st.line6_g(Vector3i(ax - 3, base_y + 1, az - 3), Vector3i(ax, base_y + 11, az), &"cedar", 0)
	st.line6_g(Vector3i(ax + 3, base_y + 1, az - 3), Vector3i(ax, base_y + 11, az), &"cedar", 0)
	st.line6_g(Vector3i(ax, base_y + 1, az + 3), Vector3i(ax, base_y + 11, az), &"cedar", 0)
	st.fill_box_g(Vector3i(ax - 1, base_y + 10, az - 1), Vector3i(ax + 1, base_y + 12, az + 1), &"brass", 0)

	# Monumental Gilded Planispheric Brass Astrolabe Wheel (radius 8 voxels, glowing star pointers!)
	var acy := base_y + 20
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			var r2 := dx * dx + dy * dy
			if r2 >= 46 and r2 <= 66:
				# Outer graduated brass mater degree ring
				st.put_g(ax + dx, acy + dy, az, &"brass", (dx + dy) & 1)
				st.put_g(ax + dx, acy + dy, az + 1, &"gold", 0)
			elif r2 >= 16 and r2 <= 26:
				# Full 360-degree ecliptic star-rete zodiac circle (6-connected to all 4 meridian cross-bars!)
				st.put_g(ax + dx, acy + dy, az, &"gold", 1)
	# Central meridian cross-bars, throne suspension ring & tilted alidade star-sighting rule!
	st.fill_box_g(Vector3i(ax, acy - 8, az), Vector3i(ax, acy + 10, az), &"brass", 0)
	st.fill_box_g(Vector3i(ax - 8, acy, az), Vector3i(ax + 8, acy, az), &"brass", 0)
	st.line6_g(Vector3i(ax - 7, acy - 5, az + 1), Vector3i(ax + 7, acy + 5, az + 1), &"gold", 1)
	st.put_g(ax + 7, acy + 5, az + 1, &"star_glint", 0)
	st.put_g(ax, acy + 10, az, &"star_glint", 0)
	st.put_g(ax, acy, az + 1, &"star_glint", 1)
	st.add_light(Vector3(st.wp(ax, acy + 4, az + 3)), &"ASTROLABE", 1.3, 12.0)

	# Sculpted Robed Silk-Road Star-Navigator Standing beside Astrolabe (x=54, z=50)
	var nx := 54
	var nz := 50
	st.fill_box_g(Vector3i(nx - 2, 0, nz - 2), Vector3i(nx + 2, 11, nz + 2), &"silk_indigo")
	st.fill_box_g(Vector3i(nx - 2, 5, nz - 2), Vector3i(nx + 2, 6, nz + 2), &"silk_gold")
	st.fill_box_g(Vector3i(nx - 2, 12, nz - 1), Vector3i(nx + 2, 16, nz + 1), &"silk_crimson")
	# Extended arm reaching toward the brass astrolabe sighting alidade
	st.line6_g(Vector3i(nx - 2, 14, nz), Vector3i(ax + 4, acy - 4, az + 1), &"silk_indigo")
	# Head & wound cream silk desert turban (§3.4 matte)
	st.fill_box_g(Vector3i(nx - 1, 17, nz - 1), Vector3i(nx + 1, 19, nz + 1), &"skin_warm")
	st.ell_g(Vector3(nx, 21.0, nz), Vector3(2.5, 1.8, 2.5), &"canvas")
	st.put_g(nx, 21, nz + 2, &"gold", 0)

	# 3. Striped Nomadic Silk Pavilion Tent (§3.4 matte!) with Open Entrance & Strapped Leather Waterskins (x=80..120, z=26..64)
	var tcx := 100
	var tcz := 45
	# Central cedar pavilion pole crowned with gold finial
	st.fill_box_g(Vector3i(tcx, 0, tcz), Vector3i(tcx + 1, 34, tcz + 1), &"cedar", 0)
	st.fill_box_g(Vector3i(tcx, 35, tcz), Vector3i(tcx + 1, 37, tcz + 1), &"gold", 0)
	# Corner tent posts
	for tx: int in [82, 118]:
		for tz: int in [28, 62]:
			st.fill_box_g(Vector3i(tx, 0, tz), Vector3i(tx, 16, tz), &"cedar", 1)
	# Striped Matte Silk Tent Walls (open front flap facing camp-brazier at +Z/SW!)
	for y in range(0, 17):
		for x in range(82, 119):
			var wg: StringName = &"silk_crimson" if ((x / 3) % 2 == 0) else &"canvas"
			st.put_g(x, y, 28, wg, 0)
			if x < 92 or x > 108:
				st.put_g(x, y, 62, wg, 0)
		for z in range(28, 63):
			var wg2: StringName = &"silk_gold" if ((z / 3) % 2 == 0) else &"silk_crimson"
			st.put_g(82, y, z, wg2, 0)
			st.put_g(118, y, z, wg2, 0)
	# Sweeping Conical Striped Silk Tent Roof (y=16..34, strictly 6-connected!)
	for r in range(0, 19):
		var ry := 34 - r
		var rad_x := r + 1
		var rad_z := r + 1
		for dz in range(-rad_z, rad_z + 1):
			for dx in range(-rad_x, rad_x + 1):
				if maxi(absi(dx), absi(dz)) >= rad_x - 1:
					var stripe_i := (absi(dx) + absi(dz)) % 4
					var rg: StringName = &"silk_crimson" if stripe_i < 2 else (&"canvas" if stripe_i == 2 else &"silk_gold")
					st.put_g(tcx + dx, ry, tcz + dz, rg, 0)
	# Tent guy-ropes from corner eaves down to grounded wooden pegs (6-connected!)
	st.line6_g(Vector3i(82, 15, 62), Vector3i(75, 0, 68), &"rope")
	st.line6_g(Vector3i(118, 15, 62), Vector3i(124, 0, 68), &"rope")
	# Woven camp rug, glowing tent lantern & stacked STRAPPED LEATHER WATERSKINS inside open tent!
	st.fill_box_g(Vector3i(88, 0, 36), Vector3i(112, 0, 62), &"carpet_crimson")
	st.fill_box_g(Vector3i(91, 0, 40), Vector3i(109, 0, 58), &"silk_indigo")
	_stamp_hanging_lantern(st, tcx, 32, 15, 58)
	# Strapped leather waterskins rack beside tent doorway (x=86..94, z=66..72)
	for ws_i in range(3):
		var wx := 86 + ws_i * 4
		st.ell_g(Vector3(wx, 2.5, 68), Vector3(1.8, 2.4, 2.4), &"leather")
		st.put_g(wx, 5, 68, &"rope", 0)
		st.put_g(wx, 0, 68, &"leather", 2)

	# 4. Two Tethered Saddle-Camels tied by 6-connected Rope to Grounded Cedar Hitching Posts!
	_stamp_bactrian_camel(st, 30, 86, 1, false, &"silk_gold", true)
	st.fill_box_g(Vector3i(48, 0, 86), Vector3i(49, 10, 87), &"cedar", 0)
	st.line6_g(Vector3i(43, 19, 86), Vector3i(48, 9, 86), &"rope")

	_stamp_bactrian_camel(st, 102, 92, -1, true, &"silk_indigo", true)
	st.fill_box_g(Vector3i(84, 0, 92), Vector3i(85, 8, 93), &"cedar", 0)
	st.line6_g(Vector3i(88, 14, 92), Vector3i(85, 7, 92), &"rope")

	# 5. Camp Heraldic Pennon Standard
	_stamp_heraldic_standard(st, 18, 30, 38, 1)

	st.door_world_pos = st.wp(68, 0, 108)
	st.anchors["brazier"] = st.wp(bcx, 7, bcz)
	st.anchors["astrolabe"] = st.wp(ax, acy, az)
	st.anchors["silk_tent"] = st.wp(tcx, 12, tcz)


# ==============================================================================
# Diorama 4: `hawala_moneychangers_silk_bazaar`
# ==============================================================================

static func _build_hawala_silk_bazaar(st: _CaravanseraiBuildState) -> void:
	# Polished desert flagstone & mosaic bazaar floor
	st.fill_ground_pad(&"flagstone", &"drock")
	st.fill_box_g(Vector3i(24, -1, 24), Vector3i(108, -1, 96), &"carpet_crimson")
	st.fill_box_g(Vector3i(28, -1, 28), Vector3i(104, -1, 92), &"silk_indigo")
	st.fill_box_g(Vector3i(32, -1, 32), Vector3i(100, -1, 88), &"flagstone")

	# 1. Vaulted Stone Silk-Road Bazaar Alcove (Back & Side Masonry Walls + 3 Pointed Cobalt-Tiled Arches!)
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(125, 58, 16), &"sandstone")
	st.fill_box_g(Vector3i(6, 0, 8), Vector3i(14, 54, 98), &"sandstone")
	st.fill_box_g(Vector3i(117, 0, 8), Vector3i(125, 54, 98), &"sandstone")
	# Vaulted roof canopy over rear half (z=8..54) leaving front cutaway wide open to camera!
	st.fill_box_g(Vector3i(6, 52, 8), Vector3i(125, 58, 54), &"sandstone")
	st.fill_box_g(Vector3i(6, 52, 54), Vector3i(125, 56, 55), &"cobalt_tile")
	st.fill_box_g(Vector3i(6, 57, 54), Vector3i(125, 58, 55), &"turquoise_tile")
	# 3 Dramatic Pointed Stone Bazaar Arches inset into the back wall (cobalt & gold tile spandrels!)
	for acx: int in [32, 66, 100]:
		st.fill_box_g(Vector3i(acx - 14, 6, 16), Vector3i(acx + 14, 46, 17), &"cobalt_tile")
		st.fill_box_g(Vector3i(acx - 12, 8, 17), Vector3i(acx + 12, 44, 17), &"turquoise_tile")
		_carve_pointed_arch_z(st, acx, 0, 24, 40, 10, 13, 18)
		st.fill_box_g(Vector3i(acx - 10, 0, 12), Vector3i(acx + 10, 42, 12), &"sandstone_dark")
		_stamp_hanging_lantern(st, acx, 51, 36, 46)
	# Twin Shallow Whitewashed Bazaar Cupolas crowning the roof
	st.ell_g(Vector3(44, 60, 30), Vector3(14.0, 9.0, 14.0), &"adobe_plaster")
	st.ell_g(Vector3(88, 60, 30), Vector3(14.0, 9.0, 14.0), &"adobe_plaster")
	st.fill_box_g(Vector3i(44, 69, 30), Vector3i(44, 72, 30), &"gold")
	st.fill_box_g(Vector3i(88, 69, 30), Vector3i(88, 72, 30), &"gold")

	# 2. HERO CENTERPIECE: Carved Cedar Hawala Moneychanger's Banking Table (x=42..90, z=54..78)!
	for lx: int in [44, 88]:
		for lz: int in [56, 76]:
			st.fill_box_g(Vector3i(lx - 1, 0, lz - 1), Vector3i(lx + 1, 14, lz + 1), &"cedar", 0)
	st.fill_box_g(Vector3i(42, 14, 54), Vector3i(90, 16, 78), &"cedar", 1)
	# Matte Indigo & Gold Woven Banking Table Runner (§3.4!)
	st.fill_box_g(Vector3i(46, 17, 56), Vector3i(86, 17, 76), &"silk_indigo")
	st.fill_box_g(Vector3i(46, 17, 56), Vector3i(86, 17, 57), &"silk_gold")
	st.fill_box_g(Vector3i(46, 17, 75), Vector3i(86, 17, 76), &"silk_gold")

	# Gleaming BRASS BALANCE SCALES on Left of Banking Table (x=54, z=66)
	st.fill_box_g(Vector3i(52, 18, 64), Vector3i(56, 19, 68), &"brass", 0)
	st.fill_box_g(Vector3i(54, 19, 66), Vector3i(54, 33, 66), &"brass", 1)
	st.fill_box_g(Vector3i(46, 32, 66), Vector3i(62, 32, 66), &"gold", 0)
	# Twin hanging scale pans (6-connected brass chains down to trays heaped with gold florins!)
	for px: int in [47, 61]:
		st.line6_g(Vector3i(px, 32, 66), Vector3i(px, 24, 66), &"brass", 2)
		st.fill_box_g(Vector3i(px - 2, 23, 64), Vector3i(px + 2, 24, 68), &"brass", 1)
		st.fill_box_g(Vector3i(px - 1, 25, 65), Vector3i(px + 1, 26, 67), &"gold", 0)

	# Unrolled Wax-Sealed HAWALA BILL-OF-EXCHANGE LEDGER & Crimson Counter-Seals (x=68..84, z=60..73)!
	st.fill_box_g(Vector3i(67, 18, 59), Vector3i(85, 18, 73), &"parchment", 0)
	# Rolled scroll tubes at top & bottom of parchment
	st.fill_box_g(Vector3i(67, 19, 59), Vector3i(85, 20, 60), &"parchment", 1)
	st.fill_box_g(Vector3i(67, 19, 72), Vector3i(85, 20, 73), &"parchment", 1)
	# Calligraphic ink lines & prominent Crimson Wax Hawala Counter-Seal!
	for lz: int in [63, 66, 69]:
		st.fill_box_g(Vector3i(70, 19, lz), Vector3i(79, 19, lz), &"cedar", 3)
	st.fill_box_g(Vector3i(80, 19, 66), Vector3i(83, 20, 69), &"wax_crimson", 0)
	st.put_g(81, 21, 67, &"gold", 0)  # Signet impression glint!
	# Brass inkwell & quill beside ledger
	st.fill_box_g(Vector3i(65, 18, 60), Vector3i(66, 20, 61), &"brass", 0)

	# Heavy IRON-BANDED SYNDICATE STRONGBOX brimming with gold coins (grounded beside table x=56..76, z=84..96)!
	st.fill_box_g(Vector3i(56, 0, 84), Vector3i(76, 11, 96), &"cedar", 2)
	for ix: int in [56, 62, 70, 76]:
		st.fill_box_g(Vector3i(ix, 0, 84), Vector3i(ix, 11, 96), &"iron", 0)
	st.fill_box_g(Vector3i(56, 11, 84), Vector3i(76, 11, 96), &"iron", 1)
	# Open propped lid exposing heaped gold bullion coins!
	st.fill_box_g(Vector3i(56, 12, 84), Vector3i(76, 20, 86), &"cedar", 0)
	st.fill_box_g(Vector3i(58, 10, 86), Vector3i(74, 13, 94), &"gold", 0)
	st.fill_box_g(Vector3i(60, 13, 88), Vector3i(72, 14, 92), &"gold", 1)

	# 3. Shimmering Rolled DAMASK SILK BOLT Racks (West Wing x=16..36, z=24..84, §3.4 matte!)
	st.fill_box_g(Vector3i(16, 0, 24), Vector3i(34, 4, 82), &"plank")
	st.fill_box_g(Vector3i(16, 4, 24), Vector3i(26, 10, 82), &"plank")
	var silk_groups: Array[StringName] = [&"silk_crimson", &"silk_indigo", &"silk_gold", &"silk_emerald"]
	for i in range(6):
		var bz := 28 + i * 9
		var sg1: StringName = silk_groups[i % 4]
		var sg2: StringName = silk_groups[(i + 2) % 4]
		# Lower rolled silk bolts
		st.fill_box_g(Vector3i(27, 5, bz - 2), Vector3i(33, 9, bz + 2), sg1)
		st.fill_box_g(Vector3i(29, 5, bz - 2), Vector3i(31, 9, bz + 2), &"silk_gold")
		# Upper stacked silk bolts
		st.fill_box_g(Vector3i(17, 11, bz - 2), Vector3i(25, 16, bz + 2), sg2)
		st.fill_box_g(Vector3i(20, 11, bz - 2), Vector3i(22, 16, bz + 2), &"canvas")

	# 4. Cobalt Lapis-Lazuli, Glazed Porcelain & Crimson Saffron Display Crates (East Wing x=96..116, z=24..88)
	# Crate 1: Deep Blue Badakhshan Cobalt Lapis-Lazuli Ore Chunks!
	st.fill_box_g(Vector3i(96, 0, 28), Vector3i(114, 10, 46), &"plank")
	st.fill_box_g(Vector3i(98, 8, 30), Vector3i(112, 14, 44), &"lapis_ore")
	st.ell_g(Vector3(105, 14, 37), Vector3(5.5, 3.2, 5.5), &"lapis_ore")
	# Crate 2: Blue-and-White Glazed Porcelain Ewers & Urns!
	st.fill_box_g(Vector3i(96, 0, 50), Vector3i(114, 10, 68), &"plank")
	for px: int in [101, 109]:
		for pz: int in [55, 63]:
			st.ell_g(Vector3(px, 14, pz), Vector3(2.8, 3.5, 2.8), &"porcelain_white")
			st.fill_box_g(Vector3i(px - 2, 13, pz - 2), Vector3i(px + 2, 14, pz + 2), &"cobalt_tile")
			st.fill_box_g(Vector3i(px - 1, 17, pz - 1), Vector3i(px + 1, 20, pz + 1), &"porcelain_white")
	# Crate 3: Levant Crimson Saffron & Spice Chests!
	st.fill_box_g(Vector3i(96, 0, 72), Vector3i(114, 10, 88), &"cedar", 1)
	st.ell_g(Vector3(105, 12, 80), Vector3(6.2, 3.5, 5.5), &"saffron_spice")
	st.fill_box_g(Vector3i(102, 14, 78), Vector3i(108, 16, 82), &"saffron_spice", 1)

	# 5. Merchant Syndicate 100% RoT Heraldic Standard
	_stamp_heraldic_standard(st, 22, 92, 42, 1)

	st.door_world_pos = st.wp(66, 0, 104)
	st.anchors["banking_table"] = st.wp(66, 18, 66)
	st.anchors["strongbox"] = st.wp(66, 12, 90)
	st.anchors["silk_racks"] = st.wp(24, 10, 54)


# ==============================================================================
# 4-Way Cardinal Rotation & Blit Engine (Identical Counts + 4/4 Unique Hashes)
# ==============================================================================

static func _rot_local_pt(p: Vector3i, canon_lot: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, canon_lot.x - 1 - p.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(canon_lot.x - 1 - p.x, p.y, canon_lot.z - 1 - p.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(canon_lot.z - 1 - p.z, p.y, p.x)
	return p


static func _rot_world_pt(wp_v: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var lp := wp_v - s_origin
	var rp := _rot_local_pt(lp, canon_lot, facing)
	return d_origin + rp


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	if facing == Vector3i(-1, 0, 0):
		return Vector3i(-d.z, d.y, d.x)
	return d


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


# ==============================================================================
# Internal Build State Helper
# ==============================================================================

class _CaravanseraiBuildState:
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
		var g: StringName = group if pal.groups.has(group) else &"sandstone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = int(arr[clampi(idx, 0, arr.size() - 1)]) if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func shade_for(n: Vector3, group: StringName) -> int:
		var g: StringName = group if pal.groups.has(group) else &"sandstone"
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

	func fill_ground_pad(surface_group := &"dune_sand", sub_group := &"drock") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"dune_sand"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"drock"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 6.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LANTERN", energy := 2.0, rng := 14.0) -> void:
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
			"palette_audit": CaravanseraiVoxelBuilder.audit_palette(pal),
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
		res["hash"] = CaravanseraiVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
