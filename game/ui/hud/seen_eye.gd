class_name SeenEye
extends Control
## Cloud X stealth: the small eye on the HUD (docs/cloud/x/stealth.md). Three states that differ in shape, not only in
## colour: shut (nobody would see him), half open (somebody half notices), wide with its pupil (seen). ValleyStealth sets
## it from CrimeWitness.eye, the rule that makes the witnesses. -1: put away.

const SIZE := Vector2(46.0, 26.0)
const _Art := preload("res://ui/kit/ui_art.gd")
const STEPS := 14

var state := -1:
	set(v):
		if v != state:
			state = v
			queue_redraw()
var _s := 1.0
var _back := Color.BLACK


func _init() -> void:
	name = "SeenEye"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply(1.0)


func apply(s: float) -> void:
	_s = s
	custom_minimum_size = SIZE * s
	size = custom_minimum_size
	pivot_offset = size * 0.5
	queue_redraw()


## A lid from corner to corner, `h` high in its middle (down when negative).
func _lid(h: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := SIZE * 0.5
	for i in STEPS + 1:
		var u := float(i) / STEPS
		out.append(Vector2(c.x - 18.0 + 36.0 * u, c.y - h * sin(PI * u)) * _s)
	return out


func _stroke(pts: PackedVector2Array, col: Color, w: float) -> void:
	draw_polyline(pts, _back, (w + 2.6) * _s, true)
	draw_polyline(pts, col, w * _s, true)


func _draw() -> void:
	if state < 0:
		return
	var c := SIZE * 0.5 * _s
	var p: Dictionary = _Art.palette("hud_iron")      # theme-lint: ok (UiArt palette id)
	_back = Color(p["ground"] as Color, 0.72)
	var ink: Color = p[["muted", "accent", "ink"][clampi(state, 0, 2)]]
	if state == 0:                                         # shut: one lid, hanging, with its lashes
		_stroke(_lid(-6.0), ink, 2.2)
		for u: float in [0.22, 0.5, 0.78]:
			var at := Vector2(5.0 + 36.0 * u, 13.0 + 6.0 * sin(PI * u))
			var out := Vector2((u - 0.5) * 5.0, 4.5)
			_stroke(PackedVector2Array([at * _s, (at + out) * _s]), ink, 1.8)
		return
	var up := 4.0 if state == 1 else 10.0
	var low := -4.5 if state == 1 else -8.0
	var white := _lid(up)
	var under := _lid(low)
	under.reverse()
	white.append_array(under.slice(1, under.size() - 1))
	draw_colored_polygon(white, _back)
	if state == 2:
		draw_circle(c, 5.6 * _s, ink)
		draw_circle(c, 3.4 * _s, p["primary"] as Color)
	else:
		draw_circle(c, 2.6 * _s, ink)
	_stroke(_lid(up), ink, 2.4)
	_stroke(_lid(low), ink, 1.8)
