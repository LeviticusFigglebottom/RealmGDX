class_name DungeonPlan
extends RefCounted
## Frozen, serialisable M5 mission-graph dungeon plan (GAME_PLAN §4.11, STYLE_RULES §11).
## Stores 2-layer era composition (builder_era + occupant_era), hero template, mission graph
## (nodes, edges, keys, locks, puzzles, traps, ladders/ropes, loops), spatial rooms/corridors,
## dark_anchors (gore isolation), and water pools. Lossless JSON round-trip via to_dict/from_dict.

const VERSION := 5

var seed := 0
var biome := &"mixed_forest"
var builder_era := &"imperial_vault"
var occupant_era := &"goblin_warren"
var hero_template := &"sunken_sanctum"
var theme_kind := &"sunken_sanctum"
var origin_story := &"imperial_vault"
var era_layers: Array[StringName] = [&"imperial_vault", &"goblin_warren"]
var mission_archetype := &"chain"      # chain | diamond
var gore_level := &"low"               # content.gore: off | low | full
var size := Vector3i(320, 128, 320)
var floor_y := 24
var upper_floor_y := 40
var bay := 32
var gallery_y := 72
var gallery_d := 24
var shaft := Vector2i(160, 160)
var light_dir := Vector3(0.14, -1.0, 0.10)

var entrance_room_id := &"entrance"
var hero_room_id := &"hero_vault"
var entrance_pos := Vector3i.ZERO
var hero_room_pos := Vector3i.ZERO

var rooms := {}                        # room_id (StringName) -> room dict
var corridors: Array = []              # [{id, from, to, lo, hi, axis, is_loop, is_stair, is_ladder, ...}]
var doors: Array = []                  # [{id, corridor_id, room_a, room_b, base, n, w, h, depth, style, open, locked, gate_kind, required_key, required_puzzle, lock_tier}]
var stair_links: Array = []            # [{id, corridor_id, from_room, to_room, lo, hi, foot, top, axis, dir, width, risers, rise, going, ceiling_y, min_headroom}]
var ladder_links: Array = []           # [{id, kind, room_a, room_b, bottom_pos, top_pos, rail_pos, facing, height, width, climb_lo, climb_hi, has_rope}]
var mission_nodes: Array = []          # [{id, role, zone, depth, floor_y}]
var mission_edges: Array = []          # [{id, from, to, kind, is_loop, gate_id, required_key, required_puzzle, traversal}]
var keys: Array = []                   # [{id, name, room, pos, unlocks_gate, kind}]
var puzzles: Array = []                # [{id, room, unlocks_gate, required_count, switches: [{id, kind, room, pos, facing}]}]
var traps: Array = []                  # [{id, kind, room, pos, trigger_lo, trigger_hi, detect_dc, disarm_dc, damage, status, matter_effect, repeatable, era_flavor}]
var loot_anchors: Array = []           # [{id, room, kind, pos, tier}]
var dark_anchors: Array = []           # [{id, room, kind, pos, bounds_lo, bounds_hi, facing, wall_axis, wall_coord, inward}]
var water_pools: Array = []            # [{room, lo, hi, surface_y, cx, cz, dais_half, bridge_half, along_x, exits}]
var ops: Array = []


func room(name: StringName) -> Dictionary:
	return rooms[name]


func ops_of(kind: StringName) -> Array:
	return ops.filter(func(o: Dictionary) -> bool: return o.op == kind)


static func _enc_v(val: Variant) -> Variant:
	if val is Vector3i:
		var v: Vector3i = val
		return [v.x, v.y, v.z]
	if val is Vector2i:
		var v2: Vector2i = val
		return [v2.x, v2.y]
	if val is Vector3:
		var v3: Vector3 = val
		return [v3.x, v3.y, v3.z]
	if val is StringName:
		return String(val)
	if val is Array:
		var out: Array = []
		for item in val:
			out.append(_enc_v(item))
		return out
	if val is Dictionary:
		var out := {}
		var ks := (val as Dictionary).keys()
		ks.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		for k in ks:
			out[str(k)] = _enc_v(val[k])
		return out
	return val


func to_dict() -> Dictionary:
	return {
		version = VERSION,
		seed = seed,
		biome = String(biome),
		builder_era = String(builder_era),
		occupant_era = String(occupant_era),
		hero_template = String(hero_template),
		theme_kind = String(theme_kind),
		origin_story = String(origin_story),
		era_layers = _enc_v(era_layers),
		mission_archetype = String(mission_archetype),
		gore_level = String(gore_level),
		size = _enc_v(size),
		floor_y = floor_y,
		upper_floor_y = upper_floor_y,
		bay = bay,
		shaft = _enc_v(shaft),
		light_dir = _enc_v(light_dir),
		entrance_room_id = String(entrance_room_id),
		hero_room_id = String(hero_room_id),
		entrance_pos = _enc_v(entrance_pos),
		hero_room_pos = _enc_v(hero_room_pos),
		rooms = _enc_v(rooms),
		corridors = _enc_v(corridors),
		doors = _enc_v(doors),
		stair_links = _enc_v(stair_links),
		ladder_links = _enc_v(ladder_links),
		mission_nodes = _enc_v(mission_nodes),
		mission_edges = _enc_v(mission_edges),
		keys = _enc_v(keys),
		puzzles = _enc_v(puzzles),
		traps = _enc_v(traps),
		loot_anchors = _enc_v(loot_anchors),
		dark_anchors = _enc_v(dark_anchors),
		water_pools = _enc_v(water_pools),
		ops = _enc_v(ops),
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


static func _dec_room(raw: Dictionary) -> Dictionary:
	var out := _dec_record(
		raw,
		["id", "kind", "role", "theme_kind", "hero_template", "host", "floor_style", "ceiling_style", "wall_style", "builder_era", "occupant_era"],
		["floor_y", "ceiling_h", "hero_axis", "zone", "depth", "mezz_end", "mezz_y"],
		["lo", "hi", "camp_pos", "mezz_lo", "mezz_hi"],
		["has_mezzanine"]
	)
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


static func from_dict(d: Dictionary) -> DungeonPlan:
	var p := DungeonPlan.new()
	if d.has("seed"):
		p.seed = int(d["seed"])
	if d.has("biome"):
		p.biome = StringName(str(d["biome"]))
	if d.has("builder_era"):
		p.builder_era = StringName(str(d["builder_era"]))
	if d.has("occupant_era"):
		p.occupant_era = StringName(str(d["occupant_era"]))
	if d.has("hero_template"):
		p.hero_template = StringName(str(d["hero_template"]))
	if d.has("theme_kind"):
		p.theme_kind = StringName(str(d["theme_kind"]))
	if d.has("origin_story"):
		p.origin_story = StringName(str(d["origin_story"]))
	if d.has("era_layers"):
		p.era_layers = []
		for el in d["era_layers"]:
			p.era_layers.append(StringName(str(el)))
	if d.has("mission_archetype"):
		p.mission_archetype = StringName(str(d["mission_archetype"]))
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
			p.rooms[StringName(str(rk))] = _dec_room(raw_rooms[rk])
	if d.has("corridors"):
		p.corridors = []
		for c: Dictionary in d["corridors"]:
			p.corridors.append(_dec_record(
				c,
				["id", "from", "to", "gate_id", "traversal"],
				["axis", "floor_y", "from_y", "to_y"],
				["lo", "hi"],
				["is_loop", "is_stair", "is_ladder"]
			))
	if d.has("doors"):
		p.doors = []
		for dr: Dictionary in d["doors"]:
			p.doors.append(_dec_record(
				dr,
				["id", "corridor_id", "room_a", "room_b", "style", "gate_kind", "required_key", "required_puzzle"],
				["w", "h", "depth", "lock_tier"],
				["base", "n"],
				["open", "locked"]
			))
	if d.has("stair_links"):
		p.stair_links = []
		for st: Dictionary in d["stair_links"]:
			p.stair_links.append(_dec_record(
				st,
				["id", "corridor_id", "from_room", "to_room"],
				["y_lo", "y_hi", "axis", "dir", "width", "risers", "going", "ceiling_y", "min_headroom"],
				["corr_lo", "corr_hi", "lo", "hi", "foot", "top"],
				[],
				["rise"]
			))
	if d.has("ladder_links"):
		p.ladder_links = []
		for ld: Dictionary in d["ladder_links"]:
			p.ladder_links.append(_dec_record(
				ld,
				["id", "corridor_id", "kind", "room_a", "room_b"],
				["axis", "dir", "height", "width", "y_lo", "y_hi", "ceiling_y"],
				["corr_lo", "corr_hi", "bottom_pos", "top_pos", "rail_pos", "facing", "climb_lo", "climb_hi"],
				["has_rope", "is_mezzanine"]
			))
	if d.has("mission_nodes"):
		p.mission_nodes = []
		for mn: Dictionary in d["mission_nodes"]:
			p.mission_nodes.append(_dec_record(mn, ["id", "role"], ["zone", "depth", "floor_y"], []))
	if d.has("mission_edges"):
		p.mission_edges = []
		for me: Dictionary in d["mission_edges"]:
			p.mission_edges.append(_dec_record(
				me,
				["id", "from", "to", "kind", "gate_id", "required_key", "required_puzzle", "traversal"],
				[],
				[],
				["is_loop"]
			))
	if d.has("keys"):
		p.keys = []
		for ky: Dictionary in d["keys"]:
			p.keys.append(_dec_record(ky, ["id", "room", "unlocks_gate", "kind"], [], ["pos"]))
	if d.has("puzzles"):
		p.puzzles = []
		for pz: Dictionary in d["puzzles"]:
			var pcopy := _dec_record(pz, ["id", "room", "unlocks_gate", "kind"], ["required_count"], ["gate_pos"])
			var sws: Array = []
			for sw: Dictionary in pz.get("switches", []):
				sws.append(_dec_record(sw, ["id", "kind", "room"], [], ["pos", "facing"]))
			pcopy["switches"] = sws
			p.puzzles.append(pcopy)
	if d.has("traps"):
		p.traps = []
		for tr: Dictionary in d["traps"]:
			p.traps.append(_dec_record(
				tr,
				["id", "kind", "room", "status", "matter_effect", "era_flavor"],
				["detect_dc", "disarm_dc", "damage"],
				["pos", "trigger_lo", "trigger_hi", "facing"],
				["repeatable"]
			))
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
			var wcopy := _dec_record(wp, ["room"], ["surface_y", "cx", "cz", "dais_half", "bridge_half"], ["lo", "hi"], ["along_x"])
			var exs: Array = []
			for ex in wp.get("exits", []):
				exs.append(_dec_v3i(ex))
			wcopy["exits"] = exs
			p.water_pools.append(wcopy)
	if d.has("ops"):
		p.ops = (d["ops"] as Array).duplicate(true)
	return p
