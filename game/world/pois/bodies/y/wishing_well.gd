extends RefCounted
## The wishing well: old, mossed, with no village near it. Far down in it the water is black, and coins gleam there. A frog has the rim.
##   plan    roofed: a round well on two worn steps, a windlass and a bucket under the people's own roof
##           arch:   an eight-sided kerb under a stone arch with an iron hook, beside the one standing corner of the house it belonged to
##           thorn:  a square kerb in the grip of an old thorn's roots, the bough over it hung with the wishes of others
##   card    ritual: a new coin bright in the water, a ring still going out from it, and the frog has moved; rest: the seat swept of its leaves

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S


static func plan(spec: Dictionary) -> Dictionary:
	return {"form": ["roofed", "arch", "thorn"][int(Kit.u(spec, 225) * 2.999)], "side": 1.0 if Kit.u(spec, 3) < 0.5 else -1.0, "r": 7.5 + 1.8 * Kit.u(spec, 4)}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	Kit.role(c, "tuft", "tuft")
	Kit.role(c, "copper", "terracotta")
	Kit.role(c, "pale", "glacierice", "glacier", false, VoxelPalette.Surface.GLASS)
	var p := plan(spec)
	var side: float = p["side"]                                    # what lies on the ground is laid before a tree stands over it
	var form := String(p["form"])
	var sides := {"roofed": 0, "arch": 8, "thorn": 4}[form] as int
	var r: float = p["r"]
	_ground(c, spec, r)
	# Two steps, a voxel each, worn; the kerb; the shaft.
	for t in 2:
		c.ring("stone2" if t == 0 else "stone", c.cx, c.cz, r + 7.0 - 3.0 * float(t), 0.0, c.gy + t, c.gy + t, sides)
	var y := c.gy + 2
	var top := y + 6
	c.ring("stone", c.cx, c.cz, r, r - 3.0, y, top - 1, sides)
	c.ring("stone2", c.cx, c.cz, r + 1.0, r - 3.0, top, top, sides)
	c.add_struct(c.cx - 11, c.cz - 11, c.cx + 11, c.cz + 11, y, top, 0.5)
	_shaft(c, spec, r - 3.0, top, sides)
	for q in 16:
		var a := TAU * Kit.u(spec, 60 + q)
		var d := 2.2 + 1.7 * Kit.u(spec, 80 + q)
		var at := Vector2(cos(a), sin(a)) * d
		if at.y < 0.5 or absf(at.x) > 1.0:
			if (at - Vector2(side * 2.9, 1.5)).length() > 1.4:
				Kit.tuft(c, spec, at.x, at.y, "tuft" if q % 4 > 0 else "accent", 4)
	Kit.seat(c, spec, Vector2(side * 2.9, 1.5), Vector2(0.0, 0.4), PoiBody.did(spec, "rest"))
	c.hook("act:ritual", Vector3(0.0, Kit.foot(c, spec, 0.0, (r + 4.0) * S), (r + 4.0) * S), PI)
	match form:
		"roofed": _roofed(c, spec, p, r, top)
		"arch": _arch(c, spec, p, r, top)
		"thorn": _thorn(c, spec, p, r, top)
	_moss(c, spec, r, top)
	_frog(c, spec, r, top, sides)
	for q in 3:                                                                      # coppers that missed, on the kerb
		var a := TAU * c.h(q, 5)
		var i := c.cx + int(cos(a) * (r - 1.0))
		var k := c.cz + int(sin(a) * (r - 1.0))
		if c.vol.get_voxel(i, top, k) != 0:
			c.fill("copper", i, top + 1, k, i, top + 1, k)


static func _ground(c: PoiCanvas, spec: Dictionary, r: float) -> void:
	for k in range(c.vk(-2.6), c.vk(4.2)):
		for i in range(c.vi(-2.6), c.vi(2.6) + 1):
			var x := float(i - c.cx) * S
			var z := float(k - c.cz) * S
			var d := Vector2(x, z).length() - r * S - 1.2 + 0.9 * (Kit.noise(c.seed_v, x, z, 0.8) - 0.5)
			if (d < 0.0 or (z > 0.0 and absf(x + 0.3 * sin(z * 2.0)) < 0.55)) and Kit.land(c, spec, i, k) >= c.gy - 3:
				c.fill_id(c.shade("path", i / 5, k / 5), i, c.gy - 1, k, i, c.gy - 1, k)


## Dark all the way down; the water at its foot, the coins in it.
static func _shaft(c: PoiCanvas, spec: Dictionary, r: float, top: int, sides: int) -> void:
	var gave := PoiBody.did(spec, "ritual")
	var ri := int(ceilf(r))
	var w := c.gy + 1                                                                 # the water's top layer
	for dk in range(-ri, ri + 1):
		for di in range(-ri, ri + 1):
			var d := c._dist(di, dk, sides)
			if d > r:
				continue
			var i := c.cx + di
			var k := c.cz + dk
			c.clear(i, c.gy - 3, k, i, top + 3, k)
			c.fill("dark", i, c.gy - 5, k, i, c.gy - 5, k)
			if d > r - 1.0:
				c.fill("dark", i, c.gy - 4, k, i, top - 3, k)                              # its sides, green at the top only
				c.fill("moss" if c.h(i, k, 7) < 0.6 else "stone2", i, top - 2, k, i, top - 1, k)
				c.clear(i, top, k, i, top + 1, k)
				continue
			c.fill("water", i, c.gy - 4, k, i, w, k)
			if c.h(i, k, 9) < 0.13:
				c.fill("gold" if c.h(i, k, 11) < 0.35 else "copper", i, w, k, i, w, k)
			if gave and absf(d - 3.0) < 0.55:                                              # the ring of the coin just dropped
				c.fill("pale", i, w, k, i, w, k)
	if gave:
		c.fill("gold", c.cx, w, c.cz, c.cx + 1, w, c.cz)
		c.fill("lamp", c.cx, w, c.cz + 1, c.cx, w, c.cz + 1)
	c.light(Vector3(0.0, 0.5, 0.0), Color("#8fd8d0"), 0.5, 2.2)


static func _roofed(c: PoiCanvas, spec: Dictionary, p: Dictionary, r: float, top: int) -> void:
	var w := int(r)
	var hv := 14 + int(3.0 * Kit.u(spec, 11))
	for s: int in [-1, 1]:
		c.fill("timber", c.cx + s * w - (1 if s > 0 else 0), c.gy - 3, c.cz - 1, c.cx + s * w + (0 if s > 0 else 1), top + hv, c.cz)
		for t in 4:
			c.fill("timber", c.cx + s * (w - 2 - t), top + hv - 5 + t, c.cz - 1, c.cx + s * (w - 1 - t), top + hv - 4 + t, c.cz)
	c.fill("timber", c.cx - w, top + hv, c.cz - 1, c.cx + w, top + hv + 1, c.cz)
	# The windlass, its handle, the rope and the bucket, let down a little way.
	c.fill("timber", c.cx - w - 1, top + 7, c.cz - 1, c.cx + w + 3, top + 8, c.cz)
	c.fill("rope", c.cx - 2, top + 6, c.cz - 2, c.cx + 2, top + 9, c.cz + 1)
	c.fill("iron", c.cx + w + 3, top + 4, c.cz, c.cx + w + 3, top + 8, c.cz)
	c.fill("timber", c.cx + w + 3, top + 4, c.cz, c.cx + w + 5, top + 4, c.cz)
	c.fill("rope", c.cx, top + 1, c.cz, c.cx, top + 6, c.cz)
	Kit.disc(c, c.shade("plank", 5), c.cx, c.cz, 2.0, top - 3, top)
	Kit.disc(c, c.shade("iron", 5), c.cx, c.cz, 2.3, top - 2, top - 2)
	c.clear(c.cx - 1, top, c.cz - 1, c.cx + 1, top, c.cz + 1)
	c.fill("rope", c.cx, top - 1, c.cz, c.cx, top + 1, c.cz)
	var roof: Object = PoiSetpieceGrammar._symbols()
	var y: int = roof.call(&"roof", c, c.cx - w, c.cz - 6, c.cx + w, c.cz + 6, top + hv + 2, "gable" if String(spec["culture"]) != "wellfolk" else "dome")
	if float(spec["wear"]) > 0.55:                                                     # a hole in the old roof
		var a := c.cx + int(p["side"]) * w / 2
		c.vol.fill_blob(Vector3(a, top + hv + 5, c.cz + 6), Vector3(4, 4, 5), PackedInt32Array([0]), 0.3, c.seed_v, false)
	c.add_struct(c.cx - w - 2, c.cz - 8, c.cx + w + 2, c.cz + 8, top + 1, y, 0.8)


static func _arch(c: PoiCanvas, spec: Dictionary, p: Dictionary, r: float, top: int) -> void:
	var ra := r + 0.5
	var spring := top + 7
	for s: int in [-1, 1]:
		c.courses("stone", c.cx + s * int(ra) - 1, c.gy - 2, c.cz - 2, c.cx + s * int(ra) + 1, spring, c.cz + 2)
		c.fill("stone2", c.cx + s * int(ra) - 2, spring, c.cz - 3, c.cx + s * int(ra) + 2, spring, c.cz + 3)
	for q in 90:                                                                        # the arch, stone by stone
		var a := PI * float(q) / 89.0
		var id_v := c.shade("stone", int(a * 4.0), 1, 4)
		for t in 4:
			var i := c.cx + int(roundf(cos(a) * (ra - 1.0 + float(t))))
			var y := spring + int(roundf(sin(a) * (ra - 1.0 + float(t)) * 1.15))
			c.fill_id(id_v, i, y, c.cz - 1, i, y, c.cz + 1)
	var crown := spring + int(ra * 1.15)
	c.fill("stone2", c.cx - 1, crown - 2, c.cz - 2, c.cx + 1, crown + 4, c.cz + 2)       # its keystone, a face on it
	c.fill("dark", c.cx - 1, crown + 2, c.cz + 2, c.cx - 1, crown + 2, c.cz + 2)
	c.fill("dark", c.cx + 1, crown + 2, c.cz + 2, c.cx + 1, crown + 2, c.cz + 2)
	c.fill("dark", c.cx, crown, c.cz + 2, c.cx, crown, c.cz + 2)
	c.fill("iron", c.cx, crown - 7, c.cz, c.cx, crown - 3, c.cz)
	c.fill("iron", c.cx, crown - 7, c.cz, c.cx + 1, crown - 7, c.cz)
	c.fill("iron", c.cx + 2, crown - 7, c.cz, c.cx + 2, crown - 6, c.cz)
	c.add_struct(c.cx - 12, c.cz - 4, c.cx + 12, c.cz + 4, top + 1, crown + 4, 0.8)
	# The corner of a house, all that is left of whoever drank here; its hearth is green.
	var s2 := -int(p["side"])
	var ci := c.vi(float(s2) * 3.9)
	var ck := c.vk(-3.8)
	for q in 26:
		var hh := int(17.0 * pow(1.0 - float(q) / 26.0, 1.2) + 3.0 * c.h(q / 3, 21))
		for run: int in [0, 1]:
			if run == 1 and q > 19:
				continue
			var i := ci - s2 * (q if run == 0 else 0)
			var k := ck + (0 if run == 0 else q)
			c.courses("stone", i, mini(Kit.land(c, spec, i, k), c.gy) - 3, k, i - s2 * (0 if run == 0 else 2), c.gy + hh, k + (2 if run == 0 else 0))
	c.clear(ci - 1 * s2 - 3 * s2, c.gy + 5, ck, ci - 7 * s2, c.gy + 10, ck + 2)          # its window
	c.fill("char", ci - s2 * 4, c.gy, ck + 4, ci - s2 * 9, c.gy, ck + 7)


static func _thorn(c: PoiCanvas, spec: Dictionary, p: Dictionary, r: float, top: int) -> void:
	var s: float = p["side"]
	var at := Vector2(-s * 1.0, -2.1)
	var ends := Kit.thorn(c, spec, at, 6.0 + 0.6 * Kit.u(spec, 12), Vector2(s * 0.45, 0.35))
	Kit.role(c, "may", "blossom", "blossom_vale", false, VoxelPalette.Surface.LEAF)
	if Kit.u(spec, 13) < 0.6:
		Kit.fleck(c, "may", Vector2(-4.2, -4.2), Vector2(4.2, 4.2), 2.6, 0.22)
	Kit.ribbons(c, ends, ["canvas", "cloth", "web", "accent"], 18)
	var root := Vector3(c.vi(at.x), c.gy + 3, c.vk(at.y))
	for q in 5:                                                                         # its roots have hold of the kerb
		var side := -r + 2.0 * r * (float(q) + 0.5) / 5.0
		var on := Vector3(c.cx + side, top + 1, c.cz - r + 1.0)
		c.taper("bark", root, on, 1.8, 1.2)
		c.taper("bark", on, Vector3(on.x + (2.0 if side > 0.0 else -2.0), c.gy + 1, c.cz - r * 0.2 + 2.0 * float(q)) if absf(side) > r * 0.5 else on + Vector3(0, -5, 1), 1.2, 0.7)


## Moss on the kerb and the steps, thick on the side the sun does not reach, a fern or two in the joints.
static func _moss(c: PoiCanvas, spec: Dictionary, r: float, top: int) -> void:
	var n := int(r) + 8
	for dk in range(-n, n + 1):
		for di in range(-n, n + 1):
			var i := c.cx + di
			var k := c.cz + dk
			var t := c.vol.get_column_top(i, k)
			if t < c.gy or t > top + 1:
				continue
			var north := 0.25 - 0.35 * float(dk) / float(n)
			if Kit.noise(c.seed_v + 6, float(di) * S, float(dk) * S, 0.55) < 0.3 + north + 0.2 * float(spec["wear"]):
				c.fill_id(c.shade("moss", i / 2, k / 2), i, t, k, i, t, k)
				for y in range(t - 1 - int(3.0 * c.h(i, k, 31)), t):                          # down its face
					if y > c.gy and c.vol.get_voxel(i, y, k) != 0:
						c.fill_id(c.shade("moss", i / 2, k / 2), i, y, k, i, y, k)


static func _frog(c: PoiCanvas, spec: Dictionary, r: float, top: int, sides: int) -> void:
	var a := 0.7 if not PoiBody.did(spec, "ritual") else 2.5                               # from the front, to the right and to the left
	var d := r - 1.0
	var i := c.cx + int(sin(a) * d)
	var k := c.cz + int(cos(a) * d)
	if sides == 4:
		k = c.cz + int(d) * signi(k - c.cz)
	var y := top + 1
	c.fill("tuft", i - 1, y, k - 1, i + 1, y, k + 1)
	c.fill("tuft", i, y + 1, k - 1, i, y + 1, k)
	c.fill("gold", i - 1, y + 1, k + 1, i - 1, y + 1, k + 1)
	c.fill("gold", i + 1, y + 1, k + 1, i + 1, y + 1, k + 1)
