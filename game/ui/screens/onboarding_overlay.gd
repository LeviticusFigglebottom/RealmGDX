class_name OnboardingOverlay
extends Control
## G-32 First-Arrival Literary Onboarding Overlay (docs/OPENING.md §3, docs/GAPS.md G-32, docs/UI_STYLE.md §2–§4).
##
## Non-intrusive, literary, dismissible per-slot arrival guidance built around the real pre-ripened
## first-10-minutes arc (no tutorial level, never blocks movement, never steals keyboard focus):
##   Beat 0 — arrival_hearth    : Dusk at the threshold & loud notables in the common room
##   Beat 1 — personal_tie      : The person who already knows your face (uses real Opening.apply hook!)
##   Beat 2 — boiling_situation : Trouble turning on a clock; Journal & Satchel
##   Beat 3 — dark_poi_world    : Cold iron on the hill, MatterSim toys, Map & Chronicle
##   Beat 4 — first_deed        : One deed the town will talk about tomorrow
## Plus one-shot G-32 contextual hints (`first_fire`, `first_theft`, `first_locked_door`, `first_craft`,
## `first_dark_place`), each shown at most once per slot and individually or globally dismissible.
##
## Strictly MULTIPLAYER_READY:
##   - Every slot's step index, completed actions, dismissal flag, custom hook, and shown hints are
##     stored strictly per `slot: int` (ZERO player singletons).
##   - Respects ClientPrefsStore (`accessibility.text_size`, `motion_reduction`, `colour_blind_cues`)
##     and optional InputBinder for live per-slot keybind labels.
##   - Auto-hides cleanly whenever dialogue, pause, or modal screens are open.
##   - Root uses MOUSE_FILTER_IGNORE & FOCUS_NONE (zero children accept keyboard focus).

signal step_changed(slot: int, step_index: int, beat_id: String)
signal action_recorded(slot: int, action_id: String, advanced: bool)
signal onboarding_completed(slot: int)
signal onboarding_dismissed(slot: int)
signal contextual_hint_shown(slot: int, hint_id: String)
## The card's buttons while it shows a questline step (`set_quest_beat`): the beat's `next_action` / `dismiss_action`.
signal quest_beat_action(slot: int, action_id: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const Layout := preload("res://ui/kit/hud_layout.gd")
const KeyCap := preload("res://ui/kit/ui_keycap.gd")
## The card lives in the HUD layout's `onboarding` region (left column, above the vitals; HudLayout): it never
## grows past the region and is anchored to its bottom edge.
const CARD_MAX_H := 332.0
## The card stays under 220 du at the usual text size: its body, checklist and hint take this many lines together, and a
## body that is longer gives up whole sentences from its end (a quest's full words are in the journal).
const TEXT_LINES := 4

const SCHEMA_VERSION := 1
const MAX_SLOT := 254

## Five literary first-arrival beats aligned directly with docs/OPENING.md §3.
const ARRIVAL_BEATS: Array[Dictionary] = [
	{
		"id": "arrival_hearth",
		"eyebrow": "onboarding.beat_arrival_eyebrow",
		"title": "onboarding.beat_arrival_title",
		"body": "onboarding.dusk_settles_over_the_yard_and",
		"hint_template": "onboarding.beat_arrival_hint",
		"actions": ["move", "look_around", "enter_inn", "hear_bark", "arrival_hearth"],
	},
	{
		"id": "personal_tie",
		"eyebrow": "onboarding.first_evening_personal_tie",
		"title": "onboarding.beat_tie_title",
		"body": "onboarding.one_soul_in_this_hall_already",
		"hint_template": "onboarding.beat_tie_hint",
		"actions": ["talk", "interact", "dialogue_open", "meet_tie", "personal_tie"],
	},
	{
		"id": "boiling_situation",
		"eyebrow": "onboarding.beat_situation_eyebrow",
		"title": "onboarding.beat_situation_title",
		"body": "onboarding.drink_runs_dear_because_the",
		"hint_template": "◆ Check your Journal ({open_journal}) or Satchel ({open_inventory}).",
		"actions": ["open_journal", "open_inventory", "accept_quest", "hear_rumour", "boiling_situation"],
	},
	{
		"id": "dark_poi_world",
		"eyebrow": "onboarding.beat_world_eyebrow",
		"title": "onboarding.beat_world_title",
		"body": "onboarding.beyond_the_warm_thatch_the",
		"hint_template": "◆ Inspect the Map ({open_map}) or Chronicle ({open_chronicle}).",
		"actions": ["open_map", "open_chronicle", "inspect_dark_poi", "poke_matter", "dark_poi_world"],
	},
	{
		"id": "first_deed",
		"eyebrow": "onboarding.beat_deed_eyebrow",
		"title": "onboarding.beat_deed_title",
		"body": "onboarding.forge_a_blade_strike_a_wager",
		"hint_template": "◆ Do one deed ({craft}: forge), then rest ({rest_wait}).",
		"actions": ["submit_deed", "first_deed", "craft", "craft_item", "complete_quest", "steal", "rest_wait"],
	},
]

## One-shot G-32 contextual hints shown once per slot when triggered by world events.
const CONTEXTUAL_HINTS: Dictionary = {
	"first_fire": {
		"id": "first_fire",
		"eyebrow": "onboarding.matter_and_hearth_note",
		"title": "onboarding.hint_fire_title",
		"body": "onboarding.dry_thatch_oil_and_timber_catch",
		"hint": "onboarding.douse_it_with_water_or_step",
	},
	"first_theft": {
		"id": "first_theft",
		"eyebrow": "onboarding.witness_and_law_note",
		"title": "onboarding.hint_theft_title",
		"body": "onboarding.owned_purses_and_strongboxes",
		"hint": "onboarding.crouch_out_of_sight_honest",
	},
	"first_locked_door": {
		"id": "first_locked_door",
		"eyebrow": "onboarding.locks_and_keys_note",
		"title": "onboarding.hint_lock_title",
		"body": "onboarding.every_locked_chest_or_door",
		"hint": "onboarding.find_the_key_pick_the_lock_or",
	},
	"first_craft": {
		"id": "first_craft",
		"eyebrow": "onboarding.bench_and_anvil_note",
		"title": "onboarding.hint_craft_title",
		"body": "onboarding.material_purity_forge_heat",
		"hint": "onboarding.each_piece_carries_its_history",
	},
	"first_dark_place": {
		"id": "first_dark_place",
		"eyebrow": "onboarding.cold_light_note",
		"title": "onboarding.hint_dark_title",
		"body": "onboarding.crypts_gallows_and_blighted",
		"hint": "onboarding.dark_places_override_local",
	},
}

var player_slot: int = 0
var text_scale: float = 1.0
var motion_reduced: bool = false
var colour_blind_mode: String = "off"
var dark_override: bool = false
var use_rot_ground: bool = false
var viewport_h_override: int = 0
var embed_mode: bool = false
var storage_dir: String = "user://"

var active_skin_id: String = "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}

var _prefs_store: ClientPrefsStore = null
var _input_binder: InputBinder = null
var _connected_host: Control = null

# Strictly per-slot state: slot (int) -> Dictionary
var _slots: Dictionary = {}
# Suppression reasons active on this overlay instance: reason (StringName) -> true
var _suppressions: Dictionary = {}
# prod-quest: a questline that owns the card for a slot (slot -> beat Dictionary; {} = owned, nothing to show). While
# a slot has an entry the five arrival beats stay off the card; contextual hints still show.
var _quest_beats: Dictionary = {}

var _ui_built: bool = false
var _snapping_card: bool = false
## First-look round nine: a quest step shows in full for its reading time, then shrinks to a one-line tracker (title
## and step); a new quest or step brings it back in full. Time under suppression (talk, pause, a screen) is not counted.
const READ_WPS := 3.8
const READ_MIN_S := 6.0
const READ_MAX_S := 30.0
var compact_quest := false
var _in_fight := false                   # in a fight the step is its one line (`set_in_fight`)
var _unread := false                     # a step that began in the fight: it has its reading time after it
var _quest_sig: Dictionary = {}          # slot -> quest id and step of the beat last shown in full
var _full_left_s := 0.0
var _foot_row: HBoxContainer
var _anchor_box: Control
var _card: PanelContainer
var _column_vb: VBoxContainer
var _eyebrow_lbl: Label
var _progress_lbl: Label
var _title_lbl: Label
var _body_lbl: Label
var _hint_lbl: Label
var _choices_row: HBoxContainer
var _keys_row: HBoxContainer
var _next_btn: Button
var _dismiss_btn: Button


func _ready() -> void:
	name = "OnboardingOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0
	_ensure_ui()
	_ensure_slot(player_slot)
	_sync_from_prefs(player_slot)
	_refresh_theme()
	_layout()
	_render_slot()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _ui_built:
		_layout()


static func is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot <= MAX_SLOT


static func beat_count() -> int:
	return ARRIVAL_BEATS.size()


## Binds this overlay to display `slot` with optional ClientPrefsStore, InputBinder, and Opening hook.
func bind_slot(
	slot: int,
	prefs_store: ClientPrefsStore = null,
	input_binder: InputBinder = null,
	opening_hook: String = "",
	custom_storage_dir: String = ""
) -> void:
	if not is_valid_slot(slot):
		return
	player_slot = slot
	if prefs_store != null:
		_prefs_store = prefs_store
	if input_binder != null:
		_input_binder = input_binder
	if custom_storage_dir != "":
		storage_dir = custom_storage_dir
	var st := _ensure_slot(slot)
	if opening_hook.strip_edges() != "":
		st["opening_hook"] = opening_hook.strip_edges()
	_ensure_ui()
	_sync_from_prefs(slot)
	_refresh_theme()
	_layout()
	_render_slot()


func set_display_slot(slot: int) -> void:
	if not is_valid_slot(slot):
		return
	player_slot = slot
	_ensure_slot(slot)
	_sync_from_prefs(slot)
	_refresh_theme()
	_render_slot()


func set_opening_hook(slot: int, hook_sentence: String) -> void:
	if not is_valid_slot(slot):
		return
	var st := _ensure_slot(slot)
	st["opening_hook"] = hook_sentence.strip_edges()
	if slot == player_slot:
		_render_slot()


func set_dark_override(dark_on: bool, rot_on: bool = false) -> void:
	dark_override = dark_on
	use_rot_ground = rot_on and dark_on
	_refresh_theme()
	_render_slot()


## Connects automatically to a PlayerScreensHost so opening ANY modal screen hides onboarding cleanly.
func connect_screens_host(host: Control) -> void:
	if _connected_host == host or host == null:
		return
	_connected_host = host
	if host.has_signal(&"screen_opened"):
		host.connect(&"screen_opened", func(sl: int, _sid: StringName) -> void:
			if sl == player_slot:
				set_modal_open(true)
		)
	if host.has_signal(&"screen_closed"):
		host.connect(&"screen_closed", func(sl: int, _prev: StringName) -> void:
			if sl == player_slot:
				set_modal_open(false)
		)
	if host.has_method(&"is_open"):
		set_modal_open(bool(host.call(&"is_open")))


# ------------------------------------------------------------------------------
# Auto-hide suppression controls (dialogue / pause / modal)
# ------------------------------------------------------------------------------

func set_suppressed_reason(reason: StringName, active: bool) -> void:
	if active:
		_suppressions[reason] = true
	else:
		_suppressions.erase(reason)
	_sync_visibility()


func set_dialogue_open(open_now: bool) -> void:
	set_suppressed_reason(&"dialogue", open_now)


func set_pause_open(open_now: bool) -> void:
	set_suppressed_reason(&"pause", open_now)


func set_modal_open(open_now: bool) -> void:
	set_suppressed_reason(&"modal", open_now)


func is_suppressed() -> bool:
	return not _suppressions.is_empty()


func is_effectively_visible(slot: int = -1) -> bool:
	var sl := player_slot if slot < 0 else slot
	if not is_valid_slot(sl):
		return false
	if is_suppressed():
		return false
	var st := _ensure_slot(sl)
	if bool(st["dismissed"]):
		return false
	if String(st["active_contextual_hint"]) != "":
		return true
	if _quest_beats.has(sl):
		return not (_quest_beats[sl] as Dictionary).is_empty()
	return not bool(st["completed"])


## prod-quest: the questline's current step on the card for `slot` (eyebrow, title, body, checklist, hint_resolved,
## step_index, step_count, next_label/next_action, dismiss_label/dismiss_action). {} keeps the card for the line
## with nothing on it (the player hid it, or the line has ended). The arrival beats stay off while a line owns it.
func set_quest_beat(slot: int, beat: Dictionary) -> void:
	if not is_valid_slot(slot):
		return
	_quest_beats[slot] = beat.duplicate(true)
	var sig := "%s|%s|%s|%s" % [String(beat.get("quest_line", beat.get("quest_id", ""))), String(beat.get("step_id", "")),
		String(beat.get("title", "")), String(beat.get("lesson", ""))]          # a new lesson in the yard is new words to read
	if not beat.is_empty() and String(_quest_sig.get(slot, "")) != sig:
		_quest_sig[slot] = sig
		if slot == player_slot:
			_full_left_s = reading_seconds(String(beat.get("title", "")) + " " + String(beat.get("card", beat.get("body", ""))) + " "
				+ String(beat.get("checklist", "")) + " " + String(beat.get("hint_resolved", "")))
			_unread = _in_fight
			compact_quest = _in_fight
			set_process(not _in_fight)
	if slot == player_slot:
		_render_slot()


## A played world (the valley, the Flagon, a settlement, a dungeon) shows none of the old arrival beats: people, the aim and the
## journal tell him what he is doing.
func put_away(slot: int) -> void:
	set_quest_beat(slot, {})


func clear_quest_beat(slot: int) -> void:
	_quest_beats.erase(slot)
	if slot == player_slot:
		_render_slot()


## A fight begins: the step folds to its one line, out of the way of who stands before him, and stays folded after it (the
## journal has it in full). Only a step that began in the fight is shown in full once the fight is over.
func set_in_fight(on: bool) -> void:
	if on == _in_fight:
		return
	_in_fight = on
	if not has_quest_beat(player_slot) or String((_quest_beats[player_slot] as Dictionary).get("next_action", "")) == "begin":
		return
	if on:
		compact_quest = true
	elif _unread:
		compact_quest = false
		_unread = false
	set_process(not compact_quest)
	_render_slot()


## A player's reading time for `text`: about 230 words a minute, never under 6 s nor over 30 s.
static func reading_seconds(text: String) -> float:
	return clampf(float(text.split(" ", false).size()) / READ_WPS, READ_MIN_S, READ_MAX_S)


func _process(delta: float) -> void:
	if compact_quest or not has_quest_beat(player_slot):
		set_process(false)
		return
	if not is_effectively_visible(player_slot):
		return
	var b: Dictionary = _quest_beats[player_slot]
	if String(b.get("next_action", "")) == "begin":
		return                                   # an offer waits for its answer in full
	_full_left_s -= delta
	if _full_left_s <= 0.0:
		compact_quest = true
		set_process(false)
		_render_slot()


func has_quest_beat(slot: int) -> bool:
	return _quest_beats.has(slot) and not (_quest_beats[slot] as Dictionary).is_empty()


func _on_next_pressed() -> void:
	var b := get_current_beat(player_slot)
	if bool(b.get("is_quest", false)):
		quest_beat_action.emit(player_slot, String(b.get("next_action", "hide")))
		return
	advance_step(player_slot)


func _on_dismiss_pressed() -> void:
	var b := get_current_beat(player_slot)
	if bool(b.get("is_quest", false)):
		quest_beat_action.emit(player_slot, String(b.get("dismiss_action", "hide")))
		return
	dismiss_all(player_slot)


# ------------------------------------------------------------------------------
# Core per-slot onboarding progression API (G-32)
# ------------------------------------------------------------------------------

## Dismisses all remaining onboarding prompts and future contextual hints for `slot`.
func dismiss_all(slot: int) -> void:
	if not is_valid_slot(slot):
		return
	var st := _ensure_slot(slot)
	st["dismissed"] = true
	st["active_contextual_hint"] = ""
	if slot == player_slot:
		_render_slot()
	onboarding_dismissed.emit(slot)


## Restores onboarding prompts for `slot` (e.g. if a player opts to replay arrival hints).
func reset_slot(slot: int) -> void:
	if not is_valid_slot(slot):
		return
	var hook := ""
	if _slots.has(slot):
		hook = String((_slots[slot] as Dictionary).get("opening_hook", ""))
	_slots.erase(slot)
	var st := _ensure_slot(slot)
	st["opening_hook"] = hook
	if slot == player_slot:
		_render_slot()


## Advances `slot` cleanly to the next arrival beat (or clears active contextual hint first).
## Returns the new step index (0..N-1), or -1 if onboarding is now complete or dismissed.
func advance_step(slot: int) -> int:
	if not is_valid_slot(slot):
		return -1
	var st := _ensure_slot(slot)
	if bool(st["dismissed"]):
		return -1
	if String(st["active_contextual_hint"]) != "":
		st["active_contextual_hint"] = ""
		if slot == player_slot:
			_render_slot()
		return -1 if bool(st["completed"]) else int(st["step_index"])
	if bool(st["completed"]):
		return -1
	var next_idx: int = int(st["step_index"]) + 1
	if next_idx >= ARRIVAL_BEATS.size():
		st["step_index"] = ARRIVAL_BEATS.size()
		st["completed"] = true
		if slot == player_slot:
			_render_slot()
		onboarding_completed.emit(slot)
		return -1
	st["step_index"] = next_idx
	if slot == player_slot:
		_render_slot()
	var beat_id := String(ScreenWords.said(ARRIVAL_BEATS[next_idx])["id"])
	step_changed.emit(slot, next_idx, beat_id)
	return next_idx


## Records a player action for `slot`. If it satisfies the current beat's goal, advances automatically!
## Also triggers a one-shot contextual hint if `action_id` matches a contextual hint key.
func record_action(slot: int, action_id: String) -> bool:
	if not is_valid_slot(slot):
		return false
	var act := action_id.strip_edges().to_lower()
	if act == "":
		return false
	var st := _ensure_slot(slot)
	var rec_map: Dictionary = st["recorded_actions"]
	rec_map[act] = true

	var advanced := false
	if not bool(st["dismissed"]) and not bool(st["completed"]):
		var cur_idx: int = int(st["step_index"])
		if cur_idx >= 0 and cur_idx < ARRIVAL_BEATS.size():
			var beat: Dictionary = ScreenWords.said(ARRIVAL_BEATS[cur_idx])
			var accepts: Array = beat.get("actions", [])
			if act in accepts:
				advance_step(slot)
				advanced = true

	if CONTEXTUAL_HINTS.has(act):
		trigger_contextual_hint(slot, act)

	action_recorded.emit(slot, act, advanced)
	return advanced


## Triggers a one-shot G-32 contextual hint for `slot` (shown at most once per slot unless reset).
func trigger_contextual_hint(slot: int, hint_id: String) -> bool:
	if not is_valid_slot(slot):
		return false
	var hid := hint_id.strip_edges().to_lower()
	if not CONTEXTUAL_HINTS.has(hid):
		return false
	var st := _ensure_slot(slot)
	if bool(st["dismissed"]):
		return false
	var seen: Dictionary = st["seen_hints"]
	if seen.has(hid):
		return false
	seen[hid] = true
	st["active_contextual_hint"] = hid
	if slot == player_slot:
		_render_slot()
	contextual_hint_shown.emit(slot, hid)
	return true


func dismiss_contextual_hint(slot: int) -> void:
	if not is_valid_slot(slot):
		return
	var st := _ensure_slot(slot)
	if String(st["active_contextual_hint"]) != "":
		st["active_contextual_hint"] = ""
		if slot == player_slot:
			_render_slot()


# ------------------------------------------------------------------------------
# Read-only per-slot queries & lossless persistence
# ------------------------------------------------------------------------------

func get_step_index(slot: int) -> int:
	if not is_valid_slot(slot):
		return -1
	var st := _ensure_slot(slot)
	if bool(st["completed"]):
		return ARRIVAL_BEATS.size()
	return int(st["step_index"])


func get_current_beat(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {}
	var st := _ensure_slot(slot)
	if bool(st["dismissed"]):
		return {}
	var chid := String(st["active_contextual_hint"])
	if chid != "" and CONTEXTUAL_HINTS.has(chid):
		var hcopy: Dictionary = (ScreenWords.said(CONTEXTUAL_HINTS[chid]) as Dictionary).duplicate(true)
		hcopy["is_contextual"] = true
		hcopy["hint_resolved"] = _resolve_key_tokens(slot, String(hcopy.get("hint", "")))
		return hcopy
	if _quest_beats.has(slot):
		var qb: Dictionary = (_quest_beats[slot] as Dictionary).duplicate(true)
		if not qb.is_empty():
			qb["is_contextual"] = false
			qb["is_quest"] = true
		return qb
	if bool(st["completed"]):
		return {}
	var idx: int = clampi(int(st["step_index"]), 0, ARRIVAL_BEATS.size() - 1)
	var beat: Dictionary = ScreenWords.said(ARRIVAL_BEATS[idx]).duplicate(true)
	beat["step_index"] = idx
	beat["step_count"] = ARRIVAL_BEATS.size()
	beat["is_contextual"] = false
	# Inject real Opening.apply personal-tie hook sentence when present on Beat 1!
	if String(beat["id"]) == "personal_tie" and String(st["opening_hook"]) != "":
		beat["body"] = ScreenWords.w("onboarding.speak_with_them_before_the", {"opening_hook": String(st["opening_hook"])})
	beat["hint_resolved"] = _resolve_key_tokens(slot, String(beat.get("hint_template", "")))
	return beat


func is_dismissed(slot: int) -> bool:
	if not is_valid_slot(slot):
		return true
	return bool(_ensure_slot(slot)["dismissed"])


func is_completed(slot: int) -> bool:
	if not is_valid_slot(slot):
		return true
	return bool(_ensure_slot(slot)["completed"])


func has_seen_hint(slot: int, hint_id: String) -> bool:
	if not is_valid_slot(slot):
		return false
	return (_ensure_slot(slot)["seen_hints"] as Dictionary).has(hint_id.strip_edges().to_lower())


func to_slot_dict(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {}
	var st := _ensure_slot(slot)
	var acts: Array[String] = []
	for k in (st["recorded_actions"] as Dictionary).keys():
		acts.append(String(k))
	acts.sort()
	var hints: Array[String] = []
	for k2 in (st["seen_hints"] as Dictionary).keys():
		hints.append(String(k2))
	hints.sort()
	return {
		"schema_version": SCHEMA_VERSION,
		"slot": slot,
		"step_index": int(st["step_index"]),
		"completed": bool(st["completed"]),
		"dismissed": bool(st["dismissed"]),
		"opening_hook": String(st["opening_hook"]),
		"active_contextual_hint": String(st["active_contextual_hint"]),
		"recorded_actions": acts,
		"seen_hints": hints,
	}


func from_slot_dict(slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid slot %d" % slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "onboarding state must be Dictionary"}
	var dd: Dictionary = d
	var st := _ensure_slot(slot)
	st["step_index"] = clampi(int(dd.get("step_index", 0)), 0, ARRIVAL_BEATS.size())
	st["completed"] = bool(dd.get("completed", int(st["step_index"]) >= ARRIVAL_BEATS.size()))
	st["dismissed"] = bool(dd.get("dismissed", false))
	st["opening_hook"] = String(dd.get("opening_hook", ""))
	st["active_contextual_hint"] = String(dd.get("active_contextual_hint", ""))
	var rec: Dictionary = {}
	if dd.get("recorded_actions") is Array:
		for a in (dd["recorded_actions"] as Array):
			rec[String(a)] = true
	st["recorded_actions"] = rec
	var seen: Dictionary = {}
	if dd.get("seen_hints") is Array:
		for h in (dd["seen_hints"] as Array):
			seen[String(h)] = true
	st["seen_hints"] = seen
	if slot == player_slot:
		_render_slot()
	return {"ok": true, "error": ""}


func slot_state_path(slot: int) -> String:
	var base := storage_dir
	if _prefs_store != null and storage_dir == "user://" and _prefs_store.storage_dir != "":
		base = _prefs_store.storage_dir
	if base.ends_with("://"):
		return "%sonboarding_%d.cfg" % [base, slot]
	return base.path_join("onboarding_%d.cfg" % slot)


## Persists per-slot onboarding completion/dismissal state outside world saves (ZERO var_to_bytes).
func save_slot_state(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid slot %d" % slot}
	var p := slot_state_path(slot)
	var abs_p := ProjectSettings.globalize_path(p) if (p.begins_with("user://") or p.begins_with("res://")) else p
	var parent := abs_p.get_base_dir()
	if parent != "" and not DirAccess.dir_exists_absolute(parent):
		DirAccess.make_dir_recursive_absolute(parent)
	var snap := to_slot_dict(slot)
	var cf := ConfigFile.new()
	cf.set_value("meta", "schema_version", SCHEMA_VERSION)
	cf.set_value("meta", "slot", slot)
	cf.set_value("onboarding", "step_index", int(snap["step_index"]))
	cf.set_value("onboarding", "completed", bool(snap["completed"]))
	cf.set_value("onboarding", "dismissed", bool(snap["dismissed"]))
	cf.set_value("onboarding", "opening_hook", String(snap["opening_hook"]))
	cf.set_value("onboarding", "recorded_actions", ",".join(snap["recorded_actions"]))
	cf.set_value("onboarding", "seen_hints", ",".join(snap["seen_hints"]))
	var err := cf.save(p)
	if err != OK:
		return {"ok": false, "error": "cannot save onboarding state to %s (err=%d)" % [p, err]}
	return {"ok": true, "error": "", "path": p}


func load_slot_state(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid slot %d" % slot}
	var p := slot_state_path(slot)
	if not FileAccess.file_exists(p):
		_ensure_slot(slot)
		return {"ok": true, "loaded": false, "path": p, "error": ""}
	var txt := FileAccess.get_file_as_string(p)
	var cf := ConfigFile.new()
	if txt.strip_edges() == "" or cf.parse(txt) != OK:
		reset_slot(slot)
		return {"ok": true, "loaded": false, "reset": true, "path": p, "error": ""}
	var acts_raw := String(cf.get_value("onboarding", "recorded_actions", ""))
	var hints_raw := String(cf.get_value("onboarding", "seen_hints", ""))
	var acts: Array = []
	for part in acts_raw.split(",", false):
		if part.strip_edges() != "":
			acts.append(part.strip_edges())
	var hints: Array = []
	for part2 in hints_raw.split(",", false):
		if part2.strip_edges() != "":
			hints.append(part2.strip_edges())
	from_slot_dict(slot, {
		"step_index": int(cf.get_value("onboarding", "step_index", 0)),
		"completed": bool(cf.get_value("onboarding", "completed", false)),
		"dismissed": bool(cf.get_value("onboarding", "dismissed", false)),
		"opening_hook": String(cf.get_value("onboarding", "opening_hook", "")),
		"recorded_actions": acts,
		"seen_hints": hints,
	})
	return {"ok": true, "loaded": true, "path": p, "error": ""}


# ------------------------------------------------------------------------------
# Internal state, prefs & keybind formatting
# ------------------------------------------------------------------------------

func _ensure_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {
			"slot": slot,
			"step_index": 0,
			"completed": false,
			"dismissed": false,
			"opening_hook": "",
			"active_contextual_hint": "",
			"recorded_actions": {},
			"seen_hints": {},
		}
	return _slots[slot]


func _sync_from_prefs(slot: int) -> void:
	if _prefs_store == null:
		return
	var ts_v: Variant = _prefs_store.get_pref(slot, "accessibility.text_size")
	if (ts_v is float or ts_v is int) and not (ts_v is bool):
		text_scale = clampf(float(ts_v), 0.75, 1.75)
	var mr_v: Variant = _prefs_store.get_pref(slot, "accessibility.motion_reduction")
	if mr_v is bool:
		motion_reduced = bool(mr_v)
	var cb_v: Variant = _prefs_store.get_pref(slot, "accessibility.colour_blind_cues")
	if cb_v is String:
		colour_blind_mode = String(cb_v)


func _key_label(slot: int, action_id: String, fallback: String) -> String:
	if _input_binder != null and _input_binder.has_action(action_id):
		var disp := _input_binder.get_binding_display(slot, action_id)
		if disp != "" and disp != "Unbound":
			return disp
	# No binder: the key or pad button the InputMap has now for the slot's device (InputPrompt), never a fixed letter.
	return InputPrompt.key_for(StringName(action_id), slot) if fallback == "" else fallback


func _resolve_key_tokens(slot: int, tmpl: String) -> String:
	var out := tmpl
	var map := {
		"{move}": InputPrompt.move_keys(slot),
		"{interact}": _key_label(slot, "interact", ""),
		"{open_journal}": _key_label(slot, "open_journal", ""),
		"{open_inventory}": _key_label(slot, "open_inventory", ""),
		"{open_map}": _key_label(slot, "open_map", ""),
		"{open_chronicle}": _key_label(slot, "open_chronicle", ""),
		"{craft}": _key_label(slot, "open_crafting", ""),
		"{rest_wait}": _key_label(slot, "rest_wait", ""),
		"{crouch}": _key_label(slot, "crouch", ""),
	}
	for tok: String in map.keys():
		if out.contains(tok):
			out = out.replace(tok, String(map[tok]))
	return out


# ------------------------------------------------------------------------------
# UI construction & rendering (strictly non-blocking, FOCUS_NONE, upright)
# ------------------------------------------------------------------------------

func _effective_viewport_size() -> Vector2:
	if viewport_h_override > 0:
		return Vector2(float(viewport_h_override) * (16.0 / 9.0), float(viewport_h_override))
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x > 0.0 and sz.y > 0.0:
			return sz
	return Vector2(1600.0, 900.0)


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0

	_anchor_box = Control.new()
	_anchor_box.name = "OnboardingAnchor"
	_anchor_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_anchor_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor_box.focus_mode = Control.FOCUS_NONE
	_anchor_box.rotation = 0.0
	add_child(_anchor_box)

	_card = PanelContainer.new()
	_card.name = "OnboardingCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.focus_mode = Control.FOCUS_NONE
	_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_card.clip_contents = true
	_card.rotation = 0.0
	_card.resized.connect(_on_card_resized)
	_anchor_box.add_child(_card)

	var vb := VBoxContainer.new()
	vb.name = "OnboardingColumn"
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.focus_mode = Control.FOCUS_NONE
	vb.custom_minimum_size = Vector2(360.0, 0.0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	vb.add_theme_constant_override("separation", 3)
	_card.add_child(vb)
	_column_vb = vb

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.focus_mode = Control.FOCUS_NONE
	top_row.add_theme_constant_override("separation", 8)
	vb.add_child(top_row)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "OnboardingEyebrow"
	_eyebrow_lbl.theme_type_variation = "SectionLabel"
	_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow_lbl.clip_text = true
	_eyebrow_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyebrow_lbl.focus_mode = Control.FOCUS_NONE
	top_row.add_child(_eyebrow_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.name = "OnboardingProgress"
	_progress_lbl.theme_type_variation = "SectionLabel"
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_progress_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_lbl.focus_mode = Control.FOCUS_NONE
	top_row.add_child(_progress_lbl)

	_title_lbl = Label.new()
	_title_lbl.name = "OnboardingTitle"
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.custom_minimum_size = Vector2(360.0, 0.0)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_lbl.focus_mode = Control.FOCUS_NONE
	vb.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.name = "OnboardingBody"
	_body_lbl.custom_minimum_size = Vector2(360.0, 0.0)
	_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_lbl.focus_mode = Control.FOCUS_NONE
	vb.add_child(_body_lbl)

	var foot := HBoxContainer.new()
	foot.name = "OnboardingFooter"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.focus_mode = Control.FOCUS_NONE
	foot.add_theme_constant_override("separation", 8)
	vb.add_child(foot)
	_foot_row = foot

	_hint_lbl = Label.new()
	_hint_lbl.name = "OnboardingHint"
	_hint_lbl.theme_type_variation = "SubtitleLabel"
	_hint_lbl.custom_minimum_size = Vector2(220.0, 0.0)
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_lbl.focus_mode = Control.FOCUS_NONE
	foot.add_child(_hint_lbl)

	# Subtle dismiss/next controls: FOCUS_NONE so keyboard movement is NEVER stolen!
	_next_btn = Button.new()
	_next_btn.name = "OnboardingNextBtn"
	_next_btn.text = ScreenWords.w("onboarding.next")
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	_next_btn.pressed.connect(_on_next_pressed)
	# The two choices sit on their own row under the hint (right-aligned), so the card keeps to its column's width
	# however long the hint or the choice words are (lead capture: the card spilled 594 du into the centre).
	var choices := HBoxContainer.new()
	choices.name = "OnboardingChoices"
	choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choices.focus_mode = Control.FOCUS_NONE
	choices.alignment = BoxContainer.ALIGNMENT_END
	choices.add_theme_constant_override("separation", 18)
	vb.add_child(choices)
	_choices_row = choices
	choices.add_child(_next_btn)

	_dismiss_btn = Button.new()
	_dismiss_btn.name = "OnboardingDismissBtn"
	_dismiss_btn.text = ScreenWords.w("onboarding.btn_dismiss")
	_dismiss_btn.focus_mode = Control.FOCUS_NONE
	_dismiss_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	_dismiss_btn.pressed.connect(_on_dismiss_pressed)
	choices.add_child(_dismiss_btn)

	# In play the camera has the pointer and nothing on this card can be clicked: it names the journal's key, where the
	# same choice stands, and draws no button (owner, 31 Dec). The card goes by itself once it has had time to be read.
	_keys_row = HBoxContainer.new()
	_keys_row.name = "OnboardingKeys"
	_keys_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys_row.alignment = BoxContainer.ALIGNMENT_END
	_keys_row.add_theme_constant_override("separation", 8)
	vb.add_child(_keys_row)


func _refresh_theme() -> void:
	var vs := _effective_viewport_size()
	var vh := int(round(vs.y))
	var ctx := {
		"is_dark_place": dark_override,
		"dark_place": dark_override,
		"is_rot_site": use_rot_ground,
		"rot_site": use_rot_ground,
	}
	active_skin_id = SkinLib.resolve_skin_id("hud", ctx)
	var rot_flag: bool = active_skin_id == "dark" and SkinLib.is_rot_ground_context("hud", ctx)
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", rot_flag)
	# A HUD hint (docs/UI_GODOT_AUDIT_SPEC.md 3.3): hud_iron words on a soft wash, no bordered or parchment panel.
	active_theme = Art.theme("hud_iron", text_scale)
	var wash_mod := Color(0.8, 0.86, 1.0, 1.0) if active_skin_id == "dark" else Color.WHITE
	var card_sb := Art.slice("hud_iron/wash", {modulate = wash_mod, content = Vector4(24.0, 10.0, 24.0, 12.0)})

	if _card != null:
		_card.theme = active_theme
		_card.add_theme_stylebox_override(&"panel", card_sb)
		Layout.deepen(_card)
		_card.rotation = 0.0

	var hs := Metrics.hud_text_scale(text_scale)
	var pal := Art.palette("hud_iron")
	if _eyebrow_lbl != null:
		_eyebrow_lbl.add_theme_font_size_override(&"font_size", Metrics.font(12.0, hs, Metrics.FLOOR_LABEL))
		_eyebrow_lbl.add_theme_color_override(&"font_color", pal["accent"])
	if _progress_lbl != null:
		_progress_lbl.add_theme_font_size_override(&"font_size", Metrics.font(12.0, hs, Metrics.FLOOR_LABEL))
		_progress_lbl.add_theme_color_override(&"font_color", pal["muted"])
	if _title_lbl != null:
		_title_lbl.add_theme_font_size_override(&"font_size", Metrics.font(19.0, hs, Metrics.FLOOR_BODY))
		_title_lbl.add_theme_color_override(&"font_color", pal["ink"])
	if _body_lbl != null:
		_body_lbl.add_theme_font_size_override(&"font_size", Metrics.font(16.0, hs, Metrics.FLOOR_BODY))
		_body_lbl.add_theme_color_override(&"font_color", pal["ink"])
	if _hint_lbl != null:
		_hint_lbl.add_theme_font_size_override(&"font_size", Metrics.font(16.0, hs, Metrics.FLOOR_BODY))
		_hint_lbl.add_theme_color_override(&"font_color", pal["accent"])
	for lbl: Label in [_eyebrow_lbl, _progress_lbl, _title_lbl, _body_lbl, _hint_lbl]:
		if lbl != null:
			Art.outline_label(lbl, 4)
	if _next_btn != null:
		_apply_compact_btn(_next_btn, 9, 2)
		_next_btn.add_theme_color_override(&"font_color", Art.accent("hud_iron"))
		_next_btn.add_theme_color_override(&"font_hover_color", Art.ink("hud_iron"))
	if _dismiss_btn != null:
		_apply_compact_btn(_dismiss_btn, 9, 2)


## Next / Dismiss: outlined words (the theme's flat choice button), no boxed chrome on the HUD.
func _apply_compact_btn(btn: Button, _px_h: int = 9, _px_v: int = 2) -> void:
	btn.theme_type_variation = &"FlatChoiceButton"
	btn.add_theme_font_size_override(&"font_size", Metrics.font(13.0, Metrics.hud_text_scale(text_scale), Metrics.FLOOR_LABEL))
	btn.add_theme_color_override(&"font_color", Art.ink("hud_iron"))
	btn.add_theme_color_override(&"font_hover_color", Art.accent("hud_iron"))
	Art.outline_label(btn, 4)


func _on_card_resized() -> void:
	if _snapping_card or embed_mode or not _ui_built or _card == null:
		return
	if _card.size.y > CARD_MAX_H:
		_snap_card_height()


func _snap_card_height() -> void:
	if _snapping_card or embed_mode or not _ui_built or _card == null or not is_instance_valid(_card):
		return
	_snapping_card = true
	var vs := _effective_viewport_size()
	var r := Layout.region(Layout.ONBOARDING, vs)
	var card_w: float = r.size.x
	var content_h: float = _card.get_combined_minimum_size().y
	var card_h: float = clampf(content_h, 0.0 if compact_quest and has_quest_beat(player_slot) else 96.0, minf(CARD_MAX_H, r.size.y))
	_card.anchor_left = 0.0
	_card.anchor_top = 0.0
	_card.anchor_right = 0.0
	_card.anchor_bottom = 0.0
	_card.size = Vector2(card_w, card_h)
	_card.position = Vector2(r.position.x, r.end.y - card_h).round()
	Layout.tag(_card, Layout.ONBOARDING)
	_snapping_card = false


func _layout() -> void:
	if not _ui_built or _card == null:
		return
	if embed_mode:
		if _column_vb != null:
			_column_vb.custom_minimum_size = Vector2.ZERO
		if _title_lbl != null:
			_title_lbl.custom_minimum_size = Vector2.ZERO
		if _body_lbl != null:
			_body_lbl.custom_minimum_size = Vector2.ZERO
		if _hint_lbl != null:
			_hint_lbl.custom_minimum_size = Vector2.ZERO
		_card.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: embed mode only, the card fills the hub page slot it is embedded in
		_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		return
	var vs := _effective_viewport_size()
	var card_w: float = Layout.region(Layout.ONBOARDING, vs).size.x
	var inner_w: float = maxf(240.0, card_w - 48.0)
	var hint_w: float = inner_w

	# Explicit inner widths on all autowrapped labels prevent Godot's 2-pass HBox/Label
	# layout from computing a narrow 1-word-per-line minimum height (~750-905px stretch bug!).
	if _column_vb != null:
		_column_vb.custom_minimum_size = Vector2(inner_w, 0.0)
	if _title_lbl != null:
		_title_lbl.custom_minimum_size = Vector2(inner_w, 0.0)
	if _body_lbl != null:
		_body_lbl.custom_minimum_size = Vector2(inner_w, 0.0)
	if _hint_lbl != null:
		_hint_lbl.custom_minimum_size = Vector2(hint_w, 0.0)

	_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_card.custom_minimum_size = Vector2(card_w, 0.0)
	_snap_card_height()
	call_deferred(&"_snap_card_height")


func _render_slot() -> void:
	if not _ui_built:
		return
	var beat := get_current_beat(player_slot)
	if beat.is_empty():
		_sync_visibility()
		return

	var is_ctx := bool(beat.get("is_contextual", false))
	_eyebrow_lbl.text = String(beat.get("eyebrow", ScreenWords.w("onboarding.arrival")))
	_dismiss_btn.text = ScreenWords.w("onboarding.btn_dismiss")
	if bool(beat.get("is_quest", false)):
		var qi: int = int(beat.get("step_index", 0))
		var qn: int = maxi(1, int(beat.get("step_count", 1)))
		_progress_lbl.text = "%d of %d" % [qi + 1, qn]
		_next_btn.text = String(beat.get("next_label", ScreenWords.w("onboarding.journal")))
		_dismiss_btn.text = String(beat.get("dismiss_label", ScreenWords.w("onboarding.hide")))
		var note := String(beat.get("title_note", ""))      # the yard's lesson, also on the one line
		_title_lbl.text = String(beat.get("title", "")) + ("  ·  " + note if note != "" else "")
		var cl := String(beat.get("checklist", "")).strip_edges()
		_hint_lbl.text = String(beat.get("hint_resolved", ""))
		_fit_body(String(beat.get("card", beat.get("body", ""))), cl)
		_show_parts(not compact_quest)
		if compact_quest:
			_title_lbl.text += "  ·  %d of %d" % [qi + 1, qn]
		_layout()
		_sync_visibility()
		return
	if is_ctx:
		_progress_lbl.text = ScreenWords.w("onboarding.note")
		_next_btn.text = ScreenWords.w("onboarding.got_it")
	else:
		var idx: int = int(beat.get("step_index", 0))
		var total: int = int(beat.get("step_count", ARRIVAL_BEATS.size()))
		var pips: Array[String] = []
		for i in total:
			pips.append("●" if i <= idx else "○")
		_progress_lbl.text = "%s  (%d/%d)" % [" ".join(pips), idx + 1, total]
		_next_btn.text = ScreenWords.w("onboarding.done") if idx >= total - 1 else ScreenWords.w("onboarding.next")

	_show_parts(true)
	_title_lbl.text = String(beat.get("title", ""))
	_hint_lbl.text = String(beat.get("hint_resolved", ""))
	_fit_body(String(beat.get("body", "")), "")
	_layout()
	_sync_visibility()


## `body` on the card, cut at the end of a sentence so that it, the checklist and the hint keep to TEXT_LINES. The first
## sentence always stands; a cut never leaves an open quotation.
func _fit_body(body: String, checklist: String) -> void:
	var tail := "\n" + checklist if checklist != "" else ""
	_body_lbl.text = body + tail
	if embed_mode:
		return
	var w := maxf(240.0, Layout.region(Layout.ONBOARDING, _effective_viewport_size()).size.x - 48.0)
	var room := TEXT_LINES - _lines_of(_hint_lbl, _hint_lbl.text, w)
	var ends := sentence_ends(body)
	for i in range(ends.size() - 1, -1, -1):
		_body_lbl.text = body.left(ends[i]).strip_edges() + tail
		if _lines_of(_body_lbl, _body_lbl.text, w) <= room:
			return


static func _lines_of(lbl: Label, text: String, w: float) -> int:
	var font := lbl.get_theme_font(&"font")
	if font == null:
		return 1
	var px := lbl.get_theme_font_size(&"font_size")
	return roundi(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, px, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y / font.get_height(px))


## Where a sentence of `t` ends outside an open quotation (the index after it), the text's own end last.
static func sentence_ends(t: String) -> Array[int]:
	var out: Array[int] = []
	var quoted := false
	for i in t.length():
		if t[i] == "\"":
			quoted = not quoted
		var stop := t[i] in [".", "!", "?"] or (t[i] == "\"" and i > 0 and t[i - 1] in [".", "!", "?"])
		if stop and not quoted and (i + 1 >= t.length() or t[i + 1] == " "):
			out.append(i + 1)
	if out.is_empty() or out[-1] < t.length():
		out.append(t.length())
	return out


## Full card (eyebrow row, body, hint, choices) or the one-line tracker (the title row alone, a little fainter).
func _show_parts(full: bool) -> void:
	for c: Variant in [_body_lbl, _foot_row, _choices_row, _eyebrow_lbl.get_parent() if _eyebrow_lbl != null else null]:
		if c is Control:
			(c as Control).visible = full
	if _choices_row != null:
		_choices_row.visible = full and embed_mode
	if _keys_row != null:
		_draw_keys()
		_keys_row.visible = full and not embed_mode and _keys_row.get_child_count() > 0
	if _title_lbl != null:
		_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if full else TextServer.AUTOWRAP_OFF
		_title_lbl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if full else TextServer.OVERRUN_TRIM_ELLIPSIS
	if _card != null:
		_card.modulate.a = 1.0 if full else 0.82


## The journal's key and its word, for a step that stands in the journal; a passing note has nothing to press.
func _draw_keys() -> void:
	for c: Node in _keys_row.get_children():
		_keys_row.remove_child(c)
		c.queue_free()
	if not bool(get_current_beat(player_slot).get("is_quest", false)):
		return
	var caps: PackedStringArray = KeyCap.action_caps(&"open_journal", KeyCap.pad_connected())
	if caps.is_empty():
		return
	_keys_row.add_child(KeyCap.new(caps[0], Metrics.text_scale(text_scale), 13.0))
	var word := Label.new()
	word.text = ScreenWords.w("onboarding.journal")
	word.theme_type_variation = &"SubtitleLabel"
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys_row.add_child(word)


func _sync_visibility() -> void:
	var show_now := is_effectively_visible(player_slot)
	visible = show_now
	if _card != null:
		_card.visible = show_now
