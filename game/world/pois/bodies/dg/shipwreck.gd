extends RefCounted
## The shipwreck: a round-bellied trader that broke her back on the rocks and lies in two halves along the tide's edge,
## the stern with its cabin heeled over, the bow thrown up on a ledge. Between them the hold gapes like a mouth: one walks
## in from the beach, on sand, and aft under the deck beams; before the mouth lies the strongbox among the burst cargo. A
## gangplank of her own hatch boards goes up to her deck, from where one sees the coast; her name board leans in the
## sand. The land is at +Z, the sea at -Z. She lies in one of three ways: both halves nearly upright; the bow rolled on
## its side, open to the land; the stern drawn down into the surf and the bow high. Where she broke, what masts stand and
## how far the planks are gone differ with every seed.
## states: occupied (salvagers camp under her sail), abandoned, ruined (ribs). Searched: the strongbox empty, the cargo
## smashed, ruts up the beach; tended: her drowned are buried, with flowers; burnt (for her iron) by its cause.
## hook `dig`: bare sand by a set-up spar.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")

const FLOOR := 0.6          # the hold's floor over the keel
const DECK := 2.95
## Its ground, in its own axes: dry from z = edge on, `bed` m under its floor over `shelf` m, the water's face at `level`.
const WATER := {"edge": -1.5, "bed": 1.2, "shelf": 7.0, "level": -0.35}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.stir(c, spec)
	var gone := D.wear(c, spec)
	D.role(c, "weed", ["kelp", "seagrass", "moss"])
	D.role(c, "tarred", ["tar", "dplank"])
	var l := D.Lines.new()
	l.ln = c.rrange(17.0, 19.0)
	l.beam = c.rrange(5.2, 5.9)
	l.depth = c.rrange(3.55, 3.75)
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
	var fb := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -heel * c.rrange(0.3, 0.9)) * Basis(Vector3.RIGHT, -deg_to_rad(c.rrange(1.6, 2.8)))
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
	_hold(c, e, spec, aft, fore, l, broke, gone, way)
	_gangplank(c, aft, l)
	_masts(c, e, spec, aft, fore, l, gone, lie == 1)
	if D.used(spec, "burnt"):
		D.scorch(c, 0.52)
		D.scorch(e, 0.52)
	# The surf has packed sand under her counter.
	var sp := aft.w(Vector3(0.0, 0.0, l.at(-0.86, 0.3, 1.0).z))
	D.swell(c, "sand", "sand", sp.x - 2.4, sp.z - 2.4, sp.x + 2.4, sp.z + 2.4, func(x: float, z: float) -> float:
		return 1.0 * (1.0 - Vector2(x - sp.x, z - sp.z).length() / 2.2), 0.5)
	_beach(c, e, spec, way)
	D.settle(c, e, gone, WATER)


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
	D.skin(f, l, "plank", u0, u1, skin_holes, 2.9, "weed", 1.25, 1.36 if is_aft else 1.0, e)
	var loose := D.Frame.new(e, f.at, f.b)
	# The castle's walls go up only aft of its bulkhead: what stands before it is cut down to the rail.
	f.bar("timber", Vector3(0.0, 0.0, l.at(u0, 0.0, 1.0).z), Vector3(0.0, 0.0, l.at(u1, 0.0, 1.0).z + (0.6 if is_aft else -0.6)), 0.34)
	var floor_holes := func(u: float, _x: float) -> bool:
		return absf(u - tear) < 0.03 + 0.05 * VoxelVolume.hash3(int(_x * 4.0), 7, salt)
	if is_aft:
		D.deck(f, l, "plank", FLOOR, -0.62, u1, floor_holes)
	var deck_gone := gone * 0.62
	var deck_holes := func(u: float, x: float) -> bool:
		if absf(u - tear) < 0.05 + 0.09 * VoxelVolume.hash3(int(x * 4.0) + 40, 9, salt):
			return true
		if is_aft and (u < -0.38 or absf(x) < 1.3 or u < -0.1):
			return false                     # where one comes aboard it holds, and the cabin's floor
		if on_side and absf(x) < 1.0 and absf(u - lerpf(u0, u1, 0.62)) < 0.09:
			return true                      # the fore hatch, a black mouth when she lies on her side
		return VoxelVolume.value_noise(floorf(u * l.ln * 0.5 / 0.75) * 0.7, floorf(x * 2.0) * 1.7 + 9.0, salt + 5) < deck_gone - 0.12
	D.deck(f, l, "plank", DECK, u0, u1 - (0.0 if is_aft else 0.08), deck_holes)
	# Deck beams under it: what one sees from the hold.
	var n := int((u1 - u0) * l.ln * 0.5 / 1.2)
	for q in range(1, n):
		var u := lerpf(u0, u1, float(q) / float(n))
		var hw := l.half_at(u, DECK) - 0.1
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
	D.role(c, "trim", [D.GILT, "saffron"])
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
	D.deck(o, l, "plank", poop, u + 0.01, ub, poop_holes)
	for q3 in 3:
		var u4 := lerpf(u + 0.05, ub - 0.05, float(q3) / 2.0)
		o.bar("timber", Vector3(-l.half(u4, 1.0), poop - 0.16, l.at(u4, 1.0, 1.0).z), Vector3(l.half(u4, 1.0), poop - 0.16, l.at(u4, 1.0, 1.0).z), 0.2)
	# The stern lantern on its iron.
	o.bar(D.METAL, Vector3(0.0, top - 0.3, z), Vector3(0.0, top + 1.3, z - 0.35), 0.1)
	D.lantern(e, f.w(Vector3(0.0, top + 1.5, z - 0.4)), D.alive(c) or D.used(spec, "tended"), 10.0)
	o.box(D.METAL, Vector3(-0.1, top + 1.1, z - 0.45), Vector3(0.1, top + 1.4, z - 0.3))
	if D.used(spec, "view"):
		f.bar("timber", Vector3(0.6, top - 0.4, z), Vector3(0.6, top + 1.3, z), 0.13)
		D.pennant(c, f.w(Vector3(0.6, top + 1.2, z)))
	# The rudder, hanging by one iron.
	o.box("timber", Vector3(-0.1, 0.1, z - 0.9), Vector3(0.1, l.rail(u) * 0.8, z - 0.1))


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
	D.deck(o, l, "plank", y, 0.62, 0.97, holes)


## The mouth: sand blown in, the cargo burst, the strongbox before it; the hold aft of it is a room.
static func _hold(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, aft: D.Frame, fore: D.Frame, l: D.Lines, broke: float, gone: float, way: float) -> void:
	var za := broke * l.ln * 0.5
	var robbed := D.used(spec, "robbed")
	var m := aft.w(Vector3(0.0, 0.0, za)) + Vector3(way * 1.2, 0.0, 0.0)
	D.swell(c, "sand", "sand", m.x - 3.4, m.z - 3.4, m.x + 3.4, m.z + 3.4, func(x: float, z: float) -> float:
		var d := Vector2((x - m.x) / 3.2, (z - m.z) / 3.2).length()
		return 0.3 * (1.0 - d * d))
	var b := D.Frame.new(c, Vector3(m.x + way * 0.2, 0.125, m.z - 1.5))
	D.chest(b, Vector3.ZERO, robbed)
	c.hook("act:search", Vector3(m.x, 0.25, m.z + 0.9), PI)
	c.hook("way", Vector3(m.x, 0.25, m.z + 0.7), PI)
	var room := aft.w(Vector3(0.0, FLOOR + 0.1, za - 3.4))
	c.hook("inside", Vector3(room.x, maxf(room.y, 0.125), room.z), -way * PI * 0.5)
	var o := D.Frame.new(e, aft.at, aft.b)
	var p := D.Frame.new(e, fore.at, fore.b)
	for q in 4:
		var s := 1.0 if q % 2 == 0 else -1.0
		var at := Vector3(s * c.rrange(1.15, 1.6), FLOOR + 0.1, za - 2.2 - float(q) * 0.9)
		if robbed and q % 2 == 1:
			o.boards("plank", at + Vector3(-0.4, 0.0, -0.3), at + Vector3(0.4, 0.1, 0.3), 0, 0.25, 0.3)
		elif q % 3 == 0:
			D.crate(o, at, c.rrange(0.55, 0.75))
		else:
			D.barrel(o, at, c.r01() < 0.3)
		at.z = za + 1.8 + float(q) * 0.8
		if p.w(at).y > -0.3 and p.w(at).y < 0.9:
			D.barrel(p, at, c.r01() < 0.5)
	if gone > 0.3 and not D.used(spec, "tended"):
		var dead := aft.w(Vector3(0.9, FLOOR + 0.12, za - 2.6))
		D.fallen(e, dead.x, dead.z, c.rrange(0.0, TAU), maxf(dead.y, 0.0))


## Her own hatch boards, laid from the beach to a gap in the rail; the deck is the look-out.
static func _gangplank(c: PoiCanvas, aft: D.Frame, l: D.Lines) -> void:
	var u := -0.27
	var land := 1.0 if aft.w(Vector3(1.0, 0.0, 0.0)).z > aft.at.z else -1.0
	var z := l.at(u, 1.0, 1.0).z
	aft.box("", Vector3(minf(land * 1.6, land * 4.0), DECK + 0.1, z - 0.62), Vector3(maxf(land * 1.6, land * 4.0), DECK + 3.0, z + 0.62))
	var top := aft.w(Vector3(land * (l.half_at(u, DECK) - 0.25), DECK + 0.06, z))
	var a := Vector3(top.x, 0.0, top.z + top.y * 1.6)
	D.ramp(c, "plank", a, top, 1.0)
	c.hook("act:view", Vector3(a.x, 0.0, a.z + 0.3), PI)
	c.take(a.x, (a.z + top.z) * 0.5, 0.9, (a.z - top.z) * 0.5 + 0.9)


## What stands and what came down: always one mast to know her by from afar.
static func _masts(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, aft: D.Frame, fore: D.Frame, l: D.Lines, gone: float, on_side: bool) -> void:
	var main_z := l.at(-0.02, 0.5, 1.0).z - 0.3
	var mizzen_z := l.at(-0.62, 0.5, 1.0).z
	var stands := gone < 0.6 or c.r01() < 0.35
	var hv := c.rrange(7.8, 9.2) if stands else c.rrange(4.4, 5.4)
	_mast(e, spec, aft, Vector3(0.0, 0.3, main_z), hv, 0.4, stands, gone, l)
	_mast(e, spec, aft, Vector3(0.0, DECK, mizzen_z), c.rrange(5.0, 6.2) if not stands else c.rrange(3.6, 4.4), 0.28, not stands, gone, l)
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
	var tip := butt + Vector3((1.0 if butt.x > 0.0 else -1.0) * c.rrange(0.6, 2.2), 0.0, 5.6)
	tip.y = 0.2
	var f := D.Frame.new(e, Vector3.ZERO)
	f.bar("timber", butt, tip, 0.32)
	var yc := butt.lerp(tip, 0.62)
	var along := Vector3(2.3, 0.0, c.rrange(-0.5, 0.5))
	f.bar("timber", yc - along + Vector3(0.0, -yc.y + 0.15, 0.0), yc + along + Vector3(0.0, 0.5, 0.0), 0.2)
	f.box("canvas", Vector3(yc.x - 1.9, 0.0, yc.z - 0.3), Vector3(yc.x + 0.8, 0.13, yc.z + 1.7))
	c.take(yc.x, yc.z, 2.6, 2.6)


static func _mast(e: PoiCanvas, spec: Dictionary, on: D.Frame, foot: Vector3, hv: float, t: float, yard: bool, gone: float, l: D.Lines) -> void:
	var c := e
	var top := foot + Vector3(0.0, hv, 0.0)
	# Under the deck it bars nobody's way: there it is of the dress.
	D.Frame.new(e, on.at, on.b).bar("timber", foot, top, t)
	on.bar("timber", Vector3(foot.x, maxf(foot.y, DECK), foot.z), top, t)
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
	# What is left of the sail hangs from it and moves in the wind.
	var at := f.w(yy)
	var a0 := f.w(yy - tip * 0.92) - at
	var b0 := f.w(yy + tip * 0.92) - at
	D.sway(spec, "sail", at, (b0 - a0).normalized(), Vector2(2.9, 2.9), 1.3, 4.2, 0.07, 0.5, func(pc: PoiCanvas) -> void:
		D.rag(pc, "canvas", a0, b0, 2.7, clampf(gone + 0.25, 0.4, 0.9), Vector3(0.12, 0.0, 0.05)))
	# Shrouds with their ratlines.
	for side: float in [-1.0, 1.0]:
		var hw := l.half_at(foot.z / (l.ln * 0.5), l.depth)
		var a := top + Vector3(0.0, -0.8, 0.0)
		var e0 := Vector3(side * hw, l.depth, foot.z - 0.9)
		var e1 := Vector3(side * hw, l.depth, foot.z + 0.7)
		D.rope(c, f.w(a), f.w(e0), 0.0)
		if gone < 0.75:
			D.rope(c, f.w(a), f.w(e1), 0.0)
			for r in range(1, 6):
				var tt := 0.3 + float(r) * 0.105
				D.rope(c, f.w(a.lerp(e0, tt)), f.w(a.lerp(e1, tt)), 0.0)


## The ledge she struck, on the sea's side and under her bow.
static func _rocks(c: PoiCanvas, fore: D.Frame, l: D.Lines) -> void:
	var b := fore.w(Vector3(0.0, 0.0, l.ln * 0.40))
	for q in 4:
		var x := clampf(b.x + c.rrange(-4.0, 3.0), -c.half.x + 1.8, c.half.x - 1.8)
		var z := clampf(b.z - 1.5 + c.rrange(-6.0, 1.8), -c.half.y + 1.8, c.half.y)
		var r := c.rrange(0.7, 1.5)
		var hv := c.rrange(0.6, 1.7) if z < b.z - 2.6 else c.rrange(0.2, 0.5)
		var f := D.Frame.new(c, Vector3(x, 0.0, z), Basis(Vector3.BACK, c.rrange(-0.3, 0.3)))
		f.box("rubble", Vector3(-r, -1.8, -r * 0.7), Vector3(r, hv * 0.6, r * 0.7))
		f.box("rubble", Vector3(-r * 0.6, 0.0, -r * 0.5), Vector3(r * 0.4, hv, r * 0.4))


## What the tide laid out before her, and who has been here since.
static func _beach(solid: PoiCanvas, c: PoiCanvas, spec: Dictionary, way: float) -> void:
	var robbed := D.used(spec, "robbed")
	# Her name board, thrown up whole: whoever reads it scrapes the weed from the letters.
	var nx := way * 3.4
	var nb := D.Frame.new(solid, Vector3(nx, 0.0, 9.0), Basis(Vector3.UP, way * 0.15) * Basis(Vector3.RIGHT, -0.3))
	D.role(solid, "trim", [D.GILT, "saffron"])
	nb.box("timber", Vector3(-1.2, -0.2, -0.08), Vector3(1.2, 0.75, 0.08))
	for q0 in 7:
		nb.box("trim" if D.used(spec, "read") else "weed", Vector3(-1.0 + 0.29 * float(q0), 0.2, 0.06), Vector3(-0.84 + 0.29 * float(q0), 0.3 + 0.28 * c.h(q0, 9), 0.18))
	if D.used(spec, "read"):
		D.box(solid, "lamp", nx + way * 1.35, 0.0, 9.2, nx + way * 1.35 + 0.13, 0.3, 9.33)
		D.glow(c, "lamp", Vector3(nx + way * 1.4, 0.5, 9.3), 0.6, 3.5)
	c.hook("act:read", Vector3(nx, 0.0, 10.0), PI)
	c.take(nx, 9.6, 1.6, 1.3)
	c.take(0.0, 5.5, 1.3, 7.0)
	c.take(-way * 4.2, 11.1, 1.2, 1.0)
	# Her anchor, a fluke in the sand.
	var ax := way * c.rrange(6.4, 8.4)
	var g := D.Frame.new(c, Vector3(ax, 0.0, 6.8), Basis(Vector3.UP, c.rrange(-0.7, 0.7)) * Basis(Vector3.RIGHT, -0.9))
	g.bar("rust", Vector3(0.0, -0.3, 0.0), Vector3(0.0, 2.1, 0.0), 0.2)
	g.bar("timber", Vector3(-0.8, 1.9, 0.0), Vector3(0.8, 1.9, 0.0), 0.2)
	g.bar("rust", Vector3(0.0, -0.2, 0.0), Vector3(-0.8, 0.45, 0.0), 0.2)
	g.bar("rust", Vector3(0.0, -0.2, 0.0), Vector3(0.8, 0.45, 0.0), 0.2)
	c.take(ax, 6.8, 1.4, 1.6)
	c.take(-way * 9.4, 9.4, 4.4, 2.6)
	var f := D.Frame.new(c, Vector3.ZERO)
	var n := 0
	for _q in 24:
		if n >= 7:
			break
		var x := c.rrange(-12.0, 12.0)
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
	var gx := -way * c.rrange(11.6, 12.6)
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
	# Bare sand by a spar somebody set up to find it again: what lies there is for a spade.
	c.hook("dig", Vector3(-way * 4.4, 0.0, 11.1))
	D.box(solid, "timber", -way * 3.2 - 0.07, 0.0, 11.0, -way * 3.2 + 0.07, 1.6, 11.14)
	if D.used(spec, "tended"):
		D.put(c, "flowers", gx + 0.1, gz + 0.9, 0, {})
		f.bar(D.METAL, Vector3(gx + 0.45, 0.0, gz - 1.2), Vector3(gx + 0.45, 0.9, gz - 1.2), 0.1)
		D.lantern(c, Vector3(gx + 0.45, 1.5, gz - 1.2), true, 6.0, 1.0)
	c.take(gx, gz, 1.0, 1.5)
	c.hook("person:salvager", Vector3(-way * 2.4, 0.0, 8.4))
	c.take(-way * 2.4, 8.4, 0.7, 0.7)
	if D.alive(c):
		# Salvagers: her own topsail for a roof, a fire, a sledge with what they have cut out of her.
		var sx := way * 8.6
		var t := D.Frame.new(c, Vector3(sx, 0.0, 9.6))
		for s: float in [-1.6, 1.6]:
			t.bar("timber", Vector3(s, 0.0, -1.0), Vector3(s, 2.3, -0.4), 0.16)
			t.bar("timber", Vector3(s, 0.0, 1.6), Vector3(s, 1.1, 1.4), 0.14)
		t.bar("timber", Vector3(-1.9, 2.3, -0.4), Vector3(1.9, 2.3, -0.4), 0.16)
		var roof := t.sub(Vector3(0.0, 2.32, -0.42), Basis(Vector3.RIGHT, 0.56))
		roof.boards("canvas", Vector3(-1.95, 0.0, 0.0), Vector3(1.95, 0.1, 2.3), 0, 0.65)
		D.put(c, "bedroll", sx - 0.7, 9.7, 0, {})
		c.take(sx, 9.8, 2.2, 1.9)
		D.put(c, "fire", sx - way * 3.0, 11.0, 0, {})
		solid.hook("smoke", Vector3(sx - way * 3.0, 0.5, 11.0))
		var sl := D.Frame.new(c, Vector3(sx + way * 1.4, 0.0, 6.9))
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
	return D.parts_of(spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	D.part_draw(id, c, spec)
