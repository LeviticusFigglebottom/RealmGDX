extends PlaceMoment
## The sacrificial altar: as he does. By night some in hoods stand about an altar on a floor of nine by nine flags, and take him for the one who
## knows how it goes on. Whenever he goes to the next flag they all go one, the same way; whoever has a stone before him, or the rim, or one who
## stays, stays where he is. In the floor are as many hollows as there are of them: there they belong. In the second tale one of them is a goat and
## goes the other way round; in the third the hoods are empty, and whoever comes to the last row, by the water, lies down there.
## A people's own tale has others on its floor (`figure`) and another law of how they go (`law`): "slide" until something stops them, "split" half
## of them as he goes and half the other way, "late" the step he made before, "rank" all of them or none, "two" flags to his one, "push" only what
## he walks against, "turn" a quarter sunwise of his way, "mirror" left for right, "file" each where the one before him stood.
## Kept: `met`, `lost` (begun again or gone off), `won` (1 it is done, and he has still to say how it goes on; 2 he leads them home).

const Room := preload("res://world/wild/moments/moment_room.gd")
const Board := preload("res://world/wild/moments/moment_board.gd")
const Figures := preload("res://world/wild/moments/kinds/sacrificial_altar_figures.gd")
const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const SIZE := 1.1
const HALF := 4
const GONE := Vector2i(99, 99)             # it has lain down
const GOES_S := 0.42
const LETTERS := {"R": Vector2i(1, 0), "L": Vector2i(-1, 0), "F": Vector2i(0, 1), "B": Vector2i(0, -1)}

enum {QUIET, PLAYS, SIGHS, LEADS}

var mode := QUIET
var board: Board = null
var king := Vector2i.ZERO
var home := Vector2i.ZERO                  # where he begins, before the altar
var altar := Vector2i.ZERO
var stones: Array[Vector2i] = []           # the altar is one of them
var hollows: Array[Vector2i] = []
var hoods: Array[Vector2i] = []            # the goat is the first of them
var walked := ""
var before_ := Vector2i.ZERO               # the way he went before (law "late")
var began := 0.0
var _last: Array[Vector2i] = []            # the flag each of them was on last
var _at: Array[Vector3] = []               # where each of them is just now
var _floor := INF
var _on := false
var _told := {}
var _goat: Dictionary = {}
var _steady := false                       # he has stood on the first flag


func ready() -> void:
	if board == null or _floor != floor_y:                 # (its ground has come)
		_floor = floor_y
		board = Board.new(self, Room.beside(self, SIZE * (float(HALF) + 1.35)), SIZE, HALF)
		for x in range(-HALF, HALF + 1):                   # before anything stands on them
			for y in range(-HALF, HALF + 1):
				board.at(Vector2i(x, y))
	altar = _fields("altar")[0]
	home = _fields("home")[0]
	stones = _fields("stones")
	stones.append(altar)
	hollows = _fields("hollows")
	mode = QUIET
	_on = in_hours()
	_told = {}
	_goat = {}
	_set_up()
	if num("won") != 0 and ended() == 0:                   # they stand as they stood then
		for c in rule_word("way"):
			_step_to(LETTERS[c])
	_at.clear()
	for i in hoods.size():
		_at.append(board.at(_last[i]))
	if num("won") == 2 and ended() == 0:
		mode = LEADS
	_lay()


func _fields(key: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Array in tale_row().get(key, doc.get(key, [])):
		out.append(Vector2i(int(r[0]), int(r[1])))
	return out


func rule_word(key: String) -> String:
	return String(tale_row().get(key, doc.get(key, "")))


func has_goat() -> bool:
	return int(rule("goat")) == 1


func by_water() -> bool:                                   # the tale in which they are to come to the last row
	return int(rule("water")) == 1


func _set_up() -> void:
	king = home
	hoods = _fields("hoods")
	_last = hoods.duplicate()
	walked = ""
	before_ = Vector2i.ZERO
	_steady = false


# ------------------------------------------------------------------ the rule

static func _free(f: Vector2i, blocks: Array[Vector2i]) -> bool:
	return maxi(absi(f.x), absi(f.y)) <= HALF and not blocks.has(f)


## Where all of them stand who go the same way, those in front first.
static func all_go(them: Array[Vector2i], way: Vector2i, blocks: Array[Vector2i]) -> Array[Vector2i]:
	var order: Array = range(them.size())
	order.sort_custom(func(a: int, b: int) -> bool: return them[a].x * way.x + them[a].y * way.y > them[b].x * way.x + them[b].y * way.y)
	var out := them.duplicate()
	var held: Array[Vector2i] = []
	for i: int in order:
		if them[i] == GONE:
			continue
		var to: Vector2i = them[i] + way
		if not _free(to, blocks) or held.has(to):
			to = them[i]
		out[i] = to
		held.append(to)
	return out


## Where they go by a people's law when he goes `way` from `from`; empty when he may not.
static func by_law(law_: String, them: Array[Vector2i], from: Vector2i, way: Vector2i, last: Vector2i, blocks: Array[Vector2i]) -> Array[Vector2i]:
	var none: Array[Vector2i] = []
	match law_:
		"mirror":
			return all_go(them, Vector2i(-way.x, way.y), blocks)
		"turn":
			return all_go(them, Vector2i(-way.y, way.x), blocks)
		"late":
			return all_go(them, last, blocks) if last != Vector2i.ZERO else them
		"two":
			return all_go(all_go(them, way, blocks), way, blocks)
		"slide":
			var out := them
			for i in HALF * 2:
				var then := all_go(out, way, blocks)
				if then == out:
					break
				out = then
			return out
		"rank":
			var to: Array[Vector2i] = []
			for f in them:
				if not _free(f + way, blocks):
					return them
				to.append(f + way)
			return to
		"split":
			var n := (them.size() + 1) / 2
			var ours: Array[Vector2i] = them.slice(0, n)
			var theirs: Array[Vector2i] = them.slice(n)
			ours = all_go(ours, way, blocks + theirs)
			return ours + all_go(theirs, -way, blocks + ours)
		"file":
			var row: Array[Vector2i] = [from]
			return row + them.slice(0, -1)
		"push":
			var i := them.find(from + way)
			if i < 0:
				return them
			var on := from + way * 2
			if not _free(on, blocks) or them.has(on):
				return none
			var moved := them.duplicate()
			moved[i] = on
			return moved
	return all_go(them, way, blocks)


## One step of his: [where he is, where they are, the way he went before]; null where there is a stone, or one who stays.
static func play(s: Array, way: Vector2i, blocks: Array[Vector2i], goat: bool, water: bool, law_ := "") -> Variant:
	var k: Vector2i = (s[0] as Vector2i) + way
	if not _free(k, blocks):
		return null
	var them: Array[Vector2i] = s[1]
	var out: Array[Vector2i] = []
	if law_ != "":
		out = by_law(law_, them, s[0], way, s[2] if s.size() > 2 else Vector2i.ZERO, blocks)
		return null if out.is_empty() or out.has(k) else [k, out, way if law_ == "late" else Vector2i.ZERO]
	if goat:                                               # it goes the other way round, and last
		var others: Array[Vector2i] = them.slice(1)
		out = all_go(others, way, blocks)
		var g: Vector2i = them[0] - way
		if not _free(g, blocks) or out.has(g) or g == k:
			g = them[0]
		if out.has(g):
			return null
		out.push_front(g)
	else:
		out = all_go(them, way, blocks)
	if out.has(k):
		return null
	if water:
		for i in out.size():
			if out[i].y == HALF:
				out[i] = GONE
	return [k, out]


static func stands_right(them: Array[Vector2i], pits: Array[Vector2i], goat: bool, water: bool) -> bool:
	for i in them.size():
		if them[i] != GONE if water else not pits.has(them[i]):
			return false
	return not goat or them[0] == pits[0]


func law() -> String:
	return rule_word("law")


func right_now() -> bool:
	return stands_right(hoods, hollows, has_goat(), by_water())


## The fewest steps from here to where they belong. (Too dear for a frame of the game: the walkthrough asks it.)
func way_to_it(most := 11) -> Array:
	var goat := has_goat()
	var water := by_water()
	var law_ := law()
	return Board.search([king, hoods, before_], Board.WAYS, func(s: Array, w: Vector2i) -> Variant: return play(s, w, stones, goat, water, law_),
		func(s: Array) -> bool: return stands_right(s[1], hollows, goat, water), most)


func _step_to(way: Vector2i) -> bool:
	var s: Variant = play([king, hoods, before_], way, stones, has_goat(), by_water(), law())
	if s == null:
		return false
	before_ = s[2] if (s as Array).size() > 2 else Vector2i.ZERO
	var was := hoods
	king = s[0]
	hoods = s[1]
	for i in hoods.size():
		if hoods[i] != GONE:
			_last[i] = hoods[i]
		elif was[i] != GONE:
			_last[i] = was[i] + way
	return true


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	var flags: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	for x in range(-HALF, HALF + 1):
		for y in range(-HALF, HALF + 1):
			var f := Vector2i(x, y)
			if hollows.has(f):
				continue
			var odd := draw01("flag%d,%d" % [x, y], false)
			var b := Basis(Vector3.UP, board.yaw + PI * 0.5 * float(int(odd * 4.0)) + (odd - 0.5) * 0.05) * Basis(Vector3.RIGHT, (odd - 0.5) * 0.03)
			(flags[posmod(x + y, 2)] as Array).append(Transform3D(b, board.at(f) + Vector3(0.0, 0.025 * odd, 0.0)))
	many("flags", flags[0], Vector2(0.58, 0.58), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "flag", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "tone": 0.75, "draw": _draw_flag}), 0, true)
	many("pale", flags[1], Vector2(0.58, 0.58), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "flag", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "tone": 1.15, "draw": _draw_flag}), 1, true)
	var pits: Array[Transform3D] = []
	for f in hollows:
		pits.append(Transform3D(Basis(Vector3.UP, board.yaw), board.at(f)))
	if not pits.is_empty():
		many("hollows", pits, Vector2(0.58, 0.58), 0.4, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "hollow", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_hollow}), 0, true)
		if has_goat():
			carved("hay", board.at(hollows[0]), board.yaw, Vector2(0.5, 0.5), 0.5, func(c: PoiCanvas) -> void:
				PoiFine.put(c, "hay", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_hay}))
	for i in stones.size() - 1:
		var n := i
		carved("stone%d" % i, board.at(stones[i]), board.yaw + draw01("turn%d" % i, false) * 0.5, Vector2(0.55, 0.55), 1.5, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "stone", Vector3.ZERO, Basis.IDENTITY, {"n": n, "stops": [[Vector3(0.0, 0.5, 0.0), Vector3(0.55, 1.05, 0.38), Basis.IDENTITY]], "draw": _draw_stone}), true, i)
	var book := not by_water() and not has_goat() and figure() == ""
	carved("altar", board.at(altar), board.yaw, Vector2(0.6, 0.6), 1.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "altar", Vector3.ZERO, Basis.IDENTITY, {"book": book, "stops": [[Vector3(0.0, 0.45, 0.0), Vector3(0.8, 0.9, 0.6), Basis.IDENTITY]], "draw": _draw_altar}), true, int(book))      # theme-lint: ok (the name of a thing in this moment)
	if by_water():
		_lay_water()
		lamp("bank", board.at(Vector2i(0, 3)) + Vector3(0.0, 2.3, 0.0), "crystal", 1.6 if _on else 0.0, 8.0)
	if ended() != 0:
		_lay_end()
		return
	for k in ["hoods", "others", "lit", "folded", "ends"]:
		gone(k)
	if not _on:
		no_folk("teller")
		gone("shine")
		return
	lamp("shine", board.at(altar) + Vector3(0.0, 2.9, 0.0), "lamp", 3.4, 15.0)
	if tale_row().has("teller"):                           # those on the floor cannot speak: somebody beside it does, and looks at him
		folk("teller", tale_row()["teller"], board.at(Vector2i(HALF + 1, 2)), board.yaw - PI * 0.5)
	var at_all: Array[Transform3D] = []
	for i in hoods.size():
		at_all.append(_stance(i))
	_figures("hoods", at_all, figure())
	if law() == "split":                                   # the other half are of another clan
		_figures("others", at_all, figure() + "_2")
	if has_goat():
		_goat = beast("goat", _at[0], board.yaw, "stand", 1.0)
	if not pits.is_empty():
		many("lit", pits, Vector2(0.58, 0.58), 0.3, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "lit", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_lit}), 0, true)
	_light_hollows()


## Who stands there in this tale, "" for the hoods of every land.
func figure() -> String:
	return rule_word("figure")


func _figures(name: String, at_all: Array[Transform3D], what: String) -> void:
	many(name, at_all, Vector2(0.75, 0.75), 2.4, func(c: PoiCanvas) -> void:
		_robes(c, what)
		PoiFine.put(c, "hood", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": func(f: PoiFine, more: Dictionary) -> void:
			if what == "":
				_draw_hood(f, more)
			else:
				Figures.draw(f, what, _draw_hood)}), hash(what), true)
	for i in at_all.size():
		put_one(name, i, _shown(name, i, at_all[i]))


## Of two clans each is drawn apart: the other's men are out of sight here.
func _shown(name: String, i: int, x: Transform3D) -> Transform3D:
	if law() != "split" or (i < (hoods.size() + 1) / 2) == (name == "hoods"):
		return x
	return Transform3D(Basis.IDENTITY, x.origin - Vector3(0.0, 60.0, 0.0))


## The cloth of the hoods: plum and tar in every land, a people's own in its tale.
static func _robes(c: PoiCanvas, what: String) -> void:
	if Figures.HOODED.has(what):
		c.roles["hood"] = c.roles[String(Figures.HOODED[what])]
	else:
		Kit.role(c, "hood", "plum", "", false, VoxelPalette.Surface.CLOTH)
	Kit.role(c, "void", "tar", "", false, VoxelPalette.Surface.CLOTH)


## The water behind the last row: it goes past there, and does not stay.
func _lay_water() -> void:
	var drops := PackedFloat32Array()
	for q in 9:
		var at_ := PoiBody.turn(Vector2(float(q - 4) * 1.3, (float(HALF) + 1.02) * SIZE), board.yaw)
		drops.append(foot(board.mid + Vector3(at_.x, 0.0, at_.y)).y - board.mid.y)
	carved("water", board.mid, board.yaw, Vector2(5.9, 6.3), 0.8, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "water", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "drops": drops, "draw": _draw_water}), false, hash(drops))


func _lay_end() -> void:
	var rite: bool = String(end_row()["id"]) == "rite"
	var n := _fields("hoods").size() - int(has_goat())
	var rows: Array[Transform3D] = []
	if rite and rule_word("stays") == "figures":           # they are of wood, or straw, or stone: they stand where they belong
		for f in hollows:
			rows.append(Transform3D(Basis(Vector3.UP, board.yaw), board.at(f) + Vector3(0.0, 0.06, 0.0)))
		_figures("folded", rows, figure())
	elif rite:
		for i in mini(n, stones.size()):                   # each on its stone, and the last on the altar
			var high := 0.93 if stones[i] == altar else _stone_high(i)
			rows.append(Transform3D(Basis(Vector3.UP, board.yaw + 0.3 * float(i % 3)), board.at(stones[i]) + Vector3(0.0, high, 0.0)))
		var what := figure()
		many("folded", rows, Vector2(0.4, 0.4), 0.5, func(c: PoiCanvas) -> void:
			_robes(c, what)
			PoiFine.put(c, "folded", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_folded}), hash(what), true)
	else:
		var where: Array[Vector2i] = []
		where.append_array(hollows)
		if by_water():
			for i in n:
				where.append(Vector2i(i - 3, HALF))
		for f in where:
			rows.append(Transform3D(Basis(Vector3.UP, float(f.x)), board.at(f) + Vector3(0.0, 0.04, 0.0)))
		many("ends", rows, Vector2(0.3, 0.3), 0.5, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "ends", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_ends}), 0, true)
	lamp("shine", board.at(altar) + Vector3(0.0, 2.6, 0.0), "lamp", 2.2, 12.0)


static func _stone_high(i: int) -> float:
	return 1.0 + 0.09 * float((i * 5) % 4)


## How one of them stands just now: turned to him, or lying, cloth and nothing in it.
func _stance(i: int) -> Transform3D:
	if has_goat() and i == 0:
		return Transform3D(Basis.IDENTITY, _at[0] - Vector3(0.0, 60.0, 0.0))      # (it is a beast of its own)
	if hoods[i] == GONE and flat(_at[i], board.at(_last[i])) < 0.05:
		return Transform3D(Basis(Vector3.UP, board.yaw + float(i)).scaled_local(Vector3(1.25, 0.11, 1.25)), _at[i] + Vector3(0.0, 0.07, 0.0))
	if law() in ["push", "slide"]:                         # of stone, or on runners: they do not look round, and do not sway
		return Transform3D(Basis(Vector3.UP, board.yaw), _at[i] + Vector3(0.0, 0.06, 0.0))
	var to := _eyes_on
	var turned := StandIns.yaw_to(_at[i], to) if flat(_at[i], to) > 0.3 else board.yaw
	var sway := 0.025 * sin(time * 1.3 + float(i) * 1.7)
	return Transform3D(Basis(Vector3.UP, turned) * Basis(Vector3.BACK, sway), _at[i] + Vector3(0.0, 0.06, 0.0))


var _eyes_on := Vector3.ZERO


func _light_hollows() -> void:
	for i in hollows.size():
		var f := hollows[i]
		var on_ := hoods.has(f) and (not has_goat() or (hoods[0] == f) == (i == 0))
		put_one("lit", i, Transform3D(Basis(Vector3.UP, board.yaw), board.at(f) + Vector3(0.0, 0.0 if on_ else -60.0, 0.0)))


static func _draw_flag(f: PoiFine, more: Dictionary) -> void:
	var tone := float(more["tone"]) * 0.9
	f.box(Vector3(0.0, 0.0, 0.0), Vector3(1.06, 0.13, 1.06), "stone", tone, Basis.IDENTITY, 0.96)
	for q in 3:                                            # chipped, and moss in the joints
		var a := TAU * f.r01()
		f.box(Vector3(cos(a) * 0.5, 0.035, sin(a) * 0.5), Vector3(f.rr(0.1, 0.3), 0.07, 0.08), "moss", 0.8, Basis(Vector3.UP, -a + PI * 0.5), 0.6)


## Worn into the floor by somebody's standing there: a wide shallow bowl with a raised lip, and a groove about it.
static func _draw_hollow(f: PoiFine, _more: Dictionary) -> void:
	f.box(Vector3(0.0, -0.05, 0.0), Vector3(1.06, 0.05, 1.06), "stone", 0.8)
	for q in 4:
		var t := Basis(Vector3.UP, PI * 0.5 * float(q))
		f.box(t * Vector3(0.0, 0.0, 0.49), Vector3(1.06, 0.13, 0.1), "stone", 1.0, t, 0.97)
		f.box(t * Vector3(0.4, 0.0, 0.4), Vector3(0.26, 0.125, 0.26), "stone", 0.95, t * Basis(Vector3.UP, PI * 0.25))
	f.lathe(PackedVector2Array([Vector2(0.52, 0.03), Vector2(0.5, 0.085), Vector2(0.44, 0.105), Vector2(0.38, 0.085), Vector2(0.28, 0.035), Vector2(0.0, 0.02)]), 24, "stone", 1.35)
	f.lathe(PackedVector2Array([Vector2(0.3, 0.042), Vector2(0.29, 0.046), Vector2(0.0, 0.03)]), 20, "dark", 1.3)


static func _draw_lit(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.455, 0.1), Vector2(0.45, 0.125), Vector2(0.41, 0.125), Vector2(0.4, 0.1)]), 28, "lamp", 1.2)


static func _draw_hay(f: PoiFine, _more: Dictionary) -> void:
	for q in 42:
		var a := f.rr(0.0, TAU)
		var r := f.rr(0.0, 0.24)
		var b := a + f.rr(1.0, 2.5)
		var p := Vector3(cos(a) * r, f.rr(0.02, 0.14), sin(a) * r)
		f.pole(p, p + Vector3(cos(b) * 0.2, f.rr(-0.02, 0.07), sin(b) * 0.2), 0.007, 0.005, "straw", f.rr(0.9, 1.3), 3)


static func _draw_stone(f: PoiFine, more: Dictionary) -> void:
	var n := int(more["n"])
	var high := _stone_high(n)
	var own := float(n) * 3.7
	f.skin(9, 14, "stone", func(t: float, a: float) -> Vector3:
		var w := (0.36 - 0.07 * t * t) * (0.86 + 0.3 * VoxelVolume.value_noise(cos(a) * 1.5 + own, sin(a) * 1.5 + t * 2.2 + own, 4))
		var thick := 0.62 - 0.08 * t                       # a slab set on end, and it has settled to one side
		var square := 1.0 / pow(pow(absf(cos(a)), 4.0) + pow(absf(sin(a)), 4.0), 0.25)
		return Vector3(cos(a) * w * square + 0.07 * t * sin(own), -0.1 + t * (high + 0.1), sin(a) * w * thick * square), func(t: float, a: float) -> float: return 0.95 + 0.4 * t + 0.12 * sin(a * 2.0 + own))
	f.box(Vector3(0.07 * sin(own), high - 0.01, 0.0), Vector3(0.52, 0.05, 0.3), "moss", 1.1, Basis(Vector3.UP, 0.1), 0.85)
	for q in 3:                                            # a sign cut into it that nobody can read any more
		f.box(Vector3(-0.07 + 0.07 * float(q), high * 0.62, 0.2), Vector3(0.022, 0.24 - 0.05 * float((q + n) % 3), 0.03), "dark", 1.0, Basis(Vector3.BACK, 0.3 * float((q + n) % 3 - 1)))


static func _draw_altar(f: PoiFine, more: Dictionary) -> void:
	f.box(Vector3(0.0, 0.08, 0.0), Vector3(1.0, 0.2, 0.8), "stone", 0.8, Basis.IDENTITY, 0.96)
	f.box(Vector3(0.0, 0.46, 0.0), Vector3(0.74, 0.6, 0.52), "stone", 0.95, Basis.IDENTITY, 0.94)
	f.box(Vector3(0.0, 0.83, 0.0), Vector3(1.02, 0.14, 0.78), "stone", 1.15, Basis.IDENTITY, 0.97)
	for s: float in [-1.0, 1.0]:
		f.lathe(PackedVector2Array([Vector2(0.07, 0.18), Vector2(0.05, 0.25), Vector2(0.045, 0.7), Vector2(0.07, 0.76)]), 10, "stone", 1.05, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.36 * s, 0.0, 0.26)))
		f.lathe(PackedVector2Array([Vector2(0.0, 0.9), Vector2(0.055, 0.9), Vector2(0.05, 1.02), Vector2(0.046, 1.08 + 0.03 * s), Vector2(0.0, 1.08 + 0.03 * s)]), 10, "bone", 1.25, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.4 * s, 0.0, -0.22)))
		f.lathe(PackedVector2Array([Vector2(0.0, 1.08 + 0.03 * s), Vector2(0.018, 1.12 + 0.03 * s), Vector2(0.0, 1.2 + 0.03 * s)]), 7, "lamp", 1.3, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.4 * s, 0.0, -0.22)))
	if bool(more["book"]):                                 # it lay out in the rain, and has come up like dough      # theme-lint: ok (the name of a thing in this moment)
		for s: float in [-1.0, 1.0]:
			f.box(Vector3(0.14 * s, 0.915, 0.06), Vector3(0.29, 0.02, 0.36), "hide", 0.8)
			f.cloth(7, 5, func(u: float, v: float) -> Vector3: return Vector3((0.01 + 0.25 * u) * s, 0.93 + 0.07 * sin(PI * minf(u * 0.9 + 0.1, 1.0)) + 0.012 * sin(v * 17.0 + u * 9.0), 0.06 + (v - 0.5) * 0.31), func(_u: float, _v: float) -> String: return "canvas")
			for q in 5:
				f.box(Vector3(0.13 * s, 1.008, -0.05 + 0.05 * float(q)), Vector3(0.16, 0.005, 0.012), "dark", 1.5, Basis(Vector3.BACK, -0.12 * s))
	else:
		f.lathe(PackedVector2Array([Vector2(0.0, 0.9), Vector2(0.06, 0.9), Vector2(0.16, 0.99), Vector2(0.15, 0.995), Vector2(0.05, 0.93), Vector2(0.0, 0.93)]), 16, "gold", 0.9, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.06)))      # theme-lint: ok (a palette role of PoiStyle)


## A cloak to the ground, a hood drawn forward with nothing to be seen in it, sleeves, and a candle held in both.
static func _draw_hood(f: PoiFine, _more: Dictionary) -> void:
	const RINGS: Array[Vector3] = [Vector3(0.0, 0.36, 0.31), Vector3(0.25, 0.3, 0.25), Vector3(0.7, 0.235, 0.18), Vector3(1.05, 0.235, 0.165), Vector3(1.3, 0.225, 0.15), Vector3(1.41, 0.14, 0.115),
		Vector3(1.45, 0.125, 0.125), Vector3(1.55, 0.15, 0.16), Vector3(1.66, 0.145, 0.155), Vector3(1.75, 0.1, 0.11), Vector3(1.8, 0.02, 0.03)]
	var sh := func(t: float, a: float) -> Vector3:
		var k := t * float(RINGS.size() - 1)
		var i := mini(int(k), RINGS.size() - 2)
		var r: Vector3 = RINGS[i].lerp(RINGS[i + 1], k - float(i))
		var fold := 1.0 + 0.085 * sin(a * 9.0) * clampf(1.1 - r.x, 0.0, 1.0)
		var back := -0.07 * clampf((r.x - 1.62) * 8.0, 0.0, 1.0)        # its tip falls back
		return Vector3(cos(a) * r.y * fold, r.x + 0.025 * sin(a * 5.0) * (1.0 - t), sin(a) * r.z * fold + back)
	f.skin(18, 36, "hood", func(t: float, a: float) -> Vector3: return sh.call(t * 0.56, a), func(t: float, a: float) -> float: return 0.75 + 0.2 * t + 0.28 * sin(a * 9.0) * (1.0 - t))
	# The hood itself goes round the back of a head that is not there, from cheek to cheek, and one looks in.
	f.cloth(26, 14, func(u: float, v: float) -> Vector3:
		var t := lerpf(0.5, 1.0, v)
		var low: Vector3 = sh.call(t, 0.0)
		var open_ := 0.78 * sqrt(sin(PI * clampf((low.y - 1.44) / 0.3, 0.0, 1.0)))
		return sh.call(t, PI * 0.5 + open_ + u * (TAU - 2.0 * open_)), func(_u: float, _v: float) -> String: return "hood")
	f.lathe(PackedVector2Array([Vector2(0.104, 0.0), Vector2(0.06, -0.11), Vector2(0.0, -0.22)]), 20, "void", 0.1, 1.3, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.585, 0.108)))
	for s: float in [-1.0, 1.0]:
		var elbow := Vector3(0.27 * s, 1.0, 0.08)
		f.pole(Vector3(0.2 * s, 1.3, 0.0), elbow, 0.075, 0.085, "hood", 0.95, 10)
		f.pole(elbow, Vector3(0.06 * s, 1.1, 0.27), 0.085, 0.07, "hood", 1.1, 10)
		f.cloth(3, 4, func(u: float, v: float) -> Vector3: return elbow.lerp(Vector3(0.07 * s, 1.1, 0.27), u) + Vector3(0.0, -0.05 - 0.26 * v * sin(PI * clampf(u * 0.75 + 0.2, 0.0, 1.0)), 0.0), func(_u: float, _v: float) -> String: return "hood")
	f.lathe(PackedVector2Array([Vector2(0.0, 1.05), Vector2(0.026, 1.05), Vector2(0.024, 1.32), Vector2(0.0, 1.32)]), 9, "bone", 1.3, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.3)))
	f.lathe(PackedVector2Array([Vector2(0.0, 1.32), Vector2(0.022, 1.36), Vector2(0.014, 1.4), Vector2(0.0, 1.46)]), 8, "lamp", 1.4, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.3)))
	f.pole(Vector3(-0.12, 0.92, 0.19), Vector3(0.13, 0.9, 0.19), 0.014, 0.014, "rope", 1.1, 5)
	f.pole(Vector3(0.05, 0.91, 0.2), Vector3(0.06, 0.5, 0.24), 0.012, 0.014, "rope", 1.1, 5)


static func _draw_folded(f: PoiFine, _more: Dictionary) -> void:
	for q in 3:
		f.box(Vector3(0.0, 0.03 + 0.045 * float(q), 0.0), Vector3(0.44 - 0.02 * float(q), 0.042, 0.32 - 0.015 * float(q)), "hood", 1.0 + 0.3 * float(q % 2), Basis(Vector3.UP, 0.04 * float(q - 1)), 0.97)
		f.lathe(PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.022, -0.2), Vector2(0.022, 0.2), Vector2(0.0, 0.2)]), 8, "hood", 1.3, 1.0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.03 + 0.045 * float(q), 0.155)))
	f.lathe(PackedVector2Array([Vector2(0.0, 0.14), Vector2(0.024, 0.14), Vector2(0.026, 0.2), Vector2(0.0, 0.2)]), 9, "bone", 1.3, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.05, 0.0, 0.02)))
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(0.0, 0.15, 0.1 * s), Vector3(0.16, 0.15, 0.06 * s), 0.01, 0.01, "rope", 1.1, 4)


static func _draw_ends(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.08, 0.02), Vector2(0.035, 0.03), Vector2(0.032, 0.09), Vector2(0.0, 0.085)]), 11, "bone", 1.3)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.085), Vector2(0.018, 0.12), Vector2(0.0, 0.18)]), 7, "lamp", 1.4)


static func _draw_water(f: PoiFine, more: Dictionary) -> void:
	var drops: PackedFloat32Array = more["drops"]
	var high := func(x: float) -> float:
		var k := clampf(x / 1.3 + 4.0, 0.0, 7.999)
		return lerpf(drops[int(k)], drops[int(k) + 1], k - float(int(k)))
	var mid_ := (float(HALF) + 1.02) * SIZE
	f.cloth(40, 4, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 11.0
		return Vector3(x, float(high.call(x)) + 0.05, mid_ + 0.12 * sin(x * 1.1) + (v - 0.5) * (0.72 + 0.14 * sin(x * 2.3))), func(_u: float, _v: float) -> String: return "water")
	for q in 52:                                           # its banks, a pebble at a time
		var x := -5.5 + 11.0 * float(q / 2) / 25.0 + f.rr(-0.1, 0.1)
		var s := float(q % 2) * 2.0 - 1.0
		var p := Vector3(x, float(high.call(x)) + 0.05, mid_ + 0.12 * sin(x * 1.1) + s * (0.42 + 0.07 * sin(x * 2.3)))
		f.box(p, Vector3(f.rr(0.18, 0.4), f.rr(0.1, 0.2), f.rr(0.14, 0.24)), "stone", f.rr(0.7, 1.2), Basis(Vector3.UP, f.rr(0.0, 3.0)), 0.6)
		if q % 3 == 0:
			for k in 4:
				f.pole(p + Vector3(f.rr(-0.1, 0.1), 0.0, 0.08 * s), p + Vector3(f.rr(-0.2, 0.2), f.rr(0.3, 0.55), 0.14 * s), 0.009, 0.003, "moss", f.rr(0.9, 1.4), 3)


# ------------------------------------------------------------------ the key

func _by_altar() -> Vector3:
	return board.at(home)


func spots() -> Array:
	if ended() != 0:
		return []
	match mode:
		QUIET:
			if num("won") == 1:
				return [{"key": "say", "at": _by_altar(), "text": word("say_it")}]
			return [{"key": "begin", "at": _by_altar(), "text": word("look_day" if not _on else ("begin" if num("met") != 0 else "look")), "reach": 0.9}]
		PLAYS:
			if walked.length() > 1:
				return [{"key": "again", "at": _by_altar(), "text": word("again"), "reach": 0.8}]
	return []


func use(key: String) -> void:
	match key:
		"say":
			_offer()
		"again":
			_lose()
			_begin()
		_:
			if not _on:
				say("by_day")
			elif num("met") == 0:
				put("met", 1)
				ask(word("met_title"), word("met_text"), [{"id": "play", "text": word("play")}, {"id": "leave", "text": word("not_now")}])
			else:
				_begin()


func chose(id_: String) -> void:
	match id_:
		"play":
			_begin()
		"rite":
			end("rite")
		"home":
			if int(rule("leads")) == 0:
				end("home")
				return
			put("won", 2)
			mode = LEADS
			say("leads")


func _begin() -> void:
	_set_up()
	mode = PLAYS
	_told = {}
	sound("pl_stone_settle_1", board.at(home), -4.0)
	_light_hollows()
	if num("lost") == 0:
		say("go")
	_show_way()


func _lose() -> void:
	put("lost", mini(num("lost") + 1, 99))
	say("back" if num("lost") == 1 else ("rule" if num("lost") == 2 else "shown"))


## From the third time on the next flag shines, as long as he keeps to the way.
func _show_way() -> void:
	gone("next")
	var way := rule_word("way")
	if num("lost") < int(rule("shown_from")) or not way.begins_with(walked) or walked.length() >= way.length():
		return
	lamp("next", board.at(king + (LETTERS[way[walked.length()]] as Vector2i)) + Vector3(0.0, 0.35, 0.0), "crystal", 2.6, 1.6)


func _offer() -> void:
	ask(word("won_title"), word("won_text"), [{"id": "rite", "text": word("rite")}, {"id": "home", "text": word("home")}])


# ------------------------------------------------------------------ they go as he goes

func near(dt: float, p: Vector3) -> void:
	var on := in_hours() or mode in [PLAYS, SIGHS, LEADS]
	if on != _on:
		_on = on
		_lay()
	if ended() != 0 or not _on:
		return
	_eyes_on = p
	if mode == LEADS:
		_follow_home(dt, p)
		if ended() != 0:
			return
	for i in hoods.size():
		if mode != LEADS:
			_at[i] = _at[i].move_toward(board.at(_last[i]), dt * SIZE / GOES_S * (2.0 if law() == "two" else (5.0 if law() == "slide" else 1.0)))
		put_one("hoods", i, _shown("hoods", i, _stance(i)))
		if law() == "split":
			put_one("others", i, _shown("others", i, _stance(i)))
	if not _goat.is_empty():
		_goat["pos"] = _at[0]
	match mode:
		PLAYS:
			_steps(p)
		SIGHS:
			if time - began > 1.5:
				mode = QUIET
				_offer()


func _says(key: String) -> void:                           # once in a game
	if not _told.has(key):
		_told[key] = true
		tell(word(key))


func _steps(p: Vector3) -> void:
	var f := board.field(p)
	if f == king:
		_steady = true
		return
	if not _steady:                                        # he has the key in his hand still, and a foot beside the flag
		if flat(p, board.at(king)) > 1.6:
			_steady = true
		return
	if maxi(absi(f.x), absi(f.y)) > HALF + 1:
		mode = QUIET
		gone("next")
		_set_up()
		_light_hollows()
		_lose()
		return
	if not board.on(f) or board.off(p) > SIZE * 0.4:
		return
	if (f - king).length_squared() != 1:
		if (f - king).length_squared() > 2:
			_says("one_at_a_time")
		return
	var way := f - king
	if not _step_to(way):
		_says("not_there")
		return
	walked += String(LETTERS.find_key(way))
	sound("pe_step_cloth_common_%d" % (1 + walked.length() % 5), board.at(f), 2.0)
	_light_hollows()
	_show_way()
	if right_now():
		put("won", 1)
		gone("next")
		mode = SIGHS
		began = time
		cue("sigh", board.at(altar), 2.0)
		say("sigh")


## Hand in hand: each goes to where the one before him was.
func _follow_home(dt: float, p: Vector3) -> void:
	var to := p
	for i in _at.size():
		var far := flat(_at[i], to)
		if far > 1.0:
			var s := _at[i].move_toward(to, minf(far - 1.0, dt * 3.4))
			_at[i] = Vector3(s.x, board.at(board.field(s)).y if board.on(board.field(s)) else p.y, s.z)
		to = _at[i]
	if flat(p, board.mid) > SIZE * (float(HALF) + 2.6):
		end("home")
