extends Control
## The small sign of where a piece of news comes from: a board on its post, somebody talking, a written leaf, a hand for what he did himself.
## It is as high as the letters beside it. No class_name: preload it.

var kind := &"talk"
var ink := Color(0.55, 0.12, 0.12)


func _init(p_kind := &"talk", px := 18.0, p_ink := Color(0.55, 0.12, 0.12)) -> void:
	name = "HeardMark"
	kind = p_kind
	ink = p_ink
	custom_minimum_size = Vector2(px, px).ceil()
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var u := minf(size.x, size.y) / 20.0
	draw_set_transform((size - Vector2(20, 20) * u) * 0.5, 0.0, Vector2(u, u))
	match kind:
		&"board":
			draw_rect(Rect2(2, 2, 16, 11), ink, false, 1.8)
			draw_line(Vector2(5, 5.5), Vector2(15, 5.5), ink, 1.2)
			draw_line(Vector2(5, 9), Vector2(12, 9), ink, 1.2)
			draw_line(Vector2(10, 13), Vector2(10, 20), ink, 2.0)
		&"note":
			draw_rect(Rect2(4, 1, 12, 18), ink, false, 1.8)
			for y: float in [5.5, 9.5, 13.5]:
				draw_line(Vector2(7, y), Vector2(13, y), ink, 1.2)
		&"deed":                           # a flag he has planted
			draw_line(Vector2(5, 1), Vector2(5, 20), ink, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(6, 2), Vector2(18, 6), Vector2(6, 11)]), ink)
		_:
			var round := PackedVector2Array()
			for i in 25:
				var a := TAU * i / 24.0
				round.append(Vector2(10.0 + 8.5 * cos(a), 8.0 + 6.0 * sin(a)))
			draw_polyline(round, ink, 1.8, true)
			draw_colored_polygon(PackedVector2Array([Vector2(5, 12), Vector2(4, 19), Vector2(11, 13.5)]), ink)
