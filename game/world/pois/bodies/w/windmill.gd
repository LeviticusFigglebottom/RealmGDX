extends RefCounted
## The windmill, the worked example of a body (docs/cloud/y/BODIES.md). A post-mill: the whole boarded house stands on one great
## post and is turned into the wind by the tail pole. Front (+Z) is its tail: the stair, the door, the yard; the sails are behind,
## clear of whoever walks up, and are seen past the house on both sides.
##   plan    from the seed: the post bare on its trestle, in a round stone house, or on a low mound inside it; the house's length and height;
##           the cloths' colour; which side the yard lies
##   card    help: more sacks filled in the yard and the grain bin low; buy: a sack gone from the pile
##   state   abandoned: bare sails, a hole in the roof, weeds; ruined: the house down to its frame, one stock broken, no sails turning
##   inside  a floor of one room over the post: the stones, the bin, the chute; the door stands open by day

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const R_SAIL := 6.25                    # the longest a stock may be; the seed takes up to a metre and a half off
const FLOOR := 3.0                       # the house's floor over the ground


## What the seed and the land say of it, the same for the body and its sails.
static func plan(spec: Dictionary) -> Dictionary:
	var s := int(spec["seed"])
	var u := func(n: int) -> float: return VoxelVolume.hash3(s, n, 13)
	return {"base": ["trestle", "round", "mound"][int(float(u.call(1)) * 2.999)],
		"w": 1.875 + 0.25 * floorf(float(u.call(2)) * 2.0), "l": 2.125 + 0.125 * floorf(float(u.call(3)) * 4.0),
		"h": 4.0 + 0.5 * floorf(float(u.call(4)) * 4.999), "side": 1.0 if float(u.call(5)) < 0.5 else -1.0,
		"sails": 4, "stock": R_SAIL - 0.25 * floorf(float(u.call(8)) * 6.0), "ang": float(u.call(7)) * 1.4 + 0.1}


static func _down(spec: Dictionary) -> bool:
	return String(spec["state"]) == "ruined"


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var p := plan(spec)
	var old := float(spec["wear"])
	var w := c.vn(p["w"])
	var l := c.vn(p["l"])
	var fy := c.vy(FLOOR)
	var eave := fy + c.vn(p["h"])
	# The ground about it: a beaten yard, the post-mill's cross-trees or its round house.
	_yard(c, spec, p)
	match String(p["base"]):
		"trestle":
			_trestle(c, 2.1, fy)
		"round", "mound":
			var r := c.vn(2.4)
			if p["base"] == "mound":
				c.cone("ground", c.cx, c.cz, c.gy, 5, c.vn(3.4), c.vn(2.9))
			c.ring("stone", c.cx, c.cz, r, r - 3, c.gy, fy - 5)
			c.add_struct(c.cx - r, c.cz - r, c.cx + r, c.cz + r, c.gy, fy - 5, 0.5)
			c.cone("roof", c.cx, c.cz, fy - 5, 4, float(r) + 2.0, float(r) - 5.0)
			c.clear(c.cx - r - 1, c.gy, c.cz - 4, c.cx - r + 4, c.gy + 15, c.cz + 4)       # its own low door, on the side
			c.fill("timber", c.cx - r - 1, c.gy + 16, c.cz - 5, c.cx - r + 3, c.gy + 17, c.cz + 5)
			_trestle(c, 1.4, fy)
	c.disc("timber", c.cx, c.cz, 3.0, c.gy, fy, 4)                                        # the post
	_house(c, spec, p, w, l, fy, eave, old)
	_stair(c, p, l, fy)
	# The tail pole, by which the house is turned, and the post it is made fast to.
	var side := -1.0                                          # the yard's goods are on the other
	c.beam("timber", Vector3(c.cx + int(side) * 9, fy - 3, c.cz + l), Vector3(c.cx + int(side) * 14, c.gy + 7, c.cz + c.vn(6.6)), 2)
	c.post("timber", c.cx + int(side) * 14, c.cz + c.vn(6.6), c.gy + 8, 2)
	c.take(side * 1.5, 5.0, 0.8, 2.0)
	_beside(c, spec)



## What stands beside the mill: the miller's cottage, a granary on stones, a cart shed and a rick, or a walled garden; left or
## right, before or behind, and somewhere the thing travellers tell of.
static func _beside(c: PoiCanvas, spec: Dictionary) -> void:
	var s := 1.0 if D.of_seed(spec, 51) < 0.5 else -1.0
	var x := s * lerpf(7.2, 7.9, D.of_seed(spec, 56))
	var z: float = [-3.6, 0.4, 3.4][int(D.of_seed(spec, 52) * 2.999)] + lerpf(-0.6, 0.6, D.of_seed(spec, 57))
	match int(D.of_seed(spec, 53) * 3.999):
		0:
			D.put(c, "hut", x, z, 0 if D.of_seed(spec, 54) < 0.5 else (3 if s > 0.0 else 1), {"w": c.rrange(3.2, 3.8), "d": c.rrange(3.2, 3.8), "h": c.rrange(2.1, 2.6), "walls": "stone" if c.r01() < 0.5 else "culture",
				"chimney": true, "windows": 2, "roof": "gable" if c.r01() < 0.6 else "hip"})
		1:
			for q: Vector2 in [Vector2(-1.1, -1.1), Vector2(1.1, -1.1), Vector2(-1.1, 1.1), Vector2(1.1, 1.1)]:
				D.box(c, "stone", x + q.x - 0.2, 0.0, z + q.y - 0.2, x + q.x + 0.2, 0.625, z + q.y + 0.2)
			D.box(c, "timber", x - 1.5, 0.625, z - 1.5, x + 1.5, 0.75, z + 1.5)
			D.box(c, "plank", x - 1.4, 0.75, z - 1.4, x + 1.4, 2.75, z + 1.4, "bands")
			D.box(c, "door", x - 0.4, 0.75, z + 1.4, x + 0.4, 2.25, z + 1.525)
			for t in 11:
				var w := 1.8 - float(t) * 0.16
				D.box(c, "roof", x - 1.75, 2.75 + float(t) * 0.14, z - w, x + 1.75, 2.95 + float(t) * 0.14, z + w)
			c.take(x, z, 1.8, 1.8)
		2:
			D.put(c, "lean_to", x, z, 0, {"w": 3.4, "d": 2.6, "h": 2.3, "work": "sacks"})
			D.put(c, "haystack", x, clampf(z + (4.0 if z < 1.0 else -4.2), -6.4, 6.4), 0, {"r": 1.4})
		_:
			for e: float in [-1.5, 1.5]:
				D.wattle(c, Vector2(x + e, z - 2.2), Vector2(x + e, z + 2.2), 0.9)
				D.wattle(c, Vector2(x - 1.5, z + e * 1.45), Vector2(x + 1.5, z + e * 1.45), 0.9)
			for r in 4:
				D.box(c, "soil", x - 1.1, 0.0, z - 1.8 + float(r) * 1.0, x + 1.1, 0.125, z - 1.3 + float(r) * 1.0)
				for i in range(c.vi(x - 1.0), c.vi(x + 1.0), 3):
					c.fill("leaf", i, c.gy + 1, c.vk(z - 1.55 + float(r) * 1.0), i + 1, c.gy + 2 + int(c.h(i, r, 55) * 3.0), c.vk(z - 1.55 + float(r) * 1.0) + 1)
			c.take(x, z, 1.8, 2.4)
	# On the other side what his trade and his table ask: a rick, the carter's cart, a shed, a wood pile; one or two of them.
	var first := int(D.of_seed(spec, 58) * 3.999)
	for q in 1 + int(D.of_seed(spec, 59) * 1.999):
		var ox := -s * lerpf(6.6, 8.0, D.of_seed(spec, 60 + q))
		var oz := lerpf(-6.6, 6.0, D.of_seed(spec, 62 + q))
		if c.is_free(ox, oz, 1.7, 1.7):
			D.put(c, ["haystack", "lean_to", "logpile", D.CART][(first + q) % 4], ox, oz, 0, {"work": "sacks"})
	D.own_thing(c, spec, [Vector2(-s * 7.4, -4.6), Vector2(-s * 7.6, 4.8), Vector2(-s * 7.8, 0.6), Vector2(s * 7.6, -6.6)])


static func _trestle(c: PoiCanvas, r: float, fy: int) -> void:
	var a := c.vn(r)
	for s: int in [-1, 1]:
		c.courses("stone", c.cx + s * a - 3, c.gy, c.cz - 3, c.cx + s * a + 3, c.gy + 4, c.cz + 3)
		c.courses("stone", c.cx - 3, c.gy, c.cz + s * a - 3, c.cx + 3, c.gy + 4, c.cz + s * a + 3)
		for q: Array in [[Vector3(c.cx + s * a, c.gy + 5, c.cz), Vector3(c.cx + s * 2, fy - 6, c.cz)], [Vector3(c.cx, c.gy + 5, c.cz + s * a), Vector3(c.cx, fy - 6, c.cz + s * 2)]]:
			c.beam("timber", q[0], q[1], 2)                                                # the quarter bars
	c.fill("timber", c.cx - a - 3, c.gy + 5, c.cz - 1, c.cx + a + 3, c.gy + 6, c.cz + 1)
	c.fill("timber", c.cx - 1, c.gy + 5, c.cz - a - 3, c.cx + 1, c.gy + 6, c.cz + a + 3)


static func _house(c: PoiCanvas, spec: Dictionary, p: Dictionary, w: int, l: int, fy: int, eave: int, old: float) -> void:
	var down := _down(spec)
	c.bands("plank", c.cx - w, fy - 1, c.cz - l, c.cx + w, fy, c.cz + l, 1)
	c.fill("timber", c.cx - w, fy - 4, c.cz - l + 4, c.cx - w + 2, fy - 2, c.cz + l - 4)
	c.fill("timber", c.cx + w - 2, fy - 4, c.cz - l + 4, c.cx + w, fy - 2, c.cz + l - 4)
	c.fill("timber", c.cx - w, fy - 4, c.cz - 2, c.cx + w, fy - 2, c.cz + 2)                # the crown tree
	# Weather boards, each course its own shade. Where a miller lives a board that went is mended with a newer one: flour wants a dry
	# house. Where nobody does they are gone, more of them as the years pass.
	var y := fy + 1
	var kept := D.alive(c) and int(spec.get("rev", RegionSwitch.GROUNDED)) >= RegionSwitch.GROUNDED
	while y <= eave:
		var gone := (0.04 + old * 0.1) if not down else 0.6
		if kept:
			for s0: int in [-1, 1]:
				for k0 in range(-l, l, 6):
					c.fill("plank" if c.h(y, k0, s0) >= gone * 0.6 else "deadwood", c.cx + s0 * w, y, c.cz + k0, c.cx + s0 * w, y + 1, c.cz + mini(k0 + 5, l))
				for i0 in range(-w, w, 6):
					c.fill("plank" if c.h(y, i0, s0 * 3) >= gone * 0.6 else "deadwood", c.cx + i0, y, c.cz + s0 * l, c.cx + mini(i0 + 5, w), y + 1, c.cz + s0 * l)
			y += 2
			continue
		for s: int in [-1, 1]:
			for k in range(-l, l, 6):
				if c.h(y, k, s) >= gone:
					c.fill("plank", c.cx + s * w, y, c.cz + k, c.cx + s * w, y + 1, c.cz + mini(k + 5, l))
			for i in range(-w, w, 6):
				if c.h(y, i, s * 3) >= gone:
					c.fill("plank", c.cx + i, y, c.cz + s * l, c.cx + mini(i + 5, w), y + 1, c.cz + s * l)
		y += 2
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			c.fill("timber", c.cx + sx * w - (1 if sx > 0 else 0), fy, c.cz + sz * l - (1 if sz > 0 else 0), c.cx + sx * w + (1 if sx < 0 else 0), eave, c.cz + sz * l + (1 if sz < 0 else 0))
	c.fill("timber", c.cx - w, eave, c.cz - l, c.cx + w, eave, c.cz - l)
	c.fill("timber", c.cx - w, eave, c.cz + l, c.cx + w, eave, c.cz + l)
	# The door in the tail, a window each side, a slit over the sails' beam.
	c.clear(c.cx - 4, fy + 1, c.cz + l, c.cx + 4, fy + 17, c.cz + l)
	c.fill("timber", c.cx - 5, fy + 18, c.cz + l, c.cx + 5, fy + 18, c.cz + l)
	c.fill("door", c.cx + 5, fy + 1, c.cz + l + 1, c.cx + 5, fy + 16, c.cz + l + 8)       # it stands open, on its hinge
	for s2: int in [-1, 1]:
		c.clear(c.cx + s2 * w, fy + 10, c.cz - 3, c.cx + s2 * w, fy + 15, c.cz + 2)
		c.pane(c.cx + s2 * w, fy + 10, c.cz - 3, c.cx + s2 * w, fy + 15, c.cz + 2)
	if down:
		for q in 3:                                                                        # what fell lies below
			c.beam("timber", Vector3(c.cx + c.rint(-20, 20), c.gy + 1, c.cz + c.rint(-14, 14)), Vector3(c.cx + c.rint(-24, 24), c.gy + 2, c.cz + c.rint(-20, 20)), 2)
		c.fill("timber", c.cx - w, eave, c.cz - l, c.cx - w + 1, eave + 1, c.cz + l)
		return
	# The roof: a curved cap along the house, two boards thick.
	var rise := w + 3
	for t in rise:
		var hw := int(roundf(float(w + 2) * sqrt(maxf(1.0 - pow(float(t) / float(rise), 2.0), 0.0))))
		var nx := int(roundf(float(w + 2) * sqrt(maxf(1.0 - pow(float(t + 1) / float(rise), 2.0), 0.0))))
		for s3: int in [-1, 1]:
			for k2 in range(-l - 2, l + 3, 5):
				c.fill("roof", c.cx + s3 * hw, eave + 1 + t, c.cz + k2, c.cx + s3 * maxi(nx - 1, 0), eave + 1 + t, c.cz + mini(k2 + 4, l + 2))
		for s4: int in [-1, 1]:                                                            # its gables
			c.fill("plank", c.cx - hw + 1, eave + 1 + t, c.cz + s4 * l, c.cx + hw - 1, eave + 1 + t, c.cz + s4 * l)
	if String(spec["state"]) == "abandoned":
		c.clear(c.cx + 2, eave + 3, c.cz - 6, c.cx + w + 2, eave + rise, c.cz + 5)
	# The windshaft's beam end, where the sails sit.
	var hy := fy + c.vn(p["h"]) - 2
	c.fill("timber", c.cx - 2, hy - 2, c.cz - l - 4, c.cx + 2, hy + 2, c.cz + l - 8)
	# Inside: the stones on their frame, the bin over them, the chute, sacks by the door, a lamp.
	c.disc("stone", c.cx, c.cz - l + 13, 7.0, fy + 1, fy + 4, 2)
	c.disc("stone2", c.cx, c.cz - l + 13, 6.0, fy + 5, fy + 6, 1)
	c.fill("timber", c.cx, fy + 7, c.cz - l + 13, c.cx + 1, hy, c.cz - l + 14)
	var full := 8 if not PoiBody.did(spec, "help") else 3
	c.fill("timber", c.cx - w + 1, fy + 1, c.cz - 2, c.cx - w + 7, fy + 9, c.cz + 5)
	c.clear(c.cx - w + 2, fy + 2, c.cz - 1, c.cx - w + 6, fy + 9, c.cz + 4)
	c.fill("crop", c.cx - w + 2, fy + 2, c.cz - 1, c.cx - w + 6, fy + full, c.cz + 4)
	if String(spec["state"]) != "abandoned":
		c.fill("lamp", c.cx + w - 2, fy + 14, c.cz + l - 5, c.cx + w - 1, fy + 15, c.cz + l - 4)
		D.glow(c, Vector3(float(w - 3) * 0.125, FLOOR + 1.8, float(l - 5) * 0.125), "lamp", 1.5, 6.0)
	c.hook("inside", Vector3(0.0, FLOOR + 0.125, 0.4), PI)


## Up to the door: treads of one voxel (two hold a man: BODIES.md, "Steps") between two strings, a landing at the top, a rail on one side.
static func _stair(c: PoiCanvas, p: Dictionary, l: int, fy: int) -> void:
	var z0 := c.cz + l + 1
	var rail := c.cx + 7 * int(p["side"])
	c.bands("plank", c.cx - 7, fy - 1, z0, c.cx + 7, fy, z0 + 5, 1)
	c.post("timber", c.cx - 7, z0 + 4, fy - 2)
	c.post("timber", c.cx + 6, z0 + 4, fy - 2)
	var n := fy - c.gy
	for s in n:
		var top := fy - 1 - s
		var z := z0 + 6 + s * 3 / 2
		var e := z0 + 6 + (s + 1) * 3 / 2 - 1
		c.fill("plank" if (s % 2) == 0 else "timber", c.cx - 6, top - 1, z, c.cx + 6, top, e)
		for x: int in [-7, 7]:
			c.fill("timber", c.cx + x, top - 2, z, c.cx + x, top, e)
		if (s % 6) == 0:
			c.post("timber", rail, z, top + 8, 1)
	c.beam("timber", Vector3(rail, fy + 8, z0 + 5), Vector3(rail, c.gy + 8, z0 + 6 + n * 3 / 2), 1)
	c.take(0.0, float(l + 12) * 0.125 + 1.6, 0.9, 2.6)
	c.hook("way", Vector3(0.0, 0.0, float(l + 7 + n * 3 / 2) * 0.125 + 0.45), PI)          # its foot, and the door
	c.hook("way", Vector3(0.0, FLOOR + 0.125, float(l + 5) * 0.125), PI)


## The yard before the stair: trodden earth, the sacks (more when he helped, one less when he bought), a worn stone leaning, a cart.
static func _yard(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	for k in range(c.vk(1.0), c.vk(8.2)):
		for i in range(c.vi(-3.4), c.vi(3.4) + 1):
			if VoxelVolume.value_noise(float(i) / 9.0, float(k) / 9.0, c.seed_v) > 0.42 - 0.2 * (1.0 - absf(float(i - c.cx)) / 28.0):
				c.fill_id(c.shade("path", i / 3, k / 3), i, c.gy - 1, k, i, c.gy - 1, k)
	PoiBody.steps(c, spec, Vector2(0.0, 8.2), Vector2(0.0, 9.2), 3.3)               # where the ground falls away before it
	if String(spec["state"]) in ["ruined", "abandoned"]:
		return
	var n := 5 - (1 if PoiBody.did(spec, "buy") else 0)
	var at := Vector2(3.4, 2.7)
	for q in n:
		var row := q % 3
		var lvl := q / 3
		var o := Vector3(c.vi(at.x), c.gy + 2 + lvl * 4, c.vk(at.y) + (row - 1) * 6)
		c.blob("canvas", o, Vector3(3.2, 2.3, 3.0), 0.1)
	c.hook("act:buy", Vector3(2.3, 0.0, 2.7), PI * 0.5)
	c.hook("person:miller", Vector3(3.3, 0.0, 4.2), 0.0)
	c.hook("beast:hen", Vector3(-2.4, 0.0, 5.7), 1.0)
	# At the yard's mouth, where a hand is wanted: grain in open sacks to be carried up; what he filled stands beside them.
	for q2 in 2 + (4 if PoiBody.did(spec, "help") else 0):
		var o2 := Vector3(c.vi(3.2 + float(q2 / 3) * 0.75), c.gy + 2, c.vk(5.2) + (q2 % 3) * 6)
		c.blob("canvas", o2, Vector3(2.6, 3.4, 2.6), 0.1)
		if q2 < 2:
			c.fill("crop", int(o2.x) - 1, int(o2.y) + 2, int(o2.z) - 1, int(o2.x) + 1, int(o2.y) + 3, int(o2.z) + 1)
	c.hook("act:help", Vector3(2.3, 0.0, 5.6), PI * 0.5)
	# A millstone past its use, against its post.
	var mx := c.vi(-3.4)
	c.post("timber", mx, c.vk(2.6), c.gy + 7, 2)
	for dy in range(-6, 7):
		var e := int(sqrt(maxf(38.0 - float(dy * dy), 0.0)))
		c.fill("stone", mx - e, c.gy + 6 + dy, c.vk(2.6) + 2, mx + e, c.gy + 6 + dy, c.vk(2.6) + 3)


# ------------------------------------------------------------------ what turns

static func parts(spec: Dictionary) -> Array:
	var p := plan(spec)
	var out: Array = [{"id": "sails", "at": Vector3(0.0, FLOOR + float(p["h"]) - 0.25, -float(p["l"]) - 0.75), "axis": Vector3(0, 0, 1),
		"half": Vector3(R_SAIL + 0.4, R_SAIL + 0.4, 0.4), "motion": "still" if _down(spec) else "wind", "when": "day", "rate": 1.3}]
	return out


static func draw_part(_id: String, c: PoiCanvas, spec: Dictionary) -> void:
	var p := plan(spec)
	var bare := String(spec["state"]) in ["abandoned", "ruined"] or bool(PoiSky.sky(spec)["storm"])      # in a storm the cloths are furled (cloud WE)
	var striped := D.of_seed(spec, 66) < 0.4
	c.disc("timber", c.cx, c.cz, 3.0, c.gy - 2, c.gy + 2, 2)
	c.fill("timber", c.cx - 2, c.gy - 2, c.cz - 2, c.cx + 2, c.gy + 2, c.cz + 2)
	for q in 4:
		var a := float(p["ang"]) + TAU * float(q) / 4.0
		var d := Vector2(cos(a), sin(a))
		var e := Vector2(-d.y, d.x)                                                        # the side its cloth is on
		var long := float(p["stock"]) * PoiCanvas.INV * (0.45 if _down(spec) and q == 1 else 1.0)
		for s in range(0, int(long * 2.0)):                                                # the stock
			var m := d * float(s) * 0.5
			var i := c.cx + int(roundf(m.x))
			var y := c.gy + int(roundf(m.y))
			c.fill("timber", i, y, c.cz, i + 1, y + 1, c.cz + 1)
			var out := float(s) * 0.5
			if out < 9.0:
				continue
			for t in range(1, 12):
				var g := m + e * float(t)
				var lath := int(out) % 6 == 0 or t == 11 or t == 6
				var gi := c.cx + int(roundf(g.x))
				var gy2 := c.gy + int(roundf(g.y))
				if lath:
					c.fill("timber", gi, gy2, c.cz, gi, gy2, c.cz)
				# The cloth lies whole over its laths, plain or in broad stripes; what the wind took is gone by the yard.
				if t < 11 and not bare and c.h(int(out) / 10, q, 7) >= float(spec["wear"]) * 0.22:
					c.fill("cloth" if striped and int(out) / 10 % 2 == 1 else "canvas", gi, gy2, c.cz + 1, gi, gy2, c.cz + 1)
