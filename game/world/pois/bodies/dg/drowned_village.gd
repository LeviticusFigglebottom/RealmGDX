extends RefCounted
## The drowned village: the river moved, and a village stands in it to the eaves. Its bell tower leans over the water, the
## church behind it is walls and empty windows; roofs lie about it like upturned boats, one with a real boat on its
## ridge, left there by the flood. The bank and the way in are at +Z: one wades, or takes the boards somebody has laid
## from the bank to the loft of the one house that is dry under its roof, and on to the tower, whose stair still goes up
## to the bell. Tower left or right, five to eight roofs, how far they are gone: by the seed.
## states: occupied (an eel fisher lives in the loft), abandoned, ruined. Searched: chest and bell are gone, floors up;
## tended: lights for the drowned along the boards; burnt by its cause. The bell is a part: it sways in the wind.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
const BED := -1.25           # the silt under the water; everything stands down to a little under it
const FOOT := -2.0
const BANK := 8.7
const BOARDS := 0.5          # the walk's height: clear of the water, and of the layer the ground is filled under
## Its ground, in its own axes: dry from z = edge on, `bed` m under its floor over `shelf` m, the water's face at `level`.
const WATER := {"edge": 9.7, "bed": 1.25, "shelf": 4.0, "level": -0.35}


## What the seed says of the tower, the same for the body and for its bell.
static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return VoxelVolume.hash3(int(spec["seed"]), n, 13)
	var side := 1.0 if float(u.call(1)) < 0.5 else -1.0
	var tread := 7 if float(u.call(2)) < 0.34 else 8          # steps in a flight; three flights or four
	var flights := 4 if tread == 7 or float(u.call(3)) < 0.4 else 3
	var a := floorf(float(u.call(4)) * 4.0) * PI * 0.5       # it leans one way, not two
	return {"side": side, "x": side * lerpf(4.0, 7.5, float(u.call(5))), "z": lerpf(-5.5, -3.0, float(u.call(6))), "tread": tread, "flights": flights,
		"turn": Basis(Vector3(cos(a), 0.0, sin(a)), deg_to_rad(lerpf(2.5, 5.0, float(u.call(7))))), "top": 2.0 + BOARDS + 0.25 * float(tread * flights)}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var gone := D.wear(c, spec)
	var pl := plan(spec)
	# Dressed corners need a stone: where the land's deep ground is sand they are of the common one.
	D.role(c, "quoin", [String(c.g("stone2")) if c.pal.surface_of(c.ids("stone2")[0]) == VoxelPalette.Surface.STONE else "found"])
	var side: float = pl["side"]
	var tx: float = pl["x"]
	var tz: float = pl["z"]
	var lx := -side * c.rrange(4.5, 7.5)
	var lz := c.rrange(-0.5, 1.6)
	c.take(tx, tz, 3.0, 3.0)
	c.take(tx, tz - 6.5, 3.4, 5.0)
	c.take(lx, lz, 4.2, 5.2)
	# Boards: bank, loft, tower.
	var quay := Vector3(lx + side * 4.6, 0.0, BANK + 1.4)
	var e := D.dress(c, spec)
	var turn := Vector3(lx + side * 4.6, BOARDS, lz + 5.6)
	var loft := Vector3(lx, BOARDS, lz + 5.6)
	var door := Vector3(tx, BOARDS, tz + 3.2)
	var mid := Vector3(tx, BOARDS, lz + 5.6)
	D.boardwalk(c, quay, turn, 1.1, FOOT, gone * 0.25)
	D.boardwalk(c, turn - Vector3(side * 0.4, 0.0, 0.0), loft, 1.1, FOOT, gone * 0.25)
	D.boardwalk(c, turn - Vector3(side * 0.5, 0.0, 0.0), mid, 1.1, FOOT, gone * 0.3)
	D.boardwalk(c, mid + Vector3(0.0, 0.0, 0.5), door + Vector3(0.0, 0.0, -0.5), 1.1, FOOT, gone * 0.3)
	c.take((quay.x + mid.x) * 0.5, lz + 5.6, absf(mid.x - quay.x) * 0.5 + 0.9, 1.0)
	c.take(tx, (mid.z + door.z) * 0.5, 0.9, (mid.z - door.z) * 0.5 + 0.6)
	c.take(quay.x, (quay.z + turn.z) * 0.5, 0.9, 2.6)
	_tower(c, e, spec, pl, gone)
	_nave(c, e, tx, tz, gone)
	_loft(c, e, spec, lx, lz, gone)
	_roofs(c, e, gone)
	_drowned_things(e, tx, side, gone)
	if D.used(spec, "burnt"):
		D.scorch(c, 0.55)
		D.scorch(e, 0.55)
	_bank(c, e, spec, quay, side)
	if D.used(spec, "tended"):
		for p: Vector3 in [turn, loft.lerp(mid, 0.62), mid, mid.lerp(door, 0.5)]:
			var f := D.Frame.new(e, p + Vector3(0.62, 0.0, 0.0))
			f.bar("timber", Vector3(0.0, FOOT - BOARDS, 0.0), Vector3(0.0, 1.7, 0.0), 0.14)
			f.bar("timber", Vector3(0.0, 1.7, 0.0), Vector3(0.4, 1.7, 0.0), 0.12)
			D.lantern(e, f.w(Vector3(0.4, 1.6, 0.0)), true, 6.0, 1.0)
			f.box("accent", Vector3(-0.16, 1.0, -0.16), Vector3(0.16, 1.3, 0.16))

	D.weather(c, gone)
	D.weather(e, gone)


## Square, leaning, its foot in the silt: a stair round the walls, the bell chamber, a roof in the people's way.
static func _tower(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, pl: Dictionary, gone: float) -> void:
	var x: float = pl["x"]
	var z: float = pl["z"]
	var tread: int = pl["tread"]
	var f := D.Frame.new(c, Vector3(x, FOOT, z), pl["turn"])
	var hw := 2.45
	var t := 0.5
	var fl := 2.0 + BOARDS          # the floor inside: silt and laid boards, level with the walk
	var top: float = pl["top"]
	var plate := top + 3.0
	for s: float in [-1.0, 1.0]:
		f.masonry("stone", Vector3(-hw, -0.2, s * (hw - t * 0.5) - t * 0.5), Vector3(hw, plate, s * (hw - t * 0.5) + t * 0.5))
		f.masonry("stone", Vector3(s * (hw - t * 0.5) - t * 0.5, -0.2, -hw + t), Vector3(s * (hw - t * 0.5) + t * 0.5, plate, hw - t))
		# Corner stones, and a string course under the bell.
		for s2: float in [-1.0, 1.0]:
			var q := 0
			var y := -0.2
			while y < plate:
				var l := 0.75 if q % 2 == 0 else 0.45
				f.box("quoin", Vector3(minf(s * (hw + 0.06), s * (hw - l)), y, minf(s2 * (hw + 0.06), s2 * (hw - 1.2 + l))), Vector3(maxf(s * (hw + 0.06), s * (hw - l)), y + 0.375, maxf(s2 * (hw + 0.06), s2 * (hw - 1.2 + l))))
				y += 0.375
				q += 1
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
	# The stair winds up the walls: a flight a side, a landing in each corner.
	var r := hw - t - 0.5
	var corners: Array[Vector2] = [Vector2(r, r), Vector2(r, -r), Vector2(-r, -r), Vector2(-r, r)]
	var y2 := fl
	var at := 0
	while y2 < top - 0.05:
		var p := corners[at % 4]
		var n := corners[(at + 1) % 4]
		f.box("plank", Vector3(p.x - 0.5, y2 - 0.14, p.y - 0.5), Vector3(p.x + 0.5, y2, p.y + 0.5))
		f.bar("timber", Vector3(p.x, y2 - 0.6, p.y), Vector3(p.x, y2 - 0.1, p.y), 0.3)
		var steps := tread
		for st in steps:
			var pp := p.lerp(n, 0.2 + 0.68 * (float(st) + 0.5) / float(tread))
			y2 += 0.25
			var wx := 0.5 if p.x == n.x else 0.2
			var wz := 0.5 if p.y == n.y else 0.2
			f.box("plank", Vector3(pp.x - wx, y2 - 0.26, pp.y - wz), Vector3(pp.x + wx, y2, pp.y + wz))
		at += 1
	var hole := corners[(at - 1) % 4].lerp(corners[at % 4], 0.45)
	var along_z := corners[(at - 1) % 4].x == corners[at % 4].x
	# The chamber's floor, open where the stair comes up.
	var lo := -hw + t
	var hi := hw - t
	var bx := Vector2(0.55, 1.5) if along_z else Vector2(1.5, 0.55)
	for q3 in 12:
		var x0 := lerpf(lo, hi, float(q3) / 12.0)
		var x1 := lerpf(lo, hi, float(q3 + 1) / 12.0)
		var xm := (x0 + x1) * 0.5
		if absf(xm - hole.x) > bx.x:
			f.box("plank", Vector3(x0, top - 0.14, lo), Vector3(x1, top, hi))
			continue
		if hole.y - bx.y > lo + 0.1:
			f.box("plank", Vector3(x0, top - 0.14, lo), Vector3(x1, top, hole.y - bx.y))
		if hole.y + bx.y < hi - 0.1:
			f.box("plank", Vector3(x0, top - 0.14, hole.y + bx.y), Vector3(x1, top, hi))
	if D.used(spec, "view"):
		D.pennant(e, f.w(Vector3(0.5, top + 0.75, hw + 0.05)))
	c.hook("act:view", f.w(Vector3(-hole.x * 0.6, top, -hole.y * 0.6)))
	c.hook("bell", f.w(Vector3(0.0, top, 0.0)))
	if D.used(spec, "robbed"):
		# They let the bell down on a rope, and the beam lies where it was sawn.
		f.bar("timber", Vector3(-hw + 0.7, top + 0.12, 0.9), Vector3(hw - 0.9, top + 0.12, 0.3), 0.26)
		D.rope(c, f.w(Vector3(0.35, top + 0.6, hw + 0.1)), Vector3(x + 0.4, BOARDS, z + 5.6), 0.5)
		D.rope(c, f.w(Vector3(-0.35, top + 0.6, hw + 0.1)), Vector3(x - 0.4, BOARDS, z + 5.6), 0.7)
	else:
		f.bar("timber", Vector3(-hw + 0.2, top + 2.85, 0.0), Vector3(hw - 0.2, top + 2.85, 0.0), 0.3)
	_cap(f, hw, plate, gone)
	# What the water did to it: weed as high as it has stood.
	for k in range(c.vk(z - 3.2), c.vk(z + 3.2)):
		for i in range(c.vi(x - 3.2), c.vi(x + 3.2)):
			for yv in range(c.vy(-1.2), c.vy(0.35 + 0.35 * VoxelVolume.value_noise(float(i) / 4.0, float(k) / 4.0, c.seed_v))):
				var v := c.vol.get_voxel(i, yv, k)
				if v != 0 and c.pal.surface_of(v) == VoxelPalette.Surface.STONE and c.h(i, yv, k) < 0.7:
					c.vol.set_voxel(i, yv, k, c.shade("moss", i / 2, yv, k / 2))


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
	var tiers := [[hw + 0.45, 0.0, D.pitch(c) * 1.7 * hw]]
	if D.swept(c):
		tiers = [[hw + 0.9, 0.0, 1.5], [hw * 0.62, 1.3, 2.6]]
	var tip := 0.0
	for t: Array in tiers:
		var n := maxi(int(float(t[2]) / 0.22), 3)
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
	f.bar("iron", Vector3(0.0, tip - 0.5, 0.0), Vector3(0.0, tip + 1.1, 0.0), 0.12)
	# A weather fish: it has pointed the same way for years.
	f.box("rust", Vector3(-0.45, tip + 0.7, -0.05), Vector3(0.35, tip + 1.0, 0.05))
	f.box("rust", Vector3(0.35, tip + 0.6, -0.05), Vector3(0.5, tip + 1.15, 0.05))


## The church behind the tower: walls with tall windows, three trusses, no roof; the stones of its yard lean about it.
static func _nave(c: PoiCanvas, e: PoiCanvas, x: float, z: float, gone: float) -> void:
	var f := D.Frame.new(c, Vector3(x, FOOT, z - 2.4))
	var ln := minf(9.0, c.half.y + z - 3.4)
	var hv := 4.6
	for s: float in [-1.0, 1.0]:
		var y := -0.1
		var row := 0
		while y < hv:
			var q := -ln
			while q < -0.01:
				var e := minf(q + 0.75, 0.0)
				var n := VoxelVolume.value_noise(floorf(q) * 0.45 + s * 8.0, 2.0, c.seed_v + 15)
				if y < hv * (1.0 - gone * n * 0.9):
					f.box("stone", Vector3(s * 2.9 - 0.22, y, q), Vector3(s * 2.9 + 0.22, y + 0.375, e))
				q = e
			y += 0.375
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
			f.box("stone", Vector3(xx, y3, -ln - 0.22), Vector3(xx + 0.5, minf(y3 + 0.375, top), -ln + 0.22))
			y3 += 0.375
	var gf := D.Frame.new(c, f.w(Vector3(0.0, 0.0, -ln)))
	_pointed(gf, 2, 0.24, 0.0, 1.0, 2.1, 3.3)
	gf.bar("stone", Vector3(0.0, 0.0, 0.0), Vector3(0.0, 5.0, 0.0), 0.2)
	var o := D.Frame.new(e, f.at, f.b)
	for q3 in 3:
		if c.r01() < gone * 0.7:
			continue
		var zz := -ln * (0.25 + 0.25 * float(q3))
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
	var w := 9.0
	var d := 6.6
	var f := D.Frame.new(c, Vector3(x, FOOT, z), Basis(Vector3.UP, PI * 0.5))
	var o := D.Frame.new(e, f.at, f.b)
	# Local x runs towards the land: minus x is the way in after the quarter turn.
	var eave := 2.0 + BOARDS
	var front := 1.0 if f.w(Vector3(1.0, 0.0, 0.0)).z > z else -1.0
	_core(f, w, d, eave - 0.1)
	f.boards("plank", Vector3(-w * 0.5 + 0.1, eave - 0.12, -d * 0.5 + 0.1), Vector3(w * 0.5 - 0.1, eave, d * 0.5 - 0.1), 2, 0.5)
	D.gable_roof(f, w, d, eave, gone * 0.45, 0.5, func(px: float, _s: float, down: float) -> int:
		# One hole, towards the ridge, lights the room; over the bed it holds.
		if px * front < -1.6 and down > 0.12:
			return 1
		return 0)
	D.gable_end(f, front * (w * 0.5 - 0.1), d, eave, gone * 0.2, Vector2(0.62, 2.1))
	D.gable_end(f, -front * (w * 0.5 - 0.1), d, eave, gone * 0.25)
	_chimney(f, Vector3(-front * (w * 0.5 + 0.4), 0.0, 0.0), eave + d * 0.5 * D.pitch(c) + 1.1)
	var robbed := D.used(spec, "robbed")
	D.chest(f, Vector3(-front * 3.4, eave, 0.5), robbed)
	f.box("plank", Vector3(-front * 2.2 - 1.0, eave, -1.6), Vector3(-front * 2.2 + 1.0, eave + 0.35, -0.7))
	f.box("cloth" if D.alive(c) else "straw", Vector3(-front * 2.2 - 0.95, eave + 0.35, -1.55), Vector3(-front * 2.2 + 0.9, eave + 0.5, -0.75))
	if robbed:
		# Every board they thought hollow is up.
		f.boards("plank", Vector3(-front * 1.6 - 0.9, eave, 1.1), Vector3(-front * 1.6 + 0.9, eave + 0.3, 1.9), 0, 0.3, 0.4)
		f.box("straw", Vector3(front * 1.2 - 0.7, eave, -1.9), Vector3(front * 1.2 + 0.7, eave + 0.12, -1.0))
	else:
		D.barrel(f, Vector3(-front * 1.6, eave, 1.55))
	c.hook("person:fisher", f.w(Vector3(front * 1.4, eave, 0.4)))
	c.hook("inside", f.w(Vector3(-front * 0.6, eave, 0.0)))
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
		for q in 4:
			var x := lerpf(-w * 0.5 + 0.1, w * 0.5 - 0.1, float(q) / 3.0)
			f.box("timber", Vector3(x - 0.1, 0.9, s * d * 0.5 - 0.08), Vector3(x + 0.1, hv, s * d * 0.5 + 0.08))


static func _chimney(f: D.Frame, p: Vector3, top: float) -> void:
	f.masonry("stone", p + Vector3(-0.45, 0.0, -0.5), Vector3(p.x + 0.45, top, p.z + 0.5), 0.375, 0.55)
	f.box("dark", Vector3(p.x - 0.2, top - 0.2, p.z - 0.25), Vector3(p.x + 0.2, top + 0.01, p.z + 0.25))
	f.box("quoin", Vector3(p.x - 0.55, top - 0.45, p.z - 0.6), Vector3(p.x + 0.55, top - 0.25, p.z + 0.6))


## The other roofs, each sunk and tilted its own way; one carries a boat.
static func _roofs(c: PoiCanvas, e: PoiCanvas, gone: float) -> void:
	var n := c.rint(3, 5)
	var made := 0
	var boat := false
	for _q in 60:
		if made >= n:
			break
		var x := c.rrange(-c.half.x + 4.0, c.half.x - 4.0)
		var z := c.rrange(-c.half.y + 3.6, 4.6)
		var turn := c.r01() < 0.5
		var w := c.rrange(5.0, 7.4)
		var d := c.rrange(3.8, 5.2)
		var hx := (d if turn else w) * 0.5 + 0.9
		var hz := (w if turn else d) * 0.5 + 0.9
		if not c.is_free(x, z, hx, hz):
			continue
		c.take(x, z, hx, hz)
		made += 1
		var ruin := clampf(gone * c.rrange(0.45, 1.15), 0.0, 0.95)
		var sink := c.rrange(-0.5, 0.35) - ruin * 0.35
		# Each has settled its own way: by the ridge or by the side.
		var tilt := Basis(Vector3.BACK, deg_to_rad(c.rrange(3.0, 8.0) * (1.0 if c.r01() < 0.5 else -1.0))) if c.r01() < 0.6 else Basis(Vector3.RIGHT, deg_to_rad(c.rrange(-7.0, 7.0)))
		var f := D.Frame.new(c, Vector3(x, FOOT, z), Basis(Vector3.UP, PI * 0.5 if turn else 0.0) * tilt)
		var eave := 2.05 + sink
		_core(f, w, d, eave - 0.2)
		D.gable_roof(f, w, d, eave, ruin * 0.75)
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
		x += c.rrange(1.1, 1.6)
	for q in 6:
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
			if c.r01() < 0.5:
				break
	for q3 in 13:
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
	var sx := quay.x + side * 3.4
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
		D.box(e, "lamp", sx - 0.55, 0.3, 11.85, sx - 0.4, 0.6, 12.00)
		D.box(e, "canvas", sx - 0.3, 0.3, 11.82, sx + 0.3, 0.42, 12.10)
		c.light(Vector3(sx - 0.5, 0.75, 12.00), Color(1.0, 0.76, 0.45), 0.6, 3.5)
	c.hook("act:read", Vector3(sx, 0.0, 12.40))
	c.take(sx, 11.40, 1.0, 1.0)
	if D.used(spec, "tended"):
		D.put(e, "flowers", sx - 0.9, 12.00, 0, {})
		f.box("lamp", Vector3(0.62, 0.0, 0.5), Vector3(0.76, 0.3, 0.62))
		c.light(f.w(Vector3(0.7, 0.5, 0.6)), Color(1.0, 0.75, 0.45), 0.8, 4.0)
	var bx := quay.x - side * 3.0
	var b := D.Frame.new(e, Vector3(bx, 0.02, 9.70), Basis(Vector3.UP, c.rrange(-0.35, 0.35)) * Basis(Vector3.BACK, 0.16))
	D.skiff(b, 4.0, 0.0 if D.alive(c) else 0.3)
	c.take(bx, 9.70, 1.2, 2.3)
	D.patch(c, "path", quay.x, 12.40, 1.4, 3.0)
	if D.alive(c):
		D.put(e, "net_rack", quay.x + side * 0.4 - side * 7.0, 12.20, 0, {})
		D.put(e, "barrels", quay.x - side * 1.6, 13.60, 0, {"n": 2})


static func parts(spec: Dictionary) -> Array:
	if D.used(spec, "robbed"):
		return D.dress_part(spec)
	var pl := plan(spec)
	var at := Vector3(pl["x"], FOOT, pl["z"]) + (pl["turn"] as Basis) * Vector3(0.0, float(pl["top"]) + 2.65, 0.0)
	return D.dress_part(spec) + [{"id": "bell", "at": at, "half": Vector2(0.9, 0.9), "height": 0.4, "footing": 1.5, "axis": Vector3(0.0, 0.0, 1.0), "motion": "sway", "rate": 0.35, "amp": 0.12}]


## The bell, its pivot at the origin.
static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	if id == "dress":
		D.dress_draw(c, spec)
		return
	D.role(c, "bronze", ["gold", "rust"])
	var f := D.Frame.new(c, Vector3.ZERO)
	f.box("timber", Vector3(-0.35, -0.2, -0.12), Vector3(0.35, 0.05, 0.12))
	for q in 9:
		var y := -0.25 - float(q) * 0.11
		var r: float = [0.18, 0.3, 0.36, 0.38, 0.4, 0.43, 0.48, 0.56, 0.6][q]
		c.disc("bronze", c.cx, c.cz, r * 8.0, c.vy(y), c.vy(y), 1)
		if q > 1:
			c.disc("dark", c.cx, c.cz, maxf(r * 8.0 - 1.6, 0.6), c.vy(y), c.vy(y), 1)
	f.bar("iron", Vector3(0.0, -1.0, 0.0), Vector3(0.0, -1.35, 0.0), 0.16)
