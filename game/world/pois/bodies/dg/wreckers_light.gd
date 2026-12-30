extends RefCounted
## The wreckers' false light: on the last dry rock before the reef a ship's own mast stepped upright and stayed with ship's
## ropes, and from its arm, hauled up by a windlass, a lantern such as a harbour shows. The hut under it is the poop of
## some vessel with the windows still in it, and along the path stand the figureheads of all the others, in a row, looking
## inland. Below, on the rocks, lies what the tide brought last. +Z is the land and the way up, the sea is at -Z.
## The mast's height and rake, how many figureheads (three to six: so many ships), which side the hut stands: by the seed.
## The card: scout, from behind the first rock; pay, at the hut's half door; raid, at the sea chests by the hut. Raided, the
## lantern lies broken at the mast's foot and nobody hauls it up. The measure of blood: off, a lantern and rope and sea
## boots; low, the drowned laid out under shrouds; full, robbed where they lie. states: occupied or intact (the light burns),
## abandoned, ruined (the mast down). The lantern is a part: it sways in the wind.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
## Its ground, in its own axes: dry from z = edge on, `bed` m under its floor over `shelf` m, the water's face at `level`.
const WATER := {"edge": -6.6, "bed": 1.6, "shelf": 2.5, "level": -0.6}


## What the seed says of the mast, the same for the body and for the lantern.
static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return VoxelVolume.hash3(D.seed_of(spec), n, 19)
	var side := 1.0 if float(u.call(1)) < 0.5 else -1.0
	var rock := 0.75 + 0.25 * floorf(float(u.call(2)) * 5.0)
	return {"side": side, "rock": rock, "high": lerpf(7.6, 10.6, float(u.call(3))), "rake": lerpf(0.02, 0.07, float(u.call(4))), "x": side * lerpf(-1.4, 2.6, float(u.call(5))), "z": -3.6,
		"hut": int(float(u.call(6)) * 2.999), "hut_z": lerpf(0.9, 4.2, float(u.call(7))), "hut_w": lerpf(3.4, 5.0, float(u.call(8))), "hut_d": lerpf(3.2, 4.4, float(u.call(9))),
		"broad": lerpf(4.6, 10.4, float(u.call(10))), "edge": lerpf(-2.6, 0.6, float(u.call(11))), "line": int(float(u.call(13)) * 2.999), "stow": 1.0 if float(u.call(14)) < 0.6 else -1.0, "tilt": lerpf(-0.9, 0.9, float(u.call(12)))}


static func _down(spec: Dictionary) -> bool:
	return String(spec["state"]) == "ruined"


static func _dark(spec: Dictionary) -> bool:
	return D.used(spec, "cleared") or D.used(spec, "robbed")


## Where the lantern hangs: under the end of the arm, clear of the mast on both sides, for the land shall see it too.
static func _hang(p: Dictionary) -> Vector3:
	return Vector3(float(p["x"]) + float(p["side"]) * 1.9, float(p["rock"]) + float(p["high"]) * 0.86, float(p["z"]) - float(p["high"]) * float(p["rake"]) - 0.95)


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.stir(c, spec)
	var gone := D.wear(c, spec)
	var p := plan(spec)
	var e := D.dress(c, spec)
	var raided := _dark(spec)
	var lived := c.state in ["occupied", "intact"] and not raided
	_rock(c, p)
	_mast(c, e, spec, p, raided, gone)
	_hut(c, e, spec, p, lived, raided, gone)
	_figures(c, e, p, gone)
	_reef(c, e, p, gone)
	_folk(c, e, spec, p, raided)
	if lived and not _down(spec):
		D.glow(c, "lamp", _hang(p) - Vector3(0.0, 1.2, 0.0), 2.6, 16.0)
	_path(c, e, spec, p)
	if D.used(spec, "burnt"):
		D.scorch(c, 0.55)
		D.scorch(e, 0.55)
	D.settle(c, e, gone, WATER)


## The rock: a low table that breaks off to the sea, and a trodden way up its landward side.
static func _rock(c: PoiCanvas, p: Dictionary) -> void:
	var rock: float = p["rock"]
	var salt := c.seed_v
	var x0: float = p["x"]
	D.crag(c, -c.half.x + 0.4, -c.half.y + 0.4, c.half.x - 0.4, 1.0, func(x: float, z: float) -> float:
		var n := VoxelVolume.fbm(x * 0.3 + 3.0, z * 0.3, salt, 3)
		var edge := float(p["edge"]) + 1.0 * sin(x * 0.6 + float(salt % 7)) + 1.6 * (n - 0.5)
		if absf(x - x0) < 0.9 and z > -2.4:
			# The way up: one voxel a step, and never as steep as it is long (his feet slid on some seeds).
			return clampf((0.9 - z) / 2.7, 0.0, 1.0) * rock
		var hv := rock * clampf((edge - z) / 0.6, 0.0, 1.0) * clampf(1.5 - absf(x - 2.4 * float(p["tilt"])) / float(p["broad"]), 0.0, 1.0) * (1.0 + 0.09 * float(p["tilt"]) * x)
		var sea := clampf((z + 8.6 + 1.6 * n) / 1.4, 0.0, 1.0)
		if absf(x - x0) < 2.0 and z < -2.0 and z > -5.4:
			return rock
		return floorf(hv * sea / 0.25 + 0.5) * 0.25,
		func(x: float, z: float) -> bool: return absf(x - x0) < 0.8 and z > -4.0)
	# The crag leaves out what is lower than a foot; the way needs its first steps too.
	for k in range(c.vk(-1.8), c.vk(0.9) + 1):
		var n2 := int(roundf(clampf((0.9 - float(k - c.cz) * D.S) / 2.7, 0.0, 1.0) * rock * PoiCanvas.INV))
		for i in range(c.vi(x0 - 0.8), c.vi(x0 + 0.8)):
			for y in range(c.gy, c.gy + n2):
				if c.vol.get_voxel(i, y, k) == 0:
					c.fill("rubble", i, y, k, i, y, k)
	# Teeth at the sea's edge.
	for q in 6:
		var x := c.rrange(-c.half.x + 1.8, c.half.x - 1.8)
		var z := c.rrange(-c.half.y + 1.2, -7.2)
		var r := c.rrange(0.5, 1.1)
		var f := D.Frame.new(c, Vector3(x, 0.0, z), Basis(Vector3.BACK, c.rrange(-0.35, 0.35)))
		f.box("rubble", Vector3(-r, -2.0, -r * 0.7), Vector3(r, c.rrange(0.2, 0.9), r * 0.7))
		f.box("rubble", Vector3(-r * 0.5, 0.0, -r * 0.4), Vector3(r * 0.4, c.rrange(0.9, 1.9), r * 0.4))


## A lower mast out of a ship of four hundred tons, a yard's half for an arm, stays to iron pins, the windlass at its foot.
static func _mast(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, p: Dictionary, raided: bool, gone: float) -> void:
	var at := Vector3(float(p["x"]), float(p["rock"]), float(p["z"]))
	var high: float = p["high"]
	var o := D.Frame.new(e, at)
	var f := D.Frame.new(c, at)
	var head := Vector3(0.0, high, -high * float(p["rake"]))
	# Its step: two baulks crossed, wedges.
	f.box("timber", Vector3(-1.2, 0.0, -0.18), Vector3(1.2, 0.3, 0.18))
	f.box("timber", Vector3(-0.18, 0.0, -1.0), Vector3(0.18, 0.3, 1.0))
	c.take(at.x, at.z, 1.4, 1.3)
	if _down(spec):
		f.box("timber", Vector3(-0.2, 0.0, -0.2), Vector3(0.2, 1.7, 0.2))
		o.bar("timber", Vector3(0.1, 1.6, -0.2), Vector3(0.3, 1.9, -0.25), 0.16)
		var g := D.Frame.new(e, Vector3.ZERO)
		var s: float = -float(p["side"])
		g.bar("timber", at + Vector3(s * 0.5, 0.35, 0.4), Vector3(at.x + s * 7.6, 0.4, at.z + 3.6), 0.34)
		g.bar("timber", Vector3(at.x + s * 5.4, 0.3, at.z + 1.4), Vector3(at.x + s * 6.6, 0.3, at.z + 4.8), 0.2)
	else:
		f.bar("timber", Vector3.ZERO, head, 0.36)
		var arm := head * 0.9
		o.bar("timber", arm + Vector3(-float(p["side"]) * 1.4, -0.9, 0.7), arm + Vector3(float(p["side"]) * 2.3, 0.3, -1.15), 0.22)
		o.bar(D.METAL, arm + Vector3(0.0, -0.1, -0.3), arm + Vector3(0.0, 0.1, 0.3), 0.42)
		# The little top, where he sat who first showed the light. One sees it is a ship's, and that there is no ship.
		var t := D.Frame.new(e, at + head * 0.66)
		t.box("plank", Vector3(-0.7, 0.0, -0.7), Vector3(0.7, 0.13, 0.7))
		for s2: Vector3 in [Vector3(-0.66, 0.0, 0.0), Vector3(0.66, 0.0, 0.0), Vector3(0.0, 0.0, 0.66)]:
			var ac := Vector3(s2.z, 0.0, s2.x)
			t.box("plank", s2 - ac - Vector3(0.05, 0.0, 0.05), s2 + ac + Vector3(0.05, 0.55, 0.05))
		o.bar("timber", head, head + Vector3(0.0, 0.7, 0.0), 0.16)
		D.sway(spec, "vane", o.w(head + Vector3(0.0, 0.62, 0.0)), Vector3.UP, Vector2(1.5, 0.8), 0.3, 0.7, 0.45, 0.55, func(pc: PoiCanvas) -> void:
			D.rag(pc, "cloth", Vector3.ZERO, Vector3(1.2, -0.05, 0.1), 0.35, 0.6))
		# Stays and shrouds.
		for q: Vector3 in [Vector3(-3.6, 0.0, 1.4), Vector3(3.6, 0.0, 1.4), Vector3(-2.7, 0.0, 2.4), Vector3(2.7, 0.0, 2.4)]:
			var foot := Vector3(at.x + q.x, 0.0, at.z + q.z)
			foot.y = float(c.ground_m(foot.x, foot.z) - c.gy) * D.S
			D.rope(e, o.w(head * 0.95), foot, 0.05)
			D.Frame.new(e, foot).bar(D.METAL, Vector3(0.0, -0.2, 0.0), Vector3(signf(q.x) * 0.1, 0.35, 0.0), 0.14)
		for r in range(2, 9):
			for s3: float in [-1.0, 1.0]:
				var u := float(r) * 0.075
				var a := o.w(head * 0.95).lerp(Vector3(at.x + s3 * 3.6, at.y, at.z + 1.4), 1.0 - u)
				var b := o.w(head * 0.95).lerp(Vector3(at.x + s3 * 2.7, at.y, at.z + 2.4), 1.0 - u)
				if gone < 0.7:
					D.rope(e, a, b, 0.0)
		# The fall of the halyard to the windlass.
		D.rope(e, o.w(arm + Vector3(-float(p["side"]) * 1.2, -0.75, 0.6)), at + Vector3(0.0, 0.8, 1.2), 0.1)
	var w := D.Frame.new(e, at + Vector3(0.0, 0.0, 1.25))
	for s4: float in [-0.6, 0.6]:
		w.bar("timber", Vector3(s4, 0.0, 0.0), Vector3(s4, 0.95, 0.0), 0.17)
	w.bar("bark", Vector3(-0.6, 0.75, 0.0), Vector3(0.6, 0.75, 0.0), 0.3)
	w.bar("rope", Vector3(-0.3, 0.75, 0.0), Vector3(0.3, 0.75, 0.0), 0.38)
	w.bar("timber", Vector3(0.7, 0.4, -0.3), Vector3(0.7, 1.1, 0.3), 0.12)
	if raided or _down(spec):
		# Let go by the run: it burst where it fell.
		var k := D.Frame.new(e, at + Vector3(-0.7, 0.3, 0.4), Basis(Vector3.BACK, 0.9))
		k.box(D.METAL, Vector3(-0.35, 0.0, -0.35), Vector3(0.35, 0.12, 0.35))
		k.bar(D.METAL, Vector3(-0.3, 0.1, -0.3), Vector3(-0.3, 0.8, -0.3), 0.12)
		k.bar(D.METAL, Vector3(0.3, 0.1, 0.3), Vector3(0.3, 0.6, 0.3), 0.12)


## The hut: a ship's poop set down on the grass, stern windows to the land, a half door in its side.
static func _hut(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, p: Dictionary, lived: bool, raided: bool, gone: float) -> void:
	var side: float = p["side"]
	var x := -side * 5.6
	var z: float = p["hut_z"]
	var f := D.Frame.new(c, Vector3(x, 0.0, z))
	var o := D.Frame.new(e, f.at)
	var w: float = p["hut_w"]
	var d: float = p["hut_d"]
	var hv := 2.4
	c.take(x, z, 2.6, 2.6)
	# Walls flare as a ship's quarters do; the roof is her deck, cambered, her rail round it.
	for q in 5:
		var y := hv * float(q) / 5.0
		var out := 0.09 * float(q)
		for s: float in [-1.0, 1.0]:
			f.box("plank", Vector3(s * (w * 0.5 + out) - 0.09, y, -d * 0.5), Vector3(s * (w * 0.5 + out) + 0.09, y + hv / 5.0, d * 0.5))
			f.box("plank", Vector3(-w * 0.5 - out, y, s * d * 0.5 - 0.09), Vector3(w * 0.5 + out, y + hv / 5.0, s * d * 0.5 + 0.09))
	D.role(c, "trim", [D.GILT, "saffron"])
	f.box("timber", Vector3(-w * 0.5 - 0.5, hv, -d * 0.5 - 0.2), Vector3(w * 0.5 + 0.5, hv + 0.2, d * 0.5 + 0.2))
	f.box("plank", Vector3(-w * 0.5 - 0.1, hv + 0.2, -d * 0.5), Vector3(w * 0.5 + 0.1, hv + 0.33, d * 0.5))
	_hut_top(c, e, f, int(p["hut"]), w, d, hv, gone)
	for s2: float in [-1.0, 1.0] if int(p["hut"]) == 0 else []:
		o.bar("timber", Vector3(s2 * (w * 0.5 + 0.35), hv + 0.85, -d * 0.5), Vector3(s2 * (w * 0.5 + 0.35), hv + 0.95, d * 0.5 + 0.1), 0.14)
		for q2 in 4:
			o.bar("timber", Vector3(s2 * (w * 0.5 + 0.35), hv + 0.2, -d * 0.5 + 1.2 * float(q2)), Vector3(s2 * (w * 0.5 + 0.35), hv + 0.9, -d * 0.5 + 1.2 * float(q2)), 0.13)
	# Her stern windows, to the way in: gilt round them still, and her name taken off.
	for q3 in 3:
		var wx := (float(q3) - 1.0) * 1.15
		f.box("trim", Vector3(wx - 0.46, 1.0, d * 0.5 + 0.02), Vector3(wx + 0.46, 2.0, d * 0.5 + 0.2))
		f.box("dark", Vector3(wx - 0.32, 1.12, d * 0.5 + 0.05), Vector3(wx + 0.32, 1.88, d * 0.5 + 0.22))
		if lived:
			c.pane(c.vi(x + wx - 0.3), c.vy(1.12), c.vk(z + d * 0.5 + 0.12), c.vi(x + wx + 0.3) - 1, c.vy(1.88) - 1, c.vk(z + d * 0.5 + 0.12))
		f.box("timber", Vector3(wx - 0.05, 1.12, d * 0.5 + 0.05), Vector3(wx + 0.05, 1.88, d * 0.5 + 0.24))
	o.box("timber", Vector3(-1.3, 2.1, d * 0.5 + 0.15), Vector3(1.3, 2.36, d * 0.5 + 0.28))
	if lived:
		D.glow(c, "lamp", f.w(Vector3(0.0, 1.5, d * 0.5 + 0.9)), 1.1, 7.0)
	# The door, on the side of the path.
	var dx := side * (w * 0.5 + 0.1)
	f.box("", Vector3(dx - 0.55, 0.0, -0.55), Vector3(dx + 0.55, 2.0, 0.55))
	f.box("dark", Vector3(-0.0 + side * 0.2 - 0.06, 0.0, -1.2), Vector3(side * 0.2 + 0.06, 2.2, 1.2))
	if raided:
		o.box("door", Vector3(dx + side * 0.9 - 0.55, 0.0, -0.4), Vector3(dx + side * 0.9 + 0.55, 0.12, 0.5))
	c.hook("person:wrecker", f.w(Vector3(dx + side * 0.9, 0.0, 0.7)), side * PI * 0.5)
	# A half door laid over two kegs: here one pays.
	var t := D.Frame.new(c, Vector3(x + side * 4.0, 0.0, z + 1.5))
	t.box("timber", Vector3(-0.3, 0.0, -0.6), Vector3(0.3, 0.8, -0.2))
	t.box("timber", Vector3(-0.3, 0.0, 0.2), Vector3(0.3, 0.8, 0.6))
	t.box("door", Vector3(-0.4, 0.8, -0.8), Vector3(0.4, 0.93, 0.8))
	if D.used(spec, "pay"):
		for q4 in 5:
			t.box(D.GILT, Vector3(-0.2 + 0.1 * float(q4), 0.93, -0.3 + 0.15 * float(q4)), Vector3(-0.06 + 0.1 * float(q4), 1.06 + 0.12 * float(q4 % 2), -0.16 + 0.15 * float(q4)))
	c.hook("act:pay", t.w(Vector3(side * 0.85, 0.0, 0.3)), -side * PI * 0.5)
	c.take(t.at.x, t.at.z, 0.6, 1.0)
	_chests(c, e, p, raided)
	if lived:
		c.hook("smoke", f.w(Vector3(-0.8, hv + 1.4, -0.8)))
	o.box(D.METAL, Vector3(-0.95, hv + 0.3, -0.95), Vector3(-0.65, hv + 1.3, -0.65))


## What is over the hut: her own deck with its rail; a boat's hull, keel up; or the upper cabin with the lantern room.
static func _hut_top(c: PoiCanvas, _e: PoiCanvas, f: D.Frame, how: int, w: float, d: float, hv: float, gone: float) -> void:
	match how:
		1:
			var l := D.Lines.new()
			l.ln = d + 2.6
			l.beam = w + 0.7
			l.depth = 1.7
			l.sheer = 0.35
			l.full = 2.8
			l.rake = 0.5
			var hull := f.sub(Vector3(0.0, hv + 1.95, 0.0), Basis(Vector3.BACK, PI))
			var salt := c.seed_v
			D.skin(hull, l, "plank", -0.96, 0.96, func(u: float, h: float, side: float) -> bool:
				return VoxelVolume.value_noise(floorf(u * 6.0) + side * 9.0, floorf(h * 5.0), salt) < gone * 0.3, 9.0)
			hull.bar("timber", Vector3(0.0, -0.05, -l.ln * 0.5 + 0.4), Vector3(0.0, -0.05, l.ln * 0.5 - 0.4), 0.24)
		2:
			f.box("plank", Vector3(-w * 0.32, hv + 0.3, -d * 0.5), Vector3(w * 0.32, hv + 1.9, d * 0.14))
			f.box("trim", Vector3(-w * 0.2, hv + 0.8, d * 0.12), Vector3(w * 0.2, hv + 1.55, d * 0.17))
			f.box("dark", Vector3(-w * 0.14, hv + 0.9, d * 0.12), Vector3(w * 0.14, hv + 1.45, d * 0.19))
			c.pane(c.vi(f.at.x - w * 0.14), c.vy(hv + 0.9), c.vk(f.at.z + d * 0.17), c.vi(f.at.x + w * 0.14) - 1, c.vy(hv + 1.45) - 1, c.vk(f.at.z + d * 0.17))
			f.box("timber", Vector3(-w * 0.38, hv + 1.9, -d * 0.55), Vector3(w * 0.38, hv + 2.05, d * 0.2))


## Sea chests in a row, of nine sorts of paint: every one had a sailor's name in it.
static func _chests(c: PoiCanvas, e: PoiCanvas, p: Dictionary, raided: bool) -> void:
	var side: float = p["side"]
	var cx := side * c.rrange(4.0, 6.6)
	var cz := c.rrange(1.4, 3.6)
	var f := D.Frame.new(c, Vector3(cx, 0.0, cz))
	D.chest(f, Vector3(-side * 0.9, 0.0, 0.0), raided)
	var o := D.Frame.new(e, f.at)
	for q in 3:
		var x := side * (0.2 + 1.0 * float(q))
		o.box(["cloth", "door", "plank"][q], Vector3(x - 0.42, 0.0, -0.3), Vector3(x + 0.42, 0.5, 0.3))
		if raided:
			o.box("dark", Vector3(x - 0.32, 0.4, -0.2), Vector3(x + 0.32, 0.52, 0.2))
			o.box("cloth", Vector3(x - 0.2, 0.0, 0.4), Vector3(x + 0.4, 0.12, 0.9))
		else:
			o.box("timber", Vector3(x - 0.44, 0.5, -0.32), Vector3(x + 0.44, 0.63, 0.32))
	# Coiled rope, blocks, a compass box: what sells inland.
	for q2 in 3:
		e.ring("rope", e.vi(cx + side * (-0.2 + 1.2 * float(q2))), e.vk(cz - 1.2), 3.2, 1.6, e.gy, e.gy + 2 + q2)
	c.hook("act:raid", Vector3(cx - side * 0.9, 0.0, cz + 1.2), PI)
	c.take(cx + side * 0.5, cz - 0.2, 1.9, 1.2)


## The figureheads, set in the ground in a row beside the path, looking inland.
static func _figures(c: PoiCanvas, e: PoiCanvas, p: Dictionary, gone: float) -> void:
	var side: float = p["side"]
	var line: int = p["line"]
	var n := c.rint(3, 7)
	for q in n:
		# In a row, or in an arc, or straggling towards the sea, as they were brought.
		var x := side * (2.6 + 0.9 * c.h(9, 1) + (1.15 + 0.6 * c.h(9, 2)) * float(q))
		var z := 6.4 + 1.6 * c.h(9, 3) + float(q) * lerpf(-0.75, 0.45, c.h(9, 4))
		var turn := 0.0
		if line == 1:
			# An avenue: whoever comes, comes between them.
			x = (2.0 + 0.3 * c.h(9, 5)) * (1.0 if q % 2 == 0 else -1.0)
			z = 10.0 - 1.15 * float(q / 2)
			turn = -signf(x) * PI * 0.5
		elif line == 2:
			# On the rock about the mast, faces to the sea, as if they waited for their ships.
			x = float(p["x"]) + (float(q) - float(n - 1) * 0.5) * 1.3
			z = -5.6 - 0.25 * absf(float(q) - float(n - 1) * 0.5)
			turn = PI
		if absf(x) > c.half.x - 1.0 or not c.is_free(x, z, 0.4, 0.4):
			continue
		var f := D.Frame.new(c, Vector3(x, float(c.ground_m(x, z) - c.gy) * D.S if line == 2 else 0.0, z), Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.12 + 0.05 * float(q % 3)))
		var o := D.Frame.new(e, f.at, f.b)
		var robe: String = ["cloth", "door", "bone", "canvas", "timber", D.GILT][(q + c.seed_v) % 6]
		f.box("timber", Vector3(-0.16, -0.5, -0.22), Vector3(0.16, 0.8, 0.1))
		f.box(robe, Vector3(-0.27, 0.6, -0.2), Vector3(0.27, 1.45, 0.2))
		if gone > 0.6 and q % 3 == 1:
			continue                                                                  # her head went for firewood
		o.box("bone", Vector3(-0.15, 1.45, -0.12), Vector3(0.15, 1.85, 0.18))
		match (q + c.seed_v) % 3:
			0:
				o.box(D.GILT, Vector3(-0.2, 1.75, -0.2), Vector3(0.2, 1.98, 0.14))         # a crowned lady
			1:
				o.bar("bone", Vector3(0.0, 1.6, 0.15), Vector3(0.0, 1.5, 0.6), 0.14)        # a swan, or a horse
				o.box("bark", Vector3(-0.12, 1.6, -0.3), Vector3(0.12, 1.95, -0.08))
			_:
				o.bar(robe, Vector3(0.2, 1.35, 0.1), Vector3(0.45, 1.75, 0.5), 0.14)         # an arm still pointing the way
				o.box("bark", Vector3(-0.18, 1.78, -0.18), Vector3(0.18, 1.95, 0.12))
		c.take(x, z, 0.5, 0.5)


## What the reef has kept: a ship's ribs, a yard with its sail, casks.
static func _reef(c: PoiCanvas, e: PoiCanvas, p: Dictionary, gone: float) -> void:
	var side: float = p["side"]
	var l := D.Lines.new()
	l.ln = 9.0
	l.beam = 3.6
	l.depth = 2.0
	l.sheer = 0.6
	var at := Vector3(-side * 5.6, -0.9, -8.2)
	var f := D.Frame.new(e, at, Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, 0.35 * side))
	for q in 6:
		D.frame_rib(f, l, -0.55 + 0.2 * float(q), 1.0 - 0.3 * c.r01())
	f.bar("timber", Vector3(0.0, 0.0, -3.4), Vector3(0.0, 0.0, 3.2), 0.3)
	for q2 in 3:
		f.bar("plank", l.at(-0.6, 0.5 + 0.15 * float(q2), 1.0), l.at(0.4, 0.5 + 0.15 * float(q2), 1.0), 0.2)
	if gone < 0.9:
		D.barrel(D.Frame.new(e, Vector3.ZERO), Vector3(side * 6.0, 0.0, -5.4), true)


## Whoever came ashore.
static func _folk(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, p: Dictionary, _raided: bool) -> void:
	var side: float = p["side"]
	var laid := D.used(spec, "laid") or D.used(spec, "tended")
	for q in 3:
		var x := side * (3.6 + 1.3 * float(q))
		var z := -1.5
		var y := float(c.ground_m(x, z) - c.gy) * D.S
		var f := D.Frame.new(e, Vector3(x, y, z))
		if laid:
			f.box("soil", Vector3(-0.45, 0.0, -0.9), Vector3(0.45, 0.3, 0.9))
			f.box("timber", Vector3(-0.05, 0.0, -1.0), Vector3(0.07, 1.1, -0.88))
			f.box("timber", Vector3(-0.35, 0.7, -1.0), Vector3(0.35, 0.82, -0.88))
		elif c.gore == "off":
			f.box("hide", Vector3(-0.25, 0.0, -0.2), Vector3(-0.05, 0.4, 0.1))
			f.box("hide", Vector3(0.05, 0.0, -0.1), Vector3(0.25, 0.4, 0.2))
		elif c.gore == "low":
			f.box("canvas", Vector3(-0.3, 0.0, -0.95), Vector3(0.3, 0.3, 0.85))
			f.box("canvas", Vector3(-0.2, 0.28, -0.8), Vector3(0.2, 0.42, 0.3))
			f.box("rope", Vector3(-0.32, 0.1, -0.3), Vector3(0.32, 0.33, -0.18))
		else:
			D.fallen(e, x, z, c.rrange(-0.5, 0.5), y)


static func _path(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var side: float = p["side"]
	D.tread(c, spec, 0.0, 0.6, 10.9, 1.4)
	# The first rock, which hides a man from the hut.
	var bx := -side * c.rrange(2.7, 3.4)
	c.blob("rubble", Vector3(c.vi(bx), float(c.gy), c.vk(7.9)), Vector3(c.rrange(6.0, 10.0), c.rrange(8.0, 17.0), 6.0), 0.12)
	if D.used(spec, "scout"):
		for q in 5:
			D.box(c, "bone", bx - 0.4 + 0.18 * float(q), 0.0, 9.0, bx - 0.3 + 0.18 * float(q), 0.3, 9.13)
	c.hook("act:scout", Vector3(-side * 1.4, 0.0, 9.0), PI)
	var top := Vector3(float(p["x"]), float(p["rock"]), -2.1)
	c.hook("way", Vector3(float(p["x"]), 0.0, 1.4), PI)
	c.hook("inside", top, PI)
	if D.alive(c):
		D.Frame.new(e, Vector3(0.0, 0.0, 0.0)).box("straw", Vector3(-side * 7.4 - 0.4, 0.0, 6.2), Vector3(-side * 7.4 + 0.4, 0.4, 7.0))


static func parts(spec: Dictionary) -> Array:
	if _dark(spec) or _down(spec):
		return D.parts_of(spec)
	return D.parts_of(spec) + [{"id": "lantern", "at": _hang(plan(spec)), "half": Vector2(0.7, 0.7), "height": 0.5, "footing": 2.0, "axis": Vector3(1.0, 0.0, 0.0), "motion": "sway", "rate": 0.4, "amp": 0.16}]


## The lantern: as tall as a child, iron and horn, hung by its rope from the origin.
static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	if id != "lantern":
		D.part_draw(id, c, spec)
		return
	var f := D.Frame.new(c, Vector3.ZERO)
	var lit := c.state in ["occupied", "intact"]
	f.box("rope", Vector3(-0.06, -0.6, -0.06), Vector3(0.06, 0.2, 0.06))
	f.box(D.METAL, Vector3(-0.2, -0.72, -0.2), Vector3(0.2, -0.6, 0.2))
	f.box(D.METAL, Vector3(-0.38, -0.85, -0.38), Vector3(0.38, -0.72, 0.38))
	f.box("lamp" if lit else "dark", Vector3(-0.26, -1.6, -0.26), Vector3(0.26, -0.85, 0.26))
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		f.box(D.METAL, Vector3(s.x * 0.32 - 0.06, -1.6, s.y * 0.32 - 0.06), Vector3(s.x * 0.32 + 0.06, -0.85, s.y * 0.32 + 0.06))
	f.box(D.METAL, Vector3(-0.38, -1.75, -0.38), Vector3(0.38, -1.6, 0.38))
