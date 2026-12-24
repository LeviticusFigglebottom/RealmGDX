extends SceneTree
## A trunk stops a shot, a shoulder and a horse where it is drawn. For every fine tree of the lands and the valley: level lines from
## eight sides, a hand to a shoulder high, against the bodies of its stems (FineFlora._posts) and against its drawn wood. A line stopped
## more than 6 cm beside the wood is a shot that looked free; one that passes through drawn wood missed what it should have struck.
## godot --headless --path game --script res://world/nature/tests/test_boles.gd

const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const HEIGHTS := [1.0, 1.2, 1.4, 1.6, 1.75]
const BESIDE_M := 0.06

var _fails := 0


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


## The sides of a box or prism of boxes(), as the physics has them.
static func _planes(c: Vector3, z: Vector3, lie: Basis, eight: bool) -> Array[Plane]:
	var out: Array[Plane] = []
	var pts: Array[Vector2] = []
	if eight:
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0
			pts.append(Vector2(cos(a) * z.x * 0.5, sin(a) * z.z * 0.5))
	else:
		pts = [Vector2(z.x, z.z) * 0.5, Vector2(-z.x, z.z) * 0.5, Vector2(-z.x, -z.z) * 0.5, Vector2(z.x, -z.z) * 0.5]
	for k in pts.size():
		var p := pts[k]
		var q := pts[(k + 1) % pts.size()]
		var n2 := Vector2((q - p).y, -(q - p).x).normalized()
		out.append(Plane(lie * Vector3(n2.x, 0, n2.y), c + lie * Vector3(p.x, 0, p.y)))
	out.append(Plane(lie.y, c + lie.y * z.y * 0.5))
	out.append(Plane(-lie.y, c - lie.y * z.y * 0.5))
	return out


## The sides of a stem's body: every three corners with all the others behind them.
static func _hull(b: Array) -> Array[Plane]:
	var pts := PackedVector3Array()
	for q: Vector3 in Bank.corners_of(b):
		pts.append((b[0] as Vector3) + Bank.lie_of(b) * (q * (b[1] as Vector3)))
	if pts.is_empty():
		return _planes(b[0], b[1], Bank.lie_of(b), Bank.is_round(b))
	var out: Array[Plane] = []
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			for k in range(j + 1, pts.size()):
				var nm := (pts[j] - pts[i]).cross(pts[k] - pts[i])
				if nm.length() < 1e-7:
					continue
				nm = nm.normalized()
				var front := false
				var back := false
				for q2: Vector3 in pts:
					var d := nm.dot(q2 - pts[i])
					front = front or d > 1e-4
					back = back or d < -1e-4
				if front and back:
					continue
				var side := Plane(-nm if front else nm, pts[i])
				if not out.any(func(p: Plane) -> bool: return p.normal.dot(side.normal) > 0.99999 and absf(p.d - side.d) < 1e-3):
					out.append(side)
	return out


## [lines the shapes stop, of those the ones beside the wood, lines through drawn wood they let pass, the widest miss].
static func _held(tm: TriangleMesh, posts: Array, square: bool) -> Array:
	var walls: Array = []
	for b: Array in posts:
		walls.append(_hull(b) if not square else _planes(b[0], b[1], Basis.IDENTITY, false))
	var stop := 0
	var beside := 0
	var through := 0
	var worst := 0.0
	for h: float in HEIGHTS:
		for a8 in 8:
			var way := Vector3(sin(a8 * TAU / 8.0 + 0.2), 0, cos(a8 * TAU / 8.0 + 0.2))
			var side := way.cross(Vector3.UP)
			for k in range(-50, 51):
				var from := side * (k * 0.02) - way * 6.0 + Vector3(0, h, 0)
				var hit := walls.any(func(w: Array[Plane]) -> bool: return not Geometry3D.segment_intersects_convex(from, from + way * 12.0, w).is_empty())
				var seen := not tm.intersect_segment(from, from + way * 12.0).is_empty()
				if seen and not hit:
					through += 1
				if not hit:
					continue
				stop += 1
				if seen:
					continue
				var off := 0.02
				while off < 0.6 and tm.intersect_segment(from + side * off, from + side * off + way * 12.0).is_empty() and tm.intersect_segment(from - side * off, from - side * off + way * 12.0).is_empty():
					off += 0.02
				worst = maxf(worst, off)
				beside += 1 if off > BESIDE_M else 0
	return [stop, beside, through, worst]


func _initialize() -> void:
	var fs: RefCounted = FloraSet.new()
	var names: Array = []
	for v: String in fs.variants:
		if bool((fs.variants[v] as Dictionary).get("tree", false)):
			names.append(v)
	for v: String in Bank.TREES:
		if not names.has(v):
			names.append(v)
	var kinds := 0
	var shapes := 0
	var off: Array[String] = []
	var thin: Array[String] = []
	var bent: Array[String] = []
	var now := [0, 0]
	var was := [0, 0]
	for v: String in names:
		var lv: Array = fs.fine_levels(v)
		if lv.is_empty():
			continue
		kinds += 1
		var arr: Array = lv[1]["arrays"]
		var posts: Array = Bank.Fine.boxes(arr, true).filter(func(b: Array) -> bool: return (b[0] as Vector3).y - (b[1] as Vector3).y * 0.5 < 1.8)
		var at: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ks: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var faces := PackedVector3Array()
		for t in range(0, ii.size(), 3):
			if ks[ii[t]].y > 1.5:
				for k in 3:
					faces.append(at[ii[t + k]])
		var tm := TriangleMesh.new()
		tm.create_from_faces(faces)
		var n := _held(tm, posts, false)
		var q := _held(tm, posts, true)
		shapes += posts.size()
		var said := "%s: %d shapes; stops %d, %d beside (by at most %.2f m), lets %d through; upright and square %d of %d beside" % [v, posts.size(), n[0], n[1], n[3], n[2], q[1], q[0]]
		print("     " + said)
		if not posts.all(func(b: Array) -> bool: return Bank.is_round(b)):
			bent.append(said)
			continue
		now[0] += n[0]
		now[1] += n[1]
		was[0] += q[0]
		was[1] += q[1]
		if int(n[1]) * 50 > int(n[0]):
			off.append(said)
		if int(n[2]) * 4 > int(n[0]) or n[0] == 0:
			thin.append(said)
	_ok(kinds > 40 and off.is_empty(), "%d kinds in %d shapes; at most one line in fifty is stopped beside the wood: %s" % [kinds, shapes, off])
	_ok(thin.is_empty(), "their wood is not flown through: %s" % [thin])
	_ok(bent.is_empty(), "none is left a square box: %s" % [bent])
	_ok(int(was[1]) * int(now[0]) > 5 * int(now[1]) * int(was[0]) and was[1] > 100, "the planted fault, the same shapes upright and square, is found out: %d of %d beside against %d of %d" % [was[1], was[0], now[1], now[0]])
	print("SUMMARY: %s" % ("all green" if _fails == 0 else "%d FAIL" % _fails))
	quit(0 if _fails == 0 else 1)
