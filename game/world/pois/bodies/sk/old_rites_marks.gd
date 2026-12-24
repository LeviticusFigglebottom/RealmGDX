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
	_sign(c, lit, o, way, 1.75, 3)
	for q in 24:
		var a := TAU * float(q) / 24.0
		var d := Vector2(sin(a), cos(a))
		if d.dot(way) < 0.9:
			_sign(c, lit, o, d, 0.7, 1)
	c.lamp_light("glow", o + Vector3(way.x, 0.0, way.y) * 0.5 + Vector3(0.0, 1.6, 0.0), 1.1, 6.0)


## The sign (a stroke that forks, and a bar) on the first face met from `o` going `way`, `big` voxels a stroke's cell.
static func _sign(c: PoiCanvas, id_v: int, o: Vector3, way: Vector2, y_m: float, big: int) -> void:
	var side := Vector2(-way.y, way.x)
	for p: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(-1, 3), Vector2i(1, 3), Vector2i(-2, 4), Vector2i(2, 4), Vector2i(-1, 1), Vector2i(1, 1)]:
		for u in big:
			for v in big:
				var off := side * float(p.x * big + u) * S
				var y := c.vy(o.y + y_m) + p.y * big + v
				for t in 72:                                         # nine metres
					var q := Vector2(o.x, o.z) + off + way * (0.5 + float(t) * S)
					var i := c.vi(q.x)
					var k := c.vk(q.y)
					if i < 2 or k < 2 or i >= c.sx - 2 or k >= c.sz - 2:
						break
					if c.vol.get_voxel(i, y, k) != 0:
						c.vol.set_voxel(i, y, k, id_v)
						break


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
	for q in 18:
		var a := TAU * float(q) / 18.0
		var p := mid + Vector2(sin(a), cos(a)) * (1.05 + (0.12 if q % 2 == 0 else -0.12))
		var d := Vector2(cos(a), -sin(a))
		for t in 3:
			var i := c.vi(p.x + d.x * float(t) * S)
			var k := c.vk(p.y + d.y * float(t) * S)
			var y := c.vol.get_column_top(i, k)
			if y >= 1 and absi(y - c.ground_at(i, k)) <= 2:          # on the ground, not on a cap or on what lies in its middle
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
