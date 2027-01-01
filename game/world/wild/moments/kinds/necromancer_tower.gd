extends PlaceMoment
## The necromancer's tower: literally. At its foot stands a servant of bone, in an apron, who has waited eighty years to be told something. He
## tells it up to eight things, one after another, and then it does them, exactly so. It understands six: go on until something stops you, turn to
## the left, turn to the right, take up what is before you, set it down before you, bow. What is not said it does not do.
## Kept: `met`, `orders` (the list, a digit for each, the first one foremost), `fails`, `won` (it is done, and he has still to say what is to come of it).

const Room := preload("res://world/wild/moments/moment_room.gd")
const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const Board := preload("res://world/wild/moments/moment_board.gd")
const SIZE := 1.2
const HALF := 3
const MOST := 8
const NOWHERE := Vector2i(99, 99)          # what it has in its hands lies nowhere
const WAYS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]      # a turn to the left is the next of them
const HOME := Vector2i(0, 3)
const HIP := 0.92

enum {GO = 1, LEFT, RIGHT, TAKE, SET, BOW}
enum {WAITS, WORKS, STANDS, WON}

var mode := WAITS
var board: Board = null
var stones: Array[Vector2i] = []           # fields where something stands
var goal := Vector2i.ZERO                  # the table, the letter box, the flower
var now: Array = []                        # [where it stands, which way, does it hold the thing, where the thing lies]
var todo: Array[int] = []
var _was: Array = []
var _t := 0.0
var _long := 0.0
var _floor := INF
var _tell := Vector3.ZERO
var _step := 0.0
var _noted := false
var _bowed := false                        # before the flower, with empty hands


func ready() -> void:
	if board == null or _floor != floor_y:                 # (its ground has come)
		_floor = floor_y
		board = Board.new(self, Room.beside(self, SIZE * (float(HALF) + 1.0)), SIZE, HALF)
		for x in range(-HALF, HALF + 1):                   # before anything stands on them
			for y in range(-HALF, HALF + 1):
				board.at(Vector2i(x, y))
		_tell = _spot_at(0.75, float(HALF) + 1.0)
	stones.clear()
	for r: Array in tale_row().get("stones", doc["stones"]):
		stones.append(Vector2i(int(r[0]), int(r[1])))
	var g: Array = tale_row().get("goal", doc["goal"])
	goal = Vector2i(int(g[0]), int(g[1]))
	now = _start()
	todo.clear()
	mode = WAITS
	if num("won") != 0 or ended() != 0:
		mode = WON
		for o: int in (orders() if num("won") != 0 else way_to_it()):
			now = act(now, o, stones)
			if bows() and _done_by(now, o):
				break
	_lay()


func _spot_at(x: float, y: float) -> Vector3:
	var q := PoiBody.turn(Vector2(x, y) * SIZE, board.yaw)
	return foot(board.mid + Vector3(q.x, 0.0, q.y))


func _start() -> Array:
	var t: Array = tale_row().get("thing", doc["thing"])
	var it := Vector2i(int(t[0]), int(t[1])) if not t.is_empty() else NOWHERE
	return [HOME, 2, it == NOWHERE, it]


func bows() -> bool:                                       # the tale in which it is to bow, and not to bring anything
	return int(rule("bows")) == 1


func orders() -> Array[int]:
	var out: Array[int] = []
	var n := num("orders")
	while n > 0:
		out.push_front(n % 10)
		n /= 10
	return out


func _keep(l: Array[int]) -> void:
	var n := 0
	for o in l:
		n = n * 10 + o
	put("orders", n)


# ------------------------------------------------------------------ the rule

static func _on(f: Vector2i) -> bool:
	return maxi(absi(f.x), absi(f.y)) <= HALF


static func ahead(s: Array) -> Vector2i:
	return (s[0] as Vector2i) + WAYS[int(s[1])]


## What is so after one order: the same as before where there is nothing to be done.
static func act(s: Array, order: int, blocks: Array[Vector2i]) -> Array:
	var p: Vector2i = s[0]
	var d := int(s[1])
	var holds: bool = s[2]
	var it: Vector2i = s[3]
	match order:
		GO:
			while _on(p + WAYS[d]) and not blocks.has(p + WAYS[d]) and p + WAYS[d] != it:
				p += WAYS[d]
		LEFT:
			d = posmod(d + 1, 4)
		RIGHT:
			d = posmod(d - 1, 4)
		TAKE:
			if not holds and ahead(s) == it:
				holds = true
				it = NOWHERE
		SET:
			if holds and _on(ahead(s)):
				holds = false
				it = ahead(s)
	return [p, d, holds, it]


func _done_by(s: Array, order: int) -> bool:
	if bows():
		return order == BOW and ahead(s) == goal and not bool(s[2]) and (s[3] as Vector2i) != goal
	return (s[3] as Vector2i) == goal


## The shortest list that does it, from the start.
func way_to_it() -> Array:
	return find(_start(), stones, goal, bows())


static func find(from: Array, blocks: Array[Vector2i], to: Vector2i, by_bow: bool) -> Array:
	return Board.search(from + [0], [GO, LEFT, RIGHT, TAKE, SET, BOW], func(s: Array, o: int) -> Variant:
		if by_bow and o == SET and ahead(s) == to:
			return null
		var n := act(s, o, blocks) + [o if o == BOW else 0]
		return n if n != s else null, func(s: Array) -> bool:
			return (int(s[4]) == BOW and ahead(s) == to and not bool(s[2])) if by_bow else (s[3] as Vector2i) == to, MOST)


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	var pave: Array[Transform3D] = []
	var pale: Array[Transform3D] = []                      # every other field, so that one sees along which row it goes
	for x in range(-HALF, HALF + 1):
		for y in range(-HALF, HALF + 1):
			var odd := draw01("pave%d,%d" % [x, y], false)
			(pave if (x + y) % 2 == 0 else pale).append(Transform3D(Basis(Vector3.UP, board.yaw + PI * 0.5 * float(int(odd * 4.0))) * Basis(Vector3.RIGHT, (odd - 0.5) * 0.02), board.at(Vector2i(x, y)) + Vector3(0.0, 0.02 * odd, 0.0)))
	many("pave", pave, Vector2(0.62, 0.62), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "pave", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "tone": 0.9, "draw": _draw_pave}), 0, true)
	many("pale", pale, Vector2(0.62, 0.62), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "pave", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "tone": 1.7, "draw": _draw_pave}), 1, true)
	var names: Array = tale_row().get("looks", doc["looks"])
	for i in stones.size():
		var what := String(names[i])
		var high: float = {"table": 0.8, "desk": 1.05, "box": 1.3, "barrel": 0.9, "crates": 1.1, "books": 0.7, "flower": 0.3, "trough": 0.55}.get(what, 0.8)      # theme-lint: ok (the name of a thing in this moment)
		var stops := [[Vector3(0.0, high * 0.5, 0.0), Vector3(0.7, high, 0.7) if what != "box" else Vector3(0.3, high, 0.3), Basis.IDENTITY]]
		carved("stand%d" % i, board.at(stones[i]) + Vector3(0.0, 0.05, 0.0), board.yaw + (PI if what in ["desk"] else 0.0), Vector2(0.6, 0.6), 1.7, func(c: PoiCanvas) -> void:
			Kit.role(c, "red", "redpaint")
			PoiFine.put(c, what, Vector3.ZERO, Basis.IDENTITY, {"what": what, "stops": stops, "draw": _draw_stand}), what != "flower", hash(what))
	var thing := String(rule_word("holds"))
	carved("thing", Vector3.ZERO, 0.0, Vector2(0.4, 0.4), 0.6, func(c: PoiCanvas) -> void:
		PoiFine.put(c, thing, Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": {"lamp": _draw_lamp, "letter": _draw_letter, "tray": _draw_tray}[thing]}), false, hash(thing))      # theme-lint: ok (the name of a thing in this moment)
	var free: bool = ended() != 0 and String(end_row()["id"]) == "free"
	var wall := _spot_at(-float(HALF) - 1.15, 0.6)
	carved("wall", wall, board.yaw + PI * 0.5, Vector2(1.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "wall", Vector3.ZERO, Basis.IDENTITY, {"stops": [[Vector3(0.0, 0.22, 0.0), Vector3(2.5, 0.45, 0.42), Basis.IDENTITY]], "draw": _draw_wall}), true)
	carved("body", board.at(HOME), 0.0, Vector2(0.5, 0.5), 1.2, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "servant", Vector3(0.0, 0.1, 0.0), Basis.IDENTITY, {"solid": false, "rests": free, "draw": _draw_servant}), false, int(free))
	for i in 2:
		var side := float(i) * 2.0 - 1.0
		carved("leg%d" % i, board.at(HOME), 0.0, Vector2(0.5, 0.7), 1.2, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "leg", Vector3(0.0, 1.0, 0.0), Basis.IDENTITY, {"solid": false, "side": side, "bent": free, "draw": _draw_leg}), false, int(free))
	if free:
		var seat := wall + Vector3(0.0, 0.5 - HIP + 0.06, 0.0)
		_pose(seat, board.yaw + PI * 0.5, 0.06, 0.0)
		carved("poppy", seat + Vector3(0.0, 1.0, 0.0) + _dir(board.yaw + PI * 0.5) * 0.3, board.yaw + PI * 0.5, Vector2(0.3, 0.3), 0.8, func(c: PoiCanvas) -> void:
			Kit.role(c, "red", "redpaint")
			PoiFine.put(c, "poppy", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_poppy}))
		_set_thing(now, 1.0)
	else:
		gone("poppy")
		_stand_as(now)


func rule_word(key: String) -> String:
	return String(tale_row().get(key, doc.get(key, "")))


static func _dir(y: float) -> Vector3:
	return Vector3(sin(y), 0.0, cos(y))


func _stand_as(s: Array) -> void:
	_pose(board.at(s[0]) + Vector3(0.0, 0.05, 0.0), board.way_yaw(WAYS[int(s[1])]), 0.0, 0.0)
	_set_thing(s, 1.0)


## Its feet, the way it looks, how far it bends, how far its legs are apart.
func _pose(p: Vector3, turned: float, bend: float, stride: float) -> void:
	var flat_ := Basis(Vector3.UP, turned)
	var hip := p + Vector3(0.0, HIP, 0.0)
	var up := flat_ * Basis(Vector3.RIGHT, bend)
	get_thing("body").global_transform = Transform3D(up, hip - up.y * 0.1)
	for i in 2:
		var swung := flat_ * Basis(Vector3.RIGHT, stride * (float(i) * 2.0 - 1.0))
		get_thing("leg%d" % i).global_transform = Transform3D(swung, hip - swung.y * 1.0)


## The thing in its hands, or where it lies.
func _set_thing(s: Array, _k: float) -> void:
	var n := get_thing("thing")
	var at_ := Vector3.ZERO
	var turned := board.yaw
	if bool(s[2]):
		var b := get_thing("body").global_transform
		at_ = b.origin + b.basis * Vector3(0.0, 0.36, 0.36)
		turned = atan2(b.basis.z.x, b.basis.z.z)
	else:
		var f: Vector2i = s[3]
		if f == NOWHERE:
			return
		at_ = board.at(f) + Vector3(0.0, 0.06 + _top(f), 0.0)
	n.global_transform = Transform3D(Basis(Vector3.UP, turned), at_)
	if rule_word("holds") == "lamp":
		lamp("shine", at_ + Vector3(0.0, 0.4, 0.0), "lamp", 1.3, 5.0)


## How high one sets a thing down on whatever stands on that field.
func _top(f: Vector2i) -> float:
	var i := stones.find(f)
	if i < 0:
		return 0.0
	return {"table": 0.76, "desk": 0.92, "box": 0.98, "barrel": 0.86, "crates": 0.92, "books": 0.52, "trough": 0.42}.get(String((tale_row().get("looks", doc["looks"]) as Array)[i]), 0.1)      # theme-lint: ok (the name of a thing in this moment)


## Old paving, six bricks to a field, laid as somebody was told to.
static func _draw_pave(f: PoiFine, more: Dictionary) -> void:
	for q in 2:
		for k in 3:
			var at_ := Vector3(-0.29 + 0.58 * float(q), 0.0, -0.385 + 0.385 * float(k))
			f.box(at_, Vector3(0.55, 0.12, 0.355), "stone2", float(more["tone"]) * f.rr(0.9, 1.15), Basis(Vector3.UP, f.rr(-0.03, 0.03)), 0.94)


static func _draw_lamp(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.115, 0.03), Vector2(0.05, 0.05), Vector2(0.06, 0.1), Vector2(0.075, 0.12), Vector2(0.03, 0.14)]), 14, "gold", 1.0)      # theme-lint: ok (a palette role of PoiStyle)
	f.lathe(PackedVector2Array([Vector2(0.05, 0.14), Vector2(0.075, 0.2), Vector2(0.06, 0.28), Vector2(0.04, 0.34), Vector2(0.0, 0.35)]), 12, "lamp", 1.2)
	f.pole(Vector3(0.1, 0.09, 0.0), Vector3(0.13, 0.03, 0.0), 0.012, 0.012, "gold", 0.9, 5)      # theme-lint: ok (a palette role of PoiStyle)


static func _draw_letter(f: PoiFine, _more: Dictionary) -> void:
	f.box(Vector3(0.0, 0.02, 0.0), Vector3(0.3, 0.02, 0.2), "canvas", 1.35)
	for s: float in [-1.0, 1.0]:
		f.box(Vector3(0.07 * s, 0.032, 0.045), Vector3(0.165, 0.004, 0.012), "canvas", 0.7, Basis(Vector3.UP, 0.55 * s))
	f.lathe(PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.034, 0.03), Vector2(0.03, 0.045), Vector2(0.0, 0.046)]), 10, "blood", 1.3)


static func _draw_tray(f: PoiFine, _more: Dictionary) -> void:
	f.box(Vector3(0.0, 0.015, 0.0), Vector3(0.46, 0.02, 0.3), "timber", 1.1)
	for s: float in [-1.0, 1.0]:
		f.box(Vector3(0.23 * s, 0.035, 0.0), Vector3(0.02, 0.05, 0.3), "timber", 0.9)
		f.box(Vector3(0.0, 0.035, 0.15 * s), Vector3(0.46, 0.05, 0.02), "timber", 0.9)
	for q in 3:
		var at_ := Transform3D(Basis(Vector3.UP, float(q)), Vector3(-0.13 + 0.13 * float(q), 0.025, 0.05 * float(q % 2) - 0.03))
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.05, 0.06), Vector2(0.052, 0.1), Vector2(0.044, 0.1), Vector2(0.03, 0.03), Vector2(0.0, 0.03)]), 12, "bone", 1.2, 1.0, at_)
		f.pole(at_ * Vector3(0.05, 0.085, 0.0), at_ * Vector3(0.08, 0.05, 0.0), 0.008, 0.008, "bone", 1.1, 4)
		f.pole(at_ * Vector3(0.08, 0.05, 0.0), at_ * Vector3(0.043, 0.03, 0.0), 0.008, 0.008, "bone", 1.1, 4)


static func _draw_stand(f: PoiFine, more: Dictionary) -> void:
	match String(more["what"]):
		"table":                                           # laid for one, for eighty years
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					f.pole(Vector3(0.36 * x, 0.0, 0.3 * z), Vector3(0.34 * x, 0.72, 0.28 * z), 0.03, 0.045, "timber", 0.9, 8)
			f.box(Vector3(0.0, 0.735, 0.0), Vector3(0.94, 0.045, 0.8), "plank", 0.9)
			f.cloth(28, 6, func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var k := pow(pow(absf(cos(a)), 8.0) + pow(absf(sin(a)), 8.0), -1.0 / 8.0)
				var w := (1.0 + 0.045 * sin(a * 11.0) * v)
				return Vector3(cos(a) * k * 0.485 * w, 0.765 - v * (0.26 + 0.07 * sin(a * 3.0)), sin(a) * k * 0.415 * w), func(_u: float, v: float) -> String: return "cloth" if v > 0.82 else "canvas")
			f.box(Vector3(0.0, 0.765, 0.0), Vector3(0.95, 0.012, 0.81), "canvas", 1.15)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.775), Vector2(0.08, 0.775), Vector2(0.13, 0.795), Vector2(0.125, 0.8), Vector2(0.07, 0.782), Vector2(0.0, 0.782)]), 18, "bone", 1.25, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.22)))
			for s: float in [-1.0, 1.0]:
				f.box(Vector3(0.18 * s, 0.776, 0.22), Vector3(0.016, 0.006, 0.17), "iron", 1.4)      # theme-lint: ok (a palette role)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.772), Vector2(0.035, 0.772), Vector2(0.008, 0.785), Vector2(0.008, 0.85), Vector2(0.045, 0.89), Vector2(0.04, 0.95)]), 12, "gold", 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.3, 0.0, 0.0)))      # theme-lint: ok (a palette role of PoiStyle)
		"desk":                                            # one writes at it standing
			for x: float in [-1.0, 1.0]:
				f.box(Vector3(0.34 * x, 0.42, 0.0), Vector3(0.06, 0.84, 0.5), "timber", 0.9, Basis.IDENTITY, 0.9)
			f.box(Vector3(0.0, 0.2, 0.0), Vector3(0.66, 0.05, 0.34), "timber", 0.8)
			f.box(Vector3(0.0, 0.88, 0.0), Vector3(0.86, 0.05, 0.62), "plank", 1.0)
			f.box(Vector3(0.0, 0.95, 0.27), Vector3(0.8, 0.1, 0.05), "plank", 0.8)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.9), Vector2(0.045, 0.9), Vector2(0.045, 0.95), Vector2(0.02, 0.97), Vector2(0.02, 0.98)]), 10, "dark", 1.2, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.32, 0.0, 0.1)))
			f.pole(Vector3(0.32, 0.95, 0.1), Vector3(0.4, 1.22, 0.16), 0.006, 0.016, "feather", 1.3, 4)
		"box":                                             # on its post, a slot, and a little roof for the letters' sake
			f.pole(Vector3(0.0, -0.1, 0.0), Vector3(0.0, 0.9, 0.0), 0.05, 0.045, "timber", 0.85, 8)
			f.box(Vector3(0.0, 1.08, 0.0), Vector3(0.36, 0.4, 0.28), "door", 1.1)
			f.box(Vector3(-0.18, 1.18, 0.0), Vector3(0.012, 0.035, 0.2), "dark", 0.7)
			f.box(Vector3(0.0, 1.18, 0.142), Vector3(0.24, 0.035, 0.012), "dark", 0.7)
			f.box(Vector3(0.0, 1.03, 0.143), Vector3(0.14, 0.1, 0.008), "canvas", 1.2)
			for s: float in [-1.0, 1.0]:
				f.box(Vector3(0.11 * s, 1.34, 0.0), Vector3(0.27, 0.03, 0.4), "roof", 1.0, Basis(Vector3.BACK, -0.6 * s))
		"barrel":
			f._barrel({"h": 0.86, "r": 0.33})
		"crates":
			f.box(Vector3(0.0, 0.25, 0.0), Vector3(0.74, 0.5, 0.66), "plank", 0.9, Basis(Vector3.UP, 0.12), 0.99)
			f.box(Vector3(0.05, 0.71, 0.02), Vector3(0.52, 0.42, 0.5), "plank", 1.1, Basis(Vector3.UP, -0.3), 0.99)
			for s: float in [-1.0, 1.0]:
				for y: float in [0.06, 0.44]:
					f.box(Basis(Vector3.UP, 0.12) * Vector3(0.0, y, 0.34 * s), Vector3(0.77, 0.07, 0.03), "timber", 0.8, Basis(Vector3.UP, 0.12))
				f.box(Vector3(0.05, 0.71, 0.02) + Basis(Vector3.UP, -0.3) * Vector3(0.0, 0.0, 0.26 * s), Vector3(0.6, 0.06, 0.02), "timber", 0.8, Basis(Vector3.UP, -0.3) * Basis(Vector3.BACK, 0.65))
		"books":                                           # he was going to come back for them      # theme-lint: ok (the name of a thing in this moment)
			var y := 0.0
			for q in 7:
				var thick := f.rr(0.05, 0.1)
				var turn := Basis(Vector3.UP, f.rr(-0.5, 0.5))
				var wide := f.rr(0.34, 0.5)
				var role: String = ["hide", "cloth", "door"][q % 3]
				f.box(Vector3(0.0, y + 0.006, 0.0), Vector3(wide, 0.012, wide * 1.3), role, 0.9, turn)
				f.box(Vector3(0.0, y + thick * 0.5, 0.0), Vector3(wide * 0.94, thick - 0.02, wide * 1.24), "canvas", 1.1, turn)
				f.box(Vector3(0.0, y + thick - 0.006, 0.0), Vector3(wide, 0.012, wide * 1.3), role, 1.05, turn)
				f.box(turn * Vector3(-wide * 0.5, 0.0, 0.0) + Vector3(0.0, y + thick * 0.5, 0.0), Vector3(0.014, thick, wide * 1.3), role, 1.0, turn)
				y += thick
		"trough":
			f.box(Vector3(0.0, 0.08, 0.0), Vector3(0.94, 0.16, 0.6), "stone", 0.8)
			for s: float in [-1.0, 1.0]:
				f.box(Vector3(0.0, 0.28, 0.27 * s), Vector3(0.96, 0.32, 0.1), "stone", 1.0)
				f.box(Vector3(0.43 * s, 0.28, 0.0), Vector3(0.1, 0.32, 0.48), "stone", 0.9)
			f.box(Vector3(0.0, 0.36, 0.0), Vector3(0.78, 0.01, 0.46), "water", 1.0)
		"flower":                                          # somebody once put a ring of pebbles round it
			for q in 11:
				var a := TAU * float(q) / 11.0
				f.box(Vector3(cos(a) * 0.34, 0.03, sin(a) * 0.34), Vector3(0.14, 0.1, 0.1), "bone", f.rr(0.8, 1.15), Basis(Vector3.UP, -a + 1.2), 0.6)
			f.lathe(PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.2, 0.05), Vector2(0.0, 0.07)]), 12, "soil", 0.9)
			for q in 7:
				var a := TAU * float(q) / 7.0
				f.pole(Vector3(0.0, 0.05, 0.0), Vector3(cos(a) * 0.17, 0.2, sin(a) * 0.17), 0.012, 0.022, "moss", f.rr(0.9, 1.2), 4)
				f.pole(Vector3(cos(a) * 0.17, 0.2, sin(a) * 0.17), Vector3(cos(a) * 0.27, 0.15, sin(a) * 0.27), 0.022, 0.003, "moss", 1.15, 4)
			_poppy_at(f, Vector3(0.0, 0.05, 0.0), 0.62)


static func _draw_poppy(f: PoiFine, _more: Dictionary) -> void:
	_poppy_at(f, Vector3.ZERO, 0.38)


static func _poppy_at(f: PoiFine, p: Vector3, high: float) -> void:
	f.pole(p, p + Vector3(0.03, high, 0.02), 0.009, 0.007, "moss", 1.1, 5)
	var top := p + Vector3(0.03, high, 0.02)
	for q in 2:                                            # four leaves, two within two
		f.lathe(PackedVector2Array([Vector2(0.01, 0.0), Vector2(0.07, 0.015), Vector2(0.115 - 0.02 * float(q), 0.06), Vector2(0.125 - 0.025 * float(q), 0.11), Vector2(0.11 - 0.025 * float(q), 0.108), Vector2(0.06, 0.03), Vector2(0.0, 0.02)]), 12, "red", 2.1 + 0.6 * float(q),
			0.72, Transform3D(Basis(Vector3.UP, PI * 0.5 * float(q) + 0.4), top), func(u: float, v: float) -> float: return 1.0 - 0.3 * v * absf(sin(u * TAU)))
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.01), Vector2(0.02, 0.035), Vector2(0.0, 0.04)]), 8, "dark", 1.0, 1.0, Transform3D(Basis.IDENTITY, top))


static func _draw_wall(f: PoiFine, _more: Dictionary) -> void:
	for y in 2:
		for q in 5:
			f.box(Vector3(-1.0 + 0.5 * float(q) + 0.12 * float(y), 0.1 + 0.2 * float(y), 0.0), Vector3(0.47, 0.19, 0.42), "stone", f.rr(0.75, 1.05), Basis(Vector3.UP, f.rr(-0.04, 0.04)), 0.96)
	f.box(Vector3(0.0, 0.45, 0.0), Vector3(2.65, 0.1, 0.5), "stone", 1.1, Basis.IDENTITY, 0.97)


## All of it above the hips, which are at the origin: of bone, brushed, in an apron, its hands held out as for a tray, a feather duster in its apron string.
static func _draw_servant(f: PoiFine, more: Dictionary) -> void:
	var rests := bool(more["rests"])
	f.lathe(PackedVector2Array([Vector2(0.05, -0.06), Vector2(0.12, 0.0), Vector2(0.15, 0.07), Vector2(0.12, 0.08), Vector2(0.07, 0.02)]), 12, "bone", 0.95, 0.6)
	for q in 8:                                            # its back, knuckle by knuckle
		f.box(Vector3(0.0, 0.07 + 0.06 * float(q), -0.03 - 0.02 * sin(float(q) * 0.45)), Vector3(0.05, 0.045, 0.06), "bone", 0.95 + 0.1 * float(q % 2), Basis.IDENTITY, 0.8)
	for q in 6:
		var y := 0.24 + 0.048 * float(q)
		var w := 0.105 + 0.055 * sin(0.7 + float(q) * 0.42)
		for s: float in [-1.0, 1.0]:
			var a := Vector3(0.02 * s, y + 0.02, -0.06)
			var b := Vector3(w * s, y + 0.01, -0.035)
			var c := Vector3(w * 0.96 * s, y - 0.02, 0.05)
			var d := Vector3(0.02 * s, y - 0.035, 0.1)
			f.pole(a, b, 0.011, 0.012, "bone", 1.0, 5)
			f.pole(b, c, 0.012, 0.012, "bone", 1.05, 5)
			f.pole(c, d, 0.012, 0.009, "bone", 1.1, 5)
	f.box(Vector3(0.0, 0.37, 0.105), Vector3(0.035, 0.26, 0.016), "bone", 1.1)
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(0.0, 0.53, 0.08), Vector3(0.19 * s, 0.54, -0.01), 0.012, 0.014, "bone", 1.1, 5)
		var shoulder := Vector3(0.195 * s, 0.53, -0.01)
		var elbow := Vector3(0.235 * s, 0.25, -0.01)
		var hand := Vector3(0.17 * s, 0.34, 0.27) if not rests else Vector3(0.06 * s, 0.14, 0.24)
		f.lathe(PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.03, -0.01), Vector2(0.03, 0.015), Vector2(0.0, 0.032)]), 8, "bone", 1.1, 1.0, Transform3D(Basis.IDENTITY, shoulder))
		f.pole(shoulder, elbow, 0.018, 0.016, "bone", 1.0, 7)
		f.pole(elbow + Vector3(0.012 * s, 0.0, 0.0), hand + Vector3(0.012 * s, 0.0, 0.0), 0.013, 0.01, "bone", 1.05, 5)
		f.pole(elbow - Vector3(0.012 * s, 0.0, 0.0), hand - Vector3(0.012 * s, 0.0, 0.0), 0.011, 0.01, "bone", 0.95, 5)
		for q in 4:                                        # fingers
			var root := hand + Vector3((float(q) - 1.5) * 0.017, 0.0, 0.02)
			f.pole(root, root + Vector3(0.0, 0.008, 0.055), 0.008, 0.007, "bone", 1.1, 4)
			f.pole(root + Vector3(0.0, 0.008, 0.055), root + Vector3(0.0, 0.03, 0.075), 0.007, 0.005, "bone", 1.1, 4)
	f.pole(Vector3(0.0, 0.53, -0.03), Vector3(0.0, 0.65, 0.0), 0.026, 0.024, "bone", 0.95, 7)
	var had := f.t
	f.t = had * Transform3D((Basis(Vector3.RIGHT, 0.05 if not rests else 0.22) * Basis(Vector3.BACK, 0.0 if not rests else 0.12)).scaled_local(Vector3.ONE * 1.32), Vector3(0.0, 0.62, 0.0))
	f._skull({})
	f.t = had
	var hem := 0.34 if rests else 0.0
	f.cloth(10, 12, func(u: float, v: float) -> Vector3:      # the apron, starched once
		var x := (u - 0.5) * (0.24 + 0.24 * smoothstep(0.2, 0.5, v))
		var y := 0.42 - v * 0.82
		var out := 0.135 + 0.02 * sin(u * 15.0) * v - x * x * 0.9
		if rests and v > 0.5:                              # over its knees
			return Vector3(x, 0.06 - 0.25 * maxf(v - 0.85, 0.0), out + (v - 0.5) * hem * 2.4)
		return Vector3(x, y, out), func(_u: float, v: float) -> String: return "canvas" if v < 0.9 else "cloth")
	f.lathe(PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.148, 0.012), Vector2(0.14, 0.026)]), 16, "canvas", 1.1, 0.85)
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(0.1 * s, 0.41, 0.125), Vector3(0.05 * s, 0.57, -0.01), 0.008, 0.008, "canvas", 1.1, 4)
		f.cloth(4, 2, func(u: float, v: float) -> Vector3: return Vector3((0.01 + 0.14 * u) * s, 0.02 + (v - 0.5) * 0.09 * sin(PI * clampf(u, 0.15, 0.9)), -0.14 - 0.02 * sin(u * 3.0)), func(_u: float, _v: float) -> String: return "canvas")
	var stuck := Transform3D(Basis(Vector3.BACK, -0.45) * Basis(Vector3.RIGHT, -0.2), Vector3(0.13, -0.08, -0.1))
	f.pole(stuck * Vector3.ZERO, stuck * Vector3(0.0, 0.3, 0.0), 0.011, 0.011, "timber", 1.1, 6)
	for q in 16:
		var a := TAU * float(q) * 0.382
		var r := 0.03 + 0.05 * float(q % 4) / 3.0
		f.pole(stuck * Vector3(0.0, 0.27, 0.0), stuck * Vector3(cos(a) * r, 0.44 + 0.03 * float(q % 3), sin(a) * r), 0.008, 0.02, "feather", f.rr(1.0, 1.9), 4)


## From the hip at the origin down; `bent` as it sits.
static func _draw_leg(f: PoiFine, more: Dictionary) -> void:
	var s := float(more["side"])
	var hip := Vector3(0.085 * s, 0.0, 0.0)
	var knee := Vector3(0.095 * s, 0.0, 0.42) if bool(more["bent"]) else Vector3(0.09 * s, -0.43, 0.02)
	var heel := Vector3(0.1 * s, -0.43, 0.46) if bool(more["bent"]) else Vector3(0.09 * s, -0.84, 0.0)
	f.pole(hip, knee, 0.024, 0.02, "bone", 1.0, 7)
	f.lathe(PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.03, -0.015), Vector2(0.03, 0.02), Vector2(0.0, 0.03)]), 8, "bone", 1.1, 1.0, Transform3D(Basis.IDENTITY, knee))
	f.pole(knee, heel, 0.02, 0.015, "bone", 1.05, 6)
	f.pole(knee + Vector3(0.028 * s, -0.03, 0.0), heel + Vector3(0.022 * s, 0.02, 0.0), 0.008, 0.008, "bone", 0.95, 4)
	f.box(heel + Vector3(0.0, -0.03, 0.0), Vector3(0.05, 0.06, 0.08), "bone", 1.0, Basis.IDENTITY, 0.8)
	for q in 4:
		f.pole(heel + Vector3((float(q) - 1.5) * 0.019, -0.035, 0.03), heel + Vector3((float(q) - 1.5) * 0.026, -0.055, 0.17), 0.012, 0.008, "bone", 1.05, 4)


# ------------------------------------------------------------------ he tells it

func spots() -> Array:
	if ended() != 0 or mode == WORKS:
		return []
	if mode == WON:
		return [{"key": "say", "at": _tell, "text": word("say_it")}]
	return [{"key": "tell", "at": _tell, "text": word("look" if num("met") == 0 else ("tell" if mode == WAITS else "send_back"))}]


func use(key: String) -> void:
	if key == "say":
		_offer()
		return
	if mode == STANDS:
		now = _start()
		mode = WAITS
		_stand_as(now)
		sound("pl_bone_fall_1", board.at(HOME), -6.0)
	if num("met") == 0:
		put("met", 1)
		ask(word("met_title"), word("met_text"), [{"id": "tell", "text": word("begin")}, {"id": "leave", "text": word("not_now")}])
	else:
		_card()


func _card() -> void:
	var l := orders()
	var text := word("so_far") if not l.is_empty() else word("nothing_yet")
	for i in l.size():
		text += "\n%d. %s." % [i + 1, word("does%d" % l[i])]
	if l.size() >= MOST:
		text += "\n" + word("full")
	var rows: Array = []
	for o in range(GO, BOW + 1):
		rows.append({"id": "o%d" % o, "text": word("order%d" % o), "enabled": l.size() < MOST})
	rows.append({"id": "now", "text": word("now"), "enabled": not l.is_empty()})
	rows.append({"id": "undo", "text": word("undo"), "enabled": not l.is_empty()})
	rows.append({"id": "anew", "text": word("anew"), "enabled": not l.is_empty()})
	if num("fails") >= int(rule("shown_from")):
		rows.append({"id": "asks", "text": word("asks")})
	ask(word("tell_title"), word("tell_text") + "\n" + text, rows)


func chose(id_: String) -> void:
	var l := orders()
	match id_:
		"done", "free":
			if mode == WON:
				end(id_)
			return
		"now":
			_begin(l)
			return
		"tell":
			pass
		"undo":
			l.pop_back()
		"anew":
			l.clear()
		"asks":
			l = _better(l)
		_:
			if id_.begins_with("o") and l.size() < MOST:
				l.append(int(id_.trim_prefix("o")))
	_keep(l)
	_card()


## What it would do itself: as much of his list as is right, and one more.
func _better(l: Array[int]) -> Array[int]:
	var best: Array = way_to_it()
	var out: Array[int] = []
	for i in best.size():
		out.append(int(best[i]))
		if i >= l.size() or l[i] != int(best[i]):
			break
	return out


func _offer() -> void:
	ask(word("won_title"), word("won_text"), [{"id": "done", "text": word("done")}, {"id": "free", "text": word("free")}])


# ------------------------------------------------------------------ it does it

func _begin(l: Array[int]) -> void:
	if l.is_empty():
		return
	todo = l
	now = _start()
	_was = now
	_t = 0.0
	_long = 0.0
	_noted = false
	_bowed = false
	mode = WORKS
	say("goes")


func near(dt: float, _p: Vector3) -> void:
	if mode != WORKS:
		return
	_t += dt
	if _t >= _long:
		if _over():
			return
		_next()
	_show(clampf(_t / maxf(_long, 0.01), 0.0, 1.0))


var _order := 0

func _over() -> bool:
	if _order != 0:
		_stand_as(now)
		if bows() and _done_by(now, _order):
			_bowed = true
	if not todo.is_empty() and not _bowed:
		return false
	_order = 0
	if _bowed or not bows() and _done_by(now, 0):
		mode = WON
		put("won", 1)
		cue("done", board.at(now[0]), 0.0)
		_offer()
	else:
		mode = STANDS
		put("fails", mini(num("fails") + 1, 99))
		say("rule" if num("fails") == 2 else ("shown" if num("fails") == int(rule("shown_from")) else ("with_it" if bool(now[2]) else ("elsewhere" if (now[3] as Vector2i) != (_start()[3] as Vector2i) else "without"))))
	return true


func _next() -> void:
	_order = todo.pop_front()
	_was = now
	now = act(_was, _order, stones)
	_t = 0.0
	var far := Vector2((now[0] as Vector2i) - (_was[0] as Vector2i)).length()
	_long = {GO: maxf(far * SIZE / rule("it_mps"), 0.5), LEFT: 0.5, RIGHT: 0.5, TAKE: 0.7, SET: 0.7, BOW: 1.5}.get(_order, 0.5)
	if _order in [TAKE, SET] and now[2] == _was[2] and not _noted:
		_noted = true
		say("takes_air" if _order == TAKE else "sets_air")
	if _order in [TAKE, SET]:
		sound("pl_bone_fall_2", board.at(now[0]), -8.0)


func _show(k: float) -> void:
	var p: Vector3 = board.at(_was[0]).lerp(board.at(now[0]), k)
	var turned := lerp_angle(board.way_yaw(WAYS[int(_was[1])]), board.way_yaw(WAYS[int(now[1])]), smoothstep(0.0, 1.0, k))
	var bend := 0.0
	var stride := 0.0
	if _order == GO and now[0] != _was[0]:
		var gone_m := flat(board.at(_was[0]), p)
		stride = 0.48 * sin(gone_m * 4.6)
		if int(gone_m * 1.464) != int(_step):
			_step = gone_m * 1.464
			sound("pe_step_stone_light_%d" % (1 + int(_step) % 4), p, -2.0)
	elif _order in [TAKE, SET]:
		bend = 0.75 * sin(PI * k)
	elif _order == BOW:
		bend = 1.05 * sin(PI * k)
	_pose(p + Vector3(0.0, 0.05 - absf(stride) * 0.09, 0.0), turned, bend, stride)
	_set_thing(_was if k < 0.5 else now, k)
