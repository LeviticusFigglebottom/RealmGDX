extends RefCounted
## The bandit camp: lean-tos about a fire at the foot of a crag, a path worn up the rock to a lookout on its top, and under
## the crag a hollow where the takings lie. A hedge of sharpened stakes, or stolen carts, or a log wall shuts the front but
## for one gap, with something nailed over it to be read by those who cannot read. +Z is the road's side.
## Which side the path climbs, how high the crag is, how the front is shut, how many sleep here: by the seed.
## The card: scout, from behind the boulder outside the gap (a tally scratched on it afterwards); pay, at the leader's table
## (coin on the board); raid, at the hollow (tents down, the fire kicked out, chests open, the dead by the measure of blood).
## states: occupied or intact (lived in), abandoned (cold ashes), ruined (burnt over). Hook `inside`: the hollow.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.stir(c, spec)
	var raided := D.used(spec, "cleared") or D.used(spec, "robbed")
	var lived := c.state in ["occupied", "intact"] and not raided
	var gone := D.wear(c, spec) if not raided else maxf(D.wear(c, spec), 0.5)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var high := c.rrange(3.9, 6.9)
	var broad := c.rrange(7.6, 11.4)
	var crest := c.rrange(-0.2, 1.3)
	var bay := c.rrange(0.3, 2.8)
	var e := D.dress(c, spec)
	var lx := side * c.rrange(3.2, 7.6)
	var front := c.rint(0, 2)
	# The way up: from the camp's floor along the face to the lookout.
	var way: Array[Vector3] = [Vector3(-side * 9.4, 0.0, -3.4), Vector3(-side * 8.4, 0.6, -5.4), Vector3(-side * 1.0, high * 0.52, -7.4), Vector3(lx - side * 2.2, high * 0.9, -8.6), Vector3(lx, high, -9.6)]
	var tooth := Vector3(-signf(lx) * c.rrange(2.0, 11.0), c.rrange(0.8, 6.0), c.rrange(-12.0, -10.6))
	var salt := c.seed_v
	var top := func(x: float, z: float) -> float:
		var n := VoxelVolume.fbm(x * 0.32 + 9.0, z * 0.32, salt, 3)
		var ridge := high * (0.62 + 0.75 * n)
		# Highest behind the lookout, falling away to both ends.
		ridge *= clampf(1.25 - absf(x - lx * crest) / broad, 0.0, 1.0)
		var foot := -6.0 + bay * sin(x * 0.45 + float(salt % 7)) + 2.2 * (n - 0.5)
		var hv := ridge * clampf((foot - z) / 1.1, 0.0, 1.0) * clampf((z + c.half.y - 0.6 + n * 2.0) / 2.2, 0.0, 1.0)
		hv = floorf(hv / 0.5 + n) * 0.5
		var w := D.along(way, x, z)
		if w.x < 1.0:
			return w.y
		if w.x < 1.7 and hv < w.y:
			return maxf(hv, w.y - (w.x - 1.0) * 6.0)
		if Vector2(x - lx, z + 10.2).length() < 2.5:
			return high
		# The crown slopes off from the deck on all sides that are not the face.
		var far := Vector2(x - lx, z + 10.2).length()
		if far < 4.4:
			hv = maxf(hv, minf(high - (far - 2.5) * 0.9, minf((-6.0 - z) * 4.0, (c.half.y - 1.2 + z) * 3.0)))
		# And a tooth of rock that stands by itself, now great, now hardly a stone.
		hv = maxf(hv, tooth.y * clampf((2.6 + n - Vector2(x - tooth.x, z - tooth.z).length()) / 0.5, 0.0, 1.0))
		return hv
	var trod := func(x: float, z: float) -> bool:
		return D.along(way, x, z).x < 0.75
	D.crag(c, -c.half.x + 0.4, -c.half.y + 0.3, c.half.x - 0.4, -2.4, top, trod)
	c.take(0.0, 9.0, 1.7, 5.4)
	for q in 5:
		c.take(side * 1.6 * float(q) / 4.0, lerpf(6.4, -4.4, float(q) / 4.0), 1.0, 1.5)
	_hollow(c, e, spec, way, side, lived, raided)
	_shelf(c, spec)
	_lookout(c, e, spec, lx, high, side, lived, gone)
	_ground(c, spec)
	_fire(c, e, spec, side, lived, raided, gone)
	_shelters(e, side, lived, raided, gone)
	_front(c, e, spec, front, side, gone, raided)
	_yard(c, e, spec, side, lived, raided, gone)
	if D.used(spec, "burnt") or c.state == "ruined":
		D.scorch(c, 0.5 if c.state != "ruined" else 0.42)
		D.scorch(e, 0.5 if c.state != "ruined" else 0.42)
	D.settle(c, e, gone)


## Where the rock hangs over: posts, a hide across the mouth, the chest and the sacks behind it.
static func _hollow(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, way: Array[Vector3], side: float, lived: bool, raided: bool) -> void:
	# Under the path's upper half, where there is rock enough over a man's head.
	var x := side * 1.6
	var roof := D.along(way, x, -7.6).y
	var hv := clampf(roof - 0.7, 1.9, 2.4)
	var w := 1.5
	for q in 52:
		var z := -2.4 - float(q) * 0.125
		var t := clampf(float(q - 18) / 34.0, 0.0, 1.0)
		var half := w * (1.0 - 0.15 * absf(sin(t * 5.0))) * (1.25 if t > 0.45 else 1.0)
		for s in range(-int(half * 8.0), int(half * 8.0) + 1):
			var u := absf(float(s)) / (half * 8.0)
			c.clear(c.vi(x) + s, c.gy, c.vk(z), c.vi(x) + s, c.gy + int(hv * 8.0 * sqrt(1.0 - pow(u, 3.0) * 0.8)), c.vk(z))
	var f := D.Frame.new(c, Vector3(x, 0.0, -6.3))
	for s2: float in [-1.0, 1.0]:
		f.bar("timber", Vector3(s2 * 1.35, 0.0, 0.0), Vector3(s2 * 1.35, hv, 0.0), 0.22)
	f.bar("timber", Vector3(-1.5, hv - 0.05, 0.0), Vector3(1.5, hv - 0.05, 0.0), 0.24)
	if not raided:
		D.rag(e, "hide", f.w(Vector3(-1.35, hv - 0.1, 0.12)), f.w(Vector3(-0.8, hv - 0.1, 0.12)), hv - 0.3, 0.25)
	var b := D.Frame.new(c, Vector3(x, 0.0, -8.2))
	D.chest(b, Vector3(0.0, 0.0, -0.2), raided)
	if raided:
		b.boards("plank", Vector3(-1.3, 0.0, 0.5), Vector3(-0.6, 0.12, 1.2), 0, 0.25, 0.3)
	else:
		for q2 in 3:
			b.box("canvas", Vector3(-1.45 + 0.1 * float(q2), 0.35 * float(q2), 0.0), Vector3(-0.85 + 0.1 * float(q2), 0.35 * float(q2 + 1), 0.55))
		D.barrel(b, Vector3(1.15, 0.0, 0.35))
	if lived:
		D.lantern(c, Vector3(x + 1.0, hv - 0.25, -6.9), true, 5.0, 0.9)
	c.hook("act:raid", Vector3(x, 0.0, -5.2), PI)
	for q3: Vector3 in [Vector3(0.0, 0.0, 11.4), Vector3(0.0, 0.0, 7.6), Vector3(side * 0.4, 0.0, 3.0), Vector3(x, 0.0, -2.6), Vector3(x, 0.0, -5.0)]:      # in by the gap, past the fire
		c.hook("way", q3, PI)
	c.hook("inside", Vector3(x, 0.0, -6.8), PI)
	c.take(x, -5.0, 1.8, 1.6)


## A deck of poles on the crag's crown, stakes round it, a roof of brush, the black rag on its pole and the horn.
static func _lookout(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, x: float, high: float, side: float, lived: bool, gone: float) -> void:
	var f := D.Frame.new(e, Vector3(x, high, -10.3))
	D.Frame.new(c, f.at).boards("plank", Vector3(-1.6, -0.125, -1.5), Vector3(1.6, 0.0, 1.2), 0, 0.4)
	for q in 7:
		var z := -1.5 + float(q) * 0.45
		for s: float in [-1.6, 1.6]:
			if s * side < 0.0 and z > -0.4:
				continue                          # the side the path comes from
			if c.r01() < gone * 0.35:
				continue
			f.bar("timber", Vector3(s, -0.6, z), Vector3(s * 1.08, c.rrange(0.95, 1.35), z), 0.17)
	for q2 in 9:
		var xx := -1.6 + float(q2) * 0.4
		f.bar("timber", Vector3(xx, -0.6, -1.55), Vector3(xx, c.rrange(0.95, 1.35), -1.7), 0.17)
	var how := c.rint(0, 2)
	for s2: Vector2 in [Vector2(-1.45, -1.35), Vector2(1.45, -1.35), Vector2(-1.45, 0.95), Vector2(1.45, 0.95)] if how == 0 else []:
		f.bar("timber", Vector3(s2.x, -0.6, s2.y), Vector3(s2.x, 2.35 + (0.0 if s2.y > 0.0 else -0.45), s2.y), 0.17)
	var r := f.sub(Vector3(0.0, 2.35, 0.0), Basis(Vector3.RIGHT, -0.19))
	for i in 9 if how == 0 else 0:
		for j in 7:
			if c.r01() > gone * 0.6:
				r.box("leaf" if (i * 3 + j) % 4 != 0 else "deadwood", Vector3(-1.8 + 0.4 * float(i), 0.0, -1.7 + 0.42 * float(j)), Vector3(-1.4 + 0.4 * float(i), 0.14 + 0.1 * c.r01(), -1.24 + 0.42 * float(j)))
	for z2: float in [-1.35, 0.95] if how == 0 else []:
		r.bar("timber", Vector3(-1.7, -0.05, z2), Vector3(1.7, -0.05, z2), 0.15)
	if how == 1:
		# A mast somebody dragged up here, with a basket at its head.
		f.bar("bark", Vector3(0.0, 0.0, -0.9), Vector3(0.2, 4.4, -1.0), 0.28)
		var nest := f.sub(Vector3(0.2, 3.4, -1.0))
		nest.box("plank", Vector3(-0.8, 0.0, -0.8), Vector3(0.8, 0.14, 0.8))
		for q3 in 8:
			var a3 := TAU * float(q3) / 8.0
			nest.bar("timber", Vector3(cos(a3) * 0.75, 0.0, sin(a3) * 0.75), Vector3(cos(a3) * 0.95, 0.9, sin(a3) * 0.95), 0.13)
	elif how == 2:
		# A dead tree that was there before them: three planks in its fork.
		D.snag(e, x - side * 0.3, high - 0.4, -11.2, 5.0, Vector3(side * 0.8, 0.0, 0.0))
		f.box("plank", Vector3(-0.9, 2.5, -1.7), Vector3(0.9, 2.64, -0.5))
		f.bar("rope", Vector3(0.6, 2.5, -0.5), Vector3(0.7, 0.0, 0.2), 0.12)
	# The rag: one sees it against the sky before one sees them.
	f.bar("timber", Vector3(side * 1.45, 0.0, -1.35), Vector3(side * 1.55, 5.0, -1.4), 0.16)
	D.role(c, "black", ["tar", "char"])
	var pole := f.w(Vector3(side * 1.55, 4.9, -1.4))
	D.sway(spec, "flag", pole, Vector3.UP, Vector2(2.2, 1.2), 0.5, 1.8, 0.4, 0.45, func(pc: PoiCanvas) -> void:
		D.role(pc, "black", ["tar", "char"])
		D.rag(pc, "black", Vector3.ZERO, Vector3(1.9, -0.1, 0.15), 1.3, 0.4 + gone * 0.3))
	f.bar("bone", Vector3(side * 1.0, 1.55, -1.3), Vector3(side * 0.5, 1.75, -1.3), 0.14)
	if lived and how == 0:
		D.lantern(e, f.w(Vector3(-side * 1.2, 2.1, 0.8)), true, 7.0, 1.0)
	c.hook("person:lookout", f.w(Vector3(0.1, 0.0, 0.2)))


## Where the land lies under the camp's floor the yard is a shelf of earth: whole under everything that stands on it. From its rim it
## goes down till it meets the land, no steeper than it must: along the whole front one voxel at a time, for there he walks up; elsewhere in
## ledges as high as a man's chest (every riser costs its whole length in triangles). The contract's own bank (`PoiBody._bank`)
## finds the ground taken. On level ground there is none of it.
static func _shelf(c: PoiCanvas, spec: Dictionary) -> void:
	if (spec.get("relief", PackedFloat32Array()) as PackedFloat32Array).is_empty():
		return
	const T := 4                                                  # what is asked of the land is asked by the half metre
	const LEDGE := 10
	var soil := c.shade("soil", 1)
	var out := Vector2(float(c.cx - PoiCanvas.BORDER), float(c.cz - PoiCanvas.BORDER)) * D.S
	var rim := c.half - Vector2(5.2, 5.2)                         # its corners are round: 4.4 m
	var way := maxf(minf(out.x - rim.x, out.y - rim.y) - 5.2, 2.0)       # so far it can run before the canvas ends
	var lay := c.sx * c.sz
	var was := c.vol.get_data()
	for kt in range(0, c.sz, T):
		for it in range(0, c.sx, T):
			var p := c.at_m(it + T / 2, c.gy, kt + T / 2)
			var l := PoiBody.land_at(spec, p.x, p.z)
			if l > -0.06:
				continue
			var g := c.gy + int(roundf(l * PoiCanvas.INV))
			# Its underside, which nobody sees, follows the land in steps of a metre: every contour of it costs what one of the top does.
			var lb := PoiBody.land_at(spec, (float(it / 8 * 8 + 4 - c.cx)) * D.S, (float(kt / 8 * 8 + 4 - c.cz)) * D.S)
			var under := maxi(c.gy + int(floorf(lb - 0.5)) * 8, 1)
			var turf := c.shade("ground", it / 32, kt / 32)
			var q := Vector2(absf(p.x), absf(p.z)) - rim
			var n8 := (VoxelVolume.value_noise(float(it / 8) / 5.0, float(kt / 8) / 5.0, c.seed_v + 17) - 0.5) * 1.6 * clampf((absf(p.x) - 2.0) / 3.0, 0.0, 1.0)
			var far := q.max(Vector2.ZERO).normalized() * (4.4 + way) + rim
			var fall := -PoiBody.land_at(spec, (minf(far.x, out.x) if q.x > 0.0 else absf(p.x)) * signf(p.x), (minf(far.y, out.y) if q.y > 0.0 else absf(p.z)) * signf(p.z))
			var lean := clampf(fall / way, 0.5, 0.92)
			var corner := q.x > 0.0 and q.y > 0.0
			for k in range(maxi(kt, PoiCanvas.BORDER), mini(kt + T, c.sz - PoiCanvas.BORDER)):
				for i in range(maxi(it, PoiCanvas.BORDER), mini(it + T, c.sx - PoiCanvas.BORDER)):
					var at := i + k * c.sx + (c.gy - 1) * lay
					if was[at] != 0:
						continue
					var y := c.gy - 1
					if was[at + lay] == 0:
						var e := q if corner else Vector2(absf(float(i - c.cx) + 0.5), absf(float(k - c.cz) + 0.5)) * D.S - rim
						var d := e.max(Vector2.ZERO).length() - 4.4 + n8
						if d > 0.0:
							var n := int(ceilf(d * lean * PoiCanvas.INV))
							y -= n if e.y >= e.x and p.z > 0.0 else (n + LEDGE - 1) / LEDGE * LEDGE
					if y < g or y < 2:
						continue
					c.vol.fill_column(i, k, mini(under, maxi(y - 8, 1)), y - 1, soil)
					c.vol.set_voxel(i, y, k, turf)


## Trodden earth, flush with the grass.
static func _ground(c: PoiCanvas, spec: Dictionary) -> void:
	for k in range(c.vk(-3.4), c.vk(13.6)):
		for i in range(c.vi(-6.0), c.vi(6.0)):
			var p := c.at_m(i, c.gy, k)
			var d := minf(Vector2(p.x / 5.6, (p.z - 1.0) / 4.4).length(), maxf(absf(p.x) / 1.5, absf(p.z - 9.0) / 4.4))
			if d + (VoxelVolume.value_noise(float(i) / 6.0, float(k) / 6.0, c.seed_v + 13) - 0.5) * 0.4 < 0.9 and c.vol.get_voxel(i, c.gy, k) == 0:
				c.vol.set_voxel(i, c.gy - 1, k, c.shade("path", i / 4, k / 4))


## The fire with its pot on three poles, logs to sit on, the leader's board.
static func _fire(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, lived: bool, raided: bool, gone: float) -> void:
	var fx := -side * 2.0
	var f := D.Frame.new(e, Vector3(fx, 0.0, 0.6))
	for q in 10:
		var a := float(q) * TAU / 10.0
		if raided and q % 3 == 0:
			continue
		f.box("stone", Vector3(cos(a) * 0.85 - 0.18, 0.0, sin(a) * 0.85 - 0.18), Vector3(cos(a) * 0.85 + 0.18, 0.28, sin(a) * 0.85 + 0.18))
	e.disc("ash", c.vi(fx), c.vk(0.6), 5.6, c.gy, c.gy, 1)
	if lived:
		for q2 in 5:
			var a2 := float(q2) * TAU / 5.0 + 0.3
			f.bar("bark", Vector3(cos(a2) * 0.6, 0.1, sin(a2) * 0.6), Vector3(-cos(a2) * 0.08, 0.42, -sin(a2) * 0.08), 0.15)
		e.fill("ember", c.vi(fx) - 2, c.gy + 1, c.vk(0.6) - 2, c.vi(fx) + 2, c.gy + 2, c.vk(0.6) + 2)
		D.glow(c, "ember", Vector3(fx, 0.9, 0.6), 2.2, 12.0)
		c.hook("smoke", Vector3(fx, 0.7, 0.6))
		c.flame(Vector3(fx, 0.4, 0.6), 1.2)
	else:
		f.bar("char", Vector3(-0.6, 0.12, 0.1), Vector3(0.5, 0.16, -0.2), 0.16)
	if not raided and gone < 0.8:
		for q3 in 3:
			var a3 := float(q3) * TAU / 3.0
			f.bar("timber", Vector3(cos(a3) * 1.15, 0.0, sin(a3) * 1.15), Vector3(-cos(a3) * 0.05, 2.0, -sin(a3) * 0.05), 0.13)
		f.bar(D.METAL, Vector3(0.0, 1.95, 0.0), Vector3(0.0, 1.2, 0.0), 0.12)
		e.disc(D.METAL, c.vi(fx), c.vk(0.6), 2.7, c.vy(0.72), c.vy(1.12), 1)
		e.disc("crop", c.vi(fx), c.vk(0.6), 1.7, c.vy(1.12), c.vy(1.12), 1)
	for s: Vector2 in [Vector2(-side * 2.1, 0.2), Vector2(0.0, -2.0), Vector2(0.0, 2.1)]:
		var l := D.Frame.new(c, Vector3(fx + s.x, 0.0, 0.6 + s.y), Basis(Vector3.UP, 0.0 if absf(s.x) > 1.0 else PI * 0.5))
		l.box("bark", Vector3(-0.2, 0.0, -0.85), Vector3(0.2, 0.42, 0.85))
	c.take(fx - side * 0.5, 0.6, 2.4, 2.6)
	# The leader's board: a door on two casks. Whoever pays, pays here.
	var t := D.Frame.new(c, Vector3(side * 4.4, 0.0, 3.4))
	D.barrel(t, Vector3(-0.6, 0.0, 0.0))
	D.barrel(t, Vector3(0.6, 0.0, 0.0))
	t.boards("door", Vector3(-1.05, 0.88, -0.5), Vector3(1.05, 1.0, 0.5), 2, 0.25, 0.0 if not raided else 0.5)
	if D.used(spec, "pay"):
		for q4 in 5:
			t.box(D.GILT, Vector3(-0.3 + 0.17 * float(q4), 1.0, 0.1 - 0.13 * float(q4 % 2)), Vector3(-0.18 + 0.17 * float(q4), 1.12 + 0.12 * float(q4 % 2), 0.24 - 0.13 * float(q4 % 2)))
		t.box("hide", Vector3(0.45, 1.0, -0.2), Vector3(0.8, 1.25, 0.1))
	elif lived:
		t.bar(D.METAL, Vector3(-0.4, 1.05, 0.0), Vector3(0.3, 1.05, 0.2), 0.12)
	c.hook("act:pay", t.w(Vector3(-side * 1.2, 0.0, 1.0)), PI)
	c.hook("person:leader", t.w(Vector3(0.0, 0.0, -0.9)))
	c.hook("person:outlaw", Vector3(fx - side * 1.35, 0.0, 2.2), 2.4)
	if lived:                                        # they sleep by the fire, their feet to the road
		c.hook("bed:outlaw", Vector3(side * 0.3, 0.0, 0.5), 0.12)
		c.hook("bed:leader", Vector3(side * 2.0, 0.0, 0.9), -0.2)
	c.take(side * 4.2, 3.4, 1.7, 1.7)


## Two to five shelters about the fire, no two alike.
static func _shelters(c: PoiCanvas, side: float, lived: bool, raided: bool, gone: float) -> void:
	var spots: Array[Vector3] = [Vector3(-side * 7.2, 0.6, side * 1.5), Vector3(side * 7.4, -0.8, -side * 1.5), Vector3(-side * 6.6, 5.4, side * 1.7), Vector3(side * 8.4, 5.4, -side * 1.8), Vector3(-side * 10.4, 4.2, side * 1.6)]
	var n := c.rint(2, 4)
	var first := c.rint(0, 1)
	for q in n:
		var s := spots[(q + first) % 5] if n < 5 else spots[q]
		var x := s.x + c.rrange(-1.3, 1.3)
		var z := s.y + c.rrange(-1.3, 1.3)
		var f := D.Frame.new(c, Vector3(x, 0.0, z), Basis(Vector3.UP, s.z + c.rrange(-0.25, 0.25)))
		var down := raided and q % 2 == 0 or not lived and c.r01() < gone * 0.7
		c.take(x, z, 2.1, 2.1)
		if down:
			# Cut down over whoever slept there.
			f.boards("canvas", Vector3(-1.5, 0.0, -1.1), Vector3(1.5, 0.12, 1.0), 0, 0.5)
			f.bar("timber", Vector3(-1.7, 0.2, 0.5), Vector3(1.6, 0.35, -0.6), 0.16)
			f.box("canvas", Vector3(-0.8, 0.1, -0.4), Vector3(0.3, 0.4, 0.4))
			continue
		match (q + c.seed_v) % 3:
			0:
				D.lean_to(f, 3.4, 2.2, 1.9, "canvas", gone * 0.45)
			1:
				D.lean_to(f, 3.0, 2.3, 1.75, "leaf", gone * 0.3)
			_:
				_tent(f, gone)


## A ridge tent of somebody's sail, its foot pegged, its front thrown back.
static func _tent(f: D.Frame, gone: float) -> void:
	var c := f.c
	var hv := 2.0
	var hw := 1.25
	var ln := 2.7
	var cloth := "cloth" if c.r01() < 0.4 else "canvas"
	for s: float in [-1.0, 1.0]:
		var sl := f.sub(Vector3(0.0, hv, 0.0), Basis(Vector3.BACK, -s * atan2(hv, hw)))
		for j in 7:
			for i in 5:
				if VoxelVolume.value_noise(float(i) + s * 5.0, float(j) * 0.7, c.seed_v + 3) < gone * 0.4:
					continue
				var a := Vector3(minf(s * 2.4 * float(i) / 5.0, s * 2.4 * float(i + 1) / 5.0), -0.05, -ln * 0.5 + ln * float(j) / 7.0)
				sl.box(cloth, a, a + Vector3(2.4 / 5.0, 0.1, ln / 7.0))
	for z: float in [-ln * 0.5, ln * 0.5]:
		f.bar("timber", Vector3(0.0, -0.2, z), Vector3(0.0, hv + 0.25, z), 0.15)
	f.bar("timber", Vector3(0.0, hv, -ln * 0.5 - 0.2), Vector3(0.0, hv, ln * 0.5 + 0.2), 0.14)
	f.box("straw", Vector3(-0.7, 0.0, -1.1), Vector3(0.1, 0.12, 0.7))
	f.box("hide", Vector3(-0.65, 0.12, -1.0), Vector3(0.05, 0.25, 0.1))


## What shuts the front: stakes that point at the road, stolen carts, or logs on end. The gap is at x = 0.
static func _front(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, how: int, side: float, gone: float, raided: bool) -> void:
	var broken := gone * (0.45 if not raided else 0.6)
	var gate := 1.9
	for s: float in [-1.0, 1.0]:
		var x := gate
		while x < 12.4:
			var z := 9.6 - pow(x / 13.0, 2.0) * 3.4
			if how == 1 and s == side and x < 7.0:
				if x < 2.6:
					_cart(D.Frame.new(e, Vector3(s * 4.6, 0.0, 9.1)), gone, raided)
					D.box(c, "plank", s * 4.6 - 1.7, 0.0, 8.4, s * 4.6 + 1.7, 0.875, 9.8)
				x += 0.45
				continue
			x += 0.5 if how != 2 else 0.29
			if c.r01() < broken:
				continue
			var f := D.Frame.new(c if how == 2 else e, Vector3(s * x, 0.0, z))
			if how == 2:
				var hv := c.rrange(2.0, 2.5)
				f.bar("bark", Vector3(0.0, -0.5, 0.0), Vector3(0.0, hv, 0.0), 0.27)
				f.bar("timber", Vector3(0.0, hv, 0.0), Vector3(0.0, hv + 0.25, 0.0), 0.12)
			else:
				# Crossed stakes, their points at a horse's chest.
				f.bar("timber", Vector3(0.0, -0.3, -0.7), Vector3(c.rrange(-0.1, 0.1), 1.45, 0.75), 0.16)
				if int(x * 3.0) % 3 == 0:
					f.bar("timber", Vector3(0.2, -0.3, 0.5), Vector3(0.2, 1.2, -0.6), 0.16)
		if how != 2:
			D.Frame.new(c, Vector3.ZERO).bar("bark", Vector3(s * gate, 0.62, 9.5), Vector3(s * 7.0, 0.62, 8.6), 0.16)
			D.Frame.new(c, Vector3.ZERO).bar("timber", Vector3(s * 7.0, 0.62, 8.6), Vector3(s * 12.2, 0.62, 6.5), 0.16)
		c.take(s * 7.8, 8.4, 6.0, 1.9)
	# The gate posts: skulls on them, and a beam with what they took from the last who came with soldiers.
	var g := D.Frame.new(e, Vector3(0.0, 0.0, 9.6))
	for s2: float in [-1.0, 1.0]:
		D.box(c, "bark", s2 * 1.65 - 0.14, -0.5, 9.46, s2 * 1.65 + 0.14, 3.3, 9.74)
		if c.gore != "off":
			g.box("bone", Vector3(s2 * 1.65 - 0.16, 3.3, -0.18), Vector3(s2 * 1.65 + 0.16, 3.65, 0.18))
			g.box("dark", Vector3(s2 * 1.65 - 0.1, 3.42, 0.16), Vector3(s2 * 1.65 - 0.03, 3.52, 0.22))
			g.box("dark", Vector3(s2 * 1.65 + 0.03, 3.42, 0.16), Vector3(s2 * 1.65 + 0.1, 3.52, 0.22))
	if not raided:
		g.bar("bark", Vector3(-2.0, 2.9, 0.0), Vector3(2.0, 3.05, 0.0), 0.2)
		D.sway(spec, "token", g.w(Vector3(0.0, 2.88, 0.1)), Vector3(1.0, 0.0, 0.0), Vector2(1.1, 0.7), 0.3, 1.1, 0.14, 0.6, func(pc: PoiCanvas) -> void:
			D.rag(pc, "cloth", Vector3(-0.7, 0.0, 0.0), Vector3(0.6, 0.0, 0.0), 0.75, 0.6))
		g.bar(D.METAL, Vector3(0.95, 2.95, 0.12), Vector3(0.95, 2.35, 0.12), 0.1)
		if c.gore == "full":
			g.box("flesh", Vector3(0.85, 2.15, 0.02), Vector3(1.05, 2.4, 0.22))
	else:
		g.bar("bark", Vector3(-1.8, 0.1, 0.8), Vector3(-0.9, 2.8, 0.1), 0.2)


## A stolen cart on its side axle, its load gone under the hollow.
static func _cart(f: D.Frame, gone: float, raided: bool) -> void:
	f.boards("plank", Vector3(-1.7, 0.75, -0.8), Vector3(1.7, 0.88, 0.8), 2, 0.27, gone * 0.15)
	for s: float in [-0.8, 0.8]:
		f.boards("plank", Vector3(-1.7, 0.88, s - 0.06), Vector3(1.7, 1.45, s + 0.06), 1, 0.28, gone * 0.3)
	for x: float in [-1.05, 1.05]:
		f.bar("timber", Vector3(x, 0.62, -1.0), Vector3(x, 0.62, 1.0), 0.18)
		for s2: float in [-1.0, 1.0]:
			wheel(f, Vector3(x, 0.6, s2 * 1.02), 0.62)
	f.bar("timber", Vector3(1.7, 0.75, -0.3), Vector3(3.2, 0.12, -0.3), 0.15)
	f.bar("timber", Vector3(1.7, 0.75, 0.3), Vector3(3.2, 0.12, 0.3), 0.15)
	if not raided:
		f.box("canvas", Vector3(-1.4, 0.88, -0.6), Vector3(0.6, 1.3, 0.6))


## A spoked wheel standing across local z.
static func wheel(f: D.Frame, p: Vector3, r: float, gone := 0.0) -> void:
	var prev := p + Vector3(r, 0.0, 0.0)
	for q in range(1, 13):
		var a := float(q) * TAU / 12.0
		var n := p + Vector3(cos(a) * r, sin(a) * r, 0.0)
		if gone <= 0.0 or f.c.r01() >= gone:
			f.bar("timber", prev, n, 0.13)
		prev = n
		if q % 2 == 0:
			f.bar("timber", p, n, 0.1)
	f.box(D.METAL, p - Vector3(0.12, 0.12, 0.12), p + Vector3(0.12, 0.12, 0.12))


## The rest of the yard: the cage, the horse line, a target, spears, and the boulder one watches them from.
static func _yard(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, side: float, lived: bool, raided: bool, gone: float) -> void:
	var f := D.Frame.new(e, Vector3.ZERO)
	# The boulder outside, just off the path.
	var bx := -side * 4.4
	c.blob("rubble", Vector3(c.vi(bx), float(c.gy) + 1.0, c.vk(11.9)), Vector3(9.0, 11.0, 6.0), 0.12)
	e.blob("leaf", Vector3(c.vi(bx - side * 1.5), float(c.gy) + 2.0, c.vk(11.9)), Vector3(7.0, 7.0, 6.0), 0.4, true)
	if D.used(spec, "scout"):
		for q in 6:
			D.box(c, "bone", bx + side * 1.2 + 0.2 * float(q), 0.0, 12.9, bx + side * 1.2 + 0.1 + 0.2 * float(q), 0.3, 13.03)
		D.patch(e, "straw", bx, 13.2, 0.7, 0.4)
	c.hook("act:scout", Vector3(bx + side * 2.0, 0.0, 12.9), PI)
	c.take(bx, 12.2, 2.4, 1.8)
	# The cage: ransom, or what is left of it.
	var g := D.Frame.new(e, Vector3(side * 4.7, 0.0, -2.6))
	if gone < 0.92:
		D.box(c, "plank", side * 4.7 - 0.85, 0.0, -3.45, side * 4.7 + 0.85, 0.34, -1.75)
		g.boards("plank", Vector3(-0.85, 0.2, -0.85), Vector3(0.85, 0.34, 0.85), 0, 0.28)
		g.boards("plank", Vector3(-0.9, 2.0, -0.9), Vector3(0.9, 2.14, 0.9), 0, 0.3)
		for q2 in 6:
			var u := -0.8 + 0.32 * float(q2)
			for s: float in [-0.8, 0.8]:
				g.bar("timber", Vector3(u, 0.0, s), Vector3(u, 2.05, s), 0.12)
				if s < 0.0 or not raided:
					g.bar("timber", Vector3(s, 0.0, u), Vector3(s, 2.05, u), 0.12)
		if not lived and not raided:
			var b := g.w(Vector3(0.0, 0.34, 0.0))
			D.fallen(e, b.x, b.z, 0.6, b.y)
		c.take(side * 4.7, -2.6, 1.3, 1.3)
	# The horse line.
	var hx := side * 10.6
	f.bar("timber", Vector3(hx, -0.4, 0.4), Vector3(hx, 1.35, 0.4), 0.18)
	f.bar("timber", Vector3(hx, -0.4, 3.4), Vector3(hx, 1.35, 3.4), 0.18)
	f.bar("timber" if raided else "rope", Vector3(hx, 1.15, 0.4), Vector3(hx, 1.05, 3.4), 0.12)
	f.box("straw", Vector3(hx + 0.3 * side - 0.5, 0.0, 1.2), Vector3(hx + 0.3 * side + 0.5, 0.45, 2.6))
	c.hook("beast:horse", Vector3(hx - side * 1.5, 0.0, 1.9), side * PI * 0.5)  # theme-lint: ok (the name of a hook of its row)
	c.take(hx - side * 1.0, 1.9, 1.9, 1.8)
	# Spears against a rail; loot not yet carted under the rock.
	var sx := -side * 4.6
	if c.is_free(sx, -3.4, 1.0, 0.5):
		f.bar("timber", Vector3(sx - 0.9, 0.0, -3.4), Vector3(sx - 0.9, 1.1, -3.4), 0.14)
		f.bar("timber", Vector3(sx + 0.9, 0.0, -3.4), Vector3(sx + 0.9, 1.1, -3.4), 0.14)
		f.bar("timber", Vector3(sx - 0.9, 1.05, -3.4), Vector3(sx + 0.9, 1.05, -3.4), 0.14)
		if not raided:
			for q3 in 4:
				var xx := sx - 0.7 + 0.45 * float(q3)
				f.bar("timber", Vector3(xx, 0.0, -2.95), Vector3(xx, 2.2, -3.55), 0.1)
				f.bar(D.METAL, Vector3(xx, 2.2, -3.55), Vector3(xx, 2.5, -3.62), 0.12)
		c.take(sx, -3.3, 1.2, 0.8)
	for q4 in 5:
		var px := c.rrange(-11.0, 11.0)
		var pz := c.rrange(-3.4, 7.0)
		if not c.is_free(px, pz, 0.6, 0.6):
			continue
		if raided and q4 % 2 == 0:
			f.boards("plank", Vector3(px - 0.4, 0.0, pz - 0.35), Vector3(px + 0.4, 0.12, pz + 0.35), 0, 0.25, 0.3)
		elif c.r01() < 0.5:
			D.crate(f, Vector3(px, 0.0, pz), c.rrange(0.5, 0.75))
		else:
			D.barrel(f, Vector3(px, 0.0, pz), c.r01() < 0.3)
		c.take(px, pz, 0.7, 0.7)
	if raided or not lived and c.state != "abandoned":
		for q5 in 3:
			var dx := c.rrange(-4.5, 4.5)
			var dz := c.rrange(3.8, 7.0)
			if absf(dx) > 1.3 and c.is_free(dx, dz, 0.6, 0.6):
				D.fallen(e, dx, dz, c.rrange(0.0, TAU))
				c.take(dx, dz, 1.0, 1.0)
	elif not lived:
		D.fallen(e, -side * 3.2, 6.6, 2.0)


static func parts(spec: Dictionary) -> Array:
	return D.parts_of(spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	D.part_draw(id, c, spec)
