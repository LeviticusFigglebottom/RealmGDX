class_name AwarenessEye
extends PanelContainer
## The awareness eye (docs/GAPS.md G-28): one drawn eye and one line of words, under the crosshair (HudLayout AWARENESS),
## in the valley, below ground and at the inn. The lid is the reading: shut (nobody), a slit, half open, wide open, and
## wide open with strokes over it (he has been noticed); the words say who. Neither needs colour.
## It shows a reading of Awareness ({level, line, over_card}); it asks nothing of the world itself.

const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

const OPEN: Array[float] = [0.0, 0.3, 0.6, 1.0, 1.0]
const SKIN := "hud_iron"               # theme-lint: ok (UI realm material id, ui_art.gd)
const EYE := Vector2(38.0, 26.0)
const WORDS_W := 400.0                 # the narrowest screen's centre column, less the eye and the margins

var on := false
var over_card := false                 # the reading belongs to a card that is open: it stays beside it
var level := 0
var _eye: Control
var _lbl: Label
var _ink := Color.WHITE
var _gilt := Color.WHITE
var _px := 16


func _init() -> void:
	name = "AwarenessEye"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 10)
	add_child(row)
	_eye = Control.new()
	_eye.name = "Lid"
	_eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eye.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_eye.draw.connect(_draw_eye)
	row.add_child(_eye)
	_lbl = Label.new()
	_lbl.name = "AwarenessWords"
	_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = SkinLib.load_font(Art.FONT_BODY_SEMI)
	if f != null:
		_lbl.add_theme_font_override(&"font", f)
	Art.outline_label(_lbl, 4)
	row.add_child(_lbl)
	apply(1.0, Art.ink(SKIN), Art.accent(SKIN))


## `s`: the HUD's text scale.
func apply(s: float, ink: Color, gilt: Color, wash := Color.WHITE) -> void:
	_ink = ink
	_gilt = gilt
	add_theme_stylebox_override(&"panel", Art.slice(SKIN + "/wash", {modulate = wash, content = Vector4(20, 1, 20, 1)}))
	_px = Metrics.font(16.0, s, Metrics.FLOOR_BODY)
	_fit()
	_lbl.add_theme_color_override(&"font_color", ink)
	_eye.custom_minimum_size = EYE * minf(s, 1.2)
	_eye.queue_redraw()


## Takes a reading ({}: put away). True when something on it changed.
func show_row(row: Dictionary) -> bool:
	var now := not row.is_empty()
	var line := String(row.get("line", ""))
	var lv := int(row.get("level", 0))
	var card := bool(row.get("over_card", false))
	if now == on and card == over_card and (not now or (lv == level and line == _lbl.text)):
		return false
	on = now
	over_card = card
	if now:
		level = lv
		_lbl.text = line
		_fit()
		_eye.queue_redraw()
	return true


## One line always: words too long for the column are set a little smaller.
func _fit() -> void:
	var w := _lbl.get_theme_font(&"font").get_string_size(_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
	var px := _px if w <= WORDS_W else maxi(int(_px * WORDS_W / w), Metrics.FLOOR_HUD_NUMBER)
	_lbl.add_theme_font_size_override(&"font_size", px)
	_shrink.call_deferred()


## As small as its words, about its own middle: shrunk from its corner it stood some pixels above its place for good.
func _shrink() -> void:
	var mid := position + size * 0.5
	reset_size()
	position = mid - size * 0.5


func words() -> String:
	return _lbl.text if on else ""


## How far the lid stands open (0 shut, 1 wide), as drawn.
func openness() -> float:
	return OPEN[clampi(level, 0, 4)]


func _draw_eye() -> void:
	var sz := _eye.size
	var c := Vector2(sz.x * 0.5, sz.y * 0.62)
	var w := sz.x * 0.46
	var h := sz.y * 0.36 * openness()
	var col := _gilt if level >= 3 else _ink
	var lw := maxf(2.0, sz.y * 0.085)
	var up := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 17:
		var x := -1.0 + i / 8.0
		var y := 1.0 - x * x
		up.append(c + Vector2(x * w, -y * h))
		low.append(c + Vector2(x * w, y * maxf(h, sz.y * 0.12)))
	var dark := Color(Art.palette(SKIN)["ground"], 0.9)
	if h > 0.0:
		_eye.draw_polyline(up, dark, lw + 3.0, true)
	_eye.draw_polyline(low, dark, lw + 3.0, true)
	if h > 0.0:
		_eye.draw_polyline(up, col, lw, true)
		_eye.draw_circle(c, minf(h * 0.8, sz.y * 0.2), col)
	else:
		for k: float in [-0.55, 0.0, 0.55]:       # shut: the lashes hang under the lid
			var at := c + Vector2(k * w, (1.0 - k * k) * sz.y * 0.12)
			_eye.draw_line(at, at + Vector2(k * 4.0, sz.y * 0.16), col, lw * 0.8, true)
	_eye.draw_polyline(low, col, lw, true)
	if level >= 4:                                # noticed: three strokes stand over the wide eye
		for k: float in [-0.6, 0.0, 0.6]:
			var at := Vector2(c.x + k * w, c.y - (1.0 - k * k) * h - lw * 1.3)
			var to := at + Vector2(k * 5.0, -sz.y * 0.16)
			_eye.draw_line(at, to, dark, lw + 3.0, true)
			_eye.draw_line(at, to, col, lw, true)
