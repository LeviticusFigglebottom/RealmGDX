class_name DialoguePanel
extends CanvasLayer
## A plain, readable conversation panel for one local player (per-player UI state; one panel per local slot).
## Screen-space, so it reads the same in the first-person and the top-down camera. It shows the speaker's name,
## the last few lines (NPC lines and the player's own choice echoed), and numbered choices.
##
##   panel.player_id = <player Person id>
##   panel.show_response(resp)          # DialogueService.response(player_id, resp) for this player
##   panel.choice_selected(npc, choice) # -> send GameCommand dialogue_choice {npc, choice} on the bus
##   keys 1..9 pick a choice, Esc / Tab = farewell; mouse clicks work too.
## The panel never calls the sim; it only emits the choice.

signal choice_selected(npc: int, choice: String)

const MAX_LINES := 4

var player_id := 0
var bottom_px := 0.0                 # keep the panel's bottom above this many pixels (the HUD's bars)
var npc := 0
var _root: PanelContainer
var _name: Label
var _text: RichTextLabel
var _choices: GridContainer
var _history: Array = []
var _menu: Array = []


func _ready() -> void:
	layer = 20
	_build()
	visible = false
	get_viewport().size_changed.connect(_fit)
	_fit()


func _build() -> void:
	_root = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.055, 0.045, 0.86)
	sb.border_color = Color(0.62, 0.48, 0.28)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 10
	sb.content_margin_bottom = 8
	_root.add_theme_stylebox_override("panel", sb)
	add_child(_root)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_root.add_child(v)
	_name = Label.new()
	_name.add_theme_color_override("font_color", Color(0.95, 0.78, 0.45))
	_name.add_theme_color_override("font_outline_color", Color.BLACK)
	_name.add_theme_constant_override("outline_size", 4)
	v.add_child(_name)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.add_theme_color_override("default_color", Color(0.93, 0.9, 0.84))
	v.add_child(_text)
	var sep := HSeparator.new()
	v.add_child(sep)
	_choices = GridContainer.new()
	_choices.columns = 3
	_choices.add_theme_constant_override("h_separation", 18)
	_choices.add_theme_constant_override("v_separation", 0)
	v.add_child(_choices)


## Scale with the window height so the text stays readable from 720p to 4K, in either camera.
func _fit() -> void:
	if _root == null:
		return
	var vs := get_viewport().get_visible_rect().size
	var fs := int(clampf(vs.y / 40.0, 15.0, 42.0))
	_name.add_theme_font_size_override("font_size", int(fs * 1.1))
	_text.add_theme_font_size_override("normal_font_size", fs)
	_text.add_theme_font_size_override("italics_font_size", fs)
	for b in _choices.get_children():
		(b as Button).add_theme_font_size_override("font_size", int(fs * 0.9))
		(b as Button).custom_minimum_size.x = (minf(vs.x * 0.62, fs * 44.0) - 48.0 - 36.0) / 3.0
	var w := minf(vs.x * 0.62, fs * 44.0)
	_root.custom_minimum_size = Vector2(w, 0)
	_text.custom_minimum_size = Vector2(w - 48.0, 0)
	_root.reset_size()
	_root.position = Vector2((vs.x - w) * 0.5, vs.y - _root.size.y - maxf(vs.y * 0.04, bottom_px))


func show_response(resp: Dictionary) -> void:
	if int(resp.get("player", player_id)) != player_id:
		return
	if int(resp.npc) != npc:
		_history.clear()
	npc = int(resp.npc)
	_name.text = String(resp.speaker)
	for l in resp.lines:
		var t := String(l.text)
		if t.begins_with("*") and t.ends_with("*") and t.count("*") == 2:
			_history.append("[i][color=#b8a890]%s[/color][/i]" % t.trim_prefix("*").trim_suffix("*"))
		else:
			# an emote inside a line reads as an aside in italics, never as raw asterisks
			var re := RegEx.new()
			re.compile("[*]([^*]+)[*]")
			_history.append(re.sub(t.replace("[", "("), "[i][color=#b8a890]$1[/color][/i]", true).replace("*", ""))
	_history = _history.slice(maxi(0, _history.size() - MAX_LINES))
	_text.text = "\n".join(_history)
	_menu = resp.get("menu", [])
	for c in _choices.get_children():
		c.queue_free()
		_choices.remove_child(c)
	var i := 0
	for m in _menu:
		i += 1
		var b := Button.new()
		b.text = "%d. %s" % [i, String(m.label)]
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_color_override("font_color", Color(0.86, 0.82, 0.72))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.5))
		var id := String(m.id)
		b.pressed.connect(func() -> void: _pick(id, String(m.label)))
		_choices.add_child(b)
	visible = true
	if bool(resp.get("closed", false)):
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			if _menu.is_empty():
				close())
	_fit.call_deferred()


func close() -> void:
	visible = false
	_history.clear()
	npc = 0


func _pick(id: String, label: String) -> void:
	_history.append("[color=#8fb0d8]> %s[/color]" % label)
	choice_selected.emit(npc, id)


func _unhandled_input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k: int = (e as InputEventKey).keycode
	if k >= KEY_1 and k <= KEY_9:
		var i := k - KEY_1
		if i < _menu.size():
			_pick(String(_menu[i].id), String(_menu[i].label))
			get_viewport().set_input_as_handled()
	elif k == KEY_ESCAPE or k == KEY_TAB:
		if _menu.is_empty():
			close()
		else:
			_pick("farewell", "Farewell.")
		get_viewport().set_input_as_handled()
