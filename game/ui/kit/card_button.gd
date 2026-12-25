extends RefCounted
## A card that is one button: the kit's CardPanel with a heading and a few lines, pressed anywhere. The chosen card
## wears the lit card art and a wax seal (never colour alone), the focused one the kit's glow line. The button grows
## to hold its words at every text size, so nothing on a card is ever cut.
##   grid.add_child(CardButton.build("Experience_war", "A Land at War", ["Arrive in a country..."], {selected = true}))
## Stateless builder; no player singletons, no RNG.

const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

const DIM := Color(0.86, 0.84, 0.81)  # theme-lint: ok (a dimming modulate, not a palette colour)


## opts: selected (bool), subtitle (String, set in italics under the heading), tip (String), text_scale (float),
## min_width (float, default 200), on_press (Callable).
static func build(node_name: String, heading: String, lines: Array = [], opts: Dictionary = {}) -> Button:
	var selected := bool(opts.get("selected", false))
	var ts := float(opts.get("text_scale", 1.0))
	var b := Button.new()
	b.name = node_name
	b.toggle_mode = true
	b.set_pressed_no_signal(selected)
	b.tooltip_text = String(opts.get("tip", ""))
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(float(opts.get("min_width", 200.0)), 0)
	var none := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"pressed", &"hover", &"hover_pressed", &"disabled", &"focus"]:
		b.add_theme_stylebox_override(st, none)

	var face := PanelContainer.new()
	face.name = "Face"
	face.theme_type_variation = &"SelectedCardPanel" if selected else &"CardPanel"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # overhaul-ok: fills its own button, one card of a grid
	face.modulate = Color.WHITE if selected else DIM
	b.add_child(face)
	var col := VBoxContainer.new()
	col.name = "Column"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 2)
	face.add_child(col)
	var head := _label(heading, &"HeadingLabel")
	head.name = "Heading"
	head.add_theme_font_size_override(&"font_size", maxi(Metrics.FLOOR_BODY, roundi(20.0 * ts)))
	if selected:                       # room for the seal on the card's corner
		var hm := MarginContainer.new()
		hm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hm.add_theme_constant_override(&"margin_right", 26)
		hm.add_child(head)
		col.add_child(hm)
	else:
		col.add_child(head)
	if String(opts.get("subtitle", "")) != "":
		var sub := _label(String(opts["subtitle"]), &"SubtitleLabel")
		sub.name = "Subtitle"
		col.add_child(sub)
	for i in lines.size():
		if String(lines[i]).strip_edges() == "":
			continue
		var l := _label(String(lines[i]), &"")
		l.name = "Line%d" % i
		l.add_theme_font_size_override(&"font_size", maxi(Metrics.FLOOR_BODY, roundi(16.0 * ts)))
		col.add_child(l)
	if selected:
		var seal := Art.image("menu_gilt/wax_seal", 0.8)
		var sz := seal.custom_minimum_size
		seal.name = "Seal"
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal.anchor_left = 1.0
		seal.anchor_right = 1.0
		seal.offset_left = -sz.x - 6.0
		seal.offset_right = -6.0
		seal.offset_top = 2.0
		seal.offset_bottom = sz.y + 2.0
		b.add_child(seal)

	var glow := Panel.new()
	glow.name = "Glow"
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # overhaul-ok: fills its own button, one card of a grid
	glow.add_theme_stylebox_override(&"panel", Art.slice("menu_gilt/line_glow", {"modulate": Color(1, 1, 1, 0.3)}))
	glow.visible = false
	b.add_child(glow)
	var lit := func(on: bool) -> void: face.modulate = Color.WHITE if on or selected else DIM
	b.focus_entered.connect(func() -> void:
		glow.visible = true
		lit.call(true))
	b.focus_exited.connect(func() -> void:
		glow.visible = false
		lit.call(false))
	b.mouse_entered.connect(func() -> void: lit.call(true))
	b.mouse_exited.connect(func() -> void: lit.call(b.has_focus()))
	face.minimum_size_changed.connect(func() -> void:
		b.custom_minimum_size.y = ceilf(face.get_combined_minimum_size().y))
	if opts.get("on_press") is Callable:
		b.pressed.connect(opts["on_press"])
	return b


static func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
