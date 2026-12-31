extends RefCounted
## The hillfort: rings of earth bank with the ditch between them, a rotted palisade along the inner crest, a gate of
## great posts, and round houses on the level inside. By seed the inner rampart is of turf, of
## laid timber with a third bank before it, or faced with dry stone. It lies empty (stumps, fallen roofs, one house with half its
## thatch), or somebody uses it again (`occupied`: new stakes in the old line, a watch over the gate, smoke, a banner);
## burnt, its stakes are char.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")
const FLOOR := 0.5              # the level inside, over the ground outside


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var live := D.lived(c, spec)
	var burnt := D.used(spec, "burnt")
	var plan := c.rint(0, 2)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var cr := Vector2(c.rrange(10.0, 10.6), c.rrange(7.0, 8.1))   # the inner crest: half its length and breadth
	var rc := cr.y - 0.1 if c.h(3, 81) < 0.4 else c.rrange(1.2, 3.4)      # ... and how round its corners are: a ring, or cornered
	var taper := (c.h(4, 81) - 0.5) * 0.6                   # narrower to the front or to the back, as the hill's own back runs
	var wide := c.rrange(4.0, 4.8)                          # from the inner crest to the outer
	var mid := Vector2(c.rrange(-1.6, 1.6), 16.9 - wide - cr.y)      # the outer crest comes to the same line in front, the gate not to its middle
	var guard_a := PI * 0.5 + c.rrange(-1.5, 1.5)           # the side the hill does not guard: there the outer bank lies
	var h2 := c.rrange(2.4, 3.0)
	var h1 := c.rrange(0.9, 1.3)
	var g1 := 0.0                                           # the outer gap, on the way in
	var g2 := 0.0                                           # the gate, in line with it: straight in, as a cart goes
	var sd := c.seed_v
	# How far out of the inner crest a point lies. Long straight sides and round corners: men dug from corner to corner.
	var out_of := func(p: Vector2) -> float:
		var w := clampf((p.y - mid.y) / cr.y, -1.0, 1.0) * taper
		var q := (p - mid).abs() - Vector2(cr.x * (1.0 + w - absf(taper) * 0.5), cr.y) + Vector2(rc, rc)
		return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - rc
	var ring_at := func(e: float, a: float) -> Vector2:
		var f := Vector2(cos(a), sin(a))
		var lo := 0.0
		var hi := 40.0
		for _t in 14:
			var m := (lo + hi) * 0.5
			if float(out_of.call(mid + f * m)) < e:
				lo = m
			else:
				hi = m
		return mid + f * lo
	var ga := PI * 0.5
	var post := Vector2(0.0, 7.4)                           # where one stands inside: the row's spot
	# In the ditch, clear of the way: a hole somebody began, down to the bare earth.
	var dp: Vector2 = ring_at.call(2.6, ga + side * 0.5)
	var dm: Vector2 = ring_at.call(2.3, ga + side * 0.25)   # ... and the way to it from the gate, along the ditch
	# The gate lies on the crest's own line; the way up inside starts beside it.
	var gz0 := mid.y + cr.y
	var way_b: Vector2 = ring_at.call(-0.7, ga - side * c.rrange(1.0, 1.7))
	var way_a := way_b + (post - way_b).normalized() * minf(6.8, post.distance_to(way_b) - 0.8)
	var ditch := PackedVector2Array([Vector2(0.0, gz0 + 2.3), dm, dp])
	var rule := func(x: float, z: float) -> float:
		var d: float = out_of.call(Vector2(x, z))
		var n := (VoxelVolume.value_noise(floorf(x * 0.25) * 0.7 + 60.0, floorf(z * 0.25) * 0.7 + 60.0, sd + 3) - 0.5) * (0.0 if live else 0.7)          # kept banks are even ones
		var out := FLOOR if d < 0.0 else 0.0
		# The rampart: a face to the enemy, a walk on top, a drop inside to the level. Of stone and of timber the face is
		# sheer; of turf it stands on a foot of its own.
		if d < 0.8 and d > -1.1:
			out = h2 + n * 0.8
		elif plan == 0 and d >= 0.8 and d < 1.9:
			out = h2 * 0.5 + n * 0.8
		# The way up to the crest inside runs aslant, one foot up for two along.
		var on := Geometry2D.get_closest_point_to_segment(Vector2(x, z), way_a, way_b)
		if on.distance_to(Vector2(x, z)) < 0.85:
			out = lerpf(FLOOR, h2, clampf(way_a.distance_to(on) / (way_a.distance_to(way_b) - 0.7), 0.0, 1.0))
		if z > mid.y:
			out = _gap(out, absf(x - g2), 1.5, clampf((1.8 - d) / 4.5, 0.0, 1.0) * FLOOR if d < 3.0 else 0.0, d)
		var o := _bank(d - wide, h1, 2.4 if plan != 0 else 2.0) * smoothstep(0.0, 0.4, cos((Vector2(x, z) - mid).angle() - guard_a))
		if plan == 1:
			o = maxf(o * 0.9, _bank(d - 3.4, 0.6, 1.5) * smoothstep(0.0, 0.5, (z - mid.y) / cr.y))
		if z > mid.y:
			o = _gap(o, absf(x - lerpf(g2, g1, clampf((d - 1.0) / (wide - 1.0), 0.0, 1.0))), 1.6, 0.0, 99.0)
		out = maxf(out, o)
		var to_dig := minf(minf(dp.distance_to(Vector2(x, z)) - 1.2, D.near_way(ditch, Vector2(x, z)) - 0.8), 90.0)
		if d > 0.8:
			out = minf(out, maxf(to_dig, 0.0) * 0.85)
		return out if out > 0.06 else 0.0
	# Round the level: houses where they stood, their doors to the middle, each on a floor of its own.
	var n2 := 2 if live else c.rint(2, 3)
	# The great house (the second) stands on the other side than the way up to the crest: its eaves would hang over that.
	var a0 := -PI * 0.5 - side * absf(c.rrange(-0.7, 0.7)) - (0.625 if n2 == 2 else 0.0)
	var homes: Array[Vector2] = []
	var radii: Array[float] = []
	var pads: Array[Vector4] = [Vector4(post.x, post.y, 1.6, FLOOR)]
	for q2 in n2:
		var a2 := a0 + (float(q2) - float(n2 - 1) * 0.5) * (1.05 if n2 == 4 else 1.25)
		var r := c.rrange(1.9, 2.3) if q2 != 1 else 2.6
		var p: Vector2 = ring_at.call(-3.0 - r if q2 != 1 else -2.7 - r, a2)              # (the great one well back: its eaves would hang over the middle)
		# None where the way up to the crest runs.
		if q2 != 1 and Geometry2D.get_closest_point_to_segment(p, way_a, way_b).distance_to(p) < r + 2.4:
			r = 0.0
		homes.append(p)
		radii.append(r)
		if r == 0.0:
			continue
		# Level with the highest ground under it: on a slope the hill would else lie in its door.
		pads.append(Vector4(p.x, p.y, r + 0.7, maxf(FLOOR, float(D.high(c, p.x, p.y, r + 1.2) - c.ground_m(p.x, p.y)) * PoiCanvas.S + 0.125)))
	# Banks in half-metre steps, too high to run up; the gate and the way up to the crest inside in single voxels.
	D.land(c, Rect2(-c.half.x, -c.half.y, c.half.x * 2.0, c.half.y * 2.0), rule, "ground", "soil", ["ground", "deadwood" if not live else "timber", "stone"][plan], pads, 4, 4, func(x: float, z: float) -> bool:
		if z > gz0 - 4.0 and z < gz0 + 3.0 and absf(x - g2) < 1.7:
			return true
		var on_way := Geometry2D.get_closest_point_to_segment(Vector2(x, z), way_a, way_b)
		return on_way.distance_to(Vector2(x, z)) < 0.9, func(x: float, z: float) -> bool: return float(out_of.call(Vector2(x, z))) < -1.1)
	# From the land before the gate to the middle and to the first door: the hill may fall as it likes.
	var into := (post - homes[1]).normalized()
	var sill := homes[1] + into * (radii[1] + 1.1)
	# Straight on, or, where the hill falls away or aside before the gate, to that side on which the land comes up to meet it.
	var front := Vector2(g2, gz0 + 1.2)
	var foot := Vector2(g2, 20.0)
	var hang := D.hang_of(c, front, foot, 3.0)
	for fx: float in [2.0, -2.0, 4.0, -4.0, 6.0, -6.0]:
		var f2 := Vector2(g2 + fx, 20.0)
		var hf := D.hang_of(c, front, f2, 3.0)
		if hang > 2 and hf < hang - 1:
			hang = hf
			foot = f2
	D.grade(c, PackedVector2Array([foot, front, post]), 3.0, "path", "soil", 3.0)
	D.grade(c, PackedVector2Array([post, sill, homes[1] + into * (radii[1] - 0.6)]), 1.8, "path", "soil")
	D.grade(c, PackedVector2Array([post, way_a, way_b]), 1.5, "ground", "soil")
	_palisade(c, ring_at, 0.4 if plan == 2 else 0.0, (Vector2(g2, gz0) - mid).angle(), 1.9 / Vector2(g2, gz0).distance_to(mid), live, burnt, D.wear(spec))
	# The outer crest keeps only stumps.
	if plan != 1 and not live:
		for q in 28:
			var a3 := float(q) * TAU / 28.0
			var p3: Vector2 = ring_at.call(wide, a3)
			if cos((p3 - mid).angle() - guard_a) < 0.0 or (p3.y > mid.y and absf(p3.x - g1) < 3.4) or p3.distance_to(dp) < 1.6 or c.h(q, 17) < 0.7:
				continue
			var i3 := c.vi(p3.x)
			var k3 := c.vk(p3.y)
			c.fill("deadwood", i3, c.ground_at(i3, k3) - 1, k3, i3 + 1, c.ground_at(i3, k3) + int(c.h(q, 18) * 6.0), k3 + 1)
	var gz := gz0
	D.on(c, c.ground_m(g2, gz - 1.6) - c.vn(FLOOR), func() -> void: _gate(c, g2, gz, live, burnt, D.wear(spec)))
	D.trail(c, PackedVector2Array([Vector2(g2, gz + 1.4), post]), 1.4)
	for q3 in n2:
		if radii[q3] == 0.0:
			continue
		var keep := (2 if q3 < 2 else 0) if live else (1 if q3 == 1 and c.h(5, 81) < 0.6 else 0)
		D.roundhouse(c, homes[q3].x, homes[q3].y, radii[q3], (post - homes[q3]).angle(), keep)
		if burnt:
			D.patch(c, "ash", homes[q3].x, homes[q3].y, radii[q3], radii[q3])
	var hs := -side                                         # the hearth keeps off the way up to the crest
	_middle(c, mid, hs, cr.x)
	# The way up the bank inside, for the view over it.
	var vp := way_b
	D.trail(c, PackedVector2Array([post, way_a, vp]), 0.9)
	D.tufts(c, mid.x, mid.y, cr.x + wide, 40, "ground", 3, PackedVector2Array([Vector2(0.0, 20.0), post, way_a, way_b, post, homes[1]]))
	Own.about(c, mid, cr + Vector2(1.6, 1.6), Vector2(18.4, 18.4), 1, PackedVector2Array([Vector2(0.0, 20.0), post, Vector2(-side * 1.4, 19.8), dp]), 2.0)
	if plan == 2:
		for q4 in 11:
			var a4 := c.rrange(0.0, TAU)
			var p4: Vector2 = ring_at.call(1.3 + c.r01() * 1.2, a4)
			if p4.distance_to(dp) > 1.9 and (p4.y < mid.y or absf(p4.x - g2) > 2.6):
				D.stone(c, p4.x, p4.y, c.rrange(0.25, 0.5), c.rrange(0.2, 0.45), "rubble")
	if D.used(spec, "robbed"):
		for h: Vector2 in homes:
			var q5 := Vector2.INF                                 # not where he comes in (Y): the first turn that leaves his way free
			for turn: float in [0.5, -0.5, 1.1, -1.1, 1.7, -1.7, PI]:
				var q6 := mid + ((h - mid) * 0.6).rotated(turn)
				if Geometry2D.get_closest_point_to_segment(q6, homes[1], post).distance_to(q6) > 1.7:
					q5 = q6
					break
			if not q5.is_finite():
				continue
			c.blob("soil", Vector3(c.vi(q5.x), c.ground_m(q5.x, q5.y), c.vk(q5.y)), Vector3(5.0, 3.0, 4.0), 0.3, true)
	# The stone at the gap: whose hill it was, in strokes along its edge.
	var sp := Vector2(-side * 2.3, 19.0)
	var i5 := c.vi(sp.x)
	var k5 := c.vk(sp.y)
	var g5 := c.ground_at(i5, k5)
	c.fill("stone", i5 - 4, g5 - 3, k5 - 2, i5 + 3, g5 + 9, k5 + 1)
	c.fill("stone", i5 - 3, g5 + 10, k5 - 2, i5 + 2, g5 + 13, k5 + 1)
	D.letters(c, i5 - 2, g5 + 11, k5 + 1, 5, 5, D.used(spec, "read"))
	if D.used(spec, "view"):
		D.been_here(c, vp.x + 0.9, vp.y)
	D.hook(c, "person:keeper", mid.x + hs * 1.8, mid.y + 2.6, 0.0, PI * 0.5 * hs)              # there is always one who stays
	if live:
		var fire := Vector3(mid.x + hs * 3.0, 0.0, mid.y + 2.6)
		D.hook(c, "smoke", fire.x, fire.z, 0.6)
		D.on(c, c.ground_m(g2, gz - 1.6), func() -> void: c.hook("person:watch", Vector3(g2, 3.375 + snappedf(c.h(8, 81) * 2.25, 0.25), gz - 0.7)))
	D.crows(c, g2, gz, 2, 2.0)
	D.weather(c, spec, 0.0 if live else 0.5)
	var face := (post - homes[1]).normalized()
	var door := homes[1] + face * (radii[1] + 1.1)
	D.hook(c, "act:search", door.x, door.y)
	D.hook(c, "act:view", vp.x, vp.y, 0.0, atan2(vp.x - mid.x, vp.y - mid.y))
	_beacon(c, spec, vp, (vp - mid).normalized(), side)
	D.hook(c, "act:read", sp.x + side * 0.9, sp.y + 0.8, 0.0, PI)
	D.hook(c, "dig", dp.x, dp.y)
	if foot.x != g2:
		D.hook(c, "way", foot.x, foot.y)
	for w: Vector2 in [foot.lerp(front, 0.45) if foot.x != g2 else Vector2(g2, 17.0), Vector2(g2, gz0 + 1.6), Vector2(g2, gz0 - 2.6), post, way_a, vp, way_a, post]:      # whoever comes over the bank beside the gate is led round to it; up for the view, and down again
		D.hook(c, "way", w.x, w.y)
	D.hook(c, "inside", homes[1].x, homes[1].y)
	D.hook(c, "way", door.x, door.y)


## The beacon on the inner crest, a few steps along from where one looks out: `beacon` for whoever lights it (cloud Y).
static func _beacon(c: PoiCanvas, spec: Dictionary, vp: Vector2, out: Vector2, side: float) -> void:
	if int(spec.get("rev", RegionSwitch.GROUNDED)) < RegionSwitch.GROUNDED or not PoiFine.on(c):
		return
	var at := vp
	for q: float in [1.6, -1.6, 2.2, -2.2]:                        # along the crest, where it is as high as he stands
		at = vp + out.orthogonal() * q * side
		if absi(c.ground_m(at.x, at.y) - c.ground_m(vp.x, vp.y)) <= 3 and c.is_free(at.x, at.y, 0.5, 0.5):
			break
	PoiFine.put(c, "cresset", c.at_m(c.vi(at.x), c.ground_m(at.x, at.y) + 1, c.vk(at.y)), PoiFine.stood(c.h(7, 91) * TAU, 0.05), {"high": 2.5})
	c.take(at.x, at.y, 0.6, 0.6)
	D.hook(c, "beacon", at.x, at.y)


static func _bank(d: float, hv: float, w: float) -> float:
	var t := clampf(1.0 - absf(d) / w, 0.0, 1.0)
	return hv * minf(t * 1.22, 1.0) if t > 0.0 else 0.0


## A bank cut by a way through: its ends slope down to the way over a metre and a half.
static func _gap(h: float, off: float, hw: float, way: float, d: float) -> float:
	if off <= hw:
		return way if d > -4.0 else maxf(h, way)
	return minf(h, maxf(way, 0.0) + (off - hw) * 1.05 + (FLOOR if d < -1.5 else 0.0)) if off < hw + 3.2 else h


static func _palisade(c: PoiCanvas, ring_at: Callable, r: float, ga: float, free: float, live: bool, burnt: bool, worn: float) -> void:
	var pts := PackedVector2Array()
	for q in 73:
		pts.append(ring_at.call(r, ga + free + (TAU - free * 2.0) * float(q) / 72.0))
	var sd := c.seed_v
	var w := 0.12 if live else 0.58 + worn * 0.26
	D.stakes(c, pts, 2.0 if live else 2.3, func(t: float) -> float:
		var n := VoxelVolume.value_noise(t * 26.0, 7.0, sd + 21)
		if live:
			return 1.0 if n > w else 0.0
		if n < w * 0.62:
			return 0.0
		return 1.0 if n > w + 0.22 else 0.25 + VoxelVolume.hash3(int(t * 400.0), sd, 5) * 0.6, "char" if burnt else "timber", 3 if live else 6)


## The gate: two pairs of great posts and what is left of its leaves; a watch over it where somebody keeps it.
static func _gate(c: PoiCanvas, x: float, z: float, live: bool, burnt: bool, worn: float) -> void:
	var role := "char" if burnt else ("timber" if live else "deadwood")
	var up := snappedf(c.h(8, 81) * 2.25, 0.25)              # how high its lord wanted it
	var tops := {}
	for sx: float in [-1.75, 1.5]:
		for sz: float in [-1.75, 0.25]:
			var i := c.vi(x + sx)
			var k := c.vk(z + sz)
			var g := mini(c.ground_at(i, k), c.vy(FLOOR))
			var t := c.vy(FLOOR + (5.6 + up if live else (3.3 + up if sz > 0.0 or c.h(i, k, 4) < 0.5 else 1.4)))
			c.fill(role, i, g - 3, k, i + 2, t, k + 2)
			tops[Vector2(sx, sz)] = t
	var yb := FLOOR + 3.0 + up
	if worn < 0.9:
		D.box(c, role, x - 2.1, yb, z + 0.25, x + 2.1, yb + 0.375, z + 0.625, "bands")
		# A bull's skull on the lintel, or a carved one.
		var y := c.vy(yb) + 1
		var s := "bone" if c.gore != "off" else "timber"
		var kz := c.vk(z + 0.625)
		c.fill(s, c.vi(x) - 1, y - 3, kz, c.vi(x), y + 1, kz)
		c.fill(s, c.vi(x) - 4, y + 2, kz, c.vi(x) + 3, y + 2, kz)
		c.fill(s, c.vi(x) - 5, y + 3, kz, c.vi(x) - 5, y + 4, kz)
		c.fill(s, c.vi(x) + 4, y + 3, kz, c.vi(x) + 4, y + 4, kz)
	if live:
		D.box(c, "plank", x - 1.875, yb + 0.25, z - 1.875, x + 1.875, yb + 0.375, z + 0.75)
		for e: float in [-1.875, 1.75]:
			D.box(c, "timber", x + e, yb + 1.125, z - 1.75, x + e + 0.125, yb + 1.25, z + 0.625)
		D.box(c, "timber", x - 1.875, yb + 1.125, z + 0.5, x + 1.875, yb + 1.25, z + 0.625)
		for t2 in 9:
			var hw := 2.25 - float(t2) * 0.25
			D.box(c, "roof", x - hw, FLOOR + 5.6 + up + float(t2) * 0.125, z - 2.1, x + hw, FLOOR + 5.85 + up + float(t2) * 0.125, z + 1.0)
		D.put(c, "banner", x + 2.4, z - 0.6, 0, {"h": 5.5 + up})
		# Up to the watch by a ladder at the back, behind the post: in the gateway it would hold whoever walks out.
		for r in 11 + int(up * 4.0):
			D.box(c, "timber", x + 1.375, FLOOR + 0.25 + float(r) * 0.25, z - 2.0, x + 1.875, FLOOR + 0.375 + float(r) * 0.25, z - 1.875)
		for e2: float in [1.25, 1.875]:
			D.box(c, "timber", x + e2, FLOOR, z - 2.0, x + e2 + 0.125, FLOOR + 3.6 + up, z - 1.875)
	else:
		# One leaf of the gate still leans on its post; the other lies grown over beside the way.
		var i2 := c.vi(x - 1.5)
		var g2 := c.ground_at(i2, c.vk(z - 0.4))
		for q in 5:
			c.fill(role, i2 - 1, g2, c.vk(z - 1.4) + q * 2, i2 - 1, g2 + 13 - c.rint(0, 6), c.vk(z - 1.4) + q * 2 + (1 if q < 4 else 0))
	c.take(x, z, 2.2, 2.2)


## The middle of the level: a fire where somebody lives, a hearth gone cold where not, and the chief's stone.
static func _middle(c: PoiCanvas, m: Vector2, s: float, wide: float) -> void:
	D.put(c, "fire", m.x + s * 3.0, m.y + 2.6, 0, {"r": 0.7})
	D.stone(c, m.x + s * 4.4, m.y + 2.2, 0.45, 0.4)
	D.stone(c, m.x + s * 3.2, m.y + 4.0, 0.4, 0.4)
	Own.pick(c, ["bell", "chair", "pyre", "ring", "well", "masks", "head", "wheel"], m.x + s * (wide - 2.8), m.y + 1.4)
