class_name EarthWaysEarth
extends RefCounted
## Lane DG: the one door between the ways and ValleyEarth (docs/cloud/dg/CONTRACT.md). Every way asks the ground here,
## so a change of the contract changes this file only. With no ValleyEarth under the valley every question answers "no
## digging": the open-ground ways then offer nothing.

const CELL_M := 0.25
const NODE_NAME := "ValleyEarth"
const SCRIPT_PATH := "res://scenes/valley/dg/valley_earth.gd"
## EarthStrata's ids of the blocks a hand sets (game/world/earth/earth_strata.gd): earth and stone.
const MAT_EARTH := 16
const MAT_STONE := 18
const BODY_M := 0.6               # nothing is filled in within this of a standing player


static func node(lv: Node) -> Object:
	if lv == null or not is_instance_valid(lv):
		return null
	var n := lv.get_node_or_null(NODE_NAME)
	if n != null:
		return n
	if ResourceLoader.exists(SCRIPT_PATH):
		var v: Variant = (load(SCRIPT_PATH) as Object).call(&"of", lv)
		return v as Object if v is Object else null
	return null


static func cell_of(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL_M), floori(p.y / CELL_M), floori(p.z / CELL_M))


static func centre_of(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL_M


static func ground_y(lv: Node, x: float, z: float) -> float:
	var e := node(lv)
	if e != null:
		return float(e.call(&"ground_y", x, z))
	var w: Variant = lv.get(&"world")
	return float((w as Object).call(&"ground_y_at", x, z)) if w is Object and is_instance_valid(w) else 0.0


## The natural ground's height, whatever has been dug out of it (the world's own answers have the holes in them): the
## voxel field's, else the world as it was made.
static func base_y(lv: Node, x: float, z: float) -> float:
	var w: Variant = lv.get(&"world")
	if not (w is Object) or not is_instance_valid(w):
		return 0.0
	if w is ValleyWorld:
		var f := (w as ValleyWorld).terrain_field_at(x, z)
		return f.height_at(x, z) if f != null else (w as ValleyWorld).natural_y_at(x, z)
	return float((w as Object).call(&"terrain_y_at", x, z))


## The cells of `cells` that lie in the natural ground (not in the air over it).
static func in_ground(lv: Node, cells: Array[Vector3i]) -> Array[Vector3i]:
	var tops := {}
	var out: Array[Vector3i] = []
	for c: Vector3i in cells:
		var k := Vector2i(c.x, c.z)
		if not tops.has(k):
			tops[k] = roundi(base_y(lv, (float(c.x) + 0.5) * CELL_M, (float(c.z) + 0.5) * CELL_M) / CELL_M)
		if c.y < int(tops[k]):
			out.append(c)
	return out


static func solid(lv: Node, c: Vector3i) -> bool:
	var e := node(lv)
	return bool(e.call(&"solid", c)) if e != null else true


## Takes `cells` away for `slot` (-1: the world does it). Cells already gone cost nothing. {ok, dug, reason}
static func dig(lv: Node, slot: int, cells: Array[Vector3i], tool: StringName) -> Dictionary:
	var e := node(lv)
	if e == null:
		return {"ok": false, "dug": 0, "reason": "no_earth"}
	var want: Array[Vector3i] = []
	for c: Vector3i in cells:
		if bool(e.call(&"solid", c)):
			want.append(c)
	if want.is_empty():
		return {"ok": true, "dug": 0, "reason": ""}
	var r: Dictionary = e.call(&"dig", slot, want, tool)
	var left := 0
	for c: Vector3i in want:
		if bool(e.call(&"solid", c)):
			left += 1
	return {"ok": left < want.size(), "dug": want.size() - left, "reason": String(r.get("reason", "")), "goods": r.get("goods", {})}


## Puts `mat` back into `cells` (only where there is nothing, and never on a standing player). Returns how many were filled.
static func fill(lv: Node, slot: int, cells: Array[Vector3i], mat: int) -> int:
	var e := node(lv)
	if e == null:
		return 0
	var a: Variant = lv.get(&"player_actor")
	var body := (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else Vector3.INF
	var led: Variant = e.get(&"ledger")
	var order := cells.duplicate()
	order.sort_custom(func(p1: Vector3i, p2: Vector3i) -> bool: return p1.y < p2.y)      # earth lies on earth: from the bottom up
	var n := 0
	for c: Vector3i in order:
		var p := centre_of(c)
		if body.is_finite() and Vector2(p.x - body.x, p.z - body.z).length() < BODY_M and p.y > body.y - 0.3 and p.y < body.y + 2.0:
			continue                                  # nobody is buried where he stands
		if not bool(e.call(&"solid", c)):
			var m := mat
			if mat == MAT_EARTH and led is EarthLedger:
				m = maxi(1, (led as EarthLedger).natural(c))      # closed ground is nature's again, and the save forgets it
			e.call(&"set_block", slot, c, m)
			if bool(e.call(&"solid", c)):
				n += 1
	return n


static func dug_depth(lv: Node, x: float, z: float) -> float:
	var e := node(lv)
	return float(e.call(&"dug_depth", x, z)) if e != null else 0.0


## True when one can get from the first of `cells` to the last through those of them that are gone (ValleyEarth's own
## open_between also counts the way round over open ground, where bars and stakes stand that are no ground).
static func way_through(lv: Node, cells: Array[Vector3i]) -> bool:
	var open := {}
	for c: Vector3i in cells:
		if not solid(lv, c):
			open[c] = true
	if cells.is_empty() or not open.has(cells[0]) or not open.has(cells[cells.size() - 1]):
		return false
	var queue: Array[Vector3i] = [cells[0]]
	var i := 0
	open.erase(cells[0])
	while i < queue.size():
		var c := queue[i]
		i += 1
		if c == cells[cells.size() - 1]:
			return true
		for d: Vector3i in [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if open.erase(c + d):
				queue.append(c + d)
	return false


## The share (0..1) of `cells` that is gone.
static func gone(lv: Node, cells: Array[Vector3i]) -> float:
	var e := node(lv)
	if e == null or cells.is_empty():
		return 0.0
	var n := 0
	for c: Vector3i in cells:
		if not bool(e.call(&"solid", c)):
			n += 1
	return float(n) / float(cells.size())


## The cells of a slab along `dir` from `at`: `from_m`..`to_m` along it, `half_w` to either side, between `top` and
## `bottom` (world heights), nearest first and from the top down (the order a man takes them).
static func slab(at: Vector3, dir: Vector3, from_m: float, to_m: float, half_w: float, top: float, bottom: float) -> Array[Vector3i]:
	var rows: Array = []
	var side := Vector3(dir.z, 0.0, -dir.x)
	var r := maxf(absf(from_m), absf(to_m)) + half_w + 1.0
	var y0 := floori(bottom / CELL_M)
	var y1 := ceili(top / CELL_M) - 1
	for x in range(floori((at.x - r) / CELL_M), ceili((at.x + r) / CELL_M)):
		for z in range(floori((at.z - r) / CELL_M), ceili((at.z + r) / CELL_M)):
			var p := Vector3((float(x) + 0.5) * CELL_M - at.x, 0.0, (float(z) + 0.5) * CELL_M - at.z)
			var along := p.dot(dir)
			if along < from_m or along >= to_m or absf(p.dot(side)) > half_w:
				continue
			for y in range(y1, y0 - 1, -1):
				rows.append([roundi(along * 8.0), -y, x, z])
	rows.sort()
	var out: Array[Vector3i] = []
	for q: Array in rows:
		out.append(Vector3i(int(q[2]), -int(q[1]), int(q[3])))
	return out


## The way under a wall: `at` is the wall's foot on the ground line, `dir` points from the digger's side out. Open pits
## on both sides, `roof` of earth left under the wall itself. Ordered from the near end to the far one.
static func under(at: Vector3, dir: Vector3, near_m: float, far_m: float, half_w: float, depth: float, roof: float, wall_half: float) -> Array[Vector3i]:
	var out := slab(at, dir, -near_m, -wall_half, half_w, at.y + CELL_M * 2.0, at.y - depth)
	out.append_array(slab(at, dir, -wall_half, wall_half, half_w, at.y - roof, at.y - depth))
	out.append_array(slab(at, dir, wall_half, far_m, half_w, at.y + CELL_M * 2.0, at.y - depth))
	return out
