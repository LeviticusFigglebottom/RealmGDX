class_name MobileSettlement
extends RefCounted
## M12 Seasonal Migrating Steppe Riders / Nomadic Wagon & Yurt Camp (`docs/GAPS.md` G-77, `docs/STRUCTURES.md` §14).
## Combines two integrated layers:
##   1. Voxel Camp Realizer (`plan_for` / `build`): builds a compact collapsible Steppe Riders yurt cluster
##      (central Khan's Great Yurt + 2 flanking herder yurts with crimson/woad felt bands & smoke-hole toono),
##      a defensive 4-wagon covered-wagon laager ring (spoked timber wheels, plank beds, canvas tilts),
##      horse tether rail, banner standards, and ancestral kurgan stone marker on `VoxelVolume` (0 floaters,
##      0 overflow, 4-way facing, 100% RigActor walkable).
##   2. Seasonal Migration & Multiplayer Session (`NomadCampTracker`): simulates seasonal migration waypoints
##      (`Spring` summer pastures -> `Summer` high steppe -> `Autumn` sheltered valleys -> `Winter` river bends)
##      synchronized with live C++ `Chronicle` ticks (`ChronicleFormat.TICKS_PER_DAY = 1440`), multiplayer
##      `CommandBus`/`PlayerSlots` camp interactions, and lossless `SaveGame` Format-3 `.rlmsav` round-trip
##      (`export_state_dict` / `import_state_dict` with lossless `$i64`, ZERO `var_to_bytes`).

const GROUND_PAD_DEPTH := 12
const DEFAULT_LOT_SIZE := Vector3i(144, 80, 136)

const SEASON_SPRING := &"spring"
const SEASON_SUMMER := &"summer"
const SEASON_AUTUMN := &"autumn"
const SEASON_WINTER := &"winter"
const SEASONS: Array[StringName] = [SEASON_SPRING, SEASON_SUMMER, SEASON_AUTUMN, SEASON_WINTER]

const DAYS_PER_SEASON := 90
const DAYS_PER_YEAR := 360
const MIGRATION_TRANSIT_DAYS := 5

const CLAN_PREFIXES: Array[String] = [
	"Altai", "Khorin", "Sargat", "Tumen", "Bayan", "Orkhon", "Daur", "Kipchak",
]
const CLAN_SUFFIXES: Array[String] = [
	"Wind-Riders", "Red-Felt Horde", "Swift-Hoof Clan", "Golden Bridle", "Dawn-Herders", "Steppe-Kins",
]

const CAMP_COMMANDS: Array = [
	[&"nomad_visit_camp", ["camp_id"]],
	[&"nomad_trade_mounts", ["camp_id", "qty"]],
	[&"nomad_offer_fodder", ["camp_id", "qty"]],
]

const _EXTRA_STEPPE_GROUPS := [
	[&"steppegrass",  ["#b8a870", "#a89a60", "#c8b47c", "#9a9460"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"feathergrass", ["#e0dcc0", "#d0ccb0"],                       1.0, false, VoxelPalette.Surface.LEAF],
	[&"felt",         ["#ece2cc", "#dcd0b4", "#cbbe9e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"chernozem",    ["#2e2822", "#38302a", "#26201c"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"hay",          ["#c4a44c", "#d4b65a"],                       0.0, false, VoxelPalette.Surface.CLOTH],
]

const _SHADE_CAPS := {
	&"wood": 2, &"goak": 2, &"ochre": 1, &"brick": 2, &"reedthatch": 2,
	&"sridge": 1, &"tile": 2, &"pot": 1, &"paint": 2, &"quilt": 2,
	&"ash": 1, &"sand": 1, &"mud": 1, &"pebble": 1, &"soil": 1,
	&"moss": 2, &"fern": 1, &"leaf": 1, &"reed": 1, &"bush": 1,
	&"tuft": 1, &"stained": 2, &"fish": 1, &"bread": 1, &"cheese": 1,
	&"meat": 1, &"ale": 1, &"clay": 1, &"granite": 2, &"turf": 2,
}


static func ensure_commands_registered() -> void:
	for row: Array in CAMP_COMMANDS:
		CommandOps.register(row[0] as StringName, CommandOps.Route.SIM, row[1] as Array)


static func season_for_day(day: int) -> StringName:
	var doy := posmod(day, DAYS_PER_YEAR)
	var idx := clampi(doy / DAYS_PER_SEASON, 0, 3)
	return SEASONS[idx]


static func season_index(season: StringName) -> int:
	var idx := SEASONS.find(season)
	return idx if idx >= 0 else 0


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


## Builds a Steppe Riders palette augmented straight from `data/biomes/steppe.json` (< 255 entries).
static func steppe_profile(data_dir := "") -> Dictionary:
	var prof := M4BiomeData.profile(&"temperate_meadow", &"steppe_riders", data_dir)
	var src_pal: VoxelPalette = prof.palette
	var src_entries: Array = src_pal.get("_entries")
	var compact := VoxelPalette.new(&"empty")
	compact._kit = &"m12_steppe_nomad"
	var dst_entries: Array = compact.get("_entries")
	for gname: StringName in src_pal.groups:
		var ids: Array = src_pal.groups[gname]
		var cap: int = int(_SHADE_CAPS.get(gname, ids.size()))
		var take := mini(ids.size(), cap)
		var out_ids: Array[int] = []
		for i in take:
			if dst_entries.size() >= 255:
				break
			var sid := int(ids[i])
			dst_entries.append((src_entries[sid] as Array).duplicate())
			out_ids.append(dst_entries.size() - 1)
		if not out_ids.is_empty():
			compact.groups[gname] = out_ids

	# Load authentic steppe biome colors via DataRoot if available, else fallback constants
	var bjson_v: Variant = DataRoot.load_json("biomes/steppe.json")
	var bpal_groups: Dictionary = ((bjson_v as Dictionary).get("palette", {}) as Dictionary).get("groups", {}) if bjson_v is Dictionary else {}
	for item: Array in _EXTRA_STEPPE_GROUPS:
		var gn: StringName = item[0]
		if compact.groups.has(gn):
			continue
		var hexes: Array = item[1]
		if bpal_groups.has(String(gn)):
			var gdef: Dictionary = bpal_groups[String(gn)]
			var loaded_hex: Array = gdef.get("hex", [])
			if not loaded_hex.is_empty() and gn != &"felt":
				hexes = loaded_hex.slice(0, mini(3, loaded_hex.size()))
		compact.register_group(gn, hexes, float(item[2]), bool(item[3]), int(item[4]))

	prof.palette = compact
	prof.biome = &"steppe"
	prof.culture = &"steppe_riders"
	var mats: Dictionary = prof.materials
	mats[&"ground"] = &"steppegrass"
	mats[&"sub"] = &"chernozem"
	mats[&"felt"] = &"felt"
	mats[&"hay"] = &"hay"
	mats[&"accent"] = &"feathergrass"
	return prof


# ===================================================================== Seasonal Migration Tracker + CommandBus + Format-3

class NomadCampTracker extends RefCounted:
	## Deterministic seasonal migrating Steppe Riders settlement synchronized with Chronicle ticks,
	## CommandBus/PlayerSlots multiplayer interactions, and SaveGame Format-3 `$i64` persistence!
	var camp_id: int = 1
	var world_seed: int = 1
	var clan_name: String = "Altai Wind-Riders"
	var current_tick: int = 0
	var current_day: int = 0
	var season: StringName = MobileSettlement.SEASON_SPRING
	var waypoint_index: int = 0
	var status: StringName = &"encamped"
	var world_pos: Vector2i = Vector2i.ZERO
	var waypoints: Array[Dictionary] = []
	var kurgans: Array[Dictionary] = []
	var migration_log: Array[Dictionary] = []
	var relocations_completed: int = 0

	var slots: PlayerSlots = null
	var bus: CommandBus = null
	var player_records: Dictionary = {}   # String(slot) -> {slot, actor_id, visits, mounts_traded, fodder_gifted, standing}
	var last_cmd_results: Array[Dictionary] = []

	func _init(p_camp_id: int = 1, p_seed: int = 1, center_pos: Vector2i = Vector2i(128, 128), start_tick: int = 0) -> void:
		MobileSettlement.ensure_commands_registered()
		camp_id = p_camp_id
		world_seed = p_seed
		current_tick = maxi(0, start_tick)
		current_day = current_tick / ChronicleFormat.TICKS_PER_DAY
		slots = PlayerSlots.new()
		bus = CommandBus.new(slots)
		bus.sim_sink = Callable(self, "_on_sim_command")

		var pfx := String(RealmRng.pick_from(MobileSettlement.CLAN_PREFIXES, world_seed, camp_id, RealmRng.STREAM_CNT_SETTLEMENT_IDENTITY, 1, 0))
		var sfx := String(RealmRng.pick_from(MobileSettlement.CLAN_SUFFIXES, world_seed, camp_id, RealmRng.STREAM_CNT_SETTLEMENT_IDENTITY, 2, 0))
		clan_name = "%s %s" % [pfx, sfx]

		# Deterministic 4-season migration circuit (Spring summer pastures -> Summer high steppe -> Autumn sheltered valleys -> Winter river bends)
		var jx0 := RealmRng.draw_int_range(world_seed, camp_id, RealmRng.STREAM_DEM_MIGRATION, 10, 0, -12, 12)
		var jz0 := RealmRng.draw_int_range(world_seed, camp_id, RealmRng.STREAM_DEM_MIGRATION, 11, 0, -12, 12)
		var jx1 := RealmRng.draw_int_range(world_seed, camp_id, RealmRng.STREAM_DEM_MIGRATION, 12, 0, -12, 12)
		var jz1 := RealmRng.draw_int_range(world_seed, camp_id, RealmRng.STREAM_DEM_MIGRATION, 13, 0, -12, 12)
		var jx2 := RealmRng.draw_int_range(world_seed, camp_id, RealmRng.STREAM_DEM_MIGRATION, 14, 0, -12, 12)
		var jz2 := RealmRng.draw_int_range(world_seed, camp_id, RealmRng.STREAM_DEM_MIGRATION, 15, 0, -12, 12)
		var jx3 := RealmRng.draw_int_range(world_seed, camp_id, RealmRng.STREAM_DEM_MIGRATION, 16, 0, -12, 12)
		var jz3 := RealmRng.draw_int_range(world_seed, camp_id, RealmRng.STREAM_DEM_MIGRATION, 17, 0, -12, 12)

		waypoints = [
			{
				"season": MobileSettlement.SEASON_SPRING,
				"kind": &"summer_pastures",
				"name": "Green Steppe Summer Pastures",
				"biome": &"steppe",
				"pos": center_pos + Vector2i(jx0, -64 + jz0),
			},
			{
				"season": MobileSettlement.SEASON_SUMMER,
				"kind": &"high_steppe",
				"name": "Wind-Combed High Steppe",
				"biome": &"steppe",
				"pos": center_pos + Vector2i(72 + jx1, -20 + jz1),
			},
			{
				"season": MobileSettlement.SEASON_AUTUMN,
				"kind": &"sheltered_valleys",
				"name": "Leeward Sheltered Valleys",
				"biome": &"steppe",
				"pos": center_pos + Vector2i(36 + jx2, 58 + jz2),
			},
			{
				"season": MobileSettlement.SEASON_WINTER,
				"kind": &"river_bends",
				"name": "Frozen River Bend Quarters",
				"biome": &"steppe",
				"pos": center_pos + Vector2i(-56 + jx3, 46 + jz3),
			},
		]
		# Permanent ancestral kurgan markers left behind at the winter & spring grounds (G-77!)
		kurgans = [
			{"id": "kurgan_spring", "name": "%s Spring Kurgan" % pfx, "pos": waypoints[0]["pos"]},
			{"id": "kurgan_winter", "name": "%s Ancestral Winter Kurgan" % pfx, "pos": waypoints[3]["pos"]},
		]
		_apply_tick(current_tick, false)

	func join_player(actor_id: int, want_slot: int = -1) -> Dictionary:
		var slot := slots.join(actor_id, current_tick, want_slot)
		var skey := str(slot)
		player_records[skey] = {
			"slot": slot,
			"actor_id": actor_id,
			"visits": 0,
			"mounts_traded": 0,
			"fodder_gifted": 0,
			"standing": 0,
			"last_seen_season": String(season),
		}
		return {"ok": true, "slot": slot, "actor_id": actor_id}

	func submit_command(slot: int, actor_id: int, client_seq: int, op: StringName, args: Dictionary = {}) -> String:
		var a := args.duplicate(true)
		if not a.has("camp_id"):
			a["camp_id"] = camp_id
		var cmd := GameCommand.make(actor_id, op, a, slot, client_seq)
		return bus.submit(cmd)

	func flush_commands() -> Array[Dictionary]:
		last_cmd_results.clear()
		bus.flush()
		return last_cmd_results.duplicate(true)

	func _on_sim_command(cmd: GameCommand) -> void:
		var skey := str(cmd.slot)
		if not player_records.has(skey):
			last_cmd_results.append({"ok": false, "slot": cmd.slot, "error": "unknown_slot"})
			return
		var rec: Dictionary = player_records[skey]
		match cmd.op:
			&"nomad_visit_camp":
				rec["visits"] = int(rec["visits"]) + 1
				rec["standing"] = int(rec["standing"]) + 5
				rec["last_seen_season"] = String(season)
				last_cmd_results.append({"ok": true, "slot": cmd.slot, "op": String(cmd.op), "season": String(season), "pos": world_pos})
			&"nomad_trade_mounts":
				var qty := clampi(int(cmd.args.get("qty", 1)), 1, 8)
				rec["mounts_traded"] = int(rec["mounts_traded"]) + qty
				rec["standing"] = int(rec["standing"]) + qty * 3
				rec["last_seen_season"] = String(season)
				last_cmd_results.append({"ok": true, "slot": cmd.slot, "op": String(cmd.op), "qty": qty})
			&"nomad_offer_fodder":
				var qty := clampi(int(cmd.args.get("qty", 1)), 1, 50)
				var winter_bonus := 2 if season == MobileSettlement.SEASON_WINTER else 1
				rec["fodder_gifted"] = int(rec["fodder_gifted"]) + qty
				rec["standing"] = int(rec["standing"]) + qty * winter_bonus
				rec["last_seen_season"] = String(season)
				last_cmd_results.append({"ok": true, "slot": cmd.slot, "op": String(cmd.op), "qty": qty, "bonus": winter_bonus})
			_:
				last_cmd_results.append({"ok": false, "slot": cmd.slot, "error": "unknown_op"})

	func get_player_record(slot: int) -> Dictionary:
		var skey := str(slot)
		if not player_records.has(skey):
			return {}
		return (player_records[skey] as Dictionary).duplicate(true)

	## Synchronizes migration directly from a live C++ Chronicle instance's authoritative tick!
	func sync_with_chronicle(chronicle: Object) -> Dictionary:
		if chronicle == null or not chronicle.has_method(&"get_tick"):
			return {"ok": false, "error": "invalid_chronicle"}
		var ctick := int(chronicle.call(&"get_tick"))
		return advance_to_tick(ctick)

	func advance_to_tick(target_tick: int) -> Dictionary:
		if target_tick < current_tick:
			return {"ok": false, "error": "tick_regression", "current_tick": current_tick}
		var prev_season := season
		var prev_pos := world_pos
		_apply_tick(target_tick, true)
		return {
			"ok": true,
			"tick": current_tick,
			"day": current_day,
			"season": season,
			"status": status,
			"waypoint": current_waypoint(),
			"world_pos": world_pos,
			"moved": world_pos != prev_pos,
			"season_changed": season != prev_season,
			"relocations_completed": relocations_completed,
		}

	func _apply_tick(new_tick: int, record_log: bool) -> void:
		var prev_idx := waypoint_index
		var prev_season := season
		current_tick = new_tick
		current_day = current_tick / ChronicleFormat.TICKS_PER_DAY
		bus.arrival = current_tick

		var doy := posmod(current_day, MobileSettlement.DAYS_PER_YEAR)
		var new_idx := clampi(doy / MobileSettlement.DAYS_PER_SEASON, 0, 3)
		var day_in_season := doy % MobileSettlement.DAYS_PER_SEASON
		season = MobileSettlement.SEASONS[new_idx]
		waypoint_index = new_idx

		var target_wp: Dictionary = waypoints[new_idx]
		var prev_wp: Dictionary = waypoints[(new_idx + 3) % 4]
		var tpos: Vector2i = target_wp["pos"]
		var ppos: Vector2i = prev_wp["pos"]

		if day_in_season < MobileSettlement.MIGRATION_TRANSIT_DAYS and current_day >= MobileSettlement.DAYS_PER_SEASON:
			status = &"migrating"
			var frac := float(day_in_season + 1) / float(MobileSettlement.MIGRATION_TRANSIT_DAYS + 1)
			world_pos = Vector2i(
				int(round(lerpf(float(ppos.x), float(tpos.x), frac))),
				int(round(lerpf(float(ppos.y), float(tpos.y), frac)))
			)
		else:
			status = &"encamped"
			world_pos = tpos

		if record_log and new_idx != prev_idx:
			relocations_completed += 1
			migration_log.append({
				"tick": current_tick,
				"day": current_day,
				"from_season": String(prev_season),
				"to_season": String(season),
				"waypoint_kind": String(target_wp["kind"]),
				"waypoint_name": String(target_wp["name"]),
				"x": world_pos.x,
				"z": world_pos.y,
			})

	func current_waypoint() -> Dictionary:
		return (waypoints[waypoint_index] as Dictionary).duplicate(true)

	func to_camp_plan(facing: Vector3i = Vector3i(0, 0, 1)) -> Dictionary:
		return MobileSettlement.plan_for({
			"id": camp_id,
			"seed": world_seed,
			"clan_name": clan_name,
			"season": season,
			"status": status,
			"facing": facing,
			"waypoint_kind": current_waypoint()["kind"],
		})

	func state_hash() -> String:
		return RealmRng.hash_variant(export_state_dict())

	static func _unbox_i64(v: Variant, fallback: int = 0) -> int:
		if v is int:
			return int(v)
		if v is Dictionary and (v as Dictionary).has(RealmRng.I64_TAG):
			var parsed := RealmRng.from_hex64(String((v as Dictionary)[RealmRng.I64_TAG]), true)
			if bool(parsed.get("ok", false)):
				return int(parsed["value"])
		return fallback

	## Lossless Format-3 `$i64` JSON state export (ZERO var_to_bytes!).
	func export_state_dict() -> Dictionary:
		var wp_out: Array = []
		for w: Dictionary in waypoints:
			var p: Vector2i = w["pos"]
			wp_out.append({
				"season": String(w["season"]),
				"kind": String(w["kind"]),
				"name": String(w["name"]),
				"biome": String(w["biome"]),
				"x": p.x,
				"z": p.y,
			})
		var k_out: Array = []
		for k: Dictionary in kurgans:
			var p: Vector2i = k["pos"]
			k_out.append({"id": String(k["id"]), "name": String(k["name"]), "x": p.x, "z": p.y})
		var log_out: Array = []
		for l: Dictionary in migration_log:
			log_out.append({
				"tick": int(l["tick"]),
				"day": int(l["day"]),
				"from_season": String(l["from_season"]),
				"to_season": String(l["to_season"]),
				"waypoint_kind": String(l["waypoint_kind"]),
				"waypoint_name": String(l["waypoint_name"]),
				"x": int(l["x"]),
				"z": int(l["z"]),
			})
		var prec_out := {}
		var pkeys := player_records.keys()
		pkeys.sort()
		for pk: Variant in pkeys:
			var r: Dictionary = player_records[pk]
			prec_out[String(pk)] = {
				"slot": int(r["slot"]),
				"actor_id": int(r["actor_id"]),
				"visits": int(r["visits"]),
				"mounts_traded": int(r["mounts_traded"]),
				"fodder_gifted": int(r["fodder_gifted"]),
				"standing": int(r["standing"]),
				"last_seen_season": String(r["last_seen_season"]),
			}
		var raw := {
			"schema": "m12_mobile_settlement/1",
			"camp_id": camp_id,
			"world_seed": world_seed,
			"clan_name": clan_name,
			"current_tick": current_tick,
			"current_day": current_day,
			"season": String(season),
			"waypoint_index": waypoint_index,
			"status": String(status),
			"world_x": world_pos.x,
			"world_z": world_pos.y,
			"relocations_completed": relocations_completed,
			"waypoints": wp_out,
			"kurgans": k_out,
			"migration_log": log_out,
			"player_records": prec_out,
		}
		return RealmRng.encode_json_safe(raw) as Dictionary

	static func import_state_dict(d: Dictionary) -> NomadCampTracker:
		var cid := _unbox_i64(d.get("camp_id", 1), 1)
		var wseed := _unbox_i64(d.get("world_seed", 1), 1)
		var ctick := _unbox_i64(d.get("current_tick", 0), 0)
		var tr := NomadCampTracker.new(cid, wseed, Vector2i.ZERO, ctick)
		tr.clan_name = String(d.get("clan_name", tr.clan_name))
		tr.current_tick = ctick
		tr.current_day = int(d.get("current_day", ctick / ChronicleFormat.TICKS_PER_DAY))
		tr.season = StringName(String(d.get("season", "spring")))
		tr.waypoint_index = clampi(int(d.get("waypoint_index", 0)), 0, 3)
		tr.status = StringName(String(d.get("status", "encamped")))
		tr.world_pos = Vector2i(int(d.get("world_x", 0)), int(d.get("world_z", 0)))
		tr.relocations_completed = int(d.get("relocations_completed", 0))
		tr.bus.arrival = tr.current_tick

		var w_in: Array = d.get("waypoints", [])
		if w_in.size() == 4:
			tr.waypoints.clear()
			for w_v: Variant in w_in:
				var w: Dictionary = w_v
				tr.waypoints.append({
					"season": StringName(String(w["season"])),
					"kind": StringName(String(w["kind"])),
					"name": String(w["name"]),
					"biome": StringName(String(w["biome"])),
					"pos": Vector2i(int(w["x"]), int(w["z"])),
				})
		tr.kurgans.clear()
		for k_v: Variant in d.get("kurgans", []):
			var k: Dictionary = k_v
			tr.kurgans.append({"id": String(k["id"]), "name": String(k["name"]), "pos": Vector2i(int(k["x"]), int(k["z"]))})

		tr.migration_log.clear()
		for l_v: Variant in d.get("migration_log", []):
			var l: Dictionary = l_v
			tr.migration_log.append({
				"tick": _unbox_i64(l.get("tick", 0), 0),
				"day": int(l.get("day", 0)),
				"from_season": String(l.get("from_season", "")),
				"to_season": String(l.get("to_season", "")),
				"waypoint_kind": String(l.get("waypoint_kind", "")),
				"waypoint_name": String(l.get("waypoint_name", "")),
				"x": int(l.get("x", 0)),
				"z": int(l.get("z", 0)),
			})

		tr.player_records.clear()
		var pmap: Dictionary = d.get("player_records", {})
		var pkeys := pmap.keys()
		pkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(String(a)) < int(String(b)))
		for pk: Variant in pkeys:
			var r: Dictionary = pmap[pk]
			var s_idx := int(r.get("slot", int(String(pk))))
			var aid := _unbox_i64(r.get("actor_id", 1000 + s_idx), 1000 + s_idx)
			tr.slots.join(aid, 0, s_idx)
			tr.player_records[str(s_idx)] = {
				"slot": s_idx,
				"actor_id": aid,
				"visits": int(r.get("visits", 0)),
				"mounts_traded": int(r.get("mounts_traded", 0)),
				"fodder_gifted": int(r.get("fodder_gifted", 0)),
				"standing": int(r.get("standing", 0)),
				"last_seen_season": String(r.get("last_seen_season", "spring")),
			}
		return tr

	## Serializes this NomadCampTracker into a canonical SaveGame Format-3 RLMSAVE envelope (ZERO var_to_bytes!).
	func save_to_envelope() -> Dictionary:
		var slot_ids: Array[int] = []
		for pk: Variant in player_records.keys():
			slot_ids.append(int(String(pk)))
		slot_ids.sort()
		if slot_ids.is_empty():
			slot_ids.append(0)

		var sh_u64 := RealmRng.hash_string(state_hash())
		var header := {
			"world_seed": world_seed,
			"tick": current_tick,
			"theme_id": ThemeData.active_id(),
			"registry_hash": RealmRng.hash_string("m12_mobile_settlement/1"),
			"game_build": "realm-m12-nomad/1",
			"schema_version": 1,
			"knob_table": "default",
			"journal_cursor": bus.journal.size(),
			"player_slot_count": maxi(1, slot_ids.size()),
			"state_hash": sh_u64,
			"save_kind": SaveGame.SAVE_KIND_MANUAL,
			"label": "nomad_%s" % clan_name.to_lower().replace(" ", "_"),
		}

		var state_d := export_state_dict()
		var plyr_sections: Array = []
		var trvl_sections: Array = []
		for s: int in slot_ids:
			var rec: Dictionary = (state_d["player_records"] as Dictionary).get(str(s), {
				"slot": s, "actor_id": 0,
				"visits": 0, "mounts_traded": 0, "fodder_gifted": 0, "standing": 0, "last_seen_season": String(season),
			})
			plyr_sections.append(SaveGame.slot_section(s, rec, 1))
			trvl_sections.append(SaveGame.slot_section(s, {"slot": s, "visits": int(rec["visits"]), "standing": int(rec["standing"])}, 1))
		trvl_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, state_d, 1))

		var chunks := [
			SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0]), 2, SaveGame.F_CONTRACT),
			SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_ids), 1, SaveGame.F_CONTRACT),
			SaveGame.make_sectioned_chunk("PLYR", plyr_sections),
			SaveGame.make_sectioned_chunk("TRVL", trvl_sections),
		]
		return SaveGame.build_envelope(header, chunks)

	## Restores a NomadCampTracker cleanly from a SaveGame Format-3 RLMSAVE envelope.
	static func load_from_envelope(bytes: PackedByteArray) -> Dictionary:
		var env_res := SaveGame.read_envelope(bytes)
		if not bool(env_res.get("ok", false)):
			return env_res
		var env: Dictionary = env_res["envelope"]
		var by_tag: Dictionary = env["chunks_by_tag"]
		if not by_tag.has("TRVL"):
			return {"ok": false, "error": "missing_TRVL_chunk"}
		var trvl_dec: Dictionary = (by_tag["TRVL"] as Dictionary).get("decoded_sections", {})
		var shared_key := str(SaveGame.SHARED_SECTION)
		if not trvl_dec.has(shared_key):
			return {"ok": false, "error": "missing_TRVL_shared_section"}
		var tracker := import_state_dict(trvl_dec[shared_key])
		return {
			"ok": true,
			"tracker": tracker,
			"header": env["header"],
			"state_hash": tracker.state_hash(),
		}


# ===================================================================== Voxel Camp Planner & Builder

static func plan_for(spec: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var p_seed := int(spec.get("seed", ctx.get("seed", 1205)))
	var ent_id := int(spec.get("id", 1))
	var raw_season := StringName(String(spec.get("season", ctx.get("season", &"spring"))).strip_edges().to_lower())
	var season := raw_season if raw_season in SEASONS else SEASON_SPRING
	var facing := _quantize_facing(spec.get("facing", ctx.get("facing", Vector3i(0, 0, 1))))
	var clan_name := String(spec.get("clan_name", "Altai Wind-Riders"))
	var data_dir := str(ctx.get("data_dir", ""))

	var canon_lot := DEFAULT_LOT_SIZE
	var rotated_default := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var lot_sz := rotated_default
	var custom_lot: Variant = spec.get("lot_size", ctx.get("lot_size", null))
	if custom_lot is Vector3i:
		var cl: Vector3i = custom_lot
		if cl.x > 0 and cl.y > 0 and cl.z > 0:
			lot_sz = cl

	return {
		"version": 1,
		"id": ent_id,
		"type": &"steppe_yurt_camp",
		"biome": &"steppe",
		"culture": &"steppe_riders",
		"clan_name": clan_name,
		"season": season,
		"status": StringName(String(spec.get("status", "encamped"))),
		"waypoint_kind": StringName(String(spec.get("waypoint_kind", "summer_pastures"))),
		"seed": p_seed,
		"facing": facing,
		"lot_size": lot_sz,
		"canon_lot_size": canon_lot,
		"ground_pad_depth": GROUND_PAD_DEPTH,
		"data_dir": data_dir,
	}


static func build(plan: Dictionary, world: VoxelVolume, origin: Vector3i) -> Dictionary:
	if world == null:
		return {"ok": false, "error": "null_volume"}
	var norm_plan := plan
	if not plan.has("version") or not plan.has("canon_lot_size"):
		norm_plan = plan_for(plan, {})

	var data_dir := str(norm_plan.get("data_dir", ""))
	var prof := steppe_profile(data_dir)

	var bound := M4BiomeData.bind_palette_to_volume(world, prof)
	var pal: VoxelPalette = bound.palette
	prof.palette = pal
	prof.materials = bound.materials

	var facing := _quantize_facing(norm_plan.get("facing", Vector3i(0, 0, 1)))
	var canon_lot: Vector3i = norm_plan["canon_lot_size"]
	var default_rot_lot := Vector3i(canon_lot.z, canon_lot.y, canon_lot.x) if facing.x != 0 else canon_lot
	var dest_lot: Vector3i = norm_plan.get("lot_size", default_rot_lot)

	var vsz := world.get_size()
	var cx0 := clampi(origin.x, 0, vsz.x - 1)
	var cy0 := clampi(origin.y, 0, vsz.y - 1)
	var cz0 := clampi(origin.z, 0, vsz.z - 1)
	var cx1 := clampi(origin.x + dest_lot.x - 1, 0, vsz.x - 1)
	var cy1 := clampi(origin.y + dest_lot.y - 1, 0, vsz.y - 1)
	var cz1 := clampi(origin.z + dest_lot.z - 1, 0, vsz.z - 1)
	if cx0 <= cx1 and cy0 <= cy1 and cz0 <= cz1:
		world.fill_box(Vector3i(cx0, cy0, cz0), Vector3i(cx1, cy1, cz1), 0)

	var need_stage := (facing != Vector3i(0, 0, 1)) \
		or dest_lot.x < canon_lot.x or dest_lot.y < canon_lot.y or dest_lot.z < canon_lot.z

	if not need_stage:
		var st := _CampCtx.new(world, pal, prof, norm_plan, origin, canon_lot)
		_build_canonical(st)
		return st.finalize()

	var pad := 8
	var s_origin := Vector3i(pad, GROUND_PAD_DEPTH, pad)
	var stage_vol := VoxelVolume.new()
	stage_vol.create(Vector3i(canon_lot.x + pad * 2, canon_lot.y + GROUND_PAD_DEPTH + 4, canon_lot.z + pad * 2))
	pal.apply_to(stage_vol)
	var st := _CampCtx.new(stage_vol, pal, prof, norm_plan, s_origin, canon_lot)
	_build_canonical(st)
	var raw_res := st.finalize()
	return _blit_and_transform(stage_vol, s_origin, canon_lot, world, origin, dest_lot, facing, raw_res)


# ===================================================================== Canonical (+Z) Steppe Camp Builder

static func _build_canonical(st: _CampCtx) -> void:
	var p_seed: int = int(st.plan["seed"])
	var season: StringName = st.plan["season"]

	var ground_g := st.grp(&"ground", [&"steppegrass", &"grass"])
	var sub_g := st.grp(&"sub", [&"chernozem", &"dirt"])
	var path_g := st.grp(&"path", [&"path", &"dirt"])
	var felt_g := st.grp(&"felt", [&"felt", &"canvas", &"linen"])
	var band_red := st.grp(&"rpaint", [&"rpaint", &"rug"])
	var band_blue := st.grp(&"paint", [&"paint", &"dpaint"])
	var wood_g := st.grp(&"timber", [&"wood", &"oak"])
	var plank_g := st.grp(&"plank", [&"plank", &"wood"])
	var canvas_g := st.grp(&"canvas", [&"canvas", &"linen"])
	var rope_g := st.grp(&"rope", [&"rope", &"straw"])
	var iron_g := st.grp(&"iron", [&"iron", &"lead"])
	var hay_g := st.grp(&"hay", [&"hay", &"straw"])
	var gold_g := st.grp(&"gold", [&"gold", &"brass"])
	var ember_g := st.grp(&"ember", [&"ember", &"lamp"])
	var rug_g := st.grp(&"rug", [&"rug", &"rpaint"])
	var accent_g := st.grp(&"accent", [&"feathergrass", &"flower"])

	# 1. Golden Steppe Grass Pad over Dark Chernozem Soil
	st.build_foundation_pad(ground_g, sub_g)
	# Trampled circular camp court & south approach trail
	for lz in range(24, 110):
		for lx in range(20, 124):
			var d := sqrt(float((lx - 72) * (lx - 72) + (lz - 64) * (lz - 64)))
			if d <= 44.0:
				st.put_g(lx, -1, lz, path_g)
	st.paint_surface(56, 98, 88, 134, path_g)

	# 2. Central Khan's Great Yurt (cx=72, cz=48, rad=21, wall_h=30, dome_h=18; wide 28-vox tall South portal!)
	_build_yurt(st, 72, 48, 21, 30, 18, true, felt_g, band_red, band_blue, wood_g, rug_g, ember_g, gold_g)
	st.anchors[&"khan_yurt"] = st.wp(72, 0, 48)

	# 3. Two Flanking Herder Yurts (West cx=28, cz=42, rad=13; East cx=116, cz=42, rad=13)
	_build_yurt(st, 28, 42, 13, 16, 11, false, felt_g, band_blue, band_red, wood_g, rug_g, ember_g, gold_g)
	_build_yurt(st, 116, 42, 13, 16, 11, false, felt_g, band_red, band_blue, wood_g, rug_g, ember_g, gold_g)
	st.anchors[&"herder_yurt_w"] = st.wp(28, 0, 42)
	st.anchors[&"herder_yurt_e"] = st.wp(116, 0, 42)

	# 4. Covered-Wagon Defensive Ring (4 Spoked-Wheel Steppe Wagons with Arched Canvas Tilts!)
	# South-West & South-East wagons oriented East-West flanking the wide South entrance (x: 54..90 open!)
	_build_covered_wagon(st, 22, 102, true, wood_g, plank_g, iron_g, canvas_g, band_red)
	_build_covered_wagon(st, 96, 102, true, wood_g, plank_g, iron_g, canvas_g, band_blue)
	# Mid-West & Mid-East wagons oriented North-South completing the protective wagon ring!
	_build_covered_wagon(st, 10, 68, false, wood_g, plank_g, iron_g, canvas_g, band_red)
	_build_covered_wagon(st, 118, 68, false, wood_g, plank_g, iron_g, canvas_g, band_blue)
	st.anchors[&"wagon_ring_sw"] = st.wp(34, 0, 108)
	st.anchors[&"wagon_ring_se"] = st.wp(108, 0, 108)

	# 5. Horse Tether Rail, Fodder Heap & Water Barrel (South-West inner court x: 34..54, z: 80..88)
	# Grounded timber posts (x=34, x=44, x=54) + heavy hitching rail at y=10..11 + coiled rope!
	for tx: int in [34, 44, 54]:
		st.fill_box_g(tx, 0, 82, tx + 1, 12, 83, wood_g)
	st.fill_box_g(34, 10, 82, 55, 11, 83, plank_g)
	st.fill_box_g(39, 9, 82, 41, 11, 83, rope_g)
	st.fill_box_g(49, 9, 82, 51, 11, 83, rope_g)
	# Hay fodder stack & water barrel beside tether rail
	st.fill_box_g(35, 0, 86, 44, 5, 92, hay_g)
	st.fill_box_g(37, 6, 87, 42, 8, 91, hay_g)
	st.fill_box_g(47, 0, 86, 52, 7, 91, wood_g)
	st.fill_box_g(48, 6, 87, 51, 7, 90, &"dwater")
	st.anchors[&"tether_rail"] = st.wp(44, 0, 82)

	# 6. Twin Steppe Khan's Banner Standards flanking Khan's Yurt entrance (x=54 & x=90, z=72)
	for sx: int in [54, 90]:
		st.fill_box_g(sx, 0, 72, sx + 1, 46, 73, wood_g)
		st.fill_box_g(sx, 47, 72, sx + 1, 50, 73, gold_g)  # golden sun finial
		# Flowing crimson/blue pennant attached cleanly to upper mast
		var b_col := band_red if sx == 54 else band_blue
		st.fill_box_g(sx + 2, 33, 72, sx + 10, 44, 73, b_col)
		st.fill_box_g(sx + 11, 35, 72, sx + 14, 42, 73, gold_g)
	# Campfire stone hearth ring in East inner court (x=92..104, z=78..90, clear of center walk corridor!)
	st.fill_box_g(93, 0, 79, 103, 2, 89, &"stone")
	st.fill_box_g(95, 1, 81, 101, 3, 87, ember_g)
	st.add_light(98, 7, 84, Color("#ff8c36"), 1.7, 7.0)

	# 7. Seasonal Steppe Dressing & Permanent Stone Kurgan Marker (NW corner x: 8..22, z: 8..22)
	# Ancestral stone kurgan mound (remains even when camp moves — G-77!)
	for ly in range(0, 12):
		var r := 7 - ly / 2
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r:
					st.put_g(14 + dx, ly, 14 + dz, &"stone" if ly % 3 == 0 else &"dstone")
	st.fill_box_g(13, 12, 13, 15, 16, 15, &"ashlar")  # standing kurgan stele
	st.anchors[&"ancestral_kurgan"] = st.wp(14, 12, 14)

	# Wind-combed feathergrass tufts along outer steppe corners
	for fi in 18:
		var fx := RealmRng.draw_int_range(p_seed, fi, RealmRng.STREAM_CNT_FLORA, 400, 0, 6, 42)
		var fz := RealmRng.draw_int_range(p_seed, fi, RealmRng.STREAM_CNT_FLORA, 401, 0, 116, 130)
		st.put_g(fx, 0, fz, accent_g)
		st.put_g(fx, 1, fz, accent_g)
		st.put_g(138 - fx, 0, fz, accent_g)
		st.put_g(138 - fx, 1, fz, accent_g)
	if season == SEASON_WINTER:
		# Extra stacked winter fodder & protective timber windbreak north of Khan's Yurt
		st.fill_box_g(54, 0, 14, 90, 12, 16, wood_g)
		st.fill_box_g(94, 0, 14, 108, 7, 22, hay_g)

	st.ops_placed.append_array([&"khan_great_yurt", &"herder_yurts", &"covered_wagon_ring", &"tether_rail", &"steppe_banners", &"ancestral_kurgan"])
	st.door_world_pos = st.wp(72, 0, 114)
	st.door_facing = Vector3i(0, 0, 1)
	# RigActor walks smoothly from South outside the wagon ring straight through the camp court into the Khan's Great Yurt!
	st.walk_start_world = st.wp(72, 0, 126)
	st.walk_target_world = st.wp(72, 0, 52)
	st.floors.append({
		"id": &"ground",
		"name": "Steppe Nomad Camp Court & Great Yurt",
		"y": st.origin.y,
		"rect": Rect2i(st.origin.x + 54, st.origin.z + 44, 36, 86),
		"rooms": [&"camp_court", &"khan_yurt"],
	})


## Builds a 100% 6-connected cylindrical Steppe felt yurt with ornamental bands, conical domed roof,
## wooden smoke-hole crown (toono), carved timber doorway, rug floor, and warm interior brazier!
static func _build_yurt(
	st: _CampCtx, cx: int, cz: int, rad: int, wall_h: int, dome_h: int, is_khan: bool,
	felt_g: StringName, band_a: StringName, band_b: StringName,
	wood_g: StringName, rug_g: StringName, ember_g: StringName, gold_g: StringName
) -> void:
	var door_half := 9 if is_khan else 5
	var door_h := 28 if is_khan else 14

	# Warm woven felt/wool camp rug laid directly on ground pad inside yurt (y = -1)
	for dz in range(-rad + 2, rad - 1):
		for dx in range(-rad + 2, rad - 1):
			if dx * dx + dz * dz <= (rad - 2) * (rad - 2):
				var ring := (dx * dx + dz * dz) > (rad - 6) * (rad - 6)
				st.put_g(cx + dx, -1, cz + dz, band_b if ring else rug_g)

	# Cylindrical collapsible lattice & cream felt walls (y = 0 .. wall_h)
	for ly in range(0, wall_h + 1):
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var dist := sqrt(float(dx * dx + dz * dz))
				if dist <= float(rad) and dist >= float(rad) - 2.6:
					# South-facing walkable portal opening!
					if dz > 0 and absi(dx) <= door_half and ly < door_h:
						continue
					var g := felt_g
					if ly == 4 or ly == 5 or ly == wall_h - 2 or ly == wall_h - 1:
						g = band_a
					elif ly == wall_h - 4 and ((dx + dz) % 4 == 0 or (dx - dz) % 4 == 0):
						g = band_b
					elif ly == 0:
						g = wood_g  # wooden lattice sill base
					st.put_g(cx + dx, ly, cz + dz, g)

	# Carved Painted Wooden Door Portal flanking the South entrance
	var portal_z := cz + rad - 2
	st.fill_box_g(cx - door_half - 2, 0, portal_z - 1, cx - door_half - 1, door_h + 2, portal_z + 2, wood_g)
	st.fill_box_g(cx + door_half + 1, 0, portal_z - 1, cx + door_half + 2, door_h + 2, portal_z + 2, wood_g)
	st.fill_box_g(cx - door_half - 2, door_h, portal_z - 1, cx + door_half + 2, door_h + 2, portal_z + 2, band_a)
	if is_khan:
		st.fill_box_g(cx - 2, door_h + 1, portal_z + 2, cx + 2, door_h + 2, portal_z + 2, gold_g)

	# Conical Domed Felt Roof (y = wall_h + 1 .. wall_h + dome_h) with Wooden Toono Crown Ring!
	for dy in range(0, dome_h + 1):
		var frac := float(dy) / float(dome_h)
		var r_out := float(rad) + 1.0 - frac * (float(rad) - 4.0)
		var r_in := maxf(2.5, r_out - 3.4)
		var ri := int(ceil(r_out))
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var dist := sqrt(float(dx * dx + dz * dz))
				if dist <= r_out and dist >= r_in:
					var g := felt_g
					if dy == 0 or dy == 1:
						g = band_b
					elif dy >= dome_h - 2:
						g = wood_g  # carved wooden toono smoke-hole ring!
					elif is_khan and dy == dome_h / 2 and ((dx + dz) % 5 == 0):
						g = band_a
					st.put_g(cx + dx, wall_h + dy, cz + dz, g)
	# Cross-spokes inside wooden toono ring + Khan's golden orb finial
	var top_y := wall_h + dome_h
	st.fill_box_g(cx - 4, top_y, cz, cx + 4, top_y, cz, wood_g)
	st.fill_box_g(cx, top_y, cz - 4, cx, top_y, cz + 4, wood_g)
	if is_khan:
		st.fill_box_g(cx - 1, top_y + 1, cz - 1, cx + 1, top_y + 3, cz + 1, gold_g)

	# Warm recessed camp hearth inside rear of yurt (offset north of center so doorway & center stay walkable!)
	var hz := cz - (10 if is_khan else 3)
	st.fill_box_g(cx - 3, 0, hz - 3, cx + 3, 2, hz + 3, &"stone")
	st.fill_box_g(cx - 1, 1, hz - 1, cx + 1, 3, hz + 1, ember_g)
	st.add_light(cx, 10, hz, Color("#ff9a40"), 1.5 if is_khan else 1.1, 6.0)


## Builds a 100% 6-connected spoked-wheel Steppe covered wagon with arched canvas tilt & hitch shafts!
static func _build_covered_wagon(
	st: _CampCtx, x0: int, z0: int, east_west: bool,
	wood_g: StringName, plank_g: StringName, iron_g: StringName, canvas_g: StringName, trim_g: StringName
) -> void:
	# Dimensions: length = 26, width = 14 (rotated cleanly by east_west flag)
	var lx_len := 26 if east_west else 14
	var lz_len := 14 if east_west else 26
	var x1 := x0 + lx_len - 1
	var z1 := z0 + lz_len - 1

	# 4 Grounded Spoked Timber & Iron-Rimmed Wheels (radius 3, y = 0..6)
	var wheel_spots: Array[Vector2i]
	if east_west:
		wheel_spots = [Vector2i(x0 + 5, z0), Vector2i(x1 - 5, z0), Vector2i(x0 + 5, z1), Vector2i(x1 - 5, z1)]
	else:
		wheel_spots = [Vector2i(x0, z0 + 5), Vector2i(x0, z1 - 5), Vector2i(x1, z0 + 5), Vector2i(x1, z1 - 5)]
	for ws: Vector2i in wheel_spots:
		if east_west:
			st.fill_box_g(ws.x - 3, 1, ws.y, ws.x + 3, 5, ws.y, iron_g)
			st.fill_box_g(ws.x - 2, 0, ws.y, ws.x + 2, 6, ws.y, iron_g)
			st.fill_box_g(ws.x - 2, 2, ws.y, ws.x + 2, 4, ws.y, wood_g)
			st.put_g(ws.x, 3, ws.y, iron_g)  # axle hub
		else:
			st.fill_box_g(ws.x, 1, ws.y - 3, ws.x, 5, ws.y + 3, iron_g)
			st.fill_box_g(ws.x, 0, ws.y - 2, ws.x, 6, ws.y + 2, iron_g)
			st.fill_box_g(ws.x, 2, ws.y - 2, ws.x, 4, ws.y + 2, wood_g)
			st.put_g(ws.x, 3, ws.y, iron_g)

	# Heavy Axle Beams tying opposite wheels solidly together at y = 3..4
	if east_west:
		st.fill_box_g(x0 + 5, 3, z0, x0 + 5, 4, z1, wood_g)
		st.fill_box_g(x1 - 5, 3, z0, x1 - 5, 4, z1, wood_g)
	else:
		st.fill_box_g(x0, 3, z0 + 5, x1, 4, z0 + 5, wood_g)
		st.fill_box_g(x0, 3, z1 - 5, x1, 4, z1 - 5, wood_g)

	# Timber Plank Wagon Bed & Side Boards (y = 5..10) resting squarely on axles!
	st.fill_box_g(x0 + 1, 5, z0 + 1, x1 - 1, 6, z1 - 1, wood_g)
	st.fill_box_g(x0 + 1, 7, z0 + 1, x1 - 1, 10, z1 - 1, plank_g)
	st.clear_box(x0 + 3, 8, z0 + 3, x1 - 3, 10, z1 - 3)
	# Painted trim stripe along wagon body
	st.fill_box_g(x0 + 1, 9, z0 + 1, x1 - 1, 9, z0 + 1, trim_g)
	st.fill_box_g(x0 + 1, 9, z1 - 1, x1 - 1, 9, z1 - 1, trim_g)

	# Arched Canvas Tilt Canopy over Wagon (y = 11..20, 2-vox thick 6-connected arch!)
	var half_w := (lz_len - 2) / 2 if east_west else (lx_len - 2) / 2  # 6
	for dy in range(0, 9):
		var inset := maxi(0, (dy * dy) / 14)
		var span := maxi(1, half_w - inset)
		if east_west:
			var zm := (z0 + z1) / 2
			for lx in range(x0 + 2, x1 - 1):
				var is_hoop := (lx - x0) % 6 == 0
				var cg := wood_g if is_hoop else canvas_g
				if dy >= 7:
					st.fill_box_g(lx, 11 + dy, zm - span, lx, 11 + dy, zm + span, cg)
				else:
					st.fill_box_g(lx, 11 + dy, zm - span, lx, 11 + dy, zm - span + 1, cg)
					st.fill_box_g(lx, 11 + dy, zm + span - 1, lx, 11 + dy, zm + span, cg)
		else:
			var xm := (x0 + x1) / 2
			for lz in range(z0 + 2, z1 - 1):
				var is_hoop := (lz - z0) % 6 == 0
				var cg := wood_g if is_hoop else canvas_g
				if dy >= 7:
					st.fill_box_g(xm - span, 11 + dy, lz, xm + span, 11 + dy, lz, cg)
				else:
					st.fill_box_g(xm - span, 11 + dy, lz, xm - span + 1, 11 + dy, lz, cg)
					st.fill_box_g(xm + span - 1, 11 + dy, lz, xm + span, 11 + dy, lz, cg)


# ===================================================================== Internal Context & 4-Way Transform

class _CampCtx extends RefCounted:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var prof: Dictionary
	var mats: Dictionary
	var plan: Dictionary
	var origin: Vector3i
	var lot: Vector3i
	var vsz: Vector3i

	var door_world_pos: Vector3i = Vector3i.ZERO
	var door_facing: Vector3i = Vector3i(0, 0, 1)
	var walk_start_world: Vector3i = Vector3i.ZERO
	var walk_target_world: Vector3i = Vector3i.ZERO
	var floors: Array[Dictionary] = []
	var anchors: Dictionary = {}
	var lights: Array[Dictionary] = []
	var ops_placed: Array[StringName] = []

	func _init(v: VoxelVolume, p: VoxelPalette, pr: Dictionary, pl: Dictionary, o: Vector3i, lsz: Vector3i) -> void:
		vol = v
		pal = p
		prof = pr
		mats = pr.materials
		plan = pl
		origin = o
		lot = lsz
		vsz = v.get_size()

	func wp(lx: int, ly: int, lz: int) -> Vector3i:
		return origin + Vector3i(lx, ly, lz)

	func in_lot(p: Vector3i) -> bool:
		return (
			p.x >= origin.x and p.x < origin.x + lot.x
			and p.y >= origin.y - GROUND_PAD_DEPTH and p.y < origin.y + lot.y
			and p.z >= origin.z and p.z < origin.z + lot.z
			and p.x >= 0 and p.y >= 0 and p.z >= 0
			and p.x < vsz.x and p.y < vsz.y and p.z < vsz.z
		)

	func grp(role: StringName, fallbacks: Array) -> StringName:
		if mats.has(role):
			var g: StringName = mats[role]
			if pal.groups.has(g):
				return g
		if pal.groups.has(role):
			return role
		for fb: StringName in fallbacks:
			if pal.groups.has(fb):
				return fb
		return &"stone"

	func pick_g(group: StringName, p: Vector3i) -> int:
		var gn := group if pal.groups.has(group) else &"stone"
		return pal.pick(gn, p.x, p.y, p.z)

	func put(lx: int, ly: int, lz: int, id: int) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			vol.set_voxel(p.x, p.y, p.z, id)

	func put_g(lx: int, ly: int, lz: int, group: StringName) -> void:
		var p := wp(lx, ly, lz)
		if in_lot(p):
			vol.set_voxel(p.x, p.y, p.z, pick_g(group, p))

	func fill_box_g(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, group: StringName) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put_g(x, y, z, group)

	func clear_box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					put(x, y, z, 0)

	func build_foundation_pad(surface_g: StringName, sub_g: StringName) -> void:
		for y in range(-GROUND_PAD_DEPTH, 0):
			var g := surface_g if y == -1 else sub_g
			for z in range(0, lot.z):
				for x in range(0, lot.x):
					put_g(x, y, z, g)

	func paint_surface(x0: int, z0: int, x1: int, z1: int, group: StringName) -> void:
		for z in range(mini(z0, z1), maxi(z0, z1) + 1):
			for x in range(mini(x0, x1), maxi(x0, x1) + 1):
				put_g(x, -1, z, group)

	func add_light(lx: int, ly: int, lz: int, color: Color, energy: float, rng_m: float) -> void:
		lights.append({
			"pos": Vector3(wp(lx, ly, lz)) + Vector3(0.5, 0.5, 0.5),
			"color": color,
			"energy": energy,
			"range": rng_m,
		})

	func finalize() -> Dictionary:
		var res := {
			"ok": true,
			"type": plan["type"],
			"biome": plan["biome"],
			"culture": plan["culture"],
			"clan_name": plan["clan_name"],
			"season": plan["season"],
			"status": plan["status"],
			"volume": vol,
			"palette": pal,
			"lot_origin": origin,
			"lot_size": lot,
			"ground_y": origin.y - 1,
			"ground_pad_depth": GROUND_PAD_DEPTH,
			"footprint": Rect2i(origin.x, origin.z, lot.x, lot.z),
			"bounds": AABB(Vector3(origin.x, origin.y - GROUND_PAD_DEPTH, origin.z), Vector3(lot.x, lot.y + GROUND_PAD_DEPTH, lot.z)),
			"door_world_pos": door_world_pos,
			"door_facing": door_facing,
			"walk_start_world": walk_start_world,
			"walk_target_world": walk_target_world,
			"floors": floors,
			"anchors": anchors,
			"lights": lights,
			"ops_placed": ops_placed,
		}
		res["hash"] = MobileSettlement._compute_world_hash(vol, origin, lot, res)
		return res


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


static func _rot_world_pt(wp_in: Vector3i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Vector3i:
	return d_origin + _rot_local_pt(wp_in - s_origin, canon_lot, facing)


static func _rot_rect(r: Rect2i, s_origin: Vector3i, canon_lot: Vector3i, d_origin: Vector3i, facing: Vector3i) -> Rect2i:
	var p0 := _rot_world_pt(Vector3i(r.position.x, s_origin.y, r.position.y), s_origin, canon_lot, d_origin, facing)
	var p1 := _rot_world_pt(Vector3i(r.position.x + r.size.x - 1, s_origin.y, r.position.y + r.size.y - 1), s_origin, canon_lot, d_origin, facing)
	var x0 := mini(p0.x, p1.x)
	var z0 := mini(p0.z, p1.z)
	return Rect2i(x0, z0, maxi(p0.x, p1.x) - x0 + 1, maxi(p0.z, p1.z) - z0 + 1)


static func _blit_and_transform(
	src: VoxelVolume, s_origin: Vector3i, canon_lot: Vector3i,
	dst: VoxelVolume, d_origin: Vector3i, dest_lot: Vector3i, facing: Vector3i, res: Dictionary
) -> Dictionary:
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
	out["volume"] = dst
	out["lot_origin"] = d_origin
	out["lot_size"] = dest_lot
	out["ground_y"] = d_origin.y - 1
	out["footprint"] = Rect2i(d_origin.x, d_origin.z, dest_lot.x, dest_lot.z)
	out["bounds"] = AABB(Vector3(d_origin.x, d_origin.y - GROUND_PAD_DEPTH, d_origin.z), Vector3(dest_lot.x, dest_lot.y + GROUND_PAD_DEPTH, dest_lot.z))
	out["door_world_pos"] = _rot_world_pt(res["door_world_pos"], s_origin, canon_lot, d_origin, facing)
	out["door_facing"] = _rot_dir(res["door_facing"], facing)
	out["walk_start_world"] = _rot_world_pt(res["walk_start_world"], s_origin, canon_lot, d_origin, facing)
	out["walk_target_world"] = _rot_world_pt(res["walk_target_world"], s_origin, canon_lot, d_origin, facing)

	var new_floors: Array[Dictionary] = []
	for fl: Dictionary in res["floors"]:
		var nf := fl.duplicate(true)
		nf["y"] = d_origin.y + (int(fl["y"]) - s_origin.y)
		nf["rect"] = _rot_rect(fl["rect"], s_origin, canon_lot, d_origin, facing)
		new_floors.append(nf)
	out["floors"] = new_floors

	var new_anchors := {}
	for ak in res["anchors"]:
		var av: Variant = res["anchors"][ak]
		if av is Vector3i:
			new_anchors[ak] = _rot_world_pt(av, s_origin, canon_lot, d_origin, facing)
		else:
			new_anchors[ak] = av
	out["anchors"] = new_anchors

	var new_lights: Array[Dictionary] = []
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
		"type": String(res["type"]),
		"biome": String(res["biome"]),
		"culture": String(res["culture"]),
		"clan_name": String(res["clan_name"]),
		"season": String(res["season"]),
		"facing": [res["door_facing"].x, res["door_facing"].y, res["door_facing"].z],
	}
	ctx.update(RealmRng.canonical_json(meta).to_utf8_buffer())
	return ctx.finish().hex_encode()
