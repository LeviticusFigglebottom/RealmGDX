class_name UnderworldVoxelBuilder
extends RefCounted
## Deterministic 3D Voxel Builder for Underworld Thieves' Guilds, Smuggling Coves,
## Fences' Cellars & Noble Vault Heist Chambers natively inside `game/people/underworld/`.
##
## Exact 4 atmospheric medieval underworld voxel dioramas (1/16 m voxel scale, 4-way facing):
##   1. `sewer_thieves_den`         — Vaulted moss-stained brick cistern archway over dark canal
##                                    water, rope-bridge plank catwalk, hooded wall lanterns,
##                                    chalk thieves'-cant marks, lockpick training chest, bounty
##                                    board & live HeraldryGenerator stolen noble banner.
##   2. `smugglers_sea_cave`        — Dark basalt sea-grotto ledge above lapping emerald-dark
##                                    tidewater, moored tarred skiff loaded with banded silk bolts
##                                    & iron-hooped brandy casks, hooded signal-lantern beacon,
##                                    block-and-tackle hoist crane & stolen naval pennant.
##   3. `fences_backroom_cellar`    — Candlelit stone cellar behind an ajar false wine-rack door,
##                                    jeweler's melting crucible & wax-seal forgery bench, shelves
##                                    of hot silver chalices/crowns/tapestries, iron strongbox &
##                                    live HeraldryGenerator stolen house crest banner.
##   4. `noble_vault_heist_chamber` — Checkerboard marble & obsidian gallery with inlaid brass
##                                    pressure-plate flagstones, gilded wrought-iron vault grille,
##                                    matte crimson velvet reliquary plinth holding a Royal Signet
##                                    Crown, live HeraldryGenerator royal banner & Nightwatch lantern.
##
## Guarantees:
##   - 0 floating voxels (every solid voxel 6-connected to grounded pad y <= origin.y - 1)
##   - 0 lot overflow (strictly bounded within lot extents horizontally & vertically)
##   - 4-way cardinal facing (`+Z`, `+X`, `-Z`, `-X`) with exact anchor/light/waypoint transforms
##   - Compact 8-bit `VoxelPalette` strictly < 255 entries (~172 entries)
##   - Matte non-swaying cloth (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, roughness >= 0.85,
##     metallic = 0.0 per STYLE_RULES §3.4)
##   - 100% deterministic via `VoxelVolume.hash3` & `RealmRng` (ZERO raw RNG, ZERO singletons).

const ALL_DIORAMAS: Array[StringName] = [
	&"sewer_thieves_den",
	&"smugglers_sea_cave",
	&"fences_backroom_cellar",
	&"noble_vault_heist_chamber",
]

const ALL_ASSEMBLIES: Array[StringName] = ALL_DIORAMAS

const LOT_SIZES := {
	&"sewer_thieves_den":         Vector3i(120, 76, 104),
	&"smugglers_sea_cave":        Vector3i(124, 76, 108),
	&"fences_backroom_cellar":    Vector3i(116, 74, 100),
	&"noble_vault_heist_chamber": Vector3i(120, 76, 104),
}

const DEFAULT_BIOME := {
	&"sewer_thieves_den":         &"underdeep",
	&"smugglers_sea_cave":        &"lakeland",
	&"fences_backroom_cellar":    &"temperate_meadow",
	&"noble_vault_heist_chamber": &"temperate_meadow",
}

const GROUND_PAD_DEPTH := 10
const CLOTH_ROUGHNESS := 0.92  # Matches shaders/voxel.gdshader fragment() ROUGHNESS >= 0.85
const CLOTH_METALLIC := 0.0    # Matches STYLE_RULES §3.4 metallic == 0.0

## Every cloth, banner, velvet, silk, tapestry & rope group strictly audited for STYLE_RULES §3.4
## (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`, `metallic == 0.0`).
const CLOTH_GROUPS: Array[StringName] = [
	&"canvas",
	&"rope",
	&"velvet_crimson",
	&"velvet_midnight",
	&"silk_teal",
	&"silk_plum",
	&"banner_gold",
	&"parchment",
	&"her_or",
	&"her_argent",
	&"her_gules",
	&"her_azure",
	&"her_vert",
	&"her_sable",
	&"her_purpure",
	&"her_fringe",
]

## Curated atmospheric underworld, smuggling cove, fence cellar & noble vault palette (~170 entries < 255).
const _UNDERWORLD_PALETTE_GROUPS := [
	# Damp sewer bricks, wet basalt, ashlar, flagstones, marble & obsidian
	[&"sewer_brick",    ["#6e3e30", "#5a3226", "#7e4a38", "#48281e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wet_brick",      ["#4a3028", "#3c2620", "#583a30"],            0.0, false, VoxelPalette.Surface.SEEP],
	[&"dstone",         ["#444240", "#52504c", "#353331", "#5e5a54"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",         ["#8c867c", "#7a746c", "#68635c", "#9c968b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",         ["#282624", "#1e1c1a"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"basalt",         ["#282c32", "#343940", "#1e2126", "#424852"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"wet_basalt",     ["#1e262c", "#28323a", "#161d22"],            0.0, false, VoxelPalette.Surface.SEEP],
	[&"slate_flag",     ["#383d46", "#464c56", "#2c3038", "#545b66"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"marble_white",   ["#ebe4d6", "#dcd4c4", "#f5f0e6", "#cabfae"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"obsidian",       ["#161820", "#222532", "#2d3142", "#0f1016"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"chalk_mark",     ["#f2ede0", "#dfd8c8"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"moss",           ["#2c5224", "#3a662e", "#1e3d18", "#487838"], 0.0, false, VoxelPalette.Surface.GRASS],

	# Canal water, dark sea-cave tidewater, lantern water reflections & seafoam
	[&"canal_water",    ["#122424", "#18302e", "#0e1c1c", "#203d3a"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_water",      ["#102836", "#163648", "#0c1e2a", "#1e465c"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"sea_foam",       ["#8ab0b8", "#b2d0d6", "#648a94"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"water_reflect",  ["#785c28", "#a87e34", "#4a3c20"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Tarred skiff timber, weathered oak, walnut cellar racks & crates
	[&"tarred_oak",     ["#261e1a", "#342822", "#1a1411", "#42342c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",           ["#3e2a1c", "#302015", "#22160e", "#4e3624"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"oak",            ["#6b4a2c", "#583c24", "#7e5834", "#48301c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",          ["#845e38", "#704e2e", "#966c42", "#5e4024"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut",         ["#543220", "#422618", "#663e28", "#321c11"], 0.0, false, VoxelPalette.Surface.WOOD],

	# Vault iron, steel picks, burnished brass, silver chalices & royal gold
	[&"iron",           ["#30343c", "#444a54", "#202328", "#58606c"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",          ["#828c98", "#a8b2be", "#5c6470"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"silver",         ["#cfd6de", "#ebf0f5", "#9ea6b0"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#a87e28", "#d2a43c", "#f0c862", "#785818"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",           ["#d8a824", "#f8d048", "#fff092", "#9e7412"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",         ["#b8683a", "#94502a", "#d4804e"],            0.0, false, VoxelPalette.Surface.METAL],

	# Wine bottles, jewels, wax seals & beeswax tapers
	[&"bottle_green",   ["#1e482c", "#2c643c", "#14321e"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"wax_crimson",    ["#b81c22", "#e22e36", "#7a1014"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"beeswax",        ["#f2e4bc", "#dec894", "#faf4da"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"ruby_gem",       ["#cc1c2e", "#f2384c", "#88101c"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"sapphire_gem",   ["#2052b8", "#3a76e8", "#12347a"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"emerald_gem",    ["#1e8c4c", "#34b86c", "#125c30"],            0.0, false, VoxelPalette.Surface.GLASS],

	# Strictly Matte Non-Swaying Cloth, Velvet, Silk, Rope, Parchment & Banners (STYLE_RULES §3.4)
	[&"canvas",         ["#c8bc9c", "#b6aa8a", "#d6cbab"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",           ["#a88e5e", "#8e764c", "#74603c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_crimson", ["#8e1620", "#b6222e", "#5e0c14", "#cc323c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_midnight",["#1a2238", "#283454", "#101624"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"silk_teal",      ["#206a6c", "#2e888a", "#144a4c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"silk_plum",      ["#682458", "#883474", "#46163a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",    ["#d6a630", "#f0c858", "#9c741a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",      ["#efe2c2", "#ddd0aa", "#f8f0d8"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# All 7 canonical HeraldryGenerator tincture cloth groups + fringe (strictly matte non-swaying CLOTH!)
	[&"her_or",         ["#e2b638", "#f8da72", "#a67e1a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_argent",     ["#ece6d8", "#fcfaf2", "#b4ac9a"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gules",      ["#a82422", "#cf3c36", "#6d1414"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_azure",      ["#1f4c8f", "#356bba", "#122e59"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_vert",       ["#23693c", "#358c54", "#144224"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_sable",      ["#222228", "#3a3a44", "#101014"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_purpure",    ["#662872", "#8a3e99", "#3f1647"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_fringe",     ["#cfa22c", "#ebd064", "#987216"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Luminous light-bearing cores ONLY (hooded lantern cores, beacon flame, crucible embers, crown glint)
	[&"lantern_warm",   ["#ffe288", "#ffb642", "#fff4c6"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"beacon_amber",   ["#ffaa2c", "#ffda68", "#ff7418"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"brazier_ember",  ["#cc380c", "#ff7c20", "#ffe064"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"candle_flame",   ["#fff4a8", "#ffc444", "#ff8c20"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"crown_glint",    ["#fff6a8", "#ffdc58"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]


static func canonical_diorama_id(raw_id: Variant) -> StringName:
	var zzt := Time.get_ticks_usec()
	var s := str(raw_id).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd canonical_diorama_id:157")
	var sn := StringName(s)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd canonical_diorama_id:158")
	if sn in ALL_DIORAMAS:
		return sn
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd canonical_diorama_id:160")
	match s:
		"sewer", "thieves_den", "cistern", "gutter_crowns":
			return &"sewer_thieves_den"
		"sea_cave", "smuggler_cave", "smugglers_cove", "salt_fog":
			return &"smugglers_sea_cave"
		"fence_cellar", "fence", "backroom_cellar", "velvet_hand":
			return &"fences_backroom_cellar"
		"noble_vault", "vault", "vault_chamber", "heist_chamber":
			return &"noble_vault_heist_chamber"
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd canonical_diorama_id:169")
	return &"sewer_thieves_den"


static func _quantize_facing(raw: Variant) -> Vector3i:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _quantize_facing:185")
	return Vector3i(0, 0, 1)


static func _safe_int(v: Variant, fallback: int) -> int:
	var zzt := Time.get_ticks_usec()
	if v is int and not (v is bool):
		return int(v)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _safe_int:191")
	if v is float:
		return int(v) if is_finite(v) else fallback
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _safe_int:193")
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return s.to_int()
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _safe_int:197")
	return fallback


## Builds the shared compact deterministic 8-bit `VoxelPalette` (< 255 entries) with
## strictly matte non-swaying cloth (STYLE_RULES §3.4) and all 7 HeraldryGenerator tinctures.
static func underworld_profile(biome_id: StringName = &"temperate_meadow", culture: Variant = &"", data_dir := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var valid_b: StringName = biome_id if biome_id in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd underworld_profile:204")
	var pal := VoxelPalette.new(&"empty")
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd underworld_profile:205")
	pal._kit = StringName("underworld_" + String(valid_b))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd underworld_profile:206")
	for row: Array in _UNDERWORLD_PALETTE_GROUPS:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd underworld_profile:209")
	if valid_b == &"lakeland":
		pal._tint_group(&"basalt", ["#242b34", "#303a46", "#1a2028", "#3e4a58"])
	elif valid_b == &"underdeep":
		pal._tint_group(&"dstone", ["#3c3d3b", "#4a4b48", "#2e2f2d", "#585955"])

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd underworld_profile:214")
	return {
		"biome": valid_b,
		"culture": M4BiomeData.resolve_culture_id(culture, valid_b),
		"data_dir": data_dir,
		"palette": pal,
	}


## Audits shared palette (< 255 entries) and STYLE_RULES §3.4 matte non-swaying cloth compliance
## (`sway == 0.0`, `glow == false`, `Surface.CLOTH`, `roughness >= 0.85`, `metallic == 0.0`).
static func audit_cloth_palette(pal: VoxelPalette) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var entries: Array = pal.get("_entries")
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:226")
	var pal_count := maxi(0, entries.size() - 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:227")
	var cloth_ids := 0
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:228")
	var sway_violations := 0
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:229")
	var glow_violations := 0
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:230")
	var surface_violations := 0
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:231")
	var checked_groups: Array[StringName] = []
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:232")
	for gn: StringName in CLOTH_GROUPS:
		if not pal.groups.has(gn):
			continue
		checked_groups.append(gn)
		for id_v in (pal.groups[gn] as Array):
			var eid := int(id_v)
			if eid <= 0 or eid >= entries.size():
				continue
			cloth_ids += 1
			var row: Array = entries[eid]
			if absf(float(row[1])) > 0.0001:
				sway_violations += 1
			if bool(row[2]):
				glow_violations += 1
			if int(row[3]) != VoxelPalette.Surface.CLOTH:
				surface_violations += 1
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:248")
	var roughness_ok := CLOTH_ROUGHNESS >= 0.85
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:249")
	var metallic_ok := absf(CLOTH_METALLIC) <= 0.0001
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd audit_cloth_palette:250")
	return {
		"ok": sway_violations == 0 and glow_violations == 0 and surface_violations == 0 and pal_count < 255 and cloth_ids > 0 and roughness_ok and metallic_ok,
		"palette_size": pal_count,
		"cloth_group_count": checked_groups.size(),
		"cloth_id_count": cloth_ids,
		"cloth_roughness": CLOTH_ROUGHNESS,
		"cloth_metallic": CLOTH_METALLIC,
		"sway_violations": sway_violations,
		"glow_violations": glow_violations,
		"surface_violations": surface_violations,
	}


## Pure deterministic planner for all 4 medieval underworld dioramas.
static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var did := canonical_diorama_id(spec.get("diorama_id", spec.get("assembly_id", spec.get("kind", spec.get("id", &"sewer_thieves_den")))))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:266")
	var def_biome: StringName = DEFAULT_BIOME.get(did, &"temperate_meadow")
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:267")
	var raw_b: Variant = ctx.get("biome", spec.get("biome", def_biome))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:268")
	var biome := StringName(str(raw_b).strip_edges().to_lower()) if raw_b != null else def_biome
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:269")
	if not (biome in M4BiomeData.M4_BIOMES):
		biome = def_biome

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:272")
	var p_seed := _safe_int(spec.get("seed", ctx.get("seed", ctx.get("world_seed", 8301))), 8301)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:273")
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:274")
	var canon_lot: Vector3i = LOT_SIZES.get(did, Vector3i(120, 76, 104))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:275")
	var rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot

	# Generate live Rule-of-Tincture HeraldryGenerator coat of arms for stolen banners / vault crests!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:278")
	var arms: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:279")
	if spec.get("arms") is Dictionary and not (spec["arms"] as Dictionary).is_empty():
		arms = (spec["arms"] as Dictionary).duplicate(true)
	else:
		var entity_id := RealmRng.hash_string("underworld_banner:%s:%d" % [String(did), p_seed]) & 0x7FFFFFFF
		var pref_opts := {"entity_kind": "dynasty", "banner_shape": "swallowtail"}
		match did:
			&"sewer_thieves_den":
				pref_opts["charge"] = "crown"
				pref_opts["field_primary"] = "sable"
				pref_opts["entity_name"] = "Stolen Guildhouse Crest"
			&"smugglers_sea_cave":
				pref_opts["charge"] = "wave"
				pref_opts["field_primary"] = "azure"
				pref_opts["entity_name"] = "Salt-Fog Prize Pennant"
			&"fences_backroom_cellar":
				pref_opts["charge"] = "stag"
				pref_opts["field_primary"] = "vert"
				pref_opts["entity_name"] = "Fenced Noble Tapestry"
			&"noble_vault_heist_chamber":
				pref_opts["charge"] = "crown"
				pref_opts["field_primary"] = "gules"
				pref_opts["charge_tincture"] = "or"
				pref_opts["division"] = "plain"
				pref_opts["entity_name"] = "Royal Vault Signet Banner"
		arms = HeraldryGenerator.generate_arms(p_seed, entity_id, "imperial", pref_opts)

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd plan_for:305")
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
		"data_dir": str(ctx.get("data_dir", "")),
	}


## Builds the planned underworld diorama into `world` anchored at `origin` (`origin.y` = walk floor).
static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if world == null:
		return {"ok": false, "error": "null_voxel_volume"}
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:324")
	var vsz := world.get_size()
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:325")
	if vsz.x <= 0 or vsz.y <= 0 or vsz.z <= 0:
		return {"ok": false, "error": "empty_voxel_volume"}

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:328")
	var norm := plan
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:329")
	if not plan.has("version") or not plan.has("diorama_id") or not plan.has("canon_lot_size"):
		norm = plan_for(plan, {})

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:332")
	var did := canonical_diorama_id(norm["diorama_id"])
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:333")
	var biome: StringName = StringName(norm.get("biome", DEFAULT_BIOME[did]))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:334")
	var prof := underworld_profile(biome, &"", str(norm.get("data_dir", "")))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:335")
	var pal: VoxelPalette = prof["palette"]
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:336")
	pal.apply_to(world)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:337")
	var pal_audit := audit_cloth_palette(pal)

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:339")
	var facing: Vector3i = _quantize_facing(norm.get("facing", Vector3i(0, 0, 1)))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:340")
	var canon_lot: Vector3i = norm.get("canon_lot_size", LOT_SIZES[did])
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:341")
	var dest_lot: Vector3i = norm.get("lot_size", Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot)

	# Clear above-ground volume strictly inside destination lot
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:344")
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:345")
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:346")
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:347")
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:348")
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:349")
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:350")
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:353")
	if facing == Vector3i(0, 0, 1):
		var st := _UwBuildState.new(world, pal, prof, norm, origin, canon_lot, pal_audit)
		_dispatch_diorama(did, st)
		return st.finalize()

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:358")
	var pad := 10
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:359")
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:360")
	var stage_vol := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:361")
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 8, canon_lot.z + pad * 2))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:362")
	pal.apply_to(stage_vol)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:363")
	var st := _UwBuildState.new(stage_vol, pal, prof, norm, s_origin, canon_lot, pal_audit)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:364")
	_dispatch_diorama(did, st)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:365")
	var raw_res := st.finalize()
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd build:366")
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


static func _dispatch_diorama(did: StringName, st: _UwBuildState) -> void:
	var zzt := Time.get_ticks_usec()
	match did:
		&"sewer_thieves_den":
			_build_sewer_thieves_den(st)
		&"smugglers_sea_cave":
			_build_smugglers_sea_cave(st)
		&"fences_backroom_cellar":
			_build_fences_backroom_cellar(st)
		&"noble_vault_heist_chamber":
			_build_noble_vault_heist_chamber(st)


# ===================================================================== 1. sewer_thieves_den

static func _build_sewer_thieves_den(st: _UwBuildState) -> void:
	# Grounded subterranean brick cistern floor with recessed dark canal water (lx=42..77)
	var zzt := Time.get_ticks_usec()
	st.fill_ground_pad(&"slate_flag", &"dstone")

	# Paint canal surface at ly=-1 (solid dark sewer water grounded on stone canal bed ly=-10..-2!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:388")
	for lz in range(6, st.lot.z - 4):
		for lx in range(42, 78):
			var edge := (lx <= 44 or lx >= 75)
			if edge:
				st.put_g(lx, -1, lz, &"moss" if ((lx + lz) % 3 == 0) else &"wet_brick", 0)
			else:
				var shimmer := (absi(lx - 60) <= 6 and lz >= 28 and lz <= 46) or (absi(lx - 48) <= 4 and lz >= 54 and lz <= 72)
				if shimmer and ((lx * 3 + lz) % 4 == 0):
					st.put_g(lx, -1, lz, &"water_reflect", posmod(lx + lz, 3))
				else:
					st.put_g(lx, -1, lz, &"canal_water", posmod((lx / 3) + (lz / 4), 4))

	# Raised stone quay curbs flanking the dark canal (lx=14..42 and lx=77..110, ly=0..5)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:401")
	for ly in range(0, 6):
		for lz in range(8, 96):
			for lx in range(12, 43):
				var is_edge := (lx >= 40)
				if ly == 5:
					st.put_g(lx, ly, lz, &"ashlar" if is_edge else &"slate_flag", posmod((lx / 4) + (lz / 4), 4))
				else:
					st.put_g(lx, ly, lz, &"wet_brick" if (is_edge and ly <= 2) else &"sewer_brick", posmod(lx + ly * 3 + lz, 4))
			for lx in range(77, 110):
				var is_edge := (lx <= 79)
				if ly == 5:
					st.put_g(lx, ly, lz, &"ashlar" if is_edge else &"slate_flag", posmod((lx / 4) + (lz / 4), 4))
				else:
					st.put_g(lx, ly, lz, &"wet_brick" if (is_edge and ly <= 2) else &"sewer_brick", posmod(lx + ly * 3 + lz, 4))

	# ---- VAULTED MOSS-STAINED BRICK CISTERN ARCHWAY OVER THE CANAL (lz=8..28, ly=0..64) ----
	# Back cistern wall spanning full width with grand semicircular canal culvert tunnel!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:418")
	var arch_cx := 60
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:419")
	var arch_spring_y := 26
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:420")
	var arch_r := 20
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:421")
	for ly in range(0, 64):
		for lz in range(8, 25):
			for lx in range(8, 112):
				var dx := lx - arch_cx
				var dy := ly - arch_spring_y
				var in_tunnel := false
				if ly <= arch_spring_y and absi(dx) <= arch_r - 2 and lz >= 12:
					in_tunnel = true
				elif ly > arch_spring_y and (dx * dx + dy * dy) <= (arch_r - 2) * (arch_r - 2) and lz >= 12:
					in_tunnel = true
				if in_tunnel:
					continue
				# Ornate stone voussoir ring framing the canal arch opening on front face (lz=22..24)
				var dist2 := dx * dx + dy * dy
				var is_ring := lz >= 22 and ly >= arch_spring_y - 2 and dist2 >= (arch_r - 2) * (arch_r - 2) and dist2 <= (arch_r + 3) * (arch_r + 3)
				var is_moss := (ly <= 14 or (ly >= 44 and VoxelVolume.hash3(lx / 3, ly / 3, lz) > 0.72)) and lz >= 21
				if is_ring:
					st.put_g(lx, ly, lz, &"ashlar", posmod((lx + ly) / 3, 4))
				elif is_moss and VoxelVolume.hash3(lx, ly, lz) > 0.48:
					st.put_g(lx, ly, lz, &"moss", posmod(lx + ly, 4))
				elif ly <= 10 and lz >= 20:
					st.put_g(lx, ly, lz, &"wet_brick", posmod(lx + ly, 3))
				else:
					var course := posmod(ly, 4) == 0 or posmod(lx + (ly / 4) * 3, 6) == 0
					st.put_g(lx, ly, lz, &"mortar" if course else &"sewer_brick", posmod((lx / 3) + (ly / 2), 4))
	# Iron portcullis grate bars recessed inside the rear sewer tunnel (lz=14, grounded to floor!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:447")
	for gx in range(44, 77, 4):
		for ly in range(0, 44):
			var dx := gx - arch_cx
			var dy := ly - arch_spring_y
			if ly <= arch_spring_y or (dx * dx + dy * dy) <= (arch_r - 1) * (arch_r - 1):
				st.put_g(gx, ly, 14, &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:453")
	for gy: int in [10, 22, 34]:
		st.fill_box_g(Vector3i(42, gy, 14), Vector3i(78, gy, 14), &"iron", 1)

	# Vaulted arch buttress ribs projecting forward from the cistern archway
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:457")
	for bx: int in [12, 38, 80, 106]:
		st.fill_box_g(Vector3i(bx, 0, 24), Vector3i(bx + 4, 62, 29), &"dstone", 1)
		st.fill_box_g(Vector3i(bx - 1, 58, 23), Vector3i(bx + 5, 64, 30), &"ashlar", 0)

	# Cutaway West Brick Cistern Wall (lx=8..14, lz=24..92, ly=0..56)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:462")
	for ly in range(0, 56):
		for lz in range(24, 92):
			for lx in range(8, 15):
				var is_moss := lx == 14 and ((ly <= 12 and (lz % 5 == 0)) or (ly >= 44 and VoxelVolume.hash3(lx, ly / 2, lz / 3) > 0.68))
				if is_moss:
					st.put_g(lx, ly, lz, &"moss", posmod(ly + lz, 4))
				else:
					var seam := posmod(ly, 4) == 0 or posmod(lz + (ly / 4) * 3, 6) == 0
					st.put_g(lx, ly, lz, &"mortar" if seam else &"sewer_brick", posmod((lz / 4) + (ly / 2), 4))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:471")
	st.fill_box_g(Vector3i(8, 56, 8), Vector3i(112, 60, 26), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:472")
	st.fill_box_g(Vector3i(8, 56, 26), Vector3i(16, 60, 92), &"dstone", 0)

	# ---- ROPE-BRIDGE PLANK CATWALK SPANNING THE DARK CANAL (lx=41..79, lz=48..62, ly=6..19) ----
	# Four stout tarred timber pilings grounded cleanly on the canal bed (ly=0..18)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:476")
	for px: int in [43, 55, 65, 77]:
		for pz: int in [48, 62]:
			st.fill_box_g(Vector3i(px - 1, 0, pz - 1), Vector3i(px + 1, 6, pz + 1), &"tarred_oak", 0)
			if px == 43 or px == 77:
				st.fill_box_g(Vector3i(px - 1, 6, pz - 1), Vector3i(px + 1, 20, pz + 1), &"doak", 0)
			else:
				st.fill_box_g(Vector3i(px, 6, pz), Vector3i(px, 18, pz), &"doak", 1)
	# Plank catwalk deck with subtle arched camber and cleat spacing (strictly 6-connected to pilings & quays!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:484")
	for lx in range(41, 80):
		var dist_mid := absi(lx - 60)
		var deck_y := 7 if dist_mid <= 8 else 6
		var is_gap := (posmod(lx, 4) == 0) and (lx > 44 and lx < 76)
		for lz in range(49, 62):
			# Twin continuous longitudinal oak stringers at lz=50 & lz=60 guarantee unbroken 6-connectivity!
			if lz == 50 or lz == 60:
				st.put_g(lx, deck_y - 1, lz, &"doak", 0)
				st.put_g(lx, deck_y, lz, &"plank", posmod(lx, 4))
			elif not is_gap:
				st.put_g(lx, deck_y, lz, &"plank", posmod((lx / 3) + lz, 4))
	# Taut matte hemp rope handrails + vertical rope lashings on both sides of the bridge!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:496")
	for rz: int in [48, 62]:
		st.line6_g(Vector3i(43, 18, rz), Vector3i(55, 16, rz), &"rope", 0)
		st.line6_g(Vector3i(55, 16, rz), Vector3i(65, 16, rz), &"rope", 0)
		st.line6_g(Vector3i(65, 16, rz), Vector3i(77, 18, rz), &"rope", 0)
		st.line6_g(Vector3i(43, 12, rz), Vector3i(55, 11, rz), &"rope", 1)
		st.line6_g(Vector3i(55, 11, rz), Vector3i(65, 11, rz), &"rope", 1)
		st.line6_g(Vector3i(65, 11, rz), Vector3i(77, 12, rz), &"rope", 1)

	# ---- CHALK THIEVES'-CANT SHADOW MARKS ON THE BRICK WALLS ----
	# (A) Three-point Thieves' Crown chalk glyph on cistern buttress (lx=20..34, ly=18..30, lz=25)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:506")
	_stamp_chalk_crown(st, 22, 22, 25)
	# (B) Safe-House Diamond & Fence Arrow chalk marks on West wall (lx=15, lz=60..84, ly=18..34)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:508")
	_stamp_chalk_eye_and_diamond_west(st, 15, 22, 66)

	# ---- SYNDICATE BOUNTY & HEIST CASING BOARD (West wall, lx=15..17, lz=32..56, ly=14..42) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:511")
	st.fill_box_g(Vector3i(15, 14, 32), Vector3i(16, 42, 56), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:512")
	st.fill_box_g(Vector3i(16, 16, 34), Vector3i(16, 40, 54), &"oak", 1)
	# Four pinned parchment wanted bills & heist blueprints with crimson wax seals!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:514")
	for bill: Array in [
		[19, 36, 28, 43],
		[30, 36, 39, 44],
		[18, 46, 27, 53],
		[29, 45, 38, 52],
	]:
		st.fill_box_g(Vector3i(17, int(bill[0]), int(bill[1])), Vector3i(17, int(bill[2]), int(bill[3])), &"parchment", 0)
		var my := (int(bill[0]) + int(bill[2])) / 2
		var mz := (int(bill[1]) + int(bill[3])) / 2
		st.put_g(17, int(bill[2]) - 1, mz, &"wax_crimson", 1)
		st.put_g(17, my, mz, &"iron", 2)  # inked portrait/diagram mark
		st.put_g(17, my - 2, mz - 1, &"iron", 2)
		st.put_g(17, my - 2, mz + 1, &"iron", 2)
	# Diagonal shelf bracket grounding bounty board down to floor quay (ly=6..14)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:528")
	st.fill_box_g(Vector3i(15, 6, 33), Vector3i(17, 14, 35), &"doak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:529")
	st.fill_box_g(Vector3i(15, 6, 53), Vector3i(17, 14, 55), &"doak", 0)

	# ---- LOCKPICK TRAINING CHEST & TENSION TOOLS (West quay foreground, lx=20..36, lz=68..84) ----
	# Heavy dark-oak chest with iron corner bands & oversized brass practice tumbler padlock!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:533")
	st.fill_box_g(Vector3i(21, 6, 70), Vector3i(35, 15, 81), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:534")
	st.fill_box_g(Vector3i(21, 16, 70), Vector3i(35, 18, 81), &"doak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:535")
	st.fill_box_g(Vector3i(22, 19, 71), Vector3i(34, 20, 80), &"walnut", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:536")
	for ix: int in [21, 28, 35]:
		st.fill_box_g(Vector3i(ix, 6, 70), Vector3i(ix, 20, 81), &"iron", 0)
	# Oversized gleaming brass lock escutcheon + keyhole + inserted steel tension pick!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:539")
	st.fill_box_g(Vector3i(26, 11, 82), Vector3i(30, 17, 83), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:540")
	st.put_g(28, 14, 83, &"obsidian", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:541")
	st.line6_g(Vector3i(28, 14, 84), Vector3i(32, 13, 86), &"steel", 1)  # bent skeleton lockpick in lock!
	# Low thief's stool beside chest with extra silver/steel lockpicks & wax impression mold
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:543")
	st.fill_box_g(Vector3i(22, 6, 86), Vector3i(32, 11, 92), &"oak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:544")
	st.fill_box_g(Vector3i(24, 12, 88), Vector3i(29, 12, 88), &"steel", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:545")
	st.fill_box_g(Vector3i(25, 12, 90), Vector3i(30, 12, 90), &"beeswax", 0)

	# ---- EAST LANDING: STOLEN HERALDRY TROPHY BANNER & CONTRABAND STASH (lx=82..108) ----
	# Live HeraldryGenerator Stolen Noble Banner mounted on back brick wall (lx=85..107, lz=25..28, ly=16..54)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:549")
	_stamp_heraldry_wall_banner(st, 85, 52, 25, Vector3i(0, 0, 1), st.plan["arms"])

	# Stacked oak barrels & loot sacks on East quay (lx=84..106, lz=66..88)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:552")
	_build_banded_barrel(st, 88, 6, 72, 4, 12)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:553")
	_build_banded_barrel(st, 99, 6, 74, 4, 12)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:554")
	_build_banded_barrel(st, 93, 6, 84, 4, 11)
	# Matte canvas & velvet loot bundle beside barrels
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:556")
	st.fill_box_g(Vector3i(82, 6, 82), Vector3i(88, 11, 88), &"canvas", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:557")
	st.fill_box_g(Vector3i(83, 12, 83), Vector3i(87, 13, 87), &"velvet_crimson", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:558")
	st.fill_box_g(Vector3i(84, 14, 84), Vector3i(86, 14, 86), &"gold", 1)

	# ---- HOODED WROUGHT-IRON WALL & BRIDGEHEAD LANTERNS ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:561")
	_build_hooded_wall_lantern(st, 38, 30, 30, Vector3i(0, 0, 1))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:562")
	_build_hooded_wall_lantern(st, 81, 30, 30, Vector3i(0, 0, 1))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:563")
	_build_hooded_wall_lantern(st, 15, 28, 76, Vector3i(1, 0, 0))
	# Grounded iron bridgehead lantern post on East bridge corner (lx=80, lz=62)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:565")
	st.fill_box_g(Vector3i(79, 6, 61), Vector3i(81, 24, 63), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:566")
	st.fill_box_g(Vector3i(78, 25, 60), Vector3i(82, 26, 64), &"iron", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:567")
	st.fill_box_g(Vector3i(79, 27, 61), Vector3i(81, 30, 63), &"lantern_warm", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:568")
	st.fill_box_g(Vector3i(78, 31, 60), Vector3i(82, 33, 64), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:569")
	st.add_light(Vector3(st.wp(80, 29, 62)), &"LAMP", 2.2, 9.5)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:570")
	st.add_light(Vector3(st.wp(38, 30, 34)), &"LAMP", 2.1, 10.0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:571")
	st.add_light(Vector3(st.wp(81, 30, 34)), &"LAMP", 2.0, 9.5)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:572")
	st.add_light(Vector3(st.wp(20, 28, 76)), &"LAMP", 1.8, 8.5)

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:574")
	st.door_world_pos = st.wp(60, 7, 94)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:575")
	st.walk_start_world = st.wp(28, 6, 90)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:576")
	st.walk_target_world = st.wp(92, 6, 55)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:577")
	st.walk_waypoints_world = [st.wp(28, 6, 55), st.wp(60, 7, 55), st.wp(92, 6, 55)]
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:578")
	st.anchors = {
		"lockpick_chest": st.wp(28, 12, 76),
		"bounty_board": st.wp(17, 28, 44),
		"canal_bridge": st.wp(60, 7, 55),
		"stolen_banner": st.wp(96, 36, 26),
	}
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_sewer_thieves_den:584")
	st.interactables = [
		{"kind": "lockpick_training_chest", "world_pos": st.wp(28, 12, 76), "stand_pos": st.wp(28, 6, 85)},
		{"kind": "syndicate_bounty_board", "world_pos": st.wp(17, 28, 44), "stand_pos": st.wp(22, 6, 44)},
	]


# ===================================================================== 2. smugglers_sea_cave

static func _build_smugglers_sea_cave(st: _UwBuildState) -> void:
	# Grounded basalt seabed & lapping emerald-dark sea-cave tidewater (ly=-10..-1)
	var zzt := Time.get_ticks_usec()
	st.fill_ground_pad(&"sea_water", &"basalt")

	# Paint rich layered sea-water ripples, foam crests & golden signal-beacon water reflections at ly=-1
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:597")
	for lz in range(4, st.lot.z - 4):
		for lx in range(44, st.lot.x - 4):
			var wave := posmod(lx / 5 + lz / 3, 4)
			var near_quay := (lx <= 50 and lz <= 82) or (lz <= 24)
			var in_beam := (lx >= 48 and lx <= 78 and lz >= 76 and lz <= 96 and ((lx + lz) % 3 == 0))
			if near_quay and ((lx + lz) % 4 == 0):
				st.put_g(lx, -1, lz, &"sea_foam", posmod(lx, 3))
			elif in_beam:
				st.put_g(lx, -1, lz, &"water_reflect", posmod(lx + lz, 3))
			else:
				st.put_g(lx, -1, lz, &"sea_water", wave)

	# ---- CRAGGY DARK BASALT SEA-GROTTO LEDGE & OVERHANGING CAVERN VAULT ----
	# Solid basalt landing quay on West & Back (lx=6..48, lz=6..88, ly=0..8)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:611")
	for ly in range(0, 9):
		for lz in range(6, 92):
			var edge_x := 46 + roundi(sin(float(lz) * 0.14) * 3.0) - (ly / 3)
			if lz >= 82:
				edge_x -= (lz - 82) * 2
			for lx in range(6, maxi(12, edge_x)):
				if ly == 8:
					st.put_g(lx, ly, lz, &"basalt", posmod((lx / 4) + (lz / 4), 4))
				elif ly <= 2:
					st.put_g(lx, ly, lz, &"wet_basalt", posmod(lx + ly + lz, 3))
				else:
					st.put_g(lx, ly, lz, &"basalt", posmod(lx + ly * 2 + lz, 4))

	# Dramatic arched basalt sea-grotto back cliff & cave ceiling ribs (lz=6..26, lx=6..118, ly=0..66)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:625")
	for ly in range(0, 66):
		for lz in range(6, 26):
			for lx in range(6, 118):
				# Natural cavern sea-archway opening toward the back-right sea inlet (cx=84, spring=18, r=24)
				var dx := lx - 84
				var dy := ly - 18
				var in_arch := false
				if lz >= 10:
					if ly <= 18 and absi(dx) <= 22:
						in_arch = true
					elif ly > 18 and (dx * dx + dy * dy) <= 22 * 22:
						in_arch = true
				if in_arch:
					continue
				# Taper outer cliff silhouette naturally near top
				var n_off := roundi(VoxelVolume.hash3(lx / 4, ly / 4, lz / 4) * 4.0)
				if ly > 56 and lz > 22 - (ly - 56) / 2:
					continue
				if lx > 108 and ly > 36 + n_off * 2:
					continue
				var g: StringName = &"wet_basalt" if (ly <= 8 or (lz >= 22 and VoxelVolume.hash3(lx / 2, ly / 3, lz) > 0.68)) else &"basalt"
				if ly >= 42 and lz >= 20 and VoxelVolume.hash3(lx / 3, ly / 3, lz) > 0.78:
					g = &"moss"
				st.put_g(lx, ly, lz, g, posmod(lx / 2 + ly + lz, 3))

	# Sculpted basalt West grotto cliff wall (lx=6..16, lz=24..86, ly=8..60)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:651")
	for ly in range(8, 60):
		for lz in range(24, 86):
			var thick := 15 - (ly / 9) + roundi(sin(float(lz) * 0.16) * 2.0)
			for lx in range(6, maxi(10, thick)):
				var g: StringName = &"wet_basalt" if ly <= 14 else &"basalt"
				st.put_g(lx, ly, lz, g, posmod(lx + ly + lz / 2, 4))

	# Timber Smuggler Landing Quay Apron & Iron Mooring Bollards (lx=34..50, lz=32..72, ly=9)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:659")
	for lz in range(32, 72):
		for lx in range(34, 50):
			if lx >= 44 and ly_needed_piling(lx, lz):
				st.fill_box_g(Vector3i(lx, 0, lz), Vector3i(lx, 8, lz), &"tarred_oak", 0)
			st.put_g(lx, 9, lz, &"doak" if (posmod(lz, 4) == 0) else &"plank", posmod(lx / 4 + lz, 4))
	# Grounded pilings supporting the dock apron cleanly into the seabed
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:665")
	for pz: int in [34, 46, 58, 70]:
		st.fill_box_g(Vector3i(46, 0, pz - 1), Vector3i(49, 13, pz + 1), &"tarred_oak", 0)
		st.fill_box_g(Vector3i(47, 14, pz), Vector3i(48, 15, pz), &"iron", 0)

	# ---- MOORED TARRED-OAK SMUGGLER SKIFF LOADED WITH SILK & BRANDY CASKS (lx=60..108, lz=48..74) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:670")
	var sk_cx := 84
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:671")
	var sk_cz := 61
	# Hull length 48 (lx=60..108), beam 22 (lz=50..72), grounded solidly on sea_water ly=-1 -> ly=0..11
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:673")
	for lx in range(60, 109):
		var u := absf(float(lx - sk_cx)) / 24.0  # 0 at midships, 1 at bow/stern
		var half_b := roundi(maxf(1.0, 10.5 * sqrt(maxf(0.0, 1.0 - u * u * 0.92))))
		var sheer := roundi(u * u * 4.0)  # classic sweeping medieval curved prow & stern sheer!
		for ly in range(0, 10 + sheer):
			var flare := mini(2, ly / 4)
			var w := mini(11, half_b + flare - (2 if ly == 0 else 0))
			for dz in range(-w, w + 1):
				var lz := sk_cz + dz
				var is_shell := (ly <= 1) or (absi(dz) >= w - 1) or (lx <= 63) or (lx >= 105)
				if is_shell:
					var is_gunwale := (ly == 9 + sheer)
					var is_band := (lx == 72 or lx == 84 or lx == 96) and (ly >= 3 and ly <= 8)
					if is_gunwale:
						st.put_g(lx, ly, lz, &"oak", 0)
					elif is_band:
						st.put_g(lx, ly, lz, &"iron", 1)
					else:
						st.put_g(lx, ly, lz, &"tarred_oak", posmod(ly / 2 + lx / 5, 4))
				elif ly == 2:
					# Inner floorboards
					st.put_g(lx, ly, lz, &"plank", posmod(lx / 4 + dz, 4))
	# Pointed curved bowsprit prow & stern rudder post
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:696")
	st.fill_box_g(Vector3i(107, 10, sk_cz - 1), Vector3i(111, 14, sk_cz + 1), &"tarred_oak", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:697")
	st.fill_box_g(Vector3i(111, 14, sk_cz), Vector3i(114, 16, sk_cz), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:698")
	st.fill_box_g(Vector3i(57, 2, sk_cz), Vector3i(60, 11, sk_cz), &"doak", 0)
	# Taut mooring rope tying skiff bow-cleat to dock bollard (6-connected!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:700")
	st.line6_g(Vector3i(48, 12, 58), Vector3i(62, 11, 61), &"rope", 0)

	# Contraband Cargo heaped inside the skiff (strictly grounded on floorboards ly=2!)
	# (A) Iron-hooped Brandy Casks
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:704")
	_build_banded_barrel(st, 72, 3, 57, 3, 10)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:705")
	_build_banded_barrel(st, 72, 3, 65, 3, 10)
	# (B) Banded Contraband Silk Bolts (crimson, teal, plum — strictly matte non-swaying Surface.CLOTH!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:707")
	st.fill_box_g(Vector3i(80, 3, 55), Vector3i(91, 8, 59), &"velvet_crimson", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:708")
	st.fill_box_g(Vector3i(82, 3, 55), Vector3i(82, 8, 59), &"banner_gold", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:709")
	st.fill_box_g(Vector3i(89, 3, 55), Vector3i(89, 8, 59), &"banner_gold", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:710")
	st.fill_box_g(Vector3i(80, 3, 62), Vector3i(92, 8, 66), &"silk_teal", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:711")
	st.fill_box_g(Vector3i(83, 3, 62), Vector3i(83, 8, 66), &"rope", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:712")
	st.fill_box_g(Vector3i(89, 3, 62), Vector3i(89, 8, 66), &"rope", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:713")
	st.fill_box_g(Vector3i(82, 9, 57), Vector3i(90, 13, 64), &"silk_plum", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:714")
	st.fill_box_g(Vector3i(85, 9, 57), Vector3i(86, 13, 64), &"banner_gold", 1)
	# (C) Wax-sealed Spice Crate at stern ready for hoist hook
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:716")
	st.fill_box_g(Vector3i(95, 3, 56), Vector3i(103, 10, 65), &"oak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:717")
	st.fill_box_g(Vector3i(96, 4, 57), Vector3i(102, 9, 64), &"plank", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:718")
	st.fill_box_g(Vector3i(98, 11, 59), Vector3i(100, 11, 62), &"wax_crimson", 1)

	# ---- BLOCK-AND-TACKLE HOIST CRANE ON BASALT QUAY (lx=34..72, lz=38..62, ly=9..48) ----
	# Stout timber mast + diagonal braces grounded on dock (lx=38..42, lz=42..46)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:722")
	st.fill_box_g(Vector3i(37, 9, 41), Vector3i(43, 12, 47), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:723")
	st.fill_box_g(Vector3i(38, 12, 42), Vector3i(41, 47, 45), &"doak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:724")
	st.line6_g(Vector3i(28, 10, 43), Vector3i(39, 32, 43), &"doak", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:725")
	st.line6_g(Vector3i(28, 10, 44), Vector3i(39, 32, 44), &"doak", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:726")
	st.line6_g(Vector3i(39, 10, 31), Vector3i(39, 30, 43), &"doak", 1)
	# Heavy iron-banded cantilevered jib boom swinging out toward skiff (from (40,44,44) to (72,48,60))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:728")
	st.tube_g(Vector3(40, 44, 44), Vector3(72, 47, 58), 1.6, 1.3, &"oak")
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:729")
	st.tube_g(Vector3(40, 30, 44), Vector3(58, 45, 52), 1.3, 1.2, &"doak")
	# Iron pulley block + taut hemp hoist rope dropping cleanly down to a cargo crate on the skiff (6-connected!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:731")
	st.fill_box_g(Vector3i(70, 43, 56), Vector3i(73, 47, 59), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:732")
	st.line6_g(Vector3i(72, 43, 58), Vector3i(72, 13, 58), &"rope", 0)
	# Rope sling harness around brandy cask top
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:734")
	st.fill_box_g(Vector3i(70, 13, 56), Vector3i(74, 14, 60), &"rope", 1)

	# ---- HOODED SIGNAL-LANTERN BEACON ON HEADLAND CAIRN (lx=24..38, lz=72..86) ----
	# Stacked basalt headland cairn (ly=9..21)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:738")
	for dy in range(0, 12):
		var r := 6 - dy / 3
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					st.put_g(31 + dx, 9 + dy, 79 + dz, &"basalt", posmod(dx + dy + dz, 4))
	# Forged wrought-iron beacon pedestal + hooded brass signal cage blazing warm amber!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:745")
	st.fill_box_g(Vector3i(29, 21, 77), Vector3i(33, 25, 81), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:746")
	st.fill_box_g(Vector3i(28, 26, 76), Vector3i(34, 27, 82), &"brass", 0)
	# Glowing amber beacon core with corner iron hood posts
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:748")
	st.fill_box_g(Vector3i(29, 28, 77), Vector3i(33, 35, 81), &"beacon_amber", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:749")
	st.fill_box_g(Vector3i(30, 29, 78), Vector3i(32, 34, 80), &"lantern_warm", 2)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:750")
	for cx_o: int in [28, 34]:
		for cz_o: int in [76, 82]:
			st.fill_box_g(Vector3i(cx_o, 28, cz_o), Vector3i(cx_o, 36, cz_o), &"iron", 0)
	# Stepped pyramidal iron hood cap
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:754")
	st.fill_box_g(Vector3i(27, 36, 75), Vector3i(35, 37, 83), &"iron", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:755")
	st.fill_box_g(Vector3i(29, 38, 77), Vector3i(33, 39, 81), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:756")
	st.fill_box_g(Vector3i(30, 40, 78), Vector3i(32, 42, 80), &"brass", 1)

	# ---- SMUGGLER CACHE & STOLEN HERALDRY PENNANT ON BACK BASALT WALL ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:759")
	_stamp_heraldry_wall_banner(st, 18, 52, 26, Vector3i(0, 0, 1), st.plan["arms"])
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:760")
	_build_banded_barrel(st, 22, 9, 54, 4, 11)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:761")
	st.fill_box_g(Vector3i(18, 9, 62), Vector3i(26, 16, 70), &"oak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:762")
	st.fill_box_g(Vector3i(19, 17, 63), Vector3i(25, 19, 69), &"canvas", 0)

	# Warm signal-beacon & cave lantern lighting
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:765")
	st.add_light(Vector3(st.wp(31, 32, 79)), &"FIRE", 2.9, 13.0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:766")
	st.add_light(Vector3(st.wp(48, 28, 48)), &"LAMP", 1.7, 10.0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:767")
	st.add_light(Vector3(st.wp(84, 24, 62)), &"MOON", 1.2, 12.0)

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:769")
	st.door_world_pos = st.wp(48, 9, 86)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:770")
	st.walk_start_world = st.wp(28, 9, 64)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:771")
	st.walk_target_world = st.wp(44, 9, 56)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:772")
	st.walk_waypoints_world = [st.wp(28, 9, 64), st.wp(40, 9, 58), st.wp(46, 9, 46)]
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:773")
	st.anchors = {
		"smuggler_skiff": st.wp(84, 6, 61),
		"signal_beacon": st.wp(31, 32, 79),
		"hoist_crane": st.wp(40, 36, 44),
		"prize_banner": st.wp(29, 36, 27),
	}
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_smugglers_sea_cave:779")
	st.interactables = [
		{"kind": "smuggler_skiff_landing", "world_pos": st.wp(84, 6, 61), "stand_pos": st.wp(46, 9, 58)},
		{"kind": "signal_lantern_beacon", "world_pos": st.wp(31, 32, 79), "stand_pos": st.wp(38, 9, 76)},
	]


static func ly_needed_piling(lx: int, lz: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return (lx == 44 or lx == 48) and (lz == 34 or lz == 46 or lz == 58 or lz == 70)


# ===================================================================== 3. fences_backroom_cellar

static func _build_fences_backroom_cellar(st: _UwBuildState) -> void:
	# Grounded cellar flagstone floor with warm aged walnut work-area planking
	var zzt := Time.get_ticks_usec()
	st.fill_ground_pad(&"slate_flag", &"dstone")
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:794")
	for lz in range(16, 88):
		for lx in range(16, 104):
			var is_hearth_pad := (lx >= 24 and lx <= 46 and lz >= 34 and lz <= 58)
			if is_hearth_pad:
				st.put_g(lx, -1, lz, &"dstone", posmod((lx / 3) + (lz / 3), 4))
			else:
				var seam := (posmod(lx, 5) == 0) or (posmod(lz + (lx / 5) * 7, 18) == 0)
				st.put_g(lx, -1, lz, &"doak" if seam else &"walnut", posmod(lx / 5 + lz / 6, 4))

	# Cutaway arched stone & brick cellar Back Wall (lz=8..13, lx=8..108, ly=0..56) & West Wall (lx=8..13)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:804")
	for ly in range(0, 56):
		for lz in range(8, 14):
			for lx in range(8, 108):
				# Carve secret false wine-rack passage doorway on left-rear (lx=18..36, ly=0..38, lz=10..13)
				if lx >= 18 and lx <= 36 and ly >= 0 and ly <= 38 and lz >= 10:
					continue
				if ly <= 10:
					st.put_g(lx, ly, lz, &"dstone", posmod(lx / 4 + ly / 2, 4))
				else:
					var seam := posmod(ly, 4) == 0 or posmod(lx + (ly / 4) * 3, 6) == 0
					st.put_g(lx, ly, lz, &"mortar" if seam else &"sewer_brick", posmod(lx / 3 + ly, 4))
		# West cellar wall (lx=8..13, lz=14..88)
		for lz in range(14, 88):
			for lx in range(8, 14):
				if ly <= 10:
					st.put_g(lx, ly, lz, &"dstone", posmod(lz / 4 + ly / 2, 4))
				else:
					var seam := posmod(ly, 4) == 0 or posmod(lz + (ly / 4) * 3, 6) == 0
					st.put_g(lx, ly, lz, &"mortar" if seam else &"sewer_brick", posmod(lz / 3 + ly, 4))
	# Heavy dark-oak ceiling beams & stone cornice
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:824")
	st.fill_box_g(Vector3i(8, 56, 8), Vector3i(108, 60, 15), &"doak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:825")
	st.fill_box_g(Vector3i(8, 56, 15), Vector3i(15, 60, 88), &"doak", 0)

	# ---- AJAR FALSE WINE-RACK SECRET DOOR (lx=17..38, lz=10..28, ly=0..39) ----
	# Solid stone passage doorway surround + wrought-iron hinges on left jamb (lx=18)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:829")
	st.fill_box_g(Vector3i(16, 0, 10), Vector3i(17, 40, 14), &"ashlar", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:830")
	st.fill_box_g(Vector3i(37, 0, 10), Vector3i(38, 40, 14), &"ashlar", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:831")
	st.fill_box_g(Vector3i(16, 39, 10), Vector3i(38, 41, 14), &"ashlar", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:832")
	for hy: int in [10, 28]:
		st.fill_box_g(Vector3i(17, hy, 13), Vector3i(19, hy + 2, 15), &"iron", 0)
	# Wine-rack door leaf swung 35 deg ajar into the cellar (grounded cleanly at ly=0..37!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:835")
	for step in range(0, 18):
		var wx := 18 + step
		var wz := 14 + (step * 7) / 10
		st.fill_box_g(Vector3i(wx, 0, wz), Vector3i(wx + 1, 37, wz + 2), &"walnut", 0)
		# Bottle cubby niches every 7 voxels vertically with dark-green wine bottles + crimson wax necks!
		if step >= 2 and step <= 15 and (step % 4 != 0):
			for shelf_y: int in [6, 15, 24, 31]:
				st.fill_box_g(Vector3i(wx, shelf_y, wz + 1), Vector3i(wx, shelf_y + 3, wz + 3), &"bottle_green", posmod(step + shelf_y, 3))
				st.put_g(wx, shelf_y + 2, wz + 3, &"wax_crimson", 0)

	# ---- JEWELER'S MELTING CRUCIBLE FURNACE (lx=22..38, lz=42..56, ly=0..34) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:846")
	st.fill_box_g(Vector3i(22, 0, 42), Vector3i(38, 16, 56), &"dstone", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:847")
	st.fill_box_g(Vector3i(23, 17, 43), Vector3i(37, 18, 55), &"ashlar", 1)
	# Glowing molten gold crucible bowl & iron tongs on furnace hearth!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:849")
	st.fill_box_g(Vector3i(26, 19, 46), Vector3i(34, 24, 53), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:850")
	st.fill_box_g(Vector3i(27, 20, 47), Vector3i(33, 24, 52), &"brazier_ember", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:851")
	st.fill_box_g(Vector3i(28, 25, 48), Vector3i(32, 26, 51), &"gold", 2)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:852")
	st.fill_box_g(Vector3i(29, 27, 49), Vector3i(31, 28, 50), &"candle_flame", 1)
	# Stack of freshly melted unmarked gold & silver ingots beside crucible
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:854")
	st.fill_box_g(Vector3i(24, 19, 54), Vector3i(27, 20, 55), &"gold", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:855")
	st.fill_box_g(Vector3i(33, 19, 54), Vector3i(36, 20, 55), &"silver", 1)
	# Tapered iron & brick chimney hood anchoring furnace cleanly up to West wall
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:857")
	st.fill_box_g(Vector3i(14, 28, 45), Vector3i(26, 36, 53), &"iron", 2)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:858")
	st.fill_box_g(Vector3i(22, 16, 44), Vector3i(24, 32, 46), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:859")
	st.fill_box_g(Vector3i(22, 16, 52), Vector3i(24, 32, 54), &"iron", 0)

	# ---- WAX-SEAL FORGERY BENCH (center foreground, lx=46..80, lz=48..66, ly=0..25) ----
	# Four stout walnut legs + tabletop + lower stretchers
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:863")
	for tx: int in [47, 77]:
		for tz: int in [49, 63]:
			st.fill_box_g(Vector3i(tx, 0, tz), Vector3i(tx + 2, 15, tz + 2), &"doak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:866")
	st.fill_box_g(Vector3i(46, 16, 48), Vector3i(80, 18, 66), &"walnut", 1)
	# Unfurled matte parchment Forged Provenance Certificates + crimson wax seals & brass signet press!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:868")
	st.fill_box_g(Vector3i(50, 19, 52), Vector3i(64, 19, 62), &"parchment", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:869")
	st.fill_box_g(Vector3i(59, 20, 58), Vector3i(62, 20, 61), &"wax_crimson", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:870")
	st.fill_box_g(Vector3i(60, 21, 59), Vector3i(61, 24, 60), &"brass", 1)  # carved signet stamp handle
	# Small wax melting pot, brass jeweler's loupe & beeswax candlestand
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:872")
	st.fill_box_g(Vector3i(68, 19, 51), Vector3i(72, 21, 55), &"copper", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:873")
	st.fill_box_g(Vector3i(69, 22, 52), Vector3i(71, 22, 54), &"wax_crimson", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:874")
	st.fill_box_g(Vector3i(74, 19, 58), Vector3i(76, 20, 60), &"brass", 2)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:875")
	st.fill_box_g(Vector3i(75, 21, 59), Vector3i(75, 26, 59), &"beeswax", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:876")
	st.put_g(75, 27, 59, &"candle_flame", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:877")
	st.fill_box_g(Vector3i(53, 19, 55), Vector3i(56, 20, 57), &"silver", 1)  # forged hallmark plate

	# ---- TALL WALNUT HOT-GOODS TROPHY SHELVES (Back wall, lx=44..98, lz=14..23, ly=0..46) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:880")
	st.fill_box_g(Vector3i(44, 0, 14), Vector3i(98, 46, 16), &"doak", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:881")
	for px: int in [44, 62, 80, 97]:
		st.fill_box_g(Vector3i(px, 0, 15), Vector3i(px + 1, 46, 23), &"walnut", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:883")
	for sy: int in [0, 12, 24, 36, 45]:
		st.fill_box_g(Vector3i(44, sy, 15), Vector3i(98, sy + 1, 23), &"walnut", 1)

	# Shelf Row 1 (y=14): Stolen Silver Chalices & Jeweled Goblets
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:887")
	for gx: int in [49, 55, 67, 74]:
		st.fill_box_g(Vector3i(gx - 1, 14, 18), Vector3i(gx + 1, 14, 20), &"silver", 0)
		st.put_g(gx, 15, 19, &"silver", 1)
		st.fill_box_g(Vector3i(gx - 1, 16, 18), Vector3i(gx + 1, 19, 20), &"silver", 1)
		st.put_g(gx, 18, 20, &"ruby_gem" if (gx % 2 == 1) else &"emerald_gem", 1)
	# Shelf Row 2 (y=26): Stolen Gold Crowns & Rolled Matte Velvet/Silk Tapestries!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:893")
	st.fill_box_g(Vector3i(48, 26, 17), Vector3i(58, 30, 21), &"velvet_crimson", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:894")
	st.fill_box_g(Vector3i(50, 31, 18), Vector3i(56, 33, 20), &"gold", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:895")
	st.fill_box_g(Vector3i(66, 26, 17), Vector3i(76, 31, 21), &"silk_teal", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:896")
	st.fill_box_g(Vector3i(68, 26, 17), Vector3i(69, 31, 21), &"banner_gold", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:897")
	st.fill_box_g(Vector3i(84, 26, 17), Vector3i(94, 31, 21), &"silk_plum", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:898")
	st.fill_box_g(Vector3i(87, 32, 18), Vector3i(91, 34, 20), &"gold", 2)
	# Shelf Row 3 (y=38): Gilded Reliquary Boxes & Ruby/Sapphire Caskets
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:900")
	st.fill_box_g(Vector3i(48, 38, 17), Vector3i(57, 42, 21), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:901")
	st.put_g(52, 40, 21, &"sapphire_gem", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:902")
	st.fill_box_g(Vector3i(66, 38, 17), Vector3i(75, 42, 21), &"gold", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:903")
	st.put_g(70, 40, 21, &"ruby_gem", 1)

	# Live HeraldryGenerator Stolen Noble Banner hung on West cellar wall (lx=14..15, lz=62..83)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:906")
	_stamp_heraldry_wall_banner(st, 14, 50, 62, Vector3i(1, 0, 0), st.plan["arms"])

	# ---- RIVETED IRON COIN STRONGBOX (Right foreground, lx=84..100, lz=62..78, ly=0..18) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:909")
	st.fill_box_g(Vector3i(84, 0, 62), Vector3i(100, 12, 76), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:910")
	st.fill_box_g(Vector3i(85, 1, 63), Vector3i(99, 11, 75), &"iron", 2)
	# Raised brass rivets & lockplate
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:912")
	for rx: int in [85, 92, 99]:
		st.put_g(rx, 4, 76, &"brass", 1)
		st.put_g(rx, 9, 76, &"brass", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:915")
	st.fill_box_g(Vector3i(90, 5, 76), Vector3i(94, 9, 77), &"brass", 2)
	# Overflowing gold & silver coins heaped inside open strongbox + propped iron lid at rear!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:917")
	st.fill_box_g(Vector3i(86, 12, 64), Vector3i(98, 14, 74), &"gold", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:918")
	st.fill_box_g(Vector3i(88, 15, 66), Vector3i(95, 15, 71), &"silver", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:919")
	st.put_g(91, 16, 68, &"emerald_gem", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:920")
	st.fill_box_g(Vector3i(84, 12, 61), Vector3i(100, 22, 63), &"iron", 1)  # open lid hinged at back!

	# Warm cellar lanterns & crucible glow
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:923")
	_build_hooded_wall_lantern(st, 42, 34, 14, Vector3i(0, 0, 1))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:924")
	_build_hooded_wall_lantern(st, 96, 34, 14, Vector3i(0, 0, 1))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:925")
	st.add_light(Vector3(st.wp(30, 26, 50)), &"FIRE", 2.4, 9.0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:926")
	st.add_light(Vector3(st.wp(75, 28, 59)), &"LAMP", 1.8, 8.0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:927")
	st.add_light(Vector3(st.wp(68, 34, 24)), &"LAMP", 1.7, 9.5)

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:929")
	st.door_world_pos = st.wp(27, 0, 12)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:930")
	st.walk_start_world = st.wp(27, 0, 28)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:931")
	st.walk_target_world = st.wp(64, 0, 72)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:932")
	st.walk_waypoints_world = [st.wp(27, 0, 28), st.wp(62, 0, 72), st.wp(88, 0, 82)]
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:933")
	st.anchors = {
		"false_wine_rack": st.wp(26, 18, 18),
		"crucible_furnace": st.wp(30, 22, 49),
		"forgery_bench": st.wp(62, 20, 57),
		"iron_strongbox": st.wp(92, 12, 69),
	}
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_fences_backroom_cellar:939")
	st.interactables = [
		{"kind": "wax_seal_forgery_bench", "world_pos": st.wp(62, 20, 57), "stand_pos": st.wp(62, 0, 70)},
		{"kind": "jeweler_crucible", "world_pos": st.wp(30, 22, 49), "stand_pos": st.wp(32, 0, 62)},
	]


# ===================================================================== 4. noble_vault_heist_chamber

static func _build_noble_vault_heist_chamber(st: _UwBuildState) -> void:
	# Grounded Checkerboard White-Marble & Midnight-Obsidian Gallery Floor (ly=-10..-1)
	var zzt := Time.get_ticks_usec()
	st.fill_ground_pad(&"obsidian", &"dstone")
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:950")
	for lz in range(6, st.lot.z - 4):
		for lx in range(6, st.lot.x - 4):
			var tile_x := (lx - 6) / 6
			var tile_z := (lz - 6) / 6
			var is_white := ((tile_x + tile_z) % 2) == 0
			var border := (lx <= 10 or lx >= 109 or lz <= 10 or lz >= 93)
			if border:
				st.put_g(lx, -1, lz, &"ashlar", posmod(lx + lz, 4))
			else:
				st.put_g(lx, -1, lz, &"marble_white" if is_white else &"obsidian", posmod((lx / 2) + (lz / 2), 4))

	# ---- INLAID BRASS PRESSURE-PLATE FLAGSTONES ALONG THE APPROACH (lx=44..76, lz=56..86) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:962")
	for pz_row: int in [58, 70, 82]:
		for px_col: int in [46, 58, 70]:
			# Raised inlaid brass pressure-plate rim + recessed slate sensor tile + 4 corner brass pins!
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					var is_rim := (absi(dx) == 3 or absi(dz) == 3)
					var is_pin := (absi(dx) == 2 and absi(dz) == 2)
					if is_rim:
						st.put_g(px_col + dx, 0, pz_row + dz, &"brass", 1)
					elif is_pin:
						st.put_g(px_col + dx, 0, pz_row + dz, &"gold", 1)
					else:
						st.put_g(px_col + dx, -1, pz_row + dz, &"slate_flag", 2)

	# ---- CUTAWAY NOBLE MARBLE VAULT GALLERY WALLS (Back lz=8..13 & West lx=8..13) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:977")
	for ly in range(0, 62):
		for lz in range(8, 14):
			for lx in range(8, 112):
				var is_dado := ly <= 10 or ly >= 56
				var is_trim := ly == 11 or ly == 55
				if is_trim:
					st.put_g(lx, ly, lz, &"brass", 1)
				elif is_dado:
					st.put_g(lx, ly, lz, &"obsidian", posmod(lx / 4 + ly, 4))
				else:
					var pilaster := (lx <= 16 or lx >= 104 or absi(lx - 38) <= 3 or absi(lx - 82) <= 3)
					st.put_g(lx, ly, lz, &"marble_white" if pilaster else &"ashlar", posmod(lx / 3 + ly / 4, 4))
		# West Gallery Wall (lx=8..13, lz=14..90)
		for lz in range(14, 90):
			for lx in range(8, 14):
				var is_dado := ly <= 10 or ly >= 56
				var is_trim := ly == 11 or ly == 55
				if is_trim:
					st.put_g(lx, ly, lz, &"brass", 1)
				elif is_dado:
					st.put_g(lx, ly, lz, &"obsidian", posmod(lz / 4 + ly, 4))
				else:
					var pilaster := (lz >= 84 or absi(lz - 40) <= 3 or absi(lz - 64) <= 3)
					st.put_g(lx, ly, lz, &"marble_white" if pilaster else &"ashlar", posmod(lz / 3 + ly / 4, 4))
	# Ornate classical marble & gilded cornice capping both cutaway walls
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1002")
	st.fill_box_g(Vector3i(8, 60, 8), Vector3i(112, 63, 15), &"marble_white", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1003")
	st.fill_box_g(Vector3i(8, 60, 15), Vector3i(15, 63, 90), &"marble_white", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1004")
	st.fill_box_g(Vector3i(14, 59, 14), Vector3i(111, 59, 15), &"gold", 0)

	# ---- LIVE HERALDRYGENERATOR ROYAL HOUSE WALL BANNER BEHIND RELIQUARY (lx=48..72, lz=14..16, ly=20..56) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1007")
	_stamp_heraldry_wall_banner(st, 49, 55, 14, Vector3i(0, 0, 1), st.plan["arms"])

	# ---- MONUMENTAL GILDED WROUGHT-IRON VAULT GRILLE & ARCHWAY (lz=40..44, lx=14..108, ly=0..56) ----
	# Four fluted white-marble gallery piers anchored to floor
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1011")
	for cx: int in [18, 40, 80, 102]:
		st.fill_box_g(Vector3i(cx - 3, 0, 39), Vector3i(cx + 3, 5, 45), &"obsidian", 0)
		st.fill_box_g(Vector3i(cx - 2, 6, 40), Vector3i(cx + 2, 52, 44), &"marble_white", 0)
		st.fill_box_g(Vector3i(cx - 3, 52, 39), Vector3i(cx + 3, 56, 45), &"gold", 0)
	# Heavy lintel arch beam uniting all 4 marble piers overhead (ly=53..58)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1016")
	st.fill_box_g(Vector3i(15, 53, 39), Vector3i(105, 58, 45), &"marble_white", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1017")
	st.fill_box_g(Vector3i(15, 55, 45), Vector3i(105, 56, 45), &"gold", 1)

	# Left & Right Vault Iron Grilles with gilded spearhead tips (lx=21..37 and lx=83..99)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1020")
	for bay: Array in [[21, 37], [83, 99]]:
		var x0 := int(bay[0])
		var x1 := int(bay[1])
		# Stone curb + horizontal wrought-iron transoms
		st.fill_box_g(Vector3i(x0, 0, 41), Vector3i(x1, 3, 43), &"obsidian", 1)
		for ry: int in [14, 28, 42, 51]:
			st.fill_box_g(Vector3i(x0, ry, 42), Vector3i(x1, ry + 1, 42), &"iron", 0)
		for bx in range(x0 + 2, x1, 4):
			st.fill_box_g(Vector3i(bx, 3, 42), Vector3i(bx, 52, 42), &"iron", 1)
			st.put_g(bx, 44, 42, &"gold", 1)  # gilded grille collar!
			st.put_g(bx, 16, 42, &"gold", 1)

	# Central Double-Leaf Gilded Iron Vault Gate swung heroically ajar on both leaves to frame the Royal Crown!
	# Left Gate Leaf hinged at (lx=43, lz=42) swung slightly inward-left (lx=43..52, lz=42..47, grounded ly=0..50)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1034")
	for step in range(0, 10):
		var gx := 43 + step
		var gz := 42 + (step / 2)
		st.fill_box_g(Vector3i(gx, 0, gz), Vector3i(gx, 2, gz), &"iron", 0)
		if step == 0 or step == 9 or (step % 3 == 0):
			st.fill_box_g(Vector3i(gx, 0, gz), Vector3i(gx, 50, gz), &"iron", 1)
			st.put_g(gx, 35, gz, &"gold", 1)
		for ry: int in [18, 34, 48, 49]:
			st.put_g(gx, ry, gz, &"iron", 0)
			if step > 0:
				st.put_g(gx - 1, ry, gz, &"iron", 0)
	# Ornate Masterwork 5-Tumbler Brass Vault Lock-Box mounted on left gate leaf edge (lx=49..53, ly=18..27, lz=45..48)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1046")
	st.fill_box_g(Vector3i(49, 18, 45), Vector3i(53, 27, 47), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1047")
	st.fill_box_g(Vector3i(50, 20, 48), Vector3i(52, 25, 48), &"gold", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1048")
	st.put_g(51, 22, 48, &"obsidian", 0)

	# Right Gate Leaf hinged at (lx=77, lz=42) swung ajar outward-right (lx=77..68, lz=42..47, grounded ly=0..50!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1051")
	for step in range(0, 10):
		var gx := 77 - step
		var gz := 42 + (step / 2)
		st.fill_box_g(Vector3i(gx, 0, gz), Vector3i(gx, 2, gz), &"iron", 0)
		if step == 0 or step == 9 or (step % 3 == 0):
			st.fill_box_g(Vector3i(gx, 0, gz), Vector3i(gx, 50, gz), &"iron", 1)
			st.put_g(gx, 35, gz, &"gold", 1)
		for ry: int in [18, 34, 48, 49]:
			st.put_g(gx, ry, gz, &"iron", 0)
			if step > 0:
				st.put_g(gx + 1, ry, gz, &"iron", 0)

	# ---- VELVET-DRAPED RELIQUARY PLINTH & ROYAL SIGNET CROWN (lx=50..70, lz=18..34, ly=0..34) ----
	# Three-tier stepped white-marble & gold-inlaid sanctuary dais
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1065")
	st.fill_box_g(Vector3i(48, 0, 17), Vector3i(72, 3, 35), &"marble_white", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1066")
	st.fill_box_g(Vector3i(51, 4, 19), Vector3i(69, 7, 33), &"obsidian", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1067")
	st.fill_box_g(Vector3i(54, 8, 21), Vector3i(66, 18, 31), &"marble_white", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1068")
	st.fill_box_g(Vector3i(53, 18, 20), Vector3i(67, 19, 32), &"gold", 0)

	# Matte Crimson Royal Velvet Runner draped cleanly over the reliquary plinth (STYLE_RULES §3.4!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1071")
	st.fill_box_g(Vector3i(56, 20, 22), Vector3i(64, 21, 30), &"velvet_crimson", 1)
	# Draped front velvet runner hanging down the front face of the plinth (strictly 6-connected!)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1073")
	st.fill_box_g(Vector3i(57, 8, 32), Vector3i(63, 20, 32), &"velvet_crimson", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1074")
	st.fill_box_g(Vector3i(57, 8, 32), Vector3i(63, 9, 32), &"banner_gold", 1)  # woven gold fringe!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1075")
	st.fill_box_g(Vector3i(57, 8, 32), Vector3i(57, 20, 32), &"banner_gold", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1076")
	st.fill_box_g(Vector3i(63, 8, 32), Vector3i(63, 20, 32), &"banner_gold", 0)

	# Gleaming Royal Signet Crown resting on velvet cushion (cx=60, cz=26, ly=22..29)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1079")
	for dy in range(0, 6):
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				var d2 := dx * dx + dz * dz
				if d2 >= 7 and d2 <= 17:
					if dy <= 2:
						var is_gem := (dy == 1) and ((dx == 0 and absi(dz) >= 3) or (dz == 0 and absi(dx) >= 3))
						st.put_g(60 + dx, 22 + dy, 26 + dz, &"ruby_gem" if is_gem else &"gold", 1)
					elif dy <= 5:
						# 8 crenellated royal crown spires!
						var spire := (dx == 0 or dz == 0 or absi(dx) == absi(dz))
						if spire:
							st.put_g(60 + dx, 22 + dy, 26 + dz, &"crown_glint" if dy == 5 else &"gold", 2)
	# Velvet royal cap dome inside the crown & cross-orb finial!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1093")
	st.fill_box_g(Vector3i(58, 22, 24), Vector3i(62, 24, 28), &"velvet_crimson", 2)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1094")
	st.fill_box_g(Vector3i(59, 25, 25), Vector3i(61, 26, 27), &"gold", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1095")
	st.put_g(60, 27, 26, &"sapphire_gem", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1096")
	st.put_g(60, 28, 26, &"crown_glint", 0)

	# Flank Reliquary Caskets on inner sanctuary pedestals
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1099")
	st.fill_box_g(Vector3i(25, 0, 20), Vector3i(35, 13, 30), &"marble_white", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1100")
	st.fill_box_g(Vector3i(27, 14, 22), Vector3i(33, 18, 28), &"brass", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1101")
	st.put_g(30, 16, 28, &"emerald_gem", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1102")
	st.fill_box_g(Vector3i(85, 0, 20), Vector3i(95, 13, 30), &"marble_white", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1103")
	st.fill_box_g(Vector3i(87, 14, 22), Vector3i(93, 18, 28), &"silver", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1104")
	st.put_g(90, 16, 28, &"sapphire_gem", 1)

	# ---- HOODED NIGHTWATCH PATROL LANTERN ON FOREGROUND GUARD PEDESTAL (lx=24..34, lz=66..76) ----
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1107")
	st.fill_box_g(Vector3i(25, 0, 67), Vector3i(33, 18, 75), &"obsidian", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1108")
	st.fill_box_g(Vector3i(24, 18, 66), Vector3i(34, 20, 76), &"marble_white", 0)
	# Hooded Nightwatch Iron Lantern resting atop guard pedestal!
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1110")
	st.fill_box_g(Vector3i(27, 21, 69), Vector3i(31, 22, 73), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1111")
	st.fill_box_g(Vector3i(28, 23, 70), Vector3i(30, 28, 72), &"lantern_warm", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1112")
	for lx_o: int in [27, 31]:
		for lz_o: int in [69, 73]:
			st.fill_box_g(Vector3i(lx_o, 23, lz_o), Vector3i(lx_o, 29, lz_o), &"iron", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1115")
	st.fill_box_g(Vector3i(26, 29, 68), Vector3i(32, 31, 74), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1116")
	st.fill_box_g(Vector3i(28, 32, 70), Vector3i(30, 33, 72), &"brass", 1)

	# Wall sconces flanking the vault grille
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1119")
	_build_hooded_wall_lantern(st, 14, 32, 54, Vector3i(1, 0, 0))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1120")
	_build_hooded_wall_lantern(st, 34, 34, 14, Vector3i(0, 0, 1))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1121")
	_build_hooded_wall_lantern(st, 86, 34, 14, Vector3i(0, 0, 1))

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1123")
	st.add_light(Vector3(st.wp(29, 27, 71)), &"LAMP", 2.4, 11.0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1124")
	st.add_light(Vector3(st.wp(60, 30, 28)), &"LAMP", 2.1, 10.5)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1125")
	st.add_light(Vector3(st.wp(22, 32, 54)), &"LAMP", 1.5, 8.5)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1126")
	st.add_light(Vector3(st.wp(86, 34, 20)), &"MOON", 0.95, 10.0)

	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1128")
	st.door_world_pos = st.wp(64, 0, 94)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1129")
	st.walk_start_world = st.wp(64, 0, 90)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1130")
	st.walk_target_world = st.wp(60, 0, 36)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1131")
	st.walk_waypoints_world = [st.wp(64, 0, 90), st.wp(64, 0, 66), st.wp(64, 0, 44), st.wp(60, 0, 36)]
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1132")
	st.anchors = {
		"royal_crown_plinth": st.wp(60, 24, 26),
		"vault_lock_box": st.wp(57, 22, 43),
		"pressure_plates": st.wp(58, 0, 70),
		"nightwatch_lantern": st.wp(29, 26, 71),
		"royal_banner": st.wp(60, 38, 15),
	}
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_noble_vault_heist_chamber:1139")
	st.interactables = [
		{"kind": "vault_tumbler_lock", "world_pos": st.wp(57, 22, 43), "stand_pos": st.wp(58, 0, 50)},
		{"kind": "royal_signet_reliquary", "world_pos": st.wp(60, 24, 26), "stand_pos": st.wp(60, 0, 35)},
	]


# ===================================================================== Shared Underworld Voxel Prop Helpers

static func _build_hooded_wall_lantern(st: _UwBuildState, lx: int, ly: int, lz: int, out_dir: Vector3i) -> void:
	# Wall mounting plate + projecting forged-iron bracket + warm hooded lantern cage (100% 6-connected!)
	var zzt := Time.get_ticks_usec()
	st.fill_box_g(Vector3i(lx - 1, ly - 2, lz - 1), Vector3i(lx + 1, ly + 2, lz + 1), &"iron", 2)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_hooded_wall_lantern:1150")
	for step in range(1, 5):
		var bx := lx + out_dir.x * step
		var bz := lz + out_dir.z * step
		st.put_g(bx, ly + 2, bz, &"iron", 0)
		st.put_g(bx, ly + 1, bz, &"iron", 1)
		if step <= 2:
			st.put_g(bx, ly, bz, &"iron", 2)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_hooded_wall_lantern:1157")
	var cx := lx + out_dir.x * 4
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_hooded_wall_lantern:1158")
	var cz := lz + out_dir.z * 4
	# Hood cap, glowing core, lower pan
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_hooded_wall_lantern:1160")
	st.fill_box_g(Vector3i(cx - 2, ly, cz - 2), Vector3i(cx + 2, ly, cz + 2), &"iron", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_hooded_wall_lantern:1161")
	st.fill_box_g(Vector3i(cx - 1, ly - 4, cz - 1), Vector3i(cx + 1, ly - 1, cz + 1), &"lantern_warm", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_hooded_wall_lantern:1162")
	st.fill_box_g(Vector3i(cx - 1, ly - 5, cz - 1), Vector3i(cx + 1, ly - 5, cz + 1), &"brass", 0)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_hooded_wall_lantern:1163")
	st.put_g(cx - 1, ly - 2, cz - 1, &"iron", 1)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _build_hooded_wall_lantern:1164")
	st.put_g(cx + 1, ly - 2, cz + 1, &"iron", 1)


static func _build_banded_barrel(st: _UwBuildState, cx: int, by: int, cz: int, rad: int, h: int) -> void:
	var zzt := Time.get_ticks_usec()
	for dy in range(0, h):
		var bulge := 1 if (dy >= 3 and dy <= h - 4) else 0
		var r := rad + bulge
		var is_hoop := (dy == 2 or dy == h - 3)
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d2 := dx * dx + dz * dz
				if d2 <= r * r + 1:
					var rim := d2 >= (r - 1) * (r - 1)
					if is_hoop and rim:
						st.put_g(cx + dx, by + dy, cz + dz, &"iron", 0)
					else:
						st.put_g(cx + dx, by + dy, cz + dz, &"oak" if (dx % 2 == 0) else &"plank", posmod(dx + dz, 3))


static func _stamp_chalk_crown(st: _UwBuildState, x0: int, y0: int, z: int) -> void:
	# Thieves'-cant 3-point gutter crown glyph + arrow painted cleanly on brick face (z attached to z-1!)
	var zzt := Time.get_ticks_usec()
	var rows := [
		"..#...#...#..",
		"..##..#..##..",
		"..####.####..",
		"..#########..",
		"..#########..",
		".............",
		"....#####....",
		"......#..#...",
		"....######...",
	]
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _stamp_chalk_crown:1196")
	for ri in rows.size():
		var row: String = rows[ri]
		for ci in row.length():
			if row.substr(ci, 1) == "#":
				st.put_g(x0 + ci, y0 + (rows.size() - 1 - ri), z, &"chalk_mark", 0)


static func _stamp_chalk_eye_and_diamond_west(st: _UwBuildState, x: int, y0: int, z0: int) -> void:
	# Thieves'-cant "Safe Fence / Watch Out" eye & diamond runes on West brick wall (x attached to x-1!)
	var zzt := Time.get_ticks_usec()
	var rows := [
		"....#####....",
		"..##.....##..",
		".#...###...#.",
		".#...#.#...#.",
		".#...###...#.",
		"..##.....##..",
		"....#####....",
		".............",
		"......#......",
		".....#.#.....",
		"....#...#....",
		".....#.#.....",
		"......#......",
	]
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _stamp_chalk_eye_and_diamond_west:1220")
	for ri in rows.size():
		var row: String = rows[ri]
		for ci in row.length():
			if row.substr(ci, 1) == "#":
				st.put_g(x, y0 + (rows.size() - 1 - ri), z0 + ci, &"chalk_mark", 0)


## Stamps a live `HeraldryGenerator` swallowtail wall banner directly onto a back (+Z) or west (+X) wall
## using our palette's 7 strictly matte non-swaying heraldic tincture cloth groups (STYLE_RULES §3.4)!
static func _stamp_heraldry_wall_banner(
	st: _UwBuildState,
	ax: int,
	top_y: int,
	az: int,
	normal_dir: Vector3i,
	arms: Dictionary
) -> void:
	var div := String(arms.get("division", "plain")).to_lower()
	var f1 := String(arms.get("field_primary", "gules")).to_lower()
	var f2 := String(arms.get("field_secondary", f1)).to_lower()
	var ch := String(arms.get("charge", "crown")).to_lower()
	var ct := String(arms.get("charge_tincture", "or")).to_lower()

	var g1: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["gules"]) as Dictionary)["palette_group"]
	var g2: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(f2, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var gc: StringName = (HeraldryGenerator.TINCTURE_SPEC.get(ct, HeraldryGenerator.TINCTURE_SPEC["or"]) as Dictionary)["palette_group"]
	var bmp: Array = HeraldryGenerator.CHARGE_BITMAPS.get(ch, HeraldryGenerator.CHARGE_BITMAPS["crown"])

	var bw := 21
	var bh := 31
	# Iron mounting brackets & gilded crossbar attached directly to the wall behind (`az - 1` or `ax - 1`)
	if normal_dir == Vector3i(0, 0, 1):
		for bx_off: int in [3, bw - 4]:
			st.fill_box_g(Vector3i(ax + bx_off, top_y, az - 1), Vector3i(ax + bx_off, top_y + 1, az + 1), &"iron", 0)
		st.fill_box_g(Vector3i(ax - 1, top_y, az + 1), Vector3i(ax + bw, top_y + 1, az + 1), &"iron", 1)
		st.put_g(ax - 2, top_y, az + 1, &"gold", 1)
		st.put_g(ax + bw + 1, top_y, az + 1, &"gold", 1)
		# Brass hanging rings bridging crossbar (top_y) to banner cloth (top_y - 1)
		for rx_off: int in [3, 7, 10, 13, 17]:
			st.put_g(ax + rx_off, top_y - 1, az + 1, &"brass", 1)
	else:
		for bz_off: int in [3, bw - 4]:
			st.fill_box_g(Vector3i(ax - 1, top_y, az + bz_off), Vector3i(ax + 1, top_y + 1, az + bz_off), &"iron", 0)
		st.fill_box_g(Vector3i(ax + 1, top_y, az - 1), Vector3i(ax + 1, top_y + 1, az + bw), &"iron", 1)
		st.put_g(ax + 1, top_y, az - 2, &"gold", 1)
		st.put_g(ax + 1, top_y, az + bw + 1, &"gold", 1)
		for rz_off: int in [3, 7, 10, 13, 17]:
			st.put_g(ax + 1, top_y - 1, az + rz_off, &"brass", 1)

	# Paint cloth voxels downward from top_y - 2 to top_y - 2 - bh + 1 (6-connected top-down via rings!)
	for row_i in bh:
		var ly := top_y - 2 - row_i
		var v_norm := float(row_i) / float(bh - 1)
		for col_i in bw:
			var u_norm := float(col_i) / float(bw - 1)
			# Swallowtail V-notch in lower 22% of banner
			if v_norm > 0.78:
				var notch_frac := (v_norm - 0.78) / 0.22
				var dist_ctr := absf(u_norm - 0.5) * 2.0
				if dist_ctr < notch_frac * 0.52:
					continue
			var is_border := (col_i == 0 or col_i == bw - 1 or row_i == 0 or row_i == bh - 1)
			var grp: StringName = g1
			var shade := 0
			if is_border:
				grp = &"her_fringe"
				shade = 1 if (row_i == 0) else 0
			else:
				# Division pattern
				var use_g2 := false
				match div:
					"per_pale":
						use_g2 = u_norm >= 0.5
					"per_fess":
						use_g2 = v_norm >= 0.45
					"quarterly":
						use_g2 = (u_norm >= 0.5) != (v_norm >= 0.45)
					"chevron":
						var cy := 0.34 + absf(u_norm - 0.5) * 0.65
						use_g2 = absf(v_norm - cy) < 0.10
					"bend":
						use_g2 = absf((u_norm - 0.5) - (v_norm - 0.44)) < 0.14
					"saltire":
						use_g2 = absf((u_norm - 0.5) - (v_norm - 0.44)) < 0.11 or absf((u_norm - 0.5) + (v_norm - 0.44)) < 0.11
					"cross":
						use_g2 = absf(u_norm - 0.5) < 0.12 or absf(v_norm - 0.42) < 0.10
				grp = g2 if use_g2 else g1
				shade = 2 if (col_i % 5 == 0) else 0  # subtle woven vertical pleat shading!

				# Sample HeraldryGenerator 24x24 charge bitmap onto the center chest of the banner
				if col_i >= 3 and col_i <= bw - 4 and row_i >= 4 and row_i <= 20:
					var bx := clampi(int(round(float(col_i - 3) * 23.0 / float(bw - 7))), 0, 23)
					var by := clampi(int(round(float(row_i - 4) * 23.0 / 16.0)), 0, 23)
					var ch_c := String(bmp[by]).substr(bx, 1)
					if ch_c != ".":
						grp = gc
						shade = 1 if ch_c == "+" else (2 if ch_c == "-" else 0)

			if normal_dir == Vector3i(0, 0, 1):
				st.put_g(ax + col_i, ly, az + 1, grp, shade)
			else:
				st.put_g(ax + 1, ly, az + col_i, grp, shade)


# ===================================================================== 4-Way Cardinal Rotation & Blitting

static func _rot_local_pt(p: Vector3i, cl: Vector3i, facing: Vector3i) -> Vector3i:
	var zzt := Time.get_ticks_usec()
	if facing == Vector3i(0, 0, 1):
		return p
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _rot_local_pt:1329")
	if facing == Vector3i(1, 0, 0):
		return Vector3i(p.z, p.y, cl.x - 1 - p.x)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _rot_local_pt:1331")
	if facing == Vector3i(0, 0, -1):
		return Vector3i(cl.x - 1 - p.x, p.y, cl.z - 1 - p.z)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _rot_local_pt:1333")
	return Vector3i(cl.z - 1 - p.z, p.y, p.x)


static func _rot_dir(d: Vector3i, facing: Vector3i) -> Vector3i:
	var zzt := Time.get_ticks_usec()
	if facing == Vector3i(0, 0, 1):
		return d
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _rot_dir:1339")
	if facing == Vector3i(1, 0, 0):
		return Vector3i(d.z, d.y, -d.x)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _rot_dir:1341")
	if facing == Vector3i(0, 0, -1):
		return Vector3i(-d.x, d.y, -d.z)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _rot_dir:1343")
	return Vector3i(-d.z, d.y, d.x)


static func _rot_world_pt(wp: Vector3i, s_origin: Vector3i, cl: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	var zzt := Time.get_ticks_usec()
	var lp := wp - s_origin
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _rot_world_pt:1348")
	var rl := _rot_local_pt(lp, cl, facing)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _rot_world_pt:1349")
	return d_origin + rl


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
	var sdata := src.get_data()
	var dsz := dst.get_size()
	var ssx := ssz.x
	var sszz := ssz.z

	for ly in range(-GROUND_PAD_DEPTH, canon_lot.y):
		var sy := s_origin.y + ly
		var dy := d_origin.y + ly
		if sy < 0 or sy >= ssz.y or dy < 0 or dy >= dsz.y:
			continue
		var syb := sy * sszz
		for lz in range(0, canon_lot.z):
			var sz := s_origin.z + lz
			if sz < 0 or sz >= ssz.z:
				continue
			var srow := ssx * (sz + syb)
			for lx in range(0, canon_lot.x):
				var sx := s_origin.x + lx
				if sx < 0 or sx >= ssz.x:
					continue
				var id := int(sdata[sx + srow])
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
	var zzt := Time.get_ticks_usec()
	var ctx := HashingContext.new()
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1441")
	ctx.start(HashingContext.HASH_SHA256)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1442")
	var sz := vol.get_size()
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1443")
	var data := vol.get_data()
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1444")
	var x0 := clampi(origin.x, 0, sz.x)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1445")
	var x1 := clampi(origin.x + lot.x, 0, sz.x)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1446")
	var y0 := clampi(origin.y - GROUND_PAD_DEPTH, 0, sz.y)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1447")
	var y1 := clampi(origin.y + lot.y, 0, sz.y)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1448")
	var z0 := clampi(origin.z, 0, sz.z)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1449")
	var z1 := clampi(origin.z + lot.z, 0, sz.z)
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1450")
	var sx := sz.x
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1451")
	var szz := sz.z
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1452")
	for y in range(y0, y1):
		var ybase := y * szz
		for z in range(z0, z1):
			var start_i := x0 + sx * (z + ybase)
			ctx.update(data.slice(start_i, start_i + (x1 - x0)))
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1457")
	var meta := {
		"diorama_id": String(res["diorama_id"]),
		"biome": String(res["biome"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
		"door": [res["door_world_pos"].x, res["door_world_pos"].y, res["door_world_pos"].z],
		"arms_hash": String((res.get("arms", {}) as Dictionary).get("arms_hash", "")),
	}
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1464")
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	zzt = LoadTrace.zz(zzt, "underworld_voxel_builder.gd _compute_world_hash:1465")
	return ctx.finish().hex_encode()


# ===================================================================== Internal Build State

class _UwBuildState:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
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

	func put_w(p: Vector3i, id: int) -> void:
		if not in_lot(p):
			return
		var sz := vol.get_size()
		if p.x < 0 or p.y < 0 or p.z < 0 or p.x >= sz.x or p.y >= sz.y or p.z >= sz.z:
			return
		vol.set_voxel(p.x, p.y, p.z, id)

	func put_g(lx: int, ly: int, lz: int, group: StringName, idx := -1) -> void:
		var g: StringName = group if pal.groups.has(group) else &"dstone"
		var p := wp(lx, ly, lz)
		var arr: Array = pal.groups[g]
		var id: int = arr[clampi(idx, 0, arr.size() - 1)] if idx >= 0 else pal.pick(g, p.x, p.y, p.z)
		put_w(p, id)

	func fill_box_g(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
					put_g(x, y, z, group, idx)

	## 6-connected discrete line (strictly steps one axis per voxel so zero diagonal gaps/floaters!).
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

	## Thick 6-connected structural beam / crane boom connecting `a` to `b`.
	func tube_g(a: Vector3, b: Vector3, r0: float, r1: float, group: StringName) -> void:
		var steps := maxi(1, int(ceil(a.distance_to(b) * 2.2)))
		var prev_c := Vector3i(roundi(a.x), roundi(a.y), roundi(a.z))
		for i in range(0, steps + 1):
			var t := float(i) / float(steps)
			var p := a.lerp(b, t)
			var rad := lerpf(r0, r1, t)
			var ir := int(ceil(rad))
			var ci := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z))
			if i > 0:
				line6_g(prev_c, ci, group, 0)
			prev_c = ci
			for dy in range(-ir, ir + 1):
				for dz in range(-ir, ir + 1):
					for dx in range(-ir, ir + 1):
						if float(dx * dx + dy * dy + dz * dz) <= rad * rad + 0.35:
							put_g(ci.x + dx, ci.y + dy, ci.z + dz, group, posmod(ci.x + dy + dz, 3))

	func fill_ground_pad(surface_group := &"slate_flag", sub_group := &"dstone") -> void:
		var top_g: StringName = surface_group if pal.groups.has(surface_group) else &"dstone"
		var sub_g: StringName = sub_group if pal.groups.has(sub_group) else &"dstone"
		for lz in range(0, lot.z):
			for lx in range(0, lot.x):
				for ly in range(-GROUND_PAD_DEPTH, 0):
					if ly == -1:
						var p := wp(lx, ly, lz)
						put_w(p, pal.ppick(top_g, p.x, p.y, p.z, 5.0))
					else:
						put_g(lx, ly, lz, sub_g, 0)

	func add_light(world_pos: Vector3, kind := &"LAMP", energy := 1.8, rng := 8.5) -> void:
		lights.append({"pos": world_pos, "kind": kind, "energy": energy, "range": rng})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"diorama_id": plan["diorama_id"],
			"assembly_id": plan["diorama_id"],
			"biome": plan["biome"],
			"seed": int(plan["seed"]),
			"arms": (plan["arms"] as Dictionary).duplicate(true),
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
		res["hash"] = UnderworldVoxelBuilder._compute_world_hash(vol, origin, lot, res)
		return res
