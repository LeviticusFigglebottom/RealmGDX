extends RefCounted
## The cliff dwellings: a brow of rock and under it, dry and golden, a village: rooms one on the roofs of another in two and
## three storeys, a round tower, beam ends in rows, doors shaped like a T, and a kiva sunk in the terrace with its ladder poles
## sticking out. In the back wall between the houses a tall gate goes into the rock (hook `mouth`; the hold behind it is the
## dungeons'). By seed which side is higher, where the tower stands, how many rooms have lost their front. Some of the ladders
## are new: somebody keeps a lookout on the upper terrace in the evening. Every way up is a stair of single courses beside its
## ladder, for a ladder is not climbed.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")
const DEEP := -7.5              # the back wall of the hollow
const UP := 2.625               # from floor to floor


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.moved(c, -3.0, func() -> void: _all(c, spec))         # its back to the back of its ground, a forecourt before it


static func _all(c: PoiCanvas, spec: Dictionary) -> void:
	var side := 1.0 if c.r01() < 0.5 else -1.0              # the higher houses
	var worn := D.wear(spec)
	# On a slope across its front the houses one climbs to stand on the lower side: their stair is not under the hill.
	var tilt := D.top_m(c, side * 9.0, -2.0) - D.top_m(c, -side * 9.0, -2.0)
	if tilt > 1.0:
		side = -side
	var y := maxi(D.high(c, 0.0, -3.0, 6.0), D.high(c, side * 8.5, -1.5, 3.5))
	var hw := c.rrange(12.9, 14.5)
	var top := c.rrange(6.9, 11.0)
	# From the land to the terrace: its foot is where the land is, before it or aslant. Whoever comes from beside it goes by there.
	var lip := Vector2(0.0, 0.9)
	var land := c.stand.duplicate()
	var foot := D.foot_of(c, lip, y + 1, Rect2(-14.5, -1.0, 29.0, 14.6))
	var first := c.hooks.size()
	D.hook(c, "way", foot.x, foot.y)
	c.hook("way", Vector3(0.0, float(y + 1 - c.gy) * PoiCanvas.S, 0.4))
	D.on(c, y, func() -> void:
		_rock(c, hw, top, Vector3(c.rrange(-9.0, 9.0), c.rrange(0.0, 0.5), c.rrange(-1.2, 2.0)), Vector4(minf(hw + c.rrange(1.0, 3.6), 15.7), minf(hw + c.rrange(1.0, 3.6), 15.7), c.rrange(-3.5, 6.0), c.rrange(-3.5, 6.0)))
		_gate(c)
		_houses(c, side, hw, worn, spec)
		_kiva(c, -side * 5.4, -1.2, D.used(spec, "robbed")))
	var sx := side * -(hw - 1.6)
	var sy := maxi(y, D.high(c, sx, 3.4, 1.2))
	D.on(c, sy, func() -> void: _signs(c, sx, D.used(spec, "read")))
	D.sink(c, sx - 1.4, 1.75, sx + 1.4, 3.1, sy, "stone", land)
	D.sink(c, -16.0, -8.0, 16.0, 7.0, y, "rubble", land)
	# The lip of the terrace, and the steps to it from the land.
	D.grade(c, PackedVector2Array([foot, lip]), 2.4)
	c.hooks[first]["pos"].y = D.top_m(c, foot.x, foot.y)
	for q in [1, 3, 8, 10]:
		if absf((float(q) - 5.5) * 2.4 - side * 5.2) < 1.9:
			continue                                            # the bare spot for a spade
		var st := Vector2((float(q) - 5.5) * 2.4 + c.rrange(-0.6, 0.6), c.rrange(4.6, 6.8) + absf(float(q) - 5.5) * 0.1)
		if D.near_way(PackedVector2Array([lip, foot]), st) > 2.1:
			D.stone(c, st.x, st.y, c.rrange(0.35, 0.8), c.rrange(0.3, 0.7), "rubble")
	var own := Vector2((side if c.r01() < 0.5 else -side) * c.rrange(7.0, 12.5), c.rrange(8.6, 11.0))
	if D.near_way(PackedVector2Array([lip, foot]), own) < 3.0:
		own.x = -own.x
	Own.pick(c, ["ring", "masks", "pyre", "well", "wheel", "head", "lamp", "bell"], own.x, own.y)
	# A piece of the brow that came down once, and lies where it lay.
	if c.h(9, 71) < 0.65:
		var bx := -side * c.rrange(3.4, 8.4)
		var bz := c.rrange(6.4, 10.0)
		var br := c.rrange(0.75, 1.5)
		if c.is_free(bx, bz, br, br) and D.near_way(PackedVector2Array([lip, foot]), Vector2(bx, bz)) > br + 1.8:
			for t in 3:
				var w := snappedf(br - float(t) * 0.35, 0.25)
				D.on(c, c.ground_m(bx, bz), func() -> void: D.box(c, "rubble", snappedf(bx, 0.5) - w, 0.0 if t > 0 else -0.5, snappedf(bz, 0.5) - w, snappedf(bx, 0.5) + w, float(t + 1) * br * 0.55, snappedf(bz, 0.5) + w * 0.8))
			c.take(bx, bz, br, br)
	Own.about(c, Vector2(0.0, 7.0), Vector2(5.0, 1.5), Vector2(14.0, 5.0), c.rint(1, 2), PackedVector2Array([Vector2(0.0, 14.0), Vector2(0.0, 0.0), foot, Vector2(0.0, 0.0), Vector2(-side * (hw - 1.6), 4.0), Vector2(0.0, 3.0), Vector2(side * 5.2, 6.0)]), 1.7)
	D.weather(c, spec, 0.3)
	D.hook(c, "dig", side * 5.2, 6.0)


## The rock: a back, two shoulders and the brow over all, in ledges of half a metre, darker where the water runs down.
static func _rock(c: PoiCanvas, hw: float, top: float, lie: Vector3, ends: Vector4) -> void:
	const G := 4
	var sd := c.seed_v
	var i0 := c.vi(-15.7) & ~3
	for k in range(c.vk(-7.9) & ~3, c.vk(7.4), G):
		for i in range(i0, c.vi(15.7), G):
			var x := float(i + 2 - c.cx) * 0.125
			var z := float(k + 2 - c.cz) * 0.125
			var n := VoxelVolume.value_noise(floorf(x * 0.5) * 0.7 + 30.0, floorf(z * 0.5) * 0.7 + 30.0, sd)
			var n2 := VoxelVolume.value_noise(floorf(x * 0.5) * 1.3 + 30.0, 5.0, sd + 4)
			var n3 := VoxelVolume.value_noise(floorf(x * 0.25) * 1.3 + 50.0, floorf(z * 0.25) * 1.3 + 50.0, sd + 9)
			var hi := top + 2.6 + roundf(n3 * 2.0) * 0.5 - maxf(floorf(absf(x - lie.x) * 0.5) * 2.0 - 6.0, 0.0) * lie.y - maxf(floorf(absf(x)) - 11.0, 0.0) * 0.4 - maxf(floorf(z * 0.5) * 2.0 + 2.0, 0.0) * 0.5
			# Its ends and its back are never cut to a line.
			if x < -ends.x + n * 2.0 or x > ends.y - n * 2.0:
				continue
			var lo := 0.0
			var inside := absf(x) < hw - 0.8 * n and z > DEEP
			if inside:
				# The roof of the hollow comes down to the back and to the sides in steps.
				var arch := 1.0 - pow(absf(x) / hw, 2.4)
				lo = 4.6 + (top - 4.6) * clampf(arch, 0.0, 1.0) * clampf((z - DEEP) / 3.0 + 0.55, 0.0, 1.0)
				if z > 0.8 + lie.z + n2 * 1.1:
					continue                                  # past the brow: open sky
			elif z > (ends.z if x < 0.0 else ends.w) - n2 * 1.4 - maxf(absf(x) - hw, 0.0) * 0.4:
				continue
			var y0 := c.gy if not inside else c.vy(floorf(lo))
			var y1 := c.vy(floorf(hi * 2.0) * 0.5)
			var y := y0
			while y < y1:
				var row := (y - c.gy + 408) / 12
				var e := mini((y - c.gy + 408) / 12 * 12 + 11 - 408 + c.gy, y1 - 1)
				c.fill_id(c.shade("rubble", row, 1), i, y, k, i + G - 1, e, k + G - 1)
				y = e + 1
	# Its floor, trodden.
	var pid := c.shade("path", 2)
	for b in range(c.vk(DEEP), c.vk(4.8) + 1):                # whole under the houses, and frayed out over the forecourt
		var z := float(b - c.cz) * 0.125
		var out := (z - 1.6) / 2.0
		for a in range(c.vi(-hw), c.vi(hw) + 1):
			if z > 1.2 and c.ground_at(a, b) < c.gy - 1:        # on a slope the steps go down from here
				continue
			if c.vol.get_voxel(a, c.gy, b) == 0 and D.frayed(c, a / 4 * 4, b / 4 * 4, out + (VoxelVolume.value_noise(float(a) / 12.0, 4.0, c.seed_v + 8) - 0.5) * (1.1 if z > 1.2 else 0.0)):
				c.fill_id(pid, a, c.gy, b, a, c.gy, b)
				c.raise(a, b, c.gy + 1)


## The gate in the back wall: pillars left standing in the rock, a lintel of three stones, the dark. The hold's own gate goes here.
static func _gate(c: PoiCanvas) -> void:
	D.box(c, "stone", -2.25, 0.125, DEEP - 0.1, 2.25, 5.5, DEEP + 0.6)
	D.cut(c, -1.375, 0.125, DEEP, 1.375, 4.5, DEEP + 0.7)
	D.box(c, "dark", -1.375, 0.125, DEEP - 0.2, 1.375, 4.5, DEEP)
	for s: float in [-2.25, 1.5]:
		D.box(c, "stone2", s, 0.125, DEEP + 0.6, s + 0.75, 4.5, DEEP + 0.85)
	D.box(c, "stone2", -2.5, 4.5, DEEP + 0.5, 2.5, 5.0, DEEP + 0.95)
	for q in 5:
		D.box(c, "dark", -1.75 + float(q) * 0.75, 4.625, DEEP + 0.95, -1.5 + float(q) * 0.75, 4.875, DEEP + 1.0)
	c.hook("mouth", Vector3(0.0, 0.125, DEEP + 1.2), 0.0)


## Rooms: `x0, x1` across, `z1` their front, `f` the floor they stand on, one storey each.
static func _houses(c: PoiCanvas, side: float, hw: float, worn: float, spec: Dictionary) -> void:
	var a := side * 3.0
	# The higher side: a row at the back, a row on its roofs, and one more by the wall.
	_room(c, a, side * 6.0, DEEP, -3.0, 0, 1, worn, side)
	_room(c, side * 6.0, side * 9.0, DEEP, -3.0, 0, 2, worn, side)
	_room(c, side * 9.0, side * (hw + 0.4), DEEP, -4.0, 0, 3, worn, side)
	if c.h(4, 71) < 0.75:
		_room(c, side * 6.0, side * 9.0, DEEP, -5.0, 1, 4, worn, side)
	if c.h(5, 71) < 0.35 and hw > 12.8:
		_room(c, side * 9.0, side * 11.5, DEEP, -5.0, 1, 8, worn, side)
	if c.h(6, 71) < 0.3:                                    # a third storey, up against the roof of the hollow
		_room(c, side * 3.5, side * 6.0, DEEP, -6.0, 2, 9, worn, side)
	_room(c, side * 3.5, side * 6.0, DEEP, -5.0, 1, 5, worn, side)
	# The lower side: one row, and the tower.
	_room(c, -a, -side * 6.5, DEEP, -4.0, 0, 6, worn, -side)
	if c.h(7, 71) < 0.75:
		_room(c, -side * 6.5, -side * 9.5, DEEP, -4.5, 0, 7, worn, -side)
	if c.h(8, 71) < 0.3:
		_room(c, -a, -side * 6.5, DEEP, -5.0, 1, 10, worn, -side)
	_tower(c, -side * (hw - 2.6), -4.4, worn)
	# The stair of single courses to the first roofs, along the front, its ladder beside it: new wood.
	var n := c.vn(UP)
	for t in n:
		var x := side * (11.4 - float(t) * 0.25)
		D.box(c, "wall", minf(x, x - side * 0.25), 0.125, -3.0, maxf(x, x - side * 0.25), 0.25 + float(t) * 0.125, -1.9)
	D.box(c, "wall", minf(side * 5.3, side * 5.95), 0.125, -3.0, maxf(side * 5.3, side * 5.95), 0.125 + UP, -1.9)      # its head: a place to stand
	_ladder(c, side * 4.0, -3.0, 0.125, 3.4, true)
	_ladder(c, side * 8.6, -4.75, UP + 0.125, 2.9, c.r01() < 0.5)
	_ladder(c, -side * 5.0, -4.05, 0.125, 3.2, false)
	var roof := UP + 0.125
	c.hook("act:view", Vector3(side * 4.2, roof, -3.4), 0.0)
	c.hook("person:lookout", Vector3(side * 5.4, roof, -3.7), 0.0)
	# His fire on the roof, in a ring of stones: that is what one sees of them at dusk.
	D.box(c, "stone", side * 7.4 - 0.5, roof, -4.1, side * 7.4 + 0.5, roof + 0.25, -3.2)
	D.box(c, "ember", side * 7.4 - 0.25, roof + 0.25, -3.9, side * 7.4 + 0.25, roof + 0.375, -3.4)
	c.lamp_light("ember", Vector3(side * 7.4, roof + 1.0, -3.6), 1.5, 14.0)
	c.flame(Vector3(side * 7.4, roof + 0.375, -3.65), 0.6)
	c.hook("smoke", Vector3(side * 7.4, roof + 0.6, -3.65))
	# Past the doors (whoever stands in the first room comes out by its own), up the stair and into a room on the roofs.
	for w: Vector3 in [Vector3(4.6, 0.125, -1.0), Vector3(11.7, 0.125, -1.2), Vector3(11.1, 0.375, -2.45), Vector3(8.6, 1.625, -2.45), Vector3(5.65, roof, -2.45), Vector3(4.9, roof, -4.3)]:
		c.hook("way", Vector3(side * w.x, w.y, w.z))
	c.hook("inside", Vector3(side * 4.9, roof, -6.0))
	# What is to be found: jars set down before the first door.
	var mx := side * 4.6
	c.hook("act:search", Vector3(mx, 0.125, -2.3), PI)
	for q in 4:
		D.pot(c, mx + side * (0.9 - float(q) * 0.55), DEEP + 2.6 + float(q % 2) * 0.4, "rust", not D.used(spec, "robbed") or q == 3, 0.125)
	if D.used(spec, "robbed"):
		D.box(c, "hide", mx - 0.5, 0.125, -5.9, mx + 0.4, 0.25, -5.2)
	if D.used(spec, "view"):
		D.box(c, "stone", side * 3.6 - 0.2, roof - 0.125, -3.5, side * 3.6 + 0.2, roof + 0.125, -3.3)


static func _room(c: PoiCanvas, xa: float, xb: float, z0: float, z1: float, f: int, q: int, worn: float, s: float) -> void:
	var x0 := minf(xa, xb)
	var x1 := maxf(xa, xb)
	var y := 0.125 + float(f) * UP
	var h := UP
	var broken := q not in [1, 2, 5] and c.h(q, 61) < 0.2 + worn * 0.35
	c.fill_id(c.shade("wall", q, 1), c.vi(x0), c.vy(y), c.vk(z0), c.vi(x1) - 1, c.vy(y + h) - 1, c.vk(z1) - 1)
	D.cut(c, x0 + 0.375, y, z0, x1 - 0.375, y + h - 0.25, z1 - 0.375)
	D.box(c, "path", x0 + 0.25, y + h - 0.125, z0, x1 - 0.25, y + h, z1 - 0.25)
	# Beam ends in a row, the door like a T, a small window.
	var n := int((x1 - x0) / 0.5)
	for b in range(1, n) if q not in [1, 2, 3] else []:      # none over the stair: one would stand on them
		D.box(c, "deadwood", x0 + float(b) * 0.5, y + h - 0.375, z1, x0 + float(b) * 0.5 + 0.125, y + h - 0.25, z1 + 0.25)
	var dx := (x0 + x1) * 0.5
	if q not in [2, 3]:                                # behind the stair there is none
		D.cut(c, dx - 0.5, y, z1 - 0.4, dx + 0.5, y + 2.0, z1 + 0.05)
		D.cut(c, dx - 0.75, y + 1.125, z1 - 0.4, dx + 0.75, y + 2.0, z1 + 0.05)
	if x1 - x0 > 2.8:
		D.cut(c, x0 + 0.6, y + 1.25, z1 - 0.4, x0 + 0.9, y + 1.625, z1 + 0.05)
	if broken:
		for t in 5:
			var u := c.rrange(0.0, 0.8)
			D.cut(c, lerpf(x0, x1, u), y + h - c.rrange(0.5, 1.6), z1 - 0.5, lerpf(x0, x1, u) + 0.9, y + h + 0.1, z1 + 0.3)
		D.cut(c, x0 + 0.5, y + h - 0.3, z1 - 1.8, x1 - 0.5, y + h, z1 - 0.3)
		c.blob("rubble", Vector3(c.vi(dx + s), c.vy(y) - 1, c.vk(z1 + 0.2)), Vector3(6.0, 4.0, 3.0), 0.3, true)


static func _tower(c: PoiCanvas, x: float, z: float, worn: float) -> void:
	var ci := c.vi(x)
	var ck := c.vk(z)
	var id_v := c.shade("wall", 9, 2)
	var hv := 5.6 + c.r01() * 0.9 - worn * 0.8
	c.vol.fill_cone(Vector3(ci, c.vy(0.125), ck), hv * 8.0, 15.0, 12.5, PackedInt32Array([id_v]), 0.0, 1, false)
	c.vol.fill_cone(Vector3(ci, c.vy(hv - 1.0), ck), 12.0, 10.0, 10.0, PackedInt32Array([0]), 0.0, 1, false)
	D.box(c, "dark", x - 0.375, 1.25, z + 1.6, x + 0.375, 2.5, z + 1.95)
	for q in 3:
		D.box(c, "dark", x - 0.6 + float(q) * 0.55, 3.75 + float(q % 2) * 0.6, z + 1.35, x - 0.35 + float(q) * 0.55, 4.1 + float(q % 2) * 0.6, z + 1.75)
	for b in 4:
		D.box(c, "deadwood", x - 0.75 + float(b) * 0.5, 3.125, z + 1.2, x - 0.875 + float(b) * 0.5, 3.25, z + 2.0)


## Two poles and their rungs leaning on a wall; an old one has lost most of them.
static func _ladder(c: PoiCanvas, x: float, z: float, y: float, hv: float, fresh: bool) -> void:
	var role := "plank" if fresh else "deadwood"
	for s: float in [-0.25, 0.25]:
		D.rod(c, role, Vector3(x + s, y, z + 0.55), Vector3(x + s, y + hv, z), 1)
	for q in range(1, int(hv / 0.375)):
		if not fresh and c.h(q, int(x * 8.0), 9) < 0.55:
			continue
		var t := float(q) * 0.375 / hv
		D.box(c, role, x - 0.25, y + float(q) * 0.375, z + 0.55 * (1.0 - t), x + 0.375, y + float(q) * 0.375 + 0.125, z + 0.55 * (1.0 - t) + 0.125)


## A kiva: the round roof of a room below, a hole in it, and the ladder's poles standing out against the sky.
static func _kiva(c: PoiCanvas, x: float, z: float, opened: bool) -> void:
	var ci := c.vi(x)
	var ck := c.vk(z)
	c.vol.fill_cone(Vector3(ci, c.vy(0.125), ck), 2.0, 15.0, 15.0, PackedInt32Array([c.shade("wall", 4)]), 0.0, 1, false)
	c.vol.fill_cone(Vector3(ci, c.vy(0.25), ck), 1.0, 12.0, 12.0, PackedInt32Array([c.shade("path", 1)]), 0.0, 1, false)
	c.fill("dark", ci - 3, c.vy(0.25), ck - 3, ci + 2, c.vy(0.25), ck + 2)
	for s: int in [-2, 1]:
		D.line(c, "plank", Vector3(ci + s, c.vy(0.25), ck), Vector3(ci + s, c.vy(3.2), ck - 5), 1)
	for q in 5:
		c.fill("plank", ci - 2, c.vy(0.7 + float(q) * 0.45), ck - int((0.45 + float(q) * 0.45) * 1.7), ci + 1, c.vy(0.7 + float(q) * 0.45), ck - int((0.45 + float(q) * 0.45) * 1.7))


## Hands and beasts painted on the shoulder of the rock, dulled by smoke until somebody wipes them.
static func _signs(c: PoiCanvas, x: float, clean: bool) -> void:
	var role := "bone" if clean else "rust"
	var z := 3.05
	D.box(c, "stone", x - 1.4, 0.0, z - 1.2, x + 1.4, 3.0, z)
	var i := c.vi(x)
	var k := c.vk(z)
	var y := c.vy(1.5)
	for h: int in [-8, -2, 5]:                                  # three hands
		c.fill(role, i + h, y, k, i + h + 2, y + 2, k)
		for f in 3:
			c.fill(role, i + h + f, y + 3, k, i + h + f, y + 4 + f % 2, k)
	c.fill(role, i - 7, y + 9, k, i + 1, y + 10, k)              # a long-horned beast
	for l: int in [-7, -5, -1, 1]:
		c.fill(role, i + l, y + 7, k, i + l, y + 8, k)
	D.line(c, role, Vector3(i + 2, y + 11, k), Vector3(i + 5, y + 13, k), 1)
	D.line(c, role, Vector3(i + 2, y + 10, k), Vector3(i + 6, y + 11, k), 1)
	D.hook(c, "act:read", x, z + 1.0, 0.0, PI)
