class_name TravelSim
extends RefCounted
## M8 Track 1 — Mounts, Ferries & Fast Travel With Deterministic Encounters & "News on Arrival".
##
## Strictly `player_slot`-keyed (`docs/MULTIPLAYER_READY.md`):
##   - ZERO player singletons; every slot owns its own location, purse, mounts, saddlebags,
##     ferry passages, encounter log, and News-on-Arrival inbox.
##   - Fast travel routes across the 40-settlement road & ferry network, advances real `Chronicle`
##     ticks, rolls deterministic road/ferry encounters (where mount speed & warband escort alter
##     outcomes), and compiles a live Chronicle "News on Arrival" digest!

const _Rng = preload("res://core/m8_rng.gd")

const BASE_FOOT_SPEED_MPS := 4.5
const BASE_CARRY_KG := 40.0

const GAIT_MULTIPLIERS := {
	"walk": 1.00,
	"trot": 1.15,
	"gallop": 1.42,
}

const GAIT_STAMINA_PER_KM := {
	"walk": -10.0,   # negative = recovers stamina
	"trot": 4.0,
	"gallop": 22.0,
}

const MOUNT_BREEDS := {
	"road_courser": {
		"breed": "road_courser",
		"label": "Road Courser",
		"speed_mult": 2.20,
		"saddlebag_cap_kg": 35.0,
		"max_stamina": 100.0,
		"boldness": 58,
		"price_coin": 120,
	},
	"warhorse": {
		"breed": "warhorse",
		"label": "Destrier Warhorse",
		"speed_mult": 2.05,
		"saddlebag_cap_kg": 45.0,
		"max_stamina": 115.0,
		"boldness": 88,
		"price_coin": 210,
	},
	"pack_mule": {
		"breed": "pack_mule",
		"label": "Stout Pack Mule",
		"speed_mult": 1.45,
		"saddlebag_cap_kg": 70.0,
		"max_stamina": 130.0,
		"boldness": 65,
		"price_coin": 75,
	},
	"alpine_pony": {
		"breed": "alpine_pony",
		"label": "Alpine Shag-Pony",
		"speed_mult": 1.85,
		"saddlebag_cap_kg": 40.0,
		"max_stamina": 110.0,
		"boldness": 72,
		"price_coin": 95,
	},
}

const VALID_WEATHERS := ["clear", "cloudy", "drizzle", "rain", "downpour", "storm"]

var world: WorldSilhouettes
var world_seed: int = 1
var sim_tick: int = 1440 * 3 + 480 # Day 3, 08:00 AM default
var slots: Dictionary = {}         # int player_slot -> Dictionary
var ferries: Dictionary = {}       # int ferry_id -> Dictionary
var unowned_mounts: Dictionary = {} # int mount_id -> Dictionary (stable / wild horses not owned by any slot)
var next_mount_id: int = 20001
var next_trip_id: int = 1


func _init(world_ref: WorldSilhouettes, seed_val: int = 1) -> void:
	world = world_ref
	world_seed = seed_val
	sync_ferries_from_world()


func sync_ferries_from_world() -> void:
	ferries.clear()
	if world == null:
		return
	for e: Dictionary in world.get_ferry_edges():
		var fid := int(e["id"])
		var dist_m := float(e["distance_m"])
		ferries[fid] = {
			"id": fid,
			"from_id": int(e["from_id"]),
			"to_id": int(e["to_id"]),
			"waterway_name": String(e.get("waterway_name", "River Crossing %d" % fid)),
			"distance_m": snappedf(dist_m, 0.1),
			"fare_coin": int(e.get("fare_coin", 8)),
			"open_hour": 6,
			"close_hour": 20,
			"depart_interval_min": 60,
			"crossing_minutes": clampi(int(round(dist_m / 24.0)), 15, 65),
			"weather": "clear",
			"siege_closed": false,
		}


# ==============================================================================
# PLAYER SLOT MANAGEMENT (MULTIPLAYER_READY.md — STRICTLY PER-SLOT)
# ==============================================================================

func join_slot(player_slot: int, display_name: String, start_settlement_id: int, coin: int = 150) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if coin < 0:
		return {"ok": false, "error": "starting coin must be >= 0"}
	if world == null or not world.is_valid_settlement(start_settlement_id):
		return {"ok": false, "error": "invalid start_settlement_id: %d" % start_settlement_id}
	var clean_name := display_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Traveler %d" % player_slot
	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"name": clean_name,
		"settlement_id": start_settlement_id,
		"coin": coin,
		"base_carry_kg": BASE_CARRY_KG,
		"backpack_weight_kg": 0.0,
		"owned_mounts": {},
		"mounted_id": 0,
		"gait": "walk",
		"distance_ridden_m": 0.0,
		"trips_completed": 0,
		"ferries_crossed": 0,
		"last_encounter": {},
		"news_inbox": [],
		"travel_log": [],
	}
	return {"ok": true, "player_slot": player_slot, "settlement_id": start_settlement_id}


func leave_slot(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot: %d" % player_slot}
	slots[player_slot]["active"] = false
	return {"ok": true, "player_slot": player_slot}


func _require_active_slot(player_slot: int) -> Dictionary:
	if player_slot < 0 or not slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot: %d" % player_slot}
	var s: Dictionary = slots[player_slot]
	if not bool(s.get("active", false)):
		return {"ok": false, "error": "player_slot %d is inactive" % player_slot}
	return {"ok": true, "slot": s}


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func slot_hash(player_slot: int) -> String:
	if not slots.has(player_slot):
		return _Rng.to_hex64(0)
	return _Rng.to_hex64(_Rng.hash_variant(slots[player_slot]))


# ==============================================================================
# MOUNTS (OWNERSHIP, GAITS, STAMINA, SADDLEBAGS)
# ==============================================================================

func register_unowned_mount(breed: String, mount_name: String, settlement_id: int) -> Dictionary:
	if not MOUNT_BREEDS.has(breed):
		return {"ok": false, "error": "unknown mount breed: %s" % breed}
	if world == null or not world.is_valid_settlement(settlement_id):
		return {"ok": false, "error": "invalid settlement_id: %d" % settlement_id}
	var mid := next_mount_id
	next_mount_id += 1
	var spec: Dictionary = MOUNT_BREEDS[breed]
	unowned_mounts[mid] = {
		"id": mid,
		"breed": breed,
		"name": mount_name,
		"settlement_id": settlement_id,
		"owner_slot": -1,
		"speed_mult": float(spec["speed_mult"]),
		"saddlebag_cap_kg": float(spec["saddlebag_cap_kg"]),
		"max_stamina": float(spec["max_stamina"]),
		"stamina": float(spec["max_stamina"]),
		"boldness": int(spec["boldness"]),
		"saddlebag_items": {},
		"saddlebag_weight_kg": 0.0,
	}
	return {"ok": true, "mount_id": mid}


func acquire_mount(player_slot: int, breed: String, mount_name: String, charge_coin: bool = false) -> Dictionary:
	var chk := _require_active_slot(player_slot)
	if not bool(chk["ok"]):
		return chk
	if not MOUNT_BREEDS.has(breed):
		return {"ok": false, "error": "unknown mount breed: %s" % breed}
	var s: Dictionary = chk["slot"]
	var spec: Dictionary = MOUNT_BREEDS[breed]
	var price := int(spec["price_coin"])
	if charge_coin:
		if int(s["coin"]) < price:
			return {"ok": false, "error": "insufficient coin (%d < %d)" % [int(s["coin"]), price]}
		s["coin"] = int(s["coin"]) - price
	var mid := next_mount_id
	next_mount_id += 1
	var bold_jit := _Rng.draw_int_range(world_seed, mid, _Rng.STREAM_GEN_ANIMAL_TRAITS, 1, 0, -6, 6)
	var m := {
		"id": mid,
		"breed": breed,
		"label": String(spec["label"]),
		"name": mount_name if not mount_name.strip_edges().is_empty() else "%s #%d" % [String(spec["label"]), mid],
		"owner_slot": player_slot,
		"speed_mult": snappedf(float(spec["speed_mult"]), 0.01),
		"saddlebag_cap_kg": snappedf(float(spec["saddlebag_cap_kg"]), 0.1),
		"max_stamina": snappedf(float(spec["max_stamina"]), 0.1),
		"stamina": snappedf(float(spec["max_stamina"]), 0.1),
		"boldness": clampi(int(spec["boldness"]) + bold_jit, 10, 100),
		"saddlebag_items": {},
		"saddlebag_weight_kg": 0.0,
	}
	(s["owned_mounts"] as Dictionary)[mid] = m
	return {"ok": true, "mount_id": mid, "mount": m.duplicate(true)}


func mount_up(player_slot: int, mount_id: int) -> Dictionary:
	var chk := _require_active_slot(player_slot)
	if not bool(chk["ok"]):
		return chk
	if mount_id <= 0:
		return {"ok": false, "error": "invalid mount_id: %d" % mount_id}
	var s: Dictionary = chk["slot"]
	var owned: Dictionary = s["owned_mounts"]
	if not owned.has(mount_id):
		if unowned_mounts.has(mount_id):
			return {"ok": false, "error": "mount %d is unowned and cannot be mounted without ownership" % mount_id}
		return {"ok": false, "error": "slot %d does not own mount %d" % [player_slot, mount_id]}
	s["mounted_id"] = mount_id
	s["gait"] = "trot"
	return {
		"ok": true,
		"mount_id": mount_id,
		"speed_mps": current_speed_mps(player_slot),
		"carry_capacity_kg": effective_carry_capacity_kg(player_slot),
	}


func dismount(player_slot: int) -> Dictionary:
	var chk := _require_active_slot(player_slot)
	if not bool(chk["ok"]):
		return chk
	var s: Dictionary = chk["slot"]
	s["mounted_id"] = 0
	s["gait"] = "walk"
	return {
		"ok": true,
		"speed_mps": current_speed_mps(player_slot),
		"carry_capacity_kg": effective_carry_capacity_kg(player_slot),
	}


func set_gait(player_slot: int, gait: String) -> Dictionary:
	var chk := _require_active_slot(player_slot)
	if not bool(chk["ok"]):
		return chk
	if not GAIT_MULTIPLIERS.has(gait):
		return {"ok": false, "error": "invalid gait: %s" % gait}
	var s: Dictionary = chk["slot"]
	if int(s["mounted_id"]) == 0 and gait == "gallop":
		return {"ok": false, "error": "cannot gallop while on foot"}
	s["gait"] = gait
	return {"ok": true, "gait": gait, "speed_mps": current_speed_mps(player_slot)}


func current_speed_mps(player_slot: int) -> float:
	if not slots.has(player_slot):
		return 0.0
	var s: Dictionary = slots[player_slot]
	var mid := int(s["mounted_id"])
	var gait := String(s.get("gait", "walk"))
	var g_mult := float(GAIT_MULTIPLIERS.get(gait, 1.0))
	if mid == 0:
		return snappedf(BASE_FOOT_SPEED_MPS * (1.0 if gait == "walk" else 1.25), 0.01)
	var owned: Dictionary = s["owned_mounts"]
	if not owned.has(mid):
		return BASE_FOOT_SPEED_MPS
	var m: Dictionary = owned[mid]
	var stam_factor := 0.72 if float(m["stamina"]) < 10.0 else 1.0
	return snappedf(BASE_FOOT_SPEED_MPS * float(m["speed_mult"]) * g_mult * stam_factor, 0.01)


func effective_carry_capacity_kg(player_slot: int) -> float:
	if not slots.has(player_slot):
		return 0.0
	var s: Dictionary = slots[player_slot]
	var cap := float(s["base_carry_kg"])
	var mid := int(s["mounted_id"])
	var owned: Dictionary = s["owned_mounts"]
	if mid != 0 and owned.has(mid):
		cap += float((owned[mid] as Dictionary)["saddlebag_cap_kg"])
	return snappedf(cap, 0.1)


func load_saddlebag(player_slot: int, mount_id: int, item_id: String, weight_kg: float) -> Dictionary:
	var chk := _require_active_slot(player_slot)
	if not bool(chk["ok"]):
		return chk
	if not _Rng.is_finite_number(weight_kg) or weight_kg <= 0.0:
		return {"ok": false, "error": "saddlebag item weight must be finite > 0"}
	if item_id.strip_edges().is_empty():
		return {"ok": false, "error": "item_id cannot be empty"}
	var s: Dictionary = chk["slot"]
	var owned: Dictionary = s["owned_mounts"]
	if not owned.has(mount_id):
		return {"ok": false, "error": "slot %d does not own mount %d" % [player_slot, mount_id]}
	var m: Dictionary = owned[mount_id]
	var new_w := snappedf(float(m["saddlebag_weight_kg"]) + weight_kg, 0.01)
	if new_w > float(m["saddlebag_cap_kg"]) + 0.001:
		return {"ok": false, "error": "saddlebag capacity exceeded (%.1f > %.1f kg)" % [new_w, float(m["saddlebag_cap_kg"])]}
	var items: Dictionary = m["saddlebag_items"]
	items[item_id] = snappedf(float(items.get(item_id, 0.0)) + weight_kg, 0.01)
	m["saddlebag_weight_kg"] = new_w
	return {"ok": true, "mount_id": mount_id, "saddlebag_weight_kg": new_w, "capacity_kg": float(m["saddlebag_cap_kg"])}


func ride_distance(player_slot: int, dist_m: float) -> Dictionary:
	var chk := _require_active_slot(player_slot)
	if not bool(chk["ok"]):
		return chk
	if not _Rng.is_finite_number(dist_m) or dist_m <= 0.0 or dist_m > 100000.0:
		return {"ok": false, "error": "distance_m must be finite in (0, 100000]"}
	var s: Dictionary = chk["slot"]
	var speed := current_speed_mps(player_slot)
	var mid := int(s["mounted_id"])
	var gait := String(s["gait"])
	var stam_after := 100.0
	if mid != 0 and (s["owned_mounts"] as Dictionary).has(mid):
		var m: Dictionary = (s["owned_mounts"] as Dictionary)[mid]
		var drain := float(GAIT_STAMINA_PER_KM.get(gait, 4.0)) * (dist_m / 1000.0)
		m["stamina"] = snappedf(clampf(float(m["stamina"]) - drain, 0.0, float(m["max_stamina"])), 0.1)
		stam_after = float(m["stamina"])
	s["distance_ridden_m"] = snappedf(float(s["distance_ridden_m"]) + dist_m, 0.1)
	var secs := snappedf(dist_m / maxf(0.1, speed), 0.1)
	return {
		"ok": true,
		"distance_m": snappedf(dist_m, 0.1),
		"speed_mps": speed,
		"speed_ratio_vs_foot": snappedf(speed / BASE_FOOT_SPEED_MPS, 0.01),
		"travel_seconds": secs,
		"stamina_after": stam_after,
	}


# ==============================================================================
# FERRIES (SCHEDULES, FARES, WEATHER & SIEGE CLOSURES)
# ==============================================================================

func set_ferry_weather(ferry_id: int, weather_kind: String) -> Dictionary:
	if not ferries.has(ferry_id):
		return {"ok": false, "error": "unknown ferry_id: %d" % ferry_id}
	if not (weather_kind in VALID_WEATHERS):
		return {"ok": false, "error": "invalid weather kind: %s" % weather_kind}
	ferries[ferry_id]["weather"] = weather_kind
	return {"ok": true, "ferry_id": ferry_id, "weather": weather_kind}


func set_ferry_siege_closure(ferry_id: int, closed: bool) -> Dictionary:
	if not ferries.has(ferry_id):
		return {"ok": false, "error": "unknown ferry_id: %d" % ferry_id}
	ferries[ferry_id]["siege_closed"] = closed
	return {"ok": true, "ferry_id": ferry_id, "siege_closed": closed}


func is_ferry_open(ferry_id: int, at_tick: int = -1, besieged_settlements: Dictionary = {}) -> Dictionary:
	if not ferries.has(ferry_id):
		return {"open": false, "reason": "unknown ferry"}
	var f: Dictionary = ferries[ferry_id]
	var t := sim_tick if at_tick < 0 else at_tick
	var hour := int((t % 1440) / 60)
	if String(f["weather"]) == "storm":
		return {"open": false, "reason": "storm_closure"}
	if bool(f["siege_closed"]) or besieged_settlements.has(int(f["from_id"])) or besieged_settlements.has(int(f["to_id"])):
		return {"open": false, "reason": "siege_closure"}
	if hour < int(f["open_hour"]) or hour >= int(f["close_hour"]):
		return {"open": false, "reason": "outside_schedule_hours"}
	return {"open": true, "reason": "open"}


func board_ferry(player_slot: int, ferry_id: int, at_tick: int = -1, besieged_settlements: Dictionary = {}) -> Dictionary:
	var chk := _require_active_slot(player_slot)
	if not bool(chk["ok"]):
		return chk
	if not ferries.has(ferry_id):
		return {"ok": false, "error": "unknown ferry_id: %d" % ferry_id}
	var s: Dictionary = chk["slot"]
	var f: Dictionary = ferries[ferry_id]
	var cur := int(s["settlement_id"])
	var dest := 0
	if cur == int(f["from_id"]):
		dest = int(f["to_id"])
	elif cur == int(f["to_id"]):
		dest = int(f["from_id"])
	else:
		return {"ok": false, "error": "slot %d is not at either pier of ferry %d" % [player_slot, ferry_id]}

	var status := is_ferry_open(ferry_id, at_tick, besieged_settlements)
	if not bool(status["open"]):
		return {"ok": false, "error": "ferry closed: %s" % String(status["reason"]), "closure_reason": String(status["reason"])}

	var fare := int(f["fare_coin"])
	if int(s["coin"]) < fare:
		return {"ok": false, "error": "insufficient coin for ferry fare (%d < %d)" % [int(s["coin"]), fare]}

	s["coin"] = int(s["coin"]) - fare
	s["settlement_id"] = dest
	s["ferries_crossed"] = int(s["ferries_crossed"]) + 1
	var cmin := int(f["crossing_minutes"])
	sim_tick += cmin
	return {
		"ok": true,
		"ferry_id": ferry_id,
		"waterway_name": String(f["waterway_name"]),
		"from_id": cur,
		"to_id": dest,
		"fare_paid": fare,
		"crossing_minutes": cmin,
		"arrival_tick": sim_tick,
	}


# ==============================================================================
# FAST TRAVEL WITH REAL CHRONICLE TICKS, ENCOUNTERS & "NEWS ON ARRIVAL"
# ==============================================================================

func fast_travel(
	player_slot: int,
	dest_settlement_id: int,
	chronicle_obj: Object = null,
	civic_sim: Object = null,
	escort_strength: int = 0,
	force_encounter_kind: String = ""
) -> Dictionary:
	var chk := _require_active_slot(player_slot)
	if not bool(chk["ok"]):
		return chk
	if world == null or not world.is_valid_settlement(dest_settlement_id):
		return {"ok": false, "error": "invalid destination settlement_id: %d" % dest_settlement_id}
	if escort_strength < 0:
		return {"ok": false, "error": "escort_strength must be >= 0"}

	var s: Dictionary = chk["slot"]
	var origin_id := int(s["settlement_id"])
	if origin_id == dest_settlement_id:
		return {"ok": false, "error": "already at destination settlement %d" % dest_settlement_id}

	# Determine any closed ferries (storm or active siege)
	var besieged_map: Dictionary = {}
	if civic_sim != null and civic_sim.has_method("get_besieged_settlement_map"):
		besieged_map = civic_sim.call("get_besieged_settlement_map")
	var closed_ferries: Dictionary = {}
	for fid: int in ferries.keys():
		var f: Dictionary = ferries[fid]
		if String(f["weather"]) == "storm" or bool(f["siege_closed"]) \
			or besieged_map.has(int(f["from_id"])) or besieged_map.has(int(f["to_id"])):
			closed_ferries[fid] = true

	var route := world.find_route(origin_id, dest_settlement_id, true, closed_ferries)
	if not bool(route["ok"]):
		return {"ok": false, "error": String(route.get("error", "unreachable destination"))}

	var total_fare := int(route["total_fare_coin"])
	if int(s["coin"]) < total_fare:
		return {"ok": false, "error": "insufficient coin for route ferry fares (%d < %d)" % [int(s["coin"]), total_fare]}

	var speed := current_speed_mps(player_slot)
	var road_m := float(route["road_distance_m"])
	var ferry_m := float(route["ferry_distance_m"])
	var total_m := float(route["total_distance_m"])
	# Overland travel compression: road days + camp stops -> 3+ game days for regional cross-map routes
	# so live Chronicle daily economy, caravan, situation & political event passes advance meaningfully!
	var mounted := int(s["mounted_id"]) != 0
	var overland_days := maxi(3 if total_m >= 1000.0 else 2, int(ceil((total_m / (850.0 if mounted else 450.0)))))
	var travel_ticks := overland_days * 1440 + int(round((road_m / maxf(1.0, speed)) / 10.0)) + int(round(ferry_m / 25.0))

	# Snapshot pre-travel Chronicle event cursor & advance REAL Chronicle ticks!
	var pre_ch_tick := sim_tick
	var pre_ch_events := 0
	var ch_advanced := false
	if chronicle_obj != null and chronicle_obj.has_method("get_tick") and chronicle_obj.has_method("run_to_tick"):
		pre_ch_tick = int(chronicle_obj.call("get_tick"))
		if chronicle_obj.has_method("event_count"):
			pre_ch_events = int(chronicle_obj.call("event_count"))
		chronicle_obj.call("run_to_tick", pre_ch_tick + travel_ticks)
		sim_tick = int(chronicle_obj.call("get_tick"))
		ch_advanced = sim_tick > pre_ch_tick
	else:
		sim_tick += travel_ticks

	# Deduct route ferry fares and consume mount stamina
	s["coin"] = int(s["coin"]) - total_fare
	s["ferries_crossed"] = int(s["ferries_crossed"]) + (route["ferry_ids"] as Array).size()
	if mounted and (s["owned_mounts"] as Dictionary).has(int(s["mounted_id"])):
		var m: Dictionary = (s["owned_mounts"] as Dictionary)[int(s["mounted_id"])]
		var drain := 12.0 * (road_m / 1000.0)
		m["stamina"] = snappedf(clampf(float(m["stamina"]) - drain, 15.0, float(m["max_stamina"])), 0.1)

	# Roll deterministic Road / Ferry Encounter (STREAM_TRV_ENCOUNTER 0x0C01)
	var trip_id := next_trip_id
	next_trip_id += 1
	var encounter := _roll_and_resolve_encounter(
		player_slot, s, origin_id, dest_settlement_id, route, escort_strength, civic_sim, trip_id, force_encounter_kind
	)

	# Move ONLY this player_slot to destination!
	s["settlement_id"] = dest_settlement_id
	s["distance_ridden_m"] = snappedf(float(s["distance_ridden_m"]) + total_m, 0.1)
	s["trips_completed"] = int(s["trips_completed"]) + 1
	s["last_encounter"] = encounter

	# Compile live "News on Arrival" from real Chronicle events + destination prices/situations/sieges/market days!
	var news := _compile_news_on_arrival(
		dest_settlement_id, pre_ch_tick, sim_tick, pre_ch_events, chronicle_obj, civic_sim, trip_id
	)
	var inbox: Array = s["news_inbox"]
	inbox.append(news)
	if inbox.size() > 12:
		inbox.remove_at(0)

	var trip_rec := {
		"trip_id": trip_id,
		"origin_id": origin_id,
		"dest_id": dest_settlement_id,
		"distance_m": total_m,
		"hops": int(route["hops"]),
		"travel_ticks": sim_tick - pre_ch_tick,
		"fare_paid": total_fare,
		"encounter_kind": String(encounter["kind"]),
		"encounter_outcome": String(encounter["outcome"]),
		"news_count": (news["items"] as Array).size(),
	}
	(s["travel_log"] as Array).append(trip_rec)

	return {
		"ok": true,
		"trip_id": trip_id,
		"player_slot": player_slot,
		"origin_id": origin_id,
		"dest_id": dest_settlement_id,
		"route": route,
		"speed_mps": speed,
		"travel_ticks": sim_tick - pre_ch_tick,
		"chronicle_advanced": ch_advanced,
		"arrival_tick": sim_tick,
		"fare_paid": total_fare,
		"encounter": encounter,
		"news_on_arrival": news,
	}


func _roll_and_resolve_encounter(
	player_slot: int,
	s: Dictionary,
	origin_id: int,
	dest_id: int,
	route: Dictionary,
	escort_strength: int,
	civic_sim: Object,
	trip_id: int,
	force_kind: String
) -> Dictionary:
	var has_ferry := not (route["ferry_ids"] as Array).is_empty()
	var pool := ["bandit_ambush", "caravan_trade", "patrol_check", "shrine_weather"]
	if has_ferry:
		pool.append("ferry_squall")
	var key_id := origin_id ^ dest_id ^ (player_slot * 1315423911)
	var kind := force_kind
	if kind.is_empty() or not (kind in pool):
		var idx := _Rng.draw_int_range(world_seed, key_id, _Rng.STREAM_TRV_ENCOUNTER, sim_tick + trip_id, 0, 0, pool.size() - 1)
		kind = pool[idx]

	var mounted := int(s["mounted_id"]) != 0
	var mount_speed := 1.0
	var mount_breed := "foot"
	if mounted and (s["owned_mounts"] as Dictionary).has(int(s["mounted_id"])):
		var m: Dictionary = (s["owned_mounts"] as Dictionary)[int(s["mounted_id"])]
		mount_speed = float(m["speed_mult"])
		mount_breed = String(m["breed"])

	var outcome := ""
	var summary := ""
	var coin_delta := 0
	var delay_min := 0

	match kind:
		"bandit_ambush":
			if escort_strength >= 10:
				outcome = "escort_routed_bandits"
				coin_delta = 18
				delay_min = 25
				summary = "Road brigands scattered before your war band escort (+18g captured spoils)."
			elif mounted and mount_speed >= 1.9:
				outcome = "outran_on_mount"
				coin_delta = 0
				delay_min = 10
				summary = "Spurred your %s past the roadside ambush unharmed." % mount_breed.replace("_", " ")
			else:
				outcome = "paid_bandit_toll"
				coin_delta = -mini(int(s["coin"]), 15)
				delay_min = 45
				summary = "Waylaid on foot along the timber bend; surrendered %dg road toll." % absi(coin_delta)
		"caravan_trade":
			outcome = "caravan_bargain"
			coin_delta = 8
			delay_min = 20
			summary = "Met an outbound salt & cloth caravan; traded regional rumours for +8g finder's coin."
		"patrol_check":
			var bounty := 0
			if civic_sim != null and civic_sim.has_method("get_slot_total_bounty"):
				bounty = int(civic_sim.call("get_slot_total_bounty", player_slot))
			if bounty > 0:
				var fine := mini(int(s["coin"]), mini(bounty, 25))
				outcome = "bounty_checkpoint_fine"
				coin_delta = -fine
				delay_min = 35
				summary = "Road watch recognized an unpaid debt writ; levied %dg checkpoint fine." % fine
			else:
				outcome = "watch_cleared_road"
				coin_delta = 0
				delay_min = 10
				summary = "Mounted watch patrol cleared your party and shared road conditions ahead."
		"shrine_weather":
			if mount_breed == "alpine_pony" or mounted:
				outcome = "weathered_squall_mounted"
				delay_min = 15
				summary = "Rode swiftly past a highland squall with shelter at a stone wayshrine."
			else:
				outcome = "squall_delay_on_foot"
				delay_min = 50
				summary = "Sudden crosswind squall forced a mud-soaked halt by the wayshrine."
		_:
			outcome = "ferry_fog_crossing"
			delay_min = 30
			summary = "River mist slowed the ferryman's pole across the narrows; arrived safely."

	s["coin"] = maxi(0, int(s["coin"]) + coin_delta)
	return {
		"kind": kind,
		"outcome": outcome,
		"mounted": mounted,
		"mount_breed": mount_breed,
		"escort_strength": escort_strength,
		"coin_delta": coin_delta,
		"delay_min": delay_min,
		"summary": summary,
	}


func _compile_news_on_arrival(
	dest_id: int,
	pre_tick: int,
	post_tick: int,
	pre_event_idx: int,
	chronicle_obj: Object,
	civic_sim: Object,
	trip_id: int
) -> Dictionary:
	var dest_s: Dictionary = world.settlements[dest_id]
	var dest_name := String(dest_s["name"])
	var items: Array[Dictionary] = []
	var ch_event_count := 0

	# 1. Pull real live Chronicle events that fired while the player was on the road!
	if chronicle_obj != null and chronicle_obj.has_method("events_since"):
		var evs_v: Variant = chronicle_obj.call("events_since", pre_event_idx, 0.0, false)
		if evs_v is Array:
			var evs: Array = evs_v
			ch_event_count = evs.size()
			# Prioritize events at destination or high importance
			var ranked: Array[Dictionary] = []
			for e_v in evs:
				if not (e_v is Dictionary):
					continue
				var e: Dictionary = e_v
				var txt := String(e.get("text", "")).strip_edges()
				if txt.is_empty():
					continue
				var imp := float(e.get("importance", 0.1))
				if int(e.get("place", 0)) == dest_id:
					imp += 2.0
				ranked.append({
					"score": imp,
					"id": int(e.get("id", 0)),
					"date": String(e.get("date", "")),
					"headline": txt,
					"place": int(e.get("place", 0)),
				})
			ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				if absf(float(a["score"]) - float(b["score"])) > 0.0001:
					return float(a["score"]) > float(b["score"])
				return int(a["id"]) < int(b["id"])
			)
			for i in mini(4, ranked.size()):
				var r: Dictionary = ranked[i]
				items.append({
					"category": "chronicle_event",
					"date": String(r["date"]),
					"headline": String(r["headline"]),
					"source": "chronicle",
				})

	# 2. Pull live Chronicle price spikes & active situations in destination!
	if chronicle_obj != null and chronicle_obj.has_method("get_settlement_prices"):
		var pb_v: Variant = chronicle_obj.call("get_settlement_prices", dest_id)
		if pb_v is Dictionary and (pb_v as Dictionary).has("goods"):
			var top_good := ""
			var top_ratio := 0.0
			var top_price := 0.0
			for g_v in ((pb_v as Dictionary)["goods"] as Array):
				if g_v is Dictionary:
					var ratio := float((g_v as Dictionary).get("index_ratio", 1.0))
					if absf(ratio - 1.0) > absf(top_ratio - 1.0):
						top_ratio = ratio
						top_good = String((g_v as Dictionary).get("theme_id", "grain"))
						top_price = float((g_v as Dictionary).get("price_smoothed", 1.0))
			if not top_good.is_empty():
				var pct := int(round((top_ratio - 1.0) * 100.0))
				var mood := "spiked" if pct >= 5 else ("fell" if pct <= -5 else "held steady")
				items.append({
					"category": "market_board",
					"date": String(chronicle_obj.call("get_date")) if chronicle_obj.has_method("get_date") else "",
					"headline": "%s market board: %s %s to %.2fg (%+d%% vs base)." % [dest_name, top_good, mood, top_price, pct],
					"source": "chronicle_prices",
				})

	if chronicle_obj != null and chronicle_obj.has_method("get_active_situations"):
		var sits_v: Variant = chronicle_obj.call("get_active_situations", dest_id)
		if sits_v is Array and not (sits_v as Array).is_empty():
			var s0: Dictionary = (sits_v as Array)[0]
			items.append({
				"category": "situation",
				"date": String(chronicle_obj.call("get_date")) if chronicle_obj.has_method("get_date") else "",
				"headline": "Active %s crisis in %s (%d days left on clock)." % [
					String(s0.get("kind_token", "local")), dest_name, int(s0.get("days_remaining", 0))
				],
				"source": "chronicle_situations",
			})

	# 3. Pull live Siege / Wall Breach & Market Day bulletins from civic_sim!
	var sim_day := maxi(1, int(post_tick / 1440))
	if civic_sim != null:
		if civic_sim.has_method("get_siege_status"):
			var sg: Dictionary = civic_sim.call("get_siege_status", dest_id)
			if bool(sg.get("under_siege", false)) or bool(sg.get("wall_breached", false)):
				items.append({
					"category": "siege",
					"date": "Day %d" % sim_day,
					"headline": "%s defense alert: wall integrity %.0f%% (breached=%s)." % [
						dest_name, float(sg.get("overall_hp_pct", 100.0)), str(bool(sg.get("wall_breached", false)))
					],
					"source": "civic_siege",
				})
		if civic_sim.has_method("compute_market_snapshot"):
			var mk: Dictionary = civic_sim.call("compute_market_snapshot", dest_id, sim_day)
			if bool(mk.get("is_market_day", false)):
				items.append({
					"category": "market_day",
					"date": "Day %d" % sim_day,
					"headline": "Market Day active in %s: stock x%.2f, %d visiting caravans, luxury stalls open!" % [
						dest_name, float(mk.get("stock_mult", 1.0)), int(mk.get("caravan_count", 0))
					],
					"source": "civic_market",
				})

	# Fallback regional bulletin if no Chronicle object was passed (always non-empty!)
	if items.is_empty():
		var verb_idx := _Rng.draw_int_range(world_seed, dest_id, _Rng.STREAM_TRV_NEWS, post_tick + trip_id, 0, 0, 2)
		var lines := [
			"Gate wardens at %s report caravans moving steadily across %s." % [dest_name, String(dest_s["biome_name"])],
			"Counting House factors in %s posted fresh grain and timber quotes at dawn." % dest_name,
			"Heralds in %s announced regional patrols and upcoming Market Day schedules." % dest_name,
		]
		items.append({
			"category": "regional_bulletin",
			"date": "Day %d" % sim_day,
			"headline": lines[verb_idx],
			"source": "gate_herald",
		})

	var digest_lines: Array[String] = []
	for it: Dictionary in items:
		var dt := String(it["date"])
		var prefix := "[%s] " % dt if not dt.is_empty() else ""
		digest_lines.append("%s%s" % [prefix, String(it["headline"])])

	return {
		"trip_id": trip_id,
		"dest_id": dest_id,
		"dest_name": dest_name,
		"elapsed_ticks": post_tick - pre_tick,
		"chronicle_events_observed": ch_event_count,
		"items": items,
		"digest_text": "\n".join(digest_lines),
	}


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant({
		"world_seed": world_seed,
		"sim_tick": sim_tick,
		"slots": slots,
		"ferries": ferries,
		"unowned_mounts": unowned_mounts,
		"next_mount_id": next_mount_id,
		"next_trip_id": next_trip_id,
	}))


func to_dict() -> Dictionary:
	var sl_out: Dictionary = {}
	for k: int in _Rng.sorted_int_keys(slots):
		var s: Dictionary = (slots[k] as Dictionary).duplicate(true)
		var om_out: Dictionary = {}
		var om: Dictionary = s["owned_mounts"]
		for mk: int in _Rng.sorted_int_keys(om):
			om_out[_Rng.to_hex64(mk)] = _Rng.encode_json_lossless(om[mk])
		s["owned_mounts"] = om_out
		sl_out[_Rng.to_hex64(k)] = _Rng.encode_json_lossless(s)
		# Keep owned_mounts as hex64 keyed map cleanly
		(sl_out[_Rng.to_hex64(k)] as Dictionary)["owned_mounts"] = om_out

	var f_out: Dictionary = {}
	for k: int in _Rng.sorted_int_keys(ferries):
		f_out[_Rng.to_hex64(k)] = _Rng.encode_json_lossless(ferries[k])

	var u_out: Dictionary = {}
	for k: int in _Rng.sorted_int_keys(unowned_mounts):
		u_out[_Rng.to_hex64(k)] = _Rng.encode_json_lossless(unowned_mounts[k])

	return {
		"world_seed": _Rng.encode_json_lossless(world_seed),
		"sim_tick": _Rng.encode_json_lossless(sim_tick),
		"next_mount_id": _Rng.encode_json_lossless(next_mount_id),
		"next_trip_id": _Rng.encode_json_lossless(next_trip_id),
		"slots": sl_out,
		"ferries": f_out,
		"unowned_mounts": u_out,
	}


func from_dict(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {"ok": false, "error": "travel snapshot must be Dictionary"}
	var d: Dictionary = raw
	for req: String in ["world_seed", "sim_tick", "next_mount_id", "next_trip_id", "slots", "ferries"]:
		if not d.has(req):
			return {"ok": false, "error": "travel snapshot missing key: %s" % req}

	var dec_seed := _Rng.decode_json_lossless(d["world_seed"])
	var dec_tick := _Rng.decode_json_lossless(d["sim_tick"])
	var dec_nm := _Rng.decode_json_lossless(d["next_mount_id"])
	var dec_nt := _Rng.decode_json_lossless(d["next_trip_id"])
	if not bool(dec_seed["ok"]) or not bool(dec_tick["ok"]) or not bool(dec_nm["ok"]) or not bool(dec_nt["ok"]):
		return {"ok": false, "error": "corrupt header ints in travel snapshot"}

	if not (d["slots"] is Dictionary) or not (d["ferries"] is Dictionary):
		return {"ok": false, "error": "travel slots/ferries must be Dictionary"}

	var new_slots: Dictionary = {}
	for hk_v in (d["slots"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		if not bool(pk["ok"]) or int(pk["value"]) < 0:
			return {"ok": false, "error": "invalid or negative player_slot key in travel snapshot"}
		var slot_id := int(pk["value"])
		var sv_raw: Variant = (d["slots"] as Dictionary)[hk_v]
		if not (sv_raw is Dictionary):
			return {"ok": false, "error": "travel slot entry must be Dictionary"}
		var sv_copy: Dictionary = (sv_raw as Dictionary).duplicate(true)
		var raw_om: Variant = sv_copy.get("owned_mounts", {})
		if not (raw_om is Dictionary):
			return {"ok": false, "error": "owned_mounts must be Dictionary"}
		sv_copy["owned_mounts"] = {}
		var dec_s := _Rng.decode_json_lossless(sv_copy)
		if not bool(dec_s["ok"]) or not (dec_s["value"] is Dictionary):
			return {"ok": false, "error": "corrupt travel slot data"}
		var sd: Dictionary = dec_s["value"]
		if int(sd.get("player_slot", -1)) != slot_id or int(sd.get("coin", -1)) < 0:
			return {"ok": false, "error": "travel slot id mismatch or negative coin"}
		if not GAIT_MULTIPLIERS.has(String(sd.get("gait", ""))):
			return {"ok": false, "error": "invalid gait in travel snapshot"}
		var decoded_om: Dictionary = {}
		for mhk_v in (raw_om as Dictionary).keys():
			var mpk := _Rng.from_hex64(String(mhk_v))
			var mpv := _Rng.decode_json_lossless((raw_om as Dictionary)[mhk_v])
			if not bool(mpk["ok"]) or not bool(mpv["ok"]) or not (mpv["value"] is Dictionary):
				return {"ok": false, "error": "corrupt mount entry"}
			decoded_om[int(mpk["value"])] = mpv["value"]
		sd["owned_mounts"] = decoded_om
		new_slots[slot_id] = sd

	var new_ferries: Dictionary = {}
	for hk_v in (d["ferries"] as Dictionary).keys():
		var pk := _Rng.from_hex64(String(hk_v))
		var pv := _Rng.decode_json_lossless((d["ferries"] as Dictionary)[hk_v])
		if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
			return {"ok": false, "error": "corrupt ferry entry"}
		var fd: Dictionary = pv["value"]
		if not (String(fd.get("weather", "")) in VALID_WEATHERS):
			return {"ok": false, "error": "invalid weather in ferry snapshot"}
		new_ferries[int(pk["value"])] = fd

	var new_unowned: Dictionary = {}
	if d.get("unowned_mounts") is Dictionary:
		for hk_v in (d["unowned_mounts"] as Dictionary).keys():
			var pk := _Rng.from_hex64(String(hk_v))
			var pv := _Rng.decode_json_lossless((d["unowned_mounts"] as Dictionary)[hk_v])
			if not bool(pk["ok"]) or not bool(pv["ok"]) or not (pv["value"] is Dictionary):
				return {"ok": false, "error": "corrupt unowned mount entry"}
			new_unowned[int(pk["value"])] = pv["value"]

	# Atomic commit
	world_seed = int(dec_seed["value"])
	sim_tick = int(dec_tick["value"])
	next_mount_id = int(dec_nm["value"])
	next_trip_id = int(dec_nt["value"])
	slots = new_slots
	ferries = new_ferries
	unowned_mounts = new_unowned
	return {"ok": true}
