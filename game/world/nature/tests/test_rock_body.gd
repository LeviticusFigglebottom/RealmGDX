extends SceneTree
## The body of rock on steep ground (rock_body.gd), over ground made for it: a hill's side of a given slope and height.
##   RB1 a face of 60 degrees stands in beds: blocks over most of it, each out of the face and rooted in it, their tops level but for the dip
##   RB2 no rock under 45 degrees but a few outcrops, none on a steep bank of a metre and a half
##   RB3 what has fallen lies at the foot, on the ground and sunk in it
##   RB4 a place, a clear circle: nothing within
##   RB5 the same ground gives the same rock, and two squares side by side the rock of both
##   RB6 what is higher than a knee holds a man: the beds as they are drawn, a loose stone by its hull
##   RB7 the beds run on over the border of two squares
##   RB8 a face of twenty metres stands in a few high walls with no small block in the middle of it, and they too run on over a border
##   RB9 snow lies on no strip of a wall's top narrower than a foot, and on every deeper one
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
			col[j * SIDE + i] = _at(rect.position.x + i * 0.5, rect.position.y + j * 0.5, slope, high)
	return col


func _at(x: float, z: float, slope: float, high: float) -> float:
	return 20.0 + high - clampf((x - 24.0 - sin(z * 0.11) * 3.0) * slope, 0.0, high)


## The same hill on the coarse lattice, some metres beyond the square, as the country's page knows it.
func _lay(rect: Rect2, slope: float, high: float) -> PackedFloat32Array:
	var n := RockBody.lay_side(rect)
	var out := PackedFloat32Array()
	for j in n:
		for i in n:
			out.append(_at(rect.position.x + (i - RockBody.LAY_OUT) * RockBody.LAY_M, rect.position.y + (j - RockBody.LAY_OUT) * RockBody.LAY_M, slope, high))
	return out


func _side(rect: Rect2, slope: float, high: float) -> Dictionary:
	return RockBody.build(null, rect, _hill(rect, slope, high), SIDE, [], [], 5, _lay(rect, slope, high))


func _build(rect: Rect2, col: PackedFloat32Array, keep: Array = [], clear: Array = []) -> Dictionary:
	return RockBody.build(null, rect, col, SIDE, keep, clear, 5)


func _run() -> void:
	var rect := Rect2(0, 0, 64, 64)
	var slope := 1.73
	var face := _hill(rect, slope, 7.0)
	var t := Time.get_ticks_usec()
	var got := _side(rect, slope, 7.0)
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	_ok(not got.is_empty() and got["ledges"] > 60, "RB1 a side of 60 degrees, 64 m long and 7 m high: %s blocks, %s stones, %s outcrops, %d triangles, %.1f ms" % [got.get("ledges"), got.get("stones"), got.get("outcrops"),
		((got["arrays"] as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3, ms])
	var bad := 0
	var planted := 0
	var most := 0.0
	var blocks := _beds_of(got)
	var level := 0
	var leant := 0
	for st: PackedVector3Array in blocks:
		var o := _over(rect, face, st, 0.0) / sqrt(1.0 + slope * slope)      # square to the face
		most = maxf(most, o.y)
		bad += int(o.y < 0.02 or o.y > 0.75 or o.x > -0.10)
		planted += int((_over(rect, face, st, 0.9 * slope) / sqrt(1.0 + slope * slope)).y > 0.75)
		level += int(_tread(st, 0.0) > 0.35)
		leant += int(_tread(st, 0.45) > 0.35)
	_ok(blocks.size() == got["ledges"] and bad == 0 and planted > blocks.size() / 2 and level == blocks.size() and leant == 0, "RB1 %d blocks stand out of the face by %.2f m at the most, %d wrongly, %d with a level top; planted, pushed 0.9 m out: %d told; planted, leant over by 26 degrees: %d level" % [blocks.size(), most, bad, level, planted, leant])
	var covered := _covered(rect, face, blocks, slope)
	_ok(covered > 0.6 and covered < 0.98, "RB1 %.0f%% of the face lies behind a block, the rest is bare" % (covered * 100.0))
	# RB2
	var soft := _build(rect, _hill(rect, 0.8, 7.0))
	var bank := _build(rect, _hill(rect, slope, 1.5))
	_ok(soft.get("ledges", 0) == 0 and soft.get("outcrops", 0) <= 6 and bank.get("ledges", 0) == 0, "RB2 at 39 degrees %s ledges and %s outcrops, on a bank of 1.5 m %s ledges; planted: the 60 degrees above have %s" % [
		soft.get("ledges", 0), soft.get("outcrops", 0), bank.get("ledges", 0), got["ledges"]])
	# RB3: below the foot of the side (level ground at 20 m) every stone's own lowest point is under the ground, its top over it.
	var v: PackedVector3Array = (got["arrays"] as Array)[Mesh.ARRAY_VERTEX]
	var lone := _groups(v.slice(got["walled"]))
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
	var again := _side(rect, slope, 7.0)
	var next := Rect2(0, 64, 64, 64)
	var other := _side(next, slope, 7.0)
	_ok((again["arrays"] as Array)[Mesh.ARRAY_VERTEX] == v and other["ledges"] > 25 and (other["arrays"] as Array)[Mesh.ARRAY_VERTEX] != v, "RB5 built twice the same; the square beside it has %d ledges of its own" % other["ledges"])
	# RB6
	var solid := {}
	for tris: PackedVector3Array in got["faces"]:
		for q in tris:
			solid[q] = true
	var hulls := 0
	var soft_n := 0
	var tall := 0
	for st: PackedVector3Array in _stones(got):
		var box := AABB(st[0], Vector3.ZERO)
		for q in st:
			box = box.expand(q)
		if box.size.y < 0.8:
			continue
		tall += 1
		var held := solid.has(st[0]) and solid.has(st[st.size() - 1])
		for sh: Array in got["shapes"]:
			held = held or box.has_point((sh[1] as Transform3D).origin)
		soft_n += int(not held)
	for sh: Array in got["shapes"]:
		hulls += int((sh[0] as Vector3).y < RockBody.FIRM_M)
	_ok(tall > 40 and soft_n == 0 and hulls == 0, "RB6 of %d stones over 0.8 m high %d hold nobody; %d hulls lower than a knee" % [tall, soft_n, hulls])
	# RB7: the square laid across the border has the blocks of both, and one drawn 0.5 m aside has not
	var both := {}
	for part: Dictionary in [got, other]:
		for st: PackedVector3Array in _beds_of(part):
			both[st[0].snappedf(0.002)] = true
	var over := Rect2(0, 32, 64, 64)
	var near := 0
	var missed := 0
	var aside := 0
	for st: PackedVector3Array in _beds_of(_side(over, slope, 7.0)):
		if absf(st[0].z - 64.0) > 6.0:
			continue
		near += 1
		missed += int(not both.has(st[0].snappedf(0.002)))
		aside += int(not both.has((st[0] + Vector3(0, 0, 0.5)).snappedf(0.002)))
	_ok(near > 15 and missed == 0 and aside > 10, "RB7 %d blocks within 6 m of the border of two squares, %d of them missing or other than in one square over it; planted, half a metre aside: %d" % [near, missed, aside])
	# RB8
	var high_a := _side(rect, slope, 20.0)
	var high_b := _side(next, slope, 20.0)
	var high_o := _side(over, slope, 20.0)
	var known := {}
	for part: Dictionary in [high_a, high_b]:
		for q in _wall_of(part):
			known[q.snappedf(0.002)] = true
	var by := 0
	var other_ := 0
	var off := 0
	for q in _wall_of(high_o):
		if absf(q.z - 64.0) < 6.0:
			by += 1
			other_ += int(not known.has(q.snappedf(0.002)))
			off += int(not known.has((q + Vector3(0.0, 0.0, 0.5)).snappedf(0.002)))
	# How high the walls stand over the ground before them, and that none of them ends in the air: every line's foot is in the ground.
	var stands := 0.0
	var col20 := _hill(rect, slope, 20.0)
	for q in _wall_of(high_a):
		stands = maxf(stands, q.y - RockBody.ground_on(rect, col20, SIDE, q.x, q.z))
	var open_ := _open(rect, col20, _wall_of(high_a), 0.0)
	var open_up := _open(rect, col20, _wall_of(high_a), 3.0)
	var small := 0
	for st: PackedVector3Array in _beds_of(high_a):
		small += int(st[0].y > 27.0 and st[0].y < 33.0)
	_ok(high_a["walls"] > 60 and small == 0 and stands > 5.0 and stands < 14.0, "RB8 20 m high: %d parts of walls up to %.1f m over the ground below, %d small blocks in its middle (%d at its foot and brow), %d triangles" % [high_a["walls"], stands, small, high_a["ledges"], (high_a["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3])
	_ok(by > 100 and other_ == 0 and off > by / 2, "RB8 %d corners of walls within 6 m of the border, %d other than in one square over it; planted, half a metre aside: %d" % [by, other_, off])
	_ok(open_ == 0 and open_up > 10, "RB8 %d open edges of the walls stand in the air; planted, 3 m higher: %d" % [open_, open_up])
	# What stands plumb the ground's shader draws as a wall of voxels (world_nrm.y <= 0.04): no wall's front may, but for the underside of a brow.
	var wv := _wall_of(high_a)
	var plumb := 0
	var fronts := 0
	var leant_back := 0
	for q in range(0, wv.size(), 3):
		var nr := (wv[q + 2] - wv[q]).cross(wv[q + 1] - wv[q])
		if nr.length() < 0.3 or nr.y > nr.length() * 0.5 or nr.y < -nr.length() * 0.3:
			continue
		fronts += 1
		plumb += int(nr.y <= nr.length() * 0.045)
		if nr.y <= nr.length() * 0.045:
			print("  plumb: %s %s %s" % [wv[q], wv[q + 1], wv[q + 2]])
		leant_back += int(nr.y - nr.length() * RockBody.LEAN <= nr.length() * 0.045)
	_ok(fronts > 200 and plumb == 0 and leant_back > fronts / 4, "RB8 %d of %d faces of the walls stand plumb; planted, without the lean: %d" % [plumb, fronts, leant_back])
	# RB9: the marks of the mesh against the depth seen from above, by a hand's breadth.
	var strips := _strips(high_a, rect, col20)
	RockBody.marks_thin = false
	var plain := _strips(_side(rect, slope, 20.0), rect, col20)
	RockBody.marks_thin = true
	_ok(strips.x == 0 and strips.y == 0 and strips.z > 20 and plain.x >= 3, "RB9 of %d ledges %d under 0.2 m take snow and %d over 0.45 m take none; planted, unmarked: %d" % [strips.z, strips.x, strips.y, plain.x])
	print("test_rock_body: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)


func _kept(p: Vector3) -> bool:
	return Rect2(0, 10, 64, 20).has_point(Vector2(p.x, p.z)) or Vector2(p.x - 27, p.z - 48).length() < 6.0


## The ledges of the walls' tops, one to a square of two metres and bed: (narrow ones that take snow, deep ones that take none, all).
func _strips(b: Dictionary, rect: Rect2, col: PackedFloat32Array) -> Vector3i:
	var v := _wall_of(b)
	var uv: PackedVector2Array = (b["arrays"] as Array)[Mesh.ARRAY_TEX_UV]
	var deepest := {}
	var takes := {}
	var before := {}                      # the square in front of a point's own: a ledge is as deep as it is there too
	for q in range(0, v.size(), 3):
		var nr := (v[q + 2] - v[q]).cross(v[q + 1] - v[q]).normalized()
		if nr.y < 0.8:
			continue
		var mid := (v[q] + v[q + 1] + v[q + 2]) / 3.0
		var id := Vector3i(floori(mid.x * 0.5), floori(mid.z * 0.5), roundi((mid.y - Vector2(mid.x, mid.z).dot(RockBody.DIP)) * 2.0))
		takes[id] = bool(takes.get(id, false)) or fposmod(uv[q].y, 1.0) < 0.0635
		for i in 13:
			for j in 13 - i:
				var p := v[q] + (v[q + 1] - v[q]) * (float(i) / 12.0) + (v[q + 2] - v[q]) * (float(j) / 12.0)
				var up := p.y - RockBody.ground_on(rect, col, SIDE, p.x, p.z)
				if up > 0.0:              # the hill comes out of the ledge so far behind this point of it
					var fall: Array = RockBody.fall_at(rect, col, SIDE, Vector2(p.x, p.z))
					var back: Vector2 = -(fall[0] as Vector2)
					var far := 0.0
					while far < 1.0 and p.y + (back * far).dot(RockBody.DIP) > RockBody.ground_on(rect, col, SIDE, p.x + back.x * far, p.z + back.y * far):
						far += 0.05
					deepest[id] = maxf(float(deepest.get(id, 0.0)), far)
					var fore := Vector2(p.x, p.z) - back * 0.25
					var next := Vector3i(floori(fore.x * 0.5), floori(fore.y * 0.5), id.z)
					if next != id:
						before[id] = next
	var out := Vector3i.ZERO
	for id: Vector3i in deepest:
		var own := float(deepest[id])
		var whole := own
		if before.has(id):
			for up in range(-1, 2):       # (its buried back is raised in rising ground, which shifts the bed's number by one)
				var next: Vector3i = before[id] + Vector3i(0, 0, up)
				if bool(takes.get(next, false)):
					whole = maxf(whole, float(deepest.get(next, 0.0)))
		if RockBody.marks_thin and whole < 0.2 and bool(takes[id]):
			print("  a narrow strip under snow: square %s, %.2f m" % [id, whole])
		out += Vector3i(int(whole < 0.2 and bool(takes[id])), int(own > 0.45 and not bool(takes[id])), 1)
	return out


## The walls' corners (they come first in the mesh).
func _wall_of(b: Dictionary) -> PackedVector3Array:
	return (b["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array).slice(0, b["walled"])


## The edges that only one triangle has, away from the square's rim, with their middle over the ground: a gap one could look into.
func _open(rect: Rect2, col: PackedFloat32Array, v: PackedVector3Array, up: float) -> int:
	var edges := {}
	for k in range(0, v.size(), 3):
		for e in 3:
			var a := v[k + e].snappedf(0.002)
			var b := v[k + (e + 1) % 3].snappedf(0.002)
			var key := [a, b] if a < b else [b, a]
			edges[key] = int(edges.get(key, 0)) + 1
	var out := 0
	for key: Array in edges:
		var m: Vector3 = ((key[0] as Vector3) + (key[1] as Vector3)) * 0.5
		if edges[key] == 1 and rect.grow(-0.5).has_point(Vector2(m.x, m.z)) and (key[0] as Vector3).distance_to(key[1]) > 0.05:
			var over := m.y + up - RockBody.ground_on(rect, col, SIDE, m.x, m.z)
			if over > 0.05:
				out += 1
	return out


## The beds' blocks alone (they come after the walls).
func _beds_of(b: Dictionary) -> Array[PackedVector3Array]:
	return _stones(b).slice(0, b.get("ledges", 0))


## How much of a block, seen from above, is tread: faces within 9 degrees of the beds' own dip. `lean`: the block turned over so far (planted).
func _tread(st: PackedVector3Array, lean: float) -> float:
	var up := Vector3(-RockBody.DIP.x, 1.0, -RockBody.DIP.y).normalized()
	var flat := 0.0
	var all := 0.0
	for k in range(0, st.size(), 3):
		var nr := (st[k + 2] - st[k]).cross(st[k + 1] - st[k]).rotated(Vector3.RIGHT, lean)
		if nr.y <= 0.0:
			continue
		all += nr.y
		if nr.normalized().dot(up) > cos(deg_to_rad(9.0)):
			flat += nr.y
	return flat / all if all > 0.0 else 0.0


## How much of the steep side has a block in front of it, by a net of points on the face.
func _covered(rect: Rect2, col: PackedFloat32Array, blocks: Array[PackedVector3Array], slope: float) -> float:
	var hit := 0
	var n := 0
	for j in range(4, 124, 3):
		var z := rect.position.y + j * 0.5
		for h in range(1, 13):
			var x := 24.0 + sin(z * 0.11) * 3.0 + h * 0.5 / slope
			var p := Vector3(x, RockBody.ground(rect, col, SIDE, x, z), z) + Vector3(slope, 1.0, 0.0).normalized() * 0.04
			n += 1
			for st: PackedVector3Array in blocks:
				var box := AABB(st[0], Vector3.ZERO)
				for q in st:
					box = box.expand(q)
				if box.has_point(p):
					hit += 1
					break
	return float(hit) / float(n)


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
	var v := ((b["arrays"] as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array).slice(b.get("walled", 0))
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
