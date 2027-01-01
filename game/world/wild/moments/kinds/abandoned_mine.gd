extends PlaceMoment
## The abandoned mine: the bell. Beside the adit stands a windlass over a boarded shaft, a bell on a post whose rope goes down between the boards,
## and a board that says what its strokes mean: one stop, two up, three down. Somebody down there rings, and he works the handle and the pawl
## as he is told, each order within wait_s; a red hand on the mast shows how high the load is. Wrong or too late, and the bell gives him a
## piece of its mind, and the load slips back by one order. In the third tale the last order is not on the board, or so it looks.
## A people's own tale (`peoples`) works it in another way (`work`): "code" as above, with a board of its own; "still", he hauls only while the
## bell is quiet; "echo", he rings back at the bell's own rope, `add` more or fewer; "beat", one turn for every stroke, and every `rest`-th is not
## his; "draw", he walks off with the rope on his shoulder, and at the bell he stands, or runs (`on_bell`); "weigh", stones, large and small,
## into a basket till it hangs level. What comes up is `brings`, what stands by it `lies` (abandoned_mine_lies.gd).
## Kept: `met`, `step` (orders obeyed), `fails`, `up` (the load is at the top, and it is to be said how it ends).
## A load (F9) in the middle of an order lets the handle go: he takes hold again, and it goes on with the order that was due.

const Room := preload("res://world/wild/moments/moment_room.gd")
const Lies := preload("res://world/wild/moments/kinds/abandoned_mine_lies.gd")
const R := 3.3
const DRUM_Y := 1.34
const MAST := [1.0, 3.3]                  # from where to where the red hand goes, over the ground

## The words each way has beside those that all of them have.
const WORDS := {
	"code": ["up", "down", "stop", "rings1", "rings2", "rings3", "did_up", "did_down", "did_stop"],
	"still": ["up", "did_up", "hush", "quiet"],
	"echo": ["ring", "call", "mine", "did_up"],
	"beat": ["up", "stroke", "pause"],
	"draw": ["bell", "did_up"],
	"weigh": ["big", "small", "far", "near", "did_up"],
}

enum {QUIET, RINGS, WAITS, ANGRY, RESTS}

var mode := QUIET
var mid_ := Vector3.INF
var strokes := 0                          # what the bell rings just now
var rung := 0
var got := ""                             # the ways he has worked it at this order, for the one that wants three
var began := 0.0
var _level := 0.0
var _turned := 0.0
var _swing := 0.0                         # the bell's, dying away
var _pawl := 0.0
var _p: Dictionary = {}                   # name -> its place on the ground, asked once
var _floor := INF
var _next := 4.0
var _mine := 0                            # his own strokes, his turns at this stroke, the weight in the basket
var _last := 0.0                          # when he last did something
var _cycle := 0
var _goal := Vector3.INF                  # where he may draw the rope to
var _ran := 0.0


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, R)
		_p = {"up": pt(2.1, 1.0), "down": pt(2.1, -1.0), "stop": pt(-0.45, 1.75), "read": pt(-2.5, 1.65), "look": pt(0.0, 1.6), "ring": pt(-1.0, -2.2), "lies": pt(2.3, 2.35)}
		_p["big"] = _p["up"]
		_p["small"] = _p["down"]
		if way() == "draw":
			_goal = way_out(mid_, tale_row()["draw_m"])
	mode = QUIET
	got = ""
	_mine = 0
	_level = _height(num("step")) if ended() == 0 else (0.1 if String(end_row().get("stays", "")) == "down" else 1.0)
	_lay()


func pt(x: float, z: float) -> Vector3:
	var q := PoiBody.turn(Vector2(x, z), yaw)
	return foot(mid_ + Vector3(q.x, 0.0, q.y))


func orders() -> Array:
	return tale_row().get("orders", doc["orders"])


## How this tale has it worked.
func way() -> String:
	return String(tale_row().get("work", "code"))


## So many things are to be done right till it is up.
func steps() -> int:
	return int(rule("turns")) if way() in ["still", "beat"] else orders().size()


## How far the rope is drawn when he stands at `p`, 0 to 1.
func drawn(p: Vector3) -> float:
	return clampf((flat(p, mid_) - 2.0) / maxf(flat(_goal, mid_) - 3.0, 4.0), 0.0, 1.0)


## How high the load hangs when so many orders are obeyed, 0 to 1.
func _height(step: int) -> float:
	if way() == "draw":
		return 0.0 if step == 0 else float(orders()[mini(step, steps()) - 1])
	if way() != "code":
		return lerpf(0.12, 1.0, float(step) / float(steps()))
	var a: Array = tale_row().get("at", doc["at"])
	return float(a[clampi(step, 0, a.size() - 1)])


## What is to be worked at a number of strokes, as the board has it: u the handle towards him, d from him, s the pawl. "" when it says nothing.
func means(n: int) -> String:
	return String((tale_row().get("code", doc["code"]) as Dictionary).get(str(n), ""))


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	var stays := String(end_row().get("stays", "")) if ended() != 0 else ""
	carved("frame", mid_, yaw, Vector2(1.5, 1.2), 3.8, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "frame", Vector3.ZERO, Basis.IDENTITY, {"draw": _draw_frame, "stops": [[Vector3(0.0, 0.2, 0.0), Vector3(1.5, 0.5, 1.3)], [Vector3(-0.95, 0.9, 0.0), Vector3(0.16, 1.8, 0.2)], [Vector3(0.95, 0.9, 0.0), Vector3(0.16, 1.8, 0.2)]]}), true)
	carved("drum", mid_ + Vector3(0.0, DRUM_Y, 0.0), yaw, Vector2(1.7, 0.6), 1.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "drum", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "bare": stays == "coil", "crank": not way() in ["echo", "draw", "weigh"], "draw": _draw_drum}), false, hash(stays))
	carved("pawl", mid_ + Basis(Vector3.UP, yaw) * Vector3(-1.2, 1.0, 0.42), yaw, Vector2(0.4, 0.6), 1.2, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "pawl", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_pawl}))
	carved("hand", mid_, yaw, Vector2(0.5, 0.3), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "hand", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_hand}))
	carved("bellpost", pt(-1.55, -1.35), yaw, Vector2(0.9, 0.4), 3.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "post", Vector3.ZERO, Basis.IDENTITY, {"draw": _draw_bellpost, "stops": [[Vector3(0.0, 1.0, 0.0), Vector3(0.16, 2.0, 0.16)]]}), true)
	carved("bell", _bell_at(), yaw, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "bell", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_bell}))
	_lay_own()
	var b := pt(-2.8, 0.55)
	var four := tale == 2 and (num("rubbed") != 0 or ended() != 0)
	carved("board", b, yaw - 0.12, Vector2(0.8, 0.3), 2.2, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "board", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "four": four, "dirt": tale == 2 and not four, "word": ended() != 0 and stays == "down" and told == 0, "code": tale_row().get("code", doc["code"]) if way() == "code" else {}, "draw": _draw_board}), false, hash([four, stays]))
	if stays != "coil":
		carved("rope", mid_, yaw, Vector2(0.3, 0.3), 1.5, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "rope", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_rope}))
	else:
		gone("rope")
	var there := num("up") != 0 or stays == "lamp" or stays == "pony" or stays == "hats"
	gone("boards")
	carved("boards", mid_ + Vector3(0.0, 0.42, 0.0), yaw, Vector2(1.9, 1.1), 0.5, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "boards", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "open": there, "draw": _draw_boards}), false, int(there))
	if there:
		carved("load", mid_ + Vector3(0.0, 0.5, 0.0), yaw, Vector2(0.6, 0.5), 1.0, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "load", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "has": (tale if not tale_row().has("brings") else 8) if ended() == 0 else 9, "brings": tale_row().get("brings", ""), "draw": _draw_load}), false, tale + 10 * ended())
	if stays == "coil":
		carved("coil", mid_ + Vector3(0.0, 0.47, 0.0), yaw, Vector2(0.6, 0.6), 0.4, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "coil", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_coil}))
	if stays in ["lamp", "pony", "hats"]:
		var l := mid_ + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.98, 0.16)
		carved("lit", l, yaw, Vector2(0.3, 0.3), 0.6, func(c: PoiCanvas) -> void:
			lump(c, "lamp", Vector3(0.0, 0.14, 0.0), Vector3(0.11, 0.14, 0.11), 0.0)
			PoiFine.put(c, "pitlamp", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_lamp}))
		lamp("lamplight", l + Vector3(0.0, 0.4, 0.3), "lamp", 1.8, 6.0)
	if stays == "hats" or stays == "down" and tale == 2:
		carved("hat", _bell_at() + Vector3(0.0, 0.02, 0.0) - Basis(Vector3.UP, yaw) * Vector3(0.62, 0.3, -0.1), yaw, Vector2(0.4, 0.4), 0.5, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "hat", Vector3.ZERO, PoiFine.stood(0.0, 1.1), {"solid": false, "draw": _draw_hat}))
	if tale == 1 and (num("up") != 0 and ended() == 0 or stays == "pony"):
		var at_p := pt(-0.95, 1.5) if ended() == 0 else pt(1.9, 1.7)
		beast("horse", at_p, yaw + (1.2 if ended() == 0 else -0.5), "stand" if ended() == 0 else "graze", 0.66)      # theme-lint: ok (a form of this kind)
	_pose()


## What only a people's own tale has: the thing beside it, and what its way of working wants.
func _lay_own() -> void:
	if tale_row().has("lies"):
		var what := String(tale_row()["lies"])
		var done := ended()
		carved("lies", _p["lies"], yaw - 0.25, Vector2(1.1, 0.9), 1.9, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "lies", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": func(f: PoiFine, _more: Dictionary) -> void:      # theme-lint: ok (a form of PoiFine)
				Lies.draw(f, what, done)}), false, hash([what, done]))
	var works := ended() == 0 and num("up") == 0
	if way() == "echo":
		carved("pull", pt(-1.0, -1.35), yaw, Vector2(0.3, 0.3), 2.2, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "pull", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": Lies.pull}))
	elif way() == "draw" and works:
		carved("loop", _p["look"], yaw, Vector2(0.6, 0.6), 0.4, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "loop", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": Lies.loop}))
	elif way() == "weigh":
		for key: String in ["big", "small"]:
			carved("heap_" + key, (_p[key] as Vector3) + Basis(Vector3.UP, yaw) * Vector3(0.55, 0.0, 0.0), yaw, Vector2(0.7, 0.7), 0.8, func(c: PoiCanvas) -> void:
				PoiFine.put(c, "heap", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "big": key == "big", "draw": Lies.heap}), false, hash(key))
		_basket()


## The basket on the other end of the rope, with so much in it; it sinks as the load comes up.
func _basket() -> void:
	var n := _mine
	carved("basket", mid_, yaw, Vector2(0.5, 0.5), 1.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "basket", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "n": n, "draw": Lies.basket}), false, n)


func _bell_at() -> Vector3:
	return pt(-1.55, -1.35) + Basis(Vector3.UP, yaw) * Vector3(0.55, 2.42, 0.0)


## The crank, the hand on the mast, the bell and the pawl, as they stand just now.
func _pose() -> void:
	var up := Basis(Vector3.UP, yaw)
	get_thing("drum").global_transform = Transform3D(up * Basis(Vector3.RIGHT, _turned), mid_ + Vector3(0.0, DRUM_Y, 0.0))
	get_thing("hand").global_position = mid_ + up * Vector3(0.95, lerpf(float(MAST[0]), float(MAST[1]), _level) + 0.15, 0.12)
	get_thing("bell").global_transform = Transform3D(up * Basis(Vector3.BACK, sin(time * 11.0) * _swing), _bell_at())
	get_thing("pawl").global_transform = Transform3D(up * Basis(Vector3.RIGHT, -0.5 * _pawl), mid_ + up * Vector3(-1.2, 1.0, 0.42))
	if has_thing("basket"):
		get_thing("basket").global_position = mid_ + up * Vector3(1.38, lerpf(0.75, 0.08, _level), 0.0)
	if way() != "draw" or mode == QUIET or ended() != 0:
		gone("line")
		return
	var from := mid_ + Vector3(0.0, DRUM_Y + 0.15, 0.0)
	var to := me() + Vector3(0.0, 1.3, 0.0)
	if to.is_finite() and from.distance_to(to) > 0.5:
		var n := carved("line", from, 0.0, Vector2(0.2, 1.1), 0.4, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "line", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": Lies.line}))
		n.global_transform = Transform3D(Basis.looking_at(to - from) * Basis.from_scale(Vector3(1.0, 1.0, from.distance_to(to))), from)


static func _draw_frame(f: PoiFine, _more: Dictionary) -> void:
	for y in 2:                                              # the curb: squared timbers laid crosswise, notched at the corners
		for e: float in [-1.0, 1.0]:
			f.pole(Vector3(-0.9, 0.1 + 0.2 * float(y), e * 0.62), Vector3(0.9, 0.1 + 0.2 * float(y), e * 0.62), 0.105, 0.1, "timber", 0.9 + 0.1 * float(y), 7)
			f.pole(Vector3(e * 0.74, 0.19 + 0.2 * float(y), -0.8), Vector3(e * 0.74, 0.19 + 0.2 * float(y), 0.8), 0.105, 0.1, "timber", 0.96, 7)
	for e: float in [-1.0, 1.0]:
		f.box(Vector3(e * 0.95, 0.8, 0.0), Vector3(0.15, 2.1, 0.19), "timber", 1.0, Basis.IDENTITY, 0.94)      # the two that bear the drum, and their struts
		f.pole(Vector3(e * 0.95, 0.0, 0.78), Vector3(e * 0.95, 1.1, 0.06), 0.06, 0.05, "timber", 0.85)
		f.pole(Vector3(e * 0.95, 0.0, -0.78), Vector3(e * 0.95, 1.1, -0.06), 0.06, 0.05, "timber", 0.85)
		f.box(Vector3(e * 0.95, DRUM_Y, 0.0), Vector3(0.18, 0.2, 0.23), "iron", 0.9)                          # the iron it turns in      # theme-lint: ok (a palette role of PoiStyle)
	f.pole(Vector3(0.95, 1.6, 0.0), Vector3(0.95, 3.5, 0.0), 0.075, 0.055, "timber", 1.0, 8)              # the mast with its rungs of white paint
	f.box(Vector3(0.95, 2.15, 0.075), Vector3(0.24, 2.45, 0.03), "bone", 0.9)
	for q in 9:
		f.box(Vector3(0.95 - (0.03 if q % 4 != 0 else 0.0), 1.0 + 2.3 * float(q) / 8.0, 0.093), Vector3(0.13 if q % 4 != 0 else 0.22, 0.035, 0.012), "char", 0.9)


static func _draw_drum(f: PoiFine, more: Dictionary) -> void:
	var lie := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-0.86, 0.0, 0.0))      # its axle along x
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.15, 1.72), Vector2(0.0, 1.72)]), 12, "timber", 1.05, 1.0, lie)
	if not bool(more["bare"]):
		for q in 15:                                         # the rope on it, turn by turn
			var x := 0.5 + 0.052 * float(q)
			f.lathe(PackedVector2Array([Vector2(0.15, x - 0.026), Vector2(0.182, x - 0.018), Vector2(0.19, x), Vector2(0.182, x + 0.018), Vector2(0.15, x + 0.026)]), 14, "rope", 0.9 + 0.16 * float(q % 2), 1.0, lie)
	f.pole(Vector3(-1.34, 0.0, 0.0), Vector3(1.32, 0.0, 0.0), 0.032, 0.032, "iron", 0.9, 8)      # theme-lint: ok (a palette role of PoiStyle)
	if bool(more["crank"]):
		f.pole(Vector3(1.3, 0.05, 0.0), Vector3(1.3, -0.4, 0.0), 0.036, 0.03, "iron", 1.05, 7)            # the crank      # theme-lint: ok (a palette role of PoiStyle)
		f.pole(Vector3(1.28, -0.38, 0.0), Vector3(1.66, -0.38, 0.0), 0.03, 0.036, "bone", 0.85, 9)
	f.lathe(PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.3, -0.03), Vector2(0.3, 0.03), Vector2(0.0, 0.03)]), 18, "iron", 0.85, 1.0, Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-1.2, 0.0, 0.0)))      # theme-lint: ok (a palette role of PoiStyle)
	for q in 12:                                             # the wheel the pawl drops into
		var a := TAU * float(q) / 12.0
		f.box(Vector3(-1.2, sin(a) * 0.32, cos(a) * 0.32), Vector3(0.055, 0.09, 0.05), "iron", 1.15, Basis(Vector3.RIGHT, -a + 0.5), 0.5)      # theme-lint: ok (a palette role of PoiStyle)


## The pawl: a long wooden arm with an iron tooth, hung in its middle; its near end in reach.
static func _draw_pawl(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(0.0, 0.12, -0.12), Vector3(0.0, -0.12, 0.62), 0.032, 0.042, "timber", 1.15, 8)
	f.blade(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.045, 0.1), Vector2(0.0, 0.2)]), 0.02, "iron", Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0.0, 0.1, -0.08)), 1.1)      # theme-lint: ok (a palette role of PoiStyle)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.05), Vector2(0.0, 0.05)]), 10, "iron", 1.1, 1.0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.03, 0.05, 0.1)))      # theme-lint: ok (a palette role of PoiStyle)
	f.pole(Vector3(0.0, 0.05, 0.1), Vector3(0.0, -1.02, 0.1), 0.05, 0.06, "timber", 0.9, 7)
	for q in 3:
		f.lathe(PackedVector2Array([Vector2(0.045, 0.0), Vector2(0.05, 0.02), Vector2(0.045, 0.04)]), 9, "cloth", 1.0, 1.0, Transform3D(Basis(Vector3.RIGHT, 1.9), Vector3(0.0, -0.06 - 0.016 * float(q), 0.44 + 0.055 * float(q))))


static func _draw_hand(f: PoiFine, _more: Dictionary) -> void:
	f.blade(PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.11, 0.1), Vector2(0.0, 0.36)]), 0.045, "blood", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.22, 0.0, 0.02)), 1.9)
	f.box(Vector3(0.36, 0.0, 0.02), Vector3(0.32, 0.1, 0.06), "blood", 1.8)
	f.box(Vector3(0.54, 0.0, 0.02), Vector3(0.1, 0.24, 0.07), "blood", 1.9)


static func _draw_bellpost(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(0.0, -0.3, 0.0), Vector3(0.0, 2.9, 0.0), 0.085, 0.065, "timber", 0.95, 8)
	f.pole(Vector3(-0.12, 2.68, 0.0), Vector3(0.78, 2.74, 0.0), 0.055, 0.045, "timber", 1.0, 7)
	f.pole(Vector3(0.0, 2.2, 0.0), Vector3(0.42, 2.7, 0.0), 0.04, 0.036, "timber", 0.9)
	f.pole(Vector3(0.62, 1.9, 0.0), Vector3(1.3, 0.48, 0.95), 0.014, 0.014, "rope", 1.1, 5)               # down to the boards


static func _draw_bell(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.3, 0.0), 0.025, 0.025, "iron", 1.0, 6)      # theme-lint: ok (a palette role of PoiStyle)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.06), Vector2(0.07, 0.05), Vector2(0.12, -0.01), Vector2(0.145, -0.16), Vector2(0.17, -0.27), Vector2(0.235, -0.36), Vector2(0.24, -0.4), Vector2(0.2, -0.4), Vector2(0.15, -0.28), Vector2(0.0, -0.1)]), 20, "gold", 0.62)      # theme-lint: ok (a palette role of PoiStyle)
	f.lathe(PackedVector2Array([Vector2(0.158, -0.2), Vector2(0.172, -0.21), Vector2(0.164, -0.23)]), 20, "gold", 0.9)      # theme-lint: ok (a palette role of PoiStyle)
	f.pole(Vector3(0.0, -0.1, 0.0), Vector3(0.0, -0.42, 0.0), 0.014, 0.018, "iron", 0.8, 5)      # theme-lint: ok (a palette role of PoiStyle)
	f.lathe(PackedVector2Array([Vector2(0.0, -0.5), Vector2(0.045, -0.47), Vector2(0.045, -0.43), Vector2(0.0, -0.4)]), 9, "iron", 0.9)      # theme-lint: ok (a palette role of PoiStyle)


## What its strokes mean: strokes in white, and beside them a bar (stop), a hand up, a hand down. The fourth row is under dirt until somebody rubs it.
static func _draw_board(f: PoiFine, more: Dictionary) -> void:
	for e: float in [-1.0, 1.0]:
		f.pole(Vector3(e * 0.5, -0.3, -0.04), Vector3(e * 0.5, 1.95, -0.04), 0.045, 0.04, "timber", 0.9, 7)
	for q in 5:
		f.box(Vector3(0.0, 0.92 + 0.215 * float(q), 0.0), Vector3(1.24, 0.205, 0.045), "plank", 0.5 + 0.05 * float(q % 2), Basis(Vector3.BACK, 0.006 * float(q % 3)))
	f.box(Vector3(0.0, 1.95, 0.02), Vector3(1.4, 0.06, 0.16), "timber", 0.95)
	var code: Dictionary = more["code"]
	if code.is_empty():                                      # a rule in words, and the first letter of it large
		for q in 34:
			var row := q / 9
			f.box(Vector3(-0.44 + 0.105 * float(q % 9), 1.79 - 0.2 * float(row), 0.026), Vector3(0.024 + 0.05 * float((q * 7) % 3) * 0.5, 0.075 + 0.045 * float((q * 5) % 2), 0.012), "bone", 1.25, Basis(Vector3.BACK, 0.25 * sin(float(q) * 2.3)))
		f.box(Vector3(-0.53, 1.79, 0.027), Vector3(0.05, 0.17, 0.014), "blood", 2.0)
	var rows := ([1, 2, 3] + ([4] if bool(more["four"]) else [])) if not code.is_empty() else []
	for r: int in rows:
		var y := 1.99 - 0.215 * float(r)
		for s in r:
			f.box(Vector3(-0.5 + 0.1 * float(s), y, 0.026), Vector3(0.032, 0.13, 0.012), "bone", 1.25)
		var x := 0.28
		match String(code.get(str(r), "")):
			"s": f.box(Vector3(x, y, 0.026), Vector3(0.26, 0.035, 0.012), "bone", 1.25)
			"u", "d":
				var up := 1.0 if String(code[str(r)]) == "u" else -1.0
				x += 0.13 * up                               # side by side, or the two of them look like one
				f.box(Vector3(x, y, 0.026), Vector3(0.03, 0.13, 0.012), "bone", 1.25)
				for e: float in [-1.0, 1.0]:
					f.box(Vector3(x + e * 0.036, y + up * 0.035, 0.026), Vector3(0.03, 0.095, 0.012), "bone", 1.25, Basis(Vector3.BACK, e * up * 0.8))
			"usu":                                            # up, a bar, up
				for e: float in [-1.0, 1.0]:
					f.box(Vector3(x + e * 0.15, y, 0.026), Vector3(0.028, 0.14, 0.012), "blood", 2.0)
					for g: float in [-1.0, 1.0]:
						f.box(Vector3(x + e * 0.15 + g * 0.032, y + 0.042, 0.026), Vector3(0.026, 0.08, 0.012), "blood", 2.0, Basis(Vector3.BACK, g * 0.75))
				f.box(Vector3(x, y, 0.026), Vector3(0.11, 0.032, 0.012), "blood", 2.0)
	if bool(more["dirt"]):
		for q in 16:
			f.box(Vector3(-0.56 + 0.075 * float(q), 1.1 + 0.05 * sin(float(q) * 2.3), 0.03), Vector3(0.13, 0.17, 0.02), "soil", 0.8 + 0.1 * float(q % 3), Basis(Vector3.BACK, float(q) * 1.1))
	if bool(more["word"]):                                   # chalked under it, slantwise
		for q in 9:
			f.box(Vector3(-0.42 + 0.1 * float(q), 0.93 + 0.012 * float(q), 0.028), Vector3(0.022, 0.1 + 0.04 * float((q * 5) % 3), 0.01), "bone", 1.3, Basis(Vector3.BACK, 0.5 * sin(float(q) * 2.1)))


static func _draw_rope(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(0.0, 0.35, 0.16), Vector3(0.0, DRUM_Y, 0.17), 0.026, 0.026, "rope", 1.1, 7)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.01), Vector2(0.045, 0.07), Vector2(0.0, 0.08)]), 8, "cloth", 1.1, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.95, 0.166)))


static func _draw_boards(f: PoiFine, more: Dictionary) -> void:
	for q in 7:
		if q == 3:                                           # the gap the rope goes down by
			continue
		var x := -0.6 + 0.2 * float(q)
		if bool(more["open"]):                               # pushed up from below, and thrown aside
			var s := -1.0 if q < 3 else 1.0
			f.box(Vector3(s * (1.0 + 0.16 * float(q % 3)), -0.02 + 0.05 * float(q % 3), -0.1 + 0.12 * float(q % 2)), Vector3(0.18, 0.035, 1.5), "plank", 0.85 + 0.06 * float(q % 3), Basis(Vector3.UP, s * 0.3 * float(q % 3)) * Basis(Vector3.BACK, s * -0.5))
		else:
			f.box(Vector3(x, 0.0, 0.02 * sin(float(q) * 3.0)), Vector3(0.185, 0.04, 1.42), "plank", 0.78 + 0.07 * float(q % 3))
			for e: float in [-1.0, 1.0]:
				f.box(Vector3(x, 0.022, e * 0.6), Vector3(0.028, 0.012, 0.028), "iron", 1.1)      # theme-lint: ok (a palette role of PoiStyle)
	f.box(Vector3(0.0, -0.12, 0.0), Vector3(1.3, 0.02, 1.14), "dark", 0.35)                                # and under them it goes down


## An iron-bound kibble, its bail on the rope, and what it has brought up.
static func _draw_load(f: PoiFine, more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.36, 0.16), Vector2(0.37, 0.34), Vector2(0.33, 0.46), Vector2(0.3, 0.46), Vector2(0.33, 0.32), Vector2(0.24, 0.08), Vector2(0.0, 0.06)]), 18, "plank", 0.8)
	for y: float in [0.1, 0.4]:
		var r := 0.335 if y < 0.2 else 0.362
		f.lathe(PackedVector2Array([Vector2(r, y - 0.025), Vector2(r + 0.018, y), Vector2(r, y + 0.025)]), 18, "iron", 1.0)      # theme-lint: ok (a palette role of PoiStyle)
	for e: float in [-1.0, 1.0]:
		f.pole(Vector3(e * 0.35, 0.36, 0.0), Vector3(e * 0.16, 0.74, 0.0), 0.018, 0.018, "iron", 1.1)      # theme-lint: ok (a palette role of PoiStyle)
		f.pole(Vector3(e * 0.16, 0.74, 0.0), Vector3(0.0, 0.8, 0.1), 0.018, 0.018, "iron", 1.1)      # theme-lint: ok (a palette role of PoiStyle)
	match int(more["has"]):
		0:                                                   # seven tin boxes, and a tally
			for q in 7:
				var at := Vector3(-0.15 + 0.15 * float(q % 3), 0.42 + 0.11 * floorf(float(q) / 3.0), -0.08 + 0.05 * float(q % 2))
				f.box(at, Vector3(0.13, 0.1, 0.19), "iron", 1.35 + 0.1 * float(q % 2), Basis(Vector3.UP, 0.2 * sin(float(q) * 2.0)), 0.92)      # theme-lint: ok (a palette role of PoiStyle)
				f.box(at + Vector3(0.0, 0.055, 0.0), Vector3(0.06, 0.02, 0.03), "iron", 0.9)      # theme-lint: ok (a palette role of PoiStyle)
			f.box(Vector3(0.05, 0.52, 0.24), Vector3(0.34, 0.24, 0.03), "char", 1.6, Basis(Vector3.RIGHT, -0.35))
			for q in 6:
				f.box(Vector3(-0.07 + 0.045 * float(q), 0.525, 0.262), Vector3(0.012, 0.08 + 0.03 * float(q % 2), 0.012), "bone", 1.3, Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, 0.4 * sin(float(q) * 1.7)))
		1:                                                   # the sling he stood in
			f.cloth(8, 6, func(u: float, v: float) -> Vector3: return Vector3(-0.34 + 0.68 * u, 0.5 + 0.05 * sin(u * 9.0) - 0.3 * v * v, 0.05 + 0.36 * v), func(_u: float, _v: float) -> String: return "canvas")
		8:
			Lies.load_of(f, String(more["brings"]))
		2:
			var was := f.t
			f.t = f.t * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, 0.44, 0.02))
			_draw_hat(f, {})
			f.t = was


## A traveller's hat, with a stump of candle on the brim, as they wear it below.
static func _draw_hat(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.015), Vector2(0.27, 0.03), Vector2(0.25, 0.035), Vector2(0.125, 0.03), Vector2(0.115, 0.13), Vector2(0.09, 0.17), Vector2(0.0, 0.15)]), 20, "hide", 0.9)
	f.lathe(PackedVector2Array([Vector2(0.126, 0.035), Vector2(0.13, 0.05), Vector2(0.123, 0.065)]), 20, "cloth", 1.0)
	f.pole(Vector3(0.0, 0.03, 0.19), Vector3(0.0, 0.1, 0.19), 0.02, 0.018, "bone", 1.25, 8)


static func _draw_coil(f: PoiFine, _more: Dictionary) -> void:
	for y in 4:
		for r in 3:
			var rad := 0.2 + 0.08 * float(r) - 0.01 * float(y)
			f.lathe(PackedVector2Array([Vector2(rad - 0.03, 0.05 * float(y)), Vector2(rad, 0.05 * float(y) + 0.03), Vector2(rad + 0.03, 0.05 * float(y))]), 18, "rope", 0.85 + 0.1 * float((r + y) % 3))
	f.pole(Vector3(0.36, 0.03, 0.05), Vector3(0.62, 0.02, 0.32), 0.026, 0.024, "rope", 1.15)


static func _draw_lamp(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.1, -0.02), Vector2(0.1, 0.02), Vector2(0.0, 0.03)]), 12, "iron", 1.0)      # theme-lint: ok (a palette role of PoiStyle)
	f.lathe(PackedVector2Array([Vector2(0.11, 0.25), Vector2(0.05, 0.31), Vector2(0.0, 0.33)]), 12, "iron", 1.0)      # theme-lint: ok (a palette role of PoiStyle)
	for q in 4:
		var a := TAU * (float(q) + 0.5) / 4.0
		f.pole(Vector3(cos(a) * 0.095, 0.0, sin(a) * 0.095), Vector3(cos(a) * 0.095, 0.26, sin(a) * 0.095), 0.01, 0.01, "iron", 1.1, 4)      # theme-lint: ok (a palette role of PoiStyle)


# ------------------------------------------------------------------ he works it

func spots() -> Array:
	if ended() != 0:
		return []
	if num("up") != 0:
		return [{"key": "look", "at": _p["look"], "text": word("look")}]
	var out: Array = [{"key": "read", "at": _p["read"], "text": word("read"), "reach": 1.0}]
	if mode == QUIET:
		out.append({"key": "take", "at": _p[{"draw": "look", "echo": "ring"}.get(way(), "up")], "text": word("again" if num("met") != 0 else "take"), "reach": 1.3})
	elif way() != "code":
		for key: String in {"still": ["up"], "beat": ["up"], "echo": ["ring"], "weigh": ["big", "small"]}.get(way(), []):
			out.append({"key": key, "at": _p[key], "text": word(key), "reach": 1.0})
	else:
		out.append({"key": "up", "at": _p["up"], "text": word("up"), "reach": 1.0})
		out.append({"key": "down", "at": _p["down"], "text": word("down"), "reach": 1.0})
		out.append({"key": "stop", "at": _p["stop"], "text": word("stop"), "reach": 1.0})
	return out


func use(key: String) -> void:
	match key:
		"read":
			if tale == 2 and num("rubbed") == 0 and num("step") == orders().size() - 1:
				put("rubbed", 1)
				_lay()
			show(word("board_title"), word("board_four" if num("rubbed") != 0 else "board_text"))
			began = time
		"take":
			if num("met") == 0:
				put("met", 1)
				ask(word("met_title"), word("met_text"), [{"id": "play", "text": word("play")}, {"id": "leave", "text": word("not_now")}])
			else:
				_hold()
		"look":
			ask(word("up_title"), word("up_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])
		"up" when way() == "still":
			_turn_still()
		"up" when way() == "beat":
			_turn_beat()
		"ring":
			_ring_back()
		"big", "small":
			_stone(key)
		"up", "down", "stop":
			_work({"up": "u", "down": "d", "stop": "s"}[key])


func chose(id_: String) -> void:
	match id_:
		"play":
			_hold()
		"one", "other":
			end(id_)


func _hold() -> void:
	mode = RESTS
	began = time - rule("rest_s") + 1.2
	_mine = 0
	_ran = 0.0
	_last = time
	say("go" if num("step") == 0 else "go_on", {"dir": pm.pl._dir_word(mid_, _goal)} if way() == "draw" else {})


## The handle or the pawl is moved; while the bell still rings he may be quick, if he is right.
func _work(way: String) -> void:
	if mode == ANGRY or mode == RESTS:
		say("nothing_due")
		return
	var wants := means(strokes)
	got += way
	_pawl = 1.0 if way == "s" else 0.0
	sound("pl_chain_1" if way == "s" else "pl_rope_%d" % (1 + got.length() % 2), mid_ + Vector3(0.0, 1.2, 0.0), 1.0)
	if not wants.begins_with(got):
		_offend("wrong")
		return
	began = time                                             # (the one that wants three may take its time for each)
	if got != wants:
		_level = lerpf(_level, _height(num("step") + 1), 0.5)
		say("gently")
		return
	put("step", num("step") + 1)
	got = ""
	if num("step") < orders().size():
		mode = RESTS
		match wants:
			"u": say("did_up")
			"d": say("did_down")
			_: say("did_stop")
		return
	_arrive()


func _arrive() -> void:
	mode = QUIET
	put("up", 1)
	gone("shows")
	sound("pl_timber_groan_2", mid_, 3.0)
	say("arrives")
	_level = 1.0
	_lay()


func _offend(why: String) -> void:
	mode = ANGRY
	began = time
	got = ""
	rung = 0
	put("fails", num("fails") + 1)
	_mine = 0
	put("step", maxi(num("step") - int(rule("slip", 1.0)), 0))
	if way() == "weigh":
		_basket()
	if num("fails") >= 2:
		say("wrong_rule")
	else:
		say("late" if why == "late" else "wrong")


func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		if _swing > 0.0:
			_swing = 0.0
			_pose()
		return
	var to := _height(num("step"))
	if way() == "draw" and mode in [WAITS, RINGS]:
		to = drawn(p)
	elif way() == "weigh" and mode == WAITS and num("step") < steps():
		to = lerpf(to, _height(num("step") + 1), 0.8 * float(_mine) / float(orders()[num("step")]))
	var by := clampf(to - _level, -0.16 * dt, 0.16 * dt) if num("up") == 0 else 0.0
	_level += by
	_turned -= by * 40.0
	_swing = maxf(_swing - dt * 0.35, 0.0)
	if by != 0.0 or _swing > 0.0 or mode != QUIET:
		_pose()
	if num("up") != 0:
		return
	if mode != QUIET and way() != "draw" and flat(p, mid_) > rule("lost_m"):
		mode = QUIET
		got = ""
		gone("shows")
		say("left")
		return
	if way() != "code" and mode in [RESTS, RINGS, WAITS]:
		match way():
			"still": _near_still()
			"beat": _near_beat()
			"echo": _near_echo()
			"draw": _near_draw(dt, p)
			"weigh": mode = WAITS
		return
	match mode:
		QUIET:                                               # it has been ringing like this for forty years
			if time > _next and flat(p, mid_) < 30.0:
				_next = time + (0.8 if int(time * 10.0) % 2 == 0 else 7.0)
				_clang(-3.0)
		RESTS:
			if time - began > rule("rest_s"):
				strokes = int(orders()[num("step")])
				rung = 0
				mode = RINGS
				began = time - rule("stroke_s")
		RINGS:
			if time - began >= rule("stroke_s"):
				began = time
				if rung < strokes:
					rung += 1
					_clang(2.0)
				else:
					mode = WAITS
					match strokes:
						1: say("rings1")
						2: say("rings2")
						3: say("rings3")
						_: say("rings4")
					if num("fails") >= int(rule("shown_from")) and strokes < 4:
						lamp("shows", (_p[{"u": "up", "d": "down", "s": "stop"}[means(strokes)]] as Vector3) + Vector3(0.0, 0.5, 0.0), "lamp", 2.0, 1.8)
		WAITS:
			if strokes < 4 and time - began > rule("wait_s"):
				_offend("late")
		ANGRY:
			gone("shows")
			if time - began > 0.16 * float(rung + 1) and rung < 9:
				rung += 1
				_clang(0.0)
			elif time - began > 2.6:
				mode = RESTS if way() != "draw" else QUIET       # (the rope has run out of his hand: he takes it up again)
				began = time
				_last = time


func _clang(db: float) -> void:
	_swing = 0.42
	sound("pe_bell_small_%d" % (1 + rung % 3), _bell_at(), db, 0.8)


# ------------------------------------------------------------------ the peoples' own ways of working it

## A line of one of these ways (WORDS says which there are; the walkthrough asks whether a tale has them).
func line(key: String, with := {}) -> void:
	say(key, with)


func count(n: int) -> String:
	return String((doc["counts"] as Array)[clampi(n, 0, (doc["counts"] as Array).size() - 1)])


## One more thing is right.
func _good(key: String, with := {}) -> void:
	put("step", num("step") + 1)
	_mine = 0
	sound("pl_rope_%d" % (1 + num("step") % 2), mid_ + Vector3(0.0, 1.2, 0.0), 1.0)
	if num("step") >= steps():
		_arrive()
	elif key != "":
		line(key, with)


## still: quiet and ringing take turns; he hauls in the quiet, a turn at a time.
func _near_still() -> void:
	if mode == RESTS:
		if time - began > rule("rest_s"):
			mode = WAITS
			began = time
		return
	var ring := mode == RINGS
	if ring and time - _next > 0.7:
		_next = time
		_clang(0.0)
	var q: Array = tale_row()["quiet_s"]
	if time - began > (rule("ring_s") if ring else float(q[_cycle % q.size()])):
		began = time
		mode = WAITS if ring else RINGS
		_next = 0.0
		if ring:
			_cycle += 1
		line("quiet" if ring else "hush")


func _turn_still() -> void:
	if mode == WAITS:
		if time - _last > 0.6:
			_last = time
			_good("did_up" if num("step") % 3 == 0 else "")
	elif mode == RINGS and time - began > rule("grace_s", 0.6):      # (who has just begun a turn may end it)
		_offend("wrong")


## beat: a stroke, and his one turn before the next.
func _near_beat() -> void:
	if mode == RESTS:
		if time - began > rule("rest_s"):
			mode = WAITS
			_cycle = 0
			began = time - rule("beat_s")
		return
	if time - began < rule("beat_s"):
		return
	if _cycle > 0 and not _not_his() and _mine == 0 and (num("step") > 0 or _cycle > 2):
		_offend("late")
		return
	began = time
	_cycle += 1
	_mine = 0
	_clang(1.0)
	line("pause" if _not_his() else "stroke", {"n": count((_cycle - 1) % maxi(int(rule("rest", 99.0)), 1) + 1)})


func _not_his() -> bool:
	return _cycle > 0 and _cycle % int(rule("rest", 99.0)) == 0


func _turn_beat() -> void:
	if mode != WAITS or _cycle == 0:
		say("nothing_due")
	elif _not_his() or _mine > 0:
		_offend("wrong")
	else:
		_good("")
		_mine = 1


## echo: it rings, and he rings back; when his own rope has hung still for answer_s, it counts.
func _near_echo() -> void:
	match mode:
		RESTS:
			if time - began > rule("rest_s"):
				strokes = int(orders()[num("step")])
				rung = 0
				_mine = 0
				mode = RINGS
				began = time - rule("stroke_s")
		RINGS:
			if time - began >= rule("stroke_s"):
				began = time
				if rung < strokes:
					rung += 1
					_clang(2.0)
				else:
					mode = WAITS
					line("call", {"n": count(strokes)})
		WAITS:
			if _mine == 0:
				if time - began > rule("wait_s") * 1.5:
					_offend("late")
			elif time - _last > rule("answer_s"):
				if _mine != strokes + int(rule("add", 0.0)):
					_offend("wrong")
					return
				_good("did_up")
				if num("up") == 0:
					mode = RESTS
					began = time


func _ring_back() -> void:
	if mode != WAITS:
		say("nothing_due")
		return
	_mine += 1
	_last = time
	rung = _mine
	_clang(-2.0)
	line("mine", {"n": count(_mine)})


## draw: the farther he goes from the shaft the higher it hangs; at each of `orders` (shares of the way) the bell rings, and he stands, or runs.
func _near_draw(dt: float, p: Vector3) -> void:
	var run := String(tale_row().get("on_bell", "stand")) == "run"
	if mode == RESTS:
		mode = WAITS
		_last = time
	if flat(p, mid_) > flat(_goal, mid_) * 1.5 + 6.0:
		mode = QUIET
		say("left")
		return
	var at_bell := num("step") < steps()
	if mode == WAITS:
		if run and legs() > 0.5 or drawn(p) <= 0.0:
			_last = time
		if at_bell and drawn(p) >= float(orders()[num("step")]):
			mode = RINGS
			began = time
			_next = 0.0
			_ran = 0.0
			line("bell")
		elif not at_bell and drawn(p) >= 1.0:
			_arrive()
		elif run and time - _last > rule("stand_s", 2.5):
			_offend("late")
		elif not run and legs() > rule("loud_mps", 4.2):
			_offend("wrong")
		return
	if time - _next > 0.7:
		_next = time
		_clang(1.0)
	var over := time - began
	if run:
		_ran += dt if legs() > rule("loud_mps", 4.2) else 0.0
		if _ran < rule("ran_s", 0.8):
			if over > rule("bell_s"):
				_offend("wrong")
			return
	else:
		if over > rule("grace_s", 0.9) and legs() > 0.5:
			_offend("wrong")
			return
		if over < rule("bell_s"):
			return
	put("step", num("step") + 1)
	mode = WAITS
	_last = time
	line("did_up")


## weigh: a large one or a small one; level is right, and heavier than that turns it out.
func _stone(key: String) -> void:
	if mode != WAITS:
		say("nothing_due")
		return
	_mine += int(rule(key + "_w"))
	sound("stone_drop_%d" % (1 + _mine % 3), mid_ + Vector3(0.0, 0.6, 0.0), 0.0)
	var left := int(orders()[num("step")]) - _mine
	if left < 0:
		_offend("wrong")
	elif left == 0:
		_good("did_up")
	else:
		line("far" if left >= int(rule("big_w")) else "near")
	_basket()
