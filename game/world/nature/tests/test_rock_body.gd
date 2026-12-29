extends SceneTree
## The body of rock on steep ground (rock_body.gd), over ground made for it: a hill's side of a given slope and height.
##   RB1 a face of 60 degrees breaks in ledges, and each stands out of it by 20 to 60 cm: none hangs clear, none is lost in the hill
##   RB2 no rock under 45 degrees but a few outcrops, none on a steep bank of a metre and a half
##   RB3 what has fallen lies at the foot, on the ground and sunk in it
##   RB4 a place, a clear circle: nothing within
##   RB5 the same ground gives the same rock, and two squares side by side the rock of both
##   RB6 what is higher than a knee holds a man: its shape is the stone that is drawn
## Every row has its planted fault.
## godot --headless --path game --script res://world/nature/tests/test_rock_body.gd

const RockBody := preload("res://world/nature/rock_body.gd")
const SIDE := 129                      # 64 m
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += int(not c)


func _initialize() -> void:
	_run.call_deferred()


## A side `high` metres high that falls toward +x at `slope` from x = 24 on, level before and after; it swells a little along z.
func _hill(rect: Rect2, slope: float, high: float) -> PackedFloat32Array:
	var col := PackedFloat32Array()
	col.resize(SIDE * SIDE)
	for j in SIDE:
		for i in SIDE:
			var x := rect.position.x + i * 0.5
			var z := rect.position.y + j * 0.5
			col[j * SIDE + i] = 20.0 + high - clampf((x - 24.0 - sin(z * 0.11) * 3.0) * slope, 0.0, high)
	return col


## The stones of a build, by the shapes and their corners: [middle, half height, how far its corners stand out of the ground, how deep].
func _out_of(rect: Rect2, col: PackedFloat32Array, a: Array, slope: float) -> Vector2:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var most := 0.0
	var least := INF
	for p in v:
		var g := RockBody.ground(rect, col, SIDE, p.x, p.z)
		if is_nan(g):
			continue
		var d := (p.y - g) / sqrt(1.0 + slope * slope)        # square to the face
		most = maxf(most, d)
		least = minf(least, d)
	return Vector2(least, most)


func _build(rect: Rect2, col: PackedFloat32Array, keep: Array = [], clear: Array = []) -> Dictionary:
	return RockBody.build(null, rect, col, SIDE, keep, clear, 5)


func _run() -> void:
	var rect := Rect2(0, 0, 64, 64)
	var slope := 1.73
	var face := _hill(rect, slope, 7.0)
	var t := Time.get_ticks_usec()
	var got := _build(rect, face)
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	_ok(not got.is_empty() and got["ledges"] > 25, "RB1 a side of 60 degrees, 64 m long and 7 m high: %s ledges, %s stones, %s outcrops, %d triangles, %.1f ms" % [got.get("ledges"), got.get("stones"), got.get("outcrops"),
		((got["arrays"] as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3, ms])
	# Each ledge on its own: out of the face, and rooted in it.
	var bad := 0
	var n := 0
	var most := 0.0
	var planted := 0
	for sh: Array in got["shapes"]:
		var xf: Transform3D = sh[1]
		if absf(xf.origin.x - 24.0 - sin(xf.origin.z * 0.11) * 3.0 - 2.0) > 2.2 or xf.basis.y.y < 0.985:
			continue                                              # a stone at the foot
		n += 1
		var o := _reach(rect, face, sh, slope, 0.0)
		most = maxf(most, o.y)
		bad += int(o.y < 0.12 or o.y > 0.75 or o.x > -0.10)
		planted += int(_reach(rect, face, sh, slope, 0.9).y > 0.75)
	_ok(n > 10 and bad == 0 and planted > n / 2, "RB1 %d firm ledges stand out of the face by %.2f m at the most, %d wrongly; planted, pushed 0.9 m out: %d told" % [n, most, bad, planted])
	# RB2
	var soft := _build(rect, _hill(rect, 0.8, 7.0))
	var bank := _build(rect, _hill(rect, slope, 1.5))
	_ok(soft.get("ledges", 0) == 0 and soft.get("outcrops", 0) <= 6 and bank.get("ledges", 0) == 0, "RB2 at 39 degrees %s ledges and %s outcrops, on a bank of 1.5 m %s ledges; planted: the 60 degrees above have %s" % [
		soft.get("ledges", 0), soft.get("outcrops", 0), bank.get("ledges", 0), got["ledges"]])
	# RB3: below the foot of the side (level ground at 20 m) every stone's own lowest point is under the ground, its top over it.
	var v: PackedVector3Array = (got["arrays"] as Array)[Mesh.ARRAY_VERTEX]
	var lone := _groups(v)
	var fallen := 0
	var afloat := 0
	var far := 0.0
	for g: AABB in lone:
		var foot := 24.0 + sin(g.get_center().z * 0.11) * 3.0 + 7.0 / slope
		if g.position.x < foot + 0.1:
			continue
		fallen += 1
		far = maxf(far, g.get_center().x - foot)
		afloat += int(g.position.y > 19.99 or g.end.y < 20.03)
	_ok(fallen >= 8 and afloat == 0 and far < 5.0, "RB3 %d stones lie on the level before the foot, the furthest %.1f m out, %d of them afloat or buried" % [fallen, far, afloat])
	# ... and so everywhere: other faces, other seeds, a slope at the foot. Each stone shows, and each is rooted; a fallen one with
	# every corner of its foot. Planted: the same stones lifted by 0.4 m and lowered by a metre.
	var told := [0, 0, 0, 0, 0]
	for s in range(1, 7):
		for f: Vector3 in [Vector3(1.2, 5.0, 0.0), Vector3(1.73, 7.0, 0.3), Vector3(2.2, 3.0, 0.5), Vector3(1.4, 4.0, 0.15)]:
			var col := _hill(rect, f.x, f.y)
			for j in SIDE:
				for i in SIDE:
					var past := i * 0.5 - 24.0 - sin(j * 0.055) * 3.0 - f.y / f.x
					col[j * SIDE + i] += 0.25 * (NatureDesign.h2(i >> 2, j >> 2, 9) - 0.5) - maxf(past, 0.0) * f.z
			var b := RockBody.build(null, rect, col, SIDE, [], [], s)
			for st: PackedVector3Array in _stones(b):
				var o := _over(rect, col, st, 0.0)
				told[0] += 1
				told[1] += int(o.y < 0.02)
				told[2] += int(o.x > -0.02)
				told[3] += int(st.size() > 0 and _over(rect, col, st, -1.0).y < 0.02)
				told[4] += int(_over(rect, col, st, 0.4).x > -0.02)
	_ok(told[0] > 500 and told[1] == 0 and told[2] == 0 and told[3] > told[0] / 2 and told[4] > 0, "RB3 %d stones on 24 other faces: %d buried, %d afloat; planted, a metre lower: %d buried; 0.4 m higher: %d afloat" % [told[0], told[1], told[2], told[3], told[4]])
	# RB4
	var kept := _build(rect, face, [Rect2(0, 10, 64, 20)], [Vector3(27, 48, 6)])
	var inside := 0
	var before := 0
	for p: AABB in _groups((kept["arrays"] as Array)[Mesh.ARRAY_VERTEX]):
		inside += int(_kept(p.get_center()))
	for p: AABB in lone:
		before += int(_kept(p.get_center()))
	_ok(inside == 0 and before > 10, "RB4 %d stones in a place and a clear circle; planted, nothing kept: %d" % [inside, before])
	# RB5
	var again := _build(rect, face)
	var next := Rect2(0, 64, 64, 64)
	var other := _build(next, _hill(next, slope, 7.0))
	_ok((again["arrays"] as Array)[Mesh.ARRAY_VERTEX] == v and other["ledges"] > 25 and (other["arrays"] as Array)[Mesh.ARRAY_VERTEX] != v, "RB5 built twice the same; the square beside it has %d ledges of its own" % other["ledges"])
	# RB6
	var firm: Array = got["shapes"]
	var low := INF
	for sh: Array in firm:
		low = minf(low, (sh[0] as Vector3).y)
	var tall := 0
	for g: AABB in lone:
		tall += int(g.size.y > 1.0)
	_ok(firm.size() > 20 and low >= RockBody.FIRM_M and firm.size() >= tall, "RB6 %d firm stones, the lowest %.2f m; %d are over a metre high" % [firm.size(), low, tall])
	print("test_rock_body: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)


func _kept(p: Vector3) -> bool:
	return Rect2(0, 10, 64, 20).has_point(Vector2(p.x, p.z)) or Vector2(p.x - 27, p.z - 48).length() < 6.0


func _reach(rect: Rect2, col: PackedFloat32Array, sh: Array, slope: float, push: float) -> Vector2:
	var pts := PackedVector3Array()
	for q: Vector3 in sh[2]:
		pts.append((sh[1] as Transform3D) * (q * (sh[0] as Vector3)) + Vector3(push, 0, 0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pts
	return _out_of(rect, col, a, slope)


## The lowest and the highest any corner of a stone stands over the ground, the stone lifted by `up`.
func _over(rect: Rect2, col: PackedFloat32Array, st: PackedVector3Array, up: float) -> Vector2:
	var o := Vector2(INF, -INF)
	for p in st:
		var g := RockBody.ground(rect, col, SIDE, p.x, p.z)
		if not is_nan(g):
			o = Vector2(minf(o.x, p.y + up - g), maxf(o.y, p.y + up - g))
	return o


## The corners of every single stone of a build.
func _stones(b: Dictionary) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	if b.is_empty():
		return out
	var v: PackedVector3Array = (b["arrays"] as Array)[Mesh.ARRAY_VERTEX]
	var seen := {}
	var one := PackedVector3Array()
	for k in range(0, v.size(), 3):
		if not seen.is_empty() and not (seen.has(v[k]) or seen.has(v[k + 1]) or seen.has(v[k + 2])):
			out.append(one)
			one = PackedVector3Array()
			seen.clear()
		for p in 3:
			seen[v[k + p]] = true
			one.append(v[k + p])
	out.append(one)
	return out


## The boxes round the single stones of a mesh: a stone's faces share their corners' places, and stand one after another.
func _groups(v: PackedVector3Array) -> Array[AABB]:
	var out: Array[AABB] = []
	var seen := {}
	var box := AABB()
	for k in range(0, v.size(), 3):
		var known := seen.has(v[k]) or seen.has(v[k + 1]) or seen.has(v[k + 2])
		if not known:
			if not seen.is_empty():
				out.append(box)
			seen.clear()
			box = AABB(v[k], Vector3.ZERO)
		for p in 3:
			seen[v[k + p]] = true
			box = box.expand(v[k + p])
	out.append(box)
	return out
