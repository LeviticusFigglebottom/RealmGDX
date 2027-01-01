extends RefCounted
## The kurgan: a grave mound of the horse-lords on open grass. A great turfed mound inside a kerb of set stones, a crown of
## horse-tail standards or an offering cairn on top, a sunk way between stone cheeks into its foot, closed by a slab, and
## beside it the stone guardian, a cup in its hands and its face worn blank; from its feet a file of small stones runs out
## over the grass, one for each enemy its lord killed. By seed one round mound, a mound with a lesser one leaning on it (the
## wife, the heir, the horses), or a long one of two burials. Robbed: the slab lies broken, spoil on both sides, and behind
## it the log chamber can be entered. Tended: strips on the standard, a bowl and flowers at the guardian's feet.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")


const FOOT := 8.0                # where the mound's foot meets the way in


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var robbed := D.used(spec, "robbed")
	var open := not robbed and PoiBody.marked(spec, "open")     # the slab stands beside the door, whole: he rides tonight (cloud Y)
	var plan := c.rint(0, 2)
	var r := c.rrange(9.0, 12.2) if plan != 1 else c.rrange(8.4, 10.0)
	var hv := r * c.rrange(0.28, 0.42)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var sunk := c.rrange(0.5, 1.4) if D.wear(spec) > 0.6 else 0.0
	var zf := FOOT
	var squash := c.rrange(1.0, 1.35) if plan != 2 else 1.0       # an oval, lying any way
	var lay := c.rrange(0.0, PI)
	var foot := func(a: float) -> float:                     # from the middle to the foot, that way
		var u := Vector2(cos(a), sin(a)).rotated(-lay)
		return r / Vector2(u.x * squash, u.y).length()
	var mc := Vector2(0.0, zf - float(foot.call(PI * 0.5)))
	var z0 := zf - c.rrange(4.0, 4.8)                      # where the sunk way ends at the slab
	# Lesser mounds leaning on it: the wife, the heir, the horses; none, or up to three, anywhere but before the way in.
	var lesser: Array[Vector3] = []
	for q in ([0, 1, 1, 2, 3][c.rint(0, 4)] as int if plan != 1 else c.rint(1, 3)):
		var a7 := -PI * 0.5 + c.rrange(-1.9, 1.9)
		var sr := c.rrange(2.6, 5.0)
		var at := mc + Vector2(cos(a7), sin(a7)) * (float(foot.call(a7)) + sr * 0.35)
		if absf(at.x) + sr < 17.4 and absf(at.y) + sr < 17.4:
			lesser.append(Vector3(at.x, at.y, sr))
	var sd := c.seed_v
	var up := PackedVector2Array([Vector2(side * 2.2, zf + 1.6), Vector2(side * 6.6, zf - 2.4), Vector2(side * 7.0, mc.y + 1.5), Vector2(side * 4.2, mc.y - 2.4), Vector2(side * 0.9, mc.y - 1.2)])
	var rule := func(x: float, z: float) -> float:
		var e := Vector2(x - mc.x, z - mc.y)
		if plan == 2:
			e.x = signf(e.x) * maxf(absf(e.x) - 3.0, 0.0) * 1.12
		var n := VoxelVolume.value_noise(x * 0.35 + 40.0, z * 0.35 + 40.0, sd + 3) - 0.5
		var u := e.rotated(-lay)
		var y := _dome(Vector2(u.x * squash, u.y).length() / (r + n * 1.2), hv)
		y -= sunk * exp(-e.length_squared() / 5.0)
		for l in lesser:
			y = maxf(y, _dome((Vector2(x, z) - Vector2(l.x, l.y)).length() / (l.z + n), l.z * 0.42))
		if D.near_way(up, Vector2(x, z)) < 0.8:                 # the worn way is a graded one: a foot up for two along
			y = minf(y, D.run_to(up, Vector2(x, z)) * 0.42)
		if z > z0 and absf(x) < 0.75:
			return 0.0
		return y if y > 0.06 else 0.0
	D.land(c, Rect2(-c.half.x, -c.half.y, c.half.x * 2.0, c.half.y * 2.0), rule, "ground", "soil", "", [], 4, 2, func(x: float, z: float) -> bool: return D.near_way(up, Vector2(x, z)) < 0.8)
	_kerb(c, mc, foot, r, plan, z0, D.wear(spec))
	for l in lesser:
		for q in 12:
			var a := float(q) * TAU / 12.0
			if c.r01() < 0.6:
				D.stone(c, l.x + cos(a) * l.z, l.y + sin(a) * l.z, 0.3, 0.3)
	D.on(c, c.ground_m(0.0, z0 + 0.8), func() -> void:
		_way_in(c, z0, zf, robbed, open)
		if robbed or open:
			_chamber(c, z0, spec)
			c.hook("inside", Vector3(0.0, 0.125, z0 - 1.6))
			for w: float in [1.4, 0.0]:
				c.hook("way", Vector3(0.0, 0.0, z0 + w)))
	if robbed:
		var heap := Vector2(-side * 3.7, zf + 3.0)
		var hg := c.ground_m(heap.x, heap.y)
		c.blob("soil", Vector3(c.vi(heap.x), hg, c.vk(heap.y)), Vector3(12.0, 7.0, 10.0), 0.1, true)
		c.blob("soil", Vector3(c.vi(heap.x - side * 0.9), hg, c.vk(heap.y + 1.1)), Vector3(8.0, 4.0, 7.0), 0.1, true)
		c.fill("timber", c.vi(heap.x), hg + 6, c.vk(heap.y), c.vi(heap.x), hg + 17, c.vk(heap.y))
		c.fill("timber", c.vi(heap.x) - 1, hg + 17, c.vk(heap.y), c.vi(heap.x) + 1, hg + 17, c.vk(heap.y))
	# The worn way up, round the flank and over the shoulder to the crown.
	D.trail(c, up, 0.9)
	D.tufts(c, mc.x, mc.y, r * 1.05, 90, "ground", 3, up)
	_crown(c, mc, spec)
	var gp := Vector2(side * 1.9, zf + 1.5)
	guardian(c, gp.x, gp.y, c.rrange(2.75, 3.3), D.used(spec, "read"), D.used(spec, "mo_seen"))
	_file(c, side, zf, D.wear(spec), D.used(spec, "read"))
	var row := c.rrange(-0.5, 0.9)
	for q2 in c.rint(0, 5):
		_horse_post(c, side * -(3.4 + float(q2) * 2.0), zf + 0.9 - float(q2) * row, q2, D.wear(spec))
	if D.used(spec, "tended"):
		D.posy(c, gp.x - 0.4, gp.y + 0.8, 7)
		D.posy(c, gp.x + 0.5, gp.y + 0.85, 5)
		D.candle(c, gp.x, gp.y + 0.95)
		c.disc(D.GILT, c.vi(gp.x + 0.15), c.vk(gp.y + 1.35), 1.5, c.ground_m(gp.x + 0.15, gp.y + 1.35), c.ground_m(gp.x + 0.15, gp.y + 1.35), 1)
	# Its own thing by the foot, on the side away from the guardian or behind her; and what lies about on the grass.
	var ways := PackedVector2Array([Vector2(0.0, 18.0), Vector2(0.0, 10.4), Vector2(gp.x, gp.y + 1.5), Vector2(gp.x + side * 1.2, gp.y + 2.9), up[0], Vector2(-side * 0.5, zf + 1.8)])
	Own.pick(c, ["tree", "wheel", "ring", "lamp", "masks", "head", "casque", "pyre"], (-side if c.r01() < 0.5 else side) * c.rrange(7.5, 14.0), c.rrange(10.5, 15.5))
	Own.about(c, Vector2.ZERO, Vector2(12.5, 12.5), Vector2(16.5, 16.5), c.rint(2, 7), ways, 2.0)
	D.weather(c, spec, 0.35)
	D.hook(c, "act:respects", gp.x - side * 0.6, gp.y + 1.5, 0.0, PI)
	D.hook(c, "act:read", gp.x + side * 1.2, gp.y + 2.9, 0.0, PI)
	D.hook(c, "act:rob", 0.0, z0 + 1.6, 0.0, PI)
	D.hook(c, "dig", -side * 0.5, zf + 1.8)                 # before the mouth of the sunk way: in it there is no room for a spade
	D.hook(c, "view", side * 0.9, mc.y - 1.2)
	D.crows(c, mc.x, mc.y - 0.6, 2, 1.5)


static func _dome(d: float, hv: float) -> float:
	if d >= 1.0:
		return 0.0
	var s := clampf((1.0 - d) / 0.8, 0.0, 1.0)
	return hv * (0.45 * s + 0.55 * s * s * (3.0 - 2.0 * s))


static func _kerb(c: PoiCanvas, mc: Vector2, foot: Callable, r: float, plan: int, z0: float, worn: float) -> void:
	var n := int(r * TAU / 1.5)
	var gone := 0.1 + worn * 0.4
	for q in n:
		var a := float(q) * TAU / float(n)
		var p := mc + Vector2(cos(a), sin(a)) * (float(foot.call(a)) - 0.1)
		if plan == 2:
			p.x += signf(cos(a)) * 3.0 - cos(a) * 0.5
		if absf(p.x) < 1.6 and p.y > z0 or c.h(q, 3, 8) < gone:
			continue
		D.stone(c, p.x, p.y, 0.32 + c.h(q, 4) * 0.16, 0.45 + c.h(q, 5) * 0.4)
		c.take(p.x, p.y, 0.4, 0.4)


## The sunk way: two cheeks of dry stone stepping up into the mound, two jamb stones and a lintel, the slab.
static func _way_in(c: PoiCanvas, z0: float, zf: float, robbed: bool, open := false) -> void:
	for k in range(c.vk(z0) - 1, c.vk(zf - 0.4)):
		for s: int in [-1, 1]:
			var i := c.vi(float(s) * 0.75) + (0 if s > 0 else -1)
			var t := maxi(c.ground_at(i + s, k) - c.gy, 3) if c.ground_at(i + s, k) > c.gy else 3
			for y in range(0, t, 2):
				c.fill_id(c.shade("stone", y, (k + (y & 2) * 2) / 5, s), i, c.gy + y, k, i + s, c.gy + mini(y + 1, t - 1), k)
	for s2: int in [-1, 1]:
		D.box(c, "stone", float(s2) * 0.875 - 0.25, 0.0, z0 - 0.375, float(s2) * 0.875 + 0.25, 2.0, z0 + 0.25)
	D.box(c, "stone", -1.25, 2.0, z0 - 0.375, 1.25, 2.375, z0 + 0.375)
	if robbed:
		D.cut(c, -0.625, 0.0, z0 - 1.0, 0.625, 2.0, z0 + 0.25)
		# The slab, broken in two, in the way but not across it.
		D.box(c, "stone2", -0.75, 0.0, z0 + 2.2, -0.375, 0.25, z0 + 3.2)
		D.box(c, "stone2", 0.375, 0.0, z0 + 0.75, 0.75, 1.0, z0 + 1.0)
	elif open:                                                    # slid along the cheek
		D.cut(c, -0.625, 0.0, z0 - 1.0, 0.625, 2.0, z0 + 0.25)
		D.box(c, "stone2", 0.625, 0.0, z0 + 0.375, 0.75, 2.0, z0 + 1.625)
	else:
		D.box(c, "stone2", -0.625, 0.0, z0 - 0.25, 0.625, 2.0, z0)
		# A sign cut in it: a wheel with a rider's knot.
		var y := c.vy(1.25)
		for q in 12:
			var a := float(q) * TAU / 12.0
			c.fill("dark", c.cx + int(roundf(cos(a) * 3.0)), y + int(roundf(sin(a) * 3.0)), c.vk(z0) - 1, c.cx + int(roundf(cos(a) * 3.0)), y + int(roundf(sin(a) * 3.0)), c.vk(z0) - 1)
		c.fill("dark", c.cx, y - 2, c.vk(z0) - 1, c.cx, y + 2, c.vk(z0) - 1)


## The log chamber behind the slab, seen only when somebody has broken in: the lord on his bier, his horse beside him.
static func _chamber(c: PoiCanvas, z0: float, spec: Dictionary) -> void:
	var z1 := z0 - 0.75
	D.box(c, "logwall", -2.1, 0.0, z1 - 4.2, 2.1, 2.5, z1, "bands")
	D.cut(c, -1.75, 0.125, z1 - 3.9, 1.75, 2.125, z1 - 0.25)
	D.cut(c, -0.625, 0.125, z1 - 0.3, 0.625, 2.0, z0 + 0.25)
	D.box(c, "hide", -1.4, 0.0, z1 - 3.4, 1.4, 0.125, z1 - 0.6)
	D.box(c, "timber", -1.625, 0.125, z1 - 3.75, -0.625, 0.5, z1 - 1.5, "bands")
	D.skeleton(c, -1.1, z1 - 2.6, 0.5)
	for q in 3:
		D.pot(c, 1.3, z1 - 0.9 - float(q) * 0.75, "rust", c.r01() < 0.4, 0.125)
	if c.gore != "off":
		var i := c.vi(0.75)
		var k := c.vk(z1 - 3.1)
		for s in range(-4, 5, 2):
			c.fill("bone", i + s, c.gy + 1, k - 2, i + s, c.gy + 3, k + 1)
		c.fill("bone", i - 4, c.gy + 3, k, i + 4, c.gy + 3, k)
		c.fill("bone", i + 5, c.gy + 1, k + 2, i + 6, c.gy + 2, k + 6)
	if not D.did(spec, "rob"):
		c.fill(D.GILT, c.vi(-0.2), c.gy + 1, c.vk(z1 - 1.0), c.vi(-0.1), c.gy + 1, c.vk(z1 - 1.0))


## What stands on the crown, seen from far over the grass: standards of horse tails, or a cairn of offerings with poles.
static func _crown(c: PoiCanvas, mc: Vector2, spec: Dictionary) -> void:
	var tended := D.used(spec, "tended") or D.wear(spec) < 0.25
	var x0 := mc.x
	var z0 := mc.y - 0.6
	var i := c.vi(x0)
	var k := c.vk(z0)
	var g := c.ground_at(i, k)
	if c.r01() < 0.4:
		c.cone("rubble", i, k, g - 1, 10, 9.0, 3.0)
		for q in 6:
			var a := float(q) * TAU / 6.0
			D.stone(c, x0 + cos(a) * 1.1, z0 + sin(a) * 1.1, 0.35, 0.35)
		for q2 in 5:
			var a2 := float(q2) * TAU / 5.0 + 0.4
			var tip := Vector3(i + cos(a2) * 6.0, g + 27 + c.rint(-3, 4), k + sin(a2) * 6.0)
			D.line(c, "deadwood", Vector3(i, g + 5, k), tip, 1)
			if tended or c.r01() < 0.5:
				_strip(c, tip, 5 if tended else 3, "cloth" if q2 % 2 == 0 else "canvas")
	else:
		for q3 in (3 if D.wear(spec) < 0.85 else 1):
			var px := i + (q3 - 1) * 9
			var pk := k - absi(q3 - 1) * 3
			var hv := 26 if q3 == 1 else 20
			c.post("timber", px, pk, g + hv, 1)
			# A gilt spearhead over a ring, and the tail combed out under it, blown to one side.
			c.fill(D.GILT if tended else "rust", px, g + hv + 1, pk, px, g + hv + 4, pk)
			c.fill("rust", px - 1, g + hv + 2, pk, px + 1, g + hv + 2, pk)
			c.disc("timber", px, pk, 2.0, g + hv - 2, g + hv - 2, 1)
			var ln := (13 if q3 == 1 else 10) if tended else 7 + c.rint(0, 3)
			for t in ln:
				var drift := int(float(t * t) / 40.0)
				var wd := 2 if t < 3 else (3 if t < ln - 3 else 1)
				c.fill("hide" if (t / 3) % 3 == 1 else "dark", px - wd + 1 + drift, g + hv - 3 - t, pk - 1, px + wd - 1 + drift, g + hv - 3 - t, pk + 1)
			if tended:
				_strip(c, Vector3(px, g + hv - 1, pk), 8, "cloth")


static func _strip(c: PoiCanvas, at: Vector3, ln: int, role: String) -> void:
	c.fill(role, int(at.x) + 1, int(at.y) - ln, int(at.z), int(at.x) + 1, int(at.y), int(at.z))
	c.fill(role, int(at.x) + 2, int(at.y) - ln + 2, int(at.z), int(at.x) + 2, int(at.y) - 1, int(at.z))


## The stone guardian: a broad figure on a sunk plinth, both hands at a cup before its belly, a belt with a long knife, a
## braid down its back, and a face the weather has taken.
static func guardian(c: PoiCanvas, x: float, z: float, hv: float, clean := false, face := false) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var n := c.vn(hv)
	var hd := 7                                             # the head's height, with its cap
	var sh := n - hd - 1                                    # the shoulders
	c.fill("stone2", i - 6, g, k - 4, i + 5, g, k + 4)
	c.fill("stone2", i - 5, g + 1, k - 3, i + 4, g + 1, k + 3)
	# One block of one stone: a robe, wider at the hem and the shoulders.
	var body := c.shade("stone", i, 7, 7)
	for y in range(2, sh + 1):
		var t := float(y - 2) / float(sh - 2)
		var w := 5 if t < 0.2 or t > 0.66 else 4
		if y >= sh - 1:
			w = 4 - (y - sh + 1)
		c.fill_id(body, i - w, g + y, k - 2, i + w - 1, g + y, k + 1)
	c.fill_id(body, i - 2, g + sh + 1, k - 2, i + 1, g + sh + 1, k + 2)
	# The head: a blank oval under a cap with a rolled brim.
	c.fill_id(body, i - 3, g + sh + 3, k - 2, i + 2, g + n - 2, k + 2)
	c.fill_id(body, i - 2, g + sh + 2, k - 1, i + 1, g + n - 2, k + 3)
	if face:                                                # washed (its moment, "mo_seen"): two eyes under one brow, a nose, a mouth that is about to say something
		c.fill("dark", i - 2, g + n - 4, k + 3, i - 2, g + n - 4, k + 3)
		c.fill("dark", i + 1, g + n - 4, k + 3, i + 1, g + n - 4, k + 3)
		c.fill("stone2", i - 1, g + n - 5, k + 3, i, g + n - 4, k + 4)
		c.fill("dark", i - 1, g + sh + 2, k + 3, i, g + sh + 2, k + 3)
	c.fill("stone2", i - 3, g + n - 1, k - 2, i + 2, g + n - 1, k + 3)
	c.fill("stone2", i - 2, g + n, k - 1, i + 1, g + n, k + 2)
	c.fill("stone2", i - 1, g + n + 1, k, i, g + n + 1, k + 1)
	# Arms in low relief down to the cup.
	var ya := g + int(float(sh) * 0.58)
	for s: int in [-1, 1]:
		var e := i - 5 if s < 0 else i + 4
		c.fill_id(body, e, ya, k + 2, e, g + sh - 2, k + 2)
		c.fill_id(body, mini(e, i - 1 if s < 0 else i), ya, k + 2, maxi(e, i - 1 if s < 0 else i), ya + 1, k + 2)
	c.fill("stone2", i - 1, ya, k + 3, i, ya + 3, k + 3)
	var yb := g + int(float(sh) * 0.36)
	c.fill("stone2", i - 4, yb, k + 2, i + 3, yb, k + 2)
	c.fill("stone2", i + 2, yb - 4, k + 2, i + 2, yb - 1, k + 2)
	c.fill("stone2", i - 1, g + int(float(sh) * 0.5), k - 3, i, g + sh + 2, k - 3)
	c.fill("stone2", i - 4, g - 5, k - 3, i + 3, g - 1, k + 3)
	D.letters(c, i - 3, g + yb - g - 3, k + 1, 5, 2, clean)
	c.take(x, z, 0.8, 0.7)
	if PoiFine.on(c):                                             # hewn, where the voxels stood (PoiFine)
		var ids := PackedInt32Array()
		for r: String in ["stone", "stone2", "moss", "dark", "bone"]:
			if c.roles.has(r):
				ids.append_array(PackedInt32Array(c.ids(r)))
		var cells := PackedInt32Array()
		for y in range(2, n + 2):
			for dz in range(-3, 4):
				for dx in range(-6, 6):
					cells.append(PoiGem.cell(c, i + dx, g + y, k + dz))
		for part: String in ["guardian", "guardian_head"]:
			PoiFine.put(c, part, c.at_m(i, g + 2, k) - Vector3(PoiCanvas.S * 0.5, 0.0, 0.0), PoiFine.stood(0.05 * (c.h(i, 77) - 0.5), 0.03 * (c.h(k, 78) - 0.5)), {"high": hv - 0.1, "clean": clean}, ids, cells)


## The file of small stones out over the grass, one for each enemy killed.
static func _file(c: PoiCanvas, side: float, zf: float, worn: float, clean: bool) -> void:
	var n := c.rint(5, 9)
	for q in n:
		var z := zf + 2.6 + float(q) * 0.95
		if z > c.half.y - 0.6:
			break
		if c.h(q, 71) < 0.05 + worn * 0.25:
			continue
		var i := c.vi(side * (3.9 + float(q) * 0.22))
		var k := c.vk(z)
		var t := c.rint(5, 9)
		var lean := c.rint(-1, 1)
		var g := c.ground_at(i, k)
		c.fill("stone", i - 1, g - 3, k - 1, i + 1, g + t - 3, k)
		c.fill("stone", i - 1 + lean, g + t - 2, k - 1, i + lean, g + t, k)
		D.letters(c, i - 1, g + t - 3, k, 3, 1, clean)


## A post carved to a horse's head, its mane of hide; the skull of the real one hung below where the tone allows.
static func _horse_post(c: PoiCanvas, x: float, z: float, q: int, worn: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	if worn > 0.7 and c.h(q, 91) < 0.4:
		c.fill("deadwood", i, g, k - 6, i + 1, g + 1, k + 6)
		return
	var hv := 13 + c.rint(0, 4)
	var role := "timber" if worn < 0.3 else "deadwood"
	c.fill(role, i, g - 1, k, i + 1, g + hv, k + 1)
	c.fill(role, i, g + hv, k, i + 1, g + hv + 3, k + 2)
	c.fill(role, i, g + hv + 1, k + 3, i + 1, g + hv + 2, k + 6)
	c.fill(role, i, g + hv + 4, k, i, g + hv + 5, k)
	c.fill("hide", i, g + hv - 4, k - 1, i + 1, g + hv + 4, k - 1)
	if c.gore != "off":
		c.fill("bone", i, g + hv - 6, k + 2, i + 1, g + hv - 4, k + 3)
		c.fill("bone", i, g + hv - 7, k + 4, i + 1, g + hv - 6, k + 5)
	c.take(x, z, 0.4, 0.8)
