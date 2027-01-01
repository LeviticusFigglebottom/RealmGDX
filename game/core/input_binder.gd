class_name InputBinder
extends RefCounted
## Canonical data-driven InputMap binder, per-slot rebinding store, and hold-vs-toggle
## state tracker for RealmGDX (data/input/actions.json, JOB-031, GAPS G-33/G-34).
##
## Strictly MULTIPLAYER_READY:
##   - Every binding override and hold/toggle state is keyed by `slot: int` (0..254).
##   - ZERO player singletons, ZERO raw RNG calls, ZERO var_to_bytes persistence.
##   - Persists per-slot custom bindings to `user://bindings_<slot>.cfg` outside world saves.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ACTIONS_REL_PATH := "input/actions.json"
const DEFAULT_DEADZONE := 0.15
const MAX_SLOT := 254

const _MOUSE_TOKEN_MAP := {
	"MOUSE_BUTTON_LEFT": 1,
	"MOUSE_BUTTON_RIGHT": 2,
	"MOUSE_BUTTON_MIDDLE": 3,
	"MOUSE_BUTTON_WHEEL_UP": 4,
	"MOUSE_BUTTON_WHEEL_DOWN": 5,
	"MOUSE_BUTTON_WHEEL_LEFT": 6,
	"MOUSE_BUTTON_WHEEL_RIGHT": 7,
	"MOUSE_BUTTON_XBUTTON1": 8,
	"MOUSE_BUTTON_XBUTTON2": 9,
}

const _KEY_NAME_ALIASES := {
	"ESCAPE": "Escape",
	"TAB": "Tab",
	"BACKTAB": "BackTab",
	"BACKSPACE": "Backspace",
	"ENTER": "Enter",
	"KP_ENTER": "Kp Enter",
	"INSERT": "Insert",
	"DELETE": "Delete",
	"PAUSE": "Pause",
	"PRINT": "Print",
	"SYSREQ": "SysReq",
	"CLEAR": "Clear",
	"HOME": "Home",
	"END": "End",
	"LEFT": "Left",
	"UP": "Up",
	"RIGHT": "Right",
	"DOWN": "Down",
	"PAGEUP": "PageUp",
	"PAGEDOWN": "PageDown",
	"SHIFT": "Shift",
	"CTRL": "Ctrl",
	"META": "Meta",
	"ALT": "Alt",
	"CAPSLOCK": "CapsLock",
	"NUMLOCK": "NumLock",
	"SCROLLLOCK": "ScrollLock",
	"SPACE": "Space",
	"EXCLAM": "Exclam",
	"QUOTEDBL": "QuoteDbl",
	"NUMBERSIGN": "NumberSign",
	"DOLLAR": "Dollar",
	"PERCENT": "Percent",
	"AMPERSAND": "Ampersand",
	"APOSTROPHE": "Apostrophe",
	"PARENLEFT": "ParenLeft",
	"PARENRIGHT": "ParenRight",
	"ASTERISK": "Asterisk",
	"PLUS": "Plus",
	"COMMA": "Comma",
	"MINUS": "Minus",
	"PERIOD": "Period",
	"SLASH": "Slash",
	"COLON": "Colon",
	"SEMICOLON": "Semicolon",
	"LESS": "Less",
	"EQUAL": "Equal",
	"GREATER": "Greater",
	"QUESTION": "Question",
	"AT": "At",
	"BRACKETLEFT": "BracketLeft",
	"BACKSLASH": "BackSlash",
	"BRACKETRIGHT": "BracketRight",
	"ASCIICIRCUM": "AsciiCircum",
	"UNDERSCORE": "Underscore",
	"QUOTELEFT": "QuoteLeft",
	"BRACELEFT": "BraceLeft",
	"BAR": "Bar",
	"BRACERIGHT": "BraceRight",
	"ASCIITILDE": "AsciiTilde",
	"KP_MULTIPLY": "Kp Multiply",
	"KP_DIVIDE": "Kp Divide",
	"KP_SUBTRACT": "Kp Subtract",
	"KP_PERIOD": "Kp Period",
	"KP_ADD": "Kp Add",
	"MENU": "Menu",
	"HYPER": "Hyper",
	"HELP": "Help",
}

const _GAMEPAD_BUTTON_MAP := {
	"JOY_BUTTON_A": JOY_BUTTON_A,
	"JOY_BUTTON_B": JOY_BUTTON_B,
	"JOY_BUTTON_X": JOY_BUTTON_X,
	"JOY_BUTTON_Y": JOY_BUTTON_Y,
	"JOY_BUTTON_BACK": JOY_BUTTON_BACK,
	"JOY_BUTTON_GUIDE": JOY_BUTTON_GUIDE,
	"JOY_BUTTON_START": JOY_BUTTON_START,
	"JOY_BUTTON_LEFT_STICK": JOY_BUTTON_LEFT_STICK,
	"JOY_BUTTON_RIGHT_STICK": JOY_BUTTON_RIGHT_STICK,
	"JOY_BUTTON_LEFT_SHOULDER": JOY_BUTTON_LEFT_SHOULDER,
	"JOY_BUTTON_RIGHT_SHOULDER": JOY_BUTTON_RIGHT_SHOULDER,
	"JOY_BUTTON_DPAD_UP": JOY_BUTTON_DPAD_UP,
	"JOY_BUTTON_DPAD_DOWN": JOY_BUTTON_DPAD_DOWN,
	"JOY_BUTTON_DPAD_LEFT": JOY_BUTTON_DPAD_LEFT,
	"JOY_BUTTON_DPAD_RIGHT": JOY_BUTTON_DPAD_RIGHT,
	"JOY_BUTTON_MISC1": JOY_BUTTON_MISC1,
	"JOY_BUTTON_PADDLE1": JOY_BUTTON_PADDLE1,
	"JOY_BUTTON_PADDLE2": JOY_BUTTON_PADDLE2,
	"JOY_BUTTON_PADDLE3": JOY_BUTTON_PADDLE3,
	"JOY_BUTTON_PADDLE4": JOY_BUTTON_PADDLE4,
	"JOY_BUTTON_TOUCHPAD": JOY_BUTTON_TOUCHPAD,
}

const _GAMEPAD_AXIS_MAP := {
	"JOY_AXIS_LEFT_X": [JOY_AXIS_LEFT_X, 1.0],
	"JOY_AXIS_LEFT_X_NEG": [JOY_AXIS_LEFT_X, -1.0],
	"JOY_AXIS_LEFT_X_POS": [JOY_AXIS_LEFT_X, 1.0],
	"JOY_AXIS_LEFT_Y": [JOY_AXIS_LEFT_Y, 1.0],
	"JOY_AXIS_LEFT_Y_NEG": [JOY_AXIS_LEFT_Y, -1.0],
	"JOY_AXIS_LEFT_Y_POS": [JOY_AXIS_LEFT_Y, 1.0],
	"JOY_AXIS_RIGHT_X": [JOY_AXIS_RIGHT_X, 1.0],
	"JOY_AXIS_RIGHT_X_NEG": [JOY_AXIS_RIGHT_X, -1.0],
	"JOY_AXIS_RIGHT_X_POS": [JOY_AXIS_RIGHT_X, 1.0],
	"JOY_AXIS_RIGHT_Y": [JOY_AXIS_RIGHT_Y, 1.0],
	"JOY_AXIS_RIGHT_Y_NEG": [JOY_AXIS_RIGHT_Y, -1.0],
	"JOY_AXIS_RIGHT_Y_POS": [JOY_AXIS_RIGHT_Y, 1.0],
	"JOY_AXIS_TRIGGER_LEFT": [JOY_AXIS_TRIGGER_LEFT, 1.0],
	"JOY_AXIS_TRIGGER_RIGHT": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}

const _HUMAN_LABELS := {
	"MOUSE_BUTTON_LEFT": "LMB",
	"MOUSE_BUTTON_RIGHT": "RMB",
	"MOUSE_BUTTON_MIDDLE": "MMB",
	"MOUSE_BUTTON_WHEEL_UP": "Wheel Up",
	"MOUSE_BUTTON_WHEEL_DOWN": "Wheel Down",
	"MOUSE_BUTTON_WHEEL_LEFT": "Wheel Left",
	"MOUSE_BUTTON_WHEEL_RIGHT": "Wheel Right",
	"MOUSE_BUTTON_XBUTTON1": "Mouse 4",
	"MOUSE_BUTTON_XBUTTON2": "Mouse 5",
	"KEY_ESCAPE": "Esc",
	"KEY_QUOTELEFT": "`",
	"KEY_BRACKETLEFT": "[",
	"KEY_BRACKETRIGHT": "]",
	"KEY_SPACE": "Space",
	"KEY_ENTER": "Enter",
	"KEY_SHIFT": "Shift",
	"KEY_CTRL": "Ctrl",
	"KEY_ALT": "Alt",
	"KEY_TAB": "Tab",
	"JOY_BUTTON_A": "A / Cross",
	"JOY_BUTTON_B": "B / Circle",
	"JOY_BUTTON_X": "X / Square",
	"JOY_BUTTON_Y": "Y / Triangle",
	"JOY_BUTTON_BACK": "View / Back",
	"JOY_BUTTON_START": "Menu / Start",
	"JOY_BUTTON_LEFT_STICK": "L3",
	"JOY_BUTTON_RIGHT_STICK": "R3",
	"JOY_BUTTON_LEFT_SHOULDER": "LB",
	"JOY_BUTTON_RIGHT_SHOULDER": "RB",
	"JOY_BUTTON_DPAD_UP": "D-Up",
	"JOY_BUTTON_DPAD_DOWN": "D-Down",
	"JOY_BUTTON_DPAD_LEFT": "D-Left",
	"JOY_BUTTON_DPAD_RIGHT": "D-Right",
	"JOY_BUTTON_GUIDE": "Home",
	"JOY_BUTTON_MISC1": "Share",
	"JOY_BUTTON_PADDLE1": "Paddle 1",
	"JOY_BUTTON_PADDLE2": "Paddle 2",
	"JOY_BUTTON_PADDLE3": "Paddle 3",
	"JOY_BUTTON_PADDLE4": "Paddle 4",
	"JOY_BUTTON_TOUCHPAD": "Touchpad",
	"JOY_AXIS_LEFT_X_NEG": "LS Left",
	"JOY_AXIS_LEFT_X_POS": "LS Right",
	"JOY_AXIS_LEFT_Y_NEG": "LS Up",
	"JOY_AXIS_LEFT_Y_POS": "LS Down",
	"JOY_AXIS_RIGHT_X_NEG": "RS Left",
	"JOY_AXIS_RIGHT_X_POS": "RS Right",
	"JOY_AXIS_RIGHT_Y_NEG": "RS Up",
	"JOY_AXIS_RIGHT_Y_POS": "RS Down",
	"JOY_AXIS_TRIGGER_LEFT": "LT",
	"JOY_AXIS_TRIGGER_RIGHT": "RT",
}

var schema_version: int = 0
var contexts_meta: Dictionary = {}
var groups_meta: Dictionary = {}
var actions_ordered: Array[Dictionary] = []
var actions_by_id: Dictionary = {}            # String id -> Dictionary
var toggleable_hold_actions: Array[String] = []

var storage_dir: String = "user://"
var active_input_map_slot: int = 0

# Strictly per-slot maps (slot: int -> Dictionary)
var _slot_bindings: Dictionary = {}           # slot -> { action_id -> {"keys": Array[String], "gamepad": Variant} }
var _slot_toggle_modes: Dictionary = {}       # slot -> { action_id -> bool (true=toggle, false=hold) }
var _slot_toggle_active: Dictionary = {}      # slot -> { action_id -> bool (current latched/held state) }
var _slot_deadzones: Dictionary = {}          # slot -> float


func _init(auto_load: bool = true, custom_path: String = "", custom_storage_dir: String = "") -> void:
	if custom_storage_dir != "":
		storage_dir = custom_storage_dir
	if auto_load:
		load_actions(custom_path)


static func is_valid_slot(slot: int) -> bool:
	return slot >= 0 and slot <= MAX_SLOT


## Loads data/input/actions.json via canonical DataRoot (or an explicit path).
func load_actions(custom_path: String = "") -> Dictionary:
	actions_ordered.clear()
	actions_by_id.clear()
	toggleable_hold_actions.clear()
	contexts_meta.clear()
	groups_meta.clear()
	schema_version = 0

	var target := custom_path if custom_path != "" else ACTIONS_REL_PATH
	var parsed: Variant = DataRoot.load_json(target)
	if not (parsed is Dictionary):
		return {"ok": false, "error": "cannot load input actions schema from %s" % target, "count": 0}
	var root: Dictionary = parsed
	if String(root.get("format", "")) != "realm-input-actions/1":
		return {"ok": false, "error": "unexpected input actions format '%s'" % String(root.get("format", "")), "count": 0}
	if not (root.get("actions") is Array):
		return {"ok": false, "error": "actions.json missing actions[]", "count": 0}

	schema_version = int(root.get("version", 1))
	if root.get("contexts") is Dictionary:
		contexts_meta = (root["contexts"] as Dictionary).duplicate(true)
	if root.get("groups") is Dictionary:
		groups_meta = (root["groups"] as Dictionary).duplicate(true)

	for raw_v in (root["actions"] as Array):
		if not (raw_v is Dictionary):
			continue
		var raw: Dictionary = raw_v
		var aid := String(raw.get("id", "")).strip_edges()
		if aid == "" or actions_by_id.has(aid):
			continue
		var ctx_list: Array[String] = []
		var raw_ctx: Variant = raw.get("context", "world")
		if raw_ctx is Array:
			for cv in (raw_ctx as Array):
				ctx_list.append(String(cv))
		else:
			ctx_list.append(String(raw_ctx))

		var def_keys: Array[String] = []
		if raw.get("default_keys") is Array:
			for kv in (raw["default_keys"] as Array):
				def_keys.append(String(kv))

		var gp: Variant = raw.get("gamepad", null)
		var gp_val: Variant = String(gp) if (gp is String or gp is StringName) and String(gp) != "" else null
		var mode := String(raw.get("mode", "press"))
		var allow_toggle := bool(raw.get("allow_toggle", false))
		var rec := {
			"id": aid,
			"label": String(raw.get("label", aid)),
			"group": String(raw.get("group", "world")),
			"contexts": ctx_list,
			"default_keys": def_keys,
			"gamepad": gp_val,
			"mode": mode,
			"allow_toggle": allow_toggle,
			"remappable": bool(raw.get("remappable", true)),
			"doc": String(raw.get("doc", "")),
		}
		if raw.get("pad_route") is Array:
			var route: Array[String] = []
			for r_v in (raw["pad_route"] as Array):
				route.append(String(r_v))
			rec["pad_route"] = route
		actions_ordered.append(rec)
		actions_by_id[aid] = rec
		if mode == "hold" and allow_toggle:
			toggleable_hold_actions.append(aid)

	toggleable_hold_actions.sort()
	return {
		"ok": true,
		"error": "",
		"count": actions_ordered.size(),
		"toggleable_count": toggleable_hold_actions.size(),
	}


func action_count() -> int:
	return actions_ordered.size()


func has_action(action_id: String) -> bool:
	return actions_by_id.has(action_id)


func get_action_def(action_id: String) -> Dictionary:
	return (actions_by_id.get(action_id, {}) as Dictionary).duplicate(true)


func get_toggleable_hold_actions() -> Array[String]:
	return toggleable_hold_actions.duplicate()


# ---- Token <-> InputEvent conversion (ZERO raw KEY_* / MOUSE_BUTTON_* identifiers) ----

## Held modifiers a chord token may name before its key ("KEY_CTRL+KEY_F1"; docs/INPUT.md "Chords").
const CHORD_MODIFIERS := ["KEY_CTRL", "KEY_SHIFT", "KEY_ALT", "KEY_META"]


static func key_token_to_event(token: String) -> InputEvent:
	var t := token.strip_edges()
	if t.contains("+"):
		return _chord_token_to_event(t)
	if _MOUSE_TOKEN_MAP.has(t):
		var ev_m := InputEventMouseButton.new()
		ev_m.button_index = int(_MOUSE_TOKEN_MAP[t]) as MouseButton
		return ev_m
	if not t.begins_with("KEY_"):
		return null
	var suffix := t.substr(4)
	if suffix == "":
		return null
	var kc := _resolve_keycode(suffix)
	if kc == 0:
		return null
	var ev_k := InputEventKey.new()
	ev_k.physical_keycode = kc as Key
	ev_k.keycode = kc as Key
	return ev_k


## "KEY_CTRL+KEY_F1": the key's event with its modifier flags set. Null unless every part before the last is a
## distinct modifier and the last is a plain key that is not itself a modifier.
static func _chord_token_to_event(t: String) -> InputEvent:
	var parts := t.split("+")
	if parts.size() < 2:
		return null
	var key_tok := parts[parts.size() - 1].strip_edges()
	if key_tok in CHORD_MODIFIERS:
		return null
	var ev := key_token_to_event(key_tok)
	if not (ev is InputEventKey):
		return null
	var k := ev as InputEventKey
	var seen := {}
	for i in parts.size() - 1:
		var m := parts[i].strip_edges()
		if not (m in CHORD_MODIFIERS) or seen.has(m):
			return null
		seen[m] = true
		match m:
			"KEY_CTRL":
				k.ctrl_pressed = true
			"KEY_SHIFT":
				k.shift_pressed = true
			"KEY_ALT":
				k.alt_pressed = true
			"KEY_META":
				k.meta_pressed = true
	return k


static func _resolve_keycode(suffix: String) -> int:
	if _KEY_NAME_ALIASES.has(suffix):
		var alias_kc := OS.find_keycode_from_string(String(_KEY_NAME_ALIASES[suffix]))
		if alias_kc != 0:
			return int(alias_kc)
	if suffix.length() == 1:
		var c := suffix.unicode_at(0)
		if (c >= 65 and c <= 90) or (c >= 48 and c <= 57):
			return c
	if suffix.begins_with("KP_") and suffix.length() == 4:
		var d := suffix.unicode_at(3)
		if d >= 48 and d <= 57:
			var kp_kc := OS.find_keycode_from_string("Kp %s" % suffix.substr(3))
			if kp_kc != 0:
				return int(kp_kc)
	if suffix.begins_with("F") and suffix.substr(1).is_valid_int():
		var fn_kc := OS.find_keycode_from_string(suffix)
		if fn_kc != 0:
			return int(fn_kc)
	var direct := OS.find_keycode_from_string(suffix)
	if direct != 0:
		return int(direct)
	return int(OS.find_keycode_from_string(suffix.capitalize()))


## A plain gamepad token's event. A layered (chord) token ("JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X") gives null here:
## it is not one InputMap event (PadLayers adds its base button to the action only while the modifier is held), so
## code that adds pad events straight to the InputMap never binds the bare base button by mistake. Use
## `gamepad_chord_events` for a chord's two events and `is_valid_gamepad_token` to validate any token.
static func gamepad_token_to_event(token: Variant) -> InputEvent:
	if token == null:
		return null
	var t := String(token).strip_edges()
	if t == "" or t.contains(PAD_CHORD_SEP):
		return null
	if _GAMEPAD_BUTTON_MAP.has(t):
		var ev_b := InputEventJoypadButton.new()
		ev_b.button_index = int(_GAMEPAD_BUTTON_MAP[t]) as JoyButton
		return ev_b
	if _GAMEPAD_AXIS_MAP.has(t):
		var pair: Array = _GAMEPAD_AXIS_MAP[t]
		var ev_a := InputEventJoypadMotion.new()
		ev_a.axis = int(pair[0]) as JoyAxis
		ev_a.axis_value = float(pair[1])
		return ev_a
	return null


static func is_valid_key_token(token: String) -> bool:
	return key_token_to_event(token) != null


static func is_valid_gamepad_token(token: Variant) -> bool:
	if token == null or String(token).strip_edges() == "":
		return true
	if is_pad_chord(token):
		return not pad_chord_parts(token).is_empty()
	return gamepad_token_to_event(token) != null


# ---- Layered gamepad bindings (pad chords; docs/CONTROLS.md "Layers") ----
## A pad chord token is "<modifier button>+<base>": the modifier is any plain JOY_BUTTON_* token held down, the base
## any other plain button or axis token pressed while it is held ("JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_X" is LB + X,
## "JOY_BUTTON_RIGHT_SHOULDER+JOY_AXIS_TRIGGER_RIGHT" is RB + RT). Exactly one modifier. While the modifier is held,
## PadLayers moves the base onto the chord's action (and off the plain action that shares it in the same context);
## a plain action bound to the modifier itself fires when the modifier is tapped (pressed and let go alone).
const PAD_CHORD_SEP := "+"


static func is_pad_chord(token: Variant) -> bool:
	return token != null and String(token).strip_edges().contains(PAD_CHORD_SEP)


## [modifier_token, base_token] of a valid chord token, else [].
static func pad_chord_parts(token: Variant) -> PackedStringArray:
	if not is_pad_chord(token):
		return PackedStringArray()
	var parts := String(token).strip_edges().split(PAD_CHORD_SEP)
	if parts.size() != 2:
		return PackedStringArray()
	var m := parts[0].strip_edges()
	var b := parts[1].strip_edges()
	if not _GAMEPAD_BUTTON_MAP.has(m) or m == b:
		return PackedStringArray()
	if not (_GAMEPAD_BUTTON_MAP.has(b) or _GAMEPAD_AXIS_MAP.has(b)):
		return PackedStringArray()
	return PackedStringArray([m, b])


## The chord token for a held modifier and a base ("" when that pair is not a valid chord).
static func make_pad_chord(modifier_token: String, base_token: String) -> String:
	var t := "%s%s%s" % [modifier_token.strip_edges(), PAD_CHORD_SEP, base_token.strip_edges()]
	return t if not pad_chord_parts(t).is_empty() else ""


## [modifier_event, base_event] of a chord token, else [].
static func gamepad_chord_events(token: Variant) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	var parts := pad_chord_parts(token)
	if parts.is_empty():
		return out
	out.append(gamepad_token_to_event(parts[0]))
	out.append(gamepad_token_to_event(parts[1]))
	return out


## The button index of a JOY_BUTTON_* token, or -1.
static func pad_button_index(token: String) -> int:
	return int(_GAMEPAD_BUTTON_MAP.get(token.strip_edges(), -1))


static func event_to_token(ev: InputEvent) -> String:
	if ev is InputEventMouseButton:
		var bi := int((ev as InputEventMouseButton).button_index)
		for tok: String in _MOUSE_TOKEN_MAP.keys():
			if int(_MOUSE_TOKEN_MAP[tok]) == bi:
				return tok
		return ""
	if ev is InputEventKey:
		var ke: InputEventKey = ev
		var code: Key = ke.physical_keycode if ke.physical_keycode != 0 else ke.keycode
		if code == 0:
			return ""
		if ke.ctrl_pressed or ke.shift_pressed or ke.alt_pressed or ke.meta_pressed:
			var plain := ke.duplicate() as InputEventKey
			plain.ctrl_pressed = false
			plain.shift_pressed = false
			plain.alt_pressed = false
			plain.meta_pressed = false
			var base := event_to_token(plain)
			if base == "" or base in CHORD_MODIFIERS:
				return base
			var mods := PackedStringArray()
			if ke.ctrl_pressed:
				mods.append("KEY_CTRL")
			if ke.shift_pressed:
				mods.append("KEY_SHIFT")
			if ke.alt_pressed:
				mods.append("KEY_ALT")
			if ke.meta_pressed:
				mods.append("KEY_META")
			mods.append(base)
			return "+".join(mods)
		var s := OS.get_keycode_string(code)
		if s == "":
			return ""
		if s.length() == 1:
			var u := s.to_upper()
			var c := u.unicode_at(0)
			if (c >= 65 and c <= 90) or (c >= 48 and c <= 57):
				return "KEY_" + u
		for suf: String in _KEY_NAME_ALIASES.keys():
			if String(_KEY_NAME_ALIASES[suf]).to_lower() == s.to_lower():
				return "KEY_" + suf
		return "KEY_" + s.to_upper().replace(" ", "_")
	if ev is InputEventJoypadButton:
		var jbi := int((ev as InputEventJoypadButton).button_index)
		for tok: String in _GAMEPAD_BUTTON_MAP.keys():
			if int(_GAMEPAD_BUTTON_MAP[tok]) == jbi:
				return tok
		return ""
	if ev is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = ev
		var ax := int(jm.axis)
		var sign_v := -1.0 if jm.axis_value < 0.0 else 1.0
		for tok: String in _GAMEPAD_AXIS_MAP.keys():
			var pair: Array = _GAMEPAD_AXIS_MAP[tok]
			if int(pair[0]) == ax and absf(float(pair[1]) - sign_v) < 0.1 and (tok.ends_with("_NEG") or tok.ends_with("_POS") or tok.find("TRIGGER") >= 0):
				return tok
		return ""
	return ""


## Which button of the mouse goes down with this event: &"left", &"right", &"middle", &"wheel_up", &"wheel_down", or &"" for anything else.
## For pages that answer the pointer itself (a right click on a row, the wheel over a number): what the pointer does there is fixed and no
## key of his own, so it is no action of actions.json; the raw buttons stay in this file.
static func pointer_press(ev: InputEvent) -> StringName:
	var mb := ev as InputEventMouseButton
	if mb == null or not mb.pressed:
		return &""
	var token: Variant = _MOUSE_TOKEN_MAP.find_key(int(mb.button_index))
	return StringName(String(token).trim_prefix("MOUSE_BUTTON_").to_lower()) if token != null else &""


static func human_label(token: Variant) -> String:
	if token == null:
		return "Unbound"
	var t := String(token).strip_edges()
	if t == "":
		return "Unbound"
	if _HUMAN_LABELS.has(t):
		return ScreenWords.row("controls.key." + t.to_lower(), String(_HUMAN_LABELS[t]))
	var chord := pad_chord_parts(t)
	if not chord.is_empty():
		return "%s + %s" % [human_label(chord[0]), human_label(chord[1])]
	if t.begins_with("KEY_"):
		return t.substr(4).replace("_", " ")
	return t


# ---- InputMap registration ----

func register_defaults_to_input_map(deadzone: float = DEFAULT_DEADZONE) -> Dictionary:
	return _apply_bindings_to_input_map(-1, deadzone)


func apply_slot_to_input_map(slot: int, deadzone: float = -1.0) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot, "registered": 0}
	active_input_map_slot = slot
	var dz := deadzone if deadzone >= 0.0 else float(_slot_deadzones.get(slot, DEFAULT_DEADZONE))
	return _apply_bindings_to_input_map(slot, clampf(dz, 0.0, 0.5))


func _apply_bindings_to_input_map(slot: int, deadzone: float) -> Dictionary:
	if actions_ordered.is_empty():
		return {"ok": false, "error": "no actions loaded", "registered": 0}
	var dz := clampf(deadzone, 0.0, 0.5)
	var registered := 0
	var events_added := 0
	# Pad layers first: which chords exist, and which plain actions sit on a layer modifier (those fire on a tap
	# of the modifier, from PadLayers, so they get no InputMap pad event of their own here).
	var deferred: Dictionary = PadLayers.publish(self, slot)
	for rec: Dictionary in actions_ordered:
		var aid := String(rec["id"])
		var aname := StringName(aid)
		if not InputMap.has_action(aname):
			InputMap.add_action(aname, dz)
		else:
			InputMap.action_set_deadzone(aname, dz)
			InputMap.action_erase_events(aname)

		var eff := get_effective_binding(slot, aid) if slot >= 0 else {
			"keys": (rec["default_keys"] as Array).duplicate(),
			"gamepad": rec["gamepad"],
		}
		for kt_v in (eff["keys"] as Array):
			var ev := key_token_to_event(String(kt_v))
			if ev != null:
				InputMap.action_add_event(aname, ev)
				events_added += 1
		var gp_ev := gamepad_token_to_event(eff["gamepad"])
		if gp_ev != null and not deferred.has(aid):
			InputMap.action_add_event(aname, gp_ev)
			events_added += 1
		registered += 1
	_mirror_menu_pad_onto_ui(slot)
	PadLayers.ensure_router()
	return {"ok": true, "error": "", "registered": registered, "events_added": events_added}


## Godot's focus controls (Button, the hub's tabs, the interaction card's choices) answer the built-in ui_* actions,
## and this engine's defaults give ui_accept no gamepad button. Lane b-pad: the slot's own menu_confirm / menu_back
## gamepad bindings are mirrored onto ui_accept / ui_cancel (and the d-pad menu moves onto ui_up..ui_right where the
## engine lacks them), so A presses the focused control and B backs out on every page. Rebinding re-mirrors.
const UI_PAD_MIRROR := {
	"menu_confirm": &"ui_accept", "menu_back": &"ui_cancel",
	"menu_up": &"ui_up", "menu_down": &"ui_down", "menu_left": &"ui_left", "menu_right": &"ui_right",
}
var _ui_mirrored: Array = []   # [[ui_action, InputEvent], ...] added by the last mirror


func _mirror_menu_pad_onto_ui(slot: int) -> void:
	for pair: Array in _ui_mirrored:
		if InputMap.has_action(pair[0]) and InputMap.action_has_event(pair[0], pair[1]):
			InputMap.action_erase_event(pair[0], pair[1])
	_ui_mirrored.clear()
	for aid: String in UI_PAD_MIRROR.keys():
		var ui_act: StringName = UI_PAD_MIRROR[aid]
		if not actions_by_id.has(aid) or not InputMap.has_action(ui_act):
			continue
		var gp: Variant = get_effective_binding(slot, aid).get("gamepad", null) if slot >= 0 else actions_by_id[aid].get("gamepad", null)
		var ev := gamepad_token_to_event(gp)
		if ev == null or InputMap.action_has_event(ui_act, ev):
			continue
		InputMap.action_add_event(ui_act, ev)
		_ui_mirrored.append([ui_act, ev])


# ---- Per-slot binding queries & rebinding ----

func _ensure_slot(slot: int) -> void:
	if not _slot_bindings.has(slot):
		_slot_bindings[slot] = {}
	if not _slot_toggle_modes.has(slot):
		var modes: Dictionary = {}
		for aid: String in toggleable_hold_actions:
			modes[aid] = false
		_slot_toggle_modes[slot] = modes
	if not _slot_toggle_active.has(slot):
		var active: Dictionary = {}
		for aid: String in toggleable_hold_actions:
			active[aid] = false
		_slot_toggle_active[slot] = active
	if not _slot_deadzones.has(slot):
		_slot_deadzones[slot] = DEFAULT_DEADZONE


func get_effective_binding(slot: int, action_id: String) -> Dictionary:
	if not actions_by_id.has(action_id):
		return {}
	var rec: Dictionary = actions_by_id[action_id]
	var keys: Array[String] = []
	for k_v in (rec["default_keys"] as Array):
		keys.append(String(k_v))
	var gp: Variant = rec["gamepad"]
	if is_valid_slot(slot) and _slot_bindings.has(slot):
		var sb: Dictionary = _slot_bindings[slot]
		if sb.has(action_id):
			var ov: Dictionary = sb[action_id]
			if ov.has("keys"):
				keys.clear()
				for k_v in (ov["keys"] as Array):
					keys.append(String(k_v))
			if ov.has("gamepad"):
				gp = ov["gamepad"]
	return {"keys": keys, "gamepad": gp}


func get_binding_display(slot: int, action_id: String) -> String:
	var eff := get_effective_binding(slot, action_id)
	if eff.is_empty():
		return ""
	var parts: Array[String] = []
	for k_v in (eff["keys"] as Array):
		parts.append(human_label(k_v))
	if eff["gamepad"] != null:
		parts.append("[%s]" % human_label(eff["gamepad"]))
	return " / ".join(parts) if not parts.is_empty() else "Unbound"


static func _contexts_overlap(ctx_a: Array, ctx_b: Array) -> bool:
	for c in ctx_a:
		if c in ctx_b:
			return true
	return false


func find_key_conflict(slot: int, action_id: String, key_tokens: Array) -> String:
	if not actions_by_id.has(action_id):
		return ""
	var target_ctx: Array = (actions_by_id[action_id] as Dictionary)["contexts"]
	for rec: Dictionary in actions_ordered:
		var other_id := String(rec["id"])
		if other_id == action_id:
			continue
		if not _contexts_overlap(target_ctx, rec["contexts"]):
			continue
		var eff := get_effective_binding(slot, other_id)
		var other_keys: Array = eff.get("keys", [])
		for kt_v in key_tokens:
			if String(kt_v) in other_keys:
				return other_id
	return ""


## The action `gamepad_token` would clash with for (slot, action_id) in a shared context, or "". Two clashes:
## the same token (plain or chord); and a layer modifier that is also held for a hold-mode action: a plain hold
## action on button M while some chord "M+..." exists, or a chord "M+..." while a hold action sits on M (a held
## modifier cannot also be a held action: its plain action fires on a tap).
func find_gamepad_conflict(slot: int, action_id: String, gamepad_token: Variant) -> String:
	if gamepad_token == null or String(gamepad_token).strip_edges() == "" or not actions_by_id.has(action_id):
		return ""
	var gp_s := String(gamepad_token).strip_edges()
	var target: Dictionary = actions_by_id[action_id]
	var target_ctx: Array = target["contexts"]
	var my_mod := ""
	var parts := pad_chord_parts(gp_s)
	if not parts.is_empty():
		my_mod = parts[0]
	var i_am_hold := String(target.get("mode", "press")) == "hold" and parts.is_empty()
	for rec: Dictionary in actions_ordered:
		var other_id := String(rec["id"])
		if other_id == action_id:
			continue
		if not _contexts_overlap(target_ctx, rec["contexts"]):
			continue
		var eff := get_effective_binding(slot, other_id)
		if eff.get("gamepad", null) == null:
			continue
		var other_s := String(eff["gamepad"]).strip_edges()
		if other_s == gp_s:
			return other_id
		var other_parts := pad_chord_parts(other_s)
		if my_mod != "" and other_s == my_mod and String(rec.get("mode", "press")) == "hold":
			return other_id
		if i_am_hold and not other_parts.is_empty() and other_parts[0] == gp_s:
			return other_id
	return ""


## Rebinds keyboard/mouse tokens for (slot, action_id). Enforces remappable flag and same-context conflict checks.
func rebind_keys(slot: int, action_id: String, key_tokens: Array, allow_swap: bool = false) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "code": "invalid_slot", "error": "invalid player slot %d" % slot}
	if not actions_by_id.has(action_id):
		return {"ok": false, "code": "unknown_action", "error": "unknown action '%s'" % action_id}
	var rec: Dictionary = actions_by_id[action_id]
	if not bool(rec["remappable"]):
		return {"ok": false, "code": "not_remappable", "error": "action '%s' is not remappable" % action_id}

	var clean_keys: Array[String] = []
	var seen := {}
	for kt_v in key_tokens:
		var kt := String(kt_v).strip_edges()
		if not is_valid_key_token(kt):
			return {"ok": false, "code": "invalid_token", "error": "invalid key/mouse token '%s'" % kt}
		if not seen.has(kt):
			seen[kt] = true
			clean_keys.append(kt)
	if clean_keys.is_empty():
		return {"ok": false, "code": "empty_keys", "error": "at least one valid key binding is required"}

	_ensure_slot(slot)
	var conflict_id := find_key_conflict(slot, action_id, clean_keys)
	if conflict_id != "":
		var conflict_def: Dictionary = actions_by_id[conflict_id]
		if not allow_swap:
			return {
				"ok": false,
				"code": "conflict",
				"conflict_action": conflict_id,
				"error": "Already bound to '%s' in same context" % String(conflict_def["label"]),
			}
		if not bool(conflict_def["remappable"]):
			return {
				"ok": false,
				"code": "conflict_locked",
				"conflict_action": conflict_id,
				"error": "Cannot swap with locked action '%s'" % String(conflict_def["label"]),
			}
		var prev_self := get_effective_binding(slot, action_id)
		var prev_other := get_effective_binding(slot, conflict_id)
		(_slot_bindings[slot] as Dictionary)[conflict_id] = {
			"keys": (prev_self["keys"] as Array).duplicate(),
			"gamepad": prev_other["gamepad"],
		}

	var cur := get_effective_binding(slot, action_id)
	(_slot_bindings[slot] as Dictionary)[action_id] = {
		"keys": clean_keys,
		"gamepad": cur["gamepad"],
	}
	if slot == active_input_map_slot:
		apply_slot_to_input_map(slot)
	return {"ok": true, "code": "", "error": "", "slot": slot, "action_id": action_id, "keys": clean_keys, "swapped_with": conflict_id}


## Rebinds gamepad token for (slot, action_id). Pass null or "" to unbind gamepad.
func rebind_gamepad(slot: int, action_id: String, gamepad_token: Variant, allow_swap: bool = false) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "code": "invalid_slot", "error": "invalid player slot %d" % slot}
	if not actions_by_id.has(action_id):
		return {"ok": false, "code": "unknown_action", "error": "unknown action '%s'" % action_id}
	var rec: Dictionary = actions_by_id[action_id]
	if not bool(rec["remappable"]):
		return {"ok": false, "code": "not_remappable", "error": "action '%s' is not remappable" % action_id}
	if not is_valid_gamepad_token(gamepad_token):
		return {"ok": false, "code": "invalid_token", "error": "invalid gamepad token '%s'" % str(gamepad_token)}

	var gp_val: Variant = String(gamepad_token).strip_edges() if gamepad_token != null and String(gamepad_token).strip_edges() != "" else null
	_ensure_slot(slot)
	var conflict_id := find_gamepad_conflict(slot, action_id, gp_val)
	if conflict_id != "":
		var conflict_def: Dictionary = actions_by_id[conflict_id]
		if not allow_swap:
			return {
				"ok": false,
				"code": "conflict",
				"conflict_action": conflict_id,
				"error": "Gamepad button already bound to '%s' in same context" % String(conflict_def["label"]),
			}
		if not bool(conflict_def["remappable"]):
			return {
				"ok": false,
				"code": "conflict_locked",
				"conflict_action": conflict_id,
				"error": "Cannot swap with locked action '%s'" % String(conflict_def["label"]),
			}
		var prev_self := get_effective_binding(slot, action_id)
		var prev_other := get_effective_binding(slot, conflict_id)
		(_slot_bindings[slot] as Dictionary)[conflict_id] = {
			"keys": (prev_other["keys"] as Array).duplicate(),
			"gamepad": prev_self["gamepad"],
		}

	var cur := get_effective_binding(slot, action_id)
	(_slot_bindings[slot] as Dictionary)[action_id] = {
		"keys": (cur["keys"] as Array).duplicate(),
		"gamepad": gp_val,
	}
	if slot == active_input_map_slot:
		apply_slot_to_input_map(slot)
	return {"ok": true, "code": "", "error": "", "slot": slot, "action_id": action_id, "gamepad": gp_val, "swapped_with": conflict_id}


func reset_action(slot: int, action_id: String) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	if not actions_by_id.has(action_id):
		return {"ok": false, "error": "unknown action '%s'" % action_id}
	if _slot_bindings.has(slot):
		(_slot_bindings[slot] as Dictionary).erase(action_id)
	if slot == active_input_map_slot:
		apply_slot_to_input_map(slot)
	return {"ok": true, "error": ""}


func reset_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	_slot_bindings[slot] = {}
	clear_slot_toggles(slot)
	if slot == active_input_map_slot:
		apply_slot_to_input_map(slot)
	return {"ok": true, "error": ""}


# ---- Per-slot Hold-vs-Toggle tracking (6 toggleable hold actions: sprint, crouch, attack, block, yield, spell_radial) ----

func set_hold_toggle_mode(slot: int, action_id: String, use_toggle: bool) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	if not (action_id in toggleable_hold_actions):
		return {"ok": false, "error": "action '%s' does not support hold-vs-toggle mode" % action_id}
	_ensure_slot(slot)
	(_slot_toggle_modes[slot] as Dictionary)[action_id] = use_toggle
	(_slot_toggle_active[slot] as Dictionary)[action_id] = false
	return {"ok": true, "error": "", "slot": slot, "action_id": action_id, "toggle_mode": use_toggle}


func is_toggle_mode(slot: int, action_id: String) -> bool:
	if not is_valid_slot(slot) or not _slot_toggle_modes.has(slot):
		return false
	return bool((_slot_toggle_modes[slot] as Dictionary).get(action_id, false))


## Processes a logical press of a hold/toggleable action for `slot`, returning the resulting active state.
func on_action_press(slot: int, action_id: String) -> bool:
	if not is_valid_slot(slot) or not actions_by_id.has(action_id):
		return false
	_ensure_slot(slot)
	var active_map: Dictionary = _slot_toggle_active[slot]
	if action_id in toggleable_hold_actions and is_toggle_mode(slot, action_id):
		var next_state := not bool(active_map.get(action_id, false))
		active_map[action_id] = next_state
		return next_state
	active_map[action_id] = true
	return true


## Processes a logical release of a hold/toggleable action for `slot`, returning the resulting active state.
func on_action_release(slot: int, action_id: String) -> bool:
	if not is_valid_slot(slot) or not actions_by_id.has(action_id):
		return false
	_ensure_slot(slot)
	var active_map: Dictionary = _slot_toggle_active[slot]
	if action_id in toggleable_hold_actions and is_toggle_mode(slot, action_id):
		return bool(active_map.get(action_id, false))
	active_map[action_id] = false
	return false


func is_action_active(slot: int, action_id: String) -> bool:
	if not is_valid_slot(slot) or not _slot_toggle_active.has(slot):
		return false
	return bool((_slot_toggle_active[slot] as Dictionary).get(action_id, false))


func clear_slot_toggles(slot: int) -> void:
	if not is_valid_slot(slot):
		return
	_ensure_slot(slot)
	var active_map: Dictionary = _slot_toggle_active[slot]
	for aid: String in active_map.keys():
		active_map[aid] = false


## Synchronises per-slot hold-vs-toggle modes and gamepad deadzone from ClientPrefsStore.
func sync_from_client_prefs(slot: int, prefs_store: Object) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	if prefs_store == null or not prefs_store.has_method(&"get_pref"):
		return {"ok": false, "error": "invalid ClientPrefsStore reference"}
	_ensure_slot(slot)
	var synced := 0
	for aid: String in toggleable_hold_actions:
		var pref_key := "input.toggle_" + aid
		var val: Variant = prefs_store.call(&"get_pref", slot, pref_key)
		if val is bool:
			(_slot_toggle_modes[slot] as Dictionary)[aid] = bool(val)
			synced += 1
	var dz_v: Variant = prefs_store.call(&"get_pref", slot, "input.gamepad_deadzone")
	if (dz_v is float or dz_v is int) and not (dz_v is bool):
		_slot_deadzones[slot] = clampf(float(dz_v), 0.0, 0.5)
	if slot == active_input_map_slot:
		apply_slot_to_input_map(slot)
	return {"ok": true, "error": "", "synced_toggle_actions": synced, "deadzone": float(_slot_deadzones[slot])}


# ---- Per-slot persistence outside world saves (user://bindings_<slot>.cfg) ----

## 2: pad layers (chord tokens; [meta] pad_layout = 2). Files without it are read as described in load_slot.
const PAD_LAYOUT_VERSION := 2
## Pad defaults that pad layers moved (actions.json before layout 2). A pre-layers file holding exactly one of these
## held it only because the player rebound that action's key; it reads as "no pad choice".
const PAD_DEFAULTS_BEFORE_LAYERS := {
	"call_horse": "JOY_BUTTON_TOUCHPAD", "toggle_view": "JOY_BUTTON_MISC1",   # theme-lint: ok (action ids, data/input/actions.json)
}

func bindings_path(slot: int) -> String:
	var base := storage_dir
	if base.ends_with("://"):
		return "%sbindings_%d.cfg" % [base, slot]
	return base.path_join("bindings_%d.cfg" % slot)


func save_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	_ensure_slot(slot)
	var p := bindings_path(slot)
	var abs_p := ProjectSettings.globalize_path(p) if (p.begins_with("user://") or p.begins_with("res://")) else p
	var parent := abs_p.get_base_dir()
	if parent != "" and not DirAccess.dir_exists_absolute(parent):
		DirAccess.make_dir_recursive_absolute(parent)
	var cf := ConfigFile.new()
	cf.set_value("meta", "pad_layout", PAD_LAYOUT_VERSION)
	var sb: Dictionary = _slot_bindings[slot]
	var keys := sb.keys()
	keys.sort()
	for aid_v in keys:
		var aid := String(aid_v)
		var rec: Dictionary = sb[aid]
		cf.set_value("keys", aid, rec.get("keys", []))
		cf.set_value("gamepad", aid, rec.get("gamepad", "") if rec.get("gamepad", null) != null else "")
	var err := cf.save(p)
	if err != OK:
		return {"ok": false, "error": "cannot save bindings to %s (err=%d)" % [p, err]}
	return {"ok": true, "error": "", "path": p}


func load_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	_ensure_slot(slot)
	var p := bindings_path(slot)
	var cf := ConfigFile.new()
	if cf.load(p) != OK:
		return {"ok": true, "loaded": false, "path": p, "error": ""}
	# Load saved overrides atomically into a candidate map so mutually swapped pairs
	# (e.g. jump <-> move_forward) never false-conflict with each other during sequential load.
	var staged: Dictionary = {}
	var loaded := 0
	# Files from before pad layers (no [meta] pad_layout) wrote every overridden action's pad token, even when the
	# player only moved its key: "" (then unbound by default) or the old default. Those carry no pad choice, so the
	# action keeps today's default; any other token is the player's own and is kept.
	var pre_layers := int(cf.get_value("meta", "pad_layout", 1)) < PAD_LAYOUT_VERSION
	if cf.has_section("keys"):
		for aid: String in cf.get_section_keys("keys"):
			if not actions_by_id.has(aid) or not bool((actions_by_id[aid] as Dictionary)["remappable"]):
				continue
			var kv: Variant = cf.get_value("keys", aid, [])
			if not (kv is Array):
				continue
			var clean_keys: Array[String] = []
			var seen := {}
			var valid_all := true
			for kt_v in (kv as Array):
				var kt := String(kt_v).strip_edges()
				if not is_valid_key_token(kt):
					valid_all = false
					break
				if not seen.has(kt):
					seen[kt] = true
					clean_keys.append(kt)
			# An empty list is kept: the player unbound the keys (a clash answered "Replace" on the Controls page).
			if valid_all and (not clean_keys.is_empty() or (kv as Array).is_empty()):
				var cur := get_effective_binding(slot, aid)
				staged[aid] = {"keys": clean_keys, "gamepad": cur["gamepad"]}
				loaded += 1
	if cf.has_section("gamepad"):
		for aid: String in cf.get_section_keys("gamepad"):
			if not actions_by_id.has(aid) or not bool((actions_by_id[aid] as Dictionary)["remappable"]):
				continue
			var gv: Variant = cf.get_value("gamepad", aid, "")
			if not is_valid_gamepad_token(gv):
				continue
			if pre_layers and (gv == null or String(gv).strip_edges() == ""
					or String(gv).strip_edges() == String(PAD_DEFAULTS_BEFORE_LAYERS.get(aid, "-"))):
				continue
			var gp_val: Variant = String(gv).strip_edges() if gv != null and String(gv).strip_edges() != "" else null
			if staged.has(aid):
				(staged[aid] as Dictionary)["gamepad"] = gp_val
			else:
				var cur := get_effective_binding(slot, aid)
				staged[aid] = {"keys": (cur["keys"] as Array).duplicate(), "gamepad": gp_val}
				loaded += 1

	var sb: Dictionary = _slot_bindings[slot]
	for aid: String in staged.keys():
		sb[aid] = staged[aid]
	_defaults_give_way(slot, staged)
	if slot == active_input_map_slot:
		apply_slot_to_input_map(slot)
	return {"ok": true, "loaded": true, "count": loaded, "path": p, "error": ""}


## A saved file may hold a key that has since become the default of another action (photo mode's, say). The player's
## choice stands: an action the file does not mention gives up the default it would clash with. (The Controls page
## never saves a clash, so a clash here can only come from a default that is newer than the file.)
func _defaults_give_way(slot: int, staged: Dictionary) -> void:
	var sb: Dictionary = _slot_bindings[slot]
	for rec: Dictionary in actions_ordered:
		var aid := String(rec["id"])
		if staged.has(aid) or sb.has(aid) or not bool(rec["remappable"]):
			continue
		var keys: Array[String] = []
		for k_v in (rec["default_keys"] as Array):
			keys.append(String(k_v))
		var kept := keys.duplicate()
		var gp: Variant = rec["gamepad"]
		for other: String in staged.keys():
			if not _contexts_overlap(rec["contexts"], (actions_by_id[other] as Dictionary)["contexts"]):
				continue
			for k_v in ((staged[other] as Dictionary)["keys"] as Array):
				kept.erase(String(k_v))
			var og: Variant = (staged[other] as Dictionary)["gamepad"]
			if gp != null and og != null and String(og) == String(gp):
				gp = null
		if kept != keys or (gp == null) != (rec["gamepad"] == null):
			sb[aid] = {"keys": kept, "gamepad": gp}


func slot_snapshot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {}
	_ensure_slot(slot)
	var bindings_out: Dictionary = {}
	for rec: Dictionary in actions_ordered:
		var aid := String(rec["id"])
		bindings_out[aid] = get_effective_binding(slot, aid)
	return {
		"slot": slot,
		"deadzone": float(_slot_deadzones.get(slot, DEFAULT_DEADZONE)),
		"toggle_modes": (_slot_toggle_modes[slot] as Dictionary).duplicate(true),
		"toggle_active": (_slot_toggle_active[slot] as Dictionary).duplicate(true),
		"bindings": bindings_out,
	}


# ---- Controls page helpers (Settings > Controls remapping; docs/cloud/t/CONTROLS_REMAP.md) ----
# Appended for the remapping page: exact key lists (a clash answered "Replace" may leave an action with no key),
# clash resolution by taking a binding off the other action, per-row default test, and the left-hand presets in
# data/input/presets/*.json (format realm-input-preset/1).

const PRESETS_REL_DIR := "input/presets"
const PRESET_FORMAT := "realm-input-preset/1"
## Pad buttons a player may hold as a layer while pressing another to record a chord ("LB+X"; the layers of
## docs/CONTROLS.md). The chord is only kept when the gamepad token grammar accepts it (is_valid_gamepad_token);
## otherwise the second button binds alone. Pressed and let go alone, a layer button binds itself.
const PAD_CHORD_LAYERS := ["JOY_BUTTON_LEFT_SHOULDER", "JOY_BUTTON_RIGHT_SHOULDER", "JOY_BUTTON_BACK"]


## Sets the keyboard/mouse list of (slot, action_id) exactly; an empty list unbinds the keys. No clash check: the
## caller resolves clashes first (rebind_keys_replace / rebind_keys with allow_swap).
func set_keys_exact(slot: int, action_id: String, key_tokens: Array, apply_now: bool = true) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "code": "invalid_slot", "error": "invalid player slot %d" % slot}
	if not actions_by_id.has(action_id):
		return {"ok": false, "code": "unknown_action", "error": "unknown action '%s'" % action_id}
	if not bool((actions_by_id[action_id] as Dictionary)["remappable"]):
		return {"ok": false, "code": "not_remappable", "error": "action '%s' is not remappable" % action_id}
	var clean: Array[String] = []
	for kt_v in key_tokens:
		var kt := String(kt_v).strip_edges()
		if not is_valid_key_token(kt):
			return {"ok": false, "code": "invalid_token", "error": "invalid key/mouse token '%s'" % kt}
		if not (kt in clean):
			clean.append(kt)
	_ensure_slot(slot)
	var cur := get_effective_binding(slot, action_id)
	(_slot_bindings[slot] as Dictionary)[action_id] = {"keys": clean, "gamepad": cur["gamepad"]}
	if apply_now and slot == active_input_map_slot:
		apply_slot_to_input_map(slot)
	return {"ok": true, "code": "", "error": "", "keys": clean}


## The "Replace" answer to a clash: every same-context action holding one of `key_tokens` loses it (and may be left
## with no key), then (slot, action_id) takes exactly `key_tokens`. Fails without change when a holder is locked.
func rebind_keys_replace(slot: int, action_id: String, key_tokens: Array) -> Dictionary:
	if not is_valid_slot(slot) or not actions_by_id.has(action_id):
		return {"ok": false, "code": "unknown_action", "error": "unknown action '%s'" % action_id}
	var taken: Array[String] = []
	for kt_v in key_tokens:
		var kt := String(kt_v).strip_edges()
		for _guard in actions_ordered.size():
			var other := find_key_conflict(slot, action_id, [kt])
			if other == "":
				break
			if not bool((actions_by_id[other] as Dictionary)["remappable"]):
				return {"ok": false, "code": "conflict_locked", "conflict_action": other,
					"error": "Cannot take a key from locked action '%s'" % String((actions_by_id[other] as Dictionary)["label"])}
			var left: Array = []
			for k_v in (get_effective_binding(slot, other)["keys"] as Array):
				if String(k_v) != kt:
					left.append(String(k_v))
			set_keys_exact(slot, other, left, false)
			if not (other in taken):
				taken.append(other)
	var res := set_keys_exact(slot, action_id, key_tokens, true)
	res["replaced"] = taken
	return res


## Two keys per action: the key list's first entry is the first key (prompts name it), its second the second key.
## A list always starts at the first key: with no first key, a second one becomes the first.
const KEYS_PER_ACTION := 2


## The key token in key slot `index` (0 first, 1 second) of (slot, action_id), "" when there is none.
func key_in_slot(slot: int, action_id: String, index: int) -> String:
	var keys: Array = get_effective_binding(slot, action_id).get("keys", [])
	return String(keys[index]) if index >= 0 and index < keys.size() else ""


## Puts `token` in key slot `index` of (slot, action_id) and keeps the action's other keys. A token the action already
## has in its other slot trades places. A clash with another action (either of its keys) is answered by `on_clash`:
##   ""         refused with code "conflict" (or "conflict_locked") and the other action's id; nothing changes
##   "swap"     the other action takes the key this slot had, in the place it lost ("nothing_to_swap" when none)
##   "replace"  the other action loses the key (its second key, if any, becomes its first)
func set_key_slot(slot: int, action_id: String, index: int, token: String, on_clash: String = "") -> Dictionary:
	if index < 0 or index >= KEYS_PER_ACTION:
		return {"ok": false, "code": "invalid_key_slot", "error": "no key slot %d" % index}
	if not is_valid_slot(slot):
		return {"ok": false, "code": "invalid_slot", "error": "invalid player slot %d" % slot}
	if not actions_by_id.has(action_id):
		return {"ok": false, "code": "unknown_action", "error": "unknown action '%s'" % action_id}
	if not bool((actions_by_id[action_id] as Dictionary)["remappable"]):
		return {"ok": false, "code": "not_remappable", "error": "action '%s' is not remappable" % action_id}
	var tok := token.strip_edges()
	if not is_valid_key_token(tok):
		return {"ok": false, "code": "invalid_token", "error": "invalid key/mouse token '%s'" % tok}
	var keys: Array = (get_effective_binding(slot, action_id)["keys"] as Array).duplicate()
	var at := mini(index, keys.size())
	var old := String(keys[at]) if at < keys.size() else ""
	var had := keys.find(tok)
	if had >= 0:
		if at < keys.size():
			keys[had] = old
			keys[at] = tok
		return set_keys_exact(slot, action_id, keys)
	var other := find_key_conflict(slot, action_id, [tok])
	var swapped := ""
	if other != "":
		var other_def: Dictionary = actions_by_id[other]
		if not bool(other_def["remappable"]):
			return {"ok": false, "code": "conflict_locked", "conflict_action": other,
				"error": "'%s' is locked" % String(other_def["label"])}
		match on_clash:
			"swap":
				if old == "":
					return {"ok": false, "code": "nothing_to_swap", "conflict_action": other, "error": "this key slot is empty"}
				var theirs: Array = (get_effective_binding(slot, other)["keys"] as Array).duplicate()
				theirs[theirs.find(tok)] = old
				set_keys_exact(slot, other, theirs, false)
				swapped = other
			"replace":
				pass
			_:
				return {"ok": false, "code": "conflict", "conflict_action": other,
					"error": "Already bound to '%s' in same context" % String(other_def["label"])}
	if at < keys.size():
		keys[at] = tok
	else:
		keys.append(tok)
	var res := {}
	if on_clash == "replace":
		res = rebind_keys_replace(slot, action_id, keys)
	else:
		res = set_keys_exact(slot, action_id, keys)
	res["swapped_with"] = swapped
	return res


## Takes the second key (and any after it) off (slot, action_id); the first stays.
func clear_second_key(slot: int, action_id: String) -> Dictionary:
	var keys: Array = get_effective_binding(slot, action_id).get("keys", [])
	return set_keys_exact(slot, action_id, keys.slice(0, 1))


## The "Replace" answer for a pad clash: the other same-context action loses its pad binding.
func rebind_gamepad_replace(slot: int, action_id: String, gamepad_token: Variant) -> Dictionary:
	if not is_valid_slot(slot) or not actions_by_id.has(action_id):
		return {"ok": false, "code": "unknown_action", "error": "unknown action '%s'" % action_id}
	var taken: Array[String] = []
	for _guard in actions_ordered.size():
		var other := find_gamepad_conflict(slot, action_id, gamepad_token)
		if other == "":
			break
		if not bool((actions_by_id[other] as Dictionary)["remappable"]):
			return {"ok": false, "code": "conflict_locked", "conflict_action": other,
				"error": "Cannot take a button from locked action '%s'" % String((actions_by_id[other] as Dictionary)["label"])}
		_ensure_slot(slot)
		var o_cur := get_effective_binding(slot, other)
		(_slot_bindings[slot] as Dictionary)[other] = {"keys": (o_cur["keys"] as Array).duplicate(), "gamepad": null}
		taken.append(other)
	var res := rebind_gamepad(slot, action_id, gamepad_token, false)
	res["replaced"] = taken
	return res


## True when (slot, action_id) has its data defaults on both keys and pad.
func is_default_binding(slot: int, action_id: String) -> bool:
	if not actions_by_id.has(action_id):
		return true
	var rec: Dictionary = actions_by_id[action_id]
	var eff := get_effective_binding(slot, action_id)
	var dk: Array = []
	for k_v in (rec["default_keys"] as Array):
		dk.append(String(k_v))
	var ek: Array = []
	for k_v in (eff["keys"] as Array):
		ek.append(String(k_v))
	return dk == ek and str(rec["gamepad"]) == str(eff["gamepad"])


## The key-capture token for a pad button pressed while `layer` (a PAD_CHORD_LAYERS token, or "") is held: the chord
## "LAYER+BUTTON" when the gamepad grammar accepts it, else the button alone.
static func pad_capture_token(layer: String, button_token: String) -> String:
	if layer != "" and layer != button_token:
		var chord := "%s+%s" % [layer, button_token]
		if is_valid_gamepad_token(chord):
			return chord
	return button_token


## Preset ids (file stems) in data/input/presets/, sorted.
static func preset_ids() -> PackedStringArray:
	var out := PackedStringArray()
	var d := DataRoot.path(PRESETS_REL_DIR)
	if not DirAccess.dir_exists_absolute(d):
		return out
	for f: String in DirAccess.get_files_at(d):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


static func load_preset(preset_id: String) -> Dictionary:
	var v: Variant = DataRoot.load_json("%s/%s.json" % [PRESETS_REL_DIR, preset_id])
	return (v as Dictionary) if v is Dictionary else {}


## Every fault in a preset against this binder's actions: wrong format, unknown or locked action, bad token, and any
## two actions whose contexts overlap ending up on the same key or pad button (defaults filled in for the actions the
## preset leaves alone). Empty when the preset is sound.
func validate_preset(preset: Dictionary) -> PackedStringArray:
	var errs := PackedStringArray()
	if String(preset.get("format", "")) != PRESET_FORMAT:
		errs.append("format is '%s', want '%s'" % [String(preset.get("format", "")), PRESET_FORMAT])
	var pk: Dictionary = preset.get("keys", {}) if preset.get("keys") is Dictionary else {}
	var pg: Dictionary = preset.get("gamepad", {}) if preset.get("gamepad") is Dictionary else {}
	if pk.is_empty() and pg.is_empty():
		errs.append("preset binds nothing")
	for sect: Dictionary in [pk, pg]:
		for aid_v in sect.keys():
			var aid := String(aid_v)
			if not actions_by_id.has(aid):
				errs.append("unknown action '%s'" % aid)
			elif not bool((actions_by_id[aid] as Dictionary)["remappable"]):
				errs.append("locked action '%s' cannot be in a preset" % aid)
	for aid_v in pk.keys():
		if not (pk[aid_v] is Array):
			errs.append("keys of '%s' must be a list" % String(aid_v))
			continue
		for t in (pk[aid_v] as Array):
			if not is_valid_key_token(String(t)):
				errs.append("bad key token '%s' on '%s'" % [String(t), String(aid_v)])
	for aid_v in pg.keys():
		if not is_valid_gamepad_token(pg[aid_v]):
			errs.append("bad pad token '%s' on '%s'" % [str(pg[aid_v]), String(aid_v)])
	if not errs.is_empty():
		return errs
	var eff := {}
	for rec: Dictionary in actions_ordered:
		var aid := String(rec["id"])
		var keys: Array = (pk[aid] as Array).duplicate() if pk.has(aid) else (rec["default_keys"] as Array).duplicate()
		var gp: Variant = pg[aid] if pg.has(aid) else rec["gamepad"]
		eff[aid] = {"keys": keys, "gamepad": gp, "contexts": rec["contexts"]}
	for i in actions_ordered.size():
		var a := String(actions_ordered[i]["id"])
		for j in range(i + 1, actions_ordered.size()):
			var b := String(actions_ordered[j]["id"])
			if not _contexts_overlap(eff[a]["contexts"], eff[b]["contexts"]):
				continue
			if not (pk.has(a) or pk.has(b) or pg.has(a) or pg.has(b)):
				continue    # two untouched defaults: actions.json's own lint answers for those
			for k in (eff[a]["keys"] as Array):
				if String(k) in (eff[b]["keys"] as Array):
					errs.append("key %s on both '%s' and '%s'" % [String(k), a, b])
			var ga: Variant = eff[a]["gamepad"]
			if ga != null and String(ga) != "" and str(ga) == str(eff[b]["gamepad"]):
				errs.append("pad %s on both '%s' and '%s'" % [String(ga), a, b])
	return errs


## Applies a preset to `slot`: the slot goes back to defaults, then takes the preset's keys and pad buttons. Refused
## (nothing changes) when validate_preset finds a fault.
func apply_preset(slot: int, preset: Dictionary) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid player slot %d" % slot}
	var errs := validate_preset(preset)
	if not errs.is_empty():
		return {"ok": false, "error": "; ".join(errs), "errors": errs}
	_ensure_slot(slot)
	_slot_bindings[slot] = {}
	var pk: Dictionary = preset.get("keys", {}) if preset.get("keys") is Dictionary else {}
	var pg: Dictionary = preset.get("gamepad", {}) if preset.get("gamepad") is Dictionary else {}
	for rec: Dictionary in actions_ordered:
		var aid := String(rec["id"])
		if not (pk.has(aid) or pg.has(aid)):
			continue
		var cur := get_effective_binding(slot, aid)
		var keys: Array[String] = []
		for k in ((pk[aid] as Array) if pk.has(aid) else (cur["keys"] as Array)):
			keys.append(String(k))
		var gp: Variant = pg[aid] if pg.has(aid) else cur["gamepad"]
		if gp != null and String(gp).strip_edges() == "":
			gp = null
		(_slot_bindings[slot] as Dictionary)[aid] = {"keys": keys, "gamepad": gp}
	if slot == active_input_map_slot:
		apply_slot_to_input_map(slot)
	return {"ok": true, "error": "", "id": String(preset.get("id", ""))}
