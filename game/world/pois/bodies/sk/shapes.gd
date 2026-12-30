extends RefCounted
## What SK's bodies share (PLACE_BODIES.md): shapes over PoiCanvas in metres, and colours of the land's own that a style's roles
## do not have. Runs on a page's worker: every operator typed, posmod for whole numbers, nothing kept between calls.

const INV := PoiCanvas.INV
const Gem := preload("res://world/pois/bodies/poi_gem.gd")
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
	var ids := PackedInt32Array([c.shade(r, int(a.x * 8.0), int(a.y * 8.0), int(a.z * 8.0))])      # one shade a length: bark in bands, and few faces
	var p := at(c, a.x, a.y, a.z)
	var q := at(c, b.x, b.y, b.z)
	c.vol.fill_taper(p, q, maxf(ra * INV, 0.6), maxf(rb * INV, 0.6), ids, c.seed_v, false)
	Gem.bough(c, r, ids, p, q, maxf(ra * INV, 0.6), maxf(rb * INV, 0.6))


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


## First in every draw: the canvas knows whose it is (its land, its side), and has tables of its own.
static func begin(c: PoiCanvas, spec: Dictionary) -> void:
	c.roles = c.roles.duplicate()
	c.style = c.style.duplicate()
	c.style["sk_own"] = true
	c.style["sk_spec"] = spec
	c.seed_v = key(spec)


## The seed all of SK's draws go by. Seeds that lie side by side give the kit's hash numbers that lie side by side as well (two of
## twenty came out alike to nine tenths): stirred first, they do not.
static func key(spec: Dictionary) -> int:
	return hash("%s %d" % [spec["kind"], int(spec["seed"])]) & 0xFFFFFF


## Every other one is its own mirror image: which side the seat lies, which way the stair winds. Asked by whoever reads x off the seed.
static func side(spec: Dictionary) -> float:
	return -1.0 if VoxelVolume.hash3(key(spec), 9, 977) < 0.5 else 1.0


## Last in every draw: turns what was drawn over, where this one is a mirror image, its hooks and lamps with it.
static func finish(c: PoiCanvas, spec: Dictionary) -> void:
	if side(spec) > 0.0:
		return
	var data := c.vol.get_data()
	var out := PackedByteArray()
	out.resize(data.size())
	var rows := c.sy * c.sz
	var none := PackedByteArray()
	none.resize(c.sx)
	var made: Array[PackedByteArray] = []
	made.resize(rows)
	for r in rows:
		var row := data.slice(r * c.sx, (r + 1) * c.sx)
		if row != none:
			row.reverse()                                          # column i goes to 2 cx - i: one further than plain reversal
			row.insert(0, 0)
			row.resize(c.sx)
		made[r] = row
	var whole := PackedByteArray()
	for r in rows:
		whole.append_array(made[r])
	c.vol.set_data(whole)
	Gem.turned(c)
	for h: Dictionary in c.hooks:
		h["pos"] = (h["pos"] as Vector3) * Vector3(-1, 1, 1)
		h["yaw"] = -float(h.get("yaw", 0.0))
	for l: Dictionary in c.lights:
		l["pos"] = (l["pos"] as Vector3) * Vector3(-1, 1, 1)


## The land's height over the floor at (x, z) as it is drawn, before it is turned over.
static func land(spec: Dictionary, x: float, z: float) -> float:
	return PoiBody.land_at(spec, x * side(spec), z)


## What the place does to the land's own ground: worn, scorched or grown over in patches, thick in its middle, fraying out to
## nothing. It lies level with the turf, never on it. Only where the land falls away under the body is there a floor.
static func ground(c: PoiCanvas, a: String, b: String, x: float, z: float, rx: float, rz: float, thick := 0.75) -> void:
	var spec: Dictionary = c.style.get("sk_spec", {})
	var ai := c.ids(a)
	var bi := c.ids(b)
	var ci := c.vi(x)
	var ck := c.vk(z)
	var wi := int(rx * INV)
	var wk := int(rz * INV)
	var falls := not (spec.get("relief", PackedFloat32Array()) as PackedFloat32Array).is_empty()
	for k in range(-wk, wk + 1):
		for i in range(-wi, wi + 1):
			var gi := ci + i
			var gk := ck + k
			if gi < 2 or gk < 2 or gi >= c.sx - 2 or gk >= c.sz - 2 or c.vol.get_voxel(gi, c.gy - 1, gk) != 0:
				continue
			var d := sqrt(pow(float(i) / float(wi), 2.0) + pow(float(k) / float(wk), 2.0))
			if d > 1.0:
				continue
			var n := VoxelVolume.value_noise(float(i >> 1) / 3.2 + 40.0, float(k >> 1) / 3.2 + 40.0, c.seed_v + 3) * 0.6 + VoxelVolume.value_noise(float(i >> 1) / 1.1 + 9.0, float(k >> 1) / 1.1 + 9.0, c.seed_v + 31) * 0.4
			var patch := n < thick * (1.0 - pow(d, 1.7))
			if not patch and not (falls and d < 0.86 and land(spec, float(gi - c.cx) / INV, float(gk - c.cz) / INV) < -0.12):
				continue
			var pick := bi if VoxelVolume.value_noise(float(i >> 1) / 3.5, float(k >> 1) / 3.5, c.seed_v + 17) > 0.58 else ai
			c.vol.set_voxel(gi, c.gy - 1, gk, pick[posmod(int(c.h(i >> 2, k >> 2, 5) * 97.0), pick.size())])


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
	var cells := PackedInt32Array()
	var shades := PackedInt32Array()                      # a face each
	for f in sides:
		shades.append(tone[posmod(f, tone.size())] if posmod(f + off, 3) == 0 else bright[posmod(f, bright.size())])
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
				var id := bright[posmod(face, bright.size())]                       # clear as ice, its colour in every third face
				if posmod(face + off, 3) == 0 and t < 1.0 - tip * 0.6:
					id = tone[posmod(face, tone.size())]
				c.fill_id(id, int(ce.x) + i, y, int(ce.z) + k, int(ce.x) + i, y, int(ce.z) + k)
				cells.append(Gem.cell(c, int(ce.x) + i, y, int(ce.z) + k))
	Gem.told(c, {"form": "prism", "a": a, "b": b, "rad": rad * INV, "tip": tip, "turn": turn, "ids": shades}, cells)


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
static func isle(c: PoiCanvas, x: float, y: float, z: float, rad: float, deep: float, narrow := 1.0) -> void:
	var o := at(c, x, y, z)
	var w := int(rad * INV * 1.2)
	var turf := c.ids("ground")
	var soil := c.ids("soil")
	var rock := c.ids("under")
	var vein := c.ids("vein")
	for k in range(-w, w + 1):
		for i in range(-w, w + 1):
			var ang := atan2(float(k), float(i))
			var edge := rad * INV * (1.0 + 0.10 * sin(ang * 2.0 + float(c.seed_v & 15)) + 0.07 * sin(ang * 5.0 + float((c.seed_v >> 4) & 15)))
			var d := sqrt(float(i * i) + pow(float(k) / narrow, 2.0)) / edge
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
	if land(spec, x, PoiBody.half_of(String(spec["kind"])).y - 0.2) < -0.2:
		c.clear(c.vi(x - 0.9), c.gy - 1, c.vk(z0) + 1, c.vi(x + 0.9), c.gy + 12, c.sz)                # nothing of the ground's skin hangs over them
		c.fill("path", c.vi(x - 0.75), c.gy - 1, c.vk(spot.y - 0.8), c.vi(x + 0.75), c.gy - 1, c.vk(z0))
	var to := PoiBody.half_of(String(spec["kind"])).y - 0.2
	var fall := -land(spec, x, to)
	if fall < 0.2:
		return
	var n := maxi(int(ceil((to - z0) * INV)), 1)                          # as PoiBody.steps, one voxel a step, on the side it is drawn
	for q in n + 1:
		var top := c.gy - 1 - int(roundf(fall * float(q) / float(n) * INV))
		c.fill("stone", c.vi(x - 0.7), maxi(top - 5, 1), c.vk(z0) + q, c.vi(x + 0.7), top, c.vk(z0) + q)


static func jar(c: PoiCanvas, r: String, x: float, z: float, high: float) -> void:
	var o := at(c, x, 0.0, z)
	var hv := maxi(int(high * INV), 3)
	for y in hv:
		var t := float(y) / float(hv - 1)
		c.disc(r, int(o.x), int(o.z), lerpf(1.0, 2.6, sin(PI * minf(t * 1.1 + 0.12, 1.0))) * high / 0.6, int(o.y) + y, int(o.y) + y, 1)
	c.fill("dark", int(o.x), int(o.y) + hv - 1, int(o.z), int(o.x), int(o.y) + hv - 1, int(o.z))


## The one thing this one has and another has not, that a man tells of afterwards. It stands where nothing else does and nobody
## has to walk. `of`: the kind's own choice of them.
static func oddity(c: PoiCanvas, of: Array, half: Vector2, clear_z := 0.0, mid := 0.0) -> void:
	var id := String(of[mini(int(VoxelVolume.hash3(c.seed_v, 21, 977) * float(of.size())), of.size() - 1)])
	for t in 60:
		var x := rrange_at(c, t, 0) * (half.x - 1.6)
		var z := rrange_at(c, t, 1) * (half.y - 1.6)
		if (z > clear_z and absf(x) < 5.0) or Vector2(x, z).length() < mid:
			continue
		var free := true
		for k in range(-9, 10, 2):
			for i in range(-9, 10, 2):
				var top := c.vol.get_column_top(c.vi(x) + i, c.vk(z) + k)
				free = free and top < c.gy
		if free:
			c.counts["oddity:" + id] = 1
			thing(c, id, x, z)
			return


static func rrange_at(c: PoiCanvas, t: int, axis: int) -> float:
	return VoxelVolume.hash3(c.seed_v, 100 + t, 900 + axis) * 2.0 - 1.0


static func thing(c: PoiCanvas, id: String, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y := c.gy
	match id:
		"door":                                               # a door in its frame, ajar, and nothing behind it
			for e: int in [-5, 5]:
				c.fill("timber", i + e, y, k, i + e, y + 17, k + 1)
			c.fill("timber", i - 5, y + 18, k, i + 5, y + 19, k + 1)
			for q in 7:
				c.fill("door", i - 4 + int(float(q) * 0.6), y, k + 1 + q, i - 4 + int(float(q) * 0.6), y + 16, k + 1 + q)
		"boat":                                               # a small boat, its bow in the air, no water near
			for q in range(-9, 10):
				var w := int(3.6 * (1.0 - pow(absf(float(q)) / 9.5, 2.2))) + 1
				var up := maxi(q, 0) / 2
				c.fill("plank", i - w, y + up + 1, k + q, i - w, y + up + 3, k + q)
				c.fill("plank", i + w, y + up + 1, k + q, i + w, y + up + 3, k + q)
				c.fill("timber", i - w, y + up, k + q, i + w, y + up, k + q)
			c.fill("stone", i - 1, y, k + 5, i + 1, y + 1, k + 7)
		"cage":                                               # a birdcage on a pole, its door open
			c.fill("timber", i, y, k, i, y + 13, k)
			c.disc(DULL, i, k, 3.2, y + 14, y + 14, 1)
			for q in 8:
				var a := TAU * float(q) / 8.0
				if q != 2:
					c.fill(DULL, i + roundi(cos(a) * 3.0), y + 15, k + roundi(sin(a) * 3.0), i + roundi(cos(a) * 3.0), y + 20, k + roundi(sin(a) * 3.0))
			c.cone(DULL, i, k, y + 21, 3, 3.2, 0.6)
		"chair":                                              # a high chair of stone, turned away
			c.fill("stone", i - 4, y, k - 3, i + 4, y + 3, k + 4)
			c.fill("stone", i - 4, y + 4, k + 3, i + 4, y + 14, k + 4)
			c.fill("stone2", i - 5, y + 4, k - 3, i - 4, y + 6, k + 4)
			c.fill("stone2", i + 4, y + 4, k - 3, i + 5, y + 6, k + 4)
			c.fill("cloth", i - 3, y + 4, k - 2, i + 3, y + 4, k + 2)
		"bell":                                               # a ship's bell on a post
			c.fill("timber", i, y, k, i + 1, y + 16, k + 1)
			c.fill("timber", i, y + 16, k, i + 6, y + 17, k + 1)
			for q in 4:
				c.disc(BRIGHT, i + 5, k, 1.0 + 0.5 * float(q), y + 14 - q, y + 14 - q, 1)
		"head":                                               # the head of a statue, up to its chin in the ground
			c.blob("stone", Vector3(i, y + 5, k), Vector3(5.5, 8.0, 6.0), 0.08)
			c.fill("stone", i - 1, y + 3, k + 5, i + 1, y + 7, k + 7)
			for e: int in [-3, 2]:
				c.fill("dark", i + e, y + 7, k + 5, i + e + 1, y + 8, k + 6)
			c.fill("dark", i - 2, y + 1, k + 6, i + 2, y + 1, k + 6)
			c.blob("moss", Vector3(i - 1, y + 12, k - 1), Vector3(4.0, 1.6, 4.2), 0.5)
		"table":                                              # a table laid for two, one cup overturned
			c.fill("plank", i - 6, y + 5, k - 4, i + 6, y + 5, k + 4)
			for e: int in [-5, 5]:
				for f: int in [-3, 3]:
					c.fill("timber", i + e, y, k + f, i + e, y + 4, k + f)
				c.fill("timber", i + e * 2 - signi(e), y, k - 1, i + e * 2 + signi(e), y + 3, k + 1)
				c.fill("bone", i + e - signi(e), y + 6, k, i + e - signi(e), y + 6, k + 1)
			c.fill("canvas", i - 2, y + 6, k - 4, i + 2, y + 6, k + 4)
			c.fill("lamp", i, y + 7, k, i, y + 8, k)
			c.light(c.at_m(i, y + 9, k), glow("lamp"), 0.8, 4.0)
		"dog":                                                # a dog of stone that waits
			c.fill("stone", i - 2, y, k - 3, i + 1, y + 5, k + 3)
			c.fill("stone", i - 2, y + 6, k + 1, i + 1, y + 9, k + 4)
			c.fill("stone", i - 1, y + 6, k + 5, i, y + 7, k + 6)
			for e: int in [-2, 1]:
				c.fill("stone2", i + e, y + 10, k + 1, i + e, y + 11, k + 2)
			c.fill("cloth", i - 2, y + 5, k + 4, i + 1, y + 5, k + 4)
		"ladder":                                             # a ladder that leans on nothing
			for q in 22:
				var z0 := k - q / 5
				c.fill("timber", i - 3, y + q, z0, i - 3, y + q + 1, z0)
				c.fill("timber", i + 3, y + q, z0, i + 3, y + q + 1, z0)
				if posmod(q, 3) == 1:
					c.fill("timber", i - 2, y + q, z0, i + 2, y + q, z0)
		_:                                                    # a wheel of a cart, stood on end, flowers through its spokes
			for q in 40:
				var a := TAU * float(q) / 40.0
				c.fill("timber", i + roundi(cos(a) * 6.0), y + 6 + roundi(sin(a) * 6.0), k, i + roundi(cos(a) * 6.0), y + 6 + roundi(sin(a) * 6.0), k + 1)
			c.fill("timber", i - 6, y + 6, k, i + 6, y + 6, k)
			c.fill("timber", i, y, k, i, y + 12, k)
			for e: int in [-3, 3]:
				c.fill("leaf", i + e, y, k + 1, i + e, y + 3, k + 1)
				c.fill("accent", i + e, y + 4, k + 1, i + e, y + 4, k + 1)
