class_name M4BiomeData
extends RefCounted
## Reads biome palettes, settlement materials, climate adaptations, and culture defaults
## directly from `data/biomes/*.json`, `data/cultures/*.json`, and `data/structures/variation_matrix.json`
## via canonical Step 0 `DataRoot`, and builds a deterministic 8-bit VoxelPalette (< 255 ids)
## tailored for each of the 6 M4 biomes.

const M4_BIOMES: Array[StringName] = [
	&"temperate_meadow",
	&"mixed_forest",
	&"pine_upland",
	&"lakeland",
	&"deepwood",
	&"underdeep",
]

## Default native culture per M4 biome (from data/cultures/*.json homeland_biomes).
const DEFAULT_CULTURE := {
	&"temperate_meadow": &"hearthfolk",
	&"mixed_forest": &"hearthfolk",
	&"pine_upland": &"fjordfolk",
	&"lakeland": &"fenfolk",
	&"deepwood": &"hedgefolk",
	&"underdeep": &"goblin_warren",
}

## Signature M4 structure pairs (2+ per biome, verified against variation_matrix.json & STRUCTURES.md §10).
const BIOME_SIGNATURES := {
	&"temperate_meadow": [
		{type = &"watermill", variant = &"undershot"},
		{type = &"granary", variant = &"tithe"},
	],
	&"mixed_forest": [
		{type = &"charcoal_camp", variant = &""},
		{type = &"sawmill", variant = &"sawpit"},
	],
	&"pine_upland": [
		{type = &"sawmill", variant = &"water_sawmill"},
		{type = &"mine_head", variant = &""},
	],
	&"lakeland": [
		{type = &"fishery", variant = &"boathouse"},
		{type = &"bridge", variant = &"lakeland"},
	],
	&"deepwood": [
		{type = &"grove_sanctuary", variant = &"druid_grove"},
		{type = &"charcoal_camp", variant = &"deepwood"},
	],
	&"underdeep": [
		{type = &"mine_head", variant = &"mine_hall"},
		{type = &"market_cross", variant = &"loot_market"},
	],
}

static var _cache := {}
## Guards _cache: profile() runs on WorkerThreadPool tasks (VoxelCraftJob grows the valley's buildings in parallel,
## and the main thread may ask at the same time). Two threads filling the Dictionary at once freed a profile another
## thread was cloning: the intermittent signal 11 during valley load (docs/slice/valley-crash/README.md).
static var _cache_lock := Mutex.new()


static func clear_cache() -> void:
	_cache_lock.lock()
	_cache.clear()
	_cache_lock.unlock()


static func _default_data_dir() -> String:
	return DataRoot.dir()


static func _read_json(path: String) -> Dictionary:
	var layered := DataPacks.overlaid_rel(path)
	if layered != "":
		# Layered read (docs/prod/packs/DESIGN.md): a theme override or a data pack touches this file.
		var merged: Variant = DataPacks.load_json(layered)
		return merged if merged is Dictionary else {}
	path = DataRoot.biome_file(path)
	if not FileAccess.file_exists(path):
		push_warning("M4BiomeData: missing json %s" % path)
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}


static func _surface_id(name: String) -> int:
	if VoxelPalette.Surface.has(name):
		return int(VoxelPalette.Surface[name])
	return VoxelPalette.Surface.MATTE


## Clones an existing palette keeping its exact voxel IDs, and adds alias groups for any DungeonKit /
## BedroomKit names the palette lacks (without modifying canonical game/world/interior_host.gd).
static func aliased_palette(base_pal: VoxelPalette) -> VoxelPalette:
	var p := base_pal.clone_with_same_ids()
	var g := p.groups
	var pick := func(names: Array) -> Array:
		var out: Array = []
		for n: StringName in names:
			if g.has(n):
				out.append_array(g[n])
		return out
	var alias := {
		dtimber = [&"wood", &"oak"], dplank = [&"plank", &"wood"], quilt = [&"rug", &"tunic", &"canvas"],
		fur = [&"hair", &"bark"], gold = [&"straw", &"ochre"], brass = [&"straw", &"ochre"],
		damask = [&"rug", &"rpaint"], wax = [&"canvas", &"linen"], clay = [&"brick", &"dirt"],
		bathwater = [&"dwater", &"tunic"], coat = [&"tunic", &"trous", &"dpaint"],
		hat = [&"rug", &"rpaint"], apron = [&"belt", &"trous", &"wood"],
		book = [&"rug", &"tunic", &"belt", &"rpaint"], bone = [&"linen", &"canvas"],
		potion = [&"rpaint", &"dpaint", &"tunic"], elixir = [&"fungus", &"lamp"],
		herb = [&"leaf", &"moss", &"oakleaf"], fish = [&"slate", &"stone"],
		meat = [&"brick", &"rpaint", &"dirt"], bread = [&"ochre", &"dirt", &"straw"],
		cheese = [&"straw", &"ochre"], ale = [&"wood", &"oak"], ginger = [&"autumn", &"brick", &"ochre"],
		dcloth = [&"canvas", &"wood"], coldlamp = [&"lamp"], dplaster = [&"plast", &"whitewash"],
		dmortar = [&"mortar", &"dark"], dcobble = [&"cobble", &"stone"], dflag = [&"ashlar", &"stone"],
		drock = [&"dstone", &"stone"], ddirt = [&"dirt"], dmoss = [&"moss"],
		linen = [&"canvas", &"whitewash"], rug = [&"rpaint", &"paint", &"brick"], ember = [&"lamp"],
		cateye = [&"lamp"], silk = [&"rug", &"rosewash"], chalk = [&"whitewash", &"linen", &"canvas"],
		stained = [&"pane", &"lamp"], char = [&"dark", &"dstone"], ash = [&"stone", &"ashlar"],
		dwater = [&"bluewash", &"tunic", &"slate"], fungus = [&"lamp"], hot = [&"ember", &"lamp"],
	}
	for k: String in alias:
		if not g.has(StringName(k)):
			var ids: Array = pick.call(alias[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	var second := {
		hat = [&"paint", &"tunic"], damask = [&"paint", &"brick"], meat = [&"paint", &"dirt"],
		rug = [&"paint", &"brick"], clay = [&"dirt", &"wood"], gold = [&"straw", &"sand"],
		brass = [&"straw", &"sand"], potion = [&"paint", &"bluewash"],
	}
	for k: String in second:
		if not g.has(StringName(k)):
			var ids: Array = pick.call(second[k])
			if not ids.is_empty():
				g[StringName(k)] = ids
	return p


## Safely resolves a culture override from String/StringName or Chronicle integer CultureId.
static func resolve_culture_id(raw_culture: Variant, biome_id: StringName, culture_map: Dictionary = {}) -> StringName:
	var bid := biome_id if biome_id in M4_BIOMES else &"temperate_meadow"
	var fallback: StringName = StringName(DEFAULT_CULTURE.get(bid, &"hearthfolk"))
	if typeof(raw_culture) == TYPE_NIL:
		return fallback
	if raw_culture is int:
		if culture_map.has(raw_culture):
			return resolve_culture_id(culture_map[raw_culture], bid)
		var skey := str(raw_culture)
		if culture_map.has(skey):
			return resolve_culture_id(culture_map[skey], bid)
		return StringName(CultureRegistry.id_of(raw_culture)) if CultureRegistry.id_of(raw_culture) != "" else fallback
	if raw_culture is StringName or raw_culture is String:
		var s := String(raw_culture).strip_edges().to_lower()
		if s == "" or s.is_valid_int():
			return fallback
		return StringName(s)
	return fallback


## Clones a cached profile so caller mutations NEVER pollute the static cache!
static func _clone_profile(src: Dictionary) -> Dictionary:
	var out := {}
	for k in src:
		var v: Variant = src[k]
		if str(k) == "palette" and v is VoxelPalette:
			out[k] = (v as VoxelPalette).clone_with_same_ids()
		elif v is Dictionary:
			out[k] = (v as Dictionary).duplicate(true)
		elif v is Array:
			out[k] = (v as Array).duplicate(true)
		else:
			out[k] = v
	return out


## Merges this biome profile's palette into an existing VoxelVolume without clobbering any previously
## assigned palette IDs from another biome! Returns `{palette: VoxelPalette, materials: Dictionary}`.
static func bind_palette_to_volume(world: VoxelVolume, prof: Dictionary) -> Dictionary:
	var mats: Dictionary = (prof.materials as Dictionary).duplicate(true)
	var src_pal: VoxelPalette = prof.palette
	if not is_instance_valid(world):
		return {palette = src_pal.clone_with_same_ids(), materials = mats}
	if not world.has_meta(&"m4_palette"):
		var bound := src_pal.clone_with_same_ids()
		bound.apply_to(world)
		world.set_meta(&"m4_palette", bound)
		world.set_meta(&"m4_water_biome", prof.biome)
		return {palette = bound, materials = mats}

	var active: VoxelPalette = world.get_meta(&"m4_palette")
	var first_water_biome: StringName = world.get_meta(&"m4_water_biome", &"")
	var start_idx: int = active._entries.size()

	# Append any biome-specific groups that active lacks (never overwriting existing IDs!).
	for gname: StringName in src_pal.groups:
		if gname == &"dwater":
			if str(first_water_biome) != str(prof.biome):
				var wkey := StringName("dwater_" + String(prof.biome))
				if not active.groups.has(wkey):
					var wids: Array[int] = []
					for sid: int in src_pal.groups[&"dwater"]:
						if active._entries.size() >= 255:
							break
						active._entries.append((src_pal._entries[sid] as Array).duplicate())
						wids.append(active._entries.size() - 1)
					if not wids.is_empty():
						active.groups[wkey] = wids
				if active.groups.has(wkey):
					mats[&"water"] = wkey
			continue
		if active.groups.has(gname):
			continue
		var new_ids: Array[int] = []
		for sid: int in src_pal.groups[gname]:
			if active._entries.size() >= 255:
				break
			active._entries.append((src_pal._entries[sid] as Array).duplicate())
			new_ids.append(active._entries.size() - 1)
		if not new_ids.is_empty():
			active.groups[gname] = new_ids

	# Write ONLY newly appended slots into the volume so earlier biomes' IDs stay 100% intact!
	for i in range(start_idx, active._entries.size()):
		var e: Array = active._entries[i]
		world.set_palette_entry(i, e[0], e[1], e[2])
		world.set_palette_surface(i, e[3])

	return {palette = active.clone_with_same_ids(), materials = mats}


## Loads and caches a biome + culture architectural profile and its tailored VoxelPalette.
## Always returns an isolated copy so mutations cannot leak across calls. Thread-safe (one profile is built at a
## time; the copy handed back is the caller's own).
static func profile(biome_id: StringName, culture_override: Variant = &"", data_dir := "") -> Dictionary:
	_cache_lock.lock()
	var out := _profile_locked(biome_id, culture_override, data_dir)
	_cache_lock.unlock()
	return out


static func _profile_locked(biome_id: StringName, culture_override: Variant, data_dir: String) -> Dictionary:
	var bid := biome_id if biome_id in M4_BIOMES else &"temperate_meadow"
	var cid := resolve_culture_id(culture_override, bid)
	var ddir := data_dir if data_dir != "" else _default_data_dir()
	var cache_key := "%s|%s|%s" % [bid, cid, ddir]
	if _cache.has(cache_key):
		return _clone_profile(_cache[cache_key])

	var bjson := _read_json(ddir.path_join("biomes").path_join(String(bid) + ".json"))
	var shared: Dictionary = _read_json(ddir.path_join("biomes/_shared_palette.json")).get("groups", {})
	var cpath := ddir.path_join("cultures").path_join(String(cid) + ".json")
	if not DataPacks.file_exists(cpath):
		var usual := StringName(DEFAULT_CULTURE.get(bid, &"hearthfolk"))      # the land's own
		CultureRegistry.say_plain(String(cid), "how its barns and halls are built", String(usual))
		cid = usual
		cpath = ddir.path_join("cultures").path_join(String(cid) + ".json")
	var cjson := _read_json(cpath)
	var vmat := _read_json(ddir.path_join("structures/variation_matrix.json"))
	var vbiome: Dictionary = vmat.get("biomes", {}).get(String(bid), {})

	var pal := _build_palette(bid, bjson, shared)
	var bset: Dictionary = bjson.get("settlement", {})
	var bmats: Dictionary = bset.get("materials", {})
	var broles: Dictionary = bjson.get("palette", {}).get("roles", {})
	var bpal_groups: Dictionary = bjson.get("palette", {}).get("groups", {})
	var weather: Dictionary = bjson.get("weather", {})
	var carch: Dictionary = cjson.get("architecture", {})
	var cprops: Dictionary = carch.get("proportions", {})
	var cmats: Dictionary = carch.get("materials_default", {})
	var cmasonry: Dictionary = carch.get("masonry", {})
	var cmotifs: Dictionary = carch.get("motifs", {})
	var ccols: Dictionary = carch.get("colours", {})

	var is_custom_culture := cid != StringName(DEFAULT_CULTURE.get(bid, &"hearthfolk"))
	var is_underground := String(weather.get("sky_tint", "")) == "#000000" or String(bset.get("foundation_type", "")) == "dug_in"

	# 1. Ground / terrain / flora roles directly from data/biomes/<id>.json palette.roles & groups
	var ground_group := _pick_existing(pal, [StringName(broles.get("top", "grass")), &"grass", &"dirt"])
	var sub_group := _pick_existing(pal, [StringName(broles.get("sub", "dirt")), &"dirt"])
	var path_group := _pick_existing(pal, [StringName(broles.get("path", "path")), &"path", &"dirt"])
	var accent_group := _pick_existing(pal, [StringName(broles.get("accent", "flower")), &"flower", &"moss"])
	var leaf_group := _pick_biome_flora(pal, bpal_groups, bjson, true)
	var bark_group := _pick_biome_flora(pal, bpal_groups, bjson, false)
	var moss_group := _pick_existing(pal, [
		&"dmoss" if is_underground else &"deepmoss" if bpal_groups.has("deepmoss") else &"moss",
		&"moss",
	])

	# 2. Architectural timber, walls, plinth, masonry & roof resolved directly from biome + culture JSON!
	var raw_frame := StringName(cmats.get("frame", bmats.get("frame", "oak"))) if is_custom_culture else StringName(bmats.get("frame", cmats.get("frame", "oak")))
	var frame_cands: Array = []
	if bpal_groups.has("oldbark") and raw_frame == &"oak":
		frame_cands.append(&"oldbark")
	if String(bset.get("foundation_type", "")) == "stilts_shore" and raw_frame == &"oak":
		frame_cands.append(&"goak")
	frame_cands.append_array([raw_frame, StringName(bmats.get("frame", "oak")), &"oak", &"dtimber", &"wood"])
	var timber := _pick_existing(pal, frame_cands)

	var b_walls: Array = bmats.get("walls", ["plast", "oak"])
	var c_walls: Array = cmats.get("walls", [])
	var primary_wall := StringName(c_walls[0]) if (is_custom_culture and c_walls.size() > 0) else (StringName(b_walls[0]) if b_walls.size() > 0 else &"plast")
	var wall_res := _resolve_wall(pal, primary_wall, c_walls, b_walls, bpal_groups, is_underground)
	var wall_mode: StringName = wall_res.mode
	var plaster: StringName = wall_res.group

	var masonry_style_raw := String(cmasonry.get("style", "ashlar"))
	var masonry: StringName = &"ashlar"
	var plinth: StringName = &"ashlar"
	if masonry_style_raw == "brick":
		masonry = &"brick"
		plinth = _pick_existing(pal, [&"brick", &"ashlar"])
	elif masonry_style_raw == "rubble_mismatch" or is_underground:
		masonry = &"rubble"
		plinth = _pick_existing(pal, [&"dcobble", &"dstone", &"cobble"])
	elif String(broles.get("cliff", "")) == "granite" and pal.groups.has(&"granite"):
		masonry = &"ashlar"
		plinth = &"granite"
	elif bpal_groups.has("deepmoss"):
		masonry = &"flint"
		plinth = &"cobble"
	elif String(broles.get("top", "")) == "goldlitter":
		masonry = &"ashlar"
		plinth = &"cobble"
	else:
		masonry = &"ashlar"
		plinth = _pick_existing(pal, [StringName(broles.get("cliff", "ashlar")) if String(broles.get("cliff", "")) != "stone" else &"ashlar", &"ashlar", &"cobble"])

	var raw_roof := StringName(cmats.get("roof", bmats.get("roof", "thatch"))) if is_custom_culture else StringName(bmats.get("roof", cmats.get("roof", "thatch")))
	var roof_res := _resolve_roof(pal, raw_roof, timber, is_underground)
	var roof_style: StringName = roof_res.style
	var roof_group: StringName = roof_res.group
	var ridge_group: StringName = roof_res.ridge

	# 3. Doors, windows, lights, and non-swaying cloth ribbons from culture/biome JSON
	var floor_group: StringName = &"dflag" if is_underground else &"plank"
	var door_group := _resolve_door_group(pal, ccols, bpal_groups, is_underground)
	var lamp_group: StringName = &"coldlamp" if is_underground else &"lamp"
	var glow_group: StringName = &"fungus" if (String(broles.get("accent", "")) == "fungus" or is_underground) else &"lamp"
	var win_motifs: Dictionary = cmotifs.get("window", {})
	var window_style: StringName = &"slit" if (is_underground or (int(win_motifs.get("slit", 0)) + int(win_motifs.get("none", 0)) > int(win_motifs.get("leaded_diamond", 0)) + int(win_motifs.get("shuttered", 0)) + int(win_motifs.get("small_square", 0)))) else &"leaded"
	var pane_group: StringName = &"dark" if window_style == &"slit" else &"pane"
	# Non-swaying, non-glowing cloth ribbon palette group (STYLE_RULES §3.4: cloth NEVER sways or glows!)
	var ribbon_group := _resolve_ribbon_group(pal, ccols, is_underground)

	# 4. Atmospheric daylight & flora scale from biome JSON (deepwood green_twilight = 40% daylight, cathedral oaks 2.2-3.2x!)
	var daylight_mult := 0.30 if is_underground else 1.0
	for sp: Variant in weather.get("specials", []):
		if sp is Dictionary and String(sp.get("id", "")) == "green_twilight":
			daylight_mult = 0.45
	var tree_scale := 1.0
	for fl: Variant in bjson.get("flora", []):
		if fl is Dictionary:
			var sp_name := String(fl.get("species", "")).to_lower()
			if sp_name.contains("oak") or sp_name.contains("pine") or sp_name.contains("willow"):
				var sc: Array = fl.get("scale", [1.0, 1.0])
				if sc.size() >= 2:
					var avg_sc := (float(sc[0]) + float(sc[1])) * 0.5
					if avg_sc > 1.5:
						tree_scale = clampf(avg_sc * 0.62, 1.15, 1.70)

	var sky_hex := String(weather.get("sky_tint", "#9cc8ee"))
	var sky_col := Color(0.06, 0.08, 0.13) if (sky_hex == "#000000" or is_underground) else Color.html(sky_hex)
	if daylight_mult < 0.6 and not is_underground:
		sky_col = Color(0.16, 0.28, 0.22)

	var prof := {
		biome = bid,
		biome_name = String(bjson.get("name", String(bid))),
		culture = cid,
		palette = pal,
		foundation_type = String(bset.get("foundation_type", "stone_footing")),
		climate_adapt = vbiome.get("adapt", []),
		excluded = vbiome.get("excluded", []),
		boost = vbiome.get("boost", {}),
		signatures = BIOME_SIGNATURES.get(bid, []),
		proportions = {
			bay = clampi(int(cprops.get("bay", 16)), 16, 18),
			plate = clampi(int(cprops.get("plate", 42)) + 6, 44, 52),
			eave = clampi(int(cprops.get("eave", 7)), 3, 9),
			verge = clampi(int(cprops.get("verge", 5)), 3, 7),
			pitch = clampf(tan(deg_to_rad(float(cprops.get("roof_pitch_deg", 45)))), 0.85, 1.35),
		},
		wall_mode = wall_mode,
		roof_style = roof_style,
		masonry = masonry,
		window_style = window_style,
		daylight_mult = daylight_mult,
		tree_scale = tree_scale,
		wealth_ladder = carch.get("wealth_ladder", {}),
		materials = {
			timber = timber,
			plaster = plaster,
			plinth = plinth,
			thatch = roof_group,
			ridge = ridge_group,
			ligger = &"ligger",
			floor = floor_group,
			found = &"found" if not is_underground else &"drock",
			door = door_group,
			pane = pane_group,
			lead = &"lead",
			iron = &"iron",
			lamp = lamp_group,
			glow = glow_group,
			box = floor_group,
			soil = sub_group,
			flower = accent_group,
			leaf = leaf_group,
			bark = bark_group,
			moss = moss_group,
			ground = ground_group,
			sub = sub_group,
			path = path_group,
			water = &"dwater",
			stone = plinth if not is_underground else &"dstone",
			coping = plinth if not is_underground else &"dstone",
			cobble = &"cobble" if not is_underground else &"dflag",
			plank = floor_group,
			hearth_stone = &"brick" if (masonry == &"brick" or String(bset.get("foundation_type", "")) == "stilts_shore" or bid == &"temperate_meadow") else plinth,
			accent = accent_group,
			ribbon = ribbon_group,
			roof = roof_group,
			turf = moss_group,
		},
		sky_tint = sky_col,
		light_tint = Color.html(String(weather.get("light_tint", "#fff2d8"))),
		is_underground = is_underground,
		biome_json = bjson,
		culture_json = cjson,
	}
	_cache[cache_key] = prof
	return _clone_profile(prof)


static func _resolve_wall(pal: VoxelPalette, primary: StringName, c_walls: Array, b_walls: Array, bpal_groups: Dictionary, is_underground: bool) -> Dictionary:
	if is_underground or primary in [&"dstone", &"stone", &"found", &"ashlar"]:
		return {mode = &"stone", group = _pick_existing(pal, [&"dstone" if is_underground else primary, &"dstone", &"ashlar"])}
	if primary == &"logwall" or (c_walls.has("logwall") and b_walls.has("pinebark")):
		return {mode = &"log", group = _pick_existing(pal, [&"logwall", &"plank"])}
	if primary == &"whitewash":
		return {mode = &"plaster", group = _pick_existing(pal, [&"whitewash", &"plast"])}
	if primary == &"oak":
		return {mode = &"plank", group = _pick_existing(pal, [&"doak" if bpal_groups.has("oldbark") else &"plank", &"plank"])}
	if primary == &"plank":
		return {mode = &"plank", group = _pick_existing(pal, [&"plank", &"dplank"])}
	if primary == &"plast":
		return {mode = &"plaster", group = _pick_existing(pal, [&"plast", &"whitewash"])}
	return {mode = &"plaster", group = _pick_existing(pal, [primary, &"plast"])}


static func _resolve_roof(pal: VoxelPalette, raw_roof: StringName, timber: StringName, is_underground: bool) -> Dictionary:
	if is_underground or raw_roof == &"none":
		return {style = &"none", group = &"drock", ridge = &"dstone"}
	if raw_roof in [&"reed", &"reed_thatch", &"reedthatch"]:
		return {style = &"thatch", group = _pick_existing(pal, [&"reedthatch", &"straw"]), ridge = &"straw"}
	if raw_roof in [&"turf", &"moss"]:
		return {style = &"turf", group = _pick_existing(pal, [&"turf", &"deepmoss", &"moss"]), ridge = timber}
	if raw_roof in [&"shingle", &"shingle_warped", &"bark"]:
		return {style = &"shingle", group = _pick_existing(pal, [&"shingle", &"plank"]), ridge = timber}
	if raw_roof in [&"slate"]:
		return {style = &"slate", group = _pick_existing(pal, [&"slate", &"dstone"]), ridge = &"sridge"}
	if raw_roof in [&"tile", &"terracotta", &"tile_terracotta"]:
		return {style = &"tile", group = _pick_existing(pal, [&"tile", &"brick"]), ridge = &"tile"}
	return {style = &"thatch", group = _pick_existing(pal, [&"straw", &"reedthatch"]), ridge = &"ridge"}


static func _resolve_door_group(pal: VoxelPalette, ccols: Dictionary, bpal_groups: Dictionary, is_underground: bool) -> StringName:
	if is_underground:
		return &"dplank"
	if bpal_groups.has("oldbark"):
		return &"doak"
	var doors: Array = ccols.get("door", [])
	if doors.has("redpaint"):
		return _pick_existing(pal, [&"rpaint", &"dpaint", &"plank"])
	if doors.has("moss_dye"):
		return _pick_existing(pal, [&"dpaint", &"plank"])
	if bpal_groups.has("goldlitter"):
		return &"wood"
	return &"plank"


static func _resolve_ribbon_group(pal: VoxelPalette, ccols: Dictionary, is_underground: bool) -> StringName:
	if is_underground:
		return &"rug"
	var doors: Array = ccols.get("door", [])
	if doors.has("moss_dye"):
		return _pick_existing(pal, [&"dpaint", &"rug"])
	if doors.has("redpaint"):
		return _pick_existing(pal, [&"rpaint", &"rug"])
	return _pick_existing(pal, [&"rug", &"rpaint", &"canvas"])


static func _pick_biome_flora(pal: VoxelPalette, bpal_groups: Dictionary, bjson: Dictionary, want_leaf: bool) -> StringName:
	if want_leaf:
		for c: StringName in [&"deepleaf", &"beechleaf", &"willow"]:
			if bpal_groups.has(String(c)) and pal.groups.has(c):
				return c
		for fl: Variant in bjson.get("flora", []):
			if fl is Dictionary and String(fl.get("species", "")) == "pine":
				return _pick_existing(pal, [&"pine", &"oakleaf"])
		if String(bjson.get("weather", {}).get("sky_tint", "")) == "#000000":
			return &"dmoss"
		return &"oakleaf"
	else:
		for c: StringName in [&"oldbark", &"willowbark"]:
			if bpal_groups.has(String(c)) and pal.groups.has(c):
				return c
		for fl: Variant in bjson.get("flora", []):
			if fl is Dictionary and String(fl.get("species", "")) == "pine":
				return _pick_existing(pal, [&"pinebark", &"bark"])
		if String(bjson.get("weather", {}).get("sky_tint", "")) == "#000000":
			return &"dtimber"
		return &"bark"


static func _pick_existing(pal: VoxelPalette, candidates: Array) -> StringName:
	for c: StringName in candidates:
		if pal.groups.has(c):
			return c
	return &"stone"


## Builds a lean, deterministic 8-bit VoxelPalette (< 255 entries, leaving enough room that even
## merging all 6 M4 biomes into a single VoxelVolume stays strictly < 255 with zero ID clobbering!).
static func _build_palette(bid: StringName, bjson: Dictionary, shared: Dictionary) -> VoxelPalette:
	var p := VoxelPalette.new(&"empty")
	p._kit = StringName("m4_" + String(bid))

	var core := [
		[&"dirt", ["#6b4a2b", "#5c3f24"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"stone", ["#6c6860", "#5c5854"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"dstone", ["#4c4844", "#3e3a36"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"wood", ["#5a3c22", "#4a3018", "#6a4628"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"plank", ["#7a5534", "#6c4a2c", "#86603c"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"oak", ["#5e4630", "#4c3826", "#3c2c1e"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"doak", ["#3e2c1e", "#30221a", "#241a12"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"goak", ["#7c6e5e", "#685c4e", "#564c40"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"iron", ["#3a3a3c", "#505256"], 0.0, false, VoxelPalette.Surface.METAL],
		[&"glass", ["#ffd27a"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"lamp", ["#ffe08a"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"pane", ["#ffd98c", "#f2c870"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"lead", ["#2e2c2a"], 0.0, false, VoxelPalette.Surface.METAL],
		[&"dark", ["#1c140c"], 0.0, false, VoxelPalette.Surface.MATTE],
		[&"mortar", ["#5a554e"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"ashlar", ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"cobble", ["#6e6a62", "#7e7a70"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"found", ["#7c7870", "#6a665e"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"plast", ["#d8c8a8", "#cdbb98", "#e2d4b6"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"whitewash", ["#ece4d2", "#e2d8c4"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"ochre", ["#d9b46e", "#cda660"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"brick", ["#8e4a30", "#7c3f28", "#9c5638", "#6c3622"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"flint", ["#3a3a3c", "#4a4846"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"straw", ["#c4a256", "#b08e44", "#9c7c38", "#86682e"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"ridge", ["#8a7034", "#76602c"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"ligger", ["#cdb68a"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"reedthatch", ["#8c7648", "#7c6840", "#9c8452", "#6a5838"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"shingle", ["#6e5034", "#5e442c", "#7c5c3c", "#4e3824"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"slate", ["#4e545c", "#434950", "#5a6068", "#383d44"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"sridge", ["#2c3036", "#3a3f45"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"tile", ["#a4523a", "#924631", "#b0603f", "#7e3c2a"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"pot", ["#a05c3a", "#83482c"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"dpaint", ["#3e5e5a", "#2e4a46"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"rpaint", ["#6e2a22", "#58201a"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"paint", ["#7a2a22", "#2a4a6a"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"canvas", ["#c8bc9c", "#b8ac8c"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"linen", ["#e2d6ba", "#c8b996"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"rope", ["#a08a5c", "#8c7850"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"rug", ["#7a2a1e", "#2e3a5a", "#a8803a", "#9c4028"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"quilt", ["#8a3a2a", "#3a5a7a", "#a8803a"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"ember", ["#ff7424", "#c2400e"], 0.0, true, VoxelPalette.Surface.MATTE],
		[&"hot", ["#f2701c", "#ffd47e"], 0.0, true, VoxelPalette.Surface.MATTE],
		[&"char", ["#1c1612", "#2a201a"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"ash", ["#6a6660", "#57534e"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"grass", ["#5c7c2c", "#66882f", "#4f6e26"], 0.0, false, VoxelPalette.Surface.GRASS],
		[&"path", ["#8a6a44", "#7d5f3c"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"litter", ["#3e3a1e", "#4e4424"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"sand", ["#c2a86c", "#b39a60"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"mud", ["#4a4030", "#564a38"], 0.0, false, VoxelPalette.Surface.MUD],
		[&"pebble", ["#7a7670", "#8e8a82"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"soil", ["#4a3420", "#3e2c1a"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"moss", ["#3c5a22", "#4a6a28", "#567a2e", "#2e481a"], 0.0, false, VoxelPalette.Surface.GRASS],
		[&"hmoss", ["#243d1a", "#325224"], VoxelPalette.HANG_SWAY, false, VoxelPalette.Surface.HANG],
		[&"fern", ["#2e5a1e", "#3a6c24"], 1.0, false, VoxelPalette.Surface.LEAF],
		[&"leaf", ["#3f6a24", "#4a7a2a"], 0.5, false, VoxelPalette.Surface.LEAF],
		[&"oakleaf", ["#2c4a1a", "#3a6022", "#48742a"], 0.5, false, VoxelPalette.Surface.LEAF],
		[&"pine", ["#16281a", "#223c26"], 0.35, false, VoxelPalette.Surface.LEAF],
		[&"reed", ["#7a8a3a", "#8a9a44"], 1.0, false, VoxelPalette.Surface.LEAF],
		[&"flower", ["#d84a4a", "#e8c040"], 1.0, false, VoxelPalette.Surface.LEAF],
		[&"bark", ["#2e2016", "#3a2a1c", "#463222"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"pinebark", ["#3a2418", "#4a2e1e", "#5a3a26"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"bush", ["#2a4418", "#34521e"], 0.4, false, VoxelPalette.Surface.LEAF],
		[&"tuft", ["#6a8e30", "#7a9c38"], 1.0, false, VoxelPalette.Surface.GRASS],
		[&"dtimber", ["#4e2f17", "#603a1e", "#734826"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"dplank", ["#4a3019", "#5a3b20", "#6a4628"], 0.0, false, VoxelPalette.Surface.WOOD],
		[&"dcobble", ["#3a3936", "#4a4842"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"dflag", ["#403d39", "#504d48"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"drock", ["#2e2c2a", "#363431"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"ddirt", ["#2c241c", "#352b21"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"dmoss", ["#24391a", "#2e4820"], 0.0, false, VoxelPalette.Surface.GRASS],
		[&"dwater", ["#1e4652", "#2a6070"], 0.0, false, VoxelPalette.Surface.GLASS],
		[&"fungus", ["#2ec4a8", "#52e6c6"], 0.0, true, VoxelPalette.Surface.SKIN],
		[&"coldlamp", ["#c8f0dc"], 0.0, true, VoxelPalette.Surface.GLASS],
		[&"stained", ["#76242e", "#28447c", "#b0862e", "#2b623c"], 0.0, false, VoxelPalette.Surface.GLASS],
		[&"gold", ["#b08a22", "#e0b840"], 0.0, false, VoxelPalette.Surface.METAL],
		[&"brass", ["#6a4c1e", "#c49c4a"], 0.0, false, VoxelPalette.Surface.METAL],
		[&"book", ["#5a2420", "#22402e", "#2e2e5a"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"potion", ["#8e2620", "#24508e"], 0.0, false, VoxelPalette.Surface.GLASS],
		[&"fish", ["#5a6a70", "#8a9aa0"], 0.0, false, VoxelPalette.Surface.SKIN],
		[&"bread", ["#7a4418", "#cc8c42"], 0.0, false, VoxelPalette.Surface.SOIL],
		[&"cheese", ["#c4902c", "#f4d674"], 0.0, false, VoxelPalette.Surface.SKIN],
		[&"meat", ["#6a2c1a", "#b86036"], 0.0, false, VoxelPalette.Surface.SKIN],
		[&"ale", ["#6a380c", "#a86418"], 0.0, false, VoxelPalette.Surface.GLASS],
		[&"fur", ["#e8dccc", "#3e3834"], 0.0, false, VoxelPalette.Surface.CLOTH],
		[&"bone", ["#b4ac96", "#eae4d0"], 0.0, false, VoxelPalette.Surface.STONE],
		[&"herb", ["#3e5622", "#7a6232"], 0.0, false, VoxelPalette.Surface.LEAF],
		[&"clay", ["#7a4224", "#b47044"], 0.0, false, VoxelPalette.Surface.STONE],
	]
	for item: Array in core:
		p.register_group(item[0], item[1], float(item[2]), bool(item[3]), int(item[4]))

	# 2. Register biome-specific palette groups straight from data/biomes/<id>.json!
	var bpal_groups: Dictionary = bjson.get("palette", {}).get("groups", {})
	for gname: String in bpal_groups:
		var gdef: Dictionary = bpal_groups[gname]
		var hexes: Array = gdef.get("hex", [])
		var cap := 4 if gname in ["deepmoss"] else (3 if gname in ["oldbark", "lakegrass", "goldlitter", "willowbark", "beechbark"] else 2)
		if hexes.size() > cap:
			hexes = hexes.slice(0, cap)
		p.register_group(StringName(gname), hexes, float(gdef.get("sway", 0.0)), bool(gdef.get("glow", false)),
				_surface_id(String(gdef.get("surface", "MATTE"))))

	# 3. Register needed _shared_palette.json groups referenced by this biome (granite, turf, logwall)
	for sname: String in ["granite", "turf", "logwall"]:
		if shared.has(sname) and not p.groups.has(StringName(sname)):
			var sdef: Dictionary = shared[sname]
			var hexes: Array = sdef.get("hex", [])
			var cap := 4 if sname in ["turf", "granite"] else 3
			if hexes.size() > cap:
				hexes = hexes.slice(0, cap)
			p.register_group(StringName(sname), hexes, float(sdef.get("sway", 0.0)), bool(sdef.get("glow", false)),
					_surface_id(String(sdef.get("surface", "MATTE"))))

	# Override water group with biome's own water tint if available!
	var wtint: String = String(bjson.get("water", {}).get("tint", ""))
	if wtint != "":
		var wc := Color.html(wtint)
		var ids: Array = p.groups.get(&"dwater", [])
		for idx in ids.size():
			var mul := 0.78 + idx * 0.16
			var c := Color(clampf(wc.r * mul, 0.0, 1.0), clampf(wc.g * mul, 0.0, 1.0), clampf(wc.b * mul, 0.0, 1.0))
			p._entries[ids[idx]][0] = c.srgb_to_linear()

	return p
