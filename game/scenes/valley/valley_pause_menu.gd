class_name ValleyPauseMenu
extends CanvasLayer
## Esc pause menu for The Living Valley (docs/UI_GODOT_AUDIT_SPEC.md S05, plate docs/ui-mockups/pause.html):
## a carved gilt arch docked at the left safe edge over a 50% dim, so the world stays visible to the right.
## "Settings" opens the shared SettingsWindow (res://ui/settings_window.gd) beside the column on this layer.
## Zero player singletons: holds a direct reference to its owning LivingValley scene.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const UiWindow := preload("res://ui/kit/ui_window.gd")
const SettingsWindow := preload("res://ui/settings_window.gd")

const COLUMN_W := 400.0
const COLUMN_H := 836.0
const SETTINGS_GAP := 16.0
const DIM_ALPHA := 0.5
const DEFAULT_PLACE := "valley.pause_menu.the_living_valley"

var scene: Node
var text_scale: float = 1.0
var dark_place: bool = false
var _dim: ColorRect
var _panel: PanelContainer
var _root_vbox: VBoxContainer
var _main_view: VBoxContainer
var _menu_scroll: ScrollContainer
var _eyebrow: Label
var _title: Label
var _status: Label
var _feedback_lbl: Label
var _btn_resume: Button
var _btn_journal_map: Button
var _btn_settings: Button
var _btn_save: Button
var _btn_photo: Button
var _btn_codex: Button
var _btn_ledger: Button = null
var _btn_almanac: Button
var _btn_main_menu: Button
var _btn_quit: Button
var _sep_top: HSeparator
var _sep_exit: HSeparator
var _menu_buttons: Array[Button] = []
var _settings: SettingsWindow = null
var _settings_quiet: bool = false
var _effective_scale: float = 1.0
var _was_captured: bool = false
var _leave_q: LeaveQuestion = null


func _ready() -> void:
	layer = Metrics.LAYER_PAUSE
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


static func _make_button(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	return b


func _build() -> void:
	_dim = ColorRect.new()
	_dim.name = "PauseDim"
	_dim.color = Color(0.02, 0.015, 0.012, DIM_ALPHA)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.set_meta(&"ui_full_bleed", true)
	add_child(_dim)

	_panel = PanelContainer.new()
	_panel.name = "PauseRoot"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_panel)

	var v := VBoxContainer.new()
	v.name = "PauseColumn"
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	_panel.add_child(v)
	_root_vbox = v

	_eyebrow = Label.new()
	_eyebrow.name = "PauseEyebrow"
	_eyebrow.text = ScreenWords.w("valley.pause_menu.at_rest_in")
	_eyebrow.theme_type_variation = &"SectionLabel"
	_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eyebrow.clip_text = true
	v.add_child(_eyebrow)

	_title = Label.new()
	_title.name = "PauseTitle"
	_title.text = ScreenWords.w(DEFAULT_PLACE)
	_title.theme_type_variation = &"TitleLabel"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(_title)

	_status = Label.new()
	_status.name = "PauseSubtitle"
	_status.text = ""
	_status.theme_type_variation = &"SubtitleLabel"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(_status)

	_sep_top = HSeparator.new()
	_sep_top.name = "PauseTopRule"
	_sep_top.custom_minimum_size = Vector2(200.0, 0.0)
	_sep_top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sep_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_sep_top)

	_main_view = VBoxContainer.new()
	_main_view.name = "PauseMainView"
	_main_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# On a canvas too low for the column even at its tightest the buttons scroll; else this holds them and does nothing.
	_menu_scroll = ScrollContainer.new()
	_menu_scroll.name = "PauseMenuScroll"
	_menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_menu_scroll.follow_focus = true
	_menu_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(_menu_scroll)
	# The buttons and the question that takes their place share the scroll: under it, the question ran off the screen.
	var list := VBoxContainer.new()
	list.name = "PauseMenuList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_scroll.add_child(list)
	list.add_child(_main_view)

	_menu_buttons.clear()

	_btn_resume = _make_button(ScreenWords.w("valley.pause_menu.resume"), func() -> void: close(true))
	_btn_resume.name = "ResumeButton"
	_btn_resume.theme_type_variation = &"PrimaryButton"
	_main_view.add_child(_btn_resume)
	_menu_buttons.append(_btn_resume)

	_btn_journal_map = _make_button(ThemeData.word("pause.journal", ScreenWords.w("valley.pause_menu.journal_map")), func() -> void:
		close(false)
		if scene != null:
			if scene.has_method(&"action_open_realm_hub"):
				scene.call(&"action_open_realm_hub", &"journal")
			elif scene.has_method(&"action_toggle_map"):
				scene.call(&"action_toggle_map")
	)
	_btn_journal_map.name = "JournalMapButton"
	_main_view.add_child(_btn_journal_map)
	_menu_buttons.append(_btn_journal_map)

	# The way to the codex and to the almanac: neither has a key or a page of its own.
	_btn_codex = _make_button(ScreenWords.w("valley.pause_menu.codex"), func() -> void:
		close(false)
		if scene != null and scene.has_method(&"action_open_codex"):
			scene.call(&"action_open_codex"))
	_btn_codex.name = "CodexMenuButton"
	_main_view.add_child(_btn_codex)
	_btn_codex.visible = ThemeTown.offers("page:codex")
	_menu_buttons.append(_btn_codex)

	# Stage 3: the Realm Ledger (every page of the realm: crafts, homestead, court, the fight, mods) from the pause menu.
	_btn_ledger = _make_button(ScreenWords.w("valley.pause_menu.realm_ledger"), func() -> void:
		close(true)
		if scene != null and scene.has_method(&"action_toggle_realm_ledger"):
			scene.call(&"action_toggle_realm_ledger"))
	_btn_ledger.name = "LedgerMenuButton"
	_main_view.add_child(_btn_ledger)
	_btn_ledger.visible = ThemeTown.offers("page:ledger")
	_menu_buttons.append(_btn_ledger)

	_btn_almanac = _make_button(ScreenWords.w("valley.pause_menu.almanac"), func() -> void:
		close(true)
		if scene != null and scene.has_method(&"action_toggle_season_almanac"):
			scene.call(&"action_toggle_season_almanac", true))
	_btn_almanac.name = "AlmanacMenuButton"
	_main_view.add_child(_btn_almanac)
	_btn_almanac.visible = ThemeTown.offers("page:almanac")
	_menu_buttons.append(_btn_almanac)

	_btn_settings = _make_button(ScreenWords.w("valley.pause_menu.settings"), func() -> void: _show_settings_view(not is_settings_open()))
	_btn_settings.name = "SettingsMenuButton"
	_main_view.add_child(_btn_settings)
	_menu_buttons.append(_btn_settings)

	_btn_save = _make_button(ScreenWords.w("valley.pause_menu.save_journey"), func() -> void:
		if scene == null or not scene.has_method(&"action_quick_save_behind"):
			_saved({})
			return
		var r: Variant = scene.call(&"action_quick_save_behind", _saved)
		if r is Dictionary and bool((r as Dictionary).get("started", false)):
			_set_feedback(LivingValley.saving_words())
	)
	_btn_save.name = "QuickSaveMenuButton"
	_main_view.add_child(_btn_save)
	_menu_buttons.append(_btn_save)

	_btn_photo = _make_button(ScreenWords.w("valley.pause_menu.photo_mode"), func() -> void:
		close(false)
		if scene != null and scene.has_method(&"action_toggle_photo_mode"):
			scene.call(&"action_toggle_photo_mode", true))
	_btn_photo.name = "PhotoModeButton"
	_main_view.add_child(_btn_photo)
	_menu_buttons.append(_btn_photo)

	_sep_exit = HSeparator.new()
	_sep_exit.name = "PauseExitRule"
	_sep_exit.custom_minimum_size = Vector2(140.0, 0.0)
	_sep_exit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sep_exit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_view.add_child(_sep_exit)

	_btn_main_menu = _make_button(ScreenWords.w("valley.pause_menu.return_to_title"), _ask_to_leave.bind(func() -> void:
		close(false)
		if scene != null and scene.has_method(&"request_return_to_menu"):
			scene.call(&"request_return_to_menu")
	))
	_btn_main_menu.name = "MainMenuButton"
	_main_view.add_child(_btn_main_menu)
	_menu_buttons.append(_btn_main_menu)

	_btn_quit = _make_button(ScreenWords.w("valley.pause_menu.quit_to_desktop"), _ask_to_leave.bind(func() -> void:
		get_tree().paused = false
		get_tree().quit(0)
	))
	_btn_quit.name = "QuitDesktopButton"
	_main_view.add_child(_btn_quit)
	_menu_buttons.append(_btn_quit)

	_leave_q = LeaveQuestion.new()
	list.add_child(_leave_q)
	_leave_q.build(func(txt: String, node_name: String, cb: Callable, primary: bool) -> Button:
		var b := _make_button(txt, cb)
		b.name = node_name
		if primary:
			b.theme_type_variation = &"PrimaryButton"
		_menu_buttons.append(b)
		return b)

	var foot_gap := Control.new()
	foot_gap.name = "PauseFootGap"
	foot_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	foot_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(foot_gap)

	# Always laid out at the foot of the arch (the way back, or what just happened) so the column does not jump.
	_feedback_lbl = Label.new()
	_feedback_lbl.name = "PauseFeedbackLabel"
	_feedback_lbl.text = ""
	_feedback_lbl.theme_type_variation = &"SubtitleLabel"
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.clip_text = true
	_feedback_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(_feedback_lbl)


## Leaves at once when nothing would be lost, else asks in the place of the buttons.
func _ask_to_leave(leave: Callable) -> void:
	_show_settings_view(false, false)
	if not _leave_q.ask(scene, _main_view, leave):
		leave.call()


# ------------------------------------------------------------------ shared settings window

## The shared settings window (created on first use). Capture tools and tests select tabs through it.
func settings_window() -> SettingsWindow:
	_ensure_settings()
	return _settings


func _ensure_settings() -> void:
	if _settings != null and is_instance_valid(_settings):
		return
	_settings = SettingsWindow.new()
	add_child(_settings)
	_settings.setup(_get_prefs_store(), _get_local_slot(), {
		"dock": UiWindow.DOCK_RIGHT_OF,
		"dock_reserve": COLUMN_W + SETTINGS_GAP,
		"scrim_alpha": 0.0,
		"scene": scene,
		"text_scale": text_scale,
		"close_text": ScreenWords.w("valley.companion_life.back"),
	})
	_settings.closed.connect(_on_settings_closed)
	_settings.pref_changed.connect(_on_settings_pref_changed)


func _show_settings_view(show_settings: bool, play_sfx: bool = true) -> void:
	if show_settings:
		_ensure_settings()
		if not _settings.is_open():
			_settings.open()
			if play_sfx:
				_play_pause_foley(&"parchment_turn")
	elif _settings != null and is_instance_valid(_settings) and _settings.is_open():
		_settings_quiet = not play_sfx
		_settings.close()
		_settings_quiet = false


func _on_settings_closed() -> void:
	if not _settings_quiet:
		_play_pause_foley(&"parchment_turn")
		if visible and _btn_settings != null and _btn_settings.is_inside_tree():
			_btn_settings.grab_focus()


func _on_settings_pref_changed(key: String, value: Variant) -> void:
	if key == "accessibility.text_size" and (value is float or value is int):
		# The column follows at once; the settings window rescales itself when the slider is let go.
		text_scale = clampf(float(value), 0.75, 1.75)
		_apply_theme()


func is_settings_open() -> bool:
	return _settings != null and is_instance_valid(_settings) and _settings.is_open()


func _get_prefs_store() -> ClientPrefsStore:
	if scene == null:
		return null
	var p: Variant = scene.get("prefs_store")
	return p as ClientPrefsStore if p is ClientPrefsStore else null


func _get_local_slot() -> int:
	if scene != null and scene.get("local_slot") is int:
		return int(scene.get("local_slot"))
	return 0


# ------------------------------------------------------------------ look and layout

func _column_rect() -> Rect2:
	var canvas := Metrics.canvas_size(get_viewport())
	var safe := Metrics.safe_rect(canvas)
	var h := minf(COLUMN_H, safe.size.y)
	# The canvas safe edge, also on 21:9: the column keeps to the far left and leaves the middle to the world.
	return Rect2(safe.position.x, safe.position.y + (safe.size.y - h) * 0.5, COLUMN_W, h).abs()


func _apply_theme() -> void:
	if _panel == null:
		return
	var rect := _column_rect()
	var arch := Art.slice("menu_gilt/arch_dark" if dark_place else "menu_gilt/arch")
	_panel.add_theme_stylebox_override(&"panel", arch)
	var inner := rect.size - arch.get_minimum_size()
	# Honour the player's text size as far as the arch allows: first tighten the spacing, then step the size down.
	_eyebrow.visible = true
	var want := Metrics.text_scale(text_scale)
	var eff := want
	var tight := false
	while true:
		_style_column(eff, tight)
		var list_h := maxf(_main_view.get_combined_minimum_size().y, _leave_q.get_combined_minimum_size().y if _leave_q.visible else 0.0)
		_menu_scroll.custom_minimum_size.y = 0.0
		var need := _root_vbox.get_combined_minimum_size()
		_menu_scroll.custom_minimum_size.y = maxf(100.0, minf(list_h, inner.y - need.y))
		need.y += list_h
		if (need.x <= inner.x + 0.5 and need.y <= inner.y + 0.5) or (tight and eff <= 0.85):
			break
		if not tight:
			tight = true
		else:
			eff = maxf(0.85, eff - 0.05)
	_effective_scale = eff
	# Still too tall (a place's long line on the lowest canvas): the small words over the name go first.
	if _root_vbox.get_combined_minimum_size().y > inner.y + 0.5:
		_eyebrow.visible = false
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.position = rect.position.round()
	_panel.size = rect.size.round()


func _style_column(ts: float, tight: bool) -> void:
	_panel.theme = Art.theme("menu_gilt", ts)
	_root_vbox.add_theme_constant_override(&"separation", 2 if tight else 8)
	_main_view.add_theme_constant_override(&"separation", 1 if tight else 10)
	_leave_q.add_theme_constant_override(&"separation", 4 if tight else 14)
	_leave_q.words.add_theme_font_size_override(&"font_size", Metrics.font(18, ts, Metrics.FLOOR_BODY))
	var btn_px := Metrics.font(17, ts, Metrics.FLOOR_BODY)
	for b: Button in _menu_buttons:
		if b == null or not is_instance_valid(b):
			continue
		var is_res := b == _btn_resume
		b.custom_minimum_size = Vector2(0.0, 0.0 if tight else (56.0 if is_res else 50.0))
		b.add_theme_font_size_override(&"font_size", btn_px + (2 if is_res else 0))
	for sep: HSeparator in [_sep_top, _sep_exit]:
		if sep != null:
			sep.add_theme_constant_override(&"separation", 3 if tight else 14)
	_fit_line(_title, Metrics.font(32, ts), 20)
	var line_px := maxi(Metrics.FLOOR_BODY, Metrics.font(19, ts, Metrics.FLOOR_BODY) - 2)
	_fit_line(_status, line_px, Metrics.FLOOR_BODY)
	_fit_line(_feedback_lbl, line_px, Metrics.FLOOR_BODY)


## A line that is too long for the arch steps its size down to `floor_px` before it is cut with an ellipsis.
func _fit_line(lbl: Label, want_px: int, floor_px: int) -> void:
	if lbl == null:
		return
	var px := want_px
	var font := lbl.get_theme_font(&"font")
	var room := COLUMN_W - Art.slice("menu_gilt/arch").get_minimum_size().x
	while px > floor_px and font != null and font.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	lbl.add_theme_font_size_override(&"font_size", px)


func set_text_scale(new_scale: float) -> void:
	text_scale = clampf(new_scale, 0.75, 1.75)
	_apply_theme()
	if _settings != null and is_instance_valid(_settings):
		_settings.set_text_scale(text_scale)


## The gilt column's rect in canvas units (du).
func get_panel_rect() -> Rect2:
	if _panel == null or not is_instance_valid(_panel):
		return Rect2()
	return _panel.get_global_rect()


## True when the column (and the settings window, if open) lies inside the canvas. `vp_override` is a window
## size in pixels; under the project's keep-height stretch only its aspect matters, so it is read as a 900 du
## tall canvas of that aspect.
func fits_viewport(vp_override: Vector2 = Vector2.ZERO) -> bool:
	if _panel == null or not is_instance_valid(_panel):
		return false
	var vp := get_viewport()
	var canvas := Metrics.canvas_size(vp)
	if vp_override.x > 0.0 and vp_override.y > 0.0:
		var as_canvas := vp_override * (Metrics.CANVAS_H / vp_override.y)
		canvas = Vector2(minf(canvas.x, as_canvas.x), minf(canvas.y, as_canvas.y)) if vp != null else as_canvas
	var need := _panel.get_combined_minimum_size()
	var r := _panel.get_global_rect()
	if need.x > r.size.x + 1.0 or need.y > r.size.y + 1.0:
		return false
	if not Rect2(Vector2.ZERO, canvas).grow(1.0).encloses(r):
		return false
	if is_settings_open():
		var wr := _settings.window_rect()
		if not Rect2(Vector2.ZERO, canvas).grow(1.0).encloses(wr) or wr.intersects(r):
			return false
	return true


func refresh() -> void:
	if _btn_main_menu != null and scene != null and scene.has_method(&"can_return_to_menu"):
		_btn_main_menu.visible = bool(scene.call(&"can_return_to_menu"))
	_set_feedback("")
	if scene == null or scene.session == null or scene.session.chronicle == null:
		return
	var sname: String = scene.session.settlement_name()
	_title.text = sname if sname != "" else ScreenWords.w(DEFAULT_PLACE)
	_title.tooltip_text = _title.text
	var date_str := preload("res://ui/kit/player_words.gd").date_words(String(scene.session.chronicle.call(&"get_date")))
	var time_str := _format_time_of_day()
	_status.text = ("%s · %s" % [date_str, time_str]) if time_str != "" else date_str
	_status.tooltip_text = _status.text
	_apply_theme()


## The foot line: `text`, or (when empty) how to get back to the world.
## The save asked for here is on the disk, or could not be made.
func _saved(r: Dictionary) -> void:
	_set_feedback(ScreenWords.w("valley.pause_menu.your_journey_has_been_recorded") if bool(r.get("ok", false)) \
		else (ScreenWords.w("valley.pause_menu.this_journey_keeps_itself") if String(r.get("code", "")) == "ironman" else ScreenWords.w("valley.pause_menu.the_journey_could_not_be_saved")))


func _set_feedback(text: String) -> void:
	if _feedback_lbl == null:
		return
	var said := text.strip_edges() != ""
	_feedback_lbl.text = text if said else _resume_hint()
	_feedback_lbl.add_theme_color_override(&"font_color", Art.accent("menu_gilt") if said else Art.palette("menu_gilt")["muted"])
	_feedback_lbl.tooltip_text = _feedback_lbl.text
	_fit_line(_feedback_lbl, maxi(Metrics.FLOOR_BODY, Metrics.font(19, _effective_scale, Metrics.FLOOR_BODY) - 2), Metrics.FLOOR_BODY)


func _resume_hint() -> String:
	if scene == null:
		return ""
	var ib: Variant = scene.get("input_binder")
	if ib is InputBinder and (ib as InputBinder).has_action("pause"):
		var keys: Array = (ib as InputBinder).get_effective_binding(_get_local_slot(), "pause").get("keys", [])
		if not keys.is_empty():
			return ScreenWords.w("valley.pause_menu.back_to_the_world", {"human_label": InputBinder.human_label(keys[0])})
	return ""


func _format_time_of_day() -> String:
	if scene == null:
		return ""
	var atmo: Variant = scene.get("atmosphere_rig")
	var hour: Variant = null
	if atmo != null and atmo is Object and is_instance_valid(atmo):
		hour = (atmo as Object).get("hour_of_day")
		if hour == null and (atmo as Object).has_method(&"get_rig_telemetry"):
			var tel: Variant = (atmo as Object).call(&"get_rig_telemetry")
			if tel is Dictionary and (tel as Dictionary).has("hour"):
				hour = (tel as Dictionary)["hour"]
	if hour is float or hour is int:
		var h := float(hour)
		if h < 6.0 or h >= 21.0:
			return ScreenWords.w("valley.pause_menu.night")
		if h < 9.0:
			return ScreenWords.w("valley.pause_menu.morning")
		if h < 13.0:
			return ScreenWords.w("valley.pause_menu.midday")
		if h < 17.5:
			return ScreenWords.w("valley.pause_menu.afternoon")
		if h < 20.0:
			return ScreenWords.w("valley.pause_menu.dusk")
		return ScreenWords.w("valley.pause_menu.evening")
	return ""


# ------------------------------------------------------------------ open / close

## The dark-place variant (crypts, rot sites): the arch tarnished to cold iron. `open()` reads it from the scene
## (`_in_dungeon`) when the scene has one; a scene without it sets this itself.
func set_dark_place(on: bool) -> void:
	if dark_place == on:
		return
	dark_place = on
	_apply_theme()


func open() -> void:
	if visible or scene == null:
		return
	_show_settings_view(false, false)
	_leave_q.stay()
	refresh()
	_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if scene.hud != null and scene.hud.is_any_overlay_open():
		scene.hud.close_all_overlays()
	if scene.player_ctrl != null:
		scene.player_ctrl.input_enabled = false
	if scene.hud != null:
		scene.hud.set_suppressed(true)
	MouseCaptureOwner.hold(self, &"pause", true)      # (without a window the owner writes no cursor itself)
	if scene != null and scene.get(&"_in_dungeon") != null:
		set_dark_place(bool(scene.get(&"_in_dungeon")))
	visible = true
	_play_pause_foley(&"panel_open")
	get_tree().paused = true
	if _btn_resume != null and _btn_resume.is_inside_tree():
		_btn_resume.grab_focus()


func close(recapture := true) -> void:
	if not visible:
		return
	_show_settings_view(false, false)
	_leave_q.stay()
	var vp := get_viewport()
	if vp != null:
		vp.gui_release_focus()
	visible = false
	_play_pause_foley(&"panel_close")
	get_tree().paused = false
	MouseCaptureOwner.hold(self, &"pause", false)
	if scene != null and scene.has_method(&"sync_modal_input_state"):
		scene.call(&"sync_modal_input_state", recapture)
	else:
		if scene != null and scene.player_ctrl != null:
			scene.player_ctrl.input_enabled = true
		if scene != null and scene.hud != null:
			scene.hud.set_suppressed(false)


func _back_is_taken() -> bool:
	# Cloud Y: Esc in a talk belongs to the talk. After a trip or a load the menu stands behind the talk in the tree and
	# had the key first: it opened over the conversation, and the conversation never closed.
	var orch: Variant = scene.get("hud_orchestrator")
	if orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).is_dialogue_open():
		return true
	if scene.has_method(&"back_is_taken") and bool(scene.call(&"back_is_taken")):
		return true
	for n: Node in get_tree().get_nodes_in_group(&"back_key_takers"):   # windows outside the scene: the waypost's journal
		if bool(n.call(&"back_is_taken")):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if scene == null:
		return
	if not visible and scene.has_method(&"_exchange_open") and bool(scene.call(&"_exchange_open")):
		return                      # a body, a chest or a keeper's boards are open: Back is theirs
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
	# The almanac stands over the world while the player walks: Back (or pause) folds it away.
	if not visible and orch_pre is WorldHudOrchestrator and not (orch_pre as WorldHudOrchestrator).is_any_modal_open():
		var csh: CalendarSeasonHud = (orch_pre as WorldHudOrchestrator).calendar_season_hud
		if csh != null and is_instance_valid(csh) and csh.almanac_expanded and csh.visible and not PadLayers.is_base_of_active(event) \
				and (event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"pause")):
			(orch_pre as WorldHudOrchestrator).toggle_season_almanac(false)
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
	if visible and _leave_q.is_asking():
		_leave_q.stay()
		_btn_resume.grab_focus()
		get_viewport().set_input_as_handled()
		return
	var orch: Variant = scene.get("hud_orchestrator")
	# Lane b-pad: Esc on the interaction card (granary, notice board, stall, arrest, a station) belongs to the card's
	# owner (LivingValley / the orchestrator close it); it never opens the pause menu over the card.
	if not visible and orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).is_interaction_card_open():
		return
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
	# A talk, a card, a page or a panel of the place is open: the key is its own to take. The menu asks the scene
	# (`back_is_taken`) instead of trusting to stand behind it in the tree: every load moves nodes about.
	if not visible and _back_is_taken():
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
