class_name MissionGraph
extends RefCounted
## Deterministic M5 Mission-Graph Dungeon Planner with 2-Layer Era Composition & 2 Hero Templates.
##
## Guarantees by construction (independently verified by MissionLint):
##   - Strict topological solvability: every key and puzzle switch is strictly reachable BEFORE
##     the locked_gate / puzzle_gate it unlocks; hero_vault is strictly gated behind progression.
##   - Tactical loops (`shortcut_loop`) strictly preserve progression zones (never bypass gates).
##   - 2-Layer Era Composition:
##       Layer 1 (Builder Era): imperial_vault | clan_crypt | forgefolk_mine | hearthfolk_cellar
##         Governs layout shell, masonry, arches, column rhythm, floors, ceilings, lighting niches.
##       Layer 2 (Occupant Era): goblin_warren | spider_nest | cult_sanctum | bandit_hold | flooded_ruin
##         Governs traps, barricades, campfires, cobwebs, moss/rubble wear, banners, cages, caches
##         on top of the EXACT SAME Builder Era architectural shell.
##   - 2 Distinct M5 Hero Templates:
##       sunken_sanctum | vault_rotunda
##   - Verticality: both compliant stone stairs (>= 16 vox wide, rise=4, going=6) AND physical
##     voxel ladder+rope shafts connecting lower (y=24) & upper (y=40) tiers (plus vault_rotunda
##     upper mezzanine ladder y=24 -> y=58).
##
## Determinism: canonical Step 0 RealmRng (STREAM_CNT_DUNGEON_PLAN); ZERO unseeded RNG.
## Multiplayer: zero player singletons.


## Frozen, serialisable M5 mission-graph dungeon plan extending canonical DungeonPlan.
## Lossless 64-bit integer JSON round-trip via canonical RealmRng ($i64 codec); ZERO decimal-string seed wrappers.
class Plan extends DungeonPlan:
	const MISSION_PLAN_VERSION := 5

	var biome := &"mixed_forest"
	var builder_era := &"imperial_vault"
	var occupant_era := &"goblin_warren"
	var hero_template := &"sunken_sanctum"
	var theme_kind := &"sunken_sanctum"
	var era_layers: Array[StringName] = [&"imperial_vault", &"goblin_warren"]
	var mission_archetype := &"chain"      # chain | diamond
	var gore_level := &"low"               # content.gore: off | low | full
	var upper_floor_y := 40

	var entrance_room_id := &"entrance"
	var hero_room_id := &"hero_vault"
	var entrance_pos := Vector3i.ZERO
	var hero_room_pos := Vector3i.ZERO

	var corridors: Array = []
	var doors: Array = []
	var stair_links: Array = []
	var ladder_links: Array = []
	var mission_nodes: Array = []
	var mission_edges: Array = []
	var keys: Array = []
	var puzzles: Array = []
	var traps: Array = []
	var loot_anchors: Array = []
	var dark_anchors: Array = []
	var water_pools: Array = []


	func _init() -> void:
		origin_story = &"imperial_vault"
		size = Vector3i(320, 128, 320)
		floor_y = 24
		bay = 32
		gallery_y = 72
		gallery_d = 24
		shaft = Vector2i(160, 160)
		light_dir = Vector3(0.14, -1.0, 0.10)


	func room(name: StringName) -> Dictionary:
		return rooms.get(name, {})


	func to_json() -> String:
		return RealmRng.canonical_json(to_dict())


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
			version = MISSION_PLAN_VERSION,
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


	static func from_dict(d_v: Variant) -> Plan:
		var p := Plan.new()
		if not (d_v is Dictionary):
			return p
		var d: Dictionary = d_v
		if d.has("seed"):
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
		var parsed_res := RealmRng.parse_json_safe(raw_json)
		if not bool(parsed_res["ok"]):
			return {ok = false, plan = null, error = "invalid_json"}
		var parsed: Variant = parsed_res["value"]
		if not (parsed is Dictionary):
			return {ok = false, plan = null, error = "invalid_json"}
		var d: Dictionary = parsed
		var ver_v: Variant = d.get("version", null)
		if (ver_v is bool) or not (ver_v is int or (ver_v is float and is_finite(ver_v))) or int(ver_v) != MISSION_PLAN_VERSION:
			return {ok = false, plan = null, error = "bad_version"}
		var seed_v: Variant = d.get("seed", null)
		if not d.has("seed") or (seed_v is bool) or not (seed_v is int or (seed_v is float and is_finite(seed_v))):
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

const SIZE := Vector3i(320, 128, 320)
const PITCH := 92
const ORIGIN_XZ := 68
const Y_LOWER := 24
const Y_UPPER := 40
const ROOM_HALF := 28
const HERO_HALF_W := 30
const CORR_W := 26
const STAIR_W := 22
const STAIR_GOING := 6
const STAIR_RISE := 4
const DOOR_W := 20
const DOOR_H := 40
const LADDER_CORR_W := 24

const BUILDER_ERAS: Array[StringName] = [
	&"imperial_vault",
	&"clan_crypt",
	&"forgefolk_mine",
	&"hearthfolk_cellar",
]

const OCCUPANT_ERAS: Array[StringName] = [
	&"goblin_warren",
	&"spider_nest",
	&"cult_sanctum",
	&"bandit_hold",
	&"flooded_ruin",
]

const HERO_TEMPLATES: Array[StringName] = [
	&"sunken_sanctum",
	&"vault_rotunda",
]

## Canonical 12-dungeon M5 Exit matrix spanning all 4 Builder Eras x 5 Occupant Eras x 2 Hero Templates.
const MATRIX_12: Array[Dictionary] = [
	{seed = 5001, builder_era = &"imperial_vault",    occupant_era = &"goblin_warren", hero_template = &"sunken_sanctum"},
	{seed = 5002, builder_era = &"imperial_vault",    occupant_era = &"cult_sanctum",  hero_template = &"vault_rotunda"},
	{seed = 5003, builder_era = &"imperial_vault",    occupant_era = &"flooded_ruin",  hero_template = &"sunken_sanctum"},
	{seed = 5004, builder_era = &"clan_crypt",        occupant_era = &"spider_nest",   hero_template = &"sunken_sanctum"},
	{seed = 5005, builder_era = &"clan_crypt",        occupant_era = &"cult_sanctum",  hero_template = &"vault_rotunda"},
	{seed = 5006, builder_era = &"clan_crypt",        occupant_era = &"bandit_hold",   hero_template = &"sunken_sanctum"},
	{seed = 5007, builder_era = &"forgefolk_mine",    occupant_era = &"goblin_warren", hero_template = &"vault_rotunda"},
	{seed = 5008, builder_era = &"forgefolk_mine",    occupant_era = &"spider_nest",   hero_template = &"sunken_sanctum"},
	{seed = 5009, builder_era = &"forgefolk_mine",    occupant_era = &"flooded_ruin",  hero_template = &"vault_rotunda"},
	{seed = 5010, builder_era = &"hearthfolk_cellar", occupant_era = &"bandit_hold",   hero_template = &"vault_rotunda"},
	{seed = 5011, builder_era = &"hearthfolk_cellar", occupant_era = &"goblin_warren", hero_template = &"sunken_sanctum"},
	{seed = 5012, builder_era = &"hearthfolk_cellar", occupant_era = &"spider_nest",   hero_template = &"vault_rotunda"},
]

const BUILDER_PROFILE := {
	&"imperial_vault": {
		biome = &"temperate_meadow",
		wall = &"ashlar",
		floor = &"cflag",
		ceiling = &"vault",
		door_style = &"iron",
		pillar_stone = &"cstone",
		accent_metal = &"gold",
		light_kind = &"warm",
		moss_base = 0.10,
		has_wainscot = false,
		has_frames = false,
		has_vault_ribs = true,
	},
	&"clan_crypt": {
		biome = &"mixed_forest",
		wall = &"ashlar",
		floor = &"cflag",
		ceiling = &"vault",
		door_style = &"bars",
		pillar_stone = &"dcobble",
		accent_metal = &"iron",
		light_kind = &"cold",
		moss_base = 0.24,
		has_wainscot = false,
		has_frames = false,
		has_vault_ribs = true,
	},
	&"forgefolk_mine": {
		biome = &"pine_upland",
		wall = &"rock_cave",
		floor = &"flag",
		ceiling = &"plank",
		door_style = &"iron",
		pillar_stone = &"drock",
		accent_metal = &"brass",
		light_kind = &"fire",
		moss_base = 0.08,
		has_wainscot = false,
		has_frames = true,
		has_vault_ribs = false,
	},
	&"hearthfolk_cellar": {
		biome = &"lakeland",
		wall = &"cobble",
		floor = &"plank",
		ceiling = &"plank",
		door_style = &"plank",
		pillar_stone = &"dcobble",
		accent_metal = &"brass",
		light_kind = &"warm",
		moss_base = 0.16,
		has_wainscot = true,
		has_frames = false,
		has_vault_ribs = false,
	},
}

const OCCUPANT_PROFILE := {
	&"goblin_warren": {
		trap_kind = &"tripwire_dart",
		trap_damage = 14,
		trap_status = &"bleeding",
		trap_matter = &"splinter_burst",
		detect_dc = 10,
		disarm_dc = 11,
		light_accent = &"fire",
		moss_add = 0.06,
		fungus_add = 0,
		has_webs = false,
		has_puddles = false,
		has_banners = false,
		has_cages = false,
		has_barricades = true,
		has_campfires = true,
		banner_group = &"rag",
	},
	&"spider_nest": {
		trap_kind = &"spore_vent",
		trap_damage = 12,
		trap_status = &"poisoned",
		trap_matter = &"toxic_cloud",
		detect_dc = 12,
		disarm_dc = 12,
		light_accent = &"fungus",
		moss_add = 0.30,
		fungus_add = 2,
		has_webs = true,
		has_puddles = false,
		has_banners = false,
		has_cages = false,
		has_barricades = false,
		has_campfires = false,
		banner_group = &"linen",
	},
	&"cult_sanctum": {
		trap_kind = &"scorch_plate",
		trap_damage = 18,
		trap_status = &"burning",
		trap_matter = &"ignite_oil",
		detect_dc = 13,
		disarm_dc = 14,
		light_accent = &"cold",
		moss_add = 0.02,
		fungus_add = 0,
		has_webs = false,
		has_puddles = false,
		has_banners = true,
		has_cages = true,
		has_barricades = false,
		has_campfires = false,
		banner_group = &"damask",
	},
	&"bandit_hold": {
		trap_kind = &"spike_plate",
		trap_damage = 16,
		trap_status = &"crippled",
		trap_matter = &"caltrop_scatter",
		detect_dc = 11,
		disarm_dc = 12,
		light_accent = &"warm",
		moss_add = 0.00,
		fungus_add = 0,
		has_webs = false,
		has_puddles = false,
		has_banners = true,
		has_cages = false,
		has_barricades = true,
		has_campfires = true,
		banner_group = &"rug",
	},
	&"flooded_ruin": {
		trap_kind = &"sluice_vent",
		trap_damage = 10,
		trap_status = &"soaked_chilled",
		trap_matter = &"water_surge",
		detect_dc = 11,
		disarm_dc = 13,
		light_accent = &"fungus",
		moss_add = 0.42,
		fungus_add = 2,
		has_webs = false,
		has_puddles = true,
		has_banners = false,
		has_cages = false,
		has_barricades = false,
		has_campfires = false,
		banner_group = &"dmoss",
	},
}


# ---------- canonical Step 0 RealmRng helpers (ZERO unseeded RNG) ----------

static func _rng_i(seed_val: int, stream: int, idx: int, lo: int, hi_inclusive: int) -> int:
	if hi_inclusive <= lo:
		return lo
	return RealmRng.draw_int_range(seed_val, stream, RealmRng.STREAM_CNT_DUNGEON_PLAN, idx, 0, lo, hi_inclusive)


static func _era_tag(name: StringName) -> int:
	return RealmRng.hash_string(String(name)) & 0x7FFFFFFF


static func _cell_center(g: Vector2i) -> Vector2i:
	return Vector2i(ORIGIN_XZ + g.x * PITCH, ORIGIN_XZ + g.y * PITCH)


static func _pair_key(a: StringName, b: StringName) -> String:
	var sa := String(a)
	var sb := String(b)
	return "%s|%s" % [sa, sb] if sa < sb else "%s|%s" % [sb, sa]


static func builder_profile(era: StringName) -> Dictionary:
	return BUILDER_PROFILE.get(era, BUILDER_PROFILE[&"imperial_vault"])


static func occupant_profile(era: StringName) -> Dictionary:
	return OCCUPANT_PROFILE.get(era, OCCUPANT_PROFILE[&"goblin_warren"])


# ---------- planner: (seed, builder_era, occupant_era, hero_template) -> Plan ----------

static func generate(
	seed_val: int,
	builder_era: StringName = &"auto",
	occupant_era: StringName = &"auto",
	hero_template: StringName = &"auto",
	gore_level: StringName = &"low"
) -> Plan:
	var b_era := builder_era if builder_era in BUILDER_ERAS else BUILDER_ERAS[_rng_i(seed_val, 1, 0, 0, BUILDER_ERAS.size() - 1)]
	var o_era := occupant_era if occupant_era in OCCUPANT_ERAS else OCCUPANT_ERAS[_rng_i(seed_val, 2, 0, 0, OCCUPANT_ERAS.size() - 1)]
	var h_tpl := hero_template if hero_template in HERO_TEMPLATES else HERO_TEMPLATES[_rng_i(seed_val, 3, 0, 0, HERO_TEMPLATES.size() - 1)]
	var b_prof := builder_profile(b_era)
	var o_prof := occupant_profile(o_era)

	# IMPORTANT (Gate D2): Shell seed depends ONLY on (seed, builder_era, hero_template) so changing
	# occupant_era on the same (seed, builder_era, hero_template) preserves 100% of the Builder Era
	# masonry shell while visibly & functionally transforming occupant props, lighting, and traps!
	var shell_seed := RealmRng.draw_u64(seed_val, _era_tag(b_era), RealmRng.STREAM_CNT_DUNGEON_PLAN, _era_tag(h_tpl), 0)

	var plan := Plan.new()
	plan.seed = seed_val
	plan.builder_era = b_era
	plan.occupant_era = o_era
	plan.hero_template = h_tpl
	plan.theme_kind = h_tpl
	plan.origin_story = b_era
	plan.era_layers = [b_era, o_era]
	plan.biome = b_prof.biome
	plan.gore_level = gore_level if gore_level in [&"off", &"low", &"full"] else &"low"
	plan.mission_archetype = &"chain" if ((shell_seed & 1) == 0) else &"diamond"
	plan.size = SIZE
	plan.floor_y = Y_LOWER
	plan.upper_floor_y = Y_UPPER
	plan.bay = DungeonBuilder.BAY
	plan.entrance_room_id = &"entrance"
	plan.hero_room_id = &"hero_vault"

	# 1. Place 2x1 Hero Vault on any of the 8 perimeter 2x1 pairs on the 3x3 grid.
	#    Keeping hero_vault on the perimeter leaves a 2x3 block of non-hero rooms so EVERY seed
	#    has >= 1..2 guaranteed Zone-0 tactical shortcut loops without bisecting the grid into a U!
	var pairs: Array = [
		[Vector2i(0, 0), Vector2i(1, 0), 0],
		[Vector2i(1, 0), Vector2i(2, 0), 0],
		[Vector2i(0, 2), Vector2i(1, 2), 0],
		[Vector2i(1, 2), Vector2i(2, 2), 0],
		[Vector2i(0, 0), Vector2i(0, 1), 2],
		[Vector2i(0, 1), Vector2i(0, 2), 2],
		[Vector2i(2, 0), Vector2i(2, 1), 2],
		[Vector2i(2, 1), Vector2i(2, 2), 2],
	]
	var hp_idx := _rng_i(shell_seed, 11, 0, 0, pairs.size() - 1)
	var hp: Array = pairs[hp_idx]
	var h0: Vector2i = hp[0]
	var h1: Vector2i = hp[1]
	var hero_axis: int = int(hp[2])
	var hero_cells: Array[Vector2i] = [h0, h1]

	# 2. Pick Entrance cell farthest (Manhattan >= 2) from hero_vault.
	var ent_cands: Array[Vector2i] = []
	var max_dist := -1
	for gz in 3:
		for gx in 3:
			var g := Vector2i(gx, gz)
			if g in hero_cells:
				continue
			var d := mini(absi(g.x - h0.x) + absi(g.y - h0.y), absi(g.x - h1.x) + absi(g.y - h1.y))
			if d > max_dist:
				max_dist = d
				ent_cands = [g]
			elif d == max_dist:
				ent_cands.append(g)
	var ent_cell: Vector2i = ent_cands[_rng_i(shell_seed, 12, 0, 0, ent_cands.size() - 1)]

	# 3. Choose active mid-cells (5 or 6 cells -> 6 or 7 non-hero grid rooms + 2x1 hero_vault).
	#    Leaving 0 or 1 void cell ensures rich loop connectivity AND distinct footprints across seeds!
	var non_hero_all: Array[Vector2i] = []
	for gz in 3:
		for gx in 3:
			var g := Vector2i(gx, gz)
			if not (g in hero_cells):
				non_hero_all.append(g)

	var active_non_hero: Array[Vector2i] = non_hero_all.duplicate()
	var drop_one := _rng_i(shell_seed, 13, 0, 0, 2) != 0  # ~2/3 drop 1 cell for silhouette variety, 1/3 full 3x3
	if drop_one:
		var drop_cands: Array[Vector2i] = []
		for g: Vector2i in non_hero_all:
			if g == ent_cell:
				continue
			var rem: Array[Vector2i] = []
			for c: Vector2i in non_hero_all:
				if c != g:
					rem.append(c)
			# Require >= 2 extra edges AND a remaining non-hero leaf whose removal keeps >= 1 Zone-0 cycle!
			if _cells_connected_with_cycle(rem, ent_cell, hero_cells, 2) and _can_keep_loop_after_leaf(rem, ent_cell):
				drop_cands.append(g)
		if not drop_cands.is_empty():
			var drop_cell: Vector2i = drop_cands[_rng_i(shell_seed, 14, 0, 0, drop_cands.size() - 1)]
			active_non_hero.erase(drop_cell)

	# 4. Build a deterministic spanning tree over active_non_hero rooted at ent_cell.
	var grid_adj := _grid_adjacency(active_non_hero)
	var tree_parent := {}       # Vector2i -> Vector2i
	var tree_children := {}     # Vector2i -> Array[Vector2i]
	var tree_depth := {ent_cell: 0}
	for c: Vector2i in active_non_hero:
		tree_children[c] = []
	var visited_cells := {ent_cell: true}
	var iter_n := 0
	while visited_cells.size() < active_non_hero.size() and iter_n < 64:
		iter_n += 1
		var frontier: Array = []
		for u: Vector2i in active_non_hero:
			if not visited_cells.has(u):
				continue
			for v: Vector2i in grid_adj[u]:
				if not visited_cells.has(v):
					frontier.append([u, v])
		if frontier.is_empty():
			break
		var pick: Array = frontier[_rng_i(shell_seed, 20, iter_n, 0, frontier.size() - 1)]
		var pu: Vector2i = pick[0]
		var pv: Vector2i = pick[1]
		visited_cells[pv] = true
		tree_parent[pv] = pu
		(tree_children[pu] as Array).append(pv)
		tree_depth[pv] = int(tree_depth[pu]) + 1

	# 5. Select pre_hero (non-hero room adjacent to hero_vault with maximum depth) & optional alt_hero.
	var hero_adj_cells: Array[Vector2i] = []
	for c: Vector2i in active_non_hero:
		if _is_adjacent_to_any(c, hero_cells):
			hero_adj_cells.append(c)
	hero_adj_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := int(tree_depth.get(a, 0))
		var db := int(tree_depth.get(b, 0))
		if da != db:
			return da > db
		return (a.y * 3 + a.x) < (b.y * 3 + b.x)
	)
	var pre_hero_cell: Vector2i = hero_adj_cells[0]

	# 6. Assign Mission Node Roles & Progression Zones (strictly key-before-lock!).
	#    Zone 0: Open exploration (entrance, anteroom, puzzle_room, vertical_shaft, trap_corridor, ...)
	#    Zone 1: Behind puzzle_gate_1 (in 'chain': holds key_chamber; in 'diamond': holds secret_vault_wing)
	#    Zone 2: hero_vault behind locked_gate_1 (requires key_vault)
	var zone_of_cell := {}
	for c: Vector2i in active_non_hero:
		zone_of_cell[c] = 0

	# Pick a Zone-1 leaf cell (guaranteed leaf of spanning tree != ent_cell and != pre_hero_cell)
	# preferring leaves that keep >= 1 tactical loop edge inside Zone 0!
	var z1_loop_cands: Array[Vector2i] = []
	var z1_cands: Array[Vector2i] = []
	for c: Vector2i in active_non_hero:
		if c == ent_cell or c == pre_hero_cell:
			continue
		if (tree_children[c] as Array).is_empty():
			z1_cands.append(c)
			var rem_z0: Array[Vector2i] = []
			for oc: Vector2i in active_non_hero:
				if oc != c:
					rem_z0.append(oc)
			if _has_extra_edge(rem_z0, grid_adj, tree_parent):
				z1_loop_cands.append(c)
	if not z1_loop_cands.is_empty():
		z1_cands = z1_loop_cands
	else:
		# Re-select a single leaf cell c != ent_cell, pre_hero_cell whose removal keeps Zone 0 connected + cyclic,
		# and re-root tree_parent over rem_z0 with c attached as a true leaf so loops >= 1 is guaranteed!
		var rescue_cands: Array[Vector2i] = []
		for c: Vector2i in active_non_hero:
			if c == ent_cell or c == pre_hero_cell:
				continue
			var rem_z0: Array[Vector2i] = []
			for oc: Vector2i in active_non_hero:
				if oc != c:
					rem_z0.append(oc)
			if _cells_connected_with_cycle(rem_z0, ent_cell, hero_cells, 1, 4):
				rescue_cands.append(c)
		if not rescue_cands.is_empty():
			var rc: Vector2i = rescue_cands[_rng_i(shell_seed, 24, 0, 0, rescue_cands.size() - 1)]
			var rem_z0: Array[Vector2i] = []
			for oc: Vector2i in active_non_hero:
				if oc != rc:
					rem_z0.append(oc)
			var rem_adj := _grid_adjacency(rem_z0)
			tree_parent.clear()
			tree_depth = {ent_cell: 0}
			for oc: Vector2i in active_non_hero:
				tree_children[oc] = []
			var rvis := {ent_cell: true}
			var rq: Array[Vector2i] = [ent_cell]
			var rqi := 0
			while rqi < rq.size():
				var ru := rq[rqi]
				rqi += 1
				for rv: Vector2i in rem_adj[ru]:
					if not rvis.has(rv):
						rvis[rv] = true
						tree_parent[rv] = ru
						(tree_children[ru] as Array).append(rv)
						tree_depth[rv] = int(tree_depth[ru]) + 1
						rq.append(rv)
			# Attach rc as a single leaf off its deepest neighbor in rem_z0.
			var best_p: Vector2i = grid_adj[rc][0]
			var best_pd := -1
			for nb: Vector2i in grid_adj[rc]:
				if rvis.has(nb) and int(tree_depth.get(nb, 0)) > best_pd:
					best_pd = int(tree_depth.get(nb, 0))
					best_p = nb
			tree_parent[rc] = best_p
			(tree_children[best_p] as Array).append(rc)
			tree_depth[rc] = best_pd + 1
			z1_cands = [rc]
	if z1_cands.is_empty():
		# Fallback: deepest non-entrance, non-pre_hero cell whose subtree doesn't contain pre_hero_cell.
		for c: Vector2i in active_non_hero:
			if c == ent_cell or c == pre_hero_cell:
				continue
			if not _in_subtree(pre_hero_cell, c, tree_parent):
				z1_cands.append(c)
	var z1_root: Vector2i = z1_cands[_rng_i(shell_seed, 25, 0, 0, z1_cands.size() - 1)] if not z1_cands.is_empty() else pre_hero_cell
	var has_z1_wing := z1_root != pre_hero_cell
	if has_z1_wing:
		for c: Vector2i in active_non_hero:
			if c == z1_root or _in_subtree(c, z1_root, tree_parent):
				zone_of_cell[c] = 1
	# Also ensure anteroom (first child of entrance in Zone 0) stays in Zone 0.
	var anteroom_cell := Vector2i(-1, -1)
	var ent_kids: Array = tree_children[ent_cell]
	for k_cell: Vector2i in ent_kids:
		if int(zone_of_cell[k_cell]) == 0:
			anteroom_cell = k_cell
			break
	if anteroom_cell == Vector2i(-1, -1) and not ent_kids.is_empty():
		anteroom_cell = ent_kids[0]
		zone_of_cell[anteroom_cell] = 0
		if anteroom_cell == z1_root:
			has_z1_wing = false

	# Assign deterministic human-readable room IDs & mission roles.
	var cell_to_rid := {}
	var rid_to_role := {}
	cell_to_rid[ent_cell] = &"entrance"
	rid_to_role[&"entrance"] = &"entrance"
	cell_to_rid[anteroom_cell] = &"anteroom"
	rid_to_role[&"anteroom"] = &"anteroom"

	# Determine key_chamber, puzzle_room, vertical_shaft, trap_corridor, and optional extra mid room.
	var z0_free: Array[Vector2i] = []
	var z1_cells: Array[Vector2i] = []
	for c: Vector2i in active_non_hero:
		if c == ent_cell or c == anteroom_cell:
			continue
		if int(zone_of_cell[c]) == 1:
			z1_cells.append(c)
		else:
			z0_free.append(c)
	z0_free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := int(tree_depth.get(a, 0))
		var db := int(tree_depth.get(b, 0))
		if da != db:
			return da < db
		return (a.y * 3 + a.x) < (b.y * 3 + b.x)
	)
	z1_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a.y * 3 + a.x) < (b.y * 3 + b.x)
	)

	var key_cell := Vector2i(-1, -1)
	var puzzle_cell := Vector2i(-1, -1)
	var shaft_cell := Vector2i(-1, -1)
	var trap_cell := Vector2i(-1, -1)

	# In 'chain' archetype: key_chamber lives inside Zone 1 (behind puzzle_gate_1), so player MUST
	# solve puzzle_room -> open puzzle_gate_1 -> enter key_chamber -> grab key_vault -> unlock hero_vault!
	# In 'diamond' archetype: key_chamber lives in Zone 0, puzzle_gate_1 unlocks Zone 1 treasure wing
	# (or flanking vault door) AND locked_gate_1 unlocks hero_vault!
	if plan.mission_archetype == &"chain" and not z1_cells.is_empty():
		key_cell = z1_cells[0]
		z1_cells.remove_at(0)
	else:
		# Place key_chamber in Zone 0 (deepest non-pre_hero if possible, else z0_free back).
		if not z0_free.is_empty():
			key_cell = z0_free[z0_free.size() - 1]
			z0_free.remove_at(z0_free.size() - 1)
		elif not z1_cells.is_empty():
			key_cell = z1_cells[0]
			z1_cells.remove_at(0)
			zone_of_cell[key_cell] = 0

	# Puzzle room MUST ALWAYS be in Zone 0 so its switches are strictly reachable before puzzle_gate_1!
	if not z0_free.is_empty():
		puzzle_cell = z0_free[0]
		z0_free.remove_at(0)
	else:
		puzzle_cell = anteroom_cell

	# Prefer pre_hero_cell (if still unassigned) for trap_corridor or vertical_shaft.
	if not z0_free.is_empty():
		shaft_cell = z0_free[0]
		z0_free.remove_at(0)
	if not z0_free.is_empty():
		trap_cell = z0_free[0]
		z0_free.remove_at(0)

	# Assign cell_to_rid for assigned special roles.
	if key_cell != Vector2i(-1, -1) and not cell_to_rid.has(key_cell):
		cell_to_rid[key_cell] = &"key_chamber"
		rid_to_role[&"key_chamber"] = &"key_chamber"
	if puzzle_cell != Vector2i(-1, -1) and not cell_to_rid.has(puzzle_cell):
		cell_to_rid[puzzle_cell] = &"puzzle_room"
		rid_to_role[&"puzzle_room"] = &"puzzle_room"
	if shaft_cell != Vector2i(-1, -1) and not cell_to_rid.has(shaft_cell):
		cell_to_rid[shaft_cell] = &"vertical_shaft"
		rid_to_role[&"vertical_shaft"] = &"vertical_shaft"
	if trap_cell != Vector2i(-1, -1) and not cell_to_rid.has(trap_cell):
		cell_to_rid[trap_cell] = &"trap_corridor"
		rid_to_role[&"trap_corridor"] = &"trap_corridor"

	# Remaining unassigned grid cells get auxiliary role IDs.
	var extra_idx := 0
	var extra_roles: Array[StringName] = [&"guard_hall", &"relic_wing", &"store_vault"]
	for c: Vector2i in active_non_hero:
		if not cell_to_rid.has(c):
			var rid := StringName("chamber_%d" % (extra_idx + 1))
			var role := extra_roles[extra_idx % extra_roles.size()]
			if int(zone_of_cell[c]) == 1:
				rid = &"vault_wing"
				role = &"relic_wing"
			cell_to_rid[c] = rid
			rid_to_role[rid] = role
			extra_idx += 1

	# 7. Assign Elevation Tiers (Y_UPPER = 40 near entrance, Y_LOWER = 24 deeper + hero_vault).
	#    Guarantee:
	#      - hero_vault is ALWAYS Y_LOWER (24) so sunken_sanctum basins & vault_rotunda mezzanine fit!
	#      - pre_hero is ALWAYS Y_LOWER (24) so locked_gate_1 into hero_vault is a flat framed door!
	#      - puzzle_gate_1 connects two rooms on the SAME floor_y so it is a flat framed door!
	#      - entrance & anteroom are Y_UPPER (40) (unless anteroom == pre_hero, then entrance is Y_UPPER
	#        and anteroom is Y_LOWER).
	var cell_y := {}
	for c: Vector2i in active_non_hero:
		if c == ent_cell:
			cell_y[c] = Y_UPPER
		elif c == pre_hero_cell:
			cell_y[c] = Y_LOWER
		elif c == anteroom_cell:
			cell_y[c] = Y_UPPER
		elif int(tree_depth.get(c, 2)) <= 1:
			cell_y[c] = Y_UPPER
		else:
			cell_y[c] = Y_LOWER
	# Keep Zone 1 rooms level with z1_root's parent so puzzle_gate_1 is ALWAYS a flat framed doorway!
	if has_z1_wing and tree_parent.has(z1_root):
		var z1_y: int = int(cell_y[tree_parent[z1_root]])
		for c: Vector2i in active_non_hero:
			if int(zone_of_cell[c]) == 1:
				cell_y[c] = z1_y

	# 8. Build Room Edge List: Tree edges + Zone-safe Loop edges (`shortcut_loop`) + Hero Gate edge.
	var all_edges: Array = []
	var used_pairs := {}
	var edge_counter := 0

	var add_edge := func(ca: Vector2i, cb: Vector2i, ra: StringName, rb: StringName, kind: StringName, is_loop: bool, gate_id: StringName, req_key: StringName, req_puz: StringName) -> void:
		var pk := _pair_key(ra, rb)
		if used_pairs.has(pk):
			return
		used_pairs[pk] = true
		edge_counter += 1
		var axis := 0 if ca.x != cb.x else 2
		all_edges.append({
			id = StringName("edge_%d" % edge_counter),
			a_cell = ca,
			b_cell = cb,
			a_room = ra,
			b_room = rb,
			axis = axis,
			kind = kind,
			is_loop = is_loop,
			gate_id = gate_id,
			required_key = req_key,
			required_puzzle = req_puz,
			traversal = &"flat",
		})

	# Spanning tree edges among non-hero cells.
	var puzzle_gate_edge_idx := -1
	for c: Vector2i in active_non_hero:
		if not tree_parent.has(c):
			continue
		var p: Vector2i = tree_parent[c]
		var rp: StringName = cell_to_rid[p]
		var rc: StringName = cell_to_rid[c]
		var is_puz_gate := has_z1_wing and c == z1_root
		if is_puz_gate:
			add_edge.call(p, c, rp, rc, &"puzzle_gate", false, &"puzzle_gate_1", &"", &"puzzle_1")
			puzzle_gate_edge_idx = all_edges.size() - 1
		else:
			add_edge.call(p, c, rp, rc, &"passage", false, &"", &"", &"")

	# Hero Vault primary gated edge (locked_gate_1 requiring key_vault).
	var hero_touch := _closest_cell(pre_hero_cell, hero_cells)
	add_edge.call(pre_hero_cell, hero_touch, cell_to_rid[pre_hero_cell], &"hero_vault", &"locked_gate", false, &"locked_gate_1", &"key_vault", &"")

	# Add 1..2 tactical shortcut_loop edges strictly within the SAME Zone (never bypassing gates!).
	var loop_cands: Array = []
	for u: Vector2i in active_non_hero:
		for v: Vector2i in grid_adj[u]:
			if (u.y * 3 + u.x) >= (v.y * 3 + v.x):
				continue
			if int(zone_of_cell[u]) != int(zone_of_cell[v]):
				continue
			var ru: StringName = cell_to_rid[u]
			var rv: StringName = cell_to_rid[v]
			if not used_pairs.has(_pair_key(ru, rv)):
				loop_cands.append([u, v, ru, rv])
	var loops_added := 0
	var max_loops := mini(2, loop_cands.size())
	for li in max_loops:
		var pick_i := _rng_i(shell_seed, 28, li, 0, loop_cands.size() - 1)
		var lc: Array = loop_cands[pick_i]
		loop_cands.remove_at(pick_i)
		add_edge.call(lc[0], lc[1], lc[2], lc[3], &"shortcut_loop", true, &"", &"", &"")
		loops_added += 1

	# If we had no Zone-1 wing (rare fallback), gate a second Hero entrance or a branch with puzzle_gate_1.
	var puzzle_gate_target := &"puzzle_gate_1"
	if puzzle_gate_edge_idx < 0:
		# Find an adjacent non-hero room to hero_vault != pre_hero_cell for a puzzle-gated shortcut to hero_vault.
		for alt_c: Vector2i in hero_adj_cells:
			if alt_c != pre_hero_cell:
				var h_alt := _closest_cell(alt_c, hero_cells)
				cell_y[alt_c] = Y_LOWER
				add_edge.call(alt_c, h_alt, cell_to_rid[alt_c], &"hero_vault", &"puzzle_gate", true, &"puzzle_gate_1", &"", &"puzzle_1")
				puzzle_gate_edge_idx = all_edges.size() - 1
				break

	# 9. Classify vertical edges into Stairs & Ladder/Rope Shafts.
	#    Guarantee at least 1 Ladder+Rope Shaft AND at least 1 Stone Stair Flight!
	var vert_indices: Array[int] = []
	for ei in all_edges.size():
		var e: Dictionary = all_edges[ei]
		var ya: int = Y_LOWER if e.a_room == &"hero_vault" else int(cell_y[e.a_cell])
		var yb: int = Y_LOWER if e.b_room == &"hero_vault" else int(cell_y[e.b_cell])
		if ya != yb and e.gate_id == &"":
			vert_indices.append(ei)

	# Ensure at least 2 ungated vertical edges whenever possible so every dungeon gets BOTH a stair AND a ladder!
	if vert_indices.size() < 2:
		# Flip one non-gated Zone-0 room (preferring vertical_shaft or trap_corridor) to create a second elevation transition.
		for c: Vector2i in active_non_hero:
			if c == ent_cell or c == pre_hero_cell or int(zone_of_cell[c]) != 0:
				continue
			if has_z1_wing and tree_parent.has(z1_root) and c == tree_parent[z1_root]:
				continue
			var orig_y: int = int(cell_y[c])
			cell_y[c] = Y_UPPER if orig_y == Y_LOWER else Y_LOWER
			var nv: Array[int] = []
			for ei in all_edges.size():
				var e: Dictionary = all_edges[ei]
				var ya: int = Y_LOWER if e.a_room == &"hero_vault" else int(cell_y[e.a_cell])
				var yb: int = Y_LOWER if e.b_room == &"hero_vault" else int(cell_y[e.b_cell])
				if ya != yb and e.gate_id == &"":
					nv.append(ei)
			if nv.size() >= 2:
				vert_indices = nv
				break
			cell_y[c] = orig_y

	# Pick the ladder edge (prefer one touching vertical_shaft, else first vertical edge).
	var ladder_edge_idx := -1
	for vi: int in vert_indices:
		var e: Dictionary = all_edges[vi]
		if e.a_room == &"vertical_shaft" or e.b_room == &"vertical_shaft":
			ladder_edge_idx = vi
			break
	if ladder_edge_idx < 0 and not vert_indices.is_empty():
		ladder_edge_idx = vert_indices[0]

	for ei in all_edges.size():
		var e: Dictionary = all_edges[ei]
		var ya: int = Y_LOWER if e.a_room == &"hero_vault" else int(cell_y[e.a_cell])
		var yb: int = Y_LOWER if e.b_room == &"hero_vault" else int(cell_y[e.b_cell])
		if ya == yb:
			e.traversal = &"flat"
		elif ei == ladder_edge_idx:
			e.traversal = &"ladder_rope"
		else:
			e.traversal = &"stair"

	# 10. Materialise Spatial Room Boxes (Builder Era governs masonry/floor/ceiling styles!).
	var mid_counter := 0
	var room_ids_sorted: Array[StringName] = []
	for c: Vector2i in active_non_hero:
		room_ids_sorted.append(cell_to_rid[c])
	room_ids_sorted.append(&"hero_vault")
	room_ids_sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	for rid: StringName in room_ids_sorted:
		if rid == &"hero_vault":
			var c0 := _cell_center(h0)
			var c1 := _cell_center(h1)
			var lo_x := mini(c0.x, c1.x) - (ROOM_HALF if hero_axis == 0 else HERO_HALF_W)
			var hi_x := maxi(c0.x, c1.x) + (ROOM_HALF if hero_axis == 0 else HERO_HALF_W)
			var lo_z := mini(c0.y, c1.y) - (HERO_HALF_W if hero_axis == 0 else ROOM_HALF)
			var hi_z := maxi(c0.y, c1.y) + (HERO_HALF_W if hero_axis == 0 else ROOM_HALF)
			var fy := Y_LOWER
			var hh := 74 if h_tpl == &"vault_rotunda" else 68
			var hero_wall: StringName = &"ashlar" if b_era in [&"imperial_vault", &"clan_crypt"] else b_prof.wall
			var hero_floor: StringName = &"cflag" if h_tpl == &"sunken_sanctum" else &"flag"
			var hero_ceil: StringName = &"vault" if h_tpl == &"sunken_sanctum" else (&"plank" if b_era == &"hearthfolk_cellar" else &"vault")
			plan.rooms[rid] = {
				id = rid,
				kind = &"hero_vault",
				role = &"hero_vault",
				theme_kind = h_tpl,
				hero_template = h_tpl,
				builder_era = b_era,
				occupant_era = o_era,
				grid = [h0, h1],
				hero_axis = hero_axis,
				lo = Vector3i(lo_x, fy, lo_z),
				hi = Vector3i(hi_x, fy + hh, hi_z),
				floor_y = fy,
				ceiling_h = hh,
				floor_style = hero_floor,
				ceiling_style = hero_ceil,
				wall_style = hero_wall,
				zone = 2,
				depth = 99,
				exits = [],
				has_mezzanine = h_tpl == &"vault_rotunda",
				mezz_end = 1,
				mezz_y = fy + 34,
			}
			plan.hero_room_pos = Vector3i((lo_x + hi_x) / 2, fy, (lo_z + hi_z) / 2)
		else:
			var g := Vector2i.ZERO
			for c: Vector2i in active_non_hero:
				if cell_to_rid[c] == rid:
					g = c
					break
			var cc := _cell_center(g)
			var fy: int = int(cell_y[g])
			var hw := ROOM_HALF - _rng_i(shell_seed, 31, mid_counter, 0, 2)
			var hd := ROOM_HALF - _rng_i(shell_seed, 32, mid_counter, 0, 2)
			var ch := 48 + _rng_i(shell_seed, 33, mid_counter, 0, 6)
			if rid == &"vertical_shaft":
				ch = maxi(ch, 54)
			var role: StringName = rid_to_role[rid]
			mid_counter += 1
			var fl_style: StringName = b_prof.floor
			var ce_style: StringName = b_prof.ceiling
			var wa_style: StringName = b_prof.wall
			if role == &"trap_corridor" and b_era == &"hearthfolk_cellar":
				fl_style = &"flag"
			plan.rooms[rid] = {
				id = rid,
				kind = role,
				role = role,
				builder_era = b_era,
				occupant_era = o_era,
				grid = [g],
				lo = Vector3i(cc.x - hw, fy, cc.y - hd),
				hi = Vector3i(cc.x + hw, fy + ch, cc.y + hd),
				floor_y = fy,
				ceiling_h = ch,
				floor_style = fl_style,
				ceiling_style = ce_style,
				wall_style = wa_style,
				zone = int(zone_of_cell[g]),
				depth = int(tree_depth.get(g, 0)),
				exits = [],
			}
			if rid == &"entrance":
				plan.entrance_pos = Vector3i(cc.x, fy, cc.y)

	# 11. Build Corridors, Doors (including locked_gate & puzzle_gate), Stairs & Ladder/Rope Shafts.
	var corr_idx := 0
	var door_idx := 0
	var stair_idx := 0
	var ladder_idx := 0
	for e: Dictionary in all_edges:
		corr_idx += 1
		var ra: Dictionary = plan.rooms[e.a_room]
		var rb: Dictionary = plan.rooms[e.b_room]
		var ca := _cell_center(e.a_cell)
		var cb := _cell_center(e.b_cell)
		var ya: int = int(ra.floor_y)
		var yb: int = int(rb.floor_y)
		var y_lo := mini(ya, yb)
		var y_hi := maxi(ya, yb)
		var axis: int = int(e.axis)
		var is_stair: bool = e.traversal == &"stair"
		var is_ladder: bool = e.traversal == &"ladder_rope"
		var half_w := (STAIR_W / 2) if is_stair else ((LADDER_CORR_W / 2) if is_ladder else (CORR_W / 2))
		var corr_h := (y_hi - y_lo) + 44 if (is_stair or is_ladder) else 44
		var clo: Vector3i
		var chi: Vector3i
		var ex_a: Vector3i
		var ex_b: Vector3i
		if axis == 0:
			var a_left := ca.x < cb.x
			var x0: int = int(ra.hi.x) if a_left else int(rb.hi.x)
			var x1: int = int(rb.lo.x) if a_left else int(ra.lo.x)
			var zc: int = (ca.y + cb.y) / 2
			clo = Vector3i(x0, y_lo, zc - half_w)
			chi = Vector3i(x1, y_lo + corr_h, zc + half_w)
			ex_a = Vector3i(x0 if a_left else x1, ya, zc)
			ex_b = Vector3i(x1 if a_left else x0, yb, zc)
		else:
			var a_top := ca.y < cb.y
			var z0: int = int(ra.hi.z) if a_top else int(rb.hi.z)
			var z1: int = int(rb.lo.z) if a_top else int(ra.lo.z)
			var xc: int = (ca.x + cb.x) / 2
			clo = Vector3i(xc - half_w, y_lo, z0)
			chi = Vector3i(xc + half_w, y_lo + corr_h, z1)
			ex_a = Vector3i(xc, ya, z0 if a_top else z1)
			ex_b = Vector3i(xc, yb, z1 if a_top else z0)

		(ra.exits as Array).append(ex_a)
		(rb.exits as Array).append(ex_b)

		var cid := StringName("corr_%d" % corr_idx)
		plan.corridors.append({
			id = cid,
			from = e.a_room,
			to = e.b_room,
			lo = clo,
			hi = chi,
			axis = axis,
			is_loop = bool(e.is_loop),
			is_stair = is_stair,
			is_ladder = is_ladder,
			floor_y = y_lo,
			from_y = ya,
			to_y = yb,
			gate_id = e.gate_id,
			traversal = e.traversal,
		})

		if is_stair:
			stair_idx += 1
			var dir_to_hi: int
			if axis == 0:
				dir_to_hi = (1 if ca.x < cb.x else -1) if ya < yb else (-1 if ca.x < cb.x else 1)
			else:
				dir_to_hi = (1 if ca.y < cb.y else -1) if ya < yb else (-1 if ca.y < cb.y else 1)
			var delta := y_hi - y_lo
			var risers := maxi(1, ceili(float(delta) / float(STAIR_RISE)))
			plan.stair_links.append({
				id = StringName("stair_%d" % stair_idx),
				corridor_id = cid,
				from_room = e.a_room if ya < yb else e.b_room,
				to_room = e.b_room if ya < yb else e.a_room,
				corr_lo = clo,
				corr_hi = chi,
				y_lo = y_lo,
				y_hi = y_hi,
				axis = axis,
				dir = dir_to_hi,
				width = STAIR_W,
				risers = risers,
				rise = float(delta) / float(risers),
				going = STAIR_GOING,
				ceiling_y = y_hi + 44,
				min_headroom = 44,
				lo = Vector3i(clo.x, y_lo, clo.z),
				hi = Vector3i(chi.x, y_hi + 44, chi.z),
				foot = ex_a if ya < yb else ex_b,
				top = ex_b if ya < yb else ex_a,
			})
		elif is_ladder:
			ladder_idx += 1
			var dir_to_hi: int
			if axis == 0:
				dir_to_hi = (1 if ca.x < cb.x else -1) if ya < yb else (-1 if ca.x < cb.x else 1)
			else:
				dir_to_hi = (1 if ca.y < cb.y else -1) if ya < yb else (-1 if ca.y < cb.y else 1)
			var span_lo := clo.x if axis == 0 else clo.z
			var span_hi := chi.x if axis == 0 else chi.z
			var mid_s := (span_lo + span_hi) / 2
			var c_mid := ((clo.z + chi.z) / 2) if axis == 0 else ((clo.x + chi.x) / 2)
			# Cliff face stands at mid_s; lower side has floor y_lo, upper side has solid stone ledge y_hi!
			var facing := Vector3i(-dir_to_hi, 0, 0) if axis == 0 else Vector3i(0, 0, -dir_to_hi)
			var rail_pos := Vector3i(mid_s, y_lo, c_mid) if axis == 0 else Vector3i(c_mid, y_lo, mid_s)
			var bottom_pos := rail_pos + facing * 6
			var top_pos := Vector3i(mid_s + dir_to_hi * 6, y_hi, c_mid) if axis == 0 else Vector3i(c_mid, y_hi, mid_s + dir_to_hi * 6)
			var climb_lo := Vector3i(bottom_pos.x - 5, y_lo, bottom_pos.z - 5)
			var climb_hi := Vector3i(bottom_pos.x + 6, y_hi + 32, bottom_pos.z + 6)
			plan.ladder_links.append({
				id = StringName("ladder_%d" % ladder_idx),
				corridor_id = cid,
				kind = &"ladder_rope",
				room_a = e.a_room if ya < yb else e.b_room,
				room_b = e.b_room if ya < yb else e.a_room,
				corr_lo = clo,
				corr_hi = chi,
				axis = axis,
				dir = dir_to_hi,
				y_lo = y_lo,
				y_hi = y_hi,
				height = y_hi - y_lo,
				width = 10,
				ceiling_y = y_hi + 44,
				rail_pos = rail_pos,
				facing = facing,
				bottom_pos = bottom_pos,
				top_pos = top_pos,
				climb_lo = climb_lo,
				climb_hi = climb_hi,
				has_rope = true,
				is_mezzanine = false,
			})
		else:
			# Flat corridor: install a framed doorway (ordinary, locked_gate, or puzzle_gate!).
			door_idx += 1
			var mid_x := (clo.x + chi.x) / 2
			var mid_z := (clo.z + chi.z) / 2
			var d_n := Vector3i(1, 0, 0) if axis == 0 else Vector3i(0, 0, 1)
			var is_locked_gate: bool = e.gate_id != &""
			var g_kind := &"open_door"
			var d_style: StringName = b_prof.door_style
			var lock_tier := 0
			if e.kind == &"locked_gate":
				g_kind = &"locked_gate"
				d_style = &"bars" if (b_era == &"clan_crypt" or h_tpl == &"vault_rotunda") else &"iron"
				lock_tier = 2
			elif e.kind == &"puzzle_gate":
				g_kind = &"puzzle_gate"
				d_style = &"bars"
				lock_tier = 3
			elif e.is_loop:
				g_kind = &"shortcut_door"
			plan.doors.append({
				id = e.gate_id if is_locked_gate else StringName("door_%d" % door_idx),
				corridor_id = cid,
				room_a = e.a_room,
				room_b = e.b_room,
				base = Vector3i(mid_x, y_lo, mid_z),
				n = d_n,
				w = DOOR_W,
				h = DOOR_H,
				depth = 4,
				style = d_style,
				open = not is_locked_gate,
				locked = is_locked_gate,
				gate_kind = g_kind,
				required_key = e.required_key,
				required_puzzle = e.required_puzzle,
				lock_tier = lock_tier,
			})

		plan.mission_edges.append({
			id = e.id,
			from = e.a_room,
			to = e.b_room,
			kind = e.kind,
			is_loop = bool(e.is_loop),
			gate_id = e.gate_id,
			required_key = e.required_key,
			required_puzzle = e.required_puzzle,
			traversal = e.traversal,
		})

	# 12. Pick Hero Vault mezzanine end (if vault_rotunda) on a 0-exit short end, and attach mezzanine ladder!
	var hr: Dictionary = plan.rooms[&"hero_vault"]
	if bool(hr.get("has_mezzanine", false)):
		var m_end := _choose_free_short_end(hr)
		hr.mezz_end = m_end
		var hlo: Vector3i = hr.lo
		var hhi: Vector3i = hr.hi
		var hfy: int = int(hr.floor_y)
		var mezz_y: int = int(hr.mezz_y)
		var along_x: bool = int(hr.hero_axis) == 0
		var m_lo: Vector3i
		var m_hi: Vector3i
		var l_rail: Vector3i
		var l_facing: Vector3i
		var l_bot: Vector3i
		var l_top: Vector3i
		if along_x:
			if m_end > 0:
				m_lo = Vector3i(hhi.x - 36, mezz_y, hlo.z + 2)
				m_hi = Vector3i(hhi.x - 1, mezz_y + 38, hhi.z - 2)
				l_rail = Vector3i(m_lo.x, hfy, (hlo.z + hhi.z) / 2)
				l_facing = Vector3i(-1, 0, 0)
			else:
				m_lo = Vector3i(hlo.x + 1, mezz_y, hlo.z + 2)
				m_hi = Vector3i(hlo.x + 36, mezz_y + 38, hhi.z - 2)
				l_rail = Vector3i(m_hi.x - 1, hfy, (hlo.z + hhi.z) / 2)
				l_facing = Vector3i(1, 0, 0)
			l_bot = l_rail + l_facing * 6
			l_top = l_rail - l_facing * 7 + Vector3i(0, mezz_y - hfy, 0)
		else:
			if m_end > 0:
				m_lo = Vector3i(hlo.x + 2, mezz_y, hhi.z - 36)
				m_hi = Vector3i(hhi.x - 2, mezz_y + 38, hhi.z - 1)
				l_rail = Vector3i((hlo.x + hhi.x) / 2, hfy, m_lo.z)
				l_facing = Vector3i(0, 0, -1)
			else:
				m_lo = Vector3i(hlo.x + 2, mezz_y, hlo.z + 1)
				m_hi = Vector3i(hhi.x - 2, mezz_y + 38, hlo.z + 36)
				l_rail = Vector3i((hlo.x + hhi.x) / 2, hfy, m_hi.z - 1)
				l_facing = Vector3i(0, 0, 1)
			l_bot = l_rail + l_facing * 6
			l_top = l_rail - l_facing * 7 + Vector3i(0, mezz_y - hfy, 0)
		hr.mezz_lo = m_lo
		hr.mezz_hi = m_hi
		ladder_idx += 1
		plan.ladder_links.append({
			id = StringName("ladder_%d" % ladder_idx),
			corridor_id = &"hero_mezzanine",
			kind = &"mezzanine_ladder",
			room_a = &"hero_vault",
			room_b = &"hero_vault",
			corr_lo = m_lo,
			corr_hi = m_hi,
			axis = 0 if along_x else 2,
			dir = -l_facing.x if along_x else -l_facing.z,
			y_lo = hfy,
			y_hi = mezz_y,
			height = mezz_y - hfy,
			width = 10,
			ceiling_y = hhi.y,
			rail_pos = l_rail,
			facing = l_facing,
			bottom_pos = l_bot,
			top_pos = l_top,
			climb_lo = Vector3i(l_bot.x - 5, hfy, l_bot.z - 5),
			climb_hi = Vector3i(l_bot.x + 6, mezz_y + 32, l_bot.z + 6),
			has_rope = false,
			is_mezzanine = true,
		})

	# 13. Attach recessed perimeter Secret Alcove (always reachable from its host room).
	_attach_secret_alcove(plan, active_non_hero, hero_cells, cell_to_rid, shell_seed, b_prof)

	# 14. Populate mission_nodes table.
	var final_rkeys := plan.rooms.keys()
	final_rkeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for rid: StringName in final_rkeys:
		var r: Dictionary = plan.rooms[rid]
		plan.mission_nodes.append({
			id = rid,
			role = r.role,
			zone = int(r.get("zone", 0)),
			depth = int(r.get("depth", 0)),
			floor_y = int(r.floor_y),
		})

	# 15. Plan Keys, Puzzles (2 linked switches), Traps (occupant-era flavored), Loot & Dark Anchors!
	_plan_keys_puzzles_traps(plan, shell_seed, b_prof, o_prof, puzzle_gate_target)
	_plan_loot_and_dark_anchors(plan, shell_seed)

	return plan


static func _cells_connected_with_cycle(cells: Array[Vector2i], start: Vector2i, hero_cells: Array[Vector2i], min_extra := 1, min_cells := 6) -> bool:
	if cells.size() < min_cells:
		return false
	var cell_set := {}
	for c: Vector2i in cells:
		cell_set[c] = true
	if not cell_set.has(start):
		return false
	# BFS connectivity
	var vis := {start: true}
	var q: Array[Vector2i] = [start]
	var qi := 0
	var adj_hero := false
	var edges := 0
	while qi < q.size():
		var u := q[qi]
		qi += 1
		if _is_adjacent_to_any(u, hero_cells):
			adj_hero = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var v := u + d
			if cell_set.has(v):
				edges += 1
				if not vis.has(v):
					vis[v] = true
					q.append(v)
	var undirected_edges := edges / 2
	var extra_edges := undirected_edges - (cells.size() - 1)
	return vis.size() == cells.size() and adj_hero and extra_edges >= min_extra


static func _can_keep_loop_after_leaf(cells: Array[Vector2i], start: Vector2i) -> bool:
	var cset := {}
	for c: Vector2i in cells:
		cset[c] = true
	for leaf: Vector2i in cells:
		if leaf == start:
			continue
		var rem: Array[Vector2i] = []
		for c: Vector2i in cells:
			if c != leaf:
				rem.append(c)
		# Check rem is connected and has >= 1 cycle (edges >= nodes).
		var rset := {}
		for c: Vector2i in rem:
			rset[c] = true
		var vis := {start: true}
		var q: Array[Vector2i] = [start]
		var qi := 0
		var e2 := 0
		while qi < q.size():
			var u := q[qi]
			qi += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var v := u + d
				if rset.has(v):
					e2 += 1
					if not vis.has(v):
						vis[v] = true
						q.append(v)
		if vis.size() == rem.size() and (e2 / 2) >= rem.size():
			return true
	return false


static func _has_extra_edge(cells: Array[Vector2i], grid_adj: Dictionary, tree_parent: Dictionary) -> bool:
	var cset := {}
	for c: Vector2i in cells:
		cset[c] = true
	for u: Vector2i in cells:
		for v: Vector2i in grid_adj.get(u, []):
			if not cset.has(v):
				continue
			if (u.y * 3 + u.x) >= (v.y * 3 + v.x):
				continue
			var is_tree: bool = (tree_parent.get(u, Vector2i(-9, -9)) == v) or (tree_parent.get(v, Vector2i(-9, -9)) == u)
			if not is_tree:
				return true
	return false


static func _grid_adjacency(cells: Array[Vector2i]) -> Dictionary:
	var cell_set := {}
	for c: Vector2i in cells:
		cell_set[c] = true
	var adj := {}
	for c: Vector2i in cells:
		var nbrs: Array[Vector2i] = []
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if cell_set.has(n):
				nbrs.append(n)
		adj[c] = nbrs
	return adj


static func _is_adjacent_to_any(c: Vector2i, group: Array[Vector2i]) -> bool:
	for g: Vector2i in group:
		if absi(c.x - g.x) + absi(c.y - g.y) == 1:
			return true
	return false


static func _closest_cell(c: Vector2i, group: Array[Vector2i]) -> Vector2i:
	var best := group[0]
	var best_d := 999
	for g: Vector2i in group:
		var d := absi(c.x - g.x) + absi(c.y - g.y)
		if d < best_d:
			best_d = d
			best = g
	return best


static func _in_subtree(node: Vector2i, anc: Vector2i, parent_map: Dictionary) -> bool:
	var cur := node
	var guard := 0
	while parent_map.has(cur) and guard < 16:
		guard += 1
		var p: Vector2i = parent_map[cur]
		if p == anc:
			return true
		cur = p
	return false


static func _choose_free_short_end(r: Dictionary) -> int:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var along_x: bool = int(r.get("hero_axis", 0)) == 0
	var hi_blocked := 0
	var lo_blocked := 0
	for ex: Vector3i in r.get("exits", []):
		if along_x:
			if absi(ex.x - hi.x) <= 50:
				hi_blocked += 1
			if absi(ex.x - lo.x) <= 50:
				lo_blocked += 1
		else:
			if absi(ex.z - hi.z) <= 50:
				hi_blocked += 1
			if absi(ex.z - lo.z) <= 50:
				lo_blocked += 1
	if hi_blocked == 0:
		return 1
	if lo_blocked == 0:
		return -1
	return 1 if hi_blocked <= lo_blocked else -1


static func _attach_secret_alcove(
	plan: Plan,
	active_non_hero: Array[Vector2i],
	hero_cells: Array[Vector2i],
	cell_to_rid: Dictionary,
	shell_seed: int,
	b_prof: Dictionary
) -> void:
	var occ := {}
	for c: Vector2i in active_non_hero:
		occ[c] = true
	for hc: Vector2i in hero_cells:
		occ[hc] = true
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var host_cands: Array = []
	for c: Vector2i in active_non_hero:
		var rid: StringName = cell_to_rid[c]
		if rid == &"entrance":
			continue
		var r: Dictionary = plan.rooms[rid]
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		for d: Vector2i in dirs:
			var ng := c + d
			var in_grid := ng.x >= 0 and ng.x < 3 and ng.y >= 0 and ng.y < 3
			if in_grid and occ.has(ng):
				continue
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
	var pick: Array = host_cands[_rng_i(shell_seed, 35, 0, 0, host_cands.size() - 1)]
	var hrid: StringName = pick[0]
	var d: Vector2i = pick[1]
	var hr: Dictionary = plan.rooms[hrid]
	var fy: int = int(hr.floor_y)
	var cx: int = (int(hr.lo.x) + int(hr.hi.x)) / 2
	var cz: int = (int(hr.lo.z) + int(hr.hi.z)) / 2
	var alo: Vector3i
	var ahi: Vector3i
	if d.x > 0:
		alo = Vector3i(hr.hi.x, fy, cz - 14)
		ahi = Vector3i(hr.hi.x + 22, fy + 44, cz + 14)
		(hr.exits as Array).append(Vector3i(hr.hi.x, fy, cz))
	elif d.x < 0:
		alo = Vector3i(hr.lo.x - 22, fy, cz - 14)
		ahi = Vector3i(hr.lo.x, fy + 44, cz + 14)
		(hr.exits as Array).append(Vector3i(hr.lo.x, fy, cz))
	elif d.y > 0:
		alo = Vector3i(cx - 14, fy, hr.hi.z)
		ahi = Vector3i(cx + 14, fy + 44, hr.hi.z + 22)
		(hr.exits as Array).append(Vector3i(cx, fy, hr.hi.z))
	else:
		alo = Vector3i(cx - 14, fy, hr.lo.z - 22)
		ahi = Vector3i(cx + 14, fy + 44, hr.lo.z)
		(hr.exits as Array).append(Vector3i(cx, fy, hr.lo.z))
	plan.rooms[&"secret_alcove"] = {
		id = &"secret_alcove",
		kind = &"secret_alcove",
		role = &"secret_alcove",
		builder_era = plan.builder_era,
		occupant_era = plan.occupant_era,
		host = hrid,
		dir = d,
		grid = [],
		lo = alo,
		hi = ahi,
		floor_y = fy,
		ceiling_h = 44,
		floor_style = b_prof.floor,
		ceiling_style = &"vault" if b_prof.has_vault_ribs else &"rock",
		wall_style = b_prof.wall,
		zone = int(hr.get("zone", 0)),
		depth = int(hr.get("depth", 1)) + 1,
		exits = [Vector3i((alo.x + ahi.x) / 2, fy, (alo.z + ahi.z) / 2)],
	}
	plan.mission_edges.append({
		id = &"edge_secret_alcove",
		from = hrid,
		to = &"secret_alcove",
		kind = &"secret_passage",
		is_loop = false,
		gate_id = &"",
		required_key = &"",
		required_puzzle = &"",
		traversal = &"flat",
	})


static func _clear_of_exits(r: Dictionary, box_lo: Vector3i, box_hi: Vector3i, margin := 10) -> bool:
	for ex: Vector3i in r.get("exits", []):
		if ex.x >= box_lo.x - margin and ex.x <= box_hi.x + margin and ex.z >= box_lo.z - margin and ex.z <= box_hi.z + margin:
			return false
	return true


static func _pick_safe_corner(r: Dictionary, pad := 10, margin := 12) -> Dictionary:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = int(r.floor_y)
	var cands := [
		{pos = Vector3i(lo.x + pad, fy, lo.z + pad), facing = Vector3i(1, 0, 0), wall_pos = Vector3i(lo.x, fy, lo.z + pad)},
		{pos = Vector3i(hi.x - pad, fy, hi.z - pad), facing = Vector3i(-1, 0, 0), wall_pos = Vector3i(hi.x - 1, fy, hi.z - pad)},
		{pos = Vector3i(lo.x + pad, fy, hi.z - pad), facing = Vector3i(0, 0, -1), wall_pos = Vector3i(lo.x + pad, fy, hi.z - 1)},
		{pos = Vector3i(hi.x - pad, fy, lo.z + pad), facing = Vector3i(0, 0, 1), wall_pos = Vector3i(hi.x - pad, fy, lo.z)},
	]
	for cand: Dictionary in cands:
		var p: Vector3i = cand.pos
		if _clear_of_exits(r, p - Vector3i(5, 0, 5), p + Vector3i(5, 16, 5), margin):
			return cand
	return cands[0]


static func _plan_keys_puzzles_traps(
	plan: Plan,
	shell_seed: int,
	_b_prof: Dictionary,
	o_prof: Dictionary,
	puzzle_gate_target: StringName
) -> void:
	# 1. Vault Key on a stone/brass key pedestal in key_chamber.
	var key_rid := &"key_chamber" if plan.rooms.has(&"key_chamber") else &"anteroom"
	var kr: Dictionary = plan.rooms[key_rid]
	var k_spot := _pick_safe_corner(kr, 10, 10)
	plan.keys.append({
		id = &"key_vault",
		name = "Sanctum Vault Key",
		room = key_rid,
		pos = k_spot.pos,
		unlocks_gate = &"locked_gate_1",
		kind = &"vault_key",
	})

	# 2. Environmental Puzzle in puzzle_room: 2 linked switches (weighted pressure stone + wall lever)
	#    linked to puzzle_gate_1!
	var puz_rid := &"puzzle_room" if plan.rooms.has(&"puzzle_room") else &"anteroom"
	var pr: Dictionary = plan.rooms[puz_rid]
	var plo: Vector3i = pr.lo
	var phi: Vector3i = pr.hi
	var pfy: int = int(pr.floor_y)
	var sw1_pos := Vector3i(plo.x + 11, pfy, plo.z + 11)
	var sw2_pos := Vector3i(phi.x - 11, pfy, phi.z - 11)
	# Ensure switches stay clear of exits.
	var sw_cands := [
		[Vector3i(plo.x + 11, pfy, plo.z + 11), Vector3i(1, 0, 0)],
		[Vector3i(phi.x - 11, pfy, phi.z - 11), Vector3i(-1, 0, 0)],
		[Vector3i(plo.x + 11, pfy, phi.z - 11), Vector3i(0, 0, -1)],
		[Vector3i(phi.x - 11, pfy, plo.z + 11), Vector3i(0, 0, 1)],
	]
	var chosen_sw: Array = []
	for sc: Array in sw_cands:
		var sp: Vector3i = sc[0]
		if _clear_of_exits(pr, sp - Vector3i(4, 0, 4), sp + Vector3i(4, 14, 4), 8):
			chosen_sw.append(sc)
			if chosen_sw.size() == 2:
				break
	while chosen_sw.size() < 2:
		chosen_sw.append(sw_cands[chosen_sw.size()])
	sw1_pos = chosen_sw[0][0]
	sw2_pos = chosen_sw[1][0]

	var gate_pos := Vector3i.ZERO
	for dr: Dictionary in plan.doors:
		if dr.id == puzzle_gate_target:
			gate_pos = dr.base
			break

	plan.puzzles.append({
		id = &"puzzle_1",
		kind = &"dual_counterweight_lever",
		room = puz_rid,
		unlocks_gate = puzzle_gate_target,
		gate_pos = gate_pos,
		required_count = 2,
		switches = [
			{id = &"sw_1a", kind = &"wall_lever", room = puz_rid, pos = sw1_pos, facing = chosen_sw[0][1]},
			{id = &"sw_1b", kind = &"weight_plate", room = puz_rid, pos = sw2_pos, facing = chosen_sw[1][1]},
		],
	})

	# 3. Traps (Occupant-Era flavored! Always place 2 distinct traps with generous bypass clearance).
	var trap_rooms: Array[StringName] = []
	for cand_rid: StringName in [&"trap_corridor", &"anteroom", &"key_chamber", &"vertical_shaft", &"puzzle_room"]:
		if plan.rooms.has(cand_rid) and not (cand_rid in trap_rooms):
			trap_rooms.append(cand_rid)
			if trap_rooms.size() >= 2:
				break

	var t_idx := 0
	for trid: StringName in trap_rooms:
		var tr_room: Dictionary = plan.rooms[trid]
		var tlo: Vector3i = tr_room.lo
		var thi: Vector3i = tr_room.hi
		var tfy: int = int(tr_room.floor_y)
		var tcx: int = (tlo.x + thi.x) / 2
		var tcz: int = (tlo.z + thi.z) / 2
		var off_x := (-6 if (shell_seed + t_idx) % 2 == 0 else 6)
		var off_z := (-6 if ((shell_seed >> 2) + t_idx) % 2 == 0 else 6)
		var tpos := Vector3i(tcx + off_x, tfy, tcz + off_z)
		t_idx += 1
		plan.traps.append({
			id = StringName("trap_%d" % t_idx),
			kind = o_prof.trap_kind,
			room = trid,
			pos = tpos,
			trigger_lo = tpos - Vector3i(4, 0, 4),
			trigger_hi = tpos + Vector3i(5, 10, 5),
			facing = Vector3i(1, 0, 0),
			detect_dc = int(o_prof.detect_dc),
			disarm_dc = int(o_prof.disarm_dc),
			damage = int(o_prof.trap_damage),
			status = o_prof.trap_status,
			matter_effect = o_prof.trap_matter,
			repeatable = (t_idx == 1),
			era_flavor = plan.occupant_era,
		})


static func _make_wall_dark_anchor(id: StringName, r: Dictionary, kind: StringName, prefer_end_landing := false) -> Dictionary:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = int(r.floor_y)
	var cands: Array = []
	var along_x: bool = int(r.get("hero_axis", 0)) == 0
	var mezz_end: int = int(r.get("mezz_end", 0))
	if prefer_end_landing:
		if along_x:
			if mezz_end != -1:
				cands.append([Vector3i(lo.x - 1, fy - 1, lo.z + 4), Vector3i(lo.x + 11, fy + 22, lo.z + 18), 0, lo.x - 1, 1, Vector3i(lo.x + 4, fy, lo.z + 10)])
				cands.append([Vector3i(lo.x - 1, fy - 1, hi.z - 18), Vector3i(lo.x + 11, fy + 22, hi.z - 4), 0, lo.x - 1, 1, Vector3i(lo.x + 4, fy, hi.z - 10)])
			if mezz_end != 1:
				cands.append([Vector3i(hi.x - 11, fy - 1, lo.z + 4), Vector3i(hi.x + 1, fy + 22, lo.z + 18), 0, hi.x, -1, Vector3i(hi.x - 5, fy, lo.z + 10)])
				cands.append([Vector3i(hi.x - 11, fy - 1, hi.z - 18), Vector3i(hi.x + 1, fy + 22, hi.z - 4), 0, hi.x, -1, Vector3i(hi.x - 5, fy, hi.z - 10)])
		else:
			if mezz_end != -1:
				cands.append([Vector3i(lo.x + 4, fy - 1, lo.z - 1), Vector3i(lo.x + 18, fy + 22, lo.z + 11), 2, lo.z - 1, 1, Vector3i(lo.x + 10, fy, lo.z + 4)])
				cands.append([Vector3i(hi.x - 18, fy - 1, lo.z - 1), Vector3i(hi.x - 4, fy + 22, lo.z + 11), 2, lo.z - 1, 1, Vector3i(hi.x - 10, fy, lo.z + 4)])
			if mezz_end != 1:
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


static func _plan_loot_and_dark_anchors(plan: Plan, shell_seed: int) -> void:
	var hr: Dictionary = plan.rooms[&"hero_vault"]
	var hlo: Vector3i = hr.lo
	var hhi: Vector3i = hr.hi
	var hfy: int = int(hr.floor_y)
	var hcx: int = (hlo.x + hhi.x) / 2
	var hcz: int = (hlo.z + hhi.z) / 2
	plan.loot_anchors.append({
		id = &"hero_hoard",
		room = &"hero_vault",
		kind = &"sanctum_reliquary" if plan.hero_template == &"sunken_sanctum" else &"rotunda_strongbox",
		pos = Vector3i(hcx, hfy, hcz),
		tier = 3,
	})
	plan.dark_anchors.append(_make_wall_dark_anchor(&"hero_dark_1", hr, &"shackle_stain", true))

	if plan.rooms.has(&"secret_alcove"):
		var ar: Dictionary = plan.rooms[&"secret_alcove"]
		plan.loot_anchors.append({
			id = &"secret_cache",
			room = &"secret_alcove",
			kind = &"alcove_chest",
			pos = Vector3i((int(ar.lo.x) + int(ar.hi.x)) / 2, int(ar.floor_y), (int(ar.lo.z) + int(ar.hi.z)) / 2),
			tier = 2,
		})

	var side_rid := &"trap_corridor" if plan.rooms.has(&"trap_corridor") else &"anteroom"
	var sr: Dictionary = plan.rooms[side_rid]
	plan.dark_anchors.append(_make_wall_dark_anchor(&"side_dark_1", sr, &"stain_patch", false))
	plan.shaft = Vector2i(hcx + _rng_i(shell_seed, 40, 0, -4, 4), hcz + _rng_i(shell_seed, 41, 0, -4, 4))


## Returns a canonical structural topology signature string for verifying distinct mission topologies.
static func topology_signature(plan: Plan) -> String:
	if plan == null or not (plan.rooms is Dictionary):
		return ""
	var r_parts: Array[String] = []
	var rkeys := plan.rooms.keys()
	rkeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for rk: StringName in rkeys:
		var r: Dictionary = plan.rooms[rk]
		r_parts.append("%s:%s@%d:%s" % [rk, r.role, int(r.floor_y), str(r.get("grid", []))])
	var e_parts: Array[String] = []
	for e: Dictionary in plan.mission_edges:
		e_parts.append("%s-%s:%s:%s:%s" % [e.from, e.to, e.kind, e.traversal, e.gate_id])
	e_parts.sort()
	return "%s|%s|%s|%s|%s" % [
		String(plan.mission_archetype),
		String(plan.hero_template),
		str(plan.entrance_pos),
		",".join(r_parts),
		",".join(e_parts),
	]
