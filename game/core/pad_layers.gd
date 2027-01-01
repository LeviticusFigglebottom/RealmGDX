class_name PadLayers
extends RefCounted
## Pad layers: a held modifier button turns other pad buttons into a second set (docs/CONTROLS.md "Layers").
##
## InputBinder publishes the slot's pad bindings here every time it writes the InputMap. A chord binding
## "<modifier>+<base>" (InputBinder.PAD_CHORD_SEP) is not an InputMap event: while the modifier is held, `begin_layer`
## moves the base event onto the chord's action and off every plain action that shares that base in an overlapping
## context; `end_layer` puts it back. So both polling (Input.is_action_pressed) and event code (is_action_pressed)
## see the chord's action, with no change to the code that reads it.
##
## The modifier's own press: a plain action bound to a layer modifier (in a context where that modifier has chords)
## gets no InputMap pad event. It fires when the modifier is tapped: pressed and let go within TAP_MAX_MSEC with no
## other pad button pressed meanwhile. Held longer with nothing pressed, it does nothing (the player looked at the
## layer and changed his mind). A hold-mode action can never sit on a modifier (InputBinder.find_gamepad_conflict).
## Actions of other contexts on the modifier (menu_tab_prev on LB) keep their InputMap event and act on press.
##
## The InputMap is one per process: one table, for the slot the binder applied last (the local player). The router
## node (PadLayerRouter, added under the tree root by `ensure_router`) feeds every input event to InputDeviceMode
## and drives the layers.

const TAP_MAX_MSEC := 600
const ROUTER_NAME := "PadLayerRouter"
const _RouterScript := "res://core/pad_layer_router.gd"

static var slot: int = 0
## Grows each time a table is published (labels that show chords redraw when it changes).
static var revision: int = 0
static var _token_by_action: Dictionary = {}   # aid -> effective pad token ("" when unbound)
static var _label_by_action: Dictionary = {}   # aid -> label
static var _route_by_action: Dictionary = {}   # aid -> Array[String] pad_route (actions that reach it by pad)
static var _ctx_cache: Dictionary = {}         # aid -> Array contexts
static var _chords: Dictionary = {}            # modifier button index -> Array[Dictionary] {action, base, contexts}
static var _taps: Dictionary = {}              # modifier button index -> Array[String] actions fired on a tap
# Runtime: the held layer.
static var _active_mod: int = -1
static var _moved: Array = []                  # [[action, event, added: bool], ...] done by begin_layer
static var _late: Array = []                   # [[action, event], ...] plain actions that wait for their axis to come back (end_layer)


## Rebuilds the table from a binder (slot < 0: the defaults). Returns {aid: true} for the plain actions deferred to
## a modifier tap (the binder gives them no InputMap pad event).
static func publish(binder: InputBinder, p_slot: int) -> Dictionary:
	_drop_layer(false)
	slot = maxi(p_slot, 0)
	_token_by_action.clear()
	_label_by_action.clear()
	_route_by_action.clear()
	_chords.clear()
	_taps.clear()
	_ctx_cache.clear()
	var ctx_by: Dictionary = {}
	for rec: Dictionary in binder.actions_ordered:
		var aid := String(rec["id"])
		var gp: Variant = binder.get_effective_binding(p_slot, aid).get("gamepad", null) if p_slot >= 0 else rec["gamepad"]
		_token_by_action[aid] = String(gp).strip_edges() if gp != null else ""
		_label_by_action[aid] = String(rec.get("label", aid))
		ctx_by[aid] = rec["contexts"]
		_ctx_cache[aid] = rec["contexts"]
		if rec.has("pad_route"):
			_route_by_action[aid] = (rec["pad_route"] as Array).duplicate()
	for aid: String in _token_by_action.keys():
		var parts := InputBinder.pad_chord_parts(_token_by_action[aid])
		if parts.is_empty():
			continue
		var mod := InputBinder.pad_button_index(parts[0])
		if not _chords.has(mod):
			_chords[mod] = []
		(_chords[mod] as Array).append({"action": aid, "base": parts[1], "contexts": ctx_by[aid]})
	var deferred: Dictionary = {}
	for aid: String in _token_by_action.keys():
		var tok: String = _token_by_action[aid]
		var mod := InputBinder.pad_button_index(tok) if not InputBinder.is_pad_chord(tok) else -1
		if mod < 0 or not _chords.has(mod):
			continue
		for ch: Dictionary in _chords[mod]:
			if _overlap(ch["contexts"], ctx_by[aid]):
				if not _taps.has(mod):
					_taps[mod] = []
				(_taps[mod] as Array).append(aid)
				deferred[aid] = true
				break
	revision += 1
	return deferred


static func _overlap(a: Array, b: Array) -> bool:
	for c in a:
		if c in b:
			return true
	return false


# ------------------------------------------------------------------ queries

static func is_modifier(button: int) -> bool:
	return _chords.has(button)


static func modifiers() -> Array:
	return _chords.keys()


## The pad token bound to an action in the published table ("" unknown or unbound).
static func pad_token(action: StringName) -> String:
	return String(_token_by_action.get(String(action), ""))


static func has_table() -> bool:
	return not _token_by_action.is_empty()


## True when the action is not a plain InputMap pad event (a chord, or a tap of a modifier).
static func is_layered(action: StringName) -> bool:
	var tok := pad_token(action)
	if tok == "":
		return false
	if InputBinder.is_pad_chord(tok):
		return true
	var mod := InputBinder.pad_button_index(tok)
	return mod >= 0 and _taps.has(mod) and String(action) in (_taps[mod] as Array)


## The actions that fire when `button` is tapped.
static func taps_of(button: int) -> Array:
	return (_taps.get(button, []) as Array).duplicate()


## The order a layer card lists its buttons: face buttons, d-pad, triggers and shoulders, sticks, Menu.
const CARD_ORDER := ["JOY_BUTTON_A", "JOY_BUTTON_B", "JOY_BUTTON_X", "JOY_BUTTON_Y", "JOY_BUTTON_DPAD_UP",
	"JOY_BUTTON_DPAD_RIGHT", "JOY_BUTTON_DPAD_DOWN", "JOY_BUTTON_DPAD_LEFT", "JOY_AXIS_TRIGGER_LEFT",
	"JOY_AXIS_TRIGGER_RIGHT", "JOY_BUTTON_LEFT_SHOULDER", "JOY_BUTTON_RIGHT_SHOULDER", "JOY_BUTTON_LEFT_STICK",
	"JOY_BUTTON_RIGHT_STICK", "JOY_AXIS_RIGHT_Y_NEG", "JOY_AXIS_RIGHT_Y_POS", "JOY_BUTTON_START"]


## The chords under one modifier: [{action, base, label}], in CARD_ORDER (other bases last, by name).
static func layer_of(button: int) -> Array:
	var out: Array = []
	for ch: Dictionary in _chords.get(button, []):
		out.append({"action": ch["action"], "base": ch["base"], "label": String(_label_by_action.get(ch["action"], ch["action"]))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia := CARD_ORDER.find(String(a["base"]))
		var ib := CARD_ORDER.find(String(b["base"]))
		ia = ia if ia >= 0 else 100
		ib = ib if ib >= 0 else 100
		return ia < ib if ia != ib else String(a["base"]) < String(b["base"]))
	return out


## The actions an action's pad route goes through (actions.json "pad_route"; e.g. a dialogue choice is reached by
## moving through the list and confirming). Empty when it has none.
static func route_of(action: StringName) -> Array:
	return (_route_by_action.get(String(action), []) as Array).duplicate()


static func active_modifier() -> int:
	return _active_mod


# ------------------------------------------------------------------ the held layer

## The modifier went down: move each chord's base onto its action. Returns false when `button` is no modifier or a
## layer is already held (one layer at a time: another modifier pressed meanwhile is a plain base).
static func begin_layer(button: int) -> bool:
	if _active_mod >= 0 or not _chords.has(button):
		return false
	axis_back(-1)
	_active_mod = button
	_moved.clear()
	for ch: Dictionary in _chords[button]:
		var base: String = ch["base"]
		var chord_action := StringName(ch["action"])
		for aid: String in _token_by_action.keys():
			if String(_token_by_action[aid]) != base or aid == String(chord_action):
				continue
			var an := StringName(aid)
			if not InputMap.has_action(an):
				continue
			if not _overlap(ch["contexts"], _contexts_of(aid)):
				continue
			for ev: InputEvent in InputMap.action_get_events(an):
				if InputBinder.event_to_token(ev) == base or (ev is InputEventJoypadMotion and _axis_token_matches(ev, base)):
					InputMap.action_erase_event(an, ev)
					_moved.append([an, ev, false])
					if Input.is_action_pressed(an):
						Input.action_release(an)
					break
		if InputMap.has_action(chord_action):
			var add_ev := InputBinder.gamepad_token_to_event(base)
			if add_ev != null:
				InputMap.action_add_event(chord_action, add_ev)
				_moved.append([chord_action, add_ev, true])
	return true


## The modifier came up: put every moved event back and let go of any chord action still held. `pulled`: the axes that were moved
## for a chord and are still out ({axis: sign}). A trigger sends an event with every hair it moves, so RB let go a moment before
## RT was a heavy blow and then a strike: such an axis is given back to its plain action when it has come back (`axis_back`).
static func end_layer(pulled := {}) -> void:
	if _active_mod >= 0:
		for m: Array in _moved:
			var jm := m[1] as InputEventJoypadMotion
			if not bool(m[2]) and jm != null and pulled.has(int(jm.axis)) and signf(jm.axis_value) == float(pulled[int(jm.axis)]):
				_late.append([m[0], jm])
		_moved = _moved.filter(func(m: Array) -> bool: return not _late.any(func(l: Array) -> bool: return l[0] == m[0] and l[1] == m[1]))
	_drop_layer(true)


## An axis has moved (-1: all of them are given back): at rest again, its plain action hears it.
static func axis_back(axis: int, value := 0.0) -> void:
	for l: Array in _late.duplicate():
		if axis >= 0 and int((l[1] as InputEventJoypadMotion).axis) != axis:
			continue
		if not InputMap.has_action(l[0]):
			_late.erase(l)
		elif absf(value) < InputMap.action_get_deadzone(l[0]):
			_late.erase(l)
			InputMap.action_add_event(l[0], l[1])


static func _drop_layer(restore: bool) -> void:
	if not restore:
		_late.clear()                  # (the whole map is written anew)
	if _active_mod < 0:
		_moved.clear()
		return
	for i in range(_moved.size() - 1, -1, -1):
		var m: Array = _moved[i]
		var an: StringName = m[0]
		if not InputMap.has_action(an):
			continue
		if bool(m[2]):
			if restore and InputMap.action_has_event(an, m[1]):
				InputMap.action_erase_event(an, m[1])
			if Input.is_action_pressed(an):
				Input.action_release(an)
		elif restore:
			InputMap.action_add_event(an, m[1])
	_moved.clear()
	_active_mod = -1


## The plain actions whose pad event the held layer took away (their pad name still shows in prompts).
static func displaced_events(action: StringName) -> Array:
	var out: Array = []
	for m: Array in _moved:
		if StringName(m[0]) == action and not bool(m[2]):
			out.append(m[1])
	for l: Array in _late:
		if StringName(l[0]) == action:
			out.append(l[1])
	return out


## True when a pad event is the base of one of the held layer's chords (pressing it uses the layer). The menu's actions are not
## layered, so they still hear the bare button: what stands over open play and is put away by B (the journal's pop-up, the almanac)
## asks here first. RB + B is a seat, not that.
static func is_base_of_active(ev: InputEvent) -> bool:
	if _active_mod < 0:
		return false
	var tok := InputBinder.event_to_token(ev)
	for ch: Dictionary in _chords.get(_active_mod, []):
		if String(ch["base"]) == tok:
			return true
		if ev is InputEventJoypadMotion and _axis_token_matches(ev, String(ch["base"])):
			return true
	return false


## What answers, walks or shuts a card: the menu's and the talk's own buttons.
const ANSWERS: Array[StringName] = [&"ui_accept", &"ui_cancel", &"ui_up", &"ui_down", &"ui_left", &"ui_right", &"menu_back",
	&"dialogue_confirm", &"dialogue_close", &"dialogue_prev", &"dialogue_next"]
static var planted_answers := false      # tests only: a chord's button answers a card, as it did


## True for a press that belongs to a chord and would answer a card as well. A card, a question and a talk have no use for a layer, and
## they may come up while he plays: the watch stops him, he holds RB and presses A for his horse, and A paid the fine. Such a press is
## nobody's: a card takes it from the buttons under it (`_input`, before the focus hears it). Save and load by View and LB go through.
static func chord_over_a_card(ev: InputEvent) -> bool:
	if planted_answers or not is_base_of_active(ev) or not ev.is_pressed():
		return false
	return ANSWERS.any(func(a: StringName) -> bool: return InputMap.has_action(a) and ev.is_action_pressed(a))


static func _contexts_of(aid: String) -> Array:
	return _ctx_cache.get(aid, [])


## "JOY_AXIS_RIGHT_Y_NEG" vs a motion event on that axis, either the signed or the bare token.
static func _axis_token_matches(ev: InputEvent, base: String) -> bool:
	if not (ev is InputEventJoypadMotion):
		return false
	var want := InputBinder.gamepad_token_to_event(base)
	if not (want is InputEventJoypadMotion):
		return false
	var a := ev as InputEventJoypadMotion
	var w := want as InputEventJoypadMotion
	return a.axis == w.axis and signf(a.axis_value) == signf(w.axis_value)


# ------------------------------------------------------------------ router

## Adds the router under the tree root once (deferred: the binder may run while the root is busy adding a scene).
static func ensure_router() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	if tree.root.get_node_or_null(ROUTER_NAME) != null or _router_pending:
		return
	_router_pending = true
	# The node is made only when it can join the tree (never an orphan between now and then).
	(func() -> void: _add_router()).call_deferred()


static func _add_router() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or tree.root.get_node_or_null(ROUTER_NAME) != null:
		_router_pending = false
		return
	var scr := load(_RouterScript) as GDScript
	if scr == null:
		_router_pending = false
		return
	var r: Node = scr.new()
	r.name = ROUTER_NAME
	tree.root.add_child(r)


static var _router_pending := false


static func _router_added() -> void:
	_router_pending = false


# ------------------------------------------------------------------ the layout check

## Pad tokens not on every pad (paddles, touchpad, Share, Guide): a binding that needs one is no route by itself.
const NONSTANDARD_PAD_TOKENS := ["JOY_BUTTON_PADDLE1", "JOY_BUTTON_PADDLE2", "JOY_BUTTON_PADDLE3", "JOY_BUTTON_PADDLE4",
	"JOY_BUTTON_TOUCHPAD", "JOY_BUTTON_MISC1", "JOY_BUTTON_GUIDE"]


## True when a token (plain or chord) is valid and uses only buttons every pad has.
static func is_standard_token(token: Variant) -> bool:
	if token == null or String(token).strip_edges() == "" or not InputBinder.is_valid_gamepad_token(token):
		return false
	var parts: PackedStringArray = InputBinder.pad_chord_parts(token)
	if parts.is_empty():
		parts = PackedStringArray([String(token).strip_edges()])
	for p: String in parts:
		if p in NONSTANDARD_PAD_TOKENS:
			return false
	return true


## Every non-debug action of a binder's slot (slot < 0: defaults) that a standard pad cannot reach: no standard pad
## token of its own (direct or a layer chord), and no pad_route whose actions all have one. [] when complete.
static func missing_routes(binder: InputBinder, p_slot: int = 0) -> PackedStringArray:
	var out := PackedStringArray()
	var tok := func(aid: String) -> Variant:
		return binder.get_effective_binding(p_slot, aid).get("gamepad", null) if p_slot >= 0 else (binder.actions_by_id[aid] as Dictionary)["gamepad"]
	for rec: Dictionary in binder.actions_ordered:
		var aid := String(rec["id"])
		var ctxs: Array = rec["contexts"]
		if String(rec.get("group", "")) == "debug" or (ctxs.size() == 1 and String(ctxs[0]) == "debug"):
			continue
		if is_standard_token(tok.call(aid)):
			continue
		var route: Array = rec.get("pad_route", [])
		var ok := not route.is_empty()
		for r: String in route:
			ok = ok and binder.has_action(r) and is_standard_token(tok.call(r))
		if not ok:
			out.append(aid)
	return out
