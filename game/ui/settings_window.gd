extends Control
## The one Settings window (docs/UI_GODOT_AUDIT_SPEC.md S04), shared by the title screen and the pause menu.
## A gilt UiWindow (max 1040 x 760 du) with five tabs. Rows are built from the ClientPrefsStore schema, so every
## pref lands in exactly one tab; a change is applied at once and written to disk shortly after (and on close).
##
##   var win := SettingsWindow.new()
##   parent.add_child(win)
##   win.setup(prefs_store, player_slot, {dock = UiWindow.DOCK_RIGHT_OF, dock_reserve = 416.0, scrim_alpha = 0.0, scene = valley})
##   win.open("audio")
##
## Per player_slot; no singletons. It never writes Input.mouse_mode. Works with prefs == null (graphics quality,
## frame limit, camera view and text size still act on the scene; nothing is saved).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const UiWindow := preload("res://ui/kit/ui_window.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

signal closed
signal pref_changed(key: String, value: Variant)

const GRAPHICS_QUALITY_SCRIPT := "res://polish/graphics_quality.gd"
const MAX_SIZE := Vector2(1040, 760)
const SAVE_DELAY_S := 0.6

const TABS: Array[Dictionary] = [
	{"id": "display", "text": "settings.display_graphics"},
	{"id": "audio", "text": "settings.tab_audio"},
	{"id": "controls", "text": "settings.tab_controls"},
	{"id": "accessibility", "text": "settings.tab_accessibility"},
	{"id": "gameplay", "text": "settings.tab_gameplay"},
]
## Schema group -> tab. A group that is not listed goes to Gameplay.
const GROUP_TABS := {
	"graphics": "display",
	"display": "display",
	"camera": "display",
	"audio": "audio",
	"input": "controls",
	"accessibility": "accessibility",
	"gameplay": "gameplay",
	"save": "gameplay",
	"records": "gameplay",
}
const TAB_ALIASES := {"graphics": "display", "video": "display", "input": "controls", "save": "gameplay"}
const GROUP_HEADERS := {
	"graphics": "settings.graphics",
	"display": "settings.tab_display",
	"camera": "settings.camera",
	"audio": "settings.volume",
	"input": "settings.mouse_controller_and_hold",
	"gameplay": "settings.combat_and_presentation",
	"accessibility": "settings.readability",
	"save": "settings.autosave",
	"records": "settings.play_log",
}
const PREF_LABELS := {
	"graphics.quality": "settings.graphics_quality",
	"graphics.render_scale": "settings.graphics_render_scale",
	"graphics.adaptive_scale": "settings.graphics_adaptive_scale",
	"graphics.fps_cap": "settings.graphics_fps_cap",
	"graphics.antialiasing": "settings.graphics_antialiasing",
	"graphics.shadows": "settings.graphics_shadows",
	"graphics.lamp_shadows": "settings.graphics_lamp_shadows",
	"graphics.contact_shade": "settings.graphics_contact_shade",
	"graphics.bounce_light": "settings.graphics_bounce_light",
	"graphics.glow": "settings.graphics_glow",
	"graphics.mist": "settings.graphics_mist",
	"audio.master_volume": "settings.audio_master",
	"audio.music_volume": "settings.audio_music",
	"audio.sfx_volume": "settings.sound_effects_volume",
	"audio.voice_volume": "settings.audio_voice",
	"audio.ambience_volume": "settings.world_ambience_volume",
	"input.mouse_sensitivity": "settings.input_sensitivity",
	"input.invert_y": "settings.invert_look_up_and_down",
	"input.gamepad_deadzone": "settings.controller_stick_deadzone",
	"input.toggle_sprint": "settings.toggle_sprint",
	"input.toggle_crouch": "settings.toggle_crouch",
	"input.toggle_attack": "settings.toggle_heavy_attack",
	"input.toggle_block": "settings.toggle_guard",
	"input.toggle_yield": "settings.toggle_surrender",
	"input.toggle_spell_radial": "settings.toggle_spell_wheel",
	"camera.perspective": "settings.camera_view",
	"camera.fov_deg": "settings.first_person_field_of_view",
	"camera.head_bob": "settings.first_person_walk_bob",
	"camera.fp_weapon_distance": "settings.first_person_weapon_distance",
	"camera.tp_fov_deg": "settings.third_person_field_of_view",
	"camera.tp_shoulder_offset_m": "settings.shoulder_offset",
	"camera.tp_distance_m": "settings.camera_distance",
	"camera.lock_on_toggle": "settings.toggle_target_lock",
	"gameplay.aim_assist": "settings.aim_assist",
	"gameplay.quest_marks": "settings.quest_marks",
	"display.render_distance": "settings.draw_distance",
	"display.window_mode": "settings.display_window_mode",
	"display.vsync": "settings.vertical_sync",
	"display.ui_scale": "settings.interface_scale",
	"accessibility.text_size": "settings.text_size",
	"accessibility.motion_reduction": "settings.reduce_camera_motion",
	"accessibility.subtitles": "settings.access_subtitles",
	"accessibility.bark_captions": "settings.ambient_voice_captions",
	"accessibility.caption_speaker_names": "settings.show_speaker_names",
	"accessibility.colour_blind_cues": "settings.colour_vision_cues",
	"gameplay.combat_style": "settings.melee_combat_style",
	"gameplay.directional_assist": "settings.guard_turns_by_itself",
	"gameplay.always_on_guard": "settings.always_on_guard",
	"gameplay.guard_linger_s": "settings.stay_on_guard_after_a_fight",
	"gameplay.gore": "settings.blood_and_gore",
	"save.autosave_slots": "settings.autosaves_kept",
	"save.autosave_interval_min": "settings.timed_autosave",
	"save.autosave_min_gap_s": "settings.shortest_gap_between_autosaves",
	"save.autosave_on_travel": "settings.autosave_after_travel",
	"save.autosave_on_sleep": "settings.autosave_after_resting",
	"save.autosave_on_dungeon_entry": "settings.autosave_before_dungeons",
	"records.play_log": "settings.keep_a_play_log",
}
const PREF_DOCS := {
	"graphics.quality": "settings.graphics_quality_doc",
	"graphics.render_scale": "settings.graphics_render_scale_doc",
	"graphics.adaptive_scale": "settings.graphics_adaptive_scale_doc",
	"graphics.fps_cap": "settings.graphics_fps_cap_doc",
	"graphics.antialiasing": "settings.graphics_antialiasing_doc",
	"graphics.shadows": "settings.graphics_shadows_doc",
	"graphics.lamp_shadows": "settings.graphics_lamp_shadows_doc",
	"graphics.contact_shade": "settings.graphics_contact_shade_doc",
	"graphics.bounce_light": "settings.graphics_bounce_light_doc",
	"graphics.glow": "settings.graphics_glow_doc",
	"graphics.mist": "settings.graphics_mist_doc",
	"audio.master_volume": "settings.everything_you_hear_all_at_once",
	"audio.music_volume": "settings.tavern_lutes_travelling_airs",
	"audio.sfx_volume": "settings.footsteps_steel_hearths_and_the",
	"audio.voice_volume": "settings.spoken_dialogue_and_the_voices",
	"audio.ambience_volume": "settings.wind_rain_birdsong_and_room",
	"input.mouse_sensitivity": "settings.how_quickly_the_view_turns_when",
	"input.invert_y": "settings.push_forward_to_look_down_for",
	"input.gamepad_deadzone": "settings.ignores_slight_thumbstick_drift",
	"input.toggle_sprint": "settings.press_once_to_sprint_instead_of",
	"input.toggle_crouch": "settings.press_once_to_crouch_instead_of",
	"input.toggle_attack": "settings.press_once_to_charge_a_heavy",
	"input.toggle_block": "settings.press_once_to_raise_or_lower",
	"input.toggle_yield": "settings.press_once_to_offer_surrender",
	"input.toggle_spell_radial": "settings.press_once_to_open_or_close_the",
	"camera.perspective": "settings.through_your_own_eyes_or_from",
	"camera.fov_deg": "settings.how_wide_the_view_is_through",
	"camera.head_bob": "settings.a_slight_sway_with_each_step_in",
	"camera.fp_weapon_distance": "settings.sets_your_hands_and_weapon",
	"camera.tp_fov_deg": "settings.how_wide_the_view_is_from",
	"camera.tp_shoulder_offset_m": "settings.sets_the_camera_to_the_left_or",
	"camera.tp_distance_m": "settings.how_far_behind_your_hero_the",
	"camera.lock_on_toggle": "settings.press_once_to_lock_onto_a_foe",
	"gameplay.quest_marks": "settings.shows_where_the_quest_you",
	"gameplay.aim_assist": "settings.nudges_arrows_and_bolts_toward",
	"display.render_distance": "settings.how_far_terrain_and_landmarks",
	"display.window_mode": "settings.windowed_borderless_fullscreen",
	"display.vsync": "settings.matches_frames_to_the_monitor",
	"display.ui_scale": "settings.size_of_menus_banners_and_their",
	"accessibility.text_size": "settings.text_in_books_dialogue_and",
	"accessibility.motion_reduction": "settings.softens_camera_shake_sprint",
	"accessibility.subtitles": "settings.shows_what_is_said_in_dialogue",
	"accessibility.bark_captions": "settings.short_captions_for_nearby",
	"accessibility.caption_speaker_names": "settings.names_who_is_speaking_in_each",
	"accessibility.colour_blind_cues": "settings.adds_shapes_and_symbols",
	"gameplay.combat_style": "settings.simple_tap_light_hold_heavy",
	"gameplay.directional_assist": "settings.directional_melee_how_often_a",
	"gameplay.always_on_guard": "settings.keep_your_weapon_raised_at_all",
	"gameplay.guard_linger_s": "settings.how_long_the_weapon_stays",
	"gameplay.gore": "settings.how_much_blood_and_grim",
	"save.autosave_slots": "settings.how_many_rotating_autosaves",
	"save.autosave_interval_min": "settings.minutes_between_timed_autosaves",
	"save.autosave_min_gap_s": "settings.the_least_time_between_two",
	"save.autosave_on_travel": "settings.save_on_arriving_in_a_new",
	"save.autosave_on_sleep": "settings.save_after_resting_at_an_inn_or",
	"save.autosave_on_dungeon_entry": "settings.save_before_going_down_into_a",
	"records.play_log": "settings.writes_down_how_long_you_played",
}
const ENUM_LABELS := {
	"auto": "settings.choice_auto",
	"preset": "settings.choice_preset",
	"on": "settings.choice_on",
	"2x": "settings.choice_2x",
	"4x": "settings.choice_4x",
	"50": "settings.choice_50",
	"60": "settings.choice_60",
	"75": "settings.choice_75",
	"85": "settings.choice_85",
	"100": "settings.choice_100",
	"first_person": "settings.first_person",
	"third_person": "settings.third_person",
	"windowed": "settings.windowed",
	"borderless": "settings.borderless_fullscreen",
	"fullscreen": "settings.fullscreen",
	"off": "settings.off",
	"deuteranopia": "settings.deuteranopia",
	"protanopia": "settings.protanopia",
	"tritanopia": "settings.tritanopia",
	"high_contrast_symbols": "settings.high_contrast_symbols",
	"simple": "settings.simple",
	"directional": "settings.directional",
	"low": "settings.low",
	"full": "settings.full",
}
const QUALITY_PRESETS: Array[String] = ["Low", "Medium", "High", "Ultra"]  # l10n: ok (ids; the list asks settings.quality.* / settings.fps.*)
const QUALITY_RENDER_DISTANCE := {"Low": 128, "Medium": 192, "High": 256, "Ultra": 384}
const FPS_CAP_VALUES: Array[int] = [0, 30, 60, 90, 120, 144]
const FPS_CAP_LABELS: Array[String] = ["Uncapped", "30 FPS", "60 FPS", "90 FPS", "120 FPS", "144 FPS"]  # l10n: ok (ids; the list asks settings.quality.* / settings.fps.*)
## Used when there is no ClientPrefsStore: the rows that can still act on the scene.
const FALLBACK_DEFS: Array[Dictionary] = [
	{"key": "camera.perspective", "type": "enum", "default": "first_person", "values": ["first_person", "third_person"],
		"group": "camera", "needs_scene": true},
	{"key": "accessibility.text_size", "type": "float", "default": 1.0, "range": [0.85, 1.75], "step": 0.05, "unit": "x",
		"group": "accessibility"},
]
const ControlsPage := preload("res://ui/settings_controls_page.gd")
const FOOTER_SHARE := 0.35              # no more of the open page's height than this goes to the footer's line

var prefs: ClientPrefsStore = null
var player_slot: int = 0
var scene: Node = null
var input_binder: InputBinder = null
var is_host: bool = true
## False keeps every change in memory only (automated runs must not write the player's files).
var persist: bool = true

var _opts: Dictionary = {}
var _win: UiWindow = null
var _pages: Dictionary = {}          # tab id -> ScrollContainer
var _page_boxes: Dictionary = {}     # tab id -> VBoxContainer
var _rows: Dictionary = {}           # pref key -> {type, def, slider?, value_label?, toggle?, option?, values?}
var _local: Dictionary = {}          # values kept here when prefs == null
var _opt_quality: OptionButton = null
var _opt_fps: OptionButton = null
var _lbl_detected: Label = null
var _status: Label = null
var _tight := false                      # no room in the footer for what the Controls page says of its rows
var _btn_defaults: Button = null
var _preview: Label = null
var _save_timer: Timer = null
var _text_scale: float = 1.0
var _dirty_slot: bool = false
var _dirty_host: bool = false
var _syncing: bool = false
var _dragging_text: bool = false
var _defaults_armed_ms: int = -1
var _is_setup: bool = false
var _controls_page: ControlsPage = null
var _scale_notice: Label = null
var _log_place: Label = null         # where the play log's file stands


func _init() -> void:
	name = "SettingsWindow"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _enter_tree() -> void:
	var w := get_window()
	if w != null and not w.size_changed.is_connected(_refresh_scale_notice):
		w.size_changed.connect(_refresh_scale_notice)


func _exit_tree() -> void:
	var w := get_window()
	if w != null and w.size_changed.is_connected(_refresh_scale_notice):
		w.size_changed.disconnect(_refresh_scale_notice)
	_flush_save()


## opts: dock (UiWindow dock const), dock_reserve (du), scrim_alpha, scene (the live game scene), input_binder,
## text_scale, close_text, is_host (default true), persist (default true; forced off in an automated scene).
func setup(p_prefs: ClientPrefsStore, p_player_slot: int, opts: Dictionary = {}) -> void:
	prefs = p_prefs
	player_slot = p_player_slot
	_opts = opts.duplicate()
	scene = opts.get("scene", null) as Node
	var ib: Variant = opts.get("input_binder", null)
	if ib == null and scene != null:
		ib = scene.get("input_binder")
	input_binder = ib as InputBinder if ib is InputBinder else null
	is_host = bool(opts.get("is_host", true))
	persist = bool(opts.get("persist", true))
	if scene != null and scene.has_method(&"is_automated_mode") and bool(scene.call(&"is_automated_mode")):
		persist = false
	if opts.has("text_scale"):
		_text_scale = Metrics.text_scale(float(opts["text_scale"]))
	else:
		var ts: Variant = _read("accessibility.text_size")
		_text_scale = Metrics.text_scale(float(ts)) if (ts is float or ts is int) else 1.0
	_is_setup = true
	_build()


func open(tab_id: String = "") -> void:
	if not _is_setup:
		setup(null, 0, {})
	_refresh_all()
	if tab_id != "":
		select_tab(tab_id)
	else:
		_show_page(active_tab())
	_set_status(ScreenWords.w("settings.changes_are_kept_as_you_make"))
	_disarm_defaults()
	visible = true
	_fit_tabs.call_deferred()
	_focus_active_tab.call_deferred()


func close() -> void:
	if not visible:
		return
	_flush_save()
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func select_tab(tab_id: String) -> void:
	if _win == null:
		return
	var id := String(TAB_ALIASES.get(tab_id, tab_id))
	if not (id in tab_ids()):
		return
	_win.select_tab(id, true)


func active_tab() -> String:
	return String(_win.active_tab()) if _win != null else ""


func tab_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for t: Dictionary in ScreenWords.said(TABS):
		out.append(String(t["id"]))
	return out


func cycle_tab(dir: int) -> void:
	if _win != null:
		_win.cycle_tab(dir)
		_focus_active_tab()


func window_rect() -> Rect2:
	return _win.window_rect() if _win != null else Rect2()


func set_text_scale(s: float) -> void:
	_text_scale = Metrics.text_scale(s)
	if _win == null:
		return
	_win.configure({"text_scale": _text_scale})
	_apply_font_floors()
	_fit_tabs.call_deferred()
	_fit_status.call_deferred()


## The tab a pref key is shown in ("" when the key is unknown).
func tab_for_pref(key: String) -> String:
	if not _rows.has(key):
		return ""
	return String((_rows[key] as Dictionary).get("tab", ""))


func pref_keys() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in _rows.keys():
		out.append(k)
	return out


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	if _pressed(event, &"menu_tab_prev"):
		cycle_tab(-1)
	elif _pressed(event, &"menu_tab_next"):
		cycle_tab(1)
	elif _pressed(event, &"menu_back") or _pressed(event, &"ui_cancel"):
		close()
	else:
		return
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()


static func _pressed(event: InputEvent, action: StringName) -> bool:
	return InputMap.has_action(action) and event.is_action_pressed(action)


# ------------------------------------------------------------------ build

func _build() -> void:
	if _win != null:
		remove_child(_win)
		_win.queue_free()
	_pages.clear()
	_page_boxes.clear()
	_rows.clear()
	_controls_page = null
	_scale_notice = null
	_opt_quality = null
	_opt_fps = null
	_preview = null

	if _save_timer == null:
		_save_timer = Timer.new()
		_save_timer.name = "SaveTimer"
		_save_timer.one_shot = true
		_save_timer.wait_time = SAVE_DELAY_S
		_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
		_save_timer.timeout.connect(_flush_save)
		add_child(_save_timer)

	_win = UiWindow.new()
	_win.name = "SettingsFrame"
	_win.configure({
		"realm_material": "menu_gilt",
		"max_size": MAX_SIZE,
		"dock": int(_opts.get("dock", UiWindow.DOCK_CENTER)),
		"dock_reserve": float(_opts.get("dock_reserve", 0.0)),
		"scrim_alpha": float(_opts.get("scrim_alpha", 0.5)),
		"text_scale": _text_scale,
		"close_text": String(_opts.get("close_text", ScreenWords.w("settings.close"))),
	})
	add_child(_win)
	_win.set_title(ScreenWords.w("settings.title"), "")
	_win.close_requested.connect(close)
	_win.tab_selected.connect(_show_page)
	_win.close_button.name = "SettingsCloseButton"

	var body: VBoxContainer = _win.content()
	for t: Dictionary in ScreenWords.said(TABS):
		var id := String(t["id"])
		var scroll := ScrollContainer.new()
		scroll.name = "SettingsPage_" + id
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		scroll.visible = false
		body.add_child(scroll)
		var pad := MarginContainer.new()
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_theme_constant_override(&"margin_left", 6)
		pad.add_theme_constant_override(&"margin_right", 18)
		pad.add_theme_constant_override(&"margin_top", 4)
		pad.add_theme_constant_override(&"margin_bottom", 8)
		scroll.add_child(pad)
		var box := VBoxContainer.new()
		box.name = "Rows"
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override(&"separation", 6)
		pad.add_child(box)
		_pages[id] = scroll
		_page_boxes[id] = box

	_build_graphics_rows(_page_boxes["display"])
	_build_pref_rows()
	_build_bindings(_page_boxes["controls"])
	_build_preview(_page_boxes["accessibility"])
	for id: String in _page_boxes.keys():
		var b := _page_boxes[id] as VBoxContainer
		if b.get_child_count() == 0:
			_add_note(b, ScreenWords.w("settings.these_settings_travel_with_a"))

	_status = Label.new()
	_status.name = "SettingsStatus"
	_status.theme_type_variation = &"SubtitleLabel"
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.custom_minimum_size = Vector2(200, 0)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_win.footer_row.add_child(_status)
	# The row has its width only once it is laid out: fitted before, the names stood too small until the next change.
	(_win.tab_row.get_parent() as Control).resized.connect(func() -> void: _fit_tabs.call_deferred())
	_status.resized.connect(func() -> void: _fit_status.call_deferred())
	(_pages["controls"] as Control).resized.connect(func() -> void: _fit_status.call_deferred())
	_btn_defaults = Button.new()
	_btn_defaults.name = "RestoreDefaultsButton"
	_btn_defaults.text = ScreenWords.w("settings.restore_defaults")
	_btn_defaults.focus_mode = Control.FOCUS_ALL
	_btn_defaults.size_flags_vertical = Control.SIZE_SHRINK_CENTER      # its own height, however much room the line keeps
	_btn_defaults.visible = prefs != null
	_btn_defaults.pressed.connect(_on_defaults_pressed)
	_win.footer_row.add_child(_btn_defaults)
	_win.footer_row.visible = true

	_win.set_tabs(ScreenWords.said(TABS), "display")
	_show_page("display")
	_apply_font_floors()
	_refresh_all()


func _section(box: VBoxContainer, text: String) -> void:
	if box.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
	var hdr := Label.new()
	hdr.text = text.to_upper()
	hdr.theme_type_variation = &"SectionLabel"
	box.add_child(hdr)
	var rule := HSeparator.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)


func _add_note(box: VBoxContainer, text: String) -> void:
	var note := Label.new()
	note.theme_type_variation = &"SubtitleLabel"
	note.text = text
	note.custom_minimum_size = Vector2(240, 0)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)


## One settings row: label and a one-line description on the left, the control and its value on the right.
## Returns the HBox the caller puts the control in.
func _row(box: VBoxContainer, row_name: String, label_text: String, doc: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = row_name
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(0, 54)
	row.add_theme_constant_override(&"separation", 24)
	box.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_theme_constant_override(&"separation", 0)
	row.add_child(left)
	var lbl := Label.new()
	lbl.name = "RowLabel"
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(200, 0)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(lbl)
	if doc != "":
		var doc_lbl := Label.new()
		doc_lbl.name = "RowDoc"
		doc_lbl.text = doc
		doc_lbl.theme_type_variation = &"SubtitleLabel"
		doc_lbl.custom_minimum_size = Vector2(200, 0)
		doc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		doc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left.add_child(doc_lbl)
	var right := HBoxContainer.new()
	right.name = "RowControl"
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.alignment = BoxContainer.ALIGNMENT_END
	right.custom_minimum_size = Vector2(336, 0)
	right.add_theme_constant_override(&"separation", 12)
	row.add_child(right)
	return right


func _option(names: Array) -> OptionButton:
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(260, 42)
	ob.focus_mode = Control.FOCUS_ALL
	ob.clip_text = true
	for n: Variant in names:
		ob.add_item(String(n))
	(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_option", ob)   # B9: d-pad steps it
	return ob


func _build_graphics_rows(box: VBoxContainer) -> void:
	_section(box, ScreenWords.w("settings.graphics"))
	if prefs != null and prefs.has_pref("graphics.quality"):
		_build_detected_row(box)
		return                                    # the options themselves are rows of the preferences (group "graphics")
	var q := _row(box, "GraphicsRow_quality", ScreenWords.w("settings.graphics_quality"), ScreenWords.w("settings.one_preset_for_shadows_foliage"))
	_opt_quality = _option(ScreenWords.choices("settings.quality", QUALITY_PRESETS))
	_opt_quality.name = "GraphicsOption_quality"
	_opt_quality.item_selected.connect(_on_quality_selected)
	q.add_child(_opt_quality)
	var f := _row(box, "GraphicsRow_fps_cap", ScreenWords.w("settings.frame_rate_limit"), ScreenWords.w("settings.caps_frames_per_second_to_keep"))
	_opt_fps = _option(ScreenWords.choices("settings.fps", FPS_CAP_LABELS))
	_opt_fps.name = "GraphicsOption_fps_cap"
	_opt_fps.item_selected.connect(_on_fps_selected)
	f.add_child(_opt_fps)


## What was found on this machine, in plain words, and the button that finds it again.
func _build_detected_row(box: VBoxContainer) -> void:
	var r := _row(box, "GraphicsRow_detected", ScreenWords.w("settings.this_machine"), _detected_words())
	_lbl_detected = (r.get_parent() as Node).find_child("RowDoc", true, false) as Label
	var b := Button.new()
	b.name = "DetectAgain"
	b.text = ScreenWords.w("settings.detect_again")
	b.custom_minimum_size = Vector2(200, 42)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(_on_detect_again)
	r.add_child(b)


func _detected_words() -> String:
	return GraphicsAuto.result_words(GraphicsAuto.load_result(), GraphicsAuto.rules())


func _on_detect_again() -> void:
	if DisplayServer.get_name() == "headless":
		return
	GraphicsAuto.forget()
	GraphicsAuto.detect()
	_write("graphics.quality", "auto")
	_refresh_row("graphics.quality")
	_after_change("graphics.quality", "auto")
	var meter := scene.get_node_or_null(GraphicsMeter.NODE_NAME) as GraphicsMeter if scene != null and is_instance_valid(scene) else null
	if meter != null:
		if not meter.measured.is_connected(_on_measured):
			meter.measured.connect(_on_measured)
		meter.start()
		_set_status(ScreenWords.w("settings.measuring"))
	_lbl_detected.text = _detected_words()


func _on_measured(_res: Dictionary) -> void:
	if _lbl_detected != null and is_instance_valid(_lbl_detected):
		_lbl_detected.text = _detected_words()
	_set_status(ScreenWords.w("settings.measured"))


func _defs_by_group() -> Array:
	# -> [[group_id, header, [pref def, ...]], ...] in schema order
	var out: Array = []
	if prefs != null:
		var seen := {}
		for g: Dictionary in prefs.groups_ordered:
			var gid := String(g.get("id", ""))
			seen[gid] = true
			out.append([gid, ScreenWords.w(GROUP_HEADERS.get(gid, g.get("label", gid.capitalize()))), prefs.prefs_in_group(gid)])
		# Prefs whose group the schema's group list does not name still get a row (in Gameplay).
		var stray := {}
		for pd: Dictionary in prefs.prefs_ordered:
			var gid := String(pd.get("group", ""))
			if not seen.has(gid):
				if not stray.has(gid):
					stray[gid] = []
				(stray[gid] as Array).append(pd.duplicate(true))
		for gid: String in stray.keys():
			out.append([gid, ScreenWords.w(GROUP_HEADERS.get(gid, gid.capitalize() if gid != "" else ScreenWords.w("settings.other"))), stray[gid]])
	else:
		for pd: Dictionary in FALLBACK_DEFS:
			if bool(pd.get("needs_scene", false)) and (scene == null or not scene.has_method(&"toggle_camera_view")):
				continue
			var gid := String(pd["group"])
			out.append([gid, ScreenWords.w(GROUP_HEADERS.get(gid, gid.capitalize())), [pd.duplicate(true)]])
	return out


func _build_pref_rows() -> void:
	for entry: Array in _defs_by_group():
		var gid := String(entry[0])
		var defs: Array = entry[2]
		if defs.is_empty():
			continue
		var tab := String(GROUP_TABS.get(gid, "gameplay"))
		var box := _page_boxes[tab] as VBoxContainer
		if gid != "graphics":                      # its header stands over the detected row already
			_section(box, String(entry[1]))
		for pd: Dictionary in defs:
			if String(pd["key"]) == "display.render_distance" and prefs != null and prefs.has_pref("graphics.quality"):
				continue                               # it only ever stood for the preset, which has its own row now
			_build_pref_row(box, tab, pd)


func _build_pref_row(box: VBoxContainer, tab: String, pd: Dictionary) -> void:
	var key := String(pd["key"])
	if _rows.has(key):
		return
	var ptype := String(pd.get("type", ""))
	var editable := String(pd.get("scope", "per_player")) != "host" or is_host
	var doc := ScreenWords.w(PREF_DOCS.get(key, ""))
	if not editable:
		doc = ScreenWords.w("settings.set_by_the_host_of_this_journey")
	var right := _row(box, "PrefRow_" + key.replace(".", "_"), _label_for(key), doc)
	var rec := {"type": ptype, "def": pd, "tab": tab}
	match ptype:
		"bool":
			var cb := CheckButton.new()
			cb.name = "Toggle"
			cb.text = ScreenWords.w("settings.off")
			cb.focus_mode = Control.FOCUS_ALL
			cb.disabled = not editable
			cb.custom_minimum_size = Vector2(120, 42)
			cb.toggled.connect(func(on: bool) -> void:
				cb.text = "On" if on else "Off"
				if _syncing:
					return
				var res := _write(key, on)
				if bool(res.get("ok", false)):
					_after_change(key, res["value"]))
			right.add_child(cb)
			rec["toggle"] = cb
		"float", "int":
			var rng: Array = pd.get("range", [0.0, 1.0])
			var sl := HSlider.new()
			sl.name = "Slider"
			sl.min_value = float(rng[0])
			sl.max_value = float(rng[1])
			sl.step = float(pd.get("step", 1.0 if ptype == "int" else 0.05))
			sl.rounded = ptype == "int"
			sl.custom_minimum_size = Vector2(240, 32)
			sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sl.focus_mode = Control.FOCUS_ALL
			sl.scrollable = false  # the wheel scrolls the page, never a value under the cursor
			sl.editable = editable
			(load("res://polish/pad_controls.gd") as GDScript).call(&"wire_slider", sl)   # B9: d-pad steps it
			var val := Label.new()
			val.name = "Value"
			val.custom_minimum_size = Vector2(84, 0)
			val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			sl.value_changed.connect(func(v: float) -> void:
				if _syncing:
					return
				var raw: Variant = int(round(v)) if ptype == "int" else v
				var res := _write(key, raw)
				if bool(res.get("ok", false)):
					val.text = _format_value(pd, res["value"])
					_after_change(key, res["value"]))
			if key == "accessibility.text_size":
				# Rescaling this window under the cursor would move the slider being dragged.
				sl.drag_started.connect(func() -> void: _dragging_text = true)
				sl.drag_ended.connect(func(_changed: bool) -> void:
					_dragging_text = false
					var cur: Variant = _read(key)
					if cur is float or cur is int:
						set_text_scale(float(cur))
						_show_scale())
			right.add_child(sl)
			right.add_child(val)
			rec["slider"] = sl
			rec["value_label"] = val
		"enum":
			var values: Array = pd.get("values", pd.get("options", []))
			var names: Array = []
			for v: Variant in values:
				names.append(ScreenWords.w(ENUM_LABELS.get(String(v), String(v).replace("_", " ").capitalize())))
			var ob := _option(names)
			ob.name = "Option"
			ob.disabled = not editable
			ob.item_selected.connect(func(idx: int) -> void:
				if _syncing or idx < 0 or idx >= values.size():
					return
				var res := _write(key, String(values[idx]))
				if bool(res.get("ok", false)):
					_after_change(key, res["value"]))
			right.add_child(ob)
			rec["option"] = ob
			rec["values"] = values
		_:
			var unknown := Label.new()
			unknown.text = str(_read(key))
			right.add_child(unknown)
	if key == AccessibilityLive.SCALE_KEY:
		_scale_notice = Label.new()
		_scale_notice.name = "ScaleNotice"
		_scale_notice.custom_minimum_size = Vector2(200, 0)
		_scale_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_scale_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_scale_notice.visible = false
		right.get_parent().get_child(0).add_child(_scale_notice)
	if key == PLAY_LOG_KEY:
		_log_place = Label.new()
		_log_place.name = "PlayLogPlace"
		_log_place.custom_minimum_size = Vector2(200, 0)
		_log_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_log_place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # breaks where UiStrings.may_break says
		right.get_parent().get_child(0).add_child(_log_place)
	_rows[key] = rec


const PLAY_LOG_KEY := "records.play_log"

## Names the play log's file: this sitting's in a journey, the saves' folder at the title.
func _refresh_log_place() -> void:
	if _log_place == null or not is_instance_valid(_log_place):
		return
	var on := bool(_read(PLAY_LOG_KEY))
	if scene is LivingValley:
		var p := ValleyPlayLog.of(scene as LivingValley).place()
		_log_place.text = ScreenWords.put(ScreenWords.w("settings.written_to_s") if on else ScreenWords.w("settings.it_would_be_written_to_s"), [UiStrings.may_break(p)])
	else:
		var root_dir := String(_opts.get("saves_root", "user://saves"))
		_log_place.text = ScreenWords.w("settings.one_file_for_each_sitting_in", {"uistrings": UiStrings.may_break(ProjectSettings.globalize_path(root_dir))})


func log_place_text() -> String:
	return _log_place.text.replace("\u200b", "") if _log_place != null else ""


func _show_scale() -> void:
	if prefs != null:
		AccessibilityLive.apply_ui_scale(self, prefs, player_slot)
	_refresh_scale_notice()


## Says beside the Interface Scale slider why the scale shown is smaller than the one chosen; hidden when it is not.
func _refresh_scale_notice() -> void:
	if _scale_notice == null or not is_instance_valid(_scale_notice):
		return
	_scale_notice.text = AccessibilityLive.scale_notice(self, prefs, player_slot)
	_scale_notice.visible = _scale_notice.text != ""


func scale_notice_text() -> String:
	return _scale_notice.text if _scale_notice != null and _scale_notice.visible else ""


## Settings > Controls: the remapping page (res://ui/settings_controls_page.gd), per player slot.
func _build_bindings(box: VBoxContainer) -> void:
	_controls_page = null
	if input_binder == null:
		return
	_controls_page = ControlsPage.new()
	box.add_child(_controls_page)
	_controls_page.setup(input_binder, player_slot, {
		"persist": persist, "prefs": prefs,
		"write_pref": _write_pref_from_page,
		"set_status": _set_status, "say": _say,
	})


## A hold/toggle switch on the Controls page writes its input.toggle_* pref like the row of the same name.
func _write_pref_from_page(key: String, value: Variant) -> void:
	var res := _write(key, value)
	if bool(res.get("ok", false)):
		if _rows.has(key):
			_refresh_row(key)
		_after_change(key, res["value"])


func controls_page() -> Control:
	return _controls_page


func _build_preview(box: VBoxContainer) -> void:
	if not _rows.has("accessibility.text_size"):
		return
	_section(box, ScreenWords.w("settings.sample"))
	var panel := PanelContainer.new()
	panel.name = "TextSizePreview"
	panel.theme_type_variation = &"InnerRecessPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(panel)
	_preview = Label.new()
	_preview.name = "PreviewText"
	_preview.text = ScreenWords.w("settings.the_hearth_burns_steady_while")
	_preview.custom_minimum_size = Vector2(240, 0)
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_preview)


# ------------------------------------------------------------------ values

static func _label_for(key: String) -> String:
	if PREF_LABELS.has(key):
		return ScreenWords.w(PREF_LABELS[key])
	var leaf := key.get_slice(".", 1) if key.find(".") >= 0 else key
	return leaf.replace("_", " ").capitalize()


static func _format_value(pd: Dictionary, v: Variant) -> String:
	var key := String(pd.get("key", ""))
	var unit := String(pd.get("unit", ""))
	var f := float(v)
	if key == "save.autosave_interval_min" and int(round(f)) == 0:
		return ScreenWords.w("settings.off")
	match unit:
		"gain", "scale":
			return "%d%%" % int(round(f * 100.0))
		"deg":
			return "%d°" % int(round(f))
		"x":
			return ("%.2fx" % f) if key == "input.mouse_sensitivity" else ("%d%%" % int(round(f * 100.0)))
		"m":
			# Whole metres for distances stepped in metres; camera offsets step in centimetres.
			var step := float(pd.get("step", 1.0))
			if step >= 1.0:
				return "%d m" % int(round(f))
			return ("%.2f m" % f) if step < 0.1 else ("%.1f m" % f)
		"min":
			return ScreenWords.w("settings.min", {"round": int(round(f))})
		"s":
			return "%d s" % int(round(f))
		"slots":
			return "%d" % int(round(f))
	if String(pd.get("type", "")) == "int":
		return "%d" % int(round(f))
	return "%.2f" % f


func _read(key: String) -> Variant:
	if prefs != null:
		return prefs.get_pref(player_slot, key) if prefs.has_pref(key) else null
	if _local.has(key):
		return _local[key]
	for pd: Dictionary in FALLBACK_DEFS:
		if String(pd["key"]) == key:
			return pd["default"]
	return null


func _write(key: String, value: Variant) -> Dictionary:
	if prefs != null:
		return prefs.set_pref(player_slot, key, value, true, is_host)
	_local[key] = value
	return {"ok": true, "value": value}


func _refresh_all() -> void:
	_syncing = true
	for key: String in _rows.keys():
		_refresh_row(key)
	if _opt_quality != null:
		var qi := QUALITY_PRESETS.find(_current_quality())
		_opt_quality.select(qi if qi >= 0 else 2)
	if _opt_fps != null:
		_opt_fps.select(FPS_CAP_VALUES.find(Engine.max_fps))
	_refresh_binding_modes()
	_refresh_scale_notice()
	_refresh_log_place()
	_syncing = false


func _refresh_row(key: String) -> void:
	var rec: Dictionary = _rows[key]
	var v: Variant = _read(key)
	if key == "camera.perspective" and scene != null and is_instance_valid(scene) and scene.has_method(&"current_camera_label"):
		v = "third_person" if String(scene.call(&"current_camera_label")).find("3rd") >= 0 else "first_person"
	if v == null:
		return
	var was := _syncing
	_syncing = true
	match String(rec["type"]):
		"bool":
			var cb := rec["toggle"] as CheckButton
			cb.set_pressed_no_signal(bool(v))
			cb.text = ScreenWords.w("settings.on") if bool(v) else ScreenWords.w("settings.off")
		"float", "int":
			(rec["slider"] as HSlider).set_value_no_signal(float(v))
			(rec["value_label"] as Label).text = _format_value(rec["def"], v)
		"enum":
			var idx := (rec["values"] as Array).find(String(v))
			if idx >= 0:
				(rec["option"] as OptionButton).select(idx)
	_syncing = was


func _after_change(key: String, value: Variant) -> void:
	var pd: Dictionary = (_rows[key] as Dictionary).get("def", {}) if _rows.has(key) else {}
	if String(pd.get("scope", "per_player")) == "host":
		_dirty_host = true
	else:
		_dirty_slot = true
	_apply_live(key, value)
	if key == PLAY_LOG_KEY:
		_refresh_log_place()
	pref_changed.emit(key, value)
	if key == "accessibility.text_size" and not _dragging_text:
		set_text_scale(float(value))
	_disarm_defaults()
	_set_status(ScreenWords.w("settings.changes_are_kept_as_you_make"))
	if persist and prefs != null and _save_timer != null and _save_timer.is_inside_tree():
		_save_timer.start(SAVE_DELAY_S)


func _apply_live(key: String, value: Variant) -> void:
	var headless := DisplayServer.get_name() == "headless"
	if prefs != null and (key.begins_with("graphics.") or key == "display.vsync") and prefs.has_pref("graphics.quality"):
		if key == "graphics.quality":
			GraphicsQuality.forget_chosen_before(prefs, player_slot, is_host)
		GraphicsQuality.apply_prefs(prefs, player_slot, scene if scene != null and is_instance_valid(scene) else null, get_viewport())
	if key == "display.vsync" and not headless:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(value) else DisplayServer.VSYNC_DISABLED)
	elif key == "display.window_mode" and not headless:
		match String(value):
			"windowed":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			"borderless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			"fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	if key == AccessibilityLive.SCALE_KEY or (key == AccessibilityLive.TEXT_KEY and not _dragging_text):
		_show_scale()                          # the text size moves the limit on the scale
	if key.begins_with("input.") and input_binder != null and prefs != null:
		input_binder.sync_from_client_prefs(player_slot, prefs)
		_refresh_binding_modes()
	if scene == null or not is_instance_valid(scene):
		return
	if key == "camera.perspective":
		_sync_live_camera(String(value))
	var pc: Variant = scene.get("player_ctrl")
	if pc is Object and is_instance_valid(pc) and (pc as Object).has_method(&"apply_client_prefs"):
		(pc as Object).call(&"apply_client_prefs")
	if key.begins_with("accessibility.") and prefs != null:
		var orch: Variant = scene.get("hud_orchestrator")
		if orch is Object and is_instance_valid(orch) and (orch as Object).has_method(&"apply_client_prefs"):
			(orch as Object).call(&"apply_client_prefs", prefs)


func _sync_live_camera(want: String) -> void:
	if not scene.has_method(&"toggle_camera_view") or not scene.has_method(&"current_camera_label"):
		return
	var live_third := String(scene.call(&"current_camera_label")).find("3rd") >= 0
	if (want == "third_person") != live_third:
		scene.call(&"toggle_camera_view")


func _refresh_binding_modes() -> void:
	if _controls_page != null and is_instance_valid(_controls_page):
		_controls_page.refresh()


# ------------------------------------------------------------------ graphics

func _gq_script() -> Script:
	if not ResourceLoader.exists(GRAPHICS_QUALITY_SCRIPT):
		return null
	return ResourceLoader.load(GRAPHICS_QUALITY_SCRIPT) as Script


func _current_quality() -> String:
	var gq := _gq_script()
	if gq != null and gq.has_method(&"get_current_preset_name"):
		return String(gq.call(&"get_current_preset_name"))
	return ScreenWords.w("settings.high")


func _on_quality_selected(idx: int) -> void:
	if _syncing or idx < 0 or idx >= QUALITY_PRESETS.size():
		return
	var preset := QUALITY_PRESETS[idx]
	if prefs != null and prefs.has_pref("display.render_distance"):
		var res := prefs.set_pref(player_slot, "display.render_distance", int(QUALITY_RENDER_DISTANCE[preset]), true, is_host)
		if bool(res.get("ok", false)):
			if _rows.has("display.render_distance"):
				_refresh_row("display.render_distance")
			_after_change("display.render_distance", res["value"])
	var gq := _gq_script()
	if gq != null and gq.has_method(&"apply_preset"):
		if scene != null and is_instance_valid(scene):
			gq.call(&"apply_preset", preset.to_lower(), get_viewport())
		else:
			gq.call(&"apply_preset", preset.to_lower())
	pref_changed.emit("graphics.quality", preset)


func _on_fps_selected(idx: int) -> void:
	if _syncing or idx < 0 or idx >= FPS_CAP_VALUES.size():
		return
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = FPS_CAP_VALUES[idx]
	pref_changed.emit("graphics.fps_cap", FPS_CAP_VALUES[idx])


# ------------------------------------------------------------------ defaults, saving, status

func _on_defaults_pressed() -> void:
	if prefs == null:
		return
	var now := Time.get_ticks_msec()
	if _defaults_armed_ms < 0 or now - _defaults_armed_ms > 6000:
		_defaults_armed_ms = now
		_btn_defaults.text = ScreenWords.w("settings.press_again_to_restore")
		_set_status(ScreenWords.w("settings.this_puts_every_setting_on"))
		return
	_disarm_defaults()
	prefs.reset_slot(player_slot)
	if input_binder != null:
		input_binder.reset_slot(player_slot)
		input_binder.sync_from_client_prefs(player_slot, prefs)
	_dirty_slot = true
	_refresh_all()
	for key: String in _rows.keys():
		var pd: Dictionary = (_rows[key] as Dictionary)["def"]
		if String(pd.get("scope", "per_player")) == "host":
			continue
		var v: Variant = _read(key)
		_apply_live(key, v)
		pref_changed.emit(key, v)
	var ts: Variant = _read("accessibility.text_size")
	if ts is float or ts is int:
		set_text_scale(float(ts))
	_flush_save()
	_set_status(ScreenWords.w("settings.defaults_restored"))


func _disarm_defaults() -> void:
	_defaults_armed_ms = -1
	if _btn_defaults != null:
		_btn_defaults.text = ScreenWords.w("settings.restore_defaults")


func _flush_save() -> void:
	if _save_timer != null and is_instance_valid(_save_timer) and not _save_timer.is_stopped():
		_save_timer.stop()
	if not persist or prefs == null:
		_dirty_slot = false
		_dirty_host = false
		return
	var ok := true
	if _dirty_slot:
		ok = bool(prefs.save_slot(player_slot).get("ok", false)) and ok
		if input_binder != null:
			input_binder.save_slot(player_slot)
		_dirty_slot = false
	if _dirty_host and is_host:
		ok = bool(prefs.save_host().get("ok", false)) and ok
	_dirty_host = false
	if not ok:
		_set_status(ScreenWords.w("settings.these_settings_could_not_be"))


func _set_status(text: String) -> void:
	if _status != null and is_instance_valid(_status):
		_status.text = text


## What the player looks at on the Controls page, in the footer; nothing to say of it: the footer's own line.
## In a small window with large text the footer has no room for it: it stands on the page then, below the row it is about.
func _say(text: String) -> void:
	_set_status(text if text != "" and not _tight else ScreenWords.w("settings.changes_are_kept_as_you_make"))
	_controls_page.call(&"tell_below", text if _tight else "")


## Room in the footer for the longest line the open page may put there, so the page above does not jump from row to row.
func _fit_status() -> void:
	if _status == null or not is_inside_tree():
		return
	var h := 0.0
	if active_tab() == "controls" and _controls_page != null and _status.size.x > 1.0:
		var fs := _status.get_theme_font_size(&"font_size")
		var font := _status.get_theme_font(&"font")
		h = font.get_multiline_string_size(String(_controls_page.call(&"longest_line")), HORIZONTAL_ALIGNMENT_LEFT, _status.size.x, fs).y
		h += float(roundi(h / font.get_height(fs)) - 1) * _status.get_theme_constant(&"line_spacing")
		var tight := h > ((_pages["controls"] as Control).size.y + _status.size.y) * FOOTER_SHARE
		if tight != _tight:
			_tight = tight
			_say("")
		if tight:
			h = 0.0
	_status.custom_minimum_size.y = ceilf(h)


# ------------------------------------------------------------------ presentation

func _show_page(id: String) -> void:
	_set_status(ScreenWords.w("settings.changes_are_kept_as_you_make"))
	_fit_status.call_deferred()
	for pid: String in _pages.keys():
		(_pages[pid] as Control).visible = pid == id
	# Keep keyboard focus on the open tab's pennant when focus was on the tab row.
	var vp := get_viewport()
	var owner_ctl := vp.gui_get_focus_owner() if vp != null else null
	if owner_ctl != null and _win != null and owner_ctl.get_parent() == _win.tab_row:
		_focus_active_tab()


func _focus_active_tab() -> void:
	if _win == null or not visible or not is_inside_tree():
		return
	for ch in _win.tab_row.get_children():
		var b := ch as Button
		if b != null and String(b.get_meta(&"tab_id", "")) == active_tab():
			b.grab_focus()
			return


## Buttons carry body-size text (16 du floor); the kit's button face is 15 du at text size 1.0.
func _apply_font_floors() -> void:
	if _win == null:
		return
	var btn_px := Metrics.font(16, _text_scale, Metrics.FLOOR_BODY)
	for b: Button in [_win.close_button, _btn_defaults]:
		if b != null:
			b.add_theme_font_size_override(&"font_size", btn_px)
	for rec: Dictionary in _rows.values():
		for k: String in ["option", "toggle"]:
			if rec.has(k):
				(rec[k] as Control).add_theme_font_size_override(&"font_size", Metrics.font(17, _text_scale, Metrics.FLOOR_BODY))
	for ob: OptionButton in [_opt_quality, _opt_fps]:
		if ob != null:
			ob.add_theme_font_size_override(&"font_size", Metrics.font(17, _text_scale, Metrics.FLOOR_BODY))


## Pennant tabs share the row by the length of their names; the face shrinks (never under 13 du) if the row is
## too narrow for all five at the wanted size.
func _fit_tabs() -> void:
	if _win == null or not is_inside_tree():
		return
	var tabs: Array[Button] = []
	for ch in _win.tab_row.get_children():
		if ch is Button:
			tabs.append(ch as Button)
	if tabs.is_empty():
		return
	var row_w: float = (_win.tab_row.get_parent() as Control).size.x      # the room there is, not what the names take
	if row_w <= 1.0:
		row_w = _win.window_rect().size.x - 140.0
	var sep := float(_win.tab_row.get_theme_constant(&"separation"))
	var px := Metrics.font(16, _text_scale, Metrics.FLOOR_BODY)
	var widths: Array[float] = []
	while true:
		widths.clear()
		var total := sep * float(tabs.size() - 1)
		for b: Button in tabs:
			var font := b.get_theme_font(&"font")
			var sb := b.get_theme_stylebox(&"normal")
			var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + sb.get_minimum_size().x + 4.0
			widths.append(w)
			total += w
		if total <= row_w or px <= 13:
			break
		px -= 1
	for i in tabs.size():
		tabs[i].add_theme_font_size_override(&"font_size", px)
		tabs[i].size_flags_stretch_ratio = widths[i]
		tabs[i].tooltip_text = tabs[i].text
