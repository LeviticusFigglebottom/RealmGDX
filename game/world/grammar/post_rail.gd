extends RefCounted
## Post and rail, the one maker of it: by Belorgard's trails (VoxelOverworld), round the settlements' yards and paddocks,
## where a woven hurdle stands on the same line (panels),
## (SettlementDress) and round the stock's pens (StockPens). Posts stand at even distance on the run's true line, at its corners and,
## stouter, at its ends, where a gate, a door's path or a road goes through; the rails slant from post to post as the ground does. (Laid as a stair of half-metre cells, every turn of the stair was a
## post: a fence that ran aslant was nothing but posts with stumps of rail.)
## Pure but for the craft's cache of its pieces: any worker with a craft of its own.
## Use: const PostRail := preload("res://world/grammar/post_rail.gd").

const BAY_M := 2.0                     # the bay it aims for; from half of it to BAY_MOST_M
const BAY_MOST_M := 2.3
const BAY_LEAST_M := 1.0
const CORNER_M := 0.36                 # a line's cells lie so far beside it at most: less is no corner
const STEEP := 1.0                     # metres up a metre: no rail goes up a cliff
const SAG_M := 0.3                     # the ground so far over or under the rails' own line between two posts gets a post of its own
const SOLID_H := 0.9                   # what a body and a beast walk against; a man who jumps gets over it
const HALF_M := 0.15
const END_M := 0.25                    # ... a hand past the last post: where a gate's or a wall's gap begins


## The true line of a chain of 0.5 m cells (their middles, in order): its ends and its corners.
static func line_of(cells: PackedVector2Array) -> PackedVector2Array:
	if cells.size() < 3:
		return cells
	var keep := PackedByteArray()
	keep.resize(cells.size())
	keep[0] = 1
	keep[cells.size() - 1] = 1
	var open: Array[Vector2i] = [Vector2i(0, cells.size() - 1)]
	while not open.is_empty():
		var s: Vector2i = open.pop_back()
		var far := CORNER_M
		var at := -1
		for k in range(s.x + 1, s.y):
			var d := Geometry2D.get_closest_point_to_segment(cells[k], cells[s.x], cells[s.y]).distance_to(cells[k])
			if d > far:
				far = d
				at = k
		if at >= 0:
			keep[at] = 1
			open.append(Vector2i(s.x, at))
			open.append(Vector2i(at, s.y))
	var out := PackedVector2Array()
	for k in cells.size():
		if keep[k] == 1:
			out.append(cells[k])
	return out


## Where the posts and rails of a line stand: {posts: PackedVector3Array (their feet), turn: PackedFloat32Array (each post's yaw),
## bays: Array[Vector2i] (the posts at either end)}. `ground`: Callable(x, z) -> float.
static func lay(line: PackedVector2Array, ground: Callable) -> Dictionary:
	var pts := line.duplicate()
	var closed := pts.size() > 3 and pts[0].distance_to(pts[pts.size() - 1]) < 0.01
	var k := 1
	while pts.size() > 2 and k < pts.size():      # a corner too near the one before it is no corner; an end always is
		if pts[k].distance_to(pts[k - 1]) >= BAY_LEAST_M:
			k += 1
		elif k < pts.size() - 1:
			pts.remove_at(k)
		else:
			pts.remove_at(k - 1)
			k -= 1
			if k < 1:
				break
	var feet := PackedVector2Array()
	if pts.size() > 1 and (pts.size() > 2 or pts[0].distance_to(pts[1]) >= BAY_LEAST_M):
		for s in pts.size() - 1:
			var n := maxi(1, ceili(pts[s].distance_to(pts[s + 1]) / BAY_MOST_M - 0.001))
			for q in n:
				feet.append(pts[s].lerp(pts[s + 1], float(q) / float(n)))
		if closed:
			feet.append(pts[0])            # back at the first post: no second one there
		else:
			feet.append(pts[pts.size() - 1])
	var posts := PackedVector3Array()
	for q in feet.size():
		var p := feet[q]
		var y := float(ground.call(p.x, p.y))
		if q > 0 and feet[q - 1].distance_to(p) >= BAY_LEAST_M * 2.0:
			var m := (feet[q - 1] + p) * 0.5
			var my := float(ground.call(m.x, m.y))
			if absf(my - (posts[posts.size() - 1].y + y) * 0.5) > SAG_M:
				posts.append(Vector3(m.x, my, m.y))
		posts.append(Vector3(p.x, y, p.y))
	if closed and posts.size() > 1:
		posts.resize(posts.size() - 1)
	var bays: Array[Vector2i] = []
	var turn := PackedFloat32Array()
	for q in posts.size():
		var a := posts[maxi(q - 1, 0)]
		var b := posts[mini(q + 1, posts.size() - 1)]
		turn.append(-atan2(b.z - a.z, b.x - a.x))
		if q > 0 and absf(posts[q].y - a.y) <= STEEP * Vector2(posts[q].x - a.x, posts[q].z - a.z).length():
			bays.append(Vector2i(q - 1, q))
	if closed and posts.size() > 2:
		var last := posts.size() - 1
		if absf(posts[last].y - posts[0].y) <= STEEP * Vector2(posts[last].x - posts[0].x, posts[last].z - posts[0].z).length():
			bays.append(Vector2i(last, 0))
	return {"posts": posts, "turn": turn, "bays": bays}


## Draws `laid` into `batch` (null: nothing drawn), less `origin`, by the craft's own pieces.
static func draw(laid: Dictionary, craft: Object, batch: RefCounted, origin := Vector3.ZERO) -> void:
	if not is_instance_valid(batch):
		return
	var posts: PackedVector3Array = laid["posts"]
	var turn: PackedFloat32Array = laid["turn"]
	var held := PackedInt32Array()            # rails' ends at each post: at a gate, a road, the end of a run there is but one
	held.resize(posts.size())
	for bay: Vector2i in laid["bays"]:
		held[bay.x] += 1
		held[bay.y] += 1
	for q in posts.size():
		batch.call(&"add_arrays", craft.call(&"boundary_piece", "rail_post" if held[q] > 1 else "rail_gate", _pick(posts[q], 3)), Transform3D(Basis(Vector3.UP, turn[q]), posts[q] - origin))
	for bay: Vector2i in laid["bays"]:
		var d := posts[bay.y] - posts[bay.x]
		var flat := Vector3(d.x, 0.0, d.z).normalized()
		# The rails' piece is BAY_M long: drawn out to the bay, and sheared up with the ground, so the posts stay upright.
		var lean := Basis(d / BAY_M, Vector3.UP, flat.cross(Vector3.UP))
		batch.call(&"add_arrays", craft.call(&"boundary_piece", "rail_bay", _pick(posts[bay.x], 3)), Transform3D(lean, (posts[bay.x] + posts[bay.y]) * 0.5 - origin))


static func _pick(p: Vector3, n: int) -> int:
	return posmod(roundi(p.x * 7.0) * 31 + roundi(p.z * 7.0) * 17, n)


## Where the half-metre pieces of a woven fence stand on the same line: each drawn out a little to fill its bay and sheared up with the
## ground, edge to edge. (By the cells, a hurdle that ran aslant was a stair of loose screens.)
static func panels(laid: Dictionary, wide := 0.5) -> Array[Transform3D]:
	var posts: PackedVector3Array = laid["posts"]
	var out: Array[Transform3D] = []
	for bay: Vector2i in laid["bays"]:
		var d := posts[bay.y] - posts[bay.x]
		var flat := Vector3(d.x, 0.0, d.z)
		var n := maxi(1, roundi(flat.length() / wide))
		var lean := Basis(d / (float(n) * wide), Vector3.UP, flat.normalized().cross(Vector3.UP))
		for q in n:
			out.append(Transform3D(lean, posts[bay.x].lerp(posts[bay.y], (float(q) + 0.5) / float(n))))
	return out


## What a body and a beast walk against: a wall a bay, its top slanting with the rails.
static func solid(laid: Dictionary, faces: PackedVector3Array, origin := Vector3.ZERO, high := SOLID_H) -> void:
	var posts: PackedVector3Array = laid["posts"]
	var bays: Array[Vector2i] = laid["bays"]
	for k in bays.size():
		var a := posts[bays[k].x] - origin
		var b := posts[bays[k].y] - origin
		var along := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
		if bays[k - 1 if k > 0 else bays.size() - 1].y != bays[k].x:
			a -= along * END_M
		if bays[k + 1 if k < bays.size() - 1 else 0].x != bays[k].y:
			b += along * END_M
		var side := along.cross(Vector3.UP) * HALF_M
		var lo := Vector3(0, -0.25, 0)
		var hi := Vector3(0, high, 0)
		var c: Array[Vector3] = [a - side + lo, b - side + lo, b + side + lo, a + side + lo, a - side + hi, b - side + hi, b + side + hi, a + side + hi]
		for i: int in WALLS:
			faces.append(c[i])


## Four sides and a lid, by the corners above.
const WALLS: Array[int] = [0, 1, 5, 0, 5, 4, 1, 2, 6, 1, 6, 5, 2, 3, 7, 2, 7, 6, 3, 0, 4, 3, 4, 7, 4, 5, 6, 4, 6, 7]


## The middles of its half metres, bay by bay: for the census, the flora and the tests.
static func spots(laid: Dictionary) -> PackedVector3Array:
	var posts: PackedVector3Array = laid["posts"]
	var out := PackedVector3Array()
	for bay: Vector2i in laid["bays"]:
		var n := maxi(1, roundi(Vector2(posts[bay.y].x - posts[bay.x].x, posts[bay.y].z - posts[bay.x].z).length() * 2.0))
		for q in n:
			out.append(posts[bay.x].lerp(posts[bay.y], (float(q) + 0.5) / float(n)))
	return out
