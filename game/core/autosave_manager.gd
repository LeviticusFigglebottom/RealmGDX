class_name AutosaveManager
extends RefCounted
## Host autosave ring, coalescing trigger gate, keep-last-good recovery & ironman permadeath policy
## (docs/SAVES.md §3, data/config/client_prefs.json, SIM_CONTRACT §15).
##
## Built cleanly on top of Step 0 `SaveGame`, `GameSession`, and `ClientPrefsStore`:
##   - Reads host policy knobs from `ClientPrefsStore`:
##       * `save.autosave_slots` (default 3, range 1..10)
##       * `save.autosave_interval_min` (default 15, range 0..120)
##       * `save.autosave_min_gap_s` (default 60, range 10..600)
##       * `save.autosave_on_travel` / `save.autosave_on_sleep` / `save.autosave_on_dungeon_entry`
##     plus `combat.permadeath` (`ironman`) from `GameSession`.
##   - Rotating autosave ring (`autosave_0.rlmsav` .. `autosave_<N-1>.rlmsav`) with atomic `.tmp` write,
##     post-write CRC/TLV validation, and `.bak` keep-last-good fallback via `SaveGame`.
##   - Coalescing trigger gate across `timer`, `travel`, `sleep`, `dungeon_entry`, `scene_change`,
##     `quest_complete`, `deed_major`, `manual_quick`, and `exit`: respects `min_gap_s`, defers while
##     any player slot is in a blocked state (`combat`, `falling`, `dialogue`, `trial`), never queues
##     duplicate concurrent saves, and executes strictly at tick boundaries via `flush_pending(session)`.
##   - Ironman mode (`combat.permadeath == true`): writes exclusively to `ironman_<world_id>.rlmsav`
##     (with `.bak` crash backup), rejects manual & quick multi-slot saves, and closes out the run on
##     fatal permadeath via `on_player_death_ironman(world_id)`.
##   - Strictly path-safe (`world_id` & filename traversal protection), ZERO player singletons,
##     ZERO raw RNG, ZERO `var_to_bytes`/`store_var`.

signal autosave_completed(result: Dictionary)
signal autosave_deferred(trigger: String, reason: String)
signal autosave_failed(trigger: String, error: String)
signal ironman_closed(world_id: String, result: Dictionary)

const DEFAULT_SAVES_ROOT := "user://saves"
const DEFAULT_AUTOSAVE_SLOTS := 3
const DEFAULT_INTERVAL_MIN := 15
const DEFAULT_MIN_GAP_S := 60
const MIN_AUTOSAVE_SLOTS := 1
const MAX_AUTOSAVE_SLOTS := 10
const MIN_GAP_FLOOR_S := 10
const MAX_GAP_CEIL_S := 600
const MAX_INTERVAL_MIN := 120
const MAX_WORLD_ID_LEN := 64

const AUTOSAVE_PREFIX := "autosave_"
const QUICK_FILENAME := "quick.rlmsav"
const IRONMAN_PREFIX := "ironman_"
const IRONMAN_ARCHIVE_EXT := ".closed.rlmarch"

const TRIGGER_TIMER := "timer"
const TRIGGER_TRAVEL := "travel"
const TRIGGER_SLEEP := "sleep"
const TRIGGER_DUNGEON_ENTRY := "dungeon_entry"
const TRIGGER_SCENE_CHANGE := "scene_change"
const TRIGGER_QUEST_COMPLETE := "quest_complete"
const TRIGGER_DEED_MAJOR := "deed_major"
const TRIGGER_MANUAL_QUICK := "manual_quick"
const TRIGGER_EXIT := "exit"

const KNOWN_TRIGGERS := [
	TRIGGER_TIMER,
	TRIGGER_TRAVEL,
	TRIGGER_SLEEP,
	TRIGGER_DUNGEON_ENTRY,
	TRIGGER_SCENE_CHANGE,
	TRIGGER_QUEST_COMPLETE,
	TRIGGER_DEED_MAJOR,
	TRIGGER_MANUAL_QUICK,
	TRIGGER_EXIT,
]

const TRIGGER_PRIORITY := {
	TRIGGER_TIMER: 10,
	TRIGGER_TRAVEL: 20,
	TRIGGER_SCENE_CHANGE: 25,
	TRIGGER_SLEEP: 30,
	TRIGGER_DUNGEON_ENTRY: 35,
	TRIGGER_QUEST_COMPLETE: 40,
	TRIGGER_DEED_MAJOR: 45,
	TRIGGER_MANUAL_QUICK: 60,
	TRIGGER_EXIT: 100,
}

const TRIGGER_PREF_MAP := {
	TRIGGER_TRAVEL: "save.autosave_on_travel",
	TRIGGER_SLEEP: "save.autosave_on_sleep",
	TRIGGER_DUNGEON_ENTRY: "save.autosave_on_dungeon_entry",
}

const BLOCK_COMBAT := "combat"
const BLOCK_FALLING := "falling"
const BLOCK_DIALOGUE := "dialogue"
const BLOCK_TRIAL := "trial"

const _RESERVED_WIN_NAMES := [
	"CON", "PRN", "AUX", "NUL",
	"COM1", "COM2", "COM3", "COM4", "COM5", "COM6", "COM7", "COM8", "COM9",
	"LPT1", "LPT2", "LPT3", "LPT4", "LPT5", "LPT6", "LPT7", "LPT8", "LPT9",
]

var prefs: ClientPrefsStore = null
var saves_root: String = DEFAULT_SAVES_ROOT
var is_host: bool = true

var _clock_s: float = 0.0
var _last_save_s: float = -1.0e9
var _has_saved_once: bool = false
var _pending: Dictionary = {}
var _in_flight: bool = false
var _slot_blockers: Dictionary = {}      # player_slot (int) -> Dictionary{reason: true}
var _trigger_overrides: Dictionary = {}  # trigger (String) -> bool
var _serial_by_world: Dictionary = {}    # world_id (String) -> int
var _history: Array[Dictionary] = []


func _init(
	p_prefs: ClientPrefsStore = null,
	p_saves_root: String = DEFAULT_SAVES_ROOT,
	p_is_host: bool = true
) -> void:
	prefs = p_prefs
	if p_saves_root.strip_edges() != "":
		saves_root = p_saves_root
	is_host = p_is_host


func set_saves_root(root_path: String) -> bool:
	settle_all()
	if root_path.strip_edges() == "":
		return false
	saves_root = root_path
	return true


func reset_state() -> void:
	settle_all()
	_clock_s = 0.0
	_last_save_s = -1.0e9
	_has_saved_once = false
	_pending.clear()
	_in_flight = false
	_slot_blockers.clear()
	_serial_by_world.clear()
	_history.clear()


# ---- Host Policy Readers (ClientPrefsStore + combat.permadeath) ----

func get_autosave_slots() -> int:
	if is_instance_valid(prefs) and prefs.has_pref("save.autosave_slots"):
		return clampi(int(prefs.get_pref(0, "save.autosave_slots")), MIN_AUTOSAVE_SLOTS, MAX_AUTOSAVE_SLOTS)
	return DEFAULT_AUTOSAVE_SLOTS


func get_interval_min() -> int:
	if prefs != null and prefs.has_pref("save.autosave_interval_min"):
		return clampi(int(prefs.get_pref(0, "save.autosave_interval_min")), 0, MAX_INTERVAL_MIN)
	return DEFAULT_INTERVAL_MIN


func get_min_gap_s() -> int:
	if prefs != null and prefs.has_pref("save.autosave_min_gap_s"):
		return clampi(int(prefs.get_pref(0, "save.autosave_min_gap_s")), MIN_GAP_FLOOR_S, MAX_GAP_CEIL_S)
	return DEFAULT_MIN_GAP_S


static func is_ironman_session(session: GameSession) -> bool:
	if session == null:
		return false
	if session.ironman:
		return true
	return bool(session.config_overrides.get("combat.permadeath", false))


func is_trigger_enabled(trigger: String, ironman_active: bool = false) -> bool:
	if not (trigger in KNOWN_TRIGGERS):
		return false
	if trigger == TRIGGER_MANUAL_QUICK:
		return not ironman_active
	if trigger == TRIGGER_EXIT:
		return true
	if trigger == TRIGGER_TIMER:
		return get_interval_min() > 0
	if ironman_active:
		# Per data/config/client_prefs.json & docs/SAVES.md §3: ironman always saves on every trigger.
		return true
	if TRIGGER_PREF_MAP.has(trigger) and prefs != null:
		var pkey := String(TRIGGER_PREF_MAP[trigger])
		if prefs.has_pref(pkey):
			return bool(prefs.get_pref(0, pkey))
	if _trigger_overrides.has(trigger):
		return bool(_trigger_overrides[trigger])
	return true


func set_trigger_enabled(trigger: String, enabled: bool) -> Dictionary:
	if not (trigger in KNOWN_TRIGGERS):
		return {"ok": false, "error": "unknown autosave trigger '%s'" % trigger}
	if TRIGGER_PREF_MAP.has(trigger) and prefs != null:
		return prefs.set_host_pref(String(TRIGGER_PREF_MAP[trigger]), enabled)
	_trigger_overrides[trigger] = enabled
	return {"ok": true, "error": "", "trigger": trigger, "enabled": enabled}


func get_policy(session: GameSession = null) -> Dictionary:
	var iron := is_ironman_session(session)
	return {
		"is_host": is_host,
		"ironman": iron,
		"autosave_slots": get_autosave_slots(),
		"autosave_interval_min": get_interval_min(),
		"autosave_min_gap_s": get_min_gap_s(),
		"on_travel": is_trigger_enabled(TRIGGER_TRAVEL, iron),
		"on_sleep": is_trigger_enabled(TRIGGER_SLEEP, iron),
		"on_dungeon_entry": is_trigger_enabled(TRIGGER_DUNGEON_ENTRY, iron),
		"on_scene_change": is_trigger_enabled(TRIGGER_SCENE_CHANGE, iron),
		"on_quest_complete": is_trigger_enabled(TRIGGER_QUEST_COMPLETE, iron),
		"on_deed_major": is_trigger_enabled(TRIGGER_DEED_MAJOR, iron),
		"manual_quick_allowed": not iron,
	}


# ---- Strict Path-Safety & World Directory Resolution ----

## Validates `world_id` strictly: blocks path traversal, separators, control chars, reserved Windows
## device names, and any character outside `[A-Za-z0-9_-]`. Returns "" when valid, else an error message.
static func validate_world_id(world_id: String) -> String:
	if world_id == "" or world_id != world_id.strip_edges():
		return "world_id must be non-empty without leading or trailing whitespace"
	if world_id.length() > MAX_WORLD_ID_LEN:
		return "world_id exceeds max length %d" % MAX_WORLD_ID_LEN
	if world_id.find("..") >= 0:
		return "world_id must not contain '..'"
	for i in world_id.length():
		var c := world_id.unicode_at(i)
		var is_digit := c >= 48 and c <= 57
		var is_upper := c >= 65 and c <= 90
		var is_lower := c >= 97 and c <= 122
		var is_dash_or_under := c == 45 or c == 95
		if not (is_digit or is_upper or is_lower or is_dash_or_under):
			return "world_id contains illegal character at index %d" % i
	var base_upper := world_id.get_slice(".", 0).to_upper()
	if base_upper in _RESERVED_WIN_NAMES:
		return "world_id uses reserved device name '%s'" % base_upper
	return ""


## Produces a safe `[A-Za-z0-9_-]` world identifier from an arbitrary user-entered campaign label.
static func sanitize_world_id(raw: String) -> String:
	var s := raw.strip_edges()
	var buf := ""
	var prev_under := false
	for i in s.length():
		var c := s.unicode_at(i)
		var ok_char := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 45 or c == 95
		if ok_char:
			if c == 95:
				if not prev_under and buf != "":
					buf += "_"
					prev_under = true
			else:
				buf += char(c)
				prev_under = false
		else:
			if not prev_under and buf != "":
				buf += "_"
				prev_under = true
		if buf.length() >= MAX_WORLD_ID_LEN:
			break
	while buf.ends_with("_") or buf.ends_with("-"):
		buf = buf.substr(0, buf.length() - 1)
	while buf.begins_with("_") or buf.begins_with("-"):
		buf = buf.substr(1)
	if buf == "":
		buf = "world"
	if buf.to_upper() in _RESERVED_WIN_NAMES:
		buf = "w_" + buf
	if buf.length() > MAX_WORLD_ID_LEN:
		buf = buf.substr(0, MAX_WORLD_ID_LEN)
	return buf


static func _abs_path(p: String) -> String:
	if p.begins_with("res://") or p.begins_with("user://"):
		return ProjectSettings.globalize_path(p)
	return p


func resolve_world_dir(world_id: String) -> Dictionary:
	var verr := validate_world_id(world_id)
	if verr != "":
		return {"ok": false, "code": "invalid_world_id", "path": "", "error": verr}
	var root_abs := _abs_path(saves_root).simplify_path()
	if root_abs == "":
		return {"ok": false, "code": "invalid_root", "path": "", "error": "saves_root is empty"}
	var target := root_abs.path_join(world_id).simplify_path()
	if target.get_base_dir() != root_abs or target.get_file() != world_id:
		return {"ok": false, "code": "invalid_world_id", "path": "", "error": "world_id escapes saves root"}
	return {"ok": true, "code": "", "path": target, "error": ""}


func _resolve_world_file(world_id: String, filename: String) -> Dictionary:
	var wd := resolve_world_dir(world_id)
	if not bool(wd["ok"]):
		return wd
	var fn_err := SaveGame.validate_slot_filename(filename)
	if fn_err != "":
		return {"ok": false, "code": "invalid_name", "path": "", "error": fn_err}
	var wdir := String(wd["path"])
	var full := wdir.path_join(filename).simplify_path()
	if full.get_base_dir() != wdir or full.get_file() != filename:
		return {"ok": false, "code": "invalid_name", "path": "", "error": "save filename escapes world directory"}
	return {"ok": true, "code": "", "path": full, "world_dir": wdir, "filename": filename, "error": ""}


func autosave_slot_path(world_id: String, idx: int) -> Dictionary:
	if idx < 0 or idx >= MAX_AUTOSAVE_SLOTS:
		return {"ok": false, "code": "invalid_slot", "path": "", "error": "autosave index %d out of range" % idx}
	return _resolve_world_file(world_id, "%s%d%s" % [AUTOSAVE_PREFIX, idx, SaveGame.SAVE_EXT])


func ironman_slot_path(world_id: String) -> Dictionary:
	var verr := validate_world_id(world_id)
	if verr != "":
		return {"ok": false, "code": "invalid_world_id", "path": "", "error": verr}
	return _resolve_world_file(world_id, "%s%s%s" % [IRONMAN_PREFIX, world_id, SaveGame.SAVE_EXT])


func ironman_archive_path(world_id: String) -> Dictionary:
	var wd := resolve_world_dir(world_id)
	if not bool(wd["ok"]):
		return wd
	var wdir := String(wd["path"])
	var fname := "%s%s%s" % [IRONMAN_PREFIX, world_id, IRONMAN_ARCHIVE_EXT]
	var full := wdir.path_join(fname).simplify_path()
	if full.get_base_dir() != wdir or full.get_file() != fname:
		return {"ok": false, "code": "invalid_world_id", "path": "", "error": "archive filename escapes world directory"}
	return {"ok": true, "code": "", "path": full, "world_dir": wdir, "filename": fname, "error": ""}


func quicksave_slot_path(world_id: String) -> Dictionary:
	return _resolve_world_file(world_id, QUICK_FILENAME)


func manual_slot_path(world_id: String, manual_id: Variant) -> Dictionary:
	var fname := ""
	if manual_id is int and not (manual_id is bool):
		var mid := int(manual_id)
		if mid < 0:
			return {"ok": false, "code": "invalid_name", "path": "", "error": "manual_id must be non-negative"}
		fname = "manual.%d%s" % [mid, SaveGame.SAVE_EXT]
	elif manual_id is String or manual_id is StringName:
		var stem := String(manual_id).trim_suffix(SaveGame.SAVE_EXT)
		fname = stem + SaveGame.SAVE_EXT
	else:
		return {"ok": false, "code": "invalid_name", "path": "", "error": "manual_id must be non-negative int or valid string"}
	return _resolve_world_file(world_id, fname)


## Rotating autosave target (`autosave_0.rlmsav` .. `autosave_<N-1>.rlmsav`):
## replaces a missing slot first, then a damaged one, then the oldest serial (never overwrites newest good when N >= 2).
func pick_autosave_target(world_id: String, slots: int = -1) -> Dictionary:
	var wd := resolve_world_dir(world_id)
	if not bool(wd["ok"]):
		return wd
	var wdir := String(wd["path"])
	var ring_size := slots if slots > 0 else get_autosave_slots()
	var cands: Array[Dictionary] = []
	for i in ring_size:
		var p := wdir.path_join("%s%d%s" % [AUTOSAVE_PREFIX, i, SaveGame.SAVE_EXT])
		if not FileAccess.file_exists(p):
			return {"ok": true, "code": "", "path": p, "world_dir": wdir, "ring_index": i, "reason": "empty_slot", "error": ""}
		var r := SaveGame.check_file(p)
		cands.append({
			"ok_rank": 1 if bool(r["ok"]) else 0,
			"serial": int(r["serial"]),
			"idx": i,
			"path": p,
		})
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["ok_rank"]) != int(b["ok_rank"]):
			return int(a["ok_rank"]) < int(b["ok_rank"])
		if int(a["serial"]) != int(b["serial"]):
			return int(a["serial"]) < int(b["serial"])
		return int(a["idx"]) < int(b["idx"])
	)
	var chosen: Dictionary = cands[0]
	var why := "damaged_slot" if int(chosen["ok_rank"]) == 0 else "oldest_serial"
	return {
		"ok": true,
		"code": "",
		"path": String(chosen["path"]),
		"world_dir": wdir,
		"ring_index": int(chosen["idx"]),
		"reason": why,
		"error": "",
	}


# ---- Per-Slot Blocker Gate (STRICTLY per-slot, ZERO singletons) ----

func set_slot_blocked(slot: int, reason: String, active: bool) -> bool:
	if slot < 0 or slot >= SaveGame.SHARED_SECTION:
		return false
	var r := reason.strip_edges()
	if r == "":
		return false
	if active:
		if not _slot_blockers.has(slot):
			_slot_blockers[slot] = {}
		(_slot_blockers[slot] as Dictionary)[r] = true
	else:
		if _slot_blockers.has(slot):
			(_slot_blockers[slot] as Dictionary).erase(r)
			if (_slot_blockers[slot] as Dictionary).is_empty():
				_slot_blockers.erase(slot)
	return true


func clear_slot_blockers(slot: int) -> void:
	_slot_blockers.erase(slot)


func is_slot_blocked(slot: int) -> bool:
	return _slot_blockers.has(slot) and not (_slot_blockers[slot] as Dictionary).is_empty()


func is_any_slot_blocked() -> bool:
	for sl in _slot_blockers.keys():
		if not (_slot_blockers[sl] as Dictionary).is_empty():
			return true
	return false


func active_blockers() -> Dictionary:
	var out := {}
	var sls := _slot_blockers.keys()
	sls.sort()
	for sl in sls:
		var reasons: Array[String] = []
		for rk in (_slot_blockers[sl] as Dictionary).keys():
			reasons.append(String(rk))
		reasons.sort()
		if not reasons.is_empty():
			out[int(sl)] = reasons
	return out


# ---- Coalescing Trigger Gate, Deterministic Clock & Tick-Boundary Flush ----

func advance_clock(dt_s: float) -> float:
	if is_finite(dt_s) and dt_s > 0.0:
		_clock_s += dt_s
	return _clock_s


func get_clock_s() -> float:
	return _clock_s


func has_pending() -> bool:
	return not _pending.is_empty()


func pending_info() -> Dictionary:
	return _pending.duplicate(true)


func is_in_flight() -> bool:
	return _in_flight


func remaining_min_gap_s() -> float:
	if not _has_saved_once:
		return 0.0
	var rem := float(get_min_gap_s()) - (_clock_s - _last_save_s)
	return maxf(0.0, rem)


func can_trigger_now(trigger: String = "") -> bool:
	if _in_flight or not is_host:
		return false
	if trigger == TRIGGER_EXIT:
		return true
	if is_any_slot_blocked():
		return false
	return remaining_min_gap_s() <= 0.0


## Advances the real-time fallback autosave timer by `dt_s` seconds.
## Never writes mid-tick: requests a coalesced `"timer"` trigger for the next `flush_pending(session)`.
func tick_timer(dt_s: float, session: GameSession = null) -> Dictionary:
	if not is_finite(dt_s) or dt_s < 0.0:
		return {"ok": false, "triggered": false, "error": "dt_s must be finite and >= 0"}
	_clock_s += dt_s
	poll()
	if not is_host:
		return {"ok": true, "triggered": false, "reason": "not_host"}
	var interval_min := get_interval_min()
	if interval_min <= 0:
		return {"ok": true, "triggered": false, "reason": "timer_disabled"}
	var interval_s := float(interval_min) * 60.0
	var elapsed := (_clock_s - _last_save_s) if _has_saved_once else _clock_s
	if elapsed < interval_s:
		return {"ok": true, "triggered": false, "reason": "interval_not_reached", "remaining_s": interval_s - elapsed}
	if has_pending():
		return {"ok": true, "triggered": false, "reason": "already_pending", "pending_trigger": String(_pending["trigger"])}
	var req := request_autosave(TRIGGER_TIMER, {"session": session})
	req["triggered"] = bool(req.get("queued", false))
	return req


## Requests a coalesced save for `trigger` (`timer`, `travel`, `sleep`, `dungeon_entry`, `scene_change`,
## `quest_complete`, `deed_major`, `manual_quick`, `exit`). Never queues duplicate concurrent saves.
func request_autosave(trigger: String, opts: Dictionary = {}) -> Dictionary:
	if not (trigger in KNOWN_TRIGGERS):
		return {"ok": false, "code": "unknown_trigger", "queued": false, "error": "unknown trigger '%s'" % trigger}
	if not is_host:
		return {"ok": false, "code": "not_host", "queued": false, "error": "only the session host may autosave"}

	if opts.has("now_s"):
		var ns := float(opts["now_s"])
		if is_finite(ns) and ns >= _clock_s:
			_clock_s = ns

	var sess_v: Variant = opts.get("session", null)
	var sess: GameSession = sess_v if sess_v is GameSession else null
	var iron := bool(opts.get("ironman", false)) or is_ironman_session(sess)

	if iron and trigger == TRIGGER_MANUAL_QUICK:
		return {"ok": false, "code": "ironman", "queued": false, "error": "quicksave is disabled in ironman mode"}
	if not is_trigger_enabled(trigger, iron):
		return {"ok": true, "code": "", "queued": false, "ignored": true, "reason": "trigger_disabled", "trigger": trigger}

	var force_bypass := (trigger == TRIGGER_EXIT) or bool(opts.get("force", false))
	var label := String(opts.get("label", trigger))

	if _pending.is_empty():
		_pending = {
			"trigger": trigger,
			"triggers": [trigger],
			"requested_at_s": _clock_s,
			"label": label,
			"force_bypass_gap": force_bypass,
			"coalesced_count": 1,
		}
		if opts.has("wallclock_unix"):
			_pending["wallclock_unix"] = int(opts["wallclock_unix"])
		return {
			"ok": true,
			"code": "",
			"queued": true,
			"coalesced": false,
			"coalesced_count": 1,
			"trigger": trigger,
			"in_flight": _in_flight,
		}

	# Coalesce into the single pending slot (NEVER queue duplicates!)
	var cur_trig := String(_pending["trigger"])
	var cur_prio := int(TRIGGER_PRIORITY.get(cur_trig, 0))
	var new_prio := int(TRIGGER_PRIORITY.get(trigger, 0))
	var trig_list: Array = _pending["triggers"]
	if not (trigger in trig_list):
		trig_list.append(trigger)
	if new_prio >= cur_prio:
		_pending["trigger"] = trigger
		if opts.has("label") or new_prio > cur_prio:
			_pending["label"] = label
	if force_bypass:
		_pending["force_bypass_gap"] = true
	if opts.has("wallclock_unix"):
		_pending["wallclock_unix"] = int(opts["wallclock_unix"])
	_pending["coalesced_count"] = int(_pending["coalesced_count"]) + 1
	return {
		"ok": true,
		"code": "",
		"queued": true,
		"coalesced": true,
		"coalesced_count": int(_pending["coalesced_count"]),
		"trigger": String(_pending["trigger"]),
		"triggers": trig_list.duplicate(),
		"in_flight": _in_flight,
	}


func _allocate_serial(world_id: String, wdir: String) -> int:
	var disk_next := SaveGame.next_serial(wdir)
	var mem_next := int(_serial_by_world.get(world_id, 0)) + 1
	var serial := maxi(disk_next, mem_next)
	_serial_by_world[world_id] = serial
	return serial


static func _clean_stray_tmps(wdir: String) -> void:
	if not DirAccess.dir_exists_absolute(wdir):
		return
	SaveGame.heal(wdir)
	for fn: String in DirAccess.get_files_at(wdir):
		if fn.ends_with(SaveGame.TMP_SUFFIX):
			DirAccess.remove_absolute(wdir.path_join(fn))


## Tick-boundary flush: writes at most ONE coalesced save when `min_gap_s` and per-slot blockers allow.
func flush_pending(session: GameSession, opts: Dictionary = {}) -> Dictionary:
	if session == null:
		return {"ok": false, "code": "no_session", "saved": false, "error": "session is null"}
	if not is_host:
		return {"ok": false, "code": "not_host", "saved": false, "error": "only the session host may write saves"}
	if not bool(opts.get("background", false)):
		settle_all()
	if _in_flight:
		return {"ok": true, "code": "", "saved": false, "deferred": true, "reason": "in_flight"}
	if _pending.is_empty():
		return {"ok": true, "code": "", "saved": false, "deferred": false, "reason": "nothing_pending"}

	if opts.has("now_s"):
		var ns := float(opts["now_s"])
		if is_finite(ns) and ns >= _clock_s:
			_clock_s = ns

	var wid := session.world_id
	var wd := resolve_world_dir(wid)
	if not bool(wd["ok"]):
		var werr := String(wd["error"])
		autosave_failed.emit(String(_pending.get("trigger", "")), werr)
		return {"ok": false, "code": String(wd["code"]), "saved": false, "error": werr}
	var wdir := String(wd["path"])

	var iron := is_ironman_session(session)
	if iron and not session.ironman:
		session.ironman = true
	if iron and is_ironman_closed(wid):
		_pending.clear()
		return {"ok": false, "code": "ironman_closed", "saved": false, "error": "ironman world '%s' is closed out after permadeath" % wid}

	var trigger := String(_pending["trigger"])
	if iron and trigger == TRIGGER_MANUAL_QUICK:
		_pending.clear()
		return {"ok": false, "code": "ironman", "saved": false, "error": "quicksave is disabled in ironman mode"}

	var force := bool(_pending.get("force_bypass_gap", false)) or bool(opts.get("force", false))
	if not force:
		var rem_s := remaining_min_gap_s()
		if rem_s > 0.0:
			autosave_deferred.emit(trigger, "min_gap")
			return {
				"ok": true,
				"code": "",
				"saved": false,
				"deferred": true,
				"reason": "min_gap",
				"remaining_s": rem_s,
				"trigger": trigger,
			}
		if is_any_slot_blocked():
			autosave_deferred.emit(trigger, "slot_blocked")
			return {
				"ok": true,
				"code": "",
				"saved": false,
				"deferred": true,
				"reason": "slot_blocked",
				"blockers": active_blockers(),
				"trigger": trigger,
			}

	# Commit pending snapshot and enter single-writer critical section
	var req := _pending.duplicate(true)
	_pending.clear()
	_in_flight = true

	var job := {"trigger": trigger, "iron": iron, "wid": wid, "wdir": wdir, "req": req, "ring_index": -1}  # theme-lint: ok (Ironman mode flag, not a metal)
	var save_kind := SaveGame.SAVE_KIND_AUTO
	var fixed: Dictionary = {}
	if iron:
		fixed = ironman_slot_path(wid)
		save_kind = SaveGame.SAVE_KIND_IRONMAN
	elif trigger == TRIGGER_MANUAL_QUICK:
		fixed = quicksave_slot_path(wid)
		save_kind = SaveGame.SAVE_KIND_QUICK
	elif trigger == TRIGGER_EXIT:
		save_kind = SaveGame.SAVE_KIND_EXIT
	if not fixed.is_empty():
		if not bool(fixed["ok"]):
			_in_flight = false
			autosave_failed.emit(trigger, String(fixed["error"]))
			return {"ok": false, "code": String(fixed["code"]), "saved": false, "error": String(fixed["error"])}
		job["path"] = String(fixed["path"])
	job["save_kind"] = save_kind
	var save_opts := {
		"format": SaveGame.FORMAT_VERSION,
		"save_kind": save_kind,
		"label": String(opts.get("label", req.get("label", trigger))),
		"keep_backup": true,
	}
	if opts.has("wallclock_unix"):
		save_opts["wallclock_unix"] = int(opts["wallclock_unix"])
	elif req.has("wallclock_unix"):
		save_opts["wallclock_unix"] = int(req["wallclock_unix"])
	job["opts"] = save_opts
	var background := bool(opts.get("background", false))
	job["taken"] = session.take_for_save(wdir.path_join("behind.chron" + SaveGame.TMP_SUFFIX), save_opts, background)
	if background:
		# P1 perf: checking the ring, the JSON, the checksums and the file are 2 to 4 s of work: on a worker, behind play.
		SaveGame.spec_of("PLYR")                # the tables are made here, not by two threads at once
		_job = job
		_at_work.append(self)
		_task = WorkerThreadPool.add_task(_write_job.bind(job, get_autosave_slots()), false, "autosave")
		return {"ok": true, "code": "", "saved": false, "deferred": false, "started": true, "trigger": trigger, "error": ""}
	_write_job(job, get_autosave_slots())
	return _finish_job(job)


# P1 perf: a save written behind play (flush_pending with `background`). One at a time in the whole program: anything
# else that saves or loads lets it finish first (settle_all).
var _job: Dictionary = {}
var _task := -1
static var _at_work: Array[AutosaveManager] = []
var _waiting: Array[Dictionary] = []           # quick saves read off while another save is written: after it, in their order


## A quick save behind play: `session` is read off now, whole, and written to `path` on a worker, after the save at work if there is one.
## `after` (static: the worker calls it) has the last word on the written file; `done` is told the result, on the main thread and once
## the file is on the disk. Asked again while an earlier one still waits, the later moment takes its place and both are told of it.
func save_behind(session: GameSession, path: String, opts: Dictionary, chron_tmp: String, after: Callable, done: Callable) -> Dictionary:
	var taken := session.take_for_save(chron_tmp, opts, true)
	if not bool(taken.get("ok", false)):
		return taken
	SaveGame.spec_of("PLYR")                    # the tables are made here, not by two threads at once
	var told: Array[Callable] = [done]
	for older: Dictionary in _waiting:
		told = (older["told"] as Array[Callable]) + told
		_drop_taken(older)
	_waiting.clear()
	_waiting.append({"quick": true, "path": path, "opts": opts, "taken": taken, "after": after, "told": told})
	if _task < 0:
		_next_waiting()
	return {"ok": true, "code": "", "started": true, "error": ""}


## Whether a quick save is being written or waits to be.
func is_saving_quick() -> bool:
	return not _waiting.is_empty() or (_task >= 0 and _job.has("quick"))


func _next_waiting() -> void:
	if _waiting.is_empty():
		return
	_job = _waiting.pop_front()
	_in_flight = true
	if not _at_work.has(self):
		_at_work.append(self)
	_task = WorkerThreadPool.add_task(_write_quick.bind(_job), true, "quick save")      # before the scenery: F9 and quitting wait for it


func _write_quick(job: Dictionary) -> void:
	var taken: Dictionary = job["taken"]
	job.erase("taken")                         # the copy of the whole session goes as soon as it is in the file's words
	var r := GameSession.write_taken(String(job["path"]), taken, job["opts"])
	var after: Callable = job["after"]
	job["result"] = after.call(r) if bool(r.get("ok", false)) and after.is_valid() else r


static func _drop_taken(job: Dictionary) -> void:
	var left: Dictionary = job.get("taken", {})
	if left.has("chronicle_file"):
		DirAccess.remove_absolute(String(left["chronicle_file"]))


## True when no save is being written behind play. Finishes one that is done (the signals, the history): once a tick.
func poll() -> bool:
	if _task < 0:
		return true
	if not WorkerThreadPool.is_task_completed(_task):
		return false
	settle()
	return _task < 0


## Waits for the save being written behind play, if there is one.
func settle() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_at_work.erase(self)
	var job := _job
	_job = {}
	if job.has("quick"):
		_in_flight = false
		for told: Callable in job["told"]:
			if told.is_valid():
				told.call(job["result"])
	else:
		_finish_job(job)
	_next_waiting()


static func settle_all() -> void:
	while not _at_work.is_empty():
		_at_work[0].settle()


## Which file, its number, and the file itself. On a worker when the save is written behind play.
func _write_job(job: Dictionary, ring_size: int) -> void:
	var wid := String(job["wid"])
	if not job.has("path"):
		var tgt := pick_autosave_target(wid, ring_size)
		if not bool(tgt["ok"]):
			var left: Dictionary = job["taken"]
			if left.has("chronicle_file"):
				DirAccess.remove_absolute(String(left["chronicle_file"]))
			job["result"] = {"ok": false, "code": String(tgt["code"]), "error": String(tgt["error"])}
			return
		job["path"] = String(tgt["path"])
		job["ring_index"] = int(tgt["ring_index"])
	job["serial"] = _allocate_serial(wid, String(job["wdir"]))
	var save_opts: Dictionary = (job["opts"] as Dictionary).duplicate()
	save_opts["save_serial"] = int(job["serial"])
	var taken: Dictionary = job["taken"]
	job.erase("taken")                         # the copy of the whole session goes as soon as it is in the file's words
	job["result"] = GameSession.write_taken(String(job["path"]), taken, save_opts)


func _finish_job(job: Dictionary) -> Dictionary:
	_in_flight = false
	var trigger := String(job["trigger"])
	var req: Dictionary = job["req"]
	var wr: Dictionary = job["result"]
	var target_path := String(job.get("path", ""))
	if not bool(wr.get("ok", false)):
		var err := String(wr.get("error", "save failed"))
		autosave_failed.emit(trigger, err)
		return {
			"ok": false,
			"code": String(wr.get("code", "io")),
			"saved": false,
			"error": err,
			"path": target_path,
			"trigger": trigger,
		}

	if _waiting.is_empty():                     # (a quick save that waits has its Chronicle beside it as such a file)
		_clean_stray_tmps(String(job["wdir"]))
	_last_save_s = _clock_s
	_has_saved_once = true

	var out := {
		"ok": true,
		"code": "",
		"saved": true,
		"deferred": false,
		"error": "",
		"world_id": String(job["wid"]),
		"path": String(wr.get("path", target_path)),
		"backup_path": String(wr.get("path", target_path)) + SaveGame.BAK_SUFFIX,
		"serial": int(job["serial"]),
		"ring_index": int(job["ring_index"]),
		"save_kind": int(job["save_kind"]),
		"ironman": bool(job["iron"]),  # theme-lint: ok (Ironman mode flag, not a metal)
		"trigger": trigger,
		"triggers": req.get("triggers", [trigger]),
		"coalesced_count": int(req.get("coalesced_count", 1)),
		"clock_s": _clock_s,
		"envelope": wr.get("envelope", {}),
	}
	_history.append({
		"serial": out["serial"],
		"path": out["path"],
		"trigger": trigger,
		"save_kind": out["save_kind"],
		"ironman": out["ironman"],
		"coalesced_count": out["coalesced_count"],
	})
	autosave_completed.emit(out)
	return out

# ---- Explicit Manual, Quicksave & Exit Save Entry Points ----

func save_manual(session: GameSession, manual_id: Variant, label: String = "", opts: Dictionary = {}) -> Dictionary:
	if session == null:
		return {"ok": false, "code": "no_session", "saved": false, "error": "session is null"}
	if not is_host:
		return {"ok": false, "code": "not_host", "saved": false, "error": "only the session host may write manual saves"}
	settle_all()
	if _in_flight:
		return {"ok": false, "code": "in_flight", "saved": false, "error": "another save is already in flight"}
	if is_ironman_session(session):
		return {"ok": false, "code": "ironman", "saved": false, "error": "manual saves are disabled in ironman mode"}

	var wid := session.world_id
	var mp := manual_slot_path(wid, manual_id)
	if not bool(mp["ok"]):
		return {"ok": false, "code": String(mp["code"]), "saved": false, "error": String(mp["error"])}
	var wdir := String(mp["world_dir"])
	var target_path := String(mp["path"])

	_in_flight = true
	var serial := _allocate_serial(wid, wdir)
	var save_opts := {
		"format": SaveGame.FORMAT_VERSION,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"save_serial": serial,
		"label": label if label != "" else String(mp["filename"]).trim_suffix(SaveGame.SAVE_EXT),
		"keep_backup": true,
	}
	if opts.has("wallclock_unix"):
		save_opts["wallclock_unix"] = int(opts["wallclock_unix"])
	var wr := session.save_to_file(target_path, save_opts)
	_in_flight = false

	if not bool(wr.get("ok", false)):
		return {"ok": false, "code": String(wr.get("code", "io")), "saved": false, "error": String(wr.get("error", "manual save failed"))}
	_clean_stray_tmps(wdir)
	var out := {
		"ok": true,
		"code": "",
		"saved": true,
		"error": "",
		"world_id": wid,
		"path": String(wr.get("path", target_path)),
		"backup_path": String(wr.get("path", target_path)) + SaveGame.BAK_SUFFIX,
		"serial": serial,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"ironman": false,
		"envelope": wr.get("envelope", {}),
	}
	_history.append({"serial": serial, "path": out["path"], "trigger": "manual", "save_kind": SaveGame.SAVE_KIND_MANUAL, "ironman": false, "coalesced_count": 1})
	return out


func save_quicksave(session: GameSession, label: String = "quicksave", opts: Dictionary = {}) -> Dictionary:
	if session == null:
		return {"ok": false, "code": "no_session", "saved": false, "error": "session is null"}
	var req_opts := opts.duplicate()
	req_opts["session"] = session
	req_opts["label"] = label
	var rq := request_autosave(TRIGGER_MANUAL_QUICK, req_opts)
	if not bool(rq.get("ok", false)):
		return rq
	return flush_pending(session, opts)


func save_on_exit(session: GameSession, label: String = "exit", opts: Dictionary = {}) -> Dictionary:
	if session == null:
		return {"ok": false, "code": "no_session", "saved": false, "error": "session is null"}
	var req_opts := opts.duplicate()
	req_opts["session"] = session
	req_opts["label"] = label
	req_opts["force"] = true
	var rq := request_autosave(TRIGGER_EXIT, req_opts)
	if not bool(rq.get("ok", false)):
		return rq
	var fl_opts := opts.duplicate()
	fl_opts["force"] = true
	return flush_pending(session, fl_opts)


# ---- Load, Keep-Last-Good Recovery & Ironman Permadeath Close-Out ----

func is_ironman_closed(world_id: String) -> bool:
	var im := ironman_slot_path(world_id)
	var ar := ironman_archive_path(world_id)
	if not bool(im["ok"]) or not bool(ar["ok"]):
		return false
	return FileAccess.file_exists(String(ar["path"])) and not FileAccess.file_exists(String(im["path"]))


func list_world_saves(world_id: String) -> Array[Dictionary]:
	settle_all()
	var out: Array[Dictionary] = []
	var wd := resolve_world_dir(world_id)
	if not bool(wd["ok"]):
		return out
	var wdir := String(wd["path"])
	for p: String in SaveGame.list_saves(wdir, false):
		var vr := SaveGame.check_file(p)
		var hdr: Dictionary = (vr.get("envelope", {}) as Dictionary).get("header", {})
		out.append({
			"path": p,
			"filename": p.get_file(),
			"ok": bool(vr["ok"]),
			"code": String(vr["code"]),
			"error": String(vr["error"]),
			"serial": int(vr["serial"]),
			"save_kind": int(hdr.get("save_kind", -1)),
			"ironman": int(hdr.get("ironman", 0)) != 0,
			"tick": int(hdr.get("tick", 0)),
			"label": String(hdr.get("label", "")),
			"has_backup": FileAccess.file_exists(p + SaveGame.BAK_SUFFIX),
		})
	return out


func load_save_file(session: GameSession, path: String, opts: Dictionary = {}) -> Dictionary:
	if session == null:
		return {"ok": false, "code": "no_session", "error": "session is null"}
	return session.load_from_file(path, opts)


func load_latest_good(session: GameSession, world_id: String, opts: Dictionary = {}) -> Dictionary:
	settle_all()
	if session == null:
		return {"ok": false, "code": "no_session", "error": "session is null"}
	var wd := resolve_world_dir(world_id)
	if not bool(wd["ok"]):
		return wd
	var wdir := String(wd["path"])
	if is_ironman_closed(world_id):
		var ar := ironman_archive_path(world_id)
		return {
			"ok": false,
			"code": "ironman_closed",
			"archived": true,
			"archive_path": String(ar.get("path", "")),
			"error": "ironman world '%s' is closed out after permadeath" % world_id,
		}

	# Authoritative ironman file (with automatic .bak recovery)
	var im := ironman_slot_path(world_id)
	var im_path := String(im["path"])
	if FileAccess.file_exists(im_path) or FileAccess.file_exists(im_path + SaveGame.BAK_SUFFIX):
		return session.load_from_file(im_path, opts)

	# Normal world: keep-last-good primary selection
	var pick := SaveGame.pick_last_good(wdir)
	if bool(pick["ok"]):
		var chosen_path := String(pick["path"])
		var lres := session.load_from_file(chosen_path, opts)
		lres["newer_rejected"] = pick.get("newer_rejected", [])
		return lres

	# Fallback when ALL primary .rlmsav files are damaged: recover from newest valid .bak!
	var bak_cands: Array[Dictionary] = []
	for p: String in SaveGame.list_saves(wdir, false):
		var bp := p + SaveGame.BAK_SUFFIX
		if FileAccess.file_exists(bp):
			var br := SaveGame.validate_file(bp)
			if bool(br["ok"]):
				bak_cands.append({"serial": int(br["serial"]), "mtime": int(br["mtime"]), "primary": p, "backup": bp})
	if not bak_cands.is_empty():
		bak_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["serial"]) != int(b["serial"]):
				return int(a["serial"]) > int(b["serial"])
			if int(a["mtime"]) != int(b["mtime"]):
				return int(a["mtime"]) > int(b["mtime"])
			return String(a["primary"]) > String(b["primary"])
		)
		var lres := session.load_from_file(String(bak_cands[0]["primary"]), opts)
		lres["newer_rejected"] = pick.get("rejected", [])
		return lres

	return {
		"ok": false,
		"code": "no_good_save",
		"error": "no valid save or backup found in %s" % wdir,
		"rejected": pick.get("rejected", []),
	}


func load_quicksave(session: GameSession, world_id: String, opts: Dictionary = {}) -> Dictionary:
	settle_all()
	if session == null:
		return {"ok": false, "code": "no_session", "error": "session is null"}
	if is_ironman_session(session) or is_ironman_closed(world_id):
		return {"ok": false, "code": "ironman", "error": "quickload is disabled in ironman mode"}
	var im := ironman_slot_path(world_id)
	if not bool(im["ok"]):
		return im
	if FileAccess.file_exists(String(im["path"])):
		return {"ok": false, "code": "ironman", "error": "quickload is disabled for ironman worlds"}

	var qm := quicksave_slot_path(world_id)
	if not bool(qm["ok"]):
		return qm
	var qres := session.load_from_file(String(qm["path"]), opts)
	if bool(qres.get("ok", false)):
		qres["fallback_from_quick"] = false
		return qres
	# Per docs/SAVES.md §3: if quick.rlmsav fails validation, keep-last-good picks the newest good save.
	var fb := load_latest_good(session, world_id, opts)
	if bool(fb.get("ok", false)):
		fb["fallback_from_quick"] = true
		fb["quick_error"] = String(qres.get("error", ""))
	return fb


## Executes fatal permadeath close-out for an ironman world:
##   - Cancels any pending deferred saves so the fallen run cannot be re-saved.
##   - Optionally archives the final validated ironman envelope to `ironman_<world_id>.closed.rlmarch`
##     (read-only chronicle archive, non-`.rlmsav` so it cannot be loaded to resume play).
##   - Purges `ironman_<world_id>.rlmsav`, its `.bak`, any `.tmp`, and any stray playable `*.rlmsav` files.
func on_player_death_ironman(
	world_id: String,
	archive_chronicle: bool = true,
	cause: String = "permadeath"
) -> Dictionary:
	settle_all()                  # a save under way is the fallen run's last: whole first, then archived with it
	var wd := resolve_world_dir(world_id)
	if not bool(wd["ok"]):
		return wd
	var wdir := String(wd["path"])
	var im := ironman_slot_path(world_id)
	var ar := ironman_archive_path(world_id)
	var im_path := String(im["path"])
	var im_bak := im_path + SaveGame.BAK_SUFFIX
	var ar_path := String(ar["path"])

	# Clear any pending save so a deferred trigger cannot revive the dead run
	_pending.clear()
	_serial_by_world.erase(world_id)

	var archived := false
	var deleted_files: Array[String] = []
	if DirAccess.dir_exists_absolute(wdir):
		for ft: String in DirAccess.get_files_at(wdir):      # first: a leftover may not take the run's name once that is gone
			if ft.ends_with(SaveGame.TMP_SUFFIX) and DirAccess.remove_absolute(wdir.path_join(ft)) == OK:
				deleted_files.append(ft)
		if archive_chronicle:
			var src_for_archive := ""
			if FileAccess.file_exists(im_path) and bool(SaveGame.validate_file(im_path)["ok"]):
				src_for_archive = im_path
			elif FileAccess.file_exists(im_bak) and bool(SaveGame.validate_file(im_bak)["ok"]):
				src_for_archive = im_bak
			if src_for_archive != "":
				if FileAccess.file_exists(ar_path):
					DirAccess.remove_absolute(ar_path)
				if DirAccess.rename_absolute(src_for_archive, ar_path) == OK:
					archived = true

		# Purge all remaining playable saves, backups, and temp files in this ironman world directory
		var fnames := DirAccess.get_files_at(wdir)
		var sorted_fnames: Array[String] = []
		for fn: String in fnames:
			sorted_fnames.append(fn)
		sorted_fnames.sort()
		for fn: String in sorted_fnames:
			if fn.ends_with(IRONMAN_ARCHIVE_EXT):
				continue
			if fn.ends_with(SaveGame.SAVE_EXT) or fn.ends_with(SaveGame.BAK_SUFFIX) or fn.ends_with(SaveGame.TMP_SUFFIX) or fn.ends_with(SaveGame.SAVE_EXT + ".jpg"):      # (its picture, save_picture.gd)
				var full := wdir.path_join(fn)
				if DirAccess.remove_absolute(full) == OK:
					deleted_files.append(fn)

	var remaining_playable := SaveGame.list_saves(wdir, true)
	var res := {
		"ok": remaining_playable.is_empty(),
		"code": "" if remaining_playable.is_empty() else "purge_incomplete",
		"error": "" if remaining_playable.is_empty() else "playable saves remain after ironman permadeath",
		"world_id": world_id,
		"archived": archived,
		"archive_path": ar_path if archived else "",
		"deleted_files": deleted_files,
		"cause": cause,
	}
	ironman_closed.emit(world_id, res)
	return res


func get_history() -> Array[Dictionary]:
	return _history.duplicate(true)
