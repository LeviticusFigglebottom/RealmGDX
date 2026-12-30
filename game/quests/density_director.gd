class_name SituationDensityDirector
extends RefCounted
## M5 Situation Density Director & Multi-Settlement Valley Pacing Engine (integrated into game/).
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
##   - CommandOps `&"accept_quest"` routing, per-slot NoticeFeed surfacing, and SaveGame `QDIR` persistence.

const _Catalog = preload("res://quests/m5_quest_catalog.gd")
const _BeatEngine = preload("res://quests/m5_beat_engine.gd")
const _QuestNames = preload("res://quests/quest_names.gd")  # tavern/rival/given names: theme data
const _Rng = preload("res://core/rng.gd")
const _TextFormat = preload("res://core/chronicle_format.gd")
const _NoticeFeed = preload("res://core/notice_feed.gd")

const SCHEMA_VERSION := 1
const TICKS_PER_HOUR := _TextFormat.TICKS_PER_HOUR
const TICKS_PER_DAY := _TextFormat.TICKS_PER_DAY
const TICKS_PER_YEAR := _TextFormat.TICKS_PER_YEAR

const DIRECTOR_STRENGTH_SCALE := {
	"off": 0.0,
	"gentle": 0.5,
	"normal": 1.0,
	"insistent": 1.8,
}

const STALE_DAYS := 5.0               # at strength 1: gentle 10, insistent not quite 3
## Tests only: every open notice counts as something going on, however old, as it was.
static var planted_all_news := false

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

## A thwarted wish is somebody's (spec G047): where the town's own people have wishes that stand in each other's way (the walked
## valley: TownMatters, "guild_seat"), the errand comes from them and is never drawn here with nobody behind it.
const KIND_WISH := "ambition_blocked"
var real_wishes_only := false
## Situation kind -> weight against the others in this world (TownWorld.board_lean; empty: no kind is favoured). Told by
## the notice board from the living world each time it syncs, so it is not saved.
var kind_lean: Dictionary = {}

var catalog: _Catalog
var beat_engine: _BeatEngine
var notice_feed: _NoticeFeed = null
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
## The situation kinds that may be spawned; empty: every core kind. The walked valley names those it has people for (PleaBook).
var kinds_allowed: Array[String] = []
## The one settlement quests are spawned at; 0: any of the valley's. The walked valley names the town the player can walk in.
var spawn_only_at: int = 0
## Which open Situations are not this clock's to settle (Callable(quest_id) -> bool): a town's real trouble, opened when a player came in
## (cloud Y, EnteringLog.holds), stands until the town's own matter is over. Not saved: whoever steps the days sets it.
var keeper := Callable()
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
var _player_slots: Dictionary = {}          # player_slot: int -> Slot Dictionary
var _last_command_results: Dictionary = {}  # player_slot: int -> last CommandBus result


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


func attach_notice_feed(feed: _NoticeFeed) -> void:
	notice_feed = feed


## GameSession subsystem hooks (`QDIR`, mixed: shared section 255 + per-slot sections)
func save_chunk_tag() -> String:
	return "QDIR"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	if slot < 0 or _is_slot_active(slot):
		return
	var sids := _sorted_settlement_ids()
	if not sids.is_empty():
		join_player(slot, sids[0], "Traveller %d" % slot)


func on_leave_slot(slot: int) -> void:
	if _is_slot_active(slot):
		leave_player(slot)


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
		var male_n: Array = _QuestNames.male_given_names()
		var female_n: Array = _QuestNames.female_given_names()
		var rival_n: Array = _QuestNames.rival_names()
		var local_names := [
			String(male_n[(sid + 1) % male_n.size()]) + " of " + String(s["name"]),
			String(female_n[(sid + 3) % female_n.size()]) + " of " + String(s["name"]),
			String(rival_n[sid % rival_n.size()]),
		]
		for ni in local_names.size():
			var nrec := {"id": base_nid + ni, "name": local_names[ni], "residence": sid, "role": "official" if ni == 0 else "merchant"}
			_notables_by_id[base_nid + ni] = nrec
			(_notables_by_setl[sid] as Array).append(nrec)


## Read-only bridge importing live Chronicle settlements, notables, and stress metrics (SIM_CONTRACT §17).
## `home`: the town the journey lives in, always among them (it takes the last place when it is not one of the first).
func sync_valley_from_chronicle(chronicle: Object, max_settlements: int = 5, home: int = 0) -> Dictionary:
	if chronicle == null or not chronicle.has_method("get_settlements"):
		return {"ok": false, "error": "invalid Chronicle object"}
	if max_settlements <= 0:
		return {"ok": false, "error": "max_settlements must be >= 1"}
	var live_setls: Variant = chronicle.get_settlements()
	if not (live_setls is Array) or (live_setls as Array).is_empty():
		return {"ok": false, "error": "Chronicle returned 0 settlements"}
	var live_arr: Array = live_setls
	for k in range(max_settlements, live_arr.size()):
		if home != 0 and int((live_arr[k] as Dictionary).get("id", 0)) == home:
			live_arr = live_arr.duplicate()
			live_arr[max_settlements - 1] = live_arr[k]
			break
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

	for sid: int in new_notables_by_setl.keys():
		var lst: Array = new_notables_by_setl[sid]
		lst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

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


static func _parse_int64(v: Variant) -> Dictionary:
	return _BeatEngine._parse_int64(v)


## Cloud Y (G128): a town a player has come into is known to the director from then on, so that a Situation can be opened
## there on purpose. The director's own draws leave it alone (`by_entry`): what it opens there must be true.
func know_settlement(row: Dictionary) -> bool:
	var sid := int(row.get("id", 0))
	if sid <= 0:
		return false
	var fam := bool(row.get("famine", false))
	var bsg := bool(row.get("besieged", false))
	var stress := clampf(clampf(float(row.get("unrest", 0.0)), 0.0, 1.0) + (0.45 if fam else 0.0) + (0.5 if bsg else 0.0), 0.0, 1.0)
	if _settlements.has(sid):
		return true
	_settlements[sid] = {"id": sid, "name": String(row.get("name", "Town %d" % sid)), "tier": int(row.get("tier", 1)), "neighbors": [],
		"stress": stress, "famine": fam, "besieged": bsg, "by_entry": true}
	_notables_by_setl[sid] = []
	return true


func configure(cfg: Dictionary) -> Dictionary:
	if not (cfg is Dictionary):
		return {"ok": false, "error": "config must be a Dictionary"}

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


# ------------------------------------------------------------------ CommandOps / CommandBus Integration
static func make_accept_quest_command(actor_id: int, slot: int, quest_id: String, client_seq: int = 0, extra_args: Dictionary = {}) -> GameCommand:
	var args := extra_args.duplicate(true)
	args["quest"] = quest_id
	return GameCommand.make(actor_id, &"accept_quest", args, slot, client_seq)


func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null GameCommand"}
	var check_err := CommandOps.check_args(cmd.op, cmd.args)
	if check_err != "":
		return {"ok": false, "error": check_err}
	if cmd.op != &"accept_quest":
		return {"ok": false, "error": "unsupported quest command op '%s'" % String(cmd.op)}
	var qid := String(cmd.args.get("quest", ""))
	var res := accept_quest(cmd.slot, qid)
	res["actor_id"] = cmd.actor_id
	res["client_seq"] = cmd.client_seq
	if cmd.slot >= 0:
		_last_command_results[cmd.slot] = res.duplicate(true)
	return res


func bind_command_bus(bus: CommandBus) -> Callable:
	var prev_sink: Callable = bus.sim_sink
	var handler := func(cmd: GameCommand) -> void:
		if cmd.op == &"accept_quest":
			execute_command(cmd)
		elif prev_sink.is_valid():
			prev_sink.call(cmd)
	bus.sim_sink = handler
	return handler


func get_last_command_result(player_slot: int) -> Dictionary:
	return (_last_command_results.get(int(player_slot), {}) as Dictionary).duplicate(true)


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
	_emit_notice_for_slot(player_slot, "offer", q)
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
	if bool(res.get("complication_activated", false)):
		var q := beat_engine.get_quest(quest_id)
		var ac: Dictionary = res.get("active_complication", {})
		_emit_notice_for_slot(player_slot, "stage_escalated", q, {"stage": String(ac.get("trigger_stage", "boil")), "text": String(ac.get("summary", ""))})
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
	var q_done := beat_engine.get_quest(quest_id)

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
	_emit_notice_for_slot(player_slot, "completed", q_done, {"deed_kind": String(rpay.get("deed_kind", "")), "text": String(rpay.get("chronicle_line", ""))})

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
		_emit_notice_for_slot(other_slot, "moot", q_done)

	return res


func resolve_quest_moot(quest_id: String, solver_label: String, cause_summary: String) -> Dictionary:
	var res := beat_engine.resolve_moot(quest_id, solver_label, cause_summary, current_tick)
	if not bool(res["ok"]):
		return res
	_sync_moot_or_fail_to_slots(quest_id, "moot", String(res["branch_hash"]))
	return res


## Which town and which goods the words of a quest about late wagons name (drawn as M5BeatEngine draws them for its words).
func load_of(q: Dictionary) -> Dictionary:
	var sid := int(q.get("situation_id", 0))
	var sub := _Rng.draw_int_range(world_seed, sid, _Rng.STREAM_QST_DETECT, int(q.get("materialized_tick", 0)), 0, 0, 1)
	return {"origin": beat_engine._pick_other_settlement(_build_world_context().get("settlement_names", {}), int(q.get("settlement_id", 0)), sid), "good": beat_engine.drawn_good(sid, sub)}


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


## Deterministic SHA-256 digest of a single player slot's director state.
func slot_hash(player_slot: int) -> String:
	return _Rng.hash_variant(get_slot_state(player_slot))


# ------------------------------------------------------------------ Director Spawning, Pacing & 120-Day Sim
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

	if not director_bypass and active_count >= valley_concurrent_cap:
		return {"ok": false, "blocked_by": "valley_concurrent_cap", "active_count": active_count}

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
	if director_bypass:
		if active_count >= valley_concurrent_cap or int(setl_counts.get(chosen_sid, 0)) >= per_settlement_cap:
			_cap_violations += 1
		if _is_kind_on_cooldown(chosen_sid, chosen_kind, day):
			_cooldown_violations += 1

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
			_emit_notice_for_slot(ps, "offer", q)

	return {"ok": true, "quest": q}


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
	var quiet_thresh := patience(in_arrival)
	var checks_per_day := 24 / cadence_hours
	var max_nudges_day := 0 if director_strength <= 0.0 else maxi(1, int(floor(2.0 * director_strength)))

	var stress := get_world_stress_level()

	for step_i in checks_per_day:
		current_tick += cadence_hours * TICKS_PER_HOUR

		for q: Dictionary in beat_engine.get_quests_by_state("active"):
			var qid := String(q["quest_id"])
			if keeper.is_valid() and bool(keeper.call(qid)):
				continue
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
			elif trans == "strike" or bool(tres.get("stage_changed", false)):
				var updated := beat_engine.get_quest(qid)
				var new_stage := String(tres.get("stage", (updated.get("clock", {}) as Dictionary).get("stage", "boil")))
				for ps: int in slot_ids():
					var pst: Dictionary = _player_slots[ps]
					var pacc: Dictionary = pst.get("accepted_quests", {})
					if pacc.has(qid) and String((pacc[qid] as Dictionary).get("status", "")) == "active":
						_emit_notice_for_slot(ps, "stage_escalated", updated, {"stage": new_stage})

		var base_spawn_p := (0.14 + stress * 0.42) * clampf(density_knob, 0.0, 3.0)
		if cadence_hours == 2:
			base_spawn_p *= 0.45
		if _Rng.draw_chance(world_seed, day * 100 + step_i, _Rng.STREAM_QST_DETECT, current_tick, 0, clampf(base_spawn_p, 0.0, 0.95)):
			var sres := try_spawn_situation()
			if bool(sres["ok"]):
				spawned_today += 1

		if director_strength > 0.0 and _nudges_today < max_nudges_day and _has_room():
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


# ------------------------------------------------------------------ Deterministic Save/Load (QDIR)
## Contract-pure simulation pacing hash — strictly invariant under display-only `content.gore`!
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
	return _Rng.hash_variant(payload)


func state_hash() -> String:
	return _Rng.hash_variant(_to_unsigned_raw_dict(true))


## Lossless `$i64` JSON-safe Dictionary for full density director + beat engine + slots state.
func to_save_dict() -> Dictionary:
	var raw := _to_unsigned_raw_dict(true)
	raw["state_hash_hex"] = _Rng.hash_variant(raw)
	return _Rng.encode_json_safe(raw, false)


func from_save_dict(d: Dictionary) -> void:
	from_dict(d)


## `GameSession` `QDIR` section 255 (shared world-side director + beat engine state).
func save_shared_dict() -> Dictionary:
	var raw := _to_unsigned_raw_dict(false)
	raw["state_hash_hex"] = _Rng.hash_variant(raw)
	return _Rng.encode_json_safe(raw, false)


func load_shared_dict(data: Variant) -> Dictionary:
	return _load_snapshot_dict(data, false)


## Unified SaveGame / GameSession adapter:
##   - `to_dict(slot)` -> per-slot section for `QDIR`
##   - `to_dict()`     -> full `$i64`-safe snapshot with embedded SHA-256 checksum
func to_dict(player_slot: int = -1) -> Dictionary:
	if player_slot >= 0:
		if not _player_slots.has(player_slot):
			return _Rng.encode_json_safe({"schema_version": SCHEMA_VERSION, "present": false}, false)
		var pd := _serialize_slot_raw(player_slot)
		pd["schema_version"] = SCHEMA_VERSION
		pd["present"] = true
		return _Rng.encode_json_safe(pd, false)
	return to_save_dict()


func save_json() -> String:
	return _Rng.canonical_json(to_save_dict(), false)


func load_json(raw_json: String) -> Dictionary:
	if raw_json.strip_edges().is_empty():
		return {"ok": false, "error": "empty JSON payload"}
	var parsed := _Rng.parse_json_safe(raw_json)
	if not bool(parsed["ok"]):
		return {"ok": false, "error": "malformed JSON: %s" % String(parsed["error"])}
	if not (parsed["value"] is Dictionary):
		return {"ok": false, "error": "malformed JSON (expected root object)"}
	return from_dict(parsed["value"])


## Unified SaveGame / GameSession adapter:
##   - `from_dict(slot: int, d: Dictionary)` -> restores single-slot `QDIR` section
##   - `from_dict(d: Dictionary)`            -> restores full director snapshot atomically
func from_dict(arg1: Variant, arg2: Variant = null) -> Dictionary:
	if arg1 is int and not (arg1 is bool) and arg2 != null:
		var slot_id := int(arg1)
		if slot_id < 0 or not (arg2 is Dictionary):
			return {"ok": false, "error": "invalid QDIR slot section for slot %d" % slot_id}
		var d_slot: Dictionary = arg2
		if d_slot.has("present") and not bool(d_slot["present"]):
			_player_slots.erase(slot_id)
			return {"ok": true, "error": ""}
		var ps_res := _parse_slot_entry(slot_id, d_slot)
		if not bool(ps_res["ok"]):
			return ps_res
		_player_slots[slot_id] = ps_res["value"]
		return {"ok": true, "error": ""}
	return _load_snapshot_dict(arg1, true)


func _load_snapshot_dict(data: Variant, restore_slots: bool) -> Dictionary:
	if not (data is Dictionary):
		return {"ok": false, "error": "snapshot is not a Dictionary"}
	var d: Dictionary = (data as Dictionary).duplicate(true)
	if String(d.get("format", "")) != "realm-m5-density-director":
		return {"ok": false, "error": "unsupported format or version"}
	var ver_p := _parse_int64(d.get("schema_version", d.get("version", -1)))
	if not bool(ver_p["ok"]) or int(ver_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported format or version"}
	var expected_hash := String(d.get("state_hash_hex", ""))
	if expected_hash.length() != 64:
		return {"ok": false, "error": "missing or invalid state_hash_hex"}
	var verify_copy := d.duplicate(true)
	verify_copy.erase("state_hash_hex")
	var actual_hash := _Rng.hash_variant(verify_copy)
	if actual_hash.is_empty() or actual_hash != expected_hash:
		return {"ok": false, "error": "checksum mismatch (expected %s, got %s)" % [expected_hash, actual_hash]}

	var parsed_seed := 1
	if d.has("world_seed"):
		var sp := _parse_int64(d["world_seed"])
		if not bool(sp["ok"]):
			return {"ok": false, "error": "corrupt world_seed"}
		parsed_seed = int(sp["value"])
	elif d.has("world_seed_hex"):
		var wh := _Rng.from_hex64(String(d["world_seed_hex"]))
		if not bool(wh["ok"]):
			return {"ok": false, "error": "corrupt world_seed_hex"}
		parsed_seed = int(wh["value"])
	else:
		return {"ok": false, "error": "missing or invalid world_seed"}

	var parsed_tick := 0
	if d.has("current_tick"):
		var tp := _parse_int64(d["current_tick"])
		if not bool(tp["ok"]):
			return {"ok": false, "error": "invalid current_tick"}
		parsed_tick = int(tp["value"])
	elif d.has("current_tick_hex"):
		var th := _Rng.from_hex64(String(d["current_tick_hex"]))
		if not bool(th["ok"]):
			return {"ok": false, "error": "corrupt current_tick_hex"}
		parsed_tick = int(th["value"])
	else:
		return {"ok": false, "error": "invalid current_tick"}

	var parsed_next_sid := 500001
	if d.has("next_situation_id"):
		var np := _parse_int64(d["next_situation_id"])
		if not bool(np["ok"]):
			return {"ok": false, "error": "invalid next_situation_id"}
		parsed_next_sid = int(np["value"])
	elif d.has("next_situation_id_hex"):
		var nh := _Rng.from_hex64(String(d["next_situation_id_hex"]))
		if not bool(nh["ok"]):
			return {"ok": false, "error": "corrupt next_situation_id_hex"}
		parsed_next_sid = int(nh["value"])
	else:
		return {"ok": false, "error": "invalid next_situation_id"}
	if parsed_next_sid <= 0:
		return {"ok": false, "error": "invalid non-positive next_situation_id"}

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
		if d.has(ik) and not bool(_parse_int64(d[ik])["ok"]):
			return {"ok": false, "error": "invalid integer field %s in snapshot" % ik}

	var raw_setls: Variant = d.get("settlements", null)
	var raw_slots: Variant = d.get("player_slots", {})
	var raw_engine: Variant = d.get("beat_engine", null)
	var raw_stress: Variant = d.get("world_stress", null)
	var raw_hist: Variant = d.get("recent_kind_history", null)
	var raw_thist: Variant = d.get("recent_template_history", null)
	var raw_lksd: Variant = d.get("last_kind_spawn_day", {})
	var raw_lsksd: Variant = d.get("last_setl_kind_spawn_day", {})
	var raw_nc: Variant = d.get("nudge_counts", {})
	if not (raw_setls is Dictionary) or (restore_slots and not (raw_slots is Dictionary)) or not (raw_engine is Dictionary) or not (raw_stress is Dictionary):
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
		if sd.has("id"):
			var sh := _parse_int64(sd["id"])
			if not bool(sh["ok"]):
				return {"ok": false, "error": "corrupt settlement id"}
			sid = int(sh["value"])
		elif sd.has("id_hex"):
			var sh := _Rng.from_hex64(String(sd["id_hex"]))
			if not bool(sh["ok"]):
				return {"ok": false, "error": "corrupt settlement id_hex"}
			sid = int(sh["value"])
			sd.erase("id_hex")
		if sid <= 0 or str(sid) != String(k):
			return {"ok": false, "error": "invalid or mismatched settlement id"}
		if not _is_valid_int(sd.get("tier", 1)):
			return {"ok": false, "error": "invalid settlement tier"}
		if sd.has("stress") and (not _is_finite_num(sd["stress"]) or float(sd["stress"]) < 0.0 or float(sd["stress"]) > 1.0):
			return {"ok": false, "error": "invalid settlement stress"}
		var nbs: Array = []
		if sd.has("neighbors"):
			if not (sd["neighbors"] is Array):
				return {"ok": false, "error": "corrupt settlement neighbors"}
			for nb in (sd["neighbors"] as Array):
				var nbp := _parse_int64(nb)
				if not bool(nbp["ok"]):
					return {"ok": false, "error": "corrupt neighbor id"}
				nbs.append(int(nbp["value"]))
		elif sd.has("neighbors_hex"):
			if not (sd["neighbors_hex"] is Array):
				return {"ok": false, "error": "corrupt settlement neighbors_hex"}
			for nbh in (sd["neighbors_hex"] as Array):
				var parsed_nb := _Rng.from_hex64(String(nbh))
				if not bool(parsed_nb["ok"]):
					return {"ok": false, "error": "corrupt neighbor hex64"}
				nbs.append(int(parsed_nb["value"]))
			sd.erase("neighbors_hex")
		sd["id"] = sid
		sd["tier"] = int(sd.get("tier", 1))
		sd["neighbors"] = nbs
		new_setls[sid] = sd

	var new_notables_by_id: Dictionary = {}
	var new_notables_by_setl: Dictionary = {}
	for sid_k in new_setls.keys():
		new_notables_by_setl[int(sid_k)] = []
	if d.has("notables"):
		var raw_nots: Variant = d["notables"]
		if not (raw_nots is Array):
			return {"ok": false, "error": "corrupt notables array in snapshot"}
		for n_v in (raw_nots as Array):
			if not (n_v is Dictionary):
				return {"ok": false, "error": "non-Dictionary notable entry in snapshot"}
			var nd: Dictionary = n_v
			var nid_p := _parse_int64(nd.get("id", null))
			var res_p := _parse_int64(nd.get("residence", null))
			if not bool(nid_p["ok"]) or not bool(res_p["ok"]):
				return {"ok": false, "error": "corrupt notable id or residence in snapshot"}
			var nid := int(nid_p["value"])
			var res_id := int(res_p["value"])
			var rec := {
				"id": nid,
				"name": String(nd.get("name", "")),
				"residence": res_id,
				"role": String(nd.get("role", "merchant")),
			}
			new_notables_by_id[nid] = rec
			if not new_notables_by_setl.has(res_id):
				new_notables_by_setl[res_id] = []
			(new_notables_by_setl[res_id] as Array).append(rec)
		for sid_k in new_notables_by_setl.keys():
			var nlst: Array = new_notables_by_setl[sid_k]
			nlst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var new_slots: Dictionary = {}
	if restore_slots:
		for sk in (raw_slots as Dictionary).keys():
			var sks := String(sk)
			if not sks.is_valid_int():
				return {"ok": false, "error": "non-integer player_slot key '%s'" % sks}
			var slot_id := sks.to_int()
			if slot_id < 0:
				return {"ok": false, "error": "invalid negative player_slot '%s'" % sks}
			var ps_res := _parse_slot_entry(slot_id, (raw_slots as Dictionary)[sk])
			if not bool(ps_res["ok"]):
				return ps_res
			new_slots[slot_id] = ps_res["value"]

	var tmp_engine := _BeatEngine.new(catalog, parsed_seed)
	if not tmp_engine.from_dict(raw_engine) or tmp_engine.world_seed != parsed_seed:
		return {"ok": false, "error": "corrupt beat_engine state in snapshot"}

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
	for r in (raw_hist as Array):
		if not (r is Dictionary):
			return {"ok": false, "error": "non-Dictionary entry in recent_kind_history"}
		var rd: Dictionary = r
		if not _is_valid_int(rd.get("day", 0)):
			return {"ok": false, "error": "corrupt day in recent_kind_history"}
		var hsid := 0
		if rd.has("settlement_id"):
			var hp := _parse_int64(rd["settlement_id"])
			if not bool(hp["ok"]):
				return {"ok": false, "error": "corrupt settlement_id in recent_kind_history"}
			hsid = int(hp["value"])
		elif rd.has("settlement_id_hex"):
			var hsh := _Rng.from_hex64(String(rd["settlement_id_hex"]))
			if not bool(hsh["ok"]):
				return {"ok": false, "error": "corrupt settlement_id_hex in recent_kind_history"}
			hsid = int(hsh["value"])
		else:
			return {"ok": false, "error": "corrupt settlement_id in recent_kind_history"}
		new_khist.append({
			"day": int(rd.get("day", 0)),
			"kind": String(rd.get("kind", "")),
			"settlement_id": hsid,
			"is_dark": bool(rd.get("is_dark", false)),
		})

	var new_thist: Array[Dictionary] = []
	for r in (raw_thist as Array):
		if not (r is Dictionary):
			return {"ok": false, "error": "non-Dictionary entry in recent_template_history"}
		var rd: Dictionary = r
		if not _is_valid_int(rd.get("day", 0)):
			return {"ok": false, "error": "corrupt day in recent_template_history"}
		var hsid := 0
		if rd.has("settlement_id"):
			var hp := _parse_int64(rd["settlement_id"])
			if not bool(hp["ok"]):
				return {"ok": false, "error": "corrupt settlement_id in recent_template_history"}
			hsid = int(hp["value"])
		elif rd.has("settlement_id_hex"):
			var hsh := _Rng.from_hex64(String(rd["settlement_id_hex"]))
			if not bool(hsh["ok"]):
				return {"ok": false, "error": "corrupt settlement_id_hex in recent_template_history"}
			hsid = int(hsh["value"])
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
	_start_day = int(_parse_int64(d.get("start_day", 0))["value"])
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
	_notables_by_id = new_notables_by_id
	_notables_by_setl = new_notables_by_setl
	if restore_slots:
		_player_slots = new_slots
	else:
		_player_slots.clear()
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
	_quiet_checks = int(_parse_int64(d.get("quiet_checks", 0))["value"])
	_nudges_today = int(_parse_int64(d.get("nudges_today", 0))["value"])
	_last_nudge_day = int(_parse_int64(d.get("last_nudge_day", -1))["value"])
	_total_nudges = int(_parse_int64(d.get("total_nudges", 0))["value"])
	_cap_violations = int(_parse_int64(d.get("cap_violations", 0))["value"])
	_cooldown_violations = int(_parse_int64(d.get("cooldown_violations", 0))["value"])
	_nudge_counts = new_nc
	return {"ok": true, "state_hash": state_hash()}


# ------------------------------------------------------------------ Internal Serialization Helpers
func _serialize_slot_raw(ps: int) -> Dictionary:
	var pd: Dictionary = (_player_slots[ps] as Dictionary).duplicate(true)
	pd["player_slot"] = ps
	pd["focus_settlement_id"] = int(pd.get("focus_settlement_id", 0))
	var acc_out: Dictionary = {}
	var raw_acc: Dictionary = pd.get("accepted_quests", {})
	var qkeys := raw_acc.keys()
	qkeys.sort()
	for qk in qkeys:
		var qed: Dictionary = (raw_acc[qk] as Dictionary).duplicate(true)
		qed["settlement_id"] = int(qed.get("settlement_id", 0))
		qed["resolved_by_slot"] = int(qed.get("resolved_by_slot", -1))
		qed["accepted_tick"] = int(qed.get("accepted_tick", 0))
		qed["closed_tick"] = int(qed.get("closed_tick", -1))
		acc_out[String(qk)] = qed
	pd["accepted_quests"] = acc_out
	return pd


func _parse_slot_entry(expected_slot: int, pv: Variant) -> Dictionary:
	if not (pv is Dictionary):
		return {"ok": false, "error": "non-Dictionary player_slot entry"}
	var pd: Dictionary = (pv as Dictionary).duplicate(true)
	var slot_id := -1
	if pd.has("player_slot"):
		var psp := _parse_int64(pd["player_slot"])
		if not bool(psp["ok"]):
			return {"ok": false, "error": "corrupt player_slot"}
		slot_id = int(psp["value"])
	elif pd.has("player_slot_hex"):
		var psh := _Rng.from_hex64(String(pd["player_slot_hex"]))
		if not bool(psh["ok"]):
			return {"ok": false, "error": "corrupt player_slot_hex"}
		slot_id = int(psh["value"])
		pd.erase("player_slot_hex")
	if slot_id < 0 or slot_id != expected_slot:
		return {"ok": false, "error": "invalid negative or mismatched player_slot '%d'" % expected_slot}

	var focus_sid := 0
	if pd.has("focus_settlement_id"):
		var fp := _parse_int64(pd["focus_settlement_id"])
		if not bool(fp["ok"]):
			return {"ok": false, "error": "corrupt focus_settlement_id for slot %d" % slot_id}
		focus_sid = int(fp["value"])
	elif pd.has("focus_settlement_id_hex"):
		var fh := _Rng.from_hex64(String(pd["focus_settlement_id_hex"]))
		if not bool(fh["ok"]):
			return {"ok": false, "error": "corrupt focus_settlement_id_hex"}
		focus_sid = int(fh["value"])
		pd.erase("focus_settlement_id_hex")
	else:
		return {"ok": false, "error": "missing focus_settlement_id for slot %d" % slot_id}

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
		if qed.has("settlement_id"):
			var qsp := _parse_int64(qed["settlement_id"])
			if not bool(qsp["ok"]):
				return {"ok": false, "error": "corrupt accepted quest settlement_id"}
			qed["settlement_id"] = int(qsp["value"])
		elif qed.has("settlement_id_hex"):
			var qsh := _Rng.from_hex64(String(qed["settlement_id_hex"]))
			if not bool(qsh["ok"]):
				return {"ok": false, "error": "corrupt accepted quest settlement_id_hex"}
			qed["settlement_id"] = int(qsh["value"])
			qed.erase("settlement_id_hex")
		else:
			return {"ok": false, "error": "corrupt accepted quest settlement_id"}

		if qed.has("resolved_by_slot"):
			var qrp := _parse_int64(qed["resolved_by_slot"])
			if not bool(qrp["ok"]):
				return {"ok": false, "error": "corrupt accepted quest resolved_by_slot"}
			qed["resolved_by_slot"] = int(qrp["value"])
		elif qed.has("resolved_by_slot_hex"):
			var qrh := _Rng.from_hex64(String(qed["resolved_by_slot_hex"]))
			if not bool(qrh["ok"]):
				return {"ok": false, "error": "corrupt accepted quest resolved_by_slot_hex"}
			qed["resolved_by_slot"] = int(qrh["value"])
			qed.erase("resolved_by_slot_hex")
		else:
			qed["resolved_by_slot"] = -1

		var at_p := _parse_int64(qed.get("accepted_tick", 0))
		var ct_p := _parse_int64(qed.get("closed_tick", -1))
		if not bool(at_p["ok"]) or not bool(ct_p["ok"]):
			return {"ok": false, "error": "corrupt accepted quest ticks"}
		qed["accepted_tick"] = int(at_p["value"])
		qed["closed_tick"] = int(ct_p["value"])
		norm_acc[String(qk)] = qed

	var rep_p := _parse_int64(pd.get("reputation", 0))
	var coin_p := _parse_int64(pd.get("coin", 0))
	var seq_p := _parse_int64(pd.get("next_seq", 1))
	if not (bool(rep_p["ok"]) and bool(coin_p["ok"]) and bool(seq_p["ok"])):
		return {"ok": false, "error": "corrupt numeric ledger for slot %d" % slot_id}
	if not _is_finite_num(pd.get("fame", 0.0)) or not _is_finite_num(pd.get("infamy", 0.0)):
		return {"ok": false, "error": "corrupt fame/infamy for slot %d" % slot_id}
	pd.erase("schema_version")
	pd.erase("present")
	pd["player_slot"] = slot_id
	pd["focus_settlement_id"] = focus_sid
	pd["reputation"] = int(rep_p["value"])
	pd["coin"] = int(coin_p["value"])
	pd["next_seq"] = int(seq_p["value"])
	pd["accepted_quests"] = norm_acc
	return {"ok": true, "error": "", "value": pd}


func _to_unsigned_raw_dict(include_slots: bool) -> Dictionary:
	var setl_out: Dictionary = {}
	for sid in _sorted_settlement_ids():
		var sd: Dictionary = (_settlements[sid] as Dictionary).duplicate(true)
		sd["id"] = sid
		var nb_ints: Array = []
		for nb in sd.get("neighbors", []):
			nb_ints.append(int(nb))
		sd["neighbors"] = nb_ints
		setl_out[str(sid)] = sd

	var notables_out: Array = []
	var nids: Array[int] = []
	for nk in _notables_by_id.keys():
		nids.append(int(nk))
	nids.sort()
	for nid: int in nids:
		var nr: Dictionary = _notables_by_id[nid]
		notables_out.append({
			"id": nid,
			"name": String(nr.get("name", "")),
			"residence": int(nr.get("residence", 0)),
			"role": String(nr.get("role", "merchant")),
		})

	var slots_out: Dictionary = {}
	if include_slots:
		for ps in slot_ids():
			slots_out[str(ps)] = _serialize_slot_raw(ps)

	var khist_out: Array = []
	for rec: Dictionary in _recent_kind_history:
		var r := rec.duplicate(true)
		r["settlement_id"] = int(r.get("settlement_id", 0))
		khist_out.append(r)

	var thist_out: Array = []
	for rec: Dictionary in _recent_template_history:
		var r := rec.duplicate(true)
		r["settlement_id"] = int(r.get("settlement_id", 0))
		thist_out.append(r)

	return {
		"format": "realm-m5-density-director",
		"schema_version": SCHEMA_VERSION,
		"version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"next_situation_id": next_situation_id,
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
		"notables": notables_out,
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
		"beat_engine": beat_engine._build_raw_save_dict(),
	}


# ------------------------------------------------------------------ NoticeFeed Surfacing Sink (Per-Slot!)
func _emit_notice_for_slot(player_slot: int, notice_kind: String, quest: Dictionary, extra: Dictionary = {}) -> Dictionary:
	if notice_feed == null or player_slot < 0 or not notice_feed.has_slot(player_slot) or quest.is_empty():
		return {"ok": false, "routed": "detached"}
	var sit_kind := String(quest.get("situation_kind", ""))
	if sit_kind.is_empty():
		return {"ok": false, "routed": "unknown"}
	var setl_id := int(quest.get("settlement_id", 0))
	var ev_id := int(quest.get("situation_id", 0))
	var clock: Dictionary = quest.get("clock", {}) if quest.get("clock") is Dictionary else {}
	var surfaces: Dictionary = quest.get("surfaces", {}) if quest.get("surfaces") is Dictionary else {}
	var pst: Dictionary = _player_slots.get(player_slot, {})
	var focus_sid := int(pst.get("focus_settlement_id", setl_id))
	var importance := clampf(float(extra.get("importance", clock.get("urgency", 0.5))), 0.05, 1.0)
	var base_ctx := {
		"event_id": ev_id,
		"settlement_id": setl_id,
		"player_settlement_id": focus_sid,
		"in_settlement": focus_sid == setl_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000,
		"importance": importance,
		"player_caused": bool(extra.get("player_caused", false)),
	}
	match notice_kind:
		"offer":
			var stg := _resolve_notice_stage(sit_kind, String(clock.get("stage", "simmer")))
			base_ctx["text"] = String(extra.get("text", surfaces.get("title", quest.get("quest_id", ""))))
			return notice_feed.push_situation(player_slot, sit_kind, stg, base_ctx)
		"stage_escalated":
			var stg := _resolve_notice_stage(sit_kind, String(extra.get("stage", clock.get("stage", "boil"))))
			base_ctx["text"] = String(extra.get("text", surfaces.get("ambient_rumour", surfaces.get("title", ""))))
			return notice_feed.push_situation(player_slot, sit_kind, stg, base_ctx)
		"completed":
			var deed_kind := String(extra.get("deed_kind", ""))
			var txt := String(extra.get("text", surfaces.get("giver_thanks", "")))
			var deed_res := {}
			if not deed_kind.is_empty() and not notice_feed.entry_for_deed(deed_kind).is_empty():
				var dctx := base_ctx.duplicate()
				dctx["is_actor"] = true
				dctx["witnessed"] = true
				dctx["target_alive"] = true
				dctx["acted_on"] = true
				dctx["succeeded"] = true
				dctx["discovered"] = true
				dctx["player_caused"] = true
				dctx["text"] = txt
				deed_res = notice_feed.push_deed(player_slot, deed_kind, dctx)
			var cctx := base_ctx.duplicate()
			cctx["player_caused"] = true
			cctx["text"] = txt
			var close_res := notice_feed.push_situation(player_slot, sit_kind, "closed", cctx)
			if not deed_res.is_empty() and String(deed_res.get("routed", "")) != "background":
				return deed_res
			return close_res
		"failed":
			var fail_stage := "due" if not notice_feed.entry_for_situation(sit_kind, "due").is_empty() else (
				"strike" if not notice_feed.entry_for_situation(sit_kind, "strike").is_empty() else "closed"
			)
			base_ctx["text"] = String(extra.get("text", "The deadline passed."))
			return notice_feed.push_situation(player_slot, sit_kind, fail_stage, base_ctx)
		"moot":
			base_ctx["text"] = String(extra.get("text", surfaces.get("giver_moot", quest.get("moot_cause", ""))))
			return notice_feed.push_situation(player_slot, sit_kind, "closed", base_ctx)
		_:
			return {"ok": false, "routed": "unknown"}


func _resolve_notice_stage(sit_kind: String, preferred: String) -> String:
	if notice_feed == null:
		return preferred
	if not notice_feed.entry_for_situation(sit_kind, preferred).is_empty():
		return preferred
	for fb: String in ["crisis", "strike", "boil", "simmer", "closed"]:
		if not notice_feed.entry_for_situation(sit_kind, fb).is_empty():
			return fb
	return "closed"


# ------------------------------------------------------------------ Internal Pacing Helpers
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
		if spawn_only_at != 0 and sid != spawn_only_at:
			continue
		if bool((_settlements[sid] as Dictionary).get("by_entry", false)):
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
		if (k == KIND_WISH and real_wishes_only) or (not kinds_allowed.is_empty() and not (k in kinds_allowed)):
			continue
		var w := 1.0
		for skey: String in STRESS_KIND_BOOSTS.keys():
			var slevel := float(_world_stress.get(skey, 0.0))
			var smap: Dictionary = STRESS_KIND_BOOSTS[skey]
			if smap.has(k):
				w += slevel * (float(smap[k]) - 1.0)
		w *= clampf(float(kind_lean.get(k, 1.0)), 0.0, 8.0)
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
		if int(q.get("settlement_id", 0)) in near_u and not _is_old_news(q):
			cnt += 1
	return cnt


## How many checks in a row nothing may be going on near him before the director steps in (quests.director_strength): gentle waits
## twice as long as normal, insistent steps in at once. Every strength did the same before: only the daily limit was scaled, and that
## was never reached.
func patience(in_arrival: bool) -> int:
	if planted_all_news:
		return 1 if in_arrival else 2
	return maxi(1, roundi((1.0 if in_arrival else 2.0) / maxf(director_strength, 0.1)))


## Is there a place where one more trouble may open? Where every town that may have one is full, a nudge would do nothing.
func _has_room() -> bool:
	if director_bypass or planted_all_news:
		return true
	var active := beat_engine.get_quests_by_state("active")
	if active.size() >= valley_concurrent_cap:
		return false
	var counts: Dictionary = {}
	for q: Dictionary in active:
		counts[int(q.get("settlement_id", 0))] = int(counts.get(int(q.get("settlement_id", 0)), 0)) + 1
	return _sorted_settlement_ids().any(func(sid: int) -> bool: return (spawn_only_at == 0 or sid == spawn_only_at) and int(counts.get(sid, 0)) < per_settlement_cap)


## A notice nobody has taken up in all these days is nothing going on any more. While it counted, one old notice at home kept the
## director silent for weeks, whatever its strength. What somebody has taken up counts to its end.
func _is_old_news(q: Dictionary) -> bool:
	if planted_all_news or director_strength <= 0.0:
		return false
	if current_tick - int(q.get("materialized_tick", current_tick)) < int(STALE_DAYS / director_strength * TICKS_PER_DAY):
		return false
	var qid := String(q.get("quest_id", ""))
	return not slot_ids().any(func(ps: int) -> bool: return ((_player_slots[ps] as Dictionary).get("accepted_quests", {}) as Dictionary).has(qid))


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
	var q_obj := beat_engine.get_quest(quest_id)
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
		_emit_notice_for_slot(ps, "moot" if new_status == "moot" else "failed", q_obj)


static func _first_active_slot_quest(acc: Dictionary) -> String:
	var keys := acc.keys()
	keys.sort()
	for k in keys:
		var e: Dictionary = acc[k]
		if String(e.get("status", "")) == "active":
			return String(k)
	return ""
