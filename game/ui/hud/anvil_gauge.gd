class_name AnvilGauge
extends PanelContainer
## The panel of the work at the anvil (ValleyAnvil), low in the middle of the view while it is on: the iron's heat
## between its marks, the hammer's swing with its middle marked, the blows struck, what the last one was, and the keys,
## read from the InputMap for the slot's present device (InputPrompt). Every bar has its word beside it: nothing is told
## by colour alone. It only draws what `show_state` gives it.

const _Art := preload("res://ui/kit/ui_art.gd")
const _Metrics := preload("res://ui/kit/ui_metrics.gd")
const _SkinLib := preload("res://ui/ui_skin.gd")
const MAT := "hud_iron"  # theme-lint: ok (UI art id)
const BAR := Vector2(420.0, 18.0)


## One bar: a band that counts (`lo`..`hi`), the best of it (`mid_lo`..`mid_hi`) and the mark.
class Bar extends Control:
	var at := 0.0
	var lo := 0.0
	var hi := 1.0
	var mid_lo := 0.0
	var mid_hi := 0.0
	var live := true
	var mark := Color.WHITE

	func _init() -> void:
		custom_minimum_size = BAR
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pal := _Art.palette(MAT)
		draw_rect(Rect2(Vector2.ZERO, size), pal["ground"])
		var band: Color = pal["primary"]
		draw_rect(Rect2(lo * size.x, 0.0, (hi - lo) * size.x, size.y), band if live else band.darkened(0.5))
		if mid_hi > mid_lo:
			draw_rect(Rect2(mid_lo * size.x, 0.0, (mid_hi - mid_lo) * size.x, size.y), pal["accent"] if live else (pal["accent"] as Color).darkened(0.5))
		draw_rect(Rect2(Vector2.ZERO, size), pal["muted"], false, 1.0)
		var x := clampf(at, 0.0, 1.0) * size.x
		draw_rect(Rect2(x - 4.0, -4.0, 8.0, size.y + 8.0), pal["ground"])
		draw_rect(Rect2(x - 2.0, -3.0, 4.0, size.y + 6.0), mark)


var heat := Bar.new()
var swing := Bar.new()
var _title: Label
var _heat_word: Label
var _blows: Label
var _line: Label


func _init() -> void:
	name = "AnvilGauge"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", _Art.slice("hud_iron/wash", {content = Vector4(28.0, 12.0, 28.0, 14.0)}))  # theme-lint: ok (UI art id)


func build(words: Dictionary, title: String, slot: int) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 6)
	add_child(box)
	_title = _label(20.0, _Art.FONT_LABEL, _Art.ink(MAT))
	_title.text = title
	box.add_child(_title)
	_heat_word = _row(box, String(words["heat"]), heat)
	_blows = _row(box, String(words["swing"]), swing)
	_line = _label(18.0, _Art.FONT_BODY_ITALIC, _Art.accent(MAT))
	_line.name = "LastBlow"
	box.add_child(_line)
	for k: String in ["keys_heat", "keys_strike", "keys_quench", "keys_leave"]:
		var l := _label(17.0, _Art.FONT_BODY_ITALIC, _Art.palette(MAT)["muted"])
		l.name = "Key_" + k
		box.add_child(l)
		InputPrompt.live(l, String(words[k]), slot)


## A named bar with its word under it.
func _row(box: VBoxContainer, what: String, bar: Bar) -> Label:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 14)
	box.add_child(row)
	var l := _label(17.0, _Art.FONT_LABEL, _Art.ink(MAT))
	l.text = what
	l.custom_minimum_size.x = 120.0
	row.add_child(l)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var w := _label(18.0, _Art.FONT_BODY_ITALIC, _Art.ink(MAT))
	box.add_child(w)
	return w


func _label(base_du: float, font_path: String, col: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = _SkinLib.load_font(font_path)
	if f != null:
		l.add_theme_font_override(&"font", f)
	l.add_theme_font_size_override(&"font_size", _Metrics.font(base_du, 1.0, _Metrics.FLOOR_LABEL))
	l.add_theme_color_override(&"font_color", col)
	_Art.outline_label(l, 4)
	return l


## {heat, lo, hi (0..1 along the heat bar), glow: Color, swing 0..1, mid, half, good (the swing's middle and its bands),
## live (a blow counts now), heat_word, blows, line}
func show_state(s: Dictionary) -> void:
	heat.at = float(s["heat"])
	heat.lo = float(s["lo"])
	heat.hi = float(s["hi"])
	heat.mark = (s["glow"] as Color).lerp(_Art.ink(MAT), 0.35)
	swing.at = float(s["swing"])
	swing.lo = float(s["mid"]) - float(s["good"])
	swing.hi = float(s["mid"]) + float(s["good"])
	swing.mid_lo = float(s["mid"]) - float(s["half"])
	swing.mid_hi = float(s["mid"]) + float(s["half"])
	swing.live = bool(s["live"])
	swing.mark = _Art.ink(MAT)
	heat.queue_redraw()
	swing.queue_redraw()
	_heat_word.text = String(s["heat_word"])
	_blows.text = String(s["blows"])
	_line.text = String(s["line"])
	place()


## Low in the middle, inside the safe frame, whatever the window's shape.
func place() -> void:
	var canvas := _Metrics.canvas_size(get_viewport()) if is_inside_tree() else Vector2(_Metrics.CANVAS_W_16_9, _Metrics.CANVAS_H)
	reset_size()
	position = Vector2((canvas.x - size.x) * 0.5, canvas.y - _Metrics.SAFE - size.y)


## The words on the panel, top to bottom (tests and the reader of the screen).
func words() -> PackedStringArray:
	var out := PackedStringArray()
	for l: Node in find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out
