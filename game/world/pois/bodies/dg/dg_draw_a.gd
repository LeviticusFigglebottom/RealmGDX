extends RefCounted
## What the graves, ruins and fields of the dead of lane DG are drawn with (docs/cloud/PLACE_BODIES.md): metre-wise
## strokes over PoiCanvas, land raised from a height rule (banks, mounds, cairns), and the things the dead leave.
## Every number is a draw of the canvas: the same spec gives the same voxels on any thread.
## Everything follows the land (row `lay` "open"): ask `c.ground_at`, `top_m`, `high`; `on` draws a thing at a floor of its own.
## Hooks are the contract's (act:<choice>, person:, beast:, inside, way, mouth) and one of ours: `dig`, bare ground the
## player's own spade can open: nothing is ever drawn there.

const Green := preload("res://world/pois/bodies/poi_green.gd")
const GILT := "gold"            # theme-lint: ok (a palette role of PoiStyle, no coin)
const IRON := "iron"            # theme-lint: ok (a palette role of PoiStyle)
static var _s: PoiSymbols = null
static var _lock := Mutex.new()


static func sym() -> PoiSymbols:
	_lock.lock()
	if not is_instance_valid(_s):
		_s = PoiSymbols.new()
	var out := _s
	_lock.unlock()
	return out


static func put(c: PoiCanvas, name: String, x: float, z: float, rot := 0, p := {}) -> void:
	sym().draw(name, c, x, z, rot, p)


## What a card or the world did here (docs/cloud/y/BODIES.md): `robbed` (dug or searched), `tended`, `laid`, `cleared` (the
## looters driven off), `burnt`; or any choice of the card by its own word (read, view, names).
static func used(spec: Dictionary, what: String) -> bool:
	match what:
		"robbed":
			return did(spec, "rob") or did(spec, "search") or _marked(spec, "looted")
		"tended":
			return did(spec, "respects") or _marked(spec, "tended")
		"laid":
			return did(spec, "bury") or _marked(spec, "laid")
		"cleared":
			return did(spec, "drive") or _marked(spec, "cleared")
		"burnt":
			var why := String(spec.get("cause", ""))
			return why.contains("fire") or why.contains("burn")
	return did(spec, what)


## PoiBody's own two questions, asked here so that a body draws without the whole country behind it.
static func did(spec: Dictionary, choice: String) -> bool:
	return ((spec.get("marks", {}) as Dictionary).get("did", {}) as Dictionary).has(choice)


static func _marked(spec: Dictionary, mark: String) -> bool:
	return bool((spec.get("marks", {}) as Dictionary).get(mark, false))


## Is somebody in it again? A ruin stays one; war and hunger bring people behind its walls.
static func lived(c: PoiCanvas, spec: Dictionary) -> bool:
	return c.state in ["occupied", "intact"] or c.state == "ruined" and bool((spec.get("facts", {}) as Dictionary).get("war", false))


static func wear(spec: Dictionary) -> float:
	return clampf(float(spec.get("wear", 0.5)), 0.0, 1.0)


## Draws something at another floor: inside `f` heights in metres count from layer `y`.
static func on(c: PoiCanvas, y: int, f: Callable) -> void:
	var was := c.gy
	var from: Array[int] = [c.lights.size(), c.hooks.size(), c.flames.size()]
	c.gy = y
	f.call()
	c.gy = was
	var up := Vector3(0.0, float(y - was) * PoiCanvas.S, 0.0)
	var lists: Array = [c.lights, c.hooks, c.flames]
	for l in 3:
		for q in range(from[l], (lists[l] as Array).size()):
			lists[l][q]["pos"] = (lists[l][q]["pos"] as Vector3) + up


## Draws with the middle moved `dz` metres along Z.
static func moved(c: PoiCanvas, dz: float, f: Callable) -> void:
	var from: Array[int] = [c.lights.size(), c.hooks.size(), c.flames.size()]
	c.cz += int(dz * PoiCanvas.INV)
	f.call()
	c.cz -= int(dz * PoiCanvas.INV)
	var lists: Array = [c.lights, c.hooks, c.flames]
	for l in 3:
		for q in range(from[l], (lists[l] as Array).size()):
			lists[l][q]["pos"] = (lists[l][q]["pos"] as Vector3) + Vector3(0.0, 0.0, dz)


## A hook on whatever ground is there, `up` metres over it.
static func hook(c: PoiCanvas, kind: String, x: float, z: float, up := 0.0, yaw := 0.0) -> void:
	c.hook(kind, Vector3(x, top_m(c, x, z) + up, z), yaw)


## The highest ground under a disc.
static func high(c: PoiCanvas, x: float, z: float, r: float) -> int:
	var out := 1
	for dk in range(-int(r * 4.0), int(r * 4.0) + 1):
		for di in range(-int(r * 4.0), int(r * 4.0) + 1):
			if di * di + dk * dk <= int(r * r * 16.0):
				out = maxi(out, c.ground_at(c.vi(x) + di * 2, c.vk(z) + dk * 2))
	return out


## What has its foot at layer `y` in a rect goes down into the land under it. `land`: the first free layer of the land a column as it
## was before anything was raised there (PoiCanvas.stand); without it a floor that was raised is a slab over a hollow.
static func sink(c: PoiCanvas, x0: float, z0: float, x1: float, z1: float, y: int, role := "", land := PackedInt32Array()) -> void:
	for k in range(c.vk(z0), c.vk(z1) + 1):
		for i in range(c.vi(x0), c.vi(x1) + 1):
			if i < PoiCanvas.BORDER or k < PoiCanvas.BORDER or i >= c.sx - PoiCanvas.BORDER or k >= c.sz - PoiCanvas.BORDER:
				continue
			var v := c.vol.get_voxel(i, y, k)
			var g := c.ground_at(i, k) if land.is_empty() else land[i + k * c.sx]
			if v != 0 and g < y:
				var y1 := y - 1
				while y1 >= g - 6 and y1 > 0:
					if c.vol.get_voxel(i, y1, k) == 0:
						c.vol.set_voxel(i, y1, k, v if role == "" else c.shade(role, (i + k) / 5, y1 / 3))
					y1 -= 1


## Steps from layer `y` at `from` outward along +Z (or any way) down to the land.
static func steps(c: PoiCanvas, from: Vector2, dir: Vector2, y: int, wide: float, role := "stone") -> void:
	var side := Vector2(-dir.y, dir.x)
	for s in 200:
		var p := from + dir * float(s) * PoiCanvas.S
		var t := y - s / 2
		if t < c.ground_m(p.x, p.y):
			break
		for e in range(-int(wide * 4.0), int(wide * 4.0) + 1):
			var q := p + side * float(e) * PoiCanvas.S
			var g := c.ground_at(c.vi(q.x), c.vk(q.y))
			if t > g:
				c.fill(role, c.vi(q.x), maxi(g - 3, 1), c.vk(q.y), c.vi(q.x), t - 1, c.vk(q.y))


## Makes a way walkable whatever the land does under it: over a band `wide` metres broad along `pts` the ground (land, and what was
## raised on it) is filled up, never cut, to the lowest ground that nowhere climbs steeper than one voxel in two. So a riser is
## one voxel, and both ends run out into the ground that is there. Where it already climbs gently nothing is laid. Its sides go down
## one in one over `skirt` metres: who comes from beside it is not held by a wall, and falls into no trench. Where the land at its
## first point still lies under it, the way is steeper (three in four, a riser every voxel and a third) and gets there.
static func grade(c: PoiCanvas, pts: PackedVector2Array, wide: float, role := "path", under := "rubble", skirt := 1.5, fall := 2) -> void:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	box = box.grow(wide * 0.5 + skirt + 0.25)
	var i0 := maxi(c.vi(box.position.x), PoiCanvas.BORDER + 1)
	var k0 := maxi(c.vk(box.position.y), PoiCanvas.BORDER + 1)
	var w := mini(c.vi(box.end.x), c.sx - PoiCanvas.BORDER - 2) - i0 + 1
	var d := mini(c.vk(box.end.y), c.sz - PoiCanvas.BORDER - 2) - k0 + 1
	if w < 3 or d < 3:
		return
	var hs := PackedInt32Array()                # quarters of a voxel, 0 off the way
	hs.resize(w * d)
	var side := PackedByteArray()
	side.resize(w * d)
	for q in range(1, d - 1):
		for p2 in range(1, w - 1):
			var i := i0 + p2
			var k := k0 + q
			var off := near_way(pts, Vector2(float(i - c.cx) + 0.5, float(k - c.cz) + 0.5) * PoiCanvas.S) - wide * 0.5
			if off <= skirt:
				hs[p2 + q * w] = c.ground_at(i, k) * 4 if off <= 0.0 else 1      # the sides know the way alone: a hill beside it is not heaped over it
				side[p2 + q * w] = int(off > 0.0)
	var on := true
	var turns := 0
	while on and turns < 24:                      # forth and back until nothing moves: a bend wants a second look
		on = false
		turns += 1
		for back in 2:
			var s := -1 if back == 0 else 1
			for q2 in d - 2:
				for p3 in w - 2:
					var at := (p3 + 1 + (q2 + 1) * w) if back == 0 else (w - 2 - p3 + (d - 2 - q2) * w)
					var h := hs[at]
					if h == 0:
						continue
					var n := h
					for r in 4:
						var o: int = at + s * [1, w, w + 1, w - 1][r]
						if side[at] >= side[o]:
							n = maxi(n, hs[o] - ((fall if r < 2 else fall + 1) if side[at] == 0 else (4 if r < 2 else 6)))
					if n > h:
						hs[at] = n
						on = true
	var hangs := false                          # over the breadth of its foot, at the outer end: the land may fall aside as well
	for q4 in range(1, d - 1) if fall == 2 else []:
		for p5 in range(1, w - 1):
			var foot := Vector2(float(i0 + p5 - c.cx) + 0.5, float(k0 + q4 - c.cz) + 0.5) * PoiCanvas.S
			hangs = hangs or side[p5 + q4 * w] == 0 and foot.distance_to(pts[0]) < wide * 0.35 and (foot - pts[0]).dot(pts[1] - pts[0]) <= 0.0 and hs[p5 + q4 * w] > c.ground_at(i0 + p5, k0 + q4) * 4 + 4
	if hangs:
		grade(c, pts, wide, role, under, skirt, 3)
		return
	for q3 in range(1, d - 1):
		for p4 in range(1, w - 1):
			var t := mini((hs[p4 + q3 * w] + 3) / 4, c.sy - 5)
			var i2 := i0 + p4
			var k2 := k0 + q3
			var g := c.ground_at(i2, k2)
			if t <= g:
				continue
			if t - 2 >= g - 1:
				c.fill_id(c.shade(under, i2 / 24, k2 / 24), i2, maxi(g - 1, 1), k2, i2, t - 2, k2)
			c.fill_id(c.shade(role, i2 / 24, k2 / 24), i2, t - 1, k2, i2, t - 1, k2)
			c.stand[i2 + k2 * c.sx] = t


## Where a way down from a floor at layer `y` comes to the land when it falls one in two: straight on along +Z, or, where the land
## falls away before it for too long, aslant to the side on which it gets there soonest. The point just past its foot.
static func foot_of(c: PoiCanvas, from: Vector2, y: int, edge: Rect2) -> Vector2:
	var best := from + Vector2(0.0, 1.0)
	var left := 1 << 20
	for a: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.0, -1.0, 1.25, -1.25]:
		var dir := Vector2(sin(a), cos(a))
		var p := from
		var s := 0
		var over := y - c.ground_m(p.x, p.y)
		while over > 0:
			var n := from + dir * float(s + 1) * PoiCanvas.S
			if not edge.has_point(n + dir * 0.6):
				break
			p = n
			s += 1
			over = y - s / 2 - c.ground_m(p.x, p.y)
		if over < left:
			left = over
			best = p + dir * 0.6
		if over <= 0:
			break
	return best


## How high (layers) the foot of a way from `from` to `foot` would hang over the land there, falling three in four at the most.
static func hang_of(c: PoiCanvas, from: Vector2, foot: Vector2, wide: float) -> int:
	var dir := (foot - from).normalized()
	var n := int(from.distance_to(foot) * PoiCanvas.INV)
	var out := 0
	for e: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		var off := Vector2(-dir.y, dir.x) * wide * e
		for s in range(0, n + 1, 2):
			var p := foot - dir * float(s) * PoiCanvas.S
			out = maxi(out, c.ground_m(p.x + off.x, p.y + off.y) - s * 3 / 4 - c.ground_m(foot.x, foot.y))
	return out


## What the years and the land lay over it, last of all: sand, char, moss. An old place is weathered whatever is done in it.
static func weather(c: PoiCanvas, spec: Dictionary, moss := 0.6) -> void:
	c.drift_pass(float(c.traits.get("drift", 0.0)) * 0.8)
	if used(spec, "burnt") or float(c.traits.get("char", 0.0)) > 0.3:
		c.char_pass(0.5)
	_grown_over(c, float(c.traits.get("moss", 0.2)) * (moss + 0.25 * wear(spec)))


## Moss in cushions on the tops of what is stone or wood (turf has none), in place of the top voxel and not over it (a riser of
## one stays one). No snow: the overworld's own material lays it.
static func _grown_over(c: PoiCanvas, moss: float) -> void:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var mid := c.ids("moss")
	var soft := {}
	for r: String in ["moss", "ground", "soil", "path", "leaf", "accent", "snow"]:
		for v: int in c.ids(r):
			soft[v] = true
	var hot := {}
	for r2: String in ["ember", "lamp", "glow", "crystal", "water"]:
		for v2: int in c.ids(r2):
			hot[v2] = true
	for k in range(PoiCanvas.BORDER, c.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, c.sx - PoiCanvas.BORDER):
			var t := c.vol.get_column_top(i, k)
			var g := c.ground_at(i, k)
			if t < 0 or t >= c.sy - 4 or t < mini(g, c.stand[i + k * c.sx]) - 1:
				continue
			var top := data[i + k * c.sx + t * lay]
			if hot.has(top):
				continue
			if not soft.has(top) and moss > 0.0:
				var n := VoxelVolume.value_noise(float(i / 2) / 3.5, float(k / 2) / 3.5, c.seed_v + 5)
				if n * 0.8 + c.h(i / 2, k / 2, 9) * 0.3 > 1.0 - moss * 0.75:
					data[i + k * c.sx + t * lay] = mid[int(c.h(i / 8, k / 8, 4) * mid.size()) % mid.size()]
	c.vol.set_data(data)


## A box in metres (upper ends exclusive); `how`: fill (one shade), bands (planks, logs), courses (masonry).
static func box(c: PoiCanvas, role: String, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, how := "fill") -> void:
	var i0 := c.vi(x0)
	var i1 := maxi(c.vi(x1) - 1, i0)
	var k0 := c.vk(z0)
	var k1 := maxi(c.vk(z1) - 1, k0)
	var a := c.vy(y0)
	var b := maxi(c.vy(y1) - 1, a)
	match how:
		"bands":
			c.bands(role, i0, a, k0, i1, b, k1, 2)
		"courses":
			c.courses(role, i0, a, k0, i1, b, k1)
		_:
			c.fill(role, i0, a, k0, i1, b, k1)


static func cut(c: PoiCanvas, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
	c.clear(c.vi(x0), c.vy(y0), c.vk(z0), maxi(c.vi(x1) - 1, c.vi(x0)), maxi(c.vy(y1) - 1, c.vy(y0)), maxi(c.vk(z1) - 1, c.vk(z0)))


## A beam between two voxel points that holds together: every voxel shares a face with the next (PoiCanvas.beam steps over
## corners, and the floater sweep takes what hangs by a corner).
static func line(c: PoiCanvas, role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	var id_v := c.shade(role, int(a.x), int(a.y), int(a.z))
	var n := maxi(int(ceil(a.distance_to(b))), 1)
	var last := Vector3i(a.floor())
	for s in n + 1:
		var q := Vector3i(a.lerp(b, float(s) / float(n)).floor())
		c.fill_id(id_v, mini(last.x, q.x), last.y, last.z, maxi(last.x, q.x) + thick - 1, last.y + thick - 1, last.z + thick - 1)
		c.fill_id(id_v, q.x, mini(last.y, q.y), last.z, q.x + thick - 1, maxi(last.y, q.y) + thick - 1, last.z + thick - 1)
		c.fill_id(id_v, q.x, q.y, mini(last.z, q.z), q.x + thick - 1, q.y + thick - 1, maxi(last.z, q.z) + thick - 1)
		last = q
	PoiGem.beam(c, role, id_v, a, b, thick)


## A beam between two points in metres, `t` voxels thick.
static func rod(c: PoiCanvas, role: String, a: Vector3, b: Vector3, t := 1) -> void:
	line(c, role, Vector3(c.vi(a.x), c.vy(a.y), c.vk(a.z)), Vector3(c.vi(b.x), c.vy(b.y), c.vk(b.z)), t)


## The height (m) of whatever ground was raised under a point.
static func top_m(c: PoiCanvas, x: float, z: float) -> float:
	return float(c.ground_m(x, z) - c.gy) * PoiCanvas.S


# ------------------------------------------------------------------ land

## Land raised after a rule: `rule.call(x, z) -> float` gives how high it stands over the land there, in metres (0 or less:
## the land itself). Cut in turves of `G` voxels, `lift` high, solid down to the land (a hollow would show the mesher a second hill
## inside), a shade to a patch and not to a voxel: a bank costs its face and not its mass. `top` skins what is near flat, `side` what is steep, `under` lies beneath. `pads`:
## Vector4(x, z, r, up): level ground of radius r, `up` metres over the land at its middle. `fine.call(x, z) -> bool`: a way a man
## walks: single voxels on a quarter-metre grid, for a riser of two holds him (keep such a way under one in two).
## `gentle.call(x, z) -> bool`: level ground people live on: it takes the land's own slope in single voxels and is not cut in turves.
static func land(c: PoiCanvas, r: Rect2, rule: Callable, top := "ground", under := "soil", side := "", pads: Array[Vector4] = [], G := 4, lift := 2, fine := Callable(), gentle := Callable()) -> void:
	var i0 := clampi(c.vi(r.position.x), PoiCanvas.BORDER + 2, c.sx - PoiCanvas.BORDER - 8) & ~3
	var i1 := clampi(c.vi(r.end.x), PoiCanvas.BORDER + 2, c.sx - PoiCanvas.BORDER - 8)
	var k0 := clampi(c.vk(r.position.y), PoiCanvas.BORDER + 2, c.sz - PoiCanvas.BORDER - 8) & ~3
	var k1 := clampi(c.vk(r.end.y), PoiCanvas.BORDER + 2, c.sz - PoiCanvas.BORDER - 8)
	var w := (i1 - i0) / G + 1
	var d := (k1 - k0) / G + 1
	var hs := PackedInt32Array()           # the first free layer
	var gs := PackedInt32Array()
	hs.resize(w * d)
	gs.resize(w * d)
	var cap := c.sy - 5
	var pad_y := PackedInt32Array()
	for pd: Vector4 in pads:
		pad_y.append(c.ground_m(pd.x, pd.y) + int(roundf(pd.w * PoiCanvas.INV)))
	for q in d:
		var k := k0 + q * G
		var z := (float(k - c.cz) + float(G) * 0.5) * PoiCanvas.S
		for p in w:
			var i := i0 + p * G
			var x := (float(i - c.cx) + float(G) * 0.5) * PoiCanvas.S
			var m := G - 1
			var g := maxi(maxi(c.stand[i + k * c.sx], c.stand[i + m + k * c.sx]), maxi(c.stand[i + (k + m) * c.sx], c.stand[i + m + (k + m) * c.sx]))
			gs[p + q * w] = g
			var up := float(rule.call(x, z))
			var t := g + (g & 1) + (int(roundf(up * PoiCanvas.INV / float(lift))) * lift if up > 0.0 else -(g & 1))
			if gentle.is_valid() and bool(gentle.call(x, z)):
				t = g + maxi(int(roundf(up * PoiCanvas.INV)), 0)
			for n in pads.size():
				var e := Vector2(x - pads[n].x, z - pads[n].y).length() - pads[n].z
				if e < 0.9:
					t = maxi(g, int(roundf(lerpf(float(pad_y[n]), float(t), clampf(e / 0.9, 0.0, 1.0)))))
			hs[p + q * w] = mini(t, cap)
	var pt := 56 if lift > 2 else 16      # how broad a patch of one shade is: the great banks can not afford small ones
	var tid := c.ids(top)
	var uid := c.ids(under)
	var sid := c.ids(side if side != "" else under)
	for q2 in d:
		for p2 in w:
			var at := p2 + q2 * w
			var t2 := hs[at]
			var g2 := gs[at]
			if fine.is_valid() and bool(fine.call((float(i0 + p2 * G - c.cx) + float(G) * 0.5) * PoiCanvas.S, (float(k0 + q2 * G - c.cz) + float(G) * 0.5) * PoiCanvas.S)):
				for sub in 4:
					var i3 := i0 + p2 * G + (sub & 1) * 2
					var k3 := k0 + q2 * G + (sub >> 1) * 2
					var g3 := maxi(maxi(c.stand[i3 + k3 * c.sx], c.stand[i3 + 1 + k3 * c.sx]), maxi(c.stand[i3 + (k3 + 1) * c.sx], c.stand[i3 + 1 + (k3 + 1) * c.sx]))
					var x3 := float(i3 + 1 - c.cx) * PoiCanvas.S
					var z3 := float(k3 + 1 - c.cz) * PoiCanvas.S
					var t3 := g3 + maxi(int(roundf(float(rule.call(x3, z3)) * PoiCanvas.INV)), 0)
					for n3 in pads.size():
						var e3 := Vector2(x3 - pads[n3].x, z3 - pads[n3].y).length() - pads[n3].z
						if e3 < 0.9:
							t3 = maxi(g3, int(roundf(lerpf(float(pad_y[n3]), float(t3), clampf(e3 / 0.9, 0.0, 1.0)))))
					if t3 <= g3:
						continue
					c.vol.fill_box(Vector3i(i3, maxi(g3 - 2, 1), k3), Vector3i(i3 + 1, t3 - 1, k3 + 1), tid[int(VoxelVolume.hash3(i3 / pt, k3 / pt, c.seed_v + 5) * tid.size()) % tid.size()])
					for v3 in 4:
						c.stand[i3 + (v3 & 1) + (k3 + (v3 >> 1)) * c.sx] = t3
				continue
			if t2 <= g2:
				continue
			var lo := t2
			lo = mini(lo, hs[at - 1] if p2 > 0 else g2)
			lo = mini(lo, hs[at + 1] if p2 < w - 1 else g2)
			lo = mini(lo, hs[at - w] if q2 > 0 else g2)
			lo = mini(lo, hs[at + w] if q2 < d - 1 else g2)
			var ii := i0 + p2 * G
			var kk := k0 + q2 * G
			var steep := t2 - lo > maxi(lift, 4)
			var bot := clampi(g2 - 2, 1, t2 - 1)
			var idt := tid[int(VoxelVolume.hash3(ii / pt, kk / pt, c.seed_v + 5) * tid.size()) % tid.size()]
			var idu := uid[int(VoxelVolume.hash3(ii / pt, kk / pt, c.seed_v + 6) * uid.size()) % uid.size()]
			c.vol.fill_box(Vector3i(ii, bot, kk), Vector3i(ii + G - 1, t2 - 1, kk + G - 1), idu)
			if steep:
				# Laid stones or logs: by course and by place along the face, in lengths that the half-metre body far off can join too.
				for row in range(bot / 4, (t2 - 1) / 4 + 1):
					c.vol.fill_box(Vector3i(ii, maxi(row * 4, bot), kk), Vector3i(ii + G - 1, mini(row * 4 + 3, t2 - 1), kk + G - 1),
						sid[int(VoxelVolume.hash3((ii + kk + (row & 1) * 8) / 24, row, (ii - kk) / 40 + c.seed_v) * sid.size()) % sid.size()])
			else:
				c.vol.fill_box(Vector3i(ii, maxi(mini(t2 - lift, lo), bot), kk), Vector3i(ii + G - 1, t2 - 1, kk + G - 1), idt)
			for dk2 in G:
				for di2 in G:
					c.stand[ii + di2 + (kk + dk2) * c.sx] = t2


## How far a point lies from a way.
static func near_way(pts: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for s in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[s], pts[s + 1]).distance_to(p))
	return best


## The run of a way up to the point of it nearest to `p` (metres): what a ramp has climbed there.
static func run_to(pts: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	var out := 0.0
	var run := 0.0
	for s in pts.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pts[s], pts[s + 1])
		if q.distance_to(p) < best:
			best = q.distance_to(p)
			out = run + pts[s].distance_to(q)
		run += pts[s].distance_to(pts[s + 1])
	return out


## Repaints the top of the raised land and lays one voxel on bare ground along a way worn by feet.
static func trail(c: PoiCanvas, pts: PackedVector2Array, wide: float, role := "path") -> void:
	for s in pts.size() - 1:
		var a := pts[s]
		var b := pts[s + 1]
		var n := maxi(int(a.distance_to(b) * 5.0), 1)
		for t in n + 1:
			var p := a.lerp(b, float(t) / float(n))
			var rr := wide * 0.5 * PoiCanvas.INV
			var ri := int(ceil(rr))
			for dk in range(-ri, ri + 1):
				for di in range(-ri, ri + 1):
					var i := c.vi(p.x) + di
					var k := c.vk(p.y) + dk
					if sqrt(float(di * di + dk * dk)) > rr * (0.75 + 0.5 * c.h(i / 2, k / 2, 61)):
						continue
					var g := c.ground_at(i, k)
					if c.vol.get_voxel(i, g - 1, k) != 0 and c.vol.get_voxel(i, g, k) == 0 and i > PoiCanvas.BORDER and k > PoiCanvas.BORDER and i < c.sx - 3 and k < c.sz - 3:
						c.fill_id(c.shade(role, i / 6, k / 6), i, g - 1, k, i, g - 1, k)


## A flat stain on the ground (a voxel thick over bare ground, painted into raised land): mud, lime, ash.
static func patch(c: PoiCanvas, role: String, x: float, z: float, rx: float, rz: float, ragged := 0.5) -> void:
	for k in range(c.vk(z - rz), c.vk(z + rz) + 1):
		for i in range(c.vi(x - rx), c.vi(x + rx) + 1):
			var p := c.at_m(i, c.gy, k)
			var d := Vector2((p.x - x) / rx, (p.z - z) / rz).length()
			if d + (VoxelVolume.value_noise(float(i) / 6.0, float(k) / 6.0, c.seed_v + 13) - 0.5) * ragged < 0.95 - ragged * 0.15:
				var y := c.ground_at(i, k)
				if c.vol.get_voxel(i, y - 1, k) != 0:
					y -= 1                              # painted into raised land; else laid on the land's own
				c.fill_id(c.shade(role, i / 4, k / 4), i, y, k, i, y, k)


## Tufts of the land's own growth, one to three voxels high, where nothing stands.
static func tufts(c: PoiCanvas, x: float, z: float, r: float, n: int, role := "ground", hmax := 3, clear := PackedVector2Array()) -> void:
	for _q in n:
		var a := c.rrange(0.0, TAU)
		var d := r * sqrt(c.r01())
		var i := c.vi(x + cos(a) * d)
		var k := c.vk(z + sin(a) * d)
		var y := c.ground_at(i, k)
		if c.vol.get_voxel(i, y - 1, k) == 0 or c.vol.get_voxel(i, y, k) != 0 or near_way(clear, Vector2(float(i - c.cx), float(k - c.cz)) * PoiCanvas.S) < 1.1:
			continue
		var up := c.rint(0, hmax - 1)
		if role == "ground":
			Green.small(c, "tuft", float(i - c.cx) * PoiCanvas.S, float(k - c.cz) * PoiCanvas.S, 0.7 + 0.2 * float(up), float(y - c.gy) * PoiCanvas.S, i * 3 + k)
		else:
			c.fill(role, i, y, k, i, y + up, k)


## One stone set or lying on whatever ground is there.
static func stone(c: PoiCanvas, x: float, z: float, r: float, hv: float, role := "stone") -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := float(c.ground_at(i, k))
	c.blob(role, Vector3(i, g + hv * 2.0, k), Vector3(r, hv * 0.62, r * c.rrange(0.75, 1.0)) * PoiCanvas.INV, 0.22)


# ------------------------------------------------------------------ the dead and what is theirs

## A skeleton stretched along Z (head to -Z) on whatever ground is there; with gore off a shrouded shape.
static func skeleton(c: PoiCanvas, x: float, z: float, y := -1.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
	if c.gore == "off":
		c.fill("canvas", i - 2, g, k - 6, i + 1, g, k + 6)
		c.fill("canvas", i - 1, g + 1, k - 6, i, g + 1, k + 3)
		return
	if PoiFine.on(c):
		PoiFine.put(c, "bones", c.at_m(i, g, k), Basis(Vector3.UP, (c.h(i, k, 41) - 0.5) * 0.8))
		return
	c.fill("bone", i - 1, g, k - 7, i, g + 1, k - 6)
	c.fill("dark", i - 1, g + 1, k - 5, i, g + 1, k - 5)
	c.fill("bone", i - 1, g, k - 4, i, g, k + 1)
	for s: int in [-4, -2, 0]:
		c.fill("bone", i - 2, g, k + s, i + 1, g, k + s)
	c.fill("bone", i - 3, g, k - 3, i - 3, g, k)
	c.fill("bone", i + 2, g, k - 3, i + 2, g, k + 1)
	c.fill("bone", i - 2, g, k + 2, i - 2, g, k + 7)
	c.fill("bone", i + 1, g, k + 2, i + 1, g, k + 7)


## A body wrapped for the grave, along X or Z, on its back: the head, broad shoulders, the arms bound at the waist, legs together,
## the feet standing up; tied at the neck, the waist and the knees.
static func shroud(c: PoiCanvas, x: float, z: float, along_x := false, y := -1.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
	var id_v := c.shade("canvas", i, k)
	#            head        neck shoulders      arms  waist hips  thighs knees shins feet
	var half_w := [1, 2, 2, 1, 3, 4, 4, 3, 2, 3, 2, 2, 1, 2, 2, 2]
	var high_v := [1, 2, 2, 0, 1, 2, 2, 2, 1, 2, 1, 1, 0, 1, 1, 3]
	for q in 16:
		var s := q - 8
		var w: int = half_w[q]
		var hh: int = high_v[q]
		var tie := q in [3, 8, 12]
		if along_x:
			c.fill_id(c.shade("rope", 1) if tie else id_v, i + s, g, k - w, i + s, g + hh, k + w - 1)
		else:
			c.fill_id(c.shade("rope", 1) if tie else id_v, i - w, g, k + s, i + w - 1, g + hh, k + s)
	_wrapped(c, i, g, k, along_x, "canvas")


## Drawn as cloth over a man (PoiFine), where the voxels of him lay.
static func _wrapped(c: PoiCanvas, i: int, g: int, k: int, along_x: bool, role: String) -> void:
	if not PoiFine.on(c):
		return
	var ids := PackedInt32Array()
	for r: String in [role, "rope", "bone"]:                      # (lime thrown on it)
		ids.append_array(PackedInt32Array(c.ids(r)))
	var cells := PackedInt32Array()
	for s in range(-8, 8):
		for w in range(-4, 4):
			for h in 4:
				cells.append(PoiGem.cell(c, i + (s if along_x else w), g + h, k + (w if along_x else s)))
	PoiFine.put(c, "shroud", c.at_m(i, g, k) - Vector3(PoiCanvas.S, 0.0, PoiCanvas.S) * 0.5, Basis(Vector3.UP, (PI * 0.5 if along_x else 0.0) + 0.12 * (c.h(i, k, 79) - 0.5)), {"role": role}, ids, cells)


## A pot, whole or broken.
static func pot(c: PoiCanvas, x: float, z: float, role := "rust", whole := true, y := -1.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
	if not whole:
		for q in 5:
			c.fill(role, i + c.rint(-3, 3), g, k + c.rint(-3, 3), i + c.rint(-3, 3), g, k + c.rint(-1, 1))
		return
	c.disc(role, i, k, 2.3, g, g + 3, 1)
	c.disc(role, i, k, 1.4, g + 4, g + 4, 1)
	c.disc("dark", i, k, 0.5, g + 4, g + 4, 1)


## Fresh flowers in a bunch.
static func posy(c: PoiCanvas, x: float, z: float, n := 6, y := -1.0) -> void:
	for q in n:
		var i := c.vi(x) + c.rint(-2, 2)
		var k := c.vk(z) + c.rint(-1, 1)
		var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
		c.fill("leaf", i, g, k, i, g, k)
		c.fill("accent", i, g + 1, k, i, g + 1, k)


## A candle or a lamp set down for the dead.
static func candle(c: PoiCanvas, x: float, z: float, y := -1.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
	c.fill("bone", i, g, k, i, g + 1, k)
	c.fill("lamp", i, g + 2, k, i, g + 2, k)
	c.lamp_light("lamp", c.at_m(i, g + 4, k), 0.7, 5.0)


## A crow or two on the highest thing near a point, with a hook for the live ones.
static func crows(c: PoiCanvas, x: float, z: float, n := 3, r := 2.5) -> void:
	for q in n:
		var best := Vector3i(c.vi(x), -1, c.vk(z))
		for t in 10:
			var a := c.rrange(0.0, TAU)
			var d := c.rrange(0.0, r) * PoiCanvas.INV
			var i := clampi(c.vi(x) + int(cos(a) * d), 4, c.sx - 5)
			var k := clampi(c.vk(z) + int(sin(a) * d), 4, c.sz - 5)
			var y := maxi(c.vol.get_column_top(i, k) + 1, c.ground_at(i, k))
			if y > best.y and y < c.sy - 4:
				best = Vector3i(i, y, k)
		c.hook("beast:crow", c.at_m(best.x, best.y, best.z), c.rrange(-PI, PI))


## Letters or a sign cut in a face that looks to +Z, moss in them until somebody rubs them clean.
static func letters(c: PoiCanvas, i0: int, y0: int, k: int, w: int, rows_n: int, clean: bool) -> void:
	for r in rows_n:
		for q in w:
			if c.h(q, r, 97) < 0.62 and c.vol.get_voxel(i0 + q, y0 - r * 2, k) != 0:
				c.fill("dark" if clean else "moss", i0 + q, y0 - r * 2, k, i0 + q, y0 - r * 2, k)


## The little pile a visitor leaves where he stood to look: three flat stones.
static func been_here(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	c.fill("stone", i - 2, g, k - 1, i + 1, g, k + 1)
	c.fill("stone2", i - 1, g + 1, k - 1, i + 1, g + 1, k)
	c.fill("stone", i, g + 2, k, i, g + 2, k)


## Rubble fallen in a tongue from `a` to `b` (metres), thinning out.
static func tongue(c: PoiCanvas, a: Vector2, b: Vector2, r: float, hv: float, n := 7) -> void:
	for q in n:
		var t := float(q) / float(maxi(n - 1, 1))
		var p := a.lerp(b, t)
		var s := 1.0 - t * 0.65
		c.blob("rubble", Vector3(c.vi(p.x) + c.rrange(-2.0, 2.0), float(c.ground_m(p.x, p.y)) - 1.0, c.vk(p.y) + c.rrange(-2.0, 2.0)),
			Vector3(r * s, hv * s, r * s) * PoiCanvas.INV, 0.35)
	for q2 in n * 2:
		var p2 := a.lerp(b, c.rrange(0.0, 1.15)) + Vector2(c.rrange(-r, r), c.rrange(-r, r)) * 1.1
		var i := c.vi(p2.x)
		var k := c.vk(p2.y)
		var g := maxi(c.vol.get_column_top(i, k) + 1, c.ground_at(i, k))
		var w := c.rint(1, 3)
		c.fill("stone", i, g - 1, k, i + w, g + c.rint(0, 1), k + c.rint(1, 2))


# ------------------------------------------------------------------ timber and stone

## A wall that turns about a centre and is broken by angle: `top.call(angle) -> int` gives its height in voxels over y0 at
## that angle. Stones by angle and course, as PoiCanvas.ring lays them.
static func broken_ring(c: PoiCanvas, ci: int, ck: int, ro: float, ri: float, y0: int, top: Callable, sides := 0, role := "stone") -> void:
	var ms: Dictionary = c.style.get("masonry", {})
	var ch := maxi(int(ms.get("course", 2)), 3)
	var bl := float(int(ms.get("block", 4)) + 7)
	var rr := int(ceil(ro))
	for dk in range(-rr, rr + 1):
		for di in range(-rr, rr + 1):
			var d := c._dist(di, dk, sides)
			if d > ro or d <= ri:
				continue
			var ang := atan2(float(dk), float(di))
			var t := int(top.call(ang))
			# The core of a broken wall stands a course higher than its faces here and there.
			t -= int(c.h(di / 3, dk / 3, 29) * 3.0) if d > ro - 2.0 or d < ri + 2.0 else 0
			var y := 0
			var row := 0
			while y < t:
				var blk := int(floor(((ang + PI) * ro) / bl + (0.5 if (row & 1) == 1 else 0.0)))
				c.fill_id(c.shade(role, blk, row, 3), ci + di, y0 + y, ck + dk, ci + di, y0 + mini(y + ch, t) - 1, ck + dk)
				y += ch
				row += 1


## A row of stakes driven along a line (metres), standing on whatever ground is there. `state_at.call(t) -> float`: 1 whole,
## under 0.15 gone, between: rotted off at that part of its height.
static func stakes(c: PoiCanvas, pts: PackedVector2Array, hv: float, state_at: Callable, role := "timber", every := 5) -> void:
	var total := 0.0
	for s in pts.size() - 1:
		total += pts[s].distance_to(pts[s + 1])
	var run := 0.0
	var last := Vector2i(-99, -99)
	for s2 in pts.size() - 1:
		var a := pts[s2]
		var b := pts[s2 + 1]
		var ln := a.distance_to(b)
		var n := maxi(int(ln * 8.0), 1)
		for q in n:
			var p := a.lerp(b, float(q) / float(n))
			var at := (run + ln * float(q) / float(n)) / maxf(total, 0.01)
			var i := c.vi(p.x)
			var k := c.vk(p.y)
			if maxi(absi(i - last.x), absi(k - last.y)) < every:
				continue
			last = Vector2i(i, k)
			var st := float(state_at.call(at))
			if st < 0.15:
				continue
			var g := c.ground_at(i, k)
			var t := int(hv * 8.0 * minf(st, 1.0)) + (int(c.h(i, k, 3) * 3.0) if every > 3 else int(c.h(i / 6, k / 6, 3) * 2.0))
			var r2 := role if st > 0.97 else ("deadwood" if c.h(i, k, 6) < 0.75 else role)
			var id_v := c.shade(r2, i / 9, k / 9) if every <= 3 else c.shade(r2, i, k)
			if every <= 3:
				t = int(hv * 8.0) + 1                 # a kept wall: level heads, a shade to a man's length of it
			c.fill_id(id_v, i - 1, g - 2, k - 1, i + 1, g + t - 2, k + 1)
			c.fill_id(id_v, i, g + t - 1, k, i, g + t, k)
		run += ln


## A round house of the old kind: a wattle wall on a stone footing, a cone of thatch on rafters, a door towards `face` (rad).
## `keep` 2: roofed and lived in; 1: rafters bare or fallen in on one side; 0: the footing and the stumps of its posts.
static func roundhouse(c: PoiCanvas, x: float, z: float, r: float, face: float, keep: int) -> void:
	var ci := c.vi(x)
	var ck := c.vk(z)
	var g := c.ground_at(ci, ck)
	var rv := r * PoiCanvas.INV
	var wh := 12 if keep > 0 else 0
	var f := Vector2(cos(face), sin(face))
	c.vol.fill_cone(Vector3(ci, g, ck), 2.0, rv + 0.5, rv + 0.5, PackedInt32Array([c.shade("rubble", 2)]), 0.0, 1, false)
	c.vol.fill_cone(Vector3(ci, g, ck), 2.0, rv - 2.0, rv - 2.0, PackedInt32Array([0]), 0.0, 1, false)
	if keep > 0:
		c.vol.fill_cone(Vector3(ci, g + 2, ck), float(wh - 1), rv, rv, PackedInt32Array([c.shade("wall", 2)]), 0.0, 1, false)
		c.vol.fill_cone(Vector3(ci, g, ck), float(wh + 2), rv - 2.6, rv - 2.6, PackedInt32Array([0]), 0.0, 1, false)
	c.vol.fill_blob(Vector3(ci, g - 1, ck), Vector3(rv - 1.5, 0.6, rv - 1.5), PackedInt32Array([c.shade("path", 1)]), 0.0, 1, false)
	var n := maxi(int(rv * 0.55), 8) if keep < 2 else 6
	for q in n:
		var a := face + (float(q) + 0.5) * TAU / float(n)
		var pi := ci + int(roundf(cos(a) * (rv - 1.0)))
		var pk := ck + int(roundf(sin(a) * (rv - 1.0)))
		c.fill("timber" if keep == 2 else "deadwood", pi, g, pk, pi + 1, g + (wh + 1 if keep > 0 else c.rint(2, 7)), pk + 1)
		if keep == 1:
			line(c, "deadwood", Vector3(pi, g + wh, pk), Vector3(ci, g + wh + int(rv), ck), 1)
	if keep > 0:
		# Thatch in courses half a metre deep, cut square and on the grid of the
		# half-metre body that stands far off: a cone of single voxels would cost more than the hill.
		const T := 4
		var hv := int(rv) + 4
		var rr := (int(rv) + 6) / T * T
		var y0 := (g + wh - 2) / T * T
		for dk in range(((ck - rr) & ~3) - ck, rr + 1, T):
			for di in range(((ci - rr) & ~3) - ci, rr + 1, T):
				var d := sqrt(pow(float(di) + 1.0, 2.0) + pow(float(dk) + 1.0, 2.0))
				var t := int((1.0 - (d - 0.6) / (rv + 4.0)) * float(hv) / float(T)) * T
				if d > rv + 4.6 or t < 0:
					continue
				if keep != 2 and VoxelVolume.value_noise(float(di) / 9.0 + 50.0, float(dk) / 9.0 + 50.0, c.seed_v + 7) > (0.5 if c.state != "ruined" else 0.42):
					continue                     # half the thatch has gone in; the rest sags on its rafters
				var y := y0 + t
				var from := y - (T if t > 0 else 0)
				if keep == 2 and d < rv - 2.0:
					from = mini(from, g + 17)    # over a lived-in room a loft, not a hollow cone
				c.fill_id(c.shade("roof", t / 8, 3), ci + di, from, ck + dk, ci + di + T - 1, y + T - 1, ck + dk + T - 1)
		if keep == 2:
			c.disc("dark", ci, ck, 1.0, g + wh - 3 + hv, g + wh - 3 + hv, 1)
	# The door: a clear way through wall and eave, two posts and a lintel under a little porch.
	var side := Vector2(-f.y, f.x)
	for s in range(int(rv) * 2 - 26, int(rv) * 2 + 18):
		for w in range(-9, 10):
			var p := Vector2(ci, ck) + f * float(s) * 0.5 + side * float(w) * 0.5
			c.clear(int(roundf(p.x)), g, int(roundf(p.y)), int(roundf(p.x)), g + 14, int(roundf(p.y)))
	if keep > 0:
		var tip := Vector2.ZERO
		for e: float in [-5.0, 5.0]:
			var p2 := Vector2(ci, ck) + f * (rv + 1.0) + side * e * 1.2
			c.fill("timber", int(roundf(p2.x)), g, int(roundf(p2.y)), int(roundf(p2.x)), g + 16, int(roundf(p2.y)))
			if e > 0.0:
				line(c, "timber", Vector3(tip.x, g + 15, tip.y), Vector3(p2.x, g + 15, p2.y), 1)
			tip = p2.round()
	c.take(x, z, r + 0.6, r + 0.6)


# ------------------------------------------------------------------ what stands by graves and fields of the dead

## A block of one stone, now and then a darker course: walls that lie along the axes and cost what a wall should.
static func ashlar(c: PoiCanvas, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, role := "stone", band := 6) -> void:
	var a := c.vy(y0)
	var b := maxi(c.vy(y1) - 1, a)
	var y := a
	while y <= b:
		var e := mini(y + band - 1, b)
		c.fill_id(c.shade(role, (y - a) / band, c.vi(x0) / 16, c.vk(z0) / 16), c.vi(x0), y, c.vk(z0), maxi(c.vi(x1) - 1, c.vi(x0)), e, maxi(c.vk(z1) - 1, c.vk(z0)))
		y = e + 1


## A dead man in the grass: gone to bones, or as he fell (gore full), or under his cloak (off).
static func fallen_man(c: PoiCanvas, x: float, z: float, fresh: bool) -> void:
	if c.gore == "off" or fresh and c.gore == "low":
		var i := c.vi(x)
		var k := c.vk(z)
		var g := c.ground_at(i, k)
		c.fill("cloth" if c.h(i, k) < 0.5 else "canvas", i - 3, g, k - 6, i + 2, g + 1, k + 5)
		c.fill("cloth" if c.h(i, k) < 0.5 else "canvas", i - 2, g + 2, k - 5, i + 1, g + 2, k + 1)
		_wrapped(c, i, g, k, false, "cloth" if c.h(i, k) < 0.5 else "canvas")
		if c.gore != "off":
			c.fill("hide", i - 2, g, k + 6, i - 1, g + 1, k + 7)
			c.fill("hide", i + 1, g, k + 6, i + 2, g + 1, k + 7)
		return
	if fresh:
		var i2 := c.vi(x)
		var k2 := c.vk(z)
		var g2 := c.ground_at(i2, k2)
		c.fill("cloth", i2 - 2, g2, k2 - 4, i2 + 1, g2 + 1, k2 + 1)
		c.fill("hide", i2 - 1, g2, k2 - 7, i2, g2 + 1, k2 - 5)
		c.fill("dark", i2 - 2, g2, k2 + 2, i2 - 1, g2, k2 + 7)
		c.fill("dark", i2 + 1, g2, k2 + 2, i2 + 1, g2, k2 + 6)
		c.fill("blood", i2 + 2, g2, k2 - 3, i2 + 4, g2, k2)
		return
	skeleton(c, x, z)
	if c.gore == "full":
		c.fill("stain", c.vi(x) + 3, c.ground_m(x, z), c.vk(z) - 2, c.vi(x) + 5, c.ground_m(x, z), c.vk(z) + 2)


## Spears, swords, shields and helms where they fell over a disc: standing thick, so that they show from far off.
static func arms(c: PoiCanvas, x: float, z: float, r: float, n: int, old: bool, clear := PackedVector2Array()) -> void:
	var role := "rust" if old else IRON
	for _q in n:
		var a := c.rrange(0.0, TAU)
		var d := r * sqrt(c.r01())
		var i := c.vi(x + cos(a) * d)
		var k := c.vk(z + sin(a) * d)
		if i < 8 or k < 8 or i >= c.sx - 9 or k >= c.sz - 9 or near_way(clear, Vector2(float(i - c.cx), float(k - c.cz)) * PoiCanvas.S) < 1.0:
			continue
		var g := c.ground_at(i, k)
		if PoiFine.on(c):
			_arm(c, c.at_m(i, g, k), role, old)
			continue
		match int(c.r01() * 6.0):
			0, 1:
				var ln := c.rint(13, 19)
				var to := Vector3(i + c.rint(-6, 6), g + ln, k + c.rint(-6, 6))
				line(c, "deadwood" if old else "timber", Vector3(i, g - 1, k), to, 1)
				c.fill(role, int(to.x), int(to.y) + 1, int(to.z), int(to.x), int(to.y) + 2, int(to.z))
				if c.r01() < 0.3:
					c.fill("cloth", int(to.x) + 1, int(to.y) - 4, int(to.z), int(to.x) + 3, int(to.y) - 1, int(to.z))
			2:
				c.fill(role, i, g - 1, k, i, g + 6, k)
				c.fill(role, i - 2, g + 6, k, i + 2, g + 6, k)
				c.fill("timber", i, g + 7, k, i, g + 8, k)
			3:
				c.vol.fill_cone(Vector3(i, g, k), 1.0, 3.3, 3.3, PackedInt32Array([c.shade("cloth" if c.r01() < 0.5 else "plank", i)]), 0.0, 1, false)
				c.fill(role, i, g + 1, k, i, g + 1, k)
			4:
				c.fill("plank" if c.r01() < 0.5 else "cloth", i - 3, g, k, i + 3, g + 5, k)
				c.fill(role, i - 1, g + 2, k + 1, i, g + 3, k + 1)
			_:
				c.fill(role, i - 1, g, k - 1, i + 1, g + 2, k + 1)
				c.fill("dark", i - 1, g + 1, k + 1, i + 1, g + 1, k + 1)


## One of them, as it fell or was driven into the ground.
static func _arm(c: PoiCanvas, at: Vector3, metal: String, old: bool) -> void:
	var yaw := c.rrange(0.0, TAU)
	var more := {"metal": metal, "wood": "deadwood" if old else "timber"}
	match int(c.r01() * 9.0):
		0, 1, 2:
			more["snapped"] = c.r01() < 0.3
			more["pennon"] = c.r01() < 0.35
			more["long"] = c.rrange(1.8, 2.5)
			PoiFine.put(c, "spear", at, PoiFine.stood(yaw, c.rrange(0.05, 0.6)), more)
		3, 4:
			PoiFine.put(c, "sword", at, PoiFine.stood(yaw, c.rrange(0.0, 0.4)), more)      # theme-lint: ok (a form of PoiFine)
		5:
			PoiFine.put(c, "axe", at + Vector3(0, 0.03, 0), PoiFine.stood(yaw, c.rrange(0.5, 1.2)), more)
		6:
			more["solid"] = false
			PoiFine.put(c, "round_shield", at + Vector3(0, 0.04, 0), PoiFine.stood(yaw, c.rrange(-0.12, 0.3)), more)
			if c.r01() < 0.6:
				PoiFine.put(c, "arrow", at + Vector3(0.1, 0.08, 0.05), PoiFine.stood(yaw + 1.0, c.rrange(0.1, 0.6)), {"solid": false})
		7:
			more["solid"] = false
			PoiFine.put(c, "kite_shield", at + Vector3(0, 0.06, 0), PoiFine.stood(yaw, -PI * 0.5 + c.rrange(0.03, 0.2)), more)
		_:
			more["solid"] = false
			PoiFine.put(c, "helm", at + Vector3(0, 0.05, 0), PoiFine.stood(yaw, c.rrange(-1.4, 0.3)), more)      # theme-lint: ok (a form of PoiFine)
	for _a in int(c.r01() * 3.0):                                 # arrows, wherever men stood close
		PoiFine.put(c, "arrow", at + Vector3(c.rrange(-0.7, 0.7), 0.0, c.rrange(-0.7, 0.7)), PoiFine.stood(yaw + c.rrange(-0.3, 0.3), c.rrange(0.3, 0.8)), {"solid": false})


## A cart broken where it stood: the bed on one axle, a wheel off and lying, its load gone or burnt.
static func broken_cart(c: PoiCanvas, x: float, z: float, along_x: bool, burnt := false, wheel_up := true) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := high(c, x, z, 0.8)
	var wood := "char" if burnt else "deadwood"
	for s in range(-10, 11):
		var y := g + 5 + int(float(s) * 0.4)             # tipped on its nose
		for w in range(-5, 6):
			var p := Vector2i(i + s, k + w) if along_x else Vector2i(i + w, k + s)
			if (s % 7 == 3 and absi(w) < 4) or burnt and c.h(p.x, p.y, 3) < 0.25:
				continue
			c.fill(wood, p.x, y, p.y, p.x, y + (3 if absi(w) == 5 else 0), p.y)
	var lo := Vector2i(i - 8, k) if along_x else Vector2i(i, k - 8)
	c.fill(wood, lo.x - 1, c.ground_at(lo.x, lo.y) - 1, lo.y - 1, lo.x + 1, g + 3, lo.y + 1)
	c.fill(wood, i - 1, g - 2, k - 1, i + 1, g + 5, k + 1)
	for e: int in [-1, 1]:
		var wx := i + (0 if along_x else e * 7)
		var wk := k + (e * 7 if along_x else 0)
		if e > 0 and wheel_up:
			wheel(c, Vector3(wx, g + 5, wk), 5.0, along_x, wood)
			c.fill(wood, mini(i, wx), g + 5, mini(k, wk), maxi(i, wx), g + 5, maxi(k, wk))
		else:
			var q := Vector2i(wx + 5, wk + 8)
			var gg := c.ground_at(q.x, q.y)
			if PoiFine.on(c):                                    # it lies where it rolled to
				PoiFine.put(c, "wheel", c.at_m(q.x, gg, q.y) + Vector3(0, 0.08, 0), PoiFine.stood(c.h(q.x, q.y) * TAU, PI * 0.5 - 0.06), {"r": 0.68, "wood": wood, "gone": 3, "metal": "rust", "solid": false})
				continue
			for t in 28:
				var a := float(t) * TAU / 28.0
				c.fill(wood, q.x + int(roundf(cos(a) * 5.0)), gg, q.y + int(roundf(sin(a) * 5.0)), q.x + int(roundf(cos(a) * 5.0)), gg, q.y + int(roundf(sin(a) * 5.0)))
			c.fill(wood, q.x - 4, gg, q.y, q.x + 4, gg, q.y)
			c.fill(wood, q.x, gg, q.y - 4, q.x, gg, q.y + 4)
	c.take(x, z, 1.8, 1.8)


## A wheel standing on its rim: spokes, hub; its plane along X (or along Z).
static func wheel(c: PoiCanvas, at: Vector3, r: float, along_x: bool, role := "timber") -> void:
	if PoiFine.on(c):
		PoiFine.put(c, "wheel", c.at_m(int(at.x), int(at.y), int(at.z)) + Vector3(0, 0.0625, 0), Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5), {"r": (r + 0.5) * PoiCanvas.S, "wood": role})
		return
	for t in int(r * 8.0):
		var a := float(t) * TAU / (r * 8.0)
		var u := int(roundf(cos(a) * r))
		var v := int(roundf(sin(a) * r))
		var p := Vector3i(int(at.x) + u, int(at.y) + v, int(at.z)) if along_x else Vector3i(int(at.x), int(at.y) + v, int(at.z) + u)
		c.fill(role, p.x, p.y, p.z, p.x, p.y, p.z)
	for s in 4:
		var b := float(s) * PI / 4.0
		var d := Vector3(cos(b) * (r - 0.5), sin(b) * (r - 0.5), 0.0) if along_x else Vector3(0.0, sin(b) * (r - 0.5), cos(b) * (r - 0.5))
		line(c, role, at - d + Vector3(0.5, 0.5, 0.5), at + d + Vector3(0.5, 0.5, 0.5), 1)


## A grave of turned earth or of turf, its marker at the head (-Z): a stake with a cross-piece, a stone, or a helm on a stick.
static func grave(c: PoiCanvas, x: float, z: float, fresh: bool, mark := 0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	c.fill("soil" if fresh else "ground", i - 4, g - 2, k - 7, i + 3, g, k + 7)
	c.fill("soil" if fresh else "ground", i - 3, g + 1, k - 6, i + 2, g + 1, k + 6)
	if mark != 1 and PoiFine.on(c):
		PoiFine.put(c, "cross", c.at_m(i, g, k - 8), Basis(Vector3.UP, (c.h(i, k, 43) - 0.5) * 0.5) * Basis(Vector3.BACK, (c.h(i, k, 44) - 0.5) * (0.1 if fresh else 0.4)),
			{"wood": "timber" if fresh else "deadwood", "helm": mark != 0, "metal": "rust", "solid": true})      # theme-lint: ok (a form of PoiFine)
		return
	match mark:
		0:
			c.fill("timber" if fresh else "deadwood", i - 1, g - 2, k - 9, i, g + 9, k - 8)
			c.fill("timber" if fresh else "deadwood", i - 3, g + 6, k - 9, i + 2, g + 7, k - 9)
		1:
			c.fill("stone", i - 3, g - 2, k - 9, i + 2, g + 6, k - 8)
			c.fill("stone", i - 2, g + 7, k - 9, i + 1, g + 7, k - 8)
		_:
			c.fill("timber" if fresh else "deadwood", i, g - 2, k - 9, i, g + 7, k - 9)
			c.fill("rust", i - 1, g + 8, k - 10, i + 1, g + 10, k - 8)


## A dead tree in few strokes, for crows.
static func snag(c: PoiCanvas, x: float, z: float, hv: float) -> void:
	Green.put(c, "snag", x, z, hv)
	c.take(x, z, 0.7, 0.7)


## Of `at` the first where nothing is drawn within `r` metres: bare ground for a spade. The first of them if there is none.
static func bare(c: PoiCanvas, at: Array[Vector2], r := 1.0) -> Vector2:
	for p in at:
		var n := int(r * 8.0)
		var free := absf(p.x) < c.half.x - 0.8 and absf(p.y) < c.half.y - 0.8
		for dk in range(-n, n + 1, 2):
			for di in range(-n, n + 1, 2):
				if free and c.vol.get_column_top(c.vi(p.x) + di, c.vk(p.y) + dk) >= c.ground_at(c.vi(p.x) + di, c.vk(p.y) + dk):
					free = false
		if free:
			return p
	return at[0]


## Turned or stained ground, one voxel thin: whole in its middle, and toward its rim it frays out by patches into the land's own
## cover (no rug, no cut edge).
static func churn(c: PoiCanvas, role: String, x: float, z: float, rx: float, rz: float, ragged := 0.6) -> void:
	for k in range(maxi(c.vk(z - rz * 1.15), PoiCanvas.BORDER), mini(c.vk(z + rz * 1.15), c.sz - PoiCanvas.BORDER)):
		for i in range(maxi(c.vi(x - rx * 1.15), PoiCanvas.BORDER), mini(c.vi(x + rx * 1.15), c.sx - PoiCanvas.BORDER)):
			var d := Vector2((float(i - c.cx) * 0.125 - x) / rx, (float(k - c.cz) * 0.125 - z) / rz).length()
			d += (VoxelVolume.value_noise(float(i) / 9.0, float(k) / 9.0, c.seed_v + 13) - 0.5) * ragged * 0.8
			if not frayed(c, i, k, (d - 0.55) / 0.55):
				continue
			var g := c.ground_at(i, k)
			if c.vol.get_voxel(i, g, k) == 0:
				var painted := c.vol.get_voxel(i, g - 1, k) != 0
				c.fill_id(c.shade(role, i / 12, k / 12), i, g - (1 if painted else 2), k, i, g - (1 if painted else 0), k)


## Is there still earth at a column that lies `out` of the way to the rim (0 and less: the middle; 1: past it)?
static func frayed(c: PoiCanvas, i: int, k: int, out: float) -> bool:
	return out <= 0.0 or VoxelVolume.value_noise(float(i) / 3.5, float(k) / 3.5, c.seed_v + 303) * 0.7 + c.h(i / 2, k / 2, 57) * 0.3 > 0.15 + out * 0.85
