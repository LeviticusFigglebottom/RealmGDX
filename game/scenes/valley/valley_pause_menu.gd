class_name ValleyPauseMenu
extends CanvasLayer
## Esc Pause / Help Menu overlay for the playable Living Valley scene, styled with Neutral Realm UiSkin.
## Zero player singletons: holds a direct reference to its owning LivingValley scene.

const _SkinLib = preload("res://ui/ui_skin.gd")

var scene: Node
var text_scale: float = 1.0
var _panel: PanelContainer
var _root_vbox: VBoxContainer
var _grid: GridContainer
var _title: Label
var _status: Label
var _help_label: Label
var _btn_resume: Button
var _btn_codex: Button
var _btn_almanac: Button
var _btn_photo: Button
var _btn_main_menu: Button
var _btn_quit: Button
var _grid_buttons: Array[Button] = []
var _was_captured := false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	PlayerController._ensure_actions()
	_build()
	_apply_theme()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_theme):
		vp.size_changed.connect(_apply_theme)
	visible = false


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_theme):
		vp.size_changed.disconnect(_apply_theme)


static func _make_button(txt: String, cb: Callable, min_sz: Vector2 = Vector2(290, 32)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.rotation = 0.0
	b.pressed.connect(cb)
	return b


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "PauseBackdrop"
	dim.color = Color(0.05, 0.04, 0.03, 0.56)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.rotation = 0.0
	add_child(dim)

	var center := CenterContainer.new()
	center.name = "PauseCenter"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.rotation = 0.0
	add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "PauseRoot"
	_panel.rotation = 0.0
	center.add_child(_panel)

	var v := VBoxContainer.new()
	v.name = "PauseColumn"
	v.add_theme_constant_override("separation", 7)
	v.rotation = 0.0
	_panel.add_child(v)
	_root_vbox = v

	var eyebrow := Label.new()
	eyebrow.text = "THE REALM · PAUSED"
	eyebrow.theme_type_variation = "SectionLabel"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.rotation = 0.0
	v.add_child(eyebrow)

	_title = Label.new()
	_title.text = "The Living Valley"
	_title.theme_type_variation = "TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.rotation = 0.0
	v.add_child(_title)

	_status = Label.new()
	_status.text = ""
	_status.theme_type_variation = "SubtitleLabel"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.rotation = 0.0
	v.add_child(_status)

	var sep_top := HSeparator.new()
	sep_top.rotation = 0.0
	v.add_child(sep_top)

	_btn_resume = _make_button("Resume", func() -> void: close(true), Vector2(0, 38))
	_btn_resume.name = "ResumeButton"
	_btn_resume.theme_type_variation = &"PrimaryButton"
	v.add_child(_btn_resume)

	_grid = GridContainer.new()
	_grid.name = "PauseActionGrid"
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 6)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.rotation = 0.0
	v.add_child(_grid)

	var hdr_left := Label.new()
	hdr_left.name = "PauseRealmHeader"
	hdr_left.text = "REALM SCREENS & LORE"
	hdr_left.theme_type_variation = "SectionLabel"
	hdr_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.rotation = 0.0
	_grid.add_child(hdr_left)

	var hdr_right := Label.new()
	hdr_right.name = "PauseWorldHeader"
	hdr_right.text = "WORLD, TRAVEL & SAVES"
	hdr_right.theme_type_variation = "SectionLabel"
	hdr_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hdr_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_right.rotation = 0.0
	_grid.add_child(hdr_right)

	_grid_buttons.clear()

	# Row 1: Realm Hub | Next Valley Hamlet
	var btn_hub := _make_button("10-Screen Realm Hub [J/I/M/K/L]", func() -> void:
		close(false)
		if scene != null and scene.has_method(&"action_open_realm_hub"):
			scene.call(&"action_open_realm_hub", &"journal"))
	btn_hub.name = "RealmHubMenuButton"
	_grid.add_child(btn_hub)
	_grid_buttons.append(btn_hub)

	var btn_hamlet := _make_button("Next Valley Hamlet [F5]", func() -> void:
		close(true)
		if scene != null: scene.action_cycle_hamlet())
	btn_hamlet.name = "NextHamletMenuButton"
	_grid.add_child(btn_hamlet)
	_grid_buttons.append(btn_hamlet)

	# Row 2: Illustrated World Codex | Quick Save
	_btn_codex = _make_button("Illustrated World Codex (850+ Entries)", func() -> void:
		close(false)
		if scene != null and scene.has_method(&"action_open_codex"):
			scene.call(&"action_open_codex"))
	_btn_codex.name = "CodexMenuButton"
	_grid.add_child(_btn_codex)
	_grid_buttons.append(_btn_codex)

	var btn_qsave := _make_button("Quick Save (.rlmsav) [F6]", func() -> void:
		close(true)
		if scene != null: scene.action_quick_save())
	btn_qsave.name = "QuickSaveMenuButton"
	_grid.add_child(btn_qsave)
	_grid_buttons.append(btn_qsave)

	# Row 3: 4-Season Lunar Almanac | Quick Load
	_btn_almanac = _make_button("4-Season Lunar Almanac (G-48)", func() -> void:
		close(true)
		if scene != null and scene.has_method(&"action_toggle_season_almanac"):
			scene.call(&"action_toggle_season_almanac"))
	_btn_almanac.name = "AlmanacMenuButton"
	_grid.add_child(_btn_almanac)
	_grid_buttons.append(_btn_almanac)

	var btn_qload := _make_button("Quick Load (.rlmsav) [F9]", func() -> void:
		close(true)
		if scene != null: scene.action_quick_load())
	btn_qload.name = "QuickLoadMenuButton"
	_grid.add_child(btn_qload)
	_grid_buttons.append(btn_qload)

	# Row 4: Chronicle Book | Toggle Camera
	var btn_book := _make_button("In-Inn Chronicle Book [B]", func() -> void:
		close(false)
		if scene != null: scene.action_toggle_book())
	btn_book.name = "ChronicleBookMenuButton"
	_grid.add_child(btn_book)
	_grid_buttons.append(btn_book)

	var btn_cam := _make_button("1st / 3rd Person Camera [V]", func() -> void:
		if scene != null: scene.toggle_camera_view()
		refresh())
	btn_cam.name = "CameraToggleMenuButton"
	_grid.add_child(btn_cam)
	_grid_buttons.append(btn_cam)

	# Row 5: Valley Map, Quests & Journal | Photo Mode
	var btn_map := _make_button("Valley Map, Quests & Journal", func() -> void:
		close(false)
		if scene != null: scene.action_toggle_map())
	btn_map.name = "ValleyMapMenuButton"
	_grid.add_child(btn_map)
	_grid_buttons.append(btn_map)

	_btn_photo = _make_button("Photo Mode [P]", func() -> void:
		close(false)
		if scene != null and scene.has_method(&"action_toggle_photo_mode"):
			scene.call(&"action_toggle_photo_mode", true)
		elif scene != null:
			var orch: Variant = scene.get("hud_orchestrator")
			if orch is WorldHudOrchestrator:
				(orch as WorldHudOrchestrator).enter_photo_mode())
	_btn_photo.name = "PhotoModeButton"
	_grid.add_child(_btn_photo)
	_grid_buttons.append(_btn_photo)

	# Row 6: Worldline Divergence | Notice Board & Contracts
	var btn_worldline := _make_button("Worldline Divergence [F8]", func() -> void:
		close(false)
		if scene != null: scene.action_toggle_worldline())
	btn_worldline.name = "WorldlineMenuButton"
	_grid.add_child(btn_worldline)
	_grid_buttons.append(btn_worldline)

	var btn_board := _make_button("Notice Board & Contracts", func() -> void:
		close(false)
		if scene != null and scene.has_method(&"action_open_notice_board"):
			scene.call(&"action_open_notice_board"))
	btn_board.name = "NoticeBoardMenuButton"
	_grid.add_child(btn_board)
	_grid_buttons.append(btn_board)

	var sep_mid := HSeparator.new()
	sep_mid.rotation = 0.0
	v.add_child(sep_mid)

	var exit_row := HBoxContainer.new()
	exit_row.name = "PauseExitRow"
	exit_row.add_theme_constant_override("separation", 10)
	exit_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exit_row.rotation = 0.0
	v.add_child(exit_row)

	_btn_main_menu = _make_button("Return to Main Menu", func() -> void:
		close(false)
		if scene != null and scene.has_method(&"request_return_to_menu"):
			scene.call(&"request_return_to_menu"), Vector2(0, 34))
	_btn_main_menu.name = "MainMenuButton"
	exit_row.add_child(_btn_main_menu)

	_btn_quit = _make_button("Quit to Desktop", func() -> void:
		get_tree().paused = false
		get_tree().quit(0), Vector2(0, 34))
	_btn_quit.name = "QuitDesktopButton"
	exit_row.add_child(_btn_quit)

	var sep_bot := HSeparator.new()
	sep_bot.rotation = 0.0
	v.add_child(sep_bot)

	_help_label = Label.new()
	_help_label.name = "PauseControlsFooter"
	_help_label.text = (
		"WASD Move · Mouse Look · E Interact/Waystones · V Camera · J/I/M/K/L Hub\n"
		+ "O Codex · T Almanac · B Book · F6/F9 Save/Load · ~ Console · P Photo · Esc Pause"
	)
	_help_label.theme_type_variation = "SubtitleLabel"
	_help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help_label.add_theme_font_size_override("font_size", 13)
	_help_label.rotation = 0.0
	v.add_child(_help_label)


func _apply_theme() -> void:
	if _panel == null:
		return
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size if vp != null else Vector2(1600.0, 900.0)
	var vw := int(round(vs.x)) if vs.x > 0.0 else 1600
	var vh := int(round(vs.y)) if vs.y > 0.0 else 900
	var compact := (vh <= 760 or vw <= 1320 or text_scale >= 1.30)
	var max_safe_scale := 1.08 if vh <= 760 else 1.26
	var eff_scale := clampf(text_scale, 0.75, max_safe_scale)
	var skin_id := _SkinLib.resolve_skin_id("pause", {})
	_panel.theme = _SkinLib.build_theme(skin_id, eff_scale, vh)
	var target_w := clampf(float(vw) - 80.0, 580.0, 720.0 if compact else 780.0)
	_panel.custom_minimum_size = Vector2(target_w, 0.0)
	if _root_vbox != null:
		_root_vbox.add_theme_constant_override("separation", 5 if compact else 7)
	if _grid != null:
		_grid.add_theme_constant_override("h_separation", 8 if compact else 10)
		_grid.add_theme_constant_override("v_separation", 4 if compact else 6)
	var btn_h := 28.0 if compact else 32.0
	var col_w := maxf(240.0, (target_w - 72.0) * 0.5)
	for b: Button in _grid_buttons:
		if b != null and is_instance_valid(b):
			b.custom_minimum_size = Vector2(col_w, btn_h)
	if _btn_resume != null:
		_btn_resume.custom_minimum_size = Vector2(0.0, 34.0 if compact else 38.0)
	if _btn_main_menu != null:
		_btn_main_menu.custom_minimum_size = Vector2(0.0, 30.0 if compact else 34.0)
	if _btn_quit != null:
		_btn_quit.custom_minimum_size = Vector2(0.0, 30.0 if compact else 34.0)
	if _help_label != null:
		_help_label.custom_minimum_size = Vector2(target_w - 56.0, 0.0)
		_help_label.add_theme_font_size_override("font_size", 11 if compact else 13)


func set_text_scale(new_scale: float) -> void:
	text_scale = clampf(new_scale, 0.75, 1.50)
	_apply_theme()


func get_panel_rect() -> Rect2:
	if _panel == null or not is_instance_valid(_panel):
		return Rect2()
	return _panel.get_global_rect()


func fits_viewport(vp_override: Vector2 = Vector2.ZERO) -> bool:
	if _panel == null or not is_instance_valid(_panel):
		return false
	var vs := vp_override
	if vs == Vector2.ZERO:
		var vp := get_viewport()
		vs = vp.get_visible_rect().size if vp != null else Vector2(1600.0, 900.0)
	var min_sz := _panel.get_combined_minimum_size()
	if min_sz.x > vs.x or min_sz.y > vs.y:
		return false
	var r := _panel.get_global_rect()
	if r.size.x > 0.0 and r.size.y > 0.0:
		return r.position.x >= -1.0 and r.position.y >= -1.0 and r.end.x <= vs.x + 1.0 and r.end.y <= vs.y + 1.0
	return true


func refresh() -> void:
	if _btn_main_menu != null and scene != null and scene.has_method(&"can_return_to_menu"):
		_btn_main_menu.visible = bool(scene.call(&"can_return_to_menu"))
	if _btn_codex != null:
		_btn_codex.text = "Illustrated World Codex (850+ Entries)"
	if scene == null or scene.session == null or scene.session.chronicle == null:
		return
	var sname: String = scene.session.settlement_name()
	_title.text = "Paused — %s" % sname
	var th_id := String(scene.get("active_theme_id")) if scene.get("active_theme_id") != null else ""
	var th_suffix := ("  |  Theme: %s" % th_id.capitalize()) if th_id != "" else ""
	_status.text = "%s  |  %s  |  Camera: %s%s" % [
		String(scene.session.chronicle.call(&"get_date")),
		String(scene.world.biome_id) if scene.world != null else "",
		String(scene.current_camera_label()),
		th_suffix,
	]


func open() -> void:
	if visible or scene == null:
		return
	refresh()
	_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if scene.hud != null and scene.hud.is_any_overlay_open():
		scene.hud.close_all_overlays()
	if scene.player_ctrl != null:
		scene.player_ctrl.input_enabled = false
	if scene.hud != null:
		scene.hud.set_suppressed(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_play_pause_foley(&"panel_open")
	get_tree().paused = true


func close(recapture := true) -> void:
	if not visible:
		return
	visible = false
	_play_pause_foley(&"panel_close")
	get_tree().paused = false
	if scene != null and scene.has_method(&"sync_modal_input_state"):
		scene.call(&"sync_modal_input_state", recapture)
	else:
		if scene != null and scene.player_ctrl != null:
			scene.player_ctrl.input_enabled = true
		if scene != null and scene.hud != null:
			scene.hud.set_suppressed(false)
		if recapture and DisplayServer.get_name() != "headless" and (scene == null or not scene.is_automated_mode()):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if scene == null:
		return
	var orch_pre: Variant = scene.get("hud_orchestrator")
	if not visible and orch_pre is WorldHudOrchestrator and (orch_pre as WorldHudOrchestrator).is_photo_mode_open():
		var back_or_pause := (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
			or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause"))
		if back_or_pause:
			(orch_pre as WorldHudOrchestrator).exit_photo_mode()
			if scene.has_method(&"sync_modal_input_state"):
				scene.call(&"sync_modal_input_state", true)
			get_viewport().set_input_as_handled()
			return
	var want_toggle := false
	if visible:
		want_toggle = (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
			or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause"))
	else:
		want_toggle = InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")
	if not want_toggle:
		return
	if scene.is_automated_mode():
		return
	var orch: Variant = scene.get("hud_orchestrator")
	if orch is WorldHudOrchestrator and (
		(orch as WorldHudOrchestrator).is_screens_open()
		or (orch as WorldHudOrchestrator).is_dev_console_open()
		or (orch as WorldHudOrchestrator).is_atlas_open()
		or (orch as WorldHudOrchestrator).is_codex_open()
		or (orch as WorldHudOrchestrator).is_notice_board_open()
	):
		(orch as WorldHudOrchestrator).close_screens()
		(orch as WorldHudOrchestrator).set_dev_console_open(false)
		(orch as WorldHudOrchestrator).close_atlas()
		(orch as WorldHudOrchestrator).close_codex()
		(orch as WorldHudOrchestrator).close_notice_board()
		if scene.has_method(&"sync_modal_input_state"):
			scene.call(&"sync_modal_input_state", true)
		get_viewport().set_input_as_handled()
		return
	if scene.hud != null and scene.hud.is_any_overlay_open():
		scene.hud.close_all_overlays()
		if scene.has_method(&"sync_modal_input_state"):
			scene.call(&"sync_modal_input_state", true)
		get_viewport().set_input_as_handled()
		return
	if visible:
		close(true)
	else:
		open()
	get_viewport().set_input_as_handled()


func _play_pause_foley(action: StringName) -> void:
	if scene == null:
		return
	var orch: Variant = scene.get("hud_orchestrator")
	if orch is WorldHudOrchestrator:
		(orch as WorldHudOrchestrator).play_ui_foley(action)
		return
	var ab: Variant = scene.get("audio_bridge")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		var was_muted := AudioServer.is_bus_mute(0)
		var sl := int(scene.get("local_slot")) if scene.get("local_slot") is int else 0
		(ab as WorldAudioBridge).on_ui_event(action, sl)
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
