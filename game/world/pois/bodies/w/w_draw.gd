extends RefCounted
## What the bodies of lane W's places are drawn with (docs/cloud/y/BODIES.md has the contract): metre-wise strokes over
## PoiCanvas and the things working places share. Every number is a draw of the canvas (c.rrange, c.rint, c.h).

const METAL := "iron"          # theme-lint: ok (PoiStyle role)
const BRIGHT := "gold"         # theme-lint: ok (PoiStyle role)
const CART := "cart"           # theme-lint: ok (PoiSymbols symbol)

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


## A light of the shade the place's own palette gives `role` (lamp, ember).
static func glow(c: PoiCanvas, at: Vector3, role: String, energy: float, rng: float) -> void:
	var col := c.pal.color_of(c.shade(role, 0))
	c.light(at, col.lerp(Color.WHITE, 0.15), energy, rng)


## Is somebody at work here?
static func alive(c: PoiCanvas) -> bool:
	return c.state in ["occupied", "intact"]


## Was `choice` of its card taken here of late?
static func did(spec: Dictionary, choice: String) -> bool:
	return PoiBody.did(spec, choice)


static func looted(spec: Dictionary) -> bool:
	return PoiBody.marked(spec, "looted")


## The water's height over the floor where worldgen gave the place water; NAN where the body has to bring its own.
static func water(spec: Dictionary) -> float:
	return float(spec.get("water", NAN))


## The way in: a trodden lane from the kind's spot to the front, and steps where the land falls away before it.
static func way(c: PoiCanvas, spec: Dictionary, wide := 1.25) -> void:
	var kind := String(spec["kind"])
	var spot := PoiBody.spot_of(kind)
	var edge := PoiBody.half_of(kind).y
	var fall := maxf(-PoiBody.land_at(spec, spot.x, edge - 0.3), 0.0)
	var run := clampf(fall * 1.1, 1.0, 4.0)
	var from := edge - 0.3 - run
	if from > spot.y - 0.5:
		for k in range(c.vk(spot.y - 0.5), c.vk(from) + 1):
			var w := int((wide + (VoxelVolume.value_noise(float(k) / 6.0, 9.0, c.seed_v) - 0.5) * 0.5) * PoiCanvas.INV)
			for i in range(c.vi(spot.x) - w, c.vi(spot.x) + w + 1):
				if c.vol.get_voxel(i, c.gy, k) == 0:
					c.fill_id(earth(c, "path", i, k), i, c.gy, k, i, c.gy, k)
	PoiBody.steps(c, spec, Vector2(spot.x, from), Vector2(spot.x, edge - 0.3), wide)


## A place to do the card's `choice` at, a place for one of its people, a place for a beast.
static func act(c: PoiCanvas, choice: String, x: float, z: float, yaw := 0.0, y := 0.0) -> void:
	c.hook("act:" + choice, Vector3(x, y, z), yaw)


static func person(c: PoiCanvas, who: String, x: float, z: float, yaw := 0.0, y := 0.0) -> void:
	c.hook("person:" + who, Vector3(x, y, z), yaw)


static func beast(c: PoiCanvas, what: String, x: float, z: float, yaw := 0.0) -> void:
	c.hook("beast:" + what, Vector3(x, 0.0, z), yaw)


## What the country's own bridge or channel measures here, `k` of worldgen's record, held between `lo` and `hi`; `usual` where
## the body brings its own.
static func measure(spec: Dictionary, k: String, usual: float, lo: float, hi: float) -> float:
	return clampf(float((spec.get("extras", {}) as Dictionary).get(k, usual)), lo, hi)


## Standing water over a rectangle with a wandering shore on its `+z` side, for a place whose ground has none.
static func pond(c: PoiCanvas, x0: float, z0: float, x1: float, z1: float, shore := 0.8) -> void:
	for i in range(c.vi(x0), c.vi(x1)):
		var e := z1 + (VoxelVolume.value_noise(float(i) / 14.0, 3.0, c.seed_v + 41) - 0.5) * shore * 2.0
		for k in range(c.vk(z0), c.vk(e)):
			if c.vol.get_voxel(i, c.gy - 1, k) == 0:
				c.fill_id(earth(c, "water", i, k), i, 1, k, i, c.gy - 1, k)


## A box in metres; `how`: fill (one shade), bands (planks, logs), courses (masonry).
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


## A beam between two points in metres, `t` voxels thick.
static func rod(c: PoiCanvas, role: String, a: Vector3, b: Vector3, t := 1) -> void:
	var d := (b - a).abs()
	var slant := int(d.x > 0.1) + int(d.y > 0.1) + int(d.z > 0.1) > 1       # a thin slanting line would hang together by its corners only
	c.beam(role, Vector3(c.vi(a.x), c.vy(a.y), c.vk(a.z)), Vector3(c.vi(b.x), c.vy(b.y), c.vk(b.z)), maxi(t, 2) if slant else t)


## A heap: a flattened cone with a rough skin.
static func heap(c: PoiCanvas, role: String, x: float, z: float, r: float, hv: float, y := 0.0) -> void:
	c.cone(role, c.vi(x), c.vk(z), c.vy(y), maxi(c.vn(hv), 1), r * PoiCanvas.INV, 0.8)
	for q in 4:
		var a := c.rrange(0.0, TAU)
		c.blob(role, Vector3(c.vi(x) + cos(a) * r * 6.0, c.vy(y), c.vk(z) + sin(a) * r * 6.0), Vector3(2.5, 1.6, 2.5), 0.4, true)


## A battered drum, round or square, in bands of one shade: a tower's foot without a mesh of crumbs.
static func drum(c: PoiCanvas, role: String, ci: int, ck: int, y0: int, hv: int, r0: float, r1: float, sides := 0, band := 6) -> void:
	var t := 0
	while t < hv:
		var e := mini(t + band - 1, hv - 1)
		var r := lerpf(r0, r1, float(t) / float(hv))
		var id_v := c.shade(role, ci, t / band, ck)
		for dk in range(-int(r), int(r) + 1):
			var w := int(r) if sides == 4 else int(sqrt(maxf(r * r - float(dk * dk), 0.0)))
			c.fill_id(id_v, ci - w, y0 + t, ck + dk, ci + w, y0 + e, ck + dk)
		t += band


## The opening of an arch in a wall that lies along X (across Z when `along_z`), `w` wide, `hv` to its crown.
static func arch(c: PoiCanvas, x: float, z0: float, z1: float, w: float, hv: float, y := 0.0, along_z := false, pointed := false) -> void:
	var hw := c.vn(w * 0.5)
	var rise := int(float(hw) * (1.35 if pointed else 1.0))
	var spring := maxi(c.vn(hv) - rise, 4)
	for d in range(-hw, hw):
		var u := (absf(float(d) + 0.5)) / float(hw)
		var t := spring + int(float(rise) * (1.0 - pow(u, 1.5) if pointed else sqrt(maxf(1.0 - u * u, 0.0))))
		if along_z:
			c.clear(c.vi(z0), c.vy(y), c.vk(x) + d, c.vi(z1) - 1, c.vy(y) + t - 1, c.vk(x) + d)
		else:
			c.clear(c.vi(x) + d, c.vy(y), c.vk(z0), c.vi(x) + d, c.vy(y) + t - 1, c.vk(z1) - 1)


## Two uprights and a rail to tie a beast to, with a trough beside it.
static func hitch(c: PoiCanvas, x: float, z: float, ln: float, along_x := true) -> void:
	var a := Vector3(x - ln * 0.5, 0.0, z) if along_x else Vector3(x, 0.0, z - ln * 0.5)
	var b := Vector3(x + ln * 0.5, 0.0, z) if along_x else Vector3(x, 0.0, z + ln * 0.5)
	for p: Vector3 in [a, b]:
		rod(c, "timber", p, p + Vector3(0.0, 1.1, 0.0), 1)
	rod(c, "timber", a + Vector3(0.0, 1.0, 0.0), b + Vector3(0.0, 1.0, 0.0), 1)


static func trough(c: PoiCanvas, x: float, z: float, ln: float, along_x := true, role := "stone", with := "water") -> void:
	var hx := ln * 0.5 if along_x else 0.375
	var hz := 0.375 if along_x else ln * 0.5
	box(c, role, x - hx, 0.0, z - hz, x + hx, 0.625, z + hz)
	cut(c, x - hx + 0.125, 0.25, z - hz + 0.125, x + hx - 0.125, 0.625, z + hz - 0.125)
	if with != "":
		box(c, with, x - hx + 0.125, 0.25, z - hz + 0.125, x + hx - 0.125, 0.5, z + hz - 0.125)
	c.take(x, z, hx + 0.2, hz + 0.2)


## A wheelbarrow, or a hand sledge without its wheel, loaded with `load` ("" empty).
static func barrow(c: PoiCanvas, x: float, z: float, load := "") -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y := c.ground_at(i, k)
	c.disc("plank", i + 5, k, 2.0, y, y, 1)
	c.fill("timber", i + 4, y, k, i + 5, y + 2, k)
	c.fill("timber", i - 4, y, k - 2, i - 4, y + 2, k - 2)
	c.fill("timber", i - 4, y, k + 2, i - 4, y + 2, k + 2)
	c.fill("plank", i - 4, y + 3, k - 2, i + 3, y + 3, k + 2)
	for s: int in [-3, 3]:
		c.fill("plank", i - 4, y + 3, k + s, i + 3, y + 5, k + s)
		c.fill("timber", i - 9, y + 4, k + s, i - 4, y + 4, k + s)
	if load != "":
		c.blob(load, Vector3(i, y + 5, k), Vector3(4.0, 2.4, 2.8), 0.3, true)
	c.take(x, z, 1.1, 0.6)


## A tool left leaning or standing: a long handle and a head.
static func tool(c: PoiCanvas, x: float, z: float, head := METAL, hv := 1.5, y := 0.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.vy(y)
	c.fill("timber", i, y0, k, i, y0 + c.vn(hv), k)
	c.fill(head, i - 1, y0, k, i + 1, y0 + 1, k)


## A lamp on a post, lit at a place where somebody lives.
static func lamp_post(c: PoiCanvas, x: float, z: float, hv := 2.25) -> void:
	rod(c, "timber", Vector3(x, 0.0, z), Vector3(x, hv, z), 1)
	var i := c.vi(x)
	var k := c.vk(z)
	var t := c.vy(hv)
	c.fill("timber", i, t, k, i + 3, t, k)
	c.fill(METAL, i + 2, t - 3, k - 1, i + 4, t - 1, k + 1)
	c.fill("lamp" if alive(c) else "dark", i + 3, t - 2, k - 1, i + 3, t - 2, k + 1)
	c.fill(METAL, i + 3, t - 1, k, i + 3, t, k)
	if alive(c):
		glow(c, c.at_m(i + 3, t - 2, k), "lamp", 1.3, 8.0)


## A wattle panel: stakes and woven withies, from a to b (m, ground), `hv` high, standing at height `y`.
static func wattle(c: PoiCanvas, a: Vector2, b: Vector2, hv: float, y := 0.0, foot := 0.0) -> void:
	var n := maxi(int(a.distance_to(b) * PoiCanvas.INV), 1)
	for s in n + 1:
		var p := a.lerp(b, float(s) / float(n))
		var i := c.vi(p.x)
		var k := c.vk(p.y)
		var top := c.vy(y + hv)
		if s % 6 == 0:
			c.fill("timber", i, c.vy(y - foot), k, i, top + 1 + int(c.h(s, 5) * 3.0), k)
			continue
		var gone := c.state == "ruined" and VoxelVolume.value_noise(float(s) / 7.0, 3.0, c.seed_v) > 0.45
		for t in range(c.vy(y - foot), top if not gone else c.vy(y - foot) + 2):
			if (t + s / 6) % 2 == 0 or c.h(s, t) < 0.75:
				c.fill("deadwood" if (t + s / 6) % 2 == 0 else "timber", i, t, k, i, t, k)


## The shade of `role` at a column of ground: patches that run into each other, neither a grid nor single grains.
static func earth(c: PoiCanvas, role: String, i: int, k: int) -> int:
	var ids := c.ids(role)
	return ids[clampi(int((VoxelVolume.value_noise(float(i) / 11.0, float(k) / 11.0, c.seed_v + 57) - 0.2) / 0.6 * float(ids.size())), 0, ids.size() - 1)]


## A flat spread of one role over uneven edges, a voxel thick on the ground (level with it the two would flicker): trodden ground, crust, mud.
static func patch(c: PoiCanvas, role: String, x: float, z: float, rx: float, rz: float, y := 0.0) -> void:
	var yy := c.vy(y)
	for k in range(c.vk(z - rz), c.vk(z + rz) + 1):
		for i in range(c.vi(x - rx), c.vi(x + rx) + 1):
			var p := c.at_m(i, yy, k)
			var d := Vector2((p.x - x) / rx, (p.z - z) / rz).length()
			if d + (VoxelVolume.value_noise(float(i) / 6.0, float(k) / 6.0, c.seed_v + 13) - 0.5) * 0.5 < 0.9:
				c.fill_id(earth(c, role, i, k), i, yy, k, i, yy, k)


## A humped bridge of stone over a brook of its own, along Z through the middle: where the country gave the place no bridge.
static func hump(c: PoiCanvas, lane: float, span: float, rise: float, x_half: float) -> void:
	pond(c, -x_half + 0.4, -span * 0.55, x_half - 0.4, span * 0.55, 0.3)
	var long := span + 1.25
	var i0 := c.vi(-lane - 0.5)
	var i1 := c.vi(lane + 0.5) - 1
	for k in range(c.vk(-long), c.vk(long)):
		var z := (float(k - c.cz) + 0.5) * PoiCanvas.S
		var top := c.gy + int(roundf(rise * (1.0 - pow(z / long, 2.0)) * PoiCanvas.INV)) - 1
		if top < c.gy:
			continue
		var u := absf(z) / (span * 0.55)
		var under := c.gy - 1 if u >= 1.0 else mini(c.gy + int(sqrt(1.0 - u * u) * (rise - 0.45) * PoiCanvas.INV), top - 2)
		c.courses("stone", i0, maxi(under, c.gy - 1), k, i1, top, k)
		c.fill("path", i0 + 4, top, k, i1 - 4, top, k)
		for i: int in [i0, i1]:
			c.fill("stone2" if (k / 5) % 2 == 0 else "stone", i, top + 1, k, i + (2 if i == i0 else -2), top + 5, k)
	c.take(0.0, 0.0, lane + 0.6, long)


## The body turned half about (what was drawn towards the water now looks to the road): voxels, hooks, lamps and claims.
static func turn_about(c: PoiCanvas) -> void:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var out := PackedByteArray()
	for y in c.sy:
		var one := data.slice(y * lay, (y + 1) * lay)
		one.reverse()
		out.append_array(one)
	c.vol.set_data(out)
	var stand := c.stand.duplicate()
	stand.reverse()
	c.stand = stand
	for list: Array in [c.hooks, c.lights, c.flames]:
		for h: Dictionary in list:
			var p: Vector3 = h["pos"]
			h["pos"] = Vector3(-p.x, p.y, -p.z)
			if h.has("yaw"):
				h["yaw"] = float(h["yaw"]) + PI
	for st: Dictionary in c.structs:
		var a := Vector2i(c.sx - 1 - int(st["i1"]), c.sz - 1 - int(st["k1"]))
		var b := Vector2i(c.sx - 1 - int(st["i0"]), c.sz - 1 - int(st["k0"]))
		st["i0"] = a.x
		st["k0"] = a.y
		st["i1"] = b.x
		st["k1"] = b.y
	for q in c.taken.size():
		var r: Rect2 = c.taken[q]
		c.taken[q] = Rect2(-r.end, r.size)
