extends RefCounted
## What the places of water and faith share (hot_spring, fairy_ring, wayshrine, ice_shrine, wishing_well, waterfall_grotto):
## ground heaped from a height function and blocky crags, a few more roles read from the palettes of the lands, water as a part
## that is waded through, a thing drawn apart and set down turned or mirrored, what stands about a place, a thorn tree, cloths, candles. Worker-safe: spec and data only.

const S := PoiCanvas.S
const NONE := -99.0
const WAIN := "cart"                    # theme-lint: ok (the name of a symbol of PoiSymbols)


static func u(spec: Dictionary, n: int, salt := 29) -> float:
	return VoxelVolume.hash3(int(spec["seed"]) * 13 + 7, n * 31 + 3, salt)


static func pick(spec: Dictionary, n: int, of: Array) -> Variant:
	return of[mini(int(u(spec, n) * of.size()), of.size() - 1)]


## One more role for this canvas: the group of this name in the place's own land, else in the land `from` (data/biomes), so
## that ice, sinter and pale caps are the lands' own shades.
static func role(c: PoiCanvas, name: String, group: String, from := "", glow := false, surface := -1) -> void:
	var own := PoiStyle.biome_json(String(c.style.get("biome", "")))
	var hx := PoiStyle.group_hexes(group, own)
	if hx.is_empty() and from != "":
		hx = PoiStyle.group_hexes(group, PoiStyle.biome_json(from))
	if hx.is_empty():
		c.roles[name] = &"stone"
		return
	var g := StringName("w_" + name)
	c.pal.register_group(g, hx.slice(0, 3), 0.0, glow, surface)
	c.roles[name] = g
	c.pal.apply_to(c.vol)


## The metals by what they do here: `metal` holds and hangs, `gleam` shines, `small` is small change.
static func metals(c: PoiCanvas) -> void:
	c.roles["metal"] = c.g("iron")  # theme-lint: ok (the name of a shade role of _style.json)
	c.roles["gleam"] = c.g("gold")  # theme-lint: ok (the name of a shade role of _style.json)
	role(c, "small", "terracotta")


## The first free layer of the land at a column.
static func land(c: PoiCanvas, spec: Dictionary, i: int, k: int) -> int:
	return c.gy + int(roundf(PoiBody.land_at(spec, float(i - c.cx) * S, float(k - c.cz) * S) * PoiCanvas.INV))


## Metres over the floor of the first free layer on what is drawn at (x, z) (the land where nothing is).
static func foot(c: PoiCanvas, spec: Dictionary, x: float, z: float) -> float:
	var i := c.vi(x)
	var k := c.vk(z)
	return float(maxi(c.vol.get_column_top(i, k) + 1, land(c, spec, i, k)) - c.gy) * S


## Heaps ground: `top(x, z)` is how high it stands there in metres over the floor (NONE: nothing), `skin(i, k, y)` the role of its top
## layer, `core` what is under it, in beds. What lies under the land is not drawn; all goes down into the land.
static func heap(c: PoiCanvas, spec: Dictionary, half: Vector2, top: Callable, skin: Callable, core := "rubble", bed := 3) -> void:
	for k in range(c.vk(-half.y), c.vk(half.y) + 1):
		for i in range(c.vi(-half.x), c.vi(half.x) + 1):
			var t: float = top.call(float(i - c.cx) * S, float(k - c.cz) * S)
			if t <= NONE:
				continue
			var y := c.gy + int(roundf(t * PoiCanvas.INV)) - 1
			var l := land(c, spec, i, k)
			if y < l:
				continue
			var from := maxi(mini(l, c.gy) - 6, 1)
			var yy := from
			while yy < y:
				var ye := mini(yy - posmod(yy, bed) + bed - 1, y - 1)
				c.fill_id(c.shade(core, (i + yy / bed * 2) / 6, yy / bed, k / 6), i, yy, k, i, ye, k)
				yy = ye + 1
			var r: String = skin.call(i, k, y)
			c.fill_id(c.shade(r, i / 4, k / 4, y / 2), i, y, k, i, y, k)


## Rock breaks in blocks: the middle of the block (x, z) lies in, `cell` metres wide, and a number 0..1 of its own (z of the result).
static func block(seed_v: int, x: float, z: float, cell: float) -> Vector3:
	var a := int(floorf(x / cell))
	var b := int(floorf(z / cell))
	var best := INF
	var out := Vector3.ZERO
	for q in range(-1, 2):
		for p in range(-1, 2):
			var m := Vector2((float(a + p) + 0.15 + 0.7 * VoxelVolume.hash3(a + p, b + q, seed_v + 1)) * cell, (float(b + q) + 0.15 + 0.7 * VoxelVolume.hash3(a + p, b + q, seed_v + 2)) * cell)
			var d := absf(m.x - x) + absf(m.y - z)
			if d < best:
				best = d
				out = Vector3(m.x, m.y, VoxelVolume.hash3(a + p, b + q, seed_v + 3))
	return out


## 0..1, smooth over `wide` metres.
static func noise(seed_v: int, x: float, z: float, wide: float) -> float:
	return VoxelVolume.value_noise((x + 50.0) / wide, (z + 50.0) / wide, seed_v)


## A cloth over a rail along X or Z between two posts; `n` cloths. Metres.
static func rail(c: PoiCanvas, spec: Dictionary, a: Vector2, b: Vector2, cloths: Array, high := 1.25) -> void:
	var top := 0
	for e: Vector2 in [a, b]:
		top = maxi(top, maxi(c.vol.get_column_top(c.vi(e.x), c.vk(e.y)) + 1, land(c, spec, c.vi(e.x), c.vk(e.y))) + c.vn(high))
	for e: Vector2 in [a, b]:
		c.fill("timber", c.vi(e.x), mini(land(c, spec, c.vi(e.x), c.vk(e.y)), c.gy) - 2, c.vk(e.y), c.vi(e.x), top + 1, c.vk(e.y))
	c.beam("timber", Vector3(c.vi(a.x), top, c.vk(a.y)), Vector3(c.vi(b.x), top, c.vk(b.y)), 1)
	var d := (b - a).normalized()
	var sd := Vector2(-d.y, d.x)
	for q in cloths.size():
		var m := a.lerp(b, (float(q) + 0.7) / (float(cloths.size()) + 0.4))
		var long := 4 + int(c.h(q, 61) * 3.0)
		for w in range(-2, 2):
			var p := m + d * float(w) * S
			for s: int in [-1, 1]:
				var o := p + sd * float(s) * S
				c.fill(String(cloths[q]), c.vi(o.x), top - long + (2 if s > 0 else 0), c.vk(o.y), c.vi(o.x), top, c.vk(o.y))
			c.fill(String(cloths[q]), c.vi(p.x), top + 1, c.vk(p.y), c.vi(p.x), top + 1, c.vk(p.y))


## A disc of one shade (`id_v`), layers y0 to y1.
static func disc(c: PoiCanvas, id_v: int, ci: int, ck: int, r: float, y0: int, y1: int) -> void:
	var ri := int(floorf(r))
	for dk in range(-ri, ri + 1):
		var w := int(floorf(sqrt(maxf(r * r - float(dk * dk), 0.0))))
		c.fill_id(id_v, ci - w, y0, ck + dk, ci + w, y1, ck + dk)


## Flecks of `r` on whatever is uppermost within a box of metres and above `y_m`: blossom on a tree, petals, fallen leaves.
static func fleck(c: PoiCanvas, r: String, a: Vector2, b: Vector2, y_m: float, share: float) -> void:
	for k in range(c.vk(a.y), c.vk(b.y) + 1):
		for i in range(c.vi(a.x), c.vi(b.x) + 1):
			if c.h(i, k, 57) < share * 2.0 * VoxelVolume.value_noise(float(i) / 5.0, float(k) / 5.0, c.seed_v + 58):
				var t := c.vol.get_column_top(i, k)
				if t >= c.vy(y_m) and t < c.sy - 3:
					c.fill(r, i, t, k, i, t, k)


## A candle: wax and a flame; lit, or burnt down.
static func candle(c: PoiCanvas, i: int, k: int, y: int, high: int, lit: bool) -> void:
	c.fill("bone", i, y, k, i, y + high - 1, k)
	c.fill("lamp" if lit else "char", i, y + high, k, i, y + high, k)


## A gnarled thorn: a leaning trunk, crooked boughs, flat pads of leaf. `at` metres, `high` metres; returns the bough ends (voxels).
static func thorn(c: PoiCanvas, spec: Dictionary, at: Vector2, high: float, lean: Vector2, leaf := "leaf", bare := false, on := -1) -> Array[Vector3]:
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	var y0 := maxi(c.vol.get_column_top(i, k), land(c, spec, i, k) - 1) if on < 0 else on - 1
	var hv := high * PoiCanvas.INV
	var p0 := Vector3(i, y0 - 3, k)
	var p1 := p0 + Vector3(lean.x * hv * 0.12, hv * 0.3, lean.y * hv * 0.12)
	var p2 := p1 + Vector3(lean.x * hv * 0.3 + lean.y * hv * 0.08, hv * 0.24, lean.y * hv * 0.3 - lean.x * hv * 0.08)
	c.taper("bark", p0, p1, 2.6 + high * 0.35, 1.8 + high * 0.15)
	c.taper("bark", p1, p2, 1.8 + high * 0.15, 1.6)
	for q in 5:                                                                            # roots
		var a := TAU * (float(q) + c.h(q, 3)) / 5.0
		c.taper("bark", p0 + Vector3(0, 4, 0), p0 + Vector3(cos(a), 0, sin(a)) * (5.0 + high) + Vector3(0, 1, 0), 1.8, 0.8)
	var ends: Array[Vector3] = []
	var n := 6 + int(c.h(5, 5) * 3.0)
	for q in n:
		var a := TAU * (float(q) + 0.5 * c.h(q, 7)) / float(n)
		var from := p1.lerp(p2, 0.35 + 0.65 * float(q) / float(n))
		var r := hv * (0.24 + 0.16 * c.h(q, 9))
		var e := from + Vector3(cos(a) * r + lean.x * r * 0.7, hv * (0.12 + 0.2 * c.h(q, 11)), sin(a) * r + lean.y * r * 0.7)
		var mid := from.lerp(e, 0.5) + Vector3(0, hv * 0.05 * (c.h(q, 13) - 0.3), 0)
		c.taper("bark", from, mid, 1.5, 1.1)
		c.taper("bark", mid, e, 1.1, 0.7)
		ends.append(e)
	if not bare:
		for q in ends.size():
			var w := hv * (0.15 + 0.07 * c.h(q, 15))
			c.blob(leaf, ends[q] + Vector3(0, 1, 0), Vector3(w * 1.25, w * 0.5, w * 1.1), 0.35, true)
		c.blob(leaf, p2 + Vector3(lean.x * hv * 0.1, hv * 0.3, lean.y * hv * 0.1), Vector3(hv * 0.24, hv * 0.12, hv * 0.22), 0.35, true)
		c.beam("bark", p2, p2 + Vector3(lean.x * hv * 0.1, hv * 0.3, lean.y * hv * 0.1), 1)
	return ends


## Ribbons tied to a tree's boughs, hanging.
static func ribbons(c: PoiCanvas, ends: Array[Vector3], roles: Array, n: int) -> void:
	for q in n:
		var e: Vector3 = ends[q % ends.size()]
		var i := int(e.x) + int(c.h(q, 21) * 5.0) - 2
		var k := int(e.z) + int(c.h(q, 23) * 5.0) - 2
		var y := int(e.y)
		while y > c.gy and c.vol.get_voxel(i, y, k) == 0 and y > int(e.y) - 6:
			y -= 1
		if c.vol.get_voxel(i, y, k) == 0:
			continue
		while y > c.gy and c.vol.get_voxel(i, y - 1, k) != 0:
			y -= 1
		var low := maxi(y - 3 - int(c.h(q, 25) * 4.0), c.gy + 18)                                # over a man's head
		if low < y:
			c.fill(String(roles[q % roles.size()]), i, low, k, i, y - 1, k)


## A tuft of grass or fern: a few blades.
static func tuft(c: PoiCanvas, spec: Dictionary, x: float, z: float, r := "tuft", high := 3) -> void:
	if r == "tuft" and not c.roles.has("tuft"):
		role(c, "tuft", "tuft")
	var i := c.vi(x)
	var k := c.vk(z)
	for q in 5:
		var a := i + int(c.h(i, k, q) * 5.0) - 2
		var b := k + int(c.h(k, i, q + 9) * 5.0) - 2
		var y := maxi(c.vol.get_column_top(a, b) + 1, land(c, spec, a, b))
		c.fill(r, a, y - 1, b, a, y + int(c.h(a, b, q) * float(high)), b)


## A loose stone sunk a third into what is there. Metres.
static func boulder(c: PoiCanvas, spec: Dictionary, x: float, z: float, r: float, role_n := "rubble", on := NONE) -> void:
	var y := foot(c, spec, x, z) if on == NONE else on
	var n := c.vn(r)
	for dk in range(-n, n + 1):
		for di in range(-n, n + 1):
			var b := block(c.seed_v + int(x * 9.0), float(di) * S, float(dk) * S, r * 0.75)
			var d := Vector2(b.x, b.y).length() / r
			var here := Vector2(di, dk).length() * S / r
			if d > 1.0 or here > 1.0:
				continue
			var t := y + r * (0.95 * sqrt(1.0 - d * d * 0.8) + 0.3 * (b.z - 0.5))
			var i := c.vi(x) + di
			var k := c.vk(z) + dk
			c.fill_id(c.shade(role_n, int(b.x * 20.0), int(b.y * 20.0)), i, maxi(mini(land(c, spec, i, k), c.gy) - 4, 1), k, i, c.vy(t) - 1, k)


## A carved or a real saint, `hv` voxels tall, its face to +Z: a robe to the ground, sleeves, hands folded at the breast, a hood.
static func saint(c: PoiCanvas, i: int, k: int, y: int, hv: int, robe: String, skin: String, hood: String) -> void:
	var f := float(hv)
	for t in hv:
		var u01 := (float(t) + 0.5) / f
		var rx := 0.17 - 0.05 * u01 if u01 < 0.55 else 0.15                                  # skirt, then shoulders
		if u01 > 0.76:
			rx = 0.075 if u01 < 0.8 else 0.1
		var rz := rx * 0.72
		var w := maxi(int(roundf(rx * f)), 1)
		var d := maxi(int(roundf(rz * f)), 1)
		for dk in range(-d, d + 1):
			var ww := int(roundf(float(w) * sqrt(maxf(1.0 - pow(float(dk) / (float(d) + 0.5), 2.0), 0.0))))
			c.fill_id(c.shade(hood if u01 > 0.76 else robe, 1, 0), i - ww, y + t, k + dk, i + ww, y + t, k + dk)
		if u01 > 0.8 and u01 < 0.96:                                                        # the face in its hood
			var fw := w if hv < 15 else maxi(w - 1, 0)
			c.fill(skin, i - fw, y + t, k + d, i + fw, y + t, k + d)
	var hy := y + int(f * 0.56)
	var wd := maxi(int(roundf(0.15 * f)), 1)
	var dd := maxi(int(roundf(0.11 * f)), 1)
	c.fill(robe, i - wd, hy, k + dd, i + wd, hy + maxi(hv / 16, 0), k + dd + 1)                 # sleeves
	if hv > 15:                                                                              # a mantle's edges down the front, eyes shut
		for s: int in [-1, 1]:
			c.fill(hood, i + s * wd, y + 2, k + dd, i + s * wd, y + int(f * 0.76), k + dd)
			c.fill("stain", i + s, y + int(f * 0.88), k + maxi(int(roundf(0.072 * f)), 1), i + s, y + int(f * 0.88), k + maxi(int(roundf(0.072 * f)), 1))
	c.fill(skin, i - maxi(hv / 16, 0), hy + 1, k + dd + 1, i + maxi(hv / 16, 0), hy + 1 + maxi(hv / 8, 1), k + dd + 1)   # hands folded, fingers up


## The prayers of others: ribbons knotted along a line between two points (voxels).
static func knots(c: PoiCanvas, a: Vector3, b: Vector3, roles: Array, n: int) -> void:
	line(c, "rope", a, b)
	for q in n:
		var p := a.lerp(b, (float(q) + 0.5) / float(n))
		c.fill(String(roles[q % roles.size()]), int(p.x), int(p.y) - 2 - int(c.h(q, 91) * 3.0), int(p.z), int(p.x), int(p.y) - 1, int(p.z))


## A line whose voxels all touch by a face (a beam's touch by edges, and what hangs by an edge is swept away).
static func line(c: PoiCanvas, r: String, a: Vector3, b: Vector3) -> void:
	var id_v := c.shade(r, int(a.x), int(b.x))
	var n := int(a.distance_to(b) * 2.0) + 1
	var o := Vector3i(a)
	for s in n + 1:
		var q := Vector3i(a.lerp(b, float(s) / float(n)))
		c.fill_id(id_v, o.x, o.y, o.z, q.x, o.y, o.z)
		c.fill_id(id_v, q.x, o.y, o.z, q.x, q.y, o.z)
		c.fill_id(id_v, q.x, q.y, o.z, q.x, q.y, q.z)
		o = q


## A slab to sit on, on two stones, mossed at its ends, leaves on it until somebody has sat there (`rested`). `at` metres; it looks to `to`.
static func seat(c: PoiCanvas, spec: Dictionary, at: Vector2, to: Vector2, rested: bool) -> void:
	role(c, "litter", "leafdrift", "witchwood")
	var d := (to - at).normalized()
	var sd := Vector2(-d.y, d.x)
	var y := c.vy(foot(c, spec, at.x, at.y))
	for w in range(-14, 15):
		for v in range(-5, 6):
			var o := at + (sd * float(w) + d * float(v)) * S * 0.5
			var i := c.vi(o.x)
			var k := c.vk(o.y)
			if absi(w) > 8:
				c.fill_id(c.shade("stone", signi(w), 2, 3), i, maxi(mini(land(c, spec, i, k), c.gy) - 3, 1), k, i, y + 2, k)
			c.fill_id(c.shade("stone", 7, 7, 7), i, y + 3, k, i, y + 3, k)
			if absi(w) > 10 and c.h(i, k, 3) < 0.7:
				c.fill("moss", i, y + 4, k, i, y + 4, k)
			elif not rested and c.h(i, k, 5) < 0.28:
				c.fill("litter", i, y + 4, k, i, y + 4, k)
	var f := at + d * 0.8
	c.hook("act:rest", Vector3(f.x, foot(c, spec, f.x, f.y), f.y), atan2(d.x, d.y))


## Wet feet: dark marks on whatever is walked on, from `a` to `b` (metres).
static func wet_feet(c: PoiCanvas, a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 0.38)
	var d := (b - a).normalized()
	for s in n + 1:
		var o := a + d * float(s) * 0.38 + Vector2(-d.y, d.x) * (0.13 if s % 2 == 0 else -0.13)
		for t in 2:
			var i := c.vi(o.x + d.x * float(t) * S)
			var k := c.vk(o.y + d.y * float(t) * S)
			var top := c.vol.get_column_top(i, k)
			if top >= c.gy - 1:
				c.fill("stain", i, top, k, i, top, k)


# ------------------------------------------------------------------ two builds are two places

## How rich the land is: 0 poor (nobody can spare a copper), 1 as most are, 2 rich.
static func wealth(spec: Dictionary) -> int:
	var w := float((spec["facts"] as Dictionary).get("prosperity", 1.0))
	return 0 if w < 0.35 else (2 if w >= 1.4 else 1)


## Is it far gone: by its state, or by its years where nobody has the means?
static func fallen(spec: Dictionary) -> bool:
	return String(spec["state"]) in ["ruined", "abandoned"] or float(spec["wear"]) > (0.55 if wealth(spec) == 0 else 0.8)


## The same spec on flat ground: for what is drawn apart (`apart`).
static func flat(spec: Dictionary) -> Dictionary:
	var out := spec.duplicate()
	out["relief"] = PackedFloat32Array()
	return out


## A canvas of its own for the heart of a place, to be set down by `stamp`.
static func apart(c: PoiCanvas, half: Vector2, high: float) -> PoiCanvas:
	var sub := PoiCanvas.new(c.style, half, high, 1.0, c.seed_v, c.state, c.gore)
	sub.coursed = c.coursed
	sub.traits = c.traits
	return sub


## (x, z) of a thing drawn apart, as it lies when mirrored and turned by quarters.
static func laid(p: Vector2, at: Vector2, quarter: int, mirror: bool) -> Vector2:
	var q := Vector2(-p.x if mirror else p.x, p.y)
	for t in posmod(quarter, 4):
		q = Vector2(q.y, -q.x)
	return q + at


## Sets down what was drawn apart: its middle at `at` (metres), mirrored, turned by quarters (1: its front to +X); hooks, lamps and walls with it.
static func stamp(c: PoiCanvas, sub: PoiCanvas, at: Vector2, quarter: int, mirror: bool) -> void:
	c.pal.apply_to(c.vol)
	var ai := c.vi(at.x)
	var ak := c.vk(at.y)
	var dy := c.gy - sub.gy
	var q := posmod(quarter, 4)
	for k in range(PoiCanvas.BORDER, sub.sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, sub.sx - PoiCanvas.BORDER):
			var top := sub.vol.get_column_top(i, k)
			if top < 0:
				continue
			var d := Vector2i(sub.cx - i if mirror else i - sub.cx, k - sub.cz)
			for t in q:
				d = Vector2i(d.y, -d.x)
			var y := maxi(0, -dy)
			while y <= top:
				var v := sub.vol.get_voxel(i, y, k)
				var ye := y
				while ye < top and sub.vol.get_voxel(i, ye + 1, k) == v:
					ye += 1
				if v != 0:
					c.fill_id(v, ai + d.x, y + dy, ak + d.y, ai + d.x, ye + dy, ak + d.y)
				y = ye + 1
	for h: Dictionary in sub.hooks:
		var p: Vector3 = h["pos"]
		var o := laid(Vector2(p.x, p.z), at, q, mirror)
		c.hook(String(h["kind"]), Vector3(o.x, p.y, o.y), wrapf(float(h["yaw"]) * (-1.0 if mirror else 1.0) + PI * 0.5 * float(q), -PI, PI))
	for l: Dictionary in sub.lights:
		var p2: Vector3 = l["pos"]
		var o2 := laid(Vector2(p2.x, p2.z), at, q, mirror)
		c.light(Vector3(o2.x, p2.y, o2.y), l["color"], float(l["energy"]), float(l["range"]))
	for s: Dictionary in sub.structs:
		var a := laid(Vector2(float(int(s["i0"]) - sub.cx), float(int(s["k0"]) - sub.cz)) * S, at, q, mirror)
		var b := laid(Vector2(float(int(s["i1"]) - sub.cx), float(int(s["k1"]) - sub.cz)) * S, at, q, mirror)
		c.add_struct(c.vi(a.x), c.vk(a.y), c.vi(b.x), c.vk(b.y), int(s["y0"]) + dy, int(s["y1"]) + dy, float(s["ruin"]))


## One upper corner of a thing has come down and lies at its foot. `r` metres, `y_m` how high the break begins.
static func breach(c: PoiCanvas, at: Vector2, y_m: float, r: float, role_n := "stone") -> void:
	c.vol.fill_blob(Vector3(c.vi(at.x), c.vy(y_m + r * 0.7), c.vk(at.y)), Vector3(r, r, r) * PoiCanvas.INV, PackedInt32Array([0]), 0.35, c.seed_v, false)
	for q in 5:
		var i := c.vi(at.x * 1.25 + (c.h(q, 201) - 0.5) * 1.3)
		var k := c.vk(at.y * 1.1 + (c.h(q, 203) - 0.5) * 1.3)
		if c.vol.get_column_top(i, k) < c.gy + 2:
			c.fill(role_n, i, c.gy - 1, k, i + 1 + q % 3, c.gy, k + 1 + q % 2)


## The ways that must stay open: from the visitor's spot to every act and person. Each [from, to].
static func lanes(c: PoiCanvas, kind: String) -> Array:
	var spot := PoiBody.spot_of(kind)
	var out: Array = [[spot, Vector2(spot.x, PoiBody.half_of(kind).y + 1.0)]]
	for h: Dictionary in c.hooks:
		var hk := String(h["kind"])
		if hk.begins_with("act:") or hk.begins_with("person:") or hk in ["way", "inside"]:
			var p: Vector3 = h["pos"]
			out.append([spot, Vector2(p.x, p.z)])
	return out


## How far (x, z) is from the nearest of these ways.
static func off_lanes(o: Vector2, ways: Array) -> float:
	var d := INF
	for w: Array in ways:
		d = minf(d, Geometry2D.get_closest_point_to_segment(o, w[0], w[1]).distance_to(o))
	return d


## Nothing soft grows where feet go: grass, flowers, fallen leaves and roots are gone from the ways to the acts. Last of all.
static func tread(c: PoiCanvas, kind: String) -> void:
	var soft := {}
	for r: String in ["tuft", "bloom", "accent", "litter", "leaf", "fern", "bark", "may", "rank"]:
		if c.roles.has(r):
			for v: int in c.ids(r):
				soft[v] = true
	for w: Array in lanes(c, kind):
		var a: Vector2 = w[0]
		var e: Vector2 = w[1]
		for k in range(c.vk(minf(a.y, e.y) - 0.45), c.vk(maxf(a.y, e.y) + 0.45) + 1):
			for i in range(c.vi(minf(a.x, e.x) - 0.45), c.vi(maxf(a.x, e.x) + 0.45) + 1):
				var o := Vector2(float(i - c.cx) * S, float(k - c.cz) * S)
				if Geometry2D.get_closest_point_to_segment(o, a, e).distance_to(o) > 0.42:
					continue
				var g0 := c.ground_at(i, k)
				for y in range(g0, mini(g0 + 16, c.sy - 1)):
					if soft.has(c.vol.get_voxel(i, y, k)):
						c.fill_id(0, i, y, k, i, y, k)


## What stands about a place: `n` things out of `of`, where the seed and the room say. `held` are circles already taken (x, z, radius);
## what is set down is added to it. Returns how many found room.
static func about(c: PoiCanvas, spec: Dictionary, kind: String, of: Array, n: int, held: Array, salt := 0) -> int:
	var half := PoiBody.half_of(kind)
	var ways := lanes(c, kind)
	var done := 0
	for q in n:
		var what := String(of[mini(int(u(spec, 700 + salt + q * 7) * of.size()), of.size() - 1)])
		var r: float = ROOM.get(what, 1.2)
		for t in 14:
			var at := Vector2((u(spec, 701 + salt + q * 7, 31 + t) * 2.0 - 1.0) * (half.x - r - 0.2), (u(spec, 702 + salt + q * 7, 31 + t) * 2.0 - 1.0) * (half.y - r - 0.2))
			var free := true
			for h: Vector3 in held:
				free = free and Vector2(h.x, h.y).distance_to(at) > h.z + r
			for w: Array in ways:
				free = free and Geometry2D.get_closest_point_to_segment(at, w[0], w[1]).distance_to(at) > 0.55 + minf(r, 1.4)
			if free:
				thing(c, spec, what, at, 900 + salt + q)
				held.append(Vector3(at.x, at.y, r))
				done += 1
				break
	return done


## How much room each takes (metres round its middle).
const ROOM := {"wall": 1.5, "stones": 1.1, "boulders": 1.2, "thorn": 1.7, "dead": 1.3, "hedge": 1.3, "graves": 1.4, "cairn": 1.0, "logs": 1.2, "fence": 1.5, "way_post": 0.5,
	"stump": 0.7, "wain": 1.9, "pots": 0.8, "crag": 1.6}


## What a land has standing about in it.
static func of_land(c: PoiCanvas) -> Array:
	match String(c.traits.get("family", "")):
		"cold": return ["boulders", "logs", "stones", "cairn", "dead", "fence", "crag"]
		"arid", "hot": return ["boulders", "wall", "pots", "dead", "stones", "crag"]
		"dark", "volcanic": return ["graves", "dead", "stones", "wall", "crag", "boulders"]
		"highland": return ["cairn", "stones", "wall", "crag", "boulders", "thorn"]
	return ["hedge", "wall", "thorn", "stump", "fence", "boulders", "logs", "stones"]


static func thing(c: PoiCanvas, spec: Dictionary, what: String, at: Vector2, n: int) -> void:
	var a := TAU * u(spec, n, 41)
	var big := u(spec, n, 43)
	var d := Vector2(cos(a), sin(a))
	match what:
		"wall":                                                                        # a length of dry wall, broken down at one end
			for q in 22:
				var o := at + d * (float(q) - 10.5) * 0.125
				var hh := int((0.55 + 1.3 * big) * 8.0 * pow(1.0 - float(q) / 26.0, 0.8) + 2.0 * c.h(q / 3, n))
				_column(c, spec, "stone", o, 2, hh, q / 3)
		"stones":
			for q in 2 + int(big * 2.5):
				var o := at + Vector2(cos(a + 2.1 * float(q)), sin(a + 2.1 * float(q))) * 0.62
				_column(c, spec, "stone", o, 3, int((0.7 + 1.5 * big * (1.0 if q == 0 else 0.55)) * 8.0), q)
		"boulders":
			boulder(c, spec, at.x, at.y, 0.6 + 0.5 * big, "stone", float(c.ground_at(c.vi(at.x), c.vk(at.y)) - c.gy) * S)
			boulder(c, spec, at.x + d.x * 0.9, at.y + d.y * 0.9, 0.35 + 0.2 * big, "stone", float(c.ground_at(c.vi(at.x), c.vk(at.y)) - c.gy) * S)
		"crag":
			boulder(c, spec, at.x, at.y, 1.1 + 0.4 * big, "stone", float(c.ground_at(c.vi(at.x), c.vk(at.y)) - c.gy) * S)
			boulder(c, spec, at.x + d.x * 0.7, at.y + d.y * 0.7, 0.9 + 0.3 * big, "stone", float(c.ground_at(c.vi(at.x), c.vk(at.y)) - c.gy) * S)
		"thorn", "dead":
			thorn(c, spec, at, 4.2 + 1.4 * big, d * 0.5, "leaf", what == "dead", vy_foot(c, spec, at))
		"hedge":
			for q in 4:
				var o := at + d * (float(q) - 1.5) * 0.62
				var y := vy_foot(c, spec, o)
				c.blob("leaf", Vector3(c.vi(o.x), y + 2, c.vk(o.y)), Vector3(4.0, 4.0 + 6.0 * big * c.h(q, n), 4.0), 0.35, true)
		"graves":
			for q in 2 + int(big * 1.9):
				var o := at + d * (float(q) - 1.0) * 0.95
				var y := vy_foot(c, spec, o)
				c.fill("soil", c.vi(o.x) - 2, y - 1, c.vk(o.y) - 5, c.vi(o.x) + 2, y + 1, c.vk(o.y) + 5)
				c.fill("stone", c.vi(o.x) - 2, y - 2, c.vk(o.y) - 7, c.vi(o.x) + 2, y + 5 + int(c.h(q, n) * 3.0), c.vk(o.y) - 6)
		"cairn":
			var hv := 7 + int(big * 9.0)
			c.cone("stone", c.vi(at.x), c.vk(at.y), vy_foot(c, spec, at) - 1, hv, 6.5, 1.5)
		"logs":
			for row in 2 + int(big * 2.0):
				for q in 4 - row:
					for s in 17:
						var o := at + d * (float(s) - 8.0) * 0.125 + Vector2(-d.y, d.x) * (float(q) * 0.32 - 0.48 + float(row) * 0.16)
						var y := vy_foot(c, spec, at) + row * 2
						c.fill_id(c.shade("deadwood", q, row, n), c.vi(o.x), y - (2 if row == 0 else 0), c.vk(o.y), c.vi(o.x) + 1, y + 1, c.vk(o.y) + 1)
		"wain":
			PoiSetpieceGrammar._symbols().draw(WAIN, c, at.x, at.y, int(a), {})
		"fence":
			for q in 4:
				_column(c, spec, "timber", at + d * (float(q) - 1.5) * 0.8, 1, 8 if q != 2 or big < 0.6 else 4, 1)
			for hh: float in [0.45, 0.8]:
				var y := float(vy_foot(c, spec, at)) + hh * 8.0
				line(c, "timber", Vector3(c.vi(at.x - d.x * 1.2), y, c.vk(at.y - d.y * 1.2)), Vector3(c.vi(at.x + d.x * (1.2 if big < 0.6 else 0.4)), y, c.vk(at.y + d.y * (1.2 if big < 0.6 else 0.4))))
		"way_post":
			_column(c, spec, "timber", at, 1, 19, 1)
			for q in 2:
				var y := vy_foot(c, spec, at) - 5 - q * 4
				c.fill("plank", c.vi(at.x) - (6 if q == 0 else 1), y, c.vk(at.y) + 1, c.vi(at.x) + (1 if q == 0 else 6), y + 2, c.vk(at.y) + 1)
		"stump":
			var y2 := vy_foot(c, spec, at)
			c.cone("deadwood", c.vi(at.x), c.vk(at.y), y2 - 2, 6 + int(big * 5.0), 5.0, 3.6)
			disc(c, c.shade("plank", n), c.vi(at.x), c.vk(at.y), 2.8, y2 + 4 + int(big * 5.0), y2 + 4 + int(big * 5.0))
		"pots":
			for q in 3:
				var o := at + Vector2(cos(a + 2.1 * float(q)), sin(a + 2.1 * float(q))) * 0.42
				var y := vy_foot(c, spec, o)
				var hh := 4 + int(4.0 * c.h(q, n))
				c.cone("rust", c.vi(o.x), c.vk(o.y), y - 1, hh, 2.6, 2.0)
				disc(c, c.shade("dark", 1), c.vi(o.x), c.vk(o.y), 1.2, y + hh - 2, y + hh - 2)


## The first free layer of the ground there, whatever boughs hang over it.
static func vy_foot(c: PoiCanvas, _spec: Dictionary, o: Vector2) -> int:
	return c.ground_at(c.vi(o.x), c.vk(o.y))


## A square stub `w` + 1 voxels thick and `hh` high, from under the land.
static func _column(c: PoiCanvas, spec: Dictionary, r: String, o: Vector2, w: int, hh: int, n: int) -> void:
	var i := c.vi(o.x)
	var k := c.vk(o.y)
	var l := vy_foot(c, spec, o)
	var y := l - 3
	while y < l + hh:
		c.fill_id(c.shade(r, n, y / 3), i, maxi(y, 1), k, i + w, mini(y + 2, l + hh - 1), k + w)
		y += 3


## A skull or a small dry skeleton leaning on something, one thing of its own of some builds.
static func bones(c: PoiCanvas, i: int, y: int, k: int, hat := "") -> void:
	c.fill("bone", i - 1, y, k - 1, i + 1, y, k + 1)
	c.fill("bone", i, y + 1, k - 1, i, y + 4, k - 1)
	for q in 2:
		c.fill("bone", i - 1, y + 2 + q * 2, k - 1, i + 1, y + 2 + q * 2, k)
	c.fill("bone", i - 1, y + 5, k - 1, i + 1, y + 7, k)
	c.fill("dark", i - 1, y + 6, k, i - 1, y + 6, k)
	c.fill("dark", i + 1, y + 6, k, i + 1, y + 6, k)
	c.fill("bone", i - 1, y, k + 2, i - 1, y, k + 5)
	c.fill("bone", i + 1, y, k + 2, i + 1, y, k + 5)
	if hat != "":
		c.fill(hat, i - 2, y + 8, k - 2, i + 2, y + 8, k + 1)
		c.fill(hat, i - 1, y + 9, k - 1, i + 1, y + 10, k)


## A blade standing in what is there, its hilt up.
static func blade(c: PoiCanvas, i: int, y: int, k: int, r := "metal") -> void:
	c.fill(r, i, y - 1, k, i, y + 5, k)
	c.fill("gleam", i - 1, y + 6, k, i + 1, y + 6, k)
	c.fill("hide", i, y + 7, k, i, y + 8, k)


## A nest of sticks with two pale eggs, or the bird's place on it.
static func nest(c: PoiCanvas, i: int, y: int, k: int, r := 4.0) -> void:
	disc(c, c.shade("deadwood", 1), i, k, r, y, y)
	c.ring("deadwood", i, k, r + 0.7, r - 1.3, y + 1, y + 2)
	c.fill("egg", i - 1, y + 1, k, i - 1, y + 1, k)
	c.fill("egg", i + 1, y + 1, k + 1, i + 1, y + 1, k + 1)
