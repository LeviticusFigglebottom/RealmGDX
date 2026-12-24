extends RefCounted
## What the graves, ruins and fields of the dead of lane DG are drawn with (docs/cloud/PLACE_BODIES.md): metre-wise
## strokes over PoiCanvas, land raised from a height rule (banks, mounds, cairns), and the things the dead leave.
## Every number is a draw of the canvas: the same spec gives the same voxels on any thread.
## Hooks are named by the card's own choices (respects, read, search, view, names, bury, drive); `dig` marks bare ground
## the player's spade can open (nothing is drawn there), `crows` and `beast` a creature's place, `inside` a room.

const GILT := "gold"            # theme-lint: ok (a palette role of PoiStyle, no coin)
const COLD := Color(0.6, 0.8, 1.0)   # theme-lint: ok (the light of the role "crystal", as poi_symbols has it)

static var _s: PoiSymbols = null
static var _lock := Mutex.new()


static func sym() -> PoiSymbols:
	_lock.lock()
	if not is_instance_valid(_s):
		_s = PoiSymbols.new()
	var out := _s
	_lock.unlock()
	return out


static func put(c: PoiCanvas, name: String, x: float, z: float, rot := 0, p := {}) -> void:
	sym().draw(name, c, x, z, rot, p)


## What a card or the world did here (spec.used: {robbed, tended, laid, looted, fresh, burnt, ...}).
static func used(spec: Dictionary, what: String) -> bool:
	return bool((spec.get("used", {}) as Dictionary).get(what, false))


static func lived(c: PoiCanvas) -> bool:
	return c.state in ["occupied", "intact"]


## A box in metres (upper ends exclusive); `how`: fill (one shade), bands (planks, logs), courses (masonry).
static func box(c: PoiCanvas, role: String, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, how := "fill") -> void:
	var i0 := c.vi(x0)
	var i1 := maxi(c.vi(x1) - 1, i0)
	var k0 := c.vk(z0)
	var k1 := maxi(c.vk(z1) - 1, k0)
	var a := c.vy(y0)
	var b := maxi(c.vy(y1) - 1, a)
	match how:
		"bands":
			c.bands(role, i0, a, k0, i1, b, k1, 2)
		"courses":
			c.courses(role, i0, a, k0, i1, b, k1)
		_:
			c.fill(role, i0, a, k0, i1, b, k1)


static func cut(c: PoiCanvas, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
	c.clear(c.vi(x0), c.vy(y0), c.vk(z0), maxi(c.vi(x1) - 1, c.vi(x0)), maxi(c.vy(y1) - 1, c.vy(y0)), maxi(c.vk(z1) - 1, c.vk(z0)))


## A beam between two points in metres, `t` voxels thick.
static func rod(c: PoiCanvas, role: String, a: Vector3, b: Vector3, t := 1) -> void:
	c.beam(role, Vector3(c.vi(a.x), c.vy(a.y), c.vk(a.z)), Vector3(c.vi(b.x), c.vy(b.y), c.vk(b.z)), t)


## The height (m) of whatever ground was raised under a point.
static func top_m(c: PoiCanvas, x: float, z: float) -> float:
	return float(c.ground_m(x, z) - c.gy) * PoiCanvas.S


# ------------------------------------------------------------------ land

## Land raised after a rule: `rule.call(x, z) -> float` gives the height in metres (0 or less: the ground itself).
## Only a skin is filled, a few voxels under the surface and down past the lowest neighbour, so that a bank costs its face
## and not its mass. `top` skins what is near flat, `side` what is steep, `under` lies beneath.
static func land(c: PoiCanvas, r: Rect2, rule: Callable, top := "ground", under := "soil", side := "", skin := 3) -> void:
	var i0 := clampi(c.vi(r.position.x), PoiCanvas.BORDER + 1, c.sx - PoiCanvas.BORDER - 2)
	var i1 := clampi(c.vi(r.end.x), PoiCanvas.BORDER + 1, c.sx - PoiCanvas.BORDER - 2)
	var k0 := clampi(c.vk(r.position.y), PoiCanvas.BORDER + 1, c.sz - PoiCanvas.BORDER - 2)
	var k1 := clampi(c.vk(r.end.y), PoiCanvas.BORDER + 1, c.sz - PoiCanvas.BORDER - 2)
	var w := i1 - i0 + 1
	var d := k1 - k0 + 1
	var hs := PackedInt32Array()
	hs.resize(w * d)
	var cap := c.sy - 4 - c.gy
	for q in d:
		var z := (float(k0 + q - c.cz) + 0.5) * PoiCanvas.S
		for p in w:
			hs[p + q * w] = clampi(int(roundf(float(rule.call((float(i0 + p - c.cx) + 0.5) * PoiCanvas.S, z)) * PoiCanvas.INV)), 0, cap)
	var tid := c.ids(top)
	var uid := c.ids(under)
	var sid := c.ids(side if side != "" else under)
	var nt := tid.size()
	var nu := uid.size()
	var ns := sid.size()
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	for q2 in d:
		for p2 in w:
			var at := p2 + q2 * w
			var t := hs[at]
			if t <= 0:
				continue
			var lo := t
			lo = mini(lo, hs[at - 1] if p2 > 0 else 0)
			lo = mini(lo, hs[at + 1] if p2 < w - 1 else 0)
			lo = mini(lo, hs[at - w] if q2 > 0 else 0)
			lo = mini(lo, hs[at + w] if q2 < d - 1 else 0)
			var i := i0 + p2
			var k := k0 + q2
			var col := i + k * c.sx
			var hh := (i * 73856093) ^ (k * 19349663) ^ (c.seed_v * 83492791)
			var steep := t - lo >= 3
			for y in range(maxi(mini(lo, t - skin), 0), t):
				var n := absi((hh ^ ((y / 2) * 50331653)) >> 7)
				var idv := uid[n % nu]
				if steep:
					# Laid stones: by course and by place along the face, not by column.
					var row := y / 2
					idv = sid[int(VoxelVolume.hash3((i + k + (row & 1) * 2) / 4, row, (i - k + (row & 1) * 2) / 4 + c.seed_v) * ns) % ns]
				elif y == t - 1:
					idv = tid[n % nt]
				data[col + (c.gy + y) * lay] = idv
			c.raise(i, k, c.gy + t)
	c.vol.set_data(data)


## Repaints the top of the raised land and lays one voxel on bare ground along a way worn by feet.
static func trail(c: PoiCanvas, pts: PackedVector2Array, wide: float, role := "path") -> void:
	for s in pts.size() - 1:
		var a := pts[s]
		var b := pts[s + 1]
		var n := maxi(int(a.distance_to(b) * 5.0), 1)
		for t in n + 1:
			var p := a.lerp(b, float(t) / float(n))
			var rr := wide * 0.5 * PoiCanvas.INV
			var ri := int(ceil(rr))
			for dk in range(-ri, ri + 1):
				for di in range(-ri, ri + 1):
					var i := c.vi(p.x) + di
					var k := c.vk(p.y) + dk
					if sqrt(float(di * di + dk * dk)) > rr * (0.75 + 0.5 * c.h(i / 2, k / 2, 61)):
						continue
					var g := c.ground_at(i, k)
					if g > c.gy and c.vol.get_voxel(i, g, k) == 0 and i > PoiCanvas.BORDER and k > PoiCanvas.BORDER and i < c.sx - 3 and k < c.sz - 3:
						c.fill(role, i, g - 1, k, i, g - 1, k)


## A flat stain on the ground (a voxel thick over bare ground, painted into raised land): mud, lime, ash.
static func patch(c: PoiCanvas, role: String, x: float, z: float, rx: float, rz: float, ragged := 0.5) -> void:
	for k in range(c.vk(z - rz), c.vk(z + rz) + 1):
		for i in range(c.vi(x - rx), c.vi(x + rx) + 1):
			var p := c.at_m(i, c.gy, k)
			var d := Vector2((p.x - x) / rx, (p.z - z) / rz).length()
			if d + (VoxelVolume.value_noise(float(i) / 6.0, float(k) / 6.0, c.seed_v + 13) - 0.5) * ragged < 0.95 - ragged * 0.15:
				var y := maxi(c.ground_at(i, k) - 1, c.gy)
				c.fill(role, i, y, k, i, y, k)


## Tufts of the land's own growth, one to three voxels high, where nothing stands.
static func tufts(c: PoiCanvas, x: float, z: float, r: float, n: int, role := "ground", hmax := 3) -> void:
	for _q in n:
		var a := c.rrange(0.0, TAU)
		var d := r * sqrt(c.r01())
		var i := c.vi(x + cos(a) * d)
		var k := c.vk(z + sin(a) * d)
		var y := c.ground_at(i, k)
		if y <= c.gy or c.vol.get_voxel(i, y, k) != 0:
			continue
		c.fill(role, i, y, k, i, y + c.rint(0, hmax - 1), k)


## One stone set or lying on whatever ground is there.
static func stone(c: PoiCanvas, x: float, z: float, r: float, hv: float, role := "stone") -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := float(c.ground_at(i, k))
	c.blob(role, Vector3(i, g + hv * 2.0, k), Vector3(r, hv * 0.62, r * c.rrange(0.75, 1.0)) * PoiCanvas.INV, 0.22)


# ------------------------------------------------------------------ the dead and what is theirs

## A skeleton stretched along Z (head to -Z) on whatever ground is there; with gore off a shrouded shape.
static func skeleton(c: PoiCanvas, x: float, z: float, y := -1.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
	if c.gore == "off":
		c.fill("canvas", i - 2, g, k - 6, i + 1, g, k + 6)
		c.fill("canvas", i - 1, g + 1, k - 6, i, g + 1, k + 3)
		return
	c.fill("bone", i - 1, g, k - 7, i, g + 1, k - 6)
	c.fill("dark", i - 1, g + 1, k - 5, i, g + 1, k - 5)
	c.fill("bone", i - 1, g, k - 4, i, g, k + 1)
	for s: int in [-4, -2, 0]:
		c.fill("bone", i - 2, g, k + s, i + 1, g, k + s)
	c.fill("bone", i - 3, g, k - 3, i - 3, g, k)
	c.fill("bone", i + 2, g, k - 3, i + 2, g, k + 1)
	c.fill("bone", i - 2, g, k + 2, i - 2, g, k + 7)
	c.fill("bone", i + 1, g, k + 2, i + 1, g, k + 7)


## A body wrapped for the grave, along X or Z.
static func shroud(c: PoiCanvas, x: float, z: float, along_x := false, y := -1.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
	for s in range(-7, 8):
		var w := 2 if absi(s) < 5 else 1
		var hh := 2 if s < 4 and s > -6 else 1
		var role := "rope" if s in [-4, 1, 5] else "canvas"
		if along_x:
			c.fill(role, i + s, g, k - w, i + s, g + hh, k + w - 1)
		else:
			c.fill(role, i - w, g, k + s, i + w - 1, g + hh, k + s)


## A pot, whole or broken.
static func pot(c: PoiCanvas, x: float, z: float, role := "rust", whole := true, y := -1.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
	if not whole:
		for q in 5:
			c.fill(role, i + c.rint(-3, 3), g, k + c.rint(-3, 3), i + c.rint(-3, 3), g, k + c.rint(-1, 1))
		return
	c.disc(role, i, k, 2.3, g, g + 3, 1)
	c.disc(role, i, k, 1.4, g + 4, g + 4, 1)
	c.disc("dark", i, k, 0.5, g + 4, g + 4, 1)


## Fresh flowers in a bunch.
static func posy(c: PoiCanvas, x: float, z: float, n := 6, y := -1.0) -> void:
	for q in n:
		var i := c.vi(x) + c.rint(-2, 2)
		var k := c.vk(z) + c.rint(-1, 1)
		var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
		c.fill("leaf", i, g, k, i, g, k)
		c.fill("accent", i, g + 1, k, i, g + 1, k)


## A candle or a lamp set down for the dead.
static func candle(c: PoiCanvas, x: float, z: float, y := -1.0) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.vy(y) if y >= 0.0 else c.ground_at(i, k)
	c.fill("bone", i, g, k, i, g + 1, k)
	c.fill("lamp", i, g + 2, k, i, g + 2, k)
	c.light(c.at_m(i, g + 4, k), Color(1.0, 0.76, 0.45), 0.7, 5.0)


## A crow or two on the highest thing near a point, with a hook for the live ones.
static func crows(c: PoiCanvas, x: float, z: float, n := 3, r := 2.5) -> void:
	put(c, "carrion", x, z, 0, {"n": n, "r": r})


## Rubble fallen in a tongue from `a` to `b` (metres), thinning out.
static func tongue(c: PoiCanvas, a: Vector2, b: Vector2, r: float, hv: float, n := 7) -> void:
	for q in n:
		var t := float(q) / float(maxi(n - 1, 1))
		var p := a.lerp(b, t)
		var s := 1.0 - t * 0.65
		c.blob("rubble", Vector3(c.vi(p.x) + c.rrange(-2.0, 2.0), float(c.gy) - 1.0, c.vk(p.y) + c.rrange(-2.0, 2.0)),
			Vector3(r * s, hv * s, r * s) * PoiCanvas.INV, 0.35)
	for q2 in n * 2:
		var p2 := a.lerp(b, c.rrange(0.0, 1.15)) + Vector2(c.rrange(-r, r), c.rrange(-r, r)) * 1.1
		var i := c.vi(p2.x)
		var k := c.vk(p2.y)
		var g := maxi(c.vol.get_column_top(i, k) + 1, c.gy)
		var w := c.rint(1, 3)
		c.fill("stone", i, maxi(g - 1, c.gy), k, i + w, g + c.rint(0, 1), k + c.rint(1, 2))


# ------------------------------------------------------------------ timber and stone

## A wall that turns about a centre and is broken by angle: `top.call(angle) -> int` gives its height in voxels over y0 at
## that angle. Stones by angle and course, as PoiCanvas.ring lays them.
static func broken_ring(c: PoiCanvas, ci: int, ck: int, ro: float, ri: float, y0: int, top: Callable, sides := 0, role := "stone") -> void:
	var ms: Dictionary = c.style.get("masonry", {})
	var ch := int(ms.get("course", 2))
	var bl := float(int(ms.get("block", 4)) + 3)
	var rr := int(ceil(ro))
	for dk in range(-rr, rr + 1):
		for di in range(-rr, rr + 1):
			var d := c._dist(di, dk, sides)
			if d > ro or d <= ri:
				continue
			var ang := atan2(float(dk), float(di))
			var t := int(top.call(ang))
			# The core of a broken wall stands a course higher than its faces here and there.
			t -= int(c.h(di / 3, dk / 3, 29) * 3.0) if d > ro - 2.0 or d < ri + 2.0 else 0
			var y := 0
			var row := 0
			while y < t:
				var blk := int(floor(((ang + PI) * ro) / bl + (0.5 if (row & 1) == 1 else 0.0)))
				c.fill_id(c.shade(role, blk, row, 3), ci + di, y0 + y, ck + dk, ci + di, y0 + mini(y + ch, t) - 1, ck + dk)
				y += ch
				row += 1


## A row of stakes driven along a line (metres), standing on whatever ground is there. `state_at.call(t) -> float`: 1 whole,
## under 0.15 gone, between: rotted off at that part of its height. `rail`: a withy line behind them.
static func stakes(c: PoiCanvas, pts: PackedVector2Array, hv: float, state_at: Callable, role := "timber", rail := true) -> void:
	var total := 0.0
	for s in pts.size() - 1:
		total += pts[s].distance_to(pts[s + 1])
	var run := 0.0
	var last := Vector2i(-99, -99)
	for s2 in pts.size() - 1:
		var a := pts[s2]
		var b := pts[s2 + 1]
		var ln := a.distance_to(b)
		var n := maxi(int(ln * 8.0), 1)
		for q in n:
			var p := a.lerp(b, float(q) / float(n))
			var at := (run + ln * float(q) / float(n)) / maxf(total, 0.01)
			var i := c.vi(p.x)
			var k := c.vk(p.y)
			if maxi(absi(i - last.x), absi(k - last.y)) < 3:
				continue
			last = Vector2i(i, k)
			var st := float(state_at.call(at))
			if st < 0.15:
				continue
			var g := c.ground_at(i, k)
			var t := int(hv * 8.0 * minf(st, 1.0)) + int(c.h(i, k, 3) * 3.0)
			var r2 := role if st > 0.97 else ("deadwood" if c.h(i, k, 6) < 0.75 else role)
			c.fill(r2, i, g - 2, k, i + 1, g + t - 2, k + 1)
			c.fill(r2, i, g + t - 1, k, i, g + t, k)
			if rail and st > 0.7 and q + 3 < n:
				var p2 := a.lerp(b, float(q + 3) / float(n))
				c.beam("rope", Vector3(i, g + int(hv * 4.5), k), Vector3(c.vi(p2.x), c.ground_at(c.vi(p2.x), c.vk(p2.y)) + int(hv * 4.5), c.vk(p2.y)), 1)
		run += ln


## A round house of the old kind: a wattle wall on a stone footing, a cone of thatch on rafters, a door towards `face` (rad).
## `keep` 2: roofed and lived in; 1: rafters bare or fallen in on one side; 0: the footing and the stumps of its posts.
static func roundhouse(c: PoiCanvas, x: float, z: float, r: float, face: float, keep: int) -> void:
	var ci := c.vi(x)
	var ck := c.vk(z)
	var g := c.ground_at(ci, ck)
	var rv := r * PoiCanvas.INV
	var wh := 12 if keep > 0 else 0
	var f := Vector2(cos(face), sin(face))
	c.ring("rubble", ci, ck, rv + 0.5, rv - 2.0, g, g + 2)
	if keep > 0:
		c.ring("wall", ci, ck, rv, rv - 1.5, g + 3, g + wh)
	c.disc("path", ci, ck, rv - 2.0, g - 1, g - 1, 1)
	var n := maxi(int(rv * 0.55), 8)
	for q in n:
		var a := face + (float(q) + 0.5) * TAU / float(n)
		var pi := ci + int(roundf(cos(a) * (rv - 1.0)))
		var pk := ck + int(roundf(sin(a) * (rv - 1.0)))
		c.fill("timber" if keep == 2 else "deadwood", pi, g, pk, pi + 1, g + (wh + 1 if keep > 0 else c.rint(2, 7)), pk + 1)
		if keep > 0:
			c.beam("timber" if keep == 2 else "deadwood", Vector3(pi, g + wh, pk), Vector3(ci, g + wh + int(rv), ck), 1)
	if keep > 0:
		var hv := int(rv) + 4
		for t in hv:
			var ro := (rv + 4.0) * (1.0 - float(t) / float(hv)) + 0.6
			var y := g + wh - 3 + t
			if keep == 2:
				c.ring("roof", ci, ck, ro, ro - 2.6, y, y)
			else:
				# Half the thatch has gone in; the rest sags on its rafters.
				for dk in range(-int(ro) - 1, int(ro) + 2):
					for di in range(-int(ro) - 1, int(ro) + 2):
						var d := sqrt(float(di * di + dk * dk))
						if d <= ro and d > ro - 2.0 and VoxelVolume.value_noise(float(di) / 9.0 + 50.0, float(dk) / 9.0 + float(t) / 12.0 + 50.0, c.seed_v + 7) < (0.46 if c.state != "ruined" else 0.3):
							c.fill("roof", ci + di, y, ck + dk, ci + di, y, ck + dk)
		if keep == 2:
			c.disc("dark", ci, ck, 1.0, g + wh - 3 + hv, g + wh - 3 + hv, 1)
	# The door: a clear way through wall and eave, two posts and a lintel under a little porch.
	var side := Vector2(-f.y, f.x)
	for s in range(int(rv) * 2 - 10, int(rv) * 2 + 18):
		for w in range(-9, 10):
			var p := Vector2(ci, ck) + f * float(s) * 0.5 + side * float(w) * 0.5
			c.clear(int(roundf(p.x)), g, int(roundf(p.y)), int(roundf(p.x)), g + 14, int(roundf(p.y)))
	if keep > 0:
		var tip := Vector2.ZERO
		for e: float in [-5.0, 5.0]:
			var p2 := Vector2(ci, ck) + f * (rv + 1.0) + side * e * 1.2
			c.fill("timber", int(roundf(p2.x)), g, int(roundf(p2.y)), int(roundf(p2.x)), g + 16, int(roundf(p2.y)))
			if e > 0.0:
				c.beam("timber", Vector3(tip.x, g + 15, tip.y), Vector3(p2.x, g + 15, p2.y), 1)
			tip = p2.round()
	c.take(x, z, r + 0.6, r + 0.6)
