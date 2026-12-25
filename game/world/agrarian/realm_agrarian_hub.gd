class_name RealmAgrarianHub
extends RefCounted
## Unified, lazy, strictly per-slot, deterministic facade over 9 standalone M12
## rural estate, harvest & agricultural works simulation engines (`game/livelihoods/*`).
##
## Design guarantees:
##   - Zero startup cost: agrarian sims are instantiated ONLY on first
##     `ensure_agrarian()`, `execute_action()`, or `from_dict()` restore. Read-only
##     queries (`summary_for_slot()`, `agrarian_snapshot()`, `get_agrarian()`) and
##     `advance_ticks()` on unmounted sims NEVER force instantiation.
##   - MULTIPLAYER_READY: strictly keyed by `player_slot` (0..254); zero player
##     singletons; zero Nodes; zero raw engine RNG (`randf`/`randi`).
##   - Deterministic derived seeds (`world_seed ^ SALT`) per agrarian work and lossless
##     `$i64` persistence (`to_dict()` / `from_dict()`) with full transactional
##     rollback on corrupt or partial-failure snapshots.

const SCHEMA_FORMAT := "realm-agrarian-hub/1"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

const CATEGORY_IDS: Array[String] = [
	"all",
	"land_works",
	"harvest_ferment",
	"estate_provisions",
]

const AGRARIAN_IDS: Array[String] = [
	"forestry_glassworks",  # theme-lint: ok (canonical agrarian id)
	"hydropower_mills",
	"polder_dyke",
	"saltworks_fishery",
	"viticulture",
	"distillery_aquavitae",
	"royal_apiary",  # theme-lint: ok (canonical agrarian id)
	"botanical_orangery",
	"royal_icehouse",  # theme-lint: ok (canonical agrarian id)
]

const AGRARIAN_CATEGORIES := {
	"forestry_glassworks": "land_works",  # theme-lint: ok (canonical agrarian id)
	"hydropower_mills": "land_works",
	"polder_dyke": "land_works",
	"saltworks_fishery": "estate_provisions",
	"viticulture": "harvest_ferment",
	"distillery_aquavitae": "harvest_ferment",
	"royal_apiary": "harvest_ferment",  # theme-lint: ok (canonical agrarian id)
	"botanical_orangery": "estate_provisions",
	"royal_icehouse": "estate_provisions",  # theme-lint: ok (canonical agrarian id)
}

const AGRARIAN_SCRIPTS := {
	"forestry_glassworks": "res://livelihoods/forestry/forestry_glassworks_sim.gd",  # theme-lint: ok (canonical agrarian id)
	"hydropower_mills": "res://livelihoods/mills/hydropower_mills_sim.gd",
	"polder_dyke": "res://livelihoods/polders/polder_dyke_sim.gd",
	"saltworks_fishery": "res://livelihoods/saltworks/saltworks_fishery_sim.gd",
	"viticulture": "res://livelihoods/viticulture/viticulture_sim.gd",
	"distillery_aquavitae": "res://livelihoods/distilleries/distillery_aquavitae_sim.gd",
	"royal_apiary": "res://livelihoods/apiaries/royal_apiary_sim.gd",  # theme-lint: ok (canonical agrarian id)
	"botanical_orangery": "res://livelihoods/orangeries/botanical_orangery_sim.gd",
	"royal_icehouse": "res://livelihoods/icehouses/royal_icehouse_sim.gd",  # theme-lint: ok (canonical agrarian id)
}

const AGRARIAN_SALTS := {
	"forestry_glassworks": 0x71A8B9C0D1E22101,  # theme-lint: ok (canonical agrarian id)
	"hydropower_mills": 0x72B9C0D1E2F32203,
	"polder_dyke": 0x73C0D1E2F3042305,
	"saltworks_fishery": 0x74D1E2F304152407,
	"viticulture": 0x75E2F30415262509,
	"distillery_aquavitae": 0x76F304152637260B,
	"royal_apiary": 0x770415263748270D,  # theme-lint: ok (canonical agrarian id)
	"botanical_orangery": 0x781526374859280F,
	"royal_icehouse": 0x79263748596A2911,  # theme-lint: ok (canonical agrarian id)
}

## Canonical primary action ops per agrarian sim (3 registered CommandOps each).
const AGRARIAN_VERBS := {
	"forestry_glassworks": ["forestry_charter_compartment", "forestry_harvest_woodland", "forestry_blow_stained_glass"],  # theme-lint: ok (canonical CommandOps ids)
	"hydropower_mills": ["mills_construct_facility", "mills_operate_shift", "mills_regulate_and_maintain"],
	"polder_dyke": ["polder_build_sea_dyke", "polder_run_windpump_chain", "polder_harvest_reclaimed_tulips"],
	"saltworks_fishery": ["saltworks_harvest_salt", "saltworks_smoke_cure_fish", "saltworks_package_and_pay_gabelle"],
	"viticulture": ["viticulture_harvest_vintage", "viticulture_toast_barrique", "viticulture_age_cellar_vintage"],
	"distillery_aquavitae": ["distill_kiln_peat_malt", "distill_run_copper_still", "distill_age_oak_cask"],  # theme-lint: ok (canonical CommandOps ids)
	"royal_apiary": ["apiary_tend_or_smoke_skep", "apiary_overwinter_hives", "apiary_brew_metheglin"],  # theme-lint: ok (canonical agrarian id)
	"botanical_orangery": ["orangery_graft_citrus_scion", "orangery_stoke_hypocaust", "orangery_harvest_winter_fruit"],
	"royal_icehouse": ["icehouse_saw_winter_ice", "icehouse_store_summer_vault", "icehouse_pack_cold_chain"],  # theme-lint: ok (canonical agrarian id)
}

var world_seed: int = 1
var current_tick: int = 1440
var current_year: int = 100

## Registered per-slot metadata (`int player_slot -> Dictionary`) so lazily mounted sims auto-join.
var _slot_profiles: Dictionary = {}
## Mounted agrarian sim instances (`String agrarian_id -> Object`), strictly populated on demand.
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
			{"id": 301, "name": "Valenmere League", "culture": "hearthfolk", "alive": true, "leader": 9001, "leader_name": "Aldous Vane", "capital": 4001, "wars": 1, "settlements": 2, "population": 3400},
			{"id": 302, "name": "Oakhaven Marches", "culture": "fjordfolk", "alive": true, "leader": 9002, "leader_name": "Maren Thorne", "capital": 4003, "wars": 1, "settlements": 1, "population": 1610},
			{"id": 303, "name": "Ashwick Reach", "culture": "imperial", "alive": true, "leader": 9003, "leader_name": "Corin Halstead", "capital": 4004, "wars": 0, "settlements": 1, "population": 1340},
		]
		_settlements = [
			{"id": 4001, "name": "Harrow Ford", "owner": 301, "culture": "hearthfolk", "tier": 3, "population": 1920, "x": 4000, "z": 4000, "unrest": 0.22, "prosperity": 0.68, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 3},
			{"id": 4002, "name": "Oakhaven", "owner": 301, "culture": "hearthfolk", "tier": 2, "population": 1480, "x": 11200, "z": 6400, "unrest": 0.18, "prosperity": 0.62, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 2},
			{"id": 4003, "name": "Saltmere", "owner": 302, "culture": "fjordfolk", "tier": 2, "population": 1610, "x": 18400, "z": 11200, "unrest": 0.28, "prosperity": 0.59, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 2},
			{"id": 4004, "name": "Cindercrest", "owner": 303, "culture": "imperial", "tier": 2, "population": 1340, "x": 25600, "z": 16000, "unrest": 0.31, "prosperity": 0.54, "famine": false, "ruined": 0, "fire": false, "besieged": false, "caravans": 1},
		]
		var specs := [
			[9001, "Aldous Vane", "steward", 4001, 301, 44, [20, 10, -35, 65, -10, 55, -25, 15]],
			[9002, "Maren Thorne", "warden", 4003, 302, 39, [35, 25, 70, -20, 30, 10, 75, -10]],
			[9003, "Corin Halstead", "factor", 4004, 303, 41, [15, -10, -40, 70, -15, 60, -30, 20]],
			[9004, "Sybilla Finch", "forester", 4001, 301, 34, [10, 30, -20, 50, 0, 45, -15, 5]],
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
			{"id": 84001, "tick": maxi(1, _tick - 720), "place": 4001, "text": "Canal wardens measured autumn outflow along Harrow Ford."},
			{"id": 84002, "tick": maxi(1, _tick - 480), "place": 4002, "text": "Timber and seed barges arrived at the Oakhaven river quay."},
			{"id": 84003, "tick": maxi(1, _tick - 240), "place": 4003, "text": "Saltmere brine basins cleared their autumn tidal sluices."},
			{"id": 84004, "tick": maxi(1, _tick - 120), "place": 4004, "text": "Cindercrest terrace groves completed seasonal pruning."},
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
	for aid: String in mounted_ids():
		_attach_live_hooks(aid, _mounted[aid])


func attach_chronicle(ch: Object) -> void:
	chronicle = ch
	if chronicle != null:
		_fallback_chronicle = null


func attach_notice_feed(p_feed: NoticeFeed) -> void:
	notice_feed = p_feed
	for aid: String in mounted_ids():
		_attach_live_hooks(aid, _mounted[aid])


func attach_item_ledger(p_ledger: ItemLedger) -> void:
	item_ledger = p_ledger
	for aid: String in mounted_ids():
		_attach_live_hooks(aid, _mounted[aid])


func attach_weather_sim(p_weather: WeatherClimateSim) -> void:
	weather_sim = p_weather
	for aid: String in mounted_ids():
		_attach_live_hooks(aid, _mounted[aid])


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

static func is_valid_agrarian(agrarian_id: String) -> bool:
	return AGRARIAN_SCRIPTS.has(agrarian_id)


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func category_for(agrarian_id: String) -> String:
	return String(AGRARIAN_CATEGORIES.get(agrarian_id, "land_works"))


static func verbs_for(agrarian_id: String) -> Array[String]:
	var out: Array[String] = []
	if AGRARIAN_VERBS.has(agrarian_id):
		for v in (AGRARIAN_VERBS[agrarian_id] as Array):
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


func is_mounted(agrarian_id: String) -> bool:
	return _mounted.has(agrarian_id) and _mounted[agrarian_id] != null


func mounted_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _mounted.keys():
		if _mounted[k] != null:
			out.append(String(k))
	out.sort()
	return out


## Read-only accessor for an already-mounted sim; NEVER forces instantiation.
func get_agrarian(agrarian_id: String) -> Object:
	if not is_mounted(agrarian_id):
		return null
	return _mounted[agrarian_id]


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
	# Join ONLY currently mounted agrarian sims (strictly preserves zero-startup laziness!)
	for aid: String in mounted_ids():
		_join_slot_in_sim(aid, _mounted[aid], prof)
	return {
		"ok": true,
		"player_slot": player_slot,
		"person_id": int(prof["person_id"]),
		"display_name": String(prof["display_name"]),
	}


## Convenience alias matching `RealmEnterpriseHub.join_slot(...)` signature.
func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	coin_cp: int = 5000,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	return register_slot(player_slot, display_name, culture_id, coin_cp, person_id)


func ensure_agrarian(
	agrarian_id: String,
	player_slot: int = -1,
	display_name: String = "",
	start_coin_cp: int = 5000,
	culture_id: String = "hearthfolk"
) -> Object:
	if not is_valid_agrarian(agrarian_id):
		return null

	if is_valid_slot(player_slot) and not _slot_profiles.has(player_slot):
		_register_slot_profile(player_slot, _default_person_id(player_slot), display_name, maxi(0, start_coin_cp), culture_id)

	var sim: Object = _mounted.get(agrarian_id, null)
	if sim == null:
		sim = _instantiate_bare(agrarian_id)
		if sim == null:
			return null
		_attach_live_hooks(agrarian_id, sim)
		_bootstrap_world(agrarian_id, sim)
		_mounted[agrarian_id] = sim
		# Auto-join ALL registered slots in sorted order for strict determinism
		for sl: int in _sorted_int_keys(_slot_profiles):
			_join_slot_in_sim(agrarian_id, sim, _slot_profiles[sl] as Dictionary)
	elif is_valid_slot(player_slot):
		_join_slot_in_sim(agrarian_id, sim, _slot_profiles[player_slot] as Dictionary)

	return sim


func execute_action(
	player_slot: int,
	agrarian_id: String,
	op: Variant,
	args: Dictionary = {}
) -> Dictionary:
	var op_str := String(op)
	var op_sn := StringName(op_str)
	if not is_valid_agrarian(agrarian_id):
		return {"ok": false, "agrarian": agrarian_id, "op": op_str, "result": {}, "error": "unknown_agrarian"}
	if not is_valid_slot(player_slot):
		return {"ok": false, "agrarian": agrarian_id, "op": op_str, "result": {}, "error": "invalid_player_slot"}

	var sim := ensure_agrarian(agrarian_id, player_slot)
	if sim == null:
		return {"ok": false, "agrarian": agrarian_id, "op": op_str, "result": {}, "error": "agrarian_mount_failed"}

	var prof: Dictionary = _slot_profiles[player_slot]
	var next_seq := int(prof.get("command_seq", 0)) + 1
	var raw_v: Variant = null

	match agrarian_id:
		"forestry_glassworks", "saltworks_fishery":  # theme-lint: ok (canonical agrarian id)
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger, weather_sim, null, null)
		"hydropower_mills":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger, weather_sim, null)
		"polder_dyke", "royal_apiary", "botanical_orangery":  # theme-lint: ok (canonical agrarian id)
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args)
		"viticulture":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger, weather_sim, null, null, null)
		"distillery_aquavitae":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger, weather_sim, null, null, null, null, null)
		"royal_icehouse":  # theme-lint: ok (canonical agrarian id)
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger, weather_sim, {})
		_:
			if sim.has_method(&"submit_command"):
				raw_v = sim.call(&"submit_command", player_slot, op_sn, args)
			else:
				return {"ok": false, "agrarian": agrarian_id, "op": op_str, "result": {}, "error": "unsupported_dispatch"}

	var res: Dictionary = raw_v as Dictionary if raw_v is Dictionary else {}
	var ok := bool(res.get("ok", false))
	var err := ""
	if ok:
		prof["command_seq"] = next_seq
	else:
		err = String(res.get("error", res.get("reason", "action_failed")))

	return {
		"ok": ok,
		"agrarian": agrarian_id,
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

	current_tick += delta_ticks
	var new_day := maxi(1, current_tick / TICKS_PER_DAY)
	if _fallback_chronicle != null:
		_fallback_chronicle._tick = current_tick

	for aid: String in mounted_ids():
		var sim: Object = _mounted[aid]
		if sim == null:
			continue
		sim.set(&"current_tick", current_tick)
		sim.set(&"current_day", new_day)
		if weather_sim != null and sim.has_method(&"sync_weather_from_sim"):
			sim.call(&"sync_weather_from_sim", weather_sim)
		stepped.append(aid)

	return {
		"delta_ticks": delta_ticks,
		"current_tick": current_tick,
		"current_day": new_day,
		"stepped": stepped,
	}


## Read-only single-agrarian snapshot. NEVER mounts unless `mount_if_needed == true`.
func agrarian_snapshot(agrarian_id: String, player_slot: int, mount_if_needed: bool = false) -> Dictionary:
	var cat := category_for(agrarian_id)
	if not is_valid_agrarian(agrarian_id):
		return {"id": agrarian_id, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}
	if mount_if_needed and not is_mounted(agrarian_id):
		ensure_agrarian(agrarian_id, player_slot)
	if not is_mounted(agrarian_id):
		return {"id": agrarian_id, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}

	var sim: Object = _mounted[agrarian_id]
	var active := _is_slot_active_in_sim(sim, player_slot)
	var metrics := _collect_metrics(agrarian_id, sim, player_slot, active)
	return {
		"id": agrarian_id,
		"category": cat,
		"mounted": true,
		"slot_active": active,
		"metrics": metrics,
	}


## Strictly read-only per-slot summary across all 9 agrarian works. NEVER forces mount of unmounted sims!
func summary_for_slot(player_slot: int) -> Dictionary:
	var items: Array[Dictionary] = []
	var by_id: Dictionary = {}
	var mounted_count := 0
	var engaged_count := 0

	for aid: String in AGRARIAN_IDS:
		var snap := agrarian_snapshot(aid, player_slot, false)
		items.append(snap)
		by_id[aid] = snap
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
		"total_agrarian": AGRARIAN_IDS.size(),
		"mounted_count": mounted_count,
		"engaged_count": engaged_count,
		"mounted_ids": mounted_ids(),
		"agrarian": by_id,
		"items": items,
	}


func all_summaries(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for aid: String in AGRARIAN_IDS:
		out.append(agrarian_snapshot(aid, player_slot, false))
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

	var agr_out: Dictionary = {}
	for aid: String in mounted_ids():
		var sim: Object = _mounted[aid]
		if sim != null and sim.has_method(&"export_state_dict"):
			agr_out[aid] = sim.call(&"export_state_dict")

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"slot_profiles": prof_out,
		"agrarian": agr_out,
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
			"display_name": String(pd.get("display_name", "Steward_%d" % sl)),
			"coin_cp": int(coin_v),  # theme-lint: ok (slot balance key)
			"culture_id": String(pd.get("culture_id", "hearthfolk")),
			"command_seq": int(seq_v),
		}

	var raw_agrs: Variant = d.get("agrarian", {})
	if not (raw_agrs is Dictionary):
		return {"ok": false, "reason": "corrupt_agrarian_table"}

	# Capture prior snapshot & stage every mounted agrarian sim into fresh instances BEFORE touching live state.
	# If ANY sim fails validation or import_state_dict(), live state remains 100% atomically untouched!
	var prior_seed := world_seed
	var prior_tick := current_tick
	var prior_year := current_year
	var prior_profiles := _slot_profiles
	var prior_mounted := _mounted
	var prior_fallback := _fallback_chronicle

	var staged_mounted: Dictionary = {}
	var agr_keys: Array[String] = []
	for k in (raw_agrs as Dictionary).keys():
		agr_keys.append(String(k))
	agr_keys.sort()

	for aid: String in agr_keys:
		if not is_valid_agrarian(aid):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "unknown_agrarian:%s" % aid}
		var snap_v: Variant = (raw_agrs as Dictionary)[aid]
		if not (snap_v is Dictionary):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "corrupt_agrarian_snapshot:%s" % aid}
		var fresh_sim := _instantiate_bare_with_params(aid, new_seed, new_tick, new_year)
		if fresh_sim == null or not fresh_sim.has_method(&"import_state_dict"):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "agrarian_instantiate_failed:%s" % aid}
		var imp_v: Variant = fresh_sim.call(&"import_state_dict", snap_v)
		if not (imp_v is Dictionary) or not bool((imp_v as Dictionary).get("ok", false)):
			var sub_err := String((imp_v as Dictionary).get("error", "import_failed")) if (imp_v is Dictionary) else "import_non_dict"
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "agrarian_import_failed:%s:%s" % [aid, sub_err]}
		staged_mounted[aid] = fresh_sim

	# Atomic commit after 100% validation & staging success
	world_seed = new_seed
	current_tick = new_tick
	current_year = new_year
	_slot_profiles = staged_profiles
	_mounted = staged_mounted
	_fallback_chronicle = null

	for aid: String in mounted_ids():
		_attach_live_hooks(aid, _mounted[aid])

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
# Internal Per-Agrarian Adapters
# ==============================================================================

func _default_person_id(player_slot: int) -> int:
	return (0x4E << 56) | (RealmRng.draw_u64(world_seed, player_slot + 53, RealmRng.STREAM_SYS_ID_SALT, 1, 0) & 0x00FFFFFFFFFFFFFF)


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
		clean_name = String(prev.get("display_name", "Steward_%d" % player_slot))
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


func _instantiate_bare(agrarian_id: String) -> Object:
	return _instantiate_bare_with_params(agrarian_id, world_seed, current_tick, current_year)


func _instantiate_bare_with_params(agrarian_id: String, p_seed: int, p_tick: int, p_year: int) -> Object:
	if not AGRARIAN_SCRIPTS.has(agrarian_id):
		return null
	var script_res: Variant = load(String(AGRARIAN_SCRIPTS[agrarian_id]))
	if script_res == null or not (script_res is GDScript):
		return null
	var derived_seed := p_seed ^ int(AGRARIAN_SALTS[agrarian_id])
	return (script_res as GDScript).new(derived_seed, p_tick, p_year)


func _attach_live_hooks(agrarian_id: String, sim: Object) -> void:
	if sim == null:
		return
	match agrarian_id:
		"royal_apiary":  # theme-lint: ok (canonical agrarian id)
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, weather_sim, null, null, null, null, null, null)
		"botanical_orangery":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, weather_sim, null, null, null, null, null, null, null, null, null)
		_:
			if notice_feed != null and sim.has_method(&"attach_notice_feed"):
				sim.call(&"attach_notice_feed", notice_feed)
			if item_ledger != null and sim.has_method(&"attach_item_ledger"):
				sim.call(&"attach_item_ledger", item_ledger)
			if weather_sim != null and sim.has_method(&"attach_weather_sim"):
				sim.call(&"attach_weather_sim", weather_sim)


func _bootstrap_world(_agrarian_id: String, sim: Object) -> void:
	if sim == null:
		return
	if sim.has_method(&"bind_chronicle"):
		sim.call(&"bind_chronicle", _effective_chronicle())


func _is_slot_active_in_sim(sim: Object, player_slot: int) -> bool:
	if sim == null or not is_valid_slot(player_slot):
		return false
	if sim.has_method(&"is_slot_active"):
		return bool(sim.call(&"is_slot_active", player_slot))
	if sim.has_method(&"has_slot"):
		return bool(sim.call(&"has_slot", player_slot))
	return false


func _join_slot_in_sim(_agrarian_id: String, sim: Object, prof: Dictionary) -> void:
	if sim == null or prof.is_empty():
		return
	var sl := int(prof["player_slot"])
	if _is_slot_active_in_sim(sim, sl):
		return
	var pid := int(prof["person_id"])
	var dname := String(prof["display_name"])
	var coin_amt := int(prof["coin_cp"])  # theme-lint: ok (slot balance key)
	var cult := String(prof["culture_id"])
	if sim.has_method(&"join_slot"):
		sim.call(&"join_slot", sl, pid, dname, coin_amt, cult)


func _collect_metrics(agrarian_id: String, sim: Object, player_slot: int, active: bool) -> Dictionary:
	var st: Dictionary = sim.call(&"get_slot_state", player_slot) as Dictionary if (active and sim.has_method(&"get_slot_state")) else {}
	var m: Dictionary = {
		"command_seq": int(st.get("command_seq", 0)),
		"funds_cp": int(st.get("coin_cp", 0)),  # theme-lint: ok (sim slot state field)
		"state_hash": String(sim.call(&"state_hash")) if sim.has_method(&"state_hash") else "",
	}
	match agrarian_id:
		"forestry_glassworks":  # theme-lint: ok (canonical agrarian id)
			m["compartments_count"] = (sim.call(&"list_compartment_ids") as Array).size()
			m["permits_count"] = (st.get("charter_ids", []) as Array).size()  # theme-lint: ok (ForestryGlassworksSim field)
			m["timber_tons"] = int(st.get("oak_timber_tons", 0)) + int(st.get("pine_cordwood_tons", 0))
			m["glass_panels"] = (st.get("glass_panel_ids", []) as Array).size()
			m["rafts_floated"] = (st.get("raft_shipment_ids", []) as Array).size()
		"hydropower_mills":
			m["sites_count"] = (sim.get(&"settlements") as Array).size() if sim.get(&"settlements") is Array else 0
			m["facilities_count"] = (st.get("owned_facility_ids", []) as Array).size()
			m["products_count"] = (st.get("minted_product_ids", []) as Array).size()
			var out_stock: Dictionary = st.get("output_stock", {}) as Dictionary if st.get("output_stock") is Dictionary else {}
			m["flour_sacks"] = int(out_stock.get("fine_bolted_flour", 0))
		"polder_dyke":
			m["polders_count"] = (sim.call(&"list_polder_ids") as Array).size()
			m["dykes_built"] = int(st.get("dykes_built", 0))
			m["polders_reclaimed"] = int(st.get("polders_reclaimed", 0))
			m["surges_held"] = int(st.get("storm_surges_held", 0))
		"saltworks_fishery":
			m["sites_count"] = (sim.call(&"list_site_ids") as Array).size()
			m["salt_stock"] = int(st.get("sea_salt_stock", 0)) + int(st.get("boiled_salt_stock", 0))
			m["cured_fish"] = int(st.get("cured_herring_stock", 0)) + int(st.get("smoked_stockfish_stock", 0))
			m["casks_count"] = (st.get("crown_cask_ids", []) as Array).size()  # theme-lint: ok (SaltworksFisherySim field)
		"viticulture":
			m["appellations_count"] = (sim.call(&"list_appellation_ids") as Array).size()
			m["harvests_count"] = (st.get("harvest_ids", []) as Array).size()
			m["barriques_count"] = (st.get("barrique_ids", []) as Array).size()
			m["cellar_lots"] = (st.get("cellar_lot_ids", []) as Array).size()
		"distillery_aquavitae":
			m["distilleries_count"] = (sim.call(&"list_distillery_ids") as Array).size()
			m["malt_batches"] = (st.get("malt_batch_ids", []) as Array).size()
			m["spirit_batches"] = (st.get("spirit_batch_ids", []) as Array).size()
			m["cask_lots"] = (st.get("cask_lot_ids", []) as Array).size()
		"royal_apiary":  # theme-lint: ok (canonical agrarian id)
			m["apiaries_count"] = (sim.call(&"list_apiary_ids") as Array).size()
			m["hives_active"] = int(st.get("hives_active", 0))
			m["harvests_count"] = (st.get("harvest_ids", []) as Array).size()
			m["brew_casks"] = int(st.get("metheglin_casks_brewed", 0))
		"botanical_orangery":
			m["orangeries_count"] = (sim.call(&"list_orangery_ids") as Array).size()
			m["grafts_taken"] = int(st.get("grafts_taken", 0))
			m["hypocaust_runs"] = (st.get("hypocaust_run_ids", []) as Array).size()
			m["baskets_harvested"] = int(st.get("winter_baskets_harvested", 0))
		"royal_icehouse":  # theme-lint: ok (canonical agrarian id)
			m["sites_count"] = (sim.call(&"list_site_ids") as Array).size()
			m["ice_lots"] = (st.get("lot_ids", []) as Array).size()
			m["winter_blocks"] = int(st.get("winter_clean_blocks", 0))
			m["summer_blocks"] = int(st.get("summer_vault_blocks", 0))
			m["sorbetto_batches"] = int(st.get("silky_sorbetto_batches", 0))
	return m


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out
