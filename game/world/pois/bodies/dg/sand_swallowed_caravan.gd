extends RefCounted
## The sand-swallowed caravan: a trough between two horned dunes, and in it what a season's wind has given back of a
## caravan that never arrived. The lead wagon stands to its axles with its tilt in rags on the hoops; one lies on its side,
## its wheel to the sky; one went in nose first and stands on end, its pole up like a gallows, which is what one sees over the
## crest. Camels lie in their harness, ribs through the sand. How deep it all lies is `bury`, 0 to 1, by the place's wear and
## its state, with the measures of the older builder (BacklogPoisBuilder.CARAVAN_CHESTS): at each depth fewer of its three
## chests can be come at. The way in is the trough's mouth, +Z.
## Searched: a pit dug along the lead wagon, the chest up and open; read: the drover's board cleared of sand; view: a cloth
## on the crest; laid or tended: the dead are under a cairn. The measure of blood: off, beasts' bones only; low, drovers'
## bones in rag and harness; full, the dried folk themselves. Hook `dig`: smooth sand by a lance's stump.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")


## How deep it lies: 0 given back, 1 gone.
static func bury(spec: Dictionary) -> float:
	var by: float = {"intact": 0.45, "occupied": 0.2, "abandoned": 0.45, "ruined": 0.72}.get(String(spec["state"]), 0.45)
	return clampf(by + (float(spec.get("wear", 0.5)) - 0.5) * 0.4, 0.05, 0.95)


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.stir(c, spec)
	var gone := D.wear(c, spec)
	var deep := bury(spec)
	var e := D.dress(c, spec)
	D.role(c, "bleach", ["bone"])
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var sink := lerpf(0.15, 0.85, deep)
	c.take(0.0, 7.0, 1.6, 7.0)
	c.take(side * 1.7, 4.2, 1.0, 1.0)
	# The wagons.
	var lead := D.Frame.new(c, Vector3(-side * 3.1, -sink, -0.6), Basis(Vector3.BACK, side * c.rrange(0.05, 0.13)) * Basis(Vector3.RIGHT, 0.0))
	_wagon(lead, e, 5.2, 2.2, true, gone)
	c.take(-side * 2.9, -0.4, 1.6, 3.0)
	match c.rint(0, 2):
		1:
			_in_file(c, e, side, sink, gone)
		2:
			_in_ring(c, e, side, sink, gone)
		_:
			_scattered(c, e, spec, side, sink, gone)
	_chests(c, e, spec, lead, side, deep)
	_beasts(c, e, side, sink)
	_folk(c, e, spec, side, deep)
	_board(c, spec, side)
	_dunes(c, e, spec, side, deep)
	D.settle(c, e, gone, {}, false)


## Let go where it was: one or two on their sides, and one gone in nose first, on end.
static func _scattered(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, sink: float, gone: float) -> void:
	# One on its side, wherever it was let go; some caravans had one more, some one less.
	var strewn := c.rint(0, 2)
	for q in strewn:
		var oz := c.rrange(-1.0, 3.6) if q == 0 else c.rrange(-8.4, -7.0)
		var ox := side * (c.rrange(4.0, 5.4) if q == 0 else -c.rrange(3.4, 4.8))
		_wagon(D.Frame.new(c, Vector3(ox, 0.75 - sink, oz), Basis(Vector3.BACK, side * (1.35 if q == 0 else -1.35))), e, 4.2 - 0.6 * float(q), 2.0, false, gone)
		c.take(ox, oz, 1.8, 2.4)
	var nose := D.Frame.new(c, Vector3(side * c.rrange(-1.6, 4.0), 1.7 - sink, c.rrange(-7.4, -4.8)), Basis(Vector3.RIGHT, -c.rrange(1.05, 1.25)))
	_wagon(nose, e, 4.8, 2.1, true, clampf(gone + 0.1, 0.0, 1.0))
	c.take(nose.at.x, nose.at.z, 1.8, 2.0)
	# The rag somebody tied to its pole, to be found by. It worked, a year too late.
	var tip := nose.w(Vector3(0.0, 0.6, 4.5))
	_pole(e, nose)
	D.sway(spec, "rag", tip, Vector3.UP, Vector2(1.9, 1.0), 0.4, 1.4, 0.45, 0.5, func(pc: PoiCanvas) -> void:
		D.rag(pc, "cloth", Vector3.ZERO, Vector3(1.6, -0.1, 0.1), 0.95, 0.5))


## They kept their file to the end: each wagon deeper than the one before it, the last only its hoops.
static func _in_file(c: PoiCanvas, e: PoiCanvas, side: float, sink: float, gone: float) -> void:
	var x := side * c.rrange(1.6, 3.4)
	var z := c.rrange(-3.6, -2.4)
	for q in c.rint(2, 3):
		var f := D.Frame.new(c, Vector3(x, -sink * 0.6 - 0.55 * float(q), z), Basis(Vector3.BACK, side * c.rrange(-0.14, 0.14)))
		_wagon(f, e, 3.6, 2.0, true, gone)
		c.take(x, z, 1.7, 2.2)
		x += side * c.rrange(0.6, 1.5)
		z -= 3.4
	# A lance with the caravan's colours, planted by the first.
	var p := Vector3(side * 5.2, 0.0, 1.4)
	D.Frame.new(e, p).bar("timber", Vector3(0.0, -0.5, 0.0), Vector3(side * 0.35, 6.0, 0.0), 0.16)


## They drew the wagons in a ring against the storm, poles inward, and it came from above.
static func _in_ring(c: PoiCanvas, e: PoiCanvas, side: float, sink: float, gone: float) -> void:
	for q in 3:
		var at: Vector3 = [Vector3(side * 4.6, 0.0, -1.2), Vector3(side * 2.2, 0.0, -6.0), Vector3(-side * 2.8, 0.0, -6.6)][q]
		var across := q > 0
		var f := D.Frame.new(c, Vector3(at.x, -sink * c.rrange(0.6, 1.2), at.z), Basis(Vector3.UP, PI * 0.5 if across else PI) * Basis(Vector3.BACK, c.rrange(-0.16, 0.16)))
		_wagon(f, e, 3.7, 2.0, q != 1, gone)
		c.take(at.x, at.z, 2.4 if across else 1.6, 1.6 if across else 2.4)
	# In the middle the master's pavilion: its pole, and what the wind left on it.
	var m := Vector3(side * 0.8, 0.0, -3.4)
	var o := D.Frame.new(e, m)
	o.bar("timber", Vector3(0.0, -0.4, 0.0), Vector3(0.1, 4.4, 0.0), 0.2)
	for s: Vector2 in [Vector2(-1.9, -1.0), Vector2(1.7, -1.3), Vector2(0.3, 1.9)]:
		D.rag(e, "cloth", m + Vector3(0.1, 4.2, 0.0), m + Vector3(s.x, 1.1, s.y), 0.9, 0.6)
		D.rope(e, m + Vector3(0.1, 4.2, 0.0), m + Vector3(s.x * 1.4, 0.0, s.y * 1.4), 0.1)


## Its pole, that stands up like a gallows.
static func _pole(e: PoiCanvas, f: D.Frame) -> void:
	var o := D.Frame.new(e, f.at, f.b)
	o.bar("timber", Vector3(0.0, 0.6, 1.6), Vector3(0.0, 0.6, 4.7), 0.2)


## The two dunes: long backs, steep lee sides to the trough, horns that close on it at the far end.
static func _dunes(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, deep: float) -> void:
	var a := lerpf(1.4, 2.2, deep) + c.rrange(-0.2, 0.3)
	var b := a * c.rrange(0.35, 1.0)
	var salt := c.seed_v
	var drift := lerpf(0.0, 0.5, deep)
	var horn := c.rrange(1.5, 8.0)
	var horn2 := c.rrange(1.0, 6.5)
	var off := c.rrange(7.0, 9.6)
	var off2 := c.rrange(7.8, 10.2)
	var steep := c.rrange(3.6, 6.2)
	var reach := Vector2(c.half.x - c.rrange(0.3, 2.4), c.half.y - c.rrange(0.3, 2.6))
	var top := func(x: float, z: float) -> float:
		var u := x * side
		# The crest runs from the mouth back and bends in behind the wagons.
		var r1 := off - pow(maxf(-z - 2.0, 0.0) / 9.0, 2.0) * horn + 0.8 * sin(z * 0.35 + float(salt % 5))
		var r2 := -off2 + pow(maxf(-z - 4.0, 0.0) / 8.0, 2.0) * horn2 + 0.7 * sin(z * 0.3)
		var d1 := u - r1
		var d2 := r2 - u
		var h1 := a * (clampf(1.0 + d1 / 2.6, 0.0, 1.0) if d1 < 0.0 else clampf(1.0 - d1 / steep, 0.0, 1.0))
		var h2 := b * (clampf(1.0 + d2 / 2.4, 0.0, 1.0) if d2 < 0.0 else clampf(1.0 - d2 / 5.0, 0.0, 1.0))
		var hv := maxf(h1, h2)
		hv = hv * hv * (3.0 - 2.0 * hv / maxf(a, 0.1)) / maxf(a, 0.1) if hv < a else hv
		hv *= smoothstep(0.0, 1.0, clampf((reach.y - absf(z)) / 6.5, 0.0, 1.0)) * clampf((reach.x - absf(x)) / 2.5, 0.0, 1.0)
		# What has drifted against the wagons.
		var w := drift * (1.0 - Vector2((u + 2.9) / 2.8, (z + 0.4) / 3.4).length())
		return maxf(hv, w)
	D.swell(c, "sand", "sand", -c.half.x + 0.3, -c.half.y + 0.3, c.half.x - 0.3, c.half.y - 0.3, top)
	# From the crest one sees who else is coming: a trodden line up it.
	var vz := 6.6
	var vx := side * 6.6
	var foot := 5.2
	while foot > 2.4 and (c.ground_m(side * foot, vz) > c.gy or c.ground_m(side * (foot + 0.4), vz) > c.gy + 1):
		foot -= 0.2
	c.hook("act:view", Vector3(side * foot, 0.0, vz), side * PI * 0.5)
	for q in 6:
		var px := vx - side * 0.8 + side * 0.32 * float(q)
		D.box(e, "stain", px - 0.1, float(c.ground_m(px, vz) - c.gy) * D.S - 0.25, vz - 0.12 + 0.24 * float(q % 2), px + 0.1, float(c.ground_m(px, vz) - c.gy) * D.S + 0.1, vz + 0.12 + 0.24 * float(q % 2))
	if D.used(spec, "view"):
		var y := float(c.ground_m(side * 8.0, vz) - c.gy) * D.S
		D.box(c, "timber", side * 8.0 - 0.06, y - 0.3, vz - 0.06, side * 8.0 + 0.06, y + 1.7, vz + 0.06)
		D.pennant(c, Vector3(side * 8.0, y + 1.6, vz))


## A wagon in its own frame: z along it (the pole at +z), its floor at 0.7 m; `tilt`: hoops and what is left of the cloth.
static func _wagon(f: D.Frame, e: PoiCanvas, ln: float, w: float, tilt: bool, gone: float) -> void:
	var c := f.c
	var o := D.Frame.new(e, f.at, f.b)
	var hl := ln * 0.5
	var hw := w * 0.5
	f.box("plank", Vector3(-hw, 0.62, -hl), Vector3(hw, 0.78, hl))
	for s: float in [-1.0, 1.0]:
		var high := 1.45 if c.r01() > gone * 0.5 else 1.1
		f.box("plank", Vector3(s * hw - 0.07, 0.78, -hl), Vector3(s * hw + 0.07, high, hl * (1.0 if c.r01() > gone * 0.6 else 0.3)))
	f.box("plank", Vector3(-hw, 0.78, -hl - 0.06), Vector3(hw, 1.35, -hl + 0.08))
	for z: float in [-hl * 0.62, hl * 0.62]:
		f.box("timber", Vector3(-hw - 0.2, 0.5, z - 0.1), Vector3(hw + 0.2, 0.66, z + 0.1))
		for s2: float in [-1.0, 1.0]:
			if c.r01() < gone * 0.3:
				continue
			_wheel(o, Vector3(s2 * (hw + 0.24), 0.56, z), 0.66)
	o.bar("timber", Vector3(0.0, 0.55, hl - 0.7), Vector3(0.0, 0.6, hl + 2.3), 0.16)
	o.bar("timber", Vector3(-0.5, 0.6, hl + 2.2), Vector3(0.5, 0.6, hl + 2.2), 0.13)
	if not tilt:
		return
	var n := 4
	for q in n:
		var z2 := lerpf(-hl + 0.15, hl - 0.15, float(q) / float(n - 1))
		var prev := Vector3(-hw, 0.8, z2)
		for t in range(1, 9):
			var a := PI * float(t) / 8.0
			var p := Vector3(-cos(a) * hw, 1.35 + sin(a) * 1.15, z2) if t < 8 else Vector3(hw, 0.8, z2)
			o.bar("timber", prev, p, 0.12)
			prev = p
	# The tilt, in rags between the hoops.
	for i in 8:
		var z3 := lerpf(-hl + 0.15, hl - 0.15, float(i) / 8.0)
		for t2 in 7:
			var a2 := PI * (float(t2) + 0.5) / 7.0
			if VoxelVolume.value_noise(z3 * 1.3 + f.at.x, a2 * 1.8, c.seed_v + 29) < gone * 0.8:
				continue
			var a3 := PI * float(t2) / 7.0
			var a4 := PI * float(t2 + 1) / 7.0
			for u in 3:
				var zz := z3 + (float(u) + 0.5) * (ln - 0.3) / 24.0
				o.bar("canvas", Vector3(-cos(a3) * (hw + 0.08), 1.37 + sin(a3) * 1.22, zz), Vector3(-cos(a4) * (hw + 0.08), 1.37 + sin(a4) * 1.22, zz), 0.13)


static func _wheel(f: D.Frame, p: Vector3, r: float) -> void:
	if PoiFine.on(f.c):
		PoiFine.put(f.c, "wheel", f.w(p), f.b * Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, p.z), {"r": r, "gone": int(f.c.h(int(p.z * 9.0), 3, 63) * 4.0)})
		return
	var prev := p + Vector3(0.0, 0.0, r)
	for q in range(1, 11):
		var a := float(q) * TAU / 10.0
		var n := p + Vector3(0.0, sin(a) * r, cos(a) * r)
		f.bar("timber", prev, n, 0.13)
		prev = n
		if q % 2 == 0:
			f.bar("timber", p, n, 0.1)
	f.box(D.METAL, p - Vector3(0.12, 0.12, 0.12), p + Vector3(0.12, 0.12, 0.12))


## The three chests of the older builder's table: those the sand has given back stand clear, the rest are a corner and a hook.
static func _chests(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, lead: D.Frame, side: float, deep: float) -> void:
	var up := BacklogPoisBuilder.reachable_caravan_chests(deep)
	var robbed := D.used(spec, "robbed")
	var spots: Array[Vector3] = [Vector3(-side * 1.2, 0.0, 0.2), Vector3(side * 2.0, 0.0, -2.4), Vector3(side * 6.2, 0.0, -0.6)]
	for q in BacklogPoisBuilder.CARAVAN_CHESTS.size():
		var row: Dictionary = BacklogPoisBuilder.CARAVAN_CHESTS[q]
		var clear := String(row["id"]) in up or q == 0 and robbed
		var f := D.Frame.new(c, spots[q] + Vector3(0.0, 0.0 if clear else -0.38, 0.0), Basis(Vector3.BACK, 0.0 if q == 0 else 0.2 * side))
		D.chest(f, Vector3.ZERO, robbed)
		c.take(spots[q].x, spots[q].z, 0.7, 0.8)
	# Where the sand lies too smooth: a lance's stump beside it, and nothing else. The spade does the rest.
	c.hook("dig", Vector3(side * 1.7, 0.0, 4.2))
	D.box(c, "timber", side * 1.7 - 0.06, 0.0, 2.95, side * 1.7 + 0.06, 1.1, 3.07)
	c.hook("act:search", Vector3(-side * 0.7, 0.0, 1.3), PI)
	if robbed:
		# The pit along her side, and what came out of it.
		D.box(c, "dark", -side * 1.9 - 0.3, 0.0, 0.8, -side * 1.9 + 0.3, 0.1, 2.6)
		D.swell(e, "sand", "sand", -side * 1.4 - 1.0, 2.2, -side * 1.4 + 1.0, 4.0, func(x: float, z: float) -> float:
			return 0.5 * (1.0 - Vector2((x + side * 1.4) / 0.9, (z - 3.1) / 0.8).length()))
	# Cargo: bales with their cords, a jar, a rolled carpet.
	var g := D.Frame.new(e, Vector3.ZERO)
	for q2 in 5:
		var x := side * (1.7 + 0.8 * float(q2 % 3)) + c.rrange(-0.2, 0.2)
		var z2 := 0.9 - 1.1 * float(q2) * 0.6
		var y := -0.3 * deep
		g.box("cloth" if q2 % 2 == 0 else "canvas", Vector3(x - 0.35, y, z2 - 0.25), Vector3(x + 0.35, y + 0.45, z2 + 0.25))
		g.box("rope", Vector3(x - 0.05, y, z2 - 0.28), Vector3(x + 0.05, y + 0.48, z2 + 0.28))


## Camels where they fell, still in the traces: a spine, ribs standing out of the sand, a long skull.
static func _beasts(c: PoiCanvas, e: PoiCanvas, side: float, sink: float) -> void:
	for s: Array in [[Vector3(-side * 3.0, -0.25 * sink, 4.6), 0.1], [Vector3(side * 1.2, -0.3 * sink, -4.2), 1.5], [Vector3(-side * 5.4, -0.2 * sink, 3.4), 2.4]]:
		var p: Vector3 = s[0]
		var f := D.Frame.new(e, p, Basis(Vector3.UP, float(s[1]) * side))
		f.bar("bone", Vector3(0.0, 0.35, -0.9), Vector3(0.0, 0.55, 0.2), 0.18)
		f.bar("bone", Vector3(0.0, 0.55, 0.2), Vector3(0.0, 0.4, 0.9), 0.18)
		for q in 5:
			var z := -0.7 + 0.32 * float(q)
			for u: float in [-1.0, 1.0]:
				f.bar("bone", Vector3(0.0, 0.45, z), Vector3(u * 0.42, 0.62, z + 0.05), 0.1)
				f.bar("bone", Vector3(u * 0.42, 0.62, z + 0.05), Vector3(u * 0.48, 0.0, z + 0.1), 0.1)
		f.bar("bone", Vector3(0.0, 0.4, 0.9), Vector3(0.12, 0.25, 1.7), 0.14)
		f.box("bone", Vector3(0.0, 0.1, 1.6), Vector3(0.26, 0.38, 2.2))
		f.box("dark", Vector3(0.24, 0.24, 1.7), Vector3(0.3, 0.32, 1.8))
		f.bar("bone", Vector3(-0.3, 0.05, -0.6), Vector3(-1.0, 0.1, -0.8), 0.13)
		f.bar("bone", Vector3(0.3, 0.05, 0.4), Vector3(1.0, 0.08, 0.7), 0.13)
		if c.gore == "full":
			f.box("hide", Vector3(-0.44, 0.3, -0.7), Vector3(0.1, 0.62, 0.3))
		c.take(p.x, p.z, 1.1, 1.3)


## The drovers. Where somebody cared, a cairn instead.
static func _folk(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, deep: float) -> void:
	if D.used(spec, "laid") or D.used(spec, "tended"):
		var f := D.Frame.new(c, Vector3(side * 2.6, 0.0, 6.4))
		for q in 4:
			var r := 0.95 - 0.2 * float(q)
			f.box("stone", Vector3(-r, 0.3 * float(q), -r * 0.8), Vector3(r, 0.3 * float(q + 1), r * 0.8))
		f.box("timber", Vector3(-0.07, 1.2, -0.07), Vector3(0.07, 2.4, 0.07))
		D.rag(c, "cloth", f.w(Vector3(0.0, 2.35, 0.0)), f.w(Vector3(0.7, 2.3, 0.0)), 0.5, 0.4)
		return
	for p: Vector3 in [Vector3(-side * 4.9, 0.0, 1.0), Vector3(side * 2.7, 0.0, 6.0), Vector3(side * 4.4, 0.0, -3.0)]:
		if c.gore == "off":
			# Only what they carried.
			var g := D.Frame.new(e, p)
			g.box("hide", Vector3(-0.25, 0.0, -0.2), Vector3(0.25, 0.3, 0.2))
			continue
		D.fallen(e, p.x, p.z, c.rrange(0.0, TAU), -0.12 * deep)
	if c.gore == "full":
		# Somebody is still waiting, on the pole that stands up.
		var v := D.Frame.new(e, Vector3(side * 4.6, 0.0, 5.0))
		v.box("timber", Vector3(-0.08, -0.4, -0.08), Vector3(0.08, 1.9, 0.08))
		v.box("feather", Vector3(-0.16, 1.9, -0.3), Vector3(0.16, 2.3, 0.2))
		v.box("bone", Vector3(-0.07, 2.25, 0.15), Vector3(0.07, 2.45, 0.42))


## The drover's board at the mouth: whose they were, and where bound.
static func _board(c: PoiCanvas, spec: Dictionary, side: float) -> void:
	var x := -side * 2.6
	var f := D.Frame.new(c, Vector3(x, 0.0, 7.4), Basis(Vector3.BACK, side * 0.16))
	var read := D.used(spec, "read")
	f.box("timber", Vector3(-0.08, -0.5, -0.08), Vector3(0.08, 1.9, 0.08))
	f.box("plank", Vector3(-0.7, 1.0, 0.06), Vector3(0.7, 1.7, 0.18))
	for q in 3:
		f.box("dark" if read else "sand", Vector3(-0.55, 1.1 + 0.2 * float(q), 0.17), Vector3(0.2 + 0.3 * c.h(q, 3), 1.2 + 0.2 * float(q), 0.28))
	if not read:
		f.box("sand", Vector3(-0.7, 1.7, 0.0), Vector3(0.7, 1.82, 0.2))
	c.hook("act:read", Vector3(x, 0.0, 8.3), PI)
	c.take(x, 7.8, 0.9, 1.0)


static func parts(spec: Dictionary) -> Array:
	return D.dress_part(spec)


static func draw_part(_id: String, c: PoiCanvas, spec: Dictionary) -> void:
	D.dress_draw(c, spec)
