extends RefCounted
## The smugglers' cove: a crag at the water's edge with a cleft in its landward side (+Z), hung with old net so that one
## takes it for shadow. Inside, the sea has made a room: a landing of planks, a boat with its oars muffled, goods under
## sailcloth, a table where the shares are told, and at the back a low door barred on this side, behind which a tunnel goes
## to some inn's cellar (hook `mouth`). On the crag stand the two things that cannot be hidden, and are explained to
## whoever asks as a fisherman's: a hoist with its hook over the water, and a lantern in a box that shows only to the sea.
## The cleft's bend, the crag's height and lean, which side the landing and the door lie: by the seed.
## The card: scout, from the boat turned over by the path; pay, at the table; raid, at the goods (the sailcloth thrown off,
## what was in the crates gone, the lantern dark). states: occupied or intact (lived in), abandoned, ruined (the hoist down).

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
## Its ground, in its own axes: dry from z = edge on, `bed` m under its floor over `shelf` m, the water's face at `level`.
const WATER := {"edge": -4.6, "bed": 1.2, "shelf": 3.0, "level": -0.4}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.stir(c, spec)
	var raided := D.used(spec, "cleared") or D.used(spec, "robbed")
	var lived := c.state in ["occupied", "intact"] and not raided
	var gone := D.wear(c, spec)
	var e := D.dress(c, spec)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var high := c.rrange(4.7, 6.9)
	var crest := side * c.rrange(-3.4, 4.2)
	var broad := c.rrange(7.2, 9.8)
	var brow := c.rrange(3.9, 5.7)
	var stack := Vector3(side * c.rrange(7.4, 9.8) * (1.0 if c.r01() < 0.5 else -1.0), c.rrange(1.6, 5.6), c.rrange(-7.5, 1.5))
	var hall := 3.4                     # the roof of the room over its floor
	var salt := c.seed_v
	var top := func(x: float, z: float) -> float:
		var n := VoxelVolume.fbm(x * 0.28 + 5.0, z * 0.28, salt, 3)
		var hv := high * (0.74 + 0.5 * n) * clampf(1.2 - absf(x - crest) / broad, 0.0, 1.0)
		var front := brow + 1.5 * sin(x * 0.5 + float(salt % 5)) + 2.0 * (n - 0.5)
		hv *= clampf((front - z) / 1.3, 0.0, 1.0) * clampf((z + 10.4 + 2.0 * n) / 1.6, 0.0, 1.0)
		# A stack the sea has cut off from it.
		hv = maxf(hv, stack.y * clampf((2.1 + 0.8 * n - Vector2(x - stack.x, z - stack.z).length()) / 0.35, 0.0, 1.0))
		hv = floorf(hv / 0.75 + n) * 0.75
		# Over the room there is always rock enough.
		if absf(x) < 5.4 and z > -7.4 and z < 1.6:
			hv = maxf(hv, hall + 1.0)
		return hv
	D.crag(c, -c.half.x + 0.4, -c.half.y + 0.4, c.half.x - 0.4, 7.4, top)
	_room(c, hall)
	_cleft(c, e, side, gone)
	_landing(c, e, side, lived, raided, gone)
	_goods(c, e, spec, side, lived, raided)
	_crown(c, e, spec, side, lived, raided, gone, high)
	_outside(c, e, spec, side, lived)
	if D.used(spec, "burnt"):
		D.scorch(c, 0.55)
		D.scorch(e, 0.55)
	D.settle(c, e, gone, WATER)


## The room: a vault from the sea to the back of the cleft, its walls uneven, open to the water at -Z.
static func _room(c: PoiCanvas, hall: float) -> void:
	for k in range(c.vk(-c.half.y + 0.6), c.vk(1.2)):
		var z := (float(k - c.cz) + 0.5) * D.S
		var wide := 4.4 + 0.35 * sin(z * 1.3) - maxf(z + 0.4, 0.0) * 1.4 - (0.0 if z > -6.0 else 1.1)
		wide = snappedf(wide, 0.25)
		for i in range(c.vi(-wide), c.vi(wide)):
			var u := absf((float(i - c.cx) + 0.5) * D.S) / wide
			var hv := hall * sqrt(maxf(1.0 - pow(u, 2.6), 0.0)) * (0.92 + 0.14 * sin(z * 0.9))
			var n := int(floorf(hv * 4.0)) * 2
			if n > 0:
				c.clear(i, c.gy, k, i, c.gy + n - 1, k)


## The cleft: two metres wide, higher than it need be, its floor trodden; the net over it drawn to one side.
static func _cleft(c: PoiCanvas, e: PoiCanvas, side: float, gone: float) -> void:
	for k in range(c.vk(-0.4), c.vk(7.6)):
		var z := (float(k - c.cz) + 0.5) * D.S
		var tall := int(26.0 + 5.0 * sin(z * 1.4))
		for y in tall:
			var half := (1.15 + 0.35 * clampf((3.4 - z) / 2.4, 0.0, 1.0)) * (1.0 - pow(float(y) / float(tall), 3.0)) + 0.125 * floorf(sin(z * 1.1) + 0.5)
			var lean := side * 0.125 * float(y / 10)
			c.clear(c.vi(lean - half), c.gy + y, k, c.vi(lean + half) - 1, c.gy + y, k)
	var z1 := 4.6
	while c.vol.get_voxel(c.vi(side * 1.6), c.gy + 8, c.vk(z1)) != 0 and z1 < 7.0:
		z1 += 0.125
	var f := D.Frame.new(e, Vector3(0.0, 0.0, z1 + 0.15))
	f.bar("timber", Vector3(-1.5, 2.9, 0.0), Vector3(1.5, 2.95, 0.0), 0.16)
	f.bar("timber", Vector3(-1.45, 0.0, 0.0), Vector3(-1.45, 2.95, 0.0), 0.16)
	f.bar("timber", Vector3(1.45, 0.0, 0.0), Vector3(1.45, 2.95, 0.0), 0.16)
	D.rag(e, "rope", f.w(Vector3(side * 0.55, 2.85, 0.1)), f.w(Vector3(side * 1.4, 2.85, 0.1)), 2.4, 0.4 + gone * 0.4)
	c.hook("way", Vector3(0.0, 0.0, z1 + 0.9), PI)
	c.hook("way", Vector3(0.0, 0.0, 0.9), PI)
	c.hook("inside", Vector3(0.0, 0.0, -1.8), PI)


## Planks on posts over the slip, the boat beside them, mooring posts, a lantern under the vault.
static func _landing(c: PoiCanvas, e: PoiCanvas, side: float, lived: bool, raided: bool, gone: float) -> void:
	var x := -side * 1.5
	D.box(c, "plank", x - 1.1, 0.0, -9.6, x + 1.1, 0.125, -4.4)
	for z: float in [-9.4, -7.4, -5.4]:
		for s: float in [-1.0, 1.0]:
			D.box(c, "timber", x + s - 0.12, -1.8, z - 0.12, x + s + 0.12, 0.7 if s * side > 0.0 else 0.0, z + 0.12)
	if not raided:
		var b := D.Frame.new(e, Vector3(side * 1.3, -0.5, -7.2), Basis(Vector3.BACK, 0.05 * side))
		D.skiff(b, 4.6, 0.0 if lived else 0.3)
		# Her oars with rags about the looms, her sail black.
		b.bar("timber", Vector3(-0.35, 0.5, -1.6), Vector3(-0.3, 0.62, 1.5), 0.1)
		b.box("canvas", Vector3(-0.42, 0.45, -0.3), Vector3(-0.22, 0.65, 0.1))
		D.role(e, "black", ["tar", "char"])
		b.bar("timber", Vector3(0.3, 0.55, -1.9), Vector3(0.3, 0.6, 1.8), 0.12)
		b.bar("black", Vector3(0.3, 0.66, -1.5), Vector3(0.3, 0.7, 1.4), 0.26)
	D.rope(e, Vector3(x + side, 0.6, -5.4), Vector3(side * 1.1, 0.1, -5.2), 0.3)
	if lived:
		D.lantern(e, Vector3(-side * 0.4, 2.9, -3.4), true, 9.0, 1.5)
		D.lantern(e, Vector3(x, 2.4, -7.4), true, 6.0, 1.0)
	elif gone < 0.8:
		D.lantern(e, Vector3(-side * 0.4, 2.9, -3.4), false)
	D.rope(e, Vector3(-side * 0.4, 3.35, -3.4), Vector3(-side * 0.4, 2.9, -3.4), 0.0)


## The goods, the table, the door to the inn.
static func _goods(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, lived: bool, raided: bool) -> void:
	var gx := side * 2.5
	var gz := -2.4
	var f := D.Frame.new(c, Vector3(gx, 0.0, gz))
	var o := D.Frame.new(e, f.at)
	if raided:
		D.chest(f, Vector3(-side * 0.1, 0.0, 0.0), true)
		for q in 3:
			o.boards("plank", Vector3(-0.8 + 0.6 * float(q), 0.0, -1.1), Vector3(-0.4 + 0.6 * float(q), 0.14, -0.6), 0, 0.2, 0.2)
		o.boards("canvas", Vector3(-1.1, 0.0, 0.7), Vector3(0.9, 0.1, 1.6), 0, 0.5)
	else:
		D.chest(f, Vector3(-side * 0.1, 0.0, 0.0), false)
		f.box("canvas", Vector3(-0.9, 0.0, -1.5), Vector3(0.9, 1.0, -0.5))
		f.box("canvas", Vector3(-0.6, 1.0, -1.4), Vector3(0.5, 1.4, -0.6))
		o.bar("rope", Vector3(-0.95, 0.55, -0.44), Vector3(0.95, 0.6, -0.44), 0.11)
		for q2 in 3:
			D.barrel(o, Vector3(side * (0.75 - 0.0), 0.0, 0.7 + 0.7 * float(q2)), false)
	c.hook("act:raid", Vector3(side * 0.95, 0.0, gz + 0.7), side * PI * 0.5)
	# The table where the shares are told.
	var tx := -side * 2.2
	var t := D.Frame.new(c, Vector3(tx, 0.0, -1.8))
	t.box("plank", Vector3(-0.55, 0.75, -0.8), Vector3(0.55, 0.88, 0.8))
	t.box("timber", Vector3(-0.35, 0.0, -0.6), Vector3(0.35, 0.75, -0.4))
	t.box("timber", Vector3(-0.35, 0.0, 0.4), Vector3(0.35, 0.75, 0.6))
	if D.used(spec, "pay"):
		for q3 in 6:
			t.box(D.GILT, Vector3(-0.3 + 0.12 * float(q3), 0.88, 0.0 - 0.14 * float(q3 % 2)), Vector3(-0.18 + 0.12 * float(q3), 1.0 + 0.12 * float(q3 % 3), 0.14 - 0.14 * float(q3 % 2)))
	elif lived:
		var bt := D.Frame.new(e, t.at)
		bt.box("lamp", Vector3(-0.06, 0.88, 0.4), Vector3(0.06, 1.12, 0.52))
		bt.box("canvas", Vector3(-0.25, 0.88, -0.4), Vector3(0.25, 0.94, 0.1))
		D.glow(c, "lamp", t.w(Vector3(0.0, 1.3, 0.4)), 0.7, 4.0)
	c.hook("act:pay", Vector3(tx + side * 1.4, 0.0, -1.2), -side * PI * 0.5)
	c.hook("person:leader", Vector3(tx + side * 0.2, 0.0, -3.1), 0.0)
	c.hook("person:boy", Vector3(-side * 1.3, 0.0, 10.4), 0.0)      # at the mouth, by day: whoever comes is seen (people's place_folk.json)
	c.hook("person:hand", Vector3(side * 1.0, 0.0, -4.0), PI)
	# The low door at the side: barred from within, a wedge of dark behind it.
	var wall := side
	var dx := side * 4.0
	var dz := -4.4
	c.clear(mini(c.vi(dx), c.vi(dx + wall * 0.9)), c.gy, c.vk(dz - 0.6), maxi(c.vi(dx), c.vi(dx + wall * 0.9)), c.gy + 15, c.vk(dz + 0.6))
	var g := D.Frame.new(c, Vector3(dx + wall * 0.55, 0.0, dz))
	g.box("dark", Vector3(-0.1, 0.0, -0.65), Vector3(0.1, 1.95, 0.65))
	var g2 := D.Frame.new(c, Vector3(dx + wall * 0.35, 0.0, dz))
	if not raided:
		g2.boards("door", Vector3(-0.07, 0.0, -0.6), Vector3(0.07, 1.9, 0.6), 2, 0.3)
		for y: float in [0.45, 1.4]:
			g2.box(D.METAL, Vector3(-0.13, y, -0.62), Vector3(0.13, y + 0.13, 0.62))
		g2.box("timber", Vector3(-0.2, 0.9, -0.8), Vector3(0.2, 1.05, 0.8))
	else:
		g2.box("door", Vector3(-0.5 * side - 0.4, 0.0, 0.5), Vector3(-0.5 * side + 0.4, 1.9, 0.64))
	c.hook("mouth", Vector3(dx - wall * 0.7, 0.0, dz), wall * PI * 0.5)


## On the crag: the hoist over the water, the boxed lantern.
static func _crown(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, lived: bool, raided: bool, gone: float, high: float) -> void:
	var x := side * c.rrange(-0.6, 3.4)
	var z := -4.6
	var y := float(c.ground_m(x, z) - c.gy) * D.S
	var f := D.Frame.new(e, Vector3(x, y, z))
	var how := c.rint(0, 2)
	if c.state == "ruined" or gone > 0.8:
		f.bar("timber", Vector3(0.0, -0.3, 0.0), Vector3(0.0, 1.2, 0.0), 0.26)
		f.bar("timber", Vector3(0.3, 0.2, 0.6), Vector3(-1.6, 0.3, -3.4), 0.24)
	else:
		f.bar("timber", Vector3(0.0, -0.4, 0.0), Vector3(0.0, 3.8, 0.0), 0.28)
		f.bar("timber", Vector3(0.0, 1.6, 0.4), Vector3(0.0, 4.6, -4.2), 0.24)
		f.bar("timber", Vector3(-1.0, -0.4, 0.9), Vector3(0.0, 3.0, 0.0), 0.17)
		f.bar("timber", Vector3(1.0, -0.4, 0.9), Vector3(0.0, 3.0, 0.0), 0.17)
		D.rope(e, f.w(Vector3(0.0, 3.8, 0.0)), f.w(Vector3(0.0, 4.5, -4.1)), 0.0)
		var hang := f.w(Vector3(0.0, 4.5, -4.1))
		if not raided:
			D.sway(spec, "load", hang, Vector3(0.0, 0.0, 1.0), Vector2(0.9, 0.9), 0.3, hang.y - y - 0.4, 0.05, 0.4, func(pc: PoiCanvas) -> void:
				var low := -(hang.y - y - 0.7)
				var n := D.Frame.new(pc, Vector3(0.0, low, 0.0))
				D.rope(pc, Vector3.ZERO, Vector3(0.0, low + 1.0, 0.0), 0.0)
				n.box("plank", Vector3(-0.4, 0.0, -0.4), Vector3(0.4, 0.7, 0.4))
				n.bar("rope", Vector3(-0.45, 0.35, -0.42), Vector3(0.45, 0.35, -0.42), 0.11)
				n.bar("rope", Vector3(-0.4, 0.7, 0.0), Vector3(0.0, 1.05, 0.0), 0.1)
				n.bar("rope", Vector3(0.4, 0.7, 0.0), Vector3(0.0, 1.05, 0.0), 0.1))
	if how == 1:
		# A chapel's gable from before anybody remembers: it hides the rest.
		for q in 3:
			f.box("stone", Vector3(-1.7 + 0.25 * float(q), -0.6 + 1.5 * float(q), 1.0), Vector3(1.7 - 0.45 * float(q), 0.9 + 1.5 * float(q), 1.5))
		f.box("", Vector3(-0.4, 0.3, 0.8), Vector3(0.4, 2.2, 1.7))
	elif how == 2:
		D.snag(e, x, y - 0.4, z + 1.2, 6.0, Vector3(-side * 1.6, 0.0, 0.4))
	# The lantern that shows to the sea alone: from the land one sees a box on a pole.
	var lx := x - side * c.rrange(3.6, 5.6)
	var lz := -5.4
	var ly := float(c.ground_m(lx, lz) - c.gy) * D.S
	var g := D.Frame.new(e, Vector3(lx, ly, lz))
	g.bar("timber", Vector3(0.0, -0.4, 0.0), Vector3(0.0, 2.4, 0.0), 0.18)
	g.box("plank", Vector3(-0.45, 2.4, -0.4), Vector3(0.45, 3.3, 0.45))
	g.box("", Vector3(-0.3, 2.5, -0.6), Vector3(0.3, 3.15, 0.25))
	g.box("lamp" if lived else "dark", Vector3(-0.16, 2.55, -0.15), Vector3(0.16, 2.95, 0.12))
	g.box("plank", Vector3(-0.6, 3.3, -0.6), Vector3(0.6, 3.42, 0.6))
	if lived:
		D.glow(c, "lamp", g.w(Vector3(0.0, 2.8, -0.7)), 1.6, 12.0)
	# A black sail spread to dry where the crag hides it from the sea.
	if not raided:
		var s := D.Frame.new(e, Vector3(-side * 5.2, 0.0, 5.6))
		s.bar("timber", Vector3(-1.4, 0.0, 0.0), Vector3(-1.4, 2.3, 0.0), 0.15)
		s.bar("timber", Vector3(1.4, 0.0, 0.0), Vector3(1.4, 2.2, 0.0), 0.15)
		s.bar("timber", Vector3(-1.6, 2.2, 0.0), Vector3(1.6, 2.15, 0.0), 0.14)
		D.role(e, "black", ["tar", "char"])
		D.rag(e, "black", s.w(Vector3(-1.3, 2.15, 0.08)), s.w(Vector3(1.3, 2.1, 0.08)), 1.6, 0.3 + gone * 0.4)
		c.take(-side * 5.2, 5.6, 1.8, 0.6)


## Before the cleft: the path, the boat turned over to look like nothing, lobster pots.
static func _outside(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, lived: bool) -> void:
	D.tread(c, spec, 0.0, 5.0, 12.8, 1.4)
	c.take(0.0, 9.0, 1.7, 5.0)
	var bx := side * 4.0
	var bz := 9.6
	var b := D.Frame.new(c, Vector3(bx, 0.72, bz), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI))
	D.skiff(b, 3.8, 0.0)
	D.box(c, "plank", bx - 1.1, 0.0, bz - 0.35, bx + 1.1, 0.5, bz + 0.35)
	c.take(bx, bz, 2.1, 1.0)
	if D.used(spec, "scout"):
		for q in 5:
			D.box(c, "bone", bx - 0.6 + 0.2 * float(q), 0.0, bz + 1.0, bx - 0.5 + 0.2 * float(q), 0.25, bz + 1.12)
	# What they could not carry in time went into the ground, two paces from an oar.
	c.hook("dig", Vector3(-side * 3.4, 0.0, 11.4))
	c.take(-side * 3.4, 11.4, 1.0, 1.0)
	D.box(c, "timber", -side * 4.7 - 0.06, -0.4, 11.3, -side * 4.7 + 0.06, 1.7, 11.42)
	D.box(c, "plank", -side * 4.7 - 0.13, 1.1, 11.3, -side * 4.7 + 0.13, 1.9, 11.42)
	c.hook("act:scout", Vector3(side * 2.4, 0.0, 10.9), PI)
	for q2 in 2:
		var x := -side * (3.0 + 0.9 * float(q2))
		var z := 8.4 + 0.7 * float(q2 % 2)
		D.box(e, "straw", x - 0.35, 0.0, z - 0.3, x + 0.35, 0.5, z + 0.3)
		D.box(e, "rope", x - 0.38, 0.2, z - 0.33, x + 0.38, 0.3, z + 0.33)
		c.take(x, z, 0.5, 0.5)
	if lived:
		D.box(e, "ash", -side * 2.6 - 0.4, 0.0, 6.6, -side * 2.6 + 0.4, 0.1, 7.3)
	if lived:
		c.hook("smoke", Vector3(-side * 2.6, 0.2, 7.0))


static func parts(spec: Dictionary) -> Array:
	return D.parts_of(spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	D.part_draw(id, c, spec)
