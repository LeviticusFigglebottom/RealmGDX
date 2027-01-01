class_name DungeonGrammar
extends RefCounted
## Deterministic M4 procedural small dungeon generator + operations-only realizer.
## Produces an operations-only dungeon graph on a 3x3 Barony-scaled grid:
##   - 1 Entry Vestibule + 4..6 connected rooms/corridors/alcoves with tactical loops,
##     framed doorways (20x40), and compliant vertical stairs (>= 20 vox wide, rise=4, going=6, headroom >= 40)
##   - 1 oversized Hero Room (2x1 merged chamber):
##       * &"reliquary"  (alias &"flooded_reliquary") - Flooded Reliquary (sunken VoxelLiquid basins + central dais)
##       * &"crypt"      (alias &"collapsed_crypt")   - Collapsed Vaulted Crypt (ashlar vault ribs, ossuary wall, sarcophagi, squatter camp)
##       * &"strongroom" (alias &"bandit_strongroom") - Bandit Strongroom (half-timbered vault, iron portcullis bars, gold chest, war table)
##   - Canonical M4/v1 biome IDs from data/biomes/_index.json (temperate_meadow, mixed_forest, pine_upland,
##     lakeland, deepwood, underdeep) with legacy aliases (meadow, cave) and distinct biome palettes/dressing.
##   - Strict `content.gore` (off / low / full) isolation: only voxels strictly inside `dark_anchors` bounds change.
##
## Determinism contract: uses canonical Step 0 RealmRng (STREAM_CNT_DUNGEON_PLAN); zero raw randf()/randi().
## Multiplayer contract: zero player singletons.

const SIZE := Vector3i(320, 128, 320)
const PITCH := 92                  # 3x3 room cell pitch (voxels)
const ORIGIN_XZ := 68              # cell (0, 0) centre at (68, 68); cell (2, 2) at (252, 252)
const Y_LOWER := 24                # lower tier floor (leaves 24 vox beneath for sunken pools/drains)
const Y_UPPER := 40                # upper tier floor (delta = 16 vox = 4 risers x 4 rise exact)
const ROOM_HALF := 28              # normal room 56x56 interior -> 36-vox gap between rooms
const HERO_HALF_W := 30            # hero room 60 wide x 152 long
const CORR_W := 26                 # corridor width (voxels)
const STAIR_W := 22                # stair width (>= 16 vox per SCALE.md S3)
const STAIR_GOING := 6             # tread depth (>= 5 vox per SCALE.md S2)
const STAIR_RISE := 4              # step rise (<= 4 vox per SCALE.md S1)
const DOOR_W := 20                 # dungeon door opening width (>= 12 vox per SCALE.md D1)
const DOOR_H := 40                 # dungeon door opening height (>= 32 vox per SCALE.md D1)

const THEMES: Array[StringName] = [&"reliquary", &"crypt", &"strongroom"]
const THEME_ALIASES := {
	&"flooded_reliquary": &"reliquary",
	&"collapsed_crypt": &"crypt",
	&"bandit_strongroom": &"strongroom",
}
const ROOM_ROLES: Array[StringName] = [&"guardroom", &"larder", &"barracks", &"study", &"cistern"]

const BIOME_ALIASES := {
	&"meadow": &"temperate_meadow",
	&"cave": &"underdeep",
}

const BIOME_PROFILE := {
	&"mixed_forest":     {moss = 0.28, wall = &"cobble",    root_chance = 0.018, hmoss_chance = 0.016, puddle = false, fungus_extra = 0},
	&"lakeland":         {moss = 0.68, wall = &"cobble",    root_chance = 0.014, hmoss_chance = 0.036, puddle = true,  fungus_extra = 1},
	&"pine_upland":      {moss = 0.08, wall = &"cobble",    root_chance = 0.022, hmoss_chance = 0.006, puddle = false, fungus_extra = 0},
	&"deepwood":         {moss = 0.72, wall = &"cobble",    root_chance = 0.042, hmoss_chance = 0.040, puddle = true,  fungus_extra = 1},
	&"temperate_meadow": {moss = 0.14, wall = &"ashlar",    root_chance = 0.010, hmoss_chance = 0.008, puddle = false, fungus_extra = 0},
	&"underdeep":        {moss = 0.32, wall = &"rock_cave", root_chance = 0.006, hmoss_chance = 0.024, puddle = true,  fungus_extra = 2},
}


static func resolve_biome(biome: StringName) -> StringName:
	var b: StringName = BIOME_ALIASES.get(biome, biome)
	return b if BIOME_PROFILE.has(b) else &"mixed_forest"


static func resolve_theme(theme_kind: StringName) -> StringName:
	return THEME_ALIASES.get(theme_kind, theme_kind)


# ---------- Procedural Plan subclassing canonical game/world/plans/dungeon_plan.gd ----------

## Frozen, $i64-safe serialisable procedural dungeon plan extending canonical DungeonPlan.
## Supports lossless round-trip through native Dictionary, JSON.stringify/parse_string,
## and RealmRng.canonical_json/parse_json_safe (including 64-bit seeds via $i64).
class Plan extends DungeonPlan:
	const PLAN_VERSION := 3

	var biome := &"mixed_forest"
	var theme_kind := &"crypt"
	var gore_level := &"low"
	var upper_floor_y := Y_UPPER

	var entrance_room_id := &""
	var hero_room_id := &""
	var entrance_pos := Vector3i.ZERO
	var hero_room_pos := Vector3i.ZERO

	var corridors: Array = []
	var doors: Array = []
	var stair_links: Array = []
	var loot_anchors: Array = []
	var dark_anchors: Array = []
	var water_pools: Array = []

	# BarrowHalls (the valley's barrow): empty in a plain plan.
	var lairs: Dictionary = {}           # species -> room id
	var roster: Array = []               # occupant lines of this site (DungeonOccupants.ROSTER when empty)
	var burrows: Array = []              # {lo, hi, n, home}
	var refuge: Dictionary = {}          # the chamber somebody can shut himself in (BarrowHalls.dig_refuge); never written out
	var lair_lights: Array = []          # {pos, color, energy, range}, voxel coordinates

	func _init() -> void:
		size = SIZE
		floor_y = Y_LOWER
		upper_floor_y = Y_UPPER
		bay = DungeonBuilder.BAY
		gallery_y = Y_LOWER + 48
		gallery_d = 24
		shaft = Vector2i(160, 160)
		light_dir = Vector3(0.14, -1.0, 0.10)
		origin_story = &"crypt"

	static func _enc_val(v: Variant) -> Variant:
		if v is Vector3i:
			var vi: Vector3i = v
			return [vi.x, vi.y, vi.z]
		if v is Vector2i:
			var v2: Vector2i = v
			return [v2.x, v2.y]
		if v is Vector3:
			var vf: Vector3 = v
			return [vf.x, vf.y, vf.z]
		if v is StringName:
			return String(v)
		if v is Array:
			var out_a: Array = []
			for item in (v as Array):
				out_a.append(_enc_val(item))
			return out_a
		if v is Dictionary:
			var d: Dictionary = v
			var out_d := {}
			for k in d:
				out_d[String(k)] = _enc_val(d[k])
			return out_d
		return v

	func to_dict() -> Dictionary:
		return {
			"version": PLAN_VERSION,
			"seed": seed,
			"biome": String(biome),
			"theme_kind": String(theme_kind),
			"origin_story": String(origin_story),
			"gore_level": String(gore_level),
			"size": _enc_val(size),
			"floor_y": floor_y,
			"upper_floor_y": upper_floor_y,
			"bay": bay,
			"shaft": _enc_val(shaft),
			"light_dir": _enc_val(light_dir),
			"entrance_room_id": String(entrance_room_id),
			"hero_room_id": String(hero_room_id),
			"entrance_pos": _enc_val(entrance_pos),
			"hero_room_pos": _enc_val(hero_room_pos),
			"rooms": _enc_val(rooms),
			"corridors": _enc_val(corridors),
			"doors": _enc_val(doors),
			"stair_links": _enc_val(stair_links),
			"loot_anchors": _enc_val(loot_anchors),
			"dark_anchors": _enc_val(dark_anchors),
			"water_pools": _enc_val(water_pools),
			"ops": _enc_val(ops),
		}

	func to_json() -> String:
		return RealmRng.canonical_json(to_dict())

	static func from_json(text: String) -> Plan:
		var parsed := RealmRng.parse_json_safe(text)
		if not bool(parsed.get("ok", false)) or not (parsed.get("value") is Dictionary):
			return null
		return Plan.from_dict(parsed["value"])

	static func _dec_v3i(v: Variant) -> Vector3i:
		if v is Vector3i:
			return v
		if v is Vector3:
			return Vector3i(int(round(v.x)), int(round(v.y)), int(round(v.z)))
		if v is Array and (v as Array).size() >= 3:
			return Vector3i(int(v[0]), int(v[1]), int(v[2]))
		if v is String:
			var s := (v as String).strip_edges().trim_prefix("(").trim_suffix(")")
			var parts := s.split(",")
			if parts.size() >= 3:
				return Vector3i(int(parts[0].strip_edges()), int(parts[1].strip_edges()), int(parts[2].strip_edges()))
		return Vector3i.ZERO

	static func _dec_v2i(v: Variant) -> Vector2i:
		if v is Vector2i:
			return v
		if v is Vector2:
			return Vector2i(int(round(v.x)), int(round(v.y)))
		if v is Array and (v as Array).size() >= 2:
			return Vector2i(int(v[0]), int(v[1]))
		if v is String:
			var s := (v as String).strip_edges().trim_prefix("(").trim_suffix(")")
			var parts := s.split(",")
			if parts.size() >= 2:
				return Vector2i(int(parts[0].strip_edges()), int(parts[1].strip_edges()))
		return Vector2i.ZERO

	static func _dec_v3(v: Variant) -> Vector3:
		if v is Vector3:
			return v
		if v is Vector3i:
			return Vector3(v)
		if v is Array and (v as Array).size() >= 3:
			return Vector3(float(v[0]), float(v[1]), float(v[2]))
		if v is String:
			var s := (v as String).strip_edges().trim_prefix("(").trim_suffix(")")
			var parts := s.split(",")
			if parts.size() >= 3:
				return Vector3(float(parts[0].strip_edges()), float(parts[1].strip_edges()), float(parts[2].strip_edges()))
		return Vector3.ZERO

	static func _dec_room(raw: Dictionary) -> Dictionary:
		var out := raw.duplicate(true)
		for sk: String in ["id", "kind", "theme_kind", "host", "floor_style", "ceiling_style", "wall_style"]:
			if out.has(sk):
				out[sk] = StringName(str(out[sk]))
		for ik: String in ["floor_y", "ceiling_h", "hero_axis", "ossuary_end", "hero_cam_end"]:
			if out.has(ik):
				out[ik] = int(out[ik])
		for vk: String in ["lo", "hi", "squatter_camp"]:
			if out.has(vk):
				out[vk] = _dec_v3i(out[vk])
		if out.has("dir"):
			out["dir"] = _dec_v2i(out["dir"])
		if out.has("grid"):
			var g_arr: Array[Vector2i] = []
			for g in out["grid"]:
				g_arr.append(_dec_v2i(g))
			out["grid"] = g_arr
		if out.has("exits"):
			var ex_arr: Array[Vector3i] = []
			for ex in out["exits"]:
				ex_arr.append(_dec_v3i(ex))
			out["exits"] = ex_arr
		return out

	static func _dec_record(raw: Dictionary, sn_keys: Array, int_keys: Array, v3i_keys: Array, bool_keys: Array = [], float_keys: Array = []) -> Dictionary:
		var out := raw.duplicate(true)
		for sk: String in sn_keys:
			if out.has(sk):
				out[sk] = StringName(str(out[sk]))
		for ik: String in int_keys:
			if out.has(ik):
				out[ik] = int(out[ik])
		for vk: String in v3i_keys:
			if out.has(vk):
				out[vk] = _dec_v3i(out[vk])
		for bk: String in bool_keys:
			if out.has(bk):
				out[bk] = bool(out[bk])
		for fk: String in float_keys:
			if out.has(fk):
				out[fk] = float(out[fk])
		return out

	static func from_dict(d: Dictionary) -> Plan:
		var p := Plan.new()
		if d.has("seed"):
			p.seed = int(d["seed"])
		if d.has("biome"):
			p.biome = StringName(str(d["biome"]))
		if d.has("theme_kind"):
			p.theme_kind = StringName(str(d["theme_kind"]))
		if d.has("origin_story"):
			p.origin_story = StringName(str(d["origin_story"]))
		if d.has("gore_level"):
			p.gore_level = StringName(str(d["gore_level"]))
		if d.has("size"):
			p.size = _dec_v3i(d["size"])
		if d.has("floor_y"):
			p.floor_y = int(d["floor_y"])
		if d.has("upper_floor_y"):
			p.upper_floor_y = int(d["upper_floor_y"])
		if d.has("bay"):
			p.bay = int(d["bay"])
		if d.has("shaft"):
			p.shaft = _dec_v2i(d["shaft"])
		if d.has("light_dir"):
			p.light_dir = _dec_v3(d["light_dir"])
		if d.has("entrance_room_id"):
			p.entrance_room_id = StringName(str(d["entrance_room_id"]))
		if d.has("hero_room_id"):
			p.hero_room_id = StringName(str(d["hero_room_id"]))
		if d.has("entrance_pos"):
			p.entrance_pos = _dec_v3i(d["entrance_pos"])
		if d.has("hero_room_pos"):
			p.hero_room_pos = _dec_v3i(d["hero_room_pos"])
		if d.has("rooms"):
			p.rooms = {}
			var raw_rooms: Dictionary = d["rooms"]
			for rk in raw_rooms:
				var rkey := StringName(str(rk))
				p.rooms[rkey] = _dec_room(raw_rooms[rk])
		if d.has("corridors"):
			p.corridors = []
			for c: Dictionary in d["corridors"]:
				p.corridors.append(_dec_record(c, ["id", "from", "to"], ["axis", "floor_y", "from_y", "to_y"], ["lo", "hi"], ["is_loop", "is_stair"]))
		if d.has("doors"):
			p.doors = []
			for dr: Dictionary in d["doors"]:
				p.doors.append(_dec_record(dr, ["id", "corridor_id", "room_a", "room_b", "style"], ["w", "h", "depth"], ["base", "n"], ["open", "locked"]))
		if d.has("stair_links"):
			p.stair_links = []
			for st: Dictionary in d["stair_links"]:
				p.stair_links.append(_dec_record(st, ["id", "corridor_id", "from_room", "to_room"], ["y_lo", "y_hi", "axis", "dir", "width", "risers", "going", "ceiling_y", "min_headroom"], ["corr_lo", "corr_hi", "lo", "hi", "foot", "top"], [], ["rise"]))
		if d.has("loot_anchors"):
			p.loot_anchors = []
			for la: Dictionary in d["loot_anchors"]:
				p.loot_anchors.append(_dec_record(la, ["id", "room", "kind"], ["tier"], ["pos"]))
		if d.has("dark_anchors"):
			p.dark_anchors = []
			for da: Dictionary in d["dark_anchors"]:
				p.dark_anchors.append(_dec_record(da, ["id", "room", "kind"], ["wall_axis", "wall_coord", "inward"], ["pos", "bounds_lo", "bounds_hi", "facing"]))
		if d.has("water_pools"):
			p.water_pools = []
			for wp: Dictionary in d["water_pools"]:
				p.water_pools.append(_dec_record(wp, ["room"], ["surface_y", "cx", "cz", "dais_half", "bridge_half"], ["lo", "hi"], ["along_x"]))
		if d.has("ops"):
			p.ops = (d["ops"] as Array).duplicate(true)
		return p


# ---------- Standalone VoxelLiquid WaterField (mirrors SwimController.WaterField when swim_controller absent) ----------

class WaterField extends RefCounted:
	var size: Vector2i
	var levels: PackedFloat32Array
	var scale: float = 1.0 / 16.0
	var offset: Vector3 = Vector3.ZERO

	func _init(p_size: Vector2i, p_scale := 1.0 / 16.0, p_offset := Vector3.ZERO) -> void:
		size = p_size
		scale = p_scale
		offset = p_offset
		levels = PackedFloat32Array()
		levels.resize(size.x * size.y)
		levels.fill(0.0)

	func fill_rect(x0: int, z0: int, x1: int, z1: int, surface_y_vox: float) -> void:
		for z in range(maxi(0, z0), mini(size.y, z1)):
			for x in range(maxi(0, x0), mini(size.x, x1)):
				levels[z * size.x + x] = surface_y_vox

	func build_liquid_mesh(max_run := 8) -> ArrayMesh:
		return VoxelLiquid.build_mesh(levels, size, scale, offset, max_run)

	func query_world_y(world_pos: Vector3) -> float:
		var vx := int(floor(world_pos.x / scale - offset.x))
		var vz := int(floor(world_pos.z / scale - offset.z))
		if vx < 0 or vz < 0 or vx >= size.x or vz >= size.y:
			return -INF
		var lvl := levels[vz * size.x + vx]
		if lvl <= 0.0:
			return -INF
		return (lvl + offset.y) * scale


# ---------- M4 Builder & Kit adapters over canonical game/world/ ----------

class _GrammarBuilder extends DungeonBuilder:
	func _init(dungeon_plan: DungeonPlan = null) -> void:
		super(dungeon_plan if is_instance_valid(dungeon_plan) else Plan.new())
		var b_biome: Variant = plan.get("biome")
		if typeof(b_biome) != TYPE_NIL:
			pal.apply_biome_tint(StringName(b_biome))
		reset_anchors()

	func create_volume() -> void:
		volume.create(plan.size)
		pal.apply_to(volume)

	func reset_anchors() -> void:
		anchors = {
			torches = [], braziers = [], fungus = [], lamps = [], candles = [], hearth = [],
			shaft = Vector3i(), sky = Vector3(), door = Vector3i(), doors = [], steam = [],
			cold = [], stained = [], water = [], drips = [], skeletons = [], seeps = [],
			roosts = [], rats = [], webs = [], flies = [], bugs = [],
		}

	func inside(x: int, y: int, z: int) -> bool:
		return x >= 0 and y >= 0 and z >= 0 and x < nx and y < ny and z < nz

	func carve(lo: Vector3i, hi: Vector3i) -> void:
		var a := lo.clamp(Vector3i.ZERO, plan.size - Vector3i.ONE)
		var b_pt := (hi - Vector3i.ONE).clamp(Vector3i.ZERO, plan.size - Vector3i.ONE)
		if a.x <= b_pt.x and a.y <= b_pt.y and a.z <= b_pt.z:
			volume.fill_box(a, b_pt, 0)

	func box(lo: Vector3i, hi: Vector3i, group: StringName) -> void:
		var grain := group == &"dtimber" or group == &"dplank"
		var d := hi - lo
		var axis := 0 if d.x >= d.y and d.x >= d.z else (1 if d.y >= d.z else 2)
		var g: Array = pal.groups[group]
		var piece := VoxelVolume.hash3(lo.x, lo.y, lo.z)
		for y in range(maxi(lo.y, 0), mini(hi.y, ny)):
			for z in range(maxi(lo.z, 0), mini(hi.z, nz)):
				for x in range(maxi(lo.x, 0), mini(hi.x, nx)):
					if not grain:
						volume.set_voxel(x, y, z, pal.pick(group, x, y, z))
						continue
					var a := [x, y, z][axis] as int
					var c := (y + z) if axis == 0 else ((x + z) if axis == 1 else (x + y))
					var line := VoxelVolume.hash3(c, axis, int(piece * 977.0))
					var s := 1 + int(piece * 1.99) + (1 if line > 0.7 else (-1 if line < 0.2 else 0))
					if VoxelVolume.hash3(x, y, z) < 0.02 or (line < 0.08 and posmod(a, 5) < 3):
						s = 0
					volume.set_voxel(x, y, z, g[clampi(s, 0, g.size() - 1)])

	func put(x: int, y: int, z: int, group: StringName, shade := -1) -> void:
		if not inside(x, y, z):
			return
		var g: Array = pal.groups[group]
		volume.set_voxel(x, y, z, g[clampi(shade, 0, g.size() - 1)] if shade >= 0 else pal.pick(group, x, y, z))

	func liquid(x: int, y: int, z: int) -> void:
		if not inside(x, y, z):
			return
		volume.set_voxel(x, y, z, 0)
		anchors.water.append(Vector3i(x, y, z))
		if solid(x, y - 1, z):
			put(x, y - 1, z, &"silt")

	func solid(x: int, y: int, z: int) -> bool:
		if not inside(x, y, z):
			return false
		return volume.get_voxel(x, y, z) != 0

	func dress_m4(r: Dictionary, floor_style: StringName, ceiling_style: StringName, wall_style := &"cobble", moss_bias := 0.0) -> void:
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				_floor_voxel(x, lo.y - 1, z, floor_style, r)
				_ceiling_voxel(x, hi.y, z, ceiling_style, r)
		for y in range(lo.y, hi.y):
			for z in range(lo.z, hi.z):
				_wall_voxel_m4(Vector3i(lo.x - 1, y, z), Vector3i(1, 0, 0), z, y - lo.y, wall_style, moss_bias)
				_wall_voxel_m4(Vector3i(hi.x, y, z), Vector3i(-1, 0, 0), z, y - lo.y, wall_style, moss_bias)
			for x in range(lo.x, hi.x):
				_wall_voxel_m4(Vector3i(x, y, lo.z - 1), Vector3i(0, 0, 1), x, y - lo.y, wall_style, moss_bias)
				_wall_voxel_m4(Vector3i(x, y, hi.z), Vector3i(0, 0, -1), x, y - lo.y, wall_style, moss_bias)

	func _wall_voxel_m4(p: Vector3i, inward: Vector3i, u: int, height: int, wall_style := &"cobble", moss_bias := 0.0) -> void:
		var a := p + inward
		if not solid(p.x, p.y, p.z) or solid(a.x, a.y, a.z):
			return
		var behind := p - inward
		if wall_style == &"ashlar":
			var course := floori(height / 7.0)
			var along := u + (7 if posmod(course, 2) == 1 else 0)
			if posmod(height, 7) == 0 or posmod(along, 14) == 0:
				put(p.x, p.y, p.z, &"dmortar", 0)
				return
			var blk := floori(along / 14.0)
			var shade := 1 + int(VoxelVolume.hash3(blk, course, 19) * 2.99)
			if height < 7:
				shade = 4
			var moss := VoxelVolume.value_noise(u / 10.0, p.y / 8.0, 11) * (10.0 + moss_bias * 6.0) - float(height)
			if moss > 5.0:
				put(p.x, p.y, p.z, &"dmoss", int(VoxelVolume.hash3(p.x, p.z, p.y) * 3.99))
				return
			put(p.x, p.y, p.z, &"cstone", shade)
			return
		if wall_style == &"rock_cave":
			var c_rk := cobble(u, p.y, 13.0)
			if c_rk.x < 1.1:
				put(p.x, p.y, p.z, &"dmortar", 0)
				return
			var streak := VoxelVolume.value_noise(u / 5.5, p.y / 14.0, 29)
			if streak > 0.78:
				put(p.x, p.y, p.z, &"dplaster", int(streak * 3.0) % 3)
				return
			var rsh := int(c_rk.y * 3.99)
			put(p.x, p.y, p.z, &"drock" if c_rk.y < 0.55 else &"dcobble", rsh)
			return
		var c := cobble(u, p.y, 11.0)
		if c.x < 1.0:
			if wall_style == &"cobble_flush":
				put(p.x, p.y, p.z, &"dmortar", 0)
				return
			volume.set_voxel(p.x, p.y, p.z, 0)
			put(behind.x, behind.y, behind.z, &"dmortar")
			return
		var shade := 1 + int(c.y * 3.99)
		if c.x < 2.2:
			shade -= 1
		if VoxelVolume.hash3(p.x, p.y, p.z) < 0.12:
			shade = clampi(shade + (1 if VoxelVolume.hash3(p.z, p.x, p.y) < 0.5 else -1), 0, 4)
		var moss := VoxelVolume.value_noise(u / 9.0, p.y / 7.0, 11) * (14.0 + moss_bias * 7.0) - float(height)
		if moss > 4.0 and c.x < 3.5 + moss * 0.3:
			put(p.x, p.y, p.z, &"dmoss", int(VoxelVolume.hash3(p.x, p.z, p.y) * 3.99))
			return
		put(p.x, p.y, p.z, &"dcobble", shade)

	func _floor_voxel(x: int, y: int, z: int, style: StringName, r: Dictionary) -> void:
		if not solid(x, y, z) or solid(x, y + 1, z):
			return
		if style == &"plank":
			var board := floori(z / 6.0)
			var run := 30 + int(VoxelVolume.hash3(board, 5, 5) * 30.0)
			var seg := floori((x + board * 17) / float(run))
			if posmod(z, 6) == 0 or posmod(x + board * 17, run) == 0:
				put(x, y, z, &"dark")
			else:
				put(x, y, z, &"dplank", line_shade(x, z, board, seg))
			return
		if style == &"cflag":
			var row := floori(z / 16.0)
			var slab := floori((x + (row % 2) * 9) / 18.0)
			if posmod(z, 16) == 0 or posmod(x + (row % 2) * 9, 18) == 0:
				put(x, y, z, &"dmortar", 0)
			else:
				var sh := int(VoxelVolume.hash3(slab, row, 23) * 3.99)
				put(x, y, z, &"cstone", sh)
			return
		if style == &"flag":
			var row := floori(z / 22.0)
			var w := 20 + int(VoxelVolume.hash3(row, 3, 7) * 14.0)
			var local := x + int(VoxelVolume.hash3(row, 9, 1) * 40.0)
			var slab := floori(float(local) / w)
			if posmod(local, w) == 0 or posmod(z, 22) == 0:
				put(x, y, z, &"ddirt")
				return
			var h := VoxelVolume.hash3(slab, row, 13)
			var shade := int(h * 3.99)
			if VoxelVolume.hash3(x, y, z) < 0.08:
				shade = maxi(shade - 1, 0)
			put(x, y, z, &"dflag", shade)
			return
		var mid := absf((z - ((r.lo as Vector3i).z + (r.hi as Vector3i).z) * 0.5) if (r.hi as Vector3i).x - (r.lo as Vector3i).x > (r.hi as Vector3i).z - (r.lo as Vector3i).z else (x - ((r.lo as Vector3i).x + (r.hi as Vector3i).x) * 0.5))
		var n := VoxelVolume.hash3(x, y, z)
		if n < 0.07 and mid > 6.0:
			put(x, y, z, &"dcobble", 1 + int(n * 40.0))
		else:
			put(x, y, z, &"ddirt", clampi(int(VoxelVolume.value_noise(x / 6.0, z / 6.0, 3) * 3.0) + (1 if mid < 8.0 else 0), 0, 3))

	func _ceiling_voxel(x: int, y: int, z: int, style: StringName, r: Dictionary) -> void:
		if not solid(x, y, z) or solid(x, y - 1, z):
			return
		if style == &"plank":
			var along_x: bool = (r.hi as Vector3i).x - (r.lo as Vector3i).x > (r.hi as Vector3i).z - (r.lo as Vector3i).z
			var across := z if along_x else x
			var board := floori(across / 6.0)
			if posmod(across, 6) == 0:
				put(x, y, z, &"dark")
			else:
				put(x, y, z, &"dplank", int(VoxelVolume.hash3(board, 1, (x if along_x else z) / 24) * 3.99))
		elif style == &"vault":
			var course := floori((x + z) / 14.0)
			if posmod(x, 12) == 0 or posmod(z, 12) == 0:
				put(x, y, z, &"dmortar", 0)
			else:
				put(x, y, z, &"cstone", 1 + int(VoxelVolume.hash3(course, x / 12, z / 12) * 2.99))
		else:
			var c := cobble(x, z, 15.0)
			if c.x < 1.0:
				volume.set_voxel(x, y, z, 0)
				put(x, y + 1, z, &"dmortar")
			else:
				put(x, y, z, &"drock" if c.y < 0.5 else &"dcobble", int(c.y * 3.0) % 4)

	func pillar(c: Vector2i, y0: int, y1: int, half := 5, stone_group := &"dcobble", with_torches := true) -> void:
		for y in range(y0, y1):
			var course := floori((y - y0) / 8.0)
			for z in range(c.y - half, c.y + half):
				for x in range(c.x - half, c.x + half):
					var ex := mini(x - (c.x - half), c.x + half - 1 - x)
					var ez := mini(z - (c.y - half), c.y + half - 1 - z)
					if ex + ez < 2:
						continue
					var edge := mini(ex, ez)
					var joint := posmod(y - y0, 8) == 0
					var block := floori((x + z + course * 5) / 10.0)
					if edge == 0 and joint:
						put(x, y, z, &"dmortar")
					else:
						var sh := 1 + int(VoxelVolume.hash3(block, course, c.x) * 2.99)
						put(x, y, z, stone_group, sh)
		_ring(c, half + 1, y0, y0 + 4, stone_group)
		_ring(c, half + 1, y1 - 5, y1 - 1, &"dtimber")
		for i in 24:
			var a := VoxelVolume.hash3(i, c.x, 3) * TAU
			var p := Vector2(c) + Vector2(cos(a), sin(a)) * (half + 1)
			if not solid(int(p.x), y0, int(p.y)) and solid(int(p.x), y0 - 1, int(p.y)):
				put(int(p.x), y0 - 1, int(p.y), &"dmoss")
		if with_torches and y1 - y0 >= 44:
			torch(Vector3i(c.x, y0 + 32, c.y + half), Vector3i(0, 0, 1))

	func tunnel_frames(r: Dictionary, axis: int, step := 32) -> void:
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		var fy: int = lo.y
		var along_lo := lo.x if axis == 0 else lo.z
		var along_hi := hi.x if axis == 0 else hi.z
		var a0 := lo.z if axis == 0 else lo.x
		var a1 := hi.z if axis == 0 else hi.x
		var top := hi.y
		if a1 - a0 < 18 or top - fy < 36:
			return
		var n := 0
		for s in range(along_lo + 8, along_hi - 8, step):
			n += 1
			_frame_box(axis, s, s + 3, a0, a0 + 3, fy, top - 4, &"dtimber")
			_frame_box(axis, s, s + 3, a1 - 3, a1, fy, top - 4, &"dtimber")
			_frame_box(axis, s, s + 4, a0, a1, top - 4, top, &"dtimber")
			for k in 5:
				_frame_box(axis, s, s + 3, a0 + 3 + k, a0 + 4 + k, top - 9 + k, top - 7 + k, &"dtimber")
				_frame_box(axis, s, s + 3, a1 - 4 - k, a1 - 3 - k, top - 9 + k, top - 7 + k, &"dtimber")
			var t := s + step / 2
			if t < along_hi - 8 and top - fy >= 40:
				var wall := a0 if n % 2 == 0 else a1 - 1
				var nrm := 1 if n % 2 == 0 else -1
				var at := Vector3i(t, fy + 28, wall) if axis == 0 else Vector3i(wall, fy + 28, t)
				var nv := Vector3i(0, 0, nrm) if axis == 0 else Vector3i(nrm, 0, 0)
				if not solid(at.x + nv.x, at.y, at.z + nv.z):
					torch(at, nv)

	func torch(at: Vector3i, n: Vector3i) -> void:
		var side := Vector3i(n.z, 0, n.x)
		var back := at - n
		for by in range(-6, -4):
			if inside(back.x, back.y + by, back.z) and not solid(back.x, back.y + by, back.z):
				put(back.x, back.y + by, back.z, &"dcobble", 1)
		for k in 3:
			var p := at + n * k
			put(p.x, p.y - 6, p.z, &"iron", 0)
		for k in 2:
			var q := at + n * 2 + Vector3i(0, -5 + k, 0)
			for s: int in [-1, 1]:
				var w := q + side * s
				put(w.x, w.y, w.z, &"iron", 1)
		var h := at + n * 2
		for y in range(-6, 1):
			put(h.x, h.y + y, h.z, &"dtimber", 1)
		for y in range(0, 2):
			for s: int in [-1, 0, 1]:
				var w := h + side * s + Vector3i(0, y, 0)
				put(w.x, w.y, w.z, &"dcloth")
		put(h.x, h.y + 2, h.z, &"ember", 2)
		anchors.torches.append(Vector3(h.x + 0.5, h.y + 3.5, h.z + 0.5))

	func brazier_at(x: int, z: int, y0 := -1) -> void:
		var fy := _fy if y0 < 0 else y0
		for i in 3:
			var a := i * TAU / 3.0 + 0.4
			var p := Vector2(x, z) + Vector2(cos(a), sin(a)) * 4.5
			box(Vector3i(int(p.x), fy, int(p.y)), Vector3i(int(p.x) + 2, fy + 11, int(p.y) + 2), &"iron")
		for y in range(fy + 10, fy + 15):
			var rad := 4.8 + (y - fy - 10) * 0.6
			for dz in range(-7, 8):
				for dx in range(-7, 8):
					var d := Vector2(dx, dz).length()
					if d < rad and (d > rad - 1.5 or y == fy + 10):
						put(x + dx, y, z + dz, &"iron", 0 if y < fy + 13 else 1)
					elif d < rad - 1.5 and y == fy + 12:
						put(x + dx, y, z + dz, &"ember", int(VoxelVolume.hash3(dx, y, dz) * 2.99))
		anchors.braziers.append(Vector3(x + 0.5, fy + 14.5, z + 0.5))

	func daylight_shaft(target: Vector2i, floor_level: int, roof_y: int, rad := Vector3(13.0, 5.0, 11.0)) -> void:
		var y := roof_y - 2
		var lean := Vector2(-_light.x, -_light.z) / -_light.y
		while y < ny:
			var p := Vector2(target) + lean * float(y - floor_level)
			var w := 1.0 + 0.25 * sin(y * 0.16)
			volume.fill_blob(Vector3(p.x, y, p.y), Vector3(rad.x * w, rad.y, rad.z * w), PackedInt32Array([0]), 0.30, y)
			y += 3
		anchors.shaft = Vector3i(target.x, floor_level, target.y)
		var top := Vector2(target) + lean * float(ny - floor_level)
		anchors.sky = Vector3(top.x, ny, top.y)
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				var d := Vector2(dx / 14.0, dz / 14.0).length()
				if d > 1.0:
					continue
				var x := target.x + dx
				var z := target.y + dz
				if not solid(x, floor_level - 1, z) or solid(x, floor_level, z):
					continue
				if VoxelVolume.hash3(x, 1, z) < (1.0 - d) * 0.85:
					put(x, floor_level - 1, z, &"dmoss", 1 + int(VoxelVolume.hash3(x, 3, z) * 2.99))
				var rr := VoxelVolume.hash3(x, 7, z)
				if d < 0.65 and rr < 0.14:
					for k in 2 + int(rr * 18.0):
						put(x, floor_level + k, z, &"tuft")
				elif d < 0.5 and rr > 0.98:
					for k in 4:
						put(x, floor_level + k, z, &"fern")

	func build_stair_flight(corr_lo: Vector3i, corr_hi: Vector3i, y_lo: int, y_hi: int, axis: int, dir_to_hi: int, going := 6, step_rise := 4, stone_group := &"dcobble") -> Dictionary:
		var delta := y_hi - y_lo
		var risers := maxi(1, ceili(float(delta) / float(step_rise)))
		var inter_treads := maxi(1, risers - 1)
		var flight_len := inter_treads * going
		var width := (corr_hi.z - corr_lo.z) if axis == 0 else (corr_hi.x - corr_lo.x)
		var span_lo := corr_lo.x if axis == 0 else corr_lo.z
		var span_hi := corr_hi.x if axis == 0 else corr_hi.z
		var flight_s0 := span_lo + (span_hi - span_lo - flight_len) / 2
		var flight_s1 := flight_s0 + flight_len
		var ceil_y := maxi(corr_hi.y, y_hi + 42)
		var box_lo := Vector3i(corr_lo.x, y_lo, corr_lo.z)
		var box_hi := Vector3i(corr_hi.x, ceil_y, corr_hi.z)

		carve(box_lo, box_hi)
		box(Vector3i(box_lo.x, y_lo - 4, box_lo.z), Vector3i(box_hi.x, y_lo, box_hi.z), stone_group)
		dress_m4({lo = box_lo, hi = box_hi}, &"flag", &"rock", &"cobble_flush", 0.2)

		var fill_slab := func(s0: int, s1: int, top_y: int) -> void:
			if s1 <= s0 or top_y <= y_lo:
				return
			if axis == 0:
				box(Vector3i(s0, y_lo, corr_lo.z), Vector3i(s1, top_y, corr_hi.z), stone_group)
				for x in range(s0, s1):
					for z in range(corr_lo.z, corr_hi.z):
						put(x, top_y - 1, z, &"dflag", int(VoxelVolume.hash3(x / 4, top_y, z / 4) * 3.99))
			else:
				box(Vector3i(corr_lo.x, y_lo, s0), Vector3i(corr_hi.x, top_y, s1), stone_group)
				for z in range(s0, s1):
					for x in range(corr_lo.x, corr_hi.x):
						put(x, top_y - 1, z, &"dflag", int(VoxelVolume.hash3(x / 4, top_y, z / 4) * 3.99))

		if dir_to_hi > 0:
			fill_slab.call(flight_s1, span_hi, y_hi)
		else:
			fill_slab.call(span_lo, flight_s0, y_hi)

		for i in inter_treads:
			var top_y := mini(y_hi - 1, y_lo + (i + 1) * step_rise)
			var s0 := (flight_s0 + i * going) if dir_to_hi > 0 else (flight_s1 - (i + 1) * going)
			var s1 := s0 + going
			fill_slab.call(s0, s1, top_y)

		var foot_v: Vector3i
		var top_v: Vector3i
		if axis == 0:
			var zc := (corr_lo.z + corr_hi.z) / 2
			foot_v = Vector3i(span_lo - 4 if dir_to_hi > 0 else span_hi + 4, y_lo, zc)
			top_v = Vector3i(span_hi + 4 if dir_to_hi > 0 else span_lo - 4, y_hi, zc)
		else:
			var xc := (corr_lo.x + corr_hi.x) / 2
			foot_v = Vector3i(xc, y_lo, span_lo - 4 if dir_to_hi > 0 else span_hi + 4)
			top_v = Vector3i(xc, y_hi, span_hi + 4 if dir_to_hi > 0 else span_lo - 4)

		return {
			lo = box_lo,
			hi = box_hi,
			foot = foot_v,
			top = top_v,
			axis = axis,
			dir = dir_to_hi,
			width = width,
			risers = risers,
			rise = float(delta) / float(risers),
			going = going,
			min_headroom = ceil_y - y_hi,
		}

	func drape_life(lo: Vector3i, hi: Vector3i, chance: float, group: StringName, max_len: int, seed_val: int) -> void:
		const MIN_CLEAR := 34
		for z in range(lo.z + 2, hi.z - 2):
			for x in range(lo.x + 2, hi.x - 2):
				var clump := smoothstep(0.4, 0.75, VoxelVolume.value_noise(x / 6.0, z / 6.0, seed_val))
				if VoxelVolume.hash3(x, z, seed_val) > chance * clump * 2.5:
					continue
				var top := hi.y
				while top > lo.y and not (solid(x, top, z) and not solid(x, top - 1, z)):
					top -= 1
				if top <= lo.y + MIN_CLEAR + 2:
					continue
				var room_h := top - 1 - lo.y
				var n := mini(max_len, room_h - MIN_CLEAR)
				n = int(n * (0.35 + 0.65 * VoxelVolume.hash3(x, z, seed_val + 1)))
				if n < 2:
					continue
				for i in n:
					var tip := n - 1 - i
					var shade := 1 if i < 2 else (3 if tip == 0 and group == &"hmoss" else int(VoxelVolume.hash3(x, top - i, z) * 2.99))
					put(x, top - 1 - i, z, group, shade)


class _GrammarKit extends BedroomKit:
	func _init(builder_in: DungeonBuilder) -> void:
		super(builder_in)

	func shield_facing(c: Vector3i, seed: int, facing_z := -1) -> void:
		var face_z := c.z if facing_z < 0 else c.z + 1
		var back_z := c.z + 1 if facing_z < 0 else c.z
		for dy in range(-7, 8):
			for dx in range(-7, 8):
				var r := Vector2(dx, dy).length()
				if r > 7.2:
					continue
				var g := &"iron" if r > 6.2 else (&"brass" if r < 1.5 else &"rug")
				var s := 1 if g == &"rug" else (1 if g == &"brass" else 0)
				if g == &"rug":
					s = 1 if (dx > 0) == (seed % 2 == 0) else 3
					if absi(dx) < 1 or absi(dy) < 1:
						s = 0
				b.put(c.x + dx, c.y + dy, face_z, g, s)
				b.put(c.x + dx, c.y + dy, back_z, &"dtimber", 1)

	func _anchor_ceiling(top: Vector3i, group := &"iron") -> void:
		var y := top.y + 1
		var steps := 0
		while y < b.ny and steps < 6 and not b.solid(top.x, y, top.z):
			b.put(top.x, y, top.z, group, steps % 2)
			y += 1
			steps += 1

	func lantern(top: Vector3i, chain: int) -> void:
		_anchor_ceiling(top, &"iron")
		super(top, chain)

	func herbs(top: Vector3i, seed: int) -> void:
		_anchor_ceiling(top, &"rope")
		super(top, seed)

	func garlic(top: Vector3i) -> void:
		_anchor_ceiling(top, &"rope")
		super(top)

	func cold_lantern(top: Vector3i, chain_len: int) -> void:
		_anchor_ceiling(top, &"iron")
		super(top, chain_len)
		var y0 := top.y - chain_len - 7
		b.put(top.x, y0 + 7, top.z, &"iron", 0)

	func keg(c: Vector3i) -> void:
		for rx: int in [-7, 5]:
			for dx in range(rx, rx + 3):
				for dz in range(-6, 7):
					var saddle_top := -5 if absi(dz) <= 2 else (-4 if absi(dz) <= 4 else -3)
					for dy in range(-8, saddle_top + 1):
						b.put(c.x + dx, c.y + dy, c.z + dz, &"dtimber", 1 if dy == -8 else 2)
		for rz: int in [-5, 4]:
			for dx in range(-7, 8):
				b.put(c.x + dx, c.y - 8, c.z + rz, &"dtimber", 1)
				b.put(c.x + dx, c.y - 7, c.z + rz, &"dtimber", 2)
		super(c)

	func cobweb(o: Vector3i, a: Vector3i, d: Vector3i, size: int) -> void:
		vox(o, a, d, 0, 0, 0, &"linen", 0)
		super(o, a, d, size)


# ---------- canonical Step 0 RealmRng helpers (zero raw randf/randi) ----------

static func _rng_i(seed_val: int, stream: int, idx: int, lo: int, hi_inclusive: int) -> int:
	return RealmRng.draw_int_range(seed_val, stream, RealmRng.STREAM_CNT_DUNGEON_PLAN, idx, 0, lo, hi_inclusive)


static func _rng_f(seed_val: int, stream: int, idx: int) -> float:
	return RealmRng.draw_f01(seed_val, stream, RealmRng.STREAM_CNT_DUNGEON_PLAN, idx, 0)


static func _str_salt(s: String) -> int:
	return RealmRng.hash_string(s) & 0x7FFFFFFF


static func _cell_center(g: Vector2i) -> Vector2i:
	return Vector2i(ORIGIN_XZ + g.x * PITCH, ORIGIN_XZ + g.y * PITCH)


# ---------- planner: graph -> Plan (extends DungeonPlan) ----------

static func generate(seed_val: int, biome: StringName = &"mixed_forest", theme_kind: StringName = &"auto", gore_level: StringName = &"low") -> Plan:
	var plan := Plan.new()
	plan.seed = seed_val
	plan.biome = resolve_biome(biome)
	var resolved_theme := resolve_theme(theme_kind)
	plan.theme_kind = resolved_theme if resolved_theme in THEMES else THEMES[_rng_i(seed_val, 10, 0, 0, THEMES.size() - 1)]
	plan.origin_story = plan.theme_kind
	plan.gore_level = gore_level if gore_level in [&"off", &"low", &"full"] else &"low"
	plan.size = SIZE
	plan.floor_y = Y_LOWER
	plan.upper_floor_y = Y_UPPER
	plan.bay = DungeonBuilder.BAY

	# 1. Pick Hero Room 2x1 pair on the 3x3 grid (12 possible adjacent pairs, varied by seed).
	var pairs: Array = []
	for gz in 3:
		for gx in 2:
			pairs.append([Vector2i(gx, gz), Vector2i(gx + 1, gz), 0])
	for gx in 3:
		for gz in 2:
			pairs.append([Vector2i(gx, gz), Vector2i(gx, gz + 1), 2])
	var hp: Array = pairs[_rng_i(seed_val, 11, 0, 0, pairs.size() - 1)]
	var h0: Vector2i = hp[0]
	var h1: Vector2i = hp[1]
	var hero_axis: int = hp[2]
	var hero_cells: Array[Vector2i] = [h0, h1]

	# 2. Pick Entry Vestibule cell farthest (Manhattan >= 2) from the Hero Room cells.
	var vest_cands: Array[Vector2i] = []
	var max_dist := -1
	for gz in 3:
		for gx in 3:
			var g := Vector2i(gx, gz)
			if g in hero_cells:
				continue
			var d := mini(absi(g.x - h0.x) + absi(g.y - h0.y), absi(g.x - h1.x) + absi(g.y - h1.y))
			if d > max_dist:
				max_dist = d
				vest_cands = [g]
			elif d == max_dist:
				vest_cands.append(g)
	var vest_cell: Vector2i = vest_cands[_rng_i(seed_val, 12, 0, 0, vest_cands.size() - 1)]

	# 3. Grow a connected room graph of 4..5 mid rooms (so 6..7 rooms + alcove) with guaranteed loop potential.
	var target_mid_cells := _rng_i(seed_val, 13, 0, 4, 5)
	var active: Dictionary = {}
	active[vest_cell] = &"vestibule"
	active[h0] = &"hero_room"
	active[h1] = &"hero_room"

	var cur := vest_cell
	var target_h := h0 if (absi(vest_cell.x - h0.x) + absi(vest_cell.y - h0.y) <= absi(vest_cell.x - h1.x) + absi(vest_cell.y - h1.y)) else h1
	var mid_idx := 0
	var x_first := _rng_i(seed_val, 14, 0, 0, 1) == 0
	var guard_iter := 0
	while cur != target_h and guard_iter < 12:
		guard_iter += 1
		var step := Vector2i.ZERO
		if x_first:
			if cur.x != target_h.x:
				step.x = signi(target_h.x - cur.x)
			elif cur.y != target_h.y:
				step.y = signi(target_h.y - cur.y)
		else:
			if cur.y != target_h.y:
				step.y = signi(target_h.y - cur.y)
			elif cur.x != target_h.x:
				step.x = signi(target_h.x - cur.x)
		cur += step
		if not active.has(cur):
			mid_idx += 1
			active[cur] = StringName("room_%d" % mid_idx)

	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var expand_try := 0
	while mid_idx < target_mid_cells and expand_try < 48:
		expand_try += 1
		var loop_frontier: Array[Vector2i] = []
		var any_frontier: Array[Vector2i] = []
		for gz in 3:
			for gx in 3:
				var g := Vector2i(gx, gz)
				if active.has(g):
					continue
				var adj_rooms := {}
				for d: Vector2i in dirs:
					if active.has(g + d):
						adj_rooms[active[g + d]] = true
				if adj_rooms.size() >= 2:
					loop_frontier.append(g)
				if adj_rooms.size() >= 1:
					any_frontier.append(g)
		var pool := loop_frontier if not loop_frontier.is_empty() else any_frontier
		if pool.is_empty():
			break
		var pick: Vector2i = pool[_rng_i(seed_val, 15, expand_try, 0, pool.size() - 1)]
		mid_idx += 1
		active[pick] = StringName("room_%d" % mid_idx)

	# 4. Collect unique room ids and build adjacency edges.
	var room_cells: Dictionary = {}
	for g: Vector2i in active:
		var rid: StringName = active[g]
		if not room_cells.has(rid):
			room_cells[rid] = []
		(room_cells[rid] as Array).append(g)
	var room_ids: Array = room_cells.keys()
	room_ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	var cell_edges: Array = []
	var seen_cell_pair := {}
	for gz in 3:
		for gx in 3:
			var a := Vector2i(gx, gz)
			if not active.has(a):
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b := a + d
				if not active.has(b):
					continue
				var ra: StringName = active[a]
				var rb: StringName = active[b]
				if ra == rb:
					continue
				var k := "%s|%s|%d,%d|%d,%d" % [ra, rb, a.x, a.y, b.x, b.y]
				if not seen_cell_pair.has(k):
					seen_cell_pair[k] = true
					cell_edges.append({a_room = ra, b_room = rb, a_cell = a, b_cell = b, axis = 0 if d.x != 0 else 2})

	var visited := {&"vestibule": true}
	var tree_edges: Array = []
	var extra_edges: Array = []
	var connected_pairs := {}
	var st_iter := 0
	while visited.size() < room_ids.size() and st_iter < 64:
		st_iter += 1
		var cands: Array = []
		for e: Dictionary in cell_edges:
			var va := visited.has(e.a_room)
			var vb := visited.has(e.b_room)
			if va != vb:
				cands.append(e)
		if cands.is_empty():
			break
		var chosen: Dictionary = cands[_rng_i(seed_val, 20, st_iter, 0, cands.size() - 1)]
		tree_edges.append(chosen)
		var pk := _pair_key(chosen.a_room, chosen.b_room)
		connected_pairs[pk] = true
		visited[chosen.a_room] = true
		visited[chosen.b_room] = true

	var loop_cands: Array = []
	for e: Dictionary in cell_edges:
		var pk := _pair_key(e.a_room, e.b_room)
		if not connected_pairs.has(pk):
			loop_cands.append(e)
	var max_loops := mini(2, loop_cands.size())
	for li in max_loops:
		var idx := _rng_i(seed_val, 21, li, 0, loop_cands.size() - 1)
		var chosen: Dictionary = loop_cands[idx]
		loop_cands.remove_at(idx)
		var pk := _pair_key(chosen.a_room, chosen.b_room)
		if not connected_pairs.has(pk):
			connected_pairs[pk] = true
			var lc := chosen.duplicate()
			lc.is_loop = true
			extra_edges.append(lc)

	var all_edges: Array = []
	for e: Dictionary in tree_edges:
		var ec := e.duplicate()
		ec.is_loop = false
		all_edges.append(ec)
	all_edges.append_array(extra_edges)

	# 5. Compute graph depth from vestibule & assign elevation tiers (Upper=40, Lower=24).
	var depth := {&"vestibule": 0}
	var bfs_q: Array[StringName] = [&"vestibule"]
	var bfs_h := 0
	while bfs_h < bfs_q.size():
		var u := bfs_q[bfs_h]
		bfs_h += 1
		for e: Dictionary in all_edges:
			var nxt := &""
			if str(e.a_room) == str(u):
				nxt = e.b_room
			elif str(e.b_room) == str(u):
				nxt = e.a_room
			if nxt != &"" and not depth.has(nxt):
				depth[nxt] = int(depth[u]) + 1
				bfs_q.append(nxt)

	var ascend_to_hero := (plan.theme_kind == &"strongroom" and (posmod(seed_val, 2) == 1))
	var vest_y := Y_LOWER if ascend_to_hero else Y_UPPER
	var hero_y := Y_UPPER if ascend_to_hero else Y_LOWER
	var hero_depth := int(depth.get(&"hero_room", 2))
	var split_depth := maxi(1, hero_depth)

	var room_y := {}
	for rid: StringName in room_ids:
		if rid == &"hero_room":
			room_y[rid] = hero_y
		elif rid == &"vestibule":
			room_y[rid] = vest_y
		else:
			room_y[rid] = vest_y if int(depth.get(rid, 1)) < split_depth else hero_y

	# 6. Materialise room boxes in plan.rooms.
	var profile: Dictionary = BIOME_PROFILE[plan.biome]
	var role_offset := _rng_i(seed_val, 30, 0, 0, ROOM_ROLES.size() - 1)
	var mid_counter := 0
	for rid: StringName in room_ids:
		var fy: int = room_y[rid]
		if rid == &"hero_room":
			var c0 := _cell_center(h0)
			var c1 := _cell_center(h1)
			var lo_x := mini(c0.x, c1.x) - (ROOM_HALF if hero_axis == 0 else HERO_HALF_W)
			var hi_x := maxi(c0.x, c1.x) + (ROOM_HALF if hero_axis == 0 else HERO_HALF_W)
			var lo_z := mini(c0.y, c1.y) - (HERO_HALF_W if hero_axis == 0 else ROOM_HALF)
			var hi_z := maxi(c0.y, c1.y) + (HERO_HALF_W if hero_axis == 0 else ROOM_HALF)
			var hh := 68 if fy == Y_LOWER else 62
			var hero_wall: StringName = &"ashlar" if plan.theme_kind != &"strongroom" else (
				&"rock_cave" if plan.biome == &"underdeep" else &"cobble"
			)
			plan.rooms[rid] = {
				id = rid,
				kind = &"hero_room",
				theme_kind = plan.theme_kind,
				grid = [h0, h1],
				hero_axis = hero_axis,
				lo = Vector3i(lo_x, fy, lo_z),
				hi = Vector3i(hi_x, fy + hh, hi_z),
				floor_y = fy,
				ceiling_h = hh,
				floor_style = &"cflag" if plan.theme_kind != &"strongroom" else &"flag",
				ceiling_style = &"vault" if plan.theme_kind != &"strongroom" else &"plank",
				wall_style = hero_wall,
				exits = [],
				ossuary_end = 1,
				hero_cam_end = 1,
			}
			plan.hero_room_id = rid
			plan.hero_room_pos = Vector3i((lo_x + hi_x) / 2, fy, (lo_z + hi_z) / 2)
		else:
			var g: Vector2i = (room_cells[rid] as Array)[0]
			var cc := _cell_center(g)
			var hw := ROOM_HALF - _rng_i(seed_val, 31, mid_counter, 0, 2)
			var hd := ROOM_HALF - _rng_i(seed_val, 32, mid_counter, 0, 2)
			var ch := 50 + _rng_i(seed_val, 33, mid_counter, 0, 5)
			var role: StringName = &"vestibule" if rid == &"vestibule" else ROOM_ROLES[(role_offset + mid_counter) % ROOM_ROLES.size()]
			if rid != &"vestibule":
				mid_counter += 1
			var fl_style: StringName = &"flag" if role in [&"vestibule", &"guardroom", &"study"] else (&"plank" if role == &"barracks" else &"dirt")
			var ce_style: StringName = &"plank" if role in [&"vestibule", &"barracks", &"study"] else &"rock"
			var wa_style: StringName = profile.wall if role != &"study" else &"ashlar"
			plan.rooms[rid] = {
				id = rid,
				kind = role,
				grid = [g],
				lo = Vector3i(cc.x - hw, fy, cc.y - hd),
				hi = Vector3i(cc.x + hw, fy + ch, cc.y + hd),
				floor_y = fy,
				ceiling_h = ch,
				floor_style = fl_style,
				ceiling_style = ce_style,
				wall_style = wa_style,
				exits = [],
			}
			if rid == &"vestibule":
				plan.entrance_room_id = rid
				plan.entrance_pos = Vector3i(cc.x, fy, cc.y)

	# 7. Add 1 recessed alcove room off a mid-room on a free perimeter wall.
	_attach_alcove(plan, active, seed_val)

	# 8. Build corridor, door, and stair_link records for every edge.
	var corr_idx := 0
	for e: Dictionary in all_edges:
		corr_idx += 1
		var ra: Dictionary = plan.rooms[e.a_room]
		var rb: Dictionary = plan.rooms[e.b_room]
		var ca := _cell_center(e.a_cell)
		var cb := _cell_center(e.b_cell)
		var axis: int = e.axis
		var ya: int = ra.floor_y
		var yb: int = rb.floor_y
		var is_stair := (ya != yb)

		var c_lo: Vector3i
		var c_hi: Vector3i
		if axis == 0:
			var x_start := mini(ra.hi.x, rb.hi.x)
			var x_end := maxi(ra.lo.x, rb.lo.x)
			var zc := ca.y
			var w := STAIR_W if is_stair else CORR_W
			var y_min := mini(ya, yb)
			var y_top := maxi(y_min + 44, maxi(ya, yb) + 44)
			c_lo = Vector3i(x_start, y_min, zc - w / 2)
			c_hi = Vector3i(x_end, y_top, zc + w - w / 2)
			(ra.exits as Array).append(Vector3i(x_start if (ra.hi as Vector3i).x == x_start else x_end, ya, zc))
			(rb.exits as Array).append(Vector3i(x_end if (rb.lo as Vector3i).x == x_end else x_start, yb, zc))
		else:
			var z_start := mini(ra.hi.z, rb.hi.z)
			var z_end := maxi(ra.lo.z, rb.lo.z)
			var xc := ca.x
			var w := STAIR_W if is_stair else CORR_W
			var y_min := mini(ya, yb)
			var y_top := maxi(y_min + 44, maxi(ya, yb) + 44)
			c_lo = Vector3i(xc - w / 2, y_min, z_start)
			c_hi = Vector3i(xc + w - w / 2, y_top, z_end)
			(ra.exits as Array).append(Vector3i(xc, ya, z_start if (ra.hi as Vector3i).z == z_start else z_end))
			(rb.exits as Array).append(Vector3i(xc, yb, z_end if (rb.lo as Vector3i).z == z_end else z_start))

		var cid := StringName("corr_%d" % corr_idx)
		var crecord := {
			id = cid,
			from = e.a_room,
			to = e.b_room,
			lo = c_lo,
			hi = c_hi,
			axis = axis,
			is_loop = bool(e.get("is_loop", false)),
			is_stair = is_stair,
			floor_y = mini(ya, yb),
			from_y = ya,
			to_y = yb,
		}
		plan.corridors.append(crecord)

		if is_stair:
			var y_lo := mini(ya, yb)
			var y_hi := maxi(ya, yb)
			var dir_to_hi := 1
			if axis == 0:
				var x_a_mid: int = (int(ra.lo.x) + int(ra.hi.x)) / 2
				var x_b_mid: int = (int(rb.lo.x) + int(rb.hi.x)) / 2
				dir_to_hi = 1 if ((yb > ya and x_b_mid > x_a_mid) or (ya > yb and x_a_mid > x_b_mid)) else -1
			else:
				var z_a_mid: int = (int(ra.lo.z) + int(ra.hi.z)) / 2
				var z_b_mid: int = (int(rb.lo.z) + int(rb.hi.z)) / 2
				dir_to_hi = 1 if ((yb > ya and z_b_mid > z_a_mid) or (ya > yb and z_a_mid > z_b_mid)) else -1
			var risers := ceili(float(y_hi - y_lo) / float(STAIR_RISE))
			plan.stair_links.append({
				id = StringName("stair_%d" % (plan.stair_links.size() + 1)),
				corridor_id = cid,
				from_room = e.a_room if ya == y_lo else e.b_room,
				to_room = e.b_room if ya == y_lo else e.a_room,
				corr_lo = c_lo,
				corr_hi = c_hi,
				y_lo = y_lo,
				y_hi = y_hi,
				axis = axis,
				dir = dir_to_hi,
				width = STAIR_W,
				risers = risers,
				rise = float(y_hi - y_lo) / float(risers),
				going = STAIR_GOING,
				ceiling_y = c_hi.y,
				min_headroom = c_hi.y - y_hi,
			})
		else:
			var mid_x := (c_lo.x + c_hi.x) / 2
			var mid_z := (c_lo.z + c_hi.z) / 2
			var nrm := Vector3i(1, 0, 0) if axis == 0 else Vector3i(0, 0, 1)
			var style := &"bars" if (str(e.a_room) == "hero_room" or str(e.b_room) == "hero_room") and str(plan.theme_kind) == "strongroom" else &"guest"
			plan.doors.append({
				id = StringName("door_%d" % (plan.doors.size() + 1)),
				corridor_id = cid,
				room_a = e.a_room,
				room_b = e.b_room,
				base = Vector3i(mid_x + (3 if axis == 0 else 0), ya, mid_z + (3 if axis == 2 else 0)),
				n = nrm,
				w = DOOR_W,
				h = DOOR_H,
				depth = 6,
				style = style,
				open = true,
				locked = false,
			})

	# Guarantee Strongroom dungeons always feature at least one iron portcullis (&"bars") doorway.
	if plan.theme_kind == &"strongroom" and not plan.doors.is_empty():
		var has_bars := false
		for dr: Dictionary in plan.doors:
			if str(dr.style) == "bars":
				has_bars = true
				break
		if not has_bars:
			var hr_pos: Vector3i = plan.hero_room_pos
			var best_idx := 0
			var best_d := 1 << 30
			for di in plan.doors.size():
				var db: Vector3i = plan.doors[di].base
				var d2 := (db.x - hr_pos.x) * (db.x - hr_pos.x) + (db.z - hr_pos.z) * (db.z - hr_pos.z)
				if d2 < best_d:
					best_d = d2
					best_idx = di
			plan.doors[best_idx].style = &"bars"

	var hr: Dictionary = plan.rooms[&"hero_room"]
	hr.ossuary_end = _pick_intact_short_end(hr)
	hr.hero_cam_end = 1

	# 9. Declare loot anchors & wall-anchored, exit-clear dark/gore anchors.
	_plan_anchors(plan, seed_val)
	return plan


static func _pick_intact_short_end(hr: Dictionary) -> int:
	var lo: Vector3i = hr.lo
	var hi: Vector3i = hr.hi
	var along_x: bool = int(hr.hero_axis) == 0
	var hi_blocked := 0
	var lo_blocked := 0
	for ex: Vector3i in hr.get("exits", []):
		if along_x:
			if absi(ex.x - hi.x) <= 4:
				hi_blocked += 1
			if absi(ex.x - lo.x) <= 4:
				lo_blocked += 1
		else:
			if absi(ex.z - hi.z) <= 4:
				hi_blocked += 1
			if absi(ex.z - lo.z) <= 4:
				lo_blocked += 1
	if hi_blocked == 0:
		return 1
	if lo_blocked == 0:
		return -1
	return 1 if hi_blocked <= lo_blocked else -1


static func _pair_key(a: StringName, b: StringName) -> String:
	var sa := String(a)
	var sb := String(b)
	return "%s|%s" % [sa, sb] if sa < sb else "%s|%s" % [sb, sa]


static func _attach_alcove(plan: Plan, active: Dictionary, seed_val: int) -> void:
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var host_cands: Array = []
	for rid: StringName in plan.rooms:
		if rid == &"hero_room" or rid == &"vestibule":
			continue
		var r: Dictionary = plan.rooms[rid]
		var g: Vector2i = r.grid[0]
		for d: Vector2i in dirs:
			var ng := g + d
			var in_bounds := ng.x >= 0 and ng.x < 3 and ng.y >= 0 and ng.y < 3
			if in_bounds and active.has(ng):
				continue
			var lo: Vector3i = r.lo
			var hi: Vector3i = r.hi
			var ok := true
			if d.x > 0 and hi.x + 26 >= plan.size.x - 6:
				ok = false
			if d.x < 0 and lo.x - 26 < 6:
				ok = false
			if d.y > 0 and hi.z + 26 >= plan.size.z - 6:
				ok = false
			if d.y < 0 and lo.z - 26 < 6:
				ok = false
			if ok:
				host_cands.append([rid, d])
	if host_cands.is_empty():
		return
	var pick: Array = host_cands[_rng_i(seed_val, 35, 0, 0, host_cands.size() - 1)]
	var hrid: StringName = pick[0]
	var d: Vector2i = pick[1]
	var hr: Dictionary = plan.rooms[hrid]
	var fy: int = hr.floor_y
	var cx: int = ((hr.lo as Vector3i).x + (hr.hi as Vector3i).x) / 2
	var cz: int = ((hr.lo as Vector3i).z + (hr.hi as Vector3i).z) / 2
	var alo: Vector3i
	var ahi: Vector3i
	if d.x > 0:
		alo = Vector3i(hr.hi.x, fy, cz - 14)
		ahi = Vector3i((hr.hi as Vector3i).x + 22, fy + 44, cz + 14)
		(hr.exits as Array).append(Vector3i(hr.hi.x, fy, cz))
	elif d.x < 0:
		alo = Vector3i((hr.lo as Vector3i).x - 22, fy, cz - 14)
		ahi = Vector3i(hr.lo.x, fy + 44, cz + 14)
		(hr.exits as Array).append(Vector3i(hr.lo.x, fy, cz))
	elif d.y > 0:
		alo = Vector3i(cx - 14, fy, hr.hi.z)
		ahi = Vector3i(cx + 14, fy + 44, (hr.hi as Vector3i).z + 22)
		(hr.exits as Array).append(Vector3i(cx, fy, hr.hi.z))
	else:
		alo = Vector3i(cx - 14, fy, (hr.lo as Vector3i).z - 22)
		ahi = Vector3i(cx + 14, fy + 44, hr.lo.z)
		(hr.exits as Array).append(Vector3i(cx, fy, hr.lo.z))
	plan.rooms[&"alcove_1"] = {
		id = &"alcove_1",
		kind = &"alcove",
		host = hrid,
		dir = d,
		grid = [],
		lo = alo,
		hi = ahi,
		floor_y = fy,
		ceiling_h = 44,
		floor_style = &"flag",
		ceiling_style = &"rock",
		wall_style = &"ashlar",
		exits = [Vector3i((alo.x + ahi.x) / 2, fy, (alo.z + ahi.z) / 2)],
	}


static func _make_wall_dark_anchor(id: StringName, r: Dictionary, kind: StringName, prefer_end_landing := false) -> Dictionary:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cands: Array = []
	var along_x: bool = int(r.get("hero_axis", 0)) == 0
	var oss_end: int = int(r.get("ossuary_end", 0))
	if prefer_end_landing:
		if along_x:
			if oss_end != -1:
				cands.append([Vector3i(lo.x - 1, fy - 1, lo.z + 4), Vector3i(lo.x + 11, fy + 22, lo.z + 18), 0, lo.x - 1, 1, Vector3i(lo.x + 4, fy, lo.z + 10)])
				cands.append([Vector3i(lo.x - 1, fy - 1, hi.z - 18), Vector3i(lo.x + 11, fy + 22, hi.z - 4), 0, lo.x - 1, 1, Vector3i(lo.x + 4, fy, hi.z - 10)])
			if oss_end != 1:
				cands.append([Vector3i(hi.x - 11, fy - 1, lo.z + 4), Vector3i(hi.x + 1, fy + 22, lo.z + 18), 0, hi.x, -1, Vector3i(hi.x - 5, fy, lo.z + 10)])
				cands.append([Vector3i(hi.x - 11, fy - 1, hi.z - 18), Vector3i(hi.x + 1, fy + 22, hi.z - 4), 0, hi.x, -1, Vector3i(hi.x - 5, fy, hi.z - 10)])
		else:
			if oss_end != -1:
				cands.append([Vector3i(lo.x + 4, fy - 1, lo.z - 1), Vector3i(lo.x + 18, fy + 22, lo.z + 11), 2, lo.z - 1, 1, Vector3i(lo.x + 10, fy, lo.z + 4)])
				cands.append([Vector3i(hi.x - 18, fy - 1, lo.z - 1), Vector3i(hi.x - 4, fy + 22, lo.z + 11), 2, lo.z - 1, 1, Vector3i(hi.x - 10, fy, lo.z + 4)])
			if oss_end != 1:
				cands.append([Vector3i(lo.x + 4, fy - 1, hi.z - 11), Vector3i(lo.x + 18, fy + 22, hi.z + 1), 2, hi.z, -1, Vector3i(lo.x + 10, fy, hi.z - 5)])
				cands.append([Vector3i(hi.x - 18, fy - 1, hi.z - 11), Vector3i(hi.x - 4, fy + 22, hi.z + 1), 2, hi.z, -1, Vector3i(hi.x - 10, fy, hi.z - 5)])
	cands.append([Vector3i(lo.x + 3, fy - 1, lo.z - 1), Vector3i(lo.x + 17, fy + 20, lo.z + 11), 2, lo.z - 1, 1, Vector3i(lo.x + 9, fy, lo.z + 4)])
	cands.append([Vector3i(hi.x - 17, fy - 1, hi.z - 11), Vector3i(hi.x - 3, fy + 20, hi.z + 1), 2, hi.z, -1, Vector3i(hi.x - 10, fy, hi.z - 5)])
	cands.append([Vector3i(lo.x - 1, fy - 1, hi.z - 17), Vector3i(lo.x + 11, fy + 20, hi.z - 3), 0, lo.x - 1, 1, Vector3i(lo.x + 4, fy, hi.z - 10)])
	cands.append([Vector3i(hi.x - 11, fy - 1, lo.z + 3), Vector3i(hi.x + 1, fy + 20, lo.z + 17), 0, hi.x, -1, Vector3i(hi.x - 5, fy, lo.z + 10)])

	var chosen: Array = cands[0]
	for cand: Array in cands:
		if _clear_of_exits(r, cand[0], cand[1], 10):
			chosen = cand
			break
	var wall_axis: int = int(chosen[2])
	var inward: int = int(chosen[4])
	return {
		id = id,
		room = r.id,
		kind = kind,
		pos = chosen[5],
		bounds_lo = chosen[0],
		bounds_hi = chosen[1],
		wall_axis = wall_axis,
		wall_coord = int(chosen[3]),
		inward = inward,
		facing = Vector3i(inward, 0, 0) if wall_axis == 0 else Vector3i(0, 0, inward),
	}


static func _plan_anchors(plan: Plan, seed_val: int) -> void:
	var hr: Dictionary = plan.rooms[&"hero_room"]
	var hlo: Vector3i = hr.lo
	var hhi: Vector3i = hr.hi
	var hfy: int = hr.floor_y
	var hcx: int = (hlo.x + hhi.x) / 2
	var hcz: int = (hlo.z + hhi.z) / 2
	plan.loot_anchors.append({
		id = &"hero_hoard",
		room = &"hero_room",
		kind = &"reliquary_chest" if plan.theme_kind == &"reliquary" else (&"sarcophagus_hoard" if plan.theme_kind == &"crypt" else &"strongbox_hoard"),
		pos = Vector3i(hcx, hfy, hcz),
		tier = 3,
	})
	plan.dark_anchors.append(_make_wall_dark_anchor(&"hero_dark_1", hr, &"shackle_stain", true))

	var side_idx := 0
	var rkeys := plan.rooms.keys()
	rkeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for rid: StringName in rkeys:
		if rid == &"hero_room" or rid == &"vestibule":
			continue
		var r: Dictionary = plan.rooms[rid]
		var rlo: Vector3i = r.lo
		var rhi: Vector3i = r.hi
		var rfy: int = r.floor_y
		if rid == &"alcove_1":
			plan.loot_anchors.append({
				id = &"alcove_cache",
				room = rid,
				kind = &"alcove_chest",
				pos = Vector3i((rlo.x + rhi.x) / 2, rfy, (rlo.z + rhi.z) / 2),
				tier = 2,
			})
		elif side_idx == 0:
			plan.loot_anchors.append({
				id = StringName("cache_%s" % rid),
				room = rid,
				kind = &"supply_crate",
				pos = Vector3i(rhi.x - 10, rfy, rhi.z - 10),
				tier = 1,
			})
			plan.dark_anchors.append(_make_wall_dark_anchor(&"side_dark_1", r, &"stain_patch", false))
		side_idx += 1
	plan.shaft = Vector2i(hcx + _rng_i(seed_val, 40, 0, -6, 6), hcz + _rng_i(seed_val, 41, 0, -4, 4))


static func _boxes_overlap(a_lo: Vector3i, a_hi: Vector3i, b_lo: Vector3i, b_hi: Vector3i, pad := 0) -> bool:
	return not (
		a_hi.x + pad <= b_lo.x or b_hi.x + pad <= a_lo.x or
		a_hi.z + pad <= b_lo.z or b_hi.z + pad <= a_lo.z
	)


static func _clear_of_dark_anchors(plan: Plan, box_lo: Vector3i, box_hi: Vector3i, pad := 2) -> bool:
	for da: Dictionary in plan.dark_anchors:
		if _boxes_overlap(box_lo, box_hi, da.bounds_lo, da.bounds_hi, pad):
			return false
	return true


static func _clear_of_boxes(placed: Array, box_lo: Vector3i, box_hi: Vector3i, pad := 2) -> bool:
	for pb: Array in placed:
		if _boxes_overlap(box_lo, box_hi, pb[0], pb[1], pad):
			return false
	return true


# ---------- Shared Reliquary Water Field Helper (Single Source of Truth) ----------

static func is_reliquary_dry(x: int, z: int, pool: Dictionary) -> bool:
	var cx: int = int(pool.cx)
	var cz: int = int(pool.cz)
	var dais_half: int = int(pool.get("dais_half", 12))
	var bridge_half: int = int(pool.get("bridge_half", 8))
	var along_x: bool = bool(pool.get("along_x", true))
	var dais_len: int = int(pool.get("dais_len", dais_half))      # the island's half along the room (a square one: the same)
	if absi(x - cx) <= (dais_len if along_x else dais_half) and absi(z - cz) <= (dais_half if along_x else dais_len):
		return true
	var pad: int = int(pool.get("pad", 13))
	var way: int = int(pool.get("way", 9))
	if along_x:
		if absi(z - cz) <= bridge_half:
			return true
	else:
		if absi(x - cx) <= bridge_half:
			return true
	for ex_v in pool.get("exits", []):
		var ex: Vector3i = ex_v
		if absi(x - ex.x) <= pad and absi(z - ex.z) <= pad:
			return true
		if along_x:
			if absi(x - ex.x) <= way and mini(ex.z, cz) <= z and z <= maxi(ex.z, cz):
				return true
		else:
			if absi(z - ex.z) <= way and mini(ex.x, cx) <= x and x <= maxi(ex.x, cx):
				return true
	return false


## Builds a VoxelLiquid-backed WaterField matching every carved water pool in `built`.
## Delegates to SwimController.WaterField when res://surfaces/swim_controller.gd is present;
## otherwise instantiates DungeonGrammar.WaterField with an identical VoxelLiquid API.
static func build_water_field(built: Dictionary, scale := 1.0 / 16.0) -> RefCounted:
	var vol: VoxelVolume = built.volume
	var sz := vol.get_size()
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var wf: RefCounted = null
	if ResourceLoader.exists("res://surfaces/swim_controller.gd"):
		var swim_script := load("res://surfaces/swim_controller.gd")
		if is_instance_valid(swim_script) and is_instance_valid(swim_script.get("WaterField")):
			wf = swim_script.WaterField.new(Vector2i(sz.x, sz.z), scale, Vector3(origin))
	if not is_instance_valid(wf):
		wf = WaterField.new(Vector2i(sz.x, sz.z), scale, Vector3(origin))
	var levels: PackedFloat32Array = wf.get("levels")
	for p: Dictionary in built.get("water_pools", []):
		var plo: Vector3i = (p.lo as Vector3i) - origin
		var phi: Vector3i = (p.hi as Vector3i) - origin
		var sy: float = float(int(p.surface_y) - origin.y) + 0.8
		var local_pool := p.duplicate(true)
		local_pool.cx = int(p.cx) - origin.x
		local_pool.cz = int(p.cz) - origin.z
		var local_exits: Array = []
		for ex_v in p.get("exits", []):
			local_exits.append((ex_v as Vector3i) - origin)
		local_pool.exits = local_exits
		for z in range(maxi(0, plo.z), mini(sz.z, phi.z)):
			for x in range(maxi(0, plo.x), mini(sz.x, phi.x)):
				if not is_reliquary_dry(x, z, local_pool):
					levels[z * sz.x + x] = sy
	wf.set("levels", levels)
	return wf


# ---------- realizer: Plan -> voxels (+ optional VoxelWorld / VoxelVolume stamp) ----------

static func build(plan: Plan, world: Object = null, origin := Vector3i.ZERO) -> Dictionary:
	var b := _GrammarBuilder.new(plan)
	b.create_volume()
	var k := _GrammarKit.new(b)
	var profile: Dictionary = BIOME_PROFILE.get(resolve_biome(plan.biome), BIOME_PROFILE[&"mixed_forest"])

	# Pass 1: Fill solid bedrock.
	b.volume.fill_box(Vector3i.ZERO, plan.size - Vector3i.ONE, b.pal.groups[&"drock"][1])

	# Pass 2: Carve all rooms and corridors (operations-only).
	var rkeys := plan.rooms.keys()
	rkeys.sort_custom(func(a: StringName, b_k: StringName) -> bool: return String(a) < String(b_k))
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		b.carve(r.lo, r.hi)
	for c: Dictionary in plan.corridors:
		b.carve(c.lo, c.hi)

	# Pass 3: Dress walls, floors, and ceilings (order deterministic by sorted room id).
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		b.dress_m4(r, r.floor_style, r.ceiling_style, r.wall_style, float(profile.moss))
	for c: Dictionary in plan.corridors:
		if not bool(c.is_stair):
			b.dress_m4(c, &"flag" if not bool(c.is_loop) else &"dirt", &"plank", profile.wall, float(profile.moss))

	# Pass 4: Build compliant vertical stairs & framed flat-corridor doorways.
	var built_stairs: Array = []
	for st: Dictionary in plan.stair_links:
		var res := b.build_stair_flight(
			st.corr_lo, st.corr_hi,
			int(st.y_lo), int(st.y_hi), int(st.axis), int(st.dir),
			int(st.going), STAIR_RISE,
			&"cstone" if plan.theme_kind == &"crypt" else &"dcobble"
		)
		res.id = st.id
		res.from_room = st.from_room
		res.to_room = st.to_room
		built_stairs.append(res)

	for c: Dictionary in plan.corridors:
		if not bool(c.is_stair):
			b.tunnel_frames(c, int(c.axis), 28)

	var built_doors: Array = []
	for d: Dictionary in plan.doors:
		_build_doorway(b, k, d)
		built_doors.append(d.duplicate(true))

	# Pass 5: Furnish every room (with soul, lighting, keep-clear circulation, and zero dark_anchor overlap!).
	var water_pools: Array = []
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		if rid == &"hero_room":
			_furnish_hero_room(b, k, plan, r, water_pools, profile)
		elif plan.lairs.is_empty() or not BarrowHalls.furnish(b, k, plan, r):
			_furnish_standard_room(b, k, plan, r, profile)

	# Pass 6: Life pass (hanging moss & roots, strictly above HEADROOM >= 34; skip finished plank ceilings!).
	for rid: StringName in rkeys:
		var r: Dictionary = plan.rooms[rid]
		if str(r.get("ceiling_style", &"rock")) == "plank":
			continue
		var rid_salt := _str_salt(String(rid))
		if rid == &"hero_room" and BarrowHalls.clear_air(plan):
			BarrowHalls.drape_edges(b, r, profile, plan.seed + rid_salt)
			continue
		b.drape_life(r.lo, r.hi, float(profile.hmoss_chance), &"hmoss", 8, plan.seed + rid_salt)
		b.drape_life(r.lo, r.hi, float(profile.root_chance), &"root", 6, plan.seed + 97 + rid_salt)

	# Pass 7: Dark / Gore pass (strictly confined to dark_anchors bounding boxes!).
	_apply_dark_anchors(b, k, plan)
	if not plan.lairs.is_empty():
		BarrowHalls.dig_refuge(b, plan)          # last: nothing of the place is laid otherwise for it

	var vhash := _voxel_hash(b.volume.get_data())

	if is_instance_valid(world):
		if world is VoxelWorld:
			var vw := world as VoxelWorld
			var id_map := vw.register_volume_palette(b.volume, true)
			if (origin.x % 64 == 0) and (origin.y % 64 == 0) and (origin.z % 64 == 0):
				vw.import_volume(b.volume, origin, id_map)
			else:
				var stats: Dictionary = vw.get_stats()
				if int(stats.get("sections", 0)) == 0:
					var sz := b.volume.get_size()
					var sec_lo := Vector3i(floori(float(origin.x) / 64.0) * 64, floori(float(origin.y) / 64.0) * 64, floori(float(origin.z) / 64.0) * 64)
					var sec_hi := Vector3i(ceili(float(origin.x + sz.x) / 64.0) * 64, ceili(float(origin.y + sz.y) / 64.0) * 64, ceili(float(origin.z + sz.z) / 64.0) * 64)
					var blank := VoxelVolume.new()
					blank.create(Vector3i(64, 64, 64))
					vw.import_volume(blank, sec_lo, id_map)
					var far_sec := sec_hi - Vector3i(64, 64, 64)
					if far_sec != sec_lo:
						vw.import_volume(blank, far_sec, id_map)
				vw.write_back_volume(b.volume, origin, id_map)
		elif world is VoxelVolume:
			var dst := world as VoxelVolume
			var sz := b.volume.get_size()
			var dsz := dst.get_size()
			for y in mini(sz.y, dsz.y - origin.y):
				for z in mini(sz.z, dsz.z - origin.z):
					for x in mini(sz.x, dsz.x - origin.x):
						dst.set_voxel(origin.x + x, origin.y + y, origin.z + z, b.volume.get_voxel(x, y, z))

	return {
		origin = origin,
		entrance_pos = plan.entrance_pos + origin,
		hero_room_pos = plan.hero_room_pos + origin,
		rooms = _shift_rooms(plan.rooms, origin),
		corridors = _shift_corridors(plan.corridors, origin),
		doors = _shift_doors(built_doors, origin),
		stair_links = _shift_stairs(built_stairs, origin),
		loot_anchors = _shift_loot(plan.loot_anchors, origin),
		dark_anchors = _shift_dark(plan.dark_anchors, origin),
		water_pools = _shift_pools(water_pools, origin),
		anchors = _shift_anchors(b.anchors, origin),
		hash = vhash,
		volume = b.volume,
		pal = b.pal,
		plan = plan,
	}


static func _shift_rooms(rooms: Dictionary, o: Vector3i) -> Dictionary:
	var res := {}
	for rid in rooms:
		var r: Dictionary = (rooms[rid] as Dictionary).duplicate(true)
		if o != Vector3i.ZERO:
			r.lo = (r.lo as Vector3i) + o
			r.hi = (r.hi as Vector3i) + o
			r.floor_y = int(r.floor_y) + o.y
			if r.has("squatter_camp"):
				r.squatter_camp = (r.squatter_camp as Vector3i) + o
			var exs: Array = []
			for ex: Vector3i in r.get("exits", []):
				exs.append(ex + o)
			r.exits = exs
		res[rid] = r
	return res


static func _shift_corridors(corrs: Array, o: Vector3i) -> Array:
	var res: Array = []
	for c_in: Dictionary in corrs:
		var c := c_in.duplicate(true)
		if o != Vector3i.ZERO:
			c.lo = (c.lo as Vector3i) + o
			c.hi = (c.hi as Vector3i) + o
			c.floor_y = int(c.floor_y) + o.y
			c.from_y = int(c.from_y) + o.y
			c.to_y = int(c.to_y) + o.y
		res.append(c)
	return res


static func _shift_doors(doors: Array, o: Vector3i) -> Array:
	var res: Array = []
	for d_in: Dictionary in doors:
		var d := d_in.duplicate(true)
		if o != Vector3i.ZERO:
			d.base = (d.base as Vector3i) + o
		res.append(d)
	return res


static func _shift_stairs(stairs: Array, o: Vector3i) -> Array:
	var res: Array = []
	for st_in: Dictionary in stairs:
		var st := st_in.duplicate(true)
		if o != Vector3i.ZERO:
			st.lo = (st.lo as Vector3i) + o
			st.hi = (st.hi as Vector3i) + o
			st.foot = (st.foot as Vector3i) + o
			st.top = (st.top as Vector3i) + o
		res.append(st)
	return res


static func _shift_loot(loots: Array, o: Vector3i) -> Array:
	var res: Array = []
	for l_in: Dictionary in loots:
		var l := l_in.duplicate(true)
		if o != Vector3i.ZERO:
			l.pos = (l.pos as Vector3i) + o
		res.append(l)
	return res


static func _shift_dark(darks: Array, o: Vector3i) -> Array:
	var res: Array = []
	for d_in: Dictionary in darks:
		var d := d_in.duplicate(true)
		if o != Vector3i.ZERO:
			d.pos = (d.pos as Vector3i) + o
			d.bounds_lo = (d.bounds_lo as Vector3i) + o
			d.bounds_hi = (d.bounds_hi as Vector3i) + o
			if d.has("wall_axis") and d.has("wall_coord"):
				d.wall_coord = int(d.wall_coord) + (o.x if int(d.wall_axis) == 0 else o.z)
		res.append(d)
	return res


static func _shift_pools(pools: Array, o: Vector3i) -> Array:
	var res: Array = []
	for p_in: Dictionary in pools:
		var p := p_in.duplicate(true)
		if o != Vector3i.ZERO:
			p.lo = (p.lo as Vector3i) + o
			p.hi = (p.hi as Vector3i) + o
			p.surface_y = int(p.surface_y) + o.y
			p.cx = int(p.cx) + o.x
			p.cz = int(p.cz) + o.z
			var exs: Array = []
			for ex: Vector3i in p.get("exits", []):
				exs.append(ex + o)
			p.exits = exs
		res.append(p)
	return res


static func _shift_anchors(anc: Dictionary, o: Vector3i) -> Dictionary:
	var res := anc.duplicate(true)
	if o == Vector3i.ZERO:
		return res
	var ov := Vector3(o)
	for k: String in ["torches", "braziers", "fungus", "lamps", "candles", "hearth", "cold", "flies", "steam", "drips", "seeps"]:
		if res.has(k):
			var arr: Array = []
			for v in res[k]:
				arr.append((v as Vector3) + ov if v is Vector3 else (v as Vector3i) + o)
			res[k] = arr
	if res.has("water"):
		var warr: Array = []
		for wv: Vector3i in res.water:
			warr.append(wv + o)
		res.water = warr
	if res.has("shaft") and (res.shaft as Vector3i) != Vector3i.ZERO:
		res.shaft = (res.shaft as Vector3i) + o
	if res.has("sky") and (res.sky as Vector3) != Vector3.ZERO:
		res.sky = (res.sky as Vector3) + ov
	if res.has("doors"):
		for d: Dictionary in res.doors:
			if d.has("hinge"):
				d.hinge = (d.hinge as Vector3) + ov
	if res.has("rats"):
		for rt: Dictionary in res.rats:
			if rt.has("pos"):
				rt.pos = (rt.pos as Vector3) + ov
	return res


# ---------- doorway bulkhead + DungeonKit.door ----------

static func _build_doorway(b: _GrammarBuilder, k: _GrammarKit, d: Dictionary) -> void:
	var base: Vector3i = d.base
	var n: Vector3i = d.n
	var w: int = d.w
	var h: int = d.h
	var depth: int = d.depth
	var side := Vector3i(absi(n.z), 0, absi(n.x))
	for s in range(-w / 2 - 4, w - w / 2 + 4):
		for y in range(0, h + 6):
			var inside_open := s >= -w / 2 and s < w - w / 2 and y < h
			if inside_open:
				continue
			for dep in depth:
				var p := base + side * s - n * dep + Vector3i(0, y, 0)
				if b.inside(p.x, p.y, p.z):
					b.put(p.x, p.y, p.z, &"dcobble", 1 + (posmod(s + y, 3)))
	k.door(base, n, w, h, depth, 0, d.style, bool(d.locked), bool(d.open))
	var torch_pos := base + n + side * (w / 2 + 2) + Vector3i(0, 30, 0)
	if not b.solid(torch_pos.x, torch_pos.y, torch_pos.z):
		b.torch(torch_pos, n)


# ---------- flush floor inlays & biome puddles ----------

static func _floor_rug_inlay(b: _GrammarBuilder, cx: int, fy: int, cz: int, rx: int, rz: int) -> void:
	for dz in range(-rz, rz + 1):
		for dx in range(-rx, rx + 1):
			var e := Vector2(dx / float(rx), dz / float(rz)).length()
			if e > 1.0 or not b.solid(cx + dx, fy - 1, cz + dz) or b.solid(cx + dx, fy, cz + dz):
				continue
			var ring := int(e * 4.5)
			var braid := posmod(int(atan2(dz, dx) * 6.0), 2)
			var grp := &"rug" if ring != 2 else &"apron"
			var sh := (1 + braid) if ring != 2 else 1
			if ring == 4:
				grp = &"gold"
				sh = 1
			b.put(cx + dx, fy - 1, cz + dz, grp, sh)


static func _floor_mosaic_inlay(b: _GrammarBuilder, cx: int, fy: int, cz: int, r: int) -> void:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var dist := Vector2(dx, dz).length()
			if dist > float(r) or not b.solid(cx + dx, fy - 1, cz + dz) or b.solid(cx + dx, fy, cz + dz):
				continue
			if absf(dist - float(r) + 0.5) < 1.1 or absi(dx) == 0 or absi(dz) == 0:
				b.put(cx + dx, fy - 1, cz + dz, &"cstone", 4)
			elif dist < 3.0:
				b.put(cx + dx, fy - 1, cz + dz, &"brass", 0)
			else:
				b.put(cx + dx, fy - 1, cz + dz, &"cstone", 2)


static func _biome_corner_puddle(b: _GrammarBuilder, cx: int, fy: int, cz: int, rad: float) -> void:
	for dz in range(-int(rad) - 1, int(rad) + 2):
		for dx in range(-int(rad) - 1, int(rad) + 2):
			var d := Vector2(dx, dz).length()
			if d <= rad and b.solid(cx + dx, fy - 1, cz + dz) and not b.solid(cx + dx, fy, cz + dz):
				b.put(cx + dx, fy - 1, cz + dz, &"seep" if d > rad * 0.55 else &"dwater", 0 if d > rad * 0.55 else 1)


static func _find_solid_wall_span(b: _GrammarBuilder, r: Dictionary, y0: int, w: int, h: int, prefer_long := true) -> Dictionary:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var along_x: bool = (hi.x - lo.x) >= (hi.z - lo.z)
	var wall_cands: Array = []
	if along_x == prefer_long:
		wall_cands = [
			{o = Vector3i(cx - w / 2, y0, hi.z),     a = Vector3i(1, 0, 0),  d = Vector3i(0, 0, 1)},
			{o = Vector3i(cx + w / 2, y0, lo.z - 1), a = Vector3i(-1, 0, 0), d = Vector3i(0, 0, -1)},
			{o = Vector3i(hi.x, y0, cz - w / 2),     a = Vector3i(0, 0, 1),  d = Vector3i(1, 0, 0)},
			{o = Vector3i(lo.x - 1, y0, cz + w / 2), a = Vector3i(0, 0, -1), d = Vector3i(-1, 0, 0)},
		]
	else:
		wall_cands = [
			{o = Vector3i(hi.x, y0, cz - w / 2),     a = Vector3i(0, 0, 1),  d = Vector3i(1, 0, 0)},
			{o = Vector3i(lo.x - 1, y0, cz + w / 2), a = Vector3i(0, 0, -1), d = Vector3i(-1, 0, 0)},
			{o = Vector3i(cx - w / 2, y0, hi.z),     a = Vector3i(1, 0, 0),  d = Vector3i(0, 0, 1)},
			{o = Vector3i(cx + w / 2, y0, lo.z - 1), a = Vector3i(-1, 0, 0), d = Vector3i(0, 0, -1)},
		]
	for wc: Dictionary in wall_cands:
		var o: Vector3i = wc.o
		var a: Vector3i = wc.a
		var d: Vector3i = wc.d
		var ok := true
		for i in w:
			for ky in range(0, h, 3):
				var wp := o + a * i + Vector3i(0, ky, 0)
				var front := wp - d
				if not b.solid(wp.x, wp.y, wp.z) or b.solid(front.x, front.y, front.z):
					ok = false
					break
			if not ok:
				break
		if ok:
			return wc
	return {}


# ---------- standard room furnishing ----------

static func _furnish_standard_room(b: _GrammarBuilder, k: _GrammarKit, plan: Plan, r: Dictionary, profile: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var role: StringName = r.kind

	var beam_xs: Array[int] = []
	if hi.y - fy >= 46 and role != &"alcove":
		beam_xs = k.beams(lo, hi, 22, 12)
		k.lantern(Vector3i(cx, hi.y - 1, cz), 3)

	if role != &"alcove":
		b.torch(Vector3i(lo.x, fy + 30, lo.z + 8), Vector3i(1, 0, 0))
		b.torch(Vector3i(hi.x - 1, fy + 30, hi.z - 9), Vector3i(-1, 0, 0))

	var ok_box := func(blo: Vector3i, bhi: Vector3i) -> bool:
		return _clear_of_dark_anchors(plan, blo, bhi, 2)

	match role:
		&"vestibule":
			_floor_mosaic_inlay(b, cx, fy, cz, 10)
			if ok_box.call(Vector3i(lo.x + 2, fy, lo.z + 2), Vector3i(lo.x + 12, fy + 14, lo.z + 12)):
				k.crate(Vector3i(lo.x + 2, fy, lo.z + 2), Vector3i(10, 10, 10))
				k.candle(Vector3i(lo.x + 6, fy + 10, lo.z + 6), 3)
			if ok_box.call(Vector3i(lo.x + 2, fy, hi.z - 13), Vector3i(lo.x + 18, fy + 12, hi.z - 2)):
				k.barrel(Vector3i(lo.x + 7, fy, hi.z - 7), 4, 11)
				k.sack(Vector3i(lo.x + 14, fy, hi.z - 6), 3)
			if ok_box.call(Vector3i(hi.x - 14, fy, lo.z + 2), Vector3i(hi.x - 2, fy + 35, lo.z + 14)):
				k.armour(Vector3i(hi.x - 8, fy, lo.z + 8))
			k.boots(Vector3i(hi.x - 14, fy, hi.z - 12), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
			k.rat(Vector3i(hi.x - 6, fy, hi.z - 6), Vector3i(-1, 0, 0))
			if bool(profile.puddle):
				_biome_corner_puddle(b, cx - 10, fy, cz + 10, 4.0)
		&"guardroom":
			k.wainscot(lo, hi, fy + 18)
			_floor_rug_inlay(b, cx, fy, cz, 11, 8)
			if ok_box.call(Vector3i(hi.x - 18, fy, lo.z + 2), Vector3i(hi.x - 2, fy + 16, lo.z + 18)):
				k.table(Vector3i(hi.x - 17, fy, lo.z + 3), 15, 10, 12)
				k.plate(Vector3i(hi.x - 12, fy + 12, lo.z + 7), &"cheese", plan.seed)
				k.mug(Vector3i(hi.x - 6, fy + 12, lo.z + 8), true)
				k.candle(Vector3i(hi.x - 14, fy + 12, lo.z + 5), 3)
				k.stool(Vector3i(hi.x - 10, fy, lo.z + 15))
			if ok_box.call(Vector3i(lo.x + 2, fy, lo.z + 2), Vector3i(lo.x + 15, fy + 35, lo.z + 15)):
				k.armour(Vector3i(lo.x + 8, fy, lo.z + 8))
			if b.solid(lo.x + 12, fy + 24, lo.z - 1):
				k.shield_facing(Vector3i(lo.x + 12, fy + 24, lo.z), plan.seed + 3, 1)
			if ok_box.call(Vector3i(hi.x - 17, fy, hi.z - 14), Vector3i(hi.x - 2, fy + 8, hi.z - 2)):
				k.cat(Vector3i(hi.x - 10, fy, hi.z - 8), &"ginger")
		&"larder":
			if ok_box.call(Vector3i(hi.x - 23, fy, lo.z + 2), Vector3i(hi.x - 2, fy + 16, lo.z + 18)):
				k.keg(Vector3i(hi.x - 12, fy + 8, lo.z + 10))
			if ok_box.call(Vector3i(lo.x + 2, fy, lo.z + 2), Vector3i(lo.x + 13, fy + 13, lo.z + 22)):
				k.barrel(Vector3i(lo.x + 7, fy, lo.z + 7), 4, 12)
				k.crate(Vector3i(lo.x + 2, fy, lo.z + 13), Vector3i(8, 8, 8))
			if ok_box.call(Vector3i(hi.x - 19, fy, hi.z - 13), Vector3i(hi.x - 2, fy + 12, hi.z - 2)):
				k.barrel(Vector3i(hi.x - 7, fy, hi.z - 7), 4, 10)
				k.sack(Vector3i(hi.x - 15, fy, hi.z - 6), 3)
			if hi.y - fy >= 50 and not beam_xs.is_empty():
				var bx0: int = beam_xs[0] + 2
				var bx1: int = beam_xs[beam_xs.size() - 1] + 2
				k.garlic(Vector3i(bx0, hi.y - 8, lo.z + 12))
				k.herbs(Vector3i(bx1, hi.y - 8, hi.z - 12), plan.seed + 5)
			if bool(profile.puddle):
				_biome_corner_puddle(b, lo.x + 12, fy, hi.z - 12, 3.8)
		&"barracks":
			_floor_rug_inlay(b, cx, fy, cz, 10, 9)
			if ok_box.call(Vector3i(lo.x + 2, fy, lo.z + 2), Vector3i(lo.x + 18, fy + 16, lo.z + 18)):
				k.bedroll(Vector3i(lo.x + 3, fy, lo.z + 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 1)
				k.backpack(Vector3i(lo.x + 4, fy, lo.z + 12), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
			if ok_box.call(Vector3i(hi.x - 18, fy, lo.z + 2), Vector3i(hi.x - 2, fy + 16, lo.z + 16)):
				b.brazier_at(hi.x - 9, lo.z + 9, fy)
				k.stool(Vector3i(hi.x - 15, fy, lo.z + 9))
			if ok_box.call(Vector3i(hi.x - 14, fy, hi.z - 14), Vector3i(hi.x - 2, fy + 10, hi.z - 2)):
				k.crate(Vector3i(hi.x - 12, fy, hi.z - 12), Vector3i(10, 9, 10))
			if ok_box.call(Vector3i(lo.x + 2, fy, hi.z - 14), Vector3i(lo.x + 15, fy + 8, hi.z - 2)):
				k.boots(Vector3i(lo.x + 3, fy, hi.z - 10), Vector3i(1, 0, 0), Vector3i(0, 0, 1), false)
		&"study":
			k.wainscot(lo, hi, fy + 16)
			_floor_rug_inlay(b, cx, fy, cz, 10, 8)
			var desk_placed := false
			for dcand: Array in [
				[Vector3i(lo.x + 3, fy, hi.z - 12), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(lo.x + 2, fy, hi.z - 21), Vector3i(lo.x + 28, fy + 22, hi.z - 1)],
				[Vector3i(hi.x - 27, fy, hi.z - 12), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(hi.x - 28, fy, hi.z - 21), Vector3i(hi.x - 2, fy + 22, hi.z - 1)],
				[Vector3i(hi.x - 3, fy, lo.z + 12), Vector3i(-1, 0, 0), Vector3i(0, 0, -1), Vector3i(hi.x - 28, fy, lo.z + 1), Vector3i(hi.x - 2, fy + 22, lo.z + 21)],
			]:
				if _clear_of_exits(r, dcand[3], dcand[4], 6) and ok_box.call(dcand[3], dcand[4]):
					k.desk(dcand[0], dcand[1], dcand[2])
					desk_placed = true
					break
			if ok_box.call(Vector3i(hi.x - 17, fy, lo.z + 2), Vector3i(hi.x - 2, fy + 16, lo.z + 13)):
				k.chest(Vector3i(hi.x - 16, fy, lo.z + 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
			if ok_box.call(Vector3i(lo.x + 2, fy, lo.z + 2), Vector3i(lo.x + 12, fy + 16, lo.z + 12)):
				k.candelabra(Vector3i(lo.x + 6, fy, lo.z + 6))
			if not desk_placed and ok_box.call(Vector3i(hi.x - 16, fy, hi.z - 12), Vector3i(hi.x - 4, fy + 18, hi.z - 2)):
				k.crate(Vector3i(hi.x - 14, fy, hi.z - 10), Vector3i(10, 9, 8))
				k.item(&"books", Vector3i(hi.x - 13, fy + 9, hi.z - 8), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 7)
			if ok_box.call(Vector3i(lo.x + 2, fy, lo.z + 11), Vector3i(lo.x + 12, fy + 16, lo.z + 20)):
				k.crate(Vector3i(lo.x + 3, fy, lo.z + 12), Vector3i(7, 7, 7))
				k.item(&"skull_candle", Vector3i(lo.x + 4, fy + 7, lo.z + 13), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 9)
			var wm := _find_solid_wall_span(b, r, fy + 19, 16, 12, true)
			if not wm.is_empty():
				k.wall_map(wm.o, wm.a, wm.d, 16, 12, plan.seed + 19)
			k.cobweb(Vector3i(lo.x, hi.y - 1, lo.z), Vector3i(1, 0, 0), Vector3i(0, 0, 1), 8)
		&"cistern":
			_floor_mosaic_inlay(b, cx, fy, cz, 8)
			if ok_box.call(Vector3i(lo.x + 2, fy, lo.z + 2), Vector3i(lo.x + 16, fy + 10, lo.z + 16)):
				b.fungus(lo.x + 9, lo.z + 9, fy, 5 + int(profile.fungus_extra))
			if ok_box.call(Vector3i(hi.x - 16, fy, hi.z - 16), Vector3i(hi.x - 2, fy + 10, hi.z - 2)):
				b.fungus(hi.x - 9, hi.z - 9, fy, 4 + int(profile.fungus_extra))
			if ok_box.call(Vector3i(hi.x - 18, fy, lo.z + 2), Vector3i(hi.x - 2, fy + 12, lo.z + 14)):
				k.barrel(Vector3i(hi.x - 7, fy, lo.z + 7), 4, 11)
				k.sack(Vector3i(hi.x - 14, fy, lo.z + 6), 3)
			for dz in range(lo.z + 4, lo.z + 13):
				for dx in range(hi.x - 14, hi.x - 5):
					if Vector2(dx - (hi.x - 9.5), dz - (lo.z + 8.5)).length() <= 4.0:
						b.liquid(dx, fy - 1, dz)
		&"alcove":
			var d: Vector2i = r.get("dir", Vector2i(1, 0))
			var back_x := hi.x - 7 if d.x > 0 else (lo.x + 7 if d.x < 0 else cx)
			var back_z := hi.z - 7 if d.y > 0 else (lo.z + 7 if d.y < 0 else cz)
			k.candelabra(Vector3i(back_x, fy, back_z))
			k.crate(Vector3i(mini(back_x + 4, hi.x - 7), fy, mini(back_z + 4, hi.z - 7)), Vector3i(6, 6, 6))
			b.fungus(lo.x + 5, lo.z + 5, fy, 3 + int(profile.fungus_extra))

	if int(profile.fungus_extra) >= 2 and role != &"cistern" and role != &"alcove":
		if ok_box.call(Vector3i(lo.x + 4, fy, hi.z - 14), Vector3i(lo.x + 14, fy + 8, hi.z - 4)):
			b.fungus(lo.x + 8, hi.z - 9, fy, 4)


# ---------- Hero Room furnishing (3 distinct dark-fantasy showpieces) ----------

static func _is_hero_pos_clear(b: _GrammarBuilder, hp: Vector3i) -> bool:
	var vol: VoxelVolume = b.volume
	var entries: Array = b.pal.get("_entries")
	if not b.inside(hp.x, hp.y - 1, hp.z) or not b.inside(hp.x, hp.y + 25, hp.z):
		return false
	var fl := vol.get_voxel(hp.x, hp.y - 1, hp.z)
	if fl == 0 or float(entries[fl][1]) > 0.0:
		return false
	for dy in range(0, 26):
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if dx * dx + dz * dz <= 16:
					if not b.inside(hp.x + dx, hp.y + dy, hp.z + dz):
						return false
					var vid := vol.get_voxel(hp.x + dx, hp.y + dy, hp.z + dz)
					if vid != 0 and float(entries[vid][1]) <= 0.0:
						return false
	return true


static func _furnish_hero_room(b: _GrammarBuilder, k: _GrammarKit, plan: Plan, r: Dictionary, water_pools: Array, profile: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var along_x: bool = int(r.hero_axis) == 0

	if plan.theme_kind != &"strongroom":
		if along_x:
			for rx in range(lo.x + 24, hi.x - 16, 28):
				for z in range(lo.z, hi.z):
					var dz := absf(z + 0.5 - cz)
					var half_span := float(hi.z - lo.z) * 0.5
					var rib_y := hi.y - 2 - int((dz / maxf(half_span, 1.0)) * (dz / maxf(half_span, 1.0)) * 12.0)
					for y in range(maxi(rib_y, fy + 44), hi.y):
						b.put(rx, y, z, &"cstone", 3)
						b.put(rx + 1, y, z, &"cstone", 2)
		else:
			for rz in range(lo.z + 24, hi.z - 16, 28):
				for x in range(lo.x, hi.x):
					var dx := absf(x + 0.5 - cx)
					var half_span := float(hi.x - lo.x) * 0.5
					var rib_y := hi.y - 2 - int((dx / maxf(half_span, 1.0)) * (dx / maxf(half_span, 1.0)) * 12.0)
					for y in range(maxi(rib_y, fy + 44), hi.y):
						b.put(x, y, rz, &"cstone", 3)
						b.put(x, y, rz + 1, &"cstone", 2)

	match plan.theme_kind:
		&"reliquary":
			_furnish_flooded_reliquary(b, k, plan, r, water_pools, along_x, profile)
		&"crypt":
			_furnish_vaulted_crypt(b, k, plan, r, along_x, profile)
		&"strongroom":
			_furnish_bandit_strongroom(b, k, plan, r, along_x, profile)


static func _furnish_flooded_reliquary(b: _GrammarBuilder, k: _GrammarKit, plan: Plan, r: Dictionary, water_pools: Array, along_x: bool, profile: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2

	var pool_lo := Vector3i(lo.x + 6, fy - 12, lo.z + 3) if along_x else Vector3i(lo.x + 3, fy - 12, lo.z + 6)
	var pool_hi := Vector3i(hi.x - 6, fy, hi.z - 3) if along_x else Vector3i(hi.x - 3, fy, hi.z - 6)
	var water_surface_y := fy - 2
	var pool_rec := {
		room = &"hero_room",
		lo = pool_lo,
		hi = pool_hi,
		surface_y = water_surface_y,
		along_x = along_x,
		cx = cx,
		cz = cz,
		dais_half = 17 if plan.lairs.is_empty() else 69,      # BarrowHalls: an island to fight on, and ways as wide as any
		dais_len = 17 if plan.lairs.is_empty() else 124,      # past the hero's stone (107): a body walks round behind it
		bridge_half = 7 if plan.lairs.is_empty() else 26,
		pad = 13 if plan.lairs.is_empty() else 28,
		way = 9 if plan.lairs.is_empty() else 26,
		exits = (r.exits as Array).duplicate(),
	}
	for z in range(pool_lo.z, pool_hi.z):
		for x in range(pool_lo.x, pool_hi.x):
			if is_reliquary_dry(x, z, pool_rec):
				continue
			for y in range(pool_lo.y, fy):
				b.volume.set_voxel(x, y, z, 0)
			b.put(x, pool_lo.y - 1, z, &"silt")
			b.liquid(x, water_surface_y, z)
	water_pools.append(pool_rec)

	var px_off := 28 if along_x else 17
	var pz_off := 17 if along_x else 28
	if not plan.lairs.is_empty():                              # the pillars at the edge of the island, not in it
		px_off = 92 if along_x else 60
		pz_off = 60 if along_x else 92
		# the altar at the end of the island farther from the doors, the floor before it open
		var sg := 1
		var far := -1
		for s: int in [-1, 1]:
			var d := 1 << 20
			for ex: Vector3i in r.exits:
				d = mini(d, absi((ex.x - cx if along_x else ex.z - cz) - s * 88))
			if d > far:
				far = d
				sg = s
		if along_x:
			cx += sg * 88
		else:
			cz += sg * 88
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			var pc := Vector2i(int(pool_rec.cx) + sx * px_off, int(pool_rec.cz) + sz * pz_off)
			if pc.x > lo.x + 6 and pc.x < hi.x - 6 and pc.y > lo.z + 6 and pc.y < hi.z - 6:
				b.pillar(pc, pool_lo.y - 1, hi.y, 4, &"cstone", true)

	if not plan.lairs.is_empty():
		BarrowHalls.lay_the_hero(b, k, plan, r, Vector3i(cx, fy, cz), Vector3i(signi(cx - int(pool_rec.cx)), 0, signi(cz - int(pool_rec.cz))))
	elif along_x:
		b.box(Vector3i(cx - 5, fy, cz - 7), Vector3i(cx + 6, fy + 4, cz + 8), &"cstone")
		k.chest(Vector3i(cx - 4, fy + 4, cz + 7), Vector3i(0, 0, -1), Vector3i(1, 0, 0), true)
		k.candelabra(Vector3i(cx + 7, fy, cz - 7))
		k.candelabra(Vector3i(cx + 7, fy, cz + 7))
	else:
		b.box(Vector3i(cx - 7, fy, cz - 5), Vector3i(cx + 8, fy + 4, cz + 6), &"cstone")
		k.chest(Vector3i(cx - 7, fy + 4, cz - 4), Vector3i(1, 0, 0), Vector3i(0, 0, 1), true)
		k.candelabra(Vector3i(cx - 7, fy, cz + 7))
		k.candelabra(Vector3i(cx + 7, fy, cz + 7))

	var lx := int(pool_rec.cx)
	var lz := int(pool_rec.cz)
	var air := BarrowHalls.clear_air(plan)          # over the floor he fights on they hang short, by the side walls
	var aside := ((hi.z - lo.z) if along_x else (hi.x - lo.x)) / 2 - 12 if air else 0
	var by := Vector3i(lx - (36 if along_x else aside), hi.y - 1, lz - (aside if along_x else 36))
	if air:
		k.lantern(by, 1)                           # (the cold one is a white pane with no light round it, and burns on in the king's dark)
	else:
		k.cold_lantern(by, 10)
	k.lantern(Vector3i(lx + (36 if along_x else aside), hi.y - 1, lz + (aside if along_x else 36)), 1 if air else 8)

	b.daylight_shaft(Vector2i(cx, cz), fy, hi.y, Vector3(11.0, 5.0, 11.0))
	var fcount := 6 + int(profile.fungus_extra) * 2
	b.fungus(lo.x + 8, hi.z - 8, fy, fcount)
	b.fungus(hi.x - 8, lo.z + 8, fy, fcount)
	if plan.biome == &"deepwood":
		b.fungus(lo.x + 8, lo.z + 8, fy, 5)
		b.fungus(hi.x - 8, hi.z - 8, fy, 5)
	var rexp_cands: Array[Vector3i] = [
		Vector3i(cx - 4, fy, cz + 12) if along_x else Vector3i(cx + 12, fy, cz - 4),
		Vector3i(cx - 4, fy, cz - 12) if along_x else Vector3i(cx - 12, fy, cz - 4),
		Vector3i(cx + 4, fy, cz + 12) if along_x else Vector3i(cx + 12, fy, cz + 4),
		Vector3i(cx + 4, fy, cz - 12) if along_x else Vector3i(cx - 12, fy, cz + 4),
	]
	if r.has("bier"):                      # the Hollowbone Barrow: before the bier, looking at him
		var toward: Vector3i = (r.bier as Dictionary).toward
		for back: int in [26, 32, 40]:
			rexp_cands.push_front(Vector3i(cx, fy, cz) - toward * back)
	plan.hero_room_pos = rexp_cands[0]
	for ep: Vector3i in rexp_cands:
		if _clear_of_dark_anchors(plan, ep - Vector3i(5, 0, 5), ep + Vector3i(5, 26, 5), 1) and _is_hero_pos_clear(b, ep):
			plan.hero_room_pos = ep
			break


static func _clear_of_exits(r: Dictionary, box_lo: Vector3i, box_hi: Vector3i, margin := 16) -> bool:
	for ex: Vector3i in r.get("exits", []):
		if ex.x >= box_lo.x - margin and ex.x <= box_hi.x + margin and ex.z >= box_lo.z - margin and ex.z <= box_hi.z + margin:
			return false
	return true


static func _furnish_vaulted_crypt(b: _GrammarBuilder, k: _GrammarKit, plan: Plan, r: Dictionary, along_x: bool, profile: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2
	var oss_end: int = int(r.get("ossuary_end", 1))
	var placed: Array = []

	if along_x:
		var ox := hi.x - 1 if oss_end > 0 else lo.x
		var back_dx := 1 if oss_end > 0 else -1
		for z in range(lo.z + 6, hi.z - 6):
			for y in range(fy + 4, hi.y - 8):
				if not b.solid(ox + back_dx, y, z):
					continue
				_ossuary_voxel(b, ox, y, z, z, y - fy)
	else:
		var oz := hi.z - 1 if oss_end > 0 else lo.z
		var back_dz := 1 if oss_end > 0 else -1
		for x in range(lo.x + 6, hi.x - 6):
			for y in range(fy + 4, hi.y - 8):
				if not b.solid(x, y, oz + back_dz):
					continue
				_ossuary_voxel(b, x, y, oz, x, y - fy)

	var camp_cands: Array[Vector2i] = []
	if along_x:
		var near_oss := hi.x - 24 if oss_end > 0 else lo.x + 24
		var mid_oss := hi.x - 42 if oss_end > 0 else lo.x + 42
		camp_cands = [
			Vector2i(near_oss, hi.z - 12), Vector2i(near_oss, lo.z + 12),
			Vector2i(mid_oss, hi.z - 12),  Vector2i(mid_oss, lo.z + 12),
			Vector2i(cx + oss_end * 20, hi.z - 12), Vector2i(cx + oss_end * 20, lo.z + 12),
			Vector2i(cx, hi.z - 12),       Vector2i(cx, lo.z + 12),
		]
	else:
		var near_oss := hi.z - 24 if oss_end > 0 else lo.z + 24
		var mid_oss := hi.z - 42 if oss_end > 0 else lo.z + 42
		camp_cands = [
			Vector2i(lo.x + 12, near_oss), Vector2i(hi.x - 12, near_oss),
			Vector2i(lo.x + 12, mid_oss),  Vector2i(hi.x - 12, mid_oss),
			Vector2i(lo.x + 12, cz + oss_end * 20), Vector2i(hi.x - 12, cz + oss_end * 20),
			Vector2i(lo.x + 12, cz),       Vector2i(hi.x - 12, cz),
		]
	var camp_pos := Vector3i.ZERO
	for cc: Vector2i in camp_cands:
		var clo := Vector3i(cc.x - 9, fy, cc.y - 7)
		var chi := Vector3i(cc.x + 9, fy + 16, cc.y + 7)
		if clo.x <= lo.x + 1 or chi.x >= hi.x - 1 or clo.z <= lo.z + 1 or chi.z >= hi.z - 1:
			continue
		if _clear_of_exits(r, clo, chi, 8) and _clear_of_dark_anchors(plan, clo, chi, 2):
			camp_pos = Vector3i(cc.x, fy, cc.y)
			placed.append([clo, chi])
			break
	if camp_pos == Vector3i.ZERO:
		var fx := (hi.x - 24 if oss_end > 0 else lo.x + 24) if along_x else (lo.x + 14)
		var fz := (hi.z - 14) if along_x else (hi.z - 24 if oss_end > 0 else lo.z + 24)
		camp_pos = Vector3i(fx, fy, fz)
		placed.append([camp_pos - Vector3i(9, 0, 7), camp_pos + Vector3i(9, 16, 7)])

	b.brazier_at(camp_pos.x, camp_pos.z, fy)
	if along_x:
		var near_lo_z := camp_pos.z < cz
		var bed_z := (lo.z + 3) if near_lo_z else (hi.z - 10)
		var bed_x := camp_pos.x
		var bed_placed := false
		for bx: int in [camp_pos.x + 9, camp_pos.x - 22]:
			var blo := Vector3i(bx - 1, fy, bed_z)
			var bhi := Vector3i(bx + 14, fy + 6, bed_z + 7)
			if blo.x > lo.x + 1 and bhi.x < hi.x - 1 and _clear_of_exits(r, blo, bhi, 6) and _clear_of_dark_anchors(plan, blo, bhi, 2) and _clear_of_boxes(placed, blo, bhi, 0):
				k.bedroll(Vector3i(bx, fy, bed_z), Vector3i(1, 0, 0), Vector3i(0, 0, 1), plan.seed + 2)
				placed.append([blo, bhi])
				bed_x = bx
				bed_placed = true
				break
		var sack_z := (lo.z + 6) if near_lo_z else (hi.z - 7)
		for sx: int in ([camp_pos.x - 12, camp_pos.x + 12] if bed_x >= camp_pos.x else [camp_pos.x + 12, camp_pos.x - 12]):
			var slo := Vector3i(sx - 3, fy, sack_z - 3)
			var shi := Vector3i(sx + 4, fy + 8, sack_z + 4)
			if slo.x > lo.x + 1 and shi.x < hi.x - 1 and _clear_of_exits(r, slo, shi, 6) and _clear_of_dark_anchors(plan, slo, shi, 2) and _clear_of_boxes(placed, slo, shi, 0):
				k.sack(Vector3i(sx, fy, sack_z), 3)
				placed.append([slo, shi])
				break
		var bp_z := (lo.z + 11) if near_lo_z else (hi.z - 17)
		var bp_xs: Array = [bed_x + 2, camp_pos.x - 15, camp_pos.x + 9] if bed_placed else [camp_pos.x - 15, camp_pos.x + 9]
		for bpx: int in bp_xs:
			var plo := Vector3i(bpx, fy, bp_z - 1)
			var phi := Vector3i(bpx + 9, fy + 15, bp_z + 7)
			if plo.x > lo.x + 1 and phi.x < hi.x - 1 and _clear_of_exits(r, plo, phi, 6) and _clear_of_dark_anchors(plan, plo, phi, 2) and _clear_of_boxes(placed, plo, phi, 0):
				k.backpack(Vector3i(bpx, fy, bp_z), Vector3i(1, 0, 0), Vector3i(0, 0, 1))
				placed.append([plo, phi])
				break
	else:
		var near_lo_x := camp_pos.x < cx
		var bed_x := (lo.x + 3) if near_lo_x else (hi.x - 10)
		var bed_z := camp_pos.z
		var bed_placed := false
		for bz: int in [camp_pos.z + 9, camp_pos.z - 22]:
			var blo := Vector3i(bed_x, fy, bz - 1)
			var bhi := Vector3i(bed_x + 7, fy + 6, bz + 14)
			if blo.z > lo.z + 1 and bhi.z < hi.z - 1 and _clear_of_exits(r, blo, bhi, 6) and _clear_of_dark_anchors(plan, blo, bhi, 2) and _clear_of_boxes(placed, blo, bhi, 0):
				k.bedroll(Vector3i(bed_x, fy, bz), Vector3i(0, 0, 1), Vector3i(1, 0, 0), plan.seed + 2)
				placed.append([blo, bhi])
				bed_z = bz
				bed_placed = true
				break
		var sack_x := (lo.x + 6) if near_lo_x else (hi.x - 7)
		for sz: int in ([camp_pos.z - 12, camp_pos.z + 12] if bed_z >= camp_pos.z else [camp_pos.z + 12, camp_pos.z - 12]):
			var slo := Vector3i(sack_x - 3, fy, sz - 3)
			var shi := Vector3i(sack_x + 4, fy + 8, sz + 4)
			if slo.z > lo.z + 1 and shi.z < hi.z - 1 and _clear_of_exits(r, slo, shi, 6) and _clear_of_dark_anchors(plan, slo, shi, 2) and _clear_of_boxes(placed, slo, shi, 0):
				k.sack(Vector3i(sack_x, fy, sz), 3)
				placed.append([slo, shi])
				break
		var bp_x := (lo.x + 11) if near_lo_x else (hi.x - 17)
		var bp_zs: Array = [bed_z + 2, camp_pos.z - 15, camp_pos.z + 9] if bed_placed else [camp_pos.z - 15, camp_pos.z + 9]
		for bpz: int in bp_zs:
			var plo := Vector3i(bp_x - 1, fy, bpz)
			var phi := Vector3i(bp_x + 7, fy + 15, bpz + 9)
			if plo.z > lo.z + 1 and phi.z < hi.z - 1 and _clear_of_exits(r, plo, phi, 6) and _clear_of_dark_anchors(plan, plo, phi, 2) and _clear_of_boxes(placed, plo, phi, 0):
				k.backpack(Vector3i(bp_x, fy, bpz), Vector3i(0, 0, 1), Vector3i(1, 0, 0))
				placed.append([plo, phi])
				break
	r.squatter_camp = camp_pos

	var sarc_cands: Array = []
	if along_x:
		var o_dir := oss_end
		sarc_cands = [
			[Vector3i(cx + o_dir * 18 - 10, fy, lo.z + 4), true],
			[Vector3i(cx + o_dir * 18 - 10, fy, hi.z - 14), false],
			[Vector3i(cx - o_dir * 26 - 10, fy, lo.z + 4), true],
			[Vector3i(cx - o_dir * 26 - 10, fy, hi.z - 14), false],
			[Vector3i(cx - 10, fy, lo.z + 4), true],
			[Vector3i(cx - 10, fy, hi.z - 14), false],
		]
	else:
		var o_dir := oss_end
		sarc_cands = [
			[Vector3i(lo.x + 4, fy, cz + o_dir * 18 - 5), true],
			[Vector3i(hi.x - 24, fy, cz + o_dir * 18 - 5), false],
			[Vector3i(lo.x + 4, fy, cz - o_dir * 26 - 5), true],
			[Vector3i(hi.x - 24, fy, cz - o_dir * 26 - 5), false],
			[Vector3i(lo.x + 4, fy, cz - 5), true],
			[Vector3i(hi.x - 24, fy, cz - 5), false],
		]
	var sarcs_placed := 0
	for sc: Array in sarc_cands:
		if sarcs_placed >= 3:
			break
		var so: Vector3i = sc[0]
		var s_hi := so + Vector3i(20, 9, 10)
		if so.x <= lo.x + 2 or s_hi.x >= hi.x - 2 or so.z <= lo.z + 2 or s_hi.z >= hi.z - 2:
			continue
		if _clear_of_exits(r, so, s_hi, 12) and _clear_of_dark_anchors(plan, so, s_hi, 2) and _clear_of_boxes(placed, so, s_hi, 4):
			_sarcophagus(b, so, bool(sc[1]))
			placed.append([so, s_hi])
			sarcs_placed += 1

	k.cold_lantern(Vector3i(cx, hi.y - 1, cz), 12)
	k.cold_lantern(Vector3i(cx + (oss_end * 34 if along_x else 0), hi.y - 1, cz + (0 if along_x else oss_end * 34)), 10)
	b.daylight_shaft(Vector2i(cx, cz), fy, hi.y, Vector3(10.0, 5.0, 10.0))

	var rub_cands: Array[Vector3i] = [
		Vector3i(hi.x - 10, fy + 2, lo.z + 10),
		Vector3i(lo.x + 10, fy + 2, lo.z + 10),
		Vector3i(hi.x - 10, fy + 2, hi.z - 10),
		Vector3i(lo.x + 10, fy + 2, hi.z - 10),
	]
	for rub_c: Vector3i in rub_cands:
		var rlo_b := rub_c - Vector3i(8, 2, 8)
		var rhi_b := rub_c + Vector3i(8, 8, 8)
		if _clear_of_exits(r, rlo_b, rhi_b, 10) and _clear_of_dark_anchors(plan, rlo_b, rhi_b, 2) and _clear_of_boxes(placed, rlo_b, rhi_b, 3):
			var ids := PackedInt32Array(b.pal.groups[&"cstone"])
			b.volume.fill_blob(Vector3(rub_c), Vector3(8.0, 6.0, 7.0), ids, 0.55, plan.seed + 71, true)
			placed.append([rlo_b, rhi_b])
			break

	b.fungus(lo.x + 12, hi.z - 10, fy, 5 + int(profile.fungus_extra))
	k.rat(Vector3i(cx + 8, fy, cz), Vector3i(-1, 0, 0))
	var cexp_cands: Array[Vector3i] = [
		Vector3i(cx + oss_end * 15, fy, cz) if along_x else Vector3i(cx, fy, cz + oss_end * 15),
		Vector3i(cx - oss_end * 15, fy, cz) if along_x else Vector3i(cx, fy, cz - oss_end * 15),
		Vector3i(cx, fy, cz),
		Vector3i(cx + oss_end * 15, fy, cz + 6) if along_x else Vector3i(cx + 6, fy, cz + oss_end * 15),
		Vector3i(cx + oss_end * 15, fy, cz - 6) if along_x else Vector3i(cx - 6, fy, cz + oss_end * 15),
	]
	plan.hero_room_pos = cexp_cands[0]
	for ep: Vector3i in cexp_cands:
		if _clear_of_boxes(placed, ep - Vector3i(5, 0, 5), ep + Vector3i(5, 26, 5), 1) and _clear_of_dark_anchors(plan, ep - Vector3i(5, 0, 5), ep + Vector3i(5, 26, 5), 1) and _is_hero_pos_clear(b, ep):
			plan.hero_room_pos = ep
			break


static func _ossuary_voxel(b: _GrammarBuilder, x: int, y: int, z: int, u_raw: int, v_raw: int) -> void:
	var u := posmod(u_raw, 6)
	var v := posmod(v_raw, 6)
	var bone_course := posmod(v_raw / 6, 3) == 2
	var g := &"bone"
	var s := 1 + int(VoxelVolume.hash3(u_raw / 6, v_raw / 6, 8) * 1.99)
	if bone_course:
		if v == 0 or v == 5:
			g = &"dark"
		elif u == 0:
			s = 0
	else:
		if (v == 2 or v == 3) and (u == 1 or u == 4):
			g = &"dark"
		elif v == 0 or u == 0 or (v == 5 and u != 2 and u != 3):
			g = &"dark"
	b.put(x, y, z, g, s)


static func _sarcophagus(b: _GrammarBuilder, o: Vector3i, lid_off: bool) -> void:
	for x in range(o.x, o.x + 20):
		for z in range(o.z, o.z + 10):
			for y in range(o.y, o.y + 8):
				var shell := x == o.x or x == o.x + 19 or z == o.z or z == o.z + 9 or y == o.y
				var band := y == o.y + 1 or y == o.y + 6
				if shell:
					b.put(x, y, z, &"cstone", 4 if band else 2)
	if lid_off:
		for x in range(o.x + 3, o.x + 16):
			b.put(x, o.y + 1, o.z + 4, &"bone", 1)
		for dx in 3:
			for dz in 3:
				b.put(o.x + 2 + dx, o.y + 1, o.z + 3 + dz, &"bone", 2)
		b.put(o.x + 12, o.y + 1, o.z + 6, &"gold", 3)
	else:
		for x in range(o.x - 1, o.x + 21):
			for z in range(o.z - 1, o.z + 11):
				b.put(x, o.y + 8, z, &"cstone", 3)


static func _furnish_bandit_strongroom(b: _GrammarBuilder, k: _GrammarKit, plan: Plan, r: Dictionary, along_x: bool, profile: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var cx: int = (lo.x + hi.x) / 2
	var cz: int = (lo.z + hi.z) / 2

	k.wainscot(lo, hi, fy + 18)
	k.half_timber(lo, hi, fy + 20, hi.y - 4, fy + 40, 32)
	k.beams(lo, hi, 26, 14)

	var dais_lo := Vector3i(cx - 12, fy, cz - 10)
	var dais_hi := Vector3i(cx + 12, fy + 4, cz + 10)
	b.box(dais_lo, dais_hi, &"dflag")
	if along_x:
		k.chest(Vector3i(cx + 4, fy + 4, cz - 7), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), true)
	else:
		k.chest(Vector3i(cx + 7, fy + 4, cz + 4), Vector3i(-1, 0, 0), Vector3i(0, 0, -1), true)

	var placed: Array = [[dais_lo, dais_hi]]

	var tbl_candidates: Array = [
		Vector3i(lo.x + 10, fy, hi.z - 16),
		Vector3i(hi.x - 32, fy, lo.z + 5),
		Vector3i(lo.x + 10, fy, lo.z + 5),
		Vector3i(hi.x - 32, fy, hi.z - 16),
	]
	for tpos: Vector3i in tbl_candidates:
		var tlo := tpos - Vector3i(0, 0, 5)
		var thi := tpos + Vector3i(22, 16, 16)
		if _clear_of_exits(r, tlo, thi, 10) and _clear_of_dark_anchors(plan, tlo, thi, 2) and _clear_of_boxes(placed, tlo, thi, 3):
			k.table(tpos, 22, 11, 12)
			k.plate(tpos + Vector3i(5, 12, 5), &"meat", plan.seed)
			k.plate(tpos + Vector3i(14, 12, 5), &"bread", plan.seed + 1)
			k.mug(tpos + Vector3i(18, 12, 7), true)
			k.candle(tpos + Vector3i(10, 12, 3), 3)
			k.bench(tpos + Vector3i(2, 0, -5 if tpos.z > cz else 12), 18)
			placed.append([tlo, thi])
			break

	var armour_cands: Array[Vector3i] = [
		Vector3i(lo.x + 9, fy, lo.z + 9),
		Vector3i(hi.x - 9, fy, lo.z + 9),
		Vector3i(lo.x + 9, fy, hi.z - 9),
		Vector3i(hi.x - 9, fy, hi.z - 9),
		Vector3i(lo.x + 9, fy, cz - 18),
		Vector3i(hi.x - 9, fy, cz + 18),
	]
	for ap: Vector3i in armour_cands:
		var alo := ap - Vector3i(6, 0, 6)
		var ahi := ap + Vector3i(6, 35, 6)
		if alo.x <= lo.x + 1 or ahi.x >= hi.x - 1 or alo.z <= lo.z + 1 or ahi.z >= hi.z - 1:
			continue
		if _clear_of_exits(r, alo, ahi, 10) and _clear_of_dark_anchors(plan, alo, ahi, 2) and _clear_of_boxes(placed, alo, ahi, 2):
			k.armour(ap)
			placed.append([alo, ahi])
			break

	var keg_cands: Array[Vector3i] = [
		Vector3i(hi.x - 14, fy + 8, lo.z + 10),
		Vector3i(lo.x + 14, fy + 8, lo.z + 10),
		Vector3i(hi.x - 14, fy + 8, hi.z - 10),
		Vector3i(lo.x + 14, fy + 8, hi.z - 10),
		Vector3i(lo.x + 14, fy + 8, cz + 22),
		Vector3i(hi.x - 14, fy + 8, cz - 22),
	]
	for kp: Vector3i in keg_cands:
		var klo := Vector3i(kp.x - 12, fy, kp.z - 8)
		var khi := Vector3i(kp.x + 11, fy + 16, kp.z + 8)
		if klo.x <= lo.x + 1 or khi.x >= hi.x - 1 or klo.z <= lo.z + 1 or khi.z >= hi.z - 1:
			continue
		if _clear_of_exits(r, klo, khi, 10) and _clear_of_dark_anchors(plan, klo, khi, 2) and _clear_of_boxes(placed, klo, khi, 2):
			k.keg(kp)
			placed.append([klo, khi])
			break

	var stash_cands: Array[Vector3i] = [
		Vector3i(hi.x - 9, fy, hi.z - 9),
		Vector3i(lo.x + 9, fy, hi.z - 9),
		Vector3i(hi.x - 9, fy, lo.z + 9),
		Vector3i(lo.x + 9, fy, lo.z + 9),
		Vector3i(cx - 24, fy, hi.z - 9),
		Vector3i(hi.x - 9, fy, cz - 24),
	]
	for sp: Vector3i in stash_cands:
		var c_dx := -14 if sp.x > cx else 8
		var slo := Vector3i(mini(sp.x - 5, sp.x + c_dx), fy, sp.z - 5)
		var shi := Vector3i(maxi(sp.x + 5, sp.x + c_dx + 10), fy + 14, sp.z + 5)
		if slo.x <= lo.x + 1 or shi.x >= hi.x - 1 or slo.z <= lo.z + 1 or shi.z >= hi.z - 1:
			continue
		if _clear_of_exits(r, slo, shi, 10) and _clear_of_dark_anchors(plan, slo, shi, 2) and _clear_of_boxes(placed, slo, shi, 2):
			k.barrel(sp, 4, 12)
			k.crate(Vector3i(sp.x + c_dx, fy, sp.z - 4), Vector3i(10, 10, 10))
			placed.append([slo, shi])
			break

	var cat_cands: Array[Vector3i] = [
		Vector3i(lo.x + 24, fy, lo.z + 10),
		Vector3i(hi.x - 24, fy, lo.z + 10),
		Vector3i(lo.x + 24, fy, hi.z - 10),
		Vector3i(hi.x - 24, fy, hi.z - 10),
		Vector3i(cx + 16, fy, cz - 14),
	]
	for cp: Vector3i in cat_cands:
		var clo := cp - Vector3i(8, 0, 6)
		var chi := cp + Vector3i(8, 8, 6)
		if clo.x <= lo.x + 1 or chi.x >= hi.x - 1 or clo.z <= lo.z + 1 or chi.z >= hi.z - 1:
			continue
		if _clear_of_exits(r, clo, chi, 10) and _clear_of_dark_anchors(plan, clo, chi, 2) and _clear_of_boxes(placed, clo, chi, 2):
			k.cat(cp, &"ginger")
			placed.append([clo, chi])
			break

	var brz_cands: Array[Vector3i] = [
		Vector3i(cx - 24, fy, cz) if along_x else Vector3i(cx, fy, cz - 24),
		Vector3i(cx + 24, fy, cz - 12) if along_x else Vector3i(cx - 12, fy, cz + 24),
		Vector3i(cx - 24, fy, cz + 12) if along_x else Vector3i(cx + 12, fy, cz - 24),
	]
	for brz: Vector3i in brz_cands:
		var blo := brz - Vector3i(7, 0, 7)
		var bhi := brz + Vector3i(7, 16, 7)
		if _clear_of_exits(r, blo, bhi, 10) and _clear_of_dark_anchors(plan, blo, bhi, 2) and _clear_of_boxes(placed, blo, bhi, 2):
			b.brazier_at(brz.x, brz.z, fy)
			placed.append([blo, bhi])
			break

	k.lantern(Vector3i(cx, hi.y - 1, cz), 8)
	k.cold_lantern(Vector3i(cx + (28 if along_x else 0), hi.y - 1, cz + (0 if along_x else 28)), 10)

	var wm := _find_solid_wall_span(b, r, fy + 20, 20, 14, true)
	if not wm.is_empty():
		k.wall_map(wm.o, wm.a, wm.d, 20, 14, plan.seed + 13)

	if int(profile.fungus_extra) >= 2:
		var fp := Vector3i(lo.x + 8, fy, cz) if along_x else Vector3i(cx, fy, lo.z + 8)
		if _clear_of_exits(r, fp - Vector3i(6, 0, 6), fp + Vector3i(6, 8, 6), 8):
			b.fungus(fp.x, fp.z, fy, 5)

	var exp_cands: Array[Vector3i] = [
		Vector3i(cx + 18, fy, cz - 8) if along_x else Vector3i(cx - 8, fy, cz + 18),
		Vector3i(cx - 18, fy, cz - 8) if along_x else Vector3i(cx - 8, fy, cz - 18),
		Vector3i(cx + 18, fy, cz + 8) if along_x else Vector3i(cx + 8, fy, cz + 18),
		Vector3i(cx - 18, fy, cz + 8) if along_x else Vector3i(cx + 8, fy, cz - 18),
	]
	plan.hero_room_pos = exp_cands[0]
	for ep: Vector3i in exp_cands:
		if _clear_of_boxes(placed, ep - Vector3i(5, 0, 5), ep + Vector3i(5, 26, 5), 1) and _clear_of_dark_anchors(plan, ep - Vector3i(5, 0, 5), ep + Vector3i(5, 26, 5), 1) and _is_hero_pos_clear(b, ep):
			plan.hero_room_pos = ep
			break


# ---------- Pass 7: Strict content.gore (off / low / full) dark anchors ----------

static func _apply_dark_anchors(b: _GrammarBuilder, _k: _GrammarKit, plan: Plan) -> void:
	var gore := plan.gore_level
	for da: Dictionary in plan.dark_anchors:
		var blo: Vector3i = da.bounds_lo
		var bhi: Vector3i = da.bounds_hi
		var fy: int = blo.y + 1
		var wall_axis: int = int(da.get("wall_axis", 2))
		var wall_coord: int = int(da.get("wall_coord", blo.z))
		var inward: int = int(da.get("inward", 1))
		var cx: int = (blo.x + bhi.x) / 2
		var cz: int = (blo.z + bhi.z) / 2
		var seed_a: int = plan.seed + _str_salt(String(da.id))

		for z in range(blo.z, bhi.z):
			for x in range(blo.x, bhi.x):
				if not b.solid(x, blo.y, z) or b.solid(x, fy, z):
					continue
				var n := VoxelVolume.value_noise(x / 2.8, z / 2.8, seed_a & 0xFFFF)
				var rad := Vector2(x - cx, z - cz).length()
				if rad > 5.2:
					continue
				if gore == &"off":
					if n > 0.56:
						b.put(x, blo.y, z, &"seep", 0)
				elif gore == &"low":
					if n > 0.52:
						b.put(x, blo.y, z, &"stain", 0 if n < 0.72 else 1)
				else:
					if n > 0.42:
						if rad < 2.6 and n > 0.62:
							b.put(x, blo.y, z, &"meat", 0)
						else:
							b.put(x, blo.y, z, &"stain", 1 if n > 0.58 else 0)

		var px: int = (wall_coord + inward * 2) if wall_axis == 0 else clampi(cx - 2, blo.x + 1, bhi.x - 5)
		var pz: int = (wall_coord + inward * 2) if wall_axis == 2 else clampi(cz - 2, blo.z + 1, bhi.z - 5)
		if wall_axis == 0 and inward < 0:
			px = wall_coord - 4
		if wall_axis == 2 and inward < 0:
			pz = wall_coord - 4

		if gore == &"off":
			for dx in 3:
				for dz in 3:
					var qx := px + dx
					var qz := pz + dz
					if qx >= blo.x and qx < bhi.x and qz >= blo.z and qz < bhi.z and b.solid(qx, blo.y, qz):
						b.put(qx, fy, qz, &"canvas", 1 if (dx + dz) % 2 == 0 else 2)
		elif gore == &"low":
			for dx in 4:
				for dz in 3:
					var qx := px + dx
					var qz := pz + dz
					if qx >= blo.x and qx < bhi.x and qz >= blo.z and qz < bhi.z and b.solid(qx, blo.y, qz):
						b.put(qx, fy, qz, &"rag" if dz != 1 else &"bone", 1)
			var cx_w: int = clampi(cx, blo.x + 1, bhi.x - 2) if wall_axis == 2 else (wall_coord + inward)
			var cz_w: int = clampi(cz, blo.z + 1, bhi.z - 2) if wall_axis == 0 else (wall_coord + inward)
			var wall_x: int = cx_w if wall_axis == 2 else wall_coord
			var wall_z: int = cz_w if wall_axis == 0 else wall_coord
			if wall_x >= blo.x and wall_x < bhi.x and wall_z >= blo.z and wall_z < bhi.z and b.solid(wall_x, fy + 10, wall_z):
				b.put(wall_x, fy + 10, wall_z, &"iron", 0)
				for dy in range(0, 11):
					if fy + dy < bhi.y and cx_w >= blo.x and cx_w < bhi.x and cz_w >= blo.z and cz_w < bhi.z:
						b.put(cx_w, fy + dy, cz_w, &"iron", dy % 2)
			b.anchors.flies.append(Vector3(px + 2.0, fy + 6.0, pz + 1.5))
		else:
			for dx in 5:
				for dz in 4:
					var qx := px + dx
					var qz := pz + dz
					if qx >= blo.x and qx < bhi.x and qz >= blo.z and qz < bhi.z and b.solid(qx, blo.y, qz):
						var g := &"bone" if (dx == 1 and dz == 1) else (&"coat" if dx > 2 else &"rag")
						b.put(qx, fy, qz, g, 1)
						if dx == 1 and dz == 1 and fy + 1 < bhi.y:
							b.put(qx, fy + 1, qz, &"bone", 2)
			var spatter_placed := 0
			if wall_axis == 2:
				for dy in range(2, mini(14, bhi.y - fy)):
					for x in range(blo.x + 1, bhi.x - 1):
						if b.solid(x, fy + dy, wall_coord) and VoxelVolume.hash3(x, fy + dy, wall_coord) > 0.56:
							b.put(x, fy + dy, wall_coord, &"stain", 1 if dy < 8 else 0)
							spatter_placed += 1
				if spatter_placed == 0 and b.solid(cx, fy + 5, wall_coord):
					b.put(cx, fy + 5, wall_coord, &"stain", 1)
			else:
				for dy in range(2, mini(14, bhi.y - fy)):
					for z in range(blo.z + 1, bhi.z - 1):
						if b.solid(wall_coord, fy + dy, z) and VoxelVolume.hash3(wall_coord, fy + dy, z) > 0.56:
							b.put(wall_coord, fy + dy, z, &"stain", 1 if dy < 8 else 0)
							spatter_placed += 1
				if spatter_placed == 0 and b.solid(wall_coord, fy + 5, cz):
					b.put(wall_coord, fy + 5, cz, &"stain", 1)
			b.anchors.flies.append(Vector3(px + 2.0, fy + 6.0, pz + 1.5))
			b.anchors.flies.append(Vector3(cx + 0.5, fy + 4.0, cz + 0.5))


# ---------- deterministic 64-bit SHA-256 voxel hash ----------

static func _voxel_hash(bytes: PackedByteArray) -> int:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	var digest := ctx.finish()
	var h: int = 0
	for i in 8:
		h = (h << 8) | int(digest[i])
	return h
