extends PlaceMoment
## The geode grotto: hand it on. Out before the split hill stand five crystals on turning feet, and the first has the sun in it. Each throws the
## light on the way it faces, and the key turns it by an eighth; what stands in the beam takes it over, and only then has anything to hand on.
## A boulder stands in the short way. Two things want the light, an egg of stone and a window, and the same light cannot do both.
## They stand on a lattice (cells of CELL metres, x to its right, y toward its front), so every one of the eight ways is either a true hit or a clear miss.
## Kept: `met`, `turns`, `off` (the light lost on the boulder, or a stone turned that had none), `d0` to `d4` (one more than the way each faces).

const Room := preload("res://world/wild/moments/moment_room.gd")
const CELL := 1.45
const WAYS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1)]
const FAR := 6                            # cells a beam goes at the most
const N := 5
const HIGH := 1.15                        # the beam over the ground

static var _ray: BoxMesh = null

var mid_ := Vector3.INF
var path: PackedVector3Array = []         # the light as it goes now, from the first stone on
var lands := ""                           # what it ends on: egg, window, boulder, grass
var lit: Array[int] = []                  # the stones that have it, in its order
var _face: Array[float] = []              # the way each is seen to look, in eighths
var _floor := INF
var _since := 0.0
var _asked := ""
var _day := false
var _dull := false
var _look := 0.0
var _said := {}
var _hop := 0.0


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, CELL * 3.0 + 1.0)
	_asked = ""
	_day = in_hours()
	_dull = dull()
	_face.clear()
	for i in N:
		_face.append(float(faces(i)))
	_lay()
	_shine()


func here(q: Vector2) -> Vector3:
	var w := PoiBody.turn(q, yaw)
	return foot(mid_ + Vector3(w.x, 0.0, w.y))


func at_cell(c: Vector2i) -> Vector3:
	return here(Vector2(c) * CELL)


static func cell(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))


func stones() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for a: Array in tale_row().get("stones", doc["stones"]):
		out.append(cell(a))
	return out


func place(what: String) -> Vector2i:
	return cell(tale_row().get(what, doc[what]))


## The way a stone faces: as he left it, or as it was; after an end that nobody walked to, as that end wants it.
func faces(i: int) -> int:
	if num("d%d" % i) != 0:
		return num("d%d" % i) - 1
	if ended() != 0:
		var all := ways_to(stones(), place("boulder"), {"egg": place("egg"), "window": place("window")}, String(end_row()["id"]))
		if not all.is_empty() and (all[0] as Dictionary).has(i):
			return int(all[0][i])
	return int((tale_row().get("faces", doc["faces"]) as Array)[i])


## Nobody has the sun just now: his own lantern does it.
func dull() -> bool:
	return not String(sky().get("state", "clear")) in ["clear", "heatwave", "cloudy"]


# ------------------------------------------------------------------ the rule

## What a beam from `from` comes to that way: a stone's number, or the name of what it ends on, and the cell.
static func strikes(from: Vector2i, way: int, them: Array[Vector2i], boulder: Vector2i, goals: Dictionary) -> Array:
	var c := from
	for k in FAR:
		c += WAYS[way]
		if c == boulder:
			return ["boulder", c]
		if them.has(c):
			return [them.find(c), c]
		for g: String in goals:
			if goals[g] == c:
				return [g, c]
	return ["grass", c]


## The whole way of the light: [stones it goes over, what it ends on, where].
static func trace(face: Array, them: Array[Vector2i], boulder: Vector2i, goals: Dictionary) -> Array:
	var over_: Array[int] = [0]
	while true:
		var hit := strikes(them[over_[-1]], int(face[over_[-1]]), them, boulder, goals)
		if hit[0] is String:
			return [over_, hit[0], hit[1]]
		if over_.has(int(hit[0])):                             # back where it has been: it stays there
			return [over_, "round", hit[1]]
		over_.append(int(hit[0]))
	return []


## Every way there is to bring the light to `goal`: each {stone: the way it faces}.
static func ways_to(them: Array[Vector2i], boulder: Vector2i, goals: Dictionary, goal: String) -> Array:
	var out: Array = []
	var row: Array = [{"at": 0, "has": {}}]
	while not row.is_empty():
		var s: Dictionary = row.pop_back()
		for w in WAYS.size():
			var has_: Dictionary = (s["has"] as Dictionary).duplicate()
			has_[int(s["at"])] = w
			var hit := strikes(them[int(s["at"])], w, them, boulder, goals)
			if hit[0] is int and not has_.has(int(hit[0])):
				row.append({"at": int(hit[0]), "has": has_})
			elif hit[0] is String and hit[0] == goal:
				out.append(has_)
	return out


func goals() -> Dictionary:
	return {"egg": place("egg"), "window": place("window")}


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	var them := stones()
	var feet: Array[Transform3D] = []
	for i in N:
		var p := at_cell(them[i])
		feet.append(Transform3D(Basis(Vector3.UP, yaw), p))
		_stone(i, p)
	many("feet", feet, Vector2(0.6, 0.6), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "foot", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_foot}), 0, true)
	carved("boulder", at_cell(place("boulder")), yaw + 0.7, Vector2(1.0, 1.0), 2.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "boulder", Vector3.ZERO, Basis.IDENTITY, {"draw": _draw_boulder, "stops": [[Vector3(0.0, 0.7, 0.0), Vector3(1.0, 1.5, 0.95)]]}), true)
	var how := String(end_row().get("id", ""))
	var open := how == "egg" and String(tale_row().get("egg_opens", doc["egg_opens"])) != "no"
	var e := at_cell(place("egg"))
	carved("egg", e, StandIns.yaw_to(e, at_cell(_last_stone("egg"))), Vector2(1.5, 1.2), 2.2, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "egg", Vector3.ZERO, Basis.IDENTITY, {"open": open, "draw": _draw_egg, "stops": [[Vector3(0.0, 0.5, 0.0), Vector3(0.85, 1.1, 0.85)]]}), true, int(open))
	var what := String(tale_row().get("house", doc["house"]))
	var wc := place("window")
	var bright := how == "window"
	carved("house", here(Vector2(wc) * CELL + Vector2(0.28 * signf(float(wc.x)), 0.0)), yaw - PI * 0.5 * signf(float(wc.x)), Vector2(2.2, 1.3), 3.6, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "house", Vector3.ZERO, Basis.IDENTITY, {"what": what, "bright": bright, "draw": _draw_house, "stops": [[Vector3(0.0, 1.1, -0.1 if what == "ruin" else -0.4), Vector3(2.5, 2.2, 0.3 if what == "ruin" else 1.0)]]}), true, int(bright))
	if ended() == 0:
		var who: Dictionary = tale_row().get("who", doc["who"])
		var w := here(_v(tale_row().get("stands", doc["stands"])))
		folk("asks", who, w, StandIns.yaw_to(w, at_cell(Vector2i.ZERO)), "idle_look", String(who.get("holds", "")))
	else:
		_leavings(how)
	_hint()


## The stone from which the light comes to `goal`, when it does: its crack looks that way.
func _last_stone(goal: String) -> Vector2i:
	var all := ways_to(stones(), place("boulder"), goals(), goal)
	return stones()[int((all[0] as Dictionary).keys()[-1])] if not all.is_empty() else Vector2i.ZERO


static func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


func _stone(i: int, p: Vector3) -> void:
	var has_it := _day and lit.has(i)
	carved("stone%d" % i, p, yaw + _face[i] * PI * 0.25, Vector2(0.6, 0.6), 2.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "stone", Vector3.ZERO, Basis.IDENTITY, {"n": i, "lit": has_it, "draw": _draw_crystal, "stops": [[Vector3(0.0, 0.7, 0.0), Vector3(0.42, 1.4, 0.42)]]}), true, int(has_it))


## What is different for good, besides the light itself.
func _leavings(how: String) -> void:
	var what := String((tale_row().get("leaves", doc["leaves"]) as Dictionary).get(how, ""))
	var e := at_cell(place("egg"))
	var wc := Vector2(place("window")) * CELL
	match what:
		"chick":
			carved("chick", e, yaw, Vector2(0.4, 0.4), 0.7, func(c: PoiCanvas) -> void:
				PoiFine.put(c, "chick", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_chick}))
		"hens":
			for q in 4:
				beast("hen", here(wc + Vector2(-signf(wc.x) * (0.9 + 0.4 * float(q % 2)), -1.5 + 0.8 * float(q))), float(q) * 1.7, "graze" if q % 2 == 0 else "stand")
		"specks":
			var at_all: Array[Transform3D] = []
			for q in 46:
				var a := TAU * draw01("sa%d" % q, false)
				var r := 1.0 + 4.2 * draw01("sr%d" % q, false)
				var s := here(Vector2(place("egg")) * CELL + Vector2.from_angle(a) * r)
				at_all.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * (0.6 + 0.8 * draw01("ss%d" % q, false))), s + Vector3(0.0, 0.02, 0.0)))
			for q in 16:                                             # and on the wall of the house
				var w := here(wc + Vector2(-0.02 * signf(wc.x), -1.1 + 2.2 * draw01("wa%d" % q, false)))
				at_all.append(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5 * signf(wc.x)), w + Vector3(0.0, 0.4 + 1.6 * draw01("wb%d" % q, false), 0.0)))
			many("specks", at_all, Vector2(0.2, 0.2), 0.3, func(c: PoiCanvas) -> void:
				PoiFine.put(c, "speck", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_speck}), at_all.size(), true)
		"she":
			ghost("then", tale_row()["then_egg"], here(Vector2(place("egg")) * CELL + Vector2(0.95, 0.35)), yaw + 0.3, "idle_look")
		"he":
			ghost("then", tale_row()["then_window"], here(wc + Vector2(-signf(wc.x) * 1.0, 1.5)), yaw + PI * 0.5 * -signf(wc.x), "idle_look")


# ------------------------------------------------------------------ the light

## Where it goes now: reckoned when something has been turned, or the day has come or gone.
func _shine() -> void:
	var face: Array = []
	for i in N:
		face.append(faces(i))
	var t := trace(face, stones(), place("boulder"), goals())
	var had := lit
	lit = t[0]
	lands = String(t[1])
	_since = time
	path = PackedVector3Array()
	for i in lit:
		path.append(at_cell(stones()[i]) + Vector3(0.0, HIGH, 0.0))
	var last := at_cell(t[2])
	if lands == "grass":
		last.y += 0.06
	elif lands == "boulder":
		last = last.lerp(path[-1], 0.5 / maxf(flat(last, path[-1]), 0.6))
		last.y = path[-1].y
	elif lands in ["egg", "round"]:
		last.y += 0.95 if lands == "egg" else HIGH
	else:
		last.y += HIGH + 0.05
	path.append(last)
	for i in N:
		if had.has(i) != lit.has(i) or not has_thing("stone%d" % i) or i == 0:
			_stone(i, at_cell(stones()[i]))
	_beams()


func _beams() -> void:
	for k in N:
		for halo in 2:
			var name := "beam%d_%d" % [k, halo]
			if not _day or k >= path.size() - 1:
				gone(name)
				continue
			var n := get_thing(name) as MeshInstance3D
			if n == null:
				n = _ray_node(name, halo == 1)
			var a := path[k]
			var d := path[k + 1] - a
			var wide := 0.05 if halo == 0 else 0.19
			n.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP).scaled_local(Vector3(wide, wide, d.length())), a + d * 0.5)
	if _day:
		lamp("first", path[0] + Vector3(0.0, 0.5, 0.0), "lamp", 1.2, 2.5)
		lamp("speck", path[-1] + (path[-2] - path[-1]).normalized() * 0.35 + Vector3(0.0, 0.15, 0.0), "lamp", 2.2, 2.6)
	else:
		gone("first")
		gone("speck")


func _ray_node(name: String, halo: bool) -> MeshInstance3D:
	var col := pm.colour(self, "lamp")
	var n := look_node(Color(col.r, col.g, col.b, 0.3) if halo else Color(col.lightened(0.45), 0.95)) if pm.pl.bodies.visuals else MeshInstance3D.new()
	n.name = name
	node.add_child(n)
	_things[name] = n
	_made[name] = 1
	return n


## After so many turns the stone that has to be turned next hums, and shows it.
func _hint() -> void:
	gone("hint")
	if ended() != 0 or not _day or num("turns") < int(rule("hint_from")) or lands in ["egg", "window"]:
		return
	var i := next_to_turn("egg")
	if i >= 0:
		lamp("hint", at_cell(stones()[i]) + Vector3(0.0, 2.0, 0.0), "crystal", 2.6, 2.4)


## The first stone on the way to `goal` that does not face as it ought to, -1 none.
func next_to_turn(goal: String) -> int:
	var all := ways_to(stones(), place("boulder"), goals(), goal)
	if all.is_empty():
		return -1
	for i: int in all[0]:                                    # (in the order in which the light comes to them)
		if faces(i) != int(all[0][i]):
			return i
	return -1


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": here(_v(tale_row().get("hears", doc["hears"]))), "reach": 1.7, "text": word("look")}]
	var out: Array = []
	for i in N:
		out.append({"key": "stone%d" % i, "at": _foot_of(i), "reach": 1.2, "text": word("turn" if i != 0 else "turn_first")})
	if _asked != "" and _asked == lands:
		out.append({"key": "lies", "at": _before(lands), "reach": 1.1, "text": word("let_lie")})
	return out


var _feet: Dictionary = {}

func _foot_of(i: int) -> Vector3:
	if not _feet.has(i):
		_feet[i] = at_cell(stones()[i])
	return _feet[i]


## Where one stands at the egg or the window.
func _before(goal: String) -> Vector3:
	var g := Vector2(goals()[goal])
	return here((g - g.normalized() * 0.85) * CELL)


func use(key: String) -> void:
	if key == "look":
		put("met", 1)
		show(word("met_title"), word("met_text"))
	elif key == "lies":
		_ask()
	elif not _day:
		say("by_night")
	else:
		_turn(int(key.trim_prefix("stone")))


func _turn(i: int) -> void:
	put("d%d" % i, (faces(i) + 1) % 8 + 1)
	put("turns", mini(num("turns") + 1, 999))
	cue("turn", _foot_of(i), -3.0)
	var had := lit.size()
	if not lit.has(i):
		_miss("dark")
		_hint()
		return
	_asked = ""
	_shine()
	if lands == "boulder":
		_miss("boulder")
	elif lit.size() > had:
		cue("takes", _foot_of(lit[-1]), 0.0, 1.0 + 0.12 * float(lit.size()))
		_once("takes")
	elif lands == "grass":
		_once("grass")
	_hint()
	if num("turns") == int(rule("hint_from")):
		say("hums")


func _once(key: String) -> void:
	if not _said.has(key):
		_said[key] = true
		tell(word(key))


func _miss(key: String) -> void:
	_once(key)
	put("off", mini(num("off") + 1, 99))
	if num("off") == 2:
		say("more")


func _ask() -> void:
	_asked = lands
	if lands == "egg":
		ask(word("egg_title"), word("egg_text"), [{"id": "egg", "text": word("leave_it")}, {"id": "leave", "text": word("go_on")}])
	else:
		ask(word("window_title"), word("window_text"), [{"id": "window", "text": word("leave_it")}, {"id": "leave", "text": word("go_on")}])


func chose(c: String) -> void:
	if c == lands and c in ["egg", "window"]:
		for i in N:
			put("d%d" % i, faces(i) + 1)
		end(c)


func near(dt: float, _p: Vector3) -> void:
	_look -= dt
	if _look <= 0.0:
		_look = 1.0
		if _day != in_hours():
			_day = not _day
			_shine()
			_hint()
		_dull = dull()
	if _day and _dull and ended() == 0 and num("met") != 0:
		_once("lantern")
	for i in N:
		var to := float(faces(i))
		var left := fposmod(to - _face[i], 8.0)
		if left > 0.001:
			_face[i] = fposmod(_face[i] + minf(left, dt * 4.0), 8.0)
			var n := get_thing("stone%d" % i)
			if n != null:
				n.global_transform = Transform3D(Basis(Vector3.UP, yaw + _face[i] * PI * 0.25), _foot_of(i))
	if ended() == 0:
		if _day and num("met") != 0 and lands in ["egg", "window"] and _asked != lands and time - _since > rule("lies_s"):
			cue("lies", _before(lands), 0.0)
			_ask()
	elif has_thing("chick"):
		_chick(dt)


## It hops along the beam from the egg to the first stone, and back again.
func _chick(dt: float) -> void:
	var n := get_thing("chick")
	n.visible = _day
	if not _day:
		return
	_hop += dt * 0.7
	var long_ := 0.0
	for k in path.size() - 1:
		long_ += path[k].distance_to(path[k + 1])
	var along := pingpong(_hop, long_)
	for k in range(path.size() - 1, 0, -1):
		var d := path[k].distance_to(path[k - 1])
		if along > d and k > 1:
			along -= d
			continue
		var way := (path[k - 1] - path[k]).normalized() * (1.0 if fposmod(_hop, long_ * 2.0) < long_ else -1.0)
		n.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), path[k].lerp(path[k - 1], clampf(along / maxf(d, 0.01), 0.0, 1.0)) + Vector3(0.0, 0.03 + 0.22 * absf(sin(_hop * 6.0)), 0.0))
		return


# ------------------------------------------------------------------ how it is drawn (true metres)

## The plate that stays: round, with eight notches cut into its rim.
static func _draw_foot(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.5, -0.1), Vector2(0.5, 0.07), Vector2(0.46, 0.11), Vector2(0.0, 0.12)]), 24, "stone", 0.95)
	for q in 8:
		var a := TAU * float(q) / 8.0
		f.box(Vector3(sin(a) * 0.43, 0.115, cos(a) * 0.43), Vector3(0.035, 0.02, 0.1), "dark", 1.0, Basis(Vector3.UP, a))


## A drum with a pointer, an iron collar, and in that the crystal: one broad face polished, the others as they grew. It looks along +z.
static func _draw_crystal(f: PoiFine, more: Dictionary) -> void:
	var n := int(more["n"])
	var on: bool = more["lit"]
	f.lathe(PackedVector2Array([Vector2(0.33, 0.11), Vector2(0.35, 0.15), Vector2(0.33, 0.3), Vector2(0.24, 0.34), Vector2(0.0, 0.35)]), 18, "timber", 1.5)
	f.lathe(PackedVector2Array([Vector2(0.355, 0.17), Vector2(0.365, 0.19), Vector2(0.355, 0.24)]), 18, "iron", 1.3)      # theme-lint: ok (a palette role of PoiStyle)
	f.box(Vector3(0.0, 0.16, 0.4), Vector3(0.07, 0.06, 0.16), "gold", 1.2, Basis.IDENTITY, 0.6)      # theme-lint: ok (a palette role of PoiStyle)
	for s: float in [-1.0, 1.0]:                             # two arms one takes hold of
		f.pole(Vector3(0.3 * s, 0.22, -0.05), Vector3(0.52 * s, 0.24, -0.1), 0.022, 0.026, "timber", 1.8, 7)
	var high := 1.5 + 0.06 * float(n % 3)
	var tone := 1.0 if on else 0.55
	var prof := PackedVector2Array([Vector2(0.15, 0.33), Vector2(0.235, 0.52), Vector2(0.24, high - 0.32), Vector2(0.13, high - 0.1), Vector2(0.0, high)])
	f.lathe(prof, 6, "crystal", tone, 0.8, Transform3D(Basis(Vector3.UP, 0.52), Vector3.ZERO), func(u: float, v: float) -> float: return 0.75 + 0.3 * absf(sin(u * 19.0)) + 0.15 * v)
	f.box(Vector3(0.0, 0.5 * (high + 0.2), 0.2), Vector3(0.27, high - 0.75, 0.035), "lamp" if on else "snow", 1.0 if on else 0.7)
	for q in 4:                                              # small ones at its foot
		var a := 2.3 + 1.1 * float(q)
		f.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.055, 0.16), Vector2(0.0, 0.26)]), 5, "crystal", tone * 0.9, 1.0, Transform3D(Basis(Vector3(cos(a), 0.0, -sin(a)), 0.45), Vector3(sin(a) * 0.16, 0.33, cos(a) * 0.16)))
	if n == 0:                                               # the first has a hook, for days without a sun
		f.pole(Vector3(0.0, 0.3, -0.24), Vector3(0.0, high + 0.35, -0.26), 0.02, 0.016, "iron", 1.4, 6)      # theme-lint: ok (a palette role of PoiStyle)
		f.pole(Vector3(0.0, high + 0.35, -0.26), Vector3(0.0, high + 0.33, 0.0), 0.016, 0.012, "iron", 1.4, 6)      # theme-lint: ok (a palette role of PoiStyle)


static func _lump(f: PoiFine, role: String, r: Vector3, mid_y: float, rough: float, tone: float, key: float) -> void:
	var ring := func(t: float, a: float) -> Vector3:
		var up := cos(PI * t)
		var s := sin(PI * t) * (1.0 + rough * (VoxelVolume.value_noise(cos(a) * 1.7 + key, sin(a) * 1.7 + up * 2.1, 7) - 0.5) * 2.0)
		return Vector3(cos(a) * s * r.x, mid_y + up * r.y * (1.0 + rough * 0.3 * sin(a * 2.0 + key)), sin(a) * s * r.z)
	var light := func(t: float, a: float) -> float: return tone * (1.12 - 0.4 * t + 0.12 * sin(a * 5.0 + t * 9.0))
	f.skin(9, 14, role, ring, light)


static func _draw_boulder(f: PoiFine, _more: Dictionary) -> void:
	_lump(f, "stone", Vector3(0.66, 0.78, 0.6), 0.72, 0.3, 1.0, 3.0)
	_lump(f, "stone", Vector3(0.34, 0.3, 0.3), 0.1, 0.3, 0.9, 8.0)
	for q in 9:
		var a := float(q) * 2.4
		f.box(Vector3(sin(a) * 0.3, 1.4 - 0.05 * float(q % 3), cos(a) * 0.26), Vector3(0.2, 0.05, 0.17), "moss", f.rr(1.1, 1.6), Basis(Vector3.UP, a), 0.7)


## An egg of stone in a nest of its own rubble, a crack down its front with something behind it; or open, and full of points.
static func _draw_egg(f: PoiFine, more: Dictionary) -> void:
	for q in 13:
		var a := TAU * float(q) / 13.0
		f.box(Vector3(sin(a) * 0.62, 0.03, cos(a) * 0.62), Vector3(f.rr(0.18, 0.32), f.rr(0.12, 0.24), f.rr(0.14, 0.24)), "stone", f.rr(0.7, 1.0), Basis(Vector3.UP, a), 0.7)
	if bool(more["open"]):
		f.lathe(PackedVector2Array([Vector2(0.28, 0.0), Vector2(0.48, 0.2), Vector2(0.54, 0.45), Vector2(0.52, 0.62), Vector2(0.43, 0.6), Vector2(0.42, 0.4), Vector2(0.3, 0.18), Vector2(0.0, 0.1)]), 16, "stone2", 1.7)
		for q in 30:
			var a := float(q) * 2.4
			var r := 0.07 * sqrt(float(q))
			f.lathe(PackedVector2Array([Vector2(0.035, 0.0), Vector2(0.04, 0.1), Vector2(0.0, 0.2)]), 5, "crystal", f.rr(0.7, 1.1), 1.0, Transform3D(Basis(Vector3(cos(a), 0.0, -sin(a)), -0.5 * r / 0.4), Vector3(sin(a) * r, 0.14 + r * r * 1.3, cos(a) * r)))
		for q in 15:                                           # its broken edge
			var a := TAU * float(q) / 15.0
			f.box(Vector3(sin(a) * 0.475, 0.62, cos(a) * 0.475), Vector3(f.rr(0.18, 0.26), f.rr(0.06, 0.2), 0.08), "stone2", f.rr(1.5, 1.8), Basis(Vector3.UP, a) * Basis(Vector3.BACK, f.rr(-0.4, 0.4)), 0.35)
		var cap := Transform3D(Basis(Vector3.BACK, 2.3), Vector3(1.05, 0.42, 0.1))
		f.lathe(PackedVector2Array([Vector2(0.46, 0.0), Vector2(0.44, 0.2), Vector2(0.3, 0.42), Vector2(0.0, 0.54)]), 14, "stone2", 1.5, 1.0, cap)
		f.lathe(PackedVector2Array([Vector2(0.0, 0.3), Vector2(0.24, 0.2), Vector2(0.4, 0.0)]), 14, "crystal", 0.7, 1.0, cap)
		return
	f.lathe(PackedVector2Array([Vector2(0.24, -0.02), Vector2(0.44, 0.16), Vector2(0.54, 0.42), Vector2(0.52, 0.72), Vector2(0.4, 1.02), Vector2(0.22, 1.24), Vector2(0.0, 1.32)]), 22, "stone2", 1.6, 1.0, Transform3D.IDENTITY,
		func(u: float, v: float) -> float: return 0.88 + 0.2 * VoxelVolume.value_noise(u * 22.0, v * 9.0, 3))
	var was := Vector3(0.02, 1.18, 0.29)
	for q in 6:                                              # the crack, from above to half way down
		var y := 1.18 - 0.13 * float(q + 1)
		var r := [0.38, 0.45, 0.5, 0.525, 0.54, 0.54][q] as float
		var to := Vector3(0.07 * (1.0 if q % 2 == 0 else -1.0), y, r + 0.012)
		f.pole(was, to, 0.03, 0.03 if q < 5 else 0.01, "crystal", 1.0, 5)
		was = to
	f.lathe(PackedVector2Array([Vector2(0.07, -0.06), Vector2(0.08, 0.06), Vector2(0.0, 0.2)]), 6, "crystal", 1.1, 1.0, Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.0, 0.94, 0.43)))


## The front of somebody's house with one window, toward +z: a hen house, a miner's, or what is left of one.
static func _draw_house(f: PoiFine, more: Dictionary) -> void:
	var what := String(more["what"])
	var bright: bool = more["bright"]
	var wide := 1.25
	var high := 2.3
	var wall := "plank" if what == "hens" else ("stone" if what == "ruin" else "wall")
	for row in 10:                                           # courses, left out where the window is
		var y := 0.1 + 0.23 * float(row)
		if y > high:
			break
		for q in 5:
			var x := -wide + 0.5 * float(q) + 0.25 + (0.12 * (1.0 if row % 2 == 0 else -1.0) if what == "ruin" and (y < 0.85 or y > 1.6) else 0.0)
			if absf(x) < 0.3 and y > 0.85 and y < 1.6:
				continue
			if what == "ruin" and y > 1.75 + 0.5 * sin(float(q) * 2.2):
				continue
			if what == "hens" and y > 1.9:
				continue
			f.box(Vector3(x, y, 0.0), Vector3(0.505 if what != "ruin" else f.rr(0.44, 0.5), 0.236, 0.16 if what != "ruin" else f.rr(0.2, 0.3)), wall, f.rr(0.92, 1.1) * (1.25 if what != "miner" else 1.0))
	for s: float in [-1.0, 1.0]:                             # the side walls run back a little
		if what != "ruin" or s < 0.0:
			f.box(Vector3(s * wide, 1.0 if what != "ruin" else 0.55, -0.42), Vector3(0.14, 2.1 if what != "ruin" else 1.1, 0.8), wall, 0.85)
		f.box(Vector3(s * 0.29, 1.22, 0.04), Vector3(0.09, 0.86, 0.2), "timber", 1.6)
	f.box(Vector3(0.0, 1.67, 0.04), Vector3(0.7, 0.1, 0.22), "timber", 1.6)
	f.box(Vector3(0.0, 0.79, 0.07), Vector3(0.9, 0.07, 0.3), "timber", 1.9)
	if what != "ruin":
		f.box(Vector3(0.0, 1.98 if what == "hens" else 2.38, -0.02), Vector3(2.62, 0.3, 0.12), wall, 1.05)
		f.box(Vector3(0.0, 1.2, -0.86), Vector3(2.6, 2.7 if what == "miner" else 2.4, 0.1), wall, 0.9)
		f.box(Vector3(0.0, 1.22, -0.03), Vector3(0.64, 0.8, 0.03), "lamp" if bright else "dark", 1.0)
		f.box(Vector3(0.0, 1.22, 0.0), Vector3(0.035, 0.8, 0.04), "timber", 1.5)
		f.box(Vector3(0.0, 1.22, 0.0), Vector3(0.64, 0.035, 0.04), "timber", 1.5)
		for row in 6:                                          # half a roof
			f.box(Vector3(0.0, (2.0 if what == "hens" else 2.34) + 0.15 * float(row), 0.28 - 0.2 * float(row)), Vector3(2.95, 0.07, 0.3), "roof", 1.0 + 0.12 * float(row % 2), Basis(Vector3.RIGHT, 0.62))
	if what == "hens":
		f.box(Vector3(0.82, 0.42, 0.09), Vector3(0.34, 0.44, 0.03), "dark", 1.0)
		f.box(Vector3(0.82, 0.12, 0.42), Vector3(0.3, 0.03, 0.72), "plank", 1.4, Basis(Vector3.RIGHT, 0.42))
		for q in 5:
			f.box(Vector3(0.82, 0.01 + 0.06 * float(q) + 0.03, 0.68 - 0.13 * float(q)), Vector3(0.3, 0.025, 0.025), "timber", 1.6, Basis(Vector3.RIGHT, 0.42))
	elif what == "miner":
		for s: float in [-1.0, 1.0]:
			f.box(Vector3(s * 0.55, 1.22, 0.11), Vector3(0.4, 0.84, 0.035), "door", 1.3)
			f.box(Vector3(s * 0.55, 1.22, 0.135), Vector3(0.06, 0.78, 0.02), "door", 1.8, Basis(Vector3.BACK, 0.42 * s))
		for q in 3:
			var x := -0.19 + 0.19 * float(q)
			f.lathe(PackedVector2Array([Vector2(0.05, 0.82), Vector2(0.075, 0.95), Vector2(0.0, 0.94)]), 8, "rust", 1.3, 1.0, Transform3D(Basis.IDENTITY, Vector3(x, 0.0, 0.14)))
			for w in 5:
				var a := float(w) * 1.3
				var tip := Vector3(x + sin(a) * 0.06, 1.04 + 0.03 * float(w % 3) if bright else 0.93, 0.14 + cos(a) * 0.06)
				f.pole(Vector3(x, 0.93, 0.14), tip, 0.006, 0.004, "leaf", 2.0, 4)
				if bright:
					f.box(tip, Vector3.ONE * 0.04, "accent", 1.2, Basis(Vector3(1.0, 1.0, 0.0).normalized(), a))
	else:
		f.box(Vector3(0.95, 0.12, 0.45), Vector3(0.5, 0.26, 0.34), "stone", 0.9, Basis(Vector3.UP, 0.5), 0.85)
		f.box(Vector3(-0.7, 0.07, 0.5), Vector3(0.36, 0.2, 0.3), "stone", 1.0, Basis(Vector3.UP, 1.2), 0.85)


## The size of a hen, and mostly light.
static func _draw_chick(f: PoiFine, _more: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(0.04 * s, 0.1, 0.0), Vector3(0.05 * s, 0.0, 0.01), 0.008, 0.007, "gold", 1.3, 5)      # theme-lint: ok (a palette role of PoiStyle)
		f.box(Vector3(0.05 * s, 0.005, 0.03), Vector3(0.05, 0.01, 0.07), "gold", 1.3)      # theme-lint: ok (a palette role of PoiStyle)
		f.box(Vector3(0.115 * s, 0.19, -0.02), Vector3(0.03, 0.09, 0.13), "lamp", 0.85, Basis(Vector3.UP, 0.3 * s), 0.7)
		f.box(Vector3(0.045 * s, 0.335, 0.125), Vector3(0.022, 0.028, 0.02), "dark", 1.0)
	f.lathe(PackedVector2Array([Vector2(0.03, 0.08), Vector2(0.1, 0.12), Vector2(0.12, 0.19), Vector2(0.09, 0.25), Vector2(0.0, 0.28)]), 12, "lamp", 1.0, 1.25)
	f.lathe(PackedVector2Array([Vector2(0.03, 0.24), Vector2(0.075, 0.28), Vector2(0.08, 0.33), Vector2(0.05, 0.38), Vector2(0.0, 0.4)]), 12, "lamp", 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.075)))
	f.box(Vector3(0.0, 0.32, 0.17), Vector3(0.035, 0.025, 0.06), "gold", 1.4, Basis(Vector3.RIGHT, 0.2), 0.5)      # theme-lint: ok (a palette role of PoiStyle)
	for q in 3:
		f.box(Vector3(-0.02 + 0.02 * float(q), 0.42, 0.06 + 0.01 * float(q)), Vector3(0.008, 0.06, 0.012), "lamp", 1.0, Basis(Vector3.BACK, 0.3 - 0.3 * float(q)))
		f.box(Vector3(-0.03 + 0.03 * float(q), 0.24, -0.16), Vector3(0.03, 0.02, 0.1), "lamp", 0.9, Basis(Vector3.RIGHT, 0.5))


static func _draw_speck(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.04, 0.008), Vector2(0.0, 0.01)]), 6, "lamp", 1.0, 0.8)


## A piece of the beam. (FirstLooks draws one behind the loading card.)
static func look_node(col: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	if _ray == null:
		_ray = BoxMesh.new()
	n.mesh = _ray
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
