class_name DoorWay
extends RefCounted
## He has gone into a house, a tower, a hut with walls: to whoever walks without physics a house is one block, and nobody came in after him
## (the crag's camp, 1 January: the room at the foot of the outlaws' own tower was the safest place in the country). Whoever hunts him now
## comes in where there is a way in that stands open, and goes out by it again. A shut door, a window, an arrow slit are no way in; who finds
## none waits outside as before.
##   way_in   the opening he can be reached by: the ground before it and the floor behind it, asked of the world itself by rays
##   step     one step of a hunter through it, or of one who is still inside and hunts nobody there any more

static var on := true                 # tests: false = as it was, a house is one block

const SEEK_M := 12.0                  # so near the house he looks for its door
const BEFORE_M := 0.85                # the ground before an opening, from the house's edge
const DEPTHS: Array[float] = [0.7, 1.5, 2.3]      # the floor behind it: a house's box may be wider than its walls
const HALF_M := 0.3                   # half a man's breadth, as he goes through a door
const KNEE_M := 0.6
const HEAD_M := 1.6
const AGAIN_S := 1.0                  # doors are opened and shut: an opening is looked for again so often
const TURNS: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]

static var _known: Dictionary = {}    # op_lint: static ok, a house's middle -> [when, where he stood, before, behind]; cleared when it grows


static func _ray(space: PhysicsDirectSpaceState3D, a: Vector2, b: Vector2, y: float) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), HitSweeper.WORLD_LAYER)).is_empty()


## There is something to stand on at `p`, no more than `down` below `y`.
static func _floor(space: PhysicsDirectSpaceState3D, p: Vector2, y: float, down: float) -> bool:
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + KNEE_M, p.y), Vector3(p.x, y - down, p.y), HitSweeper.WORLD_LAYER)).is_empty()


## A body can go straight from `a` to `b` over a floor at `floor_y`.
static func clear(space: PhysicsDirectSpaceState3D, a: Vector2, b: Vector2, floor_y: float) -> bool:
	if a.distance_to(b) < 0.02:
		return true
	var side := (b - a).normalized().orthogonal() * HALF_M
	for s: float in [0.0, 1.0, -1.0]:
		if not _ray(space, a + side * s, b + side * s, floor_y + KNEE_M) or not _ray(space, a + side * s, b + side * s, floor_y + HEAD_M):
			return false
	return true


## [the ground before the opening, the floor behind it] of the house `i` of `n`, for one who stands in it at `him`; [] if none stands open.
static func way_in(space: PhysicsDirectSpaceState3D, n: TownNav, i: int, him: Vector3, now: float) -> Array:
	var box: Dictionary = n.boxes[i]
	var c: Vector2 = box["c"]
	var h2 := Vector2(him.x, him.z)
	var k: Variant = _known.get(c)
	if k != null and now >= float(k[0]) and now - float(k[0]) < AGAIN_S and (k[1] as Vector2).distance_to(h2) < 1.0:
		return k[2]
	if _known.size() > 32:
		_known.clear()
	var best: Array = []
	var near := INF
	for side in 4:
		var out: Vector2 = [box["ax"], box["az"], -(box["ax"] as Vector2), -(box["az"] as Vector2)][side]
		var along := out.orthogonal()
		var deep := float(box["hx"] if side % 2 == 0 else box["hz"])
		var half := float(box["hz"] if side % 2 == 0 else box["hx"])
		for u in range(0, int((half - HALF_M) / 0.25) * 2 + 1):
			var at := c + along * (float(u) * 0.25 - float(int((half - HALF_M) / 0.25)) * 0.25) + out * (deep + BEFORE_M)
			if at.distance_to(h2) >= near or n.box_index_at(at, WalkRound.BODY_M) >= 0:
				continue
			for d: float in DEPTHS:
				var behind := at - out * (BEFORE_M + d)
				if d > deep or not _ray(space, at, behind, him.y + KNEE_M):
					break
				if clear(space, at, behind, him.y) and _floor(space, behind, him.y, 0.5) and _floor(space, at, him.y, 1.35) and _ray(space, behind, h2, him.y + KNEE_M) and _ray(space, behind, h2, him.y + HEAD_M):
					best = [at, behind]
					near = at.distance_to(h2)
					break
	_known[c] = [now, h2, best]
	return best


## The step `was` -> `pos` of hunter `f`, through an opening where one is needed. `him`: whom he hunts (INF: nobody). `pace`: metres he may go.
## `r.through` is the house that is no block to him in this step. INF: this is none of its business.
static func step(space: PhysicsDirectSpaceState3D, f: Dictionary, r: WalkRound, was: Vector3, pos: Vector3, him: Vector3, pace: float, dt: float, now: float) -> Vector3:
	r.through = Vector2.INF
	if not on:
		f.erase("through")
		return Vector3.INF
	var a := Vector2(was.x, was.z)
	var n := WalkRound.nav(a)
	var t: Dictionary = f.get("through", {})
	var inside := false
	if not t.is_empty():
		var hold := n.box_index_at(t["c"] as Vector2, 0.0)
		inside = hold >= 0 and _in(n.boxes[hold], a)
		if not inside and a.distance_to(t["before"] as Vector2) > 1.5:
			f.erase("through")
			t = {}
	var way: Array = []
	if him.is_finite():
		var h2 := Vector2(him.x, him.z)
		if a.distance_to(h2) < SEEK_M and WalkRound.thing_at(h2) == Vector2.INF:
			var i := n.box_index_at(h2, 0.0)
			if i >= 0 and (not inside or (n.boxes[i]["c"] as Vector2).is_equal_approx(t["c"])):
				way = way_in(space, n, i, him, now)
				if not way.is_empty() and not inside:
					t = {"c": n.boxes[i]["c"], "before": way[0], "behind": way[1], "y": him.y}
					f["through"] = t
				elif not way.is_empty() or inside:
					way = [t["before"], t["behind"]]
	if t.is_empty() or (way.is_empty() and not inside):
		return Vector3.INF
	var before: Vector2 = t["before"]
	var behind: Vector2 = t["behind"]
	var y := float(t["y"])
	if not inside and a.distance_to(before) > 0.45 and not clear(space, a, behind, y):      # he goes round the house to its door
		var far := before - a
		var to := a + far.normalized() * minf(pace, far.length())
		return r.next(was, Vector3(to.x, was.y, to.y), dt, Vector3(before.x, was.y, before.y))
	r.through = t["c"]
	var to2 := Vector2(pos.x, pos.z)
	if not way.is_empty() and clear(space, a, Vector2(him.x, him.z), y):
		pass                                              # he has him before him: he fights as anywhere
	else:
		var goal := behind
		if way.is_empty():                                # nobody in here any more: out again
			goal = before if a.distance_to(behind) < 0.4 or clear(space, a, before, y) else behind
		elif a.distance_to(behind) < 0.3:
			goal = Vector2(him.x, him.z)
		var go := goal - a
		to2 = a + go.normalized() * minf(pace, go.length())
		r.bent = true
	var on_to := walled(space, a, to2, y)
	return Vector3(on_to.x, pos.y, on_to.y)


## `to`, or as far beside it as the walls leave him a way.
static func walled(space: PhysicsDirectSpaceState3D, a: Vector2, to: Vector2, y: float) -> Vector2:
	var go := to - a
	if go.length() < 1e-5:
		return to
	for turn: float in TURNS:
		var w := go.rotated(turn)
		var ahead := a + w + w.normalized() * HALF_M
		if _ray(space, a, ahead, y + KNEE_M) and _ray(space, a, ahead, y + HEAD_M):
			return a + w
	return a


static func _in(box: Dictionary, p: Vector2) -> bool:
	var l := TownNav._local(box, p)
	return absf(l.x) < float(box["hx"]) + WalkRound.BODY_M + 0.01 and absf(l.y) < float(box["hz"]) + WalkRound.BODY_M + 0.01
