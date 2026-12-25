class_name OldRitesMarks
extends RefCounted
## Cloud SK (docs/cloud/sk/MAGIC_PLACES.md): what an old rite (OldRites) leaves on a place's body, for good. PoiBody.make hands every
## finished canvas here; one without a rite in its marks passes untouched. Drawn at the kind's own hooks, so no kind's script knows of
## it: whoever draws the kind anew keeps its hooks and this still fits. Runs on a page's worker: spec and canvas only.

const L := preload("res://world/pois/bodies/y/land_shapes.gd")
const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const Sh := preload("res://world/pois/bodies/sk/shapes.gd")
const S := PoiCanvas.S


static func lay(c: PoiCanvas, spec: Dictionary) -> void:
	for r: String in (spec.get("marks", {}) as Dictionary).get("rites", []):
		match "%s.%s" % [spec["kind"], r]:
			"standing_stones.wake": _signs(c)
			"wishing_well.raise": _well(c, true)
			"wishing_well.take": _well(c, false)
			"wishing_well.give": _well(c, true)
			"fairy_ring.dance": _steps(c)
			"ice_shrine.free": _freed(c)
			"ice_shrine.watch": _knees(c)
			"glass_garden.heal": _dye(c, "act:ritual", 0.0, 2.7, ["glass", "thin"], "ember", 0.3, 1.6)
			"resonance_spire.answer": _dye(c, "", 0.0, 4.0, ["blue", "rose"], "vein", 0.14)
			"skyshard_isle.moor": _moored(c)
			"inverted_waterfall.climb": _collar(c)
			"mirage_pool.pour": _green(c)
			"mirage_shrine.stay": _jar(c)
			"spore_shrine.sleep": _cap(c)
			"sulfur_vent.burst": _dye(c, "act:ritual", 1.4, 2.6, ["sulfur", "crust"], "char", 0.9)
			"haunted_manor.rest": _dark(c)  # theme-lint: ok (its own kind id)


## A hook of the finished body: [its place (metres), the way one looks from it], [] when it has none of this name.
static func at_hook(c: PoiCanvas, name: String) -> Array:
	for h: Dictionary in c.hooks:
		if String(h["kind"]) == name:
			var yaw := float(h.get("yaw", 0.0))
			return [h["pos"], Vector2(sin(yaw), cos(yaw))]
	return []


## One sign, large on the king and small on every stone that stands about: a face as tall as a man's chest, looked for from the middle.
static func _signs(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:ritual")
	if h.is_empty():
		return
	Sh.role(c, "gills", ["sporeglow"], true)
	var lit := c.ids("gills")[0]
	var o: Vector3 = h[0]
	var way: Vector2 = h[1]
	_sign(c, lit, o, way, 1.3, 15)
	for q in 24:
		var a := TAU * float(q) / 24.0
		var d := Vector2(sin(a), cos(a))
		if d.dot(way) < 0.9:
			_sign(c, lit, o, d, 0.6, 8)
	c.lamp_light("glow", o + Vector3(way.x, 0.0, way.y) * 0.5 + Vector3(0.0, 1.6, 0.0), 1.1, 6.0)


## The sign, a voxel's stroke wide, on the first face met from `o` going `way`, its foot at `y_m`: an upright of `hi` voxels that forks
## at its head, a bar across it, a point beside. What would fall on no face within a hand's breadth of the upright's is left out.
static func _sign(c: PoiCanvas, id_v: int, o: Vector3, way: Vector2, y_m: float, hi: int) -> void:
	var arm := maxi(hi / 4, 2)
	var pts: Array[Vector2i] = []
	for t in hi:
		pts.append(Vector2i(0, t))
	for t in arm:
		pts.append(Vector2i(-1 - t, hi - 1 - arm + 2 + t))
		pts.append(Vector2i(1 + t, hi - 1 - arm + 2 + t))
		pts.append(Vector2i(-t, arm))
		pts.append(Vector2i(t, arm))
	pts.append(Vector2i(arm, hi / 2))
	var side := Vector2(-way.y, way.x)
	var y0 := c.vy(o.y + y_m)
	var face := _face(c, o, way, side, 0, y0 + arm)
	if face < 0:
		return
	for p in pts:
		var f := _face(c, o, way, side, p.x, y0 + p.y)
		if f >= 0 and absi(f - face) <= 5:
			var q := Vector2(o.x, o.z) + side * float(p.x) * S + way * (0.5 + float(f) * S)
			c.vol.set_voxel(c.vi(q.x), y0 + p.y, c.vk(q.y), id_v)


## How many voxels past half a metre the first face stands, within nine metres; -1 none.
static func _face(c: PoiCanvas, o: Vector3, way: Vector2, side: Vector2, off: int, y: int) -> int:
	for t in 72:
		var q := Vector2(o.x, o.z) + side * float(off) * S + way * (0.5 + float(t) * S)
		var i := c.vi(q.x)
		var k := c.vk(q.y)
		if i < 2 or k < 2 or i >= c.sx - 2 or k >= c.sz - 2 or y >= c.sy - 2:
			return -1
		if c.vol.get_voxel(i, y, k) != 0:
			return t
	return -1


## The well's water: at the kerb (`full`), or gone and the shaft dark.
static func _well(c: PoiCanvas, full: bool) -> void:
	var h := at_hook(c, "act:ritual")
	if h.is_empty():
		return
	var wet: Array = []
	for r: String in ["water", "gleam", "small", "pale"]:
		for v: int in c.ids(r):
			wet.append(v)
	var water := c.ids("water")
	var mid := Vector2((h[0] as Vector3).x, (h[0] as Vector3).z) + (h[1] as Vector2) * 1.6
	var n := c.vn(1.6)
	for dk in range(-n, n + 1):
		for di in range(-n, n + 1):
			var i := c.vi(mid.x) + di
			var k := c.vk(mid.y) + dk
			var top := -1
			for y in range(maxi(c.gy - 5, 1), c.gy + 8):
				if c.vol.get_voxel(i, y, k) == water[0] or (top == y - 1 and c.vol.get_voxel(i, y, k) in wet) or c.vol.get_voxel(i, y, k) in water:
					top = y
			if top < 0:
				continue
			if not full:
				for y in range(c.gy - 4, top + 1):
					if c.vol.get_voxel(i, y, k) in wet:
						c.vol.set_voxel(i, y, k, 0)
				continue
			var up := top + 1
			while up < c.gy + 9 and c.vol.get_voxel(i, up, k) == 0 and _walled(c, i, up, k, n + 4):
				c.vol.set_voxel(i, up, k, water[0])
				up += 1
			if c.h(i, k, 41) < 0.1 and up > top + 1:
				c.vol.set_voxel(i, up - 1, k, c.ids("gleam")[0])


## Is there something solid on all four sides at this height, within `reach` voxels: is it still inside the kerb?
static func _walled(c: PoiCanvas, i: int, y: int, k: int, reach: int) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var hit := false
		for t in range(1, reach):
			var a := i + d.x * t
			var b := k + d.y * t
			if a < 1 or b < 1 or a >= c.sx - 1 or b >= c.sz - 1:
				break
			var v := c.vol.get_voxel(a, y, b)
			if v != 0 and v not in c.ids("water"):
				hit = true
				break
		if not hit:
			return false
	return true


## Footprints once round inside the ring, green in the bare earth.
static func _steps(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:ritual")
	if h.is_empty():
		return
	var o := Vector2((h[0] as Vector3).x, (h[0] as Vector3).z)
	var mid := o + (h[1] as Vector2) * 1.5                          # a dance is small: it keeps to the ring whatever its size
	var green := c.ids("rank") if c.roles.has("rank") else c.ids("moss")
	for q in 26:
		var a := TAU * float(q) / 26.0
		var p := mid + Vector2(sin(a), cos(a)) * (1.25 + (0.12 if q % 2 == 0 else -0.12))
		var d := Vector2(cos(a), -sin(a))
		for t in 3:
			var i := c.vi(p.x + d.x * float(t) * S)
			var k := c.vk(p.y + d.y * float(t) * S)
			var y := c.vol.get_column_top(i, k)
			if y >= 1 and absi(y - c.ground_at(i, k)) <= 3:          # on the ground, not on a cap or on what lies in its middle
				c.vol.set_voxel(i, y, k, green[q % green.size()])


## The ice without her: the window clear and empty, water at its foot.
static func _freed(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:offer")
	if h.is_empty():
		return
	var gone := {}
	for r: String in ["canvas", "face", "cloth", "gleam"]:
		for v: int in c.ids(r):
			gone[v] = true
	var o: Vector3 = h[0]
	var way: Vector2 = h[1]
	var side := Vector2(-way.y, way.x)
	for u in range(-9, 10):
		for t in range(2, 34):
			var q := Vector2(o.x, o.z) + side * float(u) * S + way * float(t) * S
			var i := c.vi(q.x)
			var k := c.vk(q.y)
			for y in range(c.gy + 3, mini(c.gy + 30, c.sy - 2)):
				if gone.has(c.vol.get_voxel(i, y, k)):
					c.vol.set_voxel(i, y, k, 0)
	Kit.fleck(c, "melt", Vector2(o.x, o.z) - Vector2(0.9, 0.9), Vector2(o.x, o.z) + Vector2(0.9, 0.9), 0.4, 0.5)


## A third pair of hollows beside the two, new and wet.
static func _knees(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:pray")
	if h.is_empty():
		return
	var way: Vector2 = h[1]
	var side := Vector2(-way.y, way.x)
	var o := Vector2((h[0] as Vector3).x, (h[0] as Vector3).z) - side * 0.75
	var melt := c.ids("melt")[0]
	for s: float in [-0.2, 0.2]:
		for a in range(-1, 2):
			for b in range(-1, 3):
				var q := o + side * (s + float(a) * S) + way * float(b) * S
				var i := c.vi(q.x)
				var k := c.vk(q.y)
				var y := c.vol.get_column_top(i, k)
				if y >= c.gy - 1 and y <= c.gy + 1:
					c.vol.set_voxel(i, y, k, melt)


## What is of one of the roles `from` within `r` metres of a hook's thing (of the middle, without a hook) takes another's shades, `share`
## of it in patches; a light there when `lamp` is its reach.
static func _dye(c: PoiCanvas, hook: String, m: float, r: float, from: Array, to: String, share: float, lamp := 0.0) -> void:
	var mid := Vector2.ZERO
	if hook != "":
		var h := at_hook(c, hook)
		if h.is_empty():
			return
		mid = Vector2((h[0] as Vector3).x, (h[0] as Vector3).z) + (h[1] as Vector2) * m
	var was := {}
	for n: String in from:
		if c.roles.has(n):
			for v: int in c.ids(n):
				was[v] = true
	var now := c.ids(to)
	for k in range(maxi(c.vk(mid.y - r), 1), mini(c.vk(mid.y + r), c.sz - 2) + 1):
		for i in range(maxi(c.vi(mid.x - r), 1), mini(c.vi(mid.x + r), c.sx - 2) + 1):
			if Vector2(float(i - c.cx) * S, float(k - c.cz) * S).distance_to(mid) > r:
				continue
			for y in range(1, c.sy - 1):
				if was.has(c.vol.get_voxel(i, y, k)) and c.h(i >> 1, y >> 2, k >> 1) < share:
					c.vol.set_voxel(i, y, k, now[(y >> 2) % now.size()])
	if lamp > 0.0:
		c.lamp_light("ember", Vector3(mid.x, 1.4, mid.y), 1.0, lamp * 3.0)


## The chain within reach goes on down into the ground, a stone rolled on its end.
static func _moored(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:ritual")
	if h.is_empty():
		return
	var p := (h[0] as Vector3) + Vector3((h[1] as Vector2).x, 0.0, (h[1] as Vector2).y)
	Sh.chain(c, Vector3(p.x, 1.7, p.z), Vector3(p.x, 0.1, p.z))
	Sh.blob(c, "stone", Vector3(p.x, 0.15, p.z) + Vector3((h[1] as Vector2).x, 0.0, (h[1] as Vector2).y) * 0.35, Vector3(0.6, 0.55, 0.5), 0.25)


## Ice round the pool's rim before the falls.
static func _collar(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:ritual")
	if h.is_empty():
		return
	var way: Vector2 = h[1]
	var mid := Vector2((h[0] as Vector3).x, (h[0] as Vector3).z) + way * 1.0
	var side := Vector2(-way.y, way.x)
	var ice := c.ids("foam") if c.roles.has("foam") else c.ids("snow")
	for t in 11:
		var q := mid + side * (float(t) - 5.0) * 0.3 + way * absf(float(t) - 5.0) * 0.1
		var i := c.vi(q.x)
		var k := c.vk(q.y)
		var y := maxi(c.vol.get_column_top(i, k), c.gy - 1) + 1
		for u in 1 + int(c.h(t, 91) * 3.0):
			c.vol.set_voxel(i, y + u, k, ice[t % ice.size()])
			c.vol.set_voxel(i + 1, y, k, ice[(t + 1) % ice.size()])


## Grass in the dry bed, in a crescent before the seat, low enough to walk through.
static func _green(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:ritual")
	if h.is_empty():
		return
	var way: Vector2 = h[1]
	var side := Vector2(-way.y, way.x)
	var mid := Vector2((h[0] as Vector3).x, (h[0] as Vector3).z) + way * 1.6
	var leaf := c.ids("leaf")
	for t in 70:
		var u := c.h(t, 93) * 2.0 - 1.0
		var q := mid + side * u * 3.0 + way * (u * u * 1.4 + c.h(t, 95) * 0.8)
		var i := c.vi(q.x)
		var k := c.vk(q.y)
		var y := c.vol.get_column_top(i, k)
		if y >= c.gy - 2 and y <= c.gy + 1:
			c.vol.set_voxel(i, y, k, leaf[t % leaf.size()])
			if t % 3 == 0:
				c.vol.set_voxel(i, y + 1, k, leaf[(t + 1) % leaf.size()])


## His jar, there at every hour.
static func _jar(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:ritual")
	if not h.is_empty():
		Sh.jar(c, "blue", (h[0] as Vector3).x - 2.6, 3.1, 0.75)


## A small cap where he lay, beside where one kneels.
static func _cap(c: PoiCanvas) -> void:
	var h := at_hook(c, "act:pray")
	if h.is_empty():
		return
	var way: Vector2 = h[1]
	var p := (h[0] as Vector3) - Vector3(-way.y, 0.0, way.x) * 1.35
	Sh.toadstool(c, PackedVector3Array([Vector3(p.x, -0.1, p.z), Vector3(p.x + 0.05, 0.6, p.z)]), 0.13, 0.1, 0.42, 0.28, "cap2", "gills", true)


## Nobody has a light here any more.
static func _dark(c: PoiCanvas) -> void:
	_dye(c, "", 0.0, 20.0, ["pane", "lamp", "glow"], "dark", 1.0)
	c.lights.clear()
