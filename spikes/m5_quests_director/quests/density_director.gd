class_name SituationDensityDirector
extends RefCounted
## M5 Situation Density Director & Multi-Settlement Valley Pacing Engine.
## Reads `data/quests/director.json`, `data/quests/situation_kinds.json`, and `data/config/schema.json`.
## Enforces:
##   - Valley-wide & per-settlement concurrent Situation caps (even during crisis surges!)
##   - Per-kind global & per-settlement cooldowns (anti-spam)
##   - Kind variety diversity weights & 30-day template anti-repetition (high Shannon entropy)
##   - Dark-template tone knob scaling (`content.dark_events = 0` -> strictly 0 dark templates;
##     `content.gore` is display-only and never alters selection or hashes)
##   - Dynamic Chronicle world-stress response (famine, war, lair overflow, unrest)
##   - Director quiet-period nudges (`QST_Director` stream, arrival + steady cadences)
##   - Strictly MULTIPLAYER_READY.md per-slot tracking keyed by `player_slot: int` (ZERO singletons)
##   - Lossless deterministic JSON save/load with embedded 64-bit checksum & adversarial hardening.

const _Catalog = preload("res://quests/m5_quest_catalog.gd")
const _BeatEngine = preload("res://quests/m5_beat_engine.gd")
const _Rng = preload("res://core/quest_rng.gd")
const _TextFormat = preload("res://core/text_format.gd")

const TICKS_PER_HOUR := _TextFormat.TICKS_PER_HOUR
const TICKS_PER_DAY := _TextFormat.TICKS_PER_DAY
const TICKS_PER_YEAR := _TextFormat.TICKS_PER_YEAR

const DIRECTOR_STRENGTH_SCALE := {
	"off": 0.0,
	"gentle": 0.5,
	"normal": 1.0,
	"insistent": 1.8,
}

const DEFAULT_VALLEY_SETTLEMENTS := [
	{"id": 1001, "name": "Draidor", "tier": 2, "neighbors": [1002, 1003]},
	{"id": 1002, "name": "Belorgard", "tier": 2, "neighbors": [1001, 1004]},
	{"id": 1003, "name": "Wilarwyn", "tier": 1, "neighbors": [1001, 1004, 1005]},
	{"id": 1004, "name": "Uliias", "tier": 2, "neighbors": [1002, 1003, 1005]},
	{"id": 1005, "name": "Beloias", "tier": 1, "neighbors": [1003, 1004]},
]

## Stress affinities: how famine, war, lair_overflow, and unrest shift Situation kind probabilities.
const STRESS_KIND_BOOSTS := {
	"famine": {"shortage": 2.4, "debt": 1.5, "caravan_missing": 1.4, "heresy": 1.3},
	"war": {"siege": 2.6, "plot_forming": 1.7, "succession": 1.6, "feud": 1.3, "missing_person": 1.4},
	"lair_overflow": {"threat": 2.5, "missing_person": 1.6, "caravan_missing": 1.5, "lost_item": 1.3},
	"unrest": {"feud": 1.8, "plot_forming": 1.7, "heresy": 1.6, "ambition_blocked": 1.4, "debt": 1.4},
}

var catalog: _Catalog
var beat_engine: _BeatEngine
var world_seed: int = 1
var current_tick: int = TICKS_PER_YEAR * 2  # Start at Year 2 Day 1 cleanly
var next_situation_id: int = 500001

# Configurable knobs (initialized from data/config/schema.json + data/quests/director.json)
var density_knob: float = 1.0
var director_strength_name: String = "normal"
var director_strength: float = 1.0
var dark_events_knob: float = 1.0
var gore_tier: String = "low"
var moot_enabled: bool = true
var opening_hook: bool = true
var arrival_director_days: int = 2
var shared_party_credit: bool = false

# Pacing budgets (strictly enforced unless `director_bypass == true` for negative control!)
var valley_concurrent_cap: int = 6
var per_settlement_cap: int = 2
var kind_cooldown_days: int = 3
var settlement_kind_cooldown_days: int = 10
var template_repeat_window_days: int = 30
var max_dark_share: float = 0.55
var director_bypass: bool = false  # ONLY set true for Gate Q3 negative control!

# Valley settlements & world stress
var _settlements: Dictionary = {}       # settlement_id: int -> Dictionary
var _notables_by_id: Dictionary = {}
var _notables_by_setl: Dictionary = {}
var _world_stress: Dictionary = {
	"famine": 0.05,
	"war": 0.05,
	"lair_overflow": 0.05,
	"unrest": 0.05,
}

# Cooldown & variety tracking
var _last_kind_spawn_day: Dictionary = {}            # kind: String -> day: int
var _last_setl_kind_spawn_day: Dictionary = {}       # "sid:kind": String -> day: int
var _recent_kind_history: Array[Dictionary] = []     # [{day, kind, settlement_id, is_dark}]
var _recent_template_history: Array[Dictionary] = [] # [{day, settlement_id, template_id}]

# Director quiet-check & nudge telemetry
var _quiet_checks: int = 0
var _nudges_today: int = 0
var _last_nudge_day: int = -1
var _nudge_counts: Dictionary = {}
var _total_nudges: int = 0
var _cap_violations: int = 0
var _cooldown_violations: int = 0
var _start_day: int = 0

# Strictly MULTIPLAYER_READY.md per-slot tracking (ZERO player singletons!)
var _player_slots: Dictionary = {}      # player_slot: int -> Slot Dictionary


func _init(quest_catalog: _Catalog = null, seed_val: int = 1) -> void:
	catalog = quest_catalog if quest_catalog != null else _Catalog.new()
	if not catalog.loaded:
		catalog.load_all()
	world_seed = seed_val
	beat_engine = _BeatEngine.new(catalog, world_seed)
	density_knob = float(catalog.get_knob_default("quests.density", 1.0))
	director_strength_name = String(catalog.get_knob_default("quests.director_strength", "normal"))
	director_strength = float(DIRECTOR_STRENGTH_SCALE.get(director_strength_name, 1.0))
	dark_events_knob = float(catalog.get_knob_default("content.dark_events", 1.0))
	gore_tier = String(catalog.get_knob_default("content.gore", "low"))
	moot_enabled = bool(catalog.get_knob_default("quests.moot_enabled", true))
	opening_hook = bool(catalog.get_knob_default("quests.opening_hook", true))
	arrival_director_days = int(catalog.get_knob_default("quests.arrival_director_days", 2))
	_start_day = current_tick / TICKS_PER_DAY
	setup_default_valley()


func setup_default_valley() -> void:
	_settlements.clear()
	_notables_by_id.clear()
	_notables_by_setl.clear()
	for s in DEFAULT_VALLEY_SETTLEMENTS:
		var sid := int(s["id"])
		_settlements[sid] = {
			"id": sid,
			"name": String(s["name"]),
			"tier": int(s["tier"]),
			"neighbors": (s["neighbors"] as Array).duplicate(),
			"stress": 0.05,
			"famine": false,
			"besieged": false,
		}
		_notables_by_setl[sid] = []
		var base_nid := sid * 100
		var local_names := [
			String(_BeatEngine.MALE_GIVEN_NAMES[(sid + 1) % _BeatEngine.MALE_GIVEN_NAMES.size()]) + " of " + String(s["name"]),
			String(_BeatEngine.FEMALE_GIVEN_NAMES[(sid + 3) % _BeatEngine.FEMALE_GIVEN_NAMES.size()]) + " of " + String(s["name"]),
			String(_BeatEngine.RIVAL_NAMES[sid % _BeatEngine.RIVAL_NAMES.size()]),
		]
		for ni in local_names.size():
			var nrec := {"id": base_nid + ni, "name": local_names[ni], "residence": sid, "role": "official" if ni == 0 else "merchant"}
			_notables_by_id[base_nid + ni] = nrec
			(_notables_by_setl[sid] as Array).append(nrec)


## Read-only bridge importing live Chronicle settlements, notables, and stress metrics (SIM_CONTRACT §17).
func sync_valley_from_chronicle(chronicle: Object, max_settlements: int = 5) -> Dictionary:
	if chronicle == null or not chronicle.has_method("get_settlements"):
		return {"ok": false, "error": "invalid Chronicle object"}
	if max_settlements <= 0:
		return {"ok": false, "error": "max_settlements must be >= 1"}
	var live_setls: Variant = chronicle.get_settlements()
	if not (live_setls is Array) or (live_setls as Array).is_empty():
		return {"ok": false, "error": "Chronicle returned 0 settlements"}
	var live_arr: Array = live_setls
	var new_settlements: Dictionary = {}
	var new_notables_by_id: Dictionary = {}
	var new_notables_by_setl: Dictionary = {}
	var picked_ids: Array[int] = []
	var count := mini(max_settlements, live_arr.size())
	var famine_hits := 0
	var siege_hits := 0
	var unrest_sum := 0.0
	for i in count:
		if not (live_arr[i] is Dictionary):
			continue
		var s: Dictionary = live_arr[i]
		var sid := int(s.get("id", 1001 + i))
		picked_ids.append(sid)
		var is_fam := bool(s.get("famine", false))
		var is_bsg := bool(s.get("besieged", false))
		var unr := clampf(float(s.get("unrest", 0.0)), 0.0, 1.0)
		if is_fam:
			famine_hits += 1
		if is_bsg:
			siege_hits += 1
		unrest_sum += unr
		new_settlements[sid] = {
			"id": sid,
			"name": String(s.get("name", "Town %d" % i)),
			"tier": int(s.get("tier", 1)),
			"neighbors": [],
			"stress": clampf(unr + (0.45 if is_fam else 0.0) + (0.5 if is_bsg else 0.0), 0.0, 1.0),
			"famine": is_fam,
			"besieged": is_bsg,
		}
		new_notables_by_setl[sid] = []

	if picked_ids.is_empty():
		return {"ok": false, "error": "Chronicle returned no valid settlement records"}

	# Link road graph ring + cross-links deterministically across the valley settlements
	for i in picked_ids.size():
		var sid := picked_ids[i]
		var nbs: Array = []
		if picked_ids.size() > 1:
			nbs.append(picked_ids[(i + 1) % picked_ids.size()])
			var prev := picked_ids[(i + picked_ids.size() - 1) % picked_ids.size()]
			if not (prev in nbs):
				nbs.append(prev)
		(new_settlements[sid] as Dictionary)["neighbors"] = nbs

	if chronicle.has_method("get_notables"):
		for n_v in chronicle.get_notables(200):
			if n_v is Dictionary:
				var nd: Dictionary = n_v
				var res_id := int(nd.get("residence", 0))
				if new_notables_by_setl.has(res_id):
					var nid := int(nd.get("id", 0))
					var rec := {"id": nid, "name": String(nd.get("name", "")), "residence": res_id, "role": String(nd.get("role", "merchant"))}
					new_notables_by_id[nid] = rec
					(new_notables_by_setl[res_id] as Array).append(rec)

	_settlements = new_settlements
	_notables_by_id = new_notables_by_id
	_notables_by_setl = new_notables_by_setl
	current_tick = int(chronicle.get_tick())
	_start_day = current_tick / TICKS_PER_DAY
	_world_stress["famine"] = clampf(float(famine_hits) / float(maxi(1, picked_ids.size())), 0.0, 1.0)
	_world_stress["war"] = clampf(float(siege_hits) / float(maxi(1, picked_ids.size())), 0.0, 1.0)
	_world_stress["unrest"] = clampf(unrest_sum / float(maxi(1, picked_ids.size())), 0.0, 1.0)
	return {"ok": true, "settlements_loaded": picked_ids.size(), "settlement_ids": picked_ids}


static func _is_finite_num(v: Variant) -> bool:
	return _BeatEngine._is_finite_num(v)


static func _is_valid_int(v: Variant) -> bool:
	return _BeatEngine._is_valid_int(v)


func configure(cfg: Dictionary) -> Dictionary:
	if not (cfg is Dictionary):
		return {"ok": false, "error": "config must be a Dictionary"}

	# Validate every field into local candidates FIRST for strict atomicity!
	var new_density := density_knob
	var new_ds_name := director_strength_name
	var new_ds := director_strength
	var new_dark := dark_events_knob
	var new_gore := gore_tier
	var new_vcap := valley_concurrent_cap
	var new_scap := per_settlement_cap
	var new_kcd := kind_cooldown_days
	var new_skcd := settlement_kind_cooldown_days
	var new_moot := moot_enabled
	var new_bypass := director_bypass
	var new_shared := shared_party_credit

	if cfg.has("density"):
		var raw_d: Variant = cfg["density"]
		if not _is_finite_num(raw_d):
			return {"ok": false, "error": "invalid density knob"}
		var d := float(raw_d)
		if d < 0.0 or d > 3.0:
			return {"ok": false, "error": "invalid density knob"}
		new_density = d
	if cfg.has("director_strength"):
		var ds_v: Variant = cfg["director_strength"]
		if ds_v is String:
			if not DIRECTOR_STRENGTH_SCALE.has(String(ds_v)):
				return {"ok": false, "error": "unknown director_strength '%s'" % String(ds_v)}
			new_ds_name = String(ds_v)
			new_ds = float(DIRECTOR_STRENGTH_SCALE[new_ds_name])
		elif _is_finite_num(ds_v):
			var dsf := float(ds_v)
			if dsf < 0.0 or dsf > 3.0:
				return {"ok": false, "error": "invalid numeric director_strength"}
			new_ds = dsf
		else:
			return {"ok": false, "error": "invalid director_strength type"}
	if cfg.has("dark_events"):
		var raw_dk: Variant = cfg["dark_events"]
		if not _is_finite_num(raw_dk):
			return {"ok": false, "error": "invalid dark_events knob"}
		var dk := float(raw_dk)
		if dk < 0.0 or dk > 3.0:
			return {"ok": false, "error": "invalid dark_events knob"}
		new_dark = dk
	if cfg.has("gore_tier"):
		var raw_gt: Variant = cfg["gore_tier"]
		if not (raw_gt is String):
			return {"ok": false, "error": "invalid gore_tier"}
		var gt := String(raw_gt)
		if not (gt in ["off", "low", "full"]):
			return {"ok": false, "error": "invalid gore_tier"}
		new_gore = gt
	if cfg.has("valley_concurrent_cap"):
		var raw_vc: Variant = cfg["valley_concurrent_cap"]
		if not _is_valid_int(raw_vc):
			return {"ok": false, "error": "invalid valley_concurrent_cap"}
		var vc := int(raw_vc)
		if vc < 1 or vc > 64:
			return {"ok": false, "error": "invalid valley_concurrent_cap"}
		new_vcap = vc
	if cfg.has("per_settlement_cap"):
		var raw_sc: Variant = cfg["per_settlement_cap"]
		if not _is_valid_int(raw_sc):
			return {"ok": false, "error": "invalid per_settlement_cap"}
		var sc := int(raw_sc)
		if sc < 1 or sc > 16:
			return {"ok": false, "error": "invalid per_settlement_cap"}
		new_scap = sc
	if cfg.has("kind_cooldown_days"):
		var raw_kc: Variant = cfg["kind_cooldown_days"]
		if not _is_valid_int(raw_kc):
			return {"ok": false, "error": "invalid kind_cooldown_days"}
		var kc := int(raw_kc)
		if kc < 0 or kc > 60:
			return {"ok": false, "error": "invalid kind_cooldown_days"}
		new_kcd = kc
	if cfg.has("settlement_kind_cooldown_days"):
		var raw_skc: Variant = cfg["settlement_kind_cooldown_days"]
		if not _is_valid_int(raw_skc):
			return {"ok": false, "error": "invalid settlement_kind_cooldown_days"}
		var skc := int(raw_skc)
		if skc < 0 or skc > 90:
			return {"ok": false, "error": "invalid settlement_kind_cooldown_days"}
		new_skcd = skc
	if cfg.has("moot_enabled"):
		if not (cfg["moot_enabled"] is bool):
			return {"ok": false, "error": "invalid moot_enabled"}
		new_moot = bool(cfg["moot_enabled"])
	if cfg.has("director_bypass"):
		if not (cfg["director_bypass"] is bool):
			return {"ok": false, "error": "invalid director_bypass"}
		new_bypass = bool(cfg["director_bypass"])
	if cfg.has("shared_party_credit"):
		if not (cfg["shared_party_credit"] is bool):
			return {"ok": false, "error": "invalid shared_party_credit"}
		new_shared = bool(cfg["shared_party_credit"])

	var be_cfg := {
		"dark_events": new_dark,
		"gore_tier": new_gore,
	}
	if cfg.has("clock_speed"):
		be_cfg["clock_speed"] = cfg["clock_speed"]
	if cfg.has("twist_rate"):
		be_cfg["twist_rate"] = cfg["twist_rate"]
	if cfg.has("complication_rate"):
		be_cfg["complication_rate"] = cfg["complication_rate"]
	var be_val := beat_engine.validate_knobs(be_cfg)
	if not bool(be_val["ok"]):
		return {"ok": false, "error": String(be_val["error"])}

	# Commit atomically
	density_knob = new_density
	director_strength_name = new_ds_name
	director_strength = new_ds
	dark_events_knob = new_dark
	gore_tier = new_gore
	valley_concurrent_cap = new_vcap
	per_settlement_cap = new_scap
	kind_cooldown_days = new_kcd
	settlement_kind_cooldown_days = new_skcd
	moot_enabled = new_moot
	director_bypass = new_bypass
	shared_party_credit = new_shared
	return beat_engine.configure_knobs(be_cfg)


func set_world_stress(stress: Dictionary) -> Dictionary:
	if not (stress is Dictionary):
		return {"ok": false, "error": "stress must be a Dictionary"}
	for k: String in ["famine", "war", "lair_overflow", "unrest"]:
		if stress.has(k):
			var raw_v: Variant = stress[k]
			if not _is_finite_num(raw_v):
				return {"ok": false, "error": "invalid stress.%s (must be numeric in 0..1)" % k}
			var v := float(raw_v)
			if v < 0.0 or v > 1.0:
				return {"ok": false, "error": "invalid stress.%s (must be in 0..1)" % k}
	for k: String in ["famine", "war", "lair_overflow", "unrest"]:
		if stress.has(k):
			_world_stress[k] = float(stress[k])
	return {"ok": true, "error": ""}


func get_world_stress_level() -> float:
	return clampf(
		(float(_world_stress["famine"]) + float(_world_stress["war"]) + float(_world_stress["lair_overflow"]) + float(_world_stress["unrest"])) * 0.25,
		0.0,
		1.0
	)


# ------------------------------------------------------------------ MULTIPLAYER_READY Per-Slot API
func join_player(player_slot: int, focus_settlement_id: int, actor_name := "") -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "invalid negative player_slot %d" % player_slot}
	if _player_slots.has(player_slot) and bool((_player_slots[player_slot] as Dictionary).get("active", false)):
		return {"ok": false, "error": "player_slot %d is already active" % player_slot}
	if not _settlements.has(focus_settlement_id):
		return {"ok": false, "error": "unknown focus_settlement_id %d" % focus_settlement_id}
	var nm := actor_name if not actor_name.strip_edges().is_empty() else "Traveller %d" % player_slot
	_player_slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"actor_name": nm,
		"focus_settlement_id": focus_settlement_id,
		"reputation": 0,
		"fame": 0.0,
		"infamy": 0.0,
		"coin": 100,
		"exposed_quests": [],
		"accepted_quests": {},   # quest_id -> {status, accepted_tick, closed_tick, choice_id, resolved_by_slot, player_linked}
		"pinned_quest_id": "",
		"next_seq": 1,
	}
	return {"ok": true, "player_slot": player_slot, "focus_settlement_id": focus_settlement_id}


func leave_player(player_slot: int) -> Dictionary:
	if player_slot < 0 or not _player_slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot %d" % player_slot}
	var st: Dictionary = _player_slots[player_slot]
	if not bool(st.get("active", false)):
		return {"ok": false, "error": "player_slot %d already inactive" % player_slot}
	st["active"] = false
	_player_slots[player_slot] = st
	return {"ok": true, "player_slot": player_slot}


func set_player_focus(player_slot: int, settlement_id: int) -> Dictionary:
	if not _is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is not active" % player_slot}
	if not _settlements.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id %d" % settlement_id}
	var st: Dictionary = _player_slots[player_slot]
	st["focus_settlement_id"] = settlement_id
	_player_slots[player_slot] = st
	return {"ok": true}


func accept_quest(player_slot: int, quest_id: String) -> Dictionary:
	if not _is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is not active" % player_slot}
	var q := beat_engine.get_quest(quest_id)
	if q.is_empty():
		return {"ok": false, "error": "unknown quest_id %s" % quest_id}
	if String(q.get("state", "")) != "active":
		return {"ok": false, "error": "cannot accept terminal quest %s (%s)" % [quest_id, String(q.get("state", ""))]}
	var st: Dictionary = _player_slots[player_slot]
	var acc: Dictionary = st["accepted_quests"]
	if acc.has(quest_id):
		return {"ok": false, "error": "slot %d already accepted %s" % [player_slot, quest_id]}
	acc[quest_id] = {
		"quest_id": quest_id,
		"situation_kind": String(q.get("situation_kind", "")),
		"settlement_id": int(q.get("settlement_id", 0)),
		"status": "active",
		"accepted_tick": current_tick,
		"closed_tick": -1,
		"choice_id": "",
		"resolved_by_slot": -1,
		"player_linked": false,
		"branch_hash": String(q.get("branch_hash", "")),
	}
	st["accepted_quests"] = acc
	if not (quest_id in (st["exposed_quests"] as Array)):
		(st["exposed_quests"] as Array).append(quest_id)
	if String(st.get("pinned_quest_id", "")).is_empty():
		st["pinned_quest_id"] = quest_id
	st["next_seq"] = int(st.get("next_seq", 1)) + 1
	_player_slots[player_slot] = st
	return {"ok": true, "quest_id": quest_id, "player_slot": player_slot}


func advance_quest_beat(player_slot: int, quest_id: String) -> Dictionary:
	if not _is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is not active" % player_slot}
	var st: Dictionary = _player_slots[player_slot]
	var acc: Dictionary = st["accepted_quests"]
	if not acc.has(quest_id):
		return {"ok": false, "error": "slot %d has not accepted %s" % [player_slot, quest_id]}
	var res := beat_engine.advance_beat(quest_id, player_slot, current_tick)
	if not bool(res["ok"]):
		return res
	var entry: Dictionary = acc[quest_id]
	entry["branch_hash"] = String(res["branch_hash"])
	acc[quest_id] = entry
	st["accepted_quests"] = acc
	st["next_seq"] = int(st.get("next_seq", 1)) + 1
	_player_slots[player_slot] = st
	return res


func resolve_quest_branch(player_slot: int, quest_id: String, choice_id: String) -> Dictionary:
	if not _is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is not active" % player_slot}
	var st: Dictionary = _player_slots[player_slot]
	var acc: Dictionary = st["accepted_quests"]
	if not acc.has(quest_id):
		return {"ok": false, "error": "slot %d has not accepted %s" % [player_slot, quest_id]}
	var res := beat_engine.resolve_quest(quest_id, player_slot, choice_id, current_tick)
	if not bool(res["ok"]):
		return res
	var rpay: Dictionary = res["resolution"]
	# Update acting slot
	var entry: Dictionary = acc[quest_id]
	entry["status"] = "resolved"
	entry["closed_tick"] = current_tick
	entry["choice_id"] = choice_id
	entry["resolved_by_slot"] = player_slot
	entry["player_linked"] = true
	entry["branch_hash"] = String(res["branch_hash"])
	acc[quest_id] = entry
	st["accepted_quests"] = acc
	st["coin"] = int(st.get("coin", 0)) + int(rpay.get("coin_reward", 0))
	st["fame"] = snappedf(float(st.get("fame", 0.0)) + float(rpay.get("fame_delta", 0.0)), 0.0001)
	st["infamy"] = snappedf(float(st.get("infamy", 0.0)) + float(rpay.get("infamy_delta", 0.0)), 0.0001)
	st["reputation"] = int(st.get("reputation", 0)) + int(rpay.get("reputation_delta", 0))
	st["next_seq"] = int(st.get("next_seq", 1)) + 1
	if String(st.get("pinned_quest_id", "")) == quest_id:
		st["pinned_quest_id"] = _first_active_slot_quest(acc)
	_player_slots[player_slot] = st

	# Shared-world synchronization: ONLY update OTHER slots that explicitly subscribed to `quest_id`!
	for other_slot: int in slot_ids():
		if other_slot == player_slot:
			continue
		var ost: Dictionary = _player_slots[other_slot]
		var oacc: Dictionary = ost["accepted_quests"]
		if not oacc.has(quest_id):
			continue
		var oent: Dictionary = oacc[quest_id]
		if String(oent.get("status", "")) != "active":
			continue
		if shared_party_credit:
			oent["status"] = "resolved"
			oent["player_linked"] = true
		else:
			oent["status"] = "moot"
			oent["player_linked"] = false
		oent["closed_tick"] = current_tick
		oent["resolved_by_slot"] = player_slot
		oent["branch_hash"] = String(res["branch_hash"])
		oacc[quest_id] = oent
		ost["accepted_quests"] = oacc
		if String(ost.get("pinned_quest_id", "")) == quest_id:
			ost["pinned_quest_id"] = _first_active_slot_quest(oacc)
		_player_slots[other_slot] = ost

	return res


func resolve_quest_moot(quest_id: String, solver_label: String, cause_summary: String) -> Dictionary:
	var res := beat_engine.resolve_moot(quest_id, solver_label, cause_summary, current_tick)
	if not bool(res["ok"]):
		return res
	_sync_moot_or_fail_to_slots(quest_id, "moot", String(res["branch_hash"]))
	return res


func get_slot_state(player_slot: int) -> Dictionary:
	if not _player_slots.has(player_slot):
		return {}
	return (_player_slots[player_slot] as Dictionary).duplicate(true)


func slot_ids() -> Array[int]:
	var ids: Array[int] = []
	for k in _player_slots.keys():
		ids.append(int(k))
	ids.sort()
	return ids


func slot_hash(player_slot: int) -> String:
	return _Rng.to_hex64(_Rng.hash_variant(get_slot_state(player_slot)))


# ------------------------------------------------------------------ Director Spawning, Pacing & 120-Day Sim
## Spawns one explicit or Director-chosen Situation into the valley, enforcing all pacing caps
## and cooldowns unless `director_bypass == true` (negative control!).
func try_spawn_situation(forced_kind := "", forced_settlement_id: int = 0, forced_template_id := "", forced_twist_id := "") -> Dictionary:
	var day := current_tick / TICKS_PER_DAY
	if _settlements.is_empty():
		return {"ok": false, "blocked_by": "no_settlements"}
	if forced_settlement_id < 0:
		return {"ok": false, "blocked_by": "unknown_settlement"}
	if not forced_template_id.is_empty() and not catalog.all_templates.has(forced_template_id):
		return {"ok": false, "blocked_by": "unknown_template"}
	if not forced_twist_id.is_empty():
		if not catalog.all_templates.has(forced_twist_id) or (not forced_template_id.is_empty() and forced_twist_id == forced_template_id):
			return {"ok": false, "blocked_by": "unknown_twist"}

	var active_qs := beat_engine.get_quests_by_state("active")
	var active_count := active_qs.size()

	# 1. Hard valley-wide concurrent cap
	if not director_bypass and active_count >= valley_concurrent_cap:
		return {"ok": false, "blocked_by": "valley_concurrent_cap", "active_count": active_count}

	# 2. Candidate settlements obeying per-settlement cap
	var setl_counts: Dictionary = {}
	for sid in _sorted_settlement_ids():
		setl_counts[sid] = 0
	for q: Dictionary in active_qs:
		var l_id := int(q.get("settlement_id", 0))
		if setl_counts.has(l_id):
			setl_counts[l_id] = int(setl_counts[l_id]) + 1

	var chosen_sid := forced_settlement_id
	if chosen_sid > 0:
		if not _settlements.has(chosen_sid):
			return {"ok": false, "blocked_by": "unknown_settlement"}
		if not director_bypass and int(setl_counts.get(chosen_sid, 0)) >= per_settlement_cap:
			return {"ok": false, "blocked_by": "per_settlement_cap"}
	else:
		chosen_sid = _pick_settlement_for_spawn(setl_counts, day)
		if chosen_sid <= 0:
			return {"ok": false, "blocked_by": "per_settlement_cap"}

	# 3. Choose Situation kind respecting cooldowns, diversity entropy, and world stress
	var chosen_kind := forced_kind
	if chosen_kind.is_empty():
		chosen_kind = _pick_kind_for_spawn(chosen_sid, active_qs, day)
		if chosen_kind.is_empty():
			return {"ok": false, "blocked_by": "kind_cooldown"}
	else:
		if not catalog.has_situation_kind(chosen_kind):
			return {"ok": false, "blocked_by": "unknown_kind"}
		if not director_bypass and _is_kind_on_cooldown(chosen_sid, chosen_kind, day):
			return {"ok": false, "blocked_by": "kind_cooldown"}

	# Check dark-share ceiling (if dark_events > 0 and active dark share already >= max_dark_share, force non-dark)
	var eff_forced_tpl := forced_template_id
	var active_dark := 0
	for q: Dictionary in active_qs:
		if bool(q.get("is_dark", false)):
			active_dark += 1
	var saved_dark_knob := beat_engine.dark_events_knob
	if eff_forced_tpl.is_empty() and not director_bypass and dark_events_knob > 0.0:
		if active_count >= 2 and float(active_dark + 1) / float(active_count + 1) > max_dark_share:
			var non_dark := catalog.templates_for_situation(chosen_kind, "frame", false)
			if not non_dark.is_empty():
				beat_engine.dark_events_knob = 0.0

	var sid := next_situation_id
	var recent_tpls := _recent_templates_for_settlement(chosen_sid, day)
	var sit_stub := {
		"id": sid,
		"kind_token": chosen_kind,
		"place": chosen_sid,
		"place_name": String((_settlements[chosen_sid] as Dictionary).get("name", "Town")),
		"state_token": "open",
		"created": current_tick,
		"stakes": clampf(0.42 + get_world_stress_level() * 0.45, 0.2, 1.0),
		"subkind": _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_DETECT, current_tick, 0, 0, 1),
	}
	var q := beat_engine.materialize_quest(sit_stub, _build_world_context(), current_tick, {
		"forced_template_id": eff_forced_tpl,
		"forced_twist_id": forced_twist_id,
		"recent_templates": recent_tpls,
		"register": true,
	})
	beat_engine.dark_events_knob = saved_dark_knob
	if q.is_empty():
		return {"ok": false, "blocked_by": "materialize_failed"}

	next_situation_id += 1
	# Record cap/cooldown violation telemetry if bypass is active!
	if director_bypass:
		if active_count >= valley_concurrent_cap or int(setl_counts.get(chosen_sid, 0)) >= per_settlement_cap:
			_cap_violations += 1
		if _is_kind_on_cooldown(chosen_sid, chosen_kind, day):
			_cooldown_violations += 1

	# Track cooldowns & diversity history
	_last_kind_spawn_day[chosen_kind] = day
	_last_setl_kind_spawn_day["%d:%s" % [chosen_sid, chosen_kind]] = day
	_recent_kind_history.append({
		"day": day,
		"kind": chosen_kind,
		"settlement_id": chosen_sid,
		"is_dark": bool(q.get("is_dark", false)),
	})
	_recent_template_history.append({
		"day": day,
		"settlement_id": chosen_sid,
		"template_id": String(q.get("frame_template_id", "")),
	})
	if not String(q.get("twist_template_id", "")).is_empty():
		_recent_template_history.append({
			"day": day,
			"settlement_id": chosen_sid,
			"template_id": String(q.get("twist_template_id", "")),
		})

	# Expose new quest to any active player slots whose focus is at or adjacent to this settlement
	for ps: int in slot_ids():
		var pst: Dictionary = _player_slots[ps]
		if not bool(pst.get("active", false)):
			continue
		var focus_id := int(pst.get("focus_settlement_id", 0))
		if focus_id == chosen_sid or (chosen_sid in (_settlements.get(focus_id, {}) as Dictionary).get("neighbors", [])):
			var qid := String(q["quest_id"])
			if not (qid in (pst["exposed_quests"] as Array)):
				(pst["exposed_quests"] as Array).append(qid)
			_player_slots[ps] = pst

	return {"ok": true, "quest": q}


## Advances the entire valley simulation by 1 game day (4 × 6-hour director ticks),
## processing visible clocks, organic resolutions/moots, natural stress-driven spawns,
## and Director quiet-period nudges. Returns day telemetry dictionary.
func step_day() -> Dictionary:
	var day := current_tick / TICKS_PER_DAY
	if _last_nudge_day != day:
		_nudges_today = 0
		_last_nudge_day = day

	var spawned_today := 0
	var resolved_today := 0
	var moot_today := 0
	var failed_today := 0
	var nudges_today_local := 0
	var in_arrival := opening_hook and (day - _start_day < arrival_director_days)
	var cadence_hours := 2 if in_arrival else 6
	var quiet_thresh := 1 if in_arrival else 2
	var checks_per_day := 24 / cadence_hours
	var max_nudges_day := 0 if director_strength <= 0.0 else maxi(1, int(floor(2.0 * director_strength)))

	var stress := get_world_stress_level()

	for step_i in checks_per_day:
		current_tick += cadence_hours * TICKS_PER_HOUR

		# 1. Tick all active quest clocks & process organic moot/expiration
		for q: Dictionary in beat_engine.get_quests_by_state("active"):
			var qid := String(q["quest_id"])
			var tres := beat_engine.tick_quest(qid, current_tick, stress, moot_enabled)
			var trans := String(tres.get("transition", ""))
			if trans == "moot":
				moot_today += 1
				var updated := beat_engine.get_quest(qid)
				_sync_moot_or_fail_to_slots(qid, "moot", String(updated.get("branch_hash", "")))
			elif trans == "failed":
				failed_today += 1
				var updated := beat_engine.get_quest(qid)
				_sync_moot_or_fail_to_slots(qid, "failed", String(updated.get("branch_hash", "")))

		# 2. Natural world Situation generation driven by Chronicle stress + density_knob
		var base_spawn_p := (0.14 + stress * 0.42) * clampf(density_knob, 0.0, 3.0)
		if cadence_hours == 2:
			base_spawn_p *= 0.45
		if _Rng.draw_chance(world_seed, day * 100 + step_i, _Rng.STREAM_QST_DETECT, current_tick, 0, clampf(base_spawn_p, 0.0, 0.95)):
			var sres := try_spawn_situation()
			if bool(sres["ok"]):
				spawned_today += 1

		# 3. Situation Density Director quiet-check & nudge pass (director.json)
		if director_strength > 0.0 and _nudges_today < max_nudges_day:
			var nearby_active := _count_active_near_any_player()
			if nearby_active == 0:
				_quiet_checks += 1
				if _quiet_checks >= quiet_thresh:
					var nudge_id := _pick_director_nudge(day, step_i, in_arrival)
					_nudges_today += 1
					nudges_today_local += 1
					_total_nudges += 1
					_nudge_counts[nudge_id] = int(_nudge_counts.get(nudge_id, 0)) + 1
					_quiet_checks = 0
					var nspawn := try_spawn_situation()
					if bool(nspawn["ok"]):
						spawned_today += 1
			else:
				_quiet_checks = 0

	# Snapshot end-of-day telemetry
	var active_now := beat_engine.get_quests_by_state("active")
	var dark_active := 0
	var per_setl: Dictionary = {}
	var by_kind: Dictionary = {}
	for sid in _sorted_settlement_ids():
		per_setl[sid] = 0
	for q: Dictionary in active_now:
		var k := String(q.get("situation_kind", ""))
		by_kind[k] = int(by_kind.get(k, 0)) + 1
		var lid := int(q.get("settlement_id", 0))
		per_setl[lid] = int(per_setl.get(lid, 0)) + 1
		if bool(q.get("is_dark", false)):
			dark_active += 1

	var max_setl_today := 0
	for sid in per_setl.keys():
		max_setl_today = maxi(max_setl_today, int(per_setl[sid]))

	return {
		"day": day + 1,
		"tick": current_tick,
		"stress": stress,
		"active_count": active_now.size(),
		"valley_cap": valley_concurrent_cap,
		"max_settlement_active": max_setl_today,
		"settlement_cap": per_settlement_cap,
		"dark_active": dark_active,
		"spawned_today": spawned_today,
		"resolved_today": resolved_today,
		"moot_today": moot_today,
		"failed_today": failed_today,
		"nudges_today": nudges_today_local,
		"by_kind": by_kind,
		"per_settlement": per_setl,
	}


## Runs a full multi-day valley pacing simulation (default 120 days: Days 1-60 calm, Days 61-120 crisis).
func simulate_valley_days(total_days: int = 120, crisis_start_day: int = 61) -> Dictionary:
	if _player_slots.is_empty():
		var sids := _sorted_settlement_ids()
		if not sids.is_empty():
			join_player(0, sids[0], "Aldric the Wanderer")

	var series: Array[Dictionary] = []
	var max_concurrent := 0
	var max_per_setl := 0
	var calm_sum := 0.0
	var calm_days := 0
	var crisis_sum := 0.0
	var crisis_days := 0

	for d in range(1, total_days + 1):
		if d < crisis_start_day:
			set_world_stress({"famine": 0.08, "war": 0.06, "lair_overflow": 0.10, "unrest": 0.08})
		else:
			set_world_stress({"famine": 0.80, "war": 0.85, "lair_overflow": 0.78, "unrest": 0.72})

		var row := step_day()
		row["sim_day"] = d
		row["phase"] = "crisis" if d >= crisis_start_day else "calm"
		series.append(row)

		var ac := int(row["active_count"])
		max_concurrent = maxi(max_concurrent, ac)
		max_per_setl = maxi(max_per_setl, int(row["max_settlement_active"]))
		if d < crisis_start_day:
			calm_sum += float(ac)
			calm_days += 1
		else:
			crisis_sum += float(ac)
			crisis_days += 1

	# Compute kind distribution, Shannon diversity entropy & dark-template rate
	var kind_counts: Dictionary = {}
	for k: String in _Catalog.CORE_12_SITUATION_KINDS:
		kind_counts[k] = 0
	var dark_spawned := 0
	var total_spawned := _recent_kind_history.size()
	for rec: Dictionary in _recent_kind_history:
		var k := String(rec["kind"])
		kind_counts[k] = int(kind_counts.get(k, 0)) + 1
		if bool(rec["is_dark"]):
			dark_spawned += 1

	var distinct_core_kinds := 0
	var max_kind_share := 0.0
	var entropy_bits := 0.0
	for k: String in _Catalog.CORE_12_SITUATION_KINDS:
		var c := int(kind_counts[k])
		if c > 0:
			distinct_core_kinds += 1
			var p := float(c) / float(maxi(1, total_spawned))
			max_kind_share = maxf(max_kind_share, p)
			entropy_bits -= p * (log(p) / log(2.0))
	var max_entropy := log(12.0) / log(2.0)
	var normalized_entropy := entropy_bits / max_entropy if max_entropy > 0.0 else 0.0

	return {
		"total_days": total_days,
		"crisis_start_day": crisis_start_day,
		"valley_cap": valley_concurrent_cap,
		"settlement_cap": per_settlement_cap,
		"director_bypass": director_bypass,
		"dark_events_knob": dark_events_knob,
		"gore_tier": gore_tier,
		"max_concurrent": max_concurrent,
		"max_per_settlement": max_per_setl,
		"calm_avg_active": calm_sum / float(maxi(1, calm_days)),
		"crisis_avg_active": crisis_sum / float(maxi(1, crisis_days)),
		"total_spawned": total_spawned,
		"dark_spawned": dark_spawned,
		"dark_rate": float(dark_spawned) / float(maxi(1, total_spawned)),
		"distinct_core_kinds": distinct_core_kinds,
		"kind_counts": kind_counts,
		"max_kind_share": max_kind_share,
		"entropy_bits": entropy_bits,
		"normalized_entropy": normalized_entropy,
		"cap_violations": _cap_violations,
		"cooldown_violations": _cooldown_violations,
		"total_nudges": _total_nudges,
		"nudge_counts": _nudge_counts.duplicate(true),
		"daily_series": series,
		"state_hash": state_hash(),
	}


# ------------------------------------------------------------------ Deterministic Save/Load
## Contract-pure simulation pacing hash: captures spawned kinds/templates, clocks, branch hashes,
## cooldowns, nudges & per-slot outcomes — strictly invariant under display-only `content.gore`!
func sim_pacing_hash() -> String:
	var q_sigs: Array = []
	for q: Dictionary in beat_engine.get_all_quests():
		var cl: Dictionary = q.get("clock", {})
		q_sigs.append({
			"quest_id": String(q["quest_id"]),
			"kind": String(q["situation_kind"]),
			"settlement_id": int(q["settlement_id"]),
			"frame": String(q["frame_template_id"]),
			"twist": String(q["twist_template_id"]),
			"is_dark": bool(q["is_dark"]),
			"state": String(q["state"]),
			"due_tick": int(cl.get("due_tick", 0)),
			"branch_hash": String(q["branch_hash"]),
		})
	var payload := {
		"world_seed": world_seed,
		"current_tick": current_tick,
		"next_situation_id": next_situation_id,
		"recent_kind_history": _recent_kind_history,
		"nudge_counts": _nudge_counts,
		"cap_violations": _cap_violations,
		"cooldown_violations": _cooldown_violations,
		"quests": q_sigs,
	}
	return _Rng.to_hex64(_Rng.hash_variant(payload))


func state_hash() -> String:
	var core := _to_unsigned_dict()
	return _Rng.to_hex64(_Rng.hash_variant(core))


func to_dict() -> Dictionary:
	var d := _to_unsigned_dict()
	d["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(d))
	return d


func save_json() -> String:
	return JSON.stringify(to_dict(), "", true)


func load_json(raw_json: String) -> Dictionary:
	if raw_json.strip_edges().is_empty():
		return {"ok": false, "error": "empty JSON payload"}
	var jp := JSON.new()
	var err := jp.parse(raw_json)
	if err != OK:
		return {"ok": false, "error": "malformed JSON: %s (line %d)" % [jp.get_error_message(), jp.get_error_line()]}
	var parsed: Variant = jp.data
	if not (parsed is Dictionary):
		return {"ok": false, "error": "malformed JSON (expected root object)"}
	return from_dict(parsed)


func from_dict(data: Variant) -> Dictionary:
	if not (data is Dictionary):
		return {"ok": false, "error": "snapshot is not a Dictionary"}
	var d: Dictionary = (data as Dictionary).duplicate(true)
	if String(d.get("format", "")) != "realm-m5-density-director" or not _is_valid_int(d.get("version", -1)) or int(d.get("version", -1)) != 1:
		return {"ok": false, "error": "unsupported format or version"}
	var expected_hash := String(d.get("state_hash_hex", ""))
	if expected_hash.length() != 16:
		return {"ok": false, "error": "missing or invalid state_hash_hex"}
	var verify_copy := d.duplicate(true)
	verify_copy.erase("state_hash_hex")
	var actual_hash := _Rng.to_hex64(_Rng.hash_variant(verify_copy))
	if actual_hash != expected_hash:
		return {"ok": false, "error": "checksum mismatch (expected %s, got %s)" % [expected_hash, actual_hash]}

	# Parse 64-bit seed / counters losslessly from hex64 (or strict fallback int)
	var parsed_seed := 1
	if d.has("world_seed_hex"):
		var wh := _Rng.from_hex64(String(d["world_seed_hex"]))
		if not bool(wh["ok"]):
			return {"ok": false, "error": "corrupt world_seed_hex"}
		parsed_seed = int(wh["value"])
	elif d.has("world_seed") and _is_valid_int(d["world_seed"]):
		parsed_seed = int(d["world_seed"])
	else:
		return {"ok": false, "error": "missing or invalid world_seed"}

	var parsed_tick := 0
	if d.has("current_tick_hex"):
		var th := _Rng.from_hex64(String(d["current_tick_hex"]))
		if not bool(th["ok"]):
			return {"ok": false, "error": "corrupt current_tick_hex"}
		parsed_tick = int(th["value"])
	elif _is_valid_int(d.get("current_tick", 0)):
		parsed_tick = int(d.get("current_tick", 0))
	else:
		return {"ok": false, "error": "invalid current_tick"}

	var parsed_next_sid := 500001
	if d.has("next_situation_id_hex"):
		var nh := _Rng.from_hex64(String(d["next_situation_id_hex"]))
		if not bool(nh["ok"]):
			return {"ok": false, "error": "corrupt next_situation_id_hex"}
		parsed_next_sid = int(nh["value"])
	elif _is_valid_int(d.get("next_situation_id", 500001)):
		parsed_next_sid = int(d.get("next_situation_id", 500001))
	else:
		return {"ok": false, "error": "invalid next_situation_id"}
	if parsed_next_sid <= 0:
		return {"ok": false, "error": "invalid non-positive next_situation_id"}

	# Validate scalar knobs, caps, and cooldowns BEFORE mutating live state (atomicity!)
	var raw_dens: Variant = d.get("density_knob", 1.0)
	var raw_dstr: Variant = d.get("director_strength", 1.0)
	var raw_dname: Variant = d.get("director_strength_name", "normal")
	var raw_dark: Variant = d.get("dark_events_knob", 1.0)
	var raw_gore: Variant = d.get("gore_tier", "low")
	var raw_vcap: Variant = d.get("valley_concurrent_cap", 6)
	var raw_scap: Variant = d.get("per_settlement_cap", 2)
	var raw_kcd: Variant = d.get("kind_cooldown_days", 3)
	var raw_skcd: Variant = d.get("settlement_kind_cooldown_days", 10)
	var raw_trw: Variant = d.get("template_repeat_window_days", 30)
	var raw_mds: Variant = d.get("max_dark_share", 0.55)
	var raw_add: Variant = d.get("arrival_director_days", 2)
	if not _is_finite_num(raw_dens) or float(raw_dens) < 0.0 or float(raw_dens) > 3.0:
		return {"ok": false, "error": "invalid density_knob in snapshot"}
	if not _is_finite_num(raw_dstr) or float(raw_dstr) < 0.0 or float(raw_dstr) > 3.0:
		return {"ok": false, "error": "invalid director_strength in snapshot"}
	if not (raw_dname is String) or not DIRECTOR_STRENGTH_SCALE.has(String(raw_dname)):
		return {"ok": false, "error": "invalid director_strength_name in snapshot"}
	if not _is_finite_num(raw_dark) or float(raw_dark) < 0.0 or float(raw_dark) > 3.0:
		return {"ok": false, "error": "invalid dark_events_knob in snapshot"}
	if not (raw_gore is String) or not (String(raw_gore) in ["off", "low", "full"]):
		return {"ok": false, "error": "invalid gore_tier in snapshot"}
	if not _is_valid_int(raw_vcap) or int(raw_vcap) < 1 or int(raw_vcap) > 64:
		return {"ok": false, "error": "invalid valley_concurrent_cap in snapshot"}
	if not _is_valid_int(raw_scap) or int(raw_scap) < 1 or int(raw_scap) > 16:
		return {"ok": false, "error": "invalid per_settlement_cap in snapshot"}
	if not _is_valid_int(raw_kcd) or int(raw_kcd) < 0 or int(raw_kcd) > 60:
		return {"ok": false, "error": "invalid kind_cooldown_days in snapshot"}
	if not _is_valid_int(raw_skcd) or int(raw_skcd) < 0 or int(raw_skcd) > 90:
		return {"ok": false, "error": "invalid settlement_kind_cooldown_days in snapshot"}
	if not _is_valid_int(raw_trw) or int(raw_trw) < 0 or int(raw_trw) > 365:
		return {"ok": false, "error": "invalid template_repeat_window_days in snapshot"}
	if not _is_finite_num(raw_mds) or float(raw_mds) < 0.0 or float(raw_mds) > 1.0:
		return {"ok": false, "error": "invalid max_dark_share in snapshot"}
	if not _is_valid_int(raw_add) or int(raw_add) < 0 or int(raw_add) > 30:
		return {"ok": false, "error": "invalid arrival_director_days in snapshot"}
	for ik: String in ["start_day", "quiet_checks", "nudges_today", "last_nudge_day", "total_nudges", "cap_violations", "cooldown_violations"]:
		if d.has(ik) and not _is_valid_int(d[ik]):
			return {"ok": false, "error": "invalid integer field %s in snapshot" % ik}

	# Validate all structural containers BEFORE mutating live state (atomicity!)
	var raw_setls: Variant = d.get("settlements", null)
	var raw_slots: Variant = d.get("player_slots", null)
	var raw_engine: Variant = d.get("beat_engine", null)
	var raw_stress: Variant = d.get("world_stress", null)
	var raw_hist: Variant = d.get("recent_kind_history", null)
	var raw_thist: Variant = d.get("recent_template_history", null)
	var raw_lksd: Variant = d.get("last_kind_spawn_day", {})
	var raw_lsksd: Variant = d.get("last_setl_kind_spawn_day", {})
	var raw_nc: Variant = d.get("nudge_counts", {})
	if not (raw_setls is Dictionary) or not (raw_slots is Dictionary) or not (raw_engine is Dictionary) or not (raw_stress is Dictionary):
		return {"ok": false, "error": "corrupt snapshot container types"}
	if not (raw_hist is Array) or not (raw_thist is Array):
		return {"ok": false, "error": "corrupt history arrays in snapshot"}
	if not (raw_lksd is Dictionary) or not (raw_lsksd is Dictionary) or not (raw_nc is Dictionary):
		return {"ok": false, "error": "corrupt cooldown or nudge dictionaries in snapshot"}

	var new_setls: Dictionary = {}
	for k in (raw_setls as Dictionary).keys():
		var sv: Variant = (raw_setls as Dictionary)[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "non-Dictionary settlement entry"}
		var sd: Dictionary = (sv as Dictionary).duplicate(true)
		var sid := -1
		if sd.has("id_hex"):
			var sh := _Rng.from_hex64(String(sd["id_hex"]))
			if not bool(sh["ok"]):
				return {"ok": false, "error": "corrupt settlement id_hex"}
			sid = int(sh["value"])
			sd.erase("id_hex")
		elif _is_valid_int(sd.get("id", -1)):
			sid = int(sd.get("id", -1))
		if sid <= 0 or str(sid) != String(k):
			return {"ok": false, "error": "invalid or mismatched settlement id"}
		if not _is_valid_int(sd.get("tier", 1)):
			return {"ok": false, "error": "invalid settlement tier"}
		if sd.has("stress") and (not _is_finite_num(sd["stress"]) or float(sd["stress"]) < 0.0 or float(sd["stress"]) > 1.0):
			return {"ok": false, "error": "invalid settlement stress"}
		var nbs: Array = []
		if sd.has("neighbors_hex"):
			if not (sd["neighbors_hex"] is Array):
				return {"ok": false, "error": "corrupt settlement neighbors_hex"}
			for nbh in sd["neighbors_hex"]:
				var parsed_nb := _Rng.from_hex64(String(nbh))
				if not bool(parsed_nb["ok"]):
					return {"ok": false, "error": "corrupt neighbor hex64"}
				nbs.append(int(parsed_nb["value"]))
			sd.erase("neighbors_hex")
		elif sd.has("neighbors"):
			if not (sd["neighbors"] is Array):
				return {"ok": false, "error": "corrupt settlement neighbors"}
			for nb in sd["neighbors"]:
				if not _is_valid_int(nb):
					return {"ok": false, "error": "corrupt neighbor id"}
				nbs.append(int(nb))
		sd["id"] = sid
		sd["tier"] = int(sd.get("tier", 1))
		sd["neighbors"] = nbs
		new_setls[sid] = sd

	var new_slots: Dictionary = {}
	for sk in (raw_slots as Dictionary).keys():
		var pv: Variant = (raw_slots as Dictionary)[sk]
		if not (pv is Dictionary):
			return {"ok": false, "error": "non-Dictionary player_slot entry"}
		var pd: Dictionary = (pv as Dictionary).duplicate(true)
		var slot_id := -1
		if pd.has("player_slot_hex"):
			var psh := _Rng.from_hex64(String(pd["player_slot_hex"]))
			if not bool(psh["ok"]):
				return {"ok": false, "error": "corrupt player_slot_hex"}
			slot_id = int(psh["value"])
			pd.erase("player_slot_hex")
		elif _is_valid_int(pd.get("player_slot", -1)):
			slot_id = int(pd.get("player_slot", -1))
		if slot_id < 0 or str(slot_id) != String(sk):
			return {"ok": false, "error": "invalid negative or mismatched player_slot '%s'" % String(sk)}

		var focus_sid := 0
		if pd.has("focus_settlement_id_hex"):
			var fh := _Rng.from_hex64(String(pd["focus_settlement_id_hex"]))
			if not bool(fh["ok"]):
				return {"ok": false, "error": "corrupt focus_settlement_id_hex"}
			focus_sid = int(fh["value"])
			pd.erase("focus_settlement_id_hex")
		elif _is_valid_int(pd.get("focus_settlement_id", 0)):
			focus_sid = int(pd.get("focus_settlement_id", 0))
		else:
			return {"ok": false, "error": "corrupt focus_settlement_id for slot %d" % slot_id}

		if not (pd.get("exposed_quests", []) is Array):
			return {"ok": false, "error": "corrupt exposed_quests for slot %d" % slot_id}
		var norm_exp: Array = []
		for eq in pd.get("exposed_quests", []):
			norm_exp.append(String(eq))
		pd["exposed_quests"] = norm_exp

		var raw_acc: Variant = pd.get("accepted_quests", null)
		if not (raw_acc is Dictionary):
			return {"ok": false, "error": "corrupt accepted_quests for slot %d" % slot_id}
		var norm_acc: Dictionary = {}
		for qk in (raw_acc as Dictionary).keys():
			var qev: Variant = (raw_acc as Dictionary)[qk]
			if not (qev is Dictionary):
				return {"ok": false, "error": "corrupt accepted quest entry '%s'" % String(qk)}
			var qed: Dictionary = (qev as Dictionary).duplicate(true)
			if qed.has("settlement_id_hex"):
				var qsh := _Rng.from_hex64(String(qed["settlement_id_hex"]))
				if not bool(qsh["ok"]):
					return {"ok": false, "error": "corrupt accepted quest settlement_id_hex"}
				qed["settlement_id"] = int(qsh["value"])
				qed.erase("settlement_id_hex")
			elif _is_valid_int(qed.get("settlement_id", 0)):
				qed["settlement_id"] = int(qed.get("settlement_id", 0))
			else:
				return {"ok": false, "error": "corrupt accepted quest settlement_id"}
			if qed.has("resolved_by_slot_hex"):
				var qrh := _Rng.from_hex64(String(qed["resolved_by_slot_hex"]))
				if not bool(qrh["ok"]):
					return {"ok": false, "error": "corrupt accepted quest resolved_by_slot_hex"}
				qed["resolved_by_slot"] = int(qrh["value"])
				qed.erase("resolved_by_slot_hex")
			elif _is_valid_int(qed.get("resolved_by_slot", -1)):
				qed["resolved_by_slot"] = int(qed.get("resolved_by_slot", -1))
			else:
				return {"ok": false, "error": "corrupt accepted quest resolved_by_slot"}
			if not _is_valid_int(qed.get("accepted_tick", 0)) or not _is_valid_int(qed.get("closed_tick", -1)):
				return {"ok": false, "error": "corrupt accepted quest ticks"}
			qed["accepted_tick"] = int(qed.get("accepted_tick", 0))
			qed["closed_tick"] = int(qed.get("closed_tick", -1))
			norm_acc[String(qk)] = qed

		if not _is_valid_int(pd.get("reputation", 0)) or not _is_valid_int(pd.get("coin", 0)) or not _is_valid_int(pd.get("next_seq", 1)):
			return {"ok": false, "error": "corrupt numeric ledger for slot %d" % slot_id}
		if not _is_finite_num(pd.get("fame", 0.0)) or not _is_finite_num(pd.get("infamy", 0.0)):
			return {"ok": false, "error": "corrupt fame/infamy for slot %d" % slot_id}
		pd["player_slot"] = slot_id
		pd["focus_settlement_id"] = focus_sid
		pd["reputation"] = int(pd.get("reputation", 0))
		pd["coin"] = int(pd.get("coin", 0))
		pd["next_seq"] = int(pd.get("next_seq", 1))
		pd["accepted_quests"] = norm_acc
		new_slots[slot_id] = pd

	var tmp_engine := _BeatEngine.new(catalog, parsed_seed)
	if not tmp_engine.from_dict(raw_engine) or tmp_engine.world_seed != parsed_seed:
		return {"ok": false, "error": "corrupt beat_engine state in snapshot"}

	# Validate stress before committing
	for k: String in ["famine", "war", "lair_overflow", "unrest"]:
		var raw_sv: Variant = (raw_stress as Dictionary).get(k, null)
		if not _is_finite_num(raw_sv):
			return {"ok": false, "error": "corrupt world_stress.%s" % k}
		var sv := float(raw_sv)
		if sv < 0.0 or sv > 1.0:
			return {"ok": false, "error": "corrupt world_stress.%s" % k}

	var new_lksd: Dictionary = {}
	for k in (raw_lksd as Dictionary).keys():
		var v: Variant = (raw_lksd as Dictionary)[k]
		if not _is_valid_int(v):
			return {"ok": false, "error": "corrupt last_kind_spawn_day entry"}
		new_lksd[String(k)] = int(v)

	var new_lsksd: Dictionary = {}
	for k in (raw_lsksd as Dictionary).keys():
		var v: Variant = (raw_lsksd as Dictionary)[k]
		if not _is_valid_int(v):
			return {"ok": false, "error": "corrupt last_setl_kind_spawn_day entry"}
		new_lsksd[String(k)] = int(v)

	var new_nc: Dictionary = {}
	for k in (raw_nc as Dictionary).keys():
		var v: Variant = (raw_nc as Dictionary)[k]
		if not _is_valid_int(v):
			return {"ok": false, "error": "corrupt nudge_counts entry"}
		new_nc[String(k)] = int(v)

	var new_khist: Array[Dictionary] = []
	for r in raw_hist:
		if not (r is Dictionary):
			return {"ok": false, "error": "non-Dictionary entry in recent_kind_history"}
		var rd: Dictionary = r
		if not _is_valid_int(rd.get("day", 0)):
			return {"ok": false, "error": "corrupt day in recent_kind_history"}
		var hsid := 0
		if rd.has("settlement_id_hex"):
			var hsh := _Rng.from_hex64(String(rd["settlement_id_hex"]))
			if not bool(hsh["ok"]):
				return {"ok": false, "error": "corrupt settlement_id_hex in recent_kind_history"}
			hsid = int(hsh["value"])
		elif _is_valid_int(rd.get("settlement_id", 0)):
			hsid = int(rd.get("settlement_id", 0))
		else:
			return {"ok": false, "error": "corrupt settlement_id in recent_kind_history"}
		new_khist.append({
			"day": int(rd.get("day", 0)),
			"kind": String(rd.get("kind", "")),
			"settlement_id": hsid,
			"is_dark": bool(rd.get("is_dark", false)),
		})

	var new_thist: Array[Dictionary] = []
	for r in raw_thist:
		if not (r is Dictionary):
			return {"ok": false, "error": "non-Dictionary entry in recent_template_history"}
		var rd: Dictionary = r
		if not _is_valid_int(rd.get("day", 0)):
			return {"ok": false, "error": "corrupt day in recent_template_history"}
		var hsid := 0
		if rd.has("settlement_id_hex"):
			var hsh := _Rng.from_hex64(String(rd["settlement_id_hex"]))
			if not bool(hsh["ok"]):
				return {"ok": false, "error": "corrupt settlement_id_hex in recent_template_history"}
			hsid = int(hsh["value"])
		elif _is_valid_int(rd.get("settlement_id", 0)):
			hsid = int(rd.get("settlement_id", 0))
		else:
			return {"ok": false, "error": "corrupt settlement_id in recent_template_history"}
		new_thist.append({
			"day": int(rd.get("day", 0)),
			"settlement_id": hsid,
			"template_id": String(rd.get("template_id", "")),
		})

	# Commit atomically
	world_seed = parsed_seed
	current_tick = parsed_tick
	next_situation_id = parsed_next_sid
	_start_day = int(d.get("start_day", 0))
	density_knob = float(raw_dens)
	director_strength_name = String(raw_dname)
	director_strength = float(raw_dstr)
	dark_events_knob = float(raw_dark)
	gore_tier = String(raw_gore)
	moot_enabled = bool(d.get("moot_enabled", true))
	opening_hook = bool(d.get("opening_hook", true))
	arrival_director_days = int(raw_add)
	shared_party_credit = bool(d.get("shared_party_credit", false))
	valley_concurrent_cap = int(raw_vcap)
	per_settlement_cap = int(raw_scap)
	kind_cooldown_days = int(raw_kcd)
	settlement_kind_cooldown_days = int(raw_skcd)
	template_repeat_window_days = int(raw_trw)
	max_dark_share = float(raw_mds)
	director_bypass = bool(d.get("director_bypass", false))
	_settlements = new_setls
	_player_slots = new_slots
	beat_engine = tmp_engine
	_world_stress = {
		"famine": float((raw_stress as Dictionary)["famine"]),
		"war": float((raw_stress as Dictionary)["war"]),
		"lair_overflow": float((raw_stress as Dictionary)["lair_overflow"]),
		"unrest": float((raw_stress as Dictionary)["unrest"]),
	}
	_last_kind_spawn_day = new_lksd
	_last_setl_kind_spawn_day = new_lsksd
	_recent_kind_history = new_khist
	_recent_template_history = new_thist
	_quiet_checks = int(d.get("quiet_checks", 0))
	_nudges_today = int(d.get("nudges_today", 0))
	_last_nudge_day = int(d.get("last_nudge_day", -1))
	_total_nudges = int(d.get("total_nudges", 0))
	_cap_violations = int(d.get("cap_violations", 0))
	_cooldown_violations = int(d.get("cooldown_violations", 0))
	_nudge_counts = new_nc
	return {"ok": true, "state_hash": state_hash()}


# ------------------------------------------------------------------ Internal Helpers
func _to_unsigned_dict() -> Dictionary:
	var setl_out: Dictionary = {}
	for sid in _sorted_settlement_ids():
		var sd: Dictionary = (_settlements[sid] as Dictionary).duplicate(true)
		sd["id_hex"] = _Rng.to_hex64(sid)
		sd.erase("id")
		var nb_hex: Array[String] = []
		for nb in sd.get("neighbors", []):
			nb_hex.append(_Rng.to_hex64(int(nb)))
		sd["neighbors_hex"] = nb_hex
		sd.erase("neighbors")
		setl_out[str(sid)] = sd

	var slots_out: Dictionary = {}
	for ps in slot_ids():
		var pd: Dictionary = (_player_slots[ps] as Dictionary).duplicate(true)
		pd["player_slot_hex"] = _Rng.to_hex64(ps)
		pd["focus_settlement_id_hex"] = _Rng.to_hex64(int(pd.get("focus_settlement_id", 0)))
		pd.erase("player_slot")
		pd.erase("focus_settlement_id")
		var acc_out: Dictionary = {}
		var raw_acc: Dictionary = pd.get("accepted_quests", {})
		for qk in raw_acc.keys():
			var qed: Dictionary = (raw_acc[qk] as Dictionary).duplicate(true)
			qed["settlement_id_hex"] = _Rng.to_hex64(int(qed.get("settlement_id", 0)))
			qed["resolved_by_slot_hex"] = _Rng.to_hex64(int(qed.get("resolved_by_slot", -1)))
			qed.erase("settlement_id")
			qed.erase("resolved_by_slot")
			acc_out[String(qk)] = qed
		pd["accepted_quests"] = acc_out
		slots_out[str(ps)] = pd

	var khist_out: Array = []
	for rec: Dictionary in _recent_kind_history:
		var r := rec.duplicate(true)
		r["settlement_id_hex"] = _Rng.to_hex64(int(r.get("settlement_id", 0)))
		r.erase("settlement_id")
		khist_out.append(r)

	var thist_out: Array = []
	for rec: Dictionary in _recent_template_history:
		var r := rec.duplicate(true)
		r["settlement_id_hex"] = _Rng.to_hex64(int(r.get("settlement_id", 0)))
		r.erase("settlement_id")
		thist_out.append(r)

	return {
		"format": "realm-m5-density-director",
		"version": 1,
		"world_seed_hex": _Rng.to_hex64(world_seed),
		"current_tick_hex": _Rng.to_hex64(current_tick),
		"next_situation_id_hex": _Rng.to_hex64(next_situation_id),
		"start_day": _start_day,
		"density_knob": density_knob,
		"director_strength_name": director_strength_name,
		"director_strength": director_strength,
		"dark_events_knob": dark_events_knob,
		"gore_tier": gore_tier,
		"moot_enabled": moot_enabled,
		"opening_hook": opening_hook,
		"arrival_director_days": arrival_director_days,
		"shared_party_credit": shared_party_credit,
		"valley_concurrent_cap": valley_concurrent_cap,
		"per_settlement_cap": per_settlement_cap,
		"kind_cooldown_days": kind_cooldown_days,
		"settlement_kind_cooldown_days": settlement_kind_cooldown_days,
		"template_repeat_window_days": template_repeat_window_days,
		"max_dark_share": max_dark_share,
		"director_bypass": director_bypass,
		"world_stress": _world_stress.duplicate(true),
		"settlements": setl_out,
		"player_slots": slots_out,
		"last_kind_spawn_day": _last_kind_spawn_day.duplicate(true),
		"last_setl_kind_spawn_day": _last_setl_kind_spawn_day.duplicate(true),
		"recent_kind_history": khist_out,
		"recent_template_history": thist_out,
		"quiet_checks": _quiet_checks,
		"nudges_today": _nudges_today,
		"last_nudge_day": _last_nudge_day,
		"total_nudges": _total_nudges,
		"cap_violations": _cap_violations,
		"cooldown_violations": _cooldown_violations,
		"nudge_counts": _nudge_counts.duplicate(true),
		"beat_engine": beat_engine.to_dict(),
	}


func _is_slot_active(player_slot: int) -> bool:
	if player_slot < 0 or not _player_slots.has(player_slot):
		return false
	return bool((_player_slots[player_slot] as Dictionary).get("active", false))


func _sorted_settlement_ids() -> Array[int]:
	var ids: Array[int] = []
	for k in _settlements.keys():
		ids.append(int(k))
	ids.sort()
	return ids


func _build_world_context() -> Dictionary:
	var s_names: Dictionary = {}
	for sid in _sorted_settlement_ids():
		s_names[sid] = String((_settlements[sid] as Dictionary).get("name", "Town"))
	return {
		"settlement_names": s_names,
		"notables_by_id": _notables_by_id,
		"notables_by_settlement": _notables_by_setl,
	}


func _pick_settlement_for_spawn(setl_counts: Dictionary, day: int) -> int:
	var cands: Array[int] = []
	var weights: Array = []
	var focus_union := _active_focus_settlements()
	var neighbor_union := _active_neighbor_settlements(focus_union)
	var max_rep_weight := _max_player_reputation_factor()

	for sid in _sorted_settlement_ids():
		var cur := int(setl_counts.get(sid, 0))
		if not director_bypass and cur >= per_settlement_cap:
			continue
		var w := 1.0 / (1.0 + float(cur) * 1.4)
		if sid in focus_union:
			w *= 1.45 * max_rep_weight
		elif sid in neighbor_union:
			w *= 1.20
		var srec: Dictionary = _settlements[sid]
		w *= 1.0 + float(srec.get("stress", 0.0)) * 0.6
		cands.append(sid)
		weights.append(maxf(0.05, w))

	if cands.is_empty():
		return 0
	var idx := _Rng.pick_weighted_index(weights, world_seed, next_situation_id, _Rng.STREAM_QST_DIRECTOR, day * 17 + current_tick, 0)
	return cands[clampi(idx, 0, cands.size() - 1)]


func _pick_kind_for_spawn(settlement_id: int, active_qs: Array[Dictionary], day: int) -> String:
	var active_by_kind: Dictionary = {}
	for q: Dictionary in active_qs:
		var k := String(q.get("situation_kind", ""))
		active_by_kind[k] = int(active_by_kind.get(k, 0)) + 1

	var recent_by_kind: Dictionary = {}
	var lifetime_by_kind: Dictionary = {}
	for rec: Dictionary in _recent_kind_history:
		var k := String(rec["kind"])
		lifetime_by_kind[k] = int(lifetime_by_kind.get(k, 0)) + 1
		if day - int(rec["day"]) <= 28:
			recent_by_kind[k] = int(recent_by_kind.get(k, 0)) + 1

	var cands: Array[String] = []
	var weights: Array = []
	for k: String in _Catalog.CORE_12_SITUATION_KINDS:
		if not director_bypass and _is_kind_on_cooldown(settlement_id, k, day):
			continue
		# Base weight boosted by world stress affinities
		var w := 1.0
		for skey: String in STRESS_KIND_BOOSTS.keys():
			var slevel := float(_world_stress.get(skey, 0.0))
			var smap: Dictionary = STRESS_KIND_BOOSTS[skey]
			if smap.has(k):
				w += slevel * (float(smap[k]) - 1.0)
		# Strong variety anti-clustering weights (prevents monoculture spam!)
		var act_c := int(active_by_kind.get(k, 0))
		var rec_c := int(recent_by_kind.get(k, 0))
		var life_c := int(lifetime_by_kind.get(k, 0))
		if not director_bypass:
			w /= (1.0 + float(act_c) * 4.0 + float(rec_c) * 2.2)
			if life_c == 0:
				w *= 2.4
			elif life_c == 1:
				w *= 1.4
		cands.append(k)
		weights.append(maxf(0.02, w))

	if cands.is_empty():
		return ""
	var idx := _Rng.pick_weighted_index(weights, world_seed, next_situation_id, _Rng.STREAM_QST_DETECT, day * 31 + settlement_id, 1)
	return cands[clampi(idx, 0, cands.size() - 1)]


func _is_kind_on_cooldown(settlement_id: int, kind: String, day: int) -> bool:
	if _last_kind_spawn_day.has(kind):
		if day - int(_last_kind_spawn_day[kind]) < kind_cooldown_days:
			return true
	var skey := "%d:%s" % [settlement_id, kind]
	if _last_setl_kind_spawn_day.has(skey):
		if day - int(_last_setl_kind_spawn_day[skey]) < settlement_kind_cooldown_days:
			return true
	return false


func _recent_templates_for_settlement(settlement_id: int, day: int) -> Array[String]:
	var out: Array[String] = []
	for rec: Dictionary in _recent_template_history:
		if int(rec["settlement_id"]) == settlement_id and (day - int(rec["day"])) <= template_repeat_window_days:
			var tid := String(rec["template_id"])
			if not tid.is_empty() and not (tid in out):
				out.append(tid)
	return out


func _active_focus_settlements() -> Array[int]:
	var out: Array[int] = []
	for ps in slot_ids():
		var st: Dictionary = _player_slots[ps]
		if bool(st.get("active", false)):
			var fid := int(st.get("focus_settlement_id", 0))
			if fid > 0 and not (fid in out):
				out.append(fid)
	return out


func _active_neighbor_settlements(focus_union: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for fid in focus_union:
		var srec: Dictionary = _settlements.get(fid, {})
		for nb in srec.get("neighbors", []):
			var nid := int(nb)
			if not (nid in focus_union) and not (nid in out):
				out.append(nid)
	return out


func _max_player_reputation_factor() -> float:
	var best := 1.0
	for ps in slot_ids():
		var st: Dictionary = _player_slots[ps]
		if bool(st.get("active", false)):
			var rep := absf(float(st.get("reputation", 0)))
			var fame := float(st.get("fame", 0.0)) + float(st.get("infamy", 0.0))
			best = maxf(best, 1.0 + clampf(rep / 120.0 + fame * 0.05, 0.0, 0.45))
	return best


func _count_active_near_any_player() -> int:
	var focus_u := _active_focus_settlements()
	var near_u := focus_u.duplicate()
	for nb in _active_neighbor_settlements(focus_u):
		near_u.append(nb)
	if near_u.is_empty():
		return beat_engine.get_quests_by_state("active").size()
	var cnt := 0
	for q: Dictionary in beat_engine.get_quests_by_state("active"):
		if int(q.get("settlement_id", 0)) in near_u:
			cnt += 1
	return cnt


func _pick_director_nudge(day: int, step_i: int, in_arrival: bool) -> String:
	var nudges: Array = catalog.director_rules.get("nudges", [])
	var arrival_mults: Dictionary = (catalog.director_rules.get("arrival", {}) as Dictionary).get("nudge_weights_mult", {})
	var ids: Array[String] = []
	var weights: Array = []
	for n_v in nudges:
		if not (n_v is Dictionary):
			continue
		var nd: Dictionary = n_v
		var nid := String(nd.get("id", ""))
		if nid.is_empty():
			continue
		var w := 1.0
		var raw_w: Variant = nd.get("weight", 1.0)
		if raw_w is float or raw_w is int:
			w = float(raw_w)
		elif nid == "dark_event":
			w = 1.0 * dark_events_knob
		if nid == "dark_event" and dark_events_knob <= 0.0:
			continue
		if in_arrival and arrival_mults.has(nid):
			w *= float(arrival_mults[nid])
		ids.append(nid)
		weights.append(maxf(0.01, w))
	if ids.is_empty():
		return "surface_dormant"
	var idx := _Rng.pick_weighted_index(weights, world_seed, day * 10 + step_i, _Rng.STREAM_QST_DIRECTOR, current_tick, 3)
	return ids[clampi(idx, 0, ids.size() - 1)]


func _sync_moot_or_fail_to_slots(quest_id: String, new_status: String, b_hash: String) -> void:
	for ps in slot_ids():
		var st: Dictionary = _player_slots[ps]
		var acc: Dictionary = st["accepted_quests"]
		if not acc.has(quest_id):
			continue
		var entry: Dictionary = acc[quest_id]
		if String(entry.get("status", "")) != "active":
			continue
		entry["status"] = new_status
		entry["closed_tick"] = current_tick
		entry["branch_hash"] = b_hash
		acc[quest_id] = entry
		st["accepted_quests"] = acc
		if String(st.get("pinned_quest_id", "")) == quest_id:
			st["pinned_quest_id"] = _first_active_slot_quest(acc)
		_player_slots[ps] = st


static func _first_active_slot_quest(acc: Dictionary) -> String:
	var keys := acc.keys()
	keys.sort()
	for k in keys:
		var e: Dictionary = acc[k]
		if String(e.get("status", "")) == "active":
			return String(k)
	return ""
