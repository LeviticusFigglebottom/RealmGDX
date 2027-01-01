class_name DoorWay
extends RefCounted
## He has gone into a house, a tower, a hut with walls: to whoever walks without physics a house is one block, and nobody came in after him
## (the crag's camp, 1 January: the room at the foot of the outlaws' own tower was the safest place in the country). Whoever hunts him now
## comes in where there is a way in that stands open, and goes out by it again. A shut door, a window, an arrow slit are no way in; who finds
## none waits outside as before.
##   way_in   the opening he can be reached by: the ground before it and the floor behind it, asked of the world itself by rays
##   step     one step of a hunter through it, or of one who is still inside and hunts nobody there any more

static var on := true                 # tests: false = as it was, a house is one block

const LEAF := &"door_leaf"            # the group of a door's own body, which turns away when it is opened
const SEEK_M := 12.0                  # so near the house he looks for its door
const BEFORE_M := 0.85                # the ground before an opening, from the house's edge
const DEPTHS: Array[float] = [0.7, 1.5, 2.3, 3.1]      # the floor behind it: a house's box may be wider than its walls
const HALF_M := 0.3                   # half a man's breadth, as he goes through a door
const LONG_M := 0.55                  # a wolf behind its shoulders
const KNEE_M := 0.6
const HEAD_M := 1.6
const AGAIN_S := 1.0                  # doors are opened and shut: an opening is looked for again so often
const PACE_MPS := 1.0                 # who waits at the mouth goes up and down beside it
const BACK_S := 8.0                   # so long they keep out of his sight then; twice and three times as long when he does it again
const FORGET_S := 60.0
const TURNS: Array[float] = [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]

static var draws_back := true          # tests: false = they stand there and are shot

static var _shot: Dictionary = {}     # op_lint: static ok, a house's middle -> [until when they keep out of sight, how often, last]; cleared with _pass
static var _pass: Dictionary = {}     # op_lint: static ok, a house's middle -> [who is in its doorway, when]; cleared when it grows
static var _inside: Dictionary = {}   # op_lint: static ok, a house's middle -> {who is in the room: [when, where]}; who is gone goes out by himself
static var _waits: Dictionary = {}    # op_lint: static ok, a house's middle -> {who waits beside it: [when, his place]}; cleared with it
static var _leaves: Array[RID] = []   # op_lint: static ok, set only while shut_way looks: the door leaves its rays go through
static var _shut: Dictionary = {}     # op_lint: static ok, a house's middle -> [when, before, behind]; cleared when it grows
static var _known: Dictionary = {}    # op_lint: static ok, a house's middle -> [when, where he stood, before, behind]; cleared when it grows


static func _ray(space: PhysicsDirectSpaceState3D, a: Vector2, b: Vector2, y: float) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), HitSweeper.WORLD_LAYER, _leaves)).is_empty()


## From `a` one comes to somebody at `b` without a wall between. (He may stand hard against a stair or a chest: an arm's length of it is his.)
static func _sees(space: PhysicsDirectSpaceState3D, a: Vector2, b: Vector2, floor_y: float) -> bool:
	b = b.move_toward(a, 0.45)
	return _ray(space, a, b, floor_y + KNEE_M) and _ray(space, a, b, floor_y + HEAD_M)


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
	var c: Vector2 = n.boxes[i]["c"]
	var h2 := Vector2(him.x, him.z)
	var k: Variant = _known.get(c)
	if k != null and now >= float(k[0]) and now - float(k[0]) < AGAIN_S and (k[1] as Vector2).distance_to(h2) < 1.0:
		return k[2]
	if _known.size() > 32:
		_known.clear()
	var best := _look(space, n, i, him)
	_known[c] = [now, h2, best]
	return best


## The same for a door that is shut: where it is, when nothing but its leaf stands in the way; [] if he has none.
static func shut_way(tree: SceneTree, space: PhysicsDirectSpaceState3D, n: TownNav, i: int, him: Vector3, now: float) -> Array:
	var box: Dictionary = n.boxes[i]
	var c: Vector2 = box["c"]
	var k: Variant = _shut.get(c)
	if k != null and now >= float(k[0]) and now - float(k[0]) < AGAIN_S:
		return k[1]
	if _shut.size() > 32:
		_shut.clear()
	var best: Array = []
	for l: Node in tree.get_nodes_in_group(LEAF):
		var b := l as CollisionObject3D
		if b != null and Vector2(b.global_position.x, b.global_position.z).distance_to(c) < Vector2(box["hx"], box["hz"]).length() + 1.5:
			_leaves.append(b.get_rid())
	if not _leaves.is_empty():
		best = _look(space, n, i, him)
		_leaves = []
	_shut[c] = [now, best]
	return best


static func _look(space: PhysicsDirectSpaceState3D, n: TownNav, i: int, him: Vector3) -> Array:
	var box: Dictionary = n.boxes[i]
	var c: Vector2 = box["c"]
	var h2 := Vector2(him.x, him.z)
	var best: Array = []
	var near := INF
	for side in 4:
		var out: Vector2 = [box["ax"], box["az"], -(box["ax"] as Vector2), -(box["az"] as Vector2)][side]
		var along := out.orthogonal()
		var deep := float(box["hx"] if side % 2 == 0 else box["hz"])
		var half := float(box["hz"] if side % 2 == 0 else box["hx"])
		for u in range(0, int((half - HALF_M) / 0.25) * 2 + 1):
			var at := c + along * (float(u) * 0.25 - float(int((half - HALF_M) / 0.25)) * 0.25) + out * (deep + BEFORE_M)
			if n.box_index_at(at, WalkRound.BODY_M) >= 0:
				continue
			for d: float in DEPTHS:
				var behind := at - out * (BEFORE_M + d)
				if d > deep or not _ray(space, at, behind, him.y + KNEE_M):
					break
				if clear(space, at, behind, him.y) and _floor(space, behind, him.y, 0.5) and _floor(space, at, him.y, 1.35) and _sees(space, behind, h2, him.y):
					var far := at.distance_to(h2) + absf((h2 - at).dot(along)) + d * 0.01      # the straightest, and the nearest to him
					if far < near:
						near = far
						best = [at, behind]
					break
	return best


## The step `was` -> `pos` of hunter `f`, through an opening where one is needed. `him`: whom he hunts (INF: nobody). `pace`: metres he may go.
## `r.through` is the house that is no block to him in this step. INF: this is none of its business.
static func step(space: PhysicsDirectSpaceState3D, f: Dictionary, r: WalkRound, was: Vector3, pos: Vector3, him: Vector3, pace: float, dt: float, now: float) -> Vector3:
	r.through = Vector2.INF
	f.erase("walled_off")
	f.erase("door_wait")
	f.erase("at_mouth")
	if not on:
		f.erase("through")
		return Vector3.INF
	var a := Vector2(was.x, was.z)
	var n := WalkRound.walls(a)
	var t: Dictionary = f.get("through", {})
	var inside := false
	if not t.is_empty():
		inside = _in(t["box"], a)
		if not inside and a.distance_to(t["before"] as Vector2) > 1.5:
			f.erase("through")
			t = {}
	if t.is_empty() and now >= float(f.get("seeks_out", -INF)):       # between four walls and no memory of how (a journey loaded, somebody set down there)
		var j := n.box_index_at(a, 0.0)
		if j >= 0 and WalkRound.thing_at(a) == Vector2.INF:
			var out := way_in(space, n, j, was, now)
			if out.is_empty():
				f["seeks_out"] = now + AGAIN_S
			else:
				t = {"box": n.boxes[j], "c": n.boxes[j]["c"], "before": out[0], "behind": out[1], "y": was.y}
				f["through"] = t
				inside = true
	var way: Array = []
	if him.is_finite():
		var h2 := Vector2(him.x, him.z)
		if a.distance_to(h2) < SEEK_M and WalkRound.thing_at(h2) == Vector2.INF:
			if inside and _in(t["box"], h2):                  # (he keeps to the door he came by)
				way = [t["before"], t["behind"]]
			elif not inside:
				var i := n.box_index_at(h2, 0.0)
				way = way_in(space, n, i, him, now) if i >= 0 else []
				if not way.is_empty():
					t = {"box": n.boxes[i], "c": n.boxes[i]["c"], "before": way[0], "behind": way[1], "y": him.y}
					f["through"] = t
	if t.is_empty() or (way.is_empty() and not inside):
		return Vector3.INF
	var before: Vector2 = t["before"]
	var behind: Vector2 = t["behind"]
	var y := float(t["y"])
	var inward := (behind - before).normalized()
	var deep := (a - before).dot(inward)                  # how far he is through the opening
	var through := before.distance_to(behind)
	var room := LONG_M if f.has("role") else 0.0           # a beast's hind end would hang in the door frame: it goes in farther
	if not way.is_empty() and not _sees(space, a, Vector2(him.x, him.z), y):
		f["walled_off"] = true                            # (no blow at a wall he stands behind)
	var in_line := absf((a - before).dot(inward.orthogonal())) < 0.3
	var id := String(f.get("id", ""))
	var passing := in_line and deep > -0.1 and deep < through + room
	var full := not inside and not (passing and deep > 0.35) and _others(t["c"], id, now).size() >= _holds(t["box"], room > 0.0)
	if (not passing or deep < 0.35) and not (inside and not way.is_empty()) and (full or not _free(t["c"], id, now)) and (inside or a.distance_to(before) < 3.5):
		if inside:                                        # somebody goes through just now: a door lets one through at a time
			return was
		var wait := _beside(t["c"], id, now)              # he waits beside it with his eyes on the opening, not on the wall
		var aim := Vector2(him.x, him.z)
		f["at_mouth"] = "waits"
		var spot := before + inward.orthogonal() * (wait + signf(wait) * (0.2 + 0.45 * sin(now * 1.3))) - inward * 0.25
		if draws_back and keeps_off(t["c"], now):         # out of the line of his arrows, along the wall, and round its corner if need be
			f["at_mouth"] = "off"
			var out_m := 1.25
			while out_m < 6.0 and _sees(space, before + inward.orthogonal() * signf(wait) * out_m, aim, y):
				out_m += 0.5
			spot = before + inward.orthogonal() * signf(wait) * (out_m + absf(wait) - 1.0)
		elif a.distance_to(spot) < 1.0:
			pace = minf(pace, PACE_MPS * dt)
		var go_by := spot - a
		var eyes := go_by if go_by.length() > (0.25 if room > 0.0 else 1.0) else behind - a      # a beast turns as it paces; a man keeps his eyes on the opening
		f["door_wait"] = atan2(eyes.x, eyes.y)
		if go_by.length() < 0.1:
			return was
		var aside := a + go_by.normalized() * minf(pace, go_by.length())
		return r.next(was, Vector3(aside.x, was.y, aside.y), dt, Vector3(spot.x, was.y, spot.y))
	if passing:
		_pass[t["c"]] = [id, now]
	if not inside and a.distance_to(before) > 0.45 and not (in_line and deep > 0.0 and deep < through + 0.1):      # he goes round the house to its door
		var by := _round(t["box"], a, before)
		var far := by - a
		var to := a + far.normalized() * minf(pace, far.length())
		f["door_wait"] = atan2(far.x, far.y)               # his eyes on his way, not on the wall he is behind
		return r.next(was, Vector3(to.x, was.y, to.y), dt, Vector3(by.x, was.y, by.y))
	r.through = t["c"]
	r.bent = false
	var to2 := Vector2(pos.x, pos.z)
	var past := deep > through - 0.3 + room
	var at_door := not way.is_empty() and a.distance_to(Vector2(him.x, him.z)) < 1.6 and (Vector2(him.x, him.z) - before).dot(inward) < through + 0.6      # he holds the door himself
	if at_door and not f.has("walled_off"):
		pass
	elif not (past and not way.is_empty() and _sees(space, a, Vector2(him.x, him.z), y)):      # (who has him before him fights as anywhere)
		var goal := Vector2(him.x, him.z) if past else behind + inward * room
		if way.is_empty():                                # nobody in here any more: out again
			goal = before if in_line or not past and a.distance_to(behind) < 0.4 else behind
		var go := goal - a
		to2 = a + go.normalized() * minf(pace, go.length())
		r.bent = true
	else:                                                # his ring round him is wider than the room: he does not back into the doorway
		var back := through + room + 0.05 - (to2 - before).dot(inward)      # (and leaves it to the next)
		if back > 0.0:
			to2 += inward * minf(back, maxf(pace, deep - (to2 - before).dot(inward)))
	var on_to := walled(space, a, to2, y, HALF_M + room * 0.6)
	if deep > through - 0.3:                             # in the room: off the wall behind it, and out of each other
		var off := Vector2.ZERO
		if String(f.get("state", "")) != "active":
			for o: Vector2 in _others(t["c"], id, now):
				var d := on_to - o
				var gap := 0.65 + room * 0.3 - d.length()
				if gap > 0.0:
					off += (d.normalized() if d.length() > 0.01 else inward.orthogonal()) * gap
		off = off.limit_length(maxf(pace, 1.5 * dt))
		if room > 0.0:                                     # the wall first: no step of its ring leads its hind end into it, and who turns about gives way as fast as it turns
			off += _tail_off(space, f, on_to + off, was.y).limit_length(on_to.distance_to(a) + 5.0 * dt)
		if off.length() > 0.001:
			on_to = walled(space, on_to, on_to + off, y)
		(_inside.get_or_add(t["c"], {}) as Dictionary)[id] = [now, on_to]
	return Vector3(on_to.x, pos.y, on_to.y)


## How far a beast at `p` has to step off, so that its hind end is in no wall, chest or stair behind it.
static func _tail_off(space: PhysicsDirectSpaceState3D, f: Dictionary, p: Vector2, y: float) -> Vector2:
	var back := -Vector2(sin(float(f["yaw"])), cos(float(f["yaw"]))) * (LONG_M + 0.2)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.75, p.y), Vector3(p.x + back.x, y + 0.75, p.y + back.y), HitSweeper.WORLD_LAYER))
	if hit.is_empty():
		return Vector2.ZERO
	var n := Vector2(hit["normal"].x, hit["normal"].z).normalized()
	var deep := p + back - Vector2(hit["position"].x, hit["position"].z)
	return n * maxf(0.0, -deep.dot(n))


static func _tail_free(space: PhysicsDirectSpaceState3D, p: Vector2, yaw: float, y: float) -> bool:
	return _ray(space, p, p - Vector2(sin(yaw), cos(yaw)) * LONG_M, y + 0.75)


## [where, which way] a beast stands after this step from `was`, `from` to `p`, `to`: it goes and turns only as far as its hind end has room
## (a pillar that stands out of the wall is no sooner seen than it would be in it). _tail_off makes that room, step by step.
static func stands(space: PhysicsDirectSpaceState3D, was: Vector3, p: Vector3, from: float, to: float) -> Array:
	for k: Array in [[p, to], [p, lerp_angle(from, to, 0.5)], [p, from], [was, to], [was, from]]:
		if _tail_free(space, Vector2(k[0].x, k[0].z), k[1], k[0].y):
			return k
	return [p, to]


## Where the others stand who are in the house at `c`.
static func _others(c: Vector2, id: String, now: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var h: Dictionary = _inside.get(c, {})
	for o: String in h.keys():
		if now - float(h[o][0]) > 0.3 or now < float(h[o][0]):
			h.erase(o)
		elif o != id:
			out.append(h[o][1])
	if h.is_empty():
		_inside.erase(c)
	return out


## So many hunters have room in there beside him; the others wait at the door.
static func _holds(box: Dictionary, beasts: bool) -> int:
	return maxi(1, int(4.0 * float(box["hx"]) * float(box["hz"]) / (8.5 if beasts else 6.0)))


## Nobody but `id` is in the doorway of the house at `c`.
static func _free(c: Vector2, id: String, now: float) -> bool:
	var h: Variant = _pass.get(c)
	return h == null or String(h[0]) == id or now < float(h[1]) or now - float(h[1]) > 0.15


## He has shot at those who wait before the house at `c`, or close by them: they keep out of his sight, longer every time.
static func shot(c: Vector2, now: float) -> void:
	var s: Array = _shot.get(c, [-INF, 0, -INF])
	if now < float(s[0]) and now >= float(s[2]):          # (they are on their way already)
		return
	var often := int(s[1]) + 1 if now >= float(s[2]) and now - float(s[2]) < FORGET_S else 1
	_shot[c] = [now + BACK_S * minf(float(often), 3.0), often, now]


static func keeps_off(c: Vector2, now: float) -> bool:
	var s: Variant = _shot.get(c)
	return s != null and now < float(s[0]) and now >= float(s[2])


## An arrow or a spell came down at `p`: whoever waits at a door near by has had his warning, hit or not.
static func fell_near(p: Vector3, hunters: Array, now: float) -> void:
	for f: Dictionary in hunters:
		if f.has("at_mouth") and bool(f["alive"]) and (f["pos"] as Vector3).distance_to(p) < 2.5 and not (f.get("through", {}) as Dictionary).is_empty():
			shot(f["through"]["c"], now)


## How far to the side of the door `id` waits: the first to the one side, the second to the other, each with a place of his own.
static func _beside(c: Vector2, id: String, now: float) -> float:
	if _pass.size() > 32:
		_pass.clear()
		_waits.clear()
		_shot.clear()
	var w: Dictionary = _waits.get_or_add(c, {})
	for o: String in w.keys():
		if now - float(w[o][0]) > 0.5 or now < float(w[o][0]):
			w.erase(o)
	var mine := int(w[id][1]) if w.has(id) else 0
	if not w.has(id):
		while w.values().any(func(v: Array) -> bool: return int(v[1]) == mine):
			mine += 1
	w[id] = [now, mine]
	return (1.25 + 1.0 * float(mine / 2)) * (1.0 if mine % 2 == 0 else -1.0)


## Where to go first from `a` to `to`, round the house's own corners.
static func _round(box: Dictionary, a: Vector2, to: Vector2) -> Vector2:
	if not TownNav._seg_hits_box(box, a, to, WalkRound.BODY_M):
		return to
	var best := to
	var least := INF
	var hx := float(box["hx"]) + BEFORE_M
	var hz := float(box["hz"]) + BEFORE_M
	var at: Array[Vector2] = []
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		at.append((box["c"] as Vector2) + (box["ax"] as Vector2) * hx * s.x + (box["az"] as Vector2) * hz * s.y)
	for i in 4:
		if TownNav._seg_hits_box(box, a, at[i], WalkRound.BODY_M):
			continue
		var on_from := at[i].distance_to(to)
		if TownNav._seg_hits_box(box, at[i], to, WalkRound.BODY_M):      # and one corner more
			on_from = INF
			for k: int in [(i + 1) % 4, (i + 3) % 4]:
				if not TownNav._seg_hits_box(box, at[k], to, WalkRound.BODY_M):
					on_from = minf(on_from, at[i].distance_to(at[k]) + at[k].distance_to(to))
		if a.distance_to(at[i]) + on_from < least and a.distance_to(at[i]) > 0.2:
			least = a.distance_to(at[i]) + on_from
			best = at[i]
	return best


## `to`, or as far beside it as the walls leave him a way.
static func walled(space: PhysicsDirectSpaceState3D, a: Vector2, to: Vector2, y: float, half := HALF_M) -> Vector2:
	var go := to - a
	if go.length() < 1e-5:
		return to
	for turn: float in TURNS:
		var w := go.rotated(turn)
		var ahead := a + w + w.normalized() * half
		if _ray(space, a, ahead, y + KNEE_M) and _ray(space, a, ahead, y + HEAD_M):
			return a + w
	return a


## Between its walls: who stands close to one outside is not in it.
static func _in(box: Dictionary, p: Vector2) -> bool:
	var l := TownNav._local(box, p)
	return absf(l.x) < float(box["hx"]) and absf(l.y) < float(box["hz"])
