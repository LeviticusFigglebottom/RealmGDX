extends PlaceMoment
## The barrow: the lord's game. Beside the mound lies a board of seven by seven flat stones, and he is a piece on it. Whenever he goes to the
## next stone every raider slides one stone toward him, along the longer of its two distances; two never stand on one stone, the later one waits.
## Out is whoever comes to a stone of the rim. In the third tale it is the other way round: there he is to be caught, by the smallest.
## Kept: `met`, `lost` (how often he was taken), `won` (he has done it and has still to say how it ends).

const Room := preload("res://world/wild/moments/moment_room.gd")
const Board := preload("res://world/wild/moments/moment_board.gd")
const SIZE := 1.1
const HALF := 3
const SLIDE_S := 0.28

enum {QUIET, PLAYS, TAKEN}

var mode := QUIET
var board: Board = null
var king := Vector2i.ZERO
var men: Array[Vector2i] = []
var began := 0.0
var steps := 0
var _floor := INF
var _lit := Vector2i(99, 99)
var _said_wide := false


func ready() -> void:
	if board == null or _floor != floor_y:                 # (its ground has come)
		_floor = floor_y
		board = Board.new(self, Room.beside(self, SIZE * (float(HALF) + 0.9)), SIZE, HALF)
	mode = QUIET
	_lit = Vector2i(99, 99)
	_set_up()
	_lay()


func small() -> bool:                                       # the tale in which he is to be caught, by the first of them
	return int(rule("caught")) == 1


func lord_at() -> Vector3:
	var q := PoiBody.turn(Vector2(0.0, -(float(HALF) + 1.25) * SIZE), board.yaw)
	return foot(board.mid + Vector3(q.x, 0.0, q.y))


func _set_up() -> void:
	king = Vector2i.ZERO
	men.clear()
	for r: Array in tale_row().get("men", doc["men"]):
		men.append(Vector2i(int(r[0]), int(r[1])))
	steps = 0


# ------------------------------------------------------------------ the rule

## Where they all stand after he has gone to `k`.
static func after_step(k: Vector2i, them: Array[Vector2i]) -> Array[Vector2i]:
	var out := them.duplicate()
	for i in out.size():
		var d: Vector2i = k - out[i]
		if d == Vector2i.ZERO:
			continue
		var to: Vector2i = out[i] + (Vector2i(signi(d.x), 0) if absi(d.x) > absi(d.y) else Vector2i(0, signi(d.y)))
		if not out.has(to):
			out[i] = to
	return out


## A step of his: [where he is, where they are, 0 it goes on, 1 it is done as it should be, 2 he is taken]; null where he cannot go.
static func play(s: Array, way: Vector2i, to_be_caught: bool) -> Variant:
	if int(s[2]) != 0:
		return null
	var k: Vector2i = (s[0] as Vector2i) + way
	var them: Array[Vector2i] = s[1]
	if them.has(k):
		return null
	if maxi(absi(k.x), absi(k.y)) >= HALF:
		return [k, them, 2 if to_be_caught else 1]
	var now := after_step(k, them)
	var by := now.find(k)
	return [k, now, 0 if by < 0 else (1 if to_be_caught and by == 0 else 2)]


## The shortest way to the end from here.
func way_out_of_it() -> Array:
	return Board.search([king, men, 0], Board.WAYS, func(s: Array, w: Vector2i) -> Variant: return play(s, w, small()), func(s: Array) -> bool: return int(s[2]) == 1, 9)


# ------------------------------------------------------------------ what lies there

func _lay() -> void:
	var light: Array[Transform3D] = []
	var dark: Array[Transform3D] = []
	for x in range(-HALF, HALF + 1):
		for y in range(-HALF, HALF + 1):
			if x == 0 and y == 0:
				continue
			var f := Vector2i(x, y)
			var odd := draw01("flag%d,%d" % [x, y], false)          # no mason laid them with a line
			var b := Basis(Vector3.UP, board.yaw + PI * 0.5 * float(posmod(x * 3 + y * 5, 4)) + (odd - 0.5) * 0.07) * Basis(Vector3.RIGHT, (odd - 0.5) * 0.03)
			(light if (x + y) % 2 == 0 else dark).append(Transform3D(b, board.at(f) + Vector3(0.0, 0.03 * odd, 0.0)))
	many("light", light, Vector2(0.56, 0.56), 0.4, func(c: PoiCanvas) -> void: _draw_flag(c, 1.25, 0.07), 0, true)
	many("dark", dark, Vector2(0.56, 0.56), 0.4, func(c: PoiCanvas) -> void: _draw_flag(c, 0.72, 0.12), 1, true)
	carved("middle", board.at(Vector2i.ZERO), board.yaw, Vector2(0.6, 0.6), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "flag", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_middle}))
	if ended() != 0:                                         # as it stood at the end: he is out, or one has him
		men[0] = Vector2i(0, 1) if ended() == 2 or small() else Vector2i(2, -1)
	for i in men.size():
		_man(i)
	if ended() == 0:
		ghost("lord", tale_row().get("lord", doc["lord"]), lord_at(), StandIns.yaw_to(lord_at(), board.mid), "idle_look")
		lamp("shine", lord_at() + Vector3(0.0, 2.3, 0.0) + (board.mid - lord_at()).normalized() * 0.8, "crystal", 1.3, 8.0)
	else:
		carved("him", board.at(Vector2i(0, 0)), board.yaw, Vector2(0.4, 0.4), 1.2, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "king", Vector3(0.0, 0.1, 0.0), Basis.IDENTITY, {"draw": _draw_him}))      # theme-lint: ok (a form of PoiFine)


static func _draw_flag(c: PoiCanvas, tone: float, lost: float) -> void:
	PoiFine.put(c, "flag", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "tone": tone, "lost": lost, "draw": _draw_stone})


## A flat field stone, dressed a little: its corners are gone, and one of them more than the others.
static func _draw_stone(f: PoiFine, more: Dictionary) -> void:
	var tone := float(more["tone"])
	var rim := PackedVector2Array()
	for q in 4:
		var corner := Vector2(0.5, 0.5).rotated(PI * 0.5 * float(q))
		var back := Vector2(-1.0, 0.0).rotated(PI * 0.5 * float(q))
		var cut := float(more["lost"]) * (2.2 if q == 1 else 1.0)
		rim.append(corner + Vector2(-back.y, back.x) * cut)
		rim.append(corner + back * cut)
	var core := Vector3(0.0, -0.1, 0.0)
	for q in 8:
		var a := rim[q]
		var b := rim[(q + 1) % 8]
		var up: Array[Vector3] = [Vector3(a.x * 0.96, 0.07, a.y * 0.96), Vector3(b.x * 0.96, 0.07, b.y * 0.96), Vector3(a.x, 0.04, a.y), Vector3(b.x, 0.04, b.y), Vector3(a.x, -0.12, a.y), Vector3(b.x, -0.12, b.y)]
		_face(f, Vector3(0.0, 0.065, 0.0), up[0], up[1], core, tone)
		for s in 2:
			var k := tone * (1.15 if s == 0 else 0.6)
			_face(f, up[s * 2], up[s * 2 + 1], up[s * 2 + 2], core, k)
			_face(f, up[s * 2 + 1], up[s * 2 + 3], up[s * 2 + 2], core, k)


static func _face(f: PoiFine, a: Vector3, b: Vector3, c: Vector3, core: Vector3, tone: float) -> void:
	f.tri(a, b, c, core, f.shade("stone", a, tone), f.shade("stone", b, tone), f.shade("stone", c, tone), f._uv("stone"))


## The blue one: a round of chips let into it, ring within ring.
static func _draw_middle(f: PoiFine, _more: Dictionary) -> void:
	f.box(Vector3.ZERO, Vector3(1.0, 0.14, 1.0), "stone", 1.0, Basis.IDENTITY, 0.94)
	for r in 3:
		var n := 4 + r * 7
		for q in n:
			var a := TAU * (float(q) + 0.5 * float(r)) / float(n)
			f.box(Vector3(sin(a), 0.0, cos(a)) * (0.07 + 0.125 * float(r)) + Vector3(0.0, 0.07, 0.0), Vector3(0.085, 0.03, 0.095), "crystal", 0.42 + 0.1 * float((q * 5 + r) % 3), Basis(Vector3.UP, a), 0.9)


## One of the raiders: a turned stone, as high as his knee, with a brow and no face; the smallest is half as high, and of bone.
func _man(i: int) -> void:
	var little := small() and i == 0
	carved("man%d" % i, board.at(men[i]), board.yaw, Vector2(0.4, 0.4), 1.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "man", Vector3(0.0, 0.08, 0.0), Basis.IDENTITY, {"solid": false, "draw": _draw_little if little else _draw_man}), false, int(little))


static func _draw_man(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.25, 0.0), Vector2(0.27, 0.06), Vector2(0.21, 0.12), Vector2(0.17, 0.3), Vector2(0.19, 0.42), Vector2(0.13, 0.5),
		Vector2(0.16, 0.56), Vector2(0.15, 0.66), Vector2(0.08, 0.73), Vector2(0.0, 0.75)]), 16, "stone", 1.5)
	f.box(Vector3(0.0, 0.62, 0.13), Vector3(0.22, 0.035, 0.08), "stone", 0.8)


static func _draw_little(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.16, 0.04), Vector2(0.1, 0.1), Vector2(0.11, 0.2), Vector2(0.07, 0.25), Vector2(0.1, 0.31), Vector2(0.06, 0.39), Vector2(0.0, 0.4)]), 10, "bone", 1.05)


## And one that looks like him: a traveller's hat, a pack.
static func _draw_him(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.28, 0.06), Vector2(0.2, 0.13), Vector2(0.2, 0.5), Vector2(0.15, 0.6), Vector2(0.11, 0.64), Vector2(0.14, 0.72), Vector2(0.13, 0.82)]), 16, "bone", 0.8)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.82), Vector2(0.27, 0.82), Vector2(0.26, 0.85), Vector2(0.14, 0.87), Vector2(0.11, 0.98), Vector2(0.0, 1.0)]), 16, "bone", 0.62)
	f.box(Vector3(0.0, 0.42, -0.2), Vector3(0.26, 0.28, 0.16), "bone", 0.7)


# ------------------------------------------------------------------ he plays

func spots() -> Array:
	if ended() != 0:
		return []
	if num("won") != 0:
		return [{"key": "say", "at": _by_lord(), "text": word("say_it")}]
	return [{"key": "begin", "at": board.at(Vector2i.ZERO), "text": word("begin" if num("met") != 0 else "look"), "reach": 0.9}] if mode == QUIET else []


func _by_lord() -> Vector3:
	return foot(lord_at() + (board.mid - lord_at()).normalized() * 1.3)


func use(key: String) -> void:
	if key == "say":
		_offer()
	elif num("met") == 0:
		put("met", 1)
		ask(word("met_title"), word("met_text"), [{"id": "play", "text": word("play")}, {"id": "leave", "text": word("not_now")}])
	else:
		_begin()


func chose(id_: String) -> void:
	match id_:
		"play":
			_begin()
		"one", "other":
			end(id_)


func _begin() -> void:
	_set_up()
	for i in men.size():
		get_thing("man%d" % i).global_position = board.at(men[i])
	mode = PLAYS
	_said_wide = false
	sound("pl_stone_settle_1", board.mid, 0.0)
	say("go" if num("lost") == 0 else "again")
	_show_way()


## From the third time on the next stone shines before him, as long as he keeps to the way; the rule he was told after the second.
func _show_way() -> void:
	var way := way_out_of_it() if num("lost") >= int(rule("shown_from")) else []
	if way.is_empty():
		gone("next")
		_lit = Vector2i(99, 99)
		return
	_lit = king + (way[0] as Vector2i)
	lamp("next", board.at(_lit) + Vector3(0.0, 0.35, 0.0), "lamp", 2.2, 1.5)


func near(dt: float, p: Vector3) -> void:
	for i in men.size():                                     # they slide, they do not hop
		var n := get_thing("man%d" % i)
		if n != null:
			n.global_position = n.global_position.move_toward(board.at(men[i]), dt * SIZE / SLIDE_S)
	match mode:
		PLAYS:
			_follow(p)
		TAKEN:
			if time - began > 1.4:
				mode = QUIET
				gone("next")
				_set_up()


func _follow(p: Vector3) -> void:
	var f := board.field(p)
	if f == king:
		return
	if (f - king).length_squared() != 1:                     # over a corner, or away
		if maxi(absi(f.x), absi(f.y)) > HALF + 2:
			mode = QUIET
			gone("next")
			_set_up()
			say("left")
		elif not _said_wide and (f - king).length_squared() > 2:
			_said_wide = true
			say("one_at_a_time")
		return
	if board.off(p) > SIZE * 0.4:                            # not on it yet with both feet
		return
	if men.has(f):
		return
	var now: Variant = play([king, men, 0], f - king, small())
	king = f
	men = now[1]
	steps += 1
	sound("pl_grit_%d" % (1 + steps % 2), board.at(f), 2.0)
	match int(now[2]):
		0:
			_show_way()
		1:
			mode = QUIET
			gone("next")
			put("won", 1)
			sound("pl_stone_settle_1", board.at(f), 4.0)
			_offer()
		2:
			mode = TAKEN
			began = time
			put("lost", num("lost") + 1)
			sound("pl_laugh_far_1", lord_at(), 2.0)
			say("taken" if num("lost") == 1 else ("rule" if num("lost") == 2 else "shown"))


func _offer() -> void:
	ask(word("won_title"), word("won_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])
