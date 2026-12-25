class_name SiteDungeonBuilder
extends RefCounted
## The voxel realizer of site dungeons (docs/slice/site-dungeons/PLAN_FORMAT.md, REALIZER.md): one level of a site
## dungeon plan -> one VoxelVolume of the level's `size` and a built dict in the shape DungeonWalkability,
## DungeonOccupants and ValleyWorld read (volume, pal, origin, rooms, entrance_pos, hero_room_pos, doors,
## stair_links, anchors, water_pools, dark_anchors) plus `voxel_hash`, `link_points` {link id: stand point},
## `mission_points` {id: {kind, pos, room, ...}} and `blockers` (closed doors, gates, seals and secret walls as voxel
## boxes the gameplay lane opens; SiteDungeonWalk treats them as open).
##
## Passes: rock -> rooms by shape (blob rooms painted with an onion shell, then carved; no floor left with less than
## 32 of headroom) -> corridors along their paths (stairs rise 4 per going 6, crawls, flooded dips, bridges over
## drops, sewer channels) with a throat from every room wall to the room's clear centre -> skins (the level's
## builder culture's masonry, or raw rock) -> link structures (stairwells, spirals, shafts, ladders, sinkholes,
## lifts; in the room or in an annex cut beside it) -> the level style's architecture -> sunken features (lakes, lava,
## cisterns, pools, chasms: never across a lane) -> room features by id -> doors -> mission voxels (locks, keys,
## levers, secret walls, trap plates, rewards, set pieces, the boss dais) -> breach era overlay and seam -> the
## occupant faction's dressing (by the species families of its roster) -> lights -> life -> gore in dark anchors.
##
## Walkability is built in: every door point is joined to its room's centre by a lane no prop or pit may touch.
## Pure: no nodes, no scene tree, no global RNG (SiteRng on the plan's own seed and the level, VoxelVolume.hash3);
## safe on a WorkerThreadPool thread. Core code: no theme names; kinds, cultures and factions are read as ids from
## the plan and data/ (cultures/*.json architecture, monsters/species.json families).

const HEAD := 34                 # least clear height any carve leaves over a floor (SCALE H1 is 32)
const MIN_HEAD := 32
const RISE := 4
const GOING := 6
const PLAZA := 10                # half-size of the clear centre of every room
const NONE := Vector3i(-1, -1, -1)
const MOOD_PULL := 0.72          # how far a kind's mood (moods.json tints) draws the culture's own stone toward its own
const RUNES := [["#.#", "##.", "#..", "#..", "#.."], ["#..", "##.", "#.#", "##.", "#.."], ["#.#", "#.#", "###", "#.#", "#.#"], [".#.", "#.#", ".#.", ".#.", ".#."]]

static var _data_cache := {}
static var _data_mutex := Mutex.new()


## Builds level `level` of `plan`. `gore`: &"none" | &"low" | &"high". `origin`: added to every returned position.
static func build_level(plan: Dictionary, level: int, gore := &"low", origin := Vector3i.ZERO) -> Dictionary:
	var b := _B.new(plan, level, gore)
	b.run()
	return b.result(origin)


## A cached data/ JSON file (thread-safe).
static func data(rel: String) -> Variant:
	_data_mutex.lock()
	if not _data_cache.has(rel):
		_data_cache[rel] = DataRoot.load_json(rel)
	var v: Variant = _data_cache[rel]
	_data_mutex.unlock()
	return v


## The species family of a species id (data/monsters/species.json), "" when unknown.
static func species_family(id: String) -> String:
	var d: Variant = data("monsters/species.json")
	if not (d is Dictionary):
		return ""
	var sp: Dictionary = (d as Dictionary).get("species", d)
	var row: Variant = sp.get(id, {})
	return String((row as Dictionary).get("family", "")) if row is Dictionary else ""


## Palette ids no one stands on (lava).
static func hazard_ids(pal: VoxelPalette) -> Array:
	var out: Array = []
	if pal.groups.has(&"ember"):
		out.append_array(pal.groups[&"ember"])
	return out


## Occupant dressing by species family (core categories, no theme names): which overlay ops a family brings.
const FAMILY_DRESS := {
	"humanoid": ["camp", "junk", "torch_extra", "crates"],
	"goblinoid": ["camp", "junk", "junk", "bones"],
	"giant": ["bones", "junk", "camp"],
	"undead": ["candles", "bones", "webs", "coffins"],
	"spirit": ["candles", "webs"],
	"beast": ["bones", "nest", "droppings"],
	"dragon": ["bones", "scorch", "hoard"],
	"aberration": ["slime", "webs"],
	"construct": ["rubble", "crystals"],
	"elemental": ["scorch", "crystals"],
	"fey": ["fungus", "moss"],
}

## Kinds in whose rock crystal grows. (In the wreckers' cave of the Widow's Light, in dens and burrows, it said nothing.)
const CRYSTAL_KINDS := ["cave", "flooded_depth", "lava_depth", "ice_cavern", "fey_hollow", "geode"]

## Masonry by culture masonry.style (data/cultures/*.json architecture.masonry.style).
const MASONRY_STYLE := {
	"drystone_rubble": {wall = &"dcobble", pat = "cobble"},
	"brick": {wall = &"sbrick", pat = "brick"},
	"basalt_ashlar": {wall = &"sbasalt", pat = "ashlar"},
	"rubble_mismatch": {wall = &"dcobble", pat = "cobble"},
	"adobe_block": {wall = &"dplaster", pat = "plaster"},
	"plastered_block": {wall = &"dplaster", pat = "plaster"},
}

## The ambience stone -> palette group.
const STONE_GROUP := {"cobble": &"dcobble", "ashlar": &"sashlar", "rock_cave": &"drock", "basalt": &"sbasalt"}


class _B extends RefCounted:
	var plan: Dictionary
	var level := 0
	var gore := &"low"
	var L: Dictionary
	var style := ""
	var lkind := ""
	var layer := "builder"
	var KD: Dictionary = {}
	var R: SiteRng
	var vol := VoxelVolume.new()
	var pal: VoxelPalette
	var size := Vector3i.ONE
	var amb: Dictionary = {}
	var moist := 0.4
	var light := 0.3
	var fluid := ""
	var natural := false
	var culture := ""
	var arch := "none"
	var runes := false
	var tiles := false
	var course := 4
	var block := 8
	var bond := 4
	var wall_g := &"dcobble"
	var rock_g := &"drock"
	var floor_g := &"dflag"
	var ceil_g := &"drock"
	var trim_g := &"dcobble"
	var wall_pat := "rough"
	var floor_pat := "flag"
	var builder_wall_g := &"dcobble"
	var builder_pat := "ashlar"
	var rooms := {}                  # id -> room record (see _rm)
	var room_ids: Array = []
	var edges: Array = []
	var anchors := {torches = [], braziers = [], fungus = [], lamps = [], candles = [], hearth = [], doors = [],
		water = [], drips = [], skeletons = [], seeps = [], roosts = [], rats = [], webs = [], flies = [], bugs = [],
		cold = [], steam = [], stained = [], lava = [], sky = []}
	var doors: Array = []
	var stairs: Array = []
	var link_points := {}
	var mission_points := {}
	var blockers: Array = []
	var water_pools: Array = []
	var dark_anchors: Array = []
	var columns: Array = []          # [lo, hi] cells of every pillar: what the lens lets go whole (InteriorView.blocks)
	var corr_boxes: Array = []
	var fam: Dictionary = {}
	var ids_cache := {}
	var rock_id := 0
	var snap := PackedByteArray()
	var snap_on := false
	var set_piece_rooms := {}
	const PATCHED := [&"cstone", &"dcobble", &"sashlar", &"sbasalt", &"sbrick", &"dtimber", &"dplank", &"drock", &"dplaster", &"linen", &"bone"]

	func _init(p: Dictionary, lvl: int, g: StringName) -> void:
		plan = p
		level = lvl
		gore = g
		L = plan.levels[lvl]
		style = String(L.get("style", plan.get("style", "organic")))
		lkind = String(L.get("kind", plan.get("kind", "")))
		layer = String(L.get("layer", "builder"))
		var TH := SiteDungeonPlanner.theme_kinds()
		KD = (TH.get("kinds", {}) as Dictionary).get(lkind, {})
		R = SiteRng.new(int(plan.seed), 0xB0D0 + lvl * 7919)
		size = L.size
		amb = plan.get("ambience", {})
		moist = float(amb.get("moisture", 0.4))
		if String(L.get("style", "")) == "hollow_stone":     # a sealed shell of crystal: no moss hangs in it, nothing drips
			moist = minf(moist, 0.3)
		light = float(amb.get("light", 0.3))
		fluid = String(amb.get("fluid", ""))
		var fac: Dictionary = (TH.get("factions", {}) as Dictionary).get(String(plan.get("faction", "")), {})
		for role: String in ["guard", "lair", "boss"]:
			for s: Variant in fac.get(role, []):
				var f := SiteDungeonBuilder.species_family(String(s))
				if f != "":
					fam[f] = float(fam.get(f, 0.0)) + 1.0

	# ------------------------------------------------------------------------------------------ palette + materials

	func _palette() -> void:
		pal = VoxelPalette.new(&"dungeon")
		pal.apply_biome_tint(StringName(String(plan.get("biome", ""))))
		# the rock and earth of the biome family the place was cut into (data/dungeons/site_tints.json; colours only)
		var tints: Variant = SiteDungeonBuilder.data("dungeons/site_tints.json")
		if tints is Dictionary:
			var fam: Dictionary = ((tints as Dictionary).get("families", {}) as Dictionary).get(String(plan.get("family", "")), {})
			for g: String in fam.keys():
				pal._tint_group(StringName(g), fam[g])
		# the dungeon kit holds 244 of the 255 ids: the site realizer's own stones reuse groups no dungeon level shows
		_regroup(&"quilt", &"sashlar", ["#8a8276", "#7a7268", "#6a6258", "#948c7e"], 0.0, false, VoxelPalette.Surface.STONE)
		_regroup(&"meat", &"sbrick", ["#6e3a26", "#5c3020", "#7c4430", "#4e2a1c"], 0.0, false, VoxelPalette.Surface.STONE)
		_regroup(&"beard", &"sbasalt", ["#2a2624", "#34302c", "#3e3a35"], 0.0, false, VoxelPalette.Surface.STONE)
		_regroup(&"coat", &"sice", ["#9cc8da", "#b8dcea", "#82b2c8"], 0.0, false, VoxelPalette.Surface.GLASS)
		_regroup(&"cheese", &"scrystal", ["#5a96f0", "#9cc6ff"], 0.0, true, VoxelPalette.Surface.GLASS)
		_regroup(&"fish", &"sweb", ["#d8d4c8"], VoxelPalette.HANG_SWAY, false, VoxelPalette.Surface.HANG)
		_regroup(&"bread", &"sash", ["#5a5650", "#6a6660"], 0.0, false, VoxelPalette.Surface.SOIL)
		_regroup(&"nose", &"srune", ["#5ab8d8"], 0.0, true, VoxelPalette.Surface.STONE)
		var glows := SiteDungeonPlanner.mood_table("glows")          # window panes, and a crust with fire under it
		_regroup(&"bathwater", &"moonpane", glows.get("moonpane", []), 0.0, true, VoxelPalette.Surface.GLASS)
		_regroup(&"gobeye", &"cinder", glows.get("cinder", []), 0.0, true, VoxelPalette.Surface.STONE)
		var mood := SiteDungeonPlanner.mood(lkind)
		for g: String in (mood.get("tints", {}) as Dictionary).keys():
			_pull(StringName(g), mood.tints[g], MOOD_PULL)
		pal.apply_to(vol)

	## Draws group `g`'s shades `k` of the way toward `hexes` (colours only; a glow stays a glow).
	func _pull(g: StringName, hexes: Array, k: float) -> void:
		var gids: Array = pal.groups.get(g, [])
		var e: Array = pal.get("_entries")
		for i in mini(gids.size(), hexes.size()):
			var row: Array = e[int(gids[i])]
			var to := Color.html(String(hexes[i])).srgb_to_linear()
			e[int(gids[i])] = [(row[0] as Color).lerp(to, 1.0 if bool(row[2]) else k), row[1], row[2], row[3]]

	## Re-colours the ids of `src` (a group no site level uses) as `name` (as many ids as `hexes`).
	func _regroup(src: StringName, name: StringName, hexes: Array, sway: float, glow: bool, surface: int) -> void:
		var ids_src: Array = pal.groups.get(src, [])
		var e: Array = pal.get("_entries")
		var out: Array[int] = []
		for i in mini(ids_src.size(), hexes.size()):
			var id := int(ids_src[i])
			e[id] = [Color.html(String(hexes[i])).srgb_to_linear(), sway, glow, surface]
			out.append(id)
		pal.groups.erase(src)
		pal.groups[name] = out

	func _materials() -> void:
		var eras: Array = plan.get("era_layers", [])
		var builder: Dictionary = eras[0] if not eras.is_empty() else {}
		var breach: Dictionary = {}
		for e: Dictionary in eras:
			if String(e.get("era", "")) == "breach":
				breach = e
		var kind_natural := true
		for c: String in (KD.get("builder_cultures", {"": 1}) as Dictionary).keys():
			if c != "":
				kind_natural = false
		culture = String(breach.get("culture", "")) if layer == "breach" else String(builder.get("culture", ""))
		natural = kind_natural or style in ["organic", "burrow", "den", "terraced", "hollow_stone", "rootwork"] or (culture == "" and style != "drift")
		var stone: StringName = SiteDungeonBuilder.STONE_GROUP.get(String(amb.get("stone", "cobble")), &"dcobble")
		rock_g = &"drock"
		if fluid == "lava" or lkind.contains("lava") or stone == &"sbasalt":
			rock_g = &"sbasalt"
		rock_id = gid(rock_g, 1)
		builder_wall_g = stone if stone != &"drock" else &"sashlar"
		builder_pat = "ashlar" if builder_wall_g != &"dcobble" else "cobble"
		var bc := String(builder.get("culture", ""))
		if bc != "":
			var ms: Dictionary = _arch(bc).get("masonry", {})
			var st: Dictionary = SiteDungeonBuilder.MASONRY_STYLE.get(String(ms.get("style", "")), {})
			if not st.is_empty():
				builder_wall_g = st.wall
				builder_pat = st.pat
		var A := _arch(culture)
		var M: Dictionary = A.get("masonry", {})
		course = clampi(int(M.get("course", 4)), 3, 6)
		block = clampi(int(M.get("block", 8)), 5, 12)
		bond = clampi(int(M.get("bond", 4)), 1, block - 1)
		var motifs: Dictionary = A.get("motifs", {})
		arch = R.pick_w(motifs.get("arch", {"none": 1}))
		var orn: Dictionary = A.get("ornament_rates", {})
		runes = R.chance(float(orn.get("rune_band", 0.0)))
		tiles = R.chance(float(orn.get("tile_band", 0.0)))
		if natural:
			wall_g = rock_g if style != "burrow" else &"ddirt"
			wall_pat = "rough" if style != "burrow" else "dirt"
			floor_g = &"ddirt" if style in ["burrow", "den", "organic", "rootwork"] else rock_g
			floor_pat = "dirt" if floor_g == &"ddirt" else "rock"
			ceil_g = wall_g
			trim_g = rock_g
		else:
			var st2: Dictionary = SiteDungeonBuilder.MASONRY_STYLE.get(String(M.get("style", "")), {})
			wall_g = st2.get("wall", builder_wall_g if layer != "breach" else (stone if stone != &"drock" else &"sashlar"))
			wall_pat = st2.get("pat", "ashlar" if wall_g != &"dcobble" else "cobble")
			floor_g = &"dflag"
			floor_pat = "flag"
			ceil_g = wall_g
			trim_g = &"sashlar" if wall_g != &"sashlar" else &"cstone"
		match style:
			"drift":
				wall_g = rock_g
				wall_pat = "rough"
				floor_g = &"ddirt"
				floor_pat = "dirt"
				ceil_g = rock_g
				trim_g = &"dtimber"
			"channel_grid":
				wall_g = &"sbrick"
				wall_pat = "brick"
				course = 3
				block = 6
				bond = 3
				floor_g = &"dflag"
				ceil_g = &"sbrick"
			"great_halls":
				if not natural:
					if wall_g == &"dcobble":
						wall_g = &"sbasalt"
					wall_pat = "ashlar"
					runes = true
			"stack":
				floor_g = &"dplank"
				floor_pat = "plank"

	func _arch(c: String) -> Dictionary:
		if c == "":
			return {}
		var d: Variant = SiteDungeonBuilder.data("cultures/%s.json" % c)
		return (d as Dictionary).get("architecture", {}) if d is Dictionary else {}

	func gid(g: StringName, shade: int) -> int:
		var a: Array = pal.groups[g]
		return int(a[clampi(shade, 0, a.size() - 1)])

	func ids(g: StringName) -> PackedInt32Array:
		if not ids_cache.has(g):
			var p := PackedInt32Array()
			for v: Variant in pal.groups[g]:
				p.append(int(v))
			ids_cache[g] = p
		return ids_cache[g]

	# ------------------------------------------------------------------------------------------ primitives

	## Air over [lo, hi) (hi exclusive), never touching the volume's outer shell.
	func carve(lo: Vector3i, hi: Vector3i) -> void:
		var a := Vector3i(maxi(lo.x, 1), maxi(lo.y, 1), maxi(lo.z, 1))
		var b := Vector3i(mini(hi.x, size.x - 1), mini(hi.y, size.y - 1), mini(hi.z, size.z - 1)) - Vector3i.ONE
		if b.x < a.x or b.y < a.y or b.z < a.z:
			return
		vol.fill_box(a, b, 0)

	func fill(lo: Vector3i, hi: Vector3i, id: int) -> void:
		var a := Vector3i(maxi(lo.x, 0), maxi(lo.y, 0), maxi(lo.z, 0))
		var b := Vector3i(mini(hi.x, size.x), mini(hi.y, size.y), mini(hi.z, size.z)) - Vector3i.ONE
		if b.x < a.x or b.y < a.y or b.z < a.z:
			return
		vol.fill_box(a, b, id)

	func inb(x: int, y: int, z: int) -> bool:
		return x >= 0 and y >= 0 and z >= 0 and x < size.x and y < size.y and z < size.z

	func put(x: int, y: int, z: int, g: StringName, shade := -1) -> void:
		if not inb(x, y, z):
			return
		# stone and wood in soft patches, not a new shade a voxel (that read as static on anything carved)
		vol.set_voxel(x, y, z, gid(g, shade) if shade >= 0 else (pal.ppick(g, x, y, z, 5.0) if g in PATCHED else pal.pick(g, x, y, z)))

	func put_id(x: int, y: int, z: int, id: int) -> void:
		if inb(x, y, z):
			vol.set_voxel(x, y, z, id)

	## Air / solid reads. Inside a snap_begin()/snap_end() bracket they read a byte snapshot of the volume (a pass
	## that only repaints solid voxels or reads before it writes leaves air and solid where they were).
	func air(x: int, y: int, z: int) -> bool:
		if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
			return false
		if snap_on:
			return snap[x + size.x * (z + size.z * y)] == 0
		return vol.get_voxel(x, y, z) == 0

	func solid(x: int, y: int, z: int) -> bool:
		if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
			return false
		if snap_on:
			return snap[x + size.x * (z + size.z * y)] != 0
		return vol.get_voxel(x, y, z) != 0

	func snap_begin() -> void:
		snap = vol.get_data()
		snap_on = true

	func snap_end() -> void:
		snap_on = false
		snap = PackedByteArray()

	## A textured box of `g` (hi exclusive).
	func box(lo: Vector3i, hi: Vector3i, g: StringName, shade := -1) -> void:
		for y in range(maxi(lo.y, 0), mini(hi.y, size.y)):
			for z in range(maxi(lo.z, 0), mini(hi.z, size.z)):
				for x in range(maxi(lo.x, 0), mini(hi.x, size.x)):
					put(x, y, z, g, shade)

	func liquid(x: int, y: int, z: int) -> void:
		if not inb(x, y, z):
			return
		vol.set_voxel(x, y, z, 0)
		(anchors.water as Array).append(Vector3i(x, y, z))

	## True when every sampled voxel of the box is rock (nothing carved there yet).
	func all_rock(lo: Vector3i, hi: Vector3i) -> bool:
		if lo.x < 2 or lo.z < 2 or lo.y < 2 or hi.x > size.x - 2 or hi.z > size.z - 2 or hi.y > size.y - 2:
			return false
		for y in range(lo.y, hi.y, 3):
			for z in range(lo.z, hi.z, 2):
				for x in range(lo.x, hi.x, 2):
					if vol.get_voxel(x, y, z) == 0:
						return false
		return true

	# ------------------------------------------------------------------------------------------ the run

	var prof := {}
	var _t := 0

	func _tick(name: String) -> void:
		var t := Time.get_ticks_usec()
		prof[name] = float(prof.get(name, 0.0)) + (t - _t) / 1000.0
		_t = t

	func run() -> void:
		_t = Time.get_ticks_usec()
		vol.create(size)
		_palette()
		_tick("_palette")
		_materials()
		_lay_courses()
		_tick("_materials")
		vol.fill_box(Vector3i.ZERO, size - Vector3i.ONE, rock_id)
		_tick("fill_box")
		var fought := DungeonSpace.fought_rooms(plan, level)
		room_ids = (L.rooms as Dictionary).keys()
		room_ids.sort()
		for id: String in room_ids:
			rooms[id] = _rm(L.rooms[id])
			var f: Dictionary = fought.get(id, {})
			rooms[id]["clear"] = 0 if f.is_empty() else DungeonSpace.need_radius(int(f.n), bool(f.boss)) + 6
			if (L.rooms[id] as Dictionary).has("steps"):
				_plan_steps(rooms[id])
			if bool(plan.get("snug", false)):          # laid out before rooms were as wide as a fight (SiteKept): it keeps to its walls
				rooms[id]["clear"] = mini(int(rooms[id].clear), mini(int(rooms[id].hx), int(rooms[id].hz)) - 2)
		edges = (L.edges as Array).duplicate()
		edges.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.id) < String(b.id))
		for v: Dictionary in L.get("views", []):              # the floor a laid-out level is looked through stays bare
			var eye := Rect2i((v.lo as Vector3i).x, (v.lo as Vector3i).z, (v.hi as Vector3i).x - (v.lo as Vector3i).x, (v.hi as Vector3i).z - (v.lo as Vector3i).z)
			for rid: String in ([String(v.from)] if String(v.kind) == "well" else [String(v.from), String(v.to)]):
				if rooms.has(rid):
					(rooms[rid].props as Array).append(eye.grow(4 if String(v.kind) == "well" else 8))
		for id: String in room_ids:
			_carve_room(rooms[id])
		_tick("carve_rooms")
		for id: String in room_ids:
			_lay_room(rooms[id])                 # square rooms, whole stones at a time, before the ways are cut through them
		_tick("lay_rooms")
		if not natural and style != "stack":
			SiteDressingRooms.raise_roofs(self, 0.45)
			_tick("raise_roofs")
		for e: Dictionary in edges:
			_carve_edge(e)
		_tick("carve_edges")
		for id: String in room_ids:
			_skin_room(rooms[id])
		_tick("skin_rooms")
		for cb: Dictionary in corr_boxes:
			_skin_corridor(cb)
		for id: String in room_ids:
			if rooms[id].has("steps"):
				_lay_steps(rooms[id])
		_tick("skin_corr")
		if not natural and style != "stack":
			SiteDressingRooms.open_up(self, 0.45)
			_tick("open_up")
		_links()
		_tick("_links")
		for id: String in room_ids:
			if natural or bool(rooms[id].blobby):
				_rough_walls(rooms[id])
		_tick("rough_walls")
		for sp: Dictionary in (plan.get("mission", {}) as Dictionary).get("set_pieces", []):
			set_piece_rooms[String(sp.get("room", ""))] = int(sp.get("level", -1)) == level
		SiteDressing.first(self)
		_tick("_dress_first")
		_style_pass()
		_tick("_style_pass")
		for id: String in room_ids:
			_sunk_features(rooms[id])
		_tick("sunk")
		for id: String in room_ids:
			_features(rooms[id])
		_tick("features")
		_door_dressing()
		_tick("_door_dressing")
		_mission()
		_tick("_mission")
		SiteDressing.dress(self)
		_tick("_dress")
		_breach_overlay()
		_tick("_breach_overlay")
		_faction_overlay()
		_tick("_faction_overlay")
		for v: Dictionary in L.get("views", []):
			_view(v)
		_lights()
		_tick("_lights")
		_life()
		_tick("_life")
		_gore()
		_tick("_gore")
		for id: String in room_ids:
			if (natural or bool(rooms[id].blobby)):
				_scree(rooms[id])
		_tick("scree")
		var d := vol.get_data()
		var sol := PackedByteArray()
		sol.resize(256)
		var e: Array = pal.get("_entries")
		for i in range(1, mini(256, e.size())):
			sol[i] = 1 if float(e[i][1]) <= 0.0 else 0
		for id: String in room_ids:
			_headroom_guard(rooms[id], d, sol)
		_tick("guard")

	## No standing surface near a room's floor (rubble slopes, the dais, props) under less than 32 of headroom: a
	## low ceiling over one is cut back (only the rock between 26 and 32 above it).
	func _headroom_guard(rm: Dictionary, d: PackedByteArray, sol: PackedByteArray) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var sx := size.x
		var lay := size.x * size.z
		var ytop := size.y - 1
		var past := 24 if natural or bool(rm.blobby) else 2      # a cave's worn wall and the throat of its way in lie outside its box
		for z in range(maxi(lo.z - past, 0), mini(hi.z + past, size.z)):
			for x in range(maxi(lo.x - past, 0), mini(hi.x + past, sx)):
				var base := x + sx * z
				var below := sol[d[base + lay * (fy - 2)]] == 1
				for y in range(fy - 1, fy + 20):
					var s := sol[d[base + lay * y]] == 1
					if below and not s:
						for k in range(26, MIN_HEAD):
							if y + k < ytop and sol[d[base + lay * (y + k)]] == 1:
								var under := y + 1              # what hangs lower than a man's head (a rope's end) is no ceiling over him
								while under < y + k and sol[d[base + lay * under]] == 0:
									under += 1
								if under == y + k:
									vol.fill_column(x, z, y + k, mini(ytop, y + MIN_HEAD - 1), 0)
								break
					below = s

	func _rm(r: Dictionary) -> Dictionary:
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		var feats := {}
		for f: Dictionary in r.get("features", []):
			feats[String(f.id)] = true
		return {id = String(r.id), r = r, lo = lo, hi = hi, fy = int(r.floor_y), top = hi.y,
			c = Vector2i((lo.x + hi.x) / 2, (lo.z + hi.z) / 2), hx = (hi.x - lo.x) / 2, hz = (hi.z - lo.z) / 2,
			shape = String(r.shape), role = String(r.role), feats = feats, lanes = [], props = [], doors = [],
			tags = r.get("tags", []), purpose = String(r.get("purpose", "")), vault = 0,
			clear_h = int(r.get("clear_h", 0)), blobby = String(r.shape) == "blob" or (String(r.shape) == "chasm" and natural),
			wall_g = wall_g, wall_pat = wall_pat}

	# ------------------------------------------------------------------------------------------ room shapes

	## True when (x, z) lies inside the room's shape (analytic; blobs by the carved voxels at floor height).
	func inside(rm: Dictionary, x: int, z: int) -> bool:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		if x < lo.x or x >= hi.x or z < lo.z or z >= hi.z:
			return false
		if bool(rm.blobby):
			return air(x, int(rm.fy), z) and solid(x, int(rm.fy) - 1, z)
		var c: Vector2i = rm.c
		var dx := float(x) + 0.5 - float(c.x)
		var dz := float(z) + 0.5 - float(c.y)
		var hx := float(rm.hx)
		var hz := float(rm.hz)
		match String(rm.shape):
			"round", "tower":
				return (dx * dx) / (hx * hx) + (dz * dz) / (hz * hz) <= 1.0
			"octagon":
				return absf(dx) / hx + absf(dz) / hz <= 1.42
			"cross":
				var arm := minf(float(int(rm.clear) * 3 / 4), minf(hx, hz))
				return absf(dz) <= maxf(hz * 0.5, maxf(14.0, arm)) or absf(dx) <= maxf(hx * 0.5, maxf(14.0, arm))
		return true

	func _carve_room(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var ch := hi.y - fy
		var shape := String(rm.shape)
		if bool(rm.blobby):
			_carve_blob(rm)
		elif shape in ["round", "tower", "octagon"]:
			for x in range(lo.x, hi.x):
				var z0 := hi.z
				var z1 := lo.z - 1
				for z in range(lo.z, hi.z):
					if inside(rm, x, z):
						z0 = mini(z0, z)
						z1 = maxi(z1, z)
				if z1 >= z0:
					carve(Vector3i(x, fy, z0), Vector3i(x + 1, hi.y, z1 + 1))
		elif shape == "cross":
			var c: Vector2i = rm.c
			var arm := mini(int(rm.clear) * 3 / 4, mini(int(rm.hx), int(rm.hz)))      # the crossing holds the fight's disc
			var az := maxi(int(rm.hz) / 2, maxi(14, arm))
			var ax := maxi(int(rm.hx) / 2, maxi(14, arm))
			carve(Vector3i(lo.x, fy, c.y - az), Vector3i(hi.x, hi.y, c.y + az))
			carve(Vector3i(c.x - ax, fy, lo.z), Vector3i(c.x + ax, hi.y, hi.z))
		else:
			# rect, hall, cistern, a built chasm: a box, under a barrel vault on vaulted cultures and styles
			var vh := 0
			if not natural and (arch in ["round", "pointed", "horseshoe", "corbelled"] or style in ["channel_grid", "axial", "lattice"]) and ch >= 50:
				vh = clampi(ch - DungeonSpace.FIGHT_H - 3, 0, 14)
				if int(rm.clear_h) > 0:              # and room under the springing for a beam
					vh = clampi(ch - int(rm.clear_h) - 5, 0, 14)
			rm.vault = vh
			carve(Vector3i(lo.x, fy, lo.z), Vector3i(hi.x, hi.y - vh, hi.z))
			if vh > 0:
				var along_x := (hi.x - lo.x) >= (hi.z - lo.z)
				var n := (hi.z - lo.z) if along_x else (hi.x - lo.x)
				for a in n:
					var t := (float(a) + 0.5) / float(n) * 2.0 - 1.0
					var extra := int(round(float(vh) * sqrt(maxf(0.0, 1.0 - t * t))))
					if extra <= 0:
						continue
					if along_x:
						carve(Vector3i(lo.x, hi.y - vh, lo.z + a), Vector3i(hi.x, hi.y - vh + extra, lo.z + a + 1))
					else:
						carve(Vector3i(lo.x + a, hi.y - vh, lo.z), Vector3i(lo.x + a + 1, hi.y - vh + extra, hi.z))
		var c2: Vector2i = rm.c
		carve(Vector3i(c2.x - PLAZA, fy, c2.y - PLAZA), Vector3i(c2.x + PLAZA, fy + maxi(HEAD + 4, mini(ch, 42)), c2.y + PLAZA))

	func _carve_blob(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var ch := hi.y - fy
		var c: Vector2i = rm.c
		var hx := float(rm.hx)
		var hz := float(rm.hz)
		var seed := int(VoxelVolume.hash3(c.x, fy, c.y) * 100000.0)
		var lobes: Array = [[Vector2(0, 0), Vector2(hx * 0.98, hz * 0.98), 0.68]]
		var nl := 2 if hx * hz < 1600.0 or hx * hz > 14000.0 else 4      # (a chamber 25 m across has its shape from its isles)
		for i in nl:
			var ox := (R.f() * 2.0 - 1.0) * 0.4
			var oz := (R.f() * 2.0 - 1.0) * 0.4
			lobes.append([Vector2(ox * hx, oz * hz), Vector2(hx * (0.97 - absf(ox)), hz * (0.97 - absf(oz))), 0.5 + R.f() * 0.2])
		var shell := _shell_ids(rm)
		for lb: Array in lobes:
			var o: Vector2 = lb[0]
			var rad: Vector2 = lb[1]
			var ry := float(ch) * float(lb[2])
			vol.fill_blob(Vector3(c.x + o.x, float(hi.y) - ry, c.y + o.y), Vector3(rad.x + 3.0, ry + 3.0, rad.y + 3.0), shell, 0.3, seed, false)
		for lb: Array in lobes:
			var o: Vector2 = lb[0]
			var rad: Vector2 = lb[1]
			var ry := float(ch) * float(lb[2])
			vol.fill_blob(Vector3(c.x + o.x, float(hi.y) - ry, c.y + o.y), Vector3(rad.x, ry, rad.y), PackedInt32Array([0]), 0.3, seed, false)
		if int(rm.clear_h) > 0:
			_lord_dome(rm)
		else:
			_fight_dome(rm, ch)
		# a flat floor (everything below it inside the box is rock again) and no floor under a low overhang:
		# a column with less than 32 clear over the floor becomes wall
		fill(Vector3i(lo.x - 4, 0, lo.z - 4), Vector3i(hi.x + 4, fy, hi.z + 4), rock_id)
		var wid := gid(wall_g, 1)
		var d := vol.get_data()                   # read once as bytes: a call a voxel was a third of a great cavern's build
		var sx := size.x
		var lay := size.x * size.z
		var a0 := lay * fy
		var a1 := lay * mini(fy + MIN_HEAD + 1, size.y - 1)
		for z in range(maxi(lo.z - 3, 0), mini(hi.z + 3, size.z)):
			var row := sx * z
			for x in range(maxi(lo.x - 3, 0), mini(hi.x + 3, sx)):
				if d[a0 + row + x] == 0 and d[a1 + row + x] != 0:
					vol.fill_column(x, z, fy, fy + MIN_HEAD + 1, wid)

	## However the rock swells, the floor a cave is fought on stands open: a low dome over it, higher in the middle.
	func _fight_dome(rm: Dictionary, ch: int) -> void:
		var cr := int(rm.clear)
		if cr <= 0:
			return
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		var rise := maxi(0, ch - DungeonSpace.FIGHT_H - 6)
		for dz in range(-cr - 5, cr + 6, 2):
			for dx in range(-cr - 5, cr + 6, 2):
				# the rim wanders a few voxels outward, never in
				var d := sqrt(float(dx * dx + dz * dz))
				if d > float(cr) + 5.0 * VoxelVolume.value_noise((c.x + dx) / 9.0, (c.y + dz) / 9.0, 23):
					continue
				var up := DungeonSpace.FIGHT_H + 1 + int(float(rise) * maxf(0.0, 1.0 - d * d / float(cr * cr)) * 0.8 + 4.0 * VoxelVolume.value_noise((c.x + dx) / 6.0, (c.y + dz) / 6.0, 29))
				carve(Vector3i(c.x + dx, fy, c.y + dz), Vector3i(c.x + dx + 2, fy + up, c.y + dz + 2))

	## The cavern a lord has made his: clear_h clear at the rim of his fight and beyond it, the room's own height over
	## its middle, and swells between, wide ones and small. From floor to roof every column of the room is open in one piece, so no
	## crumb of rock is left hanging in the air.
	## As far before him as a lord's blow comes, in voxels: from the edge of his ring it still wants its height there.
	const LORD_REACH := 30

	func _lord_dome(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		var low := int(rm.clear_h)
		var rise := maxf(0.0, float(hi.y - fy - low - 10))
		var cr := float(int(rm.clear))
		var d := vol.get_data()
		var sx := size.x
		var lay := size.x * size.z
		var y1 := mini(hi.y + 2, size.y - 3)
		for z in range(maxi(lo.z - 3, 2), mini(hi.z + 3, size.z - 2)):
			for x in range(maxi(lo.x - 3, 2), mini(hi.x + 3, sx - 2)):
				var i := x + sx * z
				var up := 0
				var far := Vector2(float(x - c.x), float(z - c.y)).length()
				if far <= cr + 5.0 * VoxelVolume.value_noise(x / 9.0, z / 9.0, 23):
					var bow := maxf(0.0, 1.0 - far * far / (cr * cr))
					var swell := 9.0 * VoxelVolume.value_noise(x / 21.0, z / 21.0, 31) + 3.0 * VoxelVolume.value_noise(x / 6.0, z / 6.0, 29)
					up = fy + low + 1 + int(rise * pow(bow, 1.4) + swell * (0.4 + 0.6 * bow))      # (it runs out flat at its rim: no lid)
				elif d[lay * (fy + 1) + i] != 0:
					# rock at the floor: the wall stays as it swells, but in one piece below and the roof in one above,
					# with nothing loose between the two
					var t := y1
					while t > fy and d[lay * t + i] != 0:
						t -= 1
					if t <= fy:
						continue
					var w := fy + 1
					while w < t and d[lay * w + i] != 0:
						w += 1
					vol.set_voxel(x, fy, z, rock_id)
					# higher than a way is cut: rock to the roof, or the way leaves its top in the air; and no low roof over a
					# foot of rock where his blow comes
					if w - fy > 30 or (far <= cr + LORD_REACH and t + 1 - fy < low):
						vol.fill_column(x, z, w, t + 1, rock_id)
					else:
						vol.fill_column(x, z, w, t + 1, 0)
					continue
				var y := y1
				while y > fy and d[lay * y + i] != 0:
					y -= 1
				var over := y + 1                     # the roof as the rock swells over the room
				if up == 0:                           # beyond the fight: no higher than its rim
					var roll := 9.0 * VoxelVolume.value_noise(x / 21.0, z / 21.0, 31) + 3.0 * VoxelVolume.value_noise(x / 6.0, z / 6.0, 29)
					up = fy + low + 1 + int(roll * 0.4)
					if far > cr + LORD_REACH:
						up = mini(over, up)
				up = mini(up, y1)
				vol.fill_column(x, z, fy, up, 0)
				if over > up:
					vol.fill_column(x, z, up, over, rock_id)

	## What hangs in a room ends above this over its floor: the lens at rest, or a lord's raised blow.
	func _hung(rm: Dictionary) -> int:
		return maxi(DungeonSpace.FIGHT_H, int(rm.clear_h))

	## On the floor a room is fought on (rm.clear about its middle).
	func _on_fight(rm: Dictionary, x: int, z: int) -> bool:
		var cr := int(rm.clear) + (LORD_REACH if int(rm.clear_h) > 0 else 0)
		var c: Vector2i = rm.c
		return int(rm.clear) > 0 and (x - c.x) * (x - c.x) + (z - c.y) * (z - c.y) < cr * cr

	## The onion-shell stones of a blob room: the wall rock with flowstone, a second rock and the room's own tint
	## mixed in (fill_blob picks by noise along the list, so the mix reads as patches and bands).
	func _shell_ids(rm: Dictionary) -> PackedInt32Array:
		var out := PackedInt32Array()
		var base := ids(wall_g)
		var h := VoxelVolume.hash3(int(rm.c.x), int(rm.fy), int(rm.c.y))
		out.append(base[0])
		out.append(base[mini(1, base.size() - 1)])
		if wall_g == &"ddirt":
			out.append(gid(&"drock", 2))
			out.append(base[mini(2, base.size() - 1)])
			out.append(gid(&"ddirt", 3))
		elif rock_g == &"sbasalt":
			out.append(gid(&"sbasalt", 2))
			out.append(gid(&"drock", 3))
			out.append(gid(&"sash", 0))
		else:
			out.append(gid(&"dcobble", 2 if h < 0.5 else 3))
			out.append(base[mini(2, base.size() - 1)])
			out.append(gid(&"dplaster", 0) if moist > 0.3 else gid(&"drock", 3))
			out.append(base[base.size() - 1])
			if h > 0.6:
				out.append(gid(&"dcobble", 4))
		return out

	## How deep a cave's wall is broken back at most, in voxels; the bare rock left about a way, a stair or a shaft in it; and
	## the rock left between it and whatever else is hollow.
	const ROUGH := 15
	const ROUGH_KEEP := 7
	const ROUGH_ROCK := 6
	const ROUGH_FAR := 72
	const KEPT := 250                                  # so far behind the face that nothing is taken
	const STOOD := 248                                 # the face itself
	const CHIP := 4
	const STONE := 7                                   # a stone of the wall is so wide,
	const STONES := 8                                  # and so far behind the face one may still go
	const REACH := 30                                  # a ledge up to here can be climbed to

	## A cave's wall is no drum. Over a foot of uneven height it goes back into the rock, here a hand's breadth and there a
	## man's length, in slanting beds with ledges and overhangs, bays and buttresses. Rock is only taken away, and only
	## outside the floor of the room, so no way narrows and no roof comes lower; beside a gate the wall stays whole
	## as high as the gate (nobody climbs round it), close behind what stands in the room altogether, and at each height rock
	## stays where a way or anything else hollow is near behind it.
	## How far the wall goes back is drawn once for each place along it and each height, and holds straight outward from
	## there: so what is left always hangs together with the rock behind it.
	func _rough_walls(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var x0 := maxi(lo.x - ROUGH_FAR - 1, 5)
		var z0 := maxi(lo.z - ROUGH_FAR - 1, 5)
		var w := mini(hi.x + ROUGH_FAR + 1, size.x - 5) - x0
		var n := mini(hi.z + ROUGH_FAR + 1, size.z - 5) - z0
		var soft := wall_g == &"ddirt"
		var d := vol.get_data()
		var sx := size.x
		var lay := size.x * size.z
		var seed := int(VoxelVolume.hash3(int(rm.c.x), fy, int(rm.c.y)) * 9000.0)
		var keep: Array[Rect2i] = []                    # the ways, stairs and shafts
		var keep_at := PackedInt64Array()                # by way: the bands of height (8 each, a bit to a band) it takes
		var keep_top := PackedInt32Array()
		for b: Dictionary in corr_boxes:
			var bl: Vector3i = b.lo
			var bh: Vector3i = b.hi
			if bh.y > fy - 4 and bl.y < hi.y + 4:
				keep.append(Rect2i(bl.x, bl.z, bh.x - bl.x, bh.z - bl.z))
				var held := 0
				for band in range(maxi(bl.y - fy - ROUGH_ROCK, 0) >> 3, (clampi(bh.y - fy + ROUGH_ROCK, 0, 480) >> 3) + 1):
					held |= 1 << band
				keep_at.append(held)
				keep_top.append(bh.y - fy)
		var ways := keep.size()
		var far := PackedByteArray()             # 0 the open floor, 1.. steps into the rock, 255 beyond
		far.resize(w * n)
		far.fill(255)
		for z in range(maxi(lo.z - 3, z0), mini(hi.z + 3, z0 + n)):
			for x in range(maxi(lo.x - 3, x0), mini(hi.x + 3, x0 + w)):
				if d[lay * fy + x + sx * z] == 0:
					far[x - x0 + w * (z - z0)] = 0
		# where the wall must stay whole: the mouths of the ways (one that only runs by behind the rock has none), and close
		# behind what stands in the room
		var mouths: Array[Rect2i] = []
		var mouth_top := PackedInt32Array()
		for k in ways:
			var q := keep[k].grow(1)
			var m := Rect2i()
			for z in range(maxi(q.position.y, z0), mini(q.end.y, z0 + n)):
				for x in range(maxi(q.position.x, x0), mini(q.end.x, x0 + w)):
					if far[x - x0 + w * (z - z0)] == 0:
						m = Rect2i(x, z, 1, 1) if m.size == Vector2i.ZERO else m.expand(Vector2i(x, z)).expand(Vector2i(x + 1, z + 1))
			if m.size != Vector2i.ZERO:
				mouths.append(m)
				mouth_top.append(keep_top[k])
		var src := PackedInt32Array()            # the place at the wall's foot each goes outward from
		src.resize(w * n)
		var at := PackedInt32Array()
		for z in range(1, n - 1):
			for x in range(1, w - 1):
				var i := x + w * z
				if far[i] == 0 and (far[i - 1] == 255 or far[i + 1] == 255 or far[i - w] == 255 or far[i + w] == 255):
					src[i] = at.size()
					at.append(i)
		if at.is_empty():
			return
		# how far the wall goes back at each place and height
		var tall := hi.y - fy + 8
		var ns := at.size()
		var back := PackedByteArray()
		back.resize(ns * tall)
		var tops := PackedInt32Array()
		tops.resize(ns)
		var stand := PackedByteArray()                   # the wall stays whole here
		stand.resize(ns)
		for k in ns:
			var x := x0 + at[k] % w
			var z := z0 + at[k] / w
			var c := x + sx * z
			var y := fy + 1
			while y < size.y - 2 and d[lay * y + c] == 0:
				y += 1
			tops[k] = y - fy
			var away := 99
			var back_of := 99
			var gate := 0
			for m in mouths.size():
				var g0 := _gap(mouths[m], x, z)
				away = mini(away, g0)
				if g0 <= ROUGH_KEEP:
					gate = maxi(gate, mouth_top[m] + 6)
			for q: Rect2i in rm.props:
				back_of = mini(back_of, _gap(q, x, z))
			var beside := clampf(float(away - ROUGH_KEEP) / 9.0, 0.0, 1.0)
			var behind := clampf(float(back_of) / 3.0, 0.0, 1.0)
			if behind <= 0.0:
				stand[k] = 1
				continue
			var bay := smoothstep(0.2, 0.8, VoxelVolume.value_noise(x / 27.0, z / 27.0, seed))        # bays and buttresses
			var foot := 2.0 + 11.0 * VoxelVolume.value_noise(x / 7.0, z / 7.0, seed + 9)
			var top := float(tops[k])
			for h in range(2, mini(tops[k], tall)):
				if float(h) < foot:
					continue
				var lean := VoxelVolume.value_noise((x + h * 0.55) / 12.0, (z - h * 0.5) / 12.0, seed + 13)
				var knob := VoxelVolume.value_noise((x - h * 0.8) / 5.0, (z + h * 0.7) / 5.0, seed + 17)
				var bed := VoxelVolume.value_noise((h + (x + z) * 0.12) / 6.0, (x - z) / 46.0, seed + 21)
				var g := (0.35 + 0.9 * bay) * (9.0 * lean + (9.0 if not soft else 4.0) * smoothstep(0.35, 0.65, bed)) - 4.0 + 5.0 * knob
				var near := minf(behind, maxf(beside, clampf(float(h - gate) / 9.0, 0.0, 1.0) if gate > 0 else 0.0))
				g *= near * clampf((top - float(h)) / 7.0, 0.0, 1.0) * clampf((float(h) - foot + 2.0) / 5.0, 0.3, 1.0)
				back[k * tall + h] = clampi(int(g), 0, ROUGH)
			# As high as one can climb, it only ever steps back upward: no ledge in reach has a roof too low to stand under.
			var least := ROUGH
			for h in range(mini(mini(tops[k], tall) - 1, REACH + HEAD + 2), 1, -1):
				least = mini(least, int(back[k * tall + h]))
				if h <= REACH:
					back[k * tall + h] = least
		# Outward from the foot, ring by ring. Over a low foot of rock, or higher up under its dome, the room may stand open
		# further back (_lord_dome): that is still its own air, and the wall there is broken from where it stands.
		var airs := PackedInt64Array()                     # by place: the bands of height with air in them; -1 not looked at yet
		airs.resize(w * n)
		airs.fill(-1)
		var high := mini(tall + 8, size.y - 2 - fy)
		var own := PackedInt64Array()                      # by place: those of them that are this room's
		own.resize(w * n)
		var way_of := PackedByteArray()
		way_of.resize(w * n)
		for q in keep:
			for z in range(maxi(q.position.y - 1, z0), mini(q.end.y + 1, z0 + n)):
				for x in range(maxi(q.position.x - 1, x0), mini(q.end.x + 1, x0 + w)):
					way_of[x - x0 + w * (z - z0)] = 1
		var flood := at.duplicate()
		for i in at:
			airs[i] = _air_bands(d, lay * fy + x0 + i % w + sx * (z0 + i / w), lay, high)
			own[i] = _joined(1, airs[i])
		var fi := 0
		while fi < flood.size():
			var i := flood[fi]
			fi += 1
			for k in 4:
				var nx: int = i % w + ROUGH_DX[k]
				var nz: int = i / w + ROUGH_DZ[k]
				var j := nx + w * nz
				if nx < 1 or nz < 1 or nx >= w - 1 or nz >= n - 1 or far[j] == 0 or way_of[j] == 1:
					continue
				if airs[j] < 0:
					airs[j] = _air_bands(d, lay * fy + x0 + nx + sx * (z0 + nz), lay, high)
				var more := _joined(own[j] | (own[i] & airs[j]), airs[j])
				if more != own[j]:
					own[j] = more
					flood.append(j)
		var most := PackedInt32Array()                   # by foot: the last ring that is still open over it
		most.resize(ns)
		var crown := tops.duplicate()                    # by foot: how high the room stands open anywhere over it
		var from := PackedInt32Array()                   # the place one ring further in
		from.resize(w * n)
		var rings: Array[PackedInt32Array] = []
		while rings.size() < ROUGH_FAR and not at.is_empty():
			var deep := rings.size() + 1
			var next := PackedInt32Array()
			for i in at:
				var k0 := src[i]
				if deep > most[k0] + STONES + 2 * STONE + 1 or (stand[k0] == 1 and far[i] > 0 and own[i] == 0):
					continue
				var x := i % w
				var z := i / w
				for k in (8 if deep % 2 == 0 else 4):       # round corners and not square ones
					var nx: int = x + ROUGH_DX[k]
					var nz: int = z + ROUGH_DZ[k]
					var j := nx + w * nz
					if nx < 0 or nz < 0 or nx >= w or nz >= n or far[j] != 255:
						continue
					far[j] = deep
					src[j] = k0
					from[j] = i
					next.append(j)
					if own[j] != 0:
						most[k0] = deep
						var up := high
						while up > 8 and (own[j] >> ((up - 1) >> 3)) & 1 == 0:
							up -= 8
						crown[k0] = maxi(crown[k0], up)
			rings.append(next)
			at = next
		var mix := _shell_ids(rm) if StringName(rm.wall_g) == wall_g else ids(StringName(rm.wall_g))
		var nm := float(mix.size())
		var whole := PackedByteArray()                   # no rock is taken here, nor behind it
		whole.resize(w * n)
		var bare := PackedByteArray()
		bare.resize(tall)
		var loose := {}                                    # by stone: does it go
		var row_part := PackedInt32Array()                 # no joint over another
		for k in 64:
			row_part.append(int(VoxelVolume.hash3(k, 3, seed) * 23.0))
		var in_rock := {}                                  # by place, for the last ring: how far behind the wall's face, at each height
		for ring in rings:
			var now := {}
			for i in ring:
				if whole[from[i]] == 1 or stand[src[i]] == 1:
					whole[i] = 1
					continue
				var x := x0 + i % w
				var z := z0 + i / w
				var clear := true
				for q: Rect2i in rm.props:                       # rock stays about what stands in the room, steps of rock too,
					if _gap(q, x, z) < 2:
						clear = false
						break
				var held := 0                                    # and at its own height about every way
				for q in ways:
					if _gap(keep[q], x, z) < ROUGH_ROCK:
						held |= keep_at[q]
				if clear:                                        # and between this room and whatever else is hollow (one lone touch is a crack)
					var one := 0
					for k in 8:
						var bx: int = x + ROUGH_DX[k] * ROUGH_ROCK
						var bz: int = z + ROUGH_DZ[k] * ROUGH_ROCK
						if bx < x0 or bz < z0 or bx >= x0 + w or bz >= z0 + n:
							clear = false
							break
						var mi := bx - x0 + w * (bz - z0)
						if far[mi] == 0 or way_of[mi] == 1:
							continue
						if airs[mi] < 0:
							airs[mi] = _air_bands(d, lay * fy + bx + sx * bz, lay, high)
						var seen := airs[mi] & ~own[mi]
						seen |= (seen << 1) | (seen >> 1)
						held |= seen & one
						one |= seen
				if not clear:
					whole[i] = 1
					continue
				var row := src[i] * tall
				var top := mini(crown[src[i]], tall)
				var was := bare
				if in_rock.has(from[i]):
					was = in_rock[from[i]]
				elif top > tops[src[i]]:                        # a low lip over the foot: above it is rock and not the room
					was = bare.duplicate()
					var under := x0 + from[i] % w + sx * (z0 + from[i] / w)
					for h in range(2, top):
						if d[lay * (fy + h) + under] != 0:
							was[h] = KEPT
				var here := was.duplicate()
				var low := 0                                        # beside a gate, as high as the gate
				for m in mouths.size():
					if _gap(mouths[m], x, z) <= ROUGH_KEEP:
						low = maxi(low, mouth_top[m] + 6)
				var in_bed := -1
				var jx := 0
				var jz := 0
				var bend := int(VoxelVolume.value_noise(x / 19.0, z / 19.0, seed + 41) * 9.0 + (x + z) * 0.09)      # the beds slant
				var run := -1                                       # one column of it: cut where the wall goes back this far
				var inmost := 0
				var c := x + sx * z
				for h in range(2, top):
					var solid_here := d[lay * (fy + h) + c] != 0
					var in_by := 0 if not solid_here and (own[i] >> (h >> 3)) & 1 == 1 else mini(int(was[h]) + 1, KEPT)
					if h < low or (held >> (h >> 3)) & 1 == 1:
						in_by = KEPT
					here[h] = in_by
					var b := int(back[row + h])
					# The room was cut out as one outline, and a slanting outline is a stair of upright edges a voxel wide: whatever
					# is taken off evenly shows them again. So whole stones go, and what is seen is the flat side of the stones
					# behind. In reach a stone goes from its own ledge upward, the next behind it from a higher one: nothing hangs
					# over a ledge but a finger's breadth of the next bed. Higher up the rock lies in beds of stones.
					if solid_here and in_by > b and in_by <= b + STONES + 2 * STONE and h >= CHIP and h < top - 4:
						var bed := (h + bend) / 4
						if bed != in_bed:                               # a bed lies a little askew on the one below
							in_bed = bed
							jx = int(VoxelVolume.value_noise(x / 9.0 + bed * 5.3, z / 9.0, seed + 61) * 3.99)
							jz = int(VoxelVolume.value_noise(x / 9.0, z / 9.0 + bed * 5.3, seed + 63) * 3.99)
						var sz := (z + jz) / STONE
						var stone := (x + jx + row_part[sz & 63]) / STONE + (sz << 12)
						if h >= REACH + HEAD + 2:
							sz = (z + row_part[(bed * 5 + 7) & 63]) / STONE
							stone = (x + row_part[bed & 63]) / STONE + (sz << 12) + (bed + 1 << 24)
						if not loose.has(stone):
							var deep := in_by - b - 1
							var luck := VoxelVolume.hash3((stone & 0xfff) * 7 + 3, stone >> 12, seed + 47)
							if deep >= STONES:
								loose[stone] = 999
							elif stone >= 1 << 24:
								loose[stone] = 0 if luck + deep * 0.05 < 0.8 else 999
							else:                                       # shelves run on from stone to stone
								var shelf := VoxelVolume.value_noise((stone & 0xfff) / 3.0, sz / 3.0, seed + 49)
								loose[stone] = maxi(CHIP, int(3.0 + deep * 3.6 + (shelf - 0.3) * (8.0 + deep * 2.0) + (luck - 0.4) * (6.0 + deep)))
						if h >= int(loose[stone]):
							b = in_by
					if solid_here and in_by <= b:
						if run < 0:
							run = h
							inmost = in_by if in_by <= int(back[row + h]) else 0        # (a groove is no niche)
						continue
					if solid_here and in_by < STOOD:
						in_by = STOOD                                   # what stands holds all behind it
						here[h] = STOOD
					if run >= 0:
						if _low_niche(d, c + lay * fy, lay, run, h, inmost):
							for q in range(run, h):
								here[q] = STOOD
						else:
							vol.fill_column(x, z, fy + run, fy + h, 0)
						run = -1
					if solid_here and in_by < KEPT and in_by >= STOOD:
						var hue := VoxelVolume.value_noise((x + h * 0.6) / 15.0, (z - h * 0.5) / 15.0, seed + 31) * 0.6 + VoxelVolume.value_noise((x + z) / 60.0, (h + (x + z) * 0.12) / 6.0, seed + 33) * 0.3 + VoxelVolume.hash3(x, h, z) * 0.1
						vol.set_voxel(x, fy + h, z, mix[clampi(int(hue * nm), 0, mix.size() - 1)])
				if run >= 0:
					if _low_niche(d, c + lay * fy, lay, run, top, inmost):
						for q in range(run, top):
							here[q] = STOOD
					else:
						vol.fill_column(x, z, fy + run, fy + top, 0)
				now[i] = here
			in_rock = now
		for m in mouths.size():
			_rough_lintel(mouths[m], mouth_top[m] + 6, tall - 10, fy, seed, mix)

	## How many voxels of the face are chipped off at one place, 0 to `most`: the rock lies in slanting beds, each bed is parted
	## into stones, no joint over another, and every stone has broken off at its own depth. (One soft noise took much the same off
	## everywhere: the upright folds of the room's outline stayed, as if combed, wherever nothing else was taken.)
	static func _chip(x: int, h: int, z: int, seed: int, most: int) -> int:
		var bend := VoxelVolume.value_noise(x / 19.0, z / 19.0, seed + 41) * 9.0
		var bed := floori((h + bend + (x - z) * 0.09) / 5.0)
		var part := VoxelVolume.hash3(bed, 3, seed) * 23.0 + VoxelVolume.value_noise((x + z) / 6.0, h / 4.0, seed + 43) * 4.0
		var own := VoxelVolume.hash3(floori((x + part) / 7.0) * 131 + bed, floori((z + part * 0.7) / 7.0), seed + 47)
		return int(own * (float(most) + 0.99))

	## The rock over a gate, from the gate's top to the roof, is a face of the room as well: grooved like the rest.
	func _rough_lintel(m: Rect2i, from: int, high: int, fy: int, seed: int, mix: PackedInt32Array) -> void:
		var d := vol.get_data()
		var sx := size.x
		var lay := size.x * size.z
		for z in range(maxi(m.position.y - 9, 3), mini(m.end.y + 9, size.z - 3)):
			for x in range(maxi(m.position.x - 9, 3), mini(m.end.x + 9, sx - 3)):
				var c := x + sx * z
				if d[lay * (fy + 1) + c] != 0:
					continue                                        # (over the open floor of the way: the rest is done)
				for h in range(from, high):
					var i := lay * (fy + h) + c
					if d[i] == 0:
						continue
					var deep := 0
					if d[i - 1] == 0 or d[i + 1] == 0 or d[i - sx] == 0 or d[i + sx] == 0:
						deep = 1
					elif d[i - 2] == 0 or d[i + 2] == 0 or d[i - 2 * sx] == 0 or d[i + 2 * sx] == 0:
						deep = 2
					elif d[i - 3] == 0 or d[i + 3] == 0 or d[i - 3 * sx] == 0 or d[i + 3 * sx] == 0:
						deep = 3
					if deep == 0:
						continue
					if deep <= _chip(x, h, z, seed, 2):
						vol.set_voxel(x, fy + h, z, 0)
					else:
						vol.set_voxel(x, fy + h, z, mix[clampi(int(VoxelVolume.value_noise((x + h * 0.6) / 15.0, (z - h * 0.5) / 15.0, seed + 31) * float(mix.size())), 0, mix.size() - 1)])

	## A cut one could step up into from the floor and not stand in: deeper than a hand, its foot in reach, its roof lower than
	## a head. `c` is the column at the floor; the cut goes from `run` to `end` above it.
	static func _low_niche(d: PackedByteArray, c: int, lay: int, run: int, end: int, inmost: int) -> bool:
		if inmost <= 2 or run > REACH or d[c + lay * (run - 1)] == 0:
			return false
		var y := end
		while y - run < HEAD + 2:
			var i := c + lay * y
			if i >= d.size() or d[i] != 0:
				return true
			y += 1
		return false

	## The bands of height (8 voxels, a bit to each) in which the column up from `c` has air.
	static func _air_bands(d: PackedByteArray, c: int, lay: int, high: int) -> int:
		var has := 0
		for h in range(0, high, 4):
			if d[c + lay * h] == 0:
				has |= 1 << (h >> 3)
		return has

	## All of `all` that hangs together, band to band, with `some` of it.
	static func _joined(some: int, all: int) -> int:
		var now := some & all
		while true:
			var more := (now | (now << 1) | (now >> 1)) & all
			if more == now:
				return now
			now = more
		return now

	## Voxels between a place and a rectangle, the longer way round a corner; 0 inside it.
	static func _gap(q: Rect2i, x: int, z: int) -> int:
		return maxi(maxi(maxi(q.position.x - x, x - q.end.x + 1), maxi(q.position.y - z, z - q.end.y + 1)), 0)

	## What came down from a cave's wall lies at its foot: heaps of broken rock and single stones, highest against the wall and
	## knee-high at most. Laid last, and only where nothing stands, hangs low, or is walked: lanes, ways and the lord's ring stay bare.
	const SCREE_W := 11
	func _scree(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var w := hi.x - lo.x
		var n := hi.z - lo.z
		var d := vol.get_data()
		var sx := size.x
		var lay := size.x * size.z
		var seed := int(VoxelVolume.hash3(int(rm.c.x), fy + 1, int(rm.c.y)) * 9000.0)
		var keep: Array[Rect2i] = []
		for b: Dictionary in corr_boxes:
			var bl: Vector3i = b.lo
			var bh: Vector3i = b.hi
			if bh.y > fy - 4 and bl.y < fy + 40:
				keep.append(Rect2i(bl.x, bl.z, bh.x - bl.x, bh.z - bl.z).grow(12))
		for q: Rect2i in rm.lanes:
			keep.append(q)
		for q: Rect2i in rm.props:
			keep.append(q.grow(6))
		var cr := int(rm.get("clear", 0)) + 3
		var step := PackedByteArray()                    # steps from the wall
		step.resize(w * n)
		var at := PackedInt32Array()
		for z in range(1, n - 1):
			for x in range(1, w - 1):
				var i := x + lo.x + sx * (z + lo.z) + lay * fy
				if d[i] == 0 and d[i - lay] != 0 and (d[i - 1] != 0 or d[i + 1] != 0 or d[i - sx] != 0 or d[i + sx] != 0):
					step[x + w * z] = 1
					at.append(x + w * z)
		var mix := _shell_ids(rm) if StringName(rm.wall_g) == wall_g else ids(StringName(rm.wall_g))
		var deep := 1
		while deep <= SCREE_W and not at.is_empty():
			var next := PackedInt32Array()
			for i in at:
				var x := lo.x + i % w
				var z := lo.z + i / w
				for k in 4:
					var nx: int = i % w + ROUGH_DX[k]
					var nz: int = i / w + ROUGH_DZ[k]
					var j := nx + w * nz
					if nx > 0 and nz > 0 and nx < w - 1 and nz < n - 1 and step[j] == 0 and d[lay * fy + nx + lo.x + sx * (nz + lo.z)] == 0:
						step[j] = deep + 1
						next.append(j)
				var full := smoothstep(0.42, 0.7, VoxelVolume.value_noise(x / 15.0, z / 15.0, seed))
				var tall := full * 10.0 * (1.0 - float(deep) / float(SCREE_W)) + 2.5 * VoxelVolume.value_noise(x / 2.5, z / 2.5, seed + 3) - 1.4
				var stone := VoxelVolume.value_noise(x / 3.0, z / 3.0, seed + 5) * full * 1.25
				if stone > 0.72:
					tall = maxf(tall, 2.0)
				if tall < 1.0:
					continue
				var c := Vector2(x - int(rm.c.x), z - int(rm.c.y))
				if cr > 3 and c.length_squared() < float(cr * cr):
					continue
				var free := true
				for q in keep:
					if q.has_point(Vector2i(x, z)):
						free = false
						break
				var base := x + sx * z
				if not free or d[lay * (fy - 1) + base] == 0:
					continue
				for y in range(fy, mini(fy + int(tall) + HEAD + 2, size.y - 1)):
					if d[lay * y + base] != 0:
						free = false
						break
				if not free:
					continue
				for h in mini(int(tall), 9):
					var hue := VoxelVolume.value_noise((x + h) / 3.0, (z - h) / 3.0, seed + 7)
					vol.set_voxel(x, fy + h, z, mix[clampi(int(hue * float(mix.size())), 0, mix.size() - 1)])
			at = next
			deep += 1

	const ROUGH_DX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
	const ROUGH_DZ: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]

	# ------------------------------------------------------------------------------------------ corridors

	func _carve_edge(e: Dictionary) -> void:
		var path: Array = e.path
		if path.size() < 2:
			return
		var w := maxi(int(e.w), 20)
		var h := maxi(int(e.h), HEAD)
		var noisy := natural or style == "drift"
		var n := path.size()
		for i in range(n - 1):
			var p0: Vector3i = path[i]
			var p1: Vector3i = path[i + 1]
			var ax := 0 if p0.x != p1.x else 2
			var prev_ax := -1
			if i > 0:
				var q: Vector3i = path[i - 1]
				prev_ax = 0 if q.x != p0.x else 2
			var next_ax := -1
			if i < n - 2:
				var q2: Vector3i = path[i + 2]
				next_ax = 0 if p1.x != q2.x else 2
			var e0 := w / 2 if (i > 0 and prev_ax != ax) else 0
			var e1 := w / 2 if (i < n - 2 and next_ax != ax) else 0
			if i == 0:
				e0 = 2
			if i == n - 2:
				e1 = 2
			if p0.y == p1.y:
				_carve_run(e, p0, p1, ax, w, h, e0, e1, noisy and String(e.kind) != "bridge")
			else:
				_carve_stair(e, p0, p1, ax, w, h, i)
		_throat(e, path[0], path[1], String(e.a), w, h)
		_throat(e, path[n - 1], path[n - 2], String(e.b), w, h)

	func _seg_box(p0: Vector3i, p1: Vector3i, ax: int, w: int, y0: int, y1: int, e0: int, e1: int) -> Array:
		if ax == 0:
			var a := mini(p0.x, p1.x)
			var b := maxi(p0.x, p1.x)
			var d0 := e0 if p0.x <= p1.x else e1
			var d1 := e1 if p0.x <= p1.x else e0
			return [Vector3i(a - d0, y0, p0.z - w / 2), Vector3i(b + 1 + d1, y1, p0.z - w / 2 + w)]
		var a2 := mini(p0.z, p1.z)
		var b2 := maxi(p0.z, p1.z)
		var f0 := e0 if p0.z <= p1.z else e1
		var f1 := e1 if p0.z <= p1.z else e0
		return [Vector3i(p0.x - w / 2, y0, a2 - f0), Vector3i(p0.x - w / 2 + w, y1, b2 + 1 + f1)]

	func _carve_run(e: Dictionary, p0: Vector3i, p1: Vector3i, ax: int, w: int, h: int, e0: int, e1: int, noisy: bool) -> void:
		var bx := _seg_box(p0, p1, ax, w, p0.y, p0.y + h, e0, e1)
		var lo: Vector3i = bx[0]
		var hi: Vector3i = bx[1]
		carve(lo, hi)
		if not natural and style != "drift" and (style == "channel_grid" or arch in ["round", "pointed", "horseshoe"]) and String(e.kind) != "crawl":
			for a in w:
				var t := (float(a) + 0.5) / float(w) * 2.0 - 1.0
				var extra := int(round(8.0 * sqrt(maxf(0.0, 1.0 - t * t))))
				if extra <= 0:
					continue
				if ax == 0:
					carve(Vector3i(lo.x, hi.y, lo.z + a), Vector3i(hi.x, hi.y + extra, lo.z + a + 1))
				else:
					carve(Vector3i(lo.x + a, hi.y, lo.z), Vector3i(lo.x + a + 1, hi.y + extra, hi.z))
		if noisy:
			# rough natural walls: the tunnel wanders a little wider and higher in 6-voxel chunks (never narrower)
			var len := (hi.x - lo.x) if ax == 0 else (hi.z - lo.z)
			var k := 0
			while k < len:
				var l1 := mini(len, k + 6)
				var wl := int(VoxelVolume.hash3(lo.x + k, lo.z, 31) * 5.0)
				var wr := int(VoxelVolume.hash3(lo.x, lo.z + k, 37) * 5.0)
				var up := int(VoxelVolume.hash3(lo.x + k, lo.z + k, 41) * 9.0)
				if ax == 0:
					carve(Vector3i(lo.x + k, lo.y, lo.z - wl), Vector3i(lo.x + l1, hi.y + up, hi.z + wr))
				else:
					carve(Vector3i(lo.x - wl, lo.y, lo.z + k), Vector3i(hi.x + wr, hi.y + up, lo.z + l1))
				k += 6
		corr_boxes.append({lo = lo, hi = hi, ax = ax, edge = String(e.id), kind = String(e.kind), stair = false})
		match String(e.kind):
			"flooded":
				_flood_dip(lo, hi, ax)
			"bridge":
				_bridge(lo, hi, ax, int(e.get("drop", 0)))

	func _carve_stair(e: Dictionary, p0: Vector3i, p1: Vector3i, ax: int, w: int, h: int, seg: int) -> void:
		var along0 := p0.x if ax == 0 else p0.z
		var along1 := p1.x if ax == 0 else p1.z
		var dir := 1 if along1 > along0 else -1
		var s := 1 if p1.y > p0.y else -1
		var n := absi(p1.y - p0.y) / RISE
		var c := p0.z if ax == 0 else p0.x
		var g := trim_g if not natural else rock_g
		for k in n:
			var a0 := along0 + dir * k * GOING
			var a1 := along0 + dir * (k + 1) * GOING
			var ty := p0.y + s * RISE * (k + 1)
			var lo_a := a0 if dir > 0 else a1 + 1
			var hi_a := a1 if dir > 0 else a0 + 1
			if ax == 0:
				carve(Vector3i(lo_a, ty, c - w / 2), Vector3i(hi_a, ty + h, c - w / 2 + w))
			else:
				carve(Vector3i(c - w / 2, ty, lo_a), Vector3i(c - w / 2 + w, ty + h, hi_a))
			var nose := a0 if s > 0 else a1 - dir
			for q in range(c - w / 2, c - w / 2 + w):
				if ax == 0:
					put(nose, ty - 1, q, g)
				else:
					put(q, ty - 1, nose, g)
		var lo_y := mini(p0.y, p1.y)
		var hi_y := maxi(p0.y, p1.y)
		var amin := mini(along0, along1)
		var amax := maxi(along0, along1)
		var lo := Vector3i(amin, lo_y, c - w / 2) if ax == 0 else Vector3i(c - w / 2, lo_y, amin)
		var hi := Vector3i(amax + 1, hi_y + h, c - w / 2 + w) if ax == 0 else Vector3i(c - w / 2 + w, hi_y + h, amax + 1)
		var low_is_p0 := p0.y < p1.y
		var low_end := p0 if low_is_p0 else p1
		var high_end := p1 if low_is_p0 else p0
		var out_low := -dir if low_is_p0 else dir
		var av := Vector3i(1, 0, 0) if ax == 0 else Vector3i(0, 0, 1)
		stairs.append({id = "%s:s%d" % [String(e.id), seg], edge = String(e.id), width = w, rise = RISE, going = GOING,
			min_headroom = h, foot = low_end + av * (out_low * 4), top = high_end - av * (out_low * 4), lo = lo, hi = hi,
			axis = ax, dir = dir * s, spiral = false})
		corr_boxes.append({lo = lo, hi = hi, ax = ax, edge = String(e.id), kind = String(e.kind), stair = true})

	## The steps a room laid out by hand is come down into (`steps` {side, rise} of its record): from the floor that is
	## fought on they rise to that wall over the room's whole width, so whoever stands on them is walked straight up to
	## from anywhere. Planned before anything is carved: `rect` is theirs, a prop like any other to all that is set later.
	func _plan_steps(rm: Dictionary) -> void:
		var S: Dictionary = (rm.r as Dictionary).steps
		var side := String(S.side)
		var ax := 0 if side in ["e", "w"] else 2
		var out := 1 if side in ["e", "s"] else -1
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var c := int(rm.c.x) if ax == 0 else int(rm.c.y)
		var foot := c + out * int(rm.clear)
		var wall := (hi.x if out > 0 else lo.x) if ax == 0 else (hi.z if out > 0 else lo.z)
		var a0 := mini(foot, wall)
		var a1 := maxi(foot, wall)
		var rect := Rect2i(a0, lo.z, a1 - a0, hi.z - lo.z) if ax == 0 else Rect2i(lo.x, a0, hi.x - lo.x, a1 - a0)
		rm["steps"] = {side = side, ax = ax, out = out, foot = foot, wall = wall, rise = int(S.rise), n = int(S.rise) / RISE, rect = rect}
		# nothing stands on them, in the wall behind them or at their foot (an apron as deep as two steps)
		var keep := rect.grow(6)
		(rm.props as Array).append(keep.merge(Rect2i(keep.position + (Vector2i(out * 6, 0) if ax == 0 else Vector2i(0, out * 6)), keep.size)))

	## True when a way ends in room `rm` at the head of its steps (at `p`, on their wall).
	func _at_steps(rm: Dictionary, p: Vector3i) -> bool:
		if not rm.has("steps"):
			return false
		var S: Dictionary = rm.steps
		return (p.x if int(S.ax) == 0 else p.z) == int(S.wall)

	## The steps themselves: treads GOING deep and RISE high from the foot, then the landing to the wall.
	func _lay_steps(rm: Dictionary) -> void:
		var S: Dictionary = rm.steps
		var r: Rect2i = S.rect
		var fy := int(rm.fy)
		var n := int(S.n)
		var g := trim_g if not natural else rock_g
		var landing := fy + int(S.rise)
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if not inside(rm, x, z):                       # the mouth of the way, where a round wall falls back from it
					if air(x, landing, z) and vol.get_voxel(x, landing - 1, z) == rock_id:
						put_id(x, landing - 1, z, floor_id(x, z, landing))
					continue
				var a := x if int(S.ax) == 0 else z
				var d := a - int(S.foot) if int(S.out) > 0 else int(S.foot) - 1 - a
				var k := mini(n, d / GOING + 1)
				var top := fy + k * RISE
				vol.fill_column(x, z, fy, top - 1, rock_id)
				if k * GOING - GOING == d:                       # the face of the riser and its nose
					for y in range(top - RISE, top):
						put(x, y, z, g)
				else:
					put_id(x, top - 1, z, floor_id(x, z, top))
		for d: Dictionary in rm.doors:
			var p: Vector3i = d.p
			if not _at_steps(rm, p):
				continue
			var ax := int(S.ax)
			var out := int(S.out)
			var c := p.z if ax == 0 else p.x
			var w := int(d.w)
			var run := (n - 1) * GOING
			var a0 := int(S.foot) - out * 5
			var a1 := int(S.foot) + out * (run + 5)
			var head := 1 << 20
			for q: int in [c - w / 2, c, c - w / 2 + w - 1]:
				var x := int(S.foot) + out * (run + 1) if ax == 0 else q
				var z := q if ax == 0 else int(S.foot) + out * (run + 1)
				var y := landing
				while y < size.y - 1 and air(x, y, z):
					y += 1
				head = mini(head, y - landing)
			# (their whole breadth and the landing to the wall: the walk flood reads the heights it is told of, and a boss walks
			# on nothing the flood does not know)
			var lo := Vector3i(r.position.x, fy, r.position.y)
			var hi := Vector3i(r.end.x, int(rm.top), r.end.y)
			stairs.append({id = "%s:steps" % String(rm.id), edge = String(d.edge), width = w, rise = RISE, going = GOING, min_headroom = head,
				foot = Vector3i(a0, fy, c) if ax == 0 else Vector3i(c, fy, a0), top = Vector3i(a1, landing, c) if ax == 0 else Vector3i(c, landing, a1),
				lo = lo, hi = hi, axis = ax, dir = out, spiral = false})

	## A corridor end into its room: from the wall point straight in to the centre line, then across to the centre.
	func _throat(e: Dictionary, p: Vector3i, nxt: Vector3i, rid: String, w: int, h: int) -> void:
		if not rooms.has(rid):
			return
		var rm: Dictionary = rooms[rid]
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		var hh := mini(h, maxi(HEAD, int(rm.top) - fy))
		var ax := 0 if p.x != nxt.x else 2
		var inward := Vector3i(-signi(nxt.x - p.x), 0, 0) if ax == 0 else Vector3i(0, 0, -signi(nxt.z - p.z))
		var lanes: Array = rm.lanes
		var half := w / 2
		var up := _at_steps(rm, p)
		if up:                                         # it comes out on the landing, at its own height; the steps go down from there
			hh = mini(h, int(rm.top) - p.y)
			var r: Rect2i = rm.steps.rect
			if ax == 0:
				carve(Vector3i(r.position.x, p.y, p.z - half), Vector3i(r.end.x, p.y + hh, p.z - half + w))
			else:
				carve(Vector3i(p.x - half, p.y, r.position.y), Vector3i(p.x - half + w, p.y + hh, r.end.y))
			fy = p.y
		elif ax == 0:
			var x0 := mini(p.x, c.x)
			var x1 := maxi(p.x, c.x)
			carve(Vector3i(x0, fy, p.z - half), Vector3i(x1 + 1, fy + hh, p.z - half + w))
			carve(Vector3i(c.x - half, fy, mini(p.z, c.y) - half), Vector3i(c.x - half + w, fy + hh, maxi(p.z, c.y) + half))
			lanes.append(Rect2i(x0 - 1, p.z - half - 2, x1 - x0 + 3, w + 4))
			lanes.append(Rect2i(c.x - half - 2, mini(p.z, c.y) - half - 2, w + 4, absi(p.z - c.y) + w + 4))
		else:
			var z0 := mini(p.z, c.y)
			var z1 := maxi(p.z, c.y)
			carve(Vector3i(p.x - half, fy, z0), Vector3i(p.x - half + w, fy + hh, z1 + 1))
			carve(Vector3i(mini(p.x, c.x) - half, fy, c.y - half), Vector3i(maxi(p.x, c.x) + half, fy + hh, c.y - half + w))
			lanes.append(Rect2i(p.x - half - 2, z0 - 1, w + 4, z1 - z0 + 3))
			lanes.append(Rect2i(mini(p.x, c.x) - half - 2, c.y - half - 2, absi(p.x - c.x) + w + 4, w + 4))
		(rm.doors as Array).append({p = Vector3i(p.x, fy, p.z), n = inward, w = w, h = h, edge = String(e.id), ax = ax})

	func _flood_dip(lo: Vector3i, hi: Vector3i, ax: int) -> void:
		# a flooded stretch: the middle of the run dips 4 (one step down, one up) under standing water
		var len := (hi.x - lo.x) if ax == 0 else (hi.z - lo.z)
		if len < 24:
			return
		var y := lo.y
		var a := Vector3i(lo.x + 8, y - 4, lo.z) if ax == 0 else Vector3i(lo.x, y - 4, lo.z + 8)
		var b := Vector3i(hi.x - 8, y, hi.z) if ax == 0 else Vector3i(hi.x, y, hi.z - 8)
		carve(a, b)
		for z in range(a.z, b.z):
			for x in range(a.x, b.x):
				put(x, y - 5, z, &"silt")
				for yy in range(y - 4, y - 1):
					liquid(x, yy, z)

	func _bridge(lo: Vector3i, hi: Vector3i, ax: int, drop := 0) -> void:
		# a deck over a drop: the rock under the middle of the run falls away, a plank deck on beams crosses it
		var len := (hi.x - lo.x) if ax == 0 else (hi.z - lo.z)
		if len < 28:
			return
		var y := lo.y
		var m := 8
		var bed := maxi(2, y - drop) if drop > 0 else 2
		var a := Vector3i(lo.x + m, bed, lo.z - 6) if ax == 0 else Vector3i(lo.x - 6, bed, lo.z + m)
		var b := Vector3i(hi.x - m, y, hi.z + 6) if ax == 0 else Vector3i(hi.x + 6, y, hi.z - m)
		carve(a, b)
		carve(Vector3i(a.x, y, a.z), Vector3i(b.x, y + HEAD + 6, b.z))
		var x0 := a.x if ax == 0 else lo.x
		var x1 := b.x if ax == 0 else hi.x
		var z0 := lo.z if ax == 0 else a.z
		var z1 := hi.z if ax == 0 else b.z
		for z in range(z0, z1):
			for x in range(x0, x1):
				var u := x if ax == 0 else z
				var v := z if ax == 0 else x
				put_id(x, y - 1, z, gid(&"dplank", 1 + int(VoxelVolume.hash3(v / 4, u / 9, 5) * 2.9)))
				if posmod(u, 12) == 0:
					put(x, y - 2, z, &"dtimber")
					put(x, y - 3, z, &"dtimber")
		var rails: Array = [lo.z - 1, hi.z] if ax == 0 else [lo.x - 1, hi.x]
		for ev: int in rails:
			for u in range(a.x if ax == 0 else a.z, b.x if ax == 0 else b.z):
				var x := u if ax == 0 else ev
				var z := ev if ax == 0 else u
				put(x, y - 1, z, &"dtimber")
				if posmod(u, 8) == 0:
					for yy in range(y, y + 10):
						put(x, yy, z, &"dtimber")
				put(x, y + 9, z, &"rope")

	# ------------------------------------------------------------------------------------------ skins

	# Whatever hands built of stone stands in courses of different heights (0.4 to 0.6 m) and stones of different lengths,
	# joints as dark as the floor's. (One brick size ruled over every wall read as a printed pattern; rubble in blotches
	# without a joint hung like a curtain.) A cave's own rock has none, a plastered wall neither; brick has its own.
	var row_of := PackedInt32Array()
	var row_lo := PackedInt32Array()
	var row_hi := PackedInt32Array()

	func _lay_courses() -> void:
		row_of.resize(size.y + 16)
		row_lo.resize(size.y + 16)
		row_hi.resize(size.y + 16)
		var y := 0
		var row := 0
		while y < row_of.size():
			var h: int = [7, 8, 6, 9, 7, 6, 8][int(VoxelVolume.hash3(row, 5, 19) * 6.99)]
			for k in range(y, mini(y + h, row_of.size())):
				row_of[k] = row
				row_lo[k] = y
				row_hi[k] = y + h
			y += h
			row += 1

	func _coursed(pat: String) -> bool:
		return pat in ["ashlar", "cobble"]

	func _joint() -> int:
		return gid(&"dmortar", 1)

	func _stone_len(row: int, g: StringName) -> int:
		if g == &"dcobble":                                   # rubble brought to courses: shorter stones
			return 8 + int(VoxelVolume.hash3(row, 3, 23) * 6.99)
		return 11 + int(VoxelVolume.hash3(row, 3, 23) * 9.99)

	## The stone at course `row`, `k` along: its own shade, and here and there one patched with rougher stone.
	func _stone_id(row: int, k: int, w: int, g: StringName) -> int:
		var shades: Array = pal.groups[g]
		var worn := VoxelVolume.value_noise(k * 0.7 + w * 0.31, row * 0.8, 47)
		if worn > 0.80:
			return gid(&"dcobble", 1 + int(VoxelVolume.hash3(k, row, 9) * 1.99))
		return int(shades[mini(shades.size() - 1, 1 + int(VoxelVolume.hash3(k, row, 7) * (shades.size() - 1)))])      # (the first shade is the joints')

	func wall_id(x: int, y: int, z: int, u: int, g: StringName, pat: String) -> int:
		if _coursed(pat):
			var row := row_of[clampi(y, 0, row_of.size() - 1)]
			var bl := _stone_len(row, g)
			var uu := u + row * 5
			if y == row_lo[clampi(y, 0, row_of.size() - 1)] or posmod(uu, bl) == 0:
				return _joint()
			return _stone_id(row, floori(float(uu) / bl), 0, g)
		match pat:
			"ashlar", "brick":
				var cs := course if pat == "ashlar" else 3
				var bl := block if pat == "ashlar" else 6
				var bd := bond if pat == "ashlar" else 3
				var row := floori(float(y) / cs)
				var uu := u + posmod(row, 2) * bd
				if posmod(y, cs) == 0 or posmod(uu, bl) == 0:
					return gid(&"dmortar", 0 if pat == "ashlar" else 1)
				var a: Array = pal.groups[g]
				return int(a[mini(a.size() - 1, int(VoxelVolume.hash3(floori(float(uu) / bl), row, 7) * a.size()))])
			"cobble":
				return pal.ppick(g, x, y, z, 3.0)
			"plaster":
				if VoxelVolume.value_noise(x / 9.0 + y * 0.1, z / 9.0, 77) > 0.8:
					return pal.pick(&"dcobble", x, y, z)
				return pal.ppick(g, x, y, z, 9.0)
			"dirt":
				if VoxelVolume.hash3(x, y, z) < 0.08:
					return pal.pick(&"drock", x, y, z)
				return pal.ppick(&"ddirt", x, y, z, 5.0)
		return pal.ppick(g, x, y, z, 6.0)

	## The way along the wall of a round or eight-sided room: at ARC_N angles, two lists: [voxels
	## along it so far, how wide an upright joint is there to take in one column of voxels and no more].
	const ARC_N := 720

	func _arc_of(rm: Dictionary) -> Array[PackedFloat32Array]:
		var along := PackedFloat32Array()
		var joint := PackedFloat32Array()
		var hx := maxf(1.0, float(rm.hx))
		var hz := maxf(1.0, float(rm.hz))
		var eight := String(rm.shape) == "octagon"
		var was := Vector2.ZERO
		var sum := 0.0
		for i in ARC_N + 1:
			var a := TAU * float(i) / float(ARC_N) - PI
			var d := Vector2(cos(a), sin(a))
			var far := 1.0 / sqrt(d.x * d.x / (hx * hx) + d.y * d.y / (hz * hz))
			if eight:
				far = minf(1.42 / (absf(d.x) / hx + absf(d.y) / hz), minf(hx / maxf(absf(d.x), 0.0001), hz / maxf(absf(d.y), 0.0001)))
			var p := d * far
			var step := p - was if i > 0 else Vector2.ZERO
			sum += step.length()
			along.append(sum)
			joint.append(step.length() / maxf(0.0001, maxf(absf(step.x), absf(step.y))) if i > 0 else 1.0)
			was = p
		joint[0] = joint[ARC_N]
		return [along, joint]

	## A round wall's stone, `u` along it, the upright joints `wide`.
	func arc_id(y: int, u: float, wide: float, g: StringName, pat: String) -> int:
		if pat == "brick":
			var br := floori(float(y) / 3.0)
			var bu := u + float(posmod(br, 2) * 4)
			if posmod(y, 3) == 0 or fposmod(bu, 8.0) < wide:
				return gid(&"dmortar", 1)
			var a: Array = pal.groups[g]
			return int(a[mini(a.size() - 1, int(VoxelVolume.hash3(floori(bu / 8.0), br, 7) * a.size()))])
		var ry := clampi(y, 0, row_of.size() - 1)
		var row := row_of[ry]
		var n := float(_stone_len(row, g))
		var at := u + float(row * 5)
		if y == row_lo[ry] or fposmod(at, n) < wide:
			return _joint()
		return _stone_id(row, floori(at / n), 0, g)

	## A roof's or a round pillar's stone: no courses run over a ceiling, and a pillar is drums, one on the other.
	func vault_id(x: int, y: int, z: int, g: StringName, pat: String) -> int:
		return pal.ppick(g, x, y, z, 3.0) if _coursed(pat) else wall_id(x, y, z, x + z * 3, g, pat)

	func drum_id(x: int, y: int, z: int, u: int, g: StringName, pat: String) -> int:
		if not _coursed(pat):
			return wall_id(x, y, z, u, g, pat)
		var ry := clampi(y, 0, row_of.size() - 1)
		return _joint() if y == row_lo[ry] else _stone_id(row_of[ry], 0, x, g)

	func floor_id(x: int, z: int, y: int) -> int:
		match floor_pat:
			"flag":
				if posmod(x, 9) == 0 or posmod(z + posmod(floori(x / 9.0), 2) * 4, 9) == 0:
					return gid(&"dmortar", 1)
				return gid(&"dflag", int(VoxelVolume.hash3(floori(x / 9.0), floori(z / 9.0), y) * 3.99))
			"plank":
				var board := floori(z / 5.0)
				var butt := x + posmod(board, 3) * 11
				if posmod(z, 5) == 0 or posmod(butt, 29) == 0:
					return gid(&"dplank", 0)
				return gid(&"dplank", 1 + int(VoxelVolume.hash3(board, floori(butt / 29.0), 3) * 2.9))
			"dirt":
				if VoxelVolume.hash3(x, y, z) < 0.12:
					return pal.pick(rock_g, x, y, z)
				return pal.ppick(&"ddirt", x, y, z, 6.0)
		return pal.ppick(rock_g, x, y, z, 5.0)

	func _room_stone(rm: Dictionary) -> void:
		rm.wall_g = wall_g
		rm.wall_pat = wall_pat
		# a breach level keeps the builder's masonry where it met the old work (its entry room)
		if layer == "breach" and int((rm.r as Dictionary).get("depth", 9)) <= 0:
			rm.wall_g = builder_wall_g
			rm.wall_pat = builder_pat

	## A square room's floor, walls and roof, laid in one native fill a stone (a voxel at a time this was most of a level's
	## build). Only before the ways are cut: it paints without asking what is there.
	func _lay_room(rm: Dictionary) -> void:
		if bool(rm.blobby) or String(rm.shape) in ["round", "octagon", "tower", "cross"]:
			return
		_room_stone(rm)
		rm["laid"] = true
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		lay_floor(lo.x, hi.x, lo.z, hi.z, fy)
		for side in 4:
			var along_x := side < 2
			var w: int = [lo.z - 1, hi.z, lo.x - 1, hi.x][side]
			lay_wall(along_x, w, (lo.x if along_x else lo.z) - 1, (hi.x if along_x else hi.z) + 1, fy, hi.y + 1, rm.wall_g, rm.wall_pat)
		var vh := int(rm.vault)
		var long_x := (hi.x - lo.x) >= (hi.z - lo.z)
		var n := (hi.z - lo.z) if long_x else (hi.x - lo.x)
		var prev := hi.y - vh
		for a in n:
			var t := (float(a) + 0.5) / float(n) * 2.0 - 1.0
			var y := hi.y - vh + (int(round(float(vh) * sqrt(maxf(0.0, 1.0 - t * t)))) if vh > 0 else 0)
			lay_roof(long_x, (lo.z if long_x else lo.x) + a, lo.x if long_x else lo.z, hi.x if long_x else hi.z, mini(prev, y), y + 1, rm)
			prev = y

	## One course of roof, a voxel wide, from a0 to a1, painted y0 .. y1 (the step to its neighbour's height shows too).
	func lay_roof(along_x: bool, at: int, a0: int, a1: int, y0: int, y1: int, rm: Dictionary) -> void:
		var g: StringName = ceil_g if natural else rm.wall_g
		var a := a0
		while a < a1:
			var e := mini(a + 3, a1)
			var id := pal.ppick(g, a / 3 * 3 if along_x else at, y0, at if along_x else a / 3 * 3, 4.0)
			fill(Vector3i(a, y0, at) if along_x else Vector3i(at, y0, a), Vector3i(e, y1, at + 1) if along_x else Vector3i(at + 1, y1, e), id)
			a = e

	func lay_floor(x0: int, x1: int, z0: int, z1: int, y: int) -> void:
		match floor_pat:
			"flag":
				fill(Vector3i(x0, y - 1, z0), Vector3i(x1, y, z1), gid(&"dmortar", 1))
				for tx in range(floori(x0 / 9.0), floori((x1 - 1) / 9.0) + 1):
					var shift := posmod(tx, 2) * 4
					for tz in range(floori((z0 + shift) / 9.0), floori((z1 - 1 + shift) / 9.0) + 1):
						var a := Vector3i(maxi(x0, tx * 9 + 1), y - 1, maxi(z0, tz * 9 - shift + 1))
						var b := Vector3i(mini(x1, tx * 9 + 9), y, mini(z1, tz * 9 - shift + 9))
						if b.x > a.x and b.z > a.z:
							fill(a, b, gid(&"dflag", int(VoxelVolume.hash3(tx, tz, y) * 3.99)))
			"plank":
				fill(Vector3i(x0, y - 1, z0), Vector3i(x1, y, z1), gid(&"dplank", 0))
				for board in range(floori(z0 / 5.0), floori((z1 - 1) / 5.0) + 1):
					var off := posmod(board, 3) * 11
					for k in range(floori((x0 + off) / 29.0), floori((x1 - 1 + off) / 29.0) + 1):
						var a := Vector3i(maxi(x0, k * 29 - off + 1), y - 1, maxi(z0, board * 5 + 1))
						var b := Vector3i(mini(x1, k * 29 - off + 29), y, mini(z1, board * 5 + 5))
						if b.x > a.x and b.z > a.z:
							fill(a, b, gid(&"dplank", 1 + int(VoxelVolume.hash3(board, k, 3) * 2.9)))
			_:
				for z in range(z0, z1, 2):
					for x in range(x0, x1, 2):
						fill(Vector3i(x, y - 1, z), Vector3i(mini(x + 2, x1), y, mini(z + 2, z1)), floor_id(x, z, y))

	## A wall's face (one voxel deep, in plane w), a0 .. a1 along it, y0 .. y1 up.
	func lay_wall(along_x: bool, w: int, a0: int, a1: int, y0: int, y1: int, g: StringName, pat: String) -> void:
		if _coursed(pat):
			_wall_box(along_x, w, a0, a1, y0, y1, _joint())
			var y := y0
			while y < y1:
				var row := row_of[y]
				var bl := _stone_len(row, g)
				var off := row * 5
				for k in range(floori(float(a0 + off) / bl), floori(float(a1 - 1 + off) / bl) + 1):
					_wall_box(along_x, w, maxi(a0, k * bl - off + 1), mini(a1, k * bl - off + bl), maxi(y0, row_lo[y] + 1), mini(y1, row_hi[y]), _stone_id(row, k, 0, g))
				# the corners are built of longer, dressed stones, long and short in turn
				var q := 13 if posmod(row, 2) == 0 else 8
				if a1 - a0 >= 48 and trim_g != &"dtimber":
					var shade := gid(trim_g, 1 + int(VoxelVolume.hash3(row, w, 29) * 1.99))
					for from: int in [a0, a1 - q]:
						_wall_box(along_x, w, from, from + q, maxi(y0, row_lo[y] + 1), mini(y1, row_hi[y]), shade)
					for at: int in [a0 + q, a1 - q - 1]:
						_wall_box(along_x, w, at, at + 1, y, mini(y1, row_hi[y]), _joint())
				y = row_hi[y]
			return
		if pat in ["ashlar", "brick"]:
			var cs := course if pat == "ashlar" else 3
			var bl := block if pat == "ashlar" else 6
			var bd := bond if pat == "ashlar" else 3
			_wall_box(along_x, w, a0, a1, y0, y1, gid(&"dmortar", 0 if pat == "ashlar" else 1))
			var shades: Array = pal.groups[g]
			for row in range(floori(float(y0) / cs), floori(float(y1 - 1) / cs) + 1):
				var off := posmod(row, 2) * bd
				for k in range(floori(float(a0 + off) / bl), floori(float(a1 - 1 + off) / bl) + 1):
					_wall_box(along_x, w, maxi(a0, k * bl - off + 1), mini(a1, k * bl - off + bl), maxi(y0, row * cs + 1), mini(y1, row * cs + cs),
						int(shades[mini(shades.size() - 1, int(VoxelVolume.hash3(k, row, 7) * shades.size()))]))
			return
		for y in range(y0, y1, 2):
			for a in range(a0, a1, 2):
				_wall_box(along_x, w, a, mini(a + 2, a1), y, mini(y + 2, y1), wall_id(a if along_x else w, y, w if along_x else a, a, g, pat))

	func _wall_box(along_x: bool, w: int, a0: int, a1: int, y0: int, y1: int, id: int) -> void:
		if a1 <= a0 or y1 <= y0:
			return
		fill(Vector3i(a0, y0, w) if along_x else Vector3i(w, y0, a0), Vector3i(a1, y1, w + 1) if along_x else Vector3i(w + 1, y1, a1), id)

	func _skin_room(rm: Dictionary) -> void:
		if rm.has("laid"):
			return
		_room_stone(rm)
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var wg: StringName = rm.wall_g
		var wp: String = rm.wall_pat
		for z in range(lo.z - 1, hi.z + 1):
			for x in range(lo.x - 1, hi.x + 1):
				if air(x, fy, z) and solid(x, fy - 1, z):
					put_id(x, fy - 1, z, floor_id(x, z, fy))
		if bool(rm.blobby):
			if wg != wall_g:
				_seam_paint(rm, wg, wp)
			return
		var top := int(hi.y)
		var cg := ceil_g if natural else wg
		var ways: Array[PackedFloat32Array] = []
		if String(rm.shape) in ["round", "tower", "octagon"]:
			ways = _arc_of(rm)
		for x in range(lo.x - 1, hi.x + 1):
			for z in range(lo.z - 1, hi.z + 1):
				if inside(rm, x, z) and air(x, fy, z):
					var cy := top - int(rm.vault)
					if int(rm.vault) > 0:
						cy = top - int(rm.vault)
						while cy < size.y - 1 and air(x, cy, z):
							cy += 1
					if solid(x, cy, z):
						put_id(x, cy, z, pal.ppick(cg, x, cy, z, 4.0) if wp in ["rough", "dirt"] else vault_id(x, cy, z, wg, "cobble" if wp != "plaster" else "plaster"))
					continue
				var face := false
				var u := x
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if inside(rm, x + d.x, z + d.y) and air(x + d.x, fy + 1, z + d.y):
						face = true
						u = z if d.x != 0 else x
						break
				if not face:
					continue
				# Round a curve the stones are counted along the arc: on x or z they broke at every step of it, into ribs.
				var uf := 0.0
				var wide := 1.0
				var arc := String(rm.shape) in ["round", "tower", "octagon"] and (_coursed(wp) or wp == "brick")
				var bay := arc and wp != "brick"
				if arc:
					var turn := (atan2(float(z) + 0.5 - (lo.z + hi.z) * 0.5, float(x) + 0.5 - (lo.x + hi.x) * 0.5) + PI) / TAU * float(ARC_N)
					var ti := clampi(int(turn), 0, ARC_N - 1)
					uf = lerpf(ways[0][ti], ways[0][ti + 1], turn - float(ti))
					wide = ways[1][ti + 1]
					u = roundi(uf)
				var strip := posmod(u, 44) < 6                 # (the bays of a round room: strips of dressed stone between)
				for y in range(fy, top + 1):
					if solid(x, y, z):
						var h := y - fy
						if bay and (h < 6 or (h >= 31 and h < 34) or strip):
							put_id(x, y, z, gid(trim_g, 0 if h == 5 or h == 33 or (strip and posmod(u, 44) in [0, 5]) else 1 + int(VoxelVolume.hash3(floori(u / 14.0), h / 9, 3) * 1.99)))
						else:
							put_id(x, y, z, arc_id(y, uf, wide, wg, wp) if arc else wall_id(x, y, z, u, wg, wp))

	## On a blob room of a breach level's seam: the builder's dressed stone on the lower walls.
	func _seam_paint(rm: Dictionary, g: StringName, pat: String) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		for z in range(lo.z - 3, hi.z + 3):
			for x in range(lo.x - 3, hi.x + 3):
				if not solid(x, fy + 4, z):
					continue
				if not (air(x + 1, fy + 4, z) or air(x - 1, fy + 4, z) or air(x, fy + 4, z + 1) or air(x, fy + 4, z - 1)):
					continue
				var ht := 18 + int(VoxelVolume.value_noise(x / 8.0, z / 8.0, 5) * 16.0)
				for y in range(fy, fy + ht):
					if solid(x, y, z):
						put_id(x, y, z, wall_id(x, y, z, x + z, g, pat))

	func _skin_corridor(cb: Dictionary) -> void:
		var lo: Vector3i = cb.lo
		var hi: Vector3i = cb.hi
		var ax := int(cb.ax)
		var g := wall_g
		var pat := wall_pat
		if layer == "breach" and _edge_touches_seam(String(cb.edge)):
			g = builder_wall_g
			pat = builder_pat
		var stair := bool(cb.stair)
		var ytop := hi.y + 12
		for side: int in [0, 1]:
			for a in range(lo.x if ax == 0 else lo.z, hi.x if ax == 0 else hi.z):
				var x := a if ax == 0 else (lo.x - 1 if side == 0 else hi.x)
				var z := (lo.z - 1 if side == 0 else hi.z) if ax == 0 else a
				var inx := x if ax == 0 else (lo.x if side == 0 else hi.x - 1)
				var inz := (lo.z if side == 0 else hi.z - 1) if ax == 0 else z
				for y in range(lo.y - 4, ytop):
					if solid(x, y, z) and air(inx, y, inz):
						put_id(x, y, z, wall_id(x, y, z, a, g, pat))
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				var y := lo.y
				if stair:
					y = lo.y - 1
					while y < ytop and solid(x, y, z):
						y += 1
				if not air(x, y, z):
					continue
				if not stair and vol.get_voxel(x, y - 1, z) == rock_id:
					put_id(x, y - 1, z, floor_id(x, z, y))
				var cy := maxi(y + 1, hi.y - 2)
				while cy < ytop and air(x, cy, z):
					cy += 1
				if cy < ytop:
					put_id(x, cy, z, pal.ppick(ceil_g, x, cy, z, 4.0) if natural or style == "drift" else vault_id(x, cy, z, g, "cobble" if pat != "brick" else "brick"))

	func _edge_touches_seam(eid: String) -> bool:
		for e: Dictionary in edges:
			if String(e.id) == eid:
				for rid: String in [String(e.a), String(e.b)]:
					if rooms.has(rid) and int((rooms[rid].r as Dictionary).get("depth", 9)) <= 0:
						return true
		return false

	# ------------------------------------------------------------------------------------------ placement helpers

	## Nothing stands on a room's lanes, on another prop, or on the floor it is fought on (rm.clear, DungeonSpace).
	func _rect_free(rm: Dictionary, r: Rect2i) -> bool:
		var cr := int(rm.get("clear", 0))
		if cr > 0:
			var c: Vector2i = rm.c
			var dx := maxi(0, maxi(r.position.x - c.x, c.x - (r.end.x - 1)))
			var dz := maxi(0, maxi(r.position.y - c.y, c.y - (r.end.y - 1)))
			if dx * dx + dz * dz < cr * cr:
				return false
		for ln: Rect2i in rm.lanes:
			if ln.intersects(r):
				return false
		for pr: Rect2i in rm.props:
			if pr.intersects(r):
				return false
		return true

	## True when column (x, z) is on one of the room's lanes.
	func _foot_lane(rm: Dictionary, x: int, z: int) -> bool:
		for ln: Rect2i in rm.lanes:
			if ln.has_point(Vector2i(x, z)):
				return true
		return false

	func floor_ok(rm: Dictionary, x: int, z: int, ht: int) -> bool:
		var fy := int(rm.fy)
		if not inside(rm, x, z):
			return false
		return air(x, fy, z) and solid(x, fy - 1, z) and air(x, fy + ht, z)

	func _foot_ok(rm: Dictionary, r: Rect2i, ht: int) -> bool:
		var e := r.end - Vector2i.ONE
		for p: Vector2i in [r.position, Vector2i(e.x, r.position.y), Vector2i(r.position.x, e.y), e, r.get_center()]:
			if not floor_ok(rm, p.x, p.y, ht):
				return false
		return true

	## A free floor rectangle (sx x sz, ht tall) in room `rm`: against a wall when `at_wall`, anywhere off the lanes
	## otherwise. Returns its corner at floor height, or NONE. The rectangle is recorded as taken.
	func spot(rm: Dictionary, sx: int, sz: int, ht: int, at_wall: bool, tries := 20) -> Vector3i:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		for t in tries:
			var r := Rect2i()
			if at_wall:
				var side := R.i(0, 3)
				var dvec: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][side]
				var tan := Vector2i(dvec.y, dvec.x)
				var span := int(rm.hz) if dvec.x != 0 else int(rm.hx)
				var off := int(round((R.f() * 2.0 - 1.0) * float(span) * 0.75))
				var maxd := int(rm.hx) if dvec.x != 0 else int(rm.hz)
				var ok := false
				for d in range(maxd, PLAZA - 1, -1):
					var px := c.x + dvec.x * d + tan.x * off
					var pz := c.y + dvec.y * d + tan.y * off
					var rr := Rect2i(px - sx / 2, pz - sz / 2, sx, sz)
					if dvec.x > 0:
						rr.position.x = px - sx + 1
					elif dvec.x < 0:
						rr.position.x = px
					if dvec.y > 0:
						rr.position.y = pz - sz + 1
					elif dvec.y < 0:
						rr.position.y = pz
					if _foot_ok(rm, rr, ht):
						r = rr
						ok = true
						break
				if not ok:
					continue
			else:
				var x := R.i(lo.x + 2, maxi(lo.x + 2, hi.x - 2 - sx))
				var z := R.i(lo.z + 2, maxi(lo.z + 2, hi.z - 2 - sz))
				r = Rect2i(x, z, sx, sz)
				if not _foot_ok(rm, r, ht):
					continue
			if not _rect_free(rm, r.grow(1)):
				continue
			(rm.props as Array).append(r)
			return Vector3i(r.position.x, fy, r.position.y)
		return NONE

	## An annex cut beside the room through a wall (rock only, inside the volume margin): `along` along the wall,
	## `depth` out from it. Carves it at floor height (HEAD + 8 high) with a throat to the room's centre. Returns
	## the annex rectangle, or an empty one.
	func annex(rm: Dictionary, along: int, depth: int) -> Rect2i:
		var steps: Rect2i = (rm.steps.rect as Rect2i).grow(12) if rm.has("steps") else Rect2i()
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		var order := R.shuffled([0, 1, 2, 3])
		for free: bool in [true, false]:                 # first where the throat meets nothing that stands in the room: it went through a stair once
			for side: int in order:
				for off: int in [0, -1, 1, -2, 2]:
					var r := Rect2i()
					var shift := off * along / 2
					match side:
						0: r = Rect2i(hi.x + 1, c.y - along / 2 + shift, depth, along)
						1: r = Rect2i(lo.x - 1 - depth, c.y - along / 2 + shift, depth, along)
						2: r = Rect2i(c.x - along / 2 + shift, hi.z + 1, along, depth)
						_: r = Rect2i(c.x - along / 2 + shift, lo.z - 1 - depth, along, depth)
					# the throat (20 wide on the annex's centre line) must stay inside the room's own span
					var mc := r.get_center()
					if side < 2 and (mc.y - 12 < lo.z + 2 or mc.y + 12 > hi.z - 2):
						continue
					if side >= 2 and (mc.x - 12 < lo.x + 2 or mc.x + 12 > hi.x - 2):
						continue
					if free:
						var t1 := Rect2i(mini(mc.x, c.x) - 11, mc.y - 11, absi(mc.x - c.x) + 22, 22) if side < 2 else Rect2i(mc.x - 11, mini(mc.y, c.y) - 11, 22, absi(mc.y - c.y) + 22)
						var t2 := Rect2i(c.x - 11, mini(mc.y, c.y) - 11, 22, absi(mc.y - c.y) + 22) if side < 2 else Rect2i(mini(mc.x, c.x) - 11, c.y - 11, absi(mc.x - c.x) + 22, 22)
						var met := false
						for pr: Rect2i in rm.props:
							met = met or pr.intersects(t1) or pr.intersects(t2)
						if met:
							continue
					var g := r.grow(5)
					if steps.has_area() and r.merge(Rect2i(c - Vector2i.ONE, Vector2i(2, 2))).intersects(steps):
						continue                                       # never through the steps the room is come down by
					if not all_rock(Vector3i(g.position.x, fy - 16, g.position.y), Vector3i(g.end.x, fy + HEAD + 14, g.end.y)):
						continue
					carve(Vector3i(r.position.x, fy, r.position.y), Vector3i(r.end.x, fy + HEAD + 8, r.end.y))
					# the throat from the annex mouth to the centre
					var m := r.get_center()
					var w := 20
					var mouth := Vector3i(m.x, fy, m.y)
					if side < 2:
						carve(Vector3i(mini(m.x, c.x), fy, m.y - w / 2), Vector3i(maxi(m.x, c.x) + 1, fy + HEAD + 4, m.y + w / 2))
						carve(Vector3i(c.x - w / 2, fy, mini(m.y, c.y) - w / 2), Vector3i(c.x + w / 2, fy + HEAD + 4, maxi(m.y, c.y) + w / 2))
						(rm.lanes as Array).append(Rect2i(mini(m.x, c.x), m.y - w / 2 - 2, absi(m.x - c.x) + 1, w + 4))
					else:
						carve(Vector3i(m.x - w / 2, fy, mini(m.y, c.y)), Vector3i(m.x + w / 2, fy + HEAD + 4, maxi(m.y, c.y) + 1))
						carve(Vector3i(mini(m.x, c.x) - w / 2, fy, c.y - w / 2), Vector3i(maxi(m.x, c.x) + w / 2, fy + HEAD + 4, c.y + w / 2))
						(rm.lanes as Array).append(Rect2i(m.x - w / 2 - 2, mini(m.y, c.y), w + 4, absi(m.y - c.y) + 1))
					(rm.lanes as Array).append(Rect2i(c.x - w / 2 - 2, mini(m.y, c.y) - w / 2 - 2, w + 4, absi(m.y - c.y) + w + 4))
					# floor and walls of the annex and its throat in the room's stone
					for z in range(r.position.y - 1, r.end.y + 1):
						for x in range(r.position.x - 1, r.end.x + 1):
							if air(x, fy, z):
								put_id(x, fy - 1, z, floor_id(x, z, fy))
							else:
								for y in range(fy, fy + HEAD + 9):
									if solid(x, y, z):
										put_id(x, y, z, wall_id(x, y, z, x + z, rm.wall_g, rm.wall_pat))
					_fix_floor(Vector3i(mini(m.x, c.x) - w / 2, fy, mini(m.y, c.y) - w / 2), Vector3i(maxi(m.x, c.x) + w / 2 + 1, fy, maxi(m.y, c.y) + w / 2 + 1))
					(rm.doors as Array).append({p = mouth, n = Vector3i.ZERO, w = w, h = HEAD + 4, edge = "annex", ax = 0 if side < 2 else 2, annex = true})
					return r
		return Rect2i()

	# ------------------------------------------------------------------------------------------ links

	func _links() -> void:
		var placed := {}
		var lks: Array = plan.get("links", [])
		for lk: Dictionary in lks:
			var kind := String(lk.kind)
			var id := String(lk.id)
			if int(lk.from_level) == level and rooms.has(String(lk.from_room)):
				link_points[id] = _link_struct(rooms[String(lk.from_room)], kind, true, id)
				placed[id] = true
			if int(lk.to_level) == level and rooms.has(String(lk.to_room)):
				link_points[id + "@to" if placed.has(id) else id] = _link_struct(rooms[String(lk.to_room)], kind, false, id)

	## Builds a link structure in (or beside) `rm` and returns its stand point. `down`: the departure end.
	func _link_struct(rm: Dictionary, kind: String, down: bool, id: String) -> Vector3i:
		var fy := int(rm.fy)
		var c: Vector2i = rm.c
		if kind == "drop" and down and (rm.feats as Dictionary).has("cracked_floor"):
			return _cracked_floor(rm)
		if kind == "spiral":
			var sp := _spiral(rm, id, down)
			if sp != NONE:
				return sp
		var stairy := kind in ["stair", "surface", "spiral"]
		var sx := 30 if stairy else 20
		var sz := 30 if stairy else 20
		var r := Rect2i()
		var in_annex := false
		var p := spot(rm, sx, sz, HEAD + 6, true, 30)
		if p != NONE:
			r = Rect2i(p.x, p.z, sx, sz)
		else:
			in_annex = true
			r = annex(rm, 24 if stairy else 22, 32 if stairy else 20)
			rm["_annex"] = true
			if r.size.x <= 0:
				rm.erase("_annex")
				var q := Vector3i(c.x, fy, c.y)
				_marker(q, &"dmortar")
				return q
		var pt := Vector3i(r.get_center().x, fy, r.get_center().y)
		var access := pt
		match kind:
			"stair", "surface", "spiral":
				var res: Array = _stair_down(rm, r, id) if down else _stair_up(rm, r, id, kind == "surface")
				pt = res[0]
				access = res[1]
			"shaft":
				pt = _shaft(rm, r, down)
				access = pt
			"ladder":
				pt = _ladder(rm, r, down)
				access = pt
			"drop":
				pt = _sinkhole(rm, r) if down else _rubble_mound(rm, r)
				access = pt
			"lift", "rope":
				pt = _lift(rm, r, kind == "rope")
				access = pt
			_:
				_marker(pt, &"dmortar")
		rm.erase("_annex")
		_lane_to_centre(rm, access, 14)           # (an annex's throat runs from its middle, not from the stair's foot)
		return pt

	## Records a lane from p to the centre and carves its air (a prop-free, rock-free way at floor height), never
	## through a structure already standing (link wells, stairs, shafts are props).
	func _lane_to_centre(rm: Dictionary, p: Vector3i, w: int) -> void:
		var c: Vector2i = rm.c
		var lanes: Array = rm.lanes
		# by the wall first or straight out first: the one that does not run back through what stands there
		var legs := [Rect2i(mini(p.x, c.x) - w / 2, p.z - w / 2, absi(p.x - c.x) + w, w), Rect2i(c.x - w / 2, mini(p.z, c.y) - w / 2, w, absi(p.z - c.y) + w)]
		var other := [Rect2i(p.x - w / 2, mini(p.z, c.y) - w / 2, w, absi(p.z - c.y) + w), Rect2i(mini(p.x, c.x) - w / 2, c.y - w / 2, absi(p.x - c.x) + w, w)]
		var hits := [0, 0]
		for pr: Rect2i in rm.props:
			for k in 2:
				for leg: Rect2i in ([legs, other][k] as Array):
					hits[k] = int(hits[k]) + int(leg.grow(-2).intersects(pr))
		var turned := int(hits[1]) < int(hits[0])
		if turned:
			legs = other
		lanes.append_array(legs)
		var fy := int(rm.fy)
		var hh := HEAD + 4
		var keep: Array = []
		for pr: Rect2i in rm.props:
			keep.append(pr.grow(1))
		if turned:
			_lane_strip(Rect2i(p.x - 6, mini(p.z, c.y) - 6, 13, absi(p.z - c.y) + 13), fy, hh, keep)
			_lane_strip(Rect2i(mini(p.x, c.x) - 6, c.y - 6, absi(p.x - c.x) + 13, 13), fy, hh, keep)
			return
		_lane_strip(Rect2i(mini(p.x, c.x) - 6, p.z - 6, absi(p.x - c.x) + 13, 13), fy, hh, keep)
		_lane_strip(Rect2i(c.x - 6, mini(p.z, c.y) - 6, 13, absi(p.z - c.y) + 13), fy, hh, keep)

	func _lane_strip(r: Rect2i, fy: int, hh: int, keep: Array) -> void:
		for z in range(maxi(r.position.y, 2), mini(r.end.y, size.z - 2)):
			for x in range(maxi(r.position.x, 2), mini(r.end.x, size.x - 2)):
				var skip := false
				for k: Rect2i in keep:
					if k.has_point(Vector2i(x, z)):
						skip = true
						break
				if skip:
					continue
				vol.fill_column(x, z, fy, mini(size.y - 2, fy + hh - 1), 0)
				if air(x, fy - 1, z):
					vol.fill_column(x, z, maxi(1, fy - 14), fy - 1, rock_id)
					put_id(x, fy - 1, z, trim_g_id(x, z))
				elif vol.get_voxel(x, fy - 1, z) == rock_id:
					put_id(x, fy - 1, z, floor_id(x, z, fy))

	## Makes a floor at lo.y across a strip again: fills any pit, basin or chasm under it (a causeway) and re-floors
	## bare rock.
	func _causeway(lo: Vector3i, hi: Vector3i) -> void:
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				if air(x, lo.y, z) and air(x, lo.y - 1, z):
					vol.fill_column(x, z, maxi(1, lo.y - 14), lo.y - 1, rock_id)
					put_id(x, lo.y - 1, z, trim_g_id(x, z))
				elif air(x, lo.y, z) and vol.get_voxel(x, lo.y - 1, z) == rock_id:
					put_id(x, lo.y - 1, z, floor_id(x, z, lo.y))

	func trim_g_id(x: int, z: int) -> int:
		return pal.pick(trim_g if not natural else rock_g, x, 0, z)

	## Re-floors (in the floor stone) bare rock under air at floor height y = lo.y.
	func _fix_floor(lo: Vector3i, hi: Vector3i) -> void:
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				if air(x, lo.y, z) and vol.get_voxel(x, lo.y - 1, z) == rock_id:
					put_id(x, lo.y - 1, z, floor_id(x, z, lo.y))

	func _marker(p: Vector3i, g: StringName) -> void:
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if solid(p.x + dx, p.y - 1, p.z + dz):
					put(p.x + dx, p.y - 1, p.z + dz, g)

	## The outward normal of the wall nearest rectangle `r` (away from the room centre).
	func _wall_dir(rm: Dictionary, r: Rect2i) -> Vector2i:
		var c: Vector2i = rm.c
		var d := r.get_center() - c
		if absi(d.x) * maxi(1, int(rm.hz)) >= absi(d.y) * maxi(1, int(rm.hx)):
			return Vector2i(signi(d.x) if d.x != 0 else 1, 0)
		return Vector2i(0, signi(d.y) if d.y != 0 else 1)

	## Flight geometry inside r. In the room the flight runs along the wall, its foot toward the room's centre; in
	## an annex it runs straight out from the room, its foot at the annex mouth.
	func _flight(rm: Dictionary, r: Rect2i) -> Dictionary:
		var out := _wall_dir(rm, r)
		var c: Vector2i = rm.c
		var rc := r.get_center()
		var along_x := out.y != 0
		var rev := false
		if bool(rm.get("_annex", false)):
			along_x = out.x != 0
			rev = (out.x < 0) if along_x else (out.y < 0)
		else:
			rev = (rc.x < c.x) if along_x else (rc.y < c.y)
		return {out = out, along_x = along_x, rev = rev, len = r.size.x if along_x else r.size.y, wid = r.size.y if along_x else r.size.x}

	## The xz of flight coordinates (a along the flight from its foot, b across it).
	func _fxz(r: Rect2i, F: Dictionary, a: int, b: int) -> Vector2i:
		var along_x: bool = F.along_x
		var aa := (int(F.len) - 1 - a) if bool(F.rev) else a
		return Vector2i(r.position.x + (aa if along_x else b), r.position.y + (b if along_x else aa))

	## A dark doorway (the link's far end) in the first wall met going `out` from xz p at height y.
	func _dark_door(p: Vector2i, y: int, out: Vector2i, hw: int) -> void:
		var q := p
		var k := 0
		while k < 48 and air(q.x, y + 2, q.y):
			q += out
			k += 1
		var tan := Vector2i(absi(out.y), absi(out.x))
		for t in range(-hw - 2, hw + 2):
			for yy in range(y, y + 38):
				var v := q + tan * t
				var edge := absi(t) >= hw or yy >= y + 35
				put(v.x, yy, v.y, trim_g if edge else &"dark")
				if not edge:
					put(v.x + out.x, yy, v.y + out.y, &"dark")

	## A stair rising to a landing 12 up (three treads, rise 4, going 6) and a dark way on: the up end of a link.
	## Returns [stand point on the landing, floor point at the foot].
	func _stair_up(rm: Dictionary, r: Rect2i, id: String, sky: bool) -> Array:
		var fy := int(rm.fy)
		var F := _flight(rm, r)
		var len := int(F.len)
		var wid := int(F.wid)
		var out: Vector2i = F.out
		var g := trim_g if not natural else rock_g
		var steps := 3
		var ly := fy + RISE * steps
		carve(Vector3i(r.position.x, fy, r.position.y), Vector3i(r.end.x, ly + HEAD + 6, r.end.y))
		for a in len:
			var k := mini(a / GOING, steps - 1)
			var top := fy + RISE * (k + 1)
			for b in wid:
				var q := _fxz(r, F, a, b)
				if top - 2 >= fy:
					vol.fill_column(q.x, q.y, fy, top - 2, rock_id)
				put(q.x, top - 1, q.y, g if (a % GOING == 0 or a >= steps * GOING) else rock_g)
		var lc := _fxz(r, F, (steps * GOING + len) / 2, wid / 2)
		_dark_door(lc, ly, out, 6)
		if sky:
			carve(Vector3i(r.position.x + 2, ly + HEAD, r.position.y + 2), Vector3i(r.end.x - 2, size.y - 1, r.end.y - 2))
			(anchors.sky as Array).append(Vector3(lc.x, ly, lc.y))
		var foot := _fxz(r, F, -4, wid / 2)
		var lo := _fxz(r, F, 0, 0)
		var hi := _fxz(r, F, len - 1, wid - 1)
		stairs.append({id = id + ":up", width = wid, rise = RISE, going = GOING, min_headroom = HEAD + 6,
			foot = Vector3i(foot.x, fy, foot.y), top = Vector3i(lc.x, ly, lc.y),
			lo = Vector3i(mini(lo.x, hi.x), fy, mini(lo.y, hi.y)), hi = Vector3i(maxi(lo.x, hi.x) + 1, ly + HEAD, maxi(lo.y, hi.y) + 1),
			axis = 0 if bool(F.along_x) else 2, dir = 1, spiral = false})
		(rm.props as Array).append(r.grow(1))
		return [Vector3i(lc.x, ly, lc.y), Vector3i(foot.x, fy, foot.y)]

	## A stairwell going down into the floor: three treads to a landing 12 below and a dark door: the down end.
	func _stair_down(rm: Dictionary, r: Rect2i, id: String) -> Array:
		var fy := int(rm.fy)
		var F := _flight(rm, r)
		var len := int(F.len)
		var wid := int(F.wid)
		var out: Vector2i = F.out
		var steps := 3
		var by := fy - RISE * steps
		var g := trim_g if not natural else rock_g
		carve(Vector3i(r.position.x, fy, r.position.y), Vector3i(r.end.x, fy + HEAD + 6, r.end.y))
		for a in len:
			var k := mini(a / GOING, steps - 1)
			var ty := fy - RISE * (k + 1)
			for b in range(1, wid - 1):
				var q := _fxz(r, F, a, b)
				vol.fill_column(q.x, q.y, ty, fy - 1, 0)
				put(q.x, ty - 1, q.y, g)
		# parapets (3 high, under the step) along both sides past the first tread
		for a in range(GOING, len):
			for b: int in [0, wid - 1]:
				var q := _fxz(r, F, a, b)
				for y in range(fy, fy + 3):
					put(q.x, y, q.y, g)
		var lc := _fxz(r, F, (steps * GOING + len) / 2, wid / 2)
		var endc := _fxz(r, F, len, wid / 2)
		var dirv := endc - _fxz(r, F, len - 1, wid / 2)
		var tan := Vector2i(absi(dirv.y), absi(dirv.x))
		for y in range(by, fy + 3):
			for t in range(-7, 8):
				var v := endc + tan * t
				put(v.x, y, v.y, &"dark" if absi(t) < 6 and y < fy else g)
		var top2 := _fxz(r, F, -4, wid / 2)
		var lo := _fxz(r, F, 0, 0)
		var hi := _fxz(r, F, len - 1, wid - 1)
		stairs.append({id = id + ":down", width = wid - 2, rise = RISE, going = GOING, min_headroom = HEAD + 6,
			foot = Vector3i(lc.x, by, lc.y), top = Vector3i(top2.x, fy, top2.y),
			lo = Vector3i(mini(lo.x, hi.x), by, mini(lo.y, hi.y)), hi = Vector3i(maxi(lo.x, hi.x) + 1, fy + HEAD, maxi(lo.y, hi.y) + 1),
			axis = 0 if bool(F.along_x) else 2, dir = -1, spiral = false})
		(rm.props as Array).append(r.grow(2))
		return [Vector3i(lc.x, by, lc.y), Vector3i(top2.x, fy, top2.y)]

	## A spiral stair (a newel and 30-degree treads, rise 4) climbing 24 to a landing under a stairwell shaft; the
	## arrival end is the same stair (the storeys stack).
	func _spiral(rm: Dictionary, id: String, down: bool) -> Vector3i:
		var p := spot(rm, 38, 38, HEAD + 6, false, 30)
		if p == NONE:
			p = spot(rm, 38, 38, HEAD, true, 30)
		if p == NONE:
			return NONE
		var fy := int(rm.fy)
		var cx := p.x + 19
		var cz := p.z + 19
		var nT := 6
		var g := trim_g if not natural else rock_g
		var ly := fy + RISE * nT
		var top := maxi(int(rm.top), ly + HEAD + 8)
		for dz in range(-19, 19):
			for dx in range(-19, 19):
				var d2 := dx * dx + dz * dz
				if d2 > 18 * 18:
					continue
				var x := cx + dx
				var z := cz + dz
				carve(Vector3i(x, fy, z), Vector3i(x + 1, mini(size.y - 1, top + 1), z + 1))
				if d2 <= 4:
					for y in range(fy, top + 1):
						put(x, y, z, g)
					continue
				var ang := fposmod(atan2(float(dz), float(dx)), TAU)
				var k := int(ang / (TAU / 12.0))
				var th := 0
				if k < nT:
					th = RISE * (k + 1)
				elif k < nT + 2:
					th = RISE * nT
				if th > 0:
					vol.fill_column(x, z, fy, fy + th - 2, rock_id)
					put(x, fy + th - 1, z, g if k < nT else &"dplank")
		var la := (TAU / 12.0) * (float(nT) + 1.0)
		var pt := Vector3i(cx + int(round(cos(la) * 11.0)), ly, cz + int(round(sin(la) * 11.0)))
		stairs.append({id = id + (":spiral_down" if down else ":spiral_up"), width = 16, rise = RISE, going = 5, min_headroom = HEAD,
			foot = Vector3i(cx + 11, fy, cz - 5), top = pt, lo = Vector3i(cx - 18, fy, cz - 18), hi = Vector3i(cx + 18, ly + HEAD, cz + 18),
			axis = 0, dir = 1, spiral = true})
		(rm.feats as Dictionary).erase("spiral_stair")
		_lane_to_centre(rm, Vector3i(cx + 14, fy, cz - 8), 10)
		return pt

	func _shaft(rm: Dictionary, r: Rect2i, down: bool) -> Vector3i:
		var fy := int(rm.fy)
		var out := _wall_dir(rm, r)
		var c := r.get_center()
		var s := Rect2i(c.x - 5 + out.x * 3, c.y - 5 + out.y * 3, 10, 10)
		if down:
			carve(Vector3i(s.position.x, 2, s.position.y), Vector3i(s.end.x, fy, s.end.y))
		else:
			carve(Vector3i(s.position.x, fy + HEAD, s.position.y), Vector3i(s.end.x, size.y - 1, s.end.y))
		for cn: Vector2i in [s.position - Vector2i.ONE, Vector2i(s.end.x, s.position.y - 1), Vector2i(s.position.x - 1, s.end.y), s.end]:
			for y in range(fy, fy + HEAD + 2):
				put(cn.x, y, cn.y, &"dtimber")
		for x in range(s.position.x - 1, s.end.x + 1):
			put(x, fy + HEAD + 2, s.position.y - 1, &"dtimber")
			put(x, fy + HEAD + 2, s.end.y, &"dtimber")
		for y in range(fy + 2, fy + HEAD + 2):
			put(c.x + out.x * 3, y, c.y + out.y * 3, &"rope")
		return Vector3i(c.x - out.x * 8, fy, c.y - out.y * 8)

	func _ladder(rm: Dictionary, r: Rect2i, down: bool) -> Vector3i:
		var fy := int(rm.fy)
		var out := _wall_dir(rm, r)
		var c := r.get_center()
		var s := Rect2i(c.x - 4 + out.x * 5, c.y - 4 + out.y * 5, 8, 8)
		if down:
			carve(Vector3i(s.position.x, fy - 20, s.position.y), Vector3i(s.end.x, fy, s.end.y))
			for x in range(s.position.x - 1, s.end.x + 1):
				for z in range(s.position.y - 1, s.end.y + 1):
					if not s.has_point(Vector2i(x, z)) and solid(x, fy - 1, z):
						put(x, fy - 1, z, &"iron")
		else:
			carve(Vector3i(s.position.x, fy + HEAD, s.position.y), Vector3i(s.end.x, size.y - 1, s.end.y))
		var wx := (s.position.x + (s.size.x if out.x > 0 else -1)) if out.x != 0 else c.x + out.x * 5
		var wz := (s.position.y + (s.size.y if out.y > 0 else -1)) if out.y != 0 else c.y + out.y * 5
		var y0 := fy - 20 if down else fy + 4
		var y1 := fy if down else mini(size.y - 2, fy + 90)
		for y in range(y0, y1, 4):
			for q in range(-2, 3):
				var x := wx - out.x if out.x != 0 else wx + q
				var z := wz - out.y if out.y != 0 else wz + q
				if air(x, y, z):
					put(x, y, z, &"iron")
		return Vector3i(c.x - out.x * 7, fy, c.y - out.y * 7)

	func _sinkhole(rm: Dictionary, r: Rect2i) -> Vector3i:
		var fy := int(rm.fy)
		var out := _wall_dir(rm, r)
		var c := r.get_center()
		var hx := c.x + out.x * 3
		var hz := c.y + out.y * 3
		for dz in range(-10, 11):
			for dx in range(-10, 11):
				var rr := 7.0 + VoxelVolume.value_noise((hx + dx) / 3.0, (hz + dz) / 3.0, 11) * 2.5
				var d2 := float(dx * dx + dz * dz)
				if d2 <= rr * rr:
					vol.fill_column(hx + dx, hz + dz, 2, fy - 1, 0)
				elif d2 <= (rr + 2.0) * (rr + 2.0) and solid(hx + dx, fy - 1, hz + dz):
					put(hx + dx, fy - 1, hz + dz, &"dmortar")
		return Vector3i(c.x - out.x * 8, fy, c.y - out.y * 8)

	func _rubble_mound(rm: Dictionary, r: Rect2i) -> Vector3i:
		var fy := int(rm.fy)
		var out := _wall_dir(rm, r)
		var c := r.get_center()
		var mc := Vector3(c.x + out.x * 4, fy, c.y + out.y * 4)
		carve(Vector3i(int(mc.x) - 5, fy + HEAD, int(mc.z) - 5), Vector3i(int(mc.x) + 5, size.y - 1, int(mc.z) + 5))
		vol.fill_cone(mc, 9.0, 8.0, 1.0, ids(rock_g), 0.4, c.x + c.y, true)
		(anchors.sky as Array).append(Vector3(mc.x, fy, mc.z))
		return Vector3i(c.x - out.x * 8, fy, c.y - out.y * 8)

	func _lift(rm: Dictionary, r: Rect2i, rope: bool) -> Vector3i:
		var fy := int(rm.fy)
		var out := _wall_dir(rm, r)
		var c := r.get_center()
		var s := Rect2i(c.x - 6 + out.x * 3, c.y - 6 + out.y * 3, 12, 12)
		var sky := _sky_over(rm, s)
		carve(Vector3i(s.position.x, fy + HEAD, s.position.y), Vector3i(s.end.x, sky, s.end.y))
		if not rope:
			for z in range(s.position.y, s.end.y):
				for x in range(s.position.x, s.end.x):
					put(x, fy - 1, z, &"iron" if (x + z) % 3 == 0 else &"dplank")
			for cn: Vector2i in [s.position, Vector2i(s.end.x - 1, s.position.y), Vector2i(s.position.x, s.end.y - 1), s.end - Vector2i.ONE]:
				for y in range(fy, fy + HEAD):
					put(cn.x, y, cn.y, &"iron")
			for y in range(fy + HEAD, sky):
				put(c.x + out.x * 3, y, c.y + out.y * 3, &"iron")
		else:
			for y in range(fy + 8, sky):
				put(c.x + out.x * 3, y, c.y + out.y * 3, &"rope")
		return Vector3i(c.x - out.x * 6, fy, c.y - out.y * 6)

	## How high a shaft over `s` may go: the top of the level, or under the floor of a room that lies above it.
	func _sky_over(rm: Dictionary, s: Rect2i) -> int:
		var top := size.y - 1
		for id: String in room_ids:
			var o: Dictionary = rooms[id]
			var ol: Vector3i = o.lo
			var oh: Vector3i = o.hi
			if ol.y > int(rm.fy) + HEAD and Rect2i(ol.x, ol.z, oh.x - ol.x, oh.z - ol.z).grow(6).intersects(s):
				top = mini(top, ol.y - 8)
		return maxi(top, int(rm.fy) + HEAD)

	## An opening one room is seen through from another (a level laid out by hand, `L.views`). kind "well": a walled
	## shaft in the floor of the room it is looked down from, a kerb round it and a grate in it; a way that crosses
	## it lower down goes over on a railed plank deck. "window": a hole through the rock, a sill and bars at the wall of
	## the room it is looked out of (its floor may fall away behind them). Bars keep bodies out (a body is 9 across),
	## never the eye.
	func _view(v: Dictionary) -> void:
		if not rooms.has(String(v.from)):
			return
		var lo: Vector3i = v.lo
		var hi: Vector3i = v.hi
		var from: Dictionary = rooms[String(v.from)]
		var fy := int(from.fy)
		var g := trim_g if not natural else rock_g
		var gap := 7
		if String(v.kind) == "well":
			carve(lo, Vector3i(hi.x, fy + 2, hi.z))
			for y in range(lo.y, fy):                              # its walls, in the room's own stone
				for x in range(lo.x - 1, hi.x + 1):
					for z in range(lo.z - 1, hi.z + 1):
						if (x < lo.x or x >= hi.x or z < lo.z or z >= hi.z) and solid(x, y, z):
							put_id(x, y, z, wall_id(x, y, z, x + z, from.wall_g, from.wall_pat))
			for z in range(lo.z - 3, hi.z + 3):
				for x in range(lo.x - 3, hi.x + 3):
					if x >= lo.x and x < hi.x and z >= lo.z and z < hi.z:
						if posmod(x - lo.x, gap) == 0 or posmod(z - lo.z, gap) == 0:
							put(x, fy - 1, z, &"rust")
						continue
					for y in range(fy, fy + 9):
						put(x, y, z, g)
			for cb: Dictionary in corr_boxes:
				var clo: Vector3i = cb.lo
				var chi: Vector3i = cb.hi
				if clo.y >= lo.y + 4 and clo.y < fy - 30 and clo.x < hi.x and chi.x > lo.x and clo.z < hi.z and chi.z > lo.z:
					_deck(lo, hi, clo, chi, int(cb.ax))
			return
		var along_x := (lo.x + hi.x) / 2 < (from.lo as Vector3i).x or (lo.x + hi.x) / 2 > (from.hi as Vector3i).x
		carve(lo, hi)
		var m := 0
		if along_x:
			m = (from.hi as Vector3i).x if (lo.x + hi.x) / 2 > int(from.c.x) else (from.lo as Vector3i).x - 2
		else:
			m = (from.hi as Vector3i).z if (lo.z + hi.z) / 2 > int(from.c.y) else (from.lo as Vector3i).z - 2
		var s0 := lo.z if along_x else lo.x
		var s1 := hi.z if along_x else hi.x
		for y in range(lo.y, hi.y):
			for s in range(s0, s1):
				var sill := y < fy + 7
				if not sill and posmod(s - s0, gap) != 0 and y != (fy + hi.y) / 2:
					continue
				for d in (4 if sill else 1):
					var q := Vector3i(m + d - (1 if sill else 0), y, s) if along_x else Vector3i(s, y, m + d - (1 if sill else 0))
					put(q.x, q.y, q.z, g if sill else &"rust")

	## A plank deck with rope rails where the way [clo, chi) crosses the well [lo, hi). A rail stands where the deck falls away,
	## a voxel beside the way; where the well begins within the way there is floor beyond the deck, and no rail in the walk.
	func _deck(lo: Vector3i, hi: Vector3i, clo: Vector3i, chi: Vector3i, ax: int) -> void:
		var x0 := maxi(lo.x, clo.x)
		var x1 := mini(hi.x, chi.x)
		var z0 := maxi(lo.z, clo.z)
		var z1 := mini(hi.z, chi.z)
		var low := clo.z > lo.z if ax == 0 else clo.x > lo.x
		var high := chi.z < hi.z if ax == 0 else chi.x < hi.x
		if ax == 0:
			z0 -= int(low)
			z1 += int(high)
		else:
			x0 -= int(low)
			x1 += int(high)
		for z in range(z0, z1):
			for x in range(x0, x1):
				put(x, clo.y - 1, z, &"dplank")
				put(x, clo.y - 2, z, &"dtimber")
				var side := ((low and z == z0) or (high and z == z1 - 1)) if ax == 0 else ((low and x == x0) or (high and x == x1 - 1))
				if side:
					put(x, clo.y + 9, z, &"rope")
					var ends := (x == x0 or x == x1 - 1) if ax == 0 else (z == z0 or z == z1 - 1)      # (the rope is tied at both ends)
					for y in range(clo.y, clo.y + (10 if ends or posmod(x + z, 8) == 0 else 4)):
						put(x, y, z, &"dtimber")

	func _cracked_floor(rm: Dictionary) -> Vector3i:
		var p := spot(rm, 16, 16, HEAD, false, 30)
		var fy := int(rm.fy)
		var c: Vector2i = rm.c
		var q := Vector3i(c.x, fy, c.y) if p == NONE else Vector3i(p.x + 8, fy, p.z + 8)
		for dz in range(-8, 9):
			for dx in range(-8, 9):
				var d2 := dx * dx + dz * dz
				var crack := dx == dz or dx == -dz / 2 or (d2 > 42 and d2 < 56)
				if crack and solid(q.x + dx, fy - 1, q.z + dz) and air(q.x + dx, fy, q.z + dz):
					put(q.x + dx, fy - 1, q.z + dz, &"dmortar")
		_lane_to_centre(rm, q, 12)
		return q

	# ------------------------------------------------------------------------------------------ style architecture

	## A plinth of great stones, a moulded string course at shoulder height, and pilasters between: a square room's walls
	## stand in bays. Off the lanes and off the floor that is fought on; in front of the wall, never through a door.
	func _wall_bays(rm: Dictionary) -> void:
		if not rm.has("laid") or int(rm.hx) < 24 or int(rm.hz) < 24:
			return
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		for side in 4:
			var along_x := side < 2
			var w: int = [lo.z - 1, hi.z, lo.x - 1, hi.x][side]
			var out := 1 if side in [0, 2] else -1
			var a0 := lo.x if along_x else lo.z
			var a1 := hi.x if along_x else hi.z
			for a in range(a0, a1):
				for band: Array in [[0, 6, 14], [31, 34, 1 << 20]]:
					for y in range(fy + int(band[0]), fy + int(band[1])):
						var x := a if along_x else w
						var z := w if along_x else a
						if not solid(x, y, z) or not air(x + (0 if along_x else out), y, z + (out if along_x else 0)):
							continue
						var joint := posmod(a, int(band[2])) == 0 or y == fy + int(band[1]) - 1
						put_id(x, y, z, gid(trim_g, 0 if joint else 1 + int(VoxelVolume.hash3(floori(float(a) / 14.0), int(band[0]), w) * 1.99)))
			# pilasters: five wide, two deep, a base and a capital
			var n := maxi(2, (a1 - a0) / 38)
			for k in range(1, n):
				var c := a0 + (a1 - a0) * k / n
				var fp := Rect2i(c - 3, w + (1 if out > 0 else -3), 7, 3) if along_x else Rect2i(w + (1 if out > 0 else -3), c - 3, 3, 7)
				if not _rect_free(rm, fp):
					continue
				var top := fy
				var px := c if along_x else w + out
				var pz := w + out if along_x else c
				while top < size.y - 3 and air(px, top, pz):
					top += 1
				if top - fy < 30:
					continue
				for y in range(fy, top):
					var foot := y < fy + 5 or y >= top - 4
					for d in range(1, 4 if foot else 3):
						for u in range(-3 if foot else -2, 4 if foot else 3):
							var x := c + u if along_x else w + out * d
							var z := w + out * d if along_x else c + u
							if air(x, y, z):
								put_id(x, y, z, gid(trim_g, 0) if absi(u) == 2 and not foot else wall_id(x, y, z, c + u, rm.wall_g, "ashlar"))
				(rm.props as Array).append(fp)

	func _style_pass() -> void:
		if style in ["great_halls", "concentric"] and not natural:
			for id: String in room_ids:
				_wall_bays(rooms[id])
		match style:
			"axial": _style_axial()
			"lattice": _style_lattice()
			"organic", "terraced", "hollow_stone": _style_organic()
			"drift": _style_drift()
			"compound": _style_compound()
			"concentric": _style_concentric()
			"great_halls": _style_great_halls()
			"stepped_mount": _style_mount()
			"stack": _style_stack()
			"channel_grid": _style_channel()
			"burrow", "rootwork": _style_burrow()
			"den": _style_den()
		if runes:
			for id: String in room_ids:
				_rune_band(rooms[id])

	## Barrow: burial niches in the walls of the processional halls and the chambers off them.
	func _style_axial() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if String(rm.role) in ["hall", "boss", "set_piece"] or String(rm.shape) == "hall":
				_niches(rm, 13, 11, 8, true)
			else:
				_niches(rm, 18, 9, 7, false)
		for cb: Dictionary in corr_boxes:
			if not bool(cb.stair):
				_corridor_niches(cb, 16, 9, 1)

	## Catacomb: every wall a lattice of loculi, three rows high.
	func _style_lattice() -> void:
		for id: String in room_ids:
			_niches(rooms[id], 9, 6, 6, false, 3)
		for cb: Dictionary in corr_boxes:
			if not bool(cb.stair):
				_corridor_niches(cb, 9, 6, 3)

	## Niches cut into the walls of a rect-ish room: `pitch` apart, `nw` wide, `nh` high, `rows` rows.
	func _niches(rm: Dictionary, pitch: int, nw: int, nh: int, bodies: bool, rows := 1) -> void:
		if bool(rm.blobby) or String(rm.shape) in ["round", "chasm", "tower"]:
			return
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var depth := 6
		for side in 4:
			var along_x := side < 2
			var a0 := (lo.x if along_x else lo.z) + 5
			var a1 := (hi.x if along_x else hi.z) - 5
			var wpos := (lo.z - 1 if side == 0 else hi.z) if along_x else (lo.x - 1 if side == 2 else hi.x)
			var outd := (-1 if side == 0 else 1) if along_x else (-1 if side == 2 else 1)
			var a := a0
			while a + nw <= a1:
				var probe := Rect2i(a - 2, wpos - 9, nw + 4, 19) if along_x else Rect2i(wpos - 9, a - 2, 19, nw + 4)
				var blocked := false
				for ln: Rect2i in rm.lanes:
					if ln.intersects(probe):
						blocked = true
						break
				for pr: Rect2i in rm.props:
					if pr.intersects(probe):
						blocked = true
						break
				if not blocked:
					for row in rows:
						var y0 := fy + 6 + row * (nh + 5)
						if y0 + nh > int(hi.y) - int(rm.vault) - 4:
							break
						var x_in := a + nw / 2 if along_x else wpos - outd
						var z_in := wpos - outd if along_x else a + nw / 2
						if not air(x_in, y0, z_in) or not solid(x_in + (0 if along_x else outd), y0, z_in + (outd if along_x else 0)):
							continue
						_niche_cut(along_x, a, wpos, outd, y0, nw, nh, depth, bodies, side + row * 4)
				a += pitch

	func _niche_cut(along_x: bool, a: int, wpos: int, outd: int, y0: int, nw: int, nh: int, depth: int, bodies: bool, salt: int) -> void:
		# only into solid rock: never into a doorway, a corridor or another space behind the wall
		for d in range(0, depth + 2):
			for u in range(-1, nw + 1, 2):
				for y: int in [y0 - 1, y0 + nh / 2, y0 + nh]:
					var x0 := (a + u) if along_x else (wpos + outd * d)
					var z0 := (wpos + outd * d) if along_x else (a + u)
					if not solid(x0, y, z0):
						return
		for d in depth:
			for u in nw:
				var x := (a + u) if along_x else (wpos + outd * d)
				var z := (wpos + outd * d) if along_x else (a + u)
				vol.fill_column(x, z, y0, y0 + nh - 1, 0)
		for u in range(-1, nw + 1):
			for d in range(0, depth + 1):
				var x := (a + u) if along_x else (wpos + outd * d)
				var z := (wpos + outd * d) if along_x else (a + u)
				if solid(x, y0 - 1, z):
					put(x, y0 - 1, z, trim_g)
				if solid(x, y0 + nh, z):
					put(x, y0 + nh, z, trim_g)
		var hv := VoxelVolume.hash3(a, y0, salt)
		if hv < (0.75 if bodies else 0.5):
			var bx := (a + nw / 2) if along_x else (wpos + outd * 3)
			var bz := (wpos + outd * 3) if along_x else (a + nw / 2)
			if bodies and nw >= 9:
				for u in range(-3, 4):
					put(bx + (u if along_x else 0), y0, bz + (0 if along_x else u), &"rag" if absi(u) < 3 else &"bone")
				put(bx + (-4 if along_x else 0), y0, bz + (0 if along_x else -4), &"bone", 2)
				put(bx + (-4 if along_x else 0), y0 + 1, bz + (0 if along_x else -4), &"bone", 2)
			else:
				put(bx, y0, bz, &"bone", 2)
				put(bx + (1 if along_x else 0), y0, bz + (0 if along_x else 1), &"bone", 1)
				put(bx, y0 + 1, bz, &"bone", 2)

	func _corridor_niches(cb: Dictionary, pitch: int, nw: int, rows: int) -> void:
		var lo: Vector3i = cb.lo
		var hi: Vector3i = cb.hi
		var ax := int(cb.ax)
		var len := (hi.x - lo.x) if ax == 0 else (hi.z - lo.z)
		if len < 26:
			return
		for side: int in [0, 1]:
			var a := 8
			while a + nw < len - 8:
				for row in rows:
					var y0 := lo.y + 5 + row * 10
					var along_x := ax == 0
					var wpos := ((lo.z - 1) if side == 0 else hi.z) if along_x else ((lo.x - 1) if side == 0 else hi.x)
					var outd := -1 if side == 0 else 1
					var x_in := (lo.x + a + nw / 2) if along_x else (wpos - outd)
					var z_in := (wpos - outd) if along_x else (lo.z + a + nw / 2)
					if not air(x_in, y0, z_in):
						continue
					_niche_cut(along_x, (lo.x if along_x else lo.z) + a, wpos, outd, y0, nw, 6, 4, false, side + row * 2)
				a += pitch

	func _style_organic() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			_stalactites(rm, 3 + int(rm.hx) * int(rm.hz) / 500)
			if not (rm.feats as Dictionary).has("stalagmites") and VoxelVolume.hash3(int(rm.c.x), int(rm.fy), 3) < 0.5:
				_stalagmites(rm, 2 + int(rm.hx) * int(rm.hz) / 900)

	func _stalactites(rm: Dictionary, n: int) -> void:
		var fy := int(rm.fy)
		for i in n:
			var x := R.i(int(rm.lo.x) + 4, int(rm.hi.x) - 4)
			var z := R.i(int(rm.lo.z) + 4, int(rm.hi.z) - 4)
			if not air(x, fy + HEAD + 6, z):
				continue
			var y := fy + HEAD + 6
			while y < size.y - 2 and air(x, y, z):
				y += 1
			if y >= size.y - 2:
				continue
			var ln := mini(4 + R.i(0, 10), y - fy - (_hung(rm) + 3 if _on_fight(rm, x, z) else HEAD + 5))
			if ln < 3:
				continue
			vol.fill_taper(Vector3(x + 0.5, y + 1, z + 0.5), Vector3(x + 0.5, y - ln, z + 0.5), 2.5, 0.4, ids(wall_g if wall_g != &"ddirt" else rock_g), x + z, true)

	func _stalagmites(rm: Dictionary, n: int) -> void:
		for i in n:
			var p := spot(rm, 7, 7, 24, false, 10)
			if p == NONE:
				continue
			var h := 8 + R.i(0, 14)
			vol.fill_cone(Vector3(p.x + 3.5, p.y, p.z + 3.5), float(h), 3.2, 0.5, ids(rock_g), 0.3, p.x + p.z, true)

	## Mine: timber frames every bay along every corridor and the rooms, rails down the long runs.
	func _style_drift() -> void:
		for cb: Dictionary in corr_boxes:
			if bool(cb.stair):
				continue
			_frames(cb.lo, cb.hi, int(cb.ax), 16, {}, corr_boxes.filter(func(o: Dictionary) -> bool: return String(o.edge) == String(cb.edge) and int(o.ax) != int(cb.ax)))
			var lo: Vector3i = cb.lo
			var hi: Vector3i = cb.hi
			if maxi(hi.x - lo.x, hi.z - lo.z) > 40:
				_rails(lo, hi, int(cb.ax))
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if String(rm.shape) == "rect":
				var ax := 0 if int(rm.hx) >= int(rm.hz) else 2
				_frames(rm.lo, Vector3i(rm.hi.x, mini(int(rm.hi.y), int(rm.fy) + 44), rm.hi.z), ax, 20, rm)

	## `bends`: the same way's runs across this one; where they meet no frame stands (its posts would close the other).
	func _frames(lo: Vector3i, hi: Vector3i, ax: int, bay: int, rm: Dictionary = {}, bends: Array = []) -> void:
		var len := (hi.x - lo.x) if ax == 0 else (hi.z - lo.z)
		var a := bay / 2
		var fy := lo.y
		var c0 := lo.z if ax == 0 else lo.x
		var c1 := (hi.z if ax == 0 else hi.x) - 1
		while a < len - 2:
			var u := (lo.x if ax == 0 else lo.z) + a
			var cm := (c0 + c1) / 2
			var px := u if ax == 0 else cm
			var pz := cm if ax == 0 else u
			var in_bend := bends.any(func(o: Dictionary) -> bool: return px >= int(o.lo.x) - 2 and px < int(o.hi.x) + 2 and pz >= int(o.lo.z) - 2 and pz < int(o.hi.z) + 2)
			if in_bend or not air(px, fy, pz):
				a += bay
				continue
			var top := fy
			var most := hi.y + 12 if rm.is_empty() else size.y - 2      # (a room's beams lie under its roof however high that was raised)
			while top < most and air(px, top, pz):
				top += 1
			if top - fy < HEAD + 3 or (not rm.is_empty() and top >= most):      # (or open to the sky)
				a += bay
				continue
			# find the walls across at this bay
			# in a room the posts stand inside its own walls (never out in a doorway's corridor)
			var reach := 0 if not rm.is_empty() else 3
			var w0 := cm
			while w0 > c0 - reach and air(u if ax == 0 else w0 - 1, fy + 2, w0 - 1 if ax == 0 else u):
				w0 -= 1
			var w1 := cm
			while w1 < c1 + reach and air(u if ax == 0 else w1 + 1, fy + 2, w1 + 1 if ax == 0 else u):
				w1 += 1
			if rm.is_empty() and w1 - w0 < c1 - c0:      # a bend, where another frame's post stands across: none here
				a += bay
				continue
			for t in 2:
				for side: int in [w0, w0 + 1, w1 - 1, w1]:
					var x := (u + t) if ax == 0 else side
					var z := side if ax == 0 else (u + t)
					if not rm.is_empty() and not _rect_free(rm, Rect2i(x - 1, z - 1, 3, 3)):
						continue
					for y in range(fy, top - 3):
						if air(x, y, z):
							put(x, y, z, &"dtimber")
				for cc in range(w0, w1 + 1):
					var x2 := (u + t) if ax == 0 else cc
					var z2 := cc if ax == 0 else (u + t)
					for y in range(top - 3, top):
						if air(x2, y, z2):
							put(x2, y, z2, &"dtimber")
			a += bay

	func _rails(lo: Vector3i, hi: Vector3i, ax: int) -> void:
		var c := ((lo.z + hi.z) / 2) if ax == 0 else ((lo.x + hi.x) / 2)
		for a in range(lo.x if ax == 0 else lo.z, hi.x if ax == 0 else hi.z):
			for off in range(-4, 5):
				var x := a if ax == 0 else c + off
				var z := c + off if ax == 0 else a
				if not (solid(x, lo.y - 1, z) and air(x, lo.y, z)):
					continue
				if absi(off) == 3:
					put(x, lo.y - 1, z, &"iron")
				elif posmod(a, 3) == 0:
					put(x, lo.y - 1, z, &"dtimber", 0)

	## Ruined compound: open yards, collapsed roof bays with light and rubble, patched walls.
	func _style_compound() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if (rm.feats as Dictionary).has("open_sky"):
				var lo: Vector3i = rm.lo
				var hi: Vector3i = rm.hi
				carve(Vector3i(lo.x + 4, int(rm.top) - int(rm.vault) - 2, lo.z + 4), Vector3i(hi.x - 4, size.y - 1, hi.z - 4))
				(anchors.sky as Array).append(Vector3(rm.c.x, rm.fy, rm.c.y))
			elif VoxelVolume.hash3(int(rm.c.x), int(rm.c.y), 9) < 0.4:
				var p := spot(rm, 14, 14, HEAD + 6, true, 12)
				if p != NONE:
					carve(Vector3i(p.x + 2, int(rm.fy) + HEAD, p.z + 2), Vector3i(p.x + 12, _sky_over(rm, Rect2i(p.x + 2, p.z + 2, 10, 10)), p.z + 12))
					vol.fill_cone(Vector3(p.x + 7, p.y, p.z + 7), 10.0, 7.0, 1.5, ids(wall_g), 0.5, p.x, true)
					(anchors.sky as Array).append(Vector3(p.x + 7, p.y, p.z + 7))
			_wall_patches(rm, &"dcobble" if wall_g != &"dcobble" else &"drock", 3)

	func _wall_patches(rm: Dictionary, g: StringName, n: int) -> void:
		var fy := int(rm.fy)
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		for i in n:
			var side := R.i(0, 3)
			var w := 6 + R.i(0, 10)
			var h := 6 + R.i(0, 14)
			var a := R.i(0, 1000)
			var y0 := fy + R.i(0, 20)
			for u in w:
				for y in range(y0, y0 + h):
					var x := 0
					var z := 0
					match side:
						0:
							x = lo.x + posmod(a, maxi(1, hi.x - lo.x)) + u
							z = lo.z - 1
						1:
							x = lo.x + posmod(a, maxi(1, hi.x - lo.x)) + u
							z = hi.z
						2:
							x = lo.x - 1
							z = lo.z + posmod(a, maxi(1, hi.z - lo.z)) + u
						_:
							x = hi.x
							z = lo.z + posmod(a, maxi(1, hi.z - lo.z)) + u
					if solid(x, y, z):
						put(x, y, z, g)

	## Temple: a colonnade inside every large room (off the lanes), tile bands.
	func _style_concentric() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if int(rm.hx) >= 22 and int(rm.hz) >= 22:
				_colonnade(rm, 8, 26)               # a body and its shoulders pass between two columns (they stood as a fence)
			_tile_band(rm)

	func _colonnade(rm: Dictionary, inset: int, pitch: int) -> void:
		var c: Vector2i = rm.c
		var hx := int(rm.hx) - inset
		var hz := int(rm.hz) - inset
		var round_room := String(rm.shape) in ["round", "octagon", "tower"]
		if round_room:
			var n := maxi(8, int(TAU * hx / pitch))
			for k in n:
				var ang := TAU * (k + 0.5) / n
				_pillar(rm, Vector2i(c.x + int(cos(ang) * hx), c.y + int(sin(ang) * hz)), 2)
			return
		var x := -hx
		while x <= hx:
			_pillar(rm, Vector2i(c.x + x, c.y - hz), 2)
			_pillar(rm, Vector2i(c.x + x, c.y + hz), 2)
			x += pitch
		var z := -hz + pitch
		while z < hz:
			_pillar(rm, Vector2i(c.x - hx, c.y + z), 2)
			_pillar(rm, Vector2i(c.x + hx, c.y + z), 2)
			z += pitch

	## A round column (radius rad) floor to ceiling with base and capital, when it is off the lanes.
	func _pillar(rm: Dictionary, p: Vector2i, rad: int) -> bool:
		var fp := Rect2i(p.x - rad - 1, p.y - rad - 1, rad * 2 + 3, rad * 2 + 3)
		if not _rect_free(rm, fp.grow(1)) or not _foot_ok(rm, fp, HEAD):
			return false
		var fy := int(rm.fy)
		var top := fy
		while top < size.y - 1 and air(p.x, top, p.y):
			top += 1
		if top >= size.y - 2:
			return false
		for dz in range(-rad - 1, rad + 2):
			for dx in range(-rad - 1, rad + 2):
				var d2 := dx * dx + dz * dz
				for y in range(fy, top):
					var cap := y < fy + 3 or y >= top - 3
					var r2 := (rad + 1) * (rad + 1) if cap else rad * rad + rad
					if d2 <= r2:
						if cap:
							put(p.x + dx, y, p.y + dz, trim_g)
						else:
							put_id(p.x + dx, y, p.y + dz, drum_id(p.x + dx, y, p.y + dz, dx + dz * 3, rm.wall_g, rm.wall_pat))
		(rm.props as Array).append(fp)
		columns.append([Vector3i(fp.position.x, fy, fp.position.y), Vector3i(fp.end.x, top, fp.end.y)])
		return true

	func _tile_band(rm: Dictionary) -> void:
		if tiles:
			_band(rm, int(rm.fy) + 14, &"rug", 2)

	func _rune_band(rm: Dictionary) -> void:
		if natural or bool(rm.blobby):
			return
		# words cut in the wall at eye height, a hand's breadth apart, lit from within: not a stripe
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var y0 := int(rm.fy) + 24
		for side in 4:
			var ax := 0 if side < 2 else 2
			var w: int = [lo.z - 1, hi.z, lo.x - 1, hi.x][side]
			var n := 1 if side in [0, 2] else -1
			for a in range(lo.x if ax == 0 else lo.z, hi.x if ax == 0 else hi.z):
				var word := posmod(a, 56)
				if word >= 24 or posmod(word, 5) > 2 or VoxelVolume.hash3(floori(a / 56.0), side, w) > 0.6:
					continue
				var glyph: Array = SiteDungeonBuilder.RUNES[int(VoxelVolume.hash3(floori(a / 5.0), side, w) * 3.99)]
				for r in 5:
					var x := a if ax == 0 else w
					var z := w if ax == 0 else a
					if String(glyph[4 - r])[posmod(word, 5)] == "#" and solid(x, y0 + r, z) and air(x + (0 if ax == 0 else n), y0 + r, z + (n if ax == 0 else 0)):
						put(x, y0 + r, z, &"srune")

	## A horizontal band of `g` on the room's walls at height y (h high).
	func _band(rm: Dictionary, y: int, g: StringName, h: int) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var e: Array = pal.get("_entries")
		for yy in range(y, y + h):
			for z in range(lo.z - 3, hi.z + 3):
				for x in range(lo.x - 3, hi.x + 3):
					if not solid(x, yy, z) or float(e[vol.get_voxel(x, yy, z)][1]) > 0.0:
						continue                  # (what hangs is no wall: painted over, creepers in a doorway turned to stone)
					if not (air(x + 1, yy, z) or air(x - 1, yy, z) or air(x, yy, z + 1) or air(x, yy, z - 1)):
						continue
					if g == &"srune" and posmod(x + z, 6) == 0:
						continue
					put(x, yy, z, g)

	## Hold: pillar rows down every hall and great room.
	func _style_great_halls() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if String(rm.shape) in ["hall", "rect", "chasm"] and (int(rm.hx) >= 22 or int(rm.hz) >= 22):
				_pillar_rows(rm)

	## Stepped mount: square piers down the long halls and a painted course round every wall.
	func _style_mount() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if String(rm.role) == "hall" and (int(rm.hx) >= 22 or int(rm.hz) >= 22) and not (rm.feats as Dictionary).has("pillar_rows"):
				_pillar_rows(rm)
			if not bool(rm.blobby):
				_band(rm, int(rm.fy) + 18, &"rug", 2)

	func _pillar_rows(rm: Dictionary) -> void:
		var along_x := int(rm.hx) >= int(rm.hz)
		var c: Vector2i = rm.c
		var half := int(rm.hx) if along_x else int(rm.hz)
		var across := (int(rm.hz) if along_x else int(rm.hx)) / 2 + 2
		var a := -half + 10
		while a <= half - 10:
			for s: int in [-1, 1]:
				_pillar(rm, Vector2i(c.x + a, c.y + s * across) if along_x else Vector2i(c.x + s * across, c.y + a), 3)
			a += 30

	## Tower: a plinth course round every storey and buttress ribs in the round rooms.
	func _style_stack() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			_band(rm, int(rm.fy), trim_g, 3)
			if String(rm.shape) in ["round", "octagon"]:
				var c: Vector2i = rm.c
				for k in 8:
					var ang := TAU * k / 8.0
					var p := Vector2i(c.x + int(cos(ang) * (int(rm.hx) - 2)), c.y + int(sin(ang) * (int(rm.hz) - 2)))
					var fp := Rect2i(p.x - 2, p.y - 2, 5, 5)
					if not _rect_free(rm, fp):
						continue
					for y in range(int(rm.fy), int(rm.top)):
						for dz in range(-1, 2):
							for dx in range(-1, 2):
								if air(p.x + dx, y, p.y + dz) and not inside(rm, p.x + dx * 4, p.y + dz * 4):
									put(p.x + dx, y, p.y + dz, trim_g)

	## Sewer: a water channel down the middle of every flat corridor with walkways both sides.
	func _style_channel() -> void:
		for cb: Dictionary in corr_boxes:
			if bool(cb.stair):
				continue
			var lo: Vector3i = cb.lo
			var hi: Vector3i = cb.hi
			var ax := int(cb.ax)
			var c := ((lo.z + hi.z) / 2) if ax == 0 else ((lo.x + hi.x) / 2)
			for a in range(lo.x if ax == 0 else lo.z, hi.x if ax == 0 else hi.z):
				for off in range(-3, 3):
					var x := a if ax == 0 else c + off
					var z := c + off if ax == 0 else a
					if air(x, lo.y, z) and solid(x, lo.y - 1, z) and solid(x, lo.y - 2, z):
						vol.set_voxel(x, lo.y - 1, z, 0)
						vol.set_voxel(x, lo.y - 2, z, 0)
						put(x, lo.y - 3, z, &"silt")
						liquid(x, lo.y - 2, z)
				for off: int in [-4, 3]:
					var x := a if ax == 0 else c + off
					var z := c + off if ax == 0 else a
					if solid(x, lo.y - 1, z) and air(x, lo.y, z):
						put(x, lo.y - 1, z, &"sashlar", 3)
		for id: String in room_ids:
			_band(rooms[id], int(rooms[id].fy) + 3, &"dmoss", 2)

	func _style_burrow() -> void:
		for id: String in room_ids:
			_hang(rooms[id], &"root", 0.05, 9)

	func _style_den() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			_stalactites(rm, 2)
			for i in 3 + int(rm.hx) * int(rm.hz) / 600:
				_bone_pile(rm)

	# ------------------------------------------------------------------------------------------ sunken features

	## Lakes, lava, chasms, cisterns and pools are cut below the floor before props, never across a lane.
	func _sunk_features(rm: Dictionary) -> void:
		var shape := String(rm.shape)
		var f: Dictionary = rm.feats
		var lava := f.has("lava")
		var lake := f.has("lake")
		if shape == "chasm" or lake or lava:
			var liq := "lava" if (lava or lkind.contains("lava") or (fluid == "lava" and not lake)) else "water"
			_basin(rm, 8, 26 if shape == "chasm" else 10, liq, f.has("islands"))
		elif shape == "cistern":
			_basin(rm, 9, 12, "water", false)
		elif f.has("sunken_pool"):
			_basin(rm, maxi(8, mini(int(rm.hx), int(rm.hz)) / 3), 6 if int(rm.clear) == 0 else DungeonSpace.STEP - 1, "water", false)
		elif f.has("pool"):
			_pool(rm)
		if f.has("chasm_bridge") or f.has("chasm_edge"):
			_chasm_cut(rm)

	## Sinks the room's inset area (inset `m`) by `depth` under `liq`, except along every lane (causeways).
	func _basin(rm: Dictionary, m: int, depth: int, liq: String, islands: bool) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var bed := maxi(3, fy - depth)
		var surf := fy - 3 if liq == "water" else fy - 7
		var cells := 0
		var minp := Vector2i(hi.x, hi.z)
		var maxp := Vector2i(lo.x, lo.z)
		var lanes: Array = []
		for ln: Rect2i in rm.lanes:
			lanes.append(ln.grow(2))
		for pr: Rect2i in rm.props:
			lanes.append(pr.grow(3))
		var isle := depth >= DungeonSpace.STEP and int(rm.clear) > 0      # the fight has an island; knee-deep water is floor
		var cr2 := int(rm.clear) * int(rm.clear)
		var mid: Vector2i = rm.c
		for z in range(lo.z + m, hi.z - m):
			# the row's dry stretches first, then only the wet columns are asked about
			var dry: Array = []
			for ln: Rect2i in lanes:
				if z >= ln.position.y and z < ln.end.y:
					dry.append(ln)
			for x in range(lo.x + m, hi.x - m):
				if isle and (x - mid.x) * (x - mid.x) + (z - mid.y) * (z - mid.y) < cr2:
					continue
				var on_lane := false
				for ln: Rect2i in dry:
					if x >= ln.position.x and x < ln.end.x:
						on_lane = true
						break
				if on_lane or not inside(rm, x, z) or not air(x, fy, z):
					continue
				if islands and VoxelVolume.value_noise(x / 11.0, z / 11.0, int(rm.c.x)) > 0.74:
					continue
				vol.fill_column(x, z, bed, fy - 1, 0)
				put(x, bed - 1, z, &"silt" if liq == "water" else &"sbasalt")
				if liq == "water":
					for y in range(bed, surf + 1):
						liquid(x, y, z)
				else:
					vol.fill_column(x, z, bed, surf, gid(&"ember", int(VoxelVolume.hash3(x, z, 1) * 2.99)))
					if posmod(x * 7 + z * 13, 97) == 0:
						(anchors.lava as Array).append(Vector3(x, surf + 1, z))
				cells += 1
				minp = Vector2i(mini(minp.x, x), mini(minp.y, z))
				maxp = Vector2i(maxi(maxp.x, x), maxi(maxp.y, z))
		if cells > 0 and liq == "water":
			water_pools.append({lo = Vector3i(minp.x, bed, minp.y), hi = Vector3i(maxp.x + 1, surf + 1, maxp.y + 1), surface_y = surf,
				cx = int(rm.c.x), cz = int(rm.c.y), exits = [], dais_half = 0, bridge_half = 0, along_x = true, room = String(rm.id)})
		var kerb := trim_g if not natural else (&"sbasalt" if liq == "lava" else rock_g)
		for z in range(lo.z + m - 1, hi.z - m + 1):
			for x in range(lo.x + m - 1, hi.x - m + 1):
				if solid(x, fy - 1, z) and air(x, fy, z) and (air(x + 1, fy - 1, z) or air(x - 1, fy - 1, z) or air(x, fy - 1, z + 1) or air(x, fy - 1, z - 1)):
					put(x, fy - 1, z, kerb)

	func _pool(rm: Dictionary) -> void:
		var p := spot(rm, 16, 12, 20, false, 12)
		if p == NONE:
			return
		var fy := int(rm.fy)
		for z in range(p.z + 1, p.z + 11):
			for x in range(p.x + 1, p.x + 15):
				if x == p.x + 1 or x == p.x + 14 or z == p.z + 1 or z == p.z + 10:
					put(x, fy - 1, z, trim_g if not natural else rock_g)
				else:
					vol.fill_column(x, z, fy - 4, fy - 1, 0)
					put(x, fy - 5, z, &"silt")
					for y in range(fy - 4, fy - 1):
						liquid(x, y, z)

	## A chasm across the room's middle; where a lane crosses it, a plank bridge deck.
	func _chasm_cut(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var along_x := int(rm.hx) < int(rm.hz)
		var c: Vector2i = rm.c
		if int(rm.clear) > 0:                    # beside the floor that is fought on, where the room is long enough
			var off := int(rm.clear) + 10
			if off + 12 > (int(rm.hz) if along_x else int(rm.hx)):
				return
			off *= 1 if VoxelVolume.hash3(c.x, c.y, 61) < 0.5 else -1
			c += Vector2i(0, off) if along_x else Vector2i(off, 0)
		for z in range(lo.z + 2, hi.z - 2):
			for x in range(lo.x + 2, hi.x - 2):
				var d := absi(z - c.y) if along_x else absi(x - c.x)
				if d > 6 + int(VoxelVolume.hash3(x, z, 2) * 2.0):
					continue
				if not inside(rm, x, z) or not air(x, fy, z):
					continue
				var on_lane := false
				for ln: Rect2i in rm.lanes:
					if ln.has_point(Vector2i(x, z)):
						on_lane = true
						break
				var on_prop := false
				for pr: Rect2i in rm.props:
					if pr.grow(3).has_point(Vector2i(x, z)):
						on_prop = true
						break
				if on_prop:
					continue
				if on_lane:
					vol.fill_column(x, z, 3, fy - 4, 0)
					put(x, fy - 1, z, &"dplank")
					put(x, fy - 2, z, &"dplank")
					put(x, fy - 3, z, &"dtimber")
					continue
				vol.fill_column(x, z, 3, fy - 1, 0)

	# ------------------------------------------------------------------------------------------ features by id

	func _features(rm: Dictionary) -> void:
		var fl: Array = (rm.feats as Dictionary).keys()
		fl.sort()
		for f: String in fl:
			match f:
				"sarcophagi": _n(rm, 2, _sarcophagus)
				"bone_shelves", "skull_walls": _skull_wall(rm)
				"grave_goods": _n(rm, 3, _grave_goods)
				"throne_tomb", "throne", "junk_throne": _throne(rm, f == "junk_throne")
				"pillars": _pillars_ring(rm)
				"pillar_rows": _pillar_rows(rm)
				"carved_posts", "statues", "idols": _n(rm, 2, _statue)
				"candles": _n(rm, 4, _candle_cluster)
				"niches": _niches(rm, 9, 6, 6, false, 2)
				"altar", "ritual_circle": _altar(rm, f == "ritual_circle")
				"stalagmites": _stalagmites(rm, 3 + int(rm.hx) * int(rm.hz) / 700)
				"fungus": _n(rm, 4, _fungus_patch)
				"timber_frames":
					if style != "drift":
						_frames(rm.lo, Vector3i(rm.hi.x, mini(int(rm.hi.y), int(rm.fy) + 44), rm.hi.z), 0 if int(rm.hx) >= int(rm.hz) else 2, 20, rm)
				"rails": _rails(Vector3i(int(rm.c.x) - int(rm.hx), int(rm.fy), int(rm.c.y) - 4), Vector3i(int(rm.c.x) + int(rm.hx), int(rm.fy) + 4, int(rm.c.y) + 4), 0)
				"ore_carts": _n(rm, 2, _ore_cart)
				"ore_veins": _ore_veins(rm, &"gold")
				"bunks", "bedding": _n(rm, 3, _bunk)
				"campfire": _campfire(rm)
				"crates": _n(rm, 3, _crates)
				"rubble": _n(rm, 2, _rubble)
				"palisade": _n(rm, 2, _palisade)
				"war_table": _table(rm)
				"trophies": _n(rm, 3, _trophy)
				"forge_hearth": _forge(rm)
				"rune_bands": _rune_band(rm)
				"bookshelves": _n(rm, 4, _bookshelf)
				"alchemy": _n(rm, 2, _alchemy)
				"orrery": _orrery(rm)
				"grates": _n(rm, 2, _grate)
				"pipes": _pipes(rm)
				"junk_piles": _n(rm, 3, _junk)
				"bones": _n(rm, 3, _bone_pile)
				"nest": _nest(rm)
				"hoard_mound": _hoard(rm)
				"basalt_columns": _n(rm, 4, _basalt_column)
				"vents": _n(rm, 3, _vent)
				"flood_line": _flood_line(rm)
				"spiral_stair":
					var sp := _spiral(rm, "feat:" + String(rm.id), false)
					if sp != NONE:
						mission_points["spiral:" + String(rm.id)] = {kind = "spiral_landing", pos = sp, room = String(rm.id)}
				_:
					pass   # unknown ids are skipped; structural ids (pool, lake, lava, islands, channel...) were done above

	func _n(rm: Dictionary, n: int, fn: Callable) -> void:
		for i in n:
			fn.call(rm)

	func _sarcophagus(rm: Dictionary) -> void:
		var along := R.chance(0.5)
		var sx := 14 if along else 8
		var sz := 8 if along else 14
		var p := spot(rm, sx, sz, 12, R.chance(0.5))
		if p == NONE:
			return
		box(Vector3i(p.x + 1, p.y, p.z + 1), Vector3i(p.x + sx - 1, p.y + 7, p.z + sz - 1), trim_g if not natural else &"cstone")
		box(Vector3i(p.x, p.y + 7, p.z), Vector3i(p.x + sx, p.y + 9, p.z + sz), &"cstone")
		for k in range(3, (sx if along else sz) - 3):
			put(p.x + (k if along else sx / 2), p.y + 9, p.z + (sz / 2 if along else k), &"cstone", 4)

	func _grave_goods(rm: Dictionary) -> void:
		var p := spot(rm, 6, 6, 8, true)
		if p == NONE:
			return
		put(p.x + 2, p.y, p.z + 2, &"clay", 1)
		put(p.x + 2, p.y + 1, p.z + 2, &"clay", 2)
		put(p.x + 3, p.y, p.z + 3, &"gold", 1)
		put(p.x + 1, p.y, p.z + 3, &"rust")
		put(p.x + 4, p.y, p.z + 1, &"clay", 0)

	func _skull_wall(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		for z in range(lo.z - 2, hi.z + 2):
			for x in range(lo.x - 2, hi.x + 2):
				if inside(rm, x, z):
					continue
				for y in range(fy + 6, mini(int(hi.y) - 4, fy + 30)):
					if not solid(x, y, z):
						continue
					if not (air(x + 1, y, z) or air(x - 1, y, z) or air(x, y, z + 1) or air(x, y, z - 1)):
						continue
					# Skulls stacked by hand, not tiled: the wall runs in bays (12 wide) that are skull courses, long-bone
					# stacks or plain earth where the ossuary ran short; each course is its own height, each skull its
					# own shade, some sockets gape and some skulls are gone. hash3 only (the volume's own hash).
					var u := x + z
					var bay := floori(u / 12.0)
					var hb := VoxelVolume.hash3(bay, fy, 71)
					var top := fy + 14 + int(VoxelVolume.hash3(bay, fy, 73) * 16.0)
					if y > top:
						continue
					if hb < 0.22:
						continue                                  # bare wall: the dead ran out here
					var dy := y - fy - 6
					if hb < 0.42:
						# long bones laid in stacks, ends out: rows of pale dots in a darker packing
						var lb := VoxelVolume.hash3(u, floori(dy / 2.0), 79)
						if posmod(dy, 2) == 0 and lb > 0.25:
							put(x, y, z, &"bone", 0 if lb < 0.8 else 1)
						else:
							put(x, y, z, &"sash", int(VoxelVolume.hash3(x, y, z) * 1.99))
						continue
					var ch := 4 + int(VoxelVolume.hash3(bay, floori(dy / 5.0), 83) * 1.99)   # course height 4..5
					var row := floori(dy / float(ch))
					var cy := posmod(dy, ch)
					var shift := int(VoxelVolume.hash3(bay, row, 89) * 3.99)
					var cu := posmod(u + shift, 4)
					var skull := floori((u + shift) / 4.0)
					var hs := VoxelVolume.hash3(skull, row, 97)
					if cy == ch - 1:
						put(x, y, z, &"bone", 0)                           # the long bone between courses
					elif cu == 3 or hs < 0.08:
						put(x, y, z, &"sash", int(VoxelVolume.hash3(x, y, z) * 1.99))                    # packing, or a skull that is gone
					elif cu == 1 and cy == 1 and hs > 0.2:
						put(x, y, z, &"dark")                          # the socket
					else:
						put(x, y, z, &"bone", 0 if hs < 0.55 else (1 if hs < 0.93 else 2))

	func _throne(rm: Dictionary, junk: bool) -> void:
		var p := spot(rm, 14, 12, 24, true, 30)
		if p == NONE:
			return
		var g := &"dplank" if junk else trim_g
		box(Vector3i(p.x, p.y, p.z), Vector3i(p.x + 14, p.y + 3, p.z + 12), g if not junk else &"rag")
		box(Vector3i(p.x + 4, p.y + 3, p.z + 3), Vector3i(p.x + 10, p.y + 7, p.z + 9), g)
		var back := _wall_dir(rm, Rect2i(p.x, p.z, 14, 12))
		var bx := p.x + 7 + back.x * 4
		var bz := p.z + 6 + back.y * 4
		var ex := 1 if back.x != 0 else 4
		var ez := 1 if back.y != 0 else 4
		box(Vector3i(bx - ex, p.y + 3, bz - ez), Vector3i(bx + ex + 1, p.y + 20, bz + ez + 1), g)
		if junk:
			for i in 8:
				put(p.x + R.i(0, 13), p.y + 3 + R.i(0, 3), p.z + R.i(0, 11), [&"rust", &"bone", &"gold", &"rag"][i % 4])
		else:
			put(bx, p.y + 20, bz, &"gold", 2)

	func _pillars_ring(rm: Dictionary) -> void:
		var c: Vector2i = rm.c
		var rx := int(rm.hx) * 2 / 3
		var rz := int(rm.hz) * 2 / 3
		for k in 8:
			var ang := TAU * (k + 0.5) / 8.0
			_pillar(rm, Vector2i(c.x + int(cos(ang) * rx), c.y + int(sin(ang) * rz)), 2)

	func _statue(rm: Dictionary) -> void:
		var p := spot(rm, 8, 8, 26, true)
		if p == NONE:
			return
		box(Vector3i(p.x, p.y, p.z), Vector3i(p.x + 8, p.y + 4, p.z + 8), trim_g)
		box(Vector3i(p.x + 2, p.y + 4, p.z + 3), Vector3i(p.x + 6, p.y + 16, p.z + 5), &"cstone")
		box(Vector3i(p.x + 3, p.y + 16, p.z + 3), Vector3i(p.x + 5, p.y + 19, p.z + 5), &"cstone")
		put(p.x + 1, p.y + 12, p.z + 4, &"cstone", 3)
		put(p.x + 6, p.y + 12, p.z + 4, &"cstone", 3)

	func _candle_cluster(rm: Dictionary) -> void:
		var p := spot(rm, 4, 4, 6, true)
		if p == NONE:
			return
		for k in 3:
			var x := p.x + (k % 2) * 2
			var z := p.z + (k / 2) * 2
			put(x, p.y, z, &"wax", 1)
			put(x, p.y + 1, z, &"wax", 1)
			put(x, p.y + 2, z, &"lamp")
		(anchors.candles as Array).append(Vector3(p.x + 1, p.y + 3, p.z + 1))

	func _altar(rm: Dictionary, circle: bool) -> void:
		var p := spot(rm, 14, 10, 20, true, 30)
		if p != NONE:
			box(Vector3i(p.x + 1, p.y, p.z + 1), Vector3i(p.x + 13, p.y + 8, p.z + 9), &"cstone")
			box(Vector3i(p.x, p.y + 8, p.z), Vector3i(p.x + 14, p.y + 9, p.z + 10), trim_g)
			put(p.x + 4, p.y + 9, p.z + 5, &"wax", 1)
			put(p.x + 4, p.y + 10, p.z + 5, &"lamp")
			put(p.x + 9, p.y + 9, p.z + 5, &"gold", 2)
			(anchors.candles as Array).append(Vector3(p.x + 4, p.y + 11, p.z + 5))
		if circle:
			var c: Vector2i = rm.c
			var fy := int(rm.fy)
			for k in 96:
				var ang := TAU * k / 96.0
				var x := c.x + int(round(cos(ang) * 9.0))
				var z := c.y + int(round(sin(ang) * 9.0))
				if solid(x, fy - 1, z):
					put(x, fy - 1, z, &"chalk" if k % 19 else &"srune")

	func _fungus_patch(rm: Dictionary) -> void:
		var p := spot(rm, 6, 6, 8, R.chance(0.6))
		if p == NONE:
			return
		for k in 4:
			var x := p.x + R.i(0, 5)
			var z := p.z + R.i(0, 5)
			var h := R.i(1, 3)
			for y in range(p.y, p.y + h):
				put(x, y, z, &"fstem")
			put(x, p.y + h, z, &"fungus")
		(anchors.fungus as Array).append(Vector3(p.x + 3, p.y + 3, p.z + 3))

	func _ore_cart(rm: Dictionary) -> void:
		var p := spot(rm, 10, 7, 10, true)
		if p == NONE:
			return
		box(Vector3i(p.x + 1, p.y + 2, p.z), Vector3i(p.x + 9, p.y + 7, p.z + 7), &"dplank")
		box(Vector3i(p.x + 2, p.y + 3, p.z + 1), Vector3i(p.x + 8, p.y + 7, p.z + 6), &"rust")
		box(Vector3i(p.x + 2, p.y + 6, p.z + 1), Vector3i(p.x + 8, p.y + 8, p.z + 6), &"drock")
		for wx: int in [p.x + 2, p.x + 7]:
			for wz: int in [p.z, p.z + 6]:
				put(wx, p.y, wz, &"iron")
				put(wx, p.y + 1, wz, &"iron")

	func _ore_veins(rm: Dictionary, g: StringName) -> void:
		if String(rm.get("veined", "")) == String(g):          # the same seams again (nine times over in a great cavern: 20 s)
			return
		rm["veined"] = String(g)
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var seed := int(rm.c.x) * 7 + int(rm.c.y)
		# A few long seams, unbroken, that slant up the wall, thick at the heart and running out to nothing (thin ones with voxels
		# left out read as blue specks, not as a thing in the rock). They run by x + z and the height alone, so each line of the
		# rock is drawn once: [height, shade], shade 2 the dull rind.
		var y1 := mini(int(hi.y), fy + 40)
		var lines := {}
		for ui in range(lo.x + lo.z - 6, hi.x + hi.z + 6):
			var u := float(ui)
			var marks := PackedInt32Array()
			for y in range(fy + 2, y1):
				var full := smoothstep(0.52, 0.74, VoxelVolume.value_noise(u / 26.0, y / 26.0, seed + 5))
				if full <= 0.0:
					continue
				var off := absf(VoxelVolume.value_noise((u + y * 0.6) / 15.0, (y - u * 0.35) / 13.0, seed) - 0.5)
				if off < 0.05 * full:
					marks.append(y * 4 + (1 if off < 0.02 * full else 0))
				elif g == &"scrystal" and off < 0.05 * full + 0.03:
					marks.append(y * 4 + 2)          # its dull rind: only the heart of a seam shines
			if not marks.is_empty():
				lines[ui] = marks
		for z in range(lo.z - 3, hi.z + 3):
			for x in range(lo.x - 3, hi.x + 3):
				if not lines.has(x + z) or inside(rm, x, z):
					continue
				for m: int in lines[x + z]:
					var y := m >> 2
					if not solid(x, y, z) or not (air(x + 1, y, z) or air(x - 1, y, z) or air(x, y, z + 1) or air(x, y, z - 1)):
						continue
					if (m & 3) == 2:
						put(x, y, z, &"sice", 2)
					else:
						put(x, y, z, g, m & 3)
		if g == &"scrystal":
			SiteDressingKit.anchor(self, "crystal", Vector3(rm.c.x, fy + 20, rm.c.y))

	func _bunk(rm: Dictionary) -> void:
		var p := spot(rm, 14, 7, 12, true)
		if p == NONE:
			return
		if natural:
			box(Vector3i(p.x, p.y, p.z), Vector3i(p.x + 12, p.y + 1, p.z + 6), &"straw")
			put(p.x + 2, p.y + 1, p.z + 2, &"rag")
			return
		box(Vector3i(p.x, p.y + 3, p.z), Vector3i(p.x + 14, p.y + 4, p.z + 7), &"dplank")
		box(Vector3i(p.x + 1, p.y + 4, p.z + 1), Vector3i(p.x + 13, p.y + 5, p.z + 6), &"straw")
		for cx: int in [p.x, p.x + 13]:
			for cz: int in [p.z, p.z + 6]:
				for y in range(p.y, p.y + 3):
					put(cx, y, cz, &"dtimber")

	func _campfire(rm: Dictionary) -> void:
		var p := spot(rm, 9, 9, 14, false, 20)
		if p == NONE:
			return
		for k in 12:
			var ang := TAU * k / 12.0
			put(p.x + 4 + int(round(cos(ang) * 4.0)), p.y, p.z + 4 + int(round(sin(ang) * 4.0)), &"dcobble")
		put(p.x + 4, p.y, p.z + 4, &"ember", 2)
		put(p.x + 3, p.y, p.z + 4, &"ember", 1)
		put(p.x + 4, p.y, p.z + 3, &"ember", 0)
		put(p.x + 4, p.y + 1, p.z + 4, &"ember", 1)
		(anchors.hearth as Array).append(Vector3(p.x + 4.5, p.y + 2, p.z + 4.5))

	func _crates(rm: Dictionary) -> void:
		var p := spot(rm, 8, 8, 14, true)
		if p == NONE:
			return
		box(Vector3i(p.x, p.y, p.z), Vector3i(p.x + 7, p.y + 7, p.z + 7), &"dplank")
		if R.chance(0.6):
			box(Vector3i(p.x + 1, p.y + 7, p.z + 1), Vector3i(p.x + 6, p.y + 12, p.z + 6), &"dplank")
		for y in range(p.y, p.y + 7):
			put(p.x, y, p.z, &"dtimber", 0)
			put(p.x + 6, y, p.z + 6, &"dtimber", 0)

	func _rubble(rm: Dictionary) -> void:
		var p := spot(rm, 12, 12, 10, true)
		if p == NONE:
			return
		vol.fill_cone(Vector3(p.x + 6, p.y, p.z + 6), 8.0, 6.0, 1.0, ids(rm.wall_g), 0.6, p.x * 3 + p.z, true)

	func _palisade(rm: Dictionary) -> void:
		var p := spot(rm, 16, 4, 20, true)
		if p == NONE:
			return
		for x in range(p.x, p.x + 16, 2):
			var h := 14 + int(VoxelVolume.hash3(x, p.z, 4) * 5.0)
			for y in range(p.y, p.y + h):
				put(x, y, p.z + 1, &"dtimber")

	func _table(rm: Dictionary) -> void:
		var p := spot(rm, 16, 10, 12, false, 20)
		if p == NONE:
			return
		box(Vector3i(p.x, p.y + 8, p.z), Vector3i(p.x + 16, p.y + 9, p.z + 10), &"dplank")
		for cx: int in [p.x + 1, p.x + 14]:
			for cz: int in [p.z + 1, p.z + 8]:
				for y in range(p.y, p.y + 8):
					put(cx, y, cz, &"dtimber")
		box(Vector3i(p.x + 3, p.y + 9, p.z + 2), Vector3i(p.x + 12, p.y + 10, p.z + 8), &"canvas")
		put(p.x + 5, p.y + 10, p.z + 4, &"iron")
		put(p.x + 9, p.y + 10, p.z + 5, &"wax")

	func _trophy(rm: Dictionary) -> void:
		var p := spot(rm, 3, 3, 30, true)
		if p == NONE:
			return
		for y in range(p.y, p.y + 16):
			put(p.x + 1, y, p.z + 1, &"dtimber")
		put(p.x + 1, p.y + 16, p.z + 1, &"bone", 2)
		put(p.x + 1, p.y + 17, p.z + 1, &"bone", 2)
		put(p.x, p.y + 16, p.z + 1, &"bone", 1)

	func _forge(rm: Dictionary) -> void:
		var p := spot(rm, 14, 10, 24, true, 20)
		if p == NONE:
			return
		box(Vector3i(p.x, p.y, p.z), Vector3i(p.x + 14, p.y + 8, p.z + 10), &"sbasalt")
		box(Vector3i(p.x + 3, p.y + 8, p.z + 2), Vector3i(p.x + 11, p.y + 9, p.z + 8), &"ember")
		box(Vector3i(p.x + 4, p.y + 9, p.z + 3), Vector3i(p.x + 10, p.y + 22, p.z + 7), &"dcobble")
		(anchors.braziers as Array).append(Vector3(p.x + 7, p.y + 10, p.z + 5))
		var q := spot(rm, 6, 4, 10, false, 10)
		if q != NONE:
			box(Vector3i(q.x + 1, q.y, q.z + 1), Vector3i(q.x + 5, q.y + 4, q.z + 3), &"iron")
			box(Vector3i(q.x, q.y + 4, q.z), Vector3i(q.x + 6, q.y + 6, q.z + 4), &"iron")

	## A rectangle against a wall with its long side along the wall: {r, out} (out = the wall's normal), or {}.
	func wall_piece(rm: Dictionary, along: int, depth: int, ht: int, tries := 16) -> Dictionary:
		for t in tries:
			var flip := R.chance(0.5)
			var sx := along if not flip else depth
			var sz := depth if not flip else along
			var p := spot(rm, sx, sz, ht, true, 1)
			if p == NONE:
				continue
			var r := Rect2i(p.x, p.z, sx, sz)
			var out := _wall_dir(rm, r)
			if (out.x != 0) == (sz == along):
				return {r = r, out = out}
			(rm.props as Array).pop_back()
		return {}

	func _bookshelf(rm: Dictionary) -> void:
		var wp := wall_piece(rm, 14, 4, 24)
		if wp.is_empty():
			return
		var r: Rect2i = wp.r
		var out: Vector2i = wp.out
		var fy := int(rm.fy)
		box(Vector3i(r.position.x, fy, r.position.y), Vector3i(r.end.x, fy + 22, r.end.y), &"dplank")
		for shelf in 4:
			var y0 := fy + 1 + shelf * 5
			for z in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					# the two layers facing the room, inside the frame
					var dd := (x - r.position.x if out.x > 0 else r.end.x - 1 - x) if out.x != 0 else (z - r.position.y if out.y > 0 else r.end.y - 1 - z)
					var u := z if out.x != 0 else x
					var edge := u == (r.position.y if out.x != 0 else r.position.x) or u == (r.end.y if out.x != 0 else r.end.x) - 1
					if dd > 2 or dd < 1 or edge:
						continue
					var bh := 3 + int(VoxelVolume.hash3(u, y0, 3) * 2.0)
					for y in range(y0, y0 + bh):
						put(x, y, z, &"book", int(VoxelVolume.hash3(u, y0, 9) * 4.99))
					for y in range(y0 + bh, y0 + 4):
						vol.set_voxel(x, y, z, 0)

	func _alchemy(rm: Dictionary) -> void:
		var p := spot(rm, 12, 6, 14, true)
		if p == NONE:
			return
		box(Vector3i(p.x, p.y + 8, p.z), Vector3i(p.x + 12, p.y + 9, p.z + 6), &"dplank")
		for cx: int in [p.x, p.x + 11]:
			for y in range(p.y, p.y + 8):
				put(cx, y, p.z, &"dtimber")
				put(cx, y, p.z + 5, &"dtimber")
		for k in 5:
			put(p.x + 1 + k * 2, p.y + 9, p.z + 2, &"potion", k % 5)
			put(p.x + 1 + k * 2, p.y + 10, p.z + 2, &"potion", (k + 2) % 5)
		put(p.x + 6, p.y + 9, p.z + 4, &"elixir")
		(anchors.lamps as Array).append(Vector3(p.x + 6, p.y + 11, p.z + 3))

	func _orrery(rm: Dictionary) -> void:
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		var top := int(rm.top) - 2
		if top - fy < HEAD + 16:
			return
		var y := top - 6
		for k in 64:
			var ang := TAU * k / 64.0
			put(c.x + int(round(cos(ang) * 12.0)), y, c.y + int(round(sin(ang) * 12.0)), &"brass")
			put(c.x + int(round(cos(ang) * 7.0)), y + 2, c.y + int(round(sin(ang) * 7.0)), &"brass")
		for yy in range(y, top + 2):
			put(c.x, yy, c.y, &"brass")
		put(c.x + 12, y + 1, c.y, &"gold", 3)
		put(c.x - 7, y + 3, c.y, &"lens")

	func _grate(rm: Dictionary) -> void:
		var p := spot(rm, 8, 8, 6, false, 10)
		if p == NONE:
			return
		(rm.props as Array).pop_back()
		for z in range(p.z, p.z + 8):
			for x in range(p.x, p.x + 8):
				if solid(x, p.y - 1, z):
					put(x, p.y - 1, z, &"iron" if posmod(x + z, 2) == 0 else &"dark")

	func _pipes(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var y := int(rm.fy) + HEAD + 2
		if y >= int(hi.y) - 3:
			return
		for x in range(lo.x, hi.x):
			for t in 2:
				if air(x, y + t, lo.z) and air(x, y + t, lo.z + 1):
					put(x, y + t, lo.z, &"rust")
					put(x, y + t, lo.z + 1, &"rust")

	func _junk(rm: Dictionary) -> void:
		var p := spot(rm, 10, 10, 10, true)
		if p == NONE:
			return
		vol.fill_cone(Vector3(p.x + 5, p.y, p.z + 5), 6.0, 5.0, 1.0, ids(&"rag"), 0.7, p.x, true)
		for k in 6:
			put(p.x + R.i(1, 8), p.y + R.i(0, 3), p.z + R.i(1, 8), [&"rust", &"bone", &"dplank", &"clay"][k % 4])

	func _bone_pile(rm: Dictionary) -> void:
		var p := spot(rm, 8, 8, 6, R.chance(0.5))
		if p == NONE:
			return
		for k in 10:
			var x := p.x + R.i(0, 7)
			var z := p.z + R.i(0, 7)
			put(x, p.y, z, &"bone", R.i(0, 2))
			if k % 3 == 0:
				put(x, p.y + 1, z, &"bone", 2)
		(anchors.skeletons as Array).append(Vector3(p.x + 4, p.y, p.z + 4))

	func _nest(rm: Dictionary) -> void:
		var p := spot(rm, 16, 16, 10, false, 20)
		if p == NONE:
			return
		for k in 80:
			var ang := TAU * k / 80.0
			for rr: float in [6.0, 7.0]:
				var x := p.x + 8 + int(round(cos(ang) * rr))
				var z := p.z + 8 + int(round(sin(ang) * rr))
				put(x, p.y, z, &"straw")
				if k % 2 == 0:
					put(x, p.y + 1, z, &"straw" if k % 4 else &"dtimber")
		for z in range(p.z + 4, p.z + 12):
			for x in range(p.x + 4, p.x + 12):
				put(x, p.y, z, &"straw", 2)
		put(p.x + 8, p.y + 1, p.z + 8, &"bone", 2)

	func _hoard(rm: Dictionary) -> void:
		var p := spot(rm, 14, 14, 10, true, 30)
		if p == NONE:
			return
		vol.fill_cone(Vector3(p.x + 7, p.y, p.z + 7), 5.0, 7.0, 1.0, ids(&"gold"), 0.5, p.x, true)
		for k in 8:
			put(p.x + R.i(2, 11), p.y + R.i(0, 2), p.z + R.i(2, 11), &"bone", 2)

	func _basalt_column(rm: Dictionary) -> void:
		var p := spot(rm, 6, 6, 30, true)
		if p == NONE:
			return
		var h := 10 + R.i(0, 20)
		for z in range(p.z, p.z + 6):
			for x in range(p.x, p.x + 6):
				if (x - p.x - 2.5) * (x - p.x - 2.5) + (z - p.z - 2.5) * (z - p.z - 2.5) <= 7.0:
					for y in range(p.y, p.y + h):
						put(x, y, z, &"sbasalt", (y / 3) % 3)

	func _vent(rm: Dictionary) -> void:
		var p := spot(rm, 6, 6, 8, false)
		if p == NONE:
			return
		vol.fill_cone(Vector3(p.x + 3, p.y, p.z + 3), 4.0, 3.0, 1.5, ids(&"sbasalt"), 0.3, p.x, true)
		put(p.x + 3, p.y + 3, p.z + 3, &"ember", 2)
		(anchors.steam as Array).append(Vector3(p.x + 3, p.y + 5, p.z + 3))

	func _flood_line(rm: Dictionary) -> void:
		_band(rm, int(rm.fy) + 18, &"silt", 2)
		_band(rm, int(rm.fy) + 1, &"seep", 3)

	# ------------------------------------------------------------------------------------------ doors

	## Frames at every corridor mouth on built levels: posts, lintel and the arch motif (only above the clear 34).
	func _door_dressing() -> void:
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			for d: Dictionary in rm.doors:
				if bool(d.get("annex", false)):
					continue
				var p: Vector3i = d.p
				var n: Vector3i = d.n
				var w := int(d.w)
				var h := mini(int(d.h), HEAD + 14)
				var side := Vector3i(absi(n.z), 0, absi(n.x))
				doors.append({id = "%s:%s" % [String(d.edge), id], base = p + n, n = n, w = w, h = h, depth = 3, room = id, edge = String(d.edge)})
				if natural or bool(rm.blobby):
					continue
				for s: int in [-w / 2 - 2, -w / 2 - 1, w - w / 2, w - w / 2 + 1]:
					for y in range(p.y, p.y + h + 2):
						var q := p + side * s + Vector3i(0, y - p.y, 0)
						if solid(q.x, q.y, q.z):
							put(q.x, q.y, q.z, trim_g)
				for s in range(-w / 2 - 2, w - w / 2 + 2):
					for y in range(p.y + h, p.y + h + 3):
						var q := p + side * s + Vector3i(0, y - p.y, 0)
						if solid(q.x, q.y, q.z):
							put(q.x, q.y, q.z, trim_g)
				if arch in ["round", "pointed", "horseshoe"] and h >= 40:
					for s in range(-w / 2, w - w / 2):
						var edge_d := mini(s + w / 2, w - w / 2 - 1 - s)
						var drop := maxi(0, 5 - edge_d)
						for y in range(p.y + h - drop, p.y + h):
							var q := p + side * s + Vector3i(0, y - p.y, 0)
							if air(q.x, q.y, q.z) and y >= p.y + HEAD + 1:
								put(q.x, q.y, q.z, trim_g)
				if VoxelVolume.hash3(p.x, p.z, 21) < 0.3 + light * 0.6:
					_torch(p + side * (w - w / 2 + 3) + n + Vector3i(0, 22, 0))

	func _torch(q: Vector3i) -> void:
		if not air(q.x, q.y, q.z):
			return
		put(q.x, q.y, q.z, &"iron")
		put(q.x, q.y + 1, q.z, &"dtimber")
		put(q.x, q.y + 2, q.z, &"ember", 2)
		(anchors.torches as Array).append(Vector3(q.x + 0.5, q.y + 3.0, q.z + 0.5))

	# ------------------------------------------------------------------------------------------ mission voxels

	func _edge(eid: String) -> Dictionary:
		for e: Dictionary in edges:
			if String(e.id) == eid:
				return e
		return {}

	## A closed thing across corridor `e` at its b end (at_b) or a end: a door leaf, a portcullis, a sluice gate, a
	## seal or a secret wall. Recorded in blockers (the walk treats it as open); returns the stand point before it: in
	## the room at that end (a secret wall's finder, a one-way door's deep side) or, with `near_side`, on the side nearer
	## the entrance (a lock's user).
	func _block_edge(e: Dictionary, at_b: bool, kind: String, id: String, near_side := false) -> Vector3i:
		var path: Array = e.path
		var p: Vector3i = path[path.size() - 1] if at_b else path[0]
		var q: Vector3i = path[path.size() - 2] if at_b else path[1]
		var ax := 0 if p.x != q.x else 2
		var into := Vector3i(signi(q.x - p.x), 0, 0) if ax == 0 else Vector3i(0, 0, signi(q.z - p.z))
		var w := maxi(int(e.w), 20)
		var h := maxi(int(e.h), HEAD) + 10
		var side := Vector3i(absi(into.z), 0, absi(into.x))
		var start := p + into * (0 if kind == "secret" else 2)
		var depth := 3
		var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
		var hi := -lo
		var rid := String(e.b) if at_b else String(e.a)
		var wg: StringName = (rooms[rid] as Dictionary).wall_g if rooms.has(rid) else wall_g
		var wp: String = (rooms[rid] as Dictionary).wall_pat if rooms.has(rid) else wall_pat
		for k in depth:
			if kind != "secret" and k != 1:
				continue
			for s in range(-w / 2 - 1, w - w / 2 + 1):
				for y in range(p.y, p.y + h):
					var v := start + into * k + side * s + Vector3i(0, y - p.y, 0)
					if not air(v.x, v.y, v.z):
						continue
					match kind:
						"secret":
							put_id(v.x, v.y, v.z, wall_id(v.x, v.y, v.z, s, wg, wp))
						"gate", "valve":
							if posmod(s, 4) == 0 or posmod(y - p.y, 6) == 0:
								put(v.x, v.y, v.z, &"iron")
							else:
								continue
						"seal":
							put(v.x, v.y, v.z, &"cstone" if posmod(y - p.y, 7) != 3 else &"srune")
						_:
							put(v.x, v.y, v.z, &"iron" if posmod(y - p.y, 12) == 4 else &"dplank")
					lo = Vector3i(mini(lo.x, v.x), mini(lo.y, v.y), mini(lo.z, v.z))
					hi = Vector3i(maxi(hi.x, v.x + 1), maxi(hi.y, v.y + 1), maxi(hi.z, v.z + 1))
		if hi.x > lo.x:
			blockers.append({id = id, edge = String(e.id), kind = kind, lo = lo, hi = hi})
		if near_side:
			# a lock is used from the side nearer the entrance: in the room at this end when that room is the nearer,
			# else in the corridor before the leaf
			var other := String(e.a) if at_b else String(e.b)
			var d_here := int(((rooms[rid] as Dictionary).r as Dictionary).get("depth", 0)) if rooms.has(rid) else 0
			var d_other := int(((rooms[other] as Dictionary).r as Dictionary).get("depth", 0)) if rooms.has(other) else 0
			if d_other <= d_here:
				return p + into * 12
		return p - into * 6

	func _mission() -> void:
		var M: Dictionary = plan.get("mission", {})
		for lock: Dictionary in M.get("locks", []):
			if int(lock.get("level", -1)) == level:
				var e := _edge(String(lock.edge))
				if not e.is_empty():
					var lk := String(lock.kind)
					var bk := "door" if lk == "key" else ("gate" if lk == "lever" else lk)
					var pos := _block_edge(e, true, bk, "lock:" + String(lock.id), true)
					mission_points["lock:" + String(lock.id)] = {kind = "lock", lock_kind = lk, edge = String(e.id), pos = pos, room = String(e.b)}
			if int(lock.get("key_level", -1)) == level and rooms.has(String(lock.key_room)):
				var rm: Dictionary = rooms[String(lock.key_room)]
				mission_points["key:" + String(lock.id)] = {kind = String(lock.kind), lock = String(lock.id), pos = _key_piece(rm, String(lock.kind)), room = String(rm.id)}
		for s: Dictionary in M.get("secrets", []):
			if int(s.get("level", -1)) != level:
				continue
			var e := _edge(String(s.edge))
			if e.is_empty():
				continue
			var at_b := String(s.room) != "" and String(e.a) == String(s.room)
			var pos := _block_edge(e, at_b, "secret", "secret:" + String(s.id))
			_tell(pos, String(s.get("tell", "")), String(e.id))
			mission_points["secret:" + String(s.id)] = {kind = "secret", tell = String(s.get("tell", "")), edge = String(e.id), pos = pos, room = String(s.room)}
		for e: Dictionary in edges:
			if String(e.kind) == "oneway":
				var from := String(e.get("from", e.a))
				var pos := _block_edge(e, from == String(e.b), "door", "oneway:" + String(e.id))
				mission_points["oneway:" + String(e.id)] = {kind = "oneway", edge = String(e.id), from_room = from, pos = pos}
		for t: Dictionary in M.get("traps", []):
			if int(t.get("level", -1)) == level and rooms.has(String(t.room)):
				var rm: Dictionary = rooms[String(t.room)]
				mission_points["trap:" + String(t.id)] = {kind = "trap", trap = String(t.kind), dc = int(t.get("dc", 10)), pos = _trap_plate(rm, String(t.kind)), room = String(rm.id)}
		var ri := 0
		for rw: Dictionary in M.get("rewards", []):
			if int(rw.get("level", -1)) == level and rooms.has(String(rw.room)):
				var rm: Dictionary = rooms[String(rw.room)]
				mission_points["reward:%d" % ri] = {kind = "reward", reward = String(rw.kind), tier = int(rw.get("tier", 1)), pos = _reward(rm, String(rw.kind)), room = String(rm.id), secret = bool(rw.get("secret", false))}
			ri += 1
		for sp: Dictionary in M.get("set_pieces", []):
			if int(sp.get("level", -1)) == level and rooms.has(String(sp.room)):
				var rm: Dictionary = rooms[String(sp.room)]
				_set_piece(rm)
				mission_points["set_piece:" + String(sp.room)] = {kind = "set_piece", purpose = String(rm.purpose), pos = Vector3i(rm.c.x, rm.fy, rm.c.y), room = String(rm.id)}
		for m: Dictionary in M.get("mechanics", []):
			if int(m.get("level", -1)) != level or String(m.get("lock", "")) != "" or not rooms.has(String(m.get("room", ""))):
				continue
			var rm: Dictionary = rooms[String(m.room)]
			var lid := String(m.get("link", ""))
			mission_points["mech:" + String(m.id)] = {kind = String(m.kind), pos = link_points.get(lid, Vector3i(rm.c.x, rm.fy, rm.c.y)), room = String(rm.id), link = lid}
		var boss: Dictionary = M.get("boss", {})
		if int(boss.get("level", -1)) == level and rooms.has(String(boss.get("room", ""))):
			var rm: Dictionary = rooms[String(boss.room)]
			mission_points["boss"] = {kind = "boss", pos = _boss_dais(rm), room = String(rm.id)}

	## A wall spot (as spot) whose stand point, `off` voxels out from its middle, is clear for a body, with a clear way from it to the middle; NONE when the room is too full.
	func _spot_facing(rm: Dictionary, sx: int, sz: int, ht: int, off: int) -> Vector3i:
		for attempt in 14:
			var p := spot(rm, sx, sz, ht, true, 30)
			if p == NONE:
				break
			(rm.props as Array).pop_back()             # taken again below, for the one that is kept
			var o := _wall_dir(rm, Rect2i(p.x, p.z, sx, sz))
			var q := Vector3i(p.x + sx / 2 - o.x * off, p.y, p.z + sz / 2 - o.y * off)
			var ok := _way_clear(rm, q, 5)
			for dz in range(-4, 5, 4):
				for dx in range(-4, 5, 4):
					if not solid(q.x + dx, q.y - 1, q.z + dz):
						ok = false
					for y in range(q.y, q.y + HEAD, 6):
						if not air(q.x + dx, y, q.z + dz):
							ok = false
			if ok:
				(rm.props as Array).append(Rect2i(p.x, p.z, sx, sz))
				return p
		return NONE                                    # too crowded: the caller lays it in the clear middle of the room

	## True when the lane _lane_to_centre would lay from `p` meets nothing already standing.
	func _way_clear(rm: Dictionary, p: Vector3i, half: int) -> bool:
		var c: Vector2i = rm.c
		var a := Rect2i(mini(p.x, c.x) - half, p.z - half, absi(p.x - c.x) + half * 2, half * 2)
		var b := Rect2i(c.x - half, mini(p.z, c.y) - half, half * 2, absi(p.z - c.y) + half * 2)
		for pr: Rect2i in rm.props:
			if pr.intersects(a) or pr.intersects(b):
				return false
		return true

	func _key_piece(rm: Dictionary, kind: String) -> Vector3i:
		var c: Vector2i = rm.c
		if kind == "key":
			var p := _spot_facing(rm, 6, 6, 12, 8)
			if p == NONE:
				put(c.x, rm.fy, c.y, &"bone", 1)
				put(c.x + 1, rm.fy, c.y, SiteDressingKit.GOLD, 3)
				return Vector3i(c.x, rm.fy, c.y)
			box(Vector3i(p.x + 1, p.y, p.z + 1), Vector3i(p.x + 5, p.y + 7, p.z + 5), trim_g)
			put(p.x + 3, p.y + 7, p.z + 3, &"gold", 3)
			put(p.x + 2, p.y + 7, p.z + 3, &"gold", 2)
			var out := _wall_dir(rm, Rect2i(p.x, p.z, 6, 6))
			var pt := Vector3i(p.x + 3 - out.x * 8, p.y, p.z + 3 - out.y * 8)
			_lane_to_centre(rm, pt, 10)
			return pt
		var q := _spot_facing(rm, 8, 4, 30, 7)
		if q == NONE:
			return Vector3i(c.x, rm.fy, c.y)
		var out2 := _wall_dir(rm, Rect2i(q.x, q.z, 8, 4))
		var wx := q.x + 4 + out2.x * 2
		var wz := q.z + 2 + out2.y * 2
		match kind:
			"valve":
				for k in 16:
					var ang := TAU * k / 16.0
					var u := int(round(cos(ang) * 4.0))
					var v := int(round(sin(ang) * 4.0))
					put(wx + (u if out2.x == 0 else 0), q.y + 14 + v, wz + (u if out2.y == 0 else 0), &"rust")
				put(wx, q.y + 14, wz, &"iron")
			"seal":
				for y in range(q.y, q.y + 18):
					for u in range(-3, 4):
						put(wx + (u if out2.x == 0 else 0), y, wz + (u if out2.y == 0 else 0), &"cstone" if y % 5 else &"srune")
			_:
				for y in range(q.y + 10, q.y + 18):
					put(wx, y, wz, &"iron")
				for k in 6:
					put(wx - out2.x * (k / 2), q.y + 16 + k, wz - out2.y * (k / 2), &"dtimber" if k < 5 else &"brass")
		var pt2 := Vector3i(q.x + 4 - out2.x * 7, q.y, q.z + 2 - out2.y * 7)
		_lane_to_centre(rm, pt2, 10)
		return pt2

	func _tell(pos: Vector3i, tell: String, eid: String) -> void:
		match tell:
			"scratches":
				for k in 10:
					var x := pos.x + R.i(-6, 6)
					var z := pos.z + R.i(-6, 6)
					if solid(x, pos.y - 1, z) and air(x, pos.y, z):
						put(x, pos.y - 1, z, &"chalk")
			"bones":
				for k in 4:
					var x2 := pos.x + R.i(-4, 4)
					var z2 := pos.z + R.i(-4, 4)
					if air(x2, pos.y, z2) and solid(x2, pos.y - 1, z2):
						put(x2, pos.y, z2, &"bone", 2)
			"odd_brick":
				for b: Dictionary in blockers:
					if String(b.edge) == eid:
						var lo: Vector3i = b.lo
						var hi: Vector3i = b.hi
						put((lo.x + hi.x) / 2, lo.y + 14, (lo.z + hi.z) / 2, &"sbrick", 0)
			_:
				(anchors.drips as Array).append(Vector3(pos))

	func _trap_plate(rm: Dictionary, kind: String) -> Vector3i:
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		var p := Vector3i(c.x, fy, c.y)
		for d: Dictionary in rm.doors:
			if not bool(d.get("annex", false)):
				var dp: Vector3i = d.p
				var nn: Vector3i = d.n
				var dist := absi(dp.x - c.x) if nn.x != 0 else absi(dp.z - c.y)
				p = Vector3i(dp.x, fy, dp.z) + nn * clampi(dist / 2, 4, 14)
				break
		for dz in range(-3, 3):
			for dx in range(-3, 3):
				if solid(p.x + dx, fy - 1, p.z + dz) and air(p.x + dx, fy, p.z + dz):
					put(p.x + dx, fy - 1, p.z + dz, &"dmortar" if (dx == -3 or dz == -3 or dx == 2 or dz == 2) else &"dflag", 0)
		match kind:
			"dart_wall", "fire_vent", "gas", "flood":
				for dz in range(-1, 1):
					for dx in range(-1, 1):
						if solid(p.x + dx, fy - 1, p.z + dz):
							put(p.x + dx, fy - 1, p.z + dz, &"iron")
			"rune_ward", "spirit_ward":
				put(p.x, fy - 1, p.z, &"srune")
			"snare", "tripwire":
				if air(p.x - 3, fy, p.z):
					put(p.x - 3, fy, p.z, &"rope")
		return p

	func _reward(rm: Dictionary, kind: String) -> Vector3i:
		# a chest spot whose access point in front is clear of pillars and props (larger rooms carry pillar rows)
		var p := NONE
		var pt := Vector3i.ZERO
		for attempt in 14:
			var c := spot(rm, 10, 7, 12, true, 30)
			if c == NONE:
				break
			(rm.props as Array).pop_back()
			var o := _wall_dir(rm, Rect2i(c.x, c.z, 10, 7))
			var q := Vector3i(c.x + 5 - o.x * 9, c.y, c.z + 3 - o.y * 9)
			if p == NONE:
				p = c
				pt = q
			var ok := _way_clear(rm, q, 5)
			for dz in range(-4, 5, 4):
				for dx in range(-4, 5, 4):
					for y in range(q.y, q.y + HEAD, 6):
						if not air(q.x + dx, y, q.z + dz):
							ok = false
			if ok:
				p = c
				pt = q
				break
		if p == NONE:
			return Vector3i(rm.c.x, rm.fy, rm.c.y)
		(rm.props as Array).append(Rect2i(p.x, p.z, 10, 7))
		match kind:
			"hoard":
				vol.fill_cone(Vector3(p.x + 5, p.y, p.z + 3.5), 4.0, 5.0, 1.0, ids(&"gold"), 0.5, p.x, true)
			"lore":
				box(Vector3i(p.x + 3, p.y, p.z + 2), Vector3i(p.x + 7, p.y + 9, p.z + 5), &"dplank")
				box(Vector3i(p.x + 2, p.y + 9, p.z + 1), Vector3i(p.x + 8, p.y + 10, p.z + 6), &"book")
			"relic":
				box(Vector3i(p.x + 2, p.y, p.z + 1), Vector3i(p.x + 8, p.y + 8, p.z + 6), trim_g)
				put(p.x + 5, p.y + 8, p.z + 3, &"gold", 3)
				put(p.x + 5, p.y + 9, p.z + 3, &"lens")
			_:
				box(Vector3i(p.x + 1, p.y, p.z + 1), Vector3i(p.x + 9, p.y + 6, p.z + 6), &"dplank")
				for x: int in [p.x + 2, p.x + 7]:
					for y in range(p.y, p.y + 7):
						put(x, y, p.z + 1, &"iron")
						put(x, y, p.z + 5, &"iron")
				box(Vector3i(p.x + 1, p.y + 6, p.z + 1), Vector3i(p.x + 9, p.y + 7, p.z + 6), &"dplank")
				put(p.x + 5, p.y + 3, p.z + 1, &"gold", 2)
		_lane_to_centre(rm, pt, 10)
		return pt

	func _set_piece(rm: Dictionary) -> void:
		var p := spot(rm, 18, 12, 30, true, 30)
		if p != NONE:
			match style:
				"organic", "terraced", "den", "burrow", "hollow_stone", "rootwork":
					vol.fill_cone(Vector3(p.x + 9, p.y, p.z + 6), 22.0, 7.0, 1.0, ids(rock_g), 0.35, p.x, true)
					if lkind in SiteDungeonBuilder.CRYSTAL_KINDS:
						_ore_veins(rm, &"scrystal")
				"drift":
					_ore_cart(rm)
					vol.fill_cone(Vector3(p.x + 9, p.y, p.z + 6), 9.0, 7.0, 1.0, ids(&"drock"), 0.6, p.x, true)
				_:
					box(Vector3i(p.x, p.y, p.z), Vector3i(p.x + 18, p.y + 4, p.z + 12), trim_g)
					box(Vector3i(p.x + 4, p.y + 4, p.z + 3), Vector3i(p.x + 14, p.y + 12, p.z + 9), &"cstone")
					box(Vector3i(p.x + 7, p.y + 12, p.z + 4), Vector3i(p.x + 11, p.y + 26, p.z + 8), &"cstone")
		for i in 2:
			var b := spot(rm, 5, 5, 14, true, 10)
			if b != NONE:
				_brazier(b + Vector3i(2, 0, 2))

	func _brazier(p: Vector3i) -> void:
		for y in range(p.y, p.y + 6):
			put(p.x, y, p.z, &"iron")
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				put(p.x + dx, p.y + 6, p.z + dz, &"iron")
		put(p.x, p.y + 7, p.z, &"ember", 2)
		(anchors.braziers as Array).append(Vector3(p.x + 0.5, p.y + 8, p.z + 0.5))

	func _boss_dais(rm: Dictionary) -> Vector3i:
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		# a low dais (2 high: one step) round the clear centre; the boss stands on it
		for dz in range(-9, 10):
			for dx in range(-9, 10):
				var x := c.x + dx
				var z := c.y + dz
				var d2 := dx * dx + dz * dz
				if d2 <= 81 and air(x, fy, z) and air(x, fy + 1, z) and solid(x, fy - 1, z):
					var g := trim_g if d2 > 56 else floor_g
					put(x, fy, z, g)
					put(x, fy + 1, z, g)
		for k in 4:
			var b := spot(rm, 5, 5, 14, true, 10)
			if b != NONE:
				_brazier(b + Vector3i(2, 0, 2))
		dark_anchors.append({lo = rm.lo, hi = rm.hi, room = String(rm.id), kind = "boss"})
		return Vector3i(c.x, fy + 2, c.y)

	# ------------------------------------------------------------------------------------------ eras + occupants

	func _breach_overlay() -> void:
		var br: Dictionary = {}
		for e: Dictionary in plan.get("era_layers", []):
			if String(e.get("era", "")) == "breach":
				br = e
		if br.is_empty():
			return
		var cause := String(br.get("cause", ""))
		var blevel := int(br.get("level", -1))
		var strength := 0.3
		if layer == "breach":
			strength = 0.9
		elif blevel >= 0 and absi(blevel - level) == 1:
			strength = 0.55
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if VoxelVolume.hash3(int(rm.c.x), int(rm.c.y), 77) > strength:
				continue
			match cause:
				"delving":
					if style != "drift":
						var ax := 0 if int(rm.hx) >= int(rm.hz) else 2
						_frames(rm.lo, Vector3i(rm.hi.x, mini(int(rm.top), int(rm.fy) + 44), rm.hi.z), ax, 18, rm)
				"collapse":
					_rubble(rm)
					_rubble(rm)
					_wall_patches(rm, rock_g, 2)
				"flood":
					_flood_line(rm)
					_puddles(rm, 4)
				"rebuild":
					_wall_patches(rm, &"sbrick" if wall_g != &"sbrick" else &"dcobble", 4)
					_crates(rm)
		if layer == "breach":
			# the seam: where the breach met the old work, the builder's dressed blocks lie broken on the floor
			var e0 := String(L.get("entry", ""))
			if rooms.has(e0):
				var rm0: Dictionary = rooms[e0]
				for i in 3:
					var p := spot(rm0, 10, 10, 8, true)
					if p != NONE:
						vol.fill_cone(Vector3(p.x + 5, p.y, p.z + 5), 5.0, 5.0, 1.0, ids(builder_wall_g), 0.6, p.x, true)

	func _faction_overlay() -> void:
		var ops := {}
		var fams: Array = fam.keys()
		fams.sort()
		for f: String in fams:
			for op: String in SiteDungeonBuilder.FAMILY_DRESS.get(f, []):
				ops[op] = float(ops.get(op, 0.0)) + float(fam[f])
		if ops.is_empty():
			return
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			var n := mini(9, 1 + int(rm.hx) * int(rm.hz) / 900)
			for i in n:
				match R.pick_w(ops):
					"camp":
						if String(rm.role) in ["room", "hall", "junction", "side"] and R.chance(0.4):
							_campfire(rm)
							_bunk(rm)
					"junk": _junk(rm)
					"crates": _crates(rm)
					"torch_extra":
						var p := spot(rm, 3, 3, 30, true, 8)
						if p != NONE:
							for y in range(p.y, p.y + 14):
								put(p.x + 1, y, p.z + 1, &"dtimber")
							put(p.x + 1, p.y + 14, p.z + 1, &"ember", 2)
							(anchors.torches as Array).append(Vector3(p.x + 1.5, p.y + 16, p.z + 1.5))
					"candles": _candle_cluster(rm)
					"bones": _bone_pile(rm)
					"webs": _webs(rm)
					"coffins":
						if not natural and R.chance(0.4):
							_sarcophagus(rm)
					"nest":
						if R.chance(0.3):
							_nest(rm)
					"droppings":
						(anchors.flies as Array).append(Vector3(rm.c.x, int(rm.fy) + 6, rm.c.y))
						_scorch(rm, &"ddirt", 40)
					"scorch": _scorch(rm, &"sash", 120)
					"hoard":
						if String(rm.role) == "boss":
							_hoard(rm)
					"slime": _slime(rm)
					"rubble": _rubble(rm)
					"crystals":
						if natural:                        # not through laid stone
							_ore_veins(rm, &"scrystal")
					"fungus": _fungus_patch(rm)
					"moss": _hang(rm, &"hmoss", 0.04, 8)

	func _webs(rm: Dictionary) -> void:
		# web sheets across an upper corner (non-solid strands, above the headroom)
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var west := R.chance(0.5)
		var north := R.chance(0.5)
		var cx := lo.x if west else hi.x - 1
		var cz := lo.z if north else hi.z - 1
		var y0 := fy + HEAD + 2
		SiteDressingKit.soft(self, "nets", {pos = Vector3(cx + (0.0 if west else 1.0), y0 + 6 + R.i(0, 8), cz + (0.0 if north else 1.0)),
			x = 1.0 if west else -1.0, z = 1.0 if north else -1.0})
		(anchors.webs as Array).append(Vector3(cx, y0 + 4, cz))

	func _scorch(rm: Dictionary, g: StringName, n: int) -> void:
		var c: Vector2i = rm.c
		var fy := int(rm.fy)
		for k in n:
			var x := c.x + R.i(-int(rm.hx), int(rm.hx))
			var z := c.y + R.i(-int(rm.hz), int(rm.hz))
			if solid(x, fy - 1, z) and air(x, fy, z):
				put(x, fy - 1, z, g)

	func _slime(rm: Dictionary) -> void:
		var p := spot(rm, 10, 10, 6, false, 8)
		if p == NONE:
			return
		(rm.props as Array).pop_back()
		for z in range(p.z, p.z + 10):
			for x in range(p.x, p.x + 10):
				if VoxelVolume.value_noise(x / 3.0, z / 3.0, 5) > 0.5 and solid(x, p.y - 1, z):
					put(x, p.y - 1, z, &"dmoss", 3)

	# ------------------------------------------------------------------------------------------ light + life + gore

	func _lights() -> void:
		var ways: Array = []                     # a passage has a little light of its own, as a room has
		for cb: Dictionary in corr_boxes:
			var lo: Vector3i = cb.lo
			var hi: Vector3i = cb.hi
			var ln := maxi(hi.x - lo.x, hi.z - lo.z)
			if ln < 28 or String(cb.kind) == "crawl":
				continue
			ways.append(Vector3((lo.x + hi.x) * 0.5, hi.y - 14, (lo.z + hi.z) * 0.5))
		anchors["way"] = ways
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if natural:
				if moist > 0.3 or light < 0.4:
					for i in 1 + int(rm.hx) * int(rm.hz) / 1200:
						_fungus_patch(rm)
			elif String(rm.role) in ["hall", "entrance", "boss", "set_piece", "stair_up", "stair_down"] or light > 0.5:
				var b := spot(rm, 5, 5, 14, true, 8)
				if b != NONE:
					_brazier(b + Vector3i(2, 0, 2))

	func _life() -> void:
		var growth := String(amb.get("growth", ""))
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			if moist > 0.35:
				_moss_floor(rm, moist)
				_puddles(rm, int(moist * 4.0))
				_hang(rm, &"hmoss", moist * 0.03, 7)
				_seeps(rm, int(moist * 6.0))
			if growth == "root":
				_hang(rm, &"root", 0.02, 8)
			if fluid == "ice" or bool(amb.get("cold", false)):
				_frost(rm)
			if moist > 0.5:
				(anchors.drips as Array).append(Vector3((rm.c as Vector2i).x + 5, int(rm.top) - 2, (rm.c as Vector2i).y - 3))

	func _moss_floor(rm: Dictionary, m: float) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		var seed := int(rm.c.x) + int(rm.c.y) * 3
		for z in range(lo.z - 1, hi.z + 1):
			for x in range(lo.x - 1, hi.x + 1):
				if VoxelVolume.value_noise(x / 7.0, z / 7.0, seed) < 1.0 - m * 0.5:
					continue
				if solid(x, fy - 1, z) and air(x, fy, z) and (solid(x + 3, fy + 2, z) or solid(x - 3, fy + 2, z) or solid(x, fy + 2, z + 3) or solid(x, fy + 2, z - 3)):
					if vol.get_voxel(x, fy - 1, z) != gid(&"dplank", 1):
						put(x, fy - 1, z, &"dmoss")
				elif solid(x, fy, z) and (air(x + 1, fy, z) or air(x - 1, fy, z) or air(x, fy, z + 1) or air(x, fy, z - 1)):
					for y in range(fy, fy + 1 + int(VoxelVolume.hash3(x, z, 3) * 4.0)):
						if solid(x, y, z):
							put(x, y, z, &"dmoss")

	func _puddles(rm: Dictionary, n: int) -> void:
		for i in n:
			var p := spot(rm, 8, 6, 4, false, 6)
			if p == NONE:
				continue
			(rm.props as Array).pop_back()
			for z in range(p.z + 1, p.z + 5):
				for x in range(p.x + 1, p.x + 7):
					if VoxelVolume.hash3(x, z, 13) < 0.8 and solid(x, p.y - 1, z) and solid(x, p.y - 2, z) and air(x, p.y, z):
						vol.set_voxel(x, p.y - 1, z, 0)
						put(x, p.y - 2, z, &"silt")
						liquid(x, p.y - 1, z)

	func _seeps(rm: Dictionary, n: int) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		for i in n:
			var side := R.i(0, 3)
			var a := R.i(0, maxi(1, ((hi.x - lo.x) if side < 2 else (hi.z - lo.z)) - 1))
			var x := lo.x + a if side < 2 else (lo.x - 1 if side == 2 else hi.x)
			var z := (lo.z - 1 if side == 0 else hi.z) if side < 2 else lo.z + a
			for y in range(fy, mini(int(hi.y) - 2, fy + 30)):
				if solid(x, y, z) and VoxelVolume.hash3(x, y, z) < 0.85:
					put(x, y, z, &"seep")
			(anchors.seeps as Array).append(Vector3(x, fy + 30, z))

	func _hang(rm: Dictionary, g: StringName, p: float, maxlen: int) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		# in curtains, longest at their middle, with bare roof between: single strands all over read as a bed of stakes
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				var clump := VoxelVolume.value_noise(x / 7.0, z / 7.0, 53)
				if clump < 0.68 or VoxelVolume.hash3(x, z, 51) >= p * 14.0:
					continue
				var y := fy + HEAD
				if not air(x, y, z):
					continue
				while y < size.y - 1 and air(x, y, z):
					y += 1
				var ln := mini(int(maxlen * clampf((clump - 0.6) * 4.0, 0.3, 1.0)) - int(VoxelVolume.hash3(x, z, 52) * 3.0), y - fy - (_hung(rm) + 1 if _on_fight(rm, x, z) else HEAD + 2))
				for k in range(1, ln):
					put(x, y - k, z, g)

	func _frost(rm: Dictionary) -> void:
		var lo: Vector3i = rm.lo
		var hi: Vector3i = rm.hi
		var fy := int(rm.fy)
		for z in range(lo.z - 1, hi.z + 1):
			for x in range(lo.x - 1, hi.x + 1):
				if VoxelVolume.value_noise(x / 6.0, z / 6.0, 99) > 0.7 and solid(x, fy - 1, z) and air(x, fy, z):
					put(x, fy - 1, z, &"sice")
		(anchors.cold as Array).append(Vector3(rm.c.x, fy + 10, rm.c.y))

	func _gore() -> void:
		if gore == &"none":
			return
		for da: Dictionary in dark_anchors:
			var rid := String(da.room)
			if not rooms.has(rid):
				continue
			var rm: Dictionary = rooms[rid]
			var fy := int(rm.fy)
			for i in (3 if gore == &"low" else 9):
				var x := R.i(int(rm.lo.x) + 4, int(rm.hi.x) - 4)
				var z := R.i(int(rm.lo.z) + 4, int(rm.hi.z) - 4)
				for dz in range(-2, 3):
					for dx in range(-3, 3):
						if VoxelVolume.hash3(x + dx, z + dz, 61) < 0.6 and solid(x + dx, fy - 1, z + dz) and air(x + dx, fy, z + dz):
							put(x + dx, fy - 1, z + dz, &"stain")
				(anchors.stained as Array).append(Vector3(x, fy, z))
				if gore == &"high" and air(x, fy, z):
					put(x, fy, z, &"bone", 2)

	# ------------------------------------------------------------------------------------------ result

	func result(origin: Vector3i) -> Dictionary:
		var entry := String(L.get("entry", ""))
		var exit_d := String(L.get("exit_down", ""))
		var boss_room := String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
		var hero := boss_room if rooms.has(boss_room) else (exit_d if rooms.has(exit_d) else entry)
		var rooms_out := {}
		for id: String in room_ids:
			var rm: Dictionary = rooms[id]
			var r: Dictionary = rm.r
			var dl: Array = []
			for d: Dictionary in rm.doors:
				dl.append((d.p as Vector3i) + origin)
			rooms_out[id] = {id = id, lo = (rm.lo as Vector3i) + origin, hi = (rm.hi as Vector3i) + origin, floor_y = int(rm.fy) + origin.y,
				shape = String(rm.shape), role = String(rm.role), purpose = String(rm.purpose), zone = int(r.get("zone", 0)),
				depth = int(r.get("depth", 0)), kind = "hero_room" if id == hero else ("vestibule" if id == entry else String(rm.role)),
				exits = dl, centre = Vector3i(int(rm.c.x), int(rm.fy), int(rm.c.y)) + origin}
		var ent_rm: Dictionary = rooms.get(entry, rooms[room_ids[0]])
		var hero_rm: Dictionary = rooms.get(hero, ent_rm)
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(vol.get_data())
		var hx := ctx.finish().hex_encode()
		var lp := {}
		for k: String in link_points:
			lp[k] = (link_points[k] as Vector3i) + origin
		var mp := {}
		for k: String in mission_points:
			var m: Dictionary = (mission_points[k] as Dictionary).duplicate()
			m.pos = (m.pos as Vector3i) + origin
			mp[k] = m
		var dr: Array = []
		for d: Dictionary in doors:
			var d2 := d.duplicate()
			d2.base = (d.base as Vector3i) + origin
			dr.append(d2)
		var st: Array = []
		for s: Dictionary in stairs:
			var s2 := s.duplicate()
			for key: String in ["foot", "top", "lo", "hi"]:
				s2[key] = (s[key] as Vector3i) + origin
			st.append(s2)
		var bl: Array = []
		for b: Dictionary in blockers:
			var b2 := b.duplicate()
			b2.lo = (b.lo as Vector3i) + origin
			b2.hi = (b.hi as Vector3i) + origin
			bl.append(b2)
		var wp: Array = []
		for w: Dictionary in water_pools:
			var w2 := w.duplicate()
			w2.lo = (w.lo as Vector3i) + origin
			w2.hi = (w.hi as Vector3i) + origin
			w2.surface_y = int(w.surface_y) + origin.y
			w2.cx = int(w.cx) + origin.x
			w2.cz = int(w.cz) + origin.z
			wp.append(w2)
		var da: Array = []
		for d: Dictionary in dark_anchors:
			da.append({lo = (d.lo as Vector3i) + origin, hi = (d.hi as Vector3i) + origin, room = d.room, kind = d.kind})
		var wet: Array = []
		for v: Vector3i in anchors.water:
			if air(v.x, v.y, v.z):
				wet.append(v)
		anchors.water = wet
		var an := {}
		var ov := Vector3(origin)
		for k: String in anchors:
			var arr: Array = []
			for v: Variant in anchors[k]:
				if v is Vector3:
					arr.append((v as Vector3) + ov)
				elif v is Vector3i:
					arr.append((v as Vector3i) + origin)
				else:
					arr.append(v)
			an[k] = arr
		var floors := {}
		for id: String in room_ids:
			floors[int(rooms[id].fy)] = true
		var fl: Array = floors.keys()
		fl.sort()
		return {
			format = "realm-site-dungeon-level", site_id = String(plan.get("site_id", "")), level = level,
			kind = lkind, style = style, layer = layer, culture = culture, natural = natural,
			origin = origin, size = size, volume = vol, pal = pal,
			rooms = rooms_out, entry = entry, exit_down = exit_d, hero_room = hero,
			entrance_pos = Vector3i(int(ent_rm.c.x), int(ent_rm.fy), int(ent_rm.c.y)) + origin,
			hero_room_pos = Vector3i(int(hero_rm.c.x), int(hero_rm.fy), int(hero_rm.c.y)) + origin,
			doors = dr, stair_links = st, blockers = bl, water_pools = wp, dark_anchors = da, anchors = an,
			link_points = lp, mission_points = mp, floors = fl, voxel_hash = hx, hash = hx, ms = prof, columns = columns,
		}
