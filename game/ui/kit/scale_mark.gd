extends Control
## The small mark that says how big a task is: a ring for an errand, a gate tower for a town's matter, a crown for a realm's.
## It is as high as the letters beside it. No class_name: preload it.

var step := 0
var ink := Color(0.55, 0.12, 0.12)


func _init(p_step := 0, px := 18.0, p_ink := Color(0.55, 0.12, 0.12)) -> void:
	name = "ScaleMark"
	step = p_step
	ink = p_ink
	custom_minimum_size = Vector2(px, px).ceil()
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var u := minf(size.x, size.y) / 20.0
	var o := (size - Vector2(20, 20) * u) * 0.5
	draw_set_transform(o, 0.0, Vector2(u, u))
	match step:
		0:
			draw_arc(Vector2(10, 10), 5.5, 0.0, TAU, 24, ink, 2.0, true)
		1:
			for x: float in [3.0, 8.0, 13.0]:
				draw_rect(Rect2(x, 1, 4, 6), ink)
			draw_rect(Rect2(3, 6, 5, 13), ink)
			draw_rect(Rect2(12, 6, 5, 13), ink)
			draw_rect(Rect2(8, 6, 4, 6), ink)      # what is left open below is the gate
		_:
			draw_colored_polygon(PackedVector2Array([Vector2(0, 4), Vector2(6, 11), Vector2(10, 1), Vector2(14, 11), Vector2(20, 4), Vector2(18, 18), Vector2(2, 18)]), ink)
