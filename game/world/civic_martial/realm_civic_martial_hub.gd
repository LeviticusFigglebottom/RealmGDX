class_name RealmCivicMartialHub
extends RefCounted
## Unified, lazy, strictly per-slot, deterministic facade over 12 standalone M12
## martial, civic, and frontier simulation engines.
##
## Design guarantees:
##   - Zero startup cost: sims are instantiated ONLY on first `ensure_system()`,
##     `execute_action()`, or `from_dict()` restore. Read-only queries (`summary_for_slot`,
##     `system_snapshot`, `get_system`, `advance_ticks`) NEVER force lazy mounting.
##   - MULTIPLAYER_READY: strictly keyed by `player_slot` (0..254); zero player singletons;
##     zero Nodes; zero raw engine RNG (`randf`/`randi`).
##   - Deterministic derived seeds (`world_seed ^ SALT`) per system and lossless `$i64`
##     persistence (`to_dict()` / `from_dict()`) with full transactional rollback on corrupt
##     or partial-failure snapshots.

const SCHEMA_FORMAT := "realm-civic-martial-hub/1"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

const HUB_IDS: Array[String] = [
	"archery_militia",  # theme-lint: ok (canonical civic_martial hub id)
	"chivalric_order",  # theme-lint: ok (canonical civic_martial hub id)
	"siege_fortification",  # theme-lint: ok (canonical civic_martial hub id)
	"grand_tournament",  # theme-lint: ok (canonical civic_martial hub id)
	"cadastral_domesday",
	"underworld_heist",
	"canal_locks",
	"caravanserai",
	"wilderness_expedition",
	"signal_relay",
	"stone_bridge",
	"shipwreck_salvage",
]

const HUB_CATEGORIES := {
	"archery_militia": "martial",  # theme-lint: ok (canonical civic_martial hub id)
	"chivalric_order": "martial",  # theme-lint: ok (canonical civic_martial hub id)
	"siege_fortification": "martial",  # theme-lint: ok (canonical civic_martial hub id)
	"grand_tournament": "martial",  # theme-lint: ok (canonical civic_martial hub id)
	"cadastral_domesday": "civic",
	"underworld_heist": "civic",
	"stone_bridge": "civic",
	"signal_relay": "civic",
	"canal_locks": "frontier",
	"caravanserai": "frontier",
	"wilderness_expedition": "frontier",
	"shipwreck_salvage": "frontier",
}

const HUB_SCRIPTS := {
	"archery_militia": "res://combat/archery/archery_militia_sim.gd",  # theme-lint: ok (canonical civic_martial hub id)
	"chivalric_order": "res://combat/chivalry/chivalric_order_sim.gd",  # theme-lint: ok (canonical civic_martial hub id)
	"siege_fortification": "res://combat/fortifications/siege_fortification_sim.gd",  # theme-lint: ok (canonical civic_martial hub id)
	"grand_tournament": "res://combat/tournaments/grand_tournament_sim.gd",  # theme-lint: ok (canonical civic_martial hub id)
	"cadastral_domesday": "res://politics/cadastral/cadastral_domesday_sim.gd",
	"underworld_heist": "res://people/underworld/underworld_heist_sim.gd",
	"canal_locks": "res://travel/canals/canal_locks_sim.gd",
	"caravanserai": "res://travel/caravanserai/caravanserai_sim.gd",
	"wilderness_expedition": "res://travel/expeditions/wilderness_expedition_sim.gd",
	"signal_relay": "res://travel/signals/signal_relay_sim.gd",
	"stone_bridge": "res://world/bridges/stone_bridge_sim.gd",
	"shipwreck_salvage": "res://world/salvage/shipwreck_salvage_sim.gd",
}

const HUB_SALTS := {
	"archery_militia": 0x19C1D2E3F4A50131,  # theme-lint: ok (canonical civic_martial hub id)
	"chivalric_order": 0x2AD2E3F4A5B60233,  # theme-lint: ok (canonical civic_martial hub id)
	"siege_fortification": 0x3BE3F4A5B6C70335,  # theme-lint: ok (canonical civic_martial hub id)
	"grand_tournament": 0x4CF4A5B6C7D80437,  # theme-lint: ok (canonical civic_martial hub id)
	"cadastral_domesday": 0x5D05B6C7D8E90539,
	"underworld_heist": 0x6E16C7D8E9FA063B,
	"canal_locks": 0x7F27D8E9FA0B073D,
	"caravanserai": 0x1038E9FA0B1C083F,
	"wilderness_expedition": 0x2149FA0B1C2D0941,
	"signal_relay": 0x325A0B1C2D3E0A43,
	"stone_bridge": 0x436B1C2D3E4F0B45,
	"shipwreck_salvage": 0x547C2D3E4F500C47,
}

## Canonical primary action ops per system (3 real registered CommandOps per sim).
const HUB_VERBS := {
	"archery_militia": ["archery_harvest_and_season_yew", "archery_craft_bow_and_sheaf", "archery_sunday_butts_muster"],  # theme-lint: ok (canonical CommandOps ids)
	"chivalric_order": ["chivalry_enroll_and_drill", "chivalry_vigil_and_dubbing", "chivalry_manage_vow"],  # theme-lint: ok (canonical CommandOps ids)
	"siege_fortification": ["fort_fortify_curtain", "fort_dig_or_fire_sapper_mine", "fort_deploy_counter_tunnel"],  # theme-lint: ok (canonical CommandOps ids)
	"grand_tournament": ["tourney_enter_roll_of_arms", "tourney_run_joust_pass", "tourney_hold_pas_darmes"],  # theme-lint: ok (canonical CommandOps ids)
	"cadastral_domesday": ["cadastral_survey_parcel", "cadastral_beat_the_bounds", "cadastral_collect_exchequer_geld"],
	"underworld_heist": ["underworld_case_vault", "underworld_execute_heist", "underworld_pay_tribute"],
	"canal_locks": ["canal_operate_pound_lock", "canal_dispatch_barge_freight", "canal_break_winter_ice"],
	"caravanserai": ["caravanserai_trade_silk_bazaar", "caravanserai_rest_at_qanat", "caravanserai_issue_hawala_note"],
	"wilderness_expedition": ["exped_charter_expedition", "exped_pack_provisions", "exped_advance_stage"],  # theme-lint: ok (canonical CommandOps ids)
	"signal_relay": ["signal_prepare_or_light_beacon", "signal_dispatch_homing_pigeon", "signal_operate_semaphore_horn"],
	"stone_bridge": ["bridge_sink_cofferdam_pier", "bridge_lay_arch_keystone", "bridge_fortify_ice_starling"],
	"shipwreck_salvage": ["salvage_chart_wreck", "salvage_lower_diving_bell", "salvage_harvest_pearl_reef"],
}

var world_seed: int = 1
var current_tick: int = 1440
var current_year: int = 100

## Registered per-slot metadata (`int player_slot -> Dictionary`) so lazily mounted sims auto-join.
var _slot_profiles: Dictionary = {}
## Mounted sim instances (`String hub_id -> Object`), strictly populated on demand.
var _mounted: Dictionary = {}

## Optional non-owning live world references attached by the host session.
var chronicle: Object = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var weather_sim: WeatherClimateSim = null

var _fallback_chronicle: _FallbackChronicle = null


# ==============================================================================
# Deterministic Standalone Fallback Chronicle (used ONLY when no live Chronicle is attached)
# ==============================================================================

class _FallbackChronicle extends RefCounted:
	var _seed: int = 1
	var _tick: int = 1440
	var _year: int = 100
	var _realms: Array[Dictionary] = []
	var _settlements: Array[Dictionary] = []
	var _notables: Array[Dictionary] = []
	var _events: Array[Dictionary] = []

	func _init(p_seed: int, p_tick: int, p_year: int) -> void:
		_seed = p_seed
		_tick = maxi(0, p_tick)
		_year = maxi(1, p_year)
		_build_world()

	func _build_world() -> void:
		_realms = [
			{"id": 301, "name": "Valenmere League", "alive": true, "leader": 9001, "leader_name": "Aldous Vane", "capital": 4001, "wars": 1, "settlements": 2, "population": 3400},
			{"id": 302, "name": "Oakhaven Marches", "alive": true, "leader": 9002, "leader_name": "Maren Thorne", "capital": 4003, "wars": 1, "settlements": 1, "population": 1610},
			{"id": 303, "name": "Ashwick Reach", "alive": true, "leader": 9003, "leader_name": "Corin Halstead", "capital": 4004, "wars": 0, "settlements": 1, "population": 1340},
		]
		_settlements = [
			{"id": 4001, "name": "Harrow Ford", "owner": 301, "tier": 3, "population": 1920, "x": 4000, "z": 4000, "unrest": 0.22, "prosperity": 0.68, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 3},
			{"id": 4002, "name": "Oakhaven", "owner": 301, "tier": 2, "population": 1480, "x": 11200, "z": 6400, "unrest": 0.18, "prosperity": 0.62, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 2},
			{"id": 4003, "name": "Saltmere", "owner": 302, "tier": 2, "population": 1610, "x": 18400, "z": 11200, "unrest": 0.28, "prosperity": 0.59, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 2},
			{"id": 4004, "name": "Cindercrest", "owner": 303, "tier": 2, "population": 1340, "x": 25600, "z": 16000, "unrest": 0.31, "prosperity": 0.54, "famine": false, "ruined": 1, "fire": false, "besieged": false, "caravans": 1},
		]
		var specs := [
			[9001, "Aldous Vane", "steward", 4001, 301, 44, [20, 10, -35, 65, -10, 55, -25, 15]],
			[9002, "Maren Thorne", "warden", 4003, 302, 39, [35, 25, 70, -20, 30, 10, 75, -10]],
			[9003, "Corin Halstead", "factor", 4004, 303, 41, [15, -10, -40, 70, -15, 60, -30, 20]],
			[9004, "Sybilla Finch", "artisan", 4001, 301, 34, [10, 30, -20, 50, 0, 45, -15, 5]],
			[9005, "Oswin Mercer", "factor", 4002, 301, 47, [-5, 5, -30, 60, -5, 50, -20, 10]],
			[9006, "Tamsin Rook", "elder", 4002, 301, 52, [25, 40, 60, -15, 45, 5, 65, -20]],
			[9007, "Gareth Bramble", "warden", 4003, 302, 37, [40, -15, -25, 55, -10, 48, -18, 30]],
			[9008, "Isolde Fenwick", "scholar", 4004, 303, 31, [10, 35, 55, -10, 25, 20, 55, -15]],
		]
		_notables.clear()
		for row: Array in specs:
			var t_arr: Array[int] = []
			for tv in (row[6] as Array):
				t_arr.append(int(tv))
			_notables.append({
				"id": int(row[0]),
				"name": String(row[1]),
				"role": String(row[2]),
				"residence": int(row[3]),
				"place": int(row[3]),
				"realm": int(row[4]),
				"liege": int(row[4]),  # theme-lint: ok (Chronicle notable schema field)
				"age": int(row[5]),
				"traits": t_arr,
			})
		_events = [
			{"id": 83001, "tick": maxi(1, _tick - 720), "place": 4001, "text": "A border skirmish flared along the Harrow Ford crossing during autumn."},
			{"id": 83002, "tick": maxi(1, _tick - 480), "place": 4002, "text": "Surveyors marked the Oakhaven river bank after seasonal rains."},
			{"id": 83003, "tick": maxi(1, _tick - 240), "place": 4003, "text": "Saltmere watchmen repaired the coastal pier and tended the headland fire."},
			{"id": 83004, "tick": maxi(1, _tick - 120), "place": 4004, "text": "Ridge signal towers cleared brush along the Cindercrest high pass."},
		]

	func get_seed() -> int:
		return _seed

	func get_tick() -> int:
		return _tick

	func get_year() -> int:
		return _year

	func get_date() -> String:
		return "Y%d" % _year

	func world_size_vox() -> int:
		return 32000

	func map_size() -> Vector2i:
		return Vector2i(0, 0)

	func state_hash() -> String:
		return RealmRng.hash_variant({"seed": _seed, "tick": _tick, "year": _year, "setls": _settlements.size()})

	func get_state_hash() -> String:
		return state_hash()

	func get_realms() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for r: Dictionary in _realms:
			out.append(r.duplicate(true))
		return out

	func get_settlements() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for s: Dictionary in _settlements:
			out.append(s.duplicate(true))
		return out

	func settlements() -> Array[Dictionary]:
		return get_settlements()

	func get_notables(limit: int = 0) -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		var cap := _notables.size() if limit <= 0 else mini(limit, _notables.size())
		for i in range(cap):
			out.append((_notables[i] as Dictionary).duplicate(true))
		return out

	func get_site_descriptor(settlement_id: int) -> Dictionary:
		var idx := posmod(settlement_id, 4)
		var roads: Array[Dictionary] = []
		for s: Dictionary in _settlements:
			var other := int(s["id"])
			if other != settlement_id and absi(other - settlement_id) <= 1:
				roads.append({"to": other, "distance": 600})
		return {"id": settlement_id, "culture": idx, "roads": roads}

	func events_since(_since_tick: int = 0, _min_importance: float = 0.0, _player_only: bool = false) -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for ev: Dictionary in _events:
			out.append(ev.duplicate(true))
		return out

	func view() -> Object:
		return null


## Adapter for CaravanseraiSim.bind_chronicle(), which calls `settlements()` and `int(state_hash())`.
class _CaravanseraiChronicleAdapter extends RefCounted:
	var _src: Object = null
	var _seed: int = 1

	func _init(p_src: Object, p_seed: int) -> void:
		_src = p_src
		_seed = p_seed

	func settlements() -> Array:
		if _src == null:
			return []
		if _src.has_method(&"settlements"):
			var v: Variant = _src.call(&"settlements")
			if v is Array:
				return v as Array
		if _src.has_method(&"get_settlements"):
			var v2: Variant = _src.call(&"get_settlements")
			if v2 is Array:
				return v2 as Array
		return []

	func state_hash() -> int:
		if _src != null and _src.has_method(&"state_hash"):
			var h: Variant = _src.call(&"state_hash")
			if (h is int) and not (h is bool):
				return int(h)
			var hs := String(h).strip_edges().to_lower()
			if hs.begins_with("0x"):
				hs = hs.substr(2)
			if hs.length() >= 15 and ("0x" + hs.left(15)).is_valid_hex_number(true):
				return ("0x" + hs.left(15)).hex_to_int()
		return int(RealmRng.draw_u64(_seed, 8601, RealmRng.STREAM_SYS_ID_SALT, 1, 0) & 0x7FFFFFFFFFFFFFFF)


# ==============================================================================
# Lifecycle & Live Attachments
# ==============================================================================

func _init(p_world_seed: int = 1, p_tick: int = 1440, p_year: int = 100) -> void:
	configure(p_world_seed, p_tick, p_year)


func configure(p_world_seed: int = 1, p_tick: int = 1440, p_year: int = 100) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	_fallback_chronicle = null


func attach_world_refs(
	p_chronicle: Object = null,
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_weather_sim: WeatherClimateSim = null
) -> void:
	chronicle = p_chronicle
	notice_feed = p_notice_feed
	item_ledger = p_item_ledger
	weather_sim = p_weather_sim
	for hub_id: String in mounted_ids():
		_attach_live_hooks(hub_id, _mounted[hub_id])


func attach_chronicle(ch: Object) -> void:
	chronicle = ch


func attach_notice_feed(p_feed: NoticeFeed) -> void:
	notice_feed = p_feed
	for hub_id: String in mounted_ids():
		_attach_live_hooks(hub_id, _mounted[hub_id])


func attach_item_ledger(p_ledger: ItemLedger) -> void:
	item_ledger = p_ledger
	for hub_id: String in mounted_ids():
		_attach_live_hooks(hub_id, _mounted[hub_id])


func attach_weather_sim(p_weather: WeatherClimateSim) -> void:
	weather_sim = p_weather
	for hub_id: String in mounted_ids():
		_attach_live_hooks(hub_id, _mounted[hub_id])


func release() -> void:
	_mounted.clear()
	_slot_profiles.clear()
	chronicle = null
	notice_feed = null
	item_ledger = null
	weather_sim = null
	_fallback_chronicle = null


# ==============================================================================
# Public Lazy Mounting & Query API
# ==============================================================================

static func is_valid_hub(hub_id: String) -> bool:
	return HUB_SCRIPTS.has(hub_id)


static func is_valid_system(hub_id: String) -> bool:
	return HUB_SCRIPTS.has(hub_id)


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func category_for(hub_id: String) -> String:
	return String(HUB_CATEGORIES.get(hub_id, ""))


static func verbs_for(hub_id: String) -> Array[String]:
	var out: Array[String] = []
	if HUB_VERBS.has(hub_id):
		for v in (HUB_VERBS[hub_id] as Array):
			out.append(String(v))
	return out


func is_mounted(hub_id: String) -> bool:
	return _mounted.has(hub_id) and _mounted[hub_id] != null


func mounted_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _mounted.keys():
		if _mounted[k] != null:
			out.append(String(k))
	out.sort()
	return out


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slot_profiles.has(player_slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(_slot_profiles)


func slot_profile(player_slot: int) -> Dictionary:
	if not _slot_profiles.has(player_slot):
		return {}
	return (_slot_profiles[player_slot] as Dictionary).duplicate(true)


func slot_coin_cp(player_slot: int) -> int:
	if not _slot_profiles.has(player_slot):
		return 0
	return int((_slot_profiles[player_slot] as Dictionary).get("coin_cp", 0))  # theme-lint: ok (slot balance key)


func get_system(hub_id: String) -> Object:
	if not is_valid_hub(hub_id):
		return null
	return _mounted.get(hub_id, null)


func register_slot(
	player_slot: int,
	display_name: String = "",
	culture_id: String = "hearthfolk",
	start_coin_cp: int = 4500,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}  # theme-lint: ok (sim validation error code)
	var prof := _register_slot_profile(player_slot, person_id, display_name, start_coin_cp, culture_id)
	# Join ONLY currently mounted systems (strictly preserves laziness!)
	for hub_id: String in mounted_ids():
		_join_slot_in_sim(hub_id, _mounted[hub_id], prof)
	return {"ok": true, "player_slot": player_slot, "profile": prof.duplicate(true)}


func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	coin_cp: int = 4500,
	culture_id: String = "hearthfolk"
) -> void:
	register_slot(player_slot, display_name, culture_id, coin_cp, person_id)


func ensure_system(hub_id: String, player_slot: int = -1) -> Object:
	if not is_valid_hub(hub_id):
		return null

	if is_valid_slot(player_slot) and not _slot_profiles.has(player_slot):
		_register_slot_profile(player_slot, _default_person_id(player_slot), "", 4500, "hearthfolk")

	var sim: Object = _mounted.get(hub_id, null)
	if sim == null:
		sim = _instantiate_bare(hub_id)
		if sim == null:
			return null
		_attach_live_hooks(hub_id, sim)
		_bootstrap_world(hub_id, sim)
		_mounted[hub_id] = sim
		# Auto-join all registered slots in sorted order for strict determinism
		for sl: int in _sorted_int_keys(_slot_profiles):
			_join_slot_in_sim(hub_id, sim, _slot_profiles[sl] as Dictionary)
	elif is_valid_slot(player_slot):
		_join_slot_in_sim(hub_id, sim, _slot_profiles[player_slot] as Dictionary)

	return sim


func execute_action(
	player_slot: int,
	hub_id: String,
	op: Variant,
	args: Dictionary = {}
) -> Dictionary:
	var op_str := String(op)
	var op_sn := op as StringName if op is StringName else StringName(op_str)
	if not is_valid_hub(hub_id):
		return {"ok": false, "system": hub_id, "op": op_str, "result": {}, "error": "unknown_system"}
	if not is_valid_slot(player_slot):
		return {"ok": false, "system": hub_id, "op": op_str, "result": {}, "error": "invalid_player_slot"}

	var sim := ensure_system(hub_id, player_slot)
	if sim == null:
		return {"ok": false, "system": hub_id, "op": op_str, "result": {}, "error": "system_mount_failed"}

	if not sim.has_method(&"submit_command"):
		return {"ok": false, "system": hub_id, "op": op_str, "result": {}, "error": "unsupported_dispatch"}

	var prof: Dictionary = _slot_profiles[player_slot]
	var next_seq := int(prof.get("command_seq", 0)) + 1
	var raw_v: Variant = sim.call(&"submit_command", player_slot, op_sn, args)
	var res: Dictionary = raw_v as Dictionary if raw_v is Dictionary else {}
	var ok := bool(res.get("ok", false))
	var err := ""
	if ok:
		prof["command_seq"] = next_seq
	else:
		err = String(res.get("error", res.get("reason", "action_failed")))

	return {
		"ok": ok,
		"system": hub_id,
		"op": op_str,
		"result": res,
		"error": err,
	}


@warning_ignore("integer_division")
func advance_ticks(delta_ticks: int) -> Dictionary:
	var stepped: Array[String] = []
	if delta_ticks <= 0:
		return {"delta_ticks": 0, "day_delta": 0, "current_tick": current_tick, "stepped": stepped}

	var old_day := current_tick / TICKS_PER_DAY
	current_tick += delta_ticks
	var new_day := current_tick / TICKS_PER_DAY
	var day_delta := new_day - old_day
	if _fallback_chronicle != null:
		_fallback_chronicle._tick = current_tick

	# Advance ONLY already-mounted sims (strictly preserves laziness!)
	for hub_id: String in mounted_ids():
		var sim: Object = _mounted[hub_id]
		match hub_id:
			"shipwreck_salvage":
				if day_delta > 0 and sim.has_method(&"advance_hull_decay_days"):
					sim.call(&"advance_hull_decay_days", day_delta)
				if sim.has_method(&"set_tick"):
					sim.call(&"set_tick", current_tick)
				stepped.append(hub_id)
			"underworld_heist", "caravanserai":
				if sim.has_method(&"set_tick"):
					sim.call(&"set_tick", current_tick)
				stepped.append(hub_id)
			_:
				sim.set(&"current_tick", current_tick)
				sim.set(&"current_day", new_day)
				stepped.append(hub_id)

	return {
		"delta_ticks": delta_ticks,
		"day_delta": day_delta,
		"current_tick": current_tick,
		"stepped": stepped,
	}


func system_snapshot(hub_id: String, player_slot: int, mount_if_needed: bool = false) -> Dictionary:
	if not is_valid_hub(hub_id):
		return {"id": hub_id, "category": "", "mounted": false, "slot_active": false, "metrics": {}}
	if mount_if_needed and not is_mounted(hub_id):
		ensure_system(hub_id, player_slot)
	if not is_mounted(hub_id):
		return {"id": hub_id, "category": category_for(hub_id), "mounted": false, "slot_active": false, "metrics": {}}

	var sim: Object = _mounted[hub_id]
	var active := _is_slot_active_in_sim(sim, player_slot)
	var metrics := _collect_metrics(hub_id, sim, player_slot, active)
	return {
		"id": hub_id,
		"category": category_for(hub_id),
		"mounted": true,
		"slot_active": active,
		"metrics": metrics,
	}


func all_summaries(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hub_id: String in HUB_IDS:
		out.append(system_snapshot(hub_id, player_slot, false))
	return out


func summary_for_slot(player_slot: int) -> Dictionary:
	var systems_map: Dictionary = {}
	var mounted_count := 0
	var engaged_count := 0
	for hub_id: String in HUB_IDS:
		var row := system_snapshot(hub_id, player_slot, false)
		systems_map[hub_id] = row
		if bool(row.get("mounted", false)):
			mounted_count += 1
			if bool(row.get("slot_active", false)):
				var m: Dictionary = row.get("metrics", {}) as Dictionary if row.get("metrics") is Dictionary else {}
				if int(m.get("command_seq", 0)) > 0:
					engaged_count += 1
	return {
		"player_slot": player_slot,
		"registered": has_slot(player_slot),
		"coin_cp": slot_coin_cp(player_slot),  # theme-lint: ok (slot balance key)
		"total_systems": HUB_IDS.size(),
		"mounted_count": mounted_count,
		"engaged_count": engaged_count,
		"mounted_ids": mounted_ids(),
		"systems": systems_map,
	}


# ==============================================================================
# Lossless `$i64` Persistence with Full Transactional Rollback
# ==============================================================================

func checksum_sha256() -> String:
	return String(to_dict().get("checksum_sha256", ""))


func state_hash() -> String:
	return checksum_sha256()


func to_dict() -> Dictionary:
	var prof_out: Dictionary = {}
	for sl: int in _sorted_int_keys(_slot_profiles):
		prof_out[str(sl)] = (_slot_profiles[sl] as Dictionary).duplicate(true)

	var sims_out: Dictionary = {}
	for hub_id: String in mounted_ids():
		var sim: Object = _mounted[hub_id]
		if sim != null and sim.has_method(&"export_state_dict"):
			sims_out[hub_id] = sim.call(&"export_state_dict")

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"slot_profiles": prof_out,
		"civic_martial": sims_out,
	}
	body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func from_dict(data: Variant) -> Dictionary:
	if not (data is Dictionary):
		return {"ok": false, "reason": "not_dictionary"}
	var d: Dictionary = (data as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "reason": "bad_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "reason": "bad_schema_version"}

	# Optional outer integrity check (always written by to_dict(); verified when present)
	if d.has("checksum_sha256"):
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String) or String(got_chk) == "":
			return {"ok": false, "reason": "bad_checksum_type"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "reason": "checksum_mismatch"}

	for ik: String in ["world_seed", "current_tick", "current_year"]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "reason": "invalid_header_field:%s" % ik}
	var new_seed := int(d["world_seed"])
	var new_tick := int(d["current_tick"])
	var new_year := int(d["current_year"])
	if new_tick < 0 or new_year < 1:
		return {"ok": false, "reason": "invalid_time_bounds"}

	var raw_profiles: Variant = d.get("slot_profiles", {})
	if not (raw_profiles is Dictionary):
		return {"ok": false, "reason": "invalid_slot_profiles"}
	var staged_profiles: Dictionary = {}
	for sk_v in (raw_profiles as Dictionary).keys():
		var sk := String(sk_v)
		if not sk.is_valid_int():
			return {"ok": false, "reason": "invalid_slot_key:%s" % sk}
		var sl := sk.to_int()
		if not is_valid_slot(sl):
			return {"ok": false, "reason": "slot_out_of_range:%d" % sl}
		var pv: Variant = (raw_profiles as Dictionary)[sk_v]
		if not (pv is Dictionary):
			return {"ok": false, "reason": "slot_profile_not_dict:%d" % sl}
		var pd: Dictionary = pv as Dictionary
		var pid_v: Variant = pd.get("person_id", 0)
		var coin_v: Variant = pd.get("coin_cp", 0)  # theme-lint: ok (slot balance key)
		var seq_v: Variant = pd.get("command_seq", 0)
		if (pid_v is bool) or not (pid_v is int):
			return {"ok": false, "reason": "invalid_person_id:%d" % sl}
		if (coin_v is bool) or not (coin_v is int) or int(coin_v) < 0:
			return {"ok": false, "reason": "invalid_coin_cp:%d" % sl}  # theme-lint: ok (error reason code)
		if (seq_v is bool) or not (seq_v is int) or int(seq_v) < 0:
			return {"ok": false, "reason": "invalid_command_seq:%d" % sl}
		staged_profiles[sl] = {
			"player_slot": sl,
			"person_id": int(pid_v),
			"display_name": String(pd.get("display_name", "Citizen_%d" % sl)),
			"coin_cp": int(coin_v),  # theme-lint: ok (slot balance key)
			"culture_id": String(pd.get("culture_id", "hearthfolk")),
			"command_seq": int(seq_v),
		}

	var raw_sims: Variant = d.get("civic_martial", {})
	if not (raw_sims is Dictionary):
		return {"ok": false, "reason": "invalid_civic_martial_table"}

	# Capture live snapshot reference so any mid-import failure leaves live state 100% atomic!
	var prior_seed := world_seed
	var prior_tick := current_tick
	var prior_year := current_year
	var prior_profiles := _slot_profiles
	var prior_mounted := _mounted
	var prior_fallback := _fallback_chronicle

	var staged_mounted: Dictionary = {}
	var hub_keys: Array[String] = []
	for k in (raw_sims as Dictionary).keys():
		hub_keys.append(String(k))
	hub_keys.sort()

	for hub_id: String in hub_keys:
		if not is_valid_hub(hub_id):
			return {"ok": false, "reason": "unknown_system:%s" % hub_id}
		var snap_v: Variant = (raw_sims as Dictionary)[hub_id]
		if not (snap_v is Dictionary):
			return {"ok": false, "reason": "system_snapshot_not_dict:%s" % hub_id}
		var fresh_sim := _instantiate_bare_with_params(hub_id, new_seed, new_tick, new_year)
		if fresh_sim == null or not fresh_sim.has_method(&"import_state_dict"):
			return {"ok": false, "reason": "system_instantiate_failed:%s" % hub_id}
		var imp_v: Variant = fresh_sim.call(&"import_state_dict", snap_v)
		if not (imp_v is Dictionary) or not bool((imp_v as Dictionary).get("ok", false)):
			var detail := String((imp_v as Dictionary).get("error", (imp_v as Dictionary).get("reason", "import_failed"))) if imp_v is Dictionary else "non_dict_result"
			# Explicit rollback guarantee (live fields were never overwritten)
			world_seed = prior_seed
			current_tick = prior_tick
			current_year = prior_year
			_slot_profiles = prior_profiles
			_mounted = prior_mounted
			_fallback_chronicle = prior_fallback
			return {"ok": false, "reason": "sim_import_failed:%s:%s" % [hub_id, detail]}
		staged_mounted[hub_id] = fresh_sim

	# Atomic commit after 100% validation & staging success
	world_seed = new_seed
	current_tick = new_tick
	current_year = new_year
	_slot_profiles = staged_profiles
	_mounted = staged_mounted
	_fallback_chronicle = null

	for hub_id: String in mounted_ids():
		_attach_live_hooks(hub_id, _mounted[hub_id])

	return {
		"ok": true,
		"mounted_count": _mounted.size(),
		"mounted_ids": mounted_ids(),
	}


# ==============================================================================
# Internal Per-System Adapters
# ==============================================================================

func _default_person_id(player_slot: int) -> int:
	return (0x4C << 56) | (RealmRng.draw_u64(world_seed, player_slot + 41, RealmRng.STREAM_SYS_ID_SALT, 1, 0) & 0x00FFFFFFFFFFFFFF)


func _register_slot_profile(
	player_slot: int,
	person_id: int,
	display_name: String,
	coin_cp: int,
	culture_id: String
) -> Dictionary:
	var prev: Dictionary = _slot_profiles.get(player_slot, {}) as Dictionary
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = String(prev.get("display_name", "Citizen_%d" % player_slot))
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = String(prev.get("culture_id", "hearthfolk"))
	var eff_pid := person_id if person_id != 0 else int(prev.get("person_id", _default_person_id(player_slot)))
	var prof := {
		"player_slot": player_slot,
		"person_id": eff_pid,
		"display_name": clean_name,
		"coin_cp": maxi(0, coin_cp),  # theme-lint: ok (slot balance key)
		"culture_id": clean_cult,
		"command_seq": int(prev.get("command_seq", 0)),
	}
	_slot_profiles[player_slot] = prof
	return prof


func _effective_chronicle() -> Object:
	if chronicle != null:
		return chronicle
	if _fallback_chronicle == null:
		_fallback_chronicle = _FallbackChronicle.new(world_seed, current_tick, current_year)
	return _fallback_chronicle


func _instantiate_bare(hub_id: String) -> Object:
	return _instantiate_bare_with_params(hub_id, world_seed, current_tick, current_year)


func _instantiate_bare_with_params(hub_id: String, p_seed: int, p_tick: int, p_year: int) -> Object:
	if not HUB_SCRIPTS.has(hub_id):
		return null
	var script_res: Variant = load(String(HUB_SCRIPTS[hub_id]))
	if script_res == null or not (script_res is GDScript):
		return null
	var derived_seed := p_seed ^ int(HUB_SALTS[hub_id])
	return (script_res as GDScript).new(derived_seed, p_tick, p_year)


func _attach_live_hooks(hub_id: String, sim: Object) -> void:
	if sim == null:
		return
	match hub_id:
		"archery_militia":  # theme-lint: ok (canonical civic_martial hub id)
			sim.call(&"attach_subsystems", notice_feed, item_ledger, null, weather_sim, null, null, null)
		"chivalric_order":  # theme-lint: ok (canonical civic_martial hub id)
			sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, null)
		"siege_fortification":  # theme-lint: ok (canonical civic_martial hub id)
			sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, weather_sim, null)
		"grand_tournament":  # theme-lint: ok (canonical civic_martial hub id)
			sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, null, weather_sim, null)
		"cadastral_domesday":
			var refs: Dictionary = {}
			if notice_feed != null:
				refs["notice_feed"] = notice_feed
			if item_ledger != null:
				refs["item_ledger"] = item_ledger
			if weather_sim != null:
				refs["weather_sim"] = weather_sim
			if not refs.is_empty():
				sim.call(&"attach_subsystems", refs)
		"underworld_heist", "canal_locks", "shipwreck_salvage":
			if notice_feed != null and sim.has_method(&"attach_notice_feed"):
				sim.call(&"attach_notice_feed", notice_feed)
			if item_ledger != null and sim.has_method(&"attach_item_ledger"):
				sim.call(&"attach_item_ledger", item_ledger)
			if weather_sim != null and sim.has_method(&"attach_weather_sim"):
				sim.call(&"attach_weather_sim", weather_sim)
		"caravanserai":
			sim.call(&"attach_subsystems", null, null, null, null, null, null, null, weather_sim, item_ledger, null, notice_feed)
		"wilderness_expedition":
			sim.call(&"attach_subsystems", notice_feed, item_ledger, weather_sim, null, null, null, null, null, null)
		"signal_relay":
			sim.call(&"attach_subsystems", notice_feed, item_ledger, weather_sim, null, null, null, null, null)
		"stone_bridge":
			sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, weather_sim, null)
		_:
			pass


func _bootstrap_world(hub_id: String, sim: Object) -> void:
	var eff_ch := _effective_chronicle()
	match hub_id:
		"cadastral_domesday":
			if sim.has_method(&"bind_chronicle"):
				sim.call(&"bind_chronicle", eff_ch)
		"caravanserai":
			if sim.has_method(&"bind_chronicle"):
				var adapter := _CaravanseraiChronicleAdapter.new(eff_ch, world_seed)
				sim.call(&"bind_chronicle", adapter)
		_:
			if sim.has_method(&"sync_from_chronicle"):
				sim.call(&"sync_from_chronicle", eff_ch)


func _is_slot_active_in_sim(sim: Object, player_slot: int) -> bool:
	if sim == null or not is_valid_slot(player_slot):
		return false
	if sim.has_method(&"is_slot_active"):
		return bool(sim.call(&"is_slot_active", player_slot))
	if sim.has_method(&"has_slot"):
		return bool(sim.call(&"has_slot", player_slot))
	return false


func _join_slot_in_sim(hub_id: String, sim: Object, prof: Dictionary) -> void:
	if sim == null or prof.is_empty():
		return
	var sl := int(prof["player_slot"])
	if _is_slot_active_in_sim(sim, sl):
		return
	var pid := int(prof["person_id"])
	var dname := String(prof["display_name"])
	var coin_amt := int(prof["coin_cp"])  # theme-lint: ok (slot balance key)
	var cult := String(prof["culture_id"])

	match hub_id:
		"archery_militia", "chivalric_order", "siege_fortification", "grand_tournament", "stone_bridge":  # theme-lint: ok (canonical civic_martial hub ids)
			sim.call(&"register_slot", sl, dname, cult, coin_amt, pid)
		"cadastral_domesday":
			sim.call(&"join_slot", sl, pid, dname, coin_amt, "Cadastral Surveyor", cult)
		"underworld_heist", "canal_locks", "caravanserai", "shipwreck_salvage":
			sim.call(&"join_slot", sl, pid, dname, coin_amt)
		"wilderness_expedition", "signal_relay":
			sim.call(&"join_slot", sl, pid, dname, coin_amt, cult)
		_:
			pass


func _collect_metrics(hub_id: String, sim: Object, player_slot: int, active: bool) -> Dictionary:
	var st: Dictionary = sim.call(&"get_slot_state", player_slot) as Dictionary if (active and sim.has_method(&"get_slot_state")) else {}
	var cmd_seq := int(st.get("command_seq", 0))
	if hub_id == "caravanserai" and active:
		cmd_seq = _count_caravanserai_slot_commands(sim, player_slot)
	var m: Dictionary = {
		"command_seq": cmd_seq,
		"funds_cp": int(st.get("coin_cp", 0)),  # theme-lint: ok (sim slot state field)
		"state_hash": String(sim.call(&"state_hash")) if sim.has_method(&"state_hash") else "",
	}
	match hub_id:
		"archery_militia":  # theme-lint: ok (canonical civic_martial hub id)
			m["shires_count"] = (sim.call(&"list_shire_ids") as Array).size()
			m["staves_count"] = (st.get("staves", []) as Array).size()
			var bows_v: Variant = st.get("bows", {})  # theme-lint: ok (ArcheryMilitiaSim slot field)
			m["bows_count"] = (bows_v as Dictionary).size() if bows_v is Dictionary else 0  # theme-lint: ok (ArcheryMilitiaSim metric)
			m["butts_attended"] = int(st.get("sunday_butts_attended", 0))
			m["ballistic_trials"] = int(st.get("ballistic_trials_run", 0))
			m["archery_skill_bp"] = int(st.get("archery_skill_bp", 0))  # theme-lint: ok (ArcheryMilitiaSim slot field)
		"chivalric_order":  # theme-lint: ok (canonical civic_martial hub id)
			m["commanderies_count"] = (sim.call(&"list_commandery_ids") as Array).size()
			m["rank_token"] = String(st.get("rank", "unsworn")).to_lower()
			m["drills_completed"] = int(st.get("drills_completed", 0))
			m["honor_bp"] = int(st.get("honor_bp", 0))
			m["vows_upheld"] = int(st.get("vows_upheld_total", 0))
			m["duels_won"] = int(st.get("duels_won", 0))
			m["dubbed"] = bool(st.get("dubbed", false))
		"siege_fortification":  # theme-lint: ok (canonical civic_martial hub id)
			m["fortresses_count"] = (sim.call(&"list_fortress_ids") as Array).size()  # theme-lint: ok (SiegeFortificationSim method)
			m["fortifications_upgraded"] = int(st.get("fortifications_upgraded", 0))
			m["mines_dug"] = int(st.get("mines_dug", 0))
			m["walls_breached"] = int(st.get("walls_breached", 0))
			m["licensed_kegs"] = int(st.get("licensed_magazine_kegs", 0))
		"grand_tournament":  # theme-lint: ok (canonical civic_martial hub id)
			m["venues_count"] = (sim.call(&"list_venue_ids") as Array).size()
			m["enrolled_venues_count"] = (st.get("enrolled_venues", []) as Array).size()
			m["joust_passes"] = int(st.get("joust_passes", 0))  # theme-lint: ok (GrandTournamentSim slot field)
			m["cheque_points"] = int(st.get("cheque_points_total", 0))
			m["champion_crowns"] = int(st.get("champion_crowns", 0))  # theme-lint: ok (GrandTournamentSim slot field)
		"cadastral_domesday":
			m["shires_count"] = (sim.call(&"list_shire_ids") as Array).size()
			m["parcels_count"] = (sim.call(&"list_parcel_ids") as Array).size()
			m["surveys_completed"] = int(st.get("surveys_completed", 0))
			m["domesday_enrollments"] = int(st.get("domesday_enrollments", 0))
			m["rogation_walks"] = int(st.get("rogation_walks_completed", 0))
		"underworld_heist":
			m["vaults_count"] = (sim.call(&"list_vault_ids") as Array).size()
			var cased_v: Variant = st.get("cased_vaults", {})
			m["cased_vaults_count"] = (cased_v as Dictionary).size() if cased_v is Dictionary else 0
			m["heists_completed"] = int(st.get("heists_completed", 0))
			m["smuggle_runs_clean"] = int(st.get("smuggle_runs_clean", 0))
			m["watch_heat_bps"] = int(st.get("watch_heat_bps", 0))
		"canal_locks":
			m["corridors_count"] = (sim.call(&"list_corridor_ids") as Array).size()
			m["lock_transits"] = int(st.get("lock_transits_completed", 0))
			m["tons_shipped"] = int(st.get("tons_shipped_total", 0))
			m["winter_ice_breaks"] = int(st.get("winter_ice_breaks", 0))
		"caravanserai":
			m["stations_count"] = (sim.call(&"list_stations") as Array).size()
			var cargo_units := 0
			var cargo_v: Variant = st.get("cargo", {})
			if cargo_v is Dictionary:
				for qty_v in (cargo_v as Dictionary).values():
					cargo_units += int(qty_v)
			m["cargo_units"] = cargo_units
			m["hawala_notes_count"] = (st.get("owned_hawala_ids", []) as Array).size()
			m["arbitrage_profit_cp"] = int(st.get("arbitrage_profit_cp", 0))
			m["waterskins"] = int(st.get("waterskins", 0))
		"wilderness_expedition":
			m["launch_towns_count"] = (sim.call(&"list_launch_town_ids") as Array).size()
			m["expeditions_count"] = (st.get("expedition_ids", []) as Array).size()
			m["depots_count"] = (st.get("depot_ids", []) as Array).size()
			m["discoveries_count"] = (st.get("discovery_ids", []) as Array).size()
			m["tiles_revealed"] = int(st.get("total_tiles_revealed", 0))
		"signal_relay":
			m["towers_count"] = (sim.call(&"list_tower_ids") as Array).size()
			m["beacons_lit"] = int(st.get("beacons_lit_verified", 0))
			m["pigeon_flights"] = int(st.get("pigeon_flights_completed", 0))
			m["semaphore_signals"] = int(st.get("semaphore_signals_sent", 0))
			m["ciphers_delivered"] = int(st.get("ciphers_delivered_intact", 0))
		"stone_bridge":
			m["bridges_count"] = (sim.call(&"list_bridge_ids") as Array).size()
			m["cofferdams_cured"] = int(st.get("cofferdams_cured", 0))
			m["arches_locked"] = int(st.get("arches_locked", 0))
			m["ice_jams_deflected"] = int(st.get("ice_jams_deflected", 0))
			m["chapels_endowed"] = int(st.get("chapels_endowed", 0))  # theme-lint: ok (StoneBridgeSim slot field)
		"shipwreck_salvage":
			m["wrecks_count"] = (sim.call(&"list_wreck_ids") as Array).size()
			m["charted_wrecks_count"] = (st.get("charted_wreck_ids", []) as Array).size()
			m["successful_dives"] = int(st.get("successful_dives", 0))
			m["pearl_baskets"] = int(st.get("pearl_baskets_harvested", 0))
			m["true_beacons_tended"] = int(st.get("true_beacons_tended", 0))
	return m


static func _count_caravanserai_slot_commands(sim: Object, player_slot: int) -> int:
	if sim == null:
		return 0
	var hist_v: Variant = sim.get(&"command_history")
	if not (hist_v is Array):
		return 0
	var count := 0
	for row_v in (hist_v as Array):
		if row_v is Dictionary:
			var row: Dictionary = row_v as Dictionary
			if int(row.get("slot_id", -1)) == player_slot and bool(row.get("ok", false)):
				count += 1
	return count


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out
