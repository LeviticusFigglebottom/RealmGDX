extends RefCounted
## The plague pit: a hurdle fence with a gap in it, a bank of thrown earth, and in the bank the pit, white with lime, wrapped
## shapes in rows under it. Before it stands the warning post, taller than two men: a board with the white mark, a black rag, a
## skull, a cracked bell. By seed a round pit, a long trench or two, with the tub, the barrow and the burnt heap of what they
## wore. Buried, the pit is closed with earth and there is a posy at the post; searched, the lime is broken and a shroud lies
## open; the looters driven off, the hurdles are up again.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := D.used(spec, "laid")
	var torn := D.used(spec, "robbed")
	var mended := D.used(spec, "cleared")
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var plan := c.rint(0, 2)
	var pits: Array[Vector4] = []                            # x, z, half breadth, half depth
	match plan:
		0: pits = [Vector4(c.rrange(-2.0, 2.0), -1.8, c.rrange(2.4, 3.9), c.rrange(2.2, 3.5))]
		1: pits = [Vector4(c.rrange(-1.2, 1.2), c.rrange(-2.8, -1.6), c.rrange(4.0, 6.2), c.rrange(1.3, 2.1))]
		_: pits = [Vector4(-c.rrange(2.5, 3.4), c.rrange(-3.0, -1.6), c.rrange(1.3, 2.2), c.rrange(1.8, 3.8)), Vector4(c.rrange(2.5, 3.8), c.rrange(-3.4, -1.4), c.rrange(1.3, 2.2), c.rrange(1.8, 3.6))]
	var hv := c.rrange(0.9, 1.3)
	var in_pit := func(x: float, z: float) -> float:          # under 0: inside one
		var best := 99.0
		for p in pits:
			var q := Vector2(absf(x - p.x) - p.z + 0.8, absf(z - p.y) - p.w + 0.8)
			best = minf(best, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 0.8)
		return best
	D.land(c, Rect2(-10.0, -9.0, 20.0, 18.0), func(x: float, z: float) -> float:
		var d: float = in_pit.call(x, z)
		if laid:
			return clampf(1.5 - maxf(d + 1.0, 0.0) * 0.8, 0.0, 1.0)
		if d < 0.0:
			return 0.25
		if d < 1.6 and not (z > pits[0].y and absf(x - pits[0].x) < 1.1):
			return hv * (1.0 - absf(d - 0.6) / 1.1)
		return 0.0, "soil", "soil")
	for p in pits:                                          # what the spades threw lies thin all round, and thins out
		D.churn(c, "soil", p.x, p.y, p.z + 3.0, p.w + 2.8, 0.7)
	if not laid:
		_lime(c, pits, in_pit, torn)
	else:
		D.churn(c, "ground", 0.0, -2.0, 4.5, 2.4, 1.0)
		if torn:                                            # closed, and dug into again
			var tx := pits[0].x - 0.9
			var tz := pits[0].y + pits[0].w - 0.6
			c.blob("soil", Vector3(c.vi(tx - 0.9), c.ground_m(tx - 0.9, tz) + 1, c.vk(tz)), Vector3(5.0, 3.0, 5.0), 0.1, true)
			c.fill("dark", c.vi(tx) - 3, c.ground_m(tx, tz), c.vk(tz) - 2, c.vi(tx) + 2, c.ground_m(tx, tz), c.vk(tz) + 2)
	_fence(c, mended or D.wear(spec) < 0.3, side)
	_post(c, side * 1.9, 5.0, spec)
	_tools(c, side, laid)
	var ways := PackedVector2Array([Vector2(0.0, 10.0), Vector2(0.0, 6.2), Vector2(side * 1.0, 6.0), Vector2(0.0, 6.2), Vector2(pits[0].x, pits[0].y + pits[0].w + 1.5), Vector2(0.0, 6.2), Vector2(-side * 3.4, 4.6)])
	var tree := Vector2(-side * c.rrange(5.5, 8.6), c.rrange(-7.4, -5.6))
	D.snag(c, tree.x, tree.y, c.rrange(3.2, 5.0))
	D.crows(c, tree.x, tree.y, 2, 1.2)
	c.take(side * 5.6, 4.9, 1.1, 1.1)
	Own.pick(c, ["bell", "lamp", "wheel", "masks", "cage", "pyre", "chair", "head"], side * c.rrange(6.4, 8.4), c.rrange(-6.8, -4.8))
	if int(spec.get("rev", RegionSwitch.GROUNDED)) >= RegionSwitch.GROUNDED:
		_stakes(c, pits, in_pit, Vector2(side * 1.9, 5.0))
	Own.about(c, Vector2.ZERO, Vector2(7.5, 6.5), Vector2(9.6, 9.0), c.rint(2, 6), ways, 1.4)
	D.weather(c, spec, 0.25)
	var p0 := pits[0]
	var gz := p0.y + p0.w + 1.5
	D.hook(c, "act:names", side * 1.0, 6.0, 0.0, PI)
	D.hook(c, "act:bury", p0.x + 0.9, gz, 0.0, PI)
	D.hook(c, "act:search", p0.x - 0.9, gz, 0.0, PI)
	D.hook(c, "act:drive", -side * 3.4, 4.6, 0.0, PI)
	D.hook(c, "dig", side * 5.6, 4.9)


static func _clear(c: PoiCanvas, p: Vector2) -> bool:
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var i := c.vi(p.x) + dx
			var k := c.vk(p.y) + dz
			for y in range(c.ground_at(i, k) + 3, c.ground_at(i, k) + 16):
				if c.vol.get_voxel(i, y, k) != 0:
					return false
	return true


## Five places round the pit, each with room to stand before it, that nothing else takes: `stake:0` to `stake:4` (cloud Y sets the names there).
static func _stakes(c: PoiCanvas, pits: Array[Vector4], in_pit: Callable, post: Vector2) -> void:
	var from := Vector2(pits[0].x, pits[0].y) if pits.size() == 1 else Vector2(0.0, pits[0].y)
	var found := PackedVector2Array()
	for apart: float in [2.4, 1.8, 1.4]:
		for q in 24:                                              # from the front, left and right in turn, to the back
			if found.size() == 5:
				break
			var a := PI * 0.5 + (0.45 + 0.22 * floorf(float(q) * 0.5)) * (1.0 if q % 2 == 0 else -1.0)
			var f := Vector2(cos(a), sin(a))
			var r := 1.0
			while r < 9.0 and float(in_pit.call(from.x + f.x * r, from.y + f.y * r)) < 1.9:
				r += 0.125
			var p := from + f * r
			if absf(p.x) > c.half.x - 1.8 or absf(p.y) > c.half.y - 1.8 or p.distance_to(post) < 1.6 or not c.is_free(p.x, p.y, 0.5, 0.5):
				continue
			if absf(c.ground_m(p.x, p.y) - c.ground_m(p.x + f.x * 0.5, p.y + f.y * 0.5)) > 3:
				continue
			if not _clear(c, p):
				continue
			var near := false
			for o in found:
				near = near or o.distance_to(p) < apart
			if not near:
				found.append(p)
	for n in found.size():
		var s := found[n]
		c.take(s.x, s.y, 0.7, 0.7)
		D.hook(c, "stake:%d" % n, s.x, s.y, 0.0, atan2(s.x - from.x, s.y - from.y))


static func _lime(c: PoiCanvas, pits: Array[Vector4], in_pit: Callable, torn: bool) -> void:
	var bare := c.gore != "full" or torn                 # one at least lies as he fell
	for p in pits:
		D.churn(c, "bone", p.x, p.y, p.z * 1.05, p.w * 1.05, 0.15)
		D.churn(c, "bone", p.x - 0.3, p.y - 0.2, p.z * 0.9, p.w * 0.85, 0.4)
		if c.gore == "off":
			continue
		var n := int(p.z * 2.0 / 0.72)
		for q in n:
			var x := p.x - p.z + 0.6 + float(q) * 0.72
			for r in maxi(int(p.w), 1):
				var z := p.y - p.w + 1.2 + float(r) * 2.05
				if float(in_pit.call(x, z)) > -0.7 or c.h(q, r, 5) < 0.3:
					continue
				if c.gore == "full" and (c.h(q, r, 6) < 0.4 or not bare) or torn and q == n / 2 and r == 0:
					bare = true
					D.fallen_man(c, x, z, c.gore == "full" and not torn)
				else:
					D.shroud(c, x, z)
				if c.h(q, r, 7) < 0.5:
					c.fill("bone", c.vi(x) - 2, c.ground_m(x, z) + 3, c.vk(z) - 3, c.vi(x) + 1, c.ground_m(x, z) + 3, c.vk(z) + 3)
	if torn:
		D.churn(c, "soil", pits[0].x - 0.6, pits[0].y + pits[0].w - 0.7, 0.9, 0.6, 0.2)
		D.churn(c, "soil", pits[0].x - 0.9, pits[0].y + pits[0].w + 0.7, 0.8, 0.5, 0.2)


## Hurdles between stakes on three sides, open in front; gone to gaps unless somebody has put them up again.
static func _fence(c: PoiCanvas, whole: bool, side: float) -> void:
	var a := Vector2(c.rrange(7.8, 9.8), c.rrange(6.8, 8.6))
	var line: Array[Vector2] = [Vector2(-3.4, a.y), Vector2(-a.x, a.y), Vector2(-a.x + c.rrange(-0.2, 2.6), -a.y - 0.4), Vector2(a.x - c.rrange(-0.2, 2.6), -a.y - 0.4), Vector2(a.x, a.y), Vector2(3.4, a.y)]
	var q := 0
	for s in line.size() - 1:
		var n := maxi(int(line[s].distance_to(line[s + 1]) / 1.75), 1)
		for t in n:
			q += 1
			var p0 := line[s].lerp(line[s + 1], float(t) / float(n))
			var p1 := line[s].lerp(line[s + 1], float(t + 1) / float(n))
			var i0 := c.vi(p0.x)
			var k0 := c.vk(p0.y)
			var g := c.ground_at(i0, k0)
			c.fill("deadwood", i0, g - 3, k0, i0 + 1, g + 9, k0 + 1)
			if not whole and c.h(q, 31) < 0.35:
				continue
			var hv := 7 if whole or c.h(q, 32) < 0.6 else 3
			for y in range(1, hv, 2):
				var i1 := c.vi(p1.x)
				var k1 := c.vk(p1.y)
				D.line(c, "timber" if whole and c.h(q, 33) < 0.5 else "deadwood", Vector3(i0, g + y, k0), Vector3(i1, c.ground_at(i1, k1) + y, k1), 1)


static func _post(c: PoiCanvas, x: float, z: float, spec: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var t := g + c.rint(8, 12) * 4                       # seen over the hurdles from afar, on some higher than on others
	c.fill("timber", i - 1, g - 4, k - 1, i + 1, t, k + 1)
	c.fill("timber", i - 9, t - 5, k, i + 9, t - 4, k + 1)
	D.line(c, "timber", Vector3(i, t - 12, k), Vector3(i + 7, t - 5, k), 1)
	# The board: a white saltire on black.
	c.fill("dark", i - 6, g + 12, k + 2, i + 6, g + 22, k + 2)
	for s in range(-4, 5):
		c.fill("bone", i + s, g + 17 + s, k + 3, i + s, g + 17 + s, k + 3)
		c.fill("bone", i - s, g + 17 + s, k + 3, i - s, g + 17 + s, k + 3)
	# A black rag from one arm, the bell from the other.
	for w in 6:
		c.fill("dark", i - 9 + w, t - 18 + int(c.h(w, 3) * 6.0), k, i - 9 + w, t - 6, k)
	c.fill("rust", i + 7, t - 9, k - 1, i + 9, t - 7, k + 1)
	c.fill("rust", i + 8, t - 6, k, i + 8, t - 6, k)
	if c.gore != "off":
		c.fill("bone", i - 1, t + 1, k - 1, i + 1, t + 3, k + 1)
		c.fill("dark", i - 1, t + 2, k + 2, i - 1, t + 2, k + 2)
		c.fill("dark", i + 1, t + 2, k + 2, i + 1, t + 2, k + 2)
	c.fill("stone", i - 3, g - 2, k - 3, i + 3, g + 1, k + 3)
	# A lantern on a nail: the town still sends somebody to fill it.
	c.fill("lamp", i - 4, g + 26, k + 2, i - 3, g + 28, k + 3)
	c.fill(D.IRON, i - 4, g + 29, k + 1, i - 3, g + 29, k + 3)
	c.lamp_light("lamp", c.at_m(i - 4, g + 27, k + 6), 0.9, 8.0)
	# Nobody wrote the names: strokes for the number, on a slat under the board.
	c.fill("plank", i - 6, g + 7, k + 2, i + 6, g + 10, k + 2)
	for q in 5:
		c.fill("bone" if D.used(spec, "names") else "deadwood", i - 5 + q * 2, g + 8, k + 3, i - 5 + q * 2, g + 9, k + 3)
	if D.used(spec, "laid"):
		D.posy(c, x, z + 0.75, 9)
	c.take(x, z, 0.8, 0.8)


## The tub of lime, the barrow, a spade in the bank; the black ring where their clothes were burnt.
static func _tools(c: PoiCanvas, side: float, laid: bool) -> void:
	var i := c.vi(-side * 4.9)
	var k := c.vk(4.2)
	var g := c.ground_at(i, k)
	c.vol.fill_cone(Vector3(i, g, k), 7.0, 5.2, 5.2, PackedInt32Array([c.shade("plank", 3)]), 0.0, 1, false)
	c.vol.fill_cone(Vector3(i, g + 5, k), 3.0, 4.0, 4.0, PackedInt32Array([c.shade("bone", 1)]), 0.0, 1, false)
	var bx := c.vi(side * 6.8)
	var bk := c.vk(2.6)
	var bg := c.ground_at(bx, bk)
	c.fill("plank", bx - 5, bg + 3, bk - 3, bx + 4, bg + 3, bk + 2)
	for s: int in [-3, 2]:
		c.fill("plank", bx - 5, bg + 4, bk + s, bx + 4, bg + 5, bk + s)
		c.fill("timber", bx - 10, bg + 4, bk + s, bx - 5, bg + 4, bk + s)
		c.fill("timber", bx - 4, bg, bk + s, bx - 4, bg + 2, bk + s)
	D.wheel(c, Vector3(bx + 6, bg + 3, bk), 3.0, true)
	c.fill("timber", bx + 4, bg + 3, bk, bx + 6, bg + 3, bk)
	if not laid:
		D.shroud(c, side * 6.7, 2.55, true, float(bg + 4 - c.gy) / 8.0)
	D.churn(c, "char", -side * 7.2, 0.4, 1.5, 1.4, 0.3)
	for q in 5:
		var px := c.vi(-side * 7.2) + c.rint(-5, 5)
		var pk := c.vk(0.4) + c.rint(-5, 5)
		c.fill("char" if q % 2 == 0 else "cloth", px, c.ground_at(px, pk), pk, px + 2, c.ground_at(px, pk) + 1, pk + 2)
	c.take(-side * 4.9, 4.2, 0.8, 0.8)
