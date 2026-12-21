extends RefCounted
## B9 gamepad parity (cloud T, docs/cloud/t/REACH_B9.md): Godot's Slider steps on the arrow keys but not on the
## d-pad (a d-pad press on a focused slider moved focus away instead), so no slider in Settings or in New Journey's
## Advanced window could be set with a pad. wire_slider() makes d-pad left / right step a focused slider by its
## step (or a twentieth of its range) and keeps focus on it; up / down still move between rows.


static func wire_slider(sl: Range) -> void:
	if sl == null or not (sl is Slider):
		return
	var cb := func(ev: InputEvent) -> void: step_on_pad(sl as Slider, ev)
	(sl as Slider).gui_input.connect(cb)


## Steps `sl` for a pad d-pad left / right press. True when it used the event.
static func step_on_pad(sl: Slider, ev: InputEvent) -> bool:
	if sl == null or not is_instance_valid(sl) or not sl.editable:
		return false
	if not (ev is InputEventJoypadButton or ev is InputEventJoypadMotion) or not ev.is_pressed():
		return false
	var d := 0
	if ev.is_action_pressed(&"ui_right", true):
		d = 1
	elif ev.is_action_pressed(&"ui_left", true):
		d = -1
	if d == 0:
		return false
	var st := sl.step if sl.step > 0.0 else (sl.max_value - sl.min_value) / 20.0
	sl.value = clampf(sl.value + d * st, sl.min_value, sl.max_value)
	sl.accept_event()
	return true


## OptionButton: Godot's popup list does not move on the d-pad either (A opened it and could only take the first
## item). d-pad left / right on the focused button step its choice (item_selected fires as for a mouse pick), and
## up / down inside its open list move the highlight.
static func wire_option(ob: OptionButton) -> void:
	if ob == null:
		return
	var cb := func(ev: InputEvent) -> void: step_option_on_pad(ob, ev)
	ob.gui_input.connect(cb)
	var pm := ob.get_popup()
	var pcb := func(ev: InputEvent) -> void: move_popup_on_pad(pm, ev)
	pm.window_input.connect(pcb)


static func step_option_on_pad(ob: OptionButton, ev: InputEvent) -> bool:
	if ob == null or not is_instance_valid(ob) or ob.disabled or ob.item_count < 2:
		return false
	if not (ev is InputEventJoypadButton or ev is InputEventJoypadMotion) or not ev.is_pressed():
		return false
	var d := 0
	if ev.is_action_pressed(&"ui_right", true):
		d = 1
	elif ev.is_action_pressed(&"ui_left", true):
		d = -1
	if d == 0:
		return false
	var i := clampi(ob.selected + d, 0, ob.item_count - 1)
	ob.accept_event()
	if i != ob.selected:
		ob.select(i)
		ob.item_selected.emit(i)
	return true


static func move_popup_on_pad(pm: PopupMenu, ev: InputEvent) -> void:
	if pm == null or not pm.visible or pm.item_count == 0:
		return
	if not (ev is InputEventJoypadButton or ev is InputEventJoypadMotion) or not ev.is_pressed():
		return
	var d := 0
	if ev.is_action_pressed(&"ui_down", true):
		d = 1
	elif ev.is_action_pressed(&"ui_up", true):
		d = -1
	if d == 0:
		return
	var cur := pm.get_focused_item()
	pm.set_focused_item(clampi((cur if cur >= 0 else 0) + d, 0, pm.item_count - 1))
