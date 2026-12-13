extends CanvasLayer
## Pause / settings menu (Esc), skinned with the Neutral Realm UiSkin (docs/UI_STYLE.md §2, §6, §9).
## Exposes the per-player prefs: combat.style, camera, content.gore, mouse sensitivity; plus Rest until
## evening and Quit. Pausing is a host setting (MULTIPLAYER_READY rule 8): in a single-player session the
## host is this player, so the tree pauses.

const SkinLib := preload("res://ui/ui_skin.gd")

var scene: Node                    # the inn scene (prefs, pc, send)
var text_scale := 1.0
var active_skin_id := "neutral"
var active_theme: Theme = null
var active_spec: Dictionary = {}

var _root: PanelContainer
var _style: OptionButton
var _camera: OptionButton
var _gore: OptionButton
var _sens: HSlider
var _sens_label: Label
var _resume_btn: Button
var _rest_btn: Button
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
	_build()
	_apply_theme()
	visible = false
	get_viewport().size_changed.connect(_apply_theme)
	visibility_changed.connect(_on_visibility_changed)


func _option(items: Array, on_pick: Callable) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(String(it))
	o.custom_minimum_size = Vector2(230, 0)
	o.item_selected.connect(on_pick)
	return o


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

	# Recessed dark-leather inset for player preferences
	var recess := PanelContainer.new()
	recess.name = "PrefsRecess"
	recess.theme_type_variation = "InnerRecessPanel"
	v.add_child(recess)

	var g := GridContainer.new()
	g.name = "PrefsGrid"
	g.columns = 2
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 10)
	recess.add_child(g)

	var style_lbl := Label.new()
	style_lbl.text = "Combat style (combat.style)"
	style_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.add_child(style_lbl)
	_style = _option(["simple", "directional"], func(i: int) -> void: _pref("combat_style", ["simple", "directional"][i]))
	g.add_child(_style)

	var cam_lbl := Label.new()
	cam_lbl.text = "Camera"
	cam_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.add_child(cam_lbl)
	_camera = _option(["first person", "third person"], func(i: int) -> void: _pref("camera", ["first_person", "third_person"][i]))
	g.add_child(_camera)

	var gore_lbl := Label.new()
	gore_lbl.text = "Gore (content.gore)"
	gore_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.add_child(gore_lbl)
	_gore = _option(["off", "low", "full"], func(i: int) -> void: _pref("gore", ["off", "low", "full"][i]))
	g.add_child(_gore)

	_sens_label = Label.new()
	_sens_label.text = "Mouse sensitivity 1.00"
	_sens_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.add_child(_sens_label)

	_sens = HSlider.new()
	_sens.min_value = 0.2
	_sens.max_value = 3.0
	_sens.step = 0.05
	_sens.custom_minimum_size = Vector2(230, 26)
	_sens.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sens.value_changed.connect(func(x: float) -> void:
		_sens_label.text = "Mouse sensitivity %.2f" % x
		_pref("mouse_sensitivity", x))
	g.add_child(_sens)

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
	_root.custom_minimum_size = Vector2(minf(vs.x * 0.56, 620.0), 0.0)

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
	if _sens != null:
		_sens.add_theme_stylebox_override("slider", slider_bg)
		_sens.add_theme_stylebox_override("grabber_area", slider_fill)
		_sens.add_theme_stylebox_override("grabber_area_highlight", slider_hl)

	var pop_sb := StyleBoxFlat.new()
	pop_sb.bg_color = ground.lightened(0.04)
	pop_sb.border_color = metal
	pop_sb.set_border_width_all(1)
	pop_sb.set_corner_radius_all(2)
	pop_sb.set_content_margin_all(6)
	var pop_hover := StyleBoxFlat.new()
	pop_hover.bg_color = Color(metal.r, metal.g, metal.b, 0.25)
	pop_hover.set_corner_radius_all(2)
	for opt: OptionButton in [_style, _camera, _gore]:
		if opt == null:
			continue
		var pop := opt.get_popup()
		if pop != null:
			pop.add_theme_stylebox_override("panel", pop_sb)
			pop.add_theme_stylebox_override("hover", pop_hover)
			pop.add_theme_color_override("font_color", ink)
			pop.add_theme_color_override("font_hover_color", accent)


func _on_visibility_changed() -> void:
	if scene != null and scene.get("hud") != null and not keep_prompts:
		scene.hud.world_prompts(not visible)
	if visible:
		if not keep_barks:
			BarkLabel.set_all_visible(false)
	else:
		BarkLabel.set_all_visible(true)


func open() -> void:
	_apply_theme()
	if scene != null and scene.get("prefs") != null:
		var p = scene.prefs
		_style.select(["simple", "directional"].find(p.combat_style))
		_camera.select(["first_person", "third_person"].find(p.camera))
		_gore.select(["off", "low", "full"].find(p.gore))
		_sens.set_value_no_signal(p.mouse_sensitivity)
		_sens_label.text = "Mouse sensitivity %.2f" % p.mouse_sensitivity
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


func _pref(key: String, value: Variant) -> void:
	if scene == null or scene.get("prefs") == null:
		return
	scene.prefs.set(key, value)
	scene._apply_prefs()


func _rest() -> void:
	close()
	if scene != null and scene.has_method("send"):
		scene.send(&"request_compression", {"factor": 60.0, "until": "evening"})


func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

