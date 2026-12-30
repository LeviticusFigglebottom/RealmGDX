extends RefCounted
## The shapes that say "here" on the compass, over a goal in the world and on the map, drawn in one hand:
##   goal   a gilt swallow-tailed banner on a dark rim, a dark lozenge in its field: the tracked quest and nothing else
##   pin    a ring with a point under it: the player's own mark
##   mug, craft, arch   the plain ink signs of places he has found
## Every shape stands on `foot`, the point that is the place, and is `h` tall.

const Art := preload("res://ui/kit/ui_art.gd")

static var DARK: Color = Art.palette("hud_iron")["ground"]         # theme-lint: ok (the HUD material's id)


static func _poly(ci: CanvasItem, foot: Vector2, h: float, pts: Array, col: Color) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(foot + p * h)
	ci.draw_colored_polygon(out, col)


## Points in units of the height, y up is negative.
const BANNER := [Vector2(-0.36, -1.0), Vector2(0.36, -1.0), Vector2(0.36, -0.12), Vector2(0.0, -0.36), Vector2(-0.36, -0.12)]
const BANNER_RIM := [Vector2(-0.47, -1.1), Vector2(0.47, -1.1), Vector2(0.47, 0.08), Vector2(0.0, -0.23), Vector2(-0.47, 0.08)]


static func goal(ci: CanvasItem, foot: Vector2, h: float, gilt: Color, alpha := 1.0) -> void:
	var dark := Color(DARK, 0.92 * alpha)
	_poly(ci, foot, h, BANNER_RIM, dark)
	_poly(ci, foot, h, BANNER, Color(gilt, alpha))
	_poly(ci, foot, h, [Vector2(-0.36, -1.0), Vector2(0.0, -1.0), Vector2(0.0, -0.36), Vector2(-0.36, -0.12)], Color(gilt.lightened(0.25), alpha))
	_poly(ci, foot, h, [Vector2(0.0, -0.86), Vector2(0.17, -0.65), Vector2(0.0, -0.44), Vector2(-0.17, -0.65)], dark)
	ci.draw_line(foot + Vector2(-0.52, -1.05) * h, foot + Vector2(0.52, -1.05) * h, Color(gilt, alpha), maxf(1.5, h * 0.09))


static func pin(ci: CanvasItem, foot: Vector2, h: float, ink: Color, alpha := 1.0) -> void:
	var c := foot + Vector2(0.0, -0.62) * h
	_poly(ci, foot, h, [Vector2(-0.24, -0.42), Vector2(0.24, -0.42), Vector2(0.0, 0.06)], Color(DARK, 0.9 * alpha))
	ci.draw_circle(c, h * 0.42, Color(DARK, 0.9 * alpha))
	ci.draw_arc(c, h * 0.27, 0.0, TAU, 20, Color(ink, alpha), maxf(1.5, h * 0.14), true)
	_poly(ci, foot, h, [Vector2(-0.12, -0.32), Vector2(0.12, -0.32), Vector2(0.0, -0.06)], Color(ink, alpha))


const SIGNS := {
	"house": [[Vector2(-0.62, -0.5), Vector2(0.0, -1.0), Vector2(0.62, -0.5)], [Vector2(-0.46, -0.42), Vector2(0.46, -0.42), Vector2(0.46, 0.0), Vector2(0.14, 0.0),
		Vector2(0.14, -0.28), Vector2(-0.14, -0.28), Vector2(-0.14, 0.0), Vector2(-0.46, 0.0)]],
	"mug": [[Vector2(-0.34, -0.92), Vector2(0.18, -0.92), Vector2(0.24, 0.0), Vector2(-0.4, 0.0)],
		[Vector2(0.22, -0.74), Vector2(0.5, -0.74), Vector2(0.5, -0.22), Vector2(0.25, -0.22), Vector2(0.24, -0.36), Vector2(0.36, -0.36), Vector2(0.36, -0.6), Vector2(0.21, -0.6)]],
	"craft": [[Vector2(-0.6, -0.8), Vector2(0.46, -0.8), Vector2(0.46, -0.5), Vector2(0.14, -0.38), Vector2(0.14, -0.22), Vector2(0.4, 0.0), Vector2(-0.4, 0.0), Vector2(-0.14, -0.22), Vector2(-0.14, -0.4), Vector2(-0.36, -0.52)]],
	"arch": [[Vector2(-0.6, 0.0), Vector2(-0.5, -0.44), Vector2(-0.24, -0.74), Vector2(0.0, -0.82), Vector2(0.24, -0.74), Vector2(0.5, -0.44), Vector2(0.6, 0.0),
		Vector2(0.2, 0.0), Vector2(0.2, -0.34), Vector2(0.0, -0.48), Vector2(-0.2, -0.34), Vector2(-0.2, 0.0)]],
	# his own marks on the map: a claw's three strokes, a leaf, a tent, a chest, a pennant
	"danger": [[Vector2(-0.52, -0.9), Vector2(-0.24, -0.9), Vector2(-0.36, 0.0)], [Vector2(-0.14, -1.0), Vector2(0.14, -1.0), Vector2(0.0, 0.1)], [Vector2(0.24, -0.9), Vector2(0.52, -0.9), Vector2(0.36, 0.0)]],
	"harvest": [[Vector2(0.0, -1.0), Vector2(0.34, -0.68), Vector2(0.32, -0.36), Vector2(0.07, -0.16), Vector2(0.07, 0.06), Vector2(-0.07, 0.06), Vector2(-0.07, -0.16), Vector2(-0.32, -0.36), Vector2(-0.34, -0.68)]],
	"shelter": [[Vector2(0.0, -0.9), Vector2(0.62, 0.0), Vector2(0.18, 0.0), Vector2(0.0, -0.42), Vector2(-0.18, 0.0), Vector2(-0.62, 0.0)]],
	"cache": [[Vector2(-0.44, -0.78), Vector2(0.44, -0.78), Vector2(0.52, -0.5), Vector2(-0.52, -0.5)], [Vector2(-0.5, -0.4), Vector2(0.5, -0.4), Vector2(0.5, 0.0), Vector2(-0.5, 0.0)]],
	"errand": [[Vector2(-0.4, -1.0), Vector2(0.5, -0.7), Vector2(-0.24, -0.4), Vector2(-0.24, 0.06), Vector2(-0.4, 0.06)]],
}


static func place(ci: CanvasItem, kind: String, foot: Vector2, h: float, ink: Color, alpha := 1.0) -> void:
	for pts: Array in SIGNS.get(kind, []):
		var closed := PackedVector2Array()
		for p: Vector2 in pts:
			closed.append(foot + p * h)
		closed.append(closed[0])
		ci.draw_polyline(closed, Color(DARK, 0.85 * alpha), maxf(2.0, h * 0.28))
	for pts: Array in SIGNS.get(kind, []):
		_poly(ci, foot, h, pts, Color(ink, alpha))


## A small arrow head at `at` pointing along `dir`.
static func arrow(ci: CanvasItem, at: Vector2, dir: Vector2, r: float, col: Color, alpha := 1.0) -> void:
	var side := dir.orthogonal()
	for k: Array in [[1.45, Color(DARK, 0.9 * alpha)], [1.0, Color(col, alpha)]]:
		var q := r * float(k[0])
		ci.draw_colored_polygon(PackedVector2Array([at + dir * q, at - dir * q * 0.6 + side * q * 0.85, at - dir * q * 0.6 - side * q * 0.85]), k[1])
