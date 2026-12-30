extends PlaceMoment
## The caravan in the sand: the twenty-third camel (MOMENTS.md 9). The leader's book tells a number; a line of poles tells which way. From
## the last pole, with the others at his back, he goes on by that many paces and digs. The line and the number are this place's own, chosen
## once for even ground out there and kept (`bear` in degrees off the trough's front, `paces`), so that a load finds them where they were.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
const HOLES := 3                          # so many of his holes are kept, the oldest falls in

var _tens := 0                            # the last ten he was told of


func ready() -> void:
	_tens = 0
	if num("paces") == 0:
		_choose()
	for i in 3:                            # the line: the last one has a notched board on it
		var last := i == 2
		var n := i
		thing("pole%d" % i, foot(_line(float(i - 2) * rule("pole_m"))), yaw + _bend(), Vector2(0.5, 0.4), 2.7, func(c: PoiCanvas) -> void:
			var f := D.Frame.new(c, Vector3.ZERO)
			f.bar("timber", Vector3(0.0, -0.4, 0.0), Vector3(0.0, 2.3, 0.0), 0.15)
			f.box("cloth", Vector3(-0.09, 1.95 - 0.1 * float(n), -0.09), Vector3(0.09, 2.2, 0.09))
			if last:
				f.box("plank", Vector3(-0.32, 1.3, 0.05), Vector3(0.32, 1.6, 0.17)))
	for i in mini(num("holes"), HOLES):
		_draw_hole(i)
	if ended() != 0:
		_draw_mark()


## Which line and how far: of six the one that lies most level and nearest to nobody's place.
func _choose() -> void:
	var p: Array = doc["paces"]
	var b: Array = doc["bend_deg"]
	var least := INF
	for i in 6:
		var n := roundi(lerpf(float(p[0]), float(p[1]), draw01("paces%d" % i, false)))
		var deg := roundi(lerpf(float(b[0]), float(b[1]), draw01("bend%d" % i, false))) * (1 if draw01("hand%d" % i, false) < 0.5 else -1)
		var bad := 0.0
		for k in 4:
			var q := _on(deg_to_rad(float(deg)), float(n) * rule("pace_m") * float(k + 1) / 4.0)
			bad += absf(PlaceMoments.ground(lv, q) - floor_y)
		var goal := _on(deg_to_rad(float(deg)), float(n) * rule("pace_m"))
		for other: String in pm.pl.bodies.rows:
			if other != id and flat(goal, pm.pl.bodies.rows[other]["pos"]) < 18.0:
				bad += 50.0
		if bad < least - 0.01:
			least = bad
			put("paces", n)
			put("bear", deg)


func _bend() -> float:
	return deg_to_rad(float(num("bear")))


## A point `m` metres on from the last pole, along a line bent by `bend`; the middle pole stands in the trough's mouth.
func _on(bend: float, m: float) -> Vector3:
	var v := Vector2(sin(bend), cos(bend)) * (m + rule("pole_m"))
	var q := mid + PoiBody.turn(Vector2(0.0, 8.3) + v, yaw)
	return Vector3(q.x, floor_y, q.y)


func _line(m: float) -> Vector3:
	return _on(_bend(), m)


func last_pole() -> Vector3:
	return foot(_line(0.0))


func goal() -> Vector3:
	return _line(float(num("paces")) * rule("pace_m"))


func book() -> Vector3:
	return hook_at("act:search", 0.0, 1.3)


## A number as the book writes it.
func in_words(n: int) -> String:
	var ones: Array = doc["ones"]
	var tens: Array = doc["tens"]
	if n < 10:
		return String(ones[n]) if n > 0 else "no"
	var a := String(tens[mini(n / 10, tens.size() - 1)])
	return a if n % 10 == 0 else a + "-" + String(ones[n % 10])


## How many paces from the last pole he stands, 0 when he is not out there (behind it, too near, too far).
func paces_out(p: Vector3) -> int:
	var a := _line(0.0)
	var m := flat(p, a)
	var way := _line(1.0) - a
	if m < rule("from_m") or m > rule("far_m") or Vector2(p.x - a.x, p.z - a.z).dot(Vector2(way.x, way.z)) < 0.4 * m:
		return 0
	return roundi(m / rule("pace_m"))


func spots() -> Array:
	if ended() != 0:
		return []
	var out: Array = [{"key": "book", "at": book(), "text": word("book" if num("read") == 0 else "again")}]      # theme-lint: ok (this place's own names)
	if num("read") == 1:
		out.append({"key": "pole", "at": last_pole(), "text": word("pole")})
		var p := me()
		var n := paces_out(p) if p.is_finite() else 0
		if n > 0:
			out.append({"key": "dig", "at": p, "text": word("dig", {"n": in_words(n)})})
	return out


func use(key: String) -> void:
	match key:
		"book":      # theme-lint: ok (this place's own names)
			put("read", 1)
			sound("page_turn", book())
			show(word("book_title"), word("book_text", {"n": in_words(num("paces"))}))      # theme-lint: ok (this place's own names)
		"pole":
			say("line", {"dir": pm.pl._dir_word(_line(0.0), _line(20.0))})
		"dig":
			_dig(me())


func _dig(p: Vector3) -> void:
	sound("pe_tool_spade_1", p)
	if flat(p, goal()) <= rule("near_m"):
		pass_minutes(int(rule("minutes")))
		end("found")
		return
	var a := _line(0.0)
	var way := Vector2(_line(1.0).x - a.x, _line(1.0).z - a.z)
	var to := Vector2(p.x - a.x, p.z - a.z)
	say("off_line" if absf(way.cross(to)) > rule("near_m") else "off_count")
	var i := num("holes") % HOLES
	put("h%dx" % i, roundi(to.x * 100.0))
	put("h%dz" % i, roundi(to.y * 100.0))
	put("holes", num("holes") + 1)
	_draw_hole(i)
	pass_minutes(int(rule("minutes")))


func _draw_hole(i: int) -> void:
	var a := _line(0.0)
	var p := foot(a + Vector3(float(num("h%dx" % i)) / 100.0, 0.0, float(num("h%dz" % i)) / 100.0))
	thing("hole%d" % i, p, yaw + float(i), Vector2(1.1, 1.1), 0.7, _pit)


## A pit cannot go down into the land: a dark floor, and what came out of it heaped round.
static func _pit(c: PoiCanvas) -> void:
	D.swell(c, "sand", "sand", -1.05, -1.05, 1.05, 1.05, func(x: float, z: float) -> float:
		var r := Vector2(x, z).length()
		return 0.42 * maxf(1.0 - absf(r - 0.72) / 0.3, 0.0) * (1.0 if z < 0.3 else 0.6))
	c.disc("dark", c.cx, c.cz, 3.6, c.gy, c.gy)


func _draw_mark() -> void:
	var p := foot(goal())
	thing("mark", p, yaw + _bend(), Vector2(1.9, 1.7), 3.2, _mark.bind(posmod(tale, 3)), true)
	thing("rag", p + Vector3(0.0, 2.6, 0.0), 0.0, Vector2(0.9, 0.3), 0.8, func(c: PoiCanvas) -> void:
		var f := D.Frame.new(c, Vector3.ZERO)
		for q in 6:
			f.box("cloth", Vector3(0.05 + 0.125 * float(q), 0.03 * float(q % 3), -0.06), Vector3(0.18 + 0.125 * float(q), 0.4 - 0.05 * float(q), 0.06)))


## The pit with its pole, and what lay there.
static func _mark(c: PoiCanvas, t: int) -> void:
	_pit(c)
	var f := D.Frame.new(c, Vector3.ZERO)
	f.bar("timber", Vector3(0.0, -0.4, 0.0), Vector3(0.0, 2.9, 0.0), 0.16)
	match t:
		0:
			D.chest(D.Frame.new(c, Vector3(1.1, 0.0, 0.5), Basis(Vector3.UP, 0.4)), Vector3.ZERO, true)
		1:                             # they have laid stones over him
			for q in 3:
				var r := 0.55 - 0.15 * float(q)
				f.box("stone", Vector3(1.0 - r, 0.25 * float(q), 0.3 - r), Vector3(1.0 + r, 0.25 * float(q + 1), 0.3 + r))
		2:                             # the door, and who knelt beside it
			f.bar("timber", Vector3(1.0, -0.4, 0.0), Vector3(1.0, 2.2, 0.0), 0.15)
			f.bar("timber", Vector3(-0.1, 2.15, 0.0), Vector3(1.15, 2.15, 0.0), 0.15)
			f.bar("bone", Vector3(-1.5, 0.55, -0.7), Vector3(-0.7, 0.6, 0.6), 0.18)
			for q in 4:
				var x := -1.4 + 0.2 * float(q)
				var z := -0.55 + 0.32 * float(q)
				f.bar("bone", Vector3(x, 0.55, z), Vector3(x - 0.35, 0.0, z + 0.1), 0.11)
				f.bar("bone", Vector3(x, 0.55, z), Vector3(x + 0.35, 0.0, z - 0.1), 0.11)
			f.box("bone", Vector3(-0.75, 0.3, 0.7), Vector3(-0.45, 0.6, 1.3))
			for s: float in [0.35, 0.6]:
				f.box("hide", Vector3(s, 0.1, 0.7), Vector3(s + 0.13, 0.25, 0.95))


func near(_dt: float, p: Vector3) -> void:
	if ended() != 0:                         # it flies as the wind goes
		var r := get_thing("rag")
		if r != null:
			var w := wind()
			var to: Vector2 = w["to"]
			r.rotation = Vector3(0.0, atan2(-to.y, to.x) + 0.25 * sin(time * (1.5 + 0.4 * float(w["mps"]))), 0.0)
		return
	if num("read") == 0:
		return
	if flat(p, _line(0.0)) < 1.5:
		_tens = 0
		return
	var n := paces_out(p)
	if n >= (_tens + 1) * 10:                # he counts under his breath
		_tens = n / 10
		say("count", {"n": in_words(_tens * 10).capitalize()})
