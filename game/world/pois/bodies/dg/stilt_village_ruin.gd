extends RefCounted
## The abandoned stilt village: huts on legs over the marsh, and in their midst a hall half of whose floor has gone, so that
## its hearth hangs above open water with the pot still on its hook. Rotting walkways join them, of which some boards still
## take a man's weight. One hut has knelt into the water, one is only legs; nets rot on the rails, vines come down from the
## eaves. +Z is the bank and the way up, straight into the hall. The tall thing over the roofs is the watch, a floor on
## crossed poles with a stair of its own from the bank.
## The watch left or right, three to five huts and which has fallen, how many boards are gone: by the seed.
## Searched: the pot gone from its hook, the jars smashed; read: the carved post on the bank wiped clean, with a light; view:
## a cloth on the watch; tended: the lamps along the walk burn; burnt by its cause. states: occupied (a marsh fisher sleeps
## in the hall), abandoned, ruined.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
const DECK := 1.75
const FOOT := -1.4
## Its ground, in its own axes: dry from z = edge on, `bed` m under its floor over `shelf` m, the water's face at `level`.
const WATER := {"edge": 8.4, "bed": 0.7, "shelf": 3.0, "level": -0.3}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.stir(c, spec)
	var gone := D.wear(c, spec)
	var e := D.dress(c, spec)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var lit := D.alive(c) or D.used(spec, "tended")
	var hz := c.rrange(-3.6, -0.9)                             # the hall's middle
	c.take(0.0, 7.0, 1.6, 7.0)
	D.tread(c, spec, 0.0, 9.6, 14.4, 1.4)
	D.ramp(c, "plank", Vector3(0.0, 0.0, 9.4), Vector3(0.0, DECK, 6.4), 1.5)
	_foot(c)
	for x: float in [-0.66, 0.66]:
		for q in 2:
			D.box(c, "timber", x - 0.12, FOOT, 6.4 + 1.3 * float(q) - 0.12, x + 0.12, DECK - 0.3 - 0.8 * float(q), 6.4 + 1.3 * float(q) + 0.12)
	_way(c, e, Vector3(0.0, DECK, 6.5), Vector3(0.0, DECK, hz + 4.2), gone)
	_hall(c, e, spec, hz, gone, lit)
	_watch(c, e, spec, side, gone)
	# The huts, each at the end of a walk from the hall's own floor or from the walk before it.
	var spots: Array[Vector3] = [Vector3(-side * 7.6, 0.0, 4.4), Vector3(-side * 9.6, 0.0, -2.0), Vector3(side * 9.2, 0.0, -3.4), Vector3(side * 5.4, 0.0, -10.4), Vector3(-side * 6.0, 0.0, -10.6)]
	# Which of the plots were ever built on is the seed's: the list is dealt like cards.
	spots.append(Vector3(side * 10.6, 0.0, -8.6))
	for q3 in range(spots.size() - 1, 1, -1):
		var o := c.rint(1, q3)
		var was := spots[q3]
		spots[q3] = spots[o]
		spots[o] = was
	if c.r01() < 0.35:
		spots.remove_at(0)
	var n := c.rint(3, 4)
	var kneels := c.rint(1, n - 1)
	var bare := (kneels + 1 + c.rint(0, n - 2)) % n
	for q2 in n:
		var p := spots[q2] + Vector3(c.rrange(-0.8, 0.8), 0.0, c.rrange(-0.8, 0.8))
		var how := "stands"
		if q2 == kneels:
			how = "kneels"
		elif q2 == bare and gone > 0.4:
			how = "bare"
		_hut(c, e, p, q2, how, gone)
		var near := p.z > 2.0
		var from := Vector3(0.0, DECK, p.z) if near else Vector3(signf(p.x) * 3.4, DECK, clampf(p.z, hz - 3.4, hz + 3.4))
		if near:
			from.x = -side * 0.5
		var to := Vector3(p.x - signf(p.x) * 2.1, DECK, p.z)
		if how == "stands" and p.z > -5.0:
			_way(c, e, from, Vector3(to.x, DECK, from.z), gone * 0.8)
			_way(c, e, Vector3(to.x, DECK, from.z), Vector3(to.x, DECK, to.z), gone * 0.8)
		else:
			_ghost_way(e, from, to)
	_marsh(c, e, side, gone)
	_post(c, spec, side)
	if lit:
		for p2: Vector3 in [Vector3(0.7, DECK, 6.2), Vector3(-0.7, DECK, 3.4), Vector3(side * 2.4, 0.0, 9.9)]:
			var f := D.Frame.new(e, p2)
			f.bar("timber", Vector3(0.0, -0.3, 0.0), Vector3(0.0, 1.8, 0.0), 0.13)
			f.bar("timber", Vector3(0.0, 1.75, 0.0), Vector3(0.35, 1.75, 0.0), 0.11)
			D.lantern(e, f.w(Vector3(0.35, 1.7, 0.0)), true, 6.5, 1.0)
	if D.used(spec, "burnt"):
		D.scorch(c, 0.5)
		D.scorch(e, 0.55)
	D.settle(c, e, gone, WATER)


## A floor on legs: its middle at `p` (its top at p.y), w x d metres.
static func _platform(c: PoiCanvas, p: Vector3, w: float, d: float) -> void:
	var f := D.Frame.new(c, p)
	f.boards("plank", Vector3(-w * 0.5, -0.125, -d * 0.5), Vector3(w * 0.5, 0.0, d * 0.5), 0, 0.5)
	for z: float in [-d * 0.5 + 0.2, d * 0.5 - 0.2]:
		f.box("timber", Vector3(-w * 0.5, -0.3, z - 0.1), Vector3(w * 0.5, -0.125, z + 0.1))
		for x: float in [-w * 0.5 + 0.15, w * 0.5 - 0.15]:
			f.box("timber", Vector3(x - 0.125, FOOT - p.y, z - 0.125), Vector3(x + 0.125, -0.125, z + 0.125))


## Where the bank falls away the ramp goes on down to it, a foot for two along: it had ended at the floor's height, 0.4 m over the land, and
## whoever came to it stood before its edge (found by keys on seed 5; the drowned village had the same).
static func _foot(c: PoiCanvas) -> void:
	for k in range(c.vk(9.4), c.vk(12.6)):
		var y := c.gy - 1 - int((float(k - c.vk(9.4)) + 0.5) * 0.5)
		for i in range(c.vi(-0.75), c.vi(0.75)):
			var l := c.ground_at(i, k)
			if y >= l and l < c.gy:
				c.fill("soil", i, maxi(l - 2, 1), k, i, y, k)
				c.fill_id(c.shade("plank", (k - c.vk(9.4)) / 4, 3, 1), i, y, k, i, y, k)


## A walk between two points of the same height; its rails and ropes are of the dress.
static func _way(c: PoiCanvas, e: PoiCanvas, a: Vector3, b: Vector3, gone: float) -> void:
	if a.distance_to(b) < 0.5:
		return
	D.boardwalk(c, a, b, 1.25, FOOT, gone * 0.5)
	var d := (b - a).normalized()
	var o := Vector3(-d.z, 0.0, d.x) * 0.68
	var n := maxi(int(a.distance_to(b) / 1.7), 1)
	for s: float in [-1.0, 1.0]:
		var prev := Vector3.INF
		for q in n + 1:
			var p := a.lerp(b, float(q) / float(n)) + o * s
			if e.r01() < 0.2 + gone * 0.5:
				prev = Vector3.INF
				continue
			D.Frame.new(e, p).bar("timber", Vector3(0.0, -0.3, 0.0), Vector3(0.0, 0.95, 0.0), 0.12)
			if prev != Vector3.INF:
				D.rope(e, prev + Vector3(0.0, 0.85, 0.0), p + Vector3(0.0, 0.85, 0.0), 0.2)
			prev = p


## Where nobody crosses any more: legs, and a plank hanging.
static func _ghost_way(e: PoiCanvas, a: Vector3, b: Vector3) -> void:
	var f := D.Frame.new(e, Vector3.ZERO)
	var n := maxi(int(a.distance_to(b) / 1.8), 2)
	for q in range(1, n + 1):
		var p := a.lerp(b, float(q) / float(n))
		for s: float in [-0.5, 0.5]:
			f.bar("timber", Vector3(p.x, FOOT, p.z + s), Vector3(p.x + 0.1 * s, DECK - e.rrange(0.1, 1.2), p.z + s), 0.18)
	f.bar("plank", a + Vector3(0.0, -0.1, 0.3), a.lerp(b, 0.25) + Vector3(0.0, -1.5, 0.3), 0.2)


## The hall, its gable to the bank. The floor holds as far as the hearth; behind it are beams and the water.
static func _hall(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, z: float, gone: float, lit: bool) -> void:
	var w := c.rrange(6.6, 8.4)  # along z: the ridge runs from the bank to the marsh
	var d := c.rrange(5.2, 6.2)
	var f := D.Frame.new(c, Vector3(0.0, DECK, z), Basis(Vector3.UP, -PI * 0.5))        # local x looks at the bank
	var o := D.Frame.new(e, f.at, f.b)
	var g := D.Frame.new(c, f.at)
	var h := D.Frame.new(e, f.at)
	var robbed := D.used(spec, "robbed")
	c.take(0.0, z, d * 0.5 + 1.2, w * 0.5 + 1.2)
	# Floor: whole before, ragged where it stops, with the bearers going on.
	g.boards("plank", Vector3(-d * 0.5 - 0.6, -0.125, 0.0), Vector3(d * 0.5 + 0.6, 0.0, w * 0.5 + 0.6), 2, 0.5)
	for q in 8:
		var x := -d * 0.5 + 0.35 + 0.7 * float(q)
		g.box("plank", Vector3(x - 0.35, -0.125, -c.rrange(0.1, 1.3)), Vector3(x + 0.35, 0.0, 0.05))
	for x2: float in [-d * 0.5, 0.0, d * 0.5]:
		g.box("timber", Vector3(x2 - 0.12, -0.36, -w * 0.5 - 0.4), Vector3(x2 + 0.12, -0.125, w * 0.5 + 0.6))
		for z2: float in [-w * 0.5, -0.6, w * 0.5]:
			g.box("timber", Vector3(x2 - 0.14, FOOT - DECK, z2 - 0.14), Vector3(x2 + 0.14, -0.125, z2 + 0.14))
	var hv := 2.25 + 0.25 * float(c.rint(0, 8))                # a hall is as high as its village was
	D.wall(f, Vector3(-w * 0.5, 0.0, -d * 0.5), Vector3(w * 0.5, 0.0, -d * 0.5), hv, [[4.6, 5.5, 1.0, 1.8]], gone * 0.35)
	D.wall(f, Vector3(-w * 0.5, 0.0, d * 0.5), Vector3(w * 0.5, 0.0, d * 0.5), hv, [[4.6, 5.5, 1.0, 1.8]], gone * 0.35)
	D.wall(f, Vector3(w * 0.5, 0.0, -d * 0.5), Vector3(w * 0.5, 0.0, d * 0.5), hv, [[d * 0.5 - 0.75, d * 0.5 + 0.75, 0.0, 2.1]], gone * 0.2)
	D.gable_roof(f, w, d, hv, gone * 0.45, 0.75, func(x3: float, _s: float, down: float) -> int:
		return -1 if x3 < -1.6 and down < 0.55 and gone > 0.4 else 0)
	D.gable_end(f, w * 0.5 - 0.1, d, hv, gone * 0.2)
	D.gable_end(f, -w * 0.5 + 0.1, d, hv, 0.35 + gone * 0.3)
	# The hearth: a slab on two bearers, and past its edge the marsh. The pot hangs from its beam.
	var hx := 0.0
	var hy := -1.5
	g.box("stone", Vector3(hx - 0.8, -0.25, hy - 0.6), Vector3(hx + 0.8, 0.25, hy + 0.6))
	g.box("ember" if D.alive(c) else "ash", Vector3(hx - 0.5, 0.125, hy - 0.4), Vector3(hx + 0.5, 0.25, hy + 0.4))
	g.box("timber", Vector3(-d * 0.5, hv - 0.2, hy - 0.1), Vector3(d * 0.5, hv, hy + 0.1))
	h.bar(D.METAL, Vector3(hx, hv - 0.2, hy), Vector3(hx, 1.25, hy), 0.11)
	h.bar(D.METAL, Vector3(hx, 1.25, hy), Vector3(hx + 0.2, 1.15, hy), 0.11)
	if not robbed:
		D.sway(spec, "pot", h.w(Vector3(hx, 1.15, hy)), Vector3(0.0, 0.0, 1.0), Vector2(0.6, 0.6), 0.3, 1.0, 0.09, 0.5, func(pc: PoiCanvas) -> void:
			pc.fill(D.METAL, pc.cx, pc.vy(-0.5), pc.cz, pc.cx, pc.vy(0.0), pc.cz)
			pc.disc(D.METAL, pc.cx, pc.cz, 2.8, pc.vy(-0.75), pc.vy(-0.4), 1)
			pc.disc("rust", pc.cx, pc.cz, 2.2, pc.vy(-0.38), pc.vy(-0.38), 1))
	else:
		g.boards("plank", Vector3(1.0, 0.0, 1.2), Vector3(2.2, 0.25, 1.9), 0, 0.3, 0.3)
	if D.alive(c):
		D.glow(c, "ember", h.w(Vector3(hx, 0.8, hy)), 1.5, 7.0)
		c.hook("smoke", g.w(Vector3(hx, hv + d * 0.5 * D.pitch(c) + 0.4, hy)))
		h.box("hide", Vector3(-2.3, 0.0, 1.2), Vector3(-1.5, 0.25, 3.0))
		h.box("cloth", Vector3(-2.2, 0.25, 1.3), Vector3(-1.6, 0.35, 2.3))
	for q2 in 4:
		var jz := 0.4 + 0.75 * float(q2)
		if robbed:
			h.box("rust", Vector3(2.0, 0.0, jz - 0.2), Vector3(2.6, 0.14, jz + 0.25))
			continue
		h.box("rust", Vector3(2.05, 0.0, jz - 0.3), Vector3(2.6, 0.55, jz + 0.3))
		h.box("rust", Vector3(2.15, 0.55, jz - 0.18), Vector3(2.5, 0.75, jz + 0.18))
	c.hook("act:search", g.w(Vector3(0.0, 0.0, 0.45)), PI)
	c.hook("way", g.w(Vector3(0.0, 0.0, w * 0.5 + 0.8)), PI)
	c.hook("inside", g.w(Vector3(0.0, 0.0, 1.6)), PI)
	c.hook("person:fisher", g.w(Vector3(-1.1, 0.0, 0.9)))
	c.hook("weak", g.w(Vector3(1.4, 0.0, 0.0)))
	for q3 in 8:
		var vx := e.rrange(-w * 0.5, w * 0.5)
		var vs := 1.0 if q3 % 2 == 0 else -1.0
		o.bar("moss", Vector3(vx, hv + 0.1, vs * (d * 0.5 + 0.55)), Vector3(vx, hv - e.rrange(0.6, 1.8), vs * (d * 0.5 + 0.55)), 0.12)
	if lit:
		D.lantern(e, h.w(Vector3(1.1, hv + 0.2, w * 0.5 + 0.4)), true, 8.0)


## The watch: a stair up from the bank to a small floor over the roofs, on crossed poles, a scrap of thatch above it.
static func _watch(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, gone: float) -> void:
	var up := 2.75 + 0.25 * float(c.rint(0, 6))
	var x := side * c.rrange(5.8, 7.8)
	var z := 5.6 - up * 1.05 + c.rrange(-0.8, 0.3)
	var f := D.Frame.new(c, Vector3(x, 0.0, z))
	var o := D.Frame.new(e, f.at)
	var foot := z + 1.4 + up * 1.55
	D.ramp(c, "plank", Vector3(x, 0.0, foot), Vector3(x, up, z + 1.4), 1.125)
	for s: float in [-0.5, 0.5]:
		for q in 2:
			var t := 0.3 + 0.36 * float(q)
			D.box(c, "timber", x + s - 0.1, FOOT, lerpf(foot, z + 1.4, t) - 0.1, x + s + 0.1, up * t - 0.25, lerpf(foot, z + 1.4, t) + 0.1)
	f.boards("plank", Vector3(-1.5, up - 0.125, -1.5), Vector3(1.5, up, 1.45), 0, 0.5)
	for s2: Vector2 in [Vector2(-1.35, -1.35), Vector2(1.35, -1.35), Vector2(-1.35, 1.3), Vector2(1.35, 1.3)]:
		f.box("timber", Vector3(s2.x - 0.12, FOOT, s2.y - 0.12), Vector3(s2.x + 0.12, up + (2.3 if gone < 0.7 or s2.y < 0.0 else 0.9), s2.y + 0.12))
	for s3: float in [-1.35, 1.35]:
		o.bar("timber", Vector3(s3, 0.0, -1.35), Vector3(s3, up - 0.3, 1.3), 0.16)
		o.bar("timber", Vector3(s3, 0.0, 1.3), Vector3(s3, up - 0.3, -1.35), 0.16)
		f.box("timber", Vector3(s3 - 0.06, up + 0.8, -1.35), Vector3(s3 + 0.06, up + 0.95, 1.3))
	f.box("timber", Vector3(-1.35, up + 0.8, -1.41), Vector3(1.35, up + 0.95, -1.29))
	if gone < 0.7:
		D.gable_roof(f, 2.9, 2.8, up + 2.2, gone * 0.5, 0.4, Callable(), true)
	else:
		o.bar("timber", Vector3(-1.35, up + 2.2, -1.35), Vector3(1.6, up + 2.5, -1.35), 0.14)
	c.hook("act:view", Vector3(x, 0.0, foot + 0.4), PI)
	if D.used(spec, "view"):
		D.box(c, "timber", x + side * 1.35 - 0.06, up + 0.9, z + 1.24, x + side * 1.35 + 0.06, up + 2.2, z + 1.36)
		D.pennant(c, Vector3(x + side * 1.35, up + 2.1, z + 1.3))
	c.take(x, (foot + z) * 0.5, 2.0, (foot - z) * 0.5 + 1.8)


## A hut on its platform: standing, or down on its knees in the water, or only the legs of one.
static func _hut(c: PoiCanvas, e: PoiCanvas, p: Vector3, q: int, how: String, gone: float) -> void:
	var w := c.rrange(2.6, 3.9)
	var d := c.rrange(2.4, 3.3)
	c.take(p.x, p.z, w * 0.5 + 0.9, d * 0.5 + 0.9)
	if how == "bare":
		var b := D.Frame.new(e, Vector3.ZERO)
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			b.bar("timber", Vector3(p.x + s.x * w * 0.5, FOOT, p.z + s.y * d * 0.5), Vector3(p.x + s.x * w * 0.5 + c.rrange(-0.2, 0.2), DECK + c.rrange(-0.7, 1.5), p.z + s.y * d * 0.5), 0.25)
		b.bar("timber", Vector3(p.x - w * 0.5, DECK - 0.9, p.z - d * 0.5), Vector3(p.x + w * 0.5, DECK - 0.9, p.z - d * 0.5), 0.2)
		return
	var f := D.Frame.new(c, Vector3(p.x, DECK, p.z))
	if how == "kneels":
		f = D.Frame.new(c, Vector3(p.x, 0.35, p.z), Basis(Vector3.BACK, 0.3 * (1.0 if q % 2 == 0 else -1.0)))
		f.boards("plank", Vector3(-w * 0.5 - 0.5, -0.14, -d * 0.5 - 0.4), Vector3(w * 0.5 + 0.5, 0.0, d * 0.5 + 0.4), 0, 0.5)
		for s2: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var foot := f.w(Vector3(s2.x * w * 0.5, 0.0, s2.y * d * 0.5))
			if foot.y > FOOT + 0.2:
				D.box(c, "timber", foot.x - 0.11, FOOT, foot.z - 0.11, foot.x + 0.11, foot.y, foot.z + 0.11)
	else:
		_platform(c, f.at, w + 1.2, d + 1.4)
	# Shut, its door a black hole one does not go through.
	var hv := 1.7
	f.box("wall", Vector3(-w * 0.5, 0.0, -d * 0.5), Vector3(w * 0.5, hv, d * 0.5))
	for s3: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		f.box("timber", Vector3(s3.x * w * 0.5 - 0.1, 0.0, s3.y * d * 0.5 - 0.1), Vector3(s3.x * w * 0.5 + 0.1, hv, s3.y * d * 0.5 + 0.1))
	f.box("dark", Vector3(-0.42, 0.0, d * 0.5 - 0.3), Vector3(0.42, 1.5, d * 0.5))
	D.gable_roof(f, w, d, hv, gone * 0.45, 0.55, Callable(), gone < 0.7)
	for s4: float in [-1.0, 1.0]:
		D.gable_end(f, s4 * (w * 0.5 - 0.1), d, hv, gone * 0.3)
	var o := D.Frame.new(e, f.at, f.b)
	if how == "stands" and q % 2 == 0:
		# A net on its rail.
		o.bar("timber", Vector3(-w * 0.5 - 0.6, 1.3, d * 0.5 + 0.5), Vector3(-0.6, 1.3, d * 0.5 + 0.5), 0.12)
		o.bar("timber", Vector3(-w * 0.5 - 0.5, 0.0, d * 0.5 + 0.5), Vector3(-w * 0.5 - 0.5, 1.35, d * 0.5 + 0.5), 0.12)
		D.rag(e, "rope", o.w(Vector3(-w * 0.5 - 0.5, 1.3, d * 0.5 + 0.55)), o.w(Vector3(-0.7, 1.3, d * 0.5 + 0.55)), 0.9, 0.7)


## The carved post on the bank: the families' marks, one over the other.
static func _post(c: PoiCanvas, spec: Dictionary, side: float) -> void:
	var x := -side * 2.7
	var read := D.used(spec, "read")
	D.box(c, "timber", x - 0.25, -0.5, 10.2, x + 0.25, 2.9, 10.7)
	D.box(c, "timber", x - 0.4, 2.9, 10.1, x + 0.4, 3.35, 10.8)
	for q in 5:
		D.box(c, "bone" if read else "moss", x - 0.18, 0.5 + 0.45 * float(q), 10.7, x + (0.18 if q % 2 == 0 else 0.0), 0.75 + 0.45 * float(q), 10.83)
	if read:
		D.box(c, "lamp", x + 0.4, 0.0, 10.9, x + 0.53, 0.3, 11.03)
		D.glow(c, "lamp", Vector3(x + 0.45, 0.5, 11.0), 0.6, 3.5)
	c.hook("act:read", Vector3(x, 0.0, 11.5), PI)
	c.take(x, 10.8, 0.9, 1.1)


## The water between: a dugout, posts of what is gone, reeds, a drowned tree.
static func _marsh(c: PoiCanvas, e: PoiCanvas, side: float, gone: float) -> void:
	var f := D.Frame.new(e, Vector3.ZERO)
	var b := D.Frame.new(e, Vector3(-side * 5.6, -0.2, 8.2), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, 0.1))
	D.skiff(b, 3.6, gone * 0.35)
	for q in 8:
		var x := e.rrange(-c.half.x + 1.0, c.half.x - 1.0)
		var z := e.rrange(-c.half.y + 1.0, 6.0)
		if c.is_free(x, z, 0.3, 0.3):
			f.box("timber", Vector3(x - 0.1, FOOT, z - 0.1), Vector3(x + 0.1, e.rrange(0.2, 1.4), z + 0.1))
	for _q2 in 20:
		var tx := e.rrange(-c.half.x + 2.4, c.half.x - 2.4)
		var tz := e.rrange(-c.half.y + 2.4, 5.0)
		if c.is_free(tx, tz, 1.1, 1.1):
			D.snag(e, tx, FOOT, tz, e.rrange(5.0, 7.0), Vector3(e.rrange(-0.8, 0.8), 0.0, 0.0))
			c.take(tx, tz, 1.1, 1.1)
			break
	for _q3 in 10:
		var rx := e.rrange(-c.half.x + 1.0, c.half.x - 1.0)
		var rz := e.rrange(5.0, 7.8)
		if not c.is_free(rx, rz, 0.3, 0.3):
			continue
		for _s in e.rint(3, 5):
			var i := e.vi(rx) + e.rint(-2, 2)
			var k := e.vk(rz) + e.rint(-2, 2)
			e.fill("moss", i, e.vy(FOOT + 0.5), k, i, e.gy + e.rint(5, 11), k)


static func parts(spec: Dictionary) -> Array:
	return D.parts_of(spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	D.part_draw(id, c, spec)
