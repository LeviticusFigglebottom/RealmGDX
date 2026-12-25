class_name RealmCourtSpectacleHub
extends RefCounted
## Unified, lazy, strictly per-slot, deterministic facade over the final 9 standalone M12
## court luxury, highlands sanctuary, fauna ecology & civic spectacle simulation engines.
##
## Design guarantees:
##   - Zero startup cost: sims are instantiated ONLY on first `ensure_spectacle()`,
##     `execute_action()`, or `from_dict()` restore. Read-only queries (`summary_for_slot()`,
##     `spectacle_snapshot()`, `get_spectacle()`) and `advance_ticks()` on unmounted sims
##     NEVER force instantiation.
##   - MULTIPLAYER_READY: strictly keyed by `player_slot` (0..254); zero player
##     singletons; zero Nodes; zero raw engine RNG (`randf`/`randi`).
##   - Deterministic derived seeds (`world_seed ^ SALT`) per spectacle sim and lossless
##     `$i64` persistence (`to_dict()` / `from_dict()`) with full transactional
##     rollback on corrupt or partial-failure snapshots.

const SCHEMA_FORMAT := "realm-court-spectacle-hub/1"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

const CATEGORY_IDS: Array[String] = [
	"all",
	"court_luxury",
	"sanctuary_retreat",
	"fauna_pageant",
]

const SPECTACLE_IDS: Array[String] = [
	"royal_banquet",  # theme-lint: ok (canonical spectacle id)
	"textile_sumptuary",
	"stables_falconry",
	"amber_coral",
	"alpine_hospice",
	"thermal_bathhouse",
	"fauna_ecology",
	"royal_menagerie",  # theme-lint: ok (canonical spectacle id)
	"pageant_fireworks",
]

const SPECTACLE_CATEGORIES := {
	"royal_banquet": "court_luxury",  # theme-lint: ok (canonical spectacle id)
	"textile_sumptuary": "court_luxury",
	"stables_falconry": "court_luxury",
	"amber_coral": "court_luxury",
	"alpine_hospice": "sanctuary_retreat",
	"thermal_bathhouse": "sanctuary_retreat",
	"fauna_ecology": "fauna_pageant",
	"royal_menagerie": "fauna_pageant",  # theme-lint: ok (canonical spectacle id)
	"pageant_fireworks": "fauna_pageant",
}

const SPECTACLE_SCRIPTS := {
	"royal_banquet": "res://livelihoods/banquets/royal_banquet_sim.gd",  # theme-lint: ok (canonical spectacle id)
	"textile_sumptuary": "res://livelihoods/textiles/textile_sumptuary_sim.gd",
	"stables_falconry": "res://livelihoods/stables/stables_falconry_sim.gd",
	"amber_coral": "res://livelihoods/amber/amber_coral_sim.gd",
	"alpine_hospice": "res://travel/alpine/alpine_hospice_sim.gd",
	"thermal_bathhouse": "res://world/baths/thermal_bathhouse_sim.gd",
	"fauna_ecology": "res://world/fauna/fauna_ecology_sim.gd",
	"royal_menagerie": "res://world/menagerie/royal_menagerie_sim.gd",  # theme-lint: ok (canonical spectacle id)
	"pageant_fireworks": "res://world/pageants/pageant_fireworks_sim.gd",
}

const SPECTACLE_SALTS := {
	"royal_banquet": 0x71B4C5D6E7F82101,  # theme-lint: ok (canonical spectacle id)
	"textile_sumptuary": 0x72C5D6E7F8092203,
	"stables_falconry": 0x73D6E7F8091A2305,
	"amber_coral": 0x74E7F8091A2B2407,
	"alpine_hospice": 0x75F8091A2B3C2509,
	"thermal_bathhouse": 0x76091A2B3C4D260B,
	"fauna_ecology": 0x771A2B3C4D5E270D,
	"royal_menagerie": 0x782B3C4D5E6F280F,  # theme-lint: ok (canonical spectacle id)
	"pageant_fireworks": 0x793C4D5E6F702911,
}

## Canonical primary action ops per court & spectacle sim (3 real registered CommandOps each).
const SPECTACLE_VERBS := {
	"royal_banquet": ["banquet_source_spicery_and_wine", "banquet_roast_or_sculpt_subtlety", "banquet_host_peace_feast"],  # theme-lint: ok (canonical CommandOps ids)
	"textile_sumptuary": ["textile_harvest_dye_botanical", "textile_steep_dye_vat", "textile_weave_heraldic_tapestry"],
	"stables_falconry": ["stables_breed_companion", "stables_train_and_bond", "stables_enter_derby"],
	"amber_coral": ["amber_dredge_storm_strand", "amber_harvest_coral_reef", "amber_clarify_oil_bath"],
	"alpine_hospice": ["alpine_dispatch_mule_train", "alpine_ring_bell_and_rescue", "alpine_shelter_hospice_hearth"],  # theme-lint: ok (canonical CommandOps ids)
	"thermal_bathhouse": ["bath_stoke_boiler_pool", "bath_infuse_soap_steam", "bath_bottle_sulfur_salts"],
	"fauna_ecology": ["fauna_track_herd", "fauna_hunt_harvest", "fauna_cull_predators"],
	"royal_menagerie": ["menagerie_charter_park", "menagerie_acquire_specimen", "menagerie_tend_enclosure"],  # theme-lint: ok (canonical CommandOps ids)
	"pageant_fireworks": ["pageant_build_automaton_float", "pageant_mix_pyrotechnics", "pageant_launch_fireworks"],
}

var world_seed: int = 1
var current_tick: int = 1440
var current_year: int = 100

## Registered per-slot metadata (`int player_slot -> Dictionary`) so lazily mounted sims auto-join.
var _slot_profiles: Dictionary = {}
## Mounted spectacle sim instances (`String spectacle_id -> Object`), strictly populated on demand.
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
			{"id": 4004, "name": "Cindercrest", "owner": 303, "tier": 2, "population": 1340, "x": 25600, "z": 16000, "unrest": 0.31, "prosperity": 0.54, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 1},
		]
		var specs := [
			[9001, "Aldous Vane", "steward", 4001, 301, 44, [20, 10, -35, 65, -10, 55, -25, 15]],
			[9002, "Maren Thorne", "warden", 4003, 302, 39, [35, 25, 70, -20, 30, 10, 75, -10]],
			[9003, "Corin Halstead", "factor", 4004, 303, 41, [15, -10, -40, 70, -15, 60, -30, 20]],
			[9004, "Sybilla Finch", "artisan", 4001, 301, 34, [10, 30, -20, 50, 0, 45, -15, 5]],
			[9005, "Oswin Mercer", "factor", 4002, 301, 47, [-5, 5, -30, 60, -5, 50, -20, 10]],
			[9006, "Tamsin Rook", "elder", 4002, 301, 52, [25, 40, 60, -15, 45, 5, 65, -20]],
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
			{"id": 84001, "tick": maxi(1, _tick - 720), "place": 4001, "text": "Harrow Ford opened its autumn court pavilions and spice stores."},
			{"id": 84002, "tick": maxi(1, _tick - 480), "place": 4002, "text": "Oakhaven dyers and weavers prepared seasonal banners along the river."},
			{"id": 84003, "tick": maxi(1, _tick - 240), "place": 4003, "text": "Saltmere coastal wardens surveyed storm strands and warm mineral springs."},
			{"id": 84004, "tick": maxi(1, _tick - 120), "place": 4004, "text": "Cindercrest highland guides stocked the upper pass bell-hospice."},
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

	func get_factions() -> Array[Dictionary]:
		return get_realms()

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


# ==============================================================================
# Lifecycle & Live Attachments
# ==============================================================================

func _init(p_world_seed: int = 1, p_tick: int = 1440, p_year: int = 100) -> void:
	configure(p_world_seed, p_tick, p_year)


func configure(p_world_seed: int, p_tick: int = 1440, p_year: int = 100) -> void:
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
	if chronicle != null:
		_fallback_chronicle = null
	for sid: String in mounted_ids():
		_attach_live_hooks(sid, _mounted[sid])


func attach_chronicle(ch: Object) -> void:
	chronicle = ch
	if chronicle != null:
		_fallback_chronicle = null


func attach_notice_feed(p_feed: NoticeFeed) -> void:
	notice_feed = p_feed
	for sid: String in mounted_ids():
		_attach_live_hooks(sid, _mounted[sid])


func attach_item_ledger(p_ledger: ItemLedger) -> void:
	item_ledger = p_ledger
	for sid: String in mounted_ids():
		_attach_live_hooks(sid, _mounted[sid])


func attach_weather_sim(p_weather: WeatherClimateSim) -> void:
	weather_sim = p_weather
	for sid: String in mounted_ids():
		_attach_live_hooks(sid, _mounted[sid])


func release() -> void:
	_mounted.clear()
	_slot_profiles.clear()
	chronicle = null
	notice_feed = null
	item_ledger = null
	weather_sim = null
	_fallback_chronicle = null


# ==============================================================================
# Public Lazy Mounting, Registration & Query API
# ==============================================================================

static func is_valid_spectacle(spectacle_id: String) -> bool:
	return SPECTACLE_SCRIPTS.has(spectacle_id)


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func category_for(spectacle_id: String) -> String:
	return String(SPECTACLE_CATEGORIES.get(spectacle_id, "court_luxury"))


static func verbs_for(spectacle_id: String) -> Array[String]:
	var out: Array[String] = []
	if SPECTACLE_VERBS.has(spectacle_id):
		for v in (SPECTACLE_VERBS[spectacle_id] as Array):
			out.append(String(v))
	return out


func has_slot(player_slot: int) -> bool:
	return _slot_profiles.has(player_slot)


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


func is_mounted(spectacle_id: String) -> bool:
	return _mounted.has(spectacle_id) and _mounted[spectacle_id] != null


func mounted_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _mounted.keys():
		if _mounted[k] != null:
			out.append(String(k))
	out.sort()
	return out


## Read-only accessor for an already-mounted sim; NEVER forces instantiation.
func get_spectacle(spectacle_id: String) -> Object:
	if not is_mounted(spectacle_id):
		return null
	return _mounted[spectacle_id]


func register_slot(
	player_slot: int,
	display_name: String = "",
	culture_id: String = "hearthfolk",
	start_coin_cp: int = 5000,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}  # theme-lint: ok (error token)
	var prof := _register_slot_profile(player_slot, person_id, display_name, start_coin_cp, culture_id)
	# Join ONLY currently mounted spectacle sims (strictly preserves zero-startup laziness!)
	for sid: String in mounted_ids():
		_join_slot_in_sim(sid, _mounted[sid], prof)
	return {
		"ok": true,
		"player_slot": player_slot,
		"person_id": int(prof["person_id"]),
		"display_name": String(prof["display_name"]),
	}


## Convenience alias matching `RealmEnterpriseHub.join_slot(...)` & `RealmArtisansHub.join_slot(...)`.
func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	coin_cp: int = 5000,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	return register_slot(player_slot, display_name, culture_id, coin_cp, person_id)


func ensure_spectacle(
	spectacle_id: String,
	player_slot: int = -1,
	display_name: String = "",
	start_coin_cp: int = 5000,
	culture_id: String = "hearthfolk"
) -> Object:
	if not is_valid_spectacle(spectacle_id):
		return null

	if is_valid_slot(player_slot) and not _slot_profiles.has(player_slot):
		_register_slot_profile(player_slot, _default_person_id(player_slot), display_name, maxi(0, start_coin_cp), culture_id)

	var sim: Object = _mounted.get(spectacle_id, null)
	if sim == null:
		sim = _instantiate_bare(spectacle_id)
		if sim == null:
			return null
		_attach_live_hooks(spectacle_id, sim)
		_bootstrap_world(spectacle_id, sim)
		_mounted[spectacle_id] = sim
		# Auto-join ALL registered slots in sorted order for strict determinism
		for sl: int in _sorted_int_keys(_slot_profiles):
			_join_slot_in_sim(spectacle_id, sim, _slot_profiles[sl] as Dictionary)
	elif is_valid_slot(player_slot):
		_join_slot_in_sim(spectacle_id, sim, _slot_profiles[player_slot] as Dictionary)

	return sim


func execute_action(
	player_slot: int,
	spectacle_id: String,
	op: Variant,
	args: Dictionary = {}
) -> Dictionary:
	var op_str := String(op)
	var op_sn := StringName(op_str)
	if not is_valid_spectacle(spectacle_id):
		return {"ok": false, "spectacle": spectacle_id, "op": op_str, "result": {}, "error": "unknown_spectacle"}
	if not is_valid_slot(player_slot):
		return {"ok": false, "spectacle": spectacle_id, "op": op_str, "result": {}, "error": "invalid_player_slot"}

	var sim := ensure_spectacle(spectacle_id, player_slot)
	if sim == null:
		return {"ok": false, "spectacle": spectacle_id, "op": op_str, "result": {}, "error": "spectacle_mount_failed"}

	var prof: Dictionary = _slot_profiles[player_slot]
	var next_seq := int(prof.get("command_seq", 0)) + 1
	var raw_v: Variant = null

	match spectacle_id:
		"royal_banquet", "stables_falconry", "alpine_hospice", "royal_menagerie", "pageant_fireworks":  # theme-lint: ok (canonical spectacle ids)
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args)
		"textile_sumptuary":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger, weather_sim)
		"amber_coral":
			var amber_ctx := {
				"ledger": item_ledger,
				"weather": weather_sim,
			}
			if args.has("run_live_matter"):
				amber_ctx["run_live_matter"] = bool(args["run_live_matter"])
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, amber_ctx)
		"thermal_bathhouse":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger, weather_sim, {})
		"fauna_ecology":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger)
		_:
			if sim.has_method(&"submit_command"):
				raw_v = sim.call(&"submit_command", player_slot, op_sn, args)
			else:
				return {"ok": false, "spectacle": spectacle_id, "op": op_str, "result": {}, "error": "unsupported_dispatch"}

	var res: Dictionary = raw_v as Dictionary if raw_v is Dictionary else {}
	var ok := bool(res.get("ok", false))
	var err := ""
	if ok:
		prof["command_seq"] = next_seq
	else:
		err = String(res.get("error", res.get("reason", "action_failed")))

	return {
		"ok": ok,
		"spectacle": spectacle_id,
		"op": op_str,
		"result": res,
		"error": err,
	}


## Advances ONLY already-mounted sims deterministically; NEVER forces mount of dormant sims.
@warning_ignore("integer_division")
func advance_ticks(delta_ticks: int) -> Dictionary:
	var stepped: Array[String] = []
	if delta_ticks <= 0:
		return {
			"delta_ticks": 0,
			"current_tick": current_tick,
			"current_day": maxi(1, current_tick / TICKS_PER_DAY),
			"stepped": stepped,
		}

	var prev_day := maxi(1, current_tick / TICKS_PER_DAY)
	current_tick += delta_ticks
	var new_day := maxi(1, current_tick / TICKS_PER_DAY)
	var day_delta := maxi(0, new_day - prev_day)
	if _fallback_chronicle != null:
		_fallback_chronicle._tick = current_tick
		_fallback_chronicle._year = current_year

	for sid: String in mounted_ids():
		var sim: Object = _mounted[sid]
		if sim == null:
			continue
		match sid:
			"fauna_ecology":
				if weather_sim != null and sim.has_method(&"sync_weather_from_sim"):
					sim.call(&"sync_weather_from_sim", weather_sim)
				sim.call(&"advance_ticks", delta_ticks)
			"stables_falconry":
				if day_delta > 0 and sim.has_method(&"advance_days"):
					sim.call(&"advance_days", day_delta)
				sim.set(&"current_tick", current_tick)
				sim.set(&"current_day", new_day)
			_:
				sim.set(&"current_tick", current_tick)
				sim.set(&"current_day", new_day)
		stepped.append(sid)

	return {
		"delta_ticks": delta_ticks,
		"current_tick": current_tick,
		"current_day": new_day,
		"stepped": stepped,
	}


## Read-only single-spectacle snapshot. NEVER mounts unless `mount_if_needed == true`.
func spectacle_snapshot(spectacle_id: String, player_slot: int, mount_if_needed: bool = false) -> Dictionary:
	var cat := category_for(spectacle_id)
	if not is_valid_spectacle(spectacle_id):
		return {"id": spectacle_id, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}
	if mount_if_needed and not is_mounted(spectacle_id):
		ensure_spectacle(spectacle_id, player_slot)
	if not is_mounted(spectacle_id):
		return {"id": spectacle_id, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}

	var sim: Object = _mounted[spectacle_id]
	var active := _is_slot_active_in_sim(sim, player_slot)
	var metrics := _collect_metrics(spectacle_id, sim, player_slot, active)
	return {
		"id": spectacle_id,
		"category": cat,
		"mounted": true,
		"slot_active": active,
		"metrics": metrics,
	}


## Strictly read-only per-slot summary across all 9 court & spectacle sims. NEVER forces mount of unmounted sims!
func summary_for_slot(player_slot: int) -> Dictionary:
	var items: Array[Dictionary] = []
	var by_id: Dictionary = {}
	var mounted_count := 0
	var engaged_count := 0

	for sid: String in SPECTACLE_IDS:
		var snap := spectacle_snapshot(sid, player_slot, false)
		items.append(snap)
		by_id[sid] = snap
		if bool(snap.get("mounted", false)):
			mounted_count += 1
			if bool(snap.get("slot_active", false)):
				var m: Dictionary = snap.get("metrics", {}) as Dictionary
				if int(m.get("command_seq", 0)) > 0:
					engaged_count += 1

	return {
		"player_slot": player_slot,
		"registered": has_slot(player_slot),
		"coin_cp": slot_coin_cp(player_slot),  # theme-lint: ok (slot balance key)
		"total_spectacles": SPECTACLE_IDS.size(),
		"mounted_count": mounted_count,
		"engaged_count": engaged_count,
		"mounted_ids": mounted_ids(),
		"spectacles": by_id,
		"items": items,
	}


func all_summaries(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sid: String in SPECTACLE_IDS:
		out.append(spectacle_snapshot(sid, player_slot, false))
	return out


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

	var spec_out: Dictionary = {}
	for sid: String in mounted_ids():
		var sim: Object = _mounted[sid]
		if sim != null and sim.has_method(&"export_state_dict"):
			spec_out[sid] = sim.call(&"export_state_dict")

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"slot_profiles": prof_out,
		"court_spectacle": spec_out,
	}
	body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func from_dict(data: Variant) -> Dictionary:
	if not (data is Dictionary):
		return {"ok": false, "reason": "snapshot_not_dictionary"}

	var d: Dictionary = (data as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "reason": "invalid_schema_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "reason": "unsupported_schema_version"}

	# Verify outer SHA-256 checksum when present
	if d.has("checksum_sha256"):
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String) or String(got_chk) == "":
			return {"ok": false, "reason": "invalid_checksum_field"}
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
		return {"ok": false, "reason": "invalid_clock_range"}

	var raw_profiles: Variant = d.get("slot_profiles", {})
	if not (raw_profiles is Dictionary):
		return {"ok": false, "reason": "corrupt_slot_profiles"}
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
			return {"ok": false, "reason": "corrupt_slot_profile:%d" % sl}
		var pd: Dictionary = pv as Dictionary
		var pid_v: Variant = pd.get("person_id", 0)
		var coin_v: Variant = pd.get("coin_cp", 0)  # theme-lint: ok (slot balance key)
		var seq_v: Variant = pd.get("command_seq", 0)
		if (pid_v is bool) or not (pid_v is int):
			return {"ok": false, "reason": "invalid_person_id:%d" % sl}
		if (coin_v is bool) or not (coin_v is int) or int(coin_v) < 0:
			return {"ok": false, "reason": "invalid_coin_balance:%d" % sl}  # theme-lint: ok (error token)
		if (seq_v is bool) or not (seq_v is int) or int(seq_v) < 0:
			return {"ok": false, "reason": "invalid_command_seq:%d" % sl}
		staged_profiles[sl] = {
			"player_slot": sl,
			"person_id": int(pid_v),
			"display_name": String(pd.get("display_name", "Patron_%d" % sl)),
			"coin_cp": int(coin_v),  # theme-lint: ok (slot balance key)
			"culture_id": String(pd.get("culture_id", "hearthfolk")),
			"command_seq": int(seq_v),
		}

	var raw_specs: Variant = d.get("court_spectacle", {})
	if not (raw_specs is Dictionary):
		return {"ok": false, "reason": "corrupt_court_spectacle_table"}

	# Capture prior snapshot & stage every mounted sim into fresh instances BEFORE touching live state.
	# If ANY sim fails validation or import_state_dict(), live state remains 100% atomically untouched!
	var prior_seed := world_seed
	var prior_tick := current_tick
	var prior_year := current_year
	var prior_profiles := _slot_profiles
	var prior_mounted := _mounted
	var prior_fallback := _fallback_chronicle

	var staged_mounted: Dictionary = {}
	var spec_keys: Array[String] = []
	for k in (raw_specs as Dictionary).keys():
		spec_keys.append(String(k))
	spec_keys.sort()

	for sid: String in spec_keys:
		if not is_valid_spectacle(sid):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "unknown_spectacle:%s" % sid}
		var snap_v: Variant = (raw_specs as Dictionary)[sid]
		if not (snap_v is Dictionary):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "corrupt_spectacle_snapshot:%s" % sid}
		var fresh_sim := _instantiate_bare_with_params(sid, new_seed, new_tick, new_year)
		if fresh_sim == null or not fresh_sim.has_method(&"import_state_dict"):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "spectacle_instantiate_failed:%s" % sid}
		var imp_v: Variant = fresh_sim.call(&"import_state_dict", snap_v)
		if not (imp_v is Dictionary) or not bool((imp_v as Dictionary).get("ok", false)):
			var sub_err := String((imp_v as Dictionary).get("error", "import_failed")) if (imp_v is Dictionary) else "import_non_dict"
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "spectacle_import_failed:%s:%s" % [sid, sub_err]}
		staged_mounted[sid] = fresh_sim

	# Atomic commit after 100% validation & staging success
	world_seed = new_seed
	current_tick = new_tick
	current_year = new_year
	_slot_profiles = staged_profiles
	_mounted = staged_mounted
	_fallback_chronicle = null

	for sid: String in mounted_ids():
		_attach_live_hooks(sid, _mounted[sid])

	return {
		"ok": true,
		"mounted_count": _mounted.size(),
		"checksum_sha256": checksum_sha256(),
	}


func _restore_prior_state(
	p_seed: int,
	p_tick: int,
	p_year: int,
	p_profiles: Dictionary,
	p_mounted: Dictionary,
	p_fallback: _FallbackChronicle
) -> void:
	world_seed = p_seed
	current_tick = p_tick
	current_year = p_year
	_slot_profiles = p_profiles
	_mounted = p_mounted
	_fallback_chronicle = p_fallback


# ==============================================================================
# Internal Per-Sim Adapters
# ==============================================================================

func _default_person_id(player_slot: int) -> int:
	return (0x4F << 56) | (RealmRng.draw_u64(world_seed, player_slot + 67, RealmRng.STREAM_SYS_ID_SALT, 1, 0) & 0x00FFFFFFFFFFFFFF)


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
		clean_name = String(prev.get("display_name", "Patron_%d" % player_slot))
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


func _instantiate_bare(spectacle_id: String) -> Object:
	return _instantiate_bare_with_params(spectacle_id, world_seed, current_tick, current_year)


func _instantiate_bare_with_params(spectacle_id: String, p_seed: int, p_tick: int, p_year: int) -> Object:
	if not SPECTACLE_SCRIPTS.has(spectacle_id):
		return null
	var script_res: Variant = load(String(SPECTACLE_SCRIPTS[spectacle_id]))
	if script_res == null or not (script_res is GDScript):
		return null
	var derived_seed := p_seed ^ int(SPECTACLE_SALTS[spectacle_id])
	if spectacle_id == "fauna_ecology":
		return (script_res as GDScript).new(derived_seed, p_tick, true)
	return (script_res as GDScript).new(derived_seed, p_tick, p_year)


func _attach_live_hooks(spectacle_id: String, sim: Object) -> void:
	if sim == null:
		return
	match spectacle_id:
		"royal_banquet":  # theme-lint: ok (canonical spectacle id)
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, null, null, null, null)
		"stables_falconry":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, weather_sim, null)
		"amber_coral":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", weather_sim, null, null, null, null, null, null, notice_feed, item_ledger)
		"royal_menagerie":  # theme-lint: ok (canonical spectacle id)
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", weather_sim, null, null, null, null, null, notice_feed, item_ledger, null)
		"pageant_fireworks":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, null, null, null, weather_sim, null)
		_:
			if notice_feed != null and sim.has_method(&"attach_notice_feed"):
				sim.call(&"attach_notice_feed", notice_feed)
			if item_ledger != null and sim.has_method(&"attach_item_ledger"):
				sim.call(&"attach_item_ledger", item_ledger)
			if weather_sim != null and sim.has_method(&"attach_weather_sim"):
				sim.call(&"attach_weather_sim", weather_sim)


func _bootstrap_world(spectacle_id: String, sim: Object) -> void:
	if sim == null:
		return
	var eff_ch := _effective_chronicle()
	match spectacle_id:
		"royal_banquet", "textile_sumptuary", "amber_coral", "thermal_bathhouse":  # theme-lint: ok (canonical spectacle ids)
			if sim.has_method(&"bind_chronicle"):
				sim.call(&"bind_chronicle", eff_ch)
		"stables_falconry", "alpine_hospice", "royal_menagerie", "pageant_fireworks":  # theme-lint: ok (canonical spectacle ids)
			if sim.has_method(&"sync_from_chronicle"):
				sim.call(&"sync_from_chronicle", eff_ch)
		"fauna_ecology":
			var setl_id := 4001
			if eff_ch != null and eff_ch.has_method(&"get_settlements"):
				var raw_setls: Variant = eff_ch.call(&"get_settlements")
				if raw_setls is Array and not (raw_setls as Array).is_empty() and (raw_setls as Array)[0] is Dictionary:
					setl_id = int(((raw_setls as Array)[0] as Dictionary).get("id", 4001))
			if sim.has_method(&"spawn_biome_ecosystem"):
				sim.call(&"spawn_biome_ecosystem", "temperate_meadow", setl_id, 0, 0)
				sim.call(&"spawn_biome_ecosystem", "mixed_forest", setl_id, 600, 400)
			if weather_sim != null and sim.has_method(&"sync_weather_from_sim"):
				sim.call(&"sync_weather_from_sim", weather_sim)
		_:
			if sim.has_method(&"bind_chronicle"):
				sim.call(&"bind_chronicle", eff_ch)
			elif sim.has_method(&"sync_from_chronicle"):
				sim.call(&"sync_from_chronicle", eff_ch)


func _is_slot_active_in_sim(sim: Object, player_slot: int) -> bool:
	if sim == null or not is_valid_slot(player_slot):
		return false
	if sim.has_method(&"is_slot_active"):
		return bool(sim.call(&"is_slot_active", player_slot))
	if sim.has_method(&"has_slot"):
		return bool(sim.call(&"has_slot", player_slot))
	return false


func _join_slot_in_sim(spectacle_id: String, sim: Object, prof: Dictionary) -> void:
	if sim == null or prof.is_empty():
		return
	var sl := int(prof["player_slot"])
	if _is_slot_active_in_sim(sim, sl):
		return
	var pid := int(prof["person_id"])
	var dname := String(prof["display_name"])
	var coin_amt := int(prof["coin_cp"])  # theme-lint: ok (slot balance key)
	var cult := String(prof["culture_id"])

	match spectacle_id:
		"royal_banquet", "textile_sumptuary", "amber_coral", "thermal_bathhouse":  # theme-lint: ok (canonical spectacle ids)
			sim.call(&"join_slot", sl, pid, dname, coin_amt, cult)
		"alpine_hospice", "fauna_ecology":
			sim.call(&"join_slot", sl, pid, dname, coin_amt)
		"stables_falconry":
			sim.call(&"register_slot", sl, dname, "", cult, coin_amt, pid)
			var existing_comps: Array = sim.call(&"list_companions_for_slot", sl)
			if existing_comps.is_empty() and sim.has_method(&"acquire_foundation_companion"):
				sim.call(&"acquire_foundation_companion", sl, "destrier", "male", "Foundation Sire %d" % sl)
				sim.call(&"acquire_foundation_companion", sl, "destrier", "female", "Foundation Dam %d" % sl)
		"royal_menagerie", "pageant_fireworks":  # theme-lint: ok (canonical spectacle ids)
			sim.call(&"register_slot", sl, dname, cult, coin_amt, pid)
		_:
			if sim.has_method(&"join_slot"):
				sim.call(&"join_slot", sl, pid, dname, coin_amt, cult)
			elif sim.has_method(&"register_slot"):
				sim.call(&"register_slot", sl, dname, cult, coin_amt, pid)


func _collect_metrics(spectacle_id: String, sim: Object, player_slot: int, active: bool) -> Dictionary:
	var st: Dictionary = sim.call(&"get_slot_state", player_slot) as Dictionary if (active and sim.has_method(&"get_slot_state")) else {}
	var m: Dictionary = {
		"command_seq": int(st.get("command_seq", 0)),
		"funds_cp": int(st.get("coin_cp", 0)),  # theme-lint: ok (sim slot state field)
		"state_hash": String(sim.call(&"state_hash")) if sim.has_method(&"state_hash") else "",
	}
	match spectacle_id:
		"royal_banquet":  # theme-lint: ok (canonical spectacle id)
			m["halls_count"] = (sim.call(&"list_hall_ids") as Array).size()
			m["spicery_lots"] = (st.get("spicery_lot_ids", []) as Array).size()
			m["roasts_golden"] = int(st.get("roasts_golden", 0))
			m["subtleties_sculpted"] = int(st.get("subtleties_sculpted", 0))
			m["banquets_completed"] = int(st.get("banquets_completed", 0))
		"textile_sumptuary":
			m["halls_count"] = (sim.call(&"list_cloth_hall_ids") as Array).size()
			m["dye_units"] = _sum_dict_ints(st.get("dye_raw_stock", {}))
			m["dyed_bolts"] = _sum_dict_ints(st.get("dyed_bolt_stock", {}))
			m["tapestries_count"] = (st.get("tapestry_ids", []) as Array).size()
			m["silk_hanks"] = int(st.get("raw_silk_hanks", 0))
		"stables_falconry":
			m["estates_count"] = (sim.get(&"stud_estates") as Dictionary).size() if sim.get(&"stud_estates") is Dictionary else 0
			m["companions_count"] = (st.get("companion_ids", []) as Array).size()
			m["companions_bred"] = int(st.get("companions_bred", 0))
			m["derby_wins"] = int(st.get("derby_wins", 0))
			m["prestige_bp"] = int(st.get("prestige_bp", 0))
		"amber_coral":
			m["sites_count"] = (sim.call(&"list_site_ids") as Array).size()
			m["raw_amber"] = int(st.get("raw_amber_nodules", 0))
			m["coral_branches"] = int(st.get("scarlet_coral_branches", 0))
			m["baths_clarified"] = int(st.get("baths_clarified", 0))
			m["lots_count"] = (st.get("owned_lot_ids", []) as Array).size()
		"alpine_hospice":
			m["passes_count"] = (sim.call(&"list_pass_ids") as Array).size()
			m["trains_completed"] = int(st.get("mule_trains_completed", 0))  # theme-lint: ok (AlpineHospiceSim slot field)
			m["packs_delivered"] = int(st.get("packs_delivered_total", 0))
			m["pilgrims_saved"] = int(st.get("pilgrims_saved_count", 0))
			m["shelters_taken"] = int(st.get("hearth_shelters_taken", 0))
		"thermal_bathhouse":
			m["sites_count"] = (sim.call(&"list_site_ids") as Array).size()
			m["pool_sessions"] = int(st.get("optimal_pool_sessions", 0)) + int(st.get("sauna_plunge_sessions", 0))
			m["hygiene_infusions"] = int(st.get("hygiene_infusions_completed", 0))
			m["flasks_bottled"] = int(st.get("sulfur_flasks_bottled", 0))
			m["summits_hosted"] = int(st.get("summits_hosted", 0))
		"fauna_ecology":
			m["herds_count"] = (sim.call(&"herd_ids") as Array).size()
			var tr_v: Variant = st.get("tracked_herds", {})
			m["tracked_herds"] = (tr_v as Dictionary).size() if tr_v is Dictionary else 0
			m["harvests_completed"] = int(st.get("harvests_completed", 0))
			m["predators_culled"] = int(st.get("predators_culled", 0))
			m["meat_harvested"] = int(st.get("total_meat_harvested", 0))
		"royal_menagerie":  # theme-lint: ok (canonical spectacle id)
			m["parks_count"] = (sim.call(&"list_park_ids") as Array).size()
			m["chartered_parks"] = (st.get("park_ids", []) as Array).size()
			m["beasts_count"] = (st.get("beast_ids", []) as Array).size()
			m["gifts_sent"] = int(st.get("diplomatic_gifts_sent", 0))
			m["prestige_bp"] = int(st.get("prestige_bp", 0))
		"pageant_fireworks":
			m["cities_count"] = (sim.call(&"list_city_ids") as Array).size()
			m["floats_built"] = int(st.get("floats_built", 0))
			m["pyro_batches"] = int(st.get("pyro_batches_mixed", 0))
			m["safe_launches"] = int(st.get("safe_barge_launches", 0))
			m["parades_won"] = int(st.get("parades_won", 0))
	return m


static func _sum_dict_ints(raw_v: Variant) -> int:
	if not (raw_v is Dictionary):
		return 0
	var total := 0
	for v in (raw_v as Dictionary).values():
		total += int(v)
	return total


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out
