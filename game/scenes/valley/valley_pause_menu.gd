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
	var zzt := Time.get_ticks_usec()
	layer = Metrics.LAYER_PAUSE
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ready:54")
	process_mode = Node.PROCESS_MODE_ALWAYS
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ready:55")
	PlayerController._ensure_actions()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ready:56")
	_build()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ready:57")
	_apply_theme()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ready:58")
	var vp := get_viewport()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ready:59")
	if vp != null and not vp.size_changed.is_connected(_apply_theme):
		vp.size_changed.connect(_apply_theme)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ready:61")
	visible = false


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var vp := get_viewport()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _exit_tree:66")
	if vp != null and vp.size_changed.is_connected(_apply_theme):
		vp.size_changed.disconnect(_apply_theme)


static func _make_button(txt: String, cb: Callable) -> Button:
	var zzt := Time.get_ticks_usec()
	var b := Button.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _make_button:72")
	b.text = txt
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _make_button:73")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _make_button:74")
	b.focus_mode = Control.FOCUS_ALL
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _make_button:75")
	b.pressed.connect(cb)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _make_button:76")
	return b


func _build() -> void:
	var zzt := Time.get_ticks_usec()
	_dim = ColorRect.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:81")
	_dim.name = "PauseDim"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:82")
	_dim.color = Color(0.02, 0.015, 0.012, DIM_ALPHA)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:83")
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:84")
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:85")
	_dim.set_meta(&"ui_full_bleed", true)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:86")
	add_child(_dim)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:88")
	_panel = PanelContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:89")
	_panel.name = "PauseRoot"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:90")
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:91")
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:92")
	add_child(_panel)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:94")
	var v := VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:95")
	v.name = "PauseColumn"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:96")
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:97")
	_panel.add_child(v)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:98")
	_root_vbox = v

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:100")
	_eyebrow = Label.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:101")
	_eyebrow.name = "PauseEyebrow"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:102")
	_eyebrow.text = ScreenWords.w("valley.pause_menu.at_rest_in")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:103")
	_eyebrow.theme_type_variation = &"SectionLabel"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:104")
	_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:105")
	_eyebrow.clip_text = true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:106")
	v.add_child(_eyebrow)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:108")
	_title = Label.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:109")
	_title.name = "PauseTitle"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:110")
	_title.text = ScreenWords.w(DEFAULT_PLACE)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:111")
	_title.theme_type_variation = &"TitleLabel"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:112")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:113")
	_title.clip_text = true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:114")
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:115")
	v.add_child(_title)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:117")
	_status = Label.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:118")
	_status.name = "PauseSubtitle"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:119")
	_status.text = ""
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:120")
	_status.theme_type_variation = &"SubtitleLabel"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:121")
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:122")
	_status.clip_text = true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:123")
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:124")
	v.add_child(_status)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:126")
	_sep_top = HSeparator.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:127")
	_sep_top.name = "PauseTopRule"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:128")
	_sep_top.custom_minimum_size = Vector2(200.0, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:129")
	_sep_top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:130")
	_sep_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:131")
	v.add_child(_sep_top)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:133")
	_main_view = VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:134")
	_main_view.name = "PauseMainView"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:135")
	_main_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# On a canvas too low for the column even at its tightest the buttons scroll; else this holds them and does nothing.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:137")
	_menu_scroll = ScrollContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:138")
	_menu_scroll.name = "PauseMenuScroll"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:139")
	_menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:140")
	_menu_scroll.follow_focus = true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:141")
	_menu_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:142")
	v.add_child(_menu_scroll)
	# The buttons and the question that takes their place share the scroll: under it, the question ran off the screen.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:144")
	var list := VBoxContainer.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:145")
	list.name = "PauseMenuList"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:146")
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:147")
	_menu_scroll.add_child(list)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:148")
	list.add_child(_main_view)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:150")
	_menu_buttons.clear()

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:152")
	_btn_resume = _make_button(ScreenWords.w("valley.pause_menu.resume"), func() -> void: close(true))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:153")
	_btn_resume.name = "ResumeButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:154")
	_btn_resume.theme_type_variation = &"PrimaryButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:155")
	_main_view.add_child(_btn_resume)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:156")
	_menu_buttons.append(_btn_resume)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:158")
	_btn_journal_map = _make_button(ThemeData.word("pause.journal", ScreenWords.w("valley.pause_menu.journal_map")), func() -> void:
		close(false)
		if scene != null:
			if scene.has_method(&"action_open_realm_hub"):
				scene.call(&"action_open_realm_hub", &"journal")
			elif scene.has_method(&"action_toggle_map"):
				scene.call(&"action_toggle_map")
	)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:166")
	_btn_journal_map.name = "JournalMapButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:167")
	_main_view.add_child(_btn_journal_map)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:168")
	_menu_buttons.append(_btn_journal_map)

	# The way to the codex and to the almanac: neither has a key or a page of its own.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:171")
	_btn_codex = _make_button(ScreenWords.w("valley.pause_menu.codex"), func() -> void:
		close(false)
		if scene != null and scene.has_method(&"action_open_codex"):
			scene.call(&"action_open_codex"))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:175")
	_btn_codex.name = "CodexMenuButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:176")
	_main_view.add_child(_btn_codex)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:177")
	_btn_codex.visible = ThemeTown.offers("page:codex")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:178")
	_menu_buttons.append(_btn_codex)

	# Stage 3: the Realm Ledger (every page of the realm: crafts, homestead, court, the fight, mods) from the pause menu.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:181")
	_btn_ledger = _make_button(ScreenWords.w("valley.pause_menu.realm_ledger"), func() -> void:
		close(true)
		if scene != null and scene.has_method(&"action_toggle_realm_ledger"):
			scene.call(&"action_toggle_realm_ledger"))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:185")
	_btn_ledger.name = "LedgerMenuButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:186")
	_main_view.add_child(_btn_ledger)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:187")
	_btn_ledger.visible = ThemeTown.offers("page:ledger")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:188")
	_menu_buttons.append(_btn_ledger)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:190")
	_btn_almanac = _make_button(ScreenWords.w("valley.pause_menu.almanac"), func() -> void:
		close(true)
		if scene != null and scene.has_method(&"action_toggle_season_almanac"):
			scene.call(&"action_toggle_season_almanac", true))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:194")
	_btn_almanac.name = "AlmanacMenuButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:195")
	_main_view.add_child(_btn_almanac)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:196")
	_btn_almanac.visible = ThemeTown.offers("page:almanac")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:197")
	_menu_buttons.append(_btn_almanac)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:199")
	_btn_settings = _make_button(ScreenWords.w("valley.pause_menu.settings"), func() -> void: _show_settings_view(not is_settings_open()))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:200")
	_btn_settings.name = "SettingsMenuButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:201")
	_main_view.add_child(_btn_settings)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:202")
	_menu_buttons.append(_btn_settings)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:204")
	_btn_save = _make_button(ScreenWords.w("valley.pause_menu.save_journey"), func() -> void:
		var r: Variant = scene.call(&"action_quick_save") if scene != null and scene.has_method(&"action_quick_save") else {}
		_set_feedback(ScreenWords.w("valley.pause_menu.your_journey_has_been_recorded") if r is Dictionary and bool((r as Dictionary).get("ok", false)) \
			else (ScreenWords.w("valley.pause_menu.this_journey_keeps_itself") if r is Dictionary and String((r as Dictionary).get("code", "")) == "ironman" else ScreenWords.w("valley.pause_menu.the_journey_could_not_be_saved")))
	)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:209")
	_btn_save.name = "QuickSaveMenuButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:210")
	_main_view.add_child(_btn_save)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:211")
	_menu_buttons.append(_btn_save)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:213")
	_btn_photo = _make_button(ScreenWords.w("valley.pause_menu.photo_mode"), func() -> void:
		close(false)
		if scene != null and scene.has_method(&"action_toggle_photo_mode"):
			scene.call(&"action_toggle_photo_mode", true))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:217")
	_btn_photo.name = "PhotoModeButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:218")
	_main_view.add_child(_btn_photo)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:219")
	_menu_buttons.append(_btn_photo)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:221")
	_sep_exit = HSeparator.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:222")
	_sep_exit.name = "PauseExitRule"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:223")
	_sep_exit.custom_minimum_size = Vector2(140.0, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:224")
	_sep_exit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:225")
	_sep_exit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:226")
	_main_view.add_child(_sep_exit)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:228")
	_btn_main_menu = _make_button(ScreenWords.w("valley.pause_menu.return_to_title"), _ask_to_leave.bind(func() -> void:
		close(false)
		if scene != null and scene.has_method(&"request_return_to_menu"):
			scene.call(&"request_return_to_menu")
	))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:233")
	_btn_main_menu.name = "MainMenuButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:234")
	_main_view.add_child(_btn_main_menu)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:235")
	_menu_buttons.append(_btn_main_menu)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:237")
	_btn_quit = _make_button(ScreenWords.w("valley.pause_menu.quit_to_desktop"), _ask_to_leave.bind(func() -> void:
		get_tree().paused = false
		get_tree().quit(0)
	))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:241")
	_btn_quit.name = "QuitDesktopButton"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:242")
	_main_view.add_child(_btn_quit)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:243")
	_menu_buttons.append(_btn_quit)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:245")
	_leave_q = LeaveQuestion.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:246")
	list.add_child(_leave_q)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:247")
	_leave_q.build(func(txt: String, node_name: String, cb: Callable, primary: bool) -> Button:
		var b := _make_button(txt, cb)
		b.name = node_name
		if primary:
			b.theme_type_variation = &"PrimaryButton"
		_menu_buttons.append(b)
		return b)

	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:255")
	var foot_gap := Control.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:256")
	foot_gap.name = "PauseFootGap"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:257")
	foot_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:258")
	foot_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:259")
	v.add_child(foot_gap)

	# Always laid out at the foot of the arch (the way back, or what just happened) so the column does not jump.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:262")
	_feedback_lbl = Label.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:263")
	_feedback_lbl.name = "PauseFeedbackLabel"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:264")
	_feedback_lbl.text = ""
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:265")
	_feedback_lbl.theme_type_variation = &"SubtitleLabel"
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:266")
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:267")
	_feedback_lbl.clip_text = true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:268")
	_feedback_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _build:269")
	v.add_child(_feedback_lbl)


## Leaves at once when nothing would be lost, else asks in the place of the buttons.
func _ask_to_leave(leave: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	_show_settings_view(false, false)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ask_to_leave:275")
	if not _leave_q.ask(scene, _main_view, leave):
		leave.call()


# ------------------------------------------------------------------ shared settings window

## The shared settings window (created on first use). Capture tools and tests select tabs through it.
func settings_window() -> SettingsWindow:
	var zzt := Time.get_ticks_usec()
	_ensure_settings()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd settings_window:284")
	return _settings


func _ensure_settings() -> void:
	var zzt := Time.get_ticks_usec()
	if _settings != null and is_instance_valid(_settings):
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ensure_settings:290")
	_settings = SettingsWindow.new()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ensure_settings:291")
	add_child(_settings)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ensure_settings:292")
	_settings.setup(_get_prefs_store(), _get_local_slot(), {
		"dock": UiWindow.DOCK_RIGHT_OF,
		"dock_reserve": COLUMN_W + SETTINGS_GAP,
		"scrim_alpha": 0.0,
		"scene": scene,
		"text_scale": text_scale,
		"close_text": ScreenWords.w("valley.companion_life.back"),
	})
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ensure_settings:300")
	_settings.closed.connect(_on_settings_closed)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _ensure_settings:301")
	_settings.pref_changed.connect(_on_settings_pref_changed)


func _show_settings_view(show_settings: bool, play_sfx: bool = true) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	if not _settings_quiet:
		_play_pause_foley(&"parchment_turn")
		if visible and _btn_settings != null and _btn_settings.is_inside_tree():
			_btn_settings.grab_focus()


func _on_settings_pref_changed(key: String, value: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	if key == "accessibility.text_size" and (value is float or value is int):
		# The column follows at once; the settings window rescales itself when the slider is let go.
		text_scale = clampf(float(value), 0.75, 1.75)
		_apply_theme()


func is_settings_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _settings != null and is_instance_valid(_settings) and _settings.is_open()


func _get_prefs_store() -> ClientPrefsStore:
	var zzt := Time.get_ticks_usec()
	if scene == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _get_prefs_store:338")
	var p: Variant = scene.get("prefs_store")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _get_prefs_store:339")
	return p as ClientPrefsStore if p is ClientPrefsStore else null


func _get_local_slot() -> int:
	var zzt := Time.get_ticks_usec()
	if scene != null and scene.get("local_slot") is int:
		return int(scene.get("local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _get_local_slot:345")
	return 0


# ------------------------------------------------------------------ look and layout

func _column_rect() -> Rect2:
	var zzt := Time.get_ticks_usec()
	var canvas := Metrics.canvas_size(get_viewport())
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _column_rect:352")
	var safe := Metrics.safe_rect(canvas)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _column_rect:353")
	var h := minf(COLUMN_H, safe.size.y)
	# The canvas safe edge, also on 21:9: the column keeps to the far left and leaves the middle to the world.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _column_rect:355")
	return Rect2(safe.position.x, safe.position.y + (safe.size.y - h) * 0.5, COLUMN_W, h).abs()


func _apply_theme() -> void:
	var zzt := Time.get_ticks_usec()
	if _panel == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:361")
	var rect := _column_rect()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:362")
	var arch := Art.slice("menu_gilt/arch_dark" if dark_place else "menu_gilt/arch")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:363")
	_panel.add_theme_stylebox_override(&"panel", arch)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:364")
	var inner := rect.size - arch.get_minimum_size()
	# Honour the player's text size as far as the arch allows: first tighten the spacing, then step the size down.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:366")
	_eyebrow.visible = true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:367")
	var want := Metrics.text_scale(text_scale)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:368")
	var eff := want
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:369")
	var tight := false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:370")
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
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:383")
	_effective_scale = eff
	# Still too tall (a place's long line on the lowest canvas): the small words over the name go first.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:385")
	if _root_vbox.get_combined_minimum_size().y > inner.y + 0.5:
		_eyebrow.visible = false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:387")
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:388")
	_panel.position = rect.position.round()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _apply_theme:389")
	_panel.size = rect.size.round()


func _style_column(ts: float, tight: bool) -> void:
	var zzt := Time.get_ticks_usec()
	_panel.theme = Art.theme("menu_gilt", ts)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:394")
	_root_vbox.add_theme_constant_override(&"separation", 2 if tight else 8)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:395")
	_main_view.add_theme_constant_override(&"separation", 1 if tight else 10)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:396")
	_leave_q.add_theme_constant_override(&"separation", 4 if tight else 14)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:397")
	_leave_q.words.add_theme_font_size_override(&"font_size", Metrics.font(18, ts, Metrics.FLOOR_BODY))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:398")
	var btn_px := Metrics.font(17, ts, Metrics.FLOOR_BODY)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:399")
	for b: Button in _menu_buttons:
		if b == null or not is_instance_valid(b):
			continue
		var is_res := b == _btn_resume
		b.custom_minimum_size = Vector2(0.0, 0.0 if tight else (56.0 if is_res else 50.0))
		b.add_theme_font_size_override(&"font_size", btn_px + (2 if is_res else 0))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:405")
	for sep: HSeparator in [_sep_top, _sep_exit]:
		if sep != null:
			sep.add_theme_constant_override(&"separation", 3 if tight else 14)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:408")
	_fit_line(_title, Metrics.font(32, ts), 20)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:409")
	var line_px := maxi(Metrics.FLOOR_BODY, Metrics.font(19, ts, Metrics.FLOOR_BODY) - 2)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:410")
	_fit_line(_status, line_px, Metrics.FLOOR_BODY)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _style_column:411")
	_fit_line(_feedback_lbl, line_px, Metrics.FLOOR_BODY)


## A line that is too long for the arch steps its size down to `floor_px` before it is cut with an ellipsis.
func _fit_line(lbl: Label, want_px: int, floor_px: int) -> void:
	var zzt := Time.get_ticks_usec()
	if lbl == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _fit_line:418")
	var px := want_px
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _fit_line:419")
	var font := lbl.get_theme_font(&"font")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _fit_line:420")
	var room := COLUMN_W - Art.slice("menu_gilt/arch").get_minimum_size().x
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _fit_line:421")
	while px > floor_px and font != null and font.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _fit_line:423")
	lbl.add_theme_font_size_override(&"font_size", px)


func set_text_scale(new_scale: float) -> void:
	var zzt := Time.get_ticks_usec()
	text_scale = clampf(new_scale, 0.75, 1.75)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd set_text_scale:428")
	_apply_theme()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd set_text_scale:429")
	if _settings != null and is_instance_valid(_settings):
		_settings.set_text_scale(text_scale)


## The gilt column's rect in canvas units (du).
func get_panel_rect() -> Rect2:
	var zzt := Time.get_ticks_usec()
	if _panel == null or not is_instance_valid(_panel):
		return Rect2()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd get_panel_rect:437")
	return _panel.get_global_rect()


## True when the column (and the settings window, if open) lies inside the canvas. `vp_override` is a window
## size in pixels; under the project's keep-height stretch only its aspect matters, so it is read as a 900 du
## tall canvas of that aspect.
func fits_viewport(vp_override: Vector2 = Vector2.ZERO) -> bool:
	var zzt := Time.get_ticks_usec()
	if _panel == null or not is_instance_valid(_panel):
		return false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:446")
	var vp := get_viewport()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:447")
	var canvas := Metrics.canvas_size(vp)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:448")
	if vp_override.x > 0.0 and vp_override.y > 0.0:
		var as_canvas := vp_override * (Metrics.CANVAS_H / vp_override.y)
		canvas = Vector2(minf(canvas.x, as_canvas.x), minf(canvas.y, as_canvas.y)) if vp != null else as_canvas
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:451")
	var need := _panel.get_combined_minimum_size()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:452")
	var r := _panel.get_global_rect()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:453")
	if need.x > r.size.x + 1.0 or need.y > r.size.y + 1.0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:455")
	if not Rect2(Vector2.ZERO, canvas).grow(1.0).encloses(r):
		return false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:457")
	if is_settings_open():
		var wr := _settings.window_rect()
		if not Rect2(Vector2.ZERO, canvas).grow(1.0).encloses(wr) or wr.intersects(r):
			return false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd fits_viewport:461")
	return true


func refresh() -> void:
	var zzt := Time.get_ticks_usec()
	if _btn_main_menu != null and scene != null and scene.has_method(&"can_return_to_menu"):
		_btn_main_menu.visible = bool(scene.call(&"can_return_to_menu"))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:467")
	_set_feedback("")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:468")
	if scene == null or scene.session == null or scene.session.chronicle == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:470")
	var sname: String = scene.session.settlement_name()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:471")
	_title.text = sname if sname != "" else ScreenWords.w(DEFAULT_PLACE)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:472")
	_title.tooltip_text = _title.text
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:473")
	var date_str := preload("res://ui/kit/player_words.gd").date_words(String(scene.session.chronicle.call(&"get_date")))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:474")
	var time_str := _format_time_of_day()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:475")
	_status.text = ("%s · %s" % [date_str, time_str]) if time_str != "" else date_str
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:476")
	_status.tooltip_text = _status.text
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd refresh:477")
	_apply_theme()


## The foot line: `text`, or (when empty) how to get back to the world.
func _set_feedback(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if _feedback_lbl == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _set_feedback:484")
	var said := text.strip_edges() != ""
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _set_feedback:485")
	_feedback_lbl.text = text if said else _resume_hint()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _set_feedback:486")
	_feedback_lbl.add_theme_color_override(&"font_color", Art.accent("menu_gilt") if said else Art.palette("menu_gilt")["muted"])
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _set_feedback:487")
	_feedback_lbl.tooltip_text = _feedback_lbl.text
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _set_feedback:488")
	_fit_line(_feedback_lbl, maxi(Metrics.FLOOR_BODY, Metrics.font(19, _effective_scale, Metrics.FLOOR_BODY) - 2), Metrics.FLOOR_BODY)


func _resume_hint() -> String:
	var zzt := Time.get_ticks_usec()
	if scene == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _resume_hint:494")
	var ib: Variant = scene.get("input_binder")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _resume_hint:495")
	if ib is InputBinder and (ib as InputBinder).has_action("pause"):
		var keys: Array = (ib as InputBinder).get_effective_binding(_get_local_slot(), "pause").get("keys", [])
		if not keys.is_empty():
			return ScreenWords.w("valley.pause_menu.back_to_the_world", {"human_label": InputBinder.human_label(keys[0])})
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _resume_hint:499")
	return ""


func _format_time_of_day() -> String:
	var zzt := Time.get_ticks_usec()
	if scene == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _format_time_of_day:505")
	var atmo: Variant = scene.get("atmosphere_rig")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _format_time_of_day:506")
	var hour: Variant = null
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _format_time_of_day:507")
	if atmo != null and atmo is Object and is_instance_valid(atmo):
		hour = (atmo as Object).get("hour_of_day")
		if hour == null and (atmo as Object).has_method(&"get_rig_telemetry"):
			var tel: Variant = (atmo as Object).call(&"get_rig_telemetry")
			if tel is Dictionary and (tel as Dictionary).has("hour"):
				hour = (tel as Dictionary)["hour"]
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _format_time_of_day:513")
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
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _format_time_of_day:526")
	return ""


# ------------------------------------------------------------------ open / close

## The dark-place variant (crypts, rot sites): the arch tarnished to cold iron. `open()` reads it from the scene
## (`_in_dungeon`) when the scene has one; a scene without it sets this itself.
func set_dark_place(on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if dark_place == on:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd set_dark_place:536")
	dark_place = on
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd set_dark_place:537")
	_apply_theme()


func open() -> void:
	var zzt := Time.get_ticks_usec()
	if visible or scene == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:543")
	_show_settings_view(false, false)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:544")
	_leave_q.stay()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:545")
	refresh()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:546")
	_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:547")
	if scene.hud != null and scene.hud.is_any_overlay_open():
		scene.hud.close_all_overlays()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:549")
	if scene.player_ctrl != null:
		scene.player_ctrl.input_enabled = false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:551")
	if scene.hud != null:
		scene.hud.set_suppressed(true)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:553")
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.hold(self, &"pause", true)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:555")
	if scene != null and scene.get(&"_in_dungeon") != null:
		set_dark_place(bool(scene.get(&"_in_dungeon")))
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:557")
	visible = true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:558")
	_play_pause_foley(&"panel_open")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:559")
	get_tree().paused = true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd open:560")
	if _btn_resume != null and _btn_resume.is_inside_tree():
		_btn_resume.grab_focus()


func close(recapture := true) -> void:
	var zzt := Time.get_ticks_usec()
	if not visible:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:567")
	_show_settings_view(false, false)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:568")
	_leave_q.stay()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:569")
	var vp := get_viewport()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:570")
	if vp != null:
		vp.gui_release_focus()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:572")
	visible = false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:573")
	_play_pause_foley(&"panel_close")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:574")
	get_tree().paused = false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:575")
	MouseCaptureOwner.hold(self, &"pause", false)
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd close:576")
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
	var zzt := Time.get_ticks_usec()
	var orch: Variant = scene.get("hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _back_is_taken:589")
	if orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).is_dialogue_open():
		return true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _back_is_taken:591")
	if scene.has_method(&"back_is_taken") and bool(scene.call(&"back_is_taken")):
		return true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _back_is_taken:593")
	for n: Node in get_tree().get_nodes_in_group(&"back_key_takers"):   # windows outside the scene: the waypost's journal
		if bool(n.call(&"back_is_taken")):
			return true
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _back_is_taken:596")
	return false


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if scene == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:602")
	if not visible and scene.has_method(&"_exchange_open") and bool(scene.call(&"_exchange_open")):
		return                      # a body, a chest or a keeper's boards are open: Back is theirs
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:604")
	var orch_pre: Variant = scene.get("hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:605")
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
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:615")
	if not visible and orch_pre is WorldHudOrchestrator and not (orch_pre as WorldHudOrchestrator).is_any_modal_open():
		var csh: CalendarSeasonHud = (orch_pre as WorldHudOrchestrator).calendar_season_hud
		if csh != null and is_instance_valid(csh) and csh.almanac_expanded and csh.visible \
				and (event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"pause")):
			(orch_pre as WorldHudOrchestrator).toggle_season_almanac(false)
			get_viewport().set_input_as_handled()
			return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:622")
	var want_toggle := false
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:623")
	if visible:
		want_toggle = (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
			or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause"))
	else:
		want_toggle = InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:628")
	if not want_toggle:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:630")
	if scene.is_automated_mode():
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:632")
	if visible and is_settings_open():
		_show_settings_view(false)
		get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:636")
	if visible and _leave_q.is_asking():
		_leave_q.stay()
		_btn_resume.grab_focus()
		get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:641")
	var orch: Variant = scene.get("hud_orchestrator")
	# Lane b-pad: Esc on the interaction card (granary, notice board, stall, arrest, a station) belongs to the card's
	# owner (LivingValley / the orchestrator close it); it never opens the pause menu over the card.
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:644")
	if not visible and orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).is_interaction_card_open():
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:646")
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
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:664")
	if not visible and _back_is_taken():
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:666")
	if scene.hud != null and scene.hud.is_any_overlay_open():
		scene.hud.close_all_overlays()
		if scene.has_method(&"sync_modal_input_state"):
			scene.call(&"sync_modal_input_state", true)
		get_viewport().set_input_as_handled()
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:672")
	if visible:
		close(true)
	else:
		open()
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _unhandled_input:676")
	get_viewport().set_input_as_handled()


func _play_pause_foley(action: StringName) -> void:
	var zzt := Time.get_ticks_usec()
	if scene == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _play_pause_foley:682")
	var orch: Variant = scene.get("hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _play_pause_foley:683")
	if orch is WorldHudOrchestrator:
		(orch as WorldHudOrchestrator).play_ui_foley(action)
		return
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _play_pause_foley:686")
	var ab: Variant = scene.get("audio_bridge")
	zzt = LoadTrace.zz(zzt, "valley_pause_menu.gd _play_pause_foley:687")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		var was_muted := AudioServer.is_bus_mute(0)
		var sl := int(scene.get("local_slot")) if scene.get("local_slot") is int else 0
		(ab as WorldAudioBridge).on_ui_event(action, sl)
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
