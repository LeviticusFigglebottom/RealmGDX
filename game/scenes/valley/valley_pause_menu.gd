class_name ValleyPauseMenu
extends CanvasLayer
## Calm, uncluttered Esc Pause Menu overlay for The Living Valley, styled with Neutral Realm UiSkin.
## Zero player singletons: holds a direct reference to its owning LivingValley scene.

const _SkinLib = preload("res://ui/ui_skin.gd")
const GRAPHICS_QUALITY_SCRIPT := "res://polish/graphics_quality.gd"
const QUALITY_PRESETS: Array[String] = ["Low", "Medium", "High", "Ultra"]

var scene: Node
var text_scale: float = 1.0
var _panel: PanelContainer
var _root_vbox: VBoxContainer
var _main_view: VBoxContainer
var _settings_view: VBoxContainer
var _eyebrow: Label
var _title: Label
var _status: Label
var _feedback_lbl: Label
var _btn_resume: Button
var _btn_journal_map: Button
var _btn_settings: Button
var _btn_save: Button
var _btn_main_menu: Button
var _btn_quit: Button
var _sep_top: HSeparator
var _sep_exit: HSeparator
var _settings_hdr: Label
var _panel_empty_sb: StyleBoxEmpty
var _panel_settings_sb: StyleBoxFlat
var _menu_buttons: Array[Button] = []

# Inline settings widgets (human-readable labels only, zero raw schema keys)
var _opt_quality: OptionButton
var _sld_master: HSlider
var _lbl_master_val: Label
var _sld_music: HSlider
var _lbl_music_val: Label
var _sld_fov: HSlider
var _lbl_fov_val: Label
var _sld_text_scale: HSlider
var _lbl_text_val: Label
var _btn_camera_view: Button
var _btn_settings_back: Button
var _quality_index: int = 2
var _syncing_settings: bool = false
var _was_captured: bool = false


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


static func _make_button(txt: String, cb: Callable, min_sz: Vector2 = Vector2(280, 38)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.rotation = 0.0
	b.pressed.connect(cb)
	return b


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "PauseBackdrop"
	dim.color = Color(0.025, 0.022, 0.02, 0.72)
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
	v.add_theme_constant_override("separation", 10)
	v.rotation = 0.0
	_panel.add_child(v)
	_root_vbox = v

	_eyebrow = Label.new()
	_eyebrow.name = "PauseEyebrow"
	_eyebrow.text = ""
	_eyebrow.theme_type_variation = "SectionLabel"
	_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eyebrow.visible = false
	_eyebrow.rotation = 0.0
	v.add_child(_eyebrow)

	_title = Label.new()
	_title.name = "PauseTitle"
	_title.text = "The Living Valley"
	_title.theme_type_variation = "TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.rotation = 0.0
	v.add_child(_title)

	_status = Label.new()
	_status.name = "PauseSubtitle"
	_status.text = ""
	_status.theme_type_variation = "SubtitleLabel"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.rotation = 0.0
	v.add_child(_status)

	_sep_top = HSeparator.new()
	_sep_top.name = "PauseTopRule"
	_sep_top.custom_minimum_size = Vector2(220.0, 2.0)
	_sep_top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sep_top.rotation = 0.0
	v.add_child(_sep_top)

	# --- Borderless Floating Serif Action Stack ---
	_main_view = VBoxContainer.new()
	_main_view.name = "PauseMainView"
	_main_view.add_theme_constant_override("separation", 6)
	_main_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_main_view.rotation = 0.0
	v.add_child(_main_view)

	_menu_buttons.clear()

	_btn_resume = _make_button("Resume", func() -> void: close(true), Vector2(0, 42))
	_btn_resume.name = "ResumeButton"
	_main_view.add_child(_btn_resume)
	_menu_buttons.append(_btn_resume)

	_btn_journal_map = _make_button("Journal & Map", func() -> void:
		close(false)
		if scene != null:
			if scene.has_method(&"action_open_realm_hub"):
				scene.call(&"action_open_realm_hub", &"journal")
			elif scene.has_method(&"action_toggle_map"):
				scene.call(&"action_toggle_map")
	, Vector2(0, 38))
	_btn_journal_map.name = "JournalMapButton"
	_main_view.add_child(_btn_journal_map)
	_menu_buttons.append(_btn_journal_map)

	_btn_settings = _make_button("Settings", func() -> void: _show_settings_view(true), Vector2(0, 38))
	_btn_settings.name = "SettingsMenuButton"
	_main_view.add_child(_btn_settings)
	_menu_buttons.append(_btn_settings)

	_btn_save = _make_button("Save Journey", func() -> void:
		if scene != null and scene.has_method(&"action_quick_save"):
			scene.call(&"action_quick_save")
		if _feedback_lbl != null:
			_feedback_lbl.text = "Your journey has been recorded."
			_feedback_lbl.visible = true
	, Vector2(0, 38))
	_btn_save.name = "QuickSaveMenuButton"
	_main_view.add_child(_btn_save)
	_menu_buttons.append(_btn_save)

	_sep_exit = HSeparator.new()
	_sep_exit.name = "PauseExitRule"
	_sep_exit.custom_minimum_size = Vector2(160.0, 2.0)
	_sep_exit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sep_exit.rotation = 0.0
	_main_view.add_child(_sep_exit)

	_btn_main_menu = _make_button("Return to Title", func() -> void:
		close(false)
		if scene != null and scene.has_method(&"request_return_to_menu"):
			scene.call(&"request_return_to_menu")
	, Vector2(0, 38))
	_btn_main_menu.name = "MainMenuButton"
	_main_view.add_child(_btn_main_menu)
	_menu_buttons.append(_btn_main_menu)

	_btn_quit = _make_button("Quit to Desktop", func() -> void:
		get_tree().paused = false
		get_tree().quit(0)
	, Vector2(0, 36))
	_btn_quit.name = "QuitDesktopButton"
	_main_view.add_child(_btn_quit)
	_menu_buttons.append(_btn_quit)

	_feedback_lbl = Label.new()
	_feedback_lbl.name = "PauseFeedbackLabel"
	_feedback_lbl.text = ""
	_feedback_lbl.theme_type_variation = "SubtitleLabel"
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.visible = false
	_feedback_lbl.rotation = 0.0
	_main_view.add_child(_feedback_lbl)

	# --- Inline Human-Readable Settings View (hidden until Settings pressed) ---
	_settings_view = VBoxContainer.new()
	_settings_view.name = "PauseSettingsView"
	_settings_view.add_theme_constant_override("separation", 8)
	_settings_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_view.visible = false
	_settings_view.rotation = 0.0
	v.add_child(_settings_view)

	_build_settings_view()


func _build_settings_view() -> void:
	var sec := Label.new()
	sec.name = "PauseSettingsHeader"
	sec.text = "Settings"
	sec.theme_type_variation = "SectionLabel"
	sec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sec.rotation = 0.0
	_settings_view.add_child(sec)
	_settings_hdr = sec

	# Graphics Quality
	var q_row := _make_setting_row("Graphics Quality")
	_opt_quality = OptionButton.new()
	_opt_quality.name = "PauseGraphicsQualityOption"
	_opt_quality.focus_mode = Control.FOCUS_NONE
	_opt_quality.custom_minimum_size = Vector2(160.0, 30.0)
	_opt_quality.rotation = 0.0
	for p_name: String in QUALITY_PRESETS:
		_opt_quality.add_item(p_name)
	_opt_quality.select(_quality_index)
	_opt_quality.item_selected.connect(_on_quality_selected)
	q_row.add_child(_opt_quality)
	_settings_view.add_child(q_row)

	# Master Volume
	var m_row := _make_setting_row("Master Volume")
	_sld_master = _make_slider(0.0, 100.0, 5.0, 80.0, _on_master_volume_changed)
	_sld_master.name = "PauseMasterVolumeSlider"
	_lbl_master_val = _make_value_label("80%")
	m_row.add_child(_sld_master)
	m_row.add_child(_lbl_master_val)
	_settings_view.add_child(m_row)

	# Music Volume
	var mu_row := _make_setting_row("Music Volume")
	_sld_music = _make_slider(0.0, 100.0, 5.0, 70.0, _on_music_volume_changed)
	_sld_music.name = "PauseMusicVolumeSlider"
	_lbl_music_val = _make_value_label("70%")
	mu_row.add_child(_sld_music)
	mu_row.add_child(_lbl_music_val)
	_settings_view.add_child(mu_row)

	# Field of View
	var fov_row := _make_setting_row("Field of View")
	_sld_fov = _make_slider(60.0, 105.0, 1.0, 75.0, _on_fov_changed)
	_sld_fov.name = "PauseFovSlider"
	_lbl_fov_val = _make_value_label("75°")
	fov_row.add_child(_sld_fov)
	fov_row.add_child(_lbl_fov_val)
	_settings_view.add_child(fov_row)

	# Text Size
	var txt_row := _make_setting_row("Text Size")
	_sld_text_scale = _make_slider(85.0, 135.0, 5.0, 100.0, _on_text_scale_changed)
	_sld_text_scale.name = "PauseTextScaleSlider"
	_lbl_text_val = _make_value_label("100%")
	txt_row.add_child(_sld_text_scale)
	txt_row.add_child(_lbl_text_val)
	_settings_view.add_child(txt_row)

	# Camera Perspective
	var cam_row := _make_setting_row("Camera View")
	_btn_camera_view = _make_button("First Person", func() -> void:
		if scene != null and scene.has_method(&"toggle_camera_view"):
			scene.call(&"toggle_camera_view")
		_sync_settings_from_scene()
	, Vector2(160.0, 30.0))
	_btn_camera_view.name = "PauseCameraViewButton"
	_btn_camera_view.size_flags_horizontal = Control.SIZE_SHRINK_END
	cam_row.add_child(_btn_camera_view)
	_settings_view.add_child(cam_row)

	var sep_b := HSeparator.new()
	sep_b.rotation = 0.0
	_settings_view.add_child(sep_b)

	_btn_settings_back = _make_button("Back", func() -> void: _show_settings_view(false), Vector2(0, 36))
	_btn_settings_back.name = "SettingsBackButton"
	_btn_settings_back.theme_type_variation = &"PrimaryButton"
	_settings_view.add_child(_btn_settings_back)


func _make_setting_row(label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.rotation = 0.0
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.rotation = 0.0
	row.add_child(lbl)
	return row


func _make_slider(min_v: float, max_v: float, step_v: float, val: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.value = val
	s.custom_minimum_size = Vector2(140.0, 24.0)
	s.focus_mode = Control.FOCUS_NONE
	s.rotation = 0.0
	s.value_changed.connect(cb)
	return s


func _make_value_label(txt: String) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.custom_minimum_size = Vector2(46.0, 20.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.rotation = 0.0
	return lbl


func _show_settings_view(show_settings: bool, play_sfx: bool = true) -> void:
	if _main_view != null:
		_main_view.visible = not show_settings
	if _settings_view != null:
		_settings_view.visible = show_settings
	_sync_panel_surface(show_settings)
	if show_settings:
		_sync_settings_from_scene()
	if play_sfx:
		_play_pause_foley(&"parchment_turn")


func _sync_panel_surface(settings_open: bool) -> void:
	if _panel == null:
		return
	if settings_open and _panel_settings_sb != null:
		_panel.add_theme_stylebox_override(&"panel", _panel_settings_sb)
	elif _panel_empty_sb != null:
		_panel.add_theme_stylebox_override(&"panel", _panel_empty_sb)


func is_settings_open() -> bool:
	return _settings_view != null and _settings_view.visible


func _get_prefs_store() -> ClientPrefsStore:
	if scene == null:
		return null
	var p: Variant = scene.get("prefs_store")
	return p as ClientPrefsStore if p is ClientPrefsStore else null


func _get_local_slot() -> int:
	if scene != null and scene.get("local_slot") is int:
		return int(scene.get("local_slot"))
	return 0


func _sync_settings_from_scene() -> void:
	_syncing_settings = true
	var prefs := _get_prefs_store()
	var sl := _get_local_slot()
	if prefs != null:
		var mv_v: Variant = prefs.get_pref(sl, "audio.master_volume")
		var muv_v: Variant = prefs.get_pref(sl, "audio.music_volume")
		var fov_v_raw: Variant = prefs.get_pref(sl, "camera.fov_deg")
		var ts_v: Variant = prefs.get_pref(sl, "accessibility.text_size")
		var mv := int(roundf(clampf(float(mv_v if mv_v != null else 0.80), 0.0, 1.0) * 100.0))
		var muv := int(roundf(clampf(float(muv_v if muv_v != null else 0.70), 0.0, 1.0) * 100.0))
		var fov_v := clampf(float(fov_v_raw if fov_v_raw != null else 75.0), 60.0, 105.0)
		var ts_pct := int(roundf(clampf(float(ts_v if ts_v != null else text_scale), 0.85, 1.35) * 100.0))
		if _sld_master != null:
			_sld_master.value = float(mv)
		if _lbl_master_val != null:
			_lbl_master_val.text = "%d%%" % mv
		if _sld_music != null:
			_sld_music.value = float(muv)
		if _lbl_music_val != null:
			_lbl_music_val.text = "%d%%" % muv
		if _sld_fov != null:
			_sld_fov.value = fov_v
		if _lbl_fov_val != null:
			_lbl_fov_val.text = "%d°" % int(roundf(fov_v))
		if _sld_text_scale != null:
			_sld_text_scale.value = float(ts_pct)
		if _lbl_text_val != null:
			_lbl_text_val.text = "%d%%" % ts_pct
	if _opt_quality != null:
		_opt_quality.select(clampi(_quality_index, 0, QUALITY_PRESETS.size() - 1))
	if _btn_camera_view != null and scene != null and scene.has_method(&"current_camera_label"):
		var raw_cam := String(scene.call(&"current_camera_label"))
		_btn_camera_view.text = "Third Person" if raw_cam.find("3rd") >= 0 else "First Person"
	_syncing_settings = false


func _on_quality_selected(idx: int) -> void:
	if _syncing_settings:
		return
	_quality_index = clampi(idx, 0, QUALITY_PRESETS.size() - 1)
	if ResourceLoader.exists(GRAPHICS_QUALITY_SCRIPT):
		var gq_res: Variant = ResourceLoader.load(GRAPHICS_QUALITY_SCRIPT)
		if gq_res is Script:
			var gq_scr := gq_res as Script
			var preset_name := QUALITY_PRESETS[_quality_index].to_lower()
			if gq_scr.has_method(&"apply_preset"):
				gq_scr.call(&"apply_preset", preset_name, get_viewport())


func _on_master_volume_changed(val: float) -> void:
	if _lbl_master_val != null:
		_lbl_master_val.text = "%d%%" % int(roundf(val))
	if _syncing_settings:
		return
	var prefs := _get_prefs_store()
	if prefs != null:
		prefs.set_pref(_get_local_slot(), "audio.master_volume", clampf(val / 100.0, 0.0, 1.0))


func _on_music_volume_changed(val: float) -> void:
	if _lbl_music_val != null:
		_lbl_music_val.text = "%d%%" % int(roundf(val))
	if _syncing_settings:
		return
	var prefs := _get_prefs_store()
	if prefs != null:
		prefs.set_pref(_get_local_slot(), "audio.music_volume", clampf(val / 100.0, 0.0, 1.0))


func _on_fov_changed(val: float) -> void:
	if _lbl_fov_val != null:
		_lbl_fov_val.text = "%d°" % int(roundf(val))
	if _syncing_settings:
		return
	var prefs := _get_prefs_store()
	if prefs != null:
		prefs.set_pref(_get_local_slot(), "camera.fov_deg", clampf(val, 60.0, 105.0))


func _on_text_scale_changed(val: float) -> void:
	if _lbl_text_val != null:
		_lbl_text_val.text = "%d%%" % int(roundf(val))
	if _syncing_settings:
		return
	var ns := clampf(val / 100.0, 0.85, 1.35)
	set_text_scale(ns)
	var prefs := _get_prefs_store()
	if prefs != null:
		prefs.set_pref(_get_local_slot(), "accessibility.text_size", ns)


func _apply_theme() -> void:
	if _panel == null:
		return
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size if vp != null else Vector2(1600.0, 900.0)
	var vw := int(round(vs.x)) if vs.x > 0.0 else 1600
	var vh := int(round(vs.y)) if vs.y > 0.0 else 900
	var compact := (vh <= 760 or vw <= 1320 or text_scale >= 1.25)
	var max_safe_scale := 1.08 if vh <= 760 else 1.24
	var eff_scale := clampf(text_scale, 0.75, max_safe_scale)
	var skin_id := _SkinLib.resolve_skin_id("pause", {})
	_panel.theme = _SkinLib.build_theme(skin_id, eff_scale, vh)

	# Sleek borderless floating pause container (zero dark-brown wallpaper box!)
	_panel_empty_sb = StyleBoxEmpty.new()
	_panel_empty_sb.content_margin_left = 24.0
	_panel_empty_sb.content_margin_right = 24.0
	_panel_empty_sb.content_margin_top = 18.0
	_panel_empty_sb.content_margin_bottom = 18.0

	# Soft translucent smoked-ink card used only for the inline Settings sub-view
	_panel_settings_sb = StyleBoxFlat.new()
	_panel_settings_sb.bg_color = Color(0.055, 0.048, 0.042, 0.88)
	_panel_settings_sb.border_color = Color(0.84, 0.69, 0.40, 0.34)
	_panel_settings_sb.set_border_width_all(1)
	_panel_settings_sb.set_corner_radius_all(4)
	_panel_settings_sb.content_margin_left = 28.0
	_panel_settings_sb.content_margin_right = 28.0
	_panel_settings_sb.content_margin_top = 22.0
	_panel_settings_sb.content_margin_bottom = 22.0
	_sync_panel_surface(is_settings_open())

	var target_w := clampf(float(vw) - 120.0, 360.0, 420.0 if compact else 460.0)
	_panel.custom_minimum_size = Vector2(target_w, 0.0)
	if _root_vbox != null:
		_root_vbox.add_theme_constant_override("separation", 8 if compact else 11)
	if _main_view != null:
		_main_view.add_theme_constant_override("separation", 5 if compact else 7)

	# Luminous gilded ivory title & italic subtitle
	if _title != null:
		var t_font := _SkinLib.tracked_font(_SkinLib.FONT_TITLE_CINZEL, 3)
		if t_font != null:
			_title.add_theme_font_override(&"font", t_font)
		_title.add_theme_font_size_override(&"font_size", 28 if compact else 34)
		_title.add_theme_color_override(&"font_color", Color.html("#f6ecd4"))
		_title.add_theme_color_override(&"font_shadow_color", Color(0.02, 0.015, 0.01, 0.86))
		_title.add_theme_constant_override(&"shadow_offset_x", 0)
		_title.add_theme_constant_override(&"shadow_offset_y", 2)
		_title.add_theme_constant_override(&"shadow_outline_size", 5)

	if _status != null:
		var s_font := _SkinLib.load_font(_SkinLib.FONT_BODY_ITALIC)
		if s_font != null:
			_status.add_theme_font_override(&"font", s_font)
		_status.add_theme_font_size_override(&"font_size", 15 if compact else 17)
		_status.add_theme_color_override(&"font_color", Color(0.88, 0.82, 0.70, 0.88))

	# Subtle antique-gold hairline dividers
	var gold_rule := StyleBoxFlat.new()
	gold_rule.bg_color = Color(0.85, 0.70, 0.40, 0.50)
	gold_rule.content_margin_top = 1.0
	gold_rule.content_margin_bottom = 0.0
	if _sep_top != null:
		_sep_top.add_theme_stylebox_override(&"separator", gold_rule)
	if _sep_exit != null:
		var quiet_rule := gold_rule.duplicate() as StyleBoxFlat
		quiet_rule.bg_color = Color(0.85, 0.70, 0.40, 0.30)
		_sep_exit.add_theme_stylebox_override(&"separator", quiet_rule)

	# Borderless centered serif buttons with soft warm gilded hover wash
	var btn_font := _SkinLib.tracked_font(_SkinLib.FONT_TITLE_CINZEL_SEMIBOLD, 2)
	var b_norm := StyleBoxEmpty.new()
	b_norm.content_margin_left = 18.0
	b_norm.content_margin_right = 18.0
	b_norm.content_margin_top = 6.0
	b_norm.content_margin_bottom = 6.0

	var b_hover := StyleBoxFlat.new()
	b_hover.bg_color = Color(0.88, 0.72, 0.38, 0.14)
	b_hover.border_color = Color(0.92, 0.77, 0.44, 0.65)
	b_hover.border_width_top = 1
	b_hover.border_width_bottom = 1
	b_hover.border_width_left = 0
	b_hover.border_width_right = 0
	b_hover.content_margin_left = 18.0
	b_hover.content_margin_right = 18.0
	b_hover.content_margin_top = 6.0
	b_hover.content_margin_bottom = 6.0

	var b_pressed := StyleBoxFlat.new()
	b_pressed.bg_color = Color(0.88, 0.72, 0.38, 0.24)
	b_pressed.border_color = Color(0.98, 0.85, 0.52, 0.88)
	b_pressed.border_width_top = 1
	b_pressed.border_width_bottom = 1
	b_pressed.border_width_left = 0
	b_pressed.border_width_right = 0
	b_pressed.content_margin_left = 18.0
	b_pressed.content_margin_right = 18.0
	b_pressed.content_margin_top = 6.0
	b_pressed.content_margin_bottom = 6.0

	var btn_h := 34.0 if compact else 38.0
	var base_fs := 16 if compact else 18
	for b: Button in _menu_buttons:
		if b != null and is_instance_valid(b):
			var is_res := (b == _btn_resume)
			b.custom_minimum_size = Vector2(0.0, (40.0 if compact else 44.0) if is_res else btn_h)
			b.theme_type_variation = &""
			if btn_font != null:
				b.add_theme_font_override(&"font", btn_font)
			b.add_theme_font_size_override(&"font_size", (base_fs + 2) if is_res else base_fs)
			b.add_theme_stylebox_override(&"normal", b_norm)
			b.add_theme_stylebox_override(&"disabled", b_norm)
			b.add_theme_stylebox_override(&"hover", b_hover)
			b.add_theme_stylebox_override(&"pressed", b_pressed)
			b.add_theme_stylebox_override(&"focus", b_hover)
			b.add_theme_color_override(&"font_color", Color.html("#f7edd6") if is_res else Color.html("#e1d8c5"))
			b.add_theme_color_override(&"font_hover_color", Color.html("#ffe8aa"))
			b.add_theme_color_override(&"font_pressed_color", Color.html("#fff3cf"))
			b.add_theme_color_override(&"font_focus_color", Color.html("#ffe8aa"))
			b.add_theme_color_override(&"font_outline_color", Color(0.02, 0.015, 0.01, 0.72))
			b.add_theme_constant_override(&"outline_size", 2)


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
	if _feedback_lbl != null:
		_feedback_lbl.visible = false
		_feedback_lbl.text = ""
	if scene == null or scene.session == null or scene.session.chronicle == null:
		return
	var sname: String = scene.session.settlement_name()
	_title.text = sname if sname != "" else "The Living Valley"
	var date_str := String(scene.session.chronicle.call(&"get_date"))
	var time_str := _format_time_of_day()
	_status.text = ("%s · %s" % [date_str, time_str]) if time_str != "" else date_str


func _format_time_of_day() -> String:
	if scene == null:
		return ""
	var atmo: Variant = scene.get("atmosphere_rig")
	if atmo != null and atmo is Object and (atmo as Object).get("hour_of_day") != null:
		var h := float((atmo as Object).get("hour_of_day"))
		if h < 6.0 or h >= 21.0:
			return "Night"
		if h < 9.0:
			return "Morning"
		if h < 13.0:
			return "Midday"
		if h < 17.5:
			return "Afternoon"
		if h < 20.0:
			return "Dusk"
		return "Evening"
	return ""


func open() -> void:
	if visible or scene == null:
		return
	_show_settings_view(false, false)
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
	_show_settings_view(false, false)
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
	if visible and is_settings_open():
		_show_settings_view(false)
		get_viewport().set_input_as_handled()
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
