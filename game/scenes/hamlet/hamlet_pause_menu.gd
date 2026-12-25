class_name HamletPauseMenu
extends CanvasLayer
## Pause / settings / help menu overlay for the playable M3 Hamlet release, skinned with the
## Neutral Realm UiSkin (docs/UI_STYLE.md §2, §6, §9) so Hamlet matches the Inn and Main Menu.
## Uses canonical InputMap actions (`pause` / `menu_back`) and wires live ClientPrefsStore settings
## (Master volume, Mouse sensitivity, FOV, Invert Y, Motion reduction, Text size, Sprint/Crouch toggle).
## Zero player singletons: holds a direct reference to its owning HamletDemo node and player slot.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const PrefsT := preload("res://scenes/inn/player_prefs.gd")
const KeyCapT := preload("res://ui/kit/ui_keycap.gd")
const PadNavT := preload("res://ui/kit/pad_nav.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

var demo: Node
var prefs_store: ClientPrefsStore
var input_binder: InputBinder
var player_slot := 0
var text_scale := 1.0
var active_skin_id := "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}
var pref_controls: Dictionary = {}

var _root: PanelContainer
var _scroll: ScrollContainer
var _column: VBoxContainer
var _column_scroll: ScrollContainer
var _title: Label
var _status: Label
var _btn_resume: Button
var _btn_history: Button
var _btn_time: Button
var _btn_camera: Button
var _btn_photo: Button
var _btn_quit: Button
var _sens: HSlider
var _sens_label: Label
var _fov: HSlider
var _fov_label: Label
var _master_vol: HSlider
var _master_vol_label: Label
var _text_size: HSlider
var _text_size_label: Label
var _invert_y: CheckBox
var _motion_red: CheckBox
var _toggle_sprint: CheckBox
var _toggle_crouch: CheckBox
var _all_sliders: Array[HSlider] = []
var _was_captured := false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	PlayerController._ensure_actions()
	_ensure_backing_store()
	_build()
	refresh_prefs()
	_apply_theme()
	visible = false
	get_viewport().size_changed.connect(_apply_theme)


func bind_prefs_store(p_store: ClientPrefsStore, p_slot: int = 0, p_binder: InputBinder = null) -> void:
	prefs_store = p_store
	player_slot = p_slot
	if p_binder != null:
		input_binder = p_binder
	if prefs_store != null:
		text_scale = clampf(float(prefs_store.get_pref(player_slot, "accessibility.text_size")), 0.85, 1.75)
	if _root != null:
		refresh_prefs()
		_apply_theme()


func _ensure_backing_store() -> ClientPrefsStore:
	if prefs_store == null and demo != null and demo.get("prefs_store") is ClientPrefsStore:
		prefs_store = demo.get("prefs_store") as ClientPrefsStore
		player_slot = int(demo.get("local_slot")) if demo.get("local_slot") != null else 0
	if input_binder == null and demo != null and demo.get("input_binder") is InputBinder:
		input_binder = demo.get("input_binder") as InputBinder
	if prefs_store == null:
		prefs_store = ClientPrefsStore.new(true)
	return prefs_store


func _make_button(txt: String, cb: Callable, variation: String = "") -> Button:
	var b := Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if variation != "":
		b.theme_type_variation = variation
	b.pressed.connect(cb)
	return b


func _make_slider(min_v: float, max_v: float, step_v: float, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.custom_minimum_size = Vector2(210, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(on_change)
	_all_sliders.append(s)
	return s


func _add_row_label(g: GridContainer, txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.add_child(l)
	return l


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "HamletPauseBackdrop"
	dim.color = Color(0.05, 0.04, 0.03, 0.56)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.name = "HamletPauseCenter"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_root = PanelContainer.new()
	_root.name = "HamletPauseRoot"
	_root.rotation = 0.0
	center.add_child(_root)

	var v := VBoxContainer.new()
	v.name = "HamletPauseColumn"
	v.add_theme_constant_override("separation", 10)
	# Larger text or a low screen: the whole menu scrolls inside its frame and follows the focus.
	_column = v
	_column_scroll = (load("res://ui/kit/outer_scroll.gd") as GDScript).new() as ScrollContainer
	_column_scroll.name = "HamletPauseScroll"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root.add_child(_column_scroll)
	_column_scroll.add_child(v)
	v.minimum_size_changed.connect(func() -> void: _fit_height.call_deferred())

	var eyebrow := Label.new()
	eyebrow.name = "HamletPauseEyebrow"
	eyebrow.text = ScreenWords.w("pause.the_realm_paused")
	eyebrow.theme_type_variation = "SectionLabel"
	v.add_child(eyebrow)

	_title = Label.new()
	_title.name = "HamletPauseTitle"
	_title.text = (ScreenWords.w("pause.paused") + RealmTravelSignpost.HAMLET_PLACE_NAME)
	_title.theme_type_variation = "TitleLabel"
	v.add_child(_title)

	_status = Label.new()
	_status.name = "HamletPauseStatus"
	_status.text = ""
	_status.theme_type_variation = "SubtitleLabel"
	v.add_child(_status)

	v.add_child(HSeparator.new())

	# Recessed dark-leather preferences inset matching Inn PauseMenu & Main Menu
	var recess := PanelContainer.new()
	recess.name = "HamletPrefsRecess"
	recess.theme_type_variation = "InnerRecessPanel"
	v.add_child(recess)

	_scroll = ScrollContainer.new()
	_scroll.name = "HamletPrefsScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(520, 210)
	recess.add_child(_scroll)

	var g := GridContainer.new()
	g.name = "HamletPrefsGrid"
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(g)

	_sens_label = _add_row_label(g, ScreenWords.w("pause.mouse_sensitivity_1_00"))
	_sens = _make_slider(0.2, 4.0, 0.05, func(x: float) -> void:
		_sens_label.text = ScreenWords.w("pause.mouse_sensitivity", {"x": "%.2f" % [x]})
		set_pref_value("input.mouse_sensitivity", x))
	g.add_child(_sens)
	pref_controls["input.mouse_sensitivity"] = _sens

	_fov_label = _add_row_label(g, ScreenWords.w("pause.field_of_view_68"))
	_fov = _make_slider(55.0, 110.0, 1.0, func(x: float) -> void:
		_fov_label.text = ScreenWords.w("pause.field_of_view", {"x": "%.0f" % [x]})
		set_pref_value("camera.fov_deg", x))
	g.add_child(_fov)
	pref_controls["camera.fov_deg"] = _fov

	_master_vol_label = _add_row_label(g, ScreenWords.w("pause.master_volume_100"))
	_master_vol = _make_slider(0.0, 1.0, 0.05, func(x: float) -> void:
		_master_vol_label.text = ScreenWords.w("pause.master_volume_2", {"round": int(round(x * 100.0))})
		set_pref_value("audio.master_volume", x))
	g.add_child(_master_vol)
	pref_controls["audio.master_volume"] = _master_vol

	_text_size_label = _add_row_label(g, ScreenWords.w("pause.text_size_1_00x"))
	_text_size = _make_slider(0.85, 1.75, 0.05, func(x: float) -> void:
		_text_size_label.text = ScreenWords.w("pause.text_size_x", {"x": "%.2f" % [x]})
		set_pref_value("accessibility.text_size", x))
	g.add_child(_text_size)
	pref_controls["accessibility.text_size"] = _text_size

	_add_row_label(g, ScreenWords.w("pause.invert_vertical_look_y"))
	_invert_y = CheckBox.new()
	_invert_y.text = ScreenWords.w("pause.inverted")
	_invert_y.toggled.connect(func(on: bool) -> void: set_pref_value("input.invert_y", on))
	g.add_child(_invert_y)
	pref_controls["input.invert_y"] = _invert_y

	_add_row_label(g, ScreenWords.w("pause.motion_reduction"))
	_motion_red = CheckBox.new()
	_motion_red.text = ScreenWords.w("pause.disable_head_bob")
	_motion_red.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.motion_reduction", on))
	g.add_child(_motion_red)
	pref_controls["accessibility.motion_reduction"] = _motion_red

	_add_row_label(g, ScreenWords.w("pause.sprint_toggle"))
	_toggle_sprint = CheckBox.new()
	_toggle_sprint.text = ScreenWords.w("pause.toggle")
	_toggle_sprint.toggled.connect(func(on: bool) -> void: set_pref_value("input.toggle_sprint", on))
	g.add_child(_toggle_sprint)
	pref_controls["input.toggle_sprint"] = _toggle_sprint

	_add_row_label(g, ScreenWords.w("pause.crouch_toggle"))
	_toggle_crouch = CheckBox.new()
	_toggle_crouch.text = ScreenWords.w("pause.toggle")
	_toggle_crouch.toggled.connect(func(on: bool) -> void: set_pref_value("input.toggle_crouch", on))
	g.add_child(_toggle_crouch)
	pref_controls["input.toggle_crouch"] = _toggle_crouch

	v.add_child(HSeparator.new())

	# Hamlet showcase controls
	_btn_history = _make_button(ScreenWords.w("pause.toggle_history_control_vs_year"), _on_toggle_history)
	v.add_child(_btn_history)
	_btn_time = _make_button(ScreenWords.w("pause.cycle_time_of_day"), _on_cycle_time)
	v.add_child(_btn_time)
	_btn_camera = _make_button(ScreenWords.w("pause.toggle_1st_3rd_person_camera"), _on_toggle_camera)
	v.add_child(_btn_camera)
	_btn_photo = _make_button(ScreenWords.w("pause.photo_mode_2"), _on_photo_mode)
	_btn_photo.name = "PhotoModeButton"
	v.add_child(_btn_photo)

	var actions_row := (load("res://ui/kit/word_row.gd") as GDScript).new() as Container
	actions_row.name = "HamletPauseActions"
	actions_row.set(&"separation", 12)
	v.add_child(actions_row)

	_btn_resume = _make_button(ScreenWords.w("pause.resume"), func() -> void: close(true), "PrimaryButton")
	actions_row.add_child(_btn_resume)
	_btn_quit = _make_button(ScreenWords.w("pause.quit_to_desktop_2"), _on_quit)
	actions_row.add_child(_btn_quit)

	v.add_child(HSeparator.new())

	var help := Label.new()
	help.name = "HamletPauseHelp"
	# Lane scenes: the controls are listed by F1 in play (key caps from the InputMap); no key names here.
	var help_caps := KeyCapT.action_caps(&"toggle_help", KeyCapT.pad_connected())
	help.text = (ScreenWords.w("pause.the_controls_are_listed_in_play", {"help_caps": help_caps[0]})) if not help_caps.is_empty() else ""
	help.theme_type_variation = "SubtitleLabel"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(help)
	for l: Label in [_title, _status]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# By pad: the focus stands on Resume when the menu opens (it stood nowhere, and no direction found a button).
	PadNavT.attach(_root, {"preferred": func() -> Control: return _btn_resume, "scroll": _column_scroll})


## The frame is as tall as what it holds, up to the safe height of the screen.
func _fit_height() -> void:
	if _column_scroll == null or not is_inside_tree():
		return
	_column_scroll.custom_minimum_size.y = 0.0
	var room := Metrics.safe_rect(Metrics.canvas_size(get_viewport())).size.y - _root.get_combined_minimum_size().y
	_column_scroll.custom_minimum_size.y = minf(_column.get_combined_minimum_size().y, room)
	_root.reset_size()


func _apply_theme() -> void:
	if _root == null:
		return
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size if vp != null else Vector2(1600.0, 900.0)
	var vh: int = int(round(vs.y)) if vs.y > 0.0 else 900
	active_skin_id = SkinLib.resolve_skin_id("pause", {})
	active_spec = SkinLib.get_skin_spec(active_skin_id)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh)
	_root.theme = active_theme
	_root.rotation = 0.0
	_root.custom_minimum_size = Vector2(minf(vs.x * 0.58, 640.0), 0.0)
	if _scroll != null:
		_scroll.custom_minimum_size = Vector2(minf(vs.x * 0.50, 540.0), clampf(vs.y * 0.24, 170.0, 260.0))

	var ground: Color = active_spec["ground_color"]
	var metal: Color = active_spec["metal_color"]
	var accent: Color = active_spec["accent_color"]
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = ground.darkened(0.35)
	slider_bg.border_color = Color(metal.r, metal.g, metal.b, 0.72)
	slider_bg.set_border_width_all(1)
	slider_bg.set_corner_radius_all(2)
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = metal
	slider_fill.set_corner_radius_all(2)
	var slider_hl := StyleBoxFlat.new()
	slider_hl.bg_color = accent
	slider_hl.set_corner_radius_all(2)
	for sl: HSlider in _all_sliders:
		if sl == null:
			continue
		sl.add_theme_stylebox_override("slider", slider_bg)
		sl.add_theme_stylebox_override("grabber_area", slider_fill)
		sl.add_theme_stylebox_override("grabber_area_highlight", slider_hl)
	_fit_height()


func refresh_prefs() -> void:
	var st := _ensure_backing_store()
	if _sens == null:
		return
	var sens_v := float(st.get_pref(player_slot, "input.mouse_sensitivity"))
	var fov_v := float(st.get_pref(player_slot, "camera.fov_deg"))
	var mvol_v := float(st.get_pref(player_slot, "audio.master_volume"))
	var ts_v := float(st.get_pref(player_slot, "accessibility.text_size"))
	_sens.set_value_no_signal(sens_v)
	_sens_label.text = ScreenWords.w("pause.mouse_sensitivity_2", {"sens_v": "%.2f" % [sens_v]})
	_fov.set_value_no_signal(fov_v)
	_fov_label.text = ScreenWords.w("pause.field_of_view_2", {"fov_v": "%.0f" % [fov_v]})
	_master_vol.set_value_no_signal(mvol_v)
	_master_vol_label.text = ScreenWords.w("pause.master_volume_2", {"round": int(round(mvol_v * 100.0))})
	text_scale = clampf(ts_v, 0.85, 1.75)
	_text_size.set_value_no_signal(ts_v)
	_text_size_label.text = ScreenWords.w("pause.text_size_x_2", {"ts_v": "%.2f" % [ts_v]})
	_invert_y.set_pressed_no_signal(bool(st.get_pref(player_slot, "input.invert_y")))
	_motion_red.set_pressed_no_signal(bool(st.get_pref(player_slot, "accessibility.motion_reduction")))
	_toggle_sprint.set_pressed_no_signal(bool(st.get_pref(player_slot, "input.toggle_sprint")))
	_toggle_crouch.set_pressed_no_signal(bool(st.get_pref(player_slot, "input.toggle_crouch")))


func set_pref_value(key: String, value: Variant) -> void:
	var st := _ensure_backing_store()
	var ckey := PrefsT.canonical_key(key)
	var res := st.set_pref(player_slot, ckey, value, true, true)
	if not bool(res.get("ok", false)):
		return
	if ckey == "accessibility.text_size":
		text_scale = clampf(float(res["value"]), 0.85, 1.75)
		_apply_theme()
		AccessibilityLive.apply_ui_scale(self, st, player_slot)   # the text size moves the limit on the scale
	if ckey.begins_with("audio."):
		PrefsT.apply_audio_buses(st, player_slot)
	if input_binder != null and (ckey.begins_with("input.toggle_") or ckey == "input.gamepad_deadzone"):
		input_binder.sync_from_client_prefs(player_slot, st)
	if demo != null and demo.has_method("apply_client_prefs"):
		demo.apply_client_prefs()


func refresh() -> void:
	refresh_prefs()
	if demo == null:
		return
	# The plate shows the place the player knows (place_name: RealmTravelSignpost.HAMLET_PLACE_NAME, the one source);
	# settlement_name is the Chronicle site's (save keys, the people key).
	var shown: Variant = demo.get(&"place_name")
	var sname := String(shown) if shown != null and String(shown) != "" else String(demo.settlement_name)
	var is_ign := int(demo.ignite_year) >= 0
	var mode_s := ScreenWords.w("pause.ign_year_20_fire") if is_ign else ScreenWords.w("pause.ctl_no_fire")
	var day_lbl := String(demo.current_day_label())
	var cam_s := String(demo.current_camera_label())
	var pop := int(demo.npc_actors.size())
	_title.text = ScreenWords.w("pause.paused_2", {"sname": sname})
	# Lane scenes: the player's line (the developer one, with the history and population, under --dev-shortcuts).
	var dev: bool = demo.get(&"_dev_shortcuts") == true   # a stub or older host without the field reads as false
	_status.text = (ScreenWords.w("pause.pop", {"mode_s": mode_s, "pop": pop, "day_lbl": day_lbl, "cam_s": cam_s})) if dev \
		else ScreenWords.w(_DAY_WORDS.get(_day_phase(day_lbl), ScreenWords.w("pause.a_quiet_hour")))
	_btn_history.visible = dev
	_btn_time.visible = dev
	_btn_history.text = InputPrompt.fill(ScreenWords.raw("pause.switch_history_control_no_fire") if is_ign else ScreenWords.raw("pause.switch_history_year_20_fire_ign"))
	_btn_time.text = InputPrompt.fill(ScreenWords.raw("pause.cycle_time_of_day_2", {"day_lbl": day_lbl}))
	_btn_camera.text = InputPrompt.fill(ScreenWords.raw("pause.camera_2", {"cam_s": cam_s})) if dev else ScreenWords.w("pause.camera_3", {"cam_s": cam_s})


const _DAY_WORDS := {
	"Morning Home": "pause.early_morning",
	"Morning Commute": "pause.morning",
	"Work Hours": "pause.midday",
	"Market Green": "pause.afternoon_on_the_green",
}


static func _day_phase(label: String) -> String:
	return label.get_slice(" (", 0)


func open() -> void:
	if visible or demo == null:
		return
	refresh()
	_apply_theme()
	_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if demo.player_ctrl != null:
		demo.player_ctrl.input_enabled = false
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.hold(self, &"pause", true)
	visible = true
	get_tree().paused = true


func close(recapture := true) -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	if demo != null and demo.player_ctrl != null:
		demo.player_ctrl.input_enabled = true
	MouseCaptureOwner.hold(self, &"pause", false)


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


func _on_photo_mode() -> void:
	close(false)
	if demo == null:
		return
	var orch: Variant = demo.get("world_hud")
	if orch == null:
		orch = demo.get("hud_orchestrator")
	if orch is WorldHudOrchestrator:
		(orch as WorldHudOrchestrator).enter_photo_mode()


func _on_quit() -> void:
	get_tree().paused = false
	get_tree().quit(0)


## True while something open closes itself on the back key: a station, an event, a talk, a page or a card of the place,
## or a window outside it (the waypost's journal). The menu asks instead of trusting its place in the tree.
func _back_is_taken() -> bool:
	for holder: StringName in [&"hamlet_stations", &"hamlet_events"]:
		var h: Variant = demo.get(holder)
		if h is Object and is_instance_valid(h) and bool((h as Object).call(&"is_modal_open")):
			return true
	var hub: Variant = demo.get(&"world_hud")
	if hub is WorldHudOrchestrator and (hub as WorldHudOrchestrator).is_any_modal_open():
		return true
	for n: Node in get_tree().get_nodes_in_group(&"back_key_takers"):
		if bool(n.call(&"back_is_taken")):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if demo == null:
		return
	if not visible:
		var orch: Variant = demo.get("world_hud")
		if orch == null:
			orch = demo.get("hud_orchestrator")
		if orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).is_photo_mode_open():
			if event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"pause"):
				(orch as WorldHudOrchestrator).exit_photo_mode()
				get_viewport().set_input_as_handled()
				return
	var want_toggle := false
	if visible:
		want_toggle = event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"pause")
	else:
		want_toggle = event.is_action_pressed(&"pause")
	if not want_toggle:
		return
	if demo.is_automated_mode() or demo.is_rebuilding():
		return
	if not visible and _back_is_taken():
		return
	if visible:
		close(true)
	else:
		open()
	get_viewport().set_input_as_handled()
