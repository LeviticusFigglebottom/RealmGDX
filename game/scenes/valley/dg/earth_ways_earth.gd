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
	var zzt := Time.get_ticks_usec()
	if lv == null or not is_instance_valid(lv):
		return null
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd node:19")
	var n := lv.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd node:20")
	if n != null:
		return n
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd node:22")
	if ResourceLoader.exists(SCRIPT_PATH):
		var v: Variant = (load(SCRIPT_PATH) as Object).call(&"of", lv)
		return v as Object if v is Object else null
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd node:25")
	return null


static func cell_of(p: Vector3) -> Vector3i:
	var zzt := Time.get_ticks_usec()
	return Vector3i(floori(p.x / CELL_M), floori(p.y / CELL_M), floori(p.z / CELL_M))


static func centre_of(c: Vector3i) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL_M


static func ground_y(lv: Node, x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var e := node(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd ground_y:38")
	if e != null:
		return float(e.call(&"ground_y", x, z))
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd ground_y:40")
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd ground_y:41")
	return float((w as Object).call(&"ground_y_at", x, z)) if w is Object and is_instance_valid(w) else 0.0


## The natural ground's height, whatever has been dug out of it (the world's own answers have the holes in them): the
## voxel field's, else the world as it was made.
static func base_y(lv: Node, x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd base_y:48")
	if not (w is Object) or not is_instance_valid(w):
		return 0.0
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd base_y:50")
	if w is ValleyWorld:
		var f := (w as ValleyWorld).terrain_field_at(x, z)
		return f.height_at(x, z) if f != null else (w as ValleyWorld).natural_y_at(x, z)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd base_y:53")
	return float((w as Object).call(&"terrain_y_at", x, z))


## The cells of `cells` that lie in the natural ground (not in the air over it).
static func in_ground(lv: Node, cells: Array[Vector3i]) -> Array[Vector3i]:
	var zzt := Time.get_ticks_usec()
	var tops := {}
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd in_ground:59")
	var out: Array[Vector3i] = []
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd in_ground:60")
	for c: Vector3i in cells:
		var k := Vector2i(c.x, c.z)
		if not tops.has(k):
			tops[k] = roundi(base_y(lv, (float(c.x) + 0.5) * CELL_M, (float(c.z) + 0.5) * CELL_M) / CELL_M)
		if c.y < int(tops[k]):
			out.append(c)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd in_ground:66")
	return out


static func solid(lv: Node, c: Vector3i) -> bool:
	var zzt := Time.get_ticks_usec()
	var e := node(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd solid:71")
	return bool(e.call(&"solid", c)) if e != null else true


## Takes `cells` away for `slot` (-1: the world does it). Cells already gone cost nothing. {ok, dug, reason}
static func dig(lv: Node, slot: int, cells: Array[Vector3i], tool: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := node(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dig:77")
	if e == null:
		return {"ok": false, "dug": 0, "reason": "no_earth"}
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dig:79")
	var want: Array[Vector3i] = []
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dig:80")
	for c: Vector3i in cells:
		if bool(e.call(&"solid", c)):
			want.append(c)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dig:83")
	if want.is_empty():
		return {"ok": true, "dug": 0, "reason": ""}
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dig:85")
	var r: Dictionary = e.call(&"dig", slot, want, tool)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dig:86")
	var left := 0
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dig:87")
	for c: Vector3i in want:
		if bool(e.call(&"solid", c)):
			left += 1
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dig:90")
	return {"ok": left < want.size(), "dug": want.size() - left, "reason": String(r.get("reason", "")), "goods": r.get("goods", {})}


## Puts `mat` back into `cells` (only where there is nothing, and never on a standing player). Returns how many were filled.
static func fill(lv: Node, slot: int, cells: Array[Vector3i], mat: int) -> int:
	var zzt := Time.get_ticks_usec()
	var e := node(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:96")
	if e == null:
		return 0
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:98")
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:99")
	var body := (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else Vector3.INF
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:100")
	var led: Variant = e.get(&"ledger")
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:101")
	var order := cells.duplicate()
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:102")
	order.sort_custom(func(p1: Vector3i, p2: Vector3i) -> bool: return p1.y < p2.y)      # earth lies on earth: from the bottom up
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:103")
	var n := 0
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:104")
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
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd fill:115")
	return n


static func dug_depth(lv: Node, x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var e := node(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd dug_depth:120")
	return float(e.call(&"dug_depth", x, z)) if e != null else 0.0


## True when one can get from the first of `cells` to the last through those of them that are gone (ValleyEarth's own
## open_between also counts the way round over open ground, where bars and stakes stand that are no ground).
static func way_through(lv: Node, cells: Array[Vector3i]) -> bool:
	var zzt := Time.get_ticks_usec()
	var open := {}
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd way_through:127")
	for c: Vector3i in cells:
		if not solid(lv, c):
			open[c] = true
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd way_through:130")
	if cells.is_empty() or not open.has(cells[0]) or not open.has(cells[cells.size() - 1]):
		return false
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd way_through:132")
	var queue: Array[Vector3i] = [cells[0]]
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd way_through:133")
	var i := 0
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd way_through:134")
	open.erase(cells[0])
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd way_through:135")
	while i < queue.size():
		var c := queue[i]
		i += 1
		if c == cells[cells.size() - 1]:
			return true
		for d: Vector3i in [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if open.erase(c + d):
				queue.append(c + d)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd way_through:143")
	return false


## The share (0..1) of `cells` that is gone.
static func gone(lv: Node, cells: Array[Vector3i]) -> float:
	var zzt := Time.get_ticks_usec()
	var e := node(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd gone:149")
	if e == null or cells.is_empty():
		return 0.0
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd gone:151")
	var n := 0
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd gone:152")
	for c: Vector3i in cells:
		if not bool(e.call(&"solid", c)):
			n += 1
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd gone:155")
	return float(n) / float(cells.size())


## The cells of a slab along `dir` from `at`: `from_m`..`to_m` along it, `half_w` to either side, between `top` and
## `bottom` (world heights), nearest first and from the top down (the order a man takes them).
static func slab(at: Vector3, dir: Vector3, from_m: float, to_m: float, half_w: float, top: float, bottom: float) -> Array[Vector3i]:
	var zzt := Time.get_ticks_usec()
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:162")
	var side := Vector3(dir.z, 0.0, -dir.x)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:163")
	var r := maxf(absf(from_m), absf(to_m)) + half_w + 1.0
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:164")
	var y0 := floori(bottom / CELL_M)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:165")
	var y1 := ceili(top / CELL_M) - 1
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:166")
	for x in range(floori((at.x - r) / CELL_M), ceili((at.x + r) / CELL_M)):
		for z in range(floori((at.z - r) / CELL_M), ceili((at.z + r) / CELL_M)):
			var p := Vector3((float(x) + 0.5) * CELL_M - at.x, 0.0, (float(z) + 0.5) * CELL_M - at.z)
			var along := p.dot(dir)
			if along < from_m or along >= to_m or absf(p.dot(side)) > half_w:
				continue
			for y in range(y1, y0 - 1, -1):
				rows.append([roundi(along * 8.0), -y, x, z])
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:174")
	rows.sort()
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:175")
	var out: Array[Vector3i] = []
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:176")
	for q: Array in rows:
		out.append(Vector3i(int(q[2]), -int(q[1]), int(q[3])))
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd slab:178")
	return out


## The way under a wall: `at` is the wall's foot on the ground line, `dir` points from the digger's side out. Open pits
## on both sides, `roof` of earth left under the wall itself. Ordered from the near end to the far one.
static func under(at: Vector3, dir: Vector3, near_m: float, far_m: float, half_w: float, depth: float, roof: float, wall_half: float) -> Array[Vector3i]:
	var zzt := Time.get_ticks_usec()
	var out := slab(at, dir, -near_m, -wall_half, half_w, at.y + CELL_M * 2.0, at.y - depth)
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd under:185")
	out.append_array(slab(at, dir, -wall_half, wall_half, half_w, at.y - roof, at.y - depth))
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd under:186")
	out.append_array(slab(at, dir, wall_half, far_m, half_w, at.y + CELL_M * 2.0, at.y - depth))
	zzt = LoadTrace.zz(zzt, "earth_ways_earth.gd under:187")
	return out
