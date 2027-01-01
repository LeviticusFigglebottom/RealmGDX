extends PlaceMoment
## The blight heart: the ring of salt. Out before the crater the black has come over a round of ground, and in it three things still stand, a near
## one, a middling one and a far one. He takes up a sack with a slit in it, and from then on there is a white line behind him, for as long as he
## walks and the sack holds. Where the line meets itself the ring is closed: what stands in it stays, and so does the green, in just the form he
## walked. One or two of them in it is one end, all three the other. Empty before that, or a ring round nothing, and he begins again; after the
## second time hazel wands stand where he might walk.
## Kept: `met`, `lost` (sacks gone for nothing), `won`, `n` and `p0`.. (the ring, each corner as one number: see `_keep`).

const Room := preload("res://world/wild/moments/moment_room.gd")
const Green := preload("res://world/pois/bodies/poi_green.gd")
const STEP := 0.5                         # a pinch of salt so often
const BLACK_M := 8.6                      # so far round its middle the ground is black
const CORNERS := 60                       # of a kept ring, at the most
const SIDES := 16

enum {QUIET, WALKS, DONE}

var mid_ := Vector3.INF
var mode := QUIET
var pts: PackedVector2Array = []          # the line, in the field's own metres: x to its right, y toward its front
var left := 0.0                           # what the sack still holds, in metres
var _floor := INF
var _told := 0
var _end_at := 0.0
var _tufts: Array = []                    # [where, how large] of what comes up


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, BLACK_M - 1.2)
	mode = QUIET
	pts = []
	gone("salt")
	gone("peg")
	if ended() == 0 and num("won") != 0:
		mode = DONE
		_end_at = time + 1.0
	_lay()


# ------------------------------------------------------------------ the field

func here(q: Vector2) -> Vector3:
	var w := PoiBody.turn(q, yaw)
	return foot(mid_ + Vector3(w.x, 0.0, w.y))


func field(p: Vector3) -> Vector2:
	return PoiBody.turn(Vector2(p.x - mid_.x, p.z - mid_.z), -yaw)


func things() -> Array:
	return tale_row().get("things", doc["things"])


static func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


func sack_at() -> Vector2:
	return _v(doc["sack"])


## The shortest round that has these of the three in it, `off` metres clear of each, from the sack and back to it.
func round_of(which: Array, off: float) -> PackedVector2Array:
	return shortest(sack_at(), which.map(func(i: int) -> Vector2: return _v(things()[i]["at"])), off)


static func shortest(start: Vector2, round_what: Array, off: float) -> PackedVector2Array:
	var all := PackedVector2Array([start])
	for at_: Vector2 in round_what:
		for q in SIDES:
			all.append(at_ + Vector2.from_angle(TAU * float(q) / float(SIDES)) * off)
	var hull := Geometry2D.convex_hull(all)
	hull.remove_at(hull.size() - 1)
	var from := 0
	for i in hull.size():
		if hull[i].distance_to(start) < hull[from].distance_to(start):
			from = i
	return hull.slice(from) + hull.slice(0, from)


static func long(ring: PackedVector2Array) -> float:
	var out := 0.0
	for i in ring.size():
		out += ring[i].distance_to(ring[(i + 1) % ring.size()])
	return out


func inside(ring: PackedVector2Array) -> Array[int]:
	var out: Array[int] = []
	for i in things().size():
		if Geometry2D.is_point_in_polygon(_v(things()[i]["at"]), ring):
			out.append(i)
	return out


## The ring that is kept, or, when an end was set without one, a round such as he might have walked.
func ring() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in num("n"):
		var v := num("p%d" % i)
		out.append(Vector2(float(floori(float(v) / 1000.0)) - 500.0, float(v % 1000) - 500.0) * 0.1)
	if out.is_empty() and ended() != 0:
		return round_of([0, 1, 2] if String(end_row()["id"]) == "all" else [0, 1], 1.2)
	return out


func _keep(line: PackedVector2Array) -> void:
	var n := mini(line.size(), CORNERS)
	put("n", n)
	for i in n:
		var q := line[i * line.size() / n] * 10.0
		put("p%d" % i, (roundi(q.x) + 500) * 1000 + roundi(q.y) + 500)


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	var line := ring()
	var closed := line.size() > 2
	var saved: Array[int] = [0, 1, 2]
	if closed:
		saved = inside(line)
	for i in things().size():
		var q := _v(things()[i]["at"])
		var what := String(things()[i]["what"])
		var dead := not i in saved
		var high := 5.0 if what == "tree" else 2.9
		carved("stands%d" % i, here(q), yaw + float(things()[i].get("turn", 0.0)), Vector2(2.4, 2.4) if what == "tree" else Vector2(1.5, 1.5), high, func(c: PoiCanvas) -> void:
			_draw(c, what, dead), true, int(dead))
	_sheet(line)
	_grow(line)
	if closed:
		_line_of(line)
	var who: Dictionary = tale_row().get("who", doc["who"])
	if ended() == 0:
		var w := here(_v(doc["stands"]))
		folk("warden", who, w, StandIns.yaw_to(w, here(sack_at() + Vector2(0.0, 1.5))), String(who.get("does", "lean_rest")))
	if mode == QUIET and ended() == 0:
		_sack()
	else:
		gone("sack")
	if tale_row().has("sits") and (ended() == 0 or 0 in saved):      # he has his bench, or he has gone to stand somewhere else
		var b := here(_v(things()[0]["at"]))
		folk("old", tale_row()["sits"], b + Vector3(0.0, 0.0, 0.06).rotated(Vector3.UP, yaw), yaw + float(things()[0].get("turn", 0.0)), "sit")
		folks.seat("old")
	_wands()


func _sack() -> void:
	carved("sack", here(sack_at()), yaw + 0.5, Vector2(0.6, 0.6), 1.1, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "sack", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_sack}))


func _wands() -> void:
	if ended() != 0 or num("won") != 0 or num("lost") < int(rule("wands_from")):
		gone("wands")
		return
	var at_all: Array[Transform3D] = []
	var way := round_of([0, 1, 2], rule("wand_off"))      # theme-lint: ok (a hazel stick, a name of this script's own)
	var since := 0.0
	for i in range(1, way.size()):
		since += way[i].distance_to(way[i - 1])
		while since > 0.0:
			at_all.append(Transform3D(Basis(Vector3.UP, float(i)) * Basis(Vector3.RIGHT, 0.06), here(way[i] - (way[i] - way[i - 1]).normalized() * minf(since, way[i].distance_to(way[i - 1])))))
			since -= 3.4
	many("wands", at_all, Vector2(0.4, 0.4), 1.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "wand", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_wand}), at_all.size(), true)      # theme-lint: ok (a hazel stick, a name of this script's own)


## The line itself, one pinch beside the other, each lying the way he went.
func _line_of(line: PackedVector2Array) -> void:
	var at_all: Array[Transform3D] = []
	for i in line.size():
		var to := line[(i + 1) % line.size()]
		var n := maxi(roundi(line[i].distance_to(to) / STEP), 1)
		for k in n:
			at_all.append(_pinch(line[i].lerp(to, float(k) / float(n)), to - line[i]))
	many("line", at_all, Vector2(0.5, 0.5), 0.4, _draw_pinch, at_all.size(), true)


func _pinch(q: Vector2, way: Vector2) -> Transform3D:
	var w := PoiBody.turn(way, yaw)
	return Transform3D(Basis(Vector3.UP, atan2(w.x, w.y)), here(q) + Vector3(0.0, 0.02, 0.0))


## The black, as a skin over the ground: it ends raggedly, leaves the three things a hand of green each, and, when the ring is closed, the ring.
func _sheet(line: PackedVector2Array) -> void:
	var key := hash([line, ended()])
	if has_thing("black") and _made.get("black") == key:
		return
	gone("black")
	var n := MeshInstance3D.new()
	n.name = "black"
	if pm.pl.bodies.visuals:
		var side := BLACK_M * 2.0 + 3.0
		var cells := 40
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in cells + 1:
			for i in cells + 1:
				var q := Vector2(float(i) / float(cells) - 0.5, float(k) / float(cells) - 0.5) * side
				var w := PoiBody.turn(q, yaw)
				var p := mid_ + Vector3(w.x, 0.0, w.y)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(float(i), float(k)) / float(cells))
				st.add_vertex(Vector3(w.x, PlaceMoments.ground(lv, p) - mid_.y + 0.035, w.y))
		for k in cells:
			for i in cells:
				var o := k * (cells + 1) + i
				for v: int in [o, o + 1, o + cells + 1, o + 1, o + cells + 2, o + cells + 1]:
					st.add_index(v)
		_skin(n, st, ImageTexture.create_from_image(_black(line, side)))
	node.add_child(n)
	n.global_position = mid_
	_things["black"] = n
	_made["black"] = key


func _black(line: PackedVector2Array, side: float) -> Image:
	const PX := 168
	var c := PoiCanvas.new(pm._style(self), Vector2(0.5, 0.5), 0.5, 0.5, 1, "intact", "low")
	var dark: Color = c.pal.color_of(c.ids("char")[0]).darkened(0.72)
	var pale: Color = c.pal.color_of(c.ids("ash")[1]).darkened(0.72)
	var im := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	for y in PX:
		var row := (float(y) + 0.5) / float(PX) * side - side * 0.5
		var cuts: Array[float] = []                          # where the ring crosses this row
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			if (a.y > row) != (b.y > row):
				cuts.append(a.x + (row - a.y) / (b.y - a.y) * (b.x - a.x))
		cuts.sort()
		for x in PX:
			var q := Vector2((float(x) + 0.5) / float(PX) * side - side * 0.5, row)
			var rough := VoxelVolume.value_noise(q.x * 1.3, q.y * 1.3, 31)
			var fine_ := VoxelVolume.value_noise(q.x * 5.0, q.y * 5.0, 47)
			var a := clampf((BLACK_M - 1.3 * rough - 0.5 * fine_ - q.length()) * 1.6, 0.0, 1.0)
			var over_ := 0
			for cut in cuts:
				over_ += int(cut < q.x)
			if over_ % 2 == 1:
				a = 0.0
			elif line.is_empty():
				for t: Dictionary in things():
					a *= clampf((q.distance_to(_v(t["at"])) - 0.9 - 0.5 * rough) * 2.5, 0.0, 1.0)
			var vein := absf(VoxelVolume.value_noise(q.x * 1.9 + 40.0, q.y * 1.9, 53) - 0.5)
			var col := dark.lerp(pale, clampf(1.0 - vein * 14.0, 0.0, 1.0) * 0.8 + 0.18 * fine_)
			im.set_pixel(x, y, Color(col.r, col.g, col.b, a * 0.96))
	return im


## Dead stalks where it is black, and where it is not any more, grass that comes up as he looks.
func _grow(line: PackedVector2Array) -> void:
	var dead: Array[Transform3D] = []
	_tufts = []
	var n := 0
	for k in 23:
		for i in 23:
			n += 1
			var q := Vector2(float(i) - 11.0, float(k) - 11.0) * 0.76 + Vector2(draw01("gx%d" % n, false) - 0.5, draw01("gz%d" % n, false) - 0.5) * 0.7
			var clear := q.length() < BLACK_M - 1.6 and things().all(func(t: Dictionary) -> bool: return q.distance_to(_v(t["at"])) > 1.0)
			if not clear:
				continue
			if line.size() > 2 and Geometry2D.is_point_in_polygon(q, line):
				_tufts.append([here(q), 0.7 + 0.6 * draw01("gs%d" % n, false), float(n)])
			elif n % 4 == 0 and q.distance_to(sack_at()) > 1.2:
				dead.append(Transform3D(Basis(Vector3.UP, float(n)).scaled(Vector3.ONE * (0.7 + 0.6 * draw01("gs%d" % n, false))), here(q)))
	many("dead", dead, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "stalk", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_stalk}), dead.size(), true)
	if _tufts.is_empty():
		gone("green")
		return
	var at_all: Array[Transform3D] = []
	for i in _tufts.size():
		at_all.append(_tuft(i, 1.0 if mode != DONE else 0.02))
	many("green", at_all, Vector2(0.6, 0.6), 0.7, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "tuft", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_tuft}), at_all.size(), true)


func _tuft(i: int, up: float) -> Transform3D:
	var s := float(_tufts[i][1])
	return Transform3D(Basis(Vector3.UP, float(_tufts[i][2])).scaled(Vector3(s, maxf(s * up, 0.02), s)), _tufts[i][0])


# ------------------------------------------------------------------ how it is drawn (true metres)

static func _draw(c: PoiCanvas, what: String, dead: bool) -> void:
	if what == "tree":
		if dead:
			Green.put(c, "snag", 0.0, 0.0, 3.0, 0.0)
		else:
			Green.put(c, "tree", 0.0, 0.0, 4.2, 0.0)
	PoiFine.put(c, what, Vector3.ZERO, Basis.IDENTITY, {"what": what, "dead": dead, "draw": _draw_thing, "stops": STOPS[what]})


const STOPS := {
	"beans": [[Vector3(0.0, 0.9, 0.0), Vector3(1.7, 1.8, 0.35)]],
	"swing": [[Vector3(-0.85, 1.1, 0.0), Vector3(0.14, 2.2, 0.5)], [Vector3(0.85, 1.1, 0.0), Vector3(0.14, 2.2, 0.5)]],
	"tree": [[Vector3(0.0, 0.9, 0.0), Vector3(0.34, 1.8, 0.34)]],
	"bench": [[Vector3(0.0, 0.3, -0.22), Vector3(1.5, 0.6, 0.3)]],
	"door": [[Vector3(0.0, 1.1, 0.0), Vector3(1.3, 2.2, 0.2)]],
	"grave": [[Vector3(0.0, 0.5, -0.9), Vector3(0.6, 1.0, 0.12)]],
	"hive": [[Vector3(0.0, 0.6, 0.0), Vector3(0.6, 1.2, 0.6)]],
	"well": [[Vector3(0.0, 0.45, 0.0), Vector3(1.3, 0.9, 1.3)]],
	"scarecrow": [[Vector3(0.0, 0.9, 0.0), Vector3(0.14, 1.8, 0.14)]]}


static func _draw_thing(f: PoiFine, more: Dictionary) -> void:
	var dead: bool = more["dead"]
	match String(more["what"]):
		"beans": _beans(f, dead)
		"swing": _swing(f, dead)
		"tree": _apples(f, dead)
		"bench": _bench(f, dead)
		"door": _door(f, dead)
		"grave": _grave(f, dead)
		"hive": _hive(f, dead)
		"well": _well(f, dead)
		"scarecrow": _scarecrow(f, dead)


static func _r(dead: bool, role: String) -> String:
	return "char" if dead else role


static func _leaf(f: PoiFine, p: Vector3, long_: float, way: Vector3, role: String, tone := 1.0) -> void:
	var side := way.cross(Vector3.UP).normalized() * long_ * 0.38
	var tip := p + way * long_ + Vector3(0.0, -long_ * 0.3, 0.0)
	var mid_p := p + way * long_ * 0.45 + Vector3(0.0, long_ * 0.12, 0.0)
	for s: float in [-1.0, 1.0]:
		for face: float in [-1.0, 1.0]:
			var core := mid_p - Vector3(0.0, face, 0.0)
			f.tri(p, mid_p + side * s, tip, core, f.shade(role, p, tone * 0.85), f.shade(role, mid_p, tone * (1.1 if s > 0.0 else 0.95)), f.shade(role, tip, tone), f._uv(role))


## Four poles leant together in pairs under a fifth, and beans up them to the top.
static func _beans(f: PoiFine, dead: bool) -> void:
	var wood := _r(dead, "timber")
	for x: float in [-0.72, 0.0, 0.72]:
		for s: float in [-1.0, 1.0]:
			var lo := Vector3(x, -0.1, 0.38 * s)
			var hi := Vector3(x + 0.03 * s, 1.95, -0.06 * s)
			f.pole(lo, hi, 0.022, 0.016, wood, 1.1)
			for q in 26:
				var t := 0.04 + 0.95 * float(q) / 26.0
				if dead and (q % 4 != 0 or t > 0.7):
					continue
				var a := float(q) * 2.1 + x * 3.0 + s
				var p := lo.lerp(hi, t)
				_leaf(f, p, f.rr(0.13, 0.2) * (1.0 - 0.3 * t), Vector3(sin(a), 0.1, cos(a)), _r(dead, "leaf" if q % 3 != 0 else "moss"), f.rr(1.9, 2.8))
				if not dead and q % 5 == 2:
					var d := p + Vector3(sin(a), 0.0, cos(a)) * 0.07
					f.pole(d, d + Vector3(0.015, -0.19, 0.0), 0.011, 0.006, "moss", 1.9, 5)
				if not dead and q % 9 == 4:
					f.box(p + Vector3(sin(a + 1.0), 0.0, cos(a + 1.0)) * 0.08, Vector3.ONE * 0.035, "accent", 1.1)
	f.pole(Vector3(-0.95, 1.93, 0.0), Vector3(0.95, 1.95, 0.0), 0.02, 0.017, wood)
	f.lathe(PackedVector2Array([Vector2(0.95, -0.05), Vector2(0.55, 0.06), Vector2(0.0, 0.1)]), 14, _r(dead, "soil"), 1.0, 0.55)


static func _swing(f: PoiFine, dead: bool) -> void:
	var wood := _r(dead, "timber")
	for x: float in [-0.85, 0.85]:
		for s: float in [-1.0, 1.0]:
			f.pole(Vector3(x * 1.06, -0.12, 0.5 * s), Vector3(x, 2.18, 0.03 * s), 0.05, 0.042, wood, 1.15, 7)
		f.pole(Vector3(x * 1.03, 0.75, -0.36), Vector3(x * 1.03, 0.75, 0.36), 0.028, 0.028, wood)
	f.pole(Vector3(-1.05, 2.16, 0.0), Vector3(1.05, 2.2, 0.0), 0.055, 0.05, wood, 1.2, 7)
	var lean := 0.0 if dead else 0.2                         # somebody has just got off
	for x: float in [-0.26, 0.26]:
		var knot := Vector3(x, 2.14, 0.0)
		if dead and x > 0.0:
			f.pole(knot, knot + Vector3(0.02, -0.5, 0.03), 0.014, 0.01, "char")
			continue
		f.pole(knot, Vector3(x, 0.52, lean), 0.013, 0.013, _r(dead, "rope"), 1.1)
		f.lathe(PackedVector2Array([Vector2(0.03, -0.05), Vector2(0.045, 0.0), Vector2(0.03, 0.05)]), 8, _r(dead, "rope"), 0.9, 1.0, Transform3D(Basis.IDENTITY, knot + Vector3(0.0, 0.04, 0.0)))
	if dead:
		f.box(Vector3(-0.2, 0.28, 0.0), Vector3(0.62, 0.035, 0.2), "char", 1.0, Basis(Vector3.BACK, 1.1))
	else:
		f.box(Vector3(0.0, 0.5, lean), Vector3(0.64, 0.035, 0.22), "plank", 1.25, Basis(Vector3.RIGHT, -0.12))
		f.box(Vector3(-0.2, 0.53, lean), Vector3(0.1, 0.05, 0.06), "cloth", 1.2)
	f.lathe(PackedVector2Array([Vector2(0.42, 0.0), Vector2(0.3, 0.02), Vector2(0.0, 0.024)]), 12, _r(dead, "path"), 0.9, 0.7)


## The tree is the country's own; these are what hangs in it and lies under it, and a ladder that somebody has left.
static func _apples(f: PoiFine, dead: bool) -> void:
	if not dead:
		for q in 15:
			var a := float(q) * 2.4
			var r := 0.45 + 0.35 * f.r01() + (0.5 if q > 8 else 0.0)
			var y := 0.055 if q > 8 else 1.75 + 1.1 * f.r01()
			f.lathe(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.045, -0.035), Vector2(0.06, 0.01), Vector2(0.04, 0.05), Vector2(0.0, 0.04)]), 8, "blood" if q % 3 != 0 else "accent", 1.5, 1.0, Transform3D(Basis.IDENTITY, Vector3(sin(a) * r, y, cos(a) * r)))
	for x: float in [-0.19, 0.19]:
		f.pole(Vector3(x + 0.55, -0.05, 0.75), Vector3(x * 0.7 + 0.2, 2.2, 0.12), 0.028, 0.022, _r(dead, "plank"), 1.2)
	for q in 7:
		var t := 0.12 + 0.125 * float(q)
		if dead and q in [2, 5]:
			continue
		var a := Vector3(0.36, -0.05, 0.75).lerp(Vector3(0.067, 2.2, 0.12), t)
		var b := Vector3(0.74, -0.05, 0.75).lerp(Vector3(0.333, 2.2, 0.12), t)
		f.pole(a, b, 0.016, 0.016, _r(dead, "plank"), 1.3, 5)


## A wall's width of planks with a back, worn bright where two people used to sit.
static func _bench(f: PoiFine, dead: bool) -> void:
	var wood := _r(dead, "plank")
	for q in 3:
		f.box(Vector3(0.0, 0.46, -0.16 + 0.15 * float(q)), Vector3(1.6, 0.045, 0.135), wood, 1.2 + 0.06 * float(q))
	for q in 2:
		f.box(Vector3(0.0, 0.7 + 0.17 * float(q), -0.29 - 0.03 * float(q)), Vector3(1.6, 0.13, 0.035), wood, 1.1, Basis(Vector3.RIGHT, -0.16))
	for x: float in [-0.68, 0.68]:
		f.box(Vector3(x, 0.2, -0.02), Vector3(0.07, 0.5, 0.36), _r(dead, "timber"), 1.1, Basis.IDENTITY, 0.9)
		f.box(Vector3(x, 0.62, -0.3), Vector3(0.06, 0.7, 0.05), _r(dead, "timber"), 1.0, Basis(Vector3.RIGHT, -0.16))
		f.box(Vector3(x, 0.66, -0.06), Vector3(0.06, 0.04, 0.44), _r(dead, "timber"), 1.3)
		f.box(Vector3(x, 0.56, 0.12), Vector3(0.045, 0.2, 0.045), _r(dead, "timber"), 1.0)


## A front door in its frame with a step before it, a mat, and as much of the wall as holds it up. There is no house.
static func _door(f: PoiFine, dead: bool) -> void:
	var post_ := _r(dead, "plank")
	for x: float in [-0.52, 0.52]:
		f.box(Vector3(x, 1.05, 0.0), Vector3(0.12, 2.16, 0.17), post_, 1.1)
		for q in 5:
			var high := f.rr(0.18, 0.26)
			var wide := 0.42 - 0.07 * float(q) + f.rr(-0.04, 0.04)
			f.box(Vector3(x + signf(x) * (0.06 + wide * 0.5), 0.02 + 0.23 * float(q), 0.0), Vector3(wide, high, 0.24), _r(dead, "wall" if q % 2 == 0 else "stone"), f.rr(0.85, 1.05), Basis(Vector3.UP, f.rr(-0.04, 0.04)))
	f.box(Vector3(0.0, 2.19, 0.0), Vector3(1.36, 0.15, 0.2), post_, 1.2)
	var leaf := _r(dead, "door")
	for q in 5:
		f.box(Vector3(-0.37 + 0.185 * float(q), 1.06, 0.0), Vector3(0.178, 2.04, 0.05), leaf, f.rr(2.0, 2.6))
	for y: float in [0.42, 1.68]:
		f.box(Vector3(-0.08, y, 0.035), Vector3(0.74, 0.06, 0.02), _r(dead, "iron"), 1.2)      # theme-lint: ok (a palette role of PoiStyle)
		f.box(Vector3(0.0, y, -0.035), Vector3(0.86, 0.12, 0.03), leaf, 1.7)
	f.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.065, 0.012), Vector2(0.05, 0.024), Vector2(0.038, 0.012), Vector2(0.05, 0.0)]), 12, _r(dead, "gold"), 1.1, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.32, 0.03)))      # theme-lint: ok (a palette role of PoiStyle)
	f.box(Vector3(0.33, 1.02, 0.05), Vector3(0.04, 0.15, 0.03), _r(dead, "iron"), 1.5)      # theme-lint: ok (a palette role of PoiStyle)
	f.box(Vector3(0.0, 0.02, 0.42), Vector3(1.15, 0.14, 0.5), _r(dead, "stone"), 1.1, Basis(Vector3.UP, 0.02), 0.95)
	f.box(Vector3(0.0, 0.1, 0.42), Vector3(0.66, 0.03, 0.34), _r(dead, "straw"), 0.85)


static func _grave(f: PoiFine, dead: bool) -> void:
	f.lathe(PackedVector2Array([Vector2(0.52, -0.06), Vector2(0.46, 0.08), Vector2(0.3, 0.19), Vector2(0.0, 0.23)]), 14, _r(dead, "moss"), 1.7, 1.75)
	f.box(Vector3(0.0, 0.46, -0.98), Vector3(0.5, 1.0, 0.07), _r(dead, "plank"), 1.15, Basis(Vector3.RIGHT, -0.06), 0.96)
	f.box(Vector3(0.0, 0.99, -1.01), Vector3(0.64, 0.06, 0.16), _r(dead, "timber"), 1.2, Basis(Vector3.RIGHT, 0.25))
	for q in 4:
		f.box(Vector3(-0.02 + 0.02 * float(q % 2), 0.8 - 0.1 * float(q), -0.935 - 0.006 * float(q)), Vector3(0.32 - 0.05 * float(q), 0.025, 0.012), "char", 1.0)
	for q in 16:
		var a := TAU * float(q) / 16.0
		var p := Vector3(cos(a) * 0.56, 0.03, sin(a) * 0.95)
		f.box(p, Vector3(0.14, 0.13, 0.12), _r(dead, "stone"), f.rr(1.0, 1.4), Basis(Vector3.UP, a), 0.7)
	if not dead:
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.075, 0.1), Vector2(0.05, 0.15), Vector2(0.06, 0.18)]), 10, "hide", 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, -0.55)))
		for q in 7:
			var a := float(q) * 2.4
			var head := Vector3(sin(a) * 0.1, 0.5 + 0.03 * float(q % 3), -0.55 + cos(a) * 0.1)
			f.pole(Vector3(0.0, 0.32, -0.55), head, 0.005, 0.005, "moss", 1.3, 4)
			f.box(head, Vector3.ONE * 0.055, "accent", 1.15, Basis(Vector3(1.0, 1.0, 0.0).normalized(), a))


## A skep of coiled straw on a stool, under a tile against the rain.
static func _hive(f: PoiFine, dead: bool) -> void:
	for q in 4:
		var a := TAU * (float(q) + 0.5) / 4.0
		f.pole(Vector3(sin(a) * 0.36, -0.06, cos(a) * 0.36), Vector3(sin(a) * 0.28, 0.5, cos(a) * 0.28), 0.03, 0.028, _r(dead, "timber"))
	f.lathe(PackedVector2Array([Vector2(0.0, 0.5), Vector2(0.44, 0.5), Vector2(0.45, 0.55), Vector2(0.0, 0.56)]), 18, _r(dead, "plank"), 1.2)
	var coil := PackedVector2Array()
	for q in 9:
		var t := float(q) / 9.0
		var r := 0.36 * pow(1.0 - t * t, 0.5) + 0.02
		coil.append_array(PackedVector2Array([Vector2(r, 0.56 + 0.62 * t), Vector2(r + 0.028, 0.56 + 0.62 * (t + 0.055))]))
	coil.append(Vector2(0.0, 1.2))
	f.lathe(coil, 20, _r(dead, "straw"), 1.15)
	f.lathe(PackedVector2Array([Vector2(0.05, 1.18), Vector2(0.06, 1.24), Vector2(0.0, 1.27)]), 8, _r(dead, "straw"), 0.9)
	f.box(Vector3(0.0, 0.6, 0.375), Vector3(0.14, 0.08, 0.03), "dark", 1.0)
	if not dead:
		for q in 14:
			var a := f.rr(-0.9, 0.9)
			f.box(Vector3(sin(a) * f.rr(0.42, 0.8), f.rr(0.55, 1.2), cos(a) * f.rr(0.42, 0.8)), Vector3(0.022, 0.016, 0.03), "gold" if q % 2 == 0 else "dark", 1.1, Basis(Vector3.UP, a))      # theme-lint: ok (a palette role of PoiStyle)


## Round, of dressed stones, with a roof no larger than a hat, and a bucket.
static func _well(f: PoiFine, dead: bool) -> void:
	for row in 3:
		for q in 11:
			var a := TAU * (float(q) + 0.5 * float(row % 2)) / 11.0
			f.box(Vector3(sin(a) * 0.62, 0.12 + 0.27 * float(row), cos(a) * 0.62), Vector3(0.345, 0.255, 0.24), _r(dead, "stone"), f.rr(0.85, 1.2), Basis(Vector3.UP, a), 0.96)
	f.lathe(PackedVector2Array([Vector2(0.48, 0.8), Vector2(0.78, 0.8), Vector2(0.78, 0.88), Vector2(0.48, 0.88), Vector2(0.48, 0.3)]), 22, _r(dead, "stone2"), 1.35)
	f.lathe(PackedVector2Array([Vector2(0.48, 0.42), Vector2(0.0, 0.42)]), 16, "water" if not dead else "dark", 0.9)
	for x: float in [-0.66, 0.66]:
		f.box(Vector3(x, 1.38, 0.0), Vector3(0.1, 1.1, 0.1), _r(dead, "timber"), 1.1)
	f.pole(Vector3(-0.72, 1.45, 0.0), Vector3(0.86, 1.45, 0.0), 0.05, 0.05, _r(dead, "timber"), 1.2, 8)
	for q in 5:
		f.pole(Vector3(-0.1 + 0.05 * float(q), 1.45, 0.055), Vector3(-0.07 + 0.05 * float(q), 1.45, -0.055), 0.06, 0.06, _r(dead, "rope"), 1.1, 8)
	for s: float in [-1.0, 1.0]:
		if dead and s > 0.0:
			continue
		for q in 4:
			f.box(Vector3(0.0, 2.2 - 0.1 * float(q), s * (0.08 + 0.14 * float(q))), Vector3(1.75, 0.035, 0.19), _r(dead, "roof"), 1.0 + 0.1 * float(q % 2), Basis(Vector3.RIGHT, s * 0.62))
	f.pole(Vector3(0.0, 1.4, 0.0), Vector3(0.0, 1.15, 0.0), 0.011, 0.011, _r(dead, "rope"))
	f.lathe(PackedVector2Array([Vector2(0.0, 0.9), Vector2(0.1, 0.9), Vector2(0.14, 1.12), Vector2(0.12, 1.12), Vector2(0.09, 0.93), Vector2(0.0, 0.93)]), 12, _r(dead, "plank"), 1.1)


## A coat on a cross, a sack for a face, and a better hat than most.
static func _scarecrow(f: PoiFine, dead: bool) -> void:
	f.pole(Vector3(0.0, -0.1, 0.0), Vector3(0.03, 1.85, 0.0), 0.04, 0.03, _r(dead, "timber"))
	f.pole(Vector3(-0.72, 1.36, 0.02), Vector3(0.72, 1.44, 0.02), 0.028, 0.024, _r(dead, "timber"))
	var coat := _r(dead, "cloth")
	f.lathe(PackedVector2Array([Vector2(0.34, 0.62), Vector2(0.27, 0.85), Vector2(0.2, 1.1), Vector2(0.23, 1.35), Vector2(0.15, 1.48), Vector2(0.06, 1.52)]), 14, coat, 1.0, 0.62)
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(0.14 * s, 1.4, 0.0), Vector3(0.58 * s, 1.37 + 0.04 * s, 0.03), 0.095, 0.11, coat, 0.95, 8)
		for q in 6:
			f.pole(Vector3(0.58 * s, 1.37 + 0.04 * s, 0.03), Vector3((0.78 + 0.02 * float(q)) * s, 1.3 + 0.045 * float(q), 0.03 + 0.05 * sin(float(q) * 2.0)), 0.008, 0.005, _r(dead, "straw"), 1.2, 4)
	for q in 3:
		f.box(Vector3(0.02, 1.32 - 0.17 * float(q), 0.145 + 0.012 * float(q)), Vector3(0.04, 0.04, 0.02), _r(dead, "gold"), 1.2)      # theme-lint: ok (a palette role of PoiStyle)
	f.lathe(PackedVector2Array([Vector2(0.06, 1.5), Vector2(0.13, 1.58), Vector2(0.155, 1.7), Vector2(0.12, 1.84), Vector2(0.0, 1.87)]), 12, _r(dead, "canvas"), 1.05)
	for x: float in [-0.055, 0.06]:
		f.box(Vector3(x, 1.72, 0.145), Vector3(0.03, 0.035, 0.02), "dark", 1.0)
	f.box(Vector3(0.005, 1.625, 0.14), Vector3(0.1, 0.014, 0.02), "dark", 1.0, Basis(Vector3.BACK, 0.16))
	f.lathe(PackedVector2Array([Vector2(0.14, 1.8), Vector2(0.34, 1.78), Vector2(0.34, 1.8), Vector2(0.16, 1.84), Vector2(0.13, 1.98), Vector2(0.0, 2.02)]), 16, _r(dead, "straw"), 0.95, 1.0, Transform3D(Basis(Vector3.BACK, -0.1), Vector3(-0.18, 0.02, 0.0)))


static func _draw_sack(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.24, 0.01), Vector2(0.31, 0.12), Vector2(0.29, 0.36), Vector2(0.2, 0.55), Vector2(0.07, 0.64), Vector2(0.06, 0.68), Vector2(0.16, 0.8), Vector2(0.13, 0.81), Vector2(0.03, 0.7)]), 16, "canvas", 1.05, 0.85, Transform3D.IDENTITY,
		func(u: float, v: float) -> float: return 1.0 - 0.16 * absf(sin(u * 25.0)) * (0.4 + v))
	f.lathe(PackedVector2Array([Vector2(0.075, 0.63), Vector2(0.095, 0.655), Vector2(0.075, 0.68)]), 10, "rope", 1.0, 0.9)
	f.box(Vector3(0.12, 0.13, 0.245), Vector3(0.1, 0.02, 0.03), "dark", 1.0, Basis(Vector3.UP, 0.4))
	f.lathe(PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.17, 0.02), Vector2(0.07, 0.07), Vector2(0.0, 0.12)]), 12, "snow", 1.0, 0.8, Transform3D(Basis.IDENTITY, Vector3(0.16, 0.0, 0.36)))


static func _draw_pinch(c: PoiCanvas) -> void:
	PoiFine.put(c, "pinch", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _pinch_of})


## Half a metre of salt as it runs out of a slit: a low ridge, and grains beside it.
static func _pinch_of(f: PoiFine, _more: Dictionary) -> void:
	for q in 5:
		var z := -0.23 + 0.115 * float(q)
		f.lathe(PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.07, 0.04), Vector2(0.0, 0.065)]), 8, "snow", 1.0, 1.0, Transform3D(Basis(Vector3.UP, float(q)), Vector3(0.025 * sin(float(q) * 2.3), 0.0, z)))
	for q in 7:
		f.box(Vector3(f.rr(-0.24, 0.24), 0.006, f.rr(-0.28, 0.28)), Vector3.ONE * 0.022, "snow", 1.0, Basis(Vector3.UP, float(q)))


static func _draw_wand(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(0.0, -0.1, 0.0), Vector3(0.02, 1.02, 0.0), 0.014, 0.008, "bone", 1.1)
	f.cloth(4, 2, func(u: float, v: float) -> Vector3: return Vector3(0.02 + 0.24 * u, 0.98 - 0.1 * v - 0.05 * u, 0.03 * sin(u * 6.0)), func(_u: float, _v: float) -> String: return "accent")


static func _draw_stalk(f: PoiFine, _more: Dictionary) -> void:
	for q in 4:
		var a := float(q) * 1.9
		var out_ := Vector3(sin(a), 0.0, cos(a))
		var h := 0.22 + 0.13 * float(q % 3)
		var knee := out_ * 0.05 + Vector3(0.0, h, 0.0)
		f.pole(Vector3.ZERO, knee, 0.012, 0.008, "char", 0.9, 5)
		f.pole(knee, knee + out_ * 0.13 + Vector3(0.0, 0.02, 0.0), 0.008, 0.005, "char", 0.9, 4)
		f.pole(knee + out_ * 0.13 + Vector3(0.0, 0.02, 0.0), knee + out_ * 0.17 - Vector3(0.0, 0.1, 0.0), 0.006, 0.01, "ash", 0.6, 4)


static func _draw_tuft(f: PoiFine, _more: Dictionary) -> void:
	for q in 15:
		var a := float(q) * 2.4
		var out_ := Vector3(sin(a), 0.0, cos(a))
		var p := out_ * 0.03 * sqrt(float(q)) * 1.6
		var h := f.rr(0.15, 0.32)
		var side := out_.cross(Vector3.UP) * 0.02
		var tip := p + out_ * h * 0.45 + Vector3(0.0, h, 0.0)
		var role := "moss" if q % 3 == 0 else "ground"
		for s: float in [-1.0, 1.0]:
			f.tri(p - side, p + side, tip, p + out_ * s, f.shade(role, p, 1.9), f.shade(role, p, 1.9), f.shade(role, tip, 3.6), f._uv(role))
	for q in 2:
		var a := float(q) * 2.7 + 0.5
		var head := Vector3(sin(a) * 0.13, 0.26 + 0.05 * float(q), cos(a) * 0.13)
		f.pole(head * Vector3(0.4, 0.0, 0.4), head, 0.005, 0.004, "leaf", 1.2, 4)
		f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.015), Vector2(0.0, 0.025)]), 6, "accent" if q == 0 else "snow", 1.1, 1.0, Transform3D(Basis.IDENTITY, head))


# ------------------------------------------------------------------ he walks

func spots() -> Array:
	if ended() != 0 or mode != QUIET:
		return []
	return [{"key": "take", "at": here(sack_at()), "reach": 1.5, "text": word("look" if num("met") == 0 else "take")}]


func use(_key: String) -> void:
	if num("met") == 0:
		put("met", 1)
		ask(word("met_title"), word("met_text"), [{"id": "go", "text": word("go")}, {"id": "leave", "text": word("not_yet")}])
	else:
		_begin()


func chose(_id: String) -> void:
	_begin()


func _begin() -> void:
	mode = WALKS
	gone("sack")
	left = rule("sack_m")
	pts = PackedVector2Array([field(me())])
	_told = 0
	var none_yet: Array[Transform3D] = []
	for i in int(left / STEP) + 1:
		none_yet.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), mid_ - Vector3(0.0, 3.0, 0.0)))
	many("salt", none_yet, Vector2(0.5, 0.5), 0.4, _draw_pinch, 0, true)
	put_one("salt", 0, _pinch(pts[0], Vector2(0.0, 1.0)))
	carved("peg", here(pts[0]) - Vector3(0.0, 0.01, 0.0), yaw, Vector2(0.5, 0.5), 1.5, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "wand", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_wand}))      # theme-lint: ok (a hazel stick, a name of this script's own)
	cue("sack", me(), 0.0)
	say("off" if num("lost") == 0 else "off_again")


func near(_dt: float, p: Vector3) -> void:
	if mode == DONE:
		if has_thing("green") and time < _end_at:
			var up := clampf(1.0 - (_end_at - time) / rule("green_s"), 0.0, 1.0)
			for i in _tufts.size():
				put_one("green", i, _tuft(i, clampf(up * 1.6 - 0.6 * draw01("up%d" % i, false), 0.0, 1.0)))
		elif ended() == 0:
			_over()
		return
	if mode != WALKS:
		return
	var q := field(p)
	var from := pts[-1]
	var d := from.distance_to(q)
	if d > 6.0:                                              # (nobody walks that in a frame)
		_lose("empty")
		return
	for i in int(d / STEP):
		_pour(from + (q - from) / d * STEP * float(i + 1))
		if mode != WALKS:
			return


func _pour(q: Vector2) -> void:
	pts.append(q)
	left -= STEP
	put_one("salt", pts.size() - 1, _pinch(q, q - pts[-2]))
	if pts.size() % 5 == 0:
		cue("runs", me(), -14.0)
	var by := meets()
	if by >= 0:
		_close(pts.slice(by))
	elif left <= 0.0:
		_lose("empty")
	elif _told == 0 and left < rule("sack_m") * 0.5:
		_told = 1
		say("half")
	elif _told == 1 and left < rule("low_m"):
		_told = 2
		say("low")


## Which earlier pinch the line has come back to, -1 none: near enough to the first, or across itself.
func meets() -> int:
	var now := pts[-1]
	for i in pts.size() - int(rule("least_m") / STEP):
		if pts[i].distance_to(now) <= (rule("meets_m") if i == 0 else STEP * 0.8):
			return i
	return -1


func _close(line: PackedVector2Array) -> void:
	if inside(line).is_empty():
		_lose("nothing")
		return
	_keep(line)
	put("won", 1)
	mode = DONE
	_end_at = time + rule("green_s")
	gone("salt")
	gone("peg")
	cue("closed", me(), 0.0)
	_lay()
	say("closed")


func _lose(why: String) -> void:
	put("lost", mini(num("lost") + 1, 99))
	mode = QUIET
	gone("salt")
	gone("peg")
	cue("wind", me(), 0.0)
	say(why)
	if num("lost") == 2:
		say("more")
	_sack()
	_wands()


func _over() -> void:
	var has := inside(ring())
	var kept: Array[String] = []
	var lost: Array[String] = []
	for i in things().size():
		(kept if i in has else lost).append(String(things()[i]["name"]))
	end("all" if lost.is_empty() else "kept", {"kept": _names(kept), "lost": _names(lost)})


func _names(of: Array[String]) -> String:
	return of[0] if of.size() == 1 else word("and").join(of)


static func _skin(n: MeshInstance3D, st: SurfaceTool, picture: Texture2D) -> void:
	n.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = picture
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One corner of the black, for FirstLooks, which draws it once behind the loading card.
static func look_node(picture: Texture2D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]:
		st.set_normal(Vector3.UP)
		st.set_uv(q)
		st.add_vertex(Vector3(q.x, 0.0, q.y))
	for v in 3:
		st.add_index(v)
	var n := MeshInstance3D.new()
	_skin(n, st, picture)
	return n
