extends RefCounted
## The sign of a wild place: its kind's own near, its family's far off (data/themes/fantasy/lands/place_signs.json). How well
## he knows it is in the hand it is drawn with, not in its colour:
##   heard  pale, a word and no more
##   seen   an outline: he has laid eyes on it
##   been   solid ink: he has stood there

const TABLE := "lands/place_signs.json"
const HAND := {"heard": 0.42, "seen": 1.0, "been": 1.0}

static var _shapes := {}                   # sign text -> [[letter, width, points, radius]]


## The sign's shapes for a kind of place or, without one, a family.
static func sign_of(poi: String, family: String) -> String:
	var t := ThemeData.table(TABLE)
	return String((t["places"] as Dictionary).get(poi, (t["families"] as Dictionary).get(family, (t["families"] as Dictionary)["wonder"])))


static func shapes(text: String) -> Array:
	if _shapes.has(text):
		return _shapes[text]
	var out: Array = []
	for part: String in text.split("|"):
		var words := part.split(" ")
		var letter := words[0].left(1)
		var pts := PackedVector2Array()
		var round := letter in ["C", "O", "R"]
		for w: String in ([words[1]] if round else words.slice(1)):
			var xy := w.split_floats(",")
			pts.append(Vector2(xy[0], xy[1]) / 16.0 - Vector2(0.5, 0.5))
		out.append([letter, (float(words[3]) if letter == "R" else float(words[0].substr(1))) / 16.0, pts, float(words[2]) / 16.0 if round else 0.0])
	_shapes[text] = out
	return out


## Drawn about `at`, `h` tall. `hand` one of HAND.
static func draw(ci: CanvasItem, text: String, at: Vector2, h: float, hand: String, ink: Color, paper: Color, alpha := 1.0) -> void:
	var a := float(HAND.get(hand, 1.0))
	var front := Color(paper, 1.0) if hand == "seen" else Color(ink, a)
	var back := Color(ink, 1.0) if hand == "seen" else Color(paper, 0.9 if hand == "been" else 0.6)
	front.a *= alpha
	back.a *= alpha
	var rim := maxf(1.2, h * (0.085 if hand == "seen" else 0.11))
	for s: Array in shapes(text):
		_lay(ci, s, at, h, back, rim)
	for s: Array in shapes(text):
		_lay(ci, s, at, h, back if s[0] in ["O", "K"] else front, 0.0)


static func _lay(ci: CanvasItem, s: Array, at: Vector2, h: float, col: Color, rim: float) -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in s[2]:
		pts.append(at + p * h)
	var w := float(s[1]) * h
	match String(s[0]):
		"P":
			if rim > 0.0:
				pts.append(pts[0])
				ci.draw_polyline(pts, col, rim * 2.0, true)
			else:
				ci.draw_colored_polygon(pts, col)
		"L":
			ci.draw_polyline(pts, col, w + rim * 2.0, true)
			for p: Vector2 in [pts[0], pts[-1]]:
				ci.draw_circle(p, w * 0.5 + rim, col, true, -1.0, true)
		"C":
			ci.draw_circle(pts[0], float(s[3]) * h + rim, col, true, -1.0, true)
		"R":
			ci.draw_arc(pts[0], float(s[3]) * h, 0.0, TAU, 28, col, w + rim * 2.0, true)
		"O":
			if rim == 0.0:
				ci.draw_circle(pts[0], float(s[3]) * h, col, true, -1.0, true)
		"K":
			if rim == 0.0:
				ci.draw_polyline(pts, col, w, true)
