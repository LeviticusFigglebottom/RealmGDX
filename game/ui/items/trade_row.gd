extends ItemSocket
## One line of a trade window: the thing's picture, its name, what it weighs and what it costs. A press lays one of it on
## the counter; with Shift held, or by the hand's other button, the page asks how many (`asked(&"use")`).

const ROW := 46.0

var words := ""
var price := ""
var weight := ""
var left := 1                         # how many are still in this pile (0: all of them lie on the counter)
var quiet := false                    # he will not take it
var hint := ""                        # a small word under the name, with the price: he has not that much left today
var instead := ["", ""]               # said in place of the price: all on the counter, or why he will not have it
var scale_t := 1.0
var _body: Font


func _init(p_place := "", p_scale := 1.0) -> void:
	super(p_place, 40.0)
	scale_t = p_scale
	_body = load("res://ui/ui_skin.gd").load_font(Art.FONT_BODY)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(200, ceilf(ROW * lerpf(1.0, scale_t, 0.6)))      # whole pixels: the list counts no others, and with large letters its last line stood half under the edge


func _fit() -> void:
	pass


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow_individual(-1, -1, -1, -1)
	if chosen:                            # one frame only: what was touched last, by the hand or by the keys, and the card shows it
		draw_rect(r, Color(ink.r, ink.g, ink.b, 0.17))
		draw_rect(r, Color(ink.r, ink.g, ink.b, 0.8), false, 1.5)
	var laid := left <= 0 and not quiet
	if laid:                              # it lies on the counter: marked, not greyed like what he will not take
		draw_rect(Rect2(r.position, Vector2(3.0, r.size.y)), Art.accent(MATERIAL))
	var dim := 0.42 if quiet else 1.0
	var box := Rect2(6.0, (size.y - px) * 0.5, px, px)
	draw_style_box(Art.slice(MATERIAL + "/recess", {scale = 0.6}), box)
	var t := GearIcon.tex(icon_key)
	if t != null:
		draw_texture_rect(t, box.grow(-5.0), false, Color(Color.WHITE, dim))
	if worn:
		var c := box.position + Vector2(5.0, 5.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)]), Art.accent(MATERIAL))
	var fs := Metrics.font(18.0, scale_t, Metrics.FLOOR_BODY)
	var small := Metrics.font(14.0, scale_t)
	var col := Color(ink, dim)
	var right := size.x - 10.0
	var base := size.y * 0.5 + fs * 0.34
	var word := String(instead[0]) if laid else (String(instead[1]) if quiet else "")
	var x := box.end.x + 10.0
	var line := words + (" (%d)" % left if left > 1 else "")
	var name_w := _body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var below := word == "" and hint != ""
	var under := below or word != "" and name_w > right - x - 10.0 - _body.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x      # a narrow column: it stands below the name
	if word != "" and not under:
		var w := _body.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		draw_string(_body, Vector2(right - w, base), word, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Art.accent(MATERIAL) if laid else Color(ink, 0.62))
		right -= w + 10.0
	elif word == "" and price != "":
		var w := _body.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_body, Vector2(right - w, base), price, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Art.accent(MATERIAL), dim))
		right -= maxf(w, fs * 1.8) + 10.0
	if weight != "" and word == "" and right - x - name_w >= small * 2.6 + 8.0:      # the name goes before the weight, which the card tells too
		var w := _body.get_string_size(weight, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		draw_string(_body, Vector2(right - w, base), weight, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(ink, 0.6 * dim))
		right -= maxf(w, small * 2.6) + 8.0
	var one := _lines(line, right - x, fs)
	var high := fs * 1.12
	var want := ceilf(maxf(ROW * lerpf(1.0, scale_t, 0.6), one.size() * high + (small * 1.2 if under else 0.0) + 10.0))
	if not is_equal_approx(custom_minimum_size.y, want):
		set_deferred(&"custom_minimum_size", Vector2(custom_minimum_size.x, want))
	if under:
		base -= small * 0.6
		draw_string(_body, Vector2(x, base + (one.size() - 1) * 0.5 * high + small * 1.25), _cut(hint if below else word, right - x, small), HORIZONTAL_ALIGNMENT_LEFT, -1, small,
			Art.accent(MATERIAL) if laid else Color(ink, 0.62))
	for i in one.size():
		draw_string(_body, Vector2(x, base + (float(i) - (one.size() - 1) * 0.5) * high), one[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## The name on one line, or on two where the column is narrow; only what is longer than two ends in dots.
func _lines(line: String, room: float, fs: int) -> PackedStringArray:
	var first := ""
	var words_left := line.split(" ", false)
	while not words_left.is_empty() and (first == "" or _body.get_string_size(first + " " + words_left[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room):
		first = (first + " " + words_left[0]).strip_edges()
		words_left.remove_at(0)
	var out := PackedStringArray([_cut(first, room, fs)])
	if not words_left.is_empty():
		out.append(_cut(" ".join(words_left), room, fs))
	return out


## A name too long for the line ends in dots (the whole of it stands on the card beside the list).
func _cut(line: String, room: float, fs: int) -> String:
	if _body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room:
		return line
	while line.length() > 1 and _body.get_string_size(line + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		line = line.left(-1)
	return line.strip_edges() + "..."


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if InputBinder.pointer_press(event) == &"right" or (InputBinder.pointer_press(event) == &"left" and mb.shift_pressed):
		grab_focus()
		asked.emit(&"use", self)
		accept_event()
	elif mb == null and event.is_action_pressed(&"menu_secondary"):
		asked.emit(&"use", self)
		accept_event()
	elif mb == null and event.is_action_pressed(&"menu_tertiary"):
		asked.emit(&"drop", self)
		accept_event()
