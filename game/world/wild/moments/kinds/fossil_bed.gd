extends PlaceMoment
## The fossil bed: put it together (MOMENTS.md 6). A spine lies across one trestle; three sorts of bone lie in the clay before it. What he
## sets on its near end, under its middle and on its far end (`s0` `s1` `s2`: 0 nothing, 1 skull, 2 leg, 3 fin) is the beast, and there is no
## wrong one. Only the middle comes first: an end that is loaded while it still rocks tips all of it into the clay again.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
const BONES := 3
const REACH := 0.95

var holds := 0                            # the bone in his arms; a load lays it back
var out := 1.0                            # which hand of the bed the beast stands on: away from the scholar's tent
var _tipped := -9.0                       # when it last tipped, and to which end
var _tip_to := 1.0
var _stand := Vector3.ZERO


func ready() -> void:
	holds = 0
	_tipped = -9.0
	var t := hook("act:read")
	if not t.is_empty():
		var q: Vector3 = t["pos"]
		out = -1.0 if PoiBody.turn(Vector2(q.x, q.z) - mid, -yaw).x > 0.0 else 1.0
	_stand = at(out * 4.8, 7.6)
	_draw_beast()
	if ended() == 0:
		for b in BONES:
			var sort := b + 1
			thing("heap%d" % sort, _heap(sort), yaw, Vector2(0.8, 0.6), 0.9, func(c: PoiCanvas) -> void:
				var f := D.Frame.new(c, Vector3.ZERO)
				f.box("ground", Vector3(-0.6, -0.2, -0.4), Vector3(0.6, 0.12, 0.4))
				if sort == 2:                    # a leg lies along the clay
					_bone(D.Frame.new(c, Vector3(-0.5, 0.2, 0.0), Basis(Vector3.UP, 1.3) * Basis(Vector3.RIGHT, -PI * 0.5)), sort, Vector3.ZERO, 0.75)
				else:
					_bone(D.Frame.new(c, Vector3(0.0, 0.25, -0.25), Basis(Vector3.UP, 0.5)), sort, Vector3.ZERO, 0.75))
	elif board_up():
		_draw_board()


func _heap(sort: int) -> Vector3:
	return at(out * (1.6 + 1.9 * float(sort - 1)), 4.2)


## Where one stands to set something on: 0 the near end, 1 the middle, 2 the far one.
func _side(i: int) -> Vector3:
	return at(out * (4.8 + 2.0 * float(i - 1)), 6.2)


func on_it(i: int) -> int:
	return num("s%d" % i)


func bone(sort: int) -> String:
	return word(["skull", "leg", "fin"][sort - 1])


## What it is called: a word for what is at the near end, in the middle, at the far end.
static func name_of(d: Dictionary, a: int, b: int, c: int) -> String:
	var n: Array = d["names"]
	return "%s%ssaurus %s" % [n[0][a - 1], n[1][b - 1], n[2][c - 1]]


func called() -> String:
	return name_of(doc, on_it(0), on_it(1), on_it(2))


func board_up() -> bool:
	return ended() != 0 and day() - num("end_day") >= int(rule("board_days"))


func board_at() -> Vector3:
	return at(out * 9.0, 7.4)              # past the far end, out of the way to the place itself


func spots() -> Array:
	if ended() != 0:
		return [{"key": "board", "at": board_at() + Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, yaw), "reach": 1.2, "text": word("board")}] if has_thing("board") else []
	var rows: Array = []
	for b in BONES:
		var sort := b + 1
		rows.append({"key": "take%d" % sort, "at": _heap(sort), "reach": REACH,
			"text": word("swap", {"bone": bone(sort)}) if holds == sort else word(["take_skull", "take_leg", "take_fin"][b])})
	for i in 3:
		if holds != 0 and on_it(i) == 0:
			rows.append({"key": "set%d" % i, "at": _side(i), "reach": REACH, "text": word(["set0", "set1", "set2"][i], {"bone": bone(holds)})})
		elif holds == 0 and on_it(i) != 0:
			rows.append({"key": "off%d" % i, "at": _side(i), "reach": REACH, "text": word("off", {"bone": bone(on_it(i))})})
	return rows


func use(key: String) -> void:
	var n := key.right(1).to_int()
	match key.left(-1):
		"boar":
			show(word("board_title"), word("board_text", {"name": called(), "look": looks_like()}))
		"take":
			if holds == n:
				holds = 0
				say("laid")
			else:
				if holds == 0 and on_it(0) + on_it(1) + on_it(2) == 0:
					say("lift")
				holds = n
			sound("hand_lift_1", _heap(n), -4.0)
		"off":
			if n == 1 and (on_it(0) != 0 or on_it(2) != 0):      # the prop drawn from under a loaded beast
				_tip(-1.0 if on_it(0) != 0 else 1.0)
				return
			holds = on_it(n)
			put("s%d" % n, 0)
			sound("hand_lift_2", _side(n), -4.0)
			_draw_beast()
		"set":
			if n != 1 and on_it(1) == 0:
				_tip(-1.0 if n == 0 else 1.0)
				return
			put("s%d" % n, holds)
			holds = 0
			sound("bone_snap", _side(n), -8.0, 0.8)
			_draw_beast()
			if on_it(0) != 0 and on_it(2) != 0:
				end("quarrel" if on_it(2) == 1 else "stands", {"name": called()})
			else:
				say("props" if n == 1 else "one_more")


## Down it comes: whatever was on it lies in the clay again.
func _tip(to: float) -> void:
	holds = 0
	for i in 3:
		put("s%d" % i, 0)
	_tipped = time
	_tip_to = to
	sound("pl_bone_fall_1", _stand, 2.0)
	say("tips")
	give({"hurt": 0.02})
	_draw_beast()


func looks_like() -> String:
	var l: Array = doc["looks"]
	return "%s, %s, %s" % [l[0][on_it(0) - 1], l[1][on_it(1) - 1], l[2][on_it(2) - 1]]


func turned() -> bool:
	return board_up() and int(rule("turns")) == 1


## The whole beast is one thing, drawn anew when a bone goes on or off.
func _draw_beast() -> void:
	var has: Array[int] = [on_it(0), on_it(1), on_it(2)]
	var o := out
	thing("beast", _stand, yaw + (PI if turned() else 0.0), Vector2(3.3, 1.0), 3.3, func(c: PoiCanvas) -> void:
		var f := D.Frame.new(c, Vector3.ZERO)
		for z: float in [-0.5, 0.5]:                 # the trestle
			f.bar("timber", Vector3(-0.35, -0.2, z), Vector3(0.0, 1.4, z * 0.3), 0.14)
			f.bar("timber", Vector3(0.35, -0.2, z), Vector3(0.0, 1.4, z * 0.3), 0.14)
		f.bar("timber", Vector3(0.0, 1.38, -0.45), Vector3(0.0, 1.38, 0.45), 0.16)
		for q in 9:                                  # the spine, a little hollow in the back, each joint with its thorn
			var x := -2.2 + 0.55 * float(q)
			var y := 1.5 + 0.05 * x * x
			if q < 8:
				f.bar("bone", Vector3(x, y, 0.0), Vector3(x + 0.55, 1.5 + 0.05 * (x + 0.55) * (x + 0.55), 0.0), 0.2)
			f.bar("bone", Vector3(x, y, 0.0), Vector3(x, y + 0.34, 0.0), 0.13)
			if q > 1 and q < 7 and q != 4:
				for s: float in [-1.0, 1.0]:
					f.bar("bone", Vector3(x, y, 0.0), Vector3(x, y - 0.35, s * 0.5), 0.12)
					f.bar("bone", Vector3(x, y - 0.35, s * 0.5), Vector3(x, y - 0.85, s * 0.3), 0.12)
		for i in 3:
			if has[i] == 0:
				continue
			var e := D.Frame.new(c, Vector3(o * 2.2 * float(i - 1), 1.72 if i != 1 else 1.6, 0.0), Basis(Vector3.UP, (0.5 if i == 2 else -0.5) * PI * o))
			if i == 1:                               # what props it stands beside the trestle, against the spine
				e = D.Frame.new(c, Vector3(0.0, 1.5, 0.55))
			_bone(e, has[i], Vector3.ZERO, 1.0), true, hash([has, o]))


## One bone at `p` of a frame whose +z looks out from the beast: a skull with its jaw, a leg with its foot, a fin like a fan.
static func _bone(f: D.Frame, sort: int, p: Vector3, k: float) -> void:
	match sort:
		1:
			f.box("bone", p + Vector3(-0.3, -0.15, 0.0) * k, p + Vector3(0.3, 0.35, 0.55) * k)
			f.box("bone", p + Vector3(-0.2, -0.05, 0.5) * k, p + Vector3(0.2, 0.2, 1.0) * k)
			f.bar("bone", p + Vector3(0.0, -0.2, 0.15) * k, p + Vector3(0.0, -0.4, 0.9) * k, 0.2)
			for s: float in [-1.0, 1.0]:
				f.box("dark", p + Vector3(s * 0.3 - 0.07, 0.08, 0.22) * k, p + Vector3(s * 0.3 + 0.07, 0.26, 0.42) * k)
		2:
			f.bar("bone", p, p + Vector3(0.0, -0.75, 0.45) * k, 0.22)
			f.bar("bone", p + Vector3(0.0, -0.75, 0.45) * k, p + Vector3(0.0, -1.5, 0.15) * k, 0.17)
			for x: float in [-0.2, 0.0, 0.2]:
				f.bar("bone", p + Vector3(0.0, -1.5, 0.15) * k, p + Vector3(x, -1.55, 0.6) * k, 0.12)
		3:
			for q in 5:
				var a := 0.15 + 0.32 * float(q)
				f.bar("bone", p, p + Vector3(0.0, sin(a), cos(a)) * (1.15 - 0.08 * float(q)) * k, 0.13)
			f.bar("bone", p + Vector3(0.0, 0.1, 0.7) * k, p + Vector3(0.0, 0.7, 0.1) * k, 0.12)


func _draw_board() -> void:
	thing("board", board_at(), yaw, Vector2(0.8, 0.3), 1.8, func(c: PoiCanvas) -> void:
		var f := D.Frame.new(c, Vector3.ZERO)
		for x: float in [-0.5, 0.5]:
			f.bar("timber", Vector3(x, -0.3, 0.0), Vector3(x, 1.6, 0.0), 0.13)
		f.box("plank", Vector3(-0.62, 0.85, 0.0), Vector3(0.62, 1.55, 0.13))
		for q in 4:
			f.box("dark", Vector3(-0.45, 0.98 + 0.13 * float(q), 0.12), Vector3(0.45 - 0.2 * float(q % 2), 1.0 + 0.13 * float(q), 0.2)), true)


func near(_dt: float, _p: Vector3) -> void:
	if ended() != 0:
		if not has_thing("board") and board_up():      # the scholar has been
			_draw_board()
			_draw_beast()
		return
	var n := get_thing("beast")
	if n == null or on_it(1) != 0:
		if n != null:
			n.basis = Basis(Vector3.UP, yaw)
		return
	var lean := 0.05 * sin(time * 1.7)                 # it see-saws; tipped, it goes right down and comes back
	var since := (time - _tipped) / rule("tip_s")
	if since < 1.0:
		lean = 0.32 * sin(since * PI) * _tip_to * out
	n.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -lean)
