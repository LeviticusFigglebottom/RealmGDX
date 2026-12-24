extends RefCounted
## What SK's bodies share (PLACE_BODIES.md): shapes over PoiCanvas in metres, and colours of the land's own that a style's roles
## do not have. Runs on a page's worker: every operator typed, posmod for whole numbers, nothing kept between calls.

const INV := PoiCanvas.INV
const GOLDEN := 2.399963
const SHADES := PoiSetpieceGrammar.DIR + "_sk_shades.json"
## The metals' roles, by their look.
const DULL := "iron"  # theme-lint: ok (a role's key in _style.json)
const BRIGHT := "gold"  # theme-lint: ok (a role's key in _style.json)
const YELLOW := "brass"  # theme-lint: ok (a role's key in _sk_shades.json)


static func glow(id: String) -> Color:
	return Color(String((PoiStyle._json(SHADES).get("lights", {}) as Dictionary).get(id, "white")))


## Metres of the place -> voxels of the canvas. y is over the ground.
static func at(c: PoiCanvas, x: float, y: float, z: float) -> Vector3:
	return Vector3(float(c.cx) + x * INV, float(c.gy) + y * INV, float(c.cz) + z * INV)


## Gives the canvas a role of its own: the first of `names` that the land, the shared or the style's palette knows, else the one
## _sk_shades.json has for it.
static func role(c: PoiCanvas, id: String, names: Array, lit := false) -> void:
	var land := PoiStyle.biome_json(String(c.style.get("biome", "")))
	var name := "sk_" + id
	var hx: Array = (PoiStyle._json(SHADES).get("groups", {}) as Dictionary).get(id, [])
	for n: Variant in names:
		var got := PoiStyle.group_hexes(String(n), land)
		if not got.is_empty():
			hx = got.slice(0, 3)
			name = String(n) + ("_lit" if lit else "")
			break
	c.pal.register_group(StringName(name), hx, 0.0, lit)
	if not c.style.has("sk_own"):                   # the style's table may be shared: ours is a copy
		c.roles = c.roles.duplicate()
		c.style = c.style.duplicate()
		c.style["sk_own"] = true
	c.roles[id] = StringName(name)
	c.pal.apply_to(c.vol)


## Which of its plans this one follows, noted for the studio and the test.
static func plan(c: PoiCanvas, plans: Array) -> int:
	var i := c.rint(0, plans.size() - 1)
	c.counts["plan:" + String(plans[i])] = 1
	return i


static func taper(c: PoiCanvas, r: String, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	c.vol.fill_taper(at(c, a.x, a.y, a.z), at(c, b.x, b.y, b.z), maxf(ra * INV, 0.6), maxf(rb * INV, 0.6), PackedInt32Array([c.shade(r, int(a.x * 8.0), int(a.y * 8.0), int(a.z * 8.0))]), c.seed_v, false)      # one shade a length: bark in bands, and few faces


static func blob(c: PoiCanvas, r: String, p: Vector3, rad: Vector3, rough := 0.3) -> void:
	var o := at(c, p.x, p.y, p.z)
	c.vol.fill_blob(o, rad * INV, PackedInt32Array([c.shade(r, int(o.x), int(o.y), int(o.z))]), rough, c.seed_v + int(o.x) * 3 + int(o.z), false)


## A box of metres: middle of its foot, its size.
static func box(c: PoiCanvas, r: String, foot: Vector3, size: Vector3) -> void:
	var a := at(c, foot.x - size.x * 0.5, foot.y, foot.z - size.z * 0.5)
	c.bands(r, roundi(a.x), roundi(a.y), roundi(a.z), roundi(a.x + size.x * INV) - 1, roundi(a.y + size.y * INV) - 1, roundi(a.z + size.z * INV) - 1, 2)


## A limb through points, thinner to its end.
static func limb(c: PoiCanvas, r: String, pts: PackedVector3Array, r0: float, r1: float) -> void:
	for i in pts.size() - 1:
		var n := float(pts.size() - 1)
		taper(c, r, pts[i], pts[i + 1], lerpf(r0, r1, float(i) / n), lerpf(r0, r1, float(i + 1) / n))


## The ground's skin in an oval, one voxel thick, its rim ragged; `b` runs through `a` in drifts.
static func ground(c: PoiCanvas, a: String, b: String, x: float, z: float, rx: float, rz: float, rag := 0.3) -> void:
	var ai := c.ids(a)
	var bi := c.ids(b)
	var ci := c.vi(x)
	var ck := c.vk(z)
	var wi := int(rx * INV)
	var wk := int(rz * INV)
	for k in range(-wk, wk + 1):
		for i in range(-wi, wi + 1):
			var d := sqrt(pow(float(i) / float(wi), 2.0) + pow(float(k) / float(wk), 2.0))
			if d < 0.88:                                              # a floor under all of it, where the land falls away
				c.fill_id(ai[0], ci + i, c.gy - 1, ck + k, ci + i, c.gy - 1, ck + k)
			if d > 1.0 - rag * VoxelVolume.value_noise(float(i) / 12.0 + 40.0, float(k) / 12.0 + 40.0, c.seed_v + 3):
				continue
			var gi := ci + i
			var gk := ck + k
			if gi < 2 or gk < 2 or gi >= c.sx - 2 or gk >= c.sz - 2 or c.vol.get_voxel(gi, c.gy, gk) != 0:
				continue
			var pick := bi if VoxelVolume.value_noise(float(i) / 7.0, float(k) / 7.0, c.seed_v + 17) > 0.58 else ai
			c.vol.set_voxel(gi, c.gy, gk, pick[posmod(int(c.h(i >> 2, k >> 2, 5) * 97.0), pick.size())])


## A crystal: a prism whose every face has its own shade, drawn to a slanting point. Feet and top in metres.
static func prism(c: PoiCanvas, r: String, foot: Vector3, top: Vector3, rad: float, sides := 6) -> void:
	var tone := c.ids(r)
	var a := at(c, foot.x, foot.y, foot.z)
	var b := at(c, top.x, top.y, top.z)
	var turn := c.r01() * TAU
	var tip := c.rrange(0.12, 0.20)
	var off := c.rint(0, 5)
	var step := TAU / float(sides)
	var bright := c.ids("pale") if c.roles.has("pale") else tone
	var y1 := int(b.y)
	for y in range(int(a.y), y1 + 1):
		var t := clampf((float(y) - a.y) / maxf(b.y - a.y, 1.0), 0.0, 1.0)
		var ce := a.lerp(b, t)
		var q := rad * INV * lerpf(1.0, 0.84, t) * clampf((1.0 - t) / tip, 0.0, 1.0)
		var w := ceili(q)
		for k in range(-w, w + 1):
			for i in range(-w, w + 1):
				var px := float(i) + floorf(ce.x) - ce.x + 0.5
				var pz := float(k) + floorf(ce.z) - ce.z + 0.5
				var ang := fposmod(atan2(pz, px) + turn, TAU)
				var face := int(ang / step)
				if sqrt(px * px + pz * pz) * cos(ang - (float(face) + 0.5) * step) > maxf(q, 0.55):
					continue
				var id := tone[posmod(face + off, tone.size())]
				if face == posmod(off, sides) or t > 1.0 - tip * 0.6:                 # one face takes the light, and the point
					id = bright[posmod(face, bright.size())]
				c.fill_id(id, int(ce.x) + i, y, int(ce.z) + k, int(ce.x) + i, y, int(ce.z) + k)


## A toadstool of any size: `pts` its stem; the cap domed, hollow below, with gills that glow where the land has such light.
static func toadstool(c: PoiCanvas, pts: PackedVector3Array, r0: float, r1: float, cap_r: float, cap_h: float, cap: String, gill: String, spots := true) -> void:
	limb(c, "stem", pts, r0, r1)
	var top := pts[pts.size() - 1]
	var o := at(c, top.x, top.y, top.z)
	var w := int(cap_r * INV)
	var hv := cap_h * INV
	var ci := c.ids(cap)
	var gi := c.ids(gill)
	var si := c.ids("spot")
	var ribs := maxi(int(cap_r * 4.0), 7)
	for k in range(-w - 1, w + 2):
		for i in range(-w - 1, w + 2):
			var ang := atan2(float(k), float(i))
			var edge := cap_r * INV * (1.0 + 0.05 * sin(ang * 3.0 + float(c.seed_v & 7)))
			var d := sqrt(float(i * i + k * k)) / maxf(edge, 1.0)
			if d > 1.0:
				continue
			var y1 := int(o.y + hv * (sqrt(1.0 - d * d * 0.98) - 0.10))
			if cap_r > 0.7:
				y1 -= posmod(y1, 2)                                      # a great one climbs in broad treads
			var y0 := int(o.y + hv * 0.17 * (1.0 - d) * minf(1.0, d * 4.0) - hv * 0.06 * d) * 2 - int(o.y) if cap_r > 1.8 else int(o.y)
			var x := int(o.x) + i
			var z := int(o.z) + k
			var n := VoxelVolume.value_noise(float(i >> 1) / 2.5, float(k >> 1) / 2.5, c.seed_v + 91)
			c.fill_id(ci[mini(int((1.0 - d) * 2.2 + n * 0.9), ci.size() - 1)], x, y0, z, x, y1, z)
			if spots and n > 0.72 and d < 0.93:
				c.fill_id(si[0], x, y1, z, x, y1, z)
			if cap_r > 1.8 and d < 0.96 and posmod(int((ang + PI) / TAU * float(ribs) * 2.0), 2) == 0:
				c.fill_id(gi[posmod(int((ang + PI) * 3.0), gi.size())], x, y0, z, x, y0, z)
			elif cap_r <= 1.8 and d < 0.86:                        # a small one shines whole from below
				c.fill_id(gi[0], x, y0, z, x, y0, z)


## A piece of torn-out land: turf on top at height `y` (metres), rock drawn to a ragged root under it.
static func isle(c: PoiCanvas, x: float, y: float, z: float, rad: float, deep: float) -> void:
	var o := at(c, x, y, z)
	var w := int(rad * INV * 1.2)
	var turf := c.ids("ground")
	var soil := c.ids("soil")
	var rock := c.ids("under")
	var vein := c.ids("vein")
	for k in range(-w, w + 1):
		for i in range(-w, w + 1):
			var ang := atan2(float(k), float(i))
			var edge := rad * INV * (1.0 + 0.09 * sin(ang * 2.0 + float(c.seed_v & 15)) + 0.06 * sin(ang * 5.0 + 1.0))
			var d := sqrt(float(i * i + k * k)) / edge
			if d > 1.0:
				continue
			var n := VoxelVolume.value_noise(float(i >> 2) / 1.6, float(k >> 2) / 1.6, c.seed_v + 23)
			var down := int(deep * INV * (1.0 - pow(d, 1.35)) * (0.62 + 0.62 * n) / 3.0) * 3 + 5
			var xi := int(o.x) + i
			var zi := int(o.z) + k
			var top := int(o.y) - 1
			c.fill_id(turf[posmod(int(c.h(i >> 2, k >> 2, 2) * 89.0), turf.size())], xi, top, zi, xi, top, zi)
			c.fill_id(soil[posmod(int(n * 9.0), soil.size())], xi, top - 3, zi, xi, top - 1, zi)
			var yy := top - 4
			while yy >= top - down:
				var band := posmod(int(floor((float(yy) + 2.0 * sin(ang * 3.0)) / 6.0)), rock.size())
				c.fill_id(vein[0] if n > 0.80 and VoxelVolume.value_noise(float(yy) / 3.0, float(i + k) / 4.0, c.seed_v + 61) > 0.62 else rock[band], xi, maxi(yy - 1, top - down), zi, xi, yy, zi)
				yy -= 2


## A chain fit to hold an isle: hollow links a metre long, each turned against the last and hooked into it. Metres.
static func chain(c: PoiCanvas, a: Vector3, b: Vector3, sag := 0.0) -> void:
	const LINK := 13.0
	const HALF := 3
	var p := at(c, a.x, a.y, a.z)
	var q := at(c, b.x, b.y, b.z)
	var n := maxi(int(p.distance_to(q) / (LINK - 2.0)), 1)
	for l in n:
		var flat := posmod(l, 2) == 0
		var steps := int(LINK) * 2
		for s in steps + 1:
			var u := float(s) / float(steps)
			var t := (float(l) + u * LINK / (LINK - 2.0)) / float(n)
			if t > 1.0:
				break
			var o := p.lerp(q, t) - Vector3(0, sag * INV * 4.0 * t * (1.0 - t), 0)
			var i := int(floor(o.x))
			var y := int(floor(o.y))
			var k := int(floor(o.z))
			var closed := s < 3 or s > steps - 3
			for e in range(-HALF, HALF + 1):
				if closed or absi(e) == HALF:
					var r := "rust" if posmod(l * 5 + e, 7) == 0 else DULL
					if flat:
						c.fill(r, i + e, y, k, i + e + 1, y + 1, k + 1)
					else:
						c.fill(r, i, y, k + e, i + 1, y + 1, k + e + 1)


## A flat stone or log to sit on, its top at 0.45 m, and the hook of his rest before it (towards +Z of `yaw`).
static func seat(c: PoiCanvas, r: String, x: float, z: float, yaw := 0.0) -> void:
	for s in 9:
		var p := Vector2(float(s - 4) * 0.125, 0.0).rotated(-yaw)
		blob(c, r, Vector3(x + p.x, 0.18, z + p.y), Vector3(0.24, 0.27, 0.26), 0.12)
	var f := Vector3(sin(yaw), 0, cos(yaw)) * 0.72
	c.hook("act:rest", Vector3(x, 0, z) + f, yaw)


static func chest(c: PoiCanvas, x: float, y: float, z: float, looted := false) -> void:
	var o := at(c, x, y, z)
	var i := int(o.x)
	var j := int(o.y)
	var k := int(o.z)
	c.bands("plank", i - 4, j, k - 3, i + 4, j + 4, k + 3, 1)
	for s: int in [-4, 0, 4]:
		c.fill(DULL, i + s, j, k - 3, i + s, j + 5, k + 3)
	if c.state in ["ruined", "abandoned"] or looted:           # emptied
		c.fill("dark", i - 3, j + 4, k - 2, i + 3, j + 5, k + 2)
		c.fill("plank", i - 4, j + 5, k - 4, i + 4, j + 9, k - 4)
	else:
		c.fill("plank", i - 4, j + 5, k - 3, i + 4, j + 5, k + 3)
		c.fill(BRIGHT, i, j + 3, k + 4, i, j + 4, k + 4)
	c.hook("chest", c.at_m(i, j, k))


## Something laid on the seat at (x, z): it lies on whatever is topmost there.
static func on_seat(c: PoiCanvas, r: String, x: float, z: float) -> void:
	for k in 2:
		for i in range(-2, 3):
			var xi := c.vi(x) + i
			var zk := c.vk(z) + k
			var top := c.vol.get_column_top(xi, zk)
			if top >= c.gy:
				c.fill(r, xi, top + 1, zk, xi, top + 1, zk)


## Where the ground falls away before it: steps from its floor at `z0` down to its front edge.
static func front(c: PoiCanvas, spec: Dictionary, x: float, z0: float) -> void:
	var spot := PoiBody.spot_of(String(spec["kind"]))
	if PoiBody.land_at(spec, x, PoiBody.half_of(String(spec["kind"])).y - 0.2) < -0.2:
		c.clear(c.vi(x - 0.9), c.gy - 1, c.vk(z0) + 1, c.vi(x + 0.9), c.gy + 12, c.sz)                # nothing of the ground's skin hangs over them
		c.fill("path", c.vi(x - 0.75), c.gy - 1, c.vk(spot.y - 0.8), c.vi(x + 0.75), c.gy - 1, c.vk(z0))
	PoiBody.steps(c, spec, Vector2(x, z0), Vector2(x, PoiBody.half_of(String(spec["kind"])).y - 0.2), 1.3)


static func jar(c: PoiCanvas, r: String, x: float, z: float, high: float) -> void:
	var o := at(c, x, 0.0, z)
	var hv := maxi(int(high * INV), 3)
	for y in hv:
		var t := float(y) / float(hv - 1)
		c.disc(r, int(o.x), int(o.z), lerpf(1.0, 2.6, sin(PI * minf(t * 1.1 + 0.12, 1.0))) * high / 0.6, int(o.y) + y, int(o.y) + y, 1)
	c.fill("dark", int(o.x), int(o.y) + hv - 1, int(o.z), int(o.x), int(o.y) + hv - 1, int(o.z))
