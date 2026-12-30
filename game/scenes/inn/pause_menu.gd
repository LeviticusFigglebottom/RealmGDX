extends CanvasLayer
## The inn's pause menu (InputMap pause / menu_back). The player sees the same carved gilt arch as the valley
## (menu_gilt, docked at the left safe edge over a dim, the world visible to the right) with the inn's lines:
## Resume, Journal & Map, Settings, Rest until evening, Save journey, Photo mode, Return to title, Quit.
## "Settings" opens the shared SettingsWindow (res://ui/settings_window.gd) beside the column, as everywhere else.
## The older inline settings grid is kept built but hidden (`_root`, `pref_controls`) for the scripts that drive
## prefs through it; every change still lands in ClientPrefsStore and runs the same side effects.
## Wired directly to ClientPrefsStore (Audio Master/Music/SFX/Voice/Ambience, Camera FOV & Head Bob,
## Controls Mouse Sensitivity / Invert Y / Deadzone / 6 Hold-vs-Toggle modes, Accessibility Motion
## Reduction / Text Size / Subtitles / Bark Captions / Colour-Blind Cues, AND Gameplay Combat Style,
## Camera Perspective, Gore), while preserving Step 0c Neutral polish & U2 prompt/bark suppression.
## Pausing is a host setting (MULTIPLAYER_READY rule 8): in single-player the host is this player.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const PrefsT := preload("res://scenes/inn/player_prefs.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const UiWindow := preload("res://ui/kit/ui_window.gd")
const SettingsWindow := preload("res://ui/settings_window.gd")
const KeyCapT := preload("res://ui/kit/ui_keycap.gd")

const COLUMN_W := 400.0
const COLUMN_H := 836.0
const SETTINGS_GAP := 16.0

const TABS := [
	{"id": "gameplay", "label": "pause.gameplay"},
	{"id": "controls", "label": "pause.controls"},
	{"id": "audio", "label": "pause.audio"},
	{"id": "accessibility", "label": "pause.accessibility"},
]

const TOGGLE_PREFS := [
	["input.toggle_sprint", "pause.sprint_toggle"],
	["input.toggle_crouch", "pause.crouch_toggle"],
	["input.toggle_attack", "pause.heavy_attack_toggle"],
	["input.toggle_block", "pause.block_toggle"],
	["input.toggle_yield", "pause.yield_toggle"],
	["input.toggle_spell_radial", "pause.spell_radial_toggle"],
]

const AUDIO_PREFS := [
	["audio.master_volume", "pause.master_volume"],
	["audio.music_volume", "pause.music_volume"],
	["audio.sfx_volume", "pause.sfx_volume"],
	["audio.voice_volume", "pause.voice_volume"],
	["audio.ambience_volume", "pause.ambience_volume"],
]

const COLOUR_BLIND_VALUES := ["off", "deuteranopia", "protanopia", "tritanopia", "high_contrast_symbols"]

var scene: Node                    # the inn scene (prefs, pc, input_binder, send)
var prefs_store: ClientPrefsStore
var input_binder: InputBinder
var player_slot := 0
var text_scale := 1.0
var active_skin_id := "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}
var current_tab := "gameplay"
var pref_controls: Dictionary = {} # canonical ClientPrefsStore key -> Control

var _root: PanelContainer
var _style: OptionButton
var _camera: OptionButton
var _gore: OptionButton
var _sens: HSlider
var _sens_label: Label
var _fov: HSlider
var _fov_label: Label
var _head_bob: HSlider
var _head_bob_label: Label
var _text_size: HSlider
var _text_size_label: Label
var _deadzone: HSlider
var _deadzone_label: Label
var _invert_y: CheckBox
var _motion_red: CheckBox
var _subtitles: CheckBox
var _bark_captions: CheckBox
var _speaker_names: CheckBox
var _colour_blind: OptionButton
var _audio_sliders: Dictionary = {}      # pref_key -> [HSlider, Label, String]
var _toggle_checks: Dictionary = {}      # pref_key -> CheckBox
var _tab_buttons: Dictionary = {}        # tab_id -> Button
var _tab_grids: Dictionary = {}          # tab_id -> GridContainer
var _scroll: ScrollContainer
var _all_sliders: Array[HSlider] = []
var _all_options: Array[OptionButton] = []
var _resume_btn: Button
var _rest_btn: Button
var _photo_btn: Button
var _quit_btn: Button
var _was_captured := false
var keep_barks := false            # control `keepbarks` (F3 must FAIL): leave 3D barks visible behind the modal
var keep_prompts := false          # control `keepprompts`: negative control leaving world prompts visible while paused
var _legacy: Control                # the hidden inline settings grid (kept for scripts; the player uses SettingsWindow)
var _arch: PanelContainer
var _arch_col: VBoxContainer
var _arch_title: Label
var _arch_status: Label
var _arch_feedback: Label
var _arch_buttons: Array[Button] = []
var _arch_list: VBoxContainer
var _arch_seps: Array[HSeparator] = []
var _settings: SettingsWindow = null


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	keep_barks = "keepbarks" in args
	keep_prompts = "keepprompts" in args
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	PlayerController._ensure_actions()
	_ensure_backing_store()
	_build()
	refresh_controls()
	_apply_theme()
	visible = false
	get_viewport().size_changed.connect(_apply_theme)
	visibility_changed.connect(_on_visibility_changed)


func bind_prefs_store(p_store: ClientPrefsStore, p_slot: int = 0, p_binder: InputBinder = null) -> void:
	prefs_store = p_store
	player_slot = p_slot
	if p_binder != null:
		input_binder = p_binder
	if prefs_store != null:
		text_scale = clampf(float(prefs_store.get_pref(player_slot, "accessibility.text_size")), 0.85, 1.75)
	if _root != null:
		refresh_controls()
		_apply_theme()


func _ensure_backing_store() -> ClientPrefsStore:
	if prefs_store == null and scene != null:
		var sp: Variant = scene.get("prefs")
		if sp != null and sp.get("store") is ClientPrefsStore:
			prefs_store = sp.get("store") as ClientPrefsStore
			player_slot = int(sp.get("slot"))
		if input_binder == null and scene.get("input_binder") is InputBinder:
			input_binder = scene.get("input_binder") as InputBinder
	if prefs_store == null:
		prefs_store = ClientPrefsStore.new(true)
	if input_binder == null and scene != null and scene.get("pc") != null:
		var pc_obj: Variant = scene.get("pc")
		if pc_obj.get("input_binder") is InputBinder:
			input_binder = pc_obj.get("input_binder") as InputBinder
	return prefs_store


func _option(items: Array, on_pick: Callable) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(String(it))
	o.custom_minimum_size = Vector2(230, 0)
	o.item_selected.connect(on_pick)
	_all_options.append(o)
	return o


func _make_slider(min_v: float, max_v: float, step_v: float, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.custom_minimum_size = Vector2(230, 26)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(on_change)
	_all_sliders.append(s)
	return s


func _make_grid(tab_id: String) -> GridContainer:
	var g := GridContainer.new()
	g.name = "PrefsGrid_" + tab_id
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 10)
	g.visible = (tab_id == current_tab)
	_tab_grids[tab_id] = g
	return g


func _add_row_label(g: GridContainer, txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(l)
	return l


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "PauseBackdrop"
	dim.color = Color(0.02, 0.015, 0.012, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_meta(&"ui_full_bleed", true)
	add_child(dim)

	_build_arch()

	# The older inline settings grid: built (scripts drive prefs through `pref_controls`) and never shown.
	var center := CenterContainer.new()
	center.name = "PauseCenter"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.visible = false
	add_child(center)
	_legacy = center

	_root = PanelContainer.new()
	_root.name = "PauseRoot"
	_root.rotation = 0.0
	center.add_child(_root)

	var v := VBoxContainer.new()
	v.name = "PauseColumn"
	v.add_theme_constant_override("separation", 10)
	_root.add_child(v)

	var eyebrow := Label.new()
	eyebrow.name = "PauseEyebrow"
	eyebrow.text = ScreenWords.w("pause.the_realm_paused")
	eyebrow.theme_type_variation = "SectionLabel"
	v.add_child(eyebrow)

	var title := Label.new()
	title.name = "PauseTitle"
	title.text = ScreenWords.w("pause.one_evening_at_the_inn")
	title.theme_type_variation = "TitleLabel"
	v.add_child(title)

	var sub := Label.new()
	sub.name = "PauseSubtitle"
	sub.text = ScreenWords.w("pause.a_realm_that_remembers_what")
	sub.theme_type_variation = "SubtitleLabel"
	v.add_child(sub)

	v.add_child(HSeparator.new())

	# Category tabs for clean, uncluttered access to all ClientPrefsStore settings
	var tab_row := HBoxContainer.new()
	tab_row.name = "PrefsTabs"
	tab_row.add_theme_constant_override("separation", 8)
	v.add_child(tab_row)
	for td: Dictionary in ScreenWords.said(TABS):
		var tid := String(td["id"])
		var tb := Button.new()
		tb.name = "Tab_" + tid
		tb.text = String(td["label"])
		tb.toggle_mode = true
		tb.button_pressed = (tid == current_tab)
		tb.pressed.connect(func() -> void: select_tab(tid))
		tab_row.add_child(tb)
		_tab_buttons[tid] = tb

	# Recessed dark-leather inset with scroll safety (scales cleanly up to 1.75x text size)
	var recess := PanelContainer.new()
	recess.name = "PrefsRecess"
	recess.theme_type_variation = "InnerRecessPanel"
	v.add_child(recess)

	_scroll = ScrollContainer.new()
	_scroll.name = "PrefsScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(540, 236)
	recess.add_child(_scroll)

	var stack := VBoxContainer.new()
	stack.name = "PrefsStack"
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(stack)

	# --- Tab 1: Gameplay (preserves the 4 original M2 pref widgets + live FOV) ---
	var g_play := _make_grid("gameplay")
	stack.add_child(g_play)

	_add_row_label(g_play, ScreenWords.w("pause.combat_style_combat_style"))
	_style = _option(["simple", "directional"], func(i: int) -> void:
		set_pref_value("gameplay.combat_style", ["simple", "directional"][i]))
	g_play.add_child(_style)
	pref_controls["gameplay.combat_style"] = _style

	_add_row_label(g_play, ScreenWords.w("pause.camera"))
	_camera = _option([ScreenWords.w("pause.first_person"), ScreenWords.w("pause.third_person")], func(i: int) -> void:
		set_pref_value("camera.perspective", ["first_person", "third_person"][i]))
	g_play.add_child(_camera)
	pref_controls["camera.perspective"] = _camera

	_add_row_label(g_play, ScreenWords.w("pause.gore_content_gore"))
	_gore = _option(["off", "low", "full"], func(i: int) -> void:
		set_pref_value("gameplay.gore", ["off", "low", "full"][i]))
	g_play.add_child(_gore)
	pref_controls["gameplay.gore"] = _gore

	_sens_label = _add_row_label(g_play, ScreenWords.w("pause.mouse_sensitivity_1_00"))
	_sens = _make_slider(0.2, 4.0, 0.05, func(x: float) -> void:
		_sens_label.text = ScreenWords.w("pause.mouse_sensitivity", {"x": "%.2f" % [x]})
		set_pref_value("input.mouse_sensitivity", x))
	g_play.add_child(_sens)
	pref_controls["input.mouse_sensitivity"] = _sens

	_fov_label = _add_row_label(g_play, ScreenWords.w("pause.field_of_view_68"))
	_fov = _make_slider(55.0, 110.0, 1.0, func(x: float) -> void:
		_fov_label.text = ScreenWords.w("pause.field_of_view", {"x": "%.0f" % [x]})
		set_pref_value("camera.fov_deg", x))
	g_play.add_child(_fov)
	pref_controls["camera.fov_deg"] = _fov

	# --- Tab 2: Controls (Invert Y, Gamepad Deadzone, 6 Hold-vs-Toggle modes) ---
	var g_ctrl := _make_grid("controls")
	stack.add_child(g_ctrl)

	_add_row_label(g_ctrl, ScreenWords.w("pause.invert_vertical_look_y"))
	_invert_y = CheckBox.new()
	_invert_y.text = ScreenWords.w("pause.inverted")
	_invert_y.toggled.connect(func(on: bool) -> void: set_pref_value("input.invert_y", on))
	g_ctrl.add_child(_invert_y)
	pref_controls["input.invert_y"] = _invert_y

	_deadzone_label = _add_row_label(g_ctrl, ScreenWords.w("pause.gamepad_deadzone_0_15"))
	_deadzone = _make_slider(0.0, 0.5, 0.01, func(x: float) -> void:
		_deadzone_label.text = ScreenWords.w("pause.gamepad_deadzone", {"x": "%.2f" % [x]})
		set_pref_value("input.gamepad_deadzone", x))
	g_ctrl.add_child(_deadzone)
	pref_controls["input.gamepad_deadzone"] = _deadzone

	for td_row: Array in ScreenWords.said(TOGGLE_PREFS):
		var pkey := String(td_row[0])
		var plbl := String(td_row[1])
		_add_row_label(g_ctrl, plbl)
		var cb := CheckBox.new()
		cb.text = ScreenWords.w("pause.toggle")
		cb.toggled.connect(func(on: bool) -> void: set_pref_value(pkey, on))
		g_ctrl.add_child(cb)
		_toggle_checks[pkey] = cb
		pref_controls[pkey] = cb

	# --- Tab 3: Audio (Master, Music, SFX, Voice, Ambience) ---
	var g_aud := _make_grid("audio")
	stack.add_child(g_aud)

	for arow: Array in ScreenWords.said(AUDIO_PREFS):
		var akey := String(arow[0])
		var albl_base := String(arow[1])
		var albl := _add_row_label(g_aud, "%s 100%%" % albl_base)
		var asl := _make_slider(0.0, 1.0, 0.05, func(x: float) -> void:
			albl.text = "%s %d%%" % [albl_base, int(round(x * 100.0))]
			set_pref_value(akey, x))
		g_aud.add_child(asl)
		_audio_sliders[akey] = [asl, albl, albl_base]
		pref_controls[akey] = asl

	# --- Tab 4: Accessibility & Camera Comfort ---
	var g_acc := _make_grid("accessibility")
	stack.add_child(g_acc)

	_head_bob_label = _add_row_label(g_acc, ScreenWords.w("pause.head_bob_50"))
	_head_bob = _make_slider(0.0, 1.0, 0.05, func(x: float) -> void:
		_head_bob_label.text = ScreenWords.w("pause.head_bob", {"round": int(round(x * 100.0))})
		set_pref_value("camera.head_bob", x))
	g_acc.add_child(_head_bob)
	pref_controls["camera.head_bob"] = _head_bob

	_add_row_label(g_acc, ScreenWords.w("pause.motion_reduction"))
	_motion_red = CheckBox.new()
	_motion_red.text = ScreenWords.w("pause.disable_bob_jolts")
	_motion_red.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.motion_reduction", on))
	g_acc.add_child(_motion_red)
	pref_controls["accessibility.motion_reduction"] = _motion_red

	_text_size_label = _add_row_label(g_acc, ScreenWords.w("pause.text_size_1_00x"))
	_text_size = _make_slider(0.85, 1.75, 0.05, func(x: float) -> void:
		_text_size_label.text = ScreenWords.w("pause.text_size_x", {"x": "%.2f" % [x]})
		set_pref_value("accessibility.text_size", x))
	g_acc.add_child(_text_size)
	pref_controls["accessibility.text_size"] = _text_size

	_add_row_label(g_acc, ScreenWords.w("pause.subtitles"))
	_subtitles = CheckBox.new()
	_subtitles.text = ScreenWords.w("pause.enabled")
	_subtitles.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.subtitles", on))
	g_acc.add_child(_subtitles)
	pref_controls["accessibility.subtitles"] = _subtitles

	_add_row_label(g_acc, ScreenWords.w("pause.bark_captions"))
	_bark_captions = CheckBox.new()
	_bark_captions.text = ScreenWords.w("pause.enabled")
	_bark_captions.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.bark_captions", on))
	g_acc.add_child(_bark_captions)
	pref_controls["accessibility.bark_captions"] = _bark_captions

	_add_row_label(g_acc, ScreenWords.w("pause.caption_speaker_names"))
	_speaker_names = CheckBox.new()
	_speaker_names.text = ScreenWords.w("pause.enabled")
	_speaker_names.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.caption_speaker_names", on))
	g_acc.add_child(_speaker_names)
	pref_controls["accessibility.caption_speaker_names"] = _speaker_names

	_add_row_label(g_acc, ScreenWords.w("pause.colour_blind_cues"))
	_colour_blind = _option(COLOUR_BLIND_VALUES, func(i: int) -> void:
		set_pref_value("accessibility.colour_blind_cues", COLOUR_BLIND_VALUES[i]))
	g_acc.add_child(_colour_blind)
	pref_controls["accessibility.colour_blind_cues"] = _colour_blind

	v.add_child(HSeparator.new())

	var row := HBoxContainer.new()
	row.name = "PauseActions"
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)

	_resume_btn = Button.new()
	_resume_btn.name = "ResumeButton"
	_resume_btn.text = ScreenWords.w("pause.resume")
	_resume_btn.theme_type_variation = "PrimaryButton"
	_resume_btn.pressed.connect(close)
	row.add_child(_resume_btn)

	_rest_btn = Button.new()
	_rest_btn.name = "RestButton"
	_rest_btn.text = ScreenWords.w("pause.rest_until_evening")
	_rest_btn.pressed.connect(_rest)
	row.add_child(_rest_btn)

	_photo_btn = Button.new()
	_photo_btn.name = "PhotoModeButton"
	_photo_btn.text = ScreenWords.w("pause.photo_mode")
	_photo_btn.pressed.connect(_open_photo_mode)
	row.add_child(_photo_btn)

	_quit_btn = Button.new()
	_quit_btn.name = "QuitButton"
	_quit_btn.text = ScreenWords.w("pause.quit_2")
	_quit_btn.pressed.connect(func() -> void: get_tree().quit())
	row.add_child(_quit_btn)

	var foot := Label.new()
	foot.name = "PauseFooter"
	InputPrompt.live(foot, ScreenWords.raw("pause.resumes_in_game_lists_the"))
	foot.theme_type_variation = "SubtitleLabel"
	v.add_child(foot)


func _arch_button(txt: String, node_name: String, cb: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	if primary:
		b.theme_type_variation = &"PrimaryButton"
	b.pressed.connect(cb)
	_arch_buttons.append(b)
	return b


## Leaves at once when nothing would be lost, else asks in the place of the buttons.
var _leave_q: LeaveQuestion = null

func _ask_to_leave(leave: Callable) -> void:
	_show_settings(false)
	if not _leave_q.ask(scene, _arch_buttons[0].get_parent() as Control, leave):
		leave.call()


func _arch_rule(width: float) -> HSeparator:
	var sep := HSeparator.new()
	sep.custom_minimum_size = Vector2(width, 0.0)
	sep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arch_seps.append(sep)
	return sep


## The gilt arch column the player sees (the valley's pause, with the inn's own lines).
func _build_arch() -> void:
	_arch = PanelContainer.new()
	_arch.name = "PauseArch"
	_arch.mouse_filter = Control.MOUSE_FILTER_STOP
	_arch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_arch)
	_arch_col = VBoxContainer.new()
	_arch_col.name = "PauseArchColumn"
	_arch.add_child(_arch_col)
	var eyebrow := Label.new()
	eyebrow.name = "PauseArchEyebrow"
	eyebrow.text = ScreenWords.w("pause.at_rest_in")
	eyebrow.theme_type_variation = &"SectionLabel"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arch_col.add_child(eyebrow)
	_arch_title = Label.new()
	_arch_title.name = "PauseArchTitle"
	_arch_title.text = ScreenWords.w("pause.the_sunken_flagon")
	_arch_title.theme_type_variation = &"TitleLabel"
	_arch_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arch_title.clip_text = true
	_arch_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_arch_col.add_child(_arch_title)
	_arch_status = Label.new()
	_arch_status.name = "PauseArchStatus"
	_arch_status.theme_type_variation = &"SubtitleLabel"
	_arch_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arch_status.clip_text = true
	_arch_col.add_child(_arch_status)
	_arch_col.add_child(_arch_rule(200.0))
	var btns := VBoxContainer.new()
	btns.name = "PauseArchButtons"
	btns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# On a canvas too low for the column at its tightest (text 1.75) the buttons scroll; else this fills the arch.
	var scroll := ScrollContainer.new()
	scroll.name = "PauseArchScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arch_col.add_child(scroll)
	_arch_list = VBoxContainer.new()
	_arch_list.name = "PauseArchList"
	_arch_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_arch_list)
	_arch_list.add_child(btns)
	btns.add_child(_arch_button(ScreenWords.w("pause.resume"), "ArchResume", close, true))
	btns.add_child(_arch_button(ScreenWords.w("pause.journal_map"), "ArchJournal", func() -> void:
		close()
		var orch: Variant = scene.get("world_hud") if scene != null else null
		if orch is WorldHudOrchestrator:
			(orch as WorldHudOrchestrator).open_screen(&"journal")))
	btns.add_child(_arch_button(ScreenWords.w("pause.settings"), "ArchSettings", func() -> void: _show_settings(not is_settings_open())))
	btns.add_child(_arch_button(ScreenWords.w("pause.rest_until_evening"), "ArchRest", _rest))
	btns.add_child(_arch_button(ScreenWords.w("pause.save_journey"), "ArchSave", func() -> void:
		if scene != null and scene.has_method(&"quicksave"):
			var r: Variant = scene.call(&"quicksave")
			_arch_feedback.text = ScreenWords.w("pause.your_journey_has_been_recorded") if r is Dictionary and bool((r as Dictionary).get("ok", false)) else ScreenWords.w("pause.the_journey_could_not_be_saved")))
	btns.add_child(_arch_button(ScreenWords.w("pause.photo_mode"), "ArchPhoto", _open_photo_mode))
	btns.add_child(_arch_rule(140.0))
	btns.add_child(_arch_button(ScreenWords.w("pause.return_to_title"), "ArchTitle", _ask_to_leave.bind(func() -> void:
		close()
		if scene != null and scene.has_signal(&"return_to_menu_requested"):
			scene.emit_signal(&"return_to_menu_requested")
		elif scene != null and scene.has_method(&"request_return_to_menu"):
			scene.call(&"request_return_to_menu"))))
	btns.add_child(_arch_button(ScreenWords.w("pause.quit_to_desktop"), "ArchQuit", _ask_to_leave.bind(func() -> void:
		get_tree().paused = false
		get_tree().quit(0))))
	_leave_q = LeaveQuestion.new()
	_leave_q.build(_arch_button)
	_arch_list.add_child(_leave_q)
	_arch_feedback = Label.new()
	_arch_feedback.name = "PauseArchFeedback"
	_arch_feedback.theme_type_variation = &"SubtitleLabel"
	_arch_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arch_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arch_col.add_child(_arch_feedback)


func _arch_rect() -> Rect2:
	var canvas := Metrics.canvas_size(get_viewport())
	var safe := Metrics.safe_rect(canvas)
	var h := minf(COLUMN_H, safe.size.y)
	return Rect2(safe.position.x, safe.position.y + (safe.size.y - h) * 0.5, COLUMN_W, h)


func _layout_arch() -> void:
	if _arch == null:
		return
	var ts := Metrics.text_scale(text_scale)
	var arch_sb := Art.slice("menu_gilt/arch")
	_arch.add_theme_stylebox_override(&"panel", arch_sb)
	var rect := _arch_rect()
	var inner := rect.size - arch_sb.get_minimum_size()
	var tight := false
	var eff := ts
	while true:
		_arch.theme = Art.theme("menu_gilt", eff)
		_arch_col.add_theme_constant_override(&"separation", 4 if tight else 8)
		var px := Metrics.font(17, eff, Metrics.FLOOR_BODY)
		for b: Button in _arch_buttons:
			var primary := b.theme_type_variation == &"PrimaryButton"
			b.custom_minimum_size = Vector2(0.0, 0.0 if tight else (54.0 if primary else 46.0))
			b.add_theme_font_size_override(&"font_size", px + (2 if primary else 0))
		for sep: HSeparator in _arch_seps:
			sep.add_theme_constant_override(&"separation", 6 if tight else 12)
		_leave_q.add_theme_constant_override(&"separation", 6 if tight else 14)
		_leave_q.words.add_theme_font_size_override(&"font_size", Metrics.font(18, eff, Metrics.FLOOR_BODY))
		var bp := _arch_buttons[0].get_parent() as VBoxContainer
		bp.add_theme_constant_override(&"separation", 4 if tight else 8)
		_arch_title.add_theme_font_size_override(&"font_size", Metrics.font(30, eff))
		var need := _arch_col.get_combined_minimum_size() + Vector2(0.0, _arch_list.get_combined_minimum_size().y)
		if (need.y <= inner.y + 0.5 and need.x <= inner.x + 0.5) or (tight and eff <= 0.85):
			break
		if not tight:
			tight = true
		else:
			eff = maxf(0.85, eff - 0.05)
	_arch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_arch.position = rect.position.round()
	_arch.size = rect.size.round()


func _refresh_arch_status() -> void:
	if _arch_status == null:
		return
	var txt := ""
	if scene != null and scene.get("bubble") != null:
		var st: Variant = scene.bubble.get("store")
		if st != null:
			var t: int = int(st.tick)
			var dw := String(scene.call(&"realm_date")) if scene.has_method(&"realm_date") else ScreenWords.w("pause.day", {"st": int(st.day_of(t))})
			txt = "%s · %02d:%02d" % [dw.substr(0, 1).to_upper() + dw.substr(1), int(st.hour_of(t)), t % 60]
	_arch_status.text = txt


## The shared settings window (created on first use); capture tools and tests select tabs through it.
func settings_window() -> SettingsWindow:
	if _settings == null or not is_instance_valid(_settings):
		_settings = SettingsWindow.new()
		add_child(_settings)
		_settings.setup(_ensure_backing_store(), player_slot, {
			"dock": UiWindow.DOCK_RIGHT_OF,
			"dock_reserve": COLUMN_W + SETTINGS_GAP,
			"scrim_alpha": 0.0,
			"scene": scene,
			"text_scale": text_scale,
			"close_text": ScreenWords.w("pause.back"),
		})
		_settings.pref_changed.connect(_on_window_pref_changed)
		_settings.closed.connect(func() -> void:
			if visible and not _arch_buttons.is_empty():
				_arch_buttons[2].grab_focus())
	return _settings


func is_settings_open() -> bool:
	return _settings != null and is_instance_valid(_settings) and _settings.is_open()


func _show_settings(on: bool) -> void:
	if on:
		var sw: SettingsWindow = settings_window()
		if not sw.is_open():
			sw.open()
	elif is_settings_open():
		_settings.close()


## The settings window wrote the store: run the same side effects the inline grid does.
func _on_window_pref_changed(key: String, value: Variant) -> void:
	_after_pref(PrefsT.canonical_key(key), value)
	refresh_controls()


func select_tab(tab_id: String) -> void:
	if not _tab_grids.has(tab_id):
		return
	current_tab = tab_id
	for tid: String in _tab_grids.keys():
		(_tab_grids[tid] as GridContainer).visible = (tid == tab_id)
		if _tab_buttons.has(tid):
			(_tab_buttons[tid] as Button).set_pressed_no_signal(tid == tab_id)


func _apply_theme() -> void:
	_layout_arch()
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
	_root.custom_minimum_size = Vector2(minf(vs.x * 0.62, 680.0), 0.0)
	if _scroll != null:
		_scroll.custom_minimum_size = Vector2(minf(vs.x * 0.54, 580.0), clampf(vs.y * 0.30, 210.0, 340.0))

	# Restrained leather/brass slider rail & dropdown popup matching the Neutral skin.
	var ground: Color = active_spec["ground_color"]
	var ink: Color = active_spec["ink_color"]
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

	var pop_sb := StyleBoxFlat.new()
	pop_sb.bg_color = ground.lightened(0.04)
	pop_sb.border_color = metal
	pop_sb.set_border_width_all(1)
	pop_sb.set_corner_radius_all(2)
	pop_sb.set_content_margin_all(6)
	var pop_hover := StyleBoxFlat.new()
	pop_hover.bg_color = Color(metal.r, metal.g, metal.b, 0.25)
	pop_hover.set_corner_radius_all(2)
	for opt: OptionButton in _all_options:
		if opt == null:
			continue
		var pop := opt.get_popup()
		if pop != null:
			pop.add_theme_stylebox_override("panel", pop_sb)
			pop.add_theme_stylebox_override("hover", pop_hover)
			pop.add_theme_color_override("font_color", ink)
			pop.add_theme_color_override("font_hover_color", accent)


func refresh_controls() -> void:
	var st := _ensure_backing_store()
	if _style == null:
		return
	var style_v := String(st.get_pref(player_slot, "gameplay.combat_style"))
	var cam_v := String(st.get_pref(player_slot, "camera.perspective"))
	var gore_v := String(st.get_pref(player_slot, "gameplay.gore"))
	var sens_v := float(st.get_pref(player_slot, "input.mouse_sensitivity"))
	var fov_v := float(st.get_pref(player_slot, "camera.fov_deg"))
	var dz_v := float(st.get_pref(player_slot, "input.gamepad_deadzone"))
	var bob_v := float(st.get_pref(player_slot, "camera.head_bob"))
	var mot_v := bool(st.get_pref(player_slot, "accessibility.motion_reduction"))
	var ts_v := float(st.get_pref(player_slot, "accessibility.text_size"))

	_style.select(maxi(0, ["simple", "directional"].find(style_v)))
	_camera.select(maxi(0, ["first_person", "third_person"].find(cam_v)))
	_gore.select(maxi(0, ["off", "low", "full"].find(gore_v)))
	_sens.set_value_no_signal(sens_v)
	_sens_label.text = ScreenWords.w("pause.mouse_sensitivity_2", {"sens_v": "%.2f" % [sens_v]})
	_fov.set_value_no_signal(fov_v)
	_fov_label.text = ScreenWords.w("pause.field_of_view_2", {"fov_v": "%.0f" % [fov_v]})

	_invert_y.set_pressed_no_signal(bool(st.get_pref(player_slot, "input.invert_y")))
	_deadzone.set_value_no_signal(dz_v)
	_deadzone_label.text = ScreenWords.w("pause.gamepad_deadzone_2", {"dz_v": "%.2f" % [dz_v]})
	for pkey: String in _toggle_checks.keys():
		(_toggle_checks[pkey] as CheckBox).set_pressed_no_signal(bool(st.get_pref(player_slot, pkey)))

	for akey: String in _audio_sliders.keys():
		var row: Array = _audio_sliders[akey]
		var av := float(st.get_pref(player_slot, akey))
		(row[0] as HSlider).set_value_no_signal(av)
		(row[1] as Label).text = "%s %d%%" % [String(row[2]), int(round(av * 100.0))]

	_head_bob.set_value_no_signal(bob_v)
	_head_bob.editable = not mot_v
	_head_bob_label.text = ScreenWords.w("pause.head_bob", {"round": int(round((0.0 if mot_v else bob_v) * 100.0))})
	_motion_red.set_pressed_no_signal(mot_v)
	text_scale = clampf(ts_v, 0.85, 1.75)
	_text_size.set_value_no_signal(ts_v)
	_text_size_label.text = ScreenWords.w("pause.text_size_x_2", {"ts_v": "%.2f" % [ts_v]})
	_subtitles.set_pressed_no_signal(bool(st.get_pref(player_slot, "accessibility.subtitles")))
	_bark_captions.set_pressed_no_signal(bool(st.get_pref(player_slot, "accessibility.bark_captions")))
	_speaker_names.set_pressed_no_signal(bool(st.get_pref(player_slot, "accessibility.caption_speaker_names")))
	var cb_v := String(st.get_pref(player_slot, "accessibility.colour_blind_cues"))
	_colour_blind.select(maxi(0, COLOUR_BLIND_VALUES.find(cb_v)))


func _on_visibility_changed() -> void:
	if scene != null and scene.get("hud") != null and not keep_prompts:
		scene.hud.world_prompts(not visible)
	if visible:
		if not keep_barks:
			BarkLabel.set_all_visible(false)
	else:
		BarkLabel.set_all_visible(true)


func open() -> void:
	refresh_controls()
	_apply_theme()
	_refresh_arch_status()
	if _arch_feedback != null:
		var caps: PackedStringArray = KeyCapT.action_caps(&"pause", KeyCapT.pad_connected())
		_arch_feedback.text = (ScreenWords.w("pause.back_to_the_evening", {"caps": caps[0]})) if not caps.is_empty() else ""
	MouseCaptureOwner.hold(self, &"pause", true)
	visible = true
	if scene != null and scene.get("hud") != null and not keep_prompts:
		scene.hud.world_prompts(false)
	if not keep_barks:
		BarkLabel.set_all_visible(false)
	# The HUD rests under the pause, as in the valley: the arch and the room, nothing between.
	if scene != null and scene.get("hud") is CanvasLayer and not keep_prompts:
		(scene.hud as CanvasLayer).visible = false
	get_tree().paused = true
	if not _arch_buttons.is_empty() and _arch_buttons[0].is_inside_tree():
		_arch_buttons[0].grab_focus()


func close() -> void:
	_show_settings(false)
	_leave_q.stay()
	var vp := get_viewport()
	if vp != null:
		vp.gui_release_focus()
	visible = false
	get_tree().paused = false
	if scene != null and scene.get("hud") != null:
		scene.hud.world_prompts(true)
		if scene.hud is CanvasLayer:
			(scene.hud as CanvasLayer).visible = true
	BarkLabel.set_all_visible(true)
	MouseCaptureOwner.hold(self, &"pause", false)
	if scene != null and scene.has_method(&"sync_modal_input_state"):
		scene.call(&"sync_modal_input_state")


## Live preference update entry point for UI widgets and tests; accepts both canonical ClientPrefsStore
## keys and legacy M2 aliases.
func set_pref_value(key: String, value: Variant) -> void:
	var st := _ensure_backing_store()
	var ckey := PrefsT.canonical_key(key)
	var res := st.set_pref(player_slot, ckey, value, true, true)
	if not bool(res.get("ok", false)):
		return
	_after_pref(ckey, res["value"])


## What a pref change does beyond the store (both the inline grid and the SettingsWindow come here).
func _after_pref(ckey: String, value: Variant) -> void:
	var st := _ensure_backing_store()
	if ckey == "accessibility.text_size":
		text_scale = clampf(float(value), 0.85, 1.75)
		_apply_theme()
		AccessibilityLive.apply_ui_scale(self, st, player_slot)   # the text size moves the limit on the scale
	elif ckey == "accessibility.motion_reduction":
		var mot_on := bool(value)
		if _head_bob != null:
			_head_bob.editable = not mot_on
		if _head_bob_label != null:
			_head_bob_label.text = ScreenWords.w("pause.head_bob", {"round": int(round(st.effective_head_bob(player_slot) * 100.0))})
	if ckey.begins_with("audio."):
		PrefsT.apply_audio_buses(st, player_slot)
	if input_binder != null and (ckey.begins_with("input.toggle_") or ckey == "input.gamepad_deadzone"):
		input_binder.sync_from_client_prefs(player_slot, st)
	if scene != null and scene.has_method("_apply_prefs"):
		scene._apply_prefs()
	elif scene != null and scene.get("pc") != null:
		var pc_obj: PlayerController = scene.get("pc")
		pc_obj.bind_prefs(st, input_binder, false)


func _pref(key: String, value: Variant) -> void:
	set_pref_value(key, value)


func _rest() -> void:
	close()
	if scene != null and scene.has_method("send"):
		scene.send(&"request_compression", {"factor": 60.0, "until": "evening"})


func _open_photo_mode() -> void:
	close()
	if scene == null:
		return
	var orch: Variant = scene.get("world_hud")
	if orch == null:
		orch = scene.get("hud_orchestrator")
	if orch is WorldHudOrchestrator:
		(orch as WorldHudOrchestrator).enter_photo_mode()


func _unhandled_input(e: InputEvent) -> void:
	if not visible and scene != null:
		var orch: Variant = scene.get("world_hud")
		if orch == null:
			orch = scene.get("hud_orchestrator")
		if orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).is_photo_mode_open():
			if e.is_action_pressed(&"menu_back") or e.is_action_pressed(&"pause"):
				(orch as WorldHudOrchestrator).exit_photo_mode()
				get_viewport().set_input_as_handled()
				return
	if visible and (e.is_action_pressed(&"menu_back") or e.is_action_pressed(&"pause")):
		if is_settings_open():
			_show_settings(false)
		elif _leave_q.is_asking():
			_leave_q.stay()
			_arch_buttons[0].grab_focus()
		else:
			close()
		get_viewport().set_input_as_handled()
