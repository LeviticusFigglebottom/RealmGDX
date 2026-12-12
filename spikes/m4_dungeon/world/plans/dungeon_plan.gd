class_name DungeonPlan
extends RefCounted
## A frozen, serialisable procedural dungeon plan (GAME_PLAN §4.11 `DungeonPlan`, STYLE_RULES §11).
## Generators produce this pure data object; DungeonGrammar.build() / DungeonBuilder realize it into
## voxels using only operations, never reading a global RNG stream.
## Supports lossless round-trip through BOTH native Dictionary AND JSON.stringify / JSON.parse_string.

const VERSION := 3

var seed := 0
var biome := &"mixed_forest"
var theme_kind := &"crypt"           # reliquary | crypt | strongroom
var origin_story := &"crypt"         # mine | crypt | sewer | cave | ruin_keep | cult_den
var gore_level := &"low"             # content.gore: off | low | full
var size := Vector3i(320, 128, 320)
var floor_y := 24
var upper_floor_y := 40
var bay := 32
var gallery_y := 24 + 48
var gallery_d := 24
var shaft := Vector2i(160, 160)
var light_dir := Vector3(0.14, -1.0, 0.10)

var entrance_room_id := &""
var hero_room_id := &""
var entrance_pos := Vector3i.ZERO
var hero_room_pos := Vector3i.ZERO

var rooms := {}                      # room_id (StringName) -> {id, kind, grid, lo, hi, floor_y, ceiling_h, style, story, ...}
var corridors: Array = []            # [{id, from, to, lo, hi, axis, is_loop, is_stair, floor_y, ...}]
var doors: Array = []                # [{id, room_a, room_b, base, n, w, h, depth, style, open, locked}]
var stair_links: Array = []          # [{from_room, to_room, lo, hi, foot, top, axis, dir, width, risers, rise, going, min_headroom}]
var loot_anchors: Array = []         # [{id, room, kind, pos, tier}]
var dark_anchors: Array = []         # [{id, room, kind, pos, bounds_lo, bounds_hi, facing, wall_axis, wall_coord, inward}]
var water_pools: Array = []          # [{room, lo, hi, surface_y, ...}]
var ops: Array = []                  # ordered operation records


func room(name: StringName) -> Dictionary:
	return rooms[name]


func ops_of(kind: StringName) -> Array:
	return ops.filter(func(o: Dictionary) -> bool: return o.op == kind)


func to_dict() -> Dictionary:
	return {
		version = VERSION,
		seed = seed,
		biome = String(biome),
		theme_kind = String(theme_kind),
		origin_story = String(origin_story),
		gore_level = String(gore_level),
		size = size,
		floor_y = floor_y,
		upper_floor_y = upper_floor_y,
		bay = bay,
		shaft = shaft,
		light_dir = light_dir,
		entrance_room_id = String(entrance_room_id),
		hero_room_id = String(hero_room_id),
		entrance_pos = entrance_pos,
		hero_room_pos = hero_room_pos,
		rooms = rooms.duplicate(true),
		corridors = corridors.duplicate(true),
		doors = doors.duplicate(true),
		stair_links = stair_links.duplicate(true),
		loot_anchors = loot_anchors.duplicate(true),
		dark_anchors = dark_anchors.duplicate(true),
		water_pools = water_pools.duplicate(true),
		ops = ops.duplicate(true),
	}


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


static func from_dict(d: Dictionary) -> DungeonPlan:
	var p := DungeonPlan.new()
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
