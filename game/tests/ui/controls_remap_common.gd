extends RefCounted
## Shared hands for the Controls remapping tests (test_controls_remap_page.gd, test_controls_remap_journey.gd).
## Not a test: preload it. Every input is a real InputEvent through Input.parse_input_event (the whole viewport:
## _input, GUI, _unhandled_input, and Input's action state the world polls).

var tree: SceneTree
var passed := 0
var failed := 0


func _init(p_tree: SceneTree) -> void:
	tree = p_tree


func ok(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("  PASS: %s" % msg)
	else:
		failed += 1
		print("  FAIL: %s" % msg)


func frames(n := 2) -> void:
	for _i in n:
		await tree.process_frame


func physics(n := 2) -> void:
	for _i in n:
		await tree.physics_frame


func focus() -> Control:
	return tree.root.gui_get_focus_owner()


func fname() -> String:
	var f := focus()
	return String(f.name) if f != null else "<none>"


# ------------------------------------------------------------------ events

## The InputEvent a binding token stands for (key with its chord modifiers, or mouse button), pressed or not.
static func token_event(tok: String, pressed: bool) -> InputEvent:
	var ev := InputBinder.key_token_to_event(tok)
	if ev == null:
		return null
	if ev is InputEventKey:
		(ev as InputEventKey).pressed = pressed
	elif ev is InputEventMouseButton:
		(ev as InputEventMouseButton).pressed = pressed
	return ev


## Down `hold` frames, then up. A chord token sends its modifier's own key first and lets it go last, as hands do.
func tap(tok: String, hold := 1, after := 2) -> void:
	if tok.contains("+"):
		var parts := tok.split("+")
		var mod := parts[0]
		Input.parse_input_event(token_event(mod, true))
		await frames(1)
		await tap_plain_with_mods(tok, hold)
		Input.parse_input_event(token_event(mod, false))
		await frames(after)
		return
	await down(tok)
	await frames(hold)
	await up(tok)
	await frames(after)


func tap_plain_with_mods(tok: String, hold: int) -> void:
	Input.parse_input_event(token_event(tok, true))
	await frames(hold)
	Input.parse_input_event(token_event(tok, false))
	await frames(1)


func down(tok: String) -> void:
	Input.parse_input_event(token_event(tok, true))
	await frames(1)


func up(tok: String) -> void:
	Input.parse_input_event(token_event(tok, false))
	await frames(1)


func pad(btn: JoyButton, hold := 1, after := 2) -> void:
	await pad_down(btn)
	await frames(hold)
	await pad_up(btn)
	await frames(after)


func pad_down(btn: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = btn
	e.pressed = true
	e.pressure = 1.0
	Input.parse_input_event(e)
	await frames(1)


func pad_up(btn: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = btn
	e.pressed = false
	Input.parse_input_event(e)
	await frames(1)


func pad_axis(axis: JoyAxis, v: float, after := 2) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = axis
	e.axis_value = v
	Input.parse_input_event(e)
	await frames(after)


## A left click at a point of the window (press, then release).
func click_at(pos: Vector2, button := "MOUSE_BUTTON_LEFT") -> void:
	for pressed: bool in [true, false]:
		var e := token_event(button, pressed) as InputEventMouseButton
		e.position = pos
		e.global_position = pos
		Input.parse_input_event(e)
		await frames(1)
	await frames(1)


# ------------------------------------------------------------------ focus walking

## Arrow keys (or the d-pad, `by_pad`) until focus is on `target`: down/up by rows, then left/right. True on arrival.
func walk_to(target: Control, by_pad := false, max_steps := 400) -> bool:
	for _i in max_steps:
		var f := focus()
		if f == target:
			return true
		var dir := "down"
		if f != null:
			var fr := f.get_global_rect()
			var tr := target.get_global_rect()
			var fc := fr.get_center()
			var tc := tr.get_center()
			if absf(fc.y - tc.y) < maxf(8.0, fr.size.y * 0.5):
				dir = "right" if tc.x > fc.x else "left"
			else:
				dir = "down" if tc.y > fc.y else "up"
		if by_pad and OS.has_environment("REMAP_DEBUG"):
			print("    walk ", u_name(f), " -> ", target.name, " ", dir)
		if by_pad:
			var b: JoyButton = {"down": JOY_BUTTON_DPAD_DOWN, "up": JOY_BUTTON_DPAD_UP, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT}[dir]
			await pad(b, 1, 1)
		else:
			await tap({"down": "KEY_DOWN", "up": "KEY_UP", "left": "KEY_LEFT", "right": "KEY_RIGHT"}[dir], 1, 1)
	return focus() == target


# ------------------------------------------------------------------ probes

## Every pair of actions whose contexts overlap and that share a key or pad binding on `slot` (the clash probe).
static func clashes(binder: InputBinder, slot: int, only_touched := true) -> PackedStringArray:
	var out := PackedStringArray()
	var acts := binder.actions_ordered
	for i in acts.size():
		var a := String(acts[i]["id"])
		var ea := binder.get_effective_binding(slot, a)
		for j in range(i + 1, acts.size()):
			var b := String(acts[j]["id"])
			if not InputBinder._contexts_overlap(acts[i]["contexts"], acts[j]["contexts"]):
				continue
			if only_touched and binder.is_default_binding(slot, a) and binder.is_default_binding(slot, b):
				continue
			var eb := binder.get_effective_binding(slot, b)
			for k in (ea["keys"] as Array):
				if String(k) in (eb["keys"] as Array):
					out.append("%s: %s & %s" % [String(k), a, b])
			if ea["gamepad"] != null and str(ea["gamepad"]) == str(eb["gamepad"]):
				out.append("%s: %s & %s" % [str(ea["gamepad"]), a, b])
	return out


## Actions whose saved bindings on disk (a fresh binder reading `dir`) differ from `live` on `slot`.
static func disk_diff(live: InputBinder, dir: String, slot: int) -> PackedStringArray:
	var fresh := InputBinder.new(true, "", dir)
	fresh.active_input_map_slot = -1        # read only: leave the InputMap alone
	fresh.load_slot(slot)
	var out := PackedStringArray()
	for rec: Dictionary in live.actions_ordered:
		var aid := String(rec["id"])
		if str(fresh.get_effective_binding(slot, aid)) != str(live.get_effective_binding(slot, aid)):
			out.append(aid)
	return out


## True when pressing `tok` would fire `action` through the InputMap as it stands.
static func acts(tok: String, action: StringName) -> bool:
	var ev := token_event(tok, true)
	return ev != null and InputMap.has_action(action) and InputMap.event_is_action(ev, action, true)


static func u_name(c: Control) -> String:
	return String(c.name) if c != null else "<none>"
