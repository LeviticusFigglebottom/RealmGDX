class_name HamletPauseMenu
extends CanvasLayer
## Esc Pause / Help Menu overlay for the playable M3 Hamlet release.
## Cleanly pauses the scene tree (PROCESS_MODE_ALWAYS), releases/recaptures mouse look,
## and exposes: Resume, Toggle CTL vs Year-20 Fire History, Cycle Time of Day,
## Toggle 1st/3rd Person Camera, Quit to Desktop, plus a compact controls legend.
## Zero player singletons: holds a direct reference to its owning HamletDemo node.

var demo: Node
var _title: Label
var _status: Label
var _btn_history: Button
var _btn_time: Button
var _btn_camera: Button
var _was_captured := false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


static func _make_label(txt: String, size := 16, col := Color(0.92, 0.90, 0.85)) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


static func _make_button(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(390, 38)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(cb)
	return b


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.50)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.065, 0.055, 0.95)
	sb.border_color = Color(0.66, 0.52, 0.32, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 22
	sb.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	_title = _make_label("Paused — Belorgard", 24, Color(0.97, 0.84, 0.54))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)

	_status = _make_label("", 13, Color(0.80, 0.77, 0.70))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)

	var sep1 := HSeparator.new()
	v.add_child(sep1)

	v.add_child(_make_button("Resume", func() -> void: close(true)))
	_btn_history = _make_button("Toggle History: Control vs Year-20 Fire", _on_toggle_history)
	v.add_child(_btn_history)
	_btn_time = _make_button("Cycle Time of Day", _on_cycle_time)
	v.add_child(_btn_time)
	_btn_camera = _make_button("Toggle 1st / 3rd Person Camera", _on_toggle_camera)
	v.add_child(_btn_camera)
	v.add_child(_make_button("Quit to Desktop", _on_quit))

	var sep2 := HSeparator.new()
	v.add_child(sep2)

	var help := _make_label(
		"Controls\n"
		+ "WASD Move  |  Shift Sprint  |  Space Jump  |  C Crouch  |  Mouse Look\n"
		+ "V 1st/3rd Camera  |  Wheel Zoom  |  T Time of Day  |  F5 Fire History\n"
		+ "H Toggle HUD Hints  |  Esc Pause / Resume",
		12, Color(0.74, 0.71, 0.64)
	)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(help)


func refresh() -> void:
	if demo == null:
		return
	var sname := String(demo.settlement_name)
	var is_ign := int(demo.ignite_year) >= 0
	var mode_s := "IGN — Year-20 Fire" if is_ign else "CTL — No Fire"
	var day_lbl := String(demo.current_day_label())
	var cam_s := String(demo.current_camera_label())
	var pop := int(demo.npc_actors.size())
	_title.text = "Paused — %s" % sname
	_status.text = "%s  |  Pop: %d  |  %s  |  %s" % [mode_s, pop, day_lbl, cam_s]
	_btn_history.text = "Switch History -> Control (No Fire) [F5]" if is_ign else "Switch History -> Year-20 Fire (IGN) [F5]"
	_btn_time.text = "Cycle Time of Day: %s [T]" % day_lbl
	_btn_camera.text = "Camera: %s [V]" % cam_s


func open() -> void:
	if visible or demo == null:
		return
	refresh()
	_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if demo.player_ctrl != null:
		demo.player_ctrl.input_enabled = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	get_tree().paused = true


func close(recapture := true) -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	if demo != null and demo.player_ctrl != null:
		demo.player_ctrl.input_enabled = true
	if recapture and DisplayServer.get_name() != "headless" and (demo == null or not demo.is_automated_mode()):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_toggle_history() -> void:
	close(false)
	if demo != null:
		demo.request_history_toggle()


func _on_cycle_time() -> void:
	if demo != null:
		demo.cycle_time_of_day()
		refresh()


func _on_toggle_camera() -> void:
	if demo != null:
		demo.toggle_camera_view()
		refresh()


func _on_quit() -> void:
	get_tree().paused = false
	get_tree().quit(0)


func _unhandled_input(event: InputEvent) -> void:
	if demo == null or not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo or ke.keycode != KEY_ESCAPE:
		return
	if demo.is_automated_mode() or demo.is_rebuilding():
		return
	if visible:
		close(true)
	else:
		open()
	get_viewport().set_input_as_handled()
