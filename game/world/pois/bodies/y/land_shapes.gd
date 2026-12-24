extends RefCounted
## What the wild bodies of lane Y are cut from (docs/cloud/y/BODIES.md): weathered rock in any lie, turf and paint that follow the
## land, marks on a face, the small things people leave. Static, worker safe; every shade by role, light and dark told apart by eye.

const S := PoiCanvas.S
const METAL := "iron"                     # theme-lint: ok (a role of pois/_style.json)
const BRIGHT := "gold"                    # theme-lint: ok (a role of pois/_style.json)


## One of `n` by the seed: which of its layouts a body has.
static func pick(seed_v: int, a: int, n: int) -> int:
	return mini(int(VoxelVolume.hash3(int(VoxelVolume.hash3(seed_v, a, 29) * 999983.0), a, 7) * float(n)), n - 1)


## The shades of a role from dark to light.
static func tones(c: PoiCanvas, role: String) -> PackedInt32Array:
	var a: Array = []
	for v: int in c.ids(role):
		a.append(v)
	a.sort_custom(func(p: int, q: int) -> bool: return c.pal.color_of(p).get_luminance() < c.pal.color_of(q).get_luminance())
	return PackedInt32Array(a)


## A layer under the lowest ground there is: where rock that follows no slope begins.
static func low(c: PoiCanvas) -> int:
	var y := c.gy
	for k in range(3, c.sz - 3, 6):
		for i in range(3, c.sx - 3, 6):
			y = mini(y, c.stand[i + k * c.sx])
	return maxi(y - 4, 1)


static func tone(t: PackedInt32Array, u: float) -> int:
	return t[clampi(int(u * float(t.size())), 0, t.size() - 1)]


static func family(c: PoiCanvas) -> String:
	return String(c.traits.get("family", ""))


## Land where grass stands (not sand, not snow, not ash).
static func grassy(c: PoiCanvas) -> bool:
	return family(c) not in ["cold", "hot", "arid", "volcanic"]


## One rock: a box with worn edges, in any lie. `ctr`, `half` in voxels, `basis` its lie. o: {q: cell (1), taper: how much its top
## (local +Y) is narrower, slant: its top cut askew, rough: how eaten, dark: how much darker (0..1), salt}.
static func rock(c: PoiCanvas, tn: PackedInt32Array, ctr: Vector3, half: Vector3, basis: Basis, o := {}) -> void:
	var q := int(o.get("q", 1))
	var taper := float(o.get("taper", 0.0))
	var slant := float(o.get("slant", 0.0))
	var rough := float(o.get("rough", 0.35))
	var dark := float(o.get("dark", 0.0))
	var salt := int(o.get("salt", 0)) + c.seed_v
	var inv := basis.transposed()
	var e := Vector3(absf(basis.x.x) * half.x + absf(basis.y.x) * half.y + absf(basis.z.x) * half.z,
		absf(basis.x.y) * half.x + absf(basis.y.y) * half.y + absf(basis.z.y) * half.z,
		absf(basis.x.z) * half.x + absf(basis.y.z) * half.y + absf(basis.z.z) * half.z)
	var x0 := maxi(int(floor((ctr.x - e.x) / q)) * q, 2)
	var x1 := mini(int(ceil(ctr.x + e.x)), c.sx - 3)
	var y0 := maxi(int(floor((ctr.y - e.y) / q)) * q, 1)
	var y1 := mini(int(ceil(ctr.y + e.y)), c.sy - 3)
	var z0 := maxi(int(floor((ctr.z - e.z) / q)) * q, 2)
	var z1 := mini(int(ceil(ctr.z + e.z)), c.sz - 3)
	var nt := tn.size()
	var dl := inv.x * float(q)
	var hq := float(q) * 0.5
	var y := y0
	while y <= y1:
		var z := z0
		while z <= z1:
			var l := inv * Vector3(float(x0) + hq - ctr.x, float(y) + hq - ctr.y, float(z) + hq - ctr.z)
			var x := x0
			var from := -1
			var was := 0
			while x <= x1:
				var v := l.y / half.y
				var nar := 1.0 - taper * (v + 1.0) * 0.5
				var u := l.x / (half.x * nar)
				var w := l.z / (half.z * nar)
				var vv := v if v < 0.0 else v * (1.0 + slant * u)
				var s := u * u * u * u + vv * vv * vv * vv + w * w * w * w
				var id_v := 0
				if s < 1.0:
					id_v = was
					if s > 0.25:
						var n := VoxelVolume.value_noise(float(x) * 0.21 + float(y) * 0.13, float(z) * 0.21 - float(y) * 0.17, salt)
						if s > 1.0 - rough * n:
							id_v = 0
						else:
							var t := VoxelVolume.value_noise(float(x) * 0.11 + float(y) * 0.05, float(z) * 0.11 + float(y) * 0.09, salt + 9) * 0.8 + 0.12 + v * 0.16 - dark
							id_v = tn[clampi(int(t * nt), 0, nt - 1)]
					elif id_v == 0:
						id_v = tn[0]
				if id_v != was:
					if was != 0:
						c.vol.fill_box(Vector3i(from, y, z), Vector3i(x - 1, y + q - 1, z + q - 1), was)
					from = x
					was = id_v
				l += dl
				x += q
			if was != 0:
				c.vol.fill_box(Vector3i(from, y, z), Vector3i(mini(x - 1, c.sx - 3), y + q - 1, z + q - 1), was)
			z += q
		y += q


## How a stone stands: turned by `yaw`, leaning `lean` radians towards `to` (radians, 0 = +X).
static func lie(yaw: float, lean := 0.0, to := 0.0) -> Basis:
	return Basis(Vector3(-sin(to), 0.0, cos(to)), -lean) * Basis(Vector3.UP, yaw)


## A standing stone on the ground at (x, z) metres: `size` its width, height, thickness in metres. A third of a metre is in the earth.
static func menhir(c: PoiCanvas, tn: PackedInt32Array, x: float, z: float, size: Vector3, yaw: float, lean := 0.0, to := 0.0, o := {}) -> void:
	var g := float(c.ground_m(x, z)) - 3.0
	var b := lie(yaw, lean, to)
	var h := (size.y * 8.0 + 3.0) * 0.5
	var oo := {"taper": 0.3, "slant": 0.25, "salt": int(x * 31.0) + int(z * 57.0)}
	oo.merge(o, true)
	rock(c, tn, Vector3(float(c.cx) + x * 8.0, g, float(c.cz) + z * 8.0) + b.y * h, Vector3(size.x * 4.0, h, size.z * 4.0), b, oo)


# ------------------------------------------------------------------ the ground

## The top of the land in one column in one shade (flush: nothing to trip on).
static func ground_id(c: PoiCanvas, i: int, k: int, id_v: int) -> void:
	if i < 3 or k < 3 or i >= c.sx - 3 or k >= c.sz - 3:
		return
	var y := c.ground_at(i, k) - 1
	if c.vol.get_voxel(i, y + 1, k) == 0:
		c.vol.set_voxel(i, y, k, id_v)


## A worn patch round (x, z), ragged at its edge.
static func patch(c: PoiCanvas, tn: PackedInt32Array, x: float, z: float, rx: float, rz: float, full := 0.75) -> void:
	for k in range(c.vk(z - rz), c.vk(z + rz) + 1):
		for i in range(c.vi(x - rx), c.vi(x + rx) + 1):
			var u := (float(i - c.cx) * S - x) / rx
			var v := (float(k - c.cz) * S - z) / rz
			var d := sqrt(u * u + v * v)
			if d < full + (1.0 - full) * 2.0 * (VoxelVolume.value_noise(float(i) * 0.2, float(k) * 0.2, c.seed_v + 3) - 0.4):
				ground_id(c, i, k, tone(tn, VoxelVolume.value_noise(float(i) * 0.12, float(k) * 0.12, c.seed_v + 8)))


## A trodden way through points (metres), `wide` metres.
static func path(c: PoiCanvas, tn: PackedInt32Array, pts: Array, wide := 0.9) -> void:
	for s in pts.size() - 1:
		var a: Vector2 = pts[s]
		var b: Vector2 = pts[s + 1]
		var n := maxi(int(a.distance_to(b) / 0.4), 1)
		for t in n + 1:
			var p := a.lerp(b, float(t) / float(n))
			var r := wide * (0.42 + 0.22 * c.h(int(p.x * 9.0), int(p.y * 9.0), 4))
			patch(c, tn, p.x, p.y, r, r, 0.7)


## A tuft of what grows there: grass, or dry stalks where nothing does.
static func tuft(c: PoiCanvas, x: float, z: float, tall := 3) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var green := grassy(c)
	if not green and c.h(i, k, 71) < (0.85 if family(c) == "cold" else 0.6):
		return
	var tn := tones(c, "ground" if green else "straw")
	for q in 5:
		var a := i + int(c.h(i, k, q) * 4.0) - 2
		var b := k + int(c.h(k, i, q + 9) * 4.0) - 2
		var y := c.ground_at(a, b)
		if c.vol.get_voxel(a, y, b) == 0:
			c.vol.fill_column(a, b, y, y + int(c.h(a, b, 5) * float(tall)), tone(tn, 0.4 + 0.6 * c.h(a, b, 6)))


static func flower(c: PoiCanvas, x: float, z: float, role := "accent") -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y := c.ground_at(i, k)
	while c.vol.get_voxel(i, y, k) != 0 and y < c.sy - 6:
		y += 1
	c.fill("leaf", i, y, k, i, y + 1, k)
	c.fill(role, i, y + 2, k, i, y + 2, k)


# ------------------------------------------------------------------ marks on a face, things left

## Marks the first solid voxel met from (i, y, k) going by (di, dk): paint on a face. False when there is none within `reach`.
static func mark(c: PoiCanvas, id_v: int, i: int, y: int, k: int, di: int, dk: int, reach := 14) -> bool:
	for t in reach:
		if i < 2 or k < 2 or i >= c.sx - 2 or k >= c.sz - 2:
			return false
		if c.vol.get_voxel(i, y, k) != 0:
			c.vol.set_voxel(i, y, k, id_v)
			return true
		i += di
		k += dk
	return false


## A hand laid on a face, its fingers spread: larger than a man's, as old hands on stone are.
static func hand(c: PoiCanvas, id_v: int, i: int, y: int, k: int, di: int, dk: int) -> void:
	for p: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(2, 1), Vector2i(-2, 2), Vector2i(0, 2), Vector2i(1, 2),
			Vector2i(-1, 3), Vector2i(-1, 4), Vector2i(1, 3), Vector2i(1, 4), Vector2i(1, 5), Vector2i(3, 2), Vector2i(3, 3)]:
		mark(c, id_v, i + p.x * absi(dk), y + p.y, k + p.x * absi(di), di, dk)


## What a cut in the land's rock looks like: its own dark on dark rock, a weathered grey on pale.
static func cut_id(c: PoiCanvas, tn: PackedInt32Array) -> int:
	return c.ids("dark")[0] if c.pal.color_of(tn[0]).get_luminance() < 0.42 else tones(c, "deadwood")[0]


## A cut spiral of `r` voxels on a face.
static func spiral(c: PoiCanvas, id_v: int, i: int, y: int, k: int, di: int, dk: int, r := 6.0, turns := 2.2) -> void:
	var n := int(r * turns * 5.0)
	for t in n:
		var u := float(t) / float(n)
		var a := u * turns * TAU
		var p := Vector2(cos(a), sin(a)) * r * u
		var s := int(roundf(p.x))
		mark(c, id_v, i + s * absi(dk), y + int(roundf(p.y)), k + s * absi(di), di, dk)


const RUNES := ["101111101", "111100111", "010111010", "110101110", "100110101", "111010010", "101010101", "011110011"]     # 3 x 3, from the top


## A sign cut or chalked on a face, its lower left corner at y.
static func rune(c: PoiCanvas, id_v: int, i: int, y: int, k: int, di: int, dk: int, which: int, reach := 14) -> void:
	var g: String = RUNES[posmod(which, RUNES.size())]
	for q in 9:
		if g[q] == "1":
			mark(c, id_v, i + (q % 3) * absi(dk), y + 2 - q / 3, k + (q % 3) * absi(di), di, dk, reach)


## A small thing somebody left, on whatever is at (x, z).
static func gift(c: PoiCanvas, what: String, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y := top_at(c, i, k)
	match what:
		"candle", "candle_lit":
			c.fill("bone", i, y, k, i, y + int(c.h(i, k, 3) * 2.0), k)
			if what == "candle_lit":
				c.fill("lamp", i, y + 2, k, i, y + 2, k)
		"bowl":
			c.fill("timber", i - 1, y, k - 1, i + 1, y, k + 1)
			c.fill("crop", i, y + 1, k, i, y + 1, k)
			for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				c.fill("timber", i + q.x, y + 1, k + q.y, i + q.x, y + 1, k + q.y)
		"skull":                                                        # a ram's
			c.fill("bone", i - 1, y, k, i + 1, y + 2, k + 1)
			c.fill("bone", i, y, k + 2, i, y + 1, k + 3)
			for s: int in [-1, 1]:
				c.fill("dark", i + s, y + 1, k + 2, i + s, y + 1, k + 2)
				c.fill("bone", i + s * 2, y + 2, k, i + s * 3, y + 3, k)
				c.fill("bone", i + s * 4, y + 1, k, i + s * 4, y + 2, k + 1)
		"loaf":
			c.fill("crop", i - 1, y, k, i + 1, y, k + 1)
		"glints":
			for q in 4:
				var a := i + int(c.h(i, q, 1) * 5.0) - 2
				var b := k + int(c.h(k, q, 2) * 5.0) - 2
				c.fill(BRIGHT, a, top_at(c, a, b), b, a, top_at(c, a, b), b)
		"shoe":
			c.fill(METAL, i - 2, y, k - 1, i - 2, y, k + 2)
			c.fill(METAL, i + 2, y, k - 1, i + 2, y, k + 2)
			c.fill(METAL, i - 1, y, k - 2, i + 1, y, k - 2)
		"bird":                                                         # a child's carving on a stick
			c.fill("timber", i, y, k, i, y + 1, k)
			c.fill("plank", i - 1, y + 2, k, i + 2, y + 2, k)
			c.fill("plank", i + 2, y + 3, k, i + 2, y + 3, k)
			c.fill("accent", i - 2, y + 3, k, i - 2, y + 3, k)
		"doll":
			c.fill("straw", i, y, k, i, y + 3, k)
			c.fill("straw", i - 1, y + 2, k, i + 1, y + 2, k)
			c.fill("cloth", i, y + 1, k, i, y + 1, k)
		"jar":
			c.fill("wall", i, y, k, i + 1, y + 2, k + 1)
			c.fill("dark", i, y + 3, k, i, y + 3, k)
		"flowers":
			for q in 4:
				flower(c, x + (c.h(i, q, 5) - 0.5) * 0.7, z + (c.h(k, q, 6) - 0.5) * 0.7)


## The first free layer over the ground there, or over what stands on it (not over a crown or an arch above).
static func top_at(c: PoiCanvas, i: int, k: int) -> int:
	var y := c.ground_at(i, k)
	while y < c.sy - 6 and c.vol.get_voxel(i, y, k) != 0:
		y += 1
	return y


## Where somebody sat the night: a ring of small stones, ash, an ember yet; the ground pressed beside it.
static func sat_here(c: PoiCanvas, x: float, z: float) -> void:
	patch(c, tones(c, "ash"), x, z, 0.45, 0.45)
	for q in 7:
		var a := float(q) * TAU / 7.0
		var i := c.vi(x + cos(a) * 0.45)
		var k := c.vk(z + sin(a) * 0.45)
		c.fill("rubble", i, c.ground_at(i, k), k, i + 1, c.ground_at(i, k), k + 1)
	var y := c.ground_m(x, z)
	c.fill("char", c.vi(x) - 1, y, c.vk(z), c.vi(x) + 2, y, c.vk(z))
	c.fill("ember", c.vi(x), y, c.vk(z) + 1, c.vi(x), y, c.vk(z) + 1)
	c.lamp_light("ember", Vector3(x, float(y - c.gy) * S + 0.4, z), 0.8, 4.0)


## A hook on the ground at (x, z); with `out` it steps that way until a man has room there.
static func hook(c: PoiCanvas, id_s: String, x: float, z: float, yaw := 0.0, out := Vector2.ZERO) -> void:
	for t in 24:
		if out == Vector2.ZERO or room(c, x, z):
			break
		x += out.x * 0.125
		z += out.y * 0.125
	c.hook(id_s, Vector3(x, float(c.ground_m(x, z) - c.gy) * S, z), yaw)


static func room(c: PoiCanvas, x: float, z: float) -> bool:
	var i := c.vi(x)
	var k := c.vk(z)
	var y := c.ground_at(i, k)
	for a in range(-2, 3):
		for b in range(-2, 3):
			for t in range(1, 15):
				if c.vol.get_voxel(i + a, y + t, k + b) != 0:
					return false
	return true


## A small bow of cloth and rope round a post of the rock is a ring of marks: `n` columns wide at height y from the front and sides.
static func band(c: PoiCanvas, id_v: int, i: int, y: int, k: int, r: int) -> void:
	for t in range(-r, r + 1):
		mark(c, id_v, i + t, y, k + r, 0, -1, r)
		mark(c, id_v, i + t, y, k - r, 0, 1, r)
		mark(c, id_v, i + r, y, k + t, -1, 0, r)
		mark(c, id_v, i - r, y, k + t, 1, 0, r)


## Turf on whatever flat of the rock lies open to the sky from layer `from` up, thinning at its edges.
static func crown_turf(c: PoiCanvas, from: int, much := 0.5) -> void:
	var tn := tones(c, "ground")
	var q := 2
	for k in range(4, c.sz - 5, q):
		for i in range(4, c.sx - 5, q):
			var t := c.vol.get_column_top(i, k)
			if t < from or VoxelVolume.value_noise(i * 0.06, k * 0.06, c.seed_v + 31) > much + 0.25 * VoxelVolume.value_noise(i * 0.3, k * 0.3, c.seed_v + 32):
				continue
			if absi(c.vol.get_column_top(i + 3, k) - t) > 3 or absi(c.vol.get_column_top(i - 3, k) - t) > 3 or absi(c.vol.get_column_top(i, k + 3) - t) > 3 or absi(c.vol.get_column_top(i, k - 3) - t) > 3:
				continue
			c.vol.fill_box(Vector3i(i, t, k), Vector3i(i + q - 1, t, k + q - 1), tone(tn, VoxelVolume.value_noise(i * 0.09, k * 0.09, c.seed_v + 33)))


## Snow on every flat of the rock from layer `from` up, one shade, blown off the edges here and there (a body that lays its own).
static func snow_lies(c: PoiCanvas, from: int) -> void:
	if family(c) != "cold":
		return
	var id_v := tones(c, "snow")[1]
	for k in range(4, c.sz - 5, 2):
		for i in range(4, c.sx - 5, 2):
			var t := c.vol.get_column_top(i, k)
			if t >= from and VoxelVolume.value_noise(i * 0.08, k * 0.08, c.seed_v + 35) > 0.22 and c.vol.get_voxel(i + 1, t, k + 1) != 0:
				c.vol.fill_box(Vector3i(i, t, k), Vector3i(i + 1, t, k + 1), id_v)


static func seat_marks(spec: Dictionary) -> Dictionary:
	return {"tended": PoiBody.marked(spec, "tended") or PoiBody.marked(spec, "laid"), "forsaken": String(spec["state"]) in ["abandoned", "ruined"]}
