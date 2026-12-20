class_name RealmEnterpriseHub
extends RefCounted
## Unified, lazy, strictly per-slot, deterministic facade over 12 flagship Tier-2 M12
## frontier, estate, craft, trade, cultural, and mercenary simulation engines.
##
## Design guarantees:
##   - Zero startup cost: enterprises are instantiated ONLY on first `ensure_enterprise()`,
##     `execute_action()`, or `from_dict()` restore. Read-only summaries on unmounted
##     enterprises never trigger instantiation.
##   - MULTIPLAYER_READY: strictly keyed by `player_slot` (0..254); zero player singletons;
##     zero Nodes; zero raw engine RNG (`randf`/`randi`).
##   - Deterministic derived seeds (`world_seed ^ SALT`) per enterprise and lossless `$i64`
##     persistence (`to_dict()` / `from_dict()`) with full transactional rollback on corrupt
##     or partial-failure snapshots.

const SCHEMA_FORMAT := "realm-enterprise-hub/1"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

const ENTERPRISE_IDS: Array[String] = [
	"manor_estate",  # theme-lint: ok (canonical enterprise id)
	"mining_foundry",  # theme-lint: ok (canonical enterprise id)
	"culinary_brewing",
	"herbalism",
	"excavation",
	"caravan_routes",
	"cartography",
	"post_roads",
	"festival_tourney",  # theme-lint: ok (canonical enterprise id)
	"monastic_abbey",  # theme-lint: ok (canonical enterprise id)
	"library_press",
	"mercenary_company",  # theme-lint: ok (canonical enterprise id)
]

const ENTERPRISE_SCRIPTS := {
	"manor_estate": "res://livelihoods/estates/manor_estate_sim.gd",  # theme-lint: ok (canonical enterprise id)
	"mining_foundry": "res://livelihoods/mining/mining_foundry_sim.gd",  # theme-lint: ok (canonical enterprise id)
	"culinary_brewing": "res://livelihoods/culinary/culinary_brewing_sim.gd",
	"herbalism": "res://world/botany/herbalism_sim.gd",
	"excavation": "res://world/archaeology/excavation_sim.gd",
	"caravan_routes": "res://world/caravans/caravan_route_sim.gd",
	"cartography": "res://travel/cartography/cartography_sim.gd",
	"post_roads": "res://travel/postroads/post_roads_sim.gd",
	"festival_tourney": "res://world/festivals/festival_tourney_sim.gd",  # theme-lint: ok (canonical enterprise id)
	"monastic_abbey": "res://world/monasteries/monastic_abbey_sim.gd",  # theme-lint: ok (canonical enterprise id)
	"library_press": "res://world/libraries/library_press_sim.gd",
	"mercenary_company": "res://combat/mercenaries/mercenary_company_sim.gd",  # theme-lint: ok (canonical enterprise id)
}

const ENTERPRISE_SALTS := {
	"manor_estate": 0x16A7B8C9D0E10119,  # theme-lint: ok (canonical enterprise id)
	"mining_foundry": 0x27B8C9D0E1F2021B,  # theme-lint: ok (canonical enterprise id)
	"culinary_brewing": 0x38C9D0E1F203031D,
	"herbalism": 0x49D0E1F20314041F,
	"excavation": 0x5AE1F20314250521,
	"caravan_routes": 0x6BF2031425360623,
	"cartography": 0x7C03142536470725,
	"post_roads": 0x1D14253647580827,
	"festival_tourney": 0x2E25364758690929,  # theme-lint: ok (canonical enterprise id)
	"monastic_abbey": 0x3F364758697A0A2B,  # theme-lint: ok (canonical enterprise id)
	"library_press": 0x404758697A8B0B2D,
	"mercenary_company": 0x5158697A8B9C0C2F,  # theme-lint: ok (canonical enterprise id)
}

## Canonical primary action ops per enterprise (mirrors each sim's registered CommandOps).
const ENTERPRISE_VERBS := {
	"manor_estate": ["estate_purchase_deed", "estate_assign_room", "estate_hire_retainer"],  # theme-lint: ok (canonical enterprise id)
	"mining_foundry": ["mining_prospect_and_stake", "mining_shore_and_equip", "mining_excavate_shift"],  # theme-lint: ok (canonical enterprise id)
	"culinary_brewing": ["culinary_cook_dish", "culinary_brew_cask", "culinary_bottle_vintage"],
	"herbalism": ["botany_forage_specimen", "botany_dry_herb", "botany_record_herbal"],
	"excavation": ["arch_survey_site", "arch_excavate_layer", "arch_restore_artifact"],
	"caravan_routes": ["caravan_accept_escort", "caravan_trade_enroute", "caravan_pay_toll"],
	"cartography": ["carto_explore_step", "carto_place_pin", "carto_bind_trade_map"],
	"post_roads": ["post_build_infrastructure", "post_dispatch_courier", "post_set_bridge_toll"],
	"festival_tourney": ["festival_enter_tourney", "festival_dice_wager", "festival_commission_ballad"],  # theme-lint: ok (canonical CommandOps ids)
	"monastic_abbey": ["abbey_endow_and_cultivate", "abbey_enshrine_relic", "abbey_infirmary_triage"],  # theme-lint: ok (canonical CommandOps ids)
	"library_press": ["lib_compose_treatise", "lib_bind_manuscript", "lib_print_edition"],
	"mercenary_company": ["merc_charter_company", "merc_sign_contract", "merc_march_resupply"],  # theme-lint: ok (canonical CommandOps ids)
}

var world_seed: int = 1
var current_tick: int = 1440
var current_year: int = 100

var _estate_day_accum: int = 0

## Registered per-slot metadata (`int player_slot -> Dictionary`) so lazily mounted sims auto-join.
var _slot_profiles: Dictionary = {}
## Mounted enterprise sim instances (`String ent_id -> Object`), strictly populated on demand.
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
			{"id": 82001, "tick": maxi(1, _tick - 720), "place": 4001, "text": "A border battle flared along the Harrow Ford crossing during the autumn war."},
			{"id": 82002, "tick": maxi(1, _tick - 480), "place": 4002, "text": "Timber convoys cleared the Oakhaven highway after seasonal storms."},
			{"id": 82003, "tick": maxi(1, _tick - 240), "place": 4003, "text": "Saltmere wardens repaired the stone pier and counted incoming casks."},
			{"id": 82004, "tick": maxi(1, _tick - 120), "place": 4004, "text": "Old foundation ruins surfaced below Cindercrest after an earlier fire."},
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


func attach_chronicle(ch: Object) -> void:
	chronicle = ch


func attach_notice_feed(p_feed: NoticeFeed) -> void:
	notice_feed = p_feed
	for ent_id: String in mounted_ids():
		_attach_live_hooks(ent_id, _mounted[ent_id])


func attach_item_ledger(p_ledger: ItemLedger) -> void:
	item_ledger = p_ledger
	for ent_id: String in mounted_ids():
		_attach_live_hooks(ent_id, _mounted[ent_id])


func attach_weather_sim(p_weather: WeatherClimateSim) -> void:
	weather_sim = p_weather
	for ent_id: String in mounted_ids():
		_attach_live_hooks(ent_id, _mounted[ent_id])


func apply_knobs(overrides: Dictionary) -> void:
	if overrides == null or overrides.is_empty():
		return
	for k: Variant in overrides.keys():
		_config_overrides[String(k)] = overrides[k]
	for ent_id: String in mounted_ids():
		var sim: Object = _mounted[ent_id]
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

static func is_valid_enterprise(ent_id: String) -> bool:
	return ENTERPRISE_SCRIPTS.has(ent_id)


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func verbs_for(ent_id: String) -> Array[String]:
	var out: Array[String] = []
	if ENTERPRISE_VERBS.has(ent_id):
		for v in (ENTERPRISE_VERBS[ent_id] as Array):
			out.append(String(v))
	return out


func is_mounted(ent_id: String) -> bool:
	return _mounted.has(ent_id) and _mounted[ent_id] != null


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


func ensure_enterprise(
	ent_id: String,
	player_slot: int = -1,
	display_name: String = "",
	coin_cp: int = 1500,
	culture_id: String = "hearthfolk"
) -> Object:
	if not is_valid_enterprise(ent_id):
		return null

	if is_valid_slot(player_slot) and not _slot_profiles.has(player_slot):
		_register_slot_profile(player_slot, _default_person_id(player_slot), display_name, maxi(0, coin_cp), culture_id)

	var sim: Object = _mounted.get(ent_id, null)
	if sim == null:
		sim = _instantiate_bare(ent_id)
		if sim == null:
			return null
		_attach_live_hooks(ent_id, sim)
		if not _config_overrides.is_empty() and sim.has_method(&"apply_knobs"):
			sim.call(&"apply_knobs", _config_overrides)
		_bootstrap_world(ent_id, sim)
		_mounted[ent_id] = sim
		# Auto-join all registered slots in sorted order for strict determinism
		for sl: int in _sorted_int_keys(_slot_profiles):
			_join_slot_in_sim(ent_id, sim, _slot_profiles[sl] as Dictionary)
	elif is_valid_slot(player_slot):
		_join_slot_in_sim(ent_id, sim, _slot_profiles[player_slot] as Dictionary)

	return sim


func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	coin_cp: int = 1500,
	culture_id: String = "hearthfolk"
) -> void:
	if not is_valid_slot(player_slot) or coin_cp < 0:
		return
	var prof := _register_slot_profile(player_slot, person_id, display_name, coin_cp, culture_id)
	# Join into ONLY currently mounted enterprises (strictly preserves laziness!)
	for ent_id: String in mounted_ids():
		_join_slot_in_sim(ent_id, _mounted[ent_id], prof)


func execute_action(
	player_slot: int,
	ent_id: String,
	op: StringName,
	args: Dictionary = {}
) -> Dictionary:
	var op_str := String(op)
	if not is_valid_enterprise(ent_id):
		return {"ok": false, "enterprise": ent_id, "op": op_str, "result": {}, "error": "unknown_enterprise"}
	if not is_valid_slot(player_slot):
		return {"ok": false, "enterprise": ent_id, "op": op_str, "result": {}, "error": "invalid_player_slot"}

	var sim := ensure_enterprise(ent_id, player_slot)
	if sim == null:
		return {"ok": false, "enterprise": ent_id, "op": op_str, "result": {}, "error": "enterprise_mount_failed"}

	var prof: Dictionary = _slot_profiles[player_slot]
	var next_seq := int(prof.get("command_seq", 0)) + 1
	var raw_v: Variant = null

	match ent_id:
		"manor_estate", "excavation", "cartography":  # theme-lint: ok (canonical enterprise id)
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger)
		"mining_foundry":  # theme-lint: ok (canonical enterprise id)
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger, weather_sim)
		"culinary_brewing":
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger, null)
		"herbalism":
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger, null, null)
		"caravan_routes":
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger, _effective_chronicle())
		"festival_tourney":  # theme-lint: ok (canonical enterprise id)
			raw_v = sim.call(&"submit_command", player_slot, op, args, item_ledger, _effective_chronicle(), null)
		"post_roads", "monastic_abbey", "library_press", "mercenary_company":  # theme-lint: ok (canonical enterprise ids)
			raw_v = sim.call(&"submit_command", player_slot, op, args)
		_:
			if sim.has_method(&"submit_command"):
				raw_v = sim.call(&"submit_command", player_slot, op, args)
			else:
				return {"ok": false, "enterprise": ent_id, "op": op_str, "result": {}, "error": "unsupported_dispatch"}

	var res: Dictionary = raw_v as Dictionary if raw_v is Dictionary else {}
	var ok := bool(res.get("ok", false))
	var err := ""
	if ok:
		prof["command_seq"] = next_seq
	else:
		err = String(res.get("error", res.get("reason", "action_failed")))

	return {
		"ok": ok,
		"enterprise": ent_id,
		"op": op_str,
		"result": res,
		"error": err,
	}


@warning_ignore("integer_division")
func advance_days(days: int, p_weather_sim: Object = null, _p_ledger: Object = null) -> Dictionary:
	var stepped: Array[String] = []
	if days <= 0:
		return {"days": 0, "stepped": stepped}

	current_tick += days * TICKS_PER_DAY
	var eff_weather: WeatherClimateSim = p_weather_sim as WeatherClimateSim if p_weather_sim is WeatherClimateSim else weather_sim
	var eff_ch := _effective_chronicle()

	for ent_id: String in mounted_ids():
		var sim: Object = _mounted[ent_id]
		match ent_id:
			"manor_estate":  # theme-lint: ok (canonical enterprise id)
				_estate_day_accum += days
				var weeks := mini(52, _estate_day_accum / 7)
				if weeks > 0:
					_estate_day_accum -= weeks * 7
					var eids: Array = sim.call(&"list_estate_ids")
					var ticked_any := false
					for _w in range(weeks):
						for eid_v in eids:
							var eid := int(eid_v)
							var ed: Dictionary = sim.call(&"get_estate", eid)
							if not ed.is_empty() and not bool(ed.get("sold", false)):
								sim.call(&"tick_weekly", eid, eff_weather)
								ticked_any = true
					if ticked_any:
						stepped.append(ent_id)
			"culinary_brewing":
				sim.call(&"advance_days", days)
				stepped.append(ent_id)
			"herbalism":
				if eff_weather != null:
					sim.call(&"sync_weather_from_sim", eff_weather)
				sim.call(&"step_days", days, false)
				stepped.append(ent_id)
			"caravan_routes":
				for _d in range(days):
					sim.call(&"step_ticks", TICKS_PER_DAY, eff_ch)
				stepped.append(ent_id)
			"cartography":
				if eff_weather != null:
					sim.call(&"sync_from_weather", eff_weather)
					stepped.append(ent_id)
			"post_roads":
				sim.call(&"advance_hours", days * 24)
				stepped.append(ent_id)
			"festival_tourney":  # theme-lint: ok (canonical enterprise id)
				var first_s := _first_chronicle_settlement(eff_ch)
				sim.call(&"sync_season_from_tick", current_tick, int(first_s["id"]), String(first_s["name"]), eff_ch)
				stepped.append(ent_id)
			"monastic_abbey":  # theme-lint: ok (canonical enterprise id)
				sim.call(&"advance_days", days)
				stepped.append(ent_id)
			_:
				pass

	return {
		"days": days,
		"stepped": stepped,
	}


func enterprise_snapshot(ent_id: String, player_slot: int, mount_if_needed: bool = false) -> Dictionary:
	if not is_valid_enterprise(ent_id):
		return {"id": ent_id, "mounted": false, "slot_active": false, "metrics": {}}
	if mount_if_needed and not is_mounted(ent_id):
		ensure_enterprise(ent_id, player_slot)
	if not is_mounted(ent_id):
		return {"id": ent_id, "mounted": false, "slot_active": false, "metrics": {}}

	var sim: Object = _mounted[ent_id]
	var active := _is_slot_active_in_sim(ent_id, sim, player_slot)
	var metrics := _collect_metrics(ent_id, sim, player_slot, active)
	return {
		"id": ent_id,
		"mounted": true,
		"slot_active": active,
		"metrics": metrics,
	}


func all_summaries(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ent_id: String in ENTERPRISE_IDS:
		out.append(enterprise_snapshot(ent_id, player_slot, false))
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

	var ent_out: Dictionary = {}
	for ent_id: String in mounted_ids():
		var sim: Object = _mounted[ent_id]
		if sim != null and sim.has_method(&"export_state_dict"):
			ent_out[ent_id] = sim.call(&"export_state_dict")

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"tick": current_tick,
		"year": current_year,
		"estate_day_accum": _estate_day_accum,
		"slot_profiles": prof_out,
		"enterprises": ent_out,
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

	var e_acc_v: Variant = d.get("estate_day_accum", 0)
	if (e_acc_v is bool) or not (e_acc_v is int) or int(e_acc_v) < 0:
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

	var raw_ents: Variant = d.get("enterprises", {})
	if not (raw_ents is Dictionary):
		return false

	# Stage every mounted enterprise into fresh instances BEFORE touching live state.
	# If ANY enterprise fails validation or import_state_dict(), live state remains 100% untouched!
	var staged_mounted: Dictionary = {}
	var ent_keys: Array[String] = []
	for k in (raw_ents as Dictionary).keys():
		ent_keys.append(String(k))
	ent_keys.sort()

	for ent_id: String in ent_keys:
		if not is_valid_enterprise(ent_id):
			return false
		var snap_v: Variant = (raw_ents as Dictionary)[ent_id]
		if not (snap_v is Dictionary):
			return false
		var fresh_sim := _instantiate_bare_with_params(ent_id, new_seed, new_tick, new_year)
		if fresh_sim == null or not fresh_sim.has_method(&"import_state_dict"):
			return false
		var imp_v: Variant = fresh_sim.call(&"import_state_dict", snap_v)
		if not (imp_v is Dictionary) or not bool((imp_v as Dictionary).get("ok", false)):
			return false
		staged_mounted[ent_id] = fresh_sim

	# Atomic commit after 100% validation & staging success
	world_seed = new_seed
	current_tick = new_tick
	current_year = new_year
	_estate_day_accum = int(e_acc_v)
	_slot_profiles = staged_profiles
	_mounted = staged_mounted
	_fallback_chronicle = null

	for ent_id: String in mounted_ids():
		_attach_live_hooks(ent_id, _mounted[ent_id])
	return true


# ==============================================================================
# Internal Per-Enterprise Adapters
# ==============================================================================

func _default_person_id(player_slot: int) -> int:
	return (0x4B << 56) | (RealmRng.draw_u64(world_seed, player_slot + 29, RealmRng.STREAM_SYS_ID_SALT, 1, 0) & 0x00FFFFFFFFFFFFFF)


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


func _first_chronicle_settlement(eff_ch: Object) -> Dictionary:
	if eff_ch != null and eff_ch.has_method(&"get_settlements"):
		var raw_s: Variant = eff_ch.call(&"get_settlements")
		if raw_s is Array and not (raw_s as Array).is_empty():
			var sd: Variant = (raw_s as Array)[0]
			if sd is Dictionary:
				return {
					"id": int((sd as Dictionary).get("id", 4001)),
					"name": String((sd as Dictionary).get("name", "Harrow Ford")),
				}
	return {"id": 4001, "name": "Harrow Ford"}


func _instantiate_bare(ent_id: String) -> Object:
	return _instantiate_bare_with_params(ent_id, world_seed, current_tick, current_year)


func _instantiate_bare_with_params(ent_id: String, p_seed: int, p_tick: int, p_year: int) -> Object:
	if not ENTERPRISE_SCRIPTS.has(ent_id):
		return null
	var script_res: Variant = load(String(ENTERPRISE_SCRIPTS[ent_id]))
	if script_res == null or not (script_res is GDScript):
		return null
	var derived_seed := p_seed ^ int(ENTERPRISE_SALTS[ent_id])
	match ent_id:
		"culinary_brewing", "herbalism":
			return (script_res as GDScript).new(derived_seed, p_tick, true)
		"caravan_routes", "festival_tourney", "mercenary_company":  # theme-lint: ok (canonical enterprise ids)
			return (script_res as GDScript).new(derived_seed, p_tick)
		_:
			return (script_res as GDScript).new(derived_seed, p_tick, p_year)


func _attach_live_hooks(ent_id: String, sim: Object) -> void:
	if sim == null:
		return
	if notice_feed != null and sim.has_method(&"attach_notice_feed"):
		sim.call(&"attach_notice_feed", notice_feed)
	if item_ledger != null and sim.has_method(&"attach_item_ledger"):
		sim.call(&"attach_item_ledger", item_ledger)
	if weather_sim != null:
		if ent_id == "herbalism" and sim.has_method(&"sync_weather_from_sim"):
			sim.call(&"sync_weather_from_sim", weather_sim)
		elif ent_id == "cartography" and sim.has_method(&"sync_from_weather"):
			sim.call(&"sync_from_weather", weather_sim)
	match ent_id:
		"post_roads":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, weather_sim, null, null, null, null, null)
		"monastic_abbey":  # theme-lint: ok (canonical enterprise id)
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, weather_sim, null, null)
		"mercenary_company":  # theme-lint: ok (canonical enterprise id)
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, weather_sim, null, null, null, null)
		_:
			pass


func _bootstrap_world(ent_id: String, sim: Object) -> void:
	var eff_ch := _effective_chronicle()
	var first_s := _first_chronicle_settlement(eff_ch)
	var first_sid := int(first_s["id"])
	var first_sname := String(first_s["name"])

	match ent_id:
		"manor_estate", "mining_foundry":  # theme-lint: ok (canonical enterprise ids)
			sim.call(&"bind_chronicle", eff_ch)
		"herbalism":
			if weather_sim != null:
				sim.call(&"sync_weather_from_sim", weather_sim)
			else:
				sim.call(&"set_climate_state", "Spring", "clear", 0, 150)
			sim.call(&"spawn_patch", "sunbloom", "temperate_meadow", 120, 80, first_sid)
			sim.call(&"spawn_patch", "feverfew", "temperate_meadow", 180, 140, first_sid)
			sim.call(&"spawn_patch", "crimson_bloodcap", "mixed_forest", 240, 210, first_sid)
			sim.call(&"spawn_patch", "frostleaf", "alpine", 310, 260, first_sid)
		"excavation":
			sim.call(&"generate_sites_from_chronicle", eff_ch, {"max_sites": 3})
		"caravan_routes":
			sim.call(&"sync_from_chronicle", eff_ch)
			var setls_dict: Dictionary = sim.get(&"settlements") as Dictionary if sim.get(&"settlements") is Dictionary else {}
			var sids := _sorted_int_keys(setls_dict)
			if sids.size() >= 2:
				sim.call(&"dispatch_caravan", sids[0], sids[1], "covered_trade_wagon")  # theme-lint: ok (CaravanRouteSim assembly id)
				var dst_b := sids[2] if sids.size() >= 3 else sids[0]
				sim.call(&"dispatch_caravan", sids[1], dst_b, "pack_mule_train")  # theme-lint: ok (CaravanRouteSim assembly id)
		"cartography":
			sim.call(&"sync_from_chronicle", eff_ch)
			if weather_sim != null:
				sim.call(&"sync_from_weather", weather_sim)
		"post_roads", "monastic_abbey", "library_press", "mercenary_company":  # theme-lint: ok (canonical enterprise ids)
			sim.call(&"sync_from_chronicle", eff_ch)
		"festival_tourney":  # theme-lint: ok (canonical enterprise id)
			sim.call(&"ingest_chronicle_lore", eff_ch)
			sim.call(&"sync_season_from_tick", current_tick, first_sid, first_sname, eff_ch)
			sim.call(&"create_tournament", first_sid, eff_ch)  # theme-lint: ok (FestivalTourneySim method name)
		_:
			pass


func _is_slot_active_in_sim(_ent_id: String, sim: Object, player_slot: int) -> bool:
	if sim == null or not is_valid_slot(player_slot):
		return false
	if sim.has_method(&"is_slot_active"):
		return bool(sim.call(&"is_slot_active", player_slot))
	if sim.has_method(&"has_slot"):
		return bool(sim.call(&"has_slot", player_slot))
	return false


func _join_slot_in_sim(ent_id: String, sim: Object, prof: Dictionary) -> void:
	if sim == null or prof.is_empty():
		return
	var sl := int(prof["player_slot"])
	if _is_slot_active_in_sim(ent_id, sim, sl):
		return
	var pid := int(prof["person_id"])
	var dname := String(prof["display_name"])
	var coin_amt := int(prof["coin_cp"])  # theme-lint: ok (slot balance key)
	var cult := String(prof["culture_id"])

	match ent_id:
		"manor_estate", "mining_foundry", "excavation", "cartography", "festival_tourney":  # theme-lint: ok (canonical enterprise ids)
			sim.call(&"join_slot", sl, pid, dname, coin_amt, cult)
		"culinary_brewing":
			sim.call(&"join_slot", sl, pid, dname, coin_amt, cult)
			_stock_starter_pantry(sim, sl, cult)
		"herbalism":
			sim.call(&"join_slot", sl, pid, dname)
		"caravan_routes", "mercenary_company":  # theme-lint: ok (canonical enterprise id)
			sim.call(&"join_slot", sl, pid, dname, coin_amt)
		"post_roads":
			sim.call(&"register_slot", sl, dname, "Postmaster", cult, coin_amt, pid)
		"monastic_abbey":  # theme-lint: ok (canonical enterprise id)
			sim.call(&"register_slot", sl, dname, "Patron", cult, coin_amt, pid)
		"library_press":
			sim.call(&"register_slot", sl, dname, "Scholar", cult, coin_amt, pid)
		_:
			pass


func _stock_starter_pantry(sim: Object, player_slot: int, culture_id: String) -> void:
	if sim == null or not sim.has_method(&"get_culture_tradition") or not sim.has_method(&"stock_pantry"):
		return
	var starter: Dictionary = {}
	var cultures: Array[String] = ["hearthfolk"]
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult != "" and not (clean_cult in cultures):
		cultures.append(clean_cult)
	for cid: String in cultures:
		var trad: Dictionary = sim.call(&"get_culture_tradition", cid) as Dictionary
		if trad.is_empty():
			continue
		for req_k: String in ["dish_pantry_req", "brew_pantry_req"]:
			var req_v: Variant = trad.get(req_k, {})
			if req_v is Dictionary:
				for ing_k in (req_v as Dictionary).keys():
					var ik := String(ing_k)
					starter[ik] = int(starter.get(ik, 0)) + int((req_v as Dictionary)[ing_k]) * 2
	if not starter.is_empty():
		sim.call(&"stock_pantry", player_slot, starter)


func _collect_metrics(ent_id: String, sim: Object, player_slot: int, active: bool) -> Dictionary:
	var st: Dictionary = sim.call(&"get_slot_state", player_slot) as Dictionary if (active and sim.has_method(&"get_slot_state")) else {}
	var m: Dictionary = {
		"command_seq": int(st.get("command_seq", 0)),
		"funds_cp": int(st.get("coin_cp", st.get("treasury_cp", 0))),  # theme-lint: ok (sim slot state field)
		"state_hash": String(sim.call(&"state_hash")) if sim.has_method(&"state_hash") else "",
	}
	match ent_id:
		"manor_estate":  # theme-lint: ok (canonical enterprise id)
			m["estates_count"] = (sim.call(&"list_estate_ids") as Array).size()
			m["owned_estates_count"] = (st.get("owned_estate_ids", []) as Array).size()
			m["settlements_count"] = (sim.get(&"settlements") as Array).size() if sim.get(&"settlements") is Array else 0
			m["rest_sessions"] = int(st.get("rest_sessions", 0))
		"mining_foundry":  # theme-lint: ok (canonical enterprise id)
			m["claims_count"] = (sim.call(&"list_claim_ids") as Array).size()
			m["owned_claims_count"] = (st.get("owned_claim_ids", []) as Array).size()
			m["bullion_minted_count"] = (st.get("minted_bullion_ids", []) as Array).size()
			m["royalty_paid_cp"] = int(st.get("royalty_paid_cp", 0))
		"culinary_brewing":
			m["traditions_count"] = (sim.call(&"list_cultures") as Array).size()
			m["dishes_cooked"] = int(st.get("total_dishes_cooked", 0))
			m["casks_brewed"] = int(st.get("total_casks_brewed", 0))
			m["bottles_cellared"] = int(st.get("total_bottles_cellared", 0))
			m["banquets_hosted"] = int(st.get("total_banquets_hosted", 0))
		"herbalism":
			m["biomes_count"] = (sim.call(&"biome_ids") as Array).size()
			var pmap: Variant = sim.get(&"patches")
			m["patches_count"] = (pmap as Dictionary).size() if pmap is Dictionary else 0
			m["forages_completed"] = int(st.get("forages_completed", 0))
			m["herbs_dried"] = int(st.get("herbs_dried", 0))
			var cat_v: Variant = st.get("herbal_catalog", {})
			m["catalog_entries"] = (cat_v as Dictionary).size() if cat_v is Dictionary else 0
		"excavation":
			m["sites_count"] = (sim.call(&"list_site_ids") as Array).size()
			m["surveyed_sites_count"] = (st.get("surveyed_site_ids", []) as Array).size()
			m["finds_count"] = (st.get("find_ids", []) as Array).size()
			m["artifacts_count"] = (st.get("artifact_ids", []) as Array).size()
			m["scholarly_prestige"] = int(st.get("scholarly_prestige", 0))
		"caravan_routes":
			m["caravans_count"] = (sim.call(&"list_caravans") as Array).size()
			m["active_escorts_count"] = (st.get("active_escort_ids", []) as Array).size()
			m["completed_escorts"] = int(st.get("completed_escorts", 0))
			m["enroute_trades"] = int(st.get("enroute_trades", 0))
		"cartography":
			m["coverage_bps"] = int(sim.call(&"get_coverage_bps", player_slot)) if active else 0
			m["steps_taken"] = int(st.get("steps_taken", 0))
			var pins_v: Variant = st.get("pins", {})
			m["pins_count"] = (pins_v as Dictionary).size() if pins_v is Dictionary else 0
			m["folios_count"] = (st.get("bound_folio_ids", []) as Array).size()
		"post_roads":
			m["corridors_count"] = (sim.call(&"list_corridor_keys") as Array).size()
			m["waystations_built"] = int(st.get("waystations_built", 0))
			m["dispatches_sent"] = int(st.get("dispatches_sent", 0))
			m["dispatches_delivered"] = int(st.get("dispatches_delivered", 0))
		"festival_tourney":  # theme-lint: ok (canonical enterprise id)
			m["season_token"] = String(sim.get(&"current_season")).to_lower()
			m["tourney_entries"] = int(st.get("tourney_entries", 0))  # theme-lint: ok (FestivalTourneySim field)
			m["ballads_commissioned"] = int(st.get("ballads_commissioned", 0))
			m["renown"] = int(st.get("renown", 0))
		"monastic_abbey":  # theme-lint: ok (canonical enterprise id)
			m["abbeys_count"] = (sim.call(&"list_abbey_ids") as Array).size()  # theme-lint: ok (MonasticAbbeySim method)
			m["patron_abbeys_count"] = (st.get("patron_abbeys", []) as Array).size()  # theme-lint: ok (MonasticAbbeySim field)
			m["piety_bp"] = int(st.get("piety_bp", 0))
			m["herbs_harvested"] = int(st.get("herbs_harvested", 0))
		"library_press":
			m["books_count"] = (sim.call(&"list_books") as Array).size()  # theme-lint: ok (LibraryPressSim method)
			m["authored_count"] = (st.get("authored_book_ids", []) as Array).size()  # theme-lint: ok (LibraryPressSim field)
			m["editions_count"] = (sim.call(&"list_editions") as Array).size()
			m["scholarly_prestige"] = int(st.get("scholarly_prestige", 0))
		"mercenary_company":  # theme-lint: ok (canonical enterprise id)
			m["open_contracts_count"] = (sim.call(&"list_contracts", "open") as Array).size()
			m["companies_count"] = (st.get("company_ids", []) as Array).size()
			m["contracts_completed"] = int(st.get("contracts_completed", 0))
			m["battles_won"] = int(st.get("battles_won", 0))
	return m


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out
