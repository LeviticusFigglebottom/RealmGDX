class_name BalanceTelemetryLog
extends RefCounted
## GAPS G-40: Strictly opt-in local balance telemetry sidecar (`*.telemetry.jsonl`).
##
## Rules:
##   - Default OFF (`enabled = false`): does nothing and writes zero files unless explicitly opted in.
##   - Local-only sidecar beside a save file (NEVER transmitted over network, zero PII).
##   - MULTIPLAYER_READY: all counters and events keyed per `player_slot: int` (0..254), zero singletons.
##   - Bounded ring buffer (`max_events`, default 4096) so long soak runs never grow unbounded.
##   - Theme-neutral pure data (zero fantasy nouns, zero raw RNG).

const FORMAT := "realm-balance-telemetry/1"
const DEFAULT_MAX_EVENTS := 4096

var enabled: bool = false
var world_seed: int = 0
var preset_name: String = ""
var max_events: int = DEFAULT_MAX_EVENTS

var _slots: Dictionary = {}       # int slot -> Dictionary metrics
var _events: Array[Dictionary] = []
var _seq: int = 0


func _init(p_enabled: bool = false, p_seed: int = 0, p_preset: String = "", p_max_events: int = DEFAULT_MAX_EVENTS) -> void:
	enabled = p_enabled
	world_seed = p_seed
	preset_name = p_preset
	max_events = maxi(64, p_max_events)


func set_enabled(v: bool) -> void:
	enabled = v


func _ensure_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {
			"slot": slot,
			"session_seconds": 0,
			"deaths": 0,
			"defeat_outcomes": {},
			"first_deed_consequence_s": -1,
			"situations_seen": 0,
			"situations_solved": 0,
			"situations_moot": 0,
			"situations_failed": 0,
			"fast_travel_m": 0,
			"foot_travel_m": 0,
			"combats_won": 0,
			"combats_lost": 0,
			"combat_ttk_ms_total": 0,
			"balance_samples": [],
		}
	return _slots[slot] as Dictionary


func _push_event(slot: int, kind: String, sim_s: int, payload: Dictionary) -> void:
	if not enabled:
		return
	_seq += 1
	var rec := {
		"format": FORMAT,
		"seq": _seq,
		"slot": slot,
		"kind": kind,
		"sim_s": sim_s,
		"data": payload.duplicate(true),
	}
	_events.append(rec)
	if _events.size() > max_events:
		_events.remove_at(0)


func record_session_tick(slot: int, delta_s: int) -> void:
	if not enabled or delta_s <= 0:
		return
	var s := _ensure_slot(slot)
	s["session_seconds"] = int(s["session_seconds"]) + delta_s


func record_balance(slot: int, sim_s: int, currency_units: int) -> void:
	if not enabled:
		return
	var s := _ensure_slot(slot)
	var samples: Array = s["balance_samples"]
	samples.append({"sim_s": sim_s, "units": currency_units})
	if samples.size() > 256:
		samples.remove_at(0)
	_push_event(slot, "balance", sim_s, {"units": currency_units})


func record_defeat(slot: int, sim_s: int, outcome_id: String, lethal: bool = false) -> void:
	if not enabled:
		return
	var s := _ensure_slot(slot)
	if lethal:
		s["deaths"] = int(s["deaths"]) + 1
	var outcomes: Dictionary = s["defeat_outcomes"]
	outcomes[outcome_id] = int(outcomes.get(outcome_id, 0)) + 1
	_push_event(slot, "defeat", sim_s, {"outcome": outcome_id, "lethal": lethal})


func record_deed_consequence(slot: int, sim_s: int, deed_kind: String, consequence_kind: String) -> void:
	if not enabled:
		return
	var s := _ensure_slot(slot)
	if int(s["first_deed_consequence_s"]) < 0:
		s["first_deed_consequence_s"] = maxi(0, sim_s)
	_push_event(slot, "deed_consequence", sim_s, {"deed": deed_kind, "consequence": consequence_kind})


func record_situation(slot: int, sim_s: int, situation_kind: String, stage: String) -> void:
	if not enabled:
		return
	var s := _ensure_slot(slot)
	match stage:
		"seen", "opened":
			s["situations_seen"] = int(s["situations_seen"]) + 1
		"solved", "resolved":
			s["situations_solved"] = int(s["situations_solved"]) + 1
		"moot":
			s["situations_moot"] = int(s["situations_moot"]) + 1
		"failed":
			s["situations_failed"] = int(s["situations_failed"]) + 1
	_push_event(slot, "situation", sim_s, {"situation_kind": situation_kind, "stage": stage})


func record_travel(slot: int, sim_s: int, meters: int, fast_travel: bool) -> void:
	if not enabled or meters <= 0:
		return
	var s := _ensure_slot(slot)
	if fast_travel:
		s["fast_travel_m"] = int(s["fast_travel_m"]) + meters
	else:
		s["foot_travel_m"] = int(s["foot_travel_m"]) + meters
	_push_event(slot, "travel", sim_s, {"meters": meters, "fast": fast_travel})


func record_combat(slot: int, sim_s: int, won: bool, ttk_ms: int) -> void:
	if not enabled:
		return
	var s := _ensure_slot(slot)
	if won:
		s["combats_won"] = int(s["combats_won"]) + 1
	else:
		s["combats_lost"] = int(s["combats_lost"]) + 1
	s["combat_ttk_ms_total"] = int(s["combat_ttk_ms_total"]) + maxi(0, ttk_ms)
	_push_event(slot, "combat", sim_s, {"won": won, "ttk_ms": maxi(0, ttk_ms)})


func event_count() -> int:
	return _events.size()


func slot_summary(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	var s: Dictionary = (_slots[slot] as Dictionary).duplicate(true)
	var ft := int(s["fast_travel_m"])
	var fm := int(s["foot_travel_m"])
	var tot_m := ft + fm
	s["fast_travel_share_bp"] = (ft * 10000 / tot_m) if tot_m > 0 else 0
	var fights := int(s["combats_won"]) + int(s["combats_lost"])
	s["mean_combat_ttk_ms"] = (int(s["combat_ttk_ms_total"]) / fights) if fights > 0 else 0
	return s


func summarize() -> Dictionary:
	var out_slots := {}
	var keys := _slots.keys()
	keys.sort()
	for k: Variant in keys:
		var slot := int(k)
		out_slots[str(slot)] = slot_summary(slot)
	var doc := {
		"format": FORMAT,
		"enabled": enabled,
		"world_seed": world_seed,
		"preset": preset_name,
		"event_count": _events.size(),
		"slots": out_slots,
	}
	doc["digest"] = RealmRng.hash_variant(doc)
	return doc


static func sidecar_path_for(save_path: String) -> String:
	if save_path.ends_with(".rlmsav"):
		return save_path.trim_suffix(".rlmsav") + ".telemetry.jsonl"
	return save_path + ".telemetry.jsonl"


## Writes an opt-in local JSONL sidecar beside `save_path`. Returns `{"ok": true, "written": false}` when disabled.
func flush_sidecar(save_path: String) -> Dictionary:
	if not enabled:
		return {"ok": true, "written": false, "path": "", "lines": 0}
	var out_path := sidecar_path_for(save_path)
	var parent_dir := out_path.get_base_dir()
	if parent_dir != "":
		DirAccess.make_dir_recursive_absolute(parent_dir)
	var tmp_path := out_path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "written": false, "error": "cannot open telemetry temp file: %s" % tmp_path}
	var lines := 0
	for rec: Dictionary in _events:
		f.store_line(RealmRng.canonical_json(rec))
		lines += 1
	var summary_line := {"format": FORMAT, "kind": "summary", "summary": summarize()}
	f.store_line(RealmRng.canonical_json(summary_line))
	lines += 1
	f.close()
	var err := DirAccess.rename_absolute(tmp_path, out_path)
	if err != OK:
		return {"ok": false, "written": false, "error": "rename failed: %d" % err}
	return {"ok": true, "written": true, "path": out_path, "lines": lines}
