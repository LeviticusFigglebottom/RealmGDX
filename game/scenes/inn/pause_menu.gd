extends CanvasLayer
## Pause / settings menu (InputMap pause / menu_back), skinned with the Neutral Realm UiSkin
## (docs/UI_STYLE.md §2, §6, §9).
## Wired directly to ClientPrefsStore (Audio Master/Music/SFX/Voice/Ambience, Camera FOV & Head Bob,
## Controls Mouse Sensitivity / Invert Y / Deadzone / 6 Hold-vs-Toggle modes, Accessibility Motion
## Reduction / Text Size / Subtitles / Bark Captions / Colour-Blind Cues, AND Gameplay Combat Style,
## Camera Perspective, Gore), while preserving Step 0c Neutral polish & U2 prompt/bark suppression.
## Pausing is a host setting (MULTIPLAYER_READY rule 8): in single-player the host is this player.

const SkinLib := preload("res://ui/ui_skin.gd")
const PrefsT := preload("res://scenes/inn/player_prefs.gd")

const TABS := [
	{"id": "gameplay", "label": "GAMEPLAY"},
	{"id": "controls", "label": "CONTROLS"},
	{"id": "audio", "label": "AUDIO"},
	{"id": "accessibility", "label": "ACCESSIBILITY"},
]

const TOGGLE_PREFS := [
	["input.toggle_sprint", "Sprint (Toggle)"],
	["input.toggle_crouch", "Crouch (Toggle)"],
	["input.toggle_attack", "Heavy Attack (Toggle)"],
	["input.toggle_block", "Block (Toggle)"],
	["input.toggle_yield", "Yield (Toggle)"],
	["input.toggle_spell_radial", "Spell Radial (Toggle)"],
]

const AUDIO_PREFS := [
	["audio.master_volume", "Master volume"],
	["audio.music_volume", "Music volume"],
	["audio.sfx_volume", "SFX volume"],
	["audio.voice_volume", "Voice volume"],
	["audio.ambience_volume", "Ambience volume"],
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
	dim.color = Color(0.05, 0.04, 0.03, 0.56)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# Centred by a full-screen CenterContainer (a bare PanelContainer anchored to the centre of a CanvasLayer
	# keeps its top-left corner there).
	var center := CenterContainer.new()
	center.name = "PauseCenter"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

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
	eyebrow.text = "THE REALM · PAUSED"
	eyebrow.theme_type_variation = "SectionLabel"
	v.add_child(eyebrow)

	var title := Label.new()
	title.name = "PauseTitle"
	title.text = "One Evening at the Inn"
	title.theme_type_variation = "TitleLabel"
	v.add_child(title)

	var sub := Label.new()
	sub.name = "PauseSubtitle"
	sub.text = "A realm that remembers what happened in it."
	sub.theme_type_variation = "SubtitleLabel"
	v.add_child(sub)

	v.add_child(HSeparator.new())

	# Category tabs for clean, uncluttered access to all ClientPrefsStore settings
	var tab_row := HBoxContainer.new()
	tab_row.name = "PrefsTabs"
	tab_row.add_theme_constant_override("separation", 8)
	v.add_child(tab_row)
	for td: Dictionary in TABS:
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

	_add_row_label(g_play, "Combat style (combat.style)")
	_style = _option(["simple", "directional"], func(i: int) -> void:
		set_pref_value("gameplay.combat_style", ["simple", "directional"][i]))
	g_play.add_child(_style)
	pref_controls["gameplay.combat_style"] = _style

	_add_row_label(g_play, "Camera")
	_camera = _option(["first person", "third person"], func(i: int) -> void:
		set_pref_value("camera.perspective", ["first_person", "third_person"][i]))
	g_play.add_child(_camera)
	pref_controls["camera.perspective"] = _camera

	_add_row_label(g_play, "Gore (content.gore)")
	_gore = _option(["off", "low", "full"], func(i: int) -> void:
		set_pref_value("gameplay.gore", ["off", "low", "full"][i]))
	g_play.add_child(_gore)
	pref_controls["gameplay.gore"] = _gore

	_sens_label = _add_row_label(g_play, "Mouse sensitivity 1.00")
	_sens = _make_slider(0.2, 4.0, 0.05, func(x: float) -> void:
		_sens_label.text = "Mouse sensitivity %.2f" % x
		set_pref_value("input.mouse_sensitivity", x))
	g_play.add_child(_sens)
	pref_controls["input.mouse_sensitivity"] = _sens

	_fov_label = _add_row_label(g_play, "Field of view 68°")
	_fov = _make_slider(55.0, 110.0, 1.0, func(x: float) -> void:
		_fov_label.text = "Field of view %.0f°" % x
		set_pref_value("camera.fov_deg", x))
	g_play.add_child(_fov)
	pref_controls["camera.fov_deg"] = _fov

	# --- Tab 2: Controls (Invert Y, Gamepad Deadzone, 6 Hold-vs-Toggle modes) ---
	var g_ctrl := _make_grid("controls")
	stack.add_child(g_ctrl)

	_add_row_label(g_ctrl, "Invert vertical look (Y)")
	_invert_y = CheckBox.new()
	_invert_y.text = "Inverted"
	_invert_y.toggled.connect(func(on: bool) -> void: set_pref_value("input.invert_y", on))
	g_ctrl.add_child(_invert_y)
	pref_controls["input.invert_y"] = _invert_y

	_deadzone_label = _add_row_label(g_ctrl, "Gamepad deadzone 0.15")
	_deadzone = _make_slider(0.0, 0.5, 0.01, func(x: float) -> void:
		_deadzone_label.text = "Gamepad deadzone %.2f" % x
		set_pref_value("input.gamepad_deadzone", x))
	g_ctrl.add_child(_deadzone)
	pref_controls["input.gamepad_deadzone"] = _deadzone

	for td_row: Array in TOGGLE_PREFS:
		var pkey := String(td_row[0])
		var plbl := String(td_row[1])
		_add_row_label(g_ctrl, plbl)
		var cb := CheckBox.new()
		cb.text = "Toggle"
		cb.toggled.connect(func(on: bool) -> void: set_pref_value(pkey, on))
		g_ctrl.add_child(cb)
		_toggle_checks[pkey] = cb
		pref_controls[pkey] = cb

	# --- Tab 3: Audio (Master, Music, SFX, Voice, Ambience) ---
	var g_aud := _make_grid("audio")
	stack.add_child(g_aud)

	for arow: Array in AUDIO_PREFS:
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

	_head_bob_label = _add_row_label(g_acc, "Head bob 50%")
	_head_bob = _make_slider(0.0, 1.0, 0.05, func(x: float) -> void:
		_head_bob_label.text = "Head bob %d%%" % int(round(x * 100.0))
		set_pref_value("camera.head_bob", x))
	g_acc.add_child(_head_bob)
	pref_controls["camera.head_bob"] = _head_bob

	_add_row_label(g_acc, "Motion reduction")
	_motion_red = CheckBox.new()
	_motion_red.text = "Disable bob & jolts"
	_motion_red.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.motion_reduction", on))
	g_acc.add_child(_motion_red)
	pref_controls["accessibility.motion_reduction"] = _motion_red

	_text_size_label = _add_row_label(g_acc, "Text size 1.00x")
	_text_size = _make_slider(0.85, 1.75, 0.05, func(x: float) -> void:
		_text_size_label.text = "Text size %.2fx" % x
		set_pref_value("accessibility.text_size", x))
	g_acc.add_child(_text_size)
	pref_controls["accessibility.text_size"] = _text_size

	_add_row_label(g_acc, "Subtitles")
	_subtitles = CheckBox.new()
	_subtitles.text = "Enabled"
	_subtitles.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.subtitles", on))
	g_acc.add_child(_subtitles)
	pref_controls["accessibility.subtitles"] = _subtitles

	_add_row_label(g_acc, "Bark captions")
	_bark_captions = CheckBox.new()
	_bark_captions.text = "Enabled"
	_bark_captions.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.bark_captions", on))
	g_acc.add_child(_bark_captions)
	pref_controls["accessibility.bark_captions"] = _bark_captions

	_add_row_label(g_acc, "Caption speaker names")
	_speaker_names = CheckBox.new()
	_speaker_names.text = "Enabled"
	_speaker_names.toggled.connect(func(on: bool) -> void: set_pref_value("accessibility.caption_speaker_names", on))
	g_acc.add_child(_speaker_names)
	pref_controls["accessibility.caption_speaker_names"] = _speaker_names

	_add_row_label(g_acc, "Colour-blind cues")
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
	_resume_btn.text = "RESUME"
	_resume_btn.theme_type_variation = "PrimaryButton"
	_resume_btn.pressed.connect(close)
	row.add_child(_resume_btn)

	_rest_btn = Button.new()
	_rest_btn.name = "RestButton"
	_rest_btn.text = "REST UNTIL EVENING"
	_rest_btn.pressed.connect(_rest)
	row.add_child(_rest_btn)

	_photo_btn = Button.new()
	_photo_btn.name = "PhotoModeButton"
	_photo_btn.text = "PHOTO MODE"
	_photo_btn.pressed.connect(_open_photo_mode)
	row.add_child(_photo_btn)

	_quit_btn = Button.new()
	_quit_btn.name = "QuitButton"
	_quit_btn.text = "QUIT"
	_quit_btn.pressed.connect(func() -> void: get_tree().quit())
	row.add_child(_quit_btn)

	var foot := Label.new()
	foot.name = "PauseFooter"
	foot.text = "Esc resumes. F1 in game lists the controls."
	foot.theme_type_variation = "SubtitleLabel"
	v.add_child(foot)


func select_tab(tab_id: String) -> void:
	if not _tab_grids.has(tab_id):
		return
	current_tab = tab_id
	for tid: String in _tab_grids.keys():
		(_tab_grids[tid] as GridContainer).visible = (tid == tab_id)
		if _tab_buttons.has(tid):
			(_tab_buttons[tid] as Button).set_pressed_no_signal(tid == tab_id)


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
	_sens_label.text = "Mouse sensitivity %.2f" % sens_v
	_fov.set_value_no_signal(fov_v)
	_fov_label.text = "Field of view %.0f°" % fov_v

	_invert_y.set_pressed_no_signal(bool(st.get_pref(player_slot, "input.invert_y")))
	_deadzone.set_value_no_signal(dz_v)
	_deadzone_label.text = "Gamepad deadzone %.2f" % dz_v
	for pkey: String in _toggle_checks.keys():
		(_toggle_checks[pkey] as CheckBox).set_pressed_no_signal(bool(st.get_pref(player_slot, pkey)))

	for akey: String in _audio_sliders.keys():
		var row: Array = _audio_sliders[akey]
		var av := float(st.get_pref(player_slot, akey))
		(row[0] as HSlider).set_value_no_signal(av)
		(row[1] as Label).text = "%s %d%%" % [String(row[2]), int(round(av * 100.0))]

	_head_bob.set_value_no_signal(bob_v)
	_head_bob.editable = not mot_v
	_head_bob_label.text = "Head bob %d%%" % int(round((0.0 if mot_v else bob_v) * 100.0))
	_motion_red.set_pressed_no_signal(mot_v)
	text_scale = clampf(ts_v, 0.85, 1.75)
	_text_size.set_value_no_signal(ts_v)
	_text_size_label.text = "Text size %.2fx" % ts_v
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
	_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	if scene != null and scene.get("hud") != null and not keep_prompts:
		scene.hud.world_prompts(false)
	if not keep_barks:
		BarkLabel.set_all_visible(false)
	get_tree().paused = true


func close() -> void:
	visible = false
	get_tree().paused = false
	if scene != null and scene.get("hud") != null:
		scene.hud.world_prompts(true)
	BarkLabel.set_all_visible(true)
	if _was_captured and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Live preference update entry point for UI widgets and tests; accepts both canonical ClientPrefsStore
## keys and legacy M2 aliases.
func set_pref_value(key: String, value: Variant) -> void:
	var st := _ensure_backing_store()
	var ckey := PrefsT.canonical_key(key)
	var res := st.set_pref(player_slot, ckey, value, true, true)
	if not bool(res.get("ok", false)):
		return
	if ckey == "accessibility.text_size":
		text_scale = clampf(float(res["value"]), 0.85, 1.75)
		_apply_theme()
	elif ckey == "accessibility.motion_reduction":
		var mot_on := bool(res["value"])
		if _head_bob != null:
			_head_bob.editable = not mot_on
		if _head_bob_label != null:
			_head_bob_label.text = "Head bob %d%%" % int(round(st.effective_head_bob(player_slot) * 100.0))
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
		close()
		get_viewport().set_input_as_handled()
