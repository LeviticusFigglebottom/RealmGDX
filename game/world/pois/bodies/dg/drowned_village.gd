extends RefCounted
## The drowned village: the river moved, and a village stands in it to the eaves. Its bell tower leans over the water, the
## church behind it is walls and empty windows; roofs lie about it like upturned boats, one with a real boat on its
## ridge, left there by the flood. The bank and the way in are at +Z: one wades, or takes the boards somebody has laid, the
## one straight out to the gable of the only house whose loft is dry, the other to the tower's door, whose stair still
## goes round its walls to the bell. Tower left or right, how high, three to five roofs, how far gone: by the seed.
## states: occupied (an eel fisher lives in the loft), abandoned, ruined. Searched: chest and bell are gone, floors up;
## tended: lights for the drowned along the boards; burnt by its cause. The bell is a part: it sways in the wind.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
const BED := -1.25           # the silt under the water; everything stands down to a little under it
const FOOT := -2.0
const RISE := 1.5            # what one flight of the tower's stair climbs
const BANK := 8.7
const BOARDS := 0.5          # the walk's height: clear of the water, and of the layer the ground is filled under
## Its ground, in its own axes: dry from z = edge on, `bed` m under its floor over `shelf` m, the water's face at `level`.
const WATER := {"edge": 9.7, "bed": 1.25, "shelf": 4.0, "level": -0.35}


## What the seed says of the tower, the same for the body and for its bell.
static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return VoxelVolume.hash3(D.seed_of(spec), n, 13)
	var side := 1.0 if float(u.call(1)) < 0.5 else -1.0
	var flights := 3
	var a := floorf(float(u.call(4)) * 4.0) * PI * 0.5       # it leans one way, not two
	return {"side": side, "x": side * lerpf(6.4, 9.0, float(u.call(5))), "z": lerpf(-5.0, 0.8, float(u.call(6))),
		"loft": Vector2(-side * lerpf(0.0, 5.0, float(u.call(8))), lerpf(-2.6, 1.8, float(u.call(9)))), "head": int(float(u.call(10)) * 2.999), "nave": int(float(u.call(11)) * 2.999), "flights": flights, "chamber": lerpf(3.2, 4.6, float(u.call(3))),
		"turn": Basis(Vector3(cos(a), 0.0, sin(a)), deg_to_rad(lerpf(2.0, 4.0, float(u.call(7))))), "top": 2.0 + BOARDS + RISE * float(flights)}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.stir(c, spec)
	var gone := D.wear(c, spec)
	var pl := plan(spec)
	# Dressed corners need a stone: where the land's deep ground is sand they are of the common one.
	D.role(c, "quoin", [String(c.g("stone2")) if c.pal.surface_of(c.ids("stone2")[0]) == VoxelPalette.Surface.STONE else "found"])
	var e := D.dress(c, spec)
	var side: float = pl["side"]
	var tx: float = pl["x"]
	var tz: float = pl["z"]
	var lx: float = (pl["loft"] as Vector2).x
	var lz: float = (pl["loft"] as Vector2).y
	var nave: int = pl["nave"]
	c.take(tx, tz, 3.0, 3.0)
	if nave > 0:
		c.take(tx, tz - 6.5, 3.4, 5.0)
	c.take(lx, lz, 3.9, 4.8)
	c.take(0.0, 11.0, 0.9, 3.0)
	# Boards: straight out to the loft, and aslant to the tower's door.
	var spot := PoiBody.spot_of("drowned_village")
	var gable := lz + 4.0
	var door := Vector3(tx, BOARDS, tz + 3.5)
	var from := Vector3(spot.x, 0.0, spot.y)
	for to: Vector3 in [Vector3(lx, BOARDS, gable - 0.1), door]:
		var run := Vector3(to.x - from.x, 0.0, to.z - from.z)
		var on := run / (from.z - to.z)                      # so far it goes for every metre towards the water
		var p0 := from + on * (from.z - BANK - 1.7)
		var p1 := from + on * (from.z - BANK - 0.9)
		if c.ground_m(p0.x, p0.z) < c.gy:
			_foot(c, Vector2(p1.x, p1.z), Vector2(p0.x - p1.x, p0.z - p1.z).normalized())
		else:
			D.ramp(c, "plank", Vector3(p0.x, 0.0, p0.z), Vector3(p1.x, BOARDS, p1.z), 1.25)
		D.boardwalk(c, Vector3(p1.x, BOARDS, p1.z), to, 1.25, FOOT, gone * 0.4)
		for q in 5:
			var w := from + run * (0.2 + 0.2 * float(q))
			c.take(w.x, w.z, 1.0, 1.0)
	D.box(c, "plank", tx - 1.25, BOARDS - 0.125, tz + 2.3, tx + 1.25, BOARDS, tz + 4.3)
	for s: Vector2 in [Vector2(-1.1, 4.1), Vector2(1.1, 4.1)]:
		D.box(c, "timber", tx + s.x - 0.12, FOOT, tz + s.y - 0.12, tx + s.x + 0.12, BOARDS - 0.125, tz + s.y + 0.12)
	_tower(c, e, spec, pl, gone)
	# The sill: the door was cut through the wall, its foot is laid with boards.
	D.box(c, "plank", tx - 0.6, BOARDS - 0.25, tz + 1.8, tx + 0.6, BOARDS, tz + 3.2)
	if nave > 0:
		_nave(c, e, tx, tz, gone, nave == 2)
	_loft(c, e, spec, lx, lz, gone)
	_roofs(c, e, spec, gone)
	_drowned_things(e, tx, side, gone)
	if D.used(spec, "burnt"):
		D.scorch(c, 0.55)
		D.scorch(e, 0.55)
	_bank(c, e, spec, Vector3(0.0, 0.0, BANK + 1.4), -side)
	if D.used(spec, "tended"):
		for p: Vector3 in [Vector3(lx * 0.45 - side * 0.8, BOARDS, lerpf(12.5, gable, 0.45)), Vector3(lx - side * 1.2, BOARDS, gable + 0.5), Vector3(tx + side * 1.1, BOARDS, tz + 4.0), Vector3(tx * 0.55 + side * 0.8, BOARDS, lerpf(12.5, door.z, 0.55))]:
			var f := D.Frame.new(e, p)
			f.bar("timber", Vector3(0.0, FOOT - BOARDS, 0.0), Vector3(0.0, 1.7, 0.0), 0.14)
			f.bar("timber", Vector3(0.0, 1.7, 0.0), Vector3(0.4, 1.7, 0.0), 0.12)
			D.lantern(e, f.w(Vector3(0.4, 1.6, 0.0)), true, 6.0, 1.0)
			f.box("accent", Vector3(-0.16, 1.0, -0.16), Vector3(0.16, 1.3, 0.16))
	D.settle(c, e, gone, WATER)


## Where the bank falls away the boards' foot goes down to it, a foot for two along: it had ended at the floor's height, and the land lay
## 0.7 m under that, so that nobody came up (found by keys on seed 5).
static func _foot(c: PoiCanvas, top: Vector2, d: Vector2) -> void:
	var hw := 0.625
	for k in range(c.vk(top.y - 1.0), c.vk(top.y + 3.8)):
		for i in range(c.vi(top.x - 3.6), c.vi(top.x + 3.6)):
			var p := Vector2((float(i - c.cx) + 0.5) * PoiCanvas.S, (float(k - c.cz) + 0.5) * PoiCanvas.S) - top
			var t := p.dot(d)
			if t < -0.05 or t > 3.6 or absf(p.x * d.y - p.y * d.x) > hw:
				continue
			var y := c.gy + int(roundf((BOARDS - t * 0.5) * PoiCanvas.INV)) - 1
			var l := c.ground_at(i, k)
			if y < l:
				continue
			c.fill("soil", i, maxi(l - 2, 1), k, i, y, k)
			c.fill_id(c.shade("plank", int(t / 0.1875) / 3, 3, 1), i, y, k, i, y, k)


## Square, leaning, its foot in the silt: a stair round the walls, the bell chamber, a roof in the people's way.
static func _tower(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, pl: Dictionary, gone: float) -> void:
	var x: float = pl["x"]
	var z: float = pl["z"]
	var flights: int = pl["flights"]
	var f := D.Frame.new(c, Vector3(x, FOOT, z), pl["turn"])
	var hw := 2.45
	var t := 0.5
	var fl := 2.0 + BOARDS          # the floor inside: silt and laid boards, level with the walk
	var top: float = pl["top"]
	var plate: float = top + float(pl["chamber"])
	for s: float in [-1.0, 1.0]:
		f.masonry("stone", Vector3(-hw, -0.2, s * (hw - t * 0.5) - t * 0.5), Vector3(hw, plate, s * (hw - t * 0.5) + t * 0.5))
		f.masonry("stone", Vector3(s * (hw - t * 0.5) - t * 0.5, -0.2, -hw + t), Vector3(s * (hw - t * 0.5) + t * 0.5, plate, hw - t))
		# Corner stones, and a string course under the bell.
		for s2: float in [-1.0, 1.0]:
			var q := 0
			var y := -0.2
			while y < plate:
				var l := 0.5
				f.box("quoin", Vector3(minf(s * hw, s * (hw - l)), y, minf(s2 * hw, s2 * (hw - 1.2 + l))), Vector3(maxf(s * hw, s * (hw - l)), y + 0.5, maxf(s2 * hw, s2 * (hw - 1.2 + l))))
				y += 0.5
				q += 1
	# Within, plain plaster.
	f.box("stone", Vector3(-hw + t - 0.14, 2.0, -hw + t - 0.14), Vector3(hw - t + 0.14, plate, hw - t + 0.14))
	f.box("", Vector3(-hw + t, -0.2, -hw + t), Vector3(hw - t, plate, hw - t))
	for yy: float in [top - 0.35, plate - 0.2]:
		f.box("quoin", Vector3(-hw - 0.14, yy, -hw - 0.14), Vector3(hw + 0.14, yy + 0.25, hw + 0.14))
	f.box("", Vector3(-hw + t, plate - 0.2, -hw + t), Vector3(hw - t, plate + 0.05, hw - t))
	f.box("", Vector3(-hw + t, top - 0.35, -hw + t), Vector3(hw - t, top - 0.1, hw - t))
	# Silt inside, a floor of boards.
	f.box("soil", Vector3(-hw + t, -0.2, -hw + t), Vector3(hw - t, fl - 0.12, hw - t))
	f.boards("plank", Vector3(-hw + t, fl - 0.12, -hw + t), Vector3(hw - t, fl, hw - t), 0, 0.3)
	# The door, once a window: the old one is under the silt.
	_pointed(f, 2, hw, 0.0, 0.62, fl, 2.2)
	for s3: float in [-1.0, 1.0]:
		f.bar("quoin", Vector3(s3 * 0.8, fl, hw + 0.05), Vector3(s3 * 0.8, fl + 1.7, hw + 0.05), 0.25)
	# The bell chamber's openings, a sill of half a metre under each.
	for ax: int in [0, 2]:
		for s4: float in [-1.0, 1.0]:
			_pointed(f, ax, s4 * hw, 0.0, 0.8, top + 0.55, 2.0)
	for q2 in 3:
		_slit(f, [0, 2, 0][q2], [hw, -hw, -hw][q2], fl + 1.6 + float(q2) * 1.7)
	# The stair winds up the walls, a flight a side and a landing in each corner. It was hung level, or was hung again: the
	# tower leans, its steps do not, for nobody climbs a riser of two hands.
	var r := hw - t - 0.5
	var corners: Array[Vector2] = [Vector2(r, r), Vector2(r, -r), Vector2(-r, -r), Vector2(-r, r)]
	var mid := func(y: float) -> Vector3:
		return f.w(Vector3(0.0, y, 0.0))
	var last := corners[(flights - 1) % 4]
	var end := corners[flights % 4]
	var before := corners[(flights - 2) % 4]
	var m: Vector3 = mid.call(top)
	var lo := hw - t + 0.3
	D.box(c, "plank", m.x - lo, m.y - 0.125, m.z - lo, m.x + lo, m.y, m.z + lo)
	var ld := (end - last).normalized()
	var bd := (last - before).normalized()
	for o: Array in [[last - Vector2(0.6, 0.6), end - ld * 0.5], [last - bd * 1.4, last]]:
		var a2: Vector2 = o[0]
		var b2: Vector2 = o[1]
		var x0 := minf(minf(a2.x, b2.x), last.x) - (0.55 if absf(ld.x) < 0.5 or o[1] == last else 0.0)
		var x1 := maxf(maxf(a2.x, b2.x), last.x) + (0.55 if absf(ld.x) < 0.5 or o[1] == last else 0.0)
		var z0 := minf(minf(a2.y, b2.y), last.y) - (0.55 if absf(ld.y) < 0.5 or o[1] == last else 0.0)
		var z1 := maxf(maxf(a2.y, b2.y), last.y) + (0.55 if absf(ld.y) < 0.5 or o[1] == last else 0.0)
		D.cut(c, m.x + x0, m.y - 0.125, m.z + z0, m.x + x1, m.y, m.z + z1)
	c.hook("way", Vector3(x, BOARDS, z + 3.6), PI)
	c.hook("way", Vector3(x, BOARDS, z + 1.2), PI)
	for q3 in flights + 1:
		var y3 := fl + RISE * float(q3)
		var at: Vector3 = mid.call(y3)
		var k := corners[q3 % 4]
		if q3 == 0:
			c.hook("way", at + Vector3(k.x, 0.0, k.y))
		elif q3 < flights:
			var ox := signf(k.x) * 0.3                              # let into the walls: that is what carries it
			var oz := signf(k.y) * 0.3
			D.box(c, "plank", at.x + k.x - 0.55 + minf(ox, 0.0), at.y - 0.25, at.z + k.y - 0.55 + minf(oz, 0.0), at.x + k.x + 0.55 + maxf(ox, 0.0), at.y, at.z + k.y + 0.55 + maxf(oz, 0.0))
			c.hook("way", at + Vector3(k.x, 0.0, k.y))
		elif q3 == flights:
			c.hook("way", at + Vector3(k.x, 0.0, k.y))
			break
		var n := corners[(q3 + 1) % 4]
		var dd := (n - k).normalized() * 0.5
		var up: Vector3 = mid.call(y3 + RISE)
		D.ramp(c, "plank", at + Vector3(k.x + dd.x, 0.0, k.y + dd.y), up + Vector3(n.x - dd.x, 0.0, n.y - dd.y), 1.0)
	c.hook("inside", m - Vector3(last.x + end.x, 0.0, last.y + end.y) * 0.2)
	c.hook("bell", m)
	if D.used(spec, "view"):
		D.pennant(c, f.w(Vector3(0.5, top + 0.75, hw + 0.05)))
	c.hook("act:view", Vector3(x, BOARDS, z + 3.6), PI)
	if D.used(spec, "robbed"):
		# They let the bell down on a rope, and the beam lies where it was sawn.
		# (Beam by the wall away from the stair's head, ropes to both sides of the boards: a man still goes in and up, Y's PW7.)
		var by := -signf(last.y) * (hw - 0.5) if absf(last.y) > 0.05 else -(hw - 0.5)
		f.bar("timber", Vector3(-hw + 0.7, top + 0.12, by), Vector3(hw - 0.9, top + 0.12, by), 0.26)
		D.rope(c, f.w(Vector3(0.6, top + 0.6, hw + 0.1)), Vector3(x + 1.25, BOARDS, z + 4.1), 0.5)
		D.rope(c, f.w(Vector3(-0.6, top + 0.6, hw + 0.1)), Vector3(x - 1.25, BOARDS, z + 4.1), 0.7)
	else:
		f.bar("timber", Vector3(-hw + 0.2, plate - 0.2, 0.0), Vector3(hw - 0.2, plate - 0.2, 0.0), 0.3)
	match int(pl["head"]):
		1:
			_parapet(f, hw, plate, gone)
		2:
			# A saddle roof, its ridge across the water.
			D.gable_roof(f, hw * 2.0, hw * 2.0, plate, gone * 0.35, 0.35, Callable(), true)
			for s6: float in [-1.0, 1.0]:
				D.gable_end(f, s6 * (hw - 0.15), hw * 2.0, plate, 0.0)
		_:
			_cap(f, hw, plate, gone)
	# What the water did to it: weed as high as it has stood.
	for k in range(c.vk(z - 3.2), c.vk(z + 3.2)):
		for i in range(c.vi(x - 3.2), c.vi(x + 3.2)):
			for yv in range(c.vy(-1.2), c.vy(0.35 + 0.35 * VoxelVolume.value_noise(float(i) / 4.0, float(k) / 4.0, c.seed_v))):
				var v := c.vol.get_voxel(i, yv, k)
				if v != 0 and c.pal.surface_of(v) == VoxelPalette.Surface.STONE and VoxelVolume.value_noise(float(i + k) / 5.0, float(yv) / 4.0, c.seed_v + 3) < 0.62:
					c.vol.set_voxel(i, yv, k, c.ids("moss")[0])


## A pointed opening through a wall whose outer face is at `face` on axis `ax` (0 x, 2 z).
static func _pointed(f: D.Frame, ax: int, face: float, mid: float, half: float, y: float, hv: float) -> void:
	var n := 5
	for q in n:
		var u0 := half * float(q) / float(n)
		var u1 := half * float(q + 1) / float(n)
		var top := y + hv - half * 1.3 + half * 1.3 * sqrt(1.0 - pow((u0 + u1) * 0.5 / half, 1.6))
		for s: float in [-1.0, 1.0]:
			var a := Vector3(mid + minf(s * u0, s * u1), y, face - signf(face) * 0.75)
			var b := Vector3(mid + maxf(s * u0, s * u1), top, face + signf(face) * 0.3)
			if ax == 0:
				a = Vector3(a.z, a.y, a.x)
				b = Vector3(b.z, b.y, b.x)
			f.box("", a, b)


static func _slit(f: D.Frame, ax: int, face: float, y: float) -> void:
	_pointed(f, ax, face, 0.0, 0.2, y, 1.0)


## The tower's roof: a spire where they build steep, two swept tiers where ridges sweep, a low cap elsewhere.
static func _cap(f: D.Frame, hw: float, y: float, gone: float) -> void:
	var c := f.c
	var tiers := [[hw + 0.45, 0.0, minf(D.pitch(c) * 1.25, 1.15) * hw]]
	if D.swept(c):
		tiers = [[hw + 0.9, 0.0, 1.5], [hw * 0.62, 1.3, 2.6]]
	var tip := 0.0
	for t: Array in tiers:
		var n := maxi(int(float(t[2]) / 0.375), 4)
		for q in n:
			var u := float(q) / float(n)
			var r := float(t[0]) * (1.0 - u)
			if D.swept(c):
				r = float(t[0]) * (pow(1.0 - u, 1.7) * 0.8 + 0.2 * (1.0 - u))
			if gone > 0.7 and u > 0.45 and tiers.size() == 1:
				# Its head is off: bare rafters.
				if q % 2 == 0:
					for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
						f.bar("timber", Vector3(s.x * float(t[0]) * 0.52, y + float(t[2]) * 0.45, s.y * float(t[0]) * 0.52), Vector3(s.x * r, y + u * float(t[2]) + 0.1, s.y * r), 0.14)
				continue
			var y0 := y + float(t[1]) + u * float(t[2])
			var step := float(t[2]) / float(n) + 0.02
			f.box("roof", Vector3(-r, y0, -r), Vector3(r, y0 + step, r))
			if r > 0.7 and u > 0.05:
				f.box("", Vector3(-r + 0.35, y0 - 0.1, -r + 0.35), Vector3(r - 0.35, y0 + step - 0.24, r - 0.35))
			if gone > 0.35 and r > 0.8 and c.r01() < gone * 0.55:
				var s3 := 1.0 if c.r01() < 0.5 else -1.0
				var xx := c.rrange(-r * 0.6, r * 0.6)
				f.box("", Vector3(xx - 0.35, y0 - 0.02, s3 * r - 0.3), Vector3(xx + 0.35, y0 + step, s3 * r + 0.3))
		tip = maxf(tip, y + float(t[1]) + float(t[2]))
	f.bar(D.METAL, Vector3(0.0, tip - 0.5, 0.0), Vector3(0.0, tip + 1.1, 0.0), 0.12)
	# A weather fish: it has pointed the same way for years.
	f.box("rust", Vector3(-0.45, tip + 0.7, -0.05), Vector3(0.35, tip + 1.0, 0.05))
	f.box("rust", Vector3(0.35, tip + 0.6, -0.05), Vector3(0.5, tip + 1.15, 0.05))


## No roof at all: a breast of stone round a flat of boards, broken on the weather side.
static func _parapet(f: D.Frame, hw: float, y: float, gone: float) -> void:
	f.box("plank", Vector3(-hw + 0.3, y - 0.1, -hw + 0.3), Vector3(hw - 0.3, y + 0.06, hw - 0.3))
	for s: float in [-1.0, 1.0]:
		for q in 5:
			var u := -hw + hw * 2.0 * float(q) / 5.0
			var hv := (1.1 if q % 2 == 0 else 0.5) * (0.35 if s < 0.0 and q > 2 and gone > 0.35 else 1.0)
			f.box("stone", Vector3(u, y, s * (hw - 0.2) - 0.22), Vector3(u + hw * 0.4, y + hv, s * (hw - 0.2) + 0.22))
			f.box("stone", Vector3(s * (hw - 0.2) - 0.22, y, u), Vector3(s * (hw - 0.2) + 0.22, y + hv, u + hw * 0.4))
	f.bar("rust", Vector3(hw - 0.4, y, hw - 0.4), Vector3(hw - 0.4, y + 2.0, hw - 0.4), 0.14)


## The church behind the tower: walls with tall windows, three trusses, no roof; the stones of its yard lean about it.
static func _nave(c: PoiCanvas, e: PoiCanvas, x: float, z: float, gone: float, roofed: bool) -> void:
	var f := D.Frame.new(c, Vector3(x, FOOT, z - 2.4))
	var ln := minf(7.2, c.half.y + z - 3.4)
	var hv := 4.2
	for s: float in [-1.0, 1.0]:
		var y := -0.1
		var row := 0
		while y < hv:
			var q := -ln
			while q < -0.01:
				var to := minf(q + 1.5, 0.0)
				var n := 0.0 if roofed else VoxelVolume.value_noise(floorf(q) * 0.45 + s * 8.0, 2.0, c.seed_v + 15)
				if y < hv * (1.0 - gone * n * 0.9):
					f.box("stone", Vector3(s * 2.9 - 0.22, y, q), Vector3(s * 2.9 + 0.22, y + 0.5, to))
				q = to
			y += 0.5
			row += 1
		var m := int(ln / 2.2)
		for w in m:
			_pointed(D.Frame.new(c, f.w(Vector3(0.0, 0.0, -1.5 - float(w) * 2.2))), 0, s * 3.0, 0.0, 0.42, 2.0, 2.0)
	# The far gable with its great window.
	for q2 in 12:
		var xx := -3.0 + float(q2) * 0.5
		var top := hv + (3.0 - absf(xx + 0.25)) * D.pitch(c)
		top *= 1.0 - gone * 0.55 * VoxelVolume.value_noise(xx * 0.7, 7.0, c.seed_v + 19)
		var y3 := -0.1
		while y3 < top:
			f.box("stone", Vector3(xx, y3, -ln - 0.22), Vector3(xx + 0.5, minf(y3 + 0.5, top), -ln + 0.22))
			y3 += 0.5
	var gf := D.Frame.new(c, f.w(Vector3(0.0, 0.0, -ln)))
	_pointed(gf, 2, 0.24, 0.0, 1.0, 2.1, 3.3)
	gf.bar("stone", Vector3(0.0, 0.0, 0.0), Vector3(0.0, 5.0, 0.0), 0.2)
	var o := D.Frame.new(e, f.at, f.b)
	if roofed:
		# Of this one the roof still holds: one looks in at the windows, over black water.
		var rf := f.sub(Vector3(0.0, 0.0, -ln * 0.5), Basis(Vector3.UP, PI * 0.5))
		D.gable_roof(rf, ln, 5.8, hv, 0.1 + gone * 0.4, 0.35, Callable(), true)
	for q3 in 2 if not roofed else 0:
		if c.r01() < gone * 0.7:
			continue
		var zz := -ln * (0.3 + 0.35 * float(q3))
		var r := hv - 0.2
		var peak := r + 2.9 * D.pitch(c)
		o.bar("timber", Vector3(-2.9, r, zz), Vector3(2.9, r, zz), 0.24)
		o.bar("timber", Vector3(-2.9, r, zz), Vector3(0.0, peak, zz), 0.22)
		o.bar("timber", Vector3(2.9, r, zz), Vector3(0.0, peak, zz), 0.22)
		o.bar("timber", Vector3(0.0, r, zz), Vector3(0.0, peak, zz), 0.18)
		# What carries it when the wall under it is gone.
		for s2: float in [-1.0, 1.0]:
			f.bar("stone", Vector3(s2 * 2.9, 0.0, zz), Vector3(s2 * 2.9, r, zz), 0.4)


## The house whose loft is dry: its gable looks at the boards, a chest under the roof tree, a bed, a hearthless room.
static func _loft(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, x: float, z: float, gone: float) -> void:
	var w := 7.6
	var d := 6.4 if D.pitch(c) < 1.15 else 5.4
	var f := D.Frame.new(c, Vector3(x, FOOT, z), Basis(Vector3.UP, PI * 0.5))
	var o := D.Frame.new(e, f.at, f.b)
	# Local x runs towards the land: minus x is the way in after the quarter turn.
	var eave := 2.0 + BOARDS
	var front := 1.0 if f.w(Vector3(1.0, 0.0, 0.0)).z > z else -1.0
	_core(f, w, d, eave - 0.1)
	f.boards("plank", Vector3(-w * 0.5 + 0.1, eave - 0.12, -d * 0.5 + 0.1), Vector3(w * 0.5 - 0.1, eave, d * 0.5 - 0.1), 2, 0.5)
	# Where they roof low the walls go on up, so that one stands in it.
	var knee := maxf(2.7 - d * 0.5 * D.pitch(c), 0.0)
	var roof := eave + knee
	if knee > 0.1:
		for s: float in [-1.0, 1.0]:
			f.box("wall", Vector3(-w * 0.5, eave - 0.1, s * d * 0.5 - 0.1), Vector3(w * 0.5, roof, s * d * 0.5 + 0.1))
			f.box("wall", Vector3(front * w * 0.5 - 0.1, eave - 0.1, minf(s * 0.72, s * d * 0.5)), Vector3(front * w * 0.5 + 0.1, roof, maxf(s * 0.72, s * d * 0.5)))
		f.box("wall", Vector3(-front * w * 0.5 - 0.1, eave - 0.1, -d * 0.5), Vector3(-front * w * 0.5 + 0.1, roof, d * 0.5))
	D.gable_roof(f, w, d, roof, gone * 0.45, 0.5, func(px: float, _s: float, down: float) -> int:
		# One hole, towards the ridge, lights the room; over the bed it holds.
		if px * front < -1.6 and down > 0.12:
			return 1
		return 0)
	# Boards over the collar beams: what is above them nobody has looked into.
	var over := d * 0.5 * D.pitch(c) - 2.3
	if over > 0.3:
		var wide := over / D.pitch(c)
		for q0 in 3:
			var u0 := float(q0) / 3.0
			f.box("dark" if q0 > 0 else "plank", Vector3(-w * 0.5 + 0.06, roof + 2.3 + over * u0, -wide * (1.0 - u0)), Vector3(w * 0.5 - 0.06, roof + 2.3 + over * (u0 + 0.34), wide * (1.0 - u0)))
	D.gable_end(f, front * (w * 0.5 - 0.1), d, roof, gone * 0.2, Vector2(0.72, 2.1 - knee))
	D.gable_end(f, -front * (w * 0.5 - 0.1), d, roof, gone * 0.25)
	_chimney(f, Vector3(-front * (w * 0.5 + 0.4), 0.0, 0.0), roof + d * 0.5 * D.pitch(c) + 1.1)
	var robbed := D.used(spec, "robbed")
	D.chest(D.Frame.new(c, f.w(Vector3(front * (w * 0.5 - 2.6), 0.0, 0.0))), Vector3(0.0, eave, 0.0), robbed)
	c.hook("act:search", f.w(Vector3(front * (w * 0.5 - 0.8), eave, 0.0)), PI)
	f.box("plank", Vector3(-front * 2.2 - 1.0, eave, -1.6), Vector3(-front * 2.2 + 1.0, eave + 0.35, -0.7))
	f.box("cloth" if D.alive(c) else "straw", Vector3(-front * 2.2 - 0.95, eave + 0.35, -1.55), Vector3(-front * 2.2 + 0.9, eave + 0.5, -0.75))
	if robbed:
		# Every board they thought hollow is up.
		f.boards("plank", Vector3(-front * 1.6 - 0.9, eave, 1.1), Vector3(-front * 1.6 + 0.9, eave + 0.3, 1.9), 0, 0.3, 0.4)
		f.box("straw", Vector3(front * 1.2 - 0.7, eave, -1.9), Vector3(front * 1.2 + 0.7, eave + 0.12, -1.1))
	else:
		D.barrel(f, Vector3(-front * 1.6, eave, 1.55))
	c.hook("person:fisher", f.w(Vector3(front * 1.0, eave, 1.1)))
	c.hook("room", f.w(Vector3(-front * 0.6, eave, 0.0)))
	var tie := f.w(Vector3(front * 1.0, eave + d * 0.5 * D.pitch(c) - 0.35, 0.0))
	if D.alive(c):
		D.lantern(c, tie, true, 9.0)
		c.hook("smoke", f.w(Vector3(-front * (w * 0.5 + 0.4), eave + d * 0.5 * D.pitch(c) + 1.4, 0.0)))
		# Eel traps on a line under the gable, the catch over a pole.
		for q in 4:
			var p := f.w(Vector3(front * (w * 0.5 + 0.35), eave + 1.0, -2.6 + float(q) * 0.5 + (2.9 if q > 1 else 0.0)))
			var g := D.Frame.new(e, p)
			g.bar("straw", Vector3(0.0, -0.55, 0.0), Vector3(0.0, 0.1, 0.0), 0.3)
			g.bar("rope", Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.5, 0.0), 0.12)
			g.bar("timber", Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.5, -0.7), 0.12)


## A house to its eaves: silt has filled it, so it is one block, its walls' timbers showing where they clear the water.
static func _core(f: D.Frame, w: float, d: float, hv: float) -> void:
	f.box("wall", Vector3(-w * 0.5, 0.0, -d * 0.5), Vector3(w * 0.5, hv, d * 0.5))
	for s: float in [-1.0, 1.0]:
		for q in 3:
			var x := lerpf(-w * 0.5 + 0.1, w * 0.5 - 0.1, float(q) / 2.0)
			f.box("timber", Vector3(x - 0.1, 0.9, s * d * 0.5 - 0.08), Vector3(x + 0.1, hv, s * d * 0.5 + 0.08))


static func _chimney(f: D.Frame, p: Vector3, top: float) -> void:
	f.masonry("stone", p + Vector3(-0.45, 0.0, -0.5), Vector3(p.x + 0.45, top, p.z + 0.5), 0.5, 0.9)
	f.box("dark", Vector3(p.x - 0.2, top - 0.2, p.z - 0.25), Vector3(p.x + 0.2, top + 0.01, p.z + 0.25))
	f.box("quoin", Vector3(p.x - 0.55, top - 0.45, p.z - 0.6), Vector3(p.x + 0.55, top - 0.25, p.z + 0.6))


## The other roofs, each sunk and tilted its own way; one carries a boat.
## (Each tells where it lies, hook `roof`. When the village has got up, `mo_up`, or the first of them for good, `mo_told`, the moment sets the
## house down there (world/wild/moments/kinds/drowned_village.gd) and the sunk one is left out, with the same throws of the dice.)
static func _roofs(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, gone: float) -> void:
	var n := 3 if D.pitch(c) < 1.15 and not D.swept(c) else 2      # where they build steep, a roof is twice a roof
	var made := 0
	var boat := false
	for _q in 60:
		if made >= n:
			break
		var x := c.rrange(-c.half.x + 4.0, c.half.x - 4.0)
		var z := c.rrange(-c.half.y + 3.6, 4.6)
		var turn := c.r01() < 0.5
		var steep := D.pitch(c) > 1.15 or D.swept(c)
		var w := c.rrange(4.6, 6.2) - (0.7 if steep else 0.0)
		var d := c.rrange(3.5, 4.5) - (0.6 if steep else 0.0)
		var hx := (d if turn else w) * 0.5 + 0.9
		var hz := (w if turn else d) * 0.5 + 0.9
		if not c.is_free(x, z, hx, hz):
			continue
		c.take(x, z, hx, hz)
		made += 1
		c.hook("roof", Vector3(x, 0.0, z), PI * 0.5 if turn else 0.0)
		var up := D.used(spec, "mo_up") or made == 1 and D.used(spec, "mo_told")
		var was := [c.vol.get_data(), e.vol.get_data()] if up else []
		var ruin := clampf(gone * c.rrange(0.45, 1.15), 0.0, 0.95)
		var sink := c.rrange(-0.5, 0.35) - ruin * 0.35
		# Each has settled its own way: by the ridge or by the side.
		var tilt := Basis(Vector3.BACK, deg_to_rad(c.rrange(3.0, 8.0) * (1.0 if c.r01() < 0.5 else -1.0))) if c.r01() < 0.6 else Basis(Vector3.RIGHT, deg_to_rad(c.rrange(-7.0, 7.0)))
		var f := D.Frame.new(c, Vector3(x, FOOT, z), Basis(Vector3.UP, PI * 0.5 if turn else 0.0) * tilt)
		var eave := 2.05 + sink
		_core(f, w, d, eave - 0.2)
		D.gable_roof(f, w, d, eave, ruin * 0.7, 0.4, Callable(), true)
		for s: float in [-1.0, 1.0]:
			D.gable_end(f, s * (w * 0.5 - 0.1), d, eave, ruin * 0.4)
		f.bar("timber", Vector3(0.0, eave - 0.3, 0.0), Vector3(0.0, eave + d * 0.5 * D.pitch(c), 0.0), 0.2)
		if c.r01() < 0.75:
			_chimney(f, Vector3((w * 0.5 + 0.35) * (1.0 if c.r01() < 0.5 else -1.0), 0.0, 0.0), eave + d * 0.5 * D.pitch(c) + c.rrange(0.3, 1.1))
		elif not boat:
			boat = true
		if made == 1:
			# The flood's own mark: a skiff across the ridge.
			var top := eave + d * 0.5 * D.pitch(c)
			var b := D.Frame.new(e, f.at, f.b).sub(Vector3(0.4, top - 0.06, 0.2), Basis(Vector3.UP, PI * 0.5 + 0.5) * Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.BACK, 0.12))
			D.skiff(b, 4.2, 0.0)
		if up:
			c.vol.set_data(was[0])
			e.vol.set_data(was[1])


## Lane and yard under water: posts, the well's sweep, trees, gravestones, reeds at the edge.
static func _drowned_things(c: PoiCanvas, tx: float, side: float, gone: float) -> void:
	var f := D.Frame.new(c, Vector3.ZERO)
	var wx := -side * 1.2 + c.rrange(-0.8, 0.8)
	var wz := c.rrange(-3.0, 1.5)
	if c.is_free(wx, wz, 1.3, 1.3):
		f.bar("timber", Vector3(wx, FOOT, wz), Vector3(wx, 1.9, wz), 0.26)
		f.bar("timber", Vector3(wx - 1.5, 0.6, wz), Vector3(wx + 2.6, 3.5, wz), 0.18)
		f.box("stone", Vector3(wx - 1.75, 0.3, wz - 0.25), Vector3(wx - 1.35, 0.8, wz + 0.25))
		c.fill("rope", c.vi(wx + 2.5), c.vy(1.1), c.vk(wz), c.vi(wx + 2.5), c.vy(3.4), c.vk(wz))
		c.take(wx + 0.5, wz, 2.2, 0.6)
	var x := -c.half.x + 1.2
	var fz := c.rrange(6.2, 7.2)
	while x < c.half.x - 1.0:
		if c.is_free(x, fz, 0.3, 0.3) and c.r01() > gone * 0.5:
			f.bar("timber", Vector3(x, FOOT, fz), Vector3(x + c.rrange(-0.15, 0.15), c.rrange(0.0, 0.55), fz + c.rrange(-0.1, 0.1)), 0.16)
		x += c.rrange(2.6, 3.6)
	for q in 3:
		var gx := tx + (3.7 + c.rrange(0.0, 2.0)) * (1.0 if q % 2 == 0 else -1.0)
		var gz := c.rrange(-c.half.y + 1.5, -4.0)
		if not c.is_free(gx, gz, 0.4, 0.3):
			continue
		var g := D.Frame.new(c, Vector3(gx, FOOT, gz), Basis(Vector3.BACK, c.rrange(-0.22, 0.22)) * Basis(Vector3.RIGHT, c.rrange(-0.2, 0.2)))
		g.box("stone", Vector3(-0.28, 0.0, -0.09), Vector3(0.28, c.rrange(2.0, 2.5), 0.09))
		c.take(gx, gz, 0.4, 0.3)
	for _q2 in 16:
		var sx := c.rrange(-c.half.x + 2.4, c.half.x - 2.4)
		var sz := c.rrange(-c.half.y + 2.4, 6.8)
		if c.is_free(sx, sz, 1.0, 1.0):
			D.snag(c, sx, FOOT, sz, c.rrange(5.0, 7.5), Vector3(c.rrange(-0.8, 0.8), 0.0, c.rrange(-0.8, 0.8)))
			c.take(sx, sz, 1.0, 1.0)
			break
	for q3 in 5:
		var rx := c.rrange(-c.half.x + 1.0, c.half.x - 1.0)
		var rz := c.rrange(6.5, 9.0)
		if not c.is_free(rx, rz, 0.25, 0.25):
			continue
		for _s in c.rint(3, 5):
			var i := c.vi(rx) + c.rint(-2, 2)
			var k := c.vk(rz) + c.rint(-2, 2)
			var hv := c.rint(5, 11)
			c.fill("moss", i, c.vy(FOOT + 0.4), k, i, c.gy + hv, k)
			if hv > 8:
				c.fill("bark", i, c.gy + hv - 1, k, i, c.gy + hv, k)


## The bank: a stone with the year's mark and the names, a punt drawn up, somebody's things.
static func _bank(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, quay: Vector3, side: float) -> void:
	var sx := side * 2.6
	var f := D.Frame.new(c, Vector3(sx, 0.0, 11.40), Basis(Vector3.UP, c.rrange(-0.2, 0.2)) * Basis(Vector3.BACK, c.rrange(-0.06, 0.06)))
	f.box("stone", Vector3(-0.6, -0.6, -0.4), Vector3(0.6, 0.3, 0.4))
	f.box("stone", Vector3(-0.42, 0.3, -0.18), Vector3(0.42, 2.0, 0.18))
	f.box("stone", Vector3(-0.28, 2.0, -0.18), Vector3(0.28, 2.2, 0.18))
	for q in 5:
		f.box("dark", Vector3(-0.3, 0.6 + 0.2 * float(q), 0.18), Vector3(0.05 + 0.25 * c.h(q, 3), 0.68 + 0.2 * float(q), 0.26))
	# How high it stood that night.
	f.box("accent", Vector3(-0.42, 1.72, 0.16), Vector3(0.42, 1.8, 0.27))
	if D.used(spec, "read"):
		# Whoever read the names rubbed the moss from them, and left a light.
		D.box(c, "lamp", sx - 0.6, 0.0, 11.9, sx - 0.47, 0.3, 12.03)
		D.box(c, "canvas", sx - 0.3, 0.0, 11.9, sx + 0.3, 0.12, 12.2)
		D.glow(c, "lamp", Vector3(sx - 0.5, 0.75, 12.00), 0.6, 3.5)
	c.hook("act:read", Vector3(sx, 0.0, 12.40))
	c.take(sx, 11.40, 1.0, 1.0)
	if D.used(spec, "tended"):
		D.put(e, "flowers", sx - 0.9, 12.00, 0, {})
		f.box("lamp", Vector3(0.62, 0.0, 0.5), Vector3(0.76, 0.3, 0.62))
		D.glow(c, "lamp", f.w(Vector3(0.7, 0.5, 0.6)), 0.8, 4.0)
	var bx := side * 5.4
	var b := D.Frame.new(e, Vector3(bx, 0.02, 9.70), Basis(Vector3.UP, c.rrange(-0.35, 0.35)) * Basis(Vector3.BACK, 0.16))
	D.skiff(b, 4.0, 0.0 if D.alive(c) else 0.3)
	c.take(bx, 9.70, 1.2, 2.3)
	D.tread(c, spec, 0.0, 11.2, 14.9, 1.5)
	if D.alive(c):
		D.put(e, "net_rack", side * 8.4, 12.20, 0, {})
		D.put(e, "barrels", -side * 2.2, 13.60, 0, {"n": 2})


static func parts(spec: Dictionary) -> Array:
	if D.used(spec, "robbed"):
		return D.parts_of(spec)
	var pl := plan(spec)
	var at := Vector3(pl["x"], FOOT, pl["z"]) + (pl["turn"] as Basis) * Vector3(0.0, float(pl["top"]) + float(pl["chamber"]) - 0.35, 0.0)
	return D.parts_of(spec) + [{"id": "bell", "at": at, "half": Vector2(0.9, 0.9), "height": 0.4, "footing": 1.5, "axis": Vector3(0.0, 0.0, 1.0), "motion": "sway", "rate": 0.35, "amp": 0.12}]


## The bell, its pivot at the origin.
static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	if id != "bell":
		D.part_draw(id, c, spec)
		return
	D.role(c, "cast", [D.GILT, "rust"])
	var f := D.Frame.new(c, Vector3.ZERO)
	f.box("timber", Vector3(-0.35, -0.2, -0.12), Vector3(0.35, 0.05, 0.12))
	for q in 9:
		var y := -0.25 - float(q) * 0.11
		var r: float = [0.18, 0.3, 0.36, 0.38, 0.4, 0.43, 0.48, 0.56, 0.6][q]
		c.disc("cast", c.cx, c.cz, r * 8.0, c.vy(y), c.vy(y), 1)
		if q > 1:
			c.disc("dark", c.cx, c.cz, maxf(r * 8.0 - 1.6, 0.6), c.vy(y), c.vy(y), 1)
	f.bar(D.METAL, Vector3(0.0, -1.0, 0.0), Vector3(0.0, -1.35, 0.0), 0.16)
