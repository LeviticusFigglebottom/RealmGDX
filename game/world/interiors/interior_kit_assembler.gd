class_name InteriorKitAssembler
extends RefCounted
## Deterministic Procedural Room-Slot Interior Furnishing Engine & Personality-Driven Clutter
## (`docs/BACKLOG.md` line 11, `data/structures/_vocab.json`, `docs/GAME_PLAN.md` §7.3).
##
## Features:
##   - Reads canonical room definitions & slot contracts from `data/structures/_vocab.json` via `DataRoot`.
##   - 8 room archetypes (`cottage_living`, `tavern_common`, `smithy_workshop`, `chapel_nave`,
##     `scholar_study`, `merchant_counting`, `barracks_dorm`, `noble_solar`) across all 6 M4 biomes,
##     3 wealth tiers (`poor`, `modest`, `wealthy`), and 4 cardinal facings (`+Z`, `+X`, `-Z`, `-X`).
##   - Personality-driven clutter from i8 trait axes (`Bold`, `Kind`, `Greedy`, `Pious`, `Honest`, `Ambitious`).
##   - Strict walkability clearance guarantee: reserves a doorway-to-center-to-focal RigActor corridor
##     (width >= 12 vox, headroom >= 32 vox) BEFORE placing any wall/corner furniture.
##   - Furnishes both standalone cutaway/full room shells (`build_room`) AND live existing
##     `M4StructureBuilder` cottage shells (`furnish_shell`) with 0 floaters, 0 wall overwrites,
##     and palette < 255.
##   - Purely derived from seed + room spec + owner traits (NO persistent save serialization).

const GROUND_PAD_DEPTH := 12
const CANON_LOT := Vector3i(84, 52, 76)
const WALL_HEIGHT := 38
const CUTAWAY_WALL_H := 6
const DOOR_WIDTH := 16
const DOOR_HEIGHT := 32
const MIN_CORRIDOR_WIDTH := 14   # strictly >= 12 vox (RigActor diameter = 9 vox)
const MIN_HEADROOM := 32         # SCALE.md H1 >= 32 vox (2.0 m)
const TRAIT_THRESHOLD := 50

const ROOM_ARCHETYPES: Array[StringName] = [
	&"cottage_living",
	&"tavern_common",
	&"smithy_workshop",
	&"chapel_nave",
	&"scholar_study",
	&"merchant_counting",
	&"barracks_dorm",
	&"noble_solar",
]

const WEALTH_TIERS: Array[StringName] = [
	&"poor",
	&"modest",
	&"wealthy",
]

const CARDINAL_FACINGS: Array[Vector3i] = [
	Vector3i(0, 0, 1),
	Vector3i(1, 0, 0),
	Vector3i(0, 0, -1),
	Vector3i(-1, 0, 0),
]

const TRAIT_AXES: Array[StringName] = [
	&"Bold",
	&"Kind",
	&"Greedy",
	&"Pious",
	&"Honest",
	&"Ambitious",
]

## Maps each of our 8 room archetypes to its canonical `data/structures/_vocab.json` room entries.
const ARCHETYPE_VOCAB_MAP := {
	&"cottage_living":    {primary = "hearth_room",   secondary = ["bedchamber"],         floor_stone = false, stained_glass = false},
	&"tavern_common":     {primary = "taproom",       secondary = ["hearth_room"],        floor_stone = false, stained_glass = false},
	&"smithy_workshop":   {primary = "forge_floor",   secondary = ["workshop_floor"],     floor_stone = true,  stained_glass = false},
	&"chapel_nave":       {primary = "nave",          secondary = ["chapel_room", "sanctuary"], floor_stone = true, stained_glass = true},
	&"scholar_study":     {primary = "library",       secondary = ["laboratory", "scriptorium"], floor_stone = false, stained_glass = false},
	&"merchant_counting": {primary = "counting_room", secondary = ["shopfront"],          floor_stone = false, stained_glass = false},
	&"barracks_dorm":     {primary = "barrack_hall",  secondary = ["dormitory"],          floor_stone = true,  stained_glass = false},
	&"noble_solar":       {primary = "solar",         secondary = ["noble_bedchamber"],   floor_stone = false, stained_glass = false},
}

static var _vocab_cache := {}


static func clear_cache() -> void:
	_vocab_cache.clear()


## Loads `data/structures/_vocab.json` via canonical Step 0 `DataRoot`.
static func load_vocab(data_dir := "") -> Dictionary:
	var ddir := data_dir if data_dir != "" else DataRoot.dir()
	if _vocab_cache.has(ddir):
		return (_vocab_cache[ddir] as Dictionary).duplicate(true)
	var vpath := ddir.path_join("structures/_vocab.json")
	var layered := DataPacks.overlaid_rel(vpath)
	if layered != "":
		# Layered read (docs/prod/packs/DESIGN.md): a theme override or a data pack touches this file.
		var merged: Variant = DataPacks.load_json(layered)
		var merged_vocab: Dictionary = merged if merged is Dictionary else {}
		_vocab_cache[ddir] = merged_vocab
		return merged_vocab.duplicate(true)
	if not FileAccess.file_exists(vpath):
		push_warning("InteriorKitAssembler: missing vocab file %s" % vpath)
		return {}
	var txt := FileAccess.get_file_as_string(vpath)
	var parsed: Variant = JSON.parse_string(txt)
	var data: Dictionary = parsed if parsed is Dictionary else {}
	_vocab_cache[ddir] = data
	return data.duplicate(true)


## Resolves canonical room metadata (`storey`, `kits`, `slots`, `owner_scope`, `station`, `light`)
## directly from `data/structures/_vocab.json` for a given room archetype.
static func archetype_vocab_spec(archetype: StringName, data_dir := "") -> Dictionary:
	var arch := canonical_archetype(archetype)
	var vocab := load_vocab(data_dir)
	var rooms: Dictionary = vocab.get("rooms", {})
	var map_entry: Dictionary = ARCHETYPE_VOCAB_MAP.get(arch, ARCHETYPE_VOCAB_MAP[&"cottage_living"])
	var primary_key: String = String(map_entry["primary"])
	var primary_def: Dictionary = rooms.get(primary_key, {})
	var sec_keys: Array = map_entry.get("secondary", [])
	var combined_kits: Array[String] = []
	for k: Variant in primary_def.get("kits", []):
		combined_kits.append(String(k))
	var combined_slots: Dictionary = (primary_def.get("slots", {}) as Dictionary).duplicate(true)
	var sec_found: Array[String] = []
	for sk: Variant in sec_keys:
		var sks := String(sk)
		if rooms.has(sks):
			sec_found.append(sks)
			var sdef: Dictionary = rooms[sks]
			for k: Variant in sdef.get("kits", []):
				var ks := String(k)
				if not combined_kits.has(ks):
					combined_kits.append(ks)
			var sslots: Dictionary = sdef.get("slots", {})
			for slk: Variant in sslots:
				var slks := String(slk)
				if not combined_slots.has(slks):
					combined_slots[slks] = sslots[slk]
	return {
		archetype = arch,
		schema = String(vocab.get("schema", "")),
		primary_room = primary_key,
		primary_exists = rooms.has(primary_key),
		secondary_rooms = sec_found,
		storey = String(primary_def.get("storey", "ground")),
		light = String(primary_def.get("light", "")),
		station = String(primary_def.get("station", "")),
		owner_scope = String(combined_slots.get("owner_scope", "household")),
		slots = combined_slots,
		kits = combined_kits,
		floor_stone = bool(map_entry.get("floor_stone", false)),
		stained_glass = bool(map_entry.get("stained_glass", false)),
	}


static func canonical_archetype(raw: Variant) -> StringName:
	var sn := StringName(str(raw).strip_edges().to_lower())
	if sn in ROOM_ARCHETYPES:
		return sn
	match sn:
		&"hearth_room", &"cottage", &"living": return &"cottage_living"
		&"taproom", &"tavern", &"inn": return &"tavern_common"
		&"forge_floor", &"smithy", &"workshop": return &"smithy_workshop"
		&"nave", &"chapel", &"chapel_room", &"sanctuary": return &"chapel_nave"
		&"library", &"laboratory", &"scriptorium", &"study": return &"scholar_study"
		&"counting_room", &"shopfront", &"merchant": return &"merchant_counting"
		&"barrack_hall", &"dormitory", &"barracks": return &"barracks_dorm"
		&"solar", &"noble_bedchamber", &"noble": return &"noble_solar"
	return &"cottage_living"


static func canonical_wealth(raw: Variant) -> StringName:
	var s := str(raw).strip_edges().to_lower()
	match s:
		"poor", "pauper", "low": return &"poor"
		"wealthy", "rich", "noble", "high": return &"wealthy"
		_: return &"modest"


static func canonical_facing(raw: Variant) -> Vector3i:
	if raw is Vector3i:
		var v: Vector3i = raw
		if absi(v.x) >= absi(v.z) and v.x != 0:
			return Vector3i(signi(v.x), 0, 0)
		if v.z != 0:
			return Vector3i(0, 0, signi(v.z))
	return Vector3i(0, 0, 1)


## Normalizes occupant personality traits (i8 values in [-128, 127]) across all 6 canonical axes.
static func normalize_traits(raw: Dictionary) -> Dictionary:
	var out := {}
	for ax: StringName in TRAIT_AXES:
		var k_cap := String(ax)
		var k_low := k_cap.to_lower()
		var val := 0
		if raw.has(ax):
			val = int(raw[ax])
		elif raw.has(k_cap):
			val = int(raw[k_cap])
		elif raw.has(StringName(k_low)):
			val = int(raw[StringName(k_low)])
		elif raw.has(k_low):
			val = int(raw[k_low])
		out[ax] = clampi(val, -128, 127)
	return out


## Pure deterministic room furnishing plan combining archetype, biome, wealth, facing, seed & i8 traits.
static func plan_room(spec: Dictionary = {}) -> Dictionary:
	var arch := canonical_archetype(spec.get("archetype", &"cottage_living"))
	var raw_biome := StringName(str(spec.get("biome", &"temperate_meadow")).strip_edges().to_lower())
	var biome := raw_biome if raw_biome in M4BiomeData.M4_BIOMES else &"temperate_meadow"
	var wealth := canonical_wealth(spec.get("wealth", &"modest"))
	var facing := canonical_facing(spec.get("facing", Vector3i(0, 0, 1)))
	var seed_val := int(spec.get("seed", 101))
	var traits := normalize_traits(spec.get("traits", {}))
	var cutaway := bool(spec.get("cutaway", false))
	var data_dir := str(spec.get("data_dir", ""))
	var vspec := archetype_vocab_spec(arch, data_dir)
	var rot_lot := Vector3i(CANON_LOT.z, CANON_LOT.y, CANON_LOT.x) if facing.x != 0 else CANON_LOT

	var active_traits: Array[StringName] = []
	for ax: StringName in TRAIT_AXES:
		if int(traits[ax]) >= TRAIT_THRESHOLD:
			active_traits.append(ax)

	return {
		version = 1,
		archetype = arch,
		biome = biome,
		wealth = wealth,
		facing = facing,
		seed = seed_val,
		traits = traits,
		active_traits = active_traits,
		cutaway = cutaway,
		data_dir = data_dir,
		canon_lot_size = CANON_LOT,
		lot_size = rot_lot,
		ground_pad_depth = GROUND_PAD_DEPTH,
		vocab = vspec,
	}


# ===================================================================== standalone room builder

## Builds a complete furnished room (architectural shell + furniture + personality clutter) into `vol`
## anchored at `origin` (lot NW corner; `origin.y` is floor air level). Rotates cleanly for all 4 facings.
static func build_room(plan: Dictionary, vol: VoxelVolume = null, origin: Vector3i = Vector3i.ZERO) -> Dictionary:
	var biome: StringName = plan.get("biome", &"temperate_meadow")
	var data_dir: String = str(plan.get("data_dir", ""))
	var prof := M4BiomeData.profile(biome, &"", data_dir)
	_apply_interior_wealth_materials(prof, plan.get("wealth", &"modest"))

	var facing := canonical_facing(plan.get("facing", Vector3i(0, 0, 1)))
	var dest_lot: Vector3i = plan.get("lot_size", Vector3i(CANON_LOT.z, CANON_LOT.y, CANON_LOT.x) if facing.x != 0 else CANON_LOT)

	var target_vol := vol
	var target_origin := origin
	if target_vol == null:
		target_origin = Vector3i(0, GROUND_PAD_DEPTH, 0)
		target_vol = VoxelVolume.new()
		target_vol.create(Vector3i(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))

	var bound := M4BiomeData.bind_palette_to_volume(target_vol, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	# Clear destination lot air above floor pad
	var vsz := target_vol.get_size()
	var cx0 := clampi(target_origin.x, 0, vsz.x - 1)
	var cy0 := clampi(target_origin.y, 0, vsz.y - 1)
	var cz0 := clampi(target_origin.z, 0, vsz.z - 1)
	var cx1 := clampi(target_origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(target_origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(target_origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		target_vol.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	if facing == Vector3i(0, 0, 1) and dest_lot == CANON_LOT:
		return _build_canonical_room(plan, prof, pal, target_vol, target_origin)

	# Stage in canonical +Z orientation, then rotate/blit into target_vol strictly inside dest_lot!
	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(CANON_LOT.x + pad * 2, CANON_LOT.y + GROUND_PAD_DEPTH + 4, CANON_LOT.z + pad * 2))
	pal.apply_to(stage_vol)
	var raw_res := _build_canonical_room(plan, prof, pal, stage_vol, s_origin)
	return _blit_and_transform(stage_vol, s_origin, CANON_LOT, target_vol, target_origin, dest_lot, facing, raw_res)


static func _build_canonical_room(plan: Dictionary, prof: Dictionary, pal: VoxelPalette,
		vol: VoxelVolume, origin: Vector3i) -> Dictionary:
	var arch: StringName = plan.archetype
	var vspec: Dictionary = plan.vocab
	var mats: Dictionary = prof.materials
	var cutaway := bool(plan.get("cutaway", false))

	# 1. Ground pad & interior floor (y = origin.y - GROUND_PAD_DEPTH .. origin.y - 1)
	var ix0 := origin.x + 6
	var ix1 := origin.x + CANON_LOT.x - 7   # 72 wide (6..77)
	var iz0 := origin.z + 6
	var iz1 := origin.z + CANON_LOT.z - 11  # 60 deep (6..65); south yard apron z = 66..75!
	var floor_y := origin.y
	var door_x := (ix0 + ix1) / 2
	var door_z := iz1 + 1

	var use_stone_floor: bool = bool(vspec.get("floor_stone", false)) or bool(prof.is_underground)
	var floor_g: StringName = _pick_group(pal, [mats.get(&"stone", &"dflag") if use_stone_floor else mats.get(&"floor", &"plank"), &"dflag" if use_stone_floor else &"plank", &"stone"])
	var found_g: StringName = _pick_group(pal, [mats.get(&"found", &"found"), &"drock", &"stone"])
	var yard_g: StringName = _pick_group(pal, [mats.get(&"path", &"path"), mats.get(&"ground", &"grass"), &"dirt"])
	var sub_g: StringName = _pick_group(pal, [mats.get(&"sub", &"dirt"), &"dirt", &"drock"])

	for lz in CANON_LOT.z:
		var wz := origin.z + lz
		for lx in CANON_LOT.x:
			var wx := origin.x + lx
			var in_shell := wx >= ix0 - 2 and wx <= ix1 + 2 and wz >= iz0 - 2 and wz <= iz1 + 2
			for ly in range(-GROUND_PAD_DEPTH, 0):
				var wy := floor_y + ly
				if ly == -1:
					if in_shell:
						if use_stone_floor:
							# Running-bond medieval stone flagstones (crisp rectangular pavers with dark mortar joints)
							var fcol := floori(float(wx) / 7.0)
							var frow := floori(float(wz + posmod(fcol, 2) * 3) / 7.0)
							var seam := posmod(wx, 7) == 0 or posmod(wz + posmod(fcol, 2) * 3, 7) == 0
							if seam and pal.groups.has(&"mortar"):
								vol.set_voxel(wx, wy, wz, pal.groups[&"mortar"][0])
							else:
								var fg: Array = pal.groups[floor_g]
								var fh := VoxelVolume.hash3(fcol * 13 + 5, 3, frow * 17 + 11)
								vol.set_voxel(wx, wy, wz, fg[mini(fg.size() - 1, int(fh * float(fg.size())))])
						else:
							# Plank courses along X with subtle board variation
							var b_id := pal.pick(floor_g, wx / 5, 0, wz / 2)
							if posmod(wz, 4) == 0 and pal.groups[floor_g].size() > 1:
								b_id = pal.groups[floor_g][1]
							vol.set_voxel(wx, wy, wz, b_id)
					else:
						# Entry path flagstone outside south doorway; biome ground/cobble elsewhere
						var on_path := wz > iz1 + 2 and absi(wx - door_x) <= 9
						var g_top: StringName = _pick_group(pal, [&"cobble", &"ashlar", yard_g]) if on_path else yard_g
						vol.set_voxel(wx, wy, wz, pal.ppick(g_top, wx, wy, wz, 5.0))
				else:
					vol.set_voxel(wx, wy, wz, pal.groups[found_g if in_shell else sub_g][0])

	# 2. Architectural walls (full height on N/W, full or cutaway-trimmed on S/E!)
	_build_shell_walls(vol, pal, prof, arch, vspec, ix0, ix1, iz0, iz1, floor_y, door_x, cutaway)

	# 3. Furnish the interior rectangle with strict walkability clearance!
	var shell_info := {
		interior_rect = Rect2i(ix0, iz0, ix1 - ix0 + 1, iz1 - iz0 + 1),
		floor_y = floor_y,
		ceiling_y = floor_y + WALL_HEIGHT,
		door_pos = Vector3i(door_x, floor_y, door_z),
		door_facing = Vector3i(0, 0, 1),
		materials = mats,
		is_underground = bool(prof.is_underground),
		cutaway = cutaway,
	}
	var f_res := _furnish_interior_canonical(vol, pal, prof, shell_info, plan, false)

	var footprint := Rect2i(origin.x, origin.z, CANON_LOT.x, CANON_LOT.z)
	var bounds := AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(CANON_LOT.x, CANON_LOT.y + GROUND_PAD_DEPTH, CANON_LOT.z))
	var walk_start := Vector3i(door_x, floor_y, origin.z + CANON_LOT.z - 4)

	var out := {
		archetype = arch,
		biome = plan.biome,
		wealth = plan.wealth,
		facing = Vector3i(0, 0, 1),
		seed = int(plan.seed),
		traits = plan.traits,
		active_traits = plan.active_traits,
		cutaway = cutaway,
		vocab = vspec,
		volume = vol,
		palette = pal,
		palette_count = (pal.get("_entries") as Array).size(),
		lot_origin = origin,
		lot_size = CANON_LOT,
		footprint = footprint,
		bounds = bounds,
		interior_rect = shell_info.interior_rect,
		floor_y = floor_y,
		door_world_pos = shell_info.door_pos,
		door_facing = Vector3i(0, 0, 1),
		walk_start_world = walk_start,
		walk_target_world = f_res.focal_stand_world,
		walk_waypoints_world = [
			walk_start,
			Vector3i(door_x, floor_y, iz1 - 5),
			f_res.center_world,
			f_res.focal_stand_world,
		],
		walkable = f_res.walkable,
		min_corridor_width = f_res.min_corridor_width,
		min_headroom = f_res.min_headroom,
		props_placed = f_res.props_placed,
		trait_props_placed = f_res.trait_props_placed,
		prop_count = (f_res.props_placed as Array).size(),
		room_slots = f_res.room_slots,
		lights = f_res.lights,
		clipped_attempts = f_res.clipped_attempts,
	}
	out["hash"] = compute_room_hash(vol, origin, CANON_LOT, out)
	return out


static func _build_shell_walls(vol: VoxelVolume, pal: VoxelPalette, prof: Dictionary, arch: StringName,
		vspec: Dictionary, ix0: int, ix1: int, iz0: int, iz1: int, floor_y: int, door_x: int, cutaway: bool) -> void:
	var mats: Dictionary = prof.materials
	var timber_g := _pick_group(pal, [mats.get(&"timber", &"oak"), &"oak", &"dtimber", &"wood"])
	var plank_g := _pick_group(pal, [mats.get(&"plank", &"plank"), &"dplank", &"wood"])
	var plinth_g := _pick_group(pal, [mats.get(&"plinth", &"ashlar"), &"dstone", &"stone"])
	var wall_g := _pick_group(pal, [mats.get(&"plaster", &"plast"), &"plast", &"dstone", &"stone"])
	var pane_g := _pick_group(pal, [&"stained" if bool(vspec.get("stained_glass", false)) else mats.get(&"pane", &"pane"), &"pane", &"lamp"])
	var lead_g := _pick_group(pal, [&"lead", &"iron", &"dark"])
	var wall_mode: StringName = prof.get("wall_mode", &"plaster")
	var wainscot := arch in [&"tavern_common", &"scholar_study", &"merchant_counting", &"noble_solar"]

	var pick_wall := func(x: int, y: int, z: int) -> int:
		if wall_mode == &"stone" or bool(prof.is_underground):
			return Masonry.rubble(pal, x, y, z, wall_g) if prof.masonry == &"rubble" else (Masonry.ashlar(pal, x, y, z, wall_g) if pal.groups.has(&"mortar") else pal.pick(wall_g, x, y, z))
		if wall_mode == &"log":
			var g: Array = pal.groups[wall_g]
			return g[g.size() - 1] if posmod(y, 4) == 0 else g[mini(g.size() - 1, int(VoxelVolume.hash3((x + z) / 8, y / 4, 19) * float(g.size())))]
		if wall_mode == &"plank":
			var g: Array = pal.groups[wall_g]
			return g[g.size() - 1] if posmod(x + z, 4) == 0 else g[mini(g.size() - 1, int(VoxelVolume.hash3((x + z) / 4, y / 6, 17) * float(g.size())))]
		return pal.ppick(wall_g, x, y, z, 8.0)

	var pick_timber := func(x: int, y: int, z: int, vert: bool) -> int:
		var g: Array = pal.groups[timber_g]
		var n := VoxelVolume.hash3(x, y / 5 if vert else y, z) if vert else VoxelVolume.hash3(x / 5, y, z / 5)
		return g[0 if n > 0.75 else (mini(2, g.size() - 1) if n < 0.14 else mini(1, g.size() - 1))]

	var pick_plinth := func(x: int, y: int, z: int) -> int:
		if prof.masonry == &"brick" and plinth_g == &"brick" and pal.groups.has(&"mortar"):
			return Masonry.brick(pal, x, y, z, plinth_g)
		if prof.masonry == &"rubble":
			return Masonry.rubble(pal, x, y, z, plinth_g)
		if pal.groups.has(&"mortar"):
			return Masonry.ashlar(pal, x, y, z, plinth_g)
		return pal.pick(plinth_g, x, y, z)

	var wx0 := ix0 - 2
	var wx1 := ix1 + 2
	var wz0 := iz0 - 2
	var wz1 := iz1 + 2
	var door_lo := door_x - DOOR_WIDTH / 2
	var door_hi := door_lo + DOOR_WIDTH - 1

	# North wall (z = wz0..wz0+1, ALWAYS full height WALL_HEIGHT!)
	for x in range(wx0, wx1 + 1):
		var u := x - wx0
		var is_post := u <= 1 or u >= (wx1 - wx0 - 1) or posmod(u, 18) <= 1
		var win := (u >= 21 and u <= 31) or (u >= 45 and u <= 55)
		for h in range(0, WALL_HEIGHT):
			var y := floor_y + h
			for d in 2:
				var z := wz0 + d
				if win and h >= 15 and h <= 27 and not is_post and not bool(prof.is_underground):
					if d == 0:
						var lead := posmod(u + h, 4) == 0 or posmod(u - h, 4) == 0 or u == 26 or u == 50
						var g_p: Array = pal.groups[pane_g]
						var pid: int = pal.groups[lead_g][0] if lead else g_p[posmod(u / 3 + h / 4, g_p.size())]
						vol.set_voxel(x, y, z, pid)
					else:
						# Recessed window frame on inside face (skip glass, keep frame sill/head!)
						if h == 15 or h == 27:
							vol.set_voxel(x, y, z, pick_timber.call(x, y, z, false))
					continue
				if h <= 4:
					vol.set_voxel(x, y, z, pick_plinth.call(x, y, z))
				elif is_post or h == 5 or h == 14 or h == 28 or h >= WALL_HEIGHT - 2:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, is_post))
				elif wainscot and d == 1 and h <= 13:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, false) if h == 13 else pal.pick(plank_g, x / 2, y, z))
				else:
					vol.set_voxel(x, y, z, pick_wall.call(x, y, z))

	# West wall (x = wx0..wx0+1, ALWAYS full height WALL_HEIGHT!)
	for z in range(wz0, wz1 + 1):
		var u := z - wz0
		var is_post := u <= 1 or u >= (wz1 - wz0 - 1) or posmod(u, 16) <= 1
		var win := (u >= 35 and u <= 45)
		for h in range(0, WALL_HEIGHT):
			var y := floor_y + h
			for d in 2:
				var x := wx0 + d
				if win and h >= 15 and h <= 27 and not is_post and not bool(prof.is_underground):
					if d == 0:
						var lead := posmod(u + h, 4) == 0 or posmod(u - h, 4) == 0 or u == 40
						var g_p: Array = pal.groups[pane_g]
						var pid: int = pal.groups[lead_g][0] if lead else g_p[posmod(u / 3 + h / 4, g_p.size())]
						vol.set_voxel(x, y, z, pid)
					elif h == 15 or h == 27:
						vol.set_voxel(x, y, z, pick_timber.call(x, y, z, false))
					continue
				if h <= 4:
					vol.set_voxel(x, y, z, pick_plinth.call(x, y, z))
				elif is_post or h == 5 or h == 14 or h == 28 or h >= WALL_HEIGHT - 2:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, is_post))
				elif wainscot and d == 1 and h <= 13:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, false) if h == 13 else pal.pick(plank_g, x, y, z / 2))
				else:
					vol.set_voxel(x, y, z, pick_wall.call(x, y, z))

	# East wall (x = wx1-1..wx1) — full height normally, trimmed to CUTAWAY_WALL_H in isometric cutaway mode!
	var east_h := CUTAWAY_WALL_H if cutaway else WALL_HEIGHT
	for z in range(wz0, wz1 + 1):
		var u := z - wz0
		var is_post := u <= 1 or u >= (wz1 - wz0 - 1) or posmod(u, 16) <= 1
		for h in range(0, east_h):
			var y := floor_y + h
			for d in 2:
				var x := wx1 - 1 + d
				if cutaway and h == east_h - 1:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, false))
				elif h <= 4:
					vol.set_voxel(x, y, z, pick_plinth.call(x, y, z))
				elif is_post or h == 5 or h == 14 or h == 28 or h >= WALL_HEIGHT - 2:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, is_post))
				elif wainscot and d == 0 and h <= 13:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, false) if h == 13 else pal.pick(plank_g, x, y, z / 2))
				else:
					vol.set_voxel(x, y, z, pick_wall.call(x, y, z))

	# South wall (z = wz1-1..wz1) — open 16x32 doorway at door_lo..door_hi!
	var south_h := CUTAWAY_WALL_H if cutaway else WALL_HEIGHT
	for x in range(wx0, wx1 + 1):
		var u := x - wx0
		var in_door := x >= door_lo and x <= door_hi
		var is_jamb := x == door_lo - 1 or x == door_hi + 1
		var is_post := u <= 1 or u >= (wx1 - wx0 - 1) or posmod(u, 18) <= 1 or is_jamb
		var col_h := (CUTAWAY_WALL_H + 2 if is_jamb else south_h) if cutaway else WALL_HEIGHT
		for h in range(0, col_h):
			if in_door and h < DOOR_HEIGHT:
				continue  # Open doorway for RigActor walkthrough!
			var y := floor_y + h
			for d in 2:
				var z := wz1 - 1 + d
				if cutaway and h == col_h - 1:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, false))
				elif in_door and (h == DOOR_HEIGHT or h == DOOR_HEIGHT + 1):
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, false))  # lintel beam
				elif h <= 4:
					vol.set_voxel(x, y, z, pick_plinth.call(x, y, z))
				elif is_post or h == 5 or h == 14 or h == 28 or h >= WALL_HEIGHT - 2:
					vol.set_voxel(x, y, z, pick_timber.call(x, y, z, is_post))
				else:
					vol.set_voxel(x, y, z, pick_wall.call(x, y, z))


# ===================================================================== live existing shell furnisher

## Furnishes directly inside an existing structure shell (e.g. a real `M4StructureBuilder` cottage shell!)
## without overwriting a single existing shell/wall voxel and while preserving a guaranteed >= 12-vox
## wide, >= 32-vox tall navigable doorway-to-center-to-focal RigActor corridor!
static func furnish_shell(vol: VoxelVolume, pal: VoxelPalette, shell_info: Dictionary, spec: Dictionary = {}) -> Dictionary:
	var plan := plan_room(spec)
	var prof := M4BiomeData.profile(plan.biome, &"", plan.data_dir)
	_apply_interior_wealth_materials(prof, plan.wealth)
	var mats: Dictionary = shell_info.get("materials", prof.materials)
	prof.materials = mats
	prof.palette = pal

	var f_res := _furnish_interior_canonical(vol, pal, prof, shell_info, plan, true)
	var rect: Rect2i = shell_info["interior_rect"]
	var floor_y := int(shell_info["floor_y"])
	var door_pos: Vector3i = shell_info["door_pos"]
	var door_fac := canonical_facing(shell_info.get("door_facing", Vector3i(0, 0, 1)))
	var walk_start := door_pos + door_fac * 6

	return {
		archetype = plan.archetype,
		biome = plan.biome,
		wealth = plan.wealth,
		facing = door_fac,
		seed = int(plan.seed),
		traits = plan.traits,
		active_traits = plan.active_traits,
		vocab = plan.vocab,
		volume = vol,
		palette = pal,
		palette_count = (pal.get("_entries") as Array).size(),
		interior_rect = rect,
		floor_y = floor_y,
		door_world_pos = door_pos,
		door_facing = door_fac,
		walk_start_world = walk_start,
		walk_target_world = f_res.focal_stand_world,
		walk_waypoints_world = [walk_start, f_res.door_in_world, f_res.center_world, f_res.focal_stand_world],
		walkable = f_res.walkable,
		min_corridor_width = f_res.min_corridor_width,
		min_headroom = f_res.min_headroom,
		props_placed = f_res.props_placed,
		trait_props_placed = f_res.trait_props_placed,
		prop_count = (f_res.props_placed as Array).size(),
		room_slots = f_res.room_slots,
		lights = f_res.lights,
		clipped_attempts = f_res.clipped_attempts,
	}


## Helper: builds a genuine empty `M4StructureBuilder._M4CottageShell` (`auto_interior = false`)
## so callers & gates can verify zero wall overwrites, 0 floaters, palette < 255 & live RigActor walkability.
static func build_m4_cottage_shell(biome: StringName = &"temperate_meadow", seed_val: int = 4201,
		bays_x: int = 5, bays_z: int = 3) -> Dictionary:
	var prof := M4BiomeData.profile(biome)
	var lot := Vector3i(bays_x * 16 + 36, 120, bays_z * 16 + 44)
	var origin := Vector3i(12, GROUND_PAD_DEPTH, 12)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 24, lot.y + GROUND_PAD_DEPTH + 8, lot.z + 24))
	var bound := M4BiomeData.bind_palette_to_volume(vol, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var plan_m4 := M4StructureBuilder.plan_for({type = &"smithy", seed = seed_val}, {biome = biome})
	var st := M4StructureBuilder._BuildState.new(vol, pal, prof, plan_m4, origin, lot)
	st.fill_ground_pad()

	var facade := {
		south = ["brace_l", "window", "door", "window", "brace_r"].slice(0, bays_x),
		north = ["brace_l", "window", "plain", "window", "brace_r"].slice(0, bays_x),
		west = ["brace_l", "window", "brace_r"].slice(0, bays_z),
		east = ["brace_l", "plain", "brace_r"].slice(0, bays_z),
	}
	if bays_x == 4:
		facade.south = ["brace_l", "door", "window", "brace_r"]
		facade.north = ["brace_l", "window", "window", "brace_r"]
	var bp := st.make_cottage_plan(bays_x, bays_z, 1.0, facade, {
		plate = 48,
		chimney = {side = &""},
		entrance = {steps = true, steps_depth = 12, lamp = true, lamp_side = 1},
		flower_boxes = true,
	})
	var cb := st.build_cottage_shell(bp, Vector3i(18, 0, 14))
	var g_y := cb.y0 + 7
	var d0: Dictionary = cb.anchors.doors[0]
	st.paint_path(18 + (bays_x / 2) * 16, 14 + bays_z * 16 + 12, 18 + (bays_x / 2 + 1) * 16, lot.z - 1)

	var shell_info := {
		interior_rect = Rect2i(cb.x0 + 1, cb.z0 + 1, cb.x1 - cb.x0 - 1, cb.z1 - cb.z0 - 1),
		floor_y = g_y,
		ceiling_y = cb.wall_top - 1,
		door_pos = Vector3i(d0.at),
		door_facing = Vector3i(d0.n),
		materials = prof.materials,
		is_underground = bool(prof.is_underground),
		cutaway = false,
	}
	return {
		volume = vol,
		palette = pal,
		profile = prof,
		cottage = cb,
		origin = origin,
		lot_size = lot,
		shell_info = shell_info,
	}


# ===================================================================== core slot & clearance engine

static func _furnish_interior_canonical(vol: VoxelVolume, pal: VoxelPalette, prof: Dictionary,
		shell_info: Dictionary, plan: Dictionary, check_existing_shell: bool) -> Dictionary:
	var rect: Rect2i = shell_info["interior_rect"]
	var ix0 := rect.position.x
	var iz0 := rect.position.y
	var iw := rect.size.x
	var id := rect.size.y
	var ix1 := ix0 + iw - 1
	var iz1 := iz0 + id - 1
	var floor_y := int(shell_info["floor_y"])
	var ceil_y := int(shell_info.get("ceiling_y", floor_y + WALL_HEIGHT))
	var max_h := maxi(16, ceil_y - floor_y - 1)
	var door_pos: Vector3i = shell_info["door_pos"]
	var rdoor_x := clampi(door_pos.x - ix0, 8, iw - 9)
	var rcx := iw / 2
	var rcz := id / 2

	var arch: StringName = plan.archetype
	var wealth: StringName = plan.wealth
	var seed_val := int(plan.seed)
	var traits: Dictionary = plan.traits
	var mats: Dictionary = prof.materials
	var cutaway := bool(shell_info.get("cutaway", false))

	# 2D occupancy masks over the interior rect (iw x id):
	#   reserved[idx] = 1 -> sacred doorway-to-center-to-focal walkway (NO solid furniture with h > 1!)
	#   occupied[idx] = 1 -> already claimed by placed solid furniture
	var n_cells := iw * id
	var reserved := PackedByteArray()
	reserved.resize(n_cells)
	reserved.fill(0)
	var occupied := PackedByteArray()
	occupied.resize(n_cells)
	occupied.fill(0)

	# 1. Mark sacred RigActor walkability corridor FIRST (width >= 14 vox, strictly >= 12!)
	var half_w := MIN_CORRIDOR_WIDTH / 2  # 7 -> total width 15 vox
	var focal_rz := clampi(16, 13, rcz)
	# Entry & door-to-center vertical band
	_mark_rect_mask(reserved, iw, id, rdoor_x - half_w - 1, rcz - 6, rdoor_x + half_w + 1, id - 1)
	# Horizontal transfer band from door_x to room center (handles off-center cottage doors!)
	_mark_rect_mask(reserved, iw, id, mini(rdoor_x, rcx) - half_w, rcz - 6, maxi(rdoor_x, rcx) + half_w, rcz + 6)
	# Center-to-focal north spine
	_mark_rect_mask(reserved, iw, id, rcx - half_w, focal_rz, rcx + half_w, rcz + 6)

	# Also reserve any pre-existing interior obstructions (e.g. swung-open cottage door leaf!)
	if check_existing_shell:
		for rz in id:
			for rx in iw:
				var wx := ix0 + rx
				var wz := iz0 + rz
				for ky in range(0, mini(28, max_h)):
					if vol.get_voxel(wx, floor_y + ky, wz) != 0:
						occupied[rz * iw + rx] = 1
						break

	# Build deterministic small seed-driven jitter (-1..+1) so different seeds vary subtly without ever colliding!
	var jx := RealmRng.draw_int_range(seed_val, 1, RealmRng.STREAM_CNT_INTERIOR, 11, 0, -1, 1)
	var jz := RealmRng.draw_int_range(seed_val, 2, RealmRng.STREAM_CNT_INTERIOR, 17, 0, -1, 1)

	# 2. Gather archetype core + wealth-scaled directives
	var directives := _archetype_directives(arch, wealth, iw, id, rcx, rcz, rdoor_x, jx, jz, cutaway)

	# 3. Place core + wealth directives with strict clearance validation
	var props_placed: Array = []
	var trait_props_placed: Array = []
	var lights: Array = []
	var room_slots := {&"work": [], &"sit": [], &"sleep": [], &"store": [], &"hearth": [], &"trait": []}
	var clipped_total := 0
	var clip_min := Vector3i(ix0, floor_y, iz0)
	var clip_max := Vector3i(ix1, ceil_y - 1, iz1)
	var op_idx := 0

	for d: Dictionary in directives:
		op_idx += 1
		var placed := _try_place_directive(vol, pal, mats, wealth, seed_val + op_idx * 97,
				ix0, iz0, iw, id, floor_y, max_h, clip_min, clip_max, reserved, occupied, d, check_existing_shell)
		if not placed.is_empty():
			props_placed.append(placed.record)
			clipped_total += int(placed.clipped)
			lights.append_array(placed.lights)
			_register_slot(room_slots, StringName(d.get("slot_kind", &"")), StringName(d.get("tag", placed.record.op)), placed.record)

	# 4. Personality-Driven Clutter (`Bold`, `Pious`, `Greedy`, `Kind`, `Ambitious`, `Honest` >= 50)
	var trait_candidates := _trait_accent_pool(iw, id, rcx, rcz, rdoor_x)
	var trait_specs := [
		[&"Bold",      &"weapon_rack_shield",   {compact = true},                   &"trait_bold_trophy"],
		[&"Pious",     &"altar_candelabra",     {compact = true},                   &"trait_pious_shrine"],
		[&"Greedy",    &"counting_strongbox",   {compact = true},                   &"trait_greedy_strongbox"],
		[&"Kind",      &"dining_table_benches", {compact = true, hospitality = true}, &"trait_kind_hospitality"],
		[&"Ambitious", &"writing_lectern",      {banner = true},                    &"trait_ambitious_map_lectern"],
		[&"Honest",    &"writing_lectern",      {scales = true},                    &"trait_honest_scales"],
	]
	for ts: Array in trait_specs:
		var ax: StringName = ts[0]
		if int(traits.get(ax, 0)) < TRAIT_THRESHOLD:
			continue
		op_idx += 1
		var t_op: StringName = ts[1]
		var t_opts: Dictionary = (ts[2] as Dictionary).duplicate(true)
		var t_tag: StringName = ts[3]
		var dir_t := {
			op = t_op,
			tag = t_tag,
			slot_kind = &"trait",
			opts = t_opts,
			candidates = trait_candidates,
		}
		var placed_t := _try_place_directive(vol, pal, mats, wealth, seed_val + op_idx * 131 + int(traits[ax]),
				ix0, iz0, iw, id, floor_y, max_h, clip_min, clip_max, reserved, occupied, dir_t, check_existing_shell)
		if not placed_t.is_empty():
			props_placed.append(placed_t.record)
			trait_props_placed.append(placed_t.record)
			clipped_total += int(placed_t.clipped)
			lights.append_array(placed_t.lights)
			_register_slot(room_slots, &"trait", t_tag, placed_t.record)

	# Ensure at least one warm ambient interior light even in poorest/dark rooms
	if lights.is_empty():
		var l_kind := &"COLD" if bool(prof.is_underground) else &"LAMP"
		lights.append({pos = Vector3(ix0 + rcx, floor_y + 22, iz0 + rcz), kind = l_kind, energy = 1.2, range = 6.0})

	# 5. Post-placement capsule walkability & headroom audit (door -> center -> focal anchor!)
	var door_in_world := Vector3i(ix0 + rdoor_x, floor_y, iz1 - 5)
	var center_world := Vector3i(ix0 + rcx, floor_y, iz0 + rcz)
	var focal_stand_world := Vector3i(ix0 + rcx, floor_y, iz0 + focal_rz + 2)
	var audit := _audit_corridor_clearance(vol, pal, ix0, iz0, iw, id, floor_y, rdoor_x, rcx, rcz, focal_rz)

	return {
		props_placed = props_placed,
		trait_props_placed = trait_props_placed,
		lights = lights,
		room_slots = room_slots,
		clipped_attempts = clipped_total,
		door_in_world = door_in_world,
		center_world = center_world,
		focal_stand_world = focal_stand_world,
		walkable = audit.walkable,
		min_corridor_width = audit.min_corridor_width,
		min_headroom = audit.min_headroom,
	}


static func _archetype_directives(arch: StringName, wealth: StringName, iw: int, id: int,
		rcx: int, rcz: int, rdoor_x: int, jx: int, jz: int, cutaway: bool) -> Array:
	var is_modest := wealth == &"modest" or wealth == &"wealthy"
	var is_wealthy := wealth == &"wealthy"

	# Reusable responsive anchor coordinates (adapt seamlessly from 63x47 cottages to 72x60 dioramas!)
	var n_ctr := [Vector3i(rcx + jx, 0, 6), Vector3i(0, 0, 1)]
	var n_ctr_deep := [Vector3i(rcx, 0, 7), Vector3i(0, 0, 1)]
	var n_ctr_slim := [Vector3i(rcx + jx, 0, 5), Vector3i(0, 0, 1)]
	var nw_c := [Vector3i(10, 0, 5), Vector3i(0, 0, 1)]
	var ne_c := [Vector3i(iw - 11, 0, 5), Vector3i(0, 0, 1)]
	var w_up_deep := [Vector3i(11, 0, clampi(rcz - 6 + jz, 17, id - 22)), Vector3i(1, 0, 0)]
	var w_up_med := [Vector3i(6, 0, clampi(rcz - 6 + jz, 16, id - 22)), Vector3i(1, 0, 0)]
	var w_up_slim := [Vector3i(5, 0, clampi(rcz - 6 + jz, 16, id - 22)), Vector3i(1, 0, 0)]
	var e_up_deep := [Vector3i(iw - 12, 0, clampi(rcz - 6, 17, id - 22)), Vector3i(-1, 0, 0)]
	var e_up_med := [Vector3i(iw - 7, 0, clampi(rcz - 6, 16, id - 22)), Vector3i(-1, 0, 0)]
	var e_up_slim := [Vector3i(iw - 6, 0, clampi(rcz - 6, 16, id - 22)), Vector3i(-1, 0, 0)]
	var w_lo := [Vector3i(10, 0, clampi(id - 14, rcz + 8, id - 9)), Vector3i(1, 0, 0)]
	var w_lo_slim := [Vector3i(6, 0, clampi(id - 13, rcz + 8, id - 8)), Vector3i(1, 0, 0)]
	var e_lo := [Vector3i(iw - 11, 0, clampi(id - 14, rcz + 8, id - 9)), Vector3i(-1, 0, 0)]
	var e_lo_slim := [Vector3i(iw - 7, 0, clampi(id - 13, rcz + 8, id - 8)), Vector3i(-1, 0, 0)]
	var sw_sc := [Vector3i(4, 0, id - 5), Vector3i(1, 0, 0)]
	var se_sc := [Vector3i(iw - 5, 0, id - 5), Vector3i(-1, 0, 0)]
	var nw_sc := [Vector3i(4, 0, 4), Vector3i(0, 0, 1)]
	var ne_sc := [Vector3i(iw - 5, 0, 4), Vector3i(0, 0, 1)]
	var sw_wall := [Vector3i(11, 0, id - 6), Vector3i(0, 0, -1)]
	var se_wall := [Vector3i(iw - 12, 0, id - 6), Vector3i(0, 0, -1)]
	var ctr_rug := [Vector3i(rcx, 0, clampi(rcz + 1, 20, id - 16)), Vector3i(0, 0, 1)]
	var sconce_opts := {wall_mounted = false}  # grounded floor torchère -> 0 floaters in BOTH cutaway & full rooms!
	var _unused := [rdoor_x, cutaway]

	var list: Array = []
	match arch:
		&"cottage_living":
			list.append(_dir(&"hearth_fireplace", &"main_hearth", &"hearth", [w_up_med, n_ctr_slim]))
			list.append(_dir(&"wall_shelving_crockery", &"pantry_hutch", &"store", [n_ctr_slim, ne_c, nw_c]))
			if is_wealthy:
				list.append(_dir(&"canopy_bed", &"master_bed", &"sleep", [e_up_deep, w_up_deep]))
			else:
				list.append(_dir(&"straw_cot", &"family_cot", &"sleep", [e_up_deep, ne_c]))
			list.append(_dir(&"dining_table_benches", &"hearth_table", &"sit", [e_lo, w_lo], {compact = not is_wealthy}))
			if is_modest:
				list.append(_dir(&"carpet_rug_runner", &"hearth_rug", &"", [ctr_rug], {half_w = 9, half_d = 6}))
				list.append(_dir(&"storage_chest", &"linen_chest", &"store", [nw_c, sw_wall, ne_c]))
				list.append(_dir(&"indoor_lantern_sconce", &"entry_sconce", &"", [sw_sc, nw_sc, se_sc], sconce_opts))
			if is_wealthy:
				list.append(_dir(&"writing_lectern", &"household_ledger", &"work", [w_lo_slim, sw_wall, se_wall]))
				list.append(_dir(&"indoor_lantern_sconce", &"hearth_sconce", &"", [se_sc, ne_sc, nw_sc], sconce_opts))

		&"tavern_common":
			list.append(_dir(&"tavern_bar_kegs", &"taproom_bar", &"work", [n_ctr_deep, n_ctr]))
			list.append(_dir(&"hearth_fireplace", &"taproom_hearth", &"hearth", [w_up_med, w_up_slim]))
			list.append(_dir(&"dining_table_benches", &"patron_table_1", &"sit", [e_lo, e_up_deep], {compact = not is_wealthy}))
			list.append(_dir(&"indoor_lantern_sconce", &"bar_sconce", &"", [nw_sc, sw_sc, ne_sc], sconce_opts))
			if is_modest:
				list.append(_dir(&"carpet_rug_runner", &"taproom_rug", &"", [ctr_rug], {half_w = 9, half_d = 6}))
				list.append(_dir(&"wall_shelving_crockery", &"bottle_rack", &"store", [ne_c, e_up_slim, nw_c]))
				list.append(_dir(&"dining_table_benches", &"patron_table_2", &"sit", [w_lo, sw_wall], {compact = true}))
			if is_wealthy:
				list.append(_dir(&"storage_chest", &"cellar_chest", &"store", [e_up_slim, se_wall, nw_c]))
				list.append(_dir(&"indoor_lantern_sconce", &"entry_sconce", &"", [se_sc, sw_sc, ne_sc], sconce_opts))

		&"smithy_workshop":
			list.append(_dir(&"forge_hearth_anvil", &"main_forge", &"work", [n_ctr, n_ctr_deep]))
			list.append(_dir(&"weapon_rack_shield", &"arms_display", &"store", [w_up_slim, w_up_med]))
			list.append(_dir(&"storage_chest", &"ingot_chest", &"store", [e_up_slim, ne_c]))
			list.append(_dir(&"indoor_lantern_sconce", &"forge_sconce", &"", [nw_sc, sw_sc, ne_sc], sconce_opts))
			if is_modest:
				list.append(_dir(&"wall_shelving_crockery", &"tool_shelves", &"store", [ne_c, e_up_med, nw_c]))
				list.append(_dir(&"dining_table_benches", &"craft_bench", &"work", [w_lo, sw_wall], {compact = true}))
			if is_wealthy:
				list.append(_dir(&"counting_strongbox", &"commission_box", &"store", [e_lo_slim, se_wall], {compact = true}))
				list.append(_dir(&"carpet_rug_runner", &"entry_mat", &"", [ctr_rug], {half_w = 8, half_d = 5}))
				list.append(_dir(&"indoor_lantern_sconce", &"door_sconce", &"", [se_sc, sw_sc, ne_sc], sconce_opts))

		&"chapel_nave":
			list.append(_dir(&"altar_candelabra", &"high_altar", &"work", [n_ctr, n_ctr_slim]))
			list.append(_dir(&"carpet_rug_runner", &"nave_runner", &"", [ctr_rug], {half_w = 5, half_d = 12}))
			list.append(_dir(&"writing_lectern", &"pulpit_lectern", &"work", [w_up_slim, e_up_slim]))
			list.append(_dir(&"indoor_lantern_sconce", &"sanctuary_sconce", &"", [nw_sc, ne_sc, sw_sc], sconce_opts))
			if is_modest:
				list.append(_dir(&"dining_table_benches", &"nave_pews", &"sit", [e_lo, w_lo], {compact = true}))
				list.append(_dir(&"storage_chest", &"alms_chest", &"store", [ne_c, nw_c, se_wall]))
				list.append(_dir(&"indoor_lantern_sconce", &"nave_sconce_w", &"", [sw_sc, se_sc, ne_sc], sconce_opts))
			if is_wealthy:
				list.append(_dir(&"wall_shelving_crockery", &"reliquary_shelf", &"store", [w_lo_slim, sw_wall, e_up_slim]))
				list.append(_dir(&"indoor_lantern_sconce", &"nave_sconce_e", &"", [se_sc, ne_sc, sw_sc], sconce_opts))

		&"scholar_study":
			list.append(_dir(&"library_bookcase_desk", &"main_library", &"work", [n_ctr, n_ctr_slim]))
			list.append(_dir(&"alchemist_bench_alembic", &"alembic_bench", &"work", [w_up_med, w_up_slim]))
			list.append(_dir(&"writing_lectern", &"study_lectern", &"work", [e_up_slim, e_lo_slim]))
			list.append(_dir(&"indoor_lantern_sconce", &"study_sconce", &"", [nw_sc, sw_sc, ne_sc], sconce_opts))
			if is_modest:
				list.append(_dir(&"carpet_rug_runner", &"study_rug", &"", [ctr_rug], {half_w = 9, half_d = 6}))
				list.append(_dir(&"storage_chest", &"scroll_trunk", &"store", [e_lo_slim, se_wall, sw_wall]))
				list.append(_dir(&"wall_shelving_crockery", &"curio_shelves", &"store", [ne_c, e_up_med, nw_c]))
			if is_wealthy:
				list.append(_dir(&"hearth_fireplace", &"study_hearth", &"hearth", [w_lo_slim, w_lo], {compact = true}))
				list.append(_dir(&"indoor_lantern_sconce", &"reading_sconce", &"", [se_sc, sw_sc, ne_sc], sconce_opts))

		&"merchant_counting":
			list.append(_dir(&"counting_strongbox", &"vault_strongbox", &"work", [n_ctr_slim, n_ctr]))
			list.append(_dir(&"library_bookcase_desk", &"ledger_archive", &"work", [w_up_med, w_up_slim], {compact = true}))
			list.append(_dir(&"storage_chest", &"cargo_coffer", &"store", [e_up_slim, ne_c]))
			list.append(_dir(&"indoor_lantern_sconce", &"vault_sconce", &"", [nw_sc, sw_sc, ne_sc], sconce_opts))
			if is_modest:
				list.append(_dir(&"carpet_rug_runner", &"counting_rug", &"", [ctr_rug], {half_w = 9, half_d = 6}))
				list.append(_dir(&"writing_lectern", &"tariff_lectern", &"work", [e_lo_slim, se_wall, sw_wall]))
				list.append(_dir(&"wall_shelving_crockery", &"sample_wares", &"store", [ne_c, e_up_med, nw_c]))
			if is_wealthy:
				list.append(_dir(&"hearth_fireplace", &"parlour_hearth", &"hearth", [w_lo_slim, w_lo], {compact = true}))
				list.append(_dir(&"indoor_lantern_sconce", &"entry_sconce", &"", [se_sc, sw_sc, ne_sc], sconce_opts))

		&"barracks_dorm":
			list.append(_dir(&"weapon_rack_shield", &"garrison_rack", &"work", [n_ctr_slim, n_ctr]))
			list.append(_dir(&"straw_cot", &"bunk_west", &"sleep", [w_up_deep, w_up_med]))
			list.append(_dir(&"straw_cot", &"bunk_east", &"sleep", [e_up_deep, e_up_med]))
			list.append(_dir(&"storage_chest", &"footlocker_1", &"store", [nw_c, sw_wall, ne_c]))
			if is_modest:
				list.append(_dir(&"dining_table_benches", &"mess_table", &"sit", [e_lo, w_lo], {compact = true}))
				list.append(_dir(&"indoor_lantern_sconce", &"watch_sconce", &"", [ne_sc, nw_sc, sw_sc], sconce_opts))
				list.append(_dir(&"storage_chest", &"footlocker_2", &"store", [w_lo_slim, sw_wall, se_wall]))
			if is_wealthy:
				list.append(_dir(&"carpet_rug_runner", &"garrison_runner", &"", [ctr_rug], {half_w = 8, half_d = 6}))
				list.append(_dir(&"indoor_lantern_sconce", &"door_sconce", &"", [se_sc, sw_sc, nw_sc], sconce_opts))

		&"noble_solar":
			list.append(_dir(&"hearth_fireplace", &"solar_hearth", &"hearth", [n_ctr_slim, n_ctr]))
			list.append(_dir(&"canopy_bed", &"noble_canopy_bed", &"sleep", [w_up_deep, e_up_deep]))
			list.append(_dir(&"storage_chest", &"dowry_chest", &"store", [e_up_slim, se_wall]))
			list.append(_dir(&"carpet_rug_runner", &"solar_carpet", &"", [ctr_rug], {half_w = 10, half_d = 7}))
			if is_modest:
				list.append(_dir(&"library_bookcase_desk", &"solar_bookcase", &"work", [ne_c, e_up_med], {compact = true}))
				list.append(_dir(&"writing_lectern", &"dispatch_lectern", &"work", [e_lo_slim, se_wall]))
				list.append(_dir(&"indoor_lantern_sconce", &"solar_sconce_1", &"", [nw_sc, sw_sc, se_sc], sconce_opts))
			if is_wealthy:
				list.append(_dir(&"dining_table_benches", &"tea_table", &"sit", [w_lo, sw_wall], {compact = true}))
				list.append(_dir(&"indoor_lantern_sconce", &"solar_sconce_2", &"", [se_sc, sw_sc, ne_sc], sconce_opts))
				list.append(_dir(&"altar_candelabra", &"solar_candelabra", &"", [sw_wall, se_wall, nw_c], {compact = true}))

	return list


static func _dir(op_name: StringName, tag: StringName, slot_kind: StringName,
		candidates: Array, opts: Dictionary = {}) -> Dictionary:
	return {op = op_name, tag = tag, slot_kind = slot_kind, candidates = candidates, opts = opts}


## Perimeter candidate spots for personality-driven clutter (never touches doorway corridor!).
## Prioritizes North/West camera-facing spots (+Z, +X) first so personality trophies display clearly!
static func _trait_accent_pool(iw: int, id: int, _rcx: int, rcz: int, _rdoor_x: int) -> Array:
	return [
		[Vector3i(11, 0, 6), Vector3i(0, 0, 1)],
		[Vector3i(iw - 12, 0, 6), Vector3i(0, 0, 1)],
		[Vector3i(7, 0, clampi(rcz + 8, 22, id - 10)), Vector3i(1, 0, 0)],
		[Vector3i(7, 0, clampi(rcz - 2, 14, id - 16)), Vector3i(1, 0, 0)],
		[Vector3i(20, 0, 6), Vector3i(0, 0, 1)],
		[Vector3i(iw - 21, 0, 6), Vector3i(0, 0, 1)],
		[Vector3i(iw - 8, 0, clampi(rcz + 8, 22, id - 10)), Vector3i(-1, 0, 0)],
		[Vector3i(iw - 8, 0, clampi(rcz - 2, 14, id - 16)), Vector3i(-1, 0, 0)],
		[Vector3i(11, 0, id - 7), Vector3i(0, 0, -1)],
		[Vector3i(iw - 12, 0, id - 7), Vector3i(0, 0, -1)],
		[Vector3i(21, 0, id - 7), Vector3i(0, 0, -1)],
		[Vector3i(iw - 22, 0, id - 7), Vector3i(0, 0, -1)],
	]


static func _try_place_directive(vol: VoxelVolume, pal: VoxelPalette, mats: Dictionary, wealth: StringName,
		seed_val: int, ix0: int, iz0: int, iw: int, id: int, floor_y: int, max_h: int,
		clip_min: Vector3i, clip_max: Vector3i, reserved: PackedByteArray, occupied: PackedByteArray,
		d: Dictionary, check_existing_shell: bool) -> Dictionary:
	var op_name: StringName = d.op
	var base_opts: Dictionary = (d.get("opts", {}) as Dictionary).duplicate(true)
	var fp := FurnitureOps.footprint_of(op_name, base_opts)
	var is_floor_decor := bool(fp.walkable_floor)
	var op_h := int(fp.height)
	if op_h > max_h:
		# Try compact mode if ceiling is lower than full-height piece
		base_opts["compact"] = true
		fp = FurnitureOps.footprint_of(op_name, base_opts)
		op_h = int(fp.height)
		if op_h > max_h:
			return {}

	var candidates: Array = d.get("candidates", [])
	for cand: Array in candidates:
		var rel: Vector3i = cand[0]
		var fac: Vector3i = cand[1]
		var f := Vector3i(fac.x, 0, fac.z)
		var r := Vector3i(f.z, 0, -f.x)

		# Compute exact rotated local footprint rect in interior coordinates (0..iw-1, 0..id-1)
		var corners := [
			r * int(fp.lx_min) + f * int(fp.lz_min),
			r * int(fp.lx_max) + f * int(fp.lz_min),
			r * int(fp.lx_min) + f * int(fp.lz_max),
			r * int(fp.lx_max) + f * int(fp.lz_max),
		]
		var r_x0 := 1 << 20
		var r_x1 := -(1 << 20)
		var r_z0 := 1 << 20
		var r_z1 := -(1 << 20)
		for co: Vector3i in corners:
			r_x0 = mini(r_x0, rel.x + co.x)
			r_x1 = maxi(r_x1, rel.x + co.x)
			r_z0 = mini(r_z0, rel.z + co.z)
			r_z1 = maxi(r_z1, rel.z + co.z)

		# Stay strictly inside interior bounds (1-vox clearance inside walls so walls are NEVER overwritten!)
		if r_x0 < 1 or r_x1 > iw - 2 or r_z0 < 1 or r_z1 > id - 2:
			continue

		# Check corridor reservation & occupancy collision
		var blocked := false
		if not is_floor_decor:
			for rz in range(r_z0, r_z1 + 1):
				var row := rz * iw
				for rx in range(r_x0, r_x1 + 1):
					var idx := row + rx
					if reserved[idx] != 0 or occupied[idx] != 0:
						blocked = true
						break
				if blocked:
					break
		if blocked:
			continue

		# Existing shell safety: verify solid floor underneath AND air everywhere in 3D AABB!
		if check_existing_shell:
			for rz in range(r_z0, r_z1 + 1):
				var wz := iz0 + rz
				for rx in range(r_x0, r_x1 + 1):
					var wx := ix0 + rx
					if vol.get_voxel(wx, floor_y - 1, wz) == 0:
						blocked = true
						break
					for ky in range(0, mini(op_h, max_h)):
						if vol.get_voxel(wx, floor_y + ky, wz) != 0:
							blocked = true
							break
					if blocked:
						break
				if blocked:
					break
		if blocked:
			continue

		# Valid clear slot found -> place the op!
		var w_orig := Vector3i(ix0 + rel.x, floor_y, iz0 + rel.z)
		var call_opts := base_opts.duplicate(true)
		call_opts["facing"] = f
		call_opts["materials"] = mats
		call_opts["wealth"] = wealth
		call_opts["seed"] = seed_val
		call_opts["clip_min"] = clip_min
		call_opts["clip_max"] = clip_max
		var res := FurnitureOps.place(op_name, vol, pal, w_orig, call_opts)
		if int(res.get("voxels", 0)) <= 0:
			continue

		# Mark occupied cells (+1 vox margin for clean visual breathing room between adjacent pieces!)
		if not is_floor_decor:
			_mark_rect_mask(occupied, iw, id, r_x0 - 1, r_z0 - 1, r_x1 + 1, r_z1 + 1)

		var rec := {
			op = op_name,
			tag = StringName(d.get("tag", op_name)),
			origin = w_orig,
			facing = f,
			voxels = int(res.voxels),
			use_points = res.use_points,
		}
		return {record = rec, lights = res.lights, clipped = int(res.clipped_attempts)}

	return {}


static func _mark_rect_mask(mask: PackedByteArray, iw: int, id: int, x0: int, z0: int, x1: int, z1: int) -> void:
	var ax0 := clampi(x0, 0, iw - 1)
	var ax1 := clampi(x1, 0, iw - 1)
	var az0 := clampi(z0, 0, id - 1)
	var az1 := clampi(z1, 0, id - 1)
	for rz in range(az0, az1 + 1):
		var row := rz * iw
		for rx in range(ax0, ax1 + 1):
			mask[row + rx] = 1


static func _register_slot(room_slots: Dictionary, kind: StringName, id_sn: StringName, rec: Dictionary) -> void:
	if kind == &"" or not room_slots.has(kind):
		return
	var use_p: Vector3i = rec.use_points[0] if not (rec.use_points as Array).is_empty() else rec.origin
	(room_slots[kind] as Array).append({
		id = id_sn,
		op = rec.op,
		pos = use_p,
		facing = rec.facing,
	})


## Audits navigable doorway-to-center-to-focal clearance (capsule diameter >= 12 vox, headroom >= 32 vox).
static func _audit_corridor_clearance(vol: VoxelVolume, pal: VoxelPalette, ix0: int, iz0: int, iw: int, id: int,
		floor_y: int, rdoor_x: int, rcx: int, rcz: int, focal_rz: int) -> Dictionary:
	var solid := PackedByteArray()
	solid.resize(256)
	solid.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		solid[i] = 1 if float(entries[i][1]) <= 0.0 else 0

	var vsz := vol.get_size()
	var walk := PackedByteArray()
	walk.resize(iw * id)
	walk.fill(0)
	var head := PackedInt32Array()
	head.resize(iw * id)
	head.fill(0)

	for rz in id:
		var wz := iz0 + rz
		for rx in iw:
			var wx := ix0 + rx
			if wx < 0 or wz < 0 or wx >= vsz.x or wz >= vsz.z or floor_y <= 0:
				continue
			var fl_id := vol.get_voxel(wx, floor_y - 1, wz)
			if fl_id == 0 or solid[fl_id] == 0:
				continue
			# Allow 1-voxel flat floor rugs (y = floor_y) since RigActor MAX_STEP = 4!
			var y_start := floor_y
			var v0 := vol.get_voxel(wx, floor_y, wz)
			if v0 != 0 and solid[v0] == 1:
				var v1 := vol.get_voxel(wx, floor_y + 1, wz)
				if v1 == 0 or solid[v1] == 0:
					y_start = floor_y + 1
				else:
					continue
			var clr := 0
			for k in range(0, 44):
				var yy := y_start + k
				if yy >= vsz.y:
					clr += 1
					continue
				var vid := vol.get_voxel(wx, yy, wz)
				if vid != 0 and solid[vid] == 1:
					break
				clr += 1
			head[rz * iw + rx] = clr
			if clr >= MIN_HEADROOM:
				walk[rz * iw + rx] = 1

	# Capsule centers (radius 5 -> checks 11-wide disc so guaranteed >= 12-vox navigable corridor!)
	var cen := PackedByteArray()
	cen.resize(iw * id)
	cen.fill(0)
	for rz in range(5, id - 5):
		for rx in range(5, iw - 5):
			var ok := true
			for dz in range(-5, 6):
				for dx in range(-5, 6):
					if dx * dx + dz * dz <= 25:
						if walk[(rz + dz) * iw + (rx + dx)] == 0:
							ok = false
							break
				if not ok:
					break
			if ok:
				cen[rz * iw + rx] = 1

	# Flood from doorway interior entry (rdoor_x, id - 6)
	var start_rx := clampi(rdoor_x, 5, iw - 6)
	var start_rz := clampi(id - 6, 5, id - 6)
	var seen := PackedByteArray()
	seen.resize(iw * id)
	seen.fill(0)
	var q: Array[int] = []
	if cen[start_rz * iw + start_rx] == 1:
		var si := start_rz * iw + start_rx
		seen[si] = 1
		q.append(si)
	var h_idx := 0
	while h_idx < q.size():
		var ci := q[h_idx]
		h_idx += 1
		var cx := ci % iw
		var cz := ci / iw
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx := cx + d.x
			var nz := cz + d.y
			if nx < 0 or nz < 0 or nx >= iw or nz >= id:
				continue
			var ni := nz * iw + nx
			if seen[ni] == 0 and cen[ni] == 1:
				seen[ni] = 1
				q.append(ni)

	var center_ok := seen[clampi(rcz, 5, id - 6) * iw + clampi(rcx, 5, iw - 6)] == 1
	var focal_ok := seen[clampi(focal_rz + 2, 5, id - 6) * iw + clampi(rcx, 5, iw - 6)] == 1

	# Measure minimum corridor width along the entry spine (rz from focal_rz+2 to id-6)
	var min_w := 999
	var min_h := 999
	for rz in range(clampi(focal_rz + 2, 5, id - 6), clampi(id - 5, 6, id)):
		var ref_x := rdoor_x if rz >= rcz else rcx
		var span := 0
		var lx := ref_x
		while lx >= 0 and walk[rz * iw + lx] == 1:
			min_h = mini(min_h, head[rz * iw + lx])
			span += 1
			lx -= 1
		var rx := ref_x + 1
		while rx < iw and walk[rz * iw + rx] == 1:
			min_h = mini(min_h, head[rz * iw + rx])
			span += 1
			rx += 1
		min_w = mini(min_w, span)

	if min_w == 999:
		min_w = 0
	if min_h == 999:
		min_h = 0

	return {
		walkable = center_ok and focal_ok and min_w >= 12 and min_h >= MIN_HEADROOM,
		min_corridor_width = min_w,
		min_headroom = min_h,
	}


# ===================================================================== wealth & rotation helpers

static func _apply_interior_wealth_materials(prof: Dictionary, wealth: StringName) -> void:
	var pal: VoxelPalette = prof.palette
	var mats: Dictionary = prof.materials
	if wealth == &"wealthy":
		if not bool(prof.is_underground):
			if mats.get(&"plaster", &"") == &"plast" and pal.groups.has(&"whitewash"):
				mats[&"plaster"] = &"whitewash"
			if pal.groups.has(&"doak"):
				mats[&"timber"] = &"doak"
	elif wealth == &"poor":
		if not bool(prof.is_underground):
			if mats.get(&"plinth", &"") == &"ashlar" and pal.groups.has(&"cobble"):
				mats[&"plinth"] = &"cobble"
			if mats.get(&"plaster", &"") == &"whitewash" and pal.groups.has(&"plast"):
				mats[&"plaster"] = &"plast"


static func _pick_group(pal: VoxelPalette, cands: Array) -> StringName:
	for c: Variant in cands:
		var sn := StringName(c)
		if pal.groups.has(sn):
			return sn
	return &"stone"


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


static func _rot_world_pt(wp_in: Vector3i, s_origin: Vector3i, canon_lot: Vector3i,
		d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_in - s_origin, canon_lot, facing)


static func _rot_rect(r: Rect2i, s_origin: Vector3i, canon_lot: Vector3i,
		d_origin: Vector3i, facing: Vector3i) -> Rect2i:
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
	out.volume = dst
	out.facing = facing
	out.lot_origin = d_origin
	out.lot_size = dest_lot
	out.footprint = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out.bounds = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out.interior_rect = _rot_rect(res.interior_rect, s_origin, canon_lot, d_origin, facing)
	out.floor_y = d_origin.y
	out.door_world_pos = _rot_world_pt(res.door_world_pos, s_origin, canon_lot, d_origin, facing)
	out.door_facing = _rot_dir(res.door_facing, facing)
	out.walk_start_world = _rot_world_pt(res.walk_start_world, s_origin, canon_lot, d_origin, facing)
	out.walk_target_world = _rot_world_pt(res.walk_target_world, s_origin, canon_lot, d_origin, facing)

	var wps: Array = []
	for pt: Vector3i in res.walk_waypoints_world:
		wps.append(_rot_world_pt(pt, s_origin, canon_lot, d_origin, facing))
	out.walk_waypoints_world = wps

	var new_props: Array = []
	for pr: Dictionary in res.props_placed:
		var np := pr.duplicate(true)
		np.origin = _rot_world_pt(pr.origin, s_origin, canon_lot, d_origin, facing)
		np.facing = _rot_dir(pr.facing, facing)
		new_props.append(np)
	out.props_placed = new_props

	var new_tprops: Array = []
	for tpr: Dictionary in res.trait_props_placed:
		var ntp := tpr.duplicate(true)
		ntp.origin = _rot_world_pt(tpr.origin, s_origin, canon_lot, d_origin, facing)
		ntp.facing = _rot_dir(tpr.facing, facing)
		new_tprops.append(ntp)
	out.trait_props_placed = new_tprops

	var new_slots := {}
	for sk in res.room_slots:
		var arr: Array = []
		for sl: Dictionary in res.room_slots[sk]:
			var nsl := sl.duplicate(true)
			nsl.pos = _rot_world_pt(sl.pos, s_origin, canon_lot, d_origin, facing)
			nsl.facing = _rot_dir(sl.facing, facing)
			arr.append(nsl)
		new_slots[sk] = arr
	out.room_slots = new_slots

	var new_lights: Array = []
	for ld: Dictionary in res.lights:
		var nl := ld.duplicate(true)
		var lp_i := Vector3i(floori((ld.pos as Vector3).x), floori((ld.pos as Vector3).y), floori((ld.pos as Vector3).z))
		var rp_i := _rot_world_pt(lp_i, s_origin, canon_lot, d_origin, facing)
		nl.pos = Vector3(rp_i) + Vector3(0.5, 0.5, 0.5)
		new_lights.append(nl)
	out.lights = new_lights

	out["hash"] = compute_room_hash(dst, d_origin, dest_lot, out)
	return out


## Deterministic SHA-256 over lot voxels + canonical metadata (facing, doorway, props, slots).
static func compute_room_hash(vol: VoxelVolume, origin: Vector3i, lot: Vector3i, res: Dictionary) -> String:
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

	var prop_list: Array = []
	for pr: Dictionary in res.props_placed:
		prop_list.append([String(pr.op), String(pr.tag), pr.origin.x, pr.origin.y, pr.origin.z, pr.facing.x, pr.facing.z, int(pr.voxels)])

	var meta := {
		archetype = String(res.archetype),
		biome = String(res.biome),
		wealth = String(res.wealth),
		facing = [res.facing.x, res.facing.y, res.facing.z],
		door = [res.door_world_pos.x, res.door_world_pos.y, res.door_world_pos.z],
		props = prop_list,
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()
