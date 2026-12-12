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
	return rooms.get(name, {})


func to_json() -> String:
	return JSON.stringify(to_dict())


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
		seed_i64 = str(seed),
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


static func _dec_int(v: Variant, fallback := 0) -> int:
	match typeof(v):
		TYPE_INT:
			return int(v)
		TYPE_FLOAT:
			var fv: float = v
			return int(fv) if is_finite(fv) else fallback
		TYPE_BOOL:
			return 1 if bool(v) else 0
		TYPE_STRING, TYPE_STRING_NAME:
			var s := String(v).strip_edges()
			return s.to_int() if s.is_valid_int() else fallback
	return fallback


static func _dec_float(v: Variant, fallback := 0.0) -> float:
	match typeof(v):
		TYPE_FLOAT, TYPE_INT:
			var fv := float(v)
			return fv if is_finite(fv) else fallback
		TYPE_STRING, TYPE_STRING_NAME:
			var s := String(v).strip_edges()
			return s.to_float() if s.is_valid_float() else fallback
	return fallback


static func _dec_v3i(v: Variant) -> Vector3i:
	if v is Vector3i:
		return v
	if v is Vector3:
		return Vector3i(int(round(v.x)), int(round(v.y)), int(round(v.z)))
	if v is Array and (v as Array).size() >= 3:
		var a: Array = v
		return Vector3i(_dec_int(a[0]), _dec_int(a[1]), _dec_int(a[2]))
	if v is String:
		var s := (v as String).strip_edges().trim_prefix("(").trim_suffix(")")
		var parts := s.split(",")
		if parts.size() >= 3:
			return Vector3i(_dec_int(parts[0]), _dec_int(parts[1]), _dec_int(parts[2]))
	return Vector3i.ZERO


static func _dec_v2i(v: Variant) -> Vector2i:
	if v is Vector2i:
		return v
	if v is Vector2:
		return Vector2i(int(round(v.x)), int(round(v.y)))
	if v is Array and (v as Array).size() >= 2:
		var a: Array = v
		return Vector2i(_dec_int(a[0]), _dec_int(a[1]))
	if v is String:
		var s := (v as String).strip_edges().trim_prefix("(").trim_suffix(")")
		var parts := s.split(",")
		if parts.size() >= 2:
			return Vector2i(_dec_int(parts[0]), _dec_int(parts[1]))
	return Vector2i.ZERO


static func _dec_v3(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	if v is Vector3i:
		return Vector3(v)
	if v is Array and (v as Array).size() >= 3:
		var a: Array = v
		return Vector3(_dec_float(a[0]), _dec_float(a[1]), _dec_float(a[2]))
	if v is String:
		var s := (v as String).strip_edges().trim_prefix("(").trim_suffix(")")
		var parts := s.split(",")
		if parts.size() >= 3:
			return Vector3(_dec_float(parts[0]), _dec_float(parts[1]), _dec_float(parts[2]))
	return Vector3.ZERO


static func _dec_record(raw: Variant, sn_keys: Array, int_keys: Array, v3i_keys: Array, bool_keys: Array = [], float_keys: Array = []) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var out := (raw as Dictionary).duplicate(true)
	for sk: String in sn_keys:
		if out.has(sk):
			out[sk] = StringName(str(out[sk]))
	for ik: String in int_keys:
		if out.has(ik):
			out[ik] = _dec_int(out[ik])
	for vk: String in v3i_keys:
		if out.has(vk):
			out[vk] = _dec_v3i(out[vk])
	for bk: String in bool_keys:
		if out.has(bk):
			out[bk] = bool(out[bk])
	for fk: String in float_keys:
		if out.has(fk):
			out[fk] = _dec_float(out[fk])
	return out


static func _dec_room(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var out := _dec_record(
		raw,
		["id", "kind", "role", "theme_kind", "hero_template", "host", "floor_style", "ceiling_style", "wall_style", "builder_era", "occupant_era"],
		["floor_y", "ceiling_h", "hero_axis", "zone", "depth", "mezz_end", "mezz_y"],
		["lo", "hi", "camp_pos", "mezz_lo", "mezz_hi"],
		["has_mezzanine"]
	)
	if out.has("dir"):
		out["dir"] = _dec_v2i(out["dir"])
	if out.has("grid") and out["grid"] is Array:
		var g_arr: Array[Vector2i] = []
		for g in out["grid"]:
			g_arr.append(_dec_v2i(g))
		out["grid"] = g_arr
	elif out.has("grid"):
		out["grid"] = [] as Array[Vector2i]
	if out.has("exits") and out["exits"] is Array:
		var ex_arr: Array[Vector3i] = []
		for ex in out["exits"]:
			ex_arr.append(_dec_v3i(ex))
		out["exits"] = ex_arr
	elif out.has("exits"):
		out["exits"] = [] as Array[Vector3i]
	return out


static func from_dict(d_v: Variant) -> DungeonPlan:
	var p := DungeonPlan.new()
	if not (d_v is Dictionary):
		return p
	var d: Dictionary = d_v
	if d.has("seed_i64") and (d["seed_i64"] is String or d["seed_i64"] is StringName):
		var s64 := String(d["seed_i64"]).strip_edges()
		if s64.is_valid_int():
			p.seed = s64.to_int()
		elif d.has("seed"):
			p.seed = _dec_int(d["seed"])
	elif d.has("seed"):
		p.seed = _dec_int(d["seed"])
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
	if d.has("era_layers") and d["era_layers"] is Array:
		p.era_layers = []
		for el in (d["era_layers"] as Array):
			p.era_layers.append(StringName(str(el)))
	if d.has("mission_archetype"):
		p.mission_archetype = StringName(str(d["mission_archetype"]))
	if d.has("gore_level"):
		p.gore_level = StringName(str(d["gore_level"]))
	if d.has("size"):
		p.size = _dec_v3i(d["size"])
	if d.has("floor_y"):
		p.floor_y = _dec_int(d["floor_y"], p.floor_y)
	if d.has("upper_floor_y"):
		p.upper_floor_y = _dec_int(d["upper_floor_y"], p.upper_floor_y)
	if d.has("bay"):
		p.bay = _dec_int(d["bay"], p.bay)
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
	if d.has("rooms") and d["rooms"] is Dictionary:
		p.rooms = {}
		var raw_rooms: Dictionary = d["rooms"]
		for rk in raw_rooms:
			if raw_rooms[rk] is Dictionary:
				p.rooms[StringName(str(rk))] = _dec_room(raw_rooms[rk])
	if d.has("corridors") and d["corridors"] is Array:
		p.corridors = []
		for c in (d["corridors"] as Array):
			if c is Dictionary:
				p.corridors.append(_dec_record(
					c,
					["id", "from", "to", "gate_id", "traversal"],
					["axis", "floor_y", "from_y", "to_y"],
					["lo", "hi"],
					["is_loop", "is_stair", "is_ladder"]
				))
	if d.has("doors") and d["doors"] is Array:
		p.doors = []
		for dr in (d["doors"] as Array):
			if dr is Dictionary:
				p.doors.append(_dec_record(
					dr,
					["id", "corridor_id", "room_a", "room_b", "style", "gate_kind", "required_key", "required_puzzle"],
					["w", "h", "depth", "lock_tier"],
					["base", "n"],
					["open", "locked"]
				))
	if d.has("stair_links") and d["stair_links"] is Array:
		p.stair_links = []
		for st in (d["stair_links"] as Array):
			if st is Dictionary:
				p.stair_links.append(_dec_record(
					st,
					["id", "corridor_id", "from_room", "to_room"],
					["y_lo", "y_hi", "axis", "dir", "width", "risers", "going", "ceiling_y", "min_headroom"],
					["corr_lo", "corr_hi", "lo", "hi", "foot", "top"],
					[],
					["rise"]
				))
	if d.has("ladder_links") and d["ladder_links"] is Array:
		p.ladder_links = []
		for ld in (d["ladder_links"] as Array):
			if ld is Dictionary:
				p.ladder_links.append(_dec_record(
					ld,
					["id", "corridor_id", "kind", "room_a", "room_b"],
					["axis", "dir", "height", "width", "y_lo", "y_hi", "ceiling_y"],
					["corr_lo", "corr_hi", "bottom_pos", "top_pos", "rail_pos", "facing", "climb_lo", "climb_hi"],
					["has_rope", "is_mezzanine"]
				))
	if d.has("mission_nodes") and d["mission_nodes"] is Array:
		p.mission_nodes = []
		for mn in (d["mission_nodes"] as Array):
			if mn is Dictionary:
				p.mission_nodes.append(_dec_record(mn, ["id", "role"], ["zone", "depth", "floor_y"], []))
	if d.has("mission_edges") and d["mission_edges"] is Array:
		p.mission_edges = []
		for me in (d["mission_edges"] as Array):
			if me is Dictionary:
				p.mission_edges.append(_dec_record(
					me,
					["id", "from", "to", "kind", "gate_id", "required_key", "required_puzzle", "traversal"],
					[],
					[],
					["is_loop"]
				))
	if d.has("keys") and d["keys"] is Array:
		p.keys = []
		for ky in (d["keys"] as Array):
			if ky is Dictionary:
				p.keys.append(_dec_record(ky, ["id", "room", "unlocks_gate", "kind"], [], ["pos"]))
	if d.has("puzzles") and d["puzzles"] is Array:
		p.puzzles = []
		for pz in (d["puzzles"] as Array):
			if not (pz is Dictionary):
				continue
			var pzd: Dictionary = pz
			var pcopy := _dec_record(pzd, ["id", "room", "unlocks_gate", "kind"], ["required_count"], ["gate_pos"])
			var sws: Array = []
			var raw_sws: Variant = pzd.get("switches", [])
			if raw_sws is Array:
				for sw in (raw_sws as Array):
					if sw is Dictionary:
						sws.append(_dec_record(sw, ["id", "kind", "room"], [], ["pos", "facing"]))
			pcopy["switches"] = sws
			p.puzzles.append(pcopy)
	if d.has("traps") and d["traps"] is Array:
		p.traps = []
		for tr in (d["traps"] as Array):
			if tr is Dictionary:
				p.traps.append(_dec_record(
					tr,
					["id", "kind", "room", "status", "matter_effect", "era_flavor"],
					["detect_dc", "disarm_dc", "damage"],
					["pos", "trigger_lo", "trigger_hi", "facing"],
					["repeatable"]
				))
	if d.has("loot_anchors") and d["loot_anchors"] is Array:
		p.loot_anchors = []
		for la in (d["loot_anchors"] as Array):
			if la is Dictionary:
				p.loot_anchors.append(_dec_record(la, ["id", "room", "kind"], ["tier"], ["pos"]))
	if d.has("dark_anchors") and d["dark_anchors"] is Array:
		p.dark_anchors = []
		for da in (d["dark_anchors"] as Array):
			if da is Dictionary:
				p.dark_anchors.append(_dec_record(da, ["id", "room", "kind"], ["wall_axis", "wall_coord", "inward"], ["pos", "bounds_lo", "bounds_hi", "facing"]))
	if d.has("water_pools") and d["water_pools"] is Array:
		p.water_pools = []
		for wp in (d["water_pools"] as Array):
			if not (wp is Dictionary):
				continue
			var wpd: Dictionary = wp
			var wcopy := _dec_record(wpd, ["room"], ["surface_y", "cx", "cz", "dais_half", "bridge_half"], ["lo", "hi"], ["along_x"])
			var exs: Array = []
			var raw_exs: Variant = wpd.get("exits", [])
			if raw_exs is Array:
				for ex in (raw_exs as Array):
					exs.append(_dec_v3i(ex))
			wcopy["exits"] = exs
			p.water_pools.append(wcopy)
	if d.has("ops") and d["ops"] is Array:
		p.ops = (d["ops"] as Array).duplicate(true)
	return p


static func from_json(raw_json: String) -> Dictionary:
	var j := JSON.new()
	if j.parse(raw_json) != OK:
		return {ok = false, plan = null, error = "invalid_json"}
	var parsed: Variant = j.data
	if not (parsed is Dictionary):
		return {ok = false, plan = null, error = "invalid_json"}
	var d: Dictionary = parsed
	var ver_v: Variant = d.get("version", null)
	if not (ver_v is int or (ver_v is float and is_finite(ver_v))) or int(ver_v) != VERSION:
		return {ok = false, plan = null, error = "bad_version"}
	if d.has("seed_i64"):
		if not (d["seed_i64"] is String) or not String(d["seed_i64"]).strip_edges().is_valid_int():
			return {ok = false, plan = null, error = "invalid_seed"}
	elif not d.has("seed") or not (d["seed"] is int or (d["seed"] is float and is_finite(d["seed"]))):
		return {ok = false, plan = null, error = "missing_seed"}
	if not d.has("rooms") or not (d["rooms"] is Dictionary) or (d["rooms"] as Dictionary).is_empty():
		return {ok = false, plan = null, error = "missing_rooms"}
	var raw_rooms: Dictionary = d["rooms"]
	for rk in raw_rooms:
		if not (raw_rooms[rk] is Dictionary):
			return {ok = false, plan = null, error = "malformed_room"}
		var rr: Dictionary = raw_rooms[rk]
		if not rr.has("lo") or not rr.has("hi") or not rr.has("floor_y"):
			return {ok = false, plan = null, error = "incomplete_room"}
	var ent_id := str(d.get("entrance_room_id", "entrance"))
	var hero_id := str(d.get("hero_room_id", "hero_vault"))
	if not raw_rooms.has(ent_id) or not raw_rooms.has(hero_id):
		return {ok = false, plan = null, error = "missing_required_rooms"}
	if d.has("era_layers") and not (d["era_layers"] is Array):
		return {ok = false, plan = null, error = "malformed_field:era_layers"}
	for arr_k: String in ["corridors", "doors", "stair_links", "ladder_links", "mission_nodes", "mission_edges", "keys", "puzzles", "traps", "loot_anchors", "dark_anchors", "water_pools", "ops"]:
		if d.has(arr_k):
			if not (d[arr_k] is Array):
				return {ok = false, plan = null, error = "malformed_field:%s" % arr_k}
			for elem in (d[arr_k] as Array):
				if not (elem is Dictionary):
					return {ok = false, plan = null, error = "malformed_entry:%s" % arr_k}
				if arr_k == "puzzles":
					var sws_v: Variant = (elem as Dictionary).get("switches", [])
					if not (sws_v is Array):
						return {ok = false, plan = null, error = "malformed_field:switches"}
					for sw_e in (sws_v as Array):
						if not (sw_e is Dictionary):
							return {ok = false, plan = null, error = "malformed_entry:switches"}
	var plan := from_dict(d)
	if plan.size.x <= 0 or plan.size.y <= 0 or plan.size.z <= 0:
		return {ok = false, plan = null, error = "invalid_size"}
	return {ok = true, plan = plan, error = ""}
