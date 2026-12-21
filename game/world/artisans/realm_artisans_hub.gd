class_name RealmArtisansHub
extends RefCounted
## Unified, lazy, strictly per-slot, deterministic facade over 12 standalone M12
## guild & master artisan craft simulation engines (`game/crafting/*`).
##
## Design guarantees:
##   - Zero startup cost: artisan craft sims are instantiated ONLY on first
##     `ensure_artisan()`, `execute_action()`, or `from_dict()` restore. Read-only
##     queries (`summary_for_slot()`, `artisan_snapshot()`, `get_artisan()`) and
##     `advance_ticks()` on unmounted sims NEVER force instantiation.
##   - MULTIPLAYER_READY: strictly keyed by `player_slot` (0..254); zero player
##     singletons; zero Nodes; zero raw engine RNG (`randf`/`randi`).
##   - Deterministic derived seeds (`world_seed ^ SALT`) per artisan and lossless
##     `$i64` persistence (`to_dict()` / `from_dict()`) with full transactional
##     rollback on corrupt or partial-failure snapshots.

const SCHEMA_FORMAT := "realm-artisans-hub/1"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

const CATEGORY_IDS: Array[String] = [
	"all",
	"metalwork",
	"kiln_glass",
	"fine_arts",
	"workshop_wares",
]

const ARTISAN_IDS: Array[String] = [
	"royal_armoury",  # theme-lint: ok (canonical artisan id)
	"goldsmith_lapidary",  # theme-lint: ok (canonical artisan id)
	"ceramics_majolica",
	"chandlers_perfumery",
	"buon_fresco",
	"horology_bell",
	"luthier_organ",
	"optics_lens",
	"papermill_vellum",
	"sculptor_foundry",  # theme-lint: ok (canonical artisan id)
	"tannery_saddlery",  # theme-lint: ok (canonical artisan id)
	"wheelwright_carriage",  # theme-lint: ok (canonical artisan id)
]

const ARTISAN_CATEGORIES := {
	"royal_armoury": "metalwork",  # theme-lint: ok (canonical artisan id)
	"goldsmith_lapidary": "metalwork",  # theme-lint: ok (canonical artisan id)
	"ceramics_majolica": "kiln_glass",
	"chandlers_perfumery": "workshop_wares",
	"buon_fresco": "fine_arts",
	"horology_bell": "metalwork",
	"luthier_organ": "fine_arts",
	"optics_lens": "kiln_glass",
	"papermill_vellum": "fine_arts",
	"sculptor_foundry": "kiln_glass",  # theme-lint: ok (canonical artisan id)
	"tannery_saddlery": "workshop_wares",  # theme-lint: ok (canonical artisan id)
	"wheelwright_carriage": "workshop_wares",  # theme-lint: ok (canonical artisan id)
}

const ARTISAN_SCRIPTS := {
	"royal_armoury": "res://crafting/armoury/royal_armoury_sim.gd",  # theme-lint: ok (canonical artisan id)
	"goldsmith_lapidary": "res://crafting/goldsmiths/goldsmith_lapidary_sim.gd",  # theme-lint: ok (canonical artisan id)
	"ceramics_majolica": "res://crafting/ceramics/ceramics_majolica_sim.gd",
	"chandlers_perfumery": "res://crafting/chandlers/chandlers_perfumery_sim.gd",
	"buon_fresco": "res://crafting/frescoes/buon_fresco_sim.gd",
	"horology_bell": "res://crafting/horology/horology_bell_sim.gd",
	"luthier_organ": "res://crafting/luthiers/luthier_organ_sim.gd",
	"optics_lens": "res://crafting/optics/optics_sim.gd",
	"papermill_vellum": "res://crafting/papermills/papermill_vellum_sim.gd",
	"sculptor_foundry": "res://crafting/sculptors/sculptor_foundry_sim.gd",  # theme-lint: ok (canonical artisan id)
	"tannery_saddlery": "res://crafting/tannery/tannery_saddlery_sim.gd",  # theme-lint: ok (canonical artisan id)
	"wheelwright_carriage": "res://crafting/wheelwrights/wheelwright_sim.gd",  # theme-lint: ok (canonical artisan id)
}

const ARTISAN_SALTS := {
	"royal_armoury": 0x61A7B8C9D0E11101,  # theme-lint: ok (canonical artisan id)
	"goldsmith_lapidary": 0x62B8C9D0E1F21203,  # theme-lint: ok (canonical artisan id)
	"ceramics_majolica": 0x63C9D0E1F2031305,
	"chandlers_perfumery": 0x64D0E1F203141407,
	"buon_fresco": 0x65E1F20314251509,
	"horology_bell": 0x66F203142536160B,
	"luthier_organ": 0x670314253647170D,
	"optics_lens": 0x681425364758180F,
	"papermill_vellum": 0x6925364758691911,
	"sculptor_foundry": 0x6A364758697A1A13,  # theme-lint: ok (canonical artisan id)
	"tannery_saddlery": 0x6B4758697A8B1B15,  # theme-lint: ok (canonical artisan id)
	"wheelwright_carriage": 0x6C58697A8B9C1C17,  # theme-lint: ok (canonical artisan id)
}

## Canonical primary action ops per artisan craft sim (3 registered CommandOps each).
const ARTISAN_VERBS := {
	"royal_armoury": ["armoury_forge_billet_plate", "armoury_heat_treat_quench", "armoury_ballistic_proof_test"],  # theme-lint: ok (canonical CommandOps ids)
	"goldsmith_lapidary": ["goldsmith_cut_gemstone", "goldsmith_fire_cloisonne_enamel", "goldsmith_assay_touchstone"],  # theme-lint: ok (canonical CommandOps ids)
	"ceramics_majolica": ["ceramics_dig_and_throw_greenware", "ceramics_mix_mineral_glaze", "ceramics_fire_bottle_kiln"],
	"chandlers_perfumery": ["chandlers_bleach_beeswax", "chandlers_boil_castile_soap", "chandlers_distill_perfume"],
	"buon_fresco": ["fresco_slake_lime_pit", "fresco_grind_mineral_pigment", "fresco_paint_giornata_plaster"],
	"horology_bell": ["horology_commission_clock", "horology_cast_bourdon_bell", "horology_craft_nav_instrument"],
	"luthier_organ": ["luthier_harvest_and_season_tonewood", "luthier_build_string_instrument", "luthier_cast_and_voice_pipe_organ"],
	"optics_lens": ["optics_commission_blank", "optics_grind_instrument", "optics_operate_lighthouse"],
	"papermill_vellum": ["papermill_stamp_rag_paper", "papermill_stretch_vellum", "papermill_brew_ink"],
	"sculptor_foundry": ["sculptor_quarry_marble", "sculptor_carve_pointing_statue", "sculptor_pour_lost_wax_bronze"],  # theme-lint: ok (canonical CommandOps ids)
	"tannery_saddlery": ["tannery_lay_bark_pit", "tannery_boil_cuir_bouilli", "tannery_craft_saddlery_or_boots"],  # theme-lint: ok (canonical CommandOps ids)
	"wheelwright_carriage": ["wheelwright_assemble_wheel", "wheelwright_shrink_fit_tire", "wheelwright_build_carriage"],  # theme-lint: ok (canonical CommandOps ids)
}

var world_seed: int = 1
var current_tick: int = 1440
var current_year: int = 100

## Registered per-slot metadata (`int player_slot -> Dictionary`) so lazily mounted sims auto-join.
var _slot_profiles: Dictionary = {}
## Mounted artisan sim instances (`String artisan_id -> Object`), strictly populated on demand.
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
			{"id": 83001, "tick": maxi(1, _tick - 720), "place": 4001, "text": "Craft wardens certified new weights and balances at Harrow Ford."},
			{"id": 83002, "tick": maxi(1, _tick - 480), "place": 4002, "text": "Timber and lime barges arrived along the Oakhaven river quay."},
			{"id": 83003, "tick": maxi(1, _tick - 240), "place": 4003, "text": "Saltmere stoneworks opened a fresh vein of pale quarry stone."},
			{"id": 83004, "tick": maxi(1, _tick - 120), "place": 4004, "text": "Cindercrest workshops lit their autumn kilns along the canal."},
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

	func get_factions() -> Array[Dictionary]:
		return get_realms()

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

static func is_valid_artisan(artisan_id: String) -> bool:
	return ARTISAN_SCRIPTS.has(artisan_id)


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func category_for(artisan_id: String) -> String:
	return String(ARTISAN_CATEGORIES.get(artisan_id, "workshop_wares"))


static func verbs_for(artisan_id: String) -> Array[String]:
	var out: Array[String] = []
	if ARTISAN_VERBS.has(artisan_id):
		for v in (ARTISAN_VERBS[artisan_id] as Array):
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


func is_mounted(artisan_id: String) -> bool:
	return _mounted.has(artisan_id) and _mounted[artisan_id] != null


func mounted_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _mounted.keys():
		if _mounted[k] != null:
			out.append(String(k))
	out.sort()
	return out


## Read-only accessor for an already-mounted sim; NEVER forces instantiation.
func get_artisan(artisan_id: String) -> Object:
	if not is_mounted(artisan_id):
		return null
	return _mounted[artisan_id]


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
	# Join ONLY currently mounted artisan sims (strictly preserves zero-startup laziness!)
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


func ensure_artisan(
	artisan_id: String,
	player_slot: int = -1,
	display_name: String = "",
	start_coin_cp: int = 5000,
	culture_id: String = "hearthfolk"
) -> Object:
	if not is_valid_artisan(artisan_id):
		return null

	if is_valid_slot(player_slot) and not _slot_profiles.has(player_slot):
		_register_slot_profile(player_slot, _default_person_id(player_slot), display_name, maxi(0, start_coin_cp), culture_id)

	var sim: Object = _mounted.get(artisan_id, null)
	if sim == null:
		sim = _instantiate_bare(artisan_id)
		if sim == null:
			return null
		_attach_live_hooks(artisan_id, sim)
		_bootstrap_world(artisan_id, sim)
		_mounted[artisan_id] = sim
		# Auto-join ALL registered slots in sorted order for strict determinism
		for sl: int in _sorted_int_keys(_slot_profiles):
			_join_slot_in_sim(artisan_id, sim, _slot_profiles[sl] as Dictionary)
	elif is_valid_slot(player_slot):
		_join_slot_in_sim(artisan_id, sim, _slot_profiles[player_slot] as Dictionary)

	return sim


func execute_action(
	player_slot: int,
	artisan_id: String,
	op: Variant,
	args: Dictionary = {}
) -> Dictionary:
	var op_str := String(op)
	var op_sn := StringName(op_str)
	if not is_valid_artisan(artisan_id):
		return {"ok": false, "artisan": artisan_id, "op": op_str, "result": {}, "error": "unknown_artisan"}
	if not is_valid_slot(player_slot):
		return {"ok": false, "artisan": artisan_id, "op": op_str, "result": {}, "error": "invalid_player_slot"}

	var sim := ensure_artisan(artisan_id, player_slot)
	if sim == null:
		return {"ok": false, "artisan": artisan_id, "op": op_str, "result": {}, "error": "artisan_mount_failed"}

	var prof: Dictionary = _slot_profiles[player_slot]
	var next_seq := int(prof.get("command_seq", 0)) + 1
	var raw_v: Variant = null

	match artisan_id:
		"royal_armoury", "papermill_vellum", "tannery_saddlery":  # theme-lint: ok (canonical artisan ids)
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, {
				"ledger": item_ledger,
				"weather_sim": weather_sim,
			})
		"goldsmith_lapidary":  # theme-lint: ok (canonical artisan id)
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, {
				"ledger": item_ledger,
			})
		"ceramics_majolica":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger)
		"chandlers_perfumery":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args)
		"buon_fresco", "wheelwright_carriage":  # theme-lint: ok (canonical artisan id)
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, {
				"ledger": item_ledger,
				"weather": weather_sim,
			})
		"horology_bell":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger)
		"luthier_organ":
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, null, weather_sim, null, null, null, item_ledger)
		"optics_lens":
			var opt_ctx := {
				"ledger": item_ledger,
				"weather": weather_sim,
			}
			if args.has("run_live_matter"):
				opt_ctx["run_live_matter"] = bool(args["run_live_matter"])
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, opt_ctx)
		"sculptor_foundry":  # theme-lint: ok (canonical artisan id)
			raw_v = sim.call(&"submit_command", player_slot, op_sn, args, item_ledger, weather_sim, {})
		_:
			if sim.has_method(&"submit_command"):
				raw_v = sim.call(&"submit_command", player_slot, op_sn, args)
			else:
				return {"ok": false, "artisan": artisan_id, "op": op_str, "result": {}, "error": "unsupported_dispatch"}

	var res: Dictionary = raw_v as Dictionary if raw_v is Dictionary else {}
	var ok := bool(res.get("ok", false))
	var err := ""
	if ok:
		prof["command_seq"] = next_seq
	else:
		err = String(res.get("error", res.get("reason", "action_failed")))

	return {
		"ok": ok,
		"artisan": artisan_id,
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
		if aid == "chandlers_perfumery" and weather_sim != null and sim.has_method(&"sync_weather_from_sim"):
			sim.call(&"sync_weather_from_sim", weather_sim)
		stepped.append(aid)

	return {
		"delta_ticks": delta_ticks,
		"current_tick": current_tick,
		"current_day": new_day,
		"stepped": stepped,
	}


## Read-only single-artisan snapshot. NEVER mounts unless `mount_if_needed == true`.
func artisan_snapshot(artisan_id: String, player_slot: int, mount_if_needed: bool = false) -> Dictionary:
	var cat := category_for(artisan_id)
	if not is_valid_artisan(artisan_id):
		return {"id": artisan_id, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}
	if mount_if_needed and not is_mounted(artisan_id):
		ensure_artisan(artisan_id, player_slot)
	if not is_mounted(artisan_id):
		return {"id": artisan_id, "category": cat, "mounted": false, "slot_active": false, "metrics": {}}

	var sim: Object = _mounted[artisan_id]
	var active := _is_slot_active_in_sim(sim, player_slot)
	var metrics := _collect_metrics(artisan_id, sim, player_slot, active)
	return {
		"id": artisan_id,
		"category": cat,
		"mounted": true,
		"slot_active": active,
		"metrics": metrics,
	}


## Strictly read-only per-slot summary across all 12 artisans. NEVER forces mount of unmounted sims!
func summary_for_slot(player_slot: int) -> Dictionary:
	var items: Array[Dictionary] = []
	var by_id: Dictionary = {}
	var mounted_count := 0
	var engaged_count := 0

	for aid: String in ARTISAN_IDS:
		var snap := artisan_snapshot(aid, player_slot, false)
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
		"total_artisans": ARTISAN_IDS.size(),
		"mounted_count": mounted_count,
		"engaged_count": engaged_count,
		"mounted_ids": mounted_ids(),
		"artisans": by_id,
		"items": items,
	}


func all_summaries(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for aid: String in ARTISAN_IDS:
		out.append(artisan_snapshot(aid, player_slot, false))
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

	var art_out: Dictionary = {}
	for aid: String in mounted_ids():
		var sim: Object = _mounted[aid]
		if sim != null and sim.has_method(&"export_state_dict"):
			art_out[aid] = sim.call(&"export_state_dict")

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"slot_profiles": prof_out,
		"artisans": art_out,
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
			"display_name": String(pd.get("display_name", "Artisan_%d" % sl)),
			"coin_cp": int(coin_v),  # theme-lint: ok (slot balance key)
			"culture_id": String(pd.get("culture_id", "hearthfolk")),
			"command_seq": int(seq_v),
		}

	var raw_arts: Variant = d.get("artisans", {})
	if not (raw_arts is Dictionary):
		return {"ok": false, "reason": "corrupt_artisans_table"}

	# Capture prior snapshot & stage every mounted artisan into fresh instances BEFORE touching live state.
	# If ANY artisan fails validation or import_state_dict(), live state remains 100% atomically untouched!
	var prior_seed := world_seed
	var prior_tick := current_tick
	var prior_year := current_year
	var prior_profiles := _slot_profiles
	var prior_mounted := _mounted
	var prior_fallback := _fallback_chronicle

	var staged_mounted: Dictionary = {}
	var art_keys: Array[String] = []
	for k in (raw_arts as Dictionary).keys():
		art_keys.append(String(k))
	art_keys.sort()

	for aid: String in art_keys:
		if not is_valid_artisan(aid):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "unknown_artisan:%s" % aid}
		var snap_v: Variant = (raw_arts as Dictionary)[aid]
		if not (snap_v is Dictionary):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "corrupt_artisan_snapshot:%s" % aid}
		var fresh_sim := _instantiate_bare_with_params(aid, new_seed, new_tick, new_year)
		if fresh_sim == null or not fresh_sim.has_method(&"import_state_dict"):
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "artisan_instantiate_failed:%s" % aid}
		var imp_v: Variant = fresh_sim.call(&"import_state_dict", snap_v)
		if not (imp_v is Dictionary) or not bool((imp_v as Dictionary).get("ok", false)):
			var sub_err := String((imp_v as Dictionary).get("error", "import_failed")) if (imp_v is Dictionary) else "import_non_dict"
			_restore_prior_state(prior_seed, prior_tick, prior_year, prior_profiles, prior_mounted, prior_fallback)
			return {"ok": false, "reason": "artisan_import_failed:%s:%s" % [aid, sub_err]}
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
# Internal Per-Artisan Adapters
# ==============================================================================

func _default_person_id(player_slot: int) -> int:
	return (0x4D << 56) | (RealmRng.draw_u64(world_seed, player_slot + 41, RealmRng.STREAM_SYS_ID_SALT, 1, 0) & 0x00FFFFFFFFFFFFFF)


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
		clean_name = String(prev.get("display_name", "Artisan_%d" % player_slot))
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


func _instantiate_bare(artisan_id: String) -> Object:
	return _instantiate_bare_with_params(artisan_id, world_seed, current_tick, current_year)


func _instantiate_bare_with_params(artisan_id: String, p_seed: int, p_tick: int, p_year: int) -> Object:
	if not ARTISAN_SCRIPTS.has(artisan_id):
		return null
	var script_res: Variant = load(String(ARTISAN_SCRIPTS[artisan_id]))
	if script_res == null or not (script_res is GDScript):
		return null
	var derived_seed := p_seed ^ int(ARTISAN_SALTS[artisan_id])
	return (script_res as GDScript).new(derived_seed, p_tick, p_year)


func _attach_live_hooks(artisan_id: String, sim: Object) -> void:
	if sim == null:
		return
	match artisan_id:
		"goldsmith_lapidary":  # theme-lint: ok (canonical artisan id)
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, null, null, null)
		"chandlers_perfumery":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, weather_sim, null, null, null, null, null, null)
		"buon_fresco":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, null, weather_sim, null)
		"optics_lens":
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, weather_sim, null, null, null, null, null)
		"wheelwright_carriage":  # theme-lint: ok (canonical artisan id)
			if sim.has_method(&"attach_subsystems"):
				sim.call(&"attach_subsystems", notice_feed, item_ledger, null, null, null, null, null, null, weather_sim, null)
		_:
			if notice_feed != null and sim.has_method(&"attach_notice_feed"):
				sim.call(&"attach_notice_feed", notice_feed)
			if item_ledger != null and sim.has_method(&"attach_item_ledger"):
				sim.call(&"attach_item_ledger", item_ledger)
			if weather_sim != null and sim.has_method(&"attach_weather_sim"):
				sim.call(&"attach_weather_sim", weather_sim)


func _bootstrap_world(artisan_id: String, sim: Object) -> void:
	if sim == null or artisan_id == "optics_lens":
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


func _join_slot_in_sim(_artisan_id: String, sim: Object, prof: Dictionary) -> void:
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


func _collect_metrics(artisan_id: String, sim: Object, player_slot: int, active: bool) -> Dictionary:
	var st: Dictionary = sim.call(&"get_slot_state", player_slot) as Dictionary if (active and sim.has_method(&"get_slot_state")) else {}
	var m: Dictionary = {
		"command_seq": int(st.get("command_seq", 0)),
		"funds_cp": int(st.get("coin_cp", 0)),  # theme-lint: ok (sim slot state field)
		"state_hash": String(sim.call(&"state_hash")) if sim.has_method(&"state_hash") else "",
	}
	match artisan_id:
		"royal_armoury":  # theme-lint: ok (canonical artisan id)
			m["arsenals_count"] = (sim.get(&"arsenals") as Array).size() if sim.get(&"arsenals") is Array else 0
			m["pieces_count"] = (st.get("owned_piece_ids", []) as Array).size()
			m["proofs_passed"] = int(st.get("proof_passed_count", 0))
			m["contracts_delivered"] = int(st.get("contracts_delivered", 0))
		"goldsmith_lapidary":  # theme-lint: ok (canonical artisan id)
			m["workshops_count"] = (sim.call(&"list_workshop_ids") as Array).size()
			m["gems_cut"] = int(st.get("gems_cut_count", 0))
			m["enamels_vitrified"] = int(st.get("enamels_vitrified", 0))
			m["hallmarks_earned"] = int(st.get("hallmarks_earned", 0))
		"ceramics_majolica":
			m["potteries_count"] = (sim.call(&"list_pottery_ids") as Array).size()
			m["batches_count"] = (st.get("batch_ids", []) as Array).size()
			m["flawless_firings"] = int(st.get("flawless_firings", 0))
			m["tilesets_count"] = (st.get("tileset_ids", []) as Array).size()
		"chandlers_perfumery":
			m["workshops_count"] = (sim.call(&"list_workshop_ids") as Array).size()
			m["wax_batches_count"] = (st.get("wax_batch_ids", []) as Array).size()
			m["soap_batches_cured"] = int(st.get("soap_batches_cured", 0))
			m["perfumes_distilled"] = int(st.get("perfumes_distilled", 0))
		"buon_fresco":
			m["workshops_count"] = (sim.call(&"list_workshop_ids") as Array).size()
			m["lime_batches_aged"] = int(st.get("lime_batches_aged", 0))
			m["pigments_ground"] = int(st.get("pigments_ground", 0))
			m["cycles_carbonated"] = int(st.get("cycles_carbonated", 0))
		"horology_bell":
			m["towers_count"] = (sim.get(&"cathedrals") as Array).size() if sim.get(&"cathedrals") is Array else 0  # theme-lint: ok (HorologyBellSim field)
			m["clocks_count"] = (st.get("owned_clock_ids", []) as Array).size()
			m["bells_count"] = (st.get("owned_bell_ids", []) as Array).size()
			m["instruments_count"] = (st.get("owned_instrument_ids", []) as Array).size()
		"luthier_organ":
			m["ateliers_count"] = (sim.call(&"list_atelier_ids") as Array).size()
			m["tonewood_lots_count"] = (st.get("tonewood_lot_ids", []) as Array).size()
			m["instruments_count"] = (st.get("instrument_ids", []) as Array).size()
			m["organs_installed"] = int(st.get("organs_installed", 0))
		"optics_lens":
			m["blanks_commissioned"] = int(st.get("blanks_commissioned", 0))
			m["instruments_ground"] = int(st.get("instruments_ground", 0))
			m["lighthouses_maintained"] = int(st.get("lighthouses_maintained", 0))
		"papermill_vellum":
			m["mills_count"] = (sim.call(&"list_mill_ids") as Array).size()
			m["reams_stamped"] = int(st.get("reams_stamped_clean", 0))
			m["vellum_packs"] = int(st.get("vellum_packs_stretched", 0))
			m["ink_batches_count"] = (st.get("ink_batch_ids", []) as Array).size()
		"sculptor_foundry":  # theme-lint: ok (canonical artisan id)
			m["sites_count"] = (sim.call(&"list_site_ids") as Array).size()
			m["monoliths_extracted"] = int(st.get("monoliths_extracted", 0))
			m["statues_carved"] = int(st.get("statues_carved", 0))
			m["casts_completed"] = int(st.get("flawless_bronze_casts", 0))  # theme-lint: ok (SculptorFoundrySim field)
		"tannery_saddlery":  # theme-lint: ok (canonical artisan id)
			m["yards_count"] = (sim.get(&"yards") as Array).size() if sim.get(&"yards") is Array else 0
			m["batches_count"] = (st.get("owned_batch_ids", []) as Array).size()
			m["cuir_count"] = (st.get("owned_cuir_ids", []) as Array).size()
			m["products_count"] = (st.get("owned_product_ids", []) as Array).size()
		"wheelwright_carriage":  # theme-lint: ok (canonical artisan id)
			m["workshops_count"] = (sim.get(&"workshops") as Array).size() if sim.get(&"workshops") is Array else 0
			m["wheels_count"] = (st.get("wheel_ids", []) as Array).size()
			m["carriages_count"] = (st.get("carriage_ids", []) as Array).size()  # theme-lint: ok (WheelwrightCarriageSim field)
			m["dispatches_count"] = (st.get("dispatch_ids", []) as Array).size()
	return m


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out
