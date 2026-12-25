extends RefCounted
## Client preferences adapter for one local player (MULTIPLAYER_READY rule 10: camera, combat.style, gore,
## mouse sensitivity, audio, FOV, invert Y, head bob, accessibility and hold-vs-toggle are per-player prefs,
## never world config). Delegates cleanly to canonical ClientPrefsStore (data/config/client_prefs.json)
## while preserving 100% backwards-compatible properties and methods for M2 callers and tests.
## Saved outside world saves to user://prefs_<slot>.cfg (auto-migrating legacy user://m2_prefs_<slot>.cfg).

const STYLES := ["simple", "directional"]
const CAMERAS := ["first_person", "third_person"]
const GORE := ["off", "low", "full"]

const LEGACY_KEY_ALIASES := {
	"combat_style": "gameplay.combat_style",
	"combat.style": "gameplay.combat_style",
	"camera": "camera.perspective",
	"camera.default": "camera.perspective",
	"gore": "gameplay.gore",
	"content.gore": "gameplay.gore",
	"mouse_sensitivity": "input.mouse_sensitivity",
}

const AUDIO_BUS_PREFS := {
	"Master": "audio.master_volume",
	"Music": "audio.music_volume",
	"SFX": "audio.sfx_volume",
	"Voice": "audio.voice_volume",
	"Ambience": "audio.ambience_volume",
}

var slot := 0
var store: ClientPrefsStore

var combat_style: String:
	get:
		return String(_ensure_store().get_pref(slot, "gameplay.combat_style"))
	set(v):
		if v in STYLES:
			_ensure_store().set_pref(slot, "gameplay.combat_style", v)

var camera: String:
	get:
		return String(_ensure_store().get_pref(slot, "camera.perspective"))
	set(v):
		if v in CAMERAS:
			_ensure_store().set_pref(slot, "camera.perspective", v)

var gore: String:
	get:
		return String(_ensure_store().get_pref(slot, "gameplay.gore"))
	set(v):
		if v in GORE:
			_ensure_store().set_pref(slot, "gameplay.gore", v)

var mouse_sensitivity: float:
	get:
		return float(_ensure_store().get_pref(slot, "input.mouse_sensitivity"))
	set(v):
		_ensure_store().set_pref(slot, "input.mouse_sensitivity", clampf(float(v), 0.2, 4.0))


func _init(p_slot: int = 0, custom_storage_dir: String = "", existing_store: ClientPrefsStore = null) -> void:
	slot = p_slot
	if existing_store != null:
		store = existing_store
	else:
		store = ClientPrefsStore.new(true, "", custom_storage_dir)


func _ensure_store() -> ClientPrefsStore:
	if store == null:
		store = ClientPrefsStore.new(true)
	return store


static func canonical_key(key: String) -> String:
	return String(LEGACY_KEY_ALIASES.get(key, key))


static func load_prefs(p_slot: int, custom_storage_dir: String = "") -> RefCounted:
	var p: RefCounted = load("res://scenes/inn/player_prefs.gd").new(p_slot, custom_storage_dir)
	var st: ClientPrefsStore = p.store
	var load_res: Dictionary = st.load_slot(p_slot)
	if not bool(load_res.get("loaded", false)):
		var knobs := CombatData.knob_defaults()
		var def_style := String(knobs.get("combat.style", "simple"))
		if def_style in STYLES:
			st.set_pref(p_slot, "gameplay.combat_style", def_style)
		var def_gore := String(knobs.get("content.gore", "low"))
		if def_gore in GORE:
			st.set_pref(p_slot, "gameplay.gore", def_gore)
	return p


func get_pref(key: String) -> Variant:
	return _ensure_store().get_pref(slot, canonical_key(key))


func set_pref(key: String, value: Variant, is_host_caller: bool = true) -> Dictionary:
	return _ensure_store().set_pref(slot, canonical_key(key), value, true, is_host_caller)


func effective_head_bob() -> float:
	return _ensure_store().effective_head_bob(slot)


func reset_defaults(group_filter: String = "") -> void:
	_ensure_store().reset_slot(slot, group_filter)


func player_scope_knobs() -> Dictionary:
	return _ensure_store().player_scope_knobs(slot)


func path() -> String:
	return _ensure_store().slot_prefs_path(slot)


func legacy_path() -> String:
	return _ensure_store().legacy_slot_prefs_path(slot)


func save() -> void:
	_ensure_store().save_slot(slot)


func apply_audio() -> void:
	apply_audio_buses(_ensure_store(), slot)


## Safely applies ClientPrefsStore audio bus gain levels to AudioServer without mutating mute flags
## (preserving headless test silencing) and skipping buses that do not exist in the current layout.
static func apply_audio_buses(p_store: ClientPrefsStore, p_slot: int) -> void:
	if p_store == null:
		return
	for bus_name: String in AUDIO_BUS_PREFS.keys():
		var idx := AudioServer.get_bus_index(bus_name)
		if idx < 0:
			continue
		var pref_key := String(AUDIO_BUS_PREFS[bus_name])
		var raw_v: Variant = p_store.get_pref(p_slot, pref_key)
		if raw_v == null:
			continue
		var vol := clampf(float(raw_v), 0.0, 1.0)
		var db := linear_to_db(vol) if vol > 0.0001 else -80.0
		AudioServer.set_bus_volume_db(idx, db)
