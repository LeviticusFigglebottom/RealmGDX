class_name InputPrompt
extends RefCounted
## A sentence asks for an action, never for a key. Text writes the action as a marker, `[@interact]`, and this
## resolver puts the key or pad button the player has for it now in its place, when the text is drawn:
##
##     "[@interact] Talk to Marta"          -> "[E] Talk to Marta"   (keys)      "[A] Talk to Marta" (pad)
##     "Press [@open_travel] at a waypost"  -> "Press [F7] at a waypost"
##     an action bound to nothing           -> "(unbound: Open Travel)", never a raw id
##
## The key is read from the InputMap (a remap in Settings shows at once) and the device from InputDeviceMode for the
## player's slot (a pad press turns every prompt to pad buttons). `live(node, template)` keeps a drawn label in step
## when either changes after it was drawn. tools/input_lint/key_text_lint.py fails on a key name written in text.
##
## Per slot (MULTIPLAYER_READY): the device is the slot's; the InputMap is shared by the local players today.

const _KeyCap := preload("res://ui/kit/ui_keycap.gd")

## `[@action_id]`: an action id is lower-case letters, digits and underscores.
const _MARKER_PATTERN := "\\[@([a-z0-9_]+)\\]"

static var _re: RegEx
static var _labels: Dictionary = {}          # action id -> label, read once from data/input/actions.json
static var _labels_loaded := false
static var _used: Dictionary = {}            # action ids a sentence has asked for (the epoch watches these)
static var _epoch_frame := -1
static var _epoch_cache := 0


## The marker for an action, for code that builds a sentence: marker(&"interact") + " Talk" -> "[@interact] Talk".
static func marker(action: StringName) -> String:
	return "[@%s]" % String(action)


## The text with every `[@action]` replaced by the slot's present key or pad button in brackets ("[E]", "[A]").
static func fill(text: String, slot: int = 0) -> String:
	if not text.contains("[@"):
		return text
	var pad := InputDeviceMode.is_pad(slot)
	var out := ""
	var at := 0
	for m: RegExMatch in _regex().search_all(text):
		out += text.substr(at, m.get_start() - at)
		out += cap_text(StringName(m.get_string(1)), pad, true)
		at = m.get_end()
	return out + text.substr(at)


## Make `epoch()` follow an action that is drawn some other way (the HUD's key cap).
static func watch(action: StringName) -> void:
	_used[action] = true


## The words for one action's present key: "E" (bracketed: "[E]"), "A" on a pad, "Left Click", or
## "(unbound: <label>)" when the device has nothing on it.
static func cap_text(action: StringName, pad: bool, bracketed: bool = false) -> String:
	_used[action] = true
	var k := ""
	if InputMap.has_action(action):
		var caps := _KeyCap.action_caps(action, pad)
		if caps.is_empty() and pad:
			caps = _KeyCap.action_caps(action, false)   # nothing on the pad: the key still works (as UiKeyCap.action_text)
		if not caps.is_empty():
			k = String(_KeyCap.MOUSE_WORDS.get(caps[0], caps[0]))
	if k == "":
		return "(unbound: %s)" % action_label(action)
	return ("[%s]" % k) if bracketed else k


## The key word for an action on a slot's present device ("E", "A"), or the unbound fallback.
static func key_for(action: StringName, slot: int = 0) -> String:
	return cap_text(action, InputDeviceMode.is_pad(slot))


## The keys that walk ("WASD" as bound now), or the pad's stick.
static func move_keys(slot: int = 0) -> String:
	if InputDeviceMode.is_pad(slot):
		return key_for(&"move_forward", slot)
	return key_for(&"move_forward", slot) + key_for(&"move_left", slot) + key_for(&"move_back", slot) + key_for(&"move_right", slot)


## The action's player-facing name from data/input/actions.json ("Interact"); the id made readable if missing.
static func action_label(action: StringName) -> String:
	if not _labels_loaded:
		_labels_loaded = true
		var doc: Variant = DataRoot.load_json("input/actions.json")
		if doc is Dictionary and (doc as Dictionary).get("actions") is Array:
			for a: Variant in (doc as Dictionary)["actions"]:
				if a is Dictionary:
					_labels[String((a as Dictionary).get("id", ""))] = String((a as Dictionary).get("label", ""))
	var l := String(_labels.get(String(action), ""))
	return l if l != "" else String(action).replace("_", " ").capitalize()


## True when the text carries at least one action marker.
static func has_marker(text: String) -> bool:
	return _regex().search(text) != null


## The action ids a text's markers name, in order.
static func actions_in(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for m: RegExMatch in _regex().search_all(text):
		out.append(m.get_string(1))
	return out


## A number that changes when anything a filled sentence shows could change: the device of any slot, or the key or
## pad button of an action a sentence has asked for. Computed once a frame.
static func epoch() -> int:
	var f := Engine.get_process_frames()
	if f == _epoch_frame:
		return _epoch_cache
	_epoch_frame = f
	var parts: Array = [InputDeviceMode.revision, PadLayers.revision]
	for a: StringName in _used:
		parts.append(_KeyCap.action_caps(a, false))
		parts.append(_KeyCap.action_caps(a, true))
	_epoch_cache = hash(str(parts))
	return _epoch_cache


## Show `template` on `target` (a Label, Label3D, Button, RichTextLabel: any node with `text`) filled for `slot`,
## and keep it filled: a remap or a device switch redraws it. `template` is a String, or a Callable returning one
## (asked again on every change, for words that differ by device). Returns the filled text.
static func live(target: Node, template: Variant, slot: int = 0, property: StringName = &"text") -> String:
	var t := String((template as Callable).call()) if template is Callable else String(template)
	var shown := fill(t, slot)
	if target == null:
		return shown
	target.set(property, shown)
	var wname := _watcher_name(property)
	var w: Node = target.get_node_or_null(NodePath(wname))
	if not has_marker(t) and not (template is Callable):
		if w != null:
			w.queue_free()
		return shown
	if w == null:
		w = Live.new()
		w.name = wname
		target.add_child(w, false, Node.INTERNAL_MODE_BACK)
	(w as Live).arm(template, slot, property)
	return shown


## The template a `live` label shows now, markers unfilled ("" when none).
static func template_of(target: Node, property: StringName = &"text") -> String:
	var w: Node = target.get_node_or_null(NodePath(_watcher_name(property))) if target != null else null
	return (w as Live).current_template() if w is Live else ""


static func _watcher_name(property: StringName) -> String:
	return "InputPromptLive" if property == &"text" else "InputPromptLive_%s" % String(property)


static func _regex() -> RegEx:
	if _re == null:
		_re = RegEx.new()
		_re.compile(_MARKER_PATTERN)
	return _re


## Watches the epoch for one label and refills it when it moves.
class Live:
	extends Node
	var template: Variant = ""
	var slot := 0
	var property: StringName = &"text"
	var _seen := 0

	func arm(t: Variant, s: int, p: StringName) -> void:
		template = t
		slot = s
		property = p
		_seen = InputPrompt.epoch()

	func current_template() -> String:
		if template is Callable:
			return String((template as Callable).call()) if (template as Callable).is_valid() else ""
		return String(template)

	func _process(_dt: float) -> void:
		var e := InputPrompt.epoch()
		if e == _seen:
			return
		_seen = e
		var host := get_parent()
		if host != null:
			host.set(property, InputPrompt.fill(current_template(), slot))
