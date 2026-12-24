extends RefCounted
## The shipwreck: a round-bellied trader that broke her back on the rocks and lies in two halves along the tide's edge,
## the stern with its cabin heeled over, the bow thrown up on a ledge. Between them the hold gapes like a mouth: one
## walks in from the beach, on sand, under the deck beams; aft a stair goes up through the hatch to the deck and on to
## the poop, from where one sees the coast; forward lies what the crew could not carry. The land is at +Z, the sea at
## -Z. She lies in one of three ways: both halves nearly upright; the bow rolled on its side, open to the land; the
## stern drawn down into the surf and the bow high. Where she broke, what masts stand and how far the planks are gone
## differ with every seed.
## states: occupied (salvagers camp under her sail), abandoned, ruined (ribs). Searched: the strongbox empty, the cargo
## smashed, ruts up the beach; tended: her drowned are buried, with flowers; burnt (for her iron) by its cause.
## hook `dig`: a sailor's grave in the sand.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")

const FLOOR := 0.6          # the hold's floor over the keel
const DECK := 2.72
## Its ground, in its own axes: dry from z = edge on, `bed` m under its floor over `shelf` m, the water's face at `level`.
const WATER := {"edge": -1.5, "bed": 1.2, "shelf": 7.0, "level": -0.35}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var gone := D.wear(c, spec)
	D.role(c, "weed", ["kelp", "seagrass", "moss"])
	D.role(c, "tarred", ["tar", "dplank"])
	var l := D.Lines.new()
	l.ln = c.rrange(17.5, 20.5)
	l.beam = c.rrange(5.3, 6.1)
	l.depth = c.rrange(3.45, 3.75)
	l.sheer = c.rrange(0.9, 1.5)
	l.full = c.rrange(2.8, 3.8)
	var way := 1.0 if c.r01() < 0.5 else -1.0          # which way her bow points along the beach
	var broke := c.rrange(-0.02, 0.2)
	var lie := c.rint(0, 2)
	var heel := (1.0 if c.r01() < 0.62 else -1.0) * deg_to_rad(c.rrange(9.0, 17.0)) * way
	var yaw := way * PI * 0.5
	var aft := D.Frame.new(c, Vector3(-way * 1.1, -0.66, -0.6), Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, heel) * Basis(Vector3.RIGHT, deg_to_rad(-7.0 if lie == 2 else 0.0)))
	# The fore half swung off and thrown up on the ledge: bow high.
	var pivot := aft.w(Vector3(0.0, 0.0, broke * l.ln * 0.5)) + Vector3(way * 2.4, 0.0, c.rrange(-1.2, 1.2))
	var fb := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -heel * c.rrange(0.3, 0.9)) * Basis(Vector3.RIGHT, -deg_to_rad(c.rrange(2.0, 3.4)))
	if lie == 1:
		# On her side: the deck looks at the land, the keel at the sea.
		var roll := deg_to_rad(c.rrange(48.0, 62.0))
		fb = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll)
		if (fb * Vector3.UP).z < 0.0:
			fb = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -roll)
	elif lie == 2:
		fb = fb * Basis(Vector3.RIGHT, -deg_to_rad(2.5))
	var foot := -0.6
	if lie == 1:
		# She rests on her bilge, a good way down in the sand.
		for q in 12:
			for side: float in [-1.0, 1.0]:
				foot = maxf(foot, -(fb * l.at(broke + 0.1, float(q) / 11.0, side)).y - 0.75)
	var fore := D.Frame.new(c, Vector3(pivot.x, foot, pivot.z - (1.6 if lie == 1 else 0.0)) - fb * Vector3(0.0, 0.0, broke * l.ln * 0.5), fb)
	var e := D.dress(c, spec)
	_rocks(c, fore, l)
	_half(c, e, aft, l, -0.86, broke - 0.03, gone, true)
	_half(c, e, fore, l, broke + 0.03, 1.0, gone, false, lie == 1)
	_stern(c, e, spec, aft, l, gone)
	_bow(c, e, fore, l, gone)
	_hold(c, spec, aft, fore, l, broke, gone, lie == 1)
	_masts(c, e, aft, fore, l, gone, lie == 1)
	if D.used(spec, "burnt"):
		D.scorch(c, 0.52)
		D.scorch(e, 0.52)
	# The surf has packed sand under her counter.
	var sp := aft.w(Vector3(0.0, 0.0, l.at(-0.86, 0.3, 1.0).z))
	D.swell(c, "sand", "sand", sp.x - 2.4, sp.z - 2.4, sp.x + 2.4, sp.z + 2.4, func(x: float, z: float) -> float:
		return 1.0 * (1.0 - Vector2(x - sp.x, z - sp.z).length() / 2.2), 0.5)
	_beach(e, spec, way)
	D.weather(c, gone)
	D.weather(e, gone)


## One half of her: skin, floor, deck, keel; torn along the break.
static func _half(c: PoiCanvas, e: PoiCanvas, f: D.Frame, l: D.Lines, u0: float, u1: float, gone: float, is_aft: bool, on_side := false) -> void:
	var salt := c.seed_v + (17 if is_aft else 43)
	var stove := Vector2(lerpf(u0, u1, c.rrange(0.3, 0.7)), c.rrange(0.45, 0.7))
	var stove_side := 1.0 if c.r01() < 0.5 else -1.0
	var tear := u1 if is_aft else u0
	var skin_holes := func(u: float, h: float, side: float) -> bool:
		# The tear: jagged by strakes. Planks go by lengths of two feet, not by crumbs.
		var j := 0.05 + 0.10 * VoxelVolume.hash3(int(h * 15.0), int(side) + 3, salt)
		if absf(u - tear) < j:
			return true
		if side == stove_side and Vector2((u - stove.x) * l.ln * 0.5, (h - stove.y) * 4.2).length() < 0.9 + gone * 0.7:
			return true
		var n := VoxelVolume.value_noise(floorf(u * l.ln * 0.5 / 0.6 + float(int(h * 11.0) % 3) * 0.33) * 0.6, float(int(h * 11.0)) * 1.7 + side * 40.0, salt)
		return n < gone * gone * (0.2 + 0.8 * h) + (0.12 if gone > 0.7 and not is_aft else 0.0)
	D.skin(f, l, "plank", u0, u1, skin_holes, 1.45, "weed", 1.25, 1.36 if is_aft else 1.0, e)
	var loose := D.Frame.new(e, f.at, f.b)
	# The castle's walls go up only aft of its bulkhead: what stands before it is cut down to the rail.
	f.bar("timber", Vector3(0.0, 0.0, l.at(u0, 0.0, 1.0).z), Vector3(0.0, 0.0, l.at(u1, 0.0, 1.0).z + (0.6 if is_aft else -0.6)), 0.34)
	var floor_holes := func(u: float, _x: float) -> bool:
		return absf(u - tear) < 0.03 + 0.05 * VoxelVolume.hash3(int(_x * 4.0), 7, salt)
	D.deck(f, l, "plank", FLOOR, u0 + (0.0 if is_aft else 0.02), u1 - (0.0 if is_aft else 0.1), floor_holes)
	var deck_gone := gone * 0.62
	var deck_holes := func(u: float, x: float) -> bool:
		if absf(u - tear) < 0.05 + 0.09 * VoxelVolume.hash3(int(x * 4.0) + 40, 9, salt):
			return true
		if is_aft and absf(x) < 0.62 and u > -0.40 and u < -0.12:
			return true                      # the hatch the stair comes up through
		if is_aft and (u < -0.38 or u < -0.05 and absf(x) < 1.3):
			return false                     # the way from it to the cabin holds, and the cabin's floor
		if on_side and absf(x) < 1.0 and absf(u - lerpf(u0, u1, 0.62)) < 0.09:
			return true                      # the fore hatch, a black mouth when she lies on her side
		return VoxelVolume.value_noise(u * l.ln * 0.6, float(int(x * 4.0)) * 2.1 + 9.0, salt + 5) < deck_gone - 0.12
	D.deck(f, l, "plank", DECK, u0, u1 - (0.0 if is_aft else 0.08), deck_holes)
	# Deck beams under it: what one sees from the hold.
	var n := int((u1 - u0) * l.ln * 0.5 / 1.2)
	for q in range(1, n):
		var u := lerpf(u0, u1, float(q) / float(n))
		var hw := l.half_at(u, DECK) - 0.1
		if is_aft and u > -0.42 and u < -0.1:
			for s: float in [-1.0, 1.0]:
				loose.bar("timber", Vector3(s * 0.7, DECK - 0.2, l.at(u, 0.7, 1.0).z), Vector3(s * hw, DECK - 0.2, l.at(u, 0.7, 1.0).z), 0.22)
			continue
		loose.bar("timber", Vector3(-hw, DECK - 0.2, l.at(u, 0.7, 1.0).z), Vector3(hw, DECK - 0.2, l.at(u, 0.7, 1.0).z), 0.22)
	# The rail, where it is not torn off.
	for side: float in [-1.0, 1.0]:
		var prev := Vector3.INF
		for q2 in 25:
			var u2 := lerpf(maxf(u0, -0.42) if is_aft else u0, u1, float(q2) / 24.0)
			var p := l.at(u2, 1.0, side)
			if prev != Vector3.INF and not bool(skin_holes.call(u2, 0.99, side)):
				loose.bar("timber", prev, p, 0.22)
			prev = p


## The transom with its windows, the cabin, its bulkhead and door, the poop and the stairs up to it.
static func _stern(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, f: D.Frame, l: D.Lines, gone: float) -> void:
	var u := -0.86
	var z := l.at(u, 1.0, 1.0).z
	var top := l.rail(u) * 1.36
	var o := D.Frame.new(e, f.at, f.b)
	var y := 0.2
	while y < top:
		var hw := l.half(u, minf(y / l.rail(u), 1.36))
		var zz := l.at(u, 0.75, 1.0).z
		f.box("plank" if y > 1.3 else "weed", Vector3(-hw, y, zz - 0.12), Vector3(hw, minf(y + 0.3, top), zz + 0.06))
		y += 0.3
	D.role(c, "trim", ["gold", "saffron"])
	var wy := DECK + 0.95
	for q in 3:
		var x := (float(q) - 1.0) * 1.15
		o.box("trim", Vector3(x - 0.42, wy - 0.14, z - 0.36), Vector3(x + 0.42, wy + 1.05, z - 0.1))
		f.box("", Vector3(x - 0.42, wy - 0.14, z - 0.45), Vector3(x + 0.42, wy + 1.05, z + 0.4))
		o.box("", Vector3(x - 0.28, wy, z - 0.45), Vector3(x + 0.28, wy + 0.9, z + 0.4))
		o.box("dark", Vector3(x - 0.05, wy, z - 0.22), Vector3(x + 0.05, wy + 0.9, z - 0.12))
	o.box("trim", Vector3(-l.half(u, 1.0) * 0.96, wy - 0.42, z - 0.34), Vector3(l.half(u, 1.0) * 0.96, wy - 0.24, z - 0.1))
	# Cut the high walls away forward of the bulkhead.
	var ub := -0.44
	var zb := l.at(ub, 1.0, 1.0).z
	for q2 in 14:
		var u2 := lerpf(ub, 0.3, float(q2) / 13.0)
		var u3 := lerpf(ub, 0.3, float(q2 + 1) / 13.0)
		f.box("", Vector3(-4.5, l.rail(u2) + 0.12, l.at(u2, 1.0, 1.0).z), Vector3(4.5, l.rail(u2) + 3.0, l.at(u3, 1.0, 1.0).z + 0.05))
	var poop := l.rail(-0.6) + 0.62
	var hb := l.half(ub, 1.0)
	f.boards("plank", Vector3(-hb, DECK, zb - 0.1), Vector3(hb, poop, zb + 0.1), 0, 0.3, gone * 0.3)
	f.box("", Vector3(-0.5, DECK + 0.1, zb - 0.4), Vector3(0.5, DECK + 2.0, zb + 0.4))
	f.bar("timber", Vector3(-0.6, DECK, zb), Vector3(-0.6, DECK + 2.1, zb), 0.24)
	f.bar("timber", Vector3(0.6, DECK, zb), Vector3(0.6, DECK + 2.1, zb), 0.24)
	f.bar("timber", Vector3(-hb, poop - 0.1, zb), Vector3(hb, poop - 0.1, zb), 0.24)
	var poop_holes := func(uu: float, x: float) -> bool:
		return absf(x) > 1.2 and VoxelVolume.value_noise(uu * 14.0, x * 1.3, c.seed_v + 77) < gone * 0.45
	D.deck(f, l, "plank", poop, u + 0.01, ub, poop_holes)
	for q3 in 3:
		var u4 := lerpf(u + 0.05, ub - 0.05, float(q3) / 2.0)
		o.bar("timber", Vector3(-l.half(u4, 1.0), poop - 0.16, l.at(u4, 1.0, 1.0).z), Vector3(l.half(u4, 1.0), poop - 0.16, l.at(u4, 1.0, 1.0).z), 0.2)
	# Up out of the hold, and from the deck to the poop.
	var hz0 := l.at(-0.12, 0.7, 1.0).z
	_stair(f, Vector3(0.0, FLOOR, hz0 + 0.3), Vector3(0.0, DECK, hz0 - 2.4), 1.0)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	_stair(f, Vector3(side * (hb - 0.75), DECK, zb + poop - DECK + 0.2), Vector3(side * (hb - 0.75), poop, zb + 0.0), 0.95)
	f.box("", Vector3(side * (hb - 0.75) - 0.45, poop + 0.05, zb - 0.4), Vector3(side * (hb - 0.75) + 0.45, poop + 1.9, zb + 0.4))
	# The stern lantern on its iron.
	o.bar("iron", Vector3(0.0, top - 0.3, z), Vector3(0.0, top + 1.3, z - 0.35), 0.1)
	D.lantern(e, f.w(Vector3(0.0, top + 1.5, z - 0.4)), D.alive(c) or D.used(spec, "tended"), 10.0)
	o.box("iron", Vector3(-0.1, top + 1.1, z - 0.45), Vector3(0.1, top + 1.4, z - 0.3))
	c.hook("act:view", f.w(Vector3(0.0, poop, lerpf(z, zb, 0.5))))
	# The master's table and his log.
	o.box("plank", Vector3(-1.4, DECK + 0.7, z + 1.0), Vector3(-0.5, DECK + 0.82, z + 1.9))
	o.box("timber", Vector3(-1.05, DECK, z + 1.35), Vector3(-0.85, DECK + 0.7, z + 1.55))
	D.book(o, Vector3(-0.95, DECK + 0.82, z + 1.45), D.used(spec, "read"))
	if D.used(spec, "view"):
		D.pennant(e, f.w(Vector3(0.0, top + 1.2, z - 0.3)))
	c.hook("act:read", f.w(Vector3(-0.3, DECK, z + 1.5)))
	# The rudder, hanging by one iron.
	o.box("timber", Vector3(-0.1, 0.1, z - 0.9), Vector3(0.1, l.rail(u) * 0.8, z - 0.1))


## Treads from a to b, each a hand high, on two strings.
static func _stair(f: D.Frame, a: Vector3, b: Vector3, wide: float) -> void:
	var n := maxi(int(roundf(absf(b.y - a.y) / 0.25)), 1)
	for q in n + 1:
		var p := a.lerp(b, float(q) / float(n))
		f.box("plank", p + Vector3(-wide * 0.5, -0.1, -0.2), p + Vector3(wide * 0.5, 0.0, 0.2))
	for s: float in [-0.5, 0.5]:
		f.bar("timber", a + Vector3(s * wide, -0.15, 0.0), b + Vector3(s * wide, -0.15, 0.0), 0.2)


## Stem, bowsprit, the figure under it, the hawse and the anchor's chain.
static func _bow(c: PoiCanvas, e: PoiCanvas, f: D.Frame, l: D.Lines, gone: float) -> void:
	var prev := l.at(1.0, 0.0, 1.0)
	prev.x = 0.0
	for q in range(1, 9):
		var p := l.at(1.0, float(q) / 8.0, 1.0)
		p.x = 0.0
		f.bar("timber", prev, p, 0.34)
		prev = p
	f.bar("timber", prev, prev + Vector3(0.0, 0.7, 0.3), 0.34)
	var o := D.Frame.new(e, f.at, f.b)
	var b0 := prev + Vector3(0.0, -0.1, -2.2)
	var b1 := prev + Vector3(0.0, 1.5, 2.7 if gone < 0.7 else 1.0)
	o.bar("timber", b0, b1, 0.3)
	# A woman of painted wood, one arm out over the water she did not see in time.
	var g := prev + Vector3(0.0, -0.75, 0.3)
	o.bar("cloth", g + Vector3(0.0, -0.75, -0.3), g + Vector3(0.0, 0.1, 0.1), 0.42)
	o.bar("bone", g + Vector3(0.0, 0.1, 0.1), g + Vector3(0.0, 0.5, 0.24), 0.26)
	o.bar("bone", g + Vector3(0.0, 0.0, 0.15), g + Vector3(0.1, 0.25, 0.75), 0.12)
	# The forecastle: a low raised deck.
	var y := l.rail(0.8) - 0.35
	var holes := func(u: float, x: float) -> bool:
		return VoxelVolume.value_noise(u * 12.0, x * 2.0, c.seed_v + 91) < gone * 0.55
	D.deck(f, l, "plank", y, 0.62, 0.97, holes)


## The hold: sand blown in, the cargo burst, the strongbox at the fore end.
static func _hold(c: PoiCanvas, spec: Dictionary, aft: D.Frame, fore: D.Frame, l: D.Lines, broke: float, gone: float, on_side: bool) -> void:
	var za := broke * l.ln * 0.5
	var robbed := D.used(spec, "robbed")
	for q in 4 if not robbed else 1:
		var p := Vector3(c.rrange(1.0, 1.7) * (1.0 if q % 2 == 0 else -1.0), FLOOR + 0.1, za - 2.0 - float(q) * 0.9)
		if p.z < l.at(-0.1, 0.5, 1.0).z + 0.4:
			break
		if q % 3 == 0:
			D.crate(aft, p, c.rrange(0.55, 0.8))
		else:
			D.barrel(aft, p, c.r01() < 0.3)
	var zf := za + 1.6
	if on_side:
		# Rolled over, she spilled everything on the sand before her deck.
		var o := fore.w(Vector3(0.0, DECK, za + 4.0))
		var spill := D.Frame.new(c, Vector3(o.x, 0.0, o.z + 1.9), Basis(Vector3.UP, c.rrange(-0.4, 0.4)))
		D.chest(spill, Vector3.ZERO, robbed)
		c.take(o.x, o.z + 1.9, 1.4, 1.4)
		for q4 in 4:
			var at2 := Vector3(-2.4 + float(q4) * 1.5 + (0.5 if q4 > 1 else 0.0), 0.0, c.rrange(-0.9, 0.2))
			if robbed and q4 % 2 == 1:
				spill.boards("plank", at2 + Vector3(-0.4, 0.0, -0.3), at2 + Vector3(0.4, 0.1, 0.3), 0, 0.25, 0.3)
			elif q4 % 2 == 0:
				D.barrel(spill, at2, true)
			else:
				D.crate(spill, at2, 0.6)
	else:
		D.chest(fore, Vector3(-0.5 if c.r01() < 0.5 else 0.5, FLOOR + 0.1, za + 5.6), robbed)
	for q2 in 5 if not on_side else 0:
		var s := 1.0 if q2 % 2 == 0 else -1.0
		var at := Vector3(s * c.rrange(1.1, 1.8), FLOOR + 0.1, zf + 0.6 + float(q2) * 0.8)
		if robbed and q2 % 2 == 1:
			fore.boards("plank", at + Vector3(-0.4, 0.0, -0.3), at + Vector3(0.4, 0.1, 0.3), 0, 0.25, 0.3)
		elif c.r01() < 0.5:
			D.barrel(fore, at, c.r01() < 0.4)
		else:
			D.crate(fore, at, c.rrange(0.5, 0.75))
	# Sand lies in the mouth and runs up into both halves.
	var m := aft.w(Vector3(0.0, 0.0, za)).lerp(fore.w(Vector3(0.0, 0.0, za)), 0.5)
	D.swell(c, "sand", "sand", m.x - 5.0, m.z - 4.0, m.x + 5.0, m.z + 5.0, func(x: float, z: float) -> float:
		var d := Vector2((x - m.x) / 4.4, (z - m.z) / 3.6).length()
		return 0.28 * (1.0 - d * d) + 0.05 * sin(x * 2.0 + z))
	c.hook("inside", Vector3(m.x, 0.25, m.z))
	if gone > 0.3 and not D.used(spec, "tended"):
		var b := aft.w(Vector3(0.9, FLOOR + 0.12, za - 1.4))
		D.fallen(c, b.x, b.z, c.rrange(0.0, TAU), b.y)


## What stands and what came down: always one mast to know her by from afar.
static func _masts(c: PoiCanvas, e: PoiCanvas, aft: D.Frame, fore: D.Frame, l: D.Lines, gone: float, on_side: bool) -> void:
	var main_z := l.at(-0.02, 0.5, 1.0).z - 0.3
	var mizzen_z := l.at(-0.62, 0.5, 1.0).z
	var stands := gone < 0.6 or c.r01() < 0.35
	var hv := c.rrange(7.8, 9.2) if stands else c.rrange(4.4, 5.4)
	_mast(e, aft, Vector3(0.0, 0.3, main_z), hv, 0.4, stands, gone, l)
	_mast(e, aft, Vector3(0.0, DECK, mizzen_z), c.rrange(5.0, 6.2) if not stands else c.rrange(3.6, 4.4), 0.28, not stands, gone, l)
	if on_side:
		# Still stepped, it lies out over the beach with her.
		var fz := l.at(0.45, 0.6, 1.0).z
		var out := D.Frame.new(e, fore.at, fore.b)
		out.bar("timber", Vector3(0.0, 0.3, fz), Vector3(0.0, 8.0, fz), 0.36)
		out.bar("timber", Vector3(-2.2, 6.4, fz + 0.2), Vector3(1.4, 6.2, fz + 0.2), 0.2)
		return
	# The foremast went over the side: butt on the deck, head on the beach or in the sea.
	var z := l.at(0.5, 0.6, 1.0).z
	fore.bar("timber", Vector3(0.0, FLOOR, z), Vector3(0.0, DECK + 1.0, z), 0.36)
	var butt := fore.w(Vector3(0.0, DECK + 1.2, z))
	var tip := butt + Vector3(c.rrange(-2.5, 2.5), 0.0, 7.4)
	tip.y = 0.2
	var f := D.Frame.new(e, Vector3.ZERO)
	f.bar("timber", butt, tip, 0.32)
	var yc := butt.lerp(tip, 0.62)
	var along := Vector3(2.3, 0.0, c.rrange(-0.5, 0.5))
	f.bar("timber", yc - along + Vector3(0.0, -yc.y + 0.15, 0.0), yc + along + Vector3(0.0, 0.5, 0.0), 0.2)
	f.box("canvas", Vector3(yc.x - 1.9, 0.0, yc.z - 0.3), Vector3(yc.x + 0.8, 0.13, yc.z + 1.7))
	c.take(yc.x, yc.z, 2.6, 2.6)


static func _mast(e: PoiCanvas, on: D.Frame, foot: Vector3, hv: float, t: float, yard: bool, gone: float, l: D.Lines) -> void:
	var c := e
	var top := foot + Vector3(0.0, hv, 0.0)
	on.bar("timber", foot, top, t)
	var f := D.Frame.new(e, on.at, on.b)
	if not yard:
		# Snapped: a splintered head.
		for q in 3:
			f.bar("timber", top + Vector3(c.rrange(-0.12, 0.12), -0.3, c.rrange(-0.12, 0.12)), top + Vector3(c.rrange(-0.2, 0.2), c.rrange(0.3, 0.7), c.rrange(-0.2, 0.2)), 0.12)
		return
	f.bar("timber", top, top + Vector3(0.0, 1.0, 0.0), 0.16)
	# The top: a round cage for the lookout.
	var ty := top + Vector3(0.0, -0.7, 0.0)
	f.box("plank", ty + Vector3(-0.6, 0.0, -0.6), ty + Vector3(0.6, 0.14, 0.6))
	for s: Vector3 in [Vector3(-0.6, 0.0, 0.0), Vector3(0.6, 0.0, 0.0), Vector3(0.0, 0.0, -0.6), Vector3(0.0, 0.0, 0.6)]:
		var across := Vector3(s.z, 0.0, s.x)
		f.box("plank", ty + s - across - Vector3(0.05, 0.0, 0.05), ty + s + across + Vector3(0.05, 0.6, 0.05))
	# A yard cocked on its lifts, and what is left of the sail.
	var yy := foot + Vector3(0.0, hv * 0.68, 0.25)
	var tip := Vector3(2.9, c.rrange(0.5, 1.2) * (1.0 if c.r01() < 0.5 else -1.0), 0.0)
	f.bar("timber", yy - tip, yy + tip, 0.2)
	D.rag(c, "canvas", f.w(yy - tip * 0.92), f.w(yy + tip * 0.92), 2.7, clampf(gone + 0.25, 0.4, 0.9), Vector3(0.25, 0.0, 0.1))
	# Shrouds with their ratlines.
	for side: float in [-1.0, 1.0]:
		var hw := l.half_at(foot.z / (l.ln * 0.5), l.depth)
		var a := top + Vector3(0.0, -0.8, 0.0)
		var e0 := Vector3(side * hw, l.depth, foot.z - 0.9)
		var e1 := Vector3(side * hw, l.depth, foot.z + 0.7)
		D.rope(c, f.w(a), f.w(e0), 0.0)
		if gone < 0.75:
			D.rope(c, f.w(a), f.w(e1), 0.0)
			for r in range(1, 9):
				var tt := 0.25 + float(r) * 0.085
				D.rope(c, f.w(a.lerp(e0, tt)), f.w(a.lerp(e1, tt)), 0.0)


## The ledge she struck, on the sea's side and under her bow.
static func _rocks(c: PoiCanvas, fore: D.Frame, l: D.Lines) -> void:
	var b := fore.w(Vector3(0.0, 0.0, l.ln * 0.40))
	for q in 5:
		var x := clampf(b.x + c.rrange(-4.0, 3.0), -c.half.x + 1.8, c.half.x - 1.8)
		var z := clampf(b.z - 1.5 + c.rrange(-6.0, 1.8), -c.half.y + 1.8, c.half.y)
		var r := c.rrange(0.7, 1.5)
		var hv := c.rrange(0.6, 1.7) if z < b.z - 2.6 else c.rrange(0.2, 0.5)
		var f := D.Frame.new(c, Vector3(x, 0.0, z), Basis(Vector3.BACK, c.rrange(-0.3, 0.3)))
		f.box("rubble", Vector3(-r, -1.8, -r * 0.7), Vector3(r, hv * 0.6, r * 0.7))
		f.box("rubble", Vector3(-r * 0.6, 0.0, -r * 0.5), Vector3(r * 0.4, hv, r * 0.4))


## What the tide laid out before her, and who has been here since.
static func _beach(c: PoiCanvas, spec: Dictionary, way: float) -> void:
	var robbed := D.used(spec, "robbed")
	# Her anchor, a fluke in the sand.
	var ax := way * c.rrange(5.0, 8.0)
	var g := D.Frame.new(c, Vector3(ax, 0.0, 6.6), Basis(Vector3.UP, c.rrange(-0.7, 0.7)) * Basis(Vector3.RIGHT, -0.9))
	g.bar("rust", Vector3(0.0, -0.3, 0.0), Vector3(0.0, 2.1, 0.0), 0.2)
	g.bar("timber", Vector3(-0.8, 1.9, 0.0), Vector3(0.8, 1.9, 0.0), 0.2)
	g.bar("rust", Vector3(0.0, -0.2, 0.0), Vector3(-0.8, 0.45, 0.0), 0.2)
	g.bar("rust", Vector3(0.0, -0.2, 0.0), Vector3(0.8, 0.45, 0.0), 0.2)
	c.take(ax, 6.6, 1.4, 1.6)
	c.take(-way * 7.2, 9.4, 5.0, 2.6)
	var f := D.Frame.new(c, Vector3.ZERO)
	var n := 0
	for _q in 24:
		if n >= 7:
			break
		var x := c.rrange(-12.5, 12.5)
		var z := c.rrange(4.6, 11.0)
		if absf(x) < 1.6 or not c.is_free(x, z, 0.8, 0.8):
			continue
		var kind := n % 4
		if kind == 0 and not robbed:
			D.barrel(f, Vector3(x, 0.0, z), true)
		elif kind == 1 and not robbed:
			D.crate(D.Frame.new(c, Vector3(x, -0.12, z), Basis(Vector3.UP, c.rrange(0.0, 1.5)) * Basis(Vector3.RIGHT, 0.2)), Vector3.ZERO, 0.65)
		else:
			# A length of her side, ribs up.
			var w := D.Frame.new(c, Vector3(x, 0.02, z), Basis(Vector3.UP, c.rrange(0.0, 3.0)))
			w.boards("plank", Vector3(-0.9, 0.0, -0.5), Vector3(0.9, 0.12, 0.5), 2, 0.25, 0.2, 0.5, 0)
			w.bar("timber", Vector3(-0.3, 0.1, -0.5), Vector3(-0.3, 0.45, 0.6), 0.16)
		c.take(x, z, 0.8, 0.8)
		n += 1
	# The sailor's grave above the tide: a heap, an oar for a cross. Tended, all her drowned lie there in a row.
	var gx := -way * c.rrange(8.0, 11.0)
	var gz := 9.0
	if D.used(spec, "tended"):
		for q4 in 3:
			var hx := gx + way * (1.9 + 1.7 * float(q4))
			D.swell(c, "sand", "sand", hx - 0.8, gz - 1.3, hx + 0.8, gz + 1.3, func(x: float, z: float) -> float:
				return 0.42 * (1.0 - pow(absf(x - hx) / 0.62, 2.0) - pow(absf(z - gz) / 1.15, 2.0)))
			f.bar("timber", Vector3(hx, -0.6, gz - 1.25), Vector3(hx, 1.2, gz - 1.25), 0.14)
			f.bar("timber", Vector3(hx - 0.35, 0.85, gz - 1.25), Vector3(hx + 0.35, 0.85, gz - 1.25), 0.12)
			f.box("accent", Vector3(hx - 0.2, 0.2, gz - 0.2), Vector3(hx + 0.2, 0.5, gz + 0.1))
	D.swell(c, "sand", "sand", gx - 0.8, gz - 1.3, gx + 0.8, gz + 1.3, func(x: float, z: float) -> float:
		return 0.42 * (1.0 - pow(absf(x - gx) / 0.62, 2.0) - pow(absf(z - gz) / 1.15, 2.0)))
	f.bar("timber", Vector3(gx, -0.6, gz - 1.25), Vector3(gx + 0.1, 1.75, gz - 1.3), 0.14)
	f.bar("timber", Vector3(gx - 0.45, 1.2, gz - 1.3), Vector3(gx + 0.5, 1.28, gz - 1.3), 0.12)
	f.box("plank", Vector3(gx - 0.14, 1.6, gz - 1.36), Vector3(gx + 0.26, 2.15, gz - 1.24))
	c.hook("dig", Vector3(gx, 0.0, gz))
	if D.used(spec, "tended"):
		D.put(c, "flowers", gx + 0.1, gz + 0.9, 0, {})
		f.bar("iron", Vector3(gx + 0.45, 0.0, gz - 1.2), Vector3(gx + 0.45, 0.9, gz - 1.2), 0.1)
		D.lantern(c, Vector3(gx + 0.45, 1.5, gz - 1.2), true, 6.0, 1.0)
	c.take(gx, gz, 1.0, 1.5)
	c.hook("person:salvager", Vector3(way * 5.9, 0.0, 10.4))
	c.take(way * 5.9, 10.4, 0.7, 0.7)
	if D.alive(c):
		# Salvagers: her own topsail for a roof, a fire, a sledge with what they have cut out of her.
		var sx := way * 3.4
		var t := D.Frame.new(c, Vector3(sx, 0.0, 9.6))
		for s: float in [-1.6, 1.6]:
			t.bar("timber", Vector3(s, 0.0, -1.0), Vector3(s, 2.3, -0.4), 0.16)
			t.bar("timber", Vector3(s, 0.0, 1.6), Vector3(s, 1.1, 1.4), 0.14)
		t.bar("timber", Vector3(-1.9, 2.3, -0.4), Vector3(1.9, 2.3, -0.4), 0.16)
		var roof := t.sub(Vector3(0.0, 2.32, -0.42), Basis(Vector3.RIGHT, 0.56))
		roof.boards("canvas", Vector3(-1.95, 0.0, 0.0), Vector3(1.95, 0.1, 2.3), 0, 0.65)
		D.put(c, "bedroll", sx - 0.7, 9.7, 0, {})
		c.take(sx, 9.8, 2.2, 1.9)
		D.put(c, "fire", sx + way * 3.4, 9.0, 0, {})
		var sl := D.Frame.new(c, Vector3(sx - way * 0.4, 0.0, 6.6))
		sl.boards("plank", Vector3(-1.1, 0.2, -0.5), Vector3(1.1, 0.7, 0.5), 1, 0.25)
		sl.bar("timber", Vector3(-1.4, 0.1, -0.5), Vector3(1.4, 0.1, -0.5), 0.2)
		sl.bar("timber", Vector3(-1.4, 0.1, 0.5), Vector3(1.4, 0.1, 0.5), 0.2)
	if robbed:
		# Whoever it was dragged it away: two ruts from the mouth up the beach.
		for s2: float in [-0.35, 0.35]:
			for q3 in 22:
				var z3 := 4.0 + float(q3) * 0.35
				D.box(c, "stain", s2 + 0.3 * sin(z3 * 0.5), 0.0, z3, s2 + 0.3 * sin(z3 * 0.5) + 0.12, 0.1, z3 + 0.3)


static func parts(spec: Dictionary) -> Array:
	return D.dress_part(spec)


static func draw_part(_id: String, c: PoiCanvas, spec: Dictionary) -> void:
	D.dress_draw(c, spec)
