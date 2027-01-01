extends PlaceMoment
## The sinkhole: four things. On firm ground beside the hole stands a small house without its front wall, and the edge is coming on from behind.
## Seven things are in it, two by two from the back to the front. He carries them out one at a time; whenever he sets one down in the grass the
## ground takes the next piece of the house with whatever stands there, and with the fourth the house goes. What each thing is he is told as he
## stands before it; what it is to them one sees in the face of whoever waits. Nothing is right: what stands outside is what there is.
## Kept: `met`, `o1`..`o4` (what came out, in that order, one more than its number), `fails` (carried about, and put back again).
## What he has in his arms when the game is loaded stands in its place again.

const Room := preload("res://world/wild/moments/moment_room.gd")
const Board := preload("res://world/wild/moments/moment_board.gd")
const R := 4.6
const WIDE := 2.75
const AT: Array[Vector2] = [Vector2(-1.0, -3.5), Vector2(1.0, -3.5), Vector2(-2.0, -1.85), Vector2(2.0, -1.85), Vector2(-1.0, -0.2), Vector2(1.0, -0.2), Vector2(0.0, 1.5)]
const ROW: Array[int] = [0, 0, 1, 1, 2, 2, 3]
const CUT: Array[float] = [-4.35, -2.7, -1.05, 0.6, 2.0]      # where one piece of the house ends and the next begins
const MOST := 4

var mid_ := Vector3.INF
var has := -1                             # what he has in his arms
var _spot: Array[Vector3] = []
var _lay_at := Vector3.ZERO
var _talk_at := Vector3.ZERO
var _falls: Dictionary = {}               # thing -> since when it goes down
var _over := -1.0                         # since when the house is gone
var _floor := INF
var _groan := 3.0
var _cat: Dictionary = {}


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, R)
		_spot.clear()
		for q in AT:
			_spot.append(pt(q.x, q.y))
		_lay_at = pt(0.0, 3.4)
		_talk_at = pt(1.75, 3.5) if tale != 2 else pt(0.0, 3.2)
	has = -1
	_falls = {}
	_over = time if steps() >= MOST and ended() == 0 else -1.0
	_lay()


func pt(x: float, z: float) -> Vector3:
	var q := PoiBody.turn(Vector2(x, z), yaw)
	return foot(mid_ + Vector3(q.x, 0.0, q.y))


func things() -> Array:
	return tale_row().get("things", doc["things"])


## What came out, in its order.
func out() -> Array[int]:
	var got: Array[int] = []
	for q in MOST:
		if num("o%d" % (q + 1)) != 0:
			got.append(num("o%d" % (q + 1)) - 1)
	return got


func steps() -> int:
	return out().size()


static func still_in(i: int, outside: Array) -> bool:
	return not outside.has(i) and ROW[i] >= outside.size()


## How it ends with these four: three or more that are worth something, three or more that were in somebody's hands every day; two and two, the first decides.
static func verdict(four: Array, rows: Array) -> String:
	var worth := 0
	for i: int in four:
		worth += int((rows[i] as Dictionary)["worth"])
	if worth * 2 == four.size():
		return "worth" if int((rows[int(four[0])] as Dictionary)["worth"]) == 1 else "dear"
	return "worth" if worth * 2 > four.size() else "dear"


## The fewest things carried out (in their order) after which `done` holds; for the walkthrough.
static func plan(done: Callable) -> Array:
	return Board.search([], [0, 1, 2, 3, 4, 5, 6], func(s: Array, i: int) -> Variant: return s + [i] if s.size() < MOST and still_in(i, s) else null, done, MOST)


## (Set down directly, without anybody having carried anything: what would have led there.)
func _stands_out() -> Array[int]:
	var got := out()
	if got.size() == MOST:
		return got
	var w := 1 if String(end_row()["id"]) == "worth" else 0
	got.clear()
	for i in 7:
		if int((things()[i] as Dictionary)["worth"]) == w and got.size() < MOST:
			got.append(i)
	if got.size() < MOST:
		got.append(6)
	return got


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	if ended() != 0:
		_lay_after()
		return
	for q in 4:
		if q < steps():
			gone("strip%d" % q)
		else:
			_strip(q)
	_pit()
	var outside := out()
	for i in 7:
		if outside.has(i):
			_put(i, pt(-1.65 + 1.1 * float(outside.find(i)), 4.0), yaw + 0.3 * sin(float(i) * 2.0))
		elif still_in(i, outside):
			_put(i, _spot[i], yaw)
	if steps() == MOST:
		return
	if tale == 2:
		return
	var w := pt(2.9, 3.3)
	folk("who", tale_row().get("who", doc["who"]), w, StandIns.yaw_to(w, mid_), "idle_look")
	if tale_row().has("two"):
		var w2 := pt(-2.9, 3.3)
		folk("two", tale_row()["two"], w2, StandIns.yaw_to(w2, mid_), "idle_look")


func _put(i: int, p: Vector3, turn_yaw: float) -> void:
	var form := String((things()[i] as Dictionary)["form"])
	carved("it%d" % i, p, turn_yaw, Vector2(0.8, 0.5), 2.4 if form == "frame" else 1.3, func(c: PoiCanvas) -> void:
		PoiFine.put(c, form, Vector3.ZERO, Basis.IDENTITY, {"solid": false, "form": form, "draw": _draw_it}), false, hash(form))
	if form == "cat":
		if _cat.is_empty() or folks._beasts.is_empty():
			_cat = beast("cat", p + Vector3(0.0, 0.2, 0.0), turn_yaw, "sit")
		elif not _cat.is_empty():
			_cat["pos"] = p + Vector3(0.0, 0.2, 0.0)
			_cat["yaw"] = turn_yaw


func _strip(q: int) -> void:
	var mid_z := (CUT[q] + CUT[q + 1]) * 0.5
	var deep := CUT[q + 1] - CUT[q]
	var wall := 0.14
	var stops: Array = [[Vector3(-WIDE, 1.0, 0.0), Vector3(wall, 2.4, deep)], [Vector3(WIDE, 1.0, 0.0), Vector3(wall, 2.4, deep)]]
	if q == 0:
		stops.append([Vector3(0.0, 1.0, -deep * 0.5), Vector3(WIDE * 2.0, 2.4, wall)])
	var n := carved("strip%d" % q, pt(0.0, mid_z), yaw, Vector2(WIDE + 0.5, deep * 0.5 + 0.3), 4.2, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "strip", Vector3.ZERO, Basis.IDENTITY, {"q": q, "deep": deep, "stops": stops, "draw": _draw_strip}), true, q)
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.035 if q == steps() else 0.0), pt(0.0, mid_z))      # the next to go hangs back already


## The dark that comes on, as far as it has come, and the crack where it will be next. It lies as the ground lies.
func _pit() -> void:
	var n := steps()
	gone("pit")
	var far_ := CUT[mini(n, 4)] if n < MOST else 2.35
	var rows := maxi(int((far_ + 5.0) / 0.55), 2)
	var highs: Array[float] = []
	for v in rows + 1:
		for u in 9:
			highs.append(PlaceMoments.ground(lv, _flat(lerpf(-1.0, 1.0, float(u) / 8.0) * (WIDE + 0.55), lerpf(-5.0, far_, float(v) / float(rows)))) - mid_.y)
	var next := CUT[n + 1] if n < MOST - 1 else 99.0
	var line: Array[float] = []
	for u in 15:
		line.append(PlaceMoments.ground(lv, _flat(lerpf(-1.0, 1.0, float(u) / 14.0) * (WIDE + 0.4), minf(next, 2.0))) - mid_.y)
	carved("pit", mid_, yaw, Vector2(WIDE + 1.0, 5.6), 1.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "pit", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "highs": highs, "rows": rows, "far": far_, "next": next, "line": line, "draw": _draw_pit}), false, n)
	_deep(highs, rows, far_)


## No light comes back out of it: whatever the sky does, it is black, and browner toward its lip.
func _deep(highs: Array[float], rows: int, far_: float) -> void:
	gone("deep")
	var at_ := PackedVector3Array()
	var dark := PackedFloat32Array()
	for v in rows if pm.pl.bodies.visuals else 0:
		for u in 8:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				at_.append(_pit_at(highs, rows, far_, u + k.x, v + k.y) + Vector3(0.0, 0.03, 0.0))
				dark.append(clampf(minf(minf(float(u + k.x), float(8 - u - k.x)), minf(float(v + k.y), float(rows - v - k.y))), 0.0, 1.0))
	var n := deep_node(at_, dark) if not at_.is_empty() else MeshInstance3D.new()
	n.name = "deep"
	node.add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw), mid_)
	_things["deep"] = n


## The dark over those triangles, `dark` of it at each corner. (FirstLooks draws one behind the loading card.)
static func deep_node(at_: PackedVector3Array, dark: PackedFloat32Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in at_.size():
		st.set_color(Color(0.012, 0.010, 0.012, dark[i]))      # theme-lint: ok (the dark of a hole)
		st.add_vertex(at_[i])
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	st.set_material(mat)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _flat(x: float, z: float) -> Vector3:
	var q := PoiBody.turn(Vector2(x, z), yaw)
	return mid_ + Vector3(q.x, 0.0, q.y)


func _lay_after() -> void:
	var highs: Array[float] = []
	for v in 7:
		for u in 32:
			var a := TAU * float(u) / 32.0
			highs.append(PlaceMoments.ground(lv, _flat(cos(a) * 0.5 * float(v), -1.2 + sin(a) * 0.5 * float(v))) - mid_.y)
	carved("smooth", mid_, yaw, Vector2(3.4, 4.6), 0.5, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "smooth", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "highs": highs, "draw": _draw_smooth}))
	var four := _stands_out()
	for q in four.size():
		_put(four[q], pt(-1.5 + 1.0 * float(q), 3.6), yaw + 0.25 * sin(float(q) * 2.3))
	var roof := day() - num("end_day", day()) >= int(rule("roof_days"))
	carved("cover", pt(0.0, 3.6), yaw, Vector2(2.5, 1.3), 3.0, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "cover", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "roof": roof, "draw": _draw_cover}), false, int(roof))


## One piece of the house: both its walls of plastered wattle between posts, its boards, its rafters, and the thatch down by the eaves.
static func _draw_strip(f: PoiFine, more: Dictionary) -> void:
	var d := float(more["deep"])
	var q := int(more["q"])
	for e: float in [-1.0, 1.0]:
		f.box(Vector3(e * WIDE, 1.05, 0.0), Vector3(0.09, 1.9, d), "wall", 0.98 + 0.04 * float(q % 2))
		f.box(Vector3(e * WIDE, -0.05, 0.0), Vector3(0.2, 0.55, d), "stone", 0.9)
		f.box(Vector3(e * WIDE, 1.05, d * 0.5 - 0.06), Vector3(0.15, 2.3, 0.14), "timber", 1.0)
		f.box(Vector3(e * WIDE, 2.08, 0.0), Vector3(0.17, 0.15, d), "timber", 1.05)
		f.pole(Vector3(e * (WIDE + 0.06), 0.35, -d * 0.45), Vector3(e * (WIDE + 0.06), 1.9, d * 0.36), 0.05, 0.05, "timber", 0.9, 5)
		if q == 1:                                           # a window with its shutter
			f.box(Vector3(e * (WIDE - 0.02), 1.3, 0.0), Vector3(0.12, 0.62, 0.55), "dark", 0.6)
			f.box(Vector3(e * (WIDE - 0.08), 1.3, 0.46), Vector3(0.04, 0.68, 0.34), "door", 1.0)
			for y: float in [0.96, 1.64]:
				f.box(Vector3(e * (WIDE - 0.05), y, 0.0), Vector3(0.14, 0.07, 0.7), "timber", 1.1)
		for s in 2:                                          # rafters
			var z := -d * 0.3 + d * 0.6 * float(s)
			f.pole(Vector3(e * (WIDE + 0.3), 1.95, z), Vector3(0.0, 3.75, z), 0.05, 0.045, "timber", 0.9, 5)
		for s in 5:                                          # the thatch: what is left of it, layer over layer
			var t0 := 0.115 * float(s)
			var x := e * (WIDE + 0.42) * (1.0 - t0)
			var y := 1.98 + 1.72 * t0
			if s == 4 and (q + int(e)) % 2 == 0:
				continue
			f.box(Vector3(x, y, 0.0), Vector3(0.62, 0.14, d + 0.02), "straw", 0.78 + 0.07 * float((s + q) % 3), Basis(Vector3.BACK, -e * 0.5), 0.97)
	f.pole(Vector3(0.0, 3.78, -d * 0.5), Vector3(0.0, 3.78, d * 0.5), 0.065, 0.065, "timber", 1.0, 7)
	for b in int(d / 0.27):                                  # the boards
		f.box(Vector3(0.02 * sin(float(b) * 4.0), 0.02, -d * 0.5 + 0.14 + 0.272 * float(b)), Vector3(WIDE * 2.0 - 0.15, 0.05, 0.25), "plank", 0.8 + 0.08 * float((b * 5 + q) % 3))
	if q == 0:
		f.box(Vector3(0.0, 1.05, -d * 0.5), Vector3(WIDE * 2.0, 1.9, 0.09), "wall", 1.0)
		f.box(Vector3(0.0, 2.55, -d * 0.5), Vector3(3.3, 1.1, 0.08), "wall", 0.94, Basis.IDENTITY, 0.45)
		f.box(Vector3(0.0, 2.08, -d * 0.5), Vector3(WIDE * 2.0, 0.15, 0.17), "timber", 1.05)
		for x: float in [-0.95, 0.95]:
			f.box(Vector3(x, 1.05, -d * 0.5 + 0.03), Vector3(0.14, 2.0, 0.1), "timber", 1.0)
		f.box(Vector3(0.0, 1.25, -d * 0.5 + 0.06), Vector3(0.5, 0.5, 0.05), "canvas", 1.0)                   # where a picture hung
		f.box(Vector3(0.0, 1.25, -d * 0.5 + 0.09), Vector3(0.36, 0.36, 0.04), "wall", 1.15)


static func _pit_at(highs: Array[float], rows: int, far_: float, u: int, v: int) -> Vector3:
	var x := lerpf(-1.0, 1.0, float(u) / 8.0) * (WIDE + 0.55 - 0.3 * absf(sin(float(v) * 1.7 + float(u))))
	var z := lerpf(-5.0, far_, float(v) / float(rows)) + (0.16 * sin(float(u) * 2.6) if v == rows else (0.25 * sin(float(u) * 1.9) if v == 0 else 0.0))
	return Vector3(x, highs[v * 9 + u] + 0.075, z)


## Dark, darker toward its middle, with a lip of broken sods; and the crack that runs before it.
static func _draw_pit(f: PoiFine, more: Dictionary) -> void:
	var rows := int(more["rows"])
	var highs: Array[float] = more["highs"]
	var far_ := float(more["far"])
	var uv := f._uv("soil")                                  # (rough as earth, or the sky lies in it)
	var p := func(u: int, v: int) -> Vector3: return _pit_at(highs, rows, far_, u, v)
	for v in rows:
		for u in 8:
			var q: Array[Vector3] = [p.call(u, v), p.call(u + 1, v), p.call(u, v + 1), p.call(u + 1, v + 1)]
			var c: Array[Color] = []
			for k in 4:
				var uu := u + (k & 1)
				var vv := v + (k >> 1)
				var edge := minf(minf(float(uu), float(8 - uu)) / 2.0, minf(float(vv), float(rows - vv)) / 1.5)
				c.append(f.shade("soil" if edge < 0.1 else "dark", q[k], 0.55 if edge < 0.1 else lerpf(0.4, 0.03, clampf(edge, 0.0, 1.0))))
			var core := q[0] - Vector3(0.0, 1.0, 0.0)
			f.tri(q[0], q[1], q[2], core, c[0], c[1], c[2], uv)
			f.tri(q[1], q[3], q[2], core, c[1], c[3], c[2], uv)
	for v in [0, rows]:                                      # the lip
		for u in 9:
			var at: Vector3 = p.call(u, v)
			f.box(at + Vector3(0.05 * sin(float(u) * 5.0), 0.0, 0.08), Vector3(0.5, 0.13, 0.24), "soil" if u % 3 != 0 else "stone", 0.75 + 0.1 * float(u % 2), Basis(Vector3.UP, 0.5 * sin(float(u) * 3.1)) * Basis(Vector3.RIGHT, 0.3 * sin(float(u) * 1.3 + 1.0)), 0.8)
	for v in range(0, rows + 1):
		for u: int in [0, 8]:
			var at: Vector3 = p.call(u, v)
			f.box(at, Vector3(0.26, 0.12, 0.5), "soil" if (u + v) % 3 != 0 else "stone", 0.75 + 0.1 * float(v % 2), Basis(Vector3.UP, 0.4 * sin(float(v) * 2.1 + float(u))), 0.8)
	var next := float(more["next"])
	var line: Array[float] = more["line"]
	if next < 90.0:
		for u in 14:
			var a := Vector3(lerpf(-1.0, 1.0, float(u) / 14.0) * (WIDE + 0.4), line[u] + 0.1, next + 0.11 * sin(float(u) * 2.4))
			var b := Vector3(lerpf(-1.0, 1.0, float(u + 1) / 14.0) * (WIDE + 0.4), line[u + 1] + 0.1, next + 0.11 * sin(float(u + 1) * 2.4))
			f.box((a + b) * 0.5, Vector3(a.distance_to(b) * 1.1, 0.025, 0.05 + 0.05 * float(u % 3)), "dark", 0.25, Basis(Vector3.UP, atan2(a.z - b.z, b.x - a.x)))


## Where the house was: a round of bare earth, raked as with a fine comb, its rim run out into the grass.
static func _draw_smooth(f: PoiFine, more: Dictionary) -> void:
	var highs: Array[float] = more["highs"]
	var uv := f._uv("soil")
	var p := func(u: int, v: int) -> Vector3:
		var a := TAU * float(u) / 32.0
		var r := 0.5 * float(v) + (0.12 * sin(float(u) * 2.7) if v == 6 else 0.0)
		return Vector3(cos(a) * r, highs[v * 32 + posmod(u, 32)] + (0.07 if v < 6 else 0.0), -1.2 + sin(a) * r)
	for v in 6:
		for u in 32:
			var q: Array[Vector3] = [p.call(u, v), p.call(u + 1, v), p.call(u, v + 1), p.call(u + 1, v + 1)]
			var lo := 1.05 if v % 2 == 0 else 0.9
			var hi := 0.9 if v % 2 == 0 else 1.05
			var core := q[0] - Vector3(0.0, 2.0, 0.0)
			f.tri(q[0], q[1], q[2], core, f.shade("path", q[0], lo), f.shade("path", q[1], lo), f.shade("path", q[2], hi), uv)
			f.tri(q[1], q[3], q[2], core, f.shade("path", q[1], lo), f.shade("path", q[3], hi), f.shade("path", q[2], hi), uv)


## A tarpaulin over four poles; some days later a roof of shingles.
static func _draw_cover(f: PoiFine, more: Dictionary) -> void:
	for x: float in [-2.1, 2.1]:
		for z: float in [-0.8, 0.8]:
			f.pole(Vector3(x, -0.3, z), Vector3(x, 1.95 if z < 0.0 else 2.5, z), 0.05, 0.045, "timber" if bool(more["roof"]) else "deadwood", 1.0, 7)
	if not bool(more["roof"]):
		f.cloth(18, 8, func(u: float, v: float) -> Vector3:
			return Vector3(-2.35 + 4.7 * u, 1.93 + 0.66 * v - 0.17 * sin(PI * u) - 0.05 * sin(u * 21.0) * v, -1.05 + 2.1 * v), func(u: float, _v: float) -> String: return "hide" if u < 0.03 or u > 0.97 else "canvas")
		for x: float in [-2.35, 2.35]:
			f.pole(Vector3(x, 2.56, 1.03), Vector3(x * 1.2, 0.0, 1.35), 0.01, 0.01, "rope", 1.1, 4)
		return
	for z: float in [-0.8, 0.8]:
		f.pole(Vector3(-2.3, 1.97 if z < 0.0 else 2.5, z), Vector3(2.3, 1.97 if z < 0.0 else 2.5, z), 0.055, 0.055, "timber", 1.0, 6)
	for v in 6:
		for u in 12:
			f.box(Vector3(-2.3 + 0.42 * float(u) + 0.1 * float(v % 2), 2.0 + 0.125 * float(v), -1.05 + 0.4 * float(v)), Vector3(0.4, 0.05, 0.52), "plank", 0.72 + 0.09 * float((u * 7 + v * 3) % 4), Basis(Vector3.RIGHT, -0.24))


# ------------------------------------------------------------------ the things

## Each about as large as one can carry, its front to +z.
static func _draw_it(f: PoiFine, more: Dictionary) -> void:
	match String(more["form"]):
		"box":                                               # bound with iron, a lock on it
			f.box(Vector3(0.0, 0.17, 0.0), Vector3(0.52, 0.32, 0.34), "timber", 1.15)
			f.lathe(PackedVector2Array([Vector2(0.0, -0.26), Vector2(0.175, -0.26), Vector2(0.175, 0.26), Vector2(0.0, 0.26)]), 14, "timber", 1.05, 0.7, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.33, 0.0)))
			for x: float in [-0.19, 0.0, 0.19]:
				f.box(Vector3(x, 0.22, 0.0), Vector3(0.045, 0.45, 0.36), "iron", 1.2)      # theme-lint: ok (a palette role of PoiStyle)
			f.box(Vector3(0.0, 0.29, 0.185), Vector3(0.11, 0.13, 0.03), "gold", 0.9)      # theme-lint: ok (a palette role of PoiStyle)
		"jar":                                               # of glass, a cloth over it, and in it buttons
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.15, 0.06), Vector2(0.15, 0.26), Vector2(0.11, 0.32), Vector2(0.0, 0.32)]), 16, "canvas", 1.2)
			for q in 34:
				var a := float(q) * 2.4
				f.box(Vector3(cos(a) * 0.145, 0.03 + 0.0066 * float(q), sin(a) * 0.145), Vector3(0.045, 0.045, 0.03), ["bone", "gold", "cloth", "char", "door"][q % 5], 1.1, Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.BACK, float(q)))      # theme-lint: ok (a palette role of PoiStyle)
			f.lathe(PackedVector2Array([Vector2(0.17, 0.29), Vector2(0.125, 0.33), Vector2(0.11, 0.35), Vector2(0.0, 0.365)]), 14, "cloth", 1.05)
		"featherbed":                                        # rolled up, tied twice
			f.lathe(PackedVector2Array([Vector2(0.0, -0.5), Vector2(0.2, -0.5), Vector2(0.27, -0.38), Vector2(0.22, -0.22), Vector2(0.28, 0.0), Vector2(0.22, 0.22), Vector2(0.27, 0.38), Vector2(0.2, 0.5), Vector2(0.0, 0.5)]), 18, "canvas", 1.1, 1.0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.28, 0.0)), func(u: float, _v: float) -> float: return 0.84 if int(u * 18.0) % 3 == 0 else 1.0)
			for x: float in [-0.22, 0.22]:
				f.lathe(PackedVector2Array([Vector2(0.225, x - 0.02), Vector2(0.245, x), Vector2(0.225, x + 0.02)]), 16, "rope", 1.0, 1.0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.28, 0.0)))
		"boots":                                             # one of them leans on the other
			for e: float in [-1.0, 1.0]:
				var was := f.t
				f.t = f.t * Transform3D(Basis(Vector3.BACK, 0.12 if e < 0.0 else 0.0), Vector3(e * 0.11, 0.0, 0.0))
				f.lathe(PackedVector2Array([Vector2(0.065, 0.03), Vector2(0.07, 0.2), Vector2(0.09, 0.42), Vector2(0.075, 0.42), Vector2(0.05, 0.1)]), 12, "hide", 0.75)
				f.box(Vector3(0.0, 0.05, 0.08), Vector3(0.13, 0.1, 0.25), "hide", 0.7, Basis.IDENTITY, 0.8)
				f.box(Vector3(0.0, 0.01, 0.06), Vector3(0.14, 0.03, 0.31), "char", 1.2)
				f.t = was
		"clock":                                             # a standing one with a round face
			f.box(Vector3(0.0, 0.5, 0.0), Vector3(0.26, 0.72, 0.18), "plank", 0.85)
			f.box(Vector3(0.0, 0.08, 0.0), Vector3(0.34, 0.16, 0.24), "plank", 0.75)
			f.box(Vector3(0.0, 1.0, 0.0), Vector3(0.38, 0.38, 0.22), "plank", 0.95)
			f.box(Vector3(0.0, 1.23, 0.0), Vector3(0.44, 0.1, 0.27), "plank", 0.8, Basis.IDENTITY, 0.5)
			f.lathe(PackedVector2Array([Vector2(0.155, 0.0), Vector2(0.155, 0.025), Vector2(0.0, 0.03)]), 20, "bone", 1.15, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.0, 0.1)))
			for q in 12:
				f.box(Vector3(sin(TAU * float(q) / 12.0) * 0.125, 1.0 + cos(TAU * float(q) / 12.0) * 0.125, 0.134), Vector3(0.012, 0.028, 0.008), "char", 0.7, Basis(Vector3.BACK, -TAU * float(q) / 12.0))
			f.box(Vector3(0.03, 1.035, 0.14), Vector3(0.016, 0.09, 0.008), "char", 0.6, Basis(Vector3.BACK, -0.7))
			f.box(Vector3(-0.03, 0.98, 0.14), Vector3(0.018, 0.065, 0.008), "char", 0.6, Basis(Vector3.BACK, -1.0))
			f.box(Vector3(0.0, 0.52, 0.095), Vector3(0.13, 0.46, 0.01), "dark", 0.6)
			f.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.0, 0.02)]), 12, "gold", 1.1, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.4, 0.105)))      # theme-lint: ok (a palette role of PoiStyle)
		"cat":                                               # its cushion
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.27, 0.02), Vector2(0.33, 0.1), Vector2(0.28, 0.18), Vector2(0.0, 0.14)]), 18, "cloth", 1.05)
			f.lathe(PackedVector2Array([Vector2(0.325, 0.09), Vector2(0.34, 0.1), Vector2(0.325, 0.11)]), 18, "bone", 1.1)
		"frame":                                             # with a notch for every year
			for e: float in [-1.0, 1.0]:
				f.box(Vector3(e * 0.5, 1.0, 0.0), Vector3(0.14, 2.05, 0.14), "timber", 1.2)
			f.box(Vector3(0.0, 2.08, 0.0), Vector3(1.3, 0.14, 0.17), "timber", 1.25)
			f.box(Vector3(0.0, 0.02, 0.0), Vector3(1.0, 0.05, 0.18), "stone", 1.0)
			for q in 13:
				f.box(Vector3(0.5, 0.7 + 0.075 * float(q) + 0.02 * sin(float(q) * 2.0), 0.074), Vector3(0.07 + 0.04 * float(q % 2), 0.014, 0.008), "bone" if q % 3 != 0 else "cloth", 1.2)
		"spoons":                                            # a case of silver, its lid up
			f.box(Vector3(0.0, 0.06, 0.0), Vector3(0.5, 0.11, 0.3), "plank", 0.8)
			f.box(Vector3(0.0, 0.22, -0.17), Vector3(0.5, 0.26, 0.03), "plank", 0.9, Basis(Vector3.RIGHT, -0.25))
			for q in 6:
				f.pole(Vector3(-0.19 + 0.076 * float(q), 0.13, -0.09), Vector3(-0.19 + 0.076 * float(q), 0.13, 0.07), 0.008, 0.01, "iron", 1.9, 5)      # theme-lint: ok (a palette role of PoiStyle)
				f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.008), Vector2(0.0, 0.016)]), 9, "iron", 2.0, 1.5, Transform3D(Basis.IDENTITY, Vector3(-0.19 + 0.076 * float(q), 0.128, 0.09)))      # theme-lint: ok (a palette role of PoiStyle)
		"cradle":
			for e: float in [-1.0, 1.0]:
				f.box(Vector3(e * 0.2, 0.3, 0.0), Vector3(0.03, 0.24, 0.72), "plank", 1.05, Basis(Vector3.BACK, -e * 0.25))
				f.lathe(PackedVector2Array([Vector2(0.24, -0.02), Vector2(0.27, -0.02), Vector2(0.27, 0.02), Vector2(0.24, 0.02)]), 20, "timber", 1.0, 0.45, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.14, e * 0.27)))
				f.box(Vector3(0.0, 0.36, e * 0.36), Vector3(0.42, 0.4 if e < 0.0 else 0.28, 0.03), "plank", 0.95, Basis.IDENTITY, 1.15)
			f.box(Vector3(0.0, 0.2, 0.0), Vector3(0.34, 0.03, 0.7), "plank", 0.9)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.02), Vector2(0.17, 0.08), Vector2(0.0, 0.12)]), 14, "canvas", 1.1, 1.7, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.22, 0.0)))
		"saddle":                                            # on its block      # theme-lint: ok (a form of this kind)
			f.box(Vector3(0.0, 0.25, 0.0), Vector3(0.18, 0.5, 0.5), "timber", 0.8, Basis.IDENTITY, 0.8)
			f.cloth(10, 8, func(u: float, v: float) -> Vector3:
				var a := (u - 0.5) * 3.0
				return Vector3(sin(a) * 0.27, 0.42 + cos(a) * 0.2 + 0.13 * pow(absf(v - 0.45) * 2.0, 2.0) * maxf(cos(a), 0.0), -0.33 + 0.66 * v), func(_u: float, _v: float) -> String: return "hide")
			f.pole(Vector3(-0.1, 0.68, 0.3), Vector3(0.1, 0.68, 0.3), 0.045, 0.045, "hide", 0.75, 8)
			for e: float in [-1.0, 1.0]:
				f.box(Vector3(e * 0.3, 0.24, 0.05), Vector3(0.02, 0.3, 0.035), "hide", 0.7)
				f.lathe(PackedVector2Array([Vector2(0.055, -0.01), Vector2(0.07, 0.0), Vector2(0.055, 0.01)]), 12, "iron", 1.3, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * 0.3, 0.08, 0.05)))      # theme-lint: ok (a palette role of PoiStyle)
		"apron":                                             # on a nail board, blue, with a pocket
			f.box(Vector3(0.0, 1.05, -0.02), Vector3(0.5, 0.09, 0.03), "timber", 1.1)
			f.pole(Vector3(0.0, 0.0, -0.03), Vector3(0.0, 1.1, -0.03), 0.025, 0.02, "timber", 0.9)
			f.box(Vector3(0.0, 0.03, -0.03), Vector3(0.4, 0.06, 0.3), "timber", 0.85)
			f.cloth(12, 9, func(u: float, v: float) -> Vector3:
				var w := lerpf(0.09, 0.27, smoothstep(0.1, 0.5, v))
				return Vector3((u - 0.5) * 2.0 * w, 1.02 - 0.8 * v, 0.03 + 0.03 * sin(u * 14.0) * v), func(u: float, v: float) -> String: return "door" if absf(u - 0.5) < 0.2 and v > 0.5 and v < 0.72 else "cloth")
		"still":                                             # a copper one with its swan's neck
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.27, 0.12), Vector2(0.27, 0.3), Vector2(0.17, 0.42), Vector2(0.08, 0.46), Vector2(0.1, 0.58), Vector2(0.06, 0.68), Vector2(0.0, 0.7)]), 20, "rust", 2.4)
			f.lathe(PackedVector2Array([Vector2(0.272, 0.19), Vector2(0.285, 0.21), Vector2(0.272, 0.23)]), 20, "gold", 1.0)      # theme-lint: ok (a palette role of PoiStyle)
			for q in 6:
				var a0 := PI * 0.5 * float(q) / 6.0
				var a1 := PI * 0.5 * float(q + 1) / 6.0
				f.pole(Vector3(sin(a0) * 0.36, 0.66 - 0.3 * (1.0 - cos(a0)) * 1.3, 0.0), Vector3(sin(a1) * 0.36, 0.66 - 0.3 * (1.0 - cos(a1)) * 1.3, 0.0), 0.05 - 0.005 * float(q), 0.045 - 0.005 * float(q), "rust", 2.5, 8)
		"fiddle":
			f.t = f.t * Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0.0, 0.02, 0.0))
			for y: float in [0.13, 0.36]:
				f.lathe(PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.13 if y < 0.2 else 0.105, -0.03), Vector2(0.13 if y < 0.2 else 0.105, 0.03), Vector2(0.0, 0.035)]), 18, "plank", 1.3, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, y, 0.0)))
			f.box(Vector3(0.0, 0.25, 0.0), Vector3(0.14, 0.2, 0.058), "plank", 1.3)
			f.box(Vector3(0.0, 0.53, 0.03), Vector3(0.035, 0.42, 0.02), "char", 0.9)
			f.box(Vector3(0.0, 0.77, 0.02), Vector3(0.05, 0.09, 0.05), "plank", 0.9)
			for x in 4:
				f.box(Vector3(-0.015 + 0.01 * float(x), 0.45, 0.046), Vector3(0.003, 0.62, 0.003), "bone", 1.3)
			f.pole(Vector3(0.18, 0.0, 0.05), Vector3(0.12, 0.7, 0.0), 0.008, 0.007, "timber", 1.3, 4)
		"table":                                             # with a white line down its middle
			f.box(Vector3(0.0, 0.7, 0.0), Vector3(1.15, 0.05, 0.72), "plank", 1.1)
			f.box(Vector3(0.0, 0.727, 0.0), Vector3(0.045, 0.01, 0.72), "bone", 1.35)
			for x: float in [-0.5, 0.5]:
				for z: float in [-0.28, 0.28]:
					f.pole(Vector3(x * 1.06, 0.0, z * 1.05), Vector3(x, 0.68, z), 0.035, 0.045, "timber", 1.0, 6)
				f.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.11, 0.04), Vector2(0.1, 0.045), Vector2(0.0, 0.015)]), 14, "bone", 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(x * 0.6, 0.73, 0.1)))
		"chest":
			f.box(Vector3(0.0, 0.25, 0.0), Vector3(0.78, 0.4, 0.42), "plank", 0.9)
			f.box(Vector3(0.0, 0.48, 0.0), Vector3(0.84, 0.07, 0.47), "plank", 1.05)
			for x: float in [-0.25, 0.25]:
				f.box(Vector3(x, 0.47, 0.225), Vector3(0.07, 0.16, 0.03), "iron", 1.9)      # theme-lint: ok (a palette role of PoiStyle)
				f.blade(PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.06, 0.07), Vector2(0.0, 0.2)]), 0.012, "iron", Transform3D(Basis(Vector3.BACK, PI), Vector3(x, 0.4, 0.222)), 1.9)      # theme-lint: ok (a palette role of PoiStyle)
			for x: float in [-0.35, 0.35]:
				f.box(Vector3(x, 0.03, 0.15), Vector3(0.09, 0.07, 0.09), "timber", 0.8)
		"mirror":
			f.t = f.t * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0.0, 0.0, 0.08))
			f.box(Vector3(0.0, 0.55, 0.0), Vector3(0.52, 0.84, 0.03), "iron", 2.1)      # theme-lint: ok (a palette role of PoiStyle)
			for e: float in [-1.0, 1.0]:
				f.box(Vector3(e * 0.29, 0.55, 0.01), Vector3(0.085, 1.0, 0.07), "gold", 0.95)      # theme-lint: ok (a palette role of PoiStyle)
				f.box(Vector3(0.0, 0.55 + e * 0.46, 0.01), Vector3(0.66, 0.085, 0.07), "gold", 0.95)      # theme-lint: ok (a palette role of PoiStyle)
				f.lathe(PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.05, 0.03), Vector2(0.0, 0.045)]), 10, "gold", 1.2, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * 0.29, 1.02, 0.03)))      # theme-lint: ok (a palette role of PoiStyle)
			f.lathe(PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.09, 0.03), Vector2(0.0, 0.05)]), 12, "gold", 1.15, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.06, 0.02)))      # theme-lint: ok (a palette role of PoiStyle)
		"cloth":                                             # a bale, its end hanging
			for q in 3:
				f.lathe(PackedVector2Array([Vector2(0.0, -0.45), Vector2(0.11, -0.45), Vector2(0.115, 0.45), Vector2(0.0, 0.45)]), 14, "cloth", 0.9 + 0.15 * float(q), 1.0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.11 + (0.19 if q == 2 else 0.0), (-0.115 if q == 0 else 0.115) if q < 2 else 0.0)))
			f.cloth(8, 6, func(u: float, v: float) -> Vector3: return Vector3(-0.3 + 0.6 * u, 0.4 - 0.38 * v, 0.06 + 0.24 * v + 0.02 * sin(u * 12.0)), func(_u: float, _v: float) -> String: return "cloth")
		"stool":                                             # worn in the middle by somebody's knees
			f.cloth(8, 6, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 0.56, 0.3 - 0.045 * sin(PI * u) * sin(PI * v), (v - 0.5) * 0.32), func(_u: float, _v: float) -> String: return "plank")
			for e: float in [-1.0, 1.0]:
				f.box(Vector3(e * 0.22, 0.14, 0.0), Vector3(0.04, 0.29, 0.28), "timber", 1.1, Basis(Vector3.BACK, e * 0.12))
				f.box(Vector3(0.0, 0.26, e * 0.15), Vector3(0.54, 0.06, 0.025), "plank", 0.95)
		"kettle":
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.2, 0.08), Vector2(0.19, 0.18), Vector2(0.1, 0.26), Vector2(0.0, 0.27)]), 18, "char", 1.5)
			f.lathe(PackedVector2Array([Vector2(0.02, 0.27), Vector2(0.03, 0.3), Vector2(0.0, 0.32)]), 8, "gold", 1.0)      # theme-lint: ok (a palette role of PoiStyle)
			f.pole(Vector3(0.17, 0.12, 0.0), Vector3(0.3, 0.25, 0.0), 0.035, 0.02, "char", 1.6, 8)
			for q in 8:
				var a0 := PI * float(q) / 8.0
				var a1 := PI * float(q + 1) / 8.0
				f.pole(Vector3(cos(a0) * 0.16, 0.2 + sin(a0) * 0.2, 0.0), Vector3(cos(a1) * 0.16, 0.2 + sin(a1) * 0.2, 0.0), 0.012, 0.012, "iron", 1.2, 5)      # theme-lint: ok (a palette role of PoiStyle)
		"key":                                               # on its board, with a hook
			f.box(Vector3(0.0, 0.62, 0.0), Vector3(0.3, 0.42, 0.04), "plank", 1.15)
			f.pole(Vector3(0.0, 0.0, -0.03), Vector3(0.0, 0.5, -0.03), 0.03, 0.025, "timber", 0.9)
			f.box(Vector3(0.0, 0.03, -0.03), Vector3(0.3, 0.06, 0.24), "timber", 0.85)
			f.lathe(PackedVector2Array([Vector2(0.03, -0.012), Vector2(0.055, 0.0), Vector2(0.03, 0.012)]), 14, "iron", 1.6, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.72, 0.045)))      # theme-lint: ok (a palette role of PoiStyle)
			f.pole(Vector3(0.0, 0.68, 0.045), Vector3(0.0, 0.47, 0.045), 0.013, 0.013, "iron", 1.6, 6)      # theme-lint: ok (a palette role of PoiStyle)
			for y: float in [0.48, 0.52]:
				f.box(Vector3(0.03, y, 0.045), Vector3(0.055, 0.02, 0.015), "iron", 1.6)      # theme-lint: ok (a palette role of PoiStyle)
		"doorbell":                                          # on a curl of iron, with its cord
			f.box(Vector3(0.0, 1.0, 0.0), Vector3(0.12, 2.0, 0.12), "timber", 1.2)
			f.box(Vector3(0.0, 0.03, 0.0), Vector3(0.5, 0.06, 0.4), "timber", 0.9)
			for q in 9:
				var a0 := PI * 1.15 * float(q) / 9.0
				var a1 := PI * 1.15 * float(q + 1) / 9.0
				f.pole(Vector3(0.04 + 0.16 * (1.0 - cos(a0)), 1.75 + 0.14 * sin(a0), 0.05), Vector3(0.04 + 0.16 * (1.0 - cos(a1)), 1.75 + 0.14 * sin(a1), 0.05), 0.014, 0.014, "iron", 1.2, 5)      # theme-lint: ok (a palette role of PoiStyle)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, -0.02), Vector2(0.065, -0.1), Vector2(0.11, -0.17), Vector2(0.09, -0.17), Vector2(0.0, -0.06)]), 16, "gold", 0.9, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.34, 1.7, 0.05)))      # theme-lint: ok (a palette role of PoiStyle)
			f.pole(Vector3(0.34, 1.62, 0.05), Vector3(0.34, 1.05, 0.06), 0.01, 0.012, "cloth", 1.2, 5)


# ------------------------------------------------------------------ he carries them out

func spots() -> Array:
	if ended() != 0 or steps() >= MOST:
		return []
	if num("met") == 0:
		return [{"key": "talk", "at": _talk_at, "text": word("talk"), "reach": 1.5}]
	if has >= 0:
		return [{"key": "lay", "at": _lay_at, "text": word("lay"), "reach": 1.6}, {"key": "back", "at": _spot[has], "text": word("back"), "reach": 0.9}]
	var l: Array = []
	var outside := out()
	for i in 7:
		if still_in(i, outside):
			l.append({"key": "take%d" % i, "at": _spot[i], "text": String((things()[i] as Dictionary)["take"]), "reach": 1.0})
	return l


func use(key: String) -> void:
	match key:
		"talk":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"back":
			_put(has, _spot[has], yaw)
			has = -1
			put("fails", num("fails") + 1)
			sound("pl_timber_groan_1", mid_, 2.0)
			say("back1" if num("fails") < 2 else "back2")
		"lay":
			_set_down()
		_:
			has = int(key.trim_prefix("take"))
			sound("pe_tool_pack_1", _spot[has])
			tell(String((things()[has] as Dictionary)["eye"]))


func _set_down() -> void:
	var i := has
	has = -1
	var was := out()
	put("o%d" % (was.size() + 1), i + 1)
	_put(i, pt(-1.65 + 1.1 * float(was.size()), 4.0), yaw + 0.3 * sin(float(i) * 2.0))
	var now := out()
	var lost: Array[String] = []
	for k in 7:
		if still_in(k, was) and not now.has(k) and not still_in(k, now):
			lost.append(String((things()[k] as Dictionary).get("lost", (things()[k] as Dictionary)["the"])))
			_falls["it%d" % k] = time
	var q := now.size() - 1
	_falls["strip%d" % q] = time
	sound("pl_rockfall_%d" % (1 + q % 3), pt(0.0, (CUT[q] + CUT[q + 1]) * 0.5), 5.0)
	_pit()
	if q < 3:
		var n := get_thing("strip%d" % (q + 1))
		n.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.035), n.global_position)
	if now.size() >= MOST:
		_over = time
		say("all_gone")
	elif lost.is_empty():
		say("went")
	else:
		say("went_with", {"lost": list_of(lost)})


static func list_of(l: Array[String]) -> String:
	if l.size() < 2:
		return "" if l.is_empty() else l[0]
	return ", ".join(l.slice(0, -1)) + " and " + l[-1]


func near(dt: float, p: Vector3) -> void:
	for k: String in _falls.keys():                          # it goes down, the back first
		var n := get_thing(k)
		var t := time - float(_falls[k])
		if n == null or t > 1.7:
			gone(k)
			_falls.erase(k)
			continue
		n.global_position.y -= dt * 2.6 * t
		n.rotate_object_local(Vector3.RIGHT, -dt * 0.22)
	if ended() != 0:
		return
	if has >= 0:
		var l := looks()
		var n := get_thing("it%d" % has)
		var tall := 0.35 if String((things()[has] as Dictionary)["form"]) in ["frame", "doorbell", "clock", "apron"] else 0.75
		var q := Vector3(p.x + l.x * 0.62, p.y + tall, p.z + l.y * 0.62)
		n.global_transform = Transform3D(Basis(Vector3.UP, atan2(-l.x, -l.y)), q)
		if not _cat.is_empty() and String((things()[has] as Dictionary)["form"]) == "cat":
			_cat["pos"] = q + Vector3(0.0, 0.2, 0.0)
			_cat["yaw"] = atan2(-l.x, -l.y)
		if flat(p, mid_) > rule("lost_m"):
			_put(has, _spot[has], yaw)
			has = -1
			say("too_far")
	if _over >= 0.0:
		if time - _over > 2.4:
			_over = -1.0
			var names: Array[String] = []
			for i in out():
				names.append(String((things()[i] as Dictionary)["the"]))
			end(verdict(out(), things()), {"things": list_of(names)})
		return
	if num("met") != 0 and time > _groan and absf(local_(p).x) < WIDE and local_(p).y < CUT[4]:
		_groan = time + 6.5
		sound("pl_timber_groan_%d" % (1 + int(time) % 3), pt(0.0, -1.0), 2.0)
		if steps() == 0 and has < 0:
			say("groans")


## A point in the house's own metres.
func local_(p: Vector3) -> Vector2:
	return PoiBody.turn(Vector2(p.x - mid_.x, p.z - mid_.z), -yaw)
