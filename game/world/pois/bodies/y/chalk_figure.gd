extends RefCounted
## The chalk hill figure: a great horse cut through the turf of a down, so that the white under it shows, seen across a whole
## country. Grass takes it back year by year; whoever scours it clean claims the downs, and sets his pole there.
##   plan    from the seed: the `old` one, a running line with a bird's mouth; the `proud` one, solid and square; a `rearing` one; a
##           `mare` in outline with her foal; which way it looks, how the down lies, how far the grass has it
##   card    ritual: at the lowest hoof (that stretch white and keen-edged, the sods heaped, a pennant set up); rest: on the turf bench
##   beasts  sheep on the crown of the down; what the scourers left: spade, broom, basket
##   snow    where the land itself is white the figure is cut down to the dark

const L := preload("res://world/pois/bodies/y/land_shapes.gd")
const TOE := 8.2
const CREST := -4.4
const WIDE := 0.86                       # metres of hill to a unit of the drawing

## The drawings, seen from the front: strokes [half width, x, y, x, y, ...], 24 wide and 6.4 high, looking to +x.
const HORSES := {
	"old": [
		[0.34, -11.4, 2.6, -9.6, 3.6, -7.0, 4.2, -4.0, 4.0, -1.0, 3.8, 2.0, 4.0, 4.6, 4.7, 6.6, 5.4], [0.24, -0.6, 3.3, 1.6, 3.2, 4.4, 3.9],
		[0.26, 6.6, 5.4, 8.4, 5.6, 9.8, 5.1, 10.9, 4.2], [0.18, 9.0, 4.9, 9.9, 4.0], [0.17, 7.2, 5.5, 6.9, 6.3], [0.17, 7.9, 5.6, 7.9, 6.3], [0.22, 8.05, 4.75, 8.1, 4.75],
		[0.27, 4.8, 4.5, 6.4, 3.2, 9.0, 3.0, 9.6, 1.7], [0.27, 3.0, 2.7, 4.2, 1.5, 7.0, 1.1, 7.4, 0.3],
		[0.29, -5.4, 3.8, -6.6, 2.4, -9.2, 1.8, -10.0, 0.7], [0.27, -3.2, 2.9, -3.7, 1.6, -5.8, 0.9, -6.2, 0.2]],
	"proud": [
		[1.15, -3.6, 3.5, 0.0, 3.4, 3.4, 3.6], [0.85, -3.8, 3.6, -3.5, 3.4], [0.75, 3.8, 3.9, 5.2, 4.9, 6.2, 5.6], [0.42, 6.2, 5.7, 7.6, 5.3, 8.7, 4.6], [0.16, 6.0, 6.0, 6.1, 6.5],
		[0.36, -4.3, 2.9, -4.9, 1.7, -4.6, 0.3], [0.34, -3.0, 2.6, -3.1, 1.4, -2.9, 0.3], [0.34, 3.0, 2.6, 3.1, 1.4, 2.9, 0.3], [0.36, 4.0, 2.9, 4.6, 1.8, 5.6, 1.2],
		[0.26, -4.6, 4.2, -6.0, 4.2, -6.7, 2.8, -6.6, 1.3]],
	"rearing": [
		[1.0, -2.8, 2.3, -0.6, 3.1, 1.6, 3.9], [0.62, 1.8, 4.2, 2.9, 5.2, 3.6, 5.8], [0.36, 3.6, 5.8, 4.9, 5.5, 5.9, 4.8], [0.15, 3.4, 6.1, 3.3, 6.6],
		[0.36, -3.2, 2.0, -4.6, 1.4, -3.9, 0.3], [0.34, -2.0, 1.7, -2.0, 0.9, -1.2, 0.2], [0.29, 2.2, 3.9, 4.6, 4.0, 5.6, 3.1], [0.29, 1.7, 3.2, 3.9, 2.8, 4.4, 1.8],
		[0.28, -3.6, 2.7, -5.6, 3.6, -7.6, 3.2, -8.8, 1.8], [0.2, 2.4, 5.4, 1.4, 5.6, 0.6, 5.3]],
	"mare": [
		[0.24, -6.0, 3.9, -4.0, 4.5, -1.0, 4.2, 1.4, 4.4, 3.2, 5.6, 4.6, 6.1, 6.6, 5.0, 6.2, 4.5, 4.6, 4.8, 3.6, 3.7, 3.4, 2.4], [0.2, 4.4, 6.1, 4.3, 6.6], [0.2, 4.95, 5.4, 5.0, 5.4],
		[0.24, 3.4, 2.4, 3.6, 0.4], [0.24, 2.4, 2.6, 2.3, 0.4], [0.24, 2.4, 2.6, -0.6, 2.3, -3.4, 2.7], [0.24, -3.4, 2.7, -3.6, 0.4], [0.24, -5.0, 2.6, -5.3, 0.4], [0.24, -6.0, 3.9, -5.6, 3.0, -5.0, 2.6],
		[0.22, -6.0, 3.9, -7.3, 3.4, -7.6, 1.6],
		[0.42, 7.0, 1.9, 8.6, 2.0], [0.3, 8.8, 2.1, 9.6, 2.8], [0.22, 9.6, 2.9, 10.4, 2.5], [0.17, 6.8, 1.6, 6.6, 0.4], [0.17, 7.4, 1.6, 7.5, 0.4], [0.17, 8.5, 1.7, 8.4, 0.4], [0.17, 9.0, 1.8, 9.3, 0.4], [0.14, 6.7, 2.1, 6.0, 1.6]],
}


static func plan(spec: Dictionary) -> Dictionary:
	var s := int(spec["seed"])
	var u := func(n: int) -> float: return VoxelVolume.hash3(s, n, 53)
	return {"form": ["old", "proud", "rearing", "mare"][L.pick(s, 10, 4)], "side": 1.0 if float(u.call(2)) < 0.5 else -1.0,
		"high": 6.4 + 1.1 * float(u.call(3)), "bow": 0.10 + 0.5 * float(u.call(4)), "tilt": float(u.call(5)) - 0.5, "u": float(u.call(6))}


## The down's height at (x, z) metres over its own foot, and in y how high that is of the whole there (0 foot .. 1 crown).
static func _down(p: Dictionary, x: float, z: float) -> Vector2:
	var crest := CREST + 0.9 * float(p["tilt"]) * x * 0.12
	var toe := TOE - float(p["bow"]) * (1.0 - pow(x / 15.0, 2.0)) * 1.2                          # its foot draws in, as downs do
	var t := clampf((toe - z) / (toe - crest), 0.0, 1.0)
	var f := t * 0.45 + (t * t * (3.0 - 2.0 * t)) * 0.55
	if z < crest:
		var b := clampf((z + 10.8) / (crest + 10.8), 0.0, 1.0)
		f = b * b * (3.0 - 2.0 * b)
	var off := x - 3.4 * float(p["tilt"])                                          # its crown lies to one side, a long back runs down the other
	var e := clampf((14.9 - absf(x)) / (9.6 if off * float(p["tilt"]) < 0.0 else 7.2), 0.0, 1.0)
	return Vector2(float(p["high"]) * f * (e * e * (3.0 - 2.0 * e)) * (1.0 + 0.10 * float(p["tilt"]) * x / 8.0), f)


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var p := plan(spec)
	var cold := L.family(c) == "cold"
	var ch := _chalk(c, cold)
	var gr := L.tones(c, "ground")
	var so := L.tones(c, "soil")
	var under: int = ch[0]
	var nx := (c.sx - 8) / 2
	var nz := (c.sz - 8) / 2
	var side: float = p["side"]
	var keen := PoiBody.did(spec, "ritual")
	var kept := PoiBody.marked(spec, "tended")
	var lost: float = 0.13 + 0.2 * float(spec["wear"]) + {"ruined": 0.3, "abandoned": 0.18}.get(String(spec["state"]), 0.0) as float
	var segs := _strokes(HORSES[p["form"]])
	# The ground of the down and what of it is cut, cell by cell.
	var top := PackedInt32Array()
	top.resize(nx * nz)
	var cut := PackedByteArray()
	cut.resize(nx * nz)
	var hoof := Vector3(0.0, 0.0, -INF)
	for b in nz:
		var z := float(4 + b * 2 + 1 - c.cz) * 0.125
		for a in nx:
			var x := float(4 + a * 2 + 1 - c.cx) * 0.125
			var hf := _down(p, x, z)
			var h := hf.x + 0.25 * (VoxelVolume.value_noise(x * 0.22, z * 0.22, c.seed_v) - 0.5) * minf(hf.x, 1.0)
			top[b * nx + a] = int(roundf(h * 8.0))
			if z > CREST and absf(x) < 12.5 and hf.y > 0.04 and hf.y < 0.97:
				var q := Vector2(x / WIDE * side, (hf.y - 0.12) / 0.76 * 6.4)
				if _on(segs, q):
					cut[b * nx + a] = 1
					if absf(x) < 5.0 and absf(x) > 0.6 and z - 0.25 * absf(x) > hoof.z - 0.25 * absf(hoof.x):
						hoof = Vector3(x, 0.0, z)
	for b in nz:
		for a in nx:
			var t := top[b * nx + a]
			if t <= 0:
				continue
			var i := 4 + a * 2
			var k := 4 + b * 2
			var x := float(i + 1 - c.cx) * 0.125
			var z := float(k + 1 - c.cz) * 0.125
			var land := c.stand[i + k * c.sx]
			var g := land + t                                                                     # its first free layer
			var id_v := L.tone(gr, 0.75 * VoxelVolume.value_noise(x * 0.35, z * 0.35, c.seed_v + 2) + 0.2)
			if cut[b * nx + a] == 1:
				var near := Vector2(x - hoof.x, z - hoof.z).length() < 3.4
				var over := VoxelVolume.value_noise(x * 1.1, z * 0.9, c.seed_v + 3)
				var clean: bool = (keen and near) or kept
				var gone: float = 0.0 if clean else (lost + 0.2 if near else lost)
				if over > gone:
					g -= 1
					id_v = ch[ch.size() - 1] if clean else L.tone(ch, 0.25 + 0.7 * VoxelVolume.value_noise(x * 0.5, z * 0.5, c.seed_v + 4))
			elif VoxelVolume.value_noise(x * 0.8, z * 0.45, c.seed_v + 5) > 0.86:                     # where sheep have broken the turf
				id_v = so[so.size() - 1] if not cold else gr[0]
			var from := maxi(land - 4, 1)
			if g - 4 >= from:
				c.vol.fill_box(Vector3i(i, from, k), Vector3i(i + 1, g - 4, k + 1), under)
			c.vol.fill_box(Vector3i(i, maxi(g - 3, 1), k), Vector3i(i + 1, g - 1, k + 1), id_v)
			for q in 4:
				c.stand[(i + (q & 1)) + (k + (q >> 1)) * c.sx] = g
	_things(c, spec, p, hoof, keen, kept, ch)


## White of the chalk country, wherever this is; in a white land the dark under it.
static func _chalk(c: PoiCanvas, cold: bool) -> PackedInt32Array:
	if cold:
		return L.tones(c, "soil")
	if not c.pal.groups.has(&"chalkrock"):
		c.pal.register_group(&"chalkrock", PoiStyle.group_hexes("chalkrock", PoiStyle.biome_json("chalk_downs")).slice(0, 3))
		c.pal.apply_to(c.vol)
	c.roles["chalk"] = &"chalkrock"
	return L.tones(c, "chalk")


static func _strokes(d: Array) -> Array:
	var out: Array = []
	for s: Array in d:
		for q in range(1, s.size() - 3, 2):
			out.append([Vector2(s[q], s[q + 1]), Vector2(s[q + 2], s[q + 3]), float(s[0])])
	return out


static func _on(segs: Array, q: Vector2) -> bool:
	for s: Array in segs:
		var a: Vector2 = s[0]
		var ab: Vector2 = s[1] - a
		var w: float = s[2] + 0.06
		var d := q - a - ab * clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if d.length_squared() < w * w:
			return true
	return false


static func _things(c: PoiCanvas, spec: Dictionary, p: Dictionary, hoof: Vector3, keen: bool, kept: bool, ch: PackedInt32Array) -> void:
	var side: float = p["side"]
	var m := L.seat_marks(spec)
	L.path(c, L.tones(c, "path"), [Vector2(0.2, 11.2), Vector2(0.0, 9.6), Vector2(hoof.x * 0.4, 8.4)], 0.9)
	# At the hoof: sods in a heap, what they are cut with, a pennant when it was done.
	var s := 1.0 if hoof.x >= 0.0 else -1.0
	var tx := hoof.x + s * 1.3
	var tz := hoof.z + 0.7
	var n := 4 + (9 if keen else 0)
	for q in n:
		var x := tx + 0.42 * float(q % 3)
		var z := tz + 0.34 * float((q / 3) % 2)
		var i := c.vi(x)
		var k := c.vk(z)
		var y := L.top_at(c, i, k)
		c.fill("soil", i - 1, y, k - 1, i + 1, y, k)
		c.fill("ground", i - 1, y + 1, k - 1, i + 1, y + 1, k)
	if not m["forsaken"]:
		var i := c.vi(tx + s * 1.6)
		var k := c.vk(tz)
		var y := c.ground_at(i, k)
		c.fill("timber", i, y, k, i, y + 8, k)                                     # a spade in the turf
		c.fill("timber", i - 1, y + 9, k, i + 1, y + 9, k)
		c.fill(L.METAL, i - 1, y, k, i + 1, y + 2, k)
		c.fill("timber", i + 5, y, k + 2, i + 5, y + 6, k + 2)                     # a broom on its head
		c.fill("straw", i + 4, y + 7, k + 1, i + 6, y + 10, k + 3)
		L.gift(c, "bowl", tx + s * 2.6, tz + 0.7)
	if keen:
		var i := c.vi(hoof.x - s * 1.1)
		var k := c.vk(hoof.z + 0.3)
		_pole(c, i, k, 22, "cloth", 1)
		var px := hoof.x
		for q in 9:                                                                 # his boots, down the white and home
			L.ground_id(c, c.vi(px + (0.2 if q % 2 == 0 else -0.2)), c.vk(hoof.z + 0.5 * float(q)), ch[0])
	# Up on the crown the poles of those who claimed it before, and an old mound with a ring of three stones.
	for q in 3:
		var x := (-1.0 + float(q)) * 2.2 + side * 2.0
		var i := c.vi(x)
		var k := c.vk(CREST - 1.0 + 0.6 * c.h(q, 61))
		if q < 1 + int(c.h(4, 62) * 3.0):
			_pole(c, i, k, 11 + int(c.h(q, 63) * 8.0), ["canvas", "accent", "cloth"][q], 0 if m["forsaken"] or q == 0 else 1)
	var tn := L.tones(c, "rubble")
	for q in 3:
		L.menhir(c, tn, -side * (4.6 + 0.9 * float(q)), CREST - 1.2 - 0.4 * float(q % 2), Vector3(0.6, 0.8 + 0.6 * c.h(q, 64), 0.4), c.h(q, 65), 0.2 * c.h(q, 66), q)
	# The bench of turf at its foot, laid up with flints.
	var bx := -side * 3.0
	var bz := 9.5
	for t in range(-8, 9):
		for d in range(-2, 3):
			var i := c.vi(bx) + t
			var k := c.vk(bz) + d
			var y := c.ground_at(i, k)
			c.vol.fill_column(i, k, y, y + 2, tn[int(c.h(t / 3, d, 67) * 2.0)])
			c.vol.set_voxel(i, y + 3, k, L.tones(c, "ground")[1])
	if PoiBody.did(spec, "rest"):
		L.sat_here(c, bx + side * 1.6, bz + 1.0)
	L.hook(c, "act:rest", bx, bz + 0.8, 0.0, Vector2(0.0, 1.0))
	var h := Vector2(hoof.x, hoof.z + 0.35)
	c.hook("act:ritual", Vector3(h.x, float(c.ground_m(h.x, h.y) - c.gy) * 0.125, h.y), PI)
	for q in 3:
		var x := side * (6.8 - 1.7 * float(q))
		var z := CREST - 0.4 - 1.1 * c.h(q, 68)
		c.hook("beast:sheep", Vector3(x, float(c.ground_m(x, z) - c.gy) * 0.125, z), c.h(q, 69) * TAU)
	for q in 26:
		var x := (c.h(q, 71) - 0.5) * 27.0
		var z := 10.6 - 20.0 * c.h(q, 72)
		var i := c.vi(x)
		var k := c.vk(z)
		if c.vol.get_voxel(i, c.ground_at(i, k) - 1, k) in ch or absf(x) < 1.2 and z > 6.0:
			continue
		L.tuft(c, x, z, 4)
		if q % 3 == 0:
			L.flower(c, x + 0.4, z + 0.2)


static func _pole(c: PoiCanvas, i: int, k: int, hv: int, role: String, rag: int) -> void:
	var y := c.ground_at(i, k)
	c.fill("timber", i, y, k, i, y + hv, k)
	if rag == 0:
		c.fill(role, i + 1, y + hv - 1, k, i + 1, y + hv, k)
		return
	for t in range(1, 8):                                                        # a pennant, cut to a point
		var w := maxi(2 - t / 3, 0)
		c.fill(role, i + t, y + hv - 3 - w + int(sin(float(t) * 0.9) * 1.2), k, i + t, y + hv - 3 + w + int(sin(float(t) * 0.9) * 1.2), k)
