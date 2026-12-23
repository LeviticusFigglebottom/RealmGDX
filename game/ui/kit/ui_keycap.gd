extends Control
## One key cap, drawn in `hud_iron` (docs/UI_STYLE.md §6): the iron key-cap nine-slice with the key's name on it,
## or a small drawn mouse with the pressed button lit. Shared by the controls help, the interact prompt and any
## screen that names a key (P5's creator may reuse it; docs/prod/ui/README.md lists the shared kit).
##
## Key text is never written in code: `action_caps(action)` reads the InputMap (what the player's remap left there),
## so a key moved in Settings (or by another lane, such as touch-cast moving to Caps Lock) shows its new name.
## Stateless apart from its own key; no player singletons.

const _Art := preload("res://ui/kit/ui_art.gd")
const _Metrics := preload("res://ui/kit/ui_metrics.gd")
const _SkinLib := preload("res://ui/ui_skin.gd")

## Mouse buttons are drawn, not written ("@mouse_left" etc.). Indices are Godot's MouseButton values.
const MOUSE_TOKENS := {1: "@mouse_left", 2: "@mouse_right", 3: "@mouse_middle", 4: "@wheel", 5: "@wheel", 8: "Mouse 4", 9: "Mouse 5"}
## Readable names for keys whose engine names are terse.
const KEYCAP_WORDS := {
	"Escape": "Esc", "QuoteLeft": "`", "Apostrophe": "'", "Semicolon": ";", "BracketLeft": "[", "BracketRight": "]",
	"Comma": ",", "Period": ".", "CapsLock": "Caps Lock", "Minus": "-", "Equal": "=", "Slash": "/", "BackSlash": "\\", "PageUp": "Pg Up", "PageDown": "Pg Down",
	"Up": "↑", "Down": "↓", "Left": "←", "Right": "→", "Ctrl": "Ctrl", "Shift": "Shift", "Alt": "Alt",
	"Space": "Space", "Enter": "Enter", "Tab": "Tab", "Backspace": "Backspace",
}
## Gamepad button and axis names (Xbox layout; Godot's JoyButton / JoyAxis indices).
const PAD_BUTTONS := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 6: "Start", 7: "L-Stick", 8: "R-Stick", 9: "LB",
	10: "RB", 11: "D-Pad ↑", 12: "D-Pad ↓", 13: "D-Pad ←", 14: "D-Pad →", 5: "Guide", 15: "Share", 16: "P1", 17: "P2",
	18: "P3", 19: "P4", 20: "Touchpad"}
const PAD_AXES := {4: "LT", 5: "RT", 0: "L-Stick", 1: "L-Stick", 2: "R-Stick", 3: "R-Stick"}

var key: String = ""
var _s: float = 1.0
var _ink: Color = Color("#f2e8d2")
var _gilt: Color = Color("#e6c486")
var _font: Font
var _cap: StyleBox
var _base_du: float = 15.0


func _init(p_key: String = "", p_scale: float = 1.0, p_font_du: float = 15.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	rotation = 0.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_base_du = p_font_du
	_font = _SkinLib.load_font(_Art.FONT_LABEL)
	if _font == null:
		_font = ThemeDB.fallback_font
	key = p_key
	apply(p_scale, _ink)


func apply(s: float, ink: Color) -> void:
	_s = s
	_ink = ink
	_cap = _Art.slice("hud_iron/keycap", {scale = s})
	_resize()


func set_key(k: String) -> void:
	if k == key:
		return
	key = k
	_resize()


func _font_px() -> int:
	return _Metrics.font(_base_du, _s, _Metrics.FLOOR_HUD_NUMBER)


func _is_mouse() -> bool:
	return key.begins_with("@")


func _resize() -> void:
	var h := maxf(22.0, float(_font_px()) + 9.0)
	var w := h
	if _is_mouse():
		w = h * (1.45 if key == "@mouse" else 1.1)
	elif key != "":
		var tw := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_px()).x
		w = maxf(h, tw + 18.0 * _s)
	custom_minimum_size = Vector2(ceilf(w), ceilf(h))
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	if key == "":
		return
	_cap.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
	if _is_mouse():
		_draw_mouse()
		return
	var fs := _font_px()
	var tsz := _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var base := Vector2((size.x - tsz.x) * 0.5, (size.y - 3.0 * _s) * 0.5 + _font.get_ascent(fs) * 0.5 - _font.get_descent(fs) * 0.5)
	draw_string(_font, base.round(), key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _ink)


## A small mouse: an outlined body split at the top; the named button (or the wheel) lit in gilt, half as wide as the
## mouse and as high as its half, so left and right are told apart at a glance. "@mouse" is the mouse itself, moved.
func _draw_mouse() -> void:
	var h := size.y * 0.74
	var w := h * 0.8
	var o := Vector2((size.x - w) * 0.5, (size.y - h) * 0.5 - 1.0)
	var body := Rect2(o, Vector2(w, h))
	var split_y := o.y + h * 0.52
	var mid_x := o.x + w * 0.5
	var lit := Color(_gilt.r, _gilt.g, _gilt.b, 0.95)
	match key:
		"@mouse_left":
			draw_rect(Rect2(o + Vector2(1, 1), Vector2(w * 0.5 - 1.0, split_y - o.y - 1.0)), lit)
		"@mouse_right":
			draw_rect(Rect2(Vector2(mid_x, o.y + 1.0), Vector2(w * 0.5 - 1.0, split_y - o.y - 1.0)), lit)
		"@mouse_middle", "@wheel":
			draw_rect(Rect2(Vector2(mid_x - 1.5, o.y + 2.0), Vector2(3.0, split_y - o.y - 4.0)), lit)
	draw_rect(body, _ink, false, 1.2)
	if key == "@mouse":
		draw_line(Vector2(mid_x, o.y + 2.0), Vector2(mid_x, o.y + h * 0.35), _ink, 1.6)
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(mid_x + side * (w * 0.5 + 4.0), o.y + h * 0.5)
			draw_polyline(PackedVector2Array([tip + Vector2(-side * 2.5, -3.0), tip, tip + Vector2(-side * 2.5, 3.0)]), lit, 1.4)
		return
	draw_line(Vector2(o.x, split_y), Vector2(o.x + w, split_y), _ink, 1.2)
	draw_line(Vector2(mid_x, o.y), Vector2(mid_x, split_y), _ink, 1.2)


# ------------------------------------------------------------------ key names from the input map

## The cap texts for an action as bound now: keyboard/mouse caps, or the gamepad's when `pad` is true.
## Empty when the action is missing or unbound for that device.
## On a pad, a layered binding (PadLayers: a chord, or the tap of a layer modifier) is named from the binder's table
## ("LB + X", "LB"), and a plain button a held layer took away for the moment keeps its name.
static func action_caps(action: StringName, pad: bool = false, max_caps: int = 1) -> PackedStringArray:
	var out := PackedStringArray()
	if not InputMap.has_action(action):
		return out
	if pad and PadLayers.is_layered(action):
		var lt := pad_token_text(PadLayers.pad_token(action))
		if lt != "":
			out.append(lt)
		return out
	var evs: Array = InputMap.action_get_events(action)
	if pad:
		evs.append_array(PadLayers.displaced_events(action))
	for ev: InputEvent in evs:
		var t := event_text(ev, pad)
		if t != "" and not out.has(t):
			out.append(t)
		if out.size() >= max_caps:
			break
	return out


## One event's cap text for the device asked; "" for an event of the other device.
static func event_text(ev: InputEvent, pad: bool = false) -> String:
	if pad:
		if ev is InputEventJoypadButton:
			return String(PAD_BUTTONS.get(int((ev as InputEventJoypadButton).button_index), ""))
		if ev is InputEventJoypadMotion:
			return String(PAD_AXES.get(int((ev as InputEventJoypadMotion).axis), ""))
		return ""
	if ev is InputEventKey:
		var k := ev as InputEventKey
		var code := k.physical_keycode if int(k.physical_keycode) != 0 else k.keycode
		var txt := OS.get_keycode_string(code)
		txt = String(KEYCAP_WORDS.get(txt, txt))
		# A chord (a developer shortcut such as Ctrl+F1) names its held modifiers first.
		for m: Array in [[k.meta_pressed, "Meta"], [k.alt_pressed, "Alt"], [k.shift_pressed, "Shift"], [k.ctrl_pressed, "Ctrl"]]:
			if bool(m[0]) and txt != m[1]:
				txt = "%s+%s" % [m[1], txt]
		return txt
	if ev is InputEventMouseButton:
		return String(MOUSE_TOKENS.get(int((ev as InputEventMouseButton).button_index), ""))
	return ""


## The cap text of a pad token from data/input/actions.json: "A", "RT", or a chord "LB + X" (a stick direction in a
## chord is named with its arrow: "RB + R-Stick ↑").
static func pad_token_text(token: String) -> String:
	var t := token.strip_edges()
	if t == "":
		return ""
	var parts := InputBinder.pad_chord_parts(t)
	if not parts.is_empty():
		var m := pad_token_text(parts[0])
		var b := pad_token_text(parts[1])
		var bev := InputBinder.gamepad_token_to_event(parts[1])
		if bev is InputEventJoypadMotion and int((bev as InputEventJoypadMotion).axis) <= 3:
			var mv := bev as InputEventJoypadMotion
			var arrow := ("←" if mv.axis_value < 0.0 else "→") if int(mv.axis) in [0, 2] else ("↑" if mv.axis_value < 0.0 else "↓")
			b = "%s %s" % [b, arrow]
		return "%s + %s" % [m, b] if m != "" and b != "" else ""
	var ev := InputBinder.gamepad_token_to_event(t)
	return event_text(ev, true) if ev != null else ""


## Prompt markers older code writes as a key ("[E] Mount", "Close [Esc]") mean an action, not a key. The HUD reads
## the action's bound key in their place, so a remap shows at once.
const LEGACY_MARKERS := {"E": &"interact", "Esc": &"menu_back", "Escape": &"menu_back"}
## Mouse cap tokens in words, for plain text (a Label3D, a toast) where no cap is drawn.
const MOUSE_WORDS := {"@mouse_left": "Left Click", "@mouse_right": "Right Click", "@mouse_middle": "Middle Click",
	"@wheel": "Mouse Wheel"}


## The cap text for a prompt marker: "@interact" or a legacy key marker ("E") gives the action's bound key or pad
## button, "" when the player has bound none (the HUD then draws no cap; it wrote "@interact" on one);
## anything else is returned as given.
static func marker_cap(marker: String, pad: bool = false) -> String:
	var m := marker.strip_edges()
	var action := StringName()
	if m.begins_with("@") and InputMap.has_action(StringName(m.substr(1))):
		action = StringName(m.substr(1))
	elif LEGACY_MARKERS.has(m):
		action = LEGACY_MARKERS[m]
	if action == StringName():
		return m
	var caps := action_caps(action, pad)
	if caps.is_empty() and pad:
		caps = action_caps(action, false)
	return caps[0] if not caps.is_empty() else ""


## The bound key of an action as plain words for text that draws no cap ("E", "Caps Lock", "Left Click", "X" on a
## pad). Read from the InputMap now; "" when unbound.
static func action_text(action: StringName, pad: bool = false) -> String:
	var caps := action_caps(action, pad)
	if caps.is_empty() and pad:
		caps = action_caps(action, false)
	if caps.is_empty():
		return ""
	return String(MOUSE_WORDS.get(caps[0], caps[0]))


## "[E] words" for an action as the player has it bound: a prompt line for plain-text labels.
static func prompt_line(action: StringName, words: String, slot: int = 0) -> String:
	var k := action_text(action, pad_connected(slot))
	return ("[%s] %s" % [k, words]) if k != "" else words


## True when the local player is using a pad now (InputDeviceMode: the last event, else a connected pad); the help
## and prompts then name pad buttons.
static func pad_connected(slot: int = 0) -> bool:
	return InputDeviceMode.is_pad(slot)


## Changes whenever a prompt's key name may change: the player switched device (InputDeviceMode.revision) or the
## binder applied new bindings (PadLayers.revision). A label that names keys redraws when this differs from the
## stamp it drew with, so pad <-> keys flips at once.
static func glyph_stamp() -> int:
	return InputDeviceMode.revision * 65536 + PadLayers.revision
