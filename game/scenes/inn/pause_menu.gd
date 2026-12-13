extends CanvasLayer
## Pause / settings menu (Esc). Exposes the per-player prefs: combat.style, camera, content.gore, mouse
## sensitivity; plus Rest until evening and Quit. Pausing is a host setting (MULTIPLAYER_READY rule 8): in a
## single-player session the host is this player, so the tree pauses.

var scene: Node                    # the inn scene (prefs, pc, send)
var _root: PanelContainer
var _style: OptionButton
var _camera: OptionButton
var _gore: OptionButton
var _sens: HSlider
var _sens_label: Label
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
	visible = false
	visibility_changed.connect(_on_visibility_changed)


func _label(t: String, size := 20, col := Color(0.93, 0.9, 0.84)) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _option(items: Array, on_pick: Callable) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(String(it))
	o.add_theme_font_size_override("font_size", 18)
	o.item_selected.connect(on_pick)
	return o


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_root = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.055, 0.045, 0.94)
	sb.border_color = Color(0.62, 0.48, 0.28)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(24)
	_root.add_theme_stylebox_override("panel", sb)
	# centred by a full-screen CenterContainer (a bare PanelContainer anchored to the centre of a CanvasLayer
	# keeps its top-left corner there)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	center.add_child(_root)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_root.add_child(v)
	v.add_child(_label("Paused — One Evening at the Inn", 26, Color(0.95, 0.78, 0.45)))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	g.add_child(_label("Combat style (combat.style)"))
	_style = _option(["simple", "directional"], func(i: int) -> void: _pref("combat_style", ["simple", "directional"][i]))
	g.add_child(_style)
	g.add_child(_label("Camera"))
	_camera = _option(["first person", "third person"], func(i: int) -> void: _pref("camera", ["first_person", "third_person"][i]))
	g.add_child(_camera)
	g.add_child(_label("Gore (content.gore)"))
	_gore = _option(["off", "low", "full"], func(i: int) -> void: _pref("gore", ["off", "low", "full"][i]))
	g.add_child(_gore)
	_sens_label = _label("Mouse sensitivity 1.00")
	g.add_child(_sens_label)
	_sens = HSlider.new()
	_sens.min_value = 0.2
	_sens.max_value = 3.0
	_sens.step = 0.05
	_sens.custom_minimum_size = Vector2(240, 24)
	_sens.value_changed.connect(func(x: float) -> void:
		_sens_label.text = "Mouse sensitivity %.2f" % x
		_pref("mouse_sensitivity", x))
	g.add_child(_sens)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for b: Array in [["Resume", close], ["Rest until evening", _rest], ["Quit", func() -> void: get_tree().quit()]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.add_theme_font_size_override("font_size", 18)
		btn.pressed.connect(b[1])
		row.add_child(btn)
	v.add_child(_label("Esc resumes. F1 in game lists the controls.", 15, Color(0.7, 0.66, 0.58)))


func _on_visibility_changed() -> void:
	if scene != null and scene.hud != null and not keep_prompts:
		scene.hud.world_prompts(not visible)
	if visible:
		if not keep_barks:
			BarkLabel.set_all_visible(false)
	else:
		BarkLabel.set_all_visible(true)


func open() -> void:
	var p = scene.prefs
	_style.select(["simple", "directional"].find(p.combat_style))
	_camera.select(["first_person", "third_person"].find(p.camera))
	_gore.select(["off", "low", "full"].find(p.gore))
	_sens.set_value_no_signal(p.mouse_sensitivity)
	_sens_label.text = "Mouse sensitivity %.2f" % p.mouse_sensitivity
	_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	if scene.hud != null and not keep_prompts:
		scene.hud.world_prompts(false)
	if not keep_barks:
		BarkLabel.set_all_visible(false)
	get_tree().paused = true


func close() -> void:
	visible = false
	get_tree().paused = false
	if scene.hud != null:
		scene.hud.world_prompts(true)
	BarkLabel.set_all_visible(true)
	if _was_captured and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _pref(key: String, value: Variant) -> void:
	scene.prefs.set(key, value)
	scene._apply_prefs()


func _rest() -> void:
	close()
	scene.send(&"request_compression", {"factor": 60.0, "until": "evening"})


func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
