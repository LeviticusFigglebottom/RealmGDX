class_name HouseFloor
extends RefCounted
## What of a house of the walked town lies within its walls, one answer for all who ask: the owner who furnishes it (ValleyHouseRoom), the
## stranger who looks round, and the sleeper who finds him there, which is a Trespass (HomeVisits). The plan knows only a house's plot, eaves
## and all; asked by that, whoever walked by in the street stood in the house.
##
## `f` is the house as ValleyWorld.home_inside tells it, with its `centre` and `half` (HomeVisits.footprint): {door, out, looks, w, ..}. read()
## adds `floor`, the squares one comes to from its door (and by its pieces) without going through a wall, `up`, those of the floor over it,
## and `side`. Once, in many small steps, off what stands there; a house that does not close (an open smithy) gets none: `reads` counts how often
## it was found so, and `open` says that it is asked no more.

const CELL_M := 0.25
const READ_AT: Array[float] = [1.7, 0.9]      # over the tables, or under a slope of the roof
const READ_AGAIN_MS := 500           # a house whose walls did not stand yet is asked again
const TRIES := 40                    # ... so often; then it is an open one
const READ_FROM_M := 4.0
const STEP_RAYS := 120                # looks a call
const STEP_US := 2000                 # ... and no longer than this: among an open smithy's many things a look costs four times as much
const UP_M := 1.2                    # from here on he may be on the floor over it


## Reads on, STEP_RAYS looks a call, until it knows: whoever asks goes on asking, and nobody waits a fifth of a second for a house.
static func read(lv: Node, f: Dictionary) -> void:
	if f.has("floor") or f.has("open") or Time.get_ticks_msec() < int(f.get("read_again", 0)):
		return
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	if w == null or not w.is_inside_tree():
		return
	var pc := lv.get(&"player_actor") as CollisionObject3D
	if pc == null or not nears(f, pc.global_position):
		return                               # far off the walls need not stand
	if not f.has("reading"):
		_begin(f)
	var r: Dictionary = f["reading"]
	var space := w.get_world_3d().direct_space_state
	r["left"] = STEP_RAYS
	r["till"] = Time.get_ticks_usec() + STEP_US
	while int(r["left"]) > 0 and Time.get_ticks_usec() < int(r["till"]):
		if (r["todo"] as Array).is_empty() and not _next(r):
			f["floor"] = (r["out"] as Array)[0]
			f["up"] = (r["out"] as Array)[1]
			f.erase("reading")
			return
		if not _flood(f, space, pc, r):
			f.erase("reading")                 # past the house: a wall is wanting
			f["read_again"] = Time.get_ticks_msec() + READ_AGAIN_MS
			f["reads"] = int(f.get("reads", 0)) + 1
			if int(f["reads"]) > TRIES:
				f["open"] = true
			return


static func _begin(f: Dictionary) -> void:
	var o: Vector3 = f["out"]
	f["side"] = Vector3(-o.z, 0.0, o.x)
	var starts: Array[Array] = []               # [floor, height (m), from]
	for up in 2:
		var from: Array[Vector3] = []
		if up == 0:
			from.append(Vector3(0.0, 0.0, 0.7))
		for lk: Dictionary in f["looks"]:
			var q := ValleyHouseRoom.to_house(f, lk["pos"])
			if (q.y > HomeVisits.FLOOR_H_M) == (up == 1):
				from.append(q)
		for high: float in READ_AT:
			for s: Vector3 in from:
				starts.append([up, high, s])
	f["reading"] = {"starts": starts, "todo": [] as Array[Vector2i], "seen": {}, "out": [{}, {}], "of": [-1, 0.0], "left": 0}


## Takes the next start that no walk has come to yet; false when there is none left. Each height by itself: a square in the light of a
## window is wall at the height of the table, and out of a wall a ray goes free.
static func _next(r: Dictionary) -> bool:
	var starts: Array = r["starts"]
	while not starts.is_empty():
		var st: Array = starts.pop_front()
		if r["of"] != [st[0], st[1]]:
			(r["out"] as Array)[maxi(0, int((r["of"] as Array)[0]))].merge(r["seen"])
			r["seen"] = {}
			r["of"] = [st[0], st[1]]
		var c0 := _square(st[2])
		if (r["seen"] as Dictionary).has(c0):
			continue
		(r["seen"] as Dictionary)[c0] = true
		(r["todo"] as Array).append(c0)
		r["y"] = (st[2] as Vector3).y + float(st[1])
		return true
	(r["out"] as Array)[maxi(0, int((r["of"] as Array)[0]))].merge(r["seen"])
	return false


## `p` is so near the house that its floor should be read: before he is at the door, so that it is known when he is through it.
static func nears(f: Dictionary, p: Vector3) -> bool:
	var c: Vector2 = f["centre"]
	var half: Vector2 = f["half"]
	return absf(p.x - c.x) < half.x + READ_FROM_M and absf(p.z - c.y) < half.y + READ_FROM_M


## `p` stands on the floor that was read (ask only where `f` has one).
static func holds(f: Dictionary, p: Vector3) -> bool:
	var q := ValleyHouseRoom.to_house(f, p)
	var at := _square(q)
	return q.y > -1.2 and q.y < 6.0 and ((f["floor"] as Dictionary).has(at) or (q.y > UP_M and (f["up"] as Dictionary).has(at)))


## Walks on over the squares, wall to wall, while looks are left; false when that leads past the house.
static func _flood(f: Dictionary, space: PhysicsDirectSpaceState3D, pc: CollisionObject3D, r: Dictionary) -> bool:
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	if pc != null:
		q.exclude = [pc.get_rid()]
	var centre: Vector2 = f["centre"]
	var most: Vector2 = (f["half"] as Vector2) + Vector2.ONE * HomeVisits.ANNEX_M
	var door := float(f["w"]) * 0.5 + CELL_M
	var seen: Dictionary = r["seen"]
	var todo: Array[Vector2i] = r["todo"]
	var y := float(r["y"])
	while not todo.is_empty() and int(r["left"]) > 0 and Time.get_ticks_usec() < int(r["till"]):
		var c: Vector2i = todo.pop_back()
		var a := ValleyHouseRoom.to_world(f, Vector3((float(c.x) + 0.5) * CELL_M, y, (float(c.y) + 0.5) * CELL_M))
		if absf(a.x - centre.x) > most.x or absf(a.z - centre.y) > most.y:
			return false
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if seen.has(n) or ((float(n.y) + 0.5) * CELL_M < 0.2 and absf(float(n.x) + 0.5) * CELL_M < door):
				continue                     # not out by the doorway; a wing may stand forward of it (Alden's Cottage)
			q.from = a
			q.to = ValleyHouseRoom.to_world(f, Vector3((float(n.x) + 0.5) * CELL_M, y, (float(n.y) + 0.5) * CELL_M))
			var hit := space.intersect_ray(q)
			r["left"] = int(r["left"]) - 1
			if hit.is_empty() or hit["collider"] is CharacterBody3D:
				seen[n] = true
				todo.append(n)
	return true


static func _square(q: Vector3) -> Vector2i:
	return Vector2i(floori(q.x / CELL_M), floori(q.z / CELL_M))
