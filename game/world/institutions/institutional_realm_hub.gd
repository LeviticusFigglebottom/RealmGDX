class_name InstitutionalRealmHub
extends RefCounted
## Unified, lazy, strictly per-slot, deterministic facade over all 12 flagship Tier-2 M12
## institutional simulation engines.
##
## Design guarantees:
##   - Zero startup cost: institutions are instantiated ONLY on first `ensure_institution()`,
##     `execute_action()`, or `from_dict()` restore. Read-only summaries on unmounted halls
##     never trigger instantiation.
##   - MULTIPLAYER_READY: strictly keyed by `player_slot` (0..254); zero player singletons;
##     zero Nodes; zero raw engine RNG (`randf`/`randi`).
##   - Deterministic derived seeds (`world_seed ^ SALT`) per institution and lossless `$i64`
##     persistence (`to_dict()` / `from_dict()`) with full transactional rollback on corrupt
##     snapshots.

const SCHEMA_FORMAT := "realm-institutional-hub/1"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

const INSTITUTION_IDS: Array[String] = [
	"royal_mint",  # theme-lint: ok (canonical institution id)
	"craft_guild",  # theme-lint: ok (canonical institution id)
	"market_auction",
	"plague_medicine",
	"intrigue",
	"noble_dynasty",  # theme-lint: ok (canonical institution id)
	"royal_assize",  # theme-lint: ok (canonical institution id)
	"arcane_academy",
	"cathedral",  # theme-lint: ok (canonical institution id)
	"troupe",
	"rumour_contracts",
	"university",
]

const INSTITUTION_SCRIPTS := {
	"royal_mint": "res://economy/mint/royal_mint_sim.gd",  # theme-lint: ok (canonical institution id)
	"craft_guild": "res://crafting/guilds/craft_guild_sim.gd",  # theme-lint: ok (canonical institution id)
	"market_auction": "res://travel/auctions/market_auction_sim.gd",
	"plague_medicine": "res://people/medicine/plague_medicine_sim.gd",
	"intrigue": "res://people/intrigue/intrigue_network_sim.gd",
	"noble_dynasty": "res://politics/dynasties/noble_dynasty_sim.gd",  # theme-lint: ok (canonical institution id)
	"royal_assize": "res://politics/judiciary/royal_assize_sim.gd",  # theme-lint: ok (canonical institution id)
	"arcane_academy": "res://magic/academy/arcane_academy_sim.gd",
	"cathedral": "res://world/cathedrals/cathedral_megaproject_sim.gd",  # theme-lint: ok (canonical institution id)
	"troupe": "res://world/troupes/travelling_troupe_sim.gd",
	"rumour_contracts": "res://quests/emergent/rumour_contract_engine.gd",
	"university": "res://world/universities/university_scholastic_sim.gd",
}

const INSTITUTION_SALTS := {
	"royal_mint": 0x1A2B3C4D5E6F0101,  # theme-lint: ok (canonical institution id)
	"craft_guild": 0x2B3C4D5E6F700203,  # theme-lint: ok (canonical institution id)
	"market_auction": 0x3C4D5E6F70810305,
	"plague_medicine": 0x4D5E6F7081920407,
	"intrigue": 0x5E6F708192A30509,
	"noble_dynasty": 0x6F708192A3B4060B,  # theme-lint: ok (canonical institution id)
	"royal_assize": 0x708192A3B4C5070D,  # theme-lint: ok (canonical institution id)
	"arcane_academy": 0x1192A3B4C5D6080F,
	"cathedral": 0x22A3B4C5D6E70911,  # theme-lint: ok (canonical institution id)
	"troupe": 0x33B4C5D6E7F80A13,
	"rumour_contracts": 0x44C5D6E7F8090B15,
	"university": 0x55D6E7F8091A0C17,
}

## Canonical primary action ops per institution (mirrors each sim's registered CommandOps).
const INSTITUTION_VERBS := {
	"royal_mint": ["mint_strike_coinage", "mint_debase_or_recoin", "cambist_exchange"],  # theme-lint: ok (canonical CommandOps ids)
	"craft_guild": ["guild_enroll_apprentice", "guild_complete_task", "guild_lobby_charter"],  # theme-lint: ok (canonical CommandOps ids)
	"market_auction": ["cartel_action", "futures_open_contract", "auction_place_bid"],
	"plague_medicine": ["medicine_upgrade_sanitation", "medicine_set_quarantine", "medicine_compound_theriac"],
	"intrigue": ["intrigue_plant_agent", "intrigue_gather_intel", "intrigue_counter_sweep"],
	"noble_dynasty": ["dynasty_set_succession_law", "dynasty_broker_marriage", "dynasty_hold_coronation"],  # theme-lint: ok (canonical institution id)
	"royal_assize": ["assize_open_case", "assize_present_evidence", "assize_jury_action"],  # theme-lint: ok (canonical institution id)
	"arcane_academy": ["academy_defend_thesis", "academy_cast_city_ward", "academy_cast_thermal_rite"],
	"cathedral": ["cathedral_charter_project", "cathedral_quarry_ashlar", "cathedral_advance_masonry"],  # theme-lint: ok (canonical CommandOps ids)
	"troupe": ["troupe_charter_company", "troupe_compose_script", "troupe_stage_performance"],  # theme-lint: ok (canonical CommandOps ids)
	"rumour_contracts": ["emergent_accept_contract", "emergent_investigate_clue", "emergent_claim_bounty"],
	"university": ["univ_matriculate_and_study", "univ_hold_disputation", "univ_anatomical_demo"],
}

var world_seed: int = 1
var current_tick: int = 1440
var current_year: int = 100

var _guild_day_accum: int = 0
var _assize_day_accum: int = 0

## Registered per-slot metadata (`int player_slot -> Dictionary`) so lazily mounted sims auto-join.
var _slot_profiles: Dictionary = {}
## Mounted institutional sim instances (`String inst_id -> Object`), strictly populated on demand.
var _mounted: Dictionary = {}

## Optional non-owning live world references attached by the host session.
var chronicle: Object = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var weather_sim: WeatherClimateSim = null
var _config_overrides: Dictionary = {}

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
			{"id": 301, "name": "Valenmere League", "alive": true, "leader": 9001, "leader_name": "Aldous Vane", "capital": 4001, "wars": 1, "settlements": 2},
			{"id": 302, "name": "Oakhaven Marches", "alive": true, "leader": 9002, "leader_name": "Maren Thorne", "capital": 4003, "wars": 0, "settlements": 1},
			{"id": 303, "name": "Ashwick Reach", "alive": true, "leader": 9003, "leader_name": "Corin Halstead", "capital": 4004, "wars": 0, "settlements": 1},
		]
		_settlements = [
			{"id": 4001, "name": "Harrow Ford", "owner": 301, "tier": 3, "population": 1920, "x": 1600, "z": 1600, "unrest": 0.22, "prosperity": 0.68, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 3},
			{"id": 4002, "name": "Oakhaven", "owner": 301, "tier": 2, "population": 1480, "x": 6400, "z": 2400, "unrest": 0.18, "prosperity": 0.62, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 2},
			{"id": 4003, "name": "Saltmere", "owner": 302, "tier": 2, "population": 1610, "x": 11200, "z": 4800, "unrest": 0.28, "prosperity": 0.59, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 2},
			{"id": 4004, "name": "Cindercrest", "owner": 303, "tier": 2, "population": 1340, "x": 15200, "z": 7200, "unrest": 0.31, "prosperity": 0.54, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 1},
		]
		# 8-axis traits: [bold, kind, honest, greedy, pious, ambitious, loyal, hot]
		# Includes both recruitable (low honest/loyal, high greedy/ambitious) and incorruptible notables.
		var specs := [
			[9001, "Aldous Vane", "steward", 4001, 301, 44, [20, 10, -35, 65, -10, 55, -25, 15]],
			[9002, "Maren Thorne", "warden", 4003, 302, 39, [35, 25, 70, -20, 30, 10, 75, -10]],
			[9003, "Corin Halstead", "factor", 4004, 303, 41, [15, -10, -40, 70, -15, 60, -30, 20]],
			[9004, "Sybilla Finch", "artisan", 4001, 301, 34, [10, 30, -20, 50, 0, 45, -15, 5]],
			[9005, "Oswin Mercer", "factor", 4002, 301, 47, [-5, 5, -30, 60, -5, 50, -20, 10]],
			[9006, "Tamsin Rook", "elder", 4002, 301, 52, [25, 40, 60, -15, 45, 5, 65, -20]],
			[9007, "Gareth Bramble", "warden", 4003, 302, 37, [40, -15, -25, 55, -10, 48, -18, 30]],
			[9008, "Isolde Fenwick", "scholar", 4004, 303, 31, [10, 35, 55, -10, 25, 20, 55, -15]],
			[9009, "Cedric Hallow", "steward", 4001, 301, 49, [5, -5, -45, 72, -20, 62, -35, 18]],
			[9010, "Beatrix Croft", "artisan", 4002, 301, 29, [18, 22, -15, 48, 5, 42, -10, 8]],
			[9011, "Fulk Redmayne", "factor", 4003, 302, 43, [30, -20, -38, 68, -12, 58, -28, 25]],
			[9012, "Edith Marsh", "elder", 4004, 303, 55, [12, 45, 62, -25, 50, 0, 68, -25]],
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
				"liege": int(row[4]),  # theme-lint: ok (Chronicle notable schema field)
				"age": int(row[5]),
				"traits": t_arr,
			})
		_events = [
			{"id": 81001, "tick": maxi(1, _tick - 720), "place": 4001, "text": "Disputed toll receipts stirred unrest along the Harrow Ford road."},
			{"id": 81002, "tick": maxi(1, _tick - 480), "place": 4002, "text": "A supply convoy arrived short of timber crates near Oakhaven."},
			{"id": 81003, "tick": maxi(1, _tick - 240), "place": 4003, "text": "Harbour wardens questioned unmarked brine casks at Saltmere."},
			{"id": 81004, "tick": maxi(1, _tick - 120), "place": 4004, "text": "Border scouts tracked prowling wolves above Cindercrest ridge."},
		]

	func get_seed() -> int:
		return _seed

	func get_tick() -> int:
		return _tick

	func get_year() -> int:
		return _year

	func state_hash() -> String:
		return RealmRng.hash_variant({"seed": _seed, "tick": _tick, "year": _year, "setls": _settlements.size()})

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


# ==============================================================================
# Lifecycle & Live Attachments
# ==============================================================================

func _init(p_world_seed: int = 1, p_tick: int = 1440, p_year: int = 100) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)


func attach_chronicle(p_chronicle: Object) -> void:
	chronicle = p_chronicle


func attach_notice_feed(p_feed: NoticeFeed) -> void:
	notice_feed = p_feed
	for inst_id: String in mounted_ids():
		_attach_live_hooks(inst_id, _mounted[inst_id])


func attach_item_ledger(p_ledger: ItemLedger) -> void:
	item_ledger = p_ledger
	for inst_id: String in mounted_ids():
		_attach_live_hooks(inst_id, _mounted[inst_id])


func attach_weather_sim(p_weather: WeatherClimateSim) -> void:
	weather_sim = p_weather
	for inst_id: String in mounted_ids():
		_attach_live_hooks(inst_id, _mounted[inst_id])


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	_config_overrides = overrides.duplicate(true)
	for inst_id: String in mounted_ids():
		var sim: Object = _mounted[inst_id]
		if sim != null and sim.has_method(&"apply_knobs"):
			sim.call(&"apply_knobs", _config_overrides)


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

static func is_valid_institution(inst_id: String) -> bool:
	return INSTITUTION_SCRIPTS.has(inst_id)


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func verbs_for(inst_id: String) -> Array[String]:
	var out: Array[String] = []
	if INSTITUTION_VERBS.has(inst_id):
		for v in (INSTITUTION_VERBS[inst_id] as Array):
			out.append(String(v))
	return out


func is_mounted(inst_id: String) -> bool:
	return _mounted.has(inst_id) and _mounted[inst_id] != null


func mounted_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _mounted.keys():
		if _mounted[k] != null:
			out.append(String(k))
	out.sort()
	return out


func slot_profile(player_slot: int) -> Dictionary:
	if not _slot_profiles.has(player_slot):
		return {}
	return (_slot_profiles[player_slot] as Dictionary).duplicate(true)


func slot_coin_cp(player_slot: int) -> int:
	if not _slot_profiles.has(player_slot):
		return 0
	return int((_slot_profiles[player_slot] as Dictionary).get("coin_cp", 0))  # theme-lint: ok (slot balance key)


func ensure_institution(
	inst_id: String,
	player_slot: int = -1,
	display_name: String = "",
	coin_cp: int = 1000,
	culture_id: String = "hearthfolk"
) -> Object:
	if not is_valid_institution(inst_id):
		return null

	if is_valid_slot(player_slot) and not _slot_profiles.has(player_slot):
		_register_slot_profile(player_slot, _default_person_id(player_slot), display_name, maxi(0, coin_cp), culture_id)

	var sim: Object = _mounted.get(inst_id, null)
	if sim == null:
		sim = _instantiate_bare(inst_id)
		if sim == null:
			return null
		_attach_live_hooks(inst_id, sim)
		if not _config_overrides.is_empty() and sim.has_method(&"apply_knobs"):
			sim.call(&"apply_knobs", _config_overrides)
		_bootstrap_world(inst_id, sim)
		_mounted[inst_id] = sim
		# Auto-join all registered slots in sorted order for strict determinism
		for sl: int in _sorted_int_keys(_slot_profiles):
			_join_slot_in_sim(inst_id, sim, _slot_profiles[sl] as Dictionary)
	elif is_valid_slot(player_slot):
		_join_slot_in_sim(inst_id, sim, _slot_profiles[player_slot] as Dictionary)

	return sim


func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	coin_cp: int = 1000,
	culture_id: String = "hearthfolk"
) -> void:
	if not is_valid_slot(player_slot) or coin_cp < 0:
		return
	var prof := _register_slot_profile(player_slot, person_id, display_name, coin_cp, culture_id)
	# Join into ONLY currently mounted institutions (strictly preserves laziness!)
	for inst_id: String in mounted_ids():
		_join_slot_in_sim(inst_id, _mounted[inst_id], prof)


func execute_action(
	player_slot: int,
	inst_id: String,
	op: StringName,
	args: Dictionary = {}
) -> Dictionary:
	var op_str := String(op)
	if not is_valid_institution(inst_id):
		return {"ok": false, "institution": inst_id, "op": op_str, "result": {}, "error": "unknown_institution"}
	if not is_valid_slot(player_slot):
		return {"ok": false, "institution": inst_id, "op": op_str, "result": {}, "error": "invalid_player_slot"}

	var sim := ensure_institution(inst_id, player_slot)
	if sim == null:
		return {"ok": false, "institution": inst_id, "op": op_str, "result": {}, "error": "institution_mount_failed"}

	var prof: Dictionary = _slot_profiles[player_slot]
	var next_seq := int(prof.get("command_seq", 0)) + 1
	var raw_v: Variant = null

	match inst_id:
		"rumour_contracts":
			var cmd := GameCommand.make(int(prof["person_id"]), op, args, player_slot, next_seq)
			raw_v = sim.call(&"execute_command", cmd, item_ledger, _effective_chronicle())
		"royal_mint":  # theme-lint: ok (canonical institution id)
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger)
		"craft_guild":  # theme-lint: ok (canonical institution id)
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger)
		"plague_medicine":
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger)
		_:
			if sim.has_method(&"submit_command"):
				raw_v = sim.call(&"submit_command", player_slot, op, args)
			elif sim.has_method(&"execute_command"):
				var fallback_cmd := GameCommand.make(int(prof["person_id"]), op, args, player_slot, next_seq)
				raw_v = sim.call(&"execute_command", fallback_cmd)
			else:
				return {"ok": false, "institution": inst_id, "op": op_str, "result": {}, "error": "unsupported_dispatch"}

	var res: Dictionary = raw_v as Dictionary if raw_v is Dictionary else {}
	var ok := bool(res.get("ok", false))
	var err := ""
	if ok:
		prof["command_seq"] = next_seq
	else:
		err = String(res.get("error", res.get("reason", "action_failed")))

	return {
		"ok": ok,
		"institution": inst_id,
		"op": op_str,
		"result": res,
		"error": err,
	}


@warning_ignore("integer_division")
func advance_days(days: int, p_weather_sim: Object = null, p_ledger: Object = null) -> Dictionary:
	var stepped: Array[String] = []
	if days <= 0:
		return {"days": 0, "stepped": stepped}

	current_tick += days * TICKS_PER_DAY
	var eff_weather: WeatherClimateSim = p_weather_sim as WeatherClimateSim if p_weather_sim is WeatherClimateSim else weather_sim
	var eff_ledger: ItemLedger = p_ledger as ItemLedger if p_ledger is ItemLedger else item_ledger

	for inst_id: String in mounted_ids():
		var sim: Object = _mounted[inst_id]
		match inst_id:
			"craft_guild":  # theme-lint: ok (canonical institution id)
				_guild_day_accum += days
				var weeks := mini(52, _guild_day_accum / 7)
				if weeks > 0:
					_guild_day_accum -= weeks * 7
					sim.call(&"advance_weeks", weeks)
					stepped.append(inst_id)
			"market_auction":
				sim.call(&"advance_days", days)
				stepped.append(inst_id)
			"plague_medicine":
				sim.call(&"step_epidemic_days", days, eff_weather, eff_ledger)
				stepped.append(inst_id)
			"intrigue":
				sim.call(&"advance_days", days)
				stepped.append(inst_id)
			"royal_assize":  # theme-lint: ok (canonical institution id)
				_assize_day_accum += days
				var steps := _assize_day_accum / 14
				if steps > 0:
					_assize_day_accum -= steps * 14
					sim.call(&"advance_assize_circuit", steps)
					stepped.append(inst_id)
			"arcane_academy":
				sim.call(&"advance_days", days, false)
				stepped.append(inst_id)
			"rumour_contracts":
				sim.call(&"advance_world_days", days)
				stepped.append(inst_id)
			_:
				pass

	return {
		"days": days,
		"stepped": stepped,
	}


func institution_snapshot(inst_id: String, player_slot: int, mount_if_needed: bool = false) -> Dictionary:
	if not is_valid_institution(inst_id):
		return {"id": inst_id, "mounted": false, "slot_active": false, "metrics": {}}
	if mount_if_needed and not is_mounted(inst_id):
		ensure_institution(inst_id, player_slot)
	if not is_mounted(inst_id):
		return {"id": inst_id, "mounted": false, "slot_active": false, "metrics": {}}

	var sim: Object = _mounted[inst_id]
	var active := _is_slot_active_in_sim(inst_id, sim, player_slot)
	var metrics := _collect_metrics(inst_id, sim, player_slot, active)
	return {
		"id": inst_id,
		"mounted": true,
		"slot_active": active,
		"metrics": metrics,
	}


func all_summaries(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for inst_id: String in INSTITUTION_IDS:
		out.append(institution_snapshot(inst_id, player_slot, false))
	return out


# ==============================================================================
# Lossless `$i64` Persistence with Full Transactional Rollback
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func to_dict() -> Dictionary:
	var prof_out: Dictionary = {}
	for sl: int in _sorted_int_keys(_slot_profiles):
		prof_out[str(sl)] = (_slot_profiles[sl] as Dictionary).duplicate(true)

	var inst_out: Dictionary = {}
	for inst_id: String in mounted_ids():
		var sim: Object = _mounted[inst_id]
		if sim != null and sim.has_method(&"export_state_dict"):
			inst_out[inst_id] = sim.call(&"export_state_dict")

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"tick": current_tick,
		"year": current_year,
		"guild_day_accum": _guild_day_accum,  # theme-lint: ok (save field)
		"assize_day_accum": _assize_day_accum,
		"slot_profiles": prof_out,
		"institutions": inst_out,
	}
	body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func from_dict(raw: Variant) -> bool:
	if not (raw is Dictionary):
		return false
	var d: Dictionary = (raw as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return false
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return false

	# Optional outer integrity check (always written by to_dict(); verified when present)
	if d.has("checksum_sha256"):
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String) or String(got_chk) == "":
			return false
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return false

	for ik: String in ["world_seed", "tick", "year"]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return false
	var new_seed := int(d["world_seed"])
	var new_tick := int(d["tick"])
	var new_year := int(d["year"])
	if new_tick < 0 or new_year < 1:
		return false

	var g_acc_v: Variant = d.get("guild_day_accum", 0)  # theme-lint: ok (save field)
	var a_acc_v: Variant = d.get("assize_day_accum", 0)
	if (g_acc_v is bool) or not (g_acc_v is int) or int(g_acc_v) < 0:
		return false
	if (a_acc_v is bool) or not (a_acc_v is int) or int(a_acc_v) < 0:
		return false

	var raw_profiles: Variant = d.get("slot_profiles", {})
	if not (raw_profiles is Dictionary):
		return false
	var staged_profiles: Dictionary = {}
	for sk_v in (raw_profiles as Dictionary).keys():
		var sk := String(sk_v)
		if not sk.is_valid_int():
			return false
		var sl := sk.to_int()
		if not is_valid_slot(sl):
			return false
		var pv: Variant = (raw_profiles as Dictionary)[sk_v]
		if not (pv is Dictionary):
			return false
		var pd: Dictionary = pv as Dictionary
		var pid_v: Variant = pd.get("person_id", 0)
		var coin_v: Variant = pd.get("coin_cp", 0)  # theme-lint: ok (slot balance key)
		var seq_v: Variant = pd.get("command_seq", 0)
		if (pid_v is bool) or not (pid_v is int):
			return false
		if (coin_v is bool) or not (coin_v is int) or int(coin_v) < 0:
			return false
		if (seq_v is bool) or not (seq_v is int) or int(seq_v) < 0:
			return false
		staged_profiles[sl] = {
			"player_slot": sl,
			"person_id": int(pid_v),
			"display_name": String(pd.get("display_name", "Citizen_%d" % sl)),
			"coin_cp": int(coin_v),  # theme-lint: ok (slot balance key)
			"culture_id": String(pd.get("culture_id", "hearthfolk")),
			"command_seq": int(seq_v),
		}

	var raw_insts: Variant = d.get("institutions", {})
	if not (raw_insts is Dictionary):
		return false

	# Stage every mounted institution into fresh instances BEFORE touching live state.
	# If ANY institution fails validation or import_state_dict(), live state remains 100% untouched!
	var staged_mounted: Dictionary = {}
	var inst_keys: Array[String] = []
	for k in (raw_insts as Dictionary).keys():
		inst_keys.append(String(k))
	inst_keys.sort()

	for inst_id: String in inst_keys:
		if not is_valid_institution(inst_id):
			return false
		var snap_v: Variant = (raw_insts as Dictionary)[inst_id]
		if not (snap_v is Dictionary):
			return false
		var fresh_sim := _instantiate_bare_with_params(inst_id, new_seed, new_tick, new_year)
		if fresh_sim == null or not fresh_sim.has_method(&"import_state_dict"):
			return false
		var imp_v: Variant = fresh_sim.call(&"import_state_dict", snap_v)
		if not (imp_v is Dictionary) or not bool((imp_v as Dictionary).get("ok", false)):
			return false
		staged_mounted[inst_id] = fresh_sim

	# Atomic commit after 100% validation & staging success
	world_seed = new_seed
	current_tick = new_tick
	current_year = new_year
	_guild_day_accum = int(g_acc_v)
	_assize_day_accum = int(a_acc_v)
	_slot_profiles = staged_profiles
	_mounted = staged_mounted
	_fallback_chronicle = null

	for inst_id: String in mounted_ids():
		_attach_live_hooks(inst_id, _mounted[inst_id])
	return true


# ==============================================================================
# Internal Per-Institution Adapters
# ==============================================================================

func _default_person_id(player_slot: int) -> int:
	return (0x4A << 56) | (RealmRng.draw_u64(world_seed, player_slot + 17, RealmRng.STREAM_SYS_ID_SALT, 1, 0) & 0x00FFFFFFFFFFFFFF)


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


func _instantiate_bare(inst_id: String) -> Object:
	return _instantiate_bare_with_params(inst_id, world_seed, current_tick, current_year)


func _instantiate_bare_with_params(inst_id: String, p_seed: int, p_tick: int, p_year: int) -> Object:
	if not INSTITUTION_SCRIPTS.has(inst_id):
		return null
	var script_res: Variant = load(String(INSTITUTION_SCRIPTS[inst_id]))
	if script_res == null or not (script_res is GDScript):
		return null
	var derived_seed := p_seed ^ int(INSTITUTION_SALTS[inst_id])
	if inst_id == "rumour_contracts":
		return (script_res as GDScript).new(derived_seed, p_tick)
	return (script_res as GDScript).new(derived_seed, p_tick, p_year)


func _attach_live_hooks(inst_id: String, sim: Object) -> void:
	if sim == null:
		return
	if notice_feed != null and sim.has_method(&"attach_notice_feed"):
		sim.call(&"attach_notice_feed", notice_feed)
	if item_ledger != null and sim.has_method(&"attach_item_ledger"):
		sim.call(&"attach_item_ledger", item_ledger)
	if weather_sim != null and sim.has_method(&"attach_weather_sim"):
		sim.call(&"attach_weather_sim", weather_sim)
	match inst_id:
		"cathedral":  # theme-lint: ok (canonical institution id)
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", weather_sim, null, null, notice_feed, item_ledger, null)
		"troupe":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, weather_sim, null, null)
		"university":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null)
		_:
			pass


func _bootstrap_world(inst_id: String, sim: Object) -> void:
	var eff_ch := _effective_chronicle()
	match inst_id:
		"royal_mint":  # theme-lint: ok (canonical institution id)
			sim.call(&"bind_chronicle", eff_ch)
		"craft_guild":  # theme-lint: ok (canonical institution id)
			sim.call(&"anchor_guilds_to_chronicle", eff_ch)  # theme-lint: ok (CraftGuildSim method name)
		"market_auction":
			sim.call(&"sync_from_chronicle", eff_ch)
		"plague_medicine":
			sim.call(&"bind_trade_network", eff_ch)
		"intrigue":
			sim.call(&"sync_from_chronicle", eff_ch)
		"noble_dynasty":  # theme-lint: ok (canonical institution id)
			sim.call(&"sync_from_chronicle", eff_ch)
		"rumour_contracts":
			sim.call(&"synthesize_from_chronicle", eff_ch)
		"royal_assize":  # theme-lint: ok (canonical institution id)
			if chronicle != null:
				sim.call(&"bind_chronicle", chronicle)
		"arcane_academy", "cathedral", "troupe", "university":  # theme-lint: ok (canonical institution id)
			if chronicle != null:
				sim.call(&"sync_from_chronicle", chronicle)
		_:
			pass


func _is_slot_active_in_sim(inst_id: String, sim: Object, player_slot: int) -> bool:
	if sim == null or not is_valid_slot(player_slot):
		return false
	if sim.has_method(&"is_slot_active"):
		return bool(sim.call(&"is_slot_active", player_slot))
	if sim.has_method(&"has_slot"):
		return bool(sim.call(&"has_slot", player_slot))
	return false


func _join_slot_in_sim(inst_id: String, sim: Object, prof: Dictionary) -> void:
	if sim == null or prof.is_empty():
		return
	var sl := int(prof["player_slot"])
	if _is_slot_active_in_sim(inst_id, sim, sl):
		return
	var pid := int(prof["person_id"])
	var dname := String(prof["display_name"])
	var coin_amt := int(prof["coin_cp"])  # theme-lint: ok (slot balance key)
	var cult := String(prof["culture_id"])

	match inst_id:
		"royal_mint", "craft_guild", "plague_medicine", "noble_dynasty", "troupe":  # theme-lint: ok (canonical institution ids)
			sim.call(&"join_slot", sl, pid, dname, coin_amt, cult)
		"market_auction", "intrigue":
			var home_sid := 0
			if sim.has_method(&"list_settlement_ids"):
				var sids: Array = sim.call(&"list_settlement_ids")
				if not sids.is_empty():
					home_sid = int(sids[0])
			sim.call(&"join_slot", sl, pid, dname, home_sid, coin_amt, cult)
		"royal_assize":  # theme-lint: ok (canonical institution id)
			sim.call(&"join_slot", sl, pid, dname, coin_amt, "Advocate", cult)
		"rumour_contracts":
			sim.call(&"join_slot", sl, pid, dname, coin_amt)
		"arcane_academy":
			sim.call(&"register_slot", sl, dname, "", coin_amt, pid)
		"cathedral", "university":  # theme-lint: ok (canonical institution id)
			sim.call(&"register_slot", sl, dname, cult, coin_amt, pid)
		_:
			pass


func _collect_metrics(inst_id: String, sim: Object, player_slot: int, active: bool) -> Dictionary:
	var st: Dictionary = sim.call(&"get_slot_state", player_slot) as Dictionary if (active and sim.has_method(&"get_slot_state")) else {}
	var m: Dictionary = {
		"command_seq": int(st.get("command_seq", 0)),
		"funds_cp": int(st.get("coin_cp", st.get("treasury_cp", 0))),  # theme-lint: ok (sim slot state field)
		"state_hash": String(sim.call(&"state_hash")) if sim.has_method(&"state_hash") else "",
	}
	match inst_id:
		"royal_mint":  # theme-lint: ok (canonical institution id)
			var cur_ids: Array = sim.call(&"list_currency_ids")
			m["currencies_count"] = cur_ids.size()
			m["coins_struck_total"] = int(st.get("coins_struck_total", 0))  # theme-lint: ok (RoyalMintSim field)
			m["bullion_bars_stock"] = int(st.get("bullion_bars_stock", 0))
			m["pyx_passed_count"] = int(st.get("pyx_passed_count", 0))
			m["fx_trades_count"] = int(st.get("fx_trades_count", 0))
		"craft_guild":  # theme-lint: ok (canonical institution id)
			var g_ids: Array = sim.call(&"list_guild_ids")  # theme-lint: ok (CraftGuildSim method name)
			var mems: Dictionary = st.get("memberships", {}) as Dictionary if st.get("memberships") is Dictionary else {}
			var hi_rank := 0
			for mv in mems.values():
				if mv is Dictionary:
					hi_rank = maxi(hi_rank, int((mv as Dictionary).get("rank", 0)))
			m["guilds_count"] = g_ids.size()  # theme-lint: ok (CraftGuildSim metric)
			m["memberships_count"] = mems.size()
			m["highest_rank"] = hi_rank
			m["hallmarks_count"] = (st.get("hallmark_ids", []) as Array).size()
		"market_auction":
			m["cartels_count"] = (sim.call(&"list_cartel_ids") as Array).size()
			m["lots_count"] = (sim.call(&"list_lot_ids") as Array).size()
			m["lots_won"] = int(st.get("lots_won", 0))
			m["cartel_memberships_count"] = (st.get("cartel_memberships", []) as Array).size()
			m["futures_pnl_cp"] = int(st.get("futures_realized_pnl_cp", 0))
		"plague_medicine":
			var tids: Array = sim.call(&"list_town_ids")
			var outbreaks := 0
			for tid_v in tids:
				var td: Dictionary = sim.call(&"get_town", int(tid_v))
				if bool(td.get("outbreak_active", false)):
					outbreaks += 1
			m["towns_count"] = tids.size()
			m["active_outbreaks"] = outbreaks
			m["sanitation_spent_cp"] = int(st.get("sanitation_spent_cp", 0))
			m["genuine_theriac_batches"] = int(st.get("genuine_theriac_batches", 0))
		"intrigue":
			m["notables_count"] = (sim.call(&"list_notable_ids") as Array).size()
			m["agents_count"] = (st.get("agent_ids", []) as Array).size()
			m["dossiers_count"] = (st.get("dossier_ids", []) as Array).size()
			m["spy_heat_bps"] = int(st.get("spy_heat_bps", 0))
			m["scandals_exposed"] = int(st.get("scandals_exposed", 0))
		"noble_dynasty":  # theme-lint: ok (canonical institution id)
			m["realms_count"] = (sim.call(&"list_realm_ids") as Array).size()
			m["houses_count"] = (sim.call(&"list_house_ids") as Array).size()
			m["marriages_brokered"] = int(st.get("marriages_brokered", 0))
			m["coronations_held"] = int(st.get("coronations_held", 0))
		"royal_assize":  # theme-lint: ok (canonical institution id)
			m["active_settlement_id"] = int(sim.get(&"active_settlement_id"))
			m["current_season"] = String(sim.get(&"current_season")).to_lower()
			m["cases_opened"] = int(st.get("cases_opened", 0))
			m["acquittals_won"] = int(st.get("acquittals_won", 0))
			m["legal_standing_bp"] = int(st.get("legal_standing_bp", 0))
		"arcane_academy":
			m["colleges_count"] = (sim.call(&"list_colleges") as Array).size()
			m["ley_nodes_count"] = (sim.call(&"list_ley_nodes") as Array).size()
			m["rank_token"] = String(st.get("rank_name", "INITIATE")).to_lower()
			m["mastery_points"] = int(st.get("mastery_points", 0))
			m["theses_count"] = (st.get("theses_defended", []) as Array).size()
		"cathedral":  # theme-lint: ok (canonical institution id)
			m["cathedrals_count"] = (sim.call(&"list_cathedral_ids") as Array).size()  # theme-lint: ok (CathedralMegaprojectSim metric)
			m["owned_cathedrals_count"] = (st.get("cathedral_ids", []) as Array).size()  # theme-lint: ok (CathedralMegaprojectSim metric)
			m["blocks_quarried"] = int(st.get("blocks_quarried", 0))
			m["wonders_consecrated"] = int(st.get("wonders_consecrated", 0))
			m["wonder_prestige_bp"] = int(st.get("wonder_prestige_bp", 0))
		"troupe":
			m["troupes_count"] = (st.get("troupe_ids", []) as Array).size()
			m["performances_staged"] = int(st.get("performances_staged", 0))
			m["fame_bp"] = int(st.get("royal_fame_bp", 0))  # theme-lint: ok (TravellingTroupeSim field)
			m["box_office_earned_cp"] = int(st.get("box_office_earned_cp", 0))
		"rumour_contracts":
			m["open_contracts_count"] = (sim.call(&"list_contracts", "open") as Array).size()
			m["accepted_count"] = (st.get("accepted_contract_ids", []) as Array).size()
			m["resolved_count"] = (st.get("resolved_contract_ids", []) as Array).size()
			m["bounty_coin_earned_cp"] = int(st.get("bounty_coin_earned_cp", 0))  # theme-lint: ok (RumourContractEngine field)
		"university":
			m["universities_count"] = (sim.call(&"list_university_ids") as Array).size()
			m["degree_token"] = String(st.get("degree", "UNENROLLED")).to_lower()
			m["faculty_id"] = String(st.get("faculty_id", ""))
			m["mastery_bp"] = int(st.get("mastery_bp", 0))
			m["prestige_bp"] = int(st.get("prestige_bp", 0))
	return m


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out
