class_name PoiCanvas
extends RefCounted
## The voxel canvas one place of interest is grown into (docs/cloud/l/POIS.md): an 1/8 m VoxelVolume round the
## place's centre, local axes (+Z faces the way in, the road or the water), with the drawing primitives the set-piece
## symbols use (boxes in courses, rings, discs, cones, blobs, beams) and the passes a state and a biome lay over a
## grown place: the ruin cut and its rubble, moss, drifted sand, snow on every top, and the floater sweep that keeps
## only what stands on the ground. Every draw reads a role (PoiStyle) and every chance a hash of the place's seed:
## the same spec gives the same voxels on any thread.

const S := 0.125                       # metres per voxel
const INV := 8.0
const METAL := "iron"                   # theme-lint: ok (PoiStyle roles by a neutral name, for the bodies)
const BRIGHT := "gold"                  # theme-lint: ok (the same)
const BORDER := 2                       # empty voxels kept round the canvas (the floater sweep needs no bounds checks)

var vol: VoxelVolume
var pal: VoxelPalette
var roles: Dictionary
var style: Dictionary
var traits: Dictionary
var sx := 0
var sy := 0
var sz := 0
var cx := 0
var cz := 0
var gy := 8                             # first voxel layer above the ground; below it is footing
var seed_v := 0
var state := "intact"
var gore := "low"
var half := Vector2.ZERO                # metres
var lights: Array = []                  # {pos (m, local), color, energy, range}
var flames: Array = []                  # {pos, size}
var hooks: Array = []                   # {kind, pos}
var plants: Array = []                  # {kind, at (m, local)}: the country's own trees and stones (PoiGreen.put), no voxels
var ribbons: Array = []                 # {pos, len, color, yaw}: cloth tied to their boughs
var structs: Array = []                 # {i0, k0, i1, k1, y0, y1, roofed, ruin (0..1 how much may go)}
var taken: Array = []                   # Rect2 (m, local) the scatter keeps clear of
var stand := PackedInt32Array()         # per column (i + k * sx): the first free layer of the ground there
var worn: Array = []                    # what feet and water made of its ground (bodies/worn_ground.gd): strokes, no voxels
var reeds: Array = []                   # ... and what grows along its shore, wherever that comes to lie
var counts := {}                        # what was drawn: symbol -> n
var removed_floaters := 0
var coursed := false                    # a round wall shows its courses, each its own shade (the bodies; the old set pieces keep their look)
var lived := false                      # somebody sleeps here: a window glows when the evening comes (the bodies; the old set pieces keep their look)
var _salt := 0


func _init(p_style: Dictionary, p_half: Vector2, height_m: float, footing_m: float, p_seed: int, p_state: String, p_gore: String) -> void:
	style = p_style
	pal = style["pal"]
	roles = style["roles"]
	traits = style.get("traits", {})
	half = p_half
	seed_v = p_seed
	state = p_state
	gore = p_gore
	gy = maxi(int(ceil(footing_m * INV)), 4)
	sx = int(ceil(half.x * 2.0 * INV)) + BORDER * 2 + 8
	sz = int(ceil(half.y * 2.0 * INV)) + BORDER * 2 + 8
	sy = gy + int(ceil(height_m * INV)) + 4
	cx = sx / 2
	cz = sz / 2
	vol = VoxelVolume.new()
	vol.create(Vector3i(sx, sy, sz))
	pal.apply_to(vol)
	stand.resize(sx * sz)
	stand.fill(gy)


# ------------------------------------------------------------------ coordinates and chance

func vi(x_m: float) -> int:
	return cx + int(roundf(x_m * INV))


func vk(z_m: float) -> int:
	return cz + int(roundf(z_m * INV))


func vy(y_m: float) -> int:
	return gy + int(roundf(y_m * INV))


func vn(m: float) -> int:
	return maxi(int(roundf(m * INV)), 1)


## Local metres of a voxel's centre.
func at_m(i: int, y: int, k: int) -> Vector3:
	return Vector3((float(i - cx) + 0.5) * S, float(y - gy) * S, (float(k - cz) + 0.5) * S)


func h(a: int, b: int = 0, c: int = 0) -> float:
	return VoxelVolume.hash3(seed_v * 31 + a, b * 17 + 5, c * 13 + 3)


## A fresh draw (each call another number): for the symbols' own little choices.
func r01() -> float:
	_salt += 1
	return VoxelVolume.hash3(seed_v, _salt * 7 + 11, 977)


func rrange(lo: float, hi: float) -> float:
	return lo + (hi - lo) * r01()


func rint(lo: int, hi: int) -> int:
	return clampi(lo + int(floor(r01() * float(hi - lo + 1))), lo, hi)


## What a recipe asked for and no palette has. It turns into plain stone, and until 25 December nobody was told (a cave of ice stood in
## grey stone with every test green): tests ask for none (PB17).
var lost := {}


func g(role: String) -> StringName:
	if not roles.has(role):
		lost[role] = "no such role"
	elif not pal.groups.has(roles[role]):
		lost[role] = "no shades of " + String(roles[role])      # (typed: worker code, op_lint)
	return roles.get(role, &"stone")


func ids(role: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for v: int in pal.groups.get(g(role), [1]):
		out.append(v)
	return out


func shade(role: String, a: int, b: int = 0, c: int = 0) -> int:
	var gl: Array = pal.groups.get(g(role), [1])
	return gl[mini(gl.size() - 1, int(VoxelVolume.hash3(a * 7 + seed_v, b * 13 + 1, c * 5 + 9) * gl.size()))]


func count(sym: String) -> void:
	counts[sym] = int(counts.get(sym, 0)) + 1


# ------------------------------------------------------------------ primitives (voxel coordinates, inclusive)

func _clip(i0: int, y0: int, k0: int, i1: int, y1: int, k1: int) -> Array:
	var a := Vector3i(maxi(mini(i0, i1), BORDER), maxi(mini(y0, y1), 0), maxi(mini(k0, k1), BORDER))
	var b := Vector3i(mini(maxi(i0, i1), sx - 1 - BORDER), mini(maxi(y0, y1), sy - 2), mini(maxi(k0, k1), sz - 1 - BORDER))
	if a.x > b.x or a.y > b.y or a.z > b.z:
		return []
	return [a, b]


func fill_id(id_v: int, i0: int, y0: int, k0: int, i1: int, y1: int, k1: int) -> void:
	var c := _clip(i0, y0, k0, i1, y1, k1)
	if not c.is_empty():
		vol.fill_box(c[0], c[1], id_v)


func clear(i0: int, y0: int, k0: int, i1: int, y1: int, k1: int) -> void:
	fill_id(0, i0, y0, k0, i1, y1, k1)


## A box in one shade.
func fill(role: String, i0: int, y0: int, k0: int, i1: int, y1: int, k1: int) -> void:
	fill_id(shade(role, i0, y0, k0), i0, y0, k0, i1, y1, k1)


## The glass of a window in its opening: leaded, dim by day, lit from dusk as the towns' own (voxel_glow.gdshader). Where nobody lives
## the opening stays dark.
func pane(i0: int, y0: int, k0: int, i1: int, y1: int, k1: int) -> void:
	if lived and pal.groups.has(&"pane"):
		counts["pane"] = int(counts.get("pane", 0)) + 1
		fill_id(int((pal.groups[&"pane"] as Array)[0]), i0, y0, k0, i1, y1, k1)


## A box in bands of `band` layers, each its own shade (planks, logs, turf).
func bands(role: String, i0: int, y0: int, k0: int, i1: int, y1: int, k1: int, band := 2) -> void:
	var y := mini(y0, y1)
	while y <= maxi(y0, y1):
		fill(role, i0, y, k0, i1, mini(y + band - 1, maxi(y0, y1)), k1)
		y += band


## A box laid in courses of stones (the culture's masonry: course height, block length), joints staggered.
func courses(role: String, i0: int, y0: int, k0: int, i1: int, y1: int, k1: int) -> void:
	var ms: Dictionary = style.get("masonry", {})
	var ch := int(ms.get("course", 2))
	var bl := int(ms.get("block", 4))
	var along_x := absi(i1 - i0) >= absi(k1 - k0)
	var a0 := mini(i0, i1) if along_x else mini(k0, k1)
	var a1 := maxi(i0, i1) if along_x else maxi(k0, k1)
	var y := mini(y0, y1)
	var row := 0
	while y <= maxi(y0, y1):
		var ye := mini(y + ch - 1, maxi(y0, y1))
		var a := a0 - ((row * 2 + 1) % bl if (row & 1) == 1 else 0)
		while a <= a1:
			var e := mini(a + bl - 1 + int(h(a, y, row) * 2.0), a1)
			var s := maxi(a, a0)
			if along_x:
				fill(role, s, y, k0, e, ye, k1)
			else:
				fill(role, i0, y, s, i1, ye, e)
			a = e + 1
		y = ye + 1
		row += 1


## A solid disc, rows of one shade per `band` layers.
func disc(role: String, ci: int, ck: int, r: float, y0: int, y1: int, band := 2) -> void:
	PoiRound.told(self, ci, ck, r, r, 0.0, y0, y1, 0)
	var ri := int(floor(r))
	var y := y0
	while y <= y1:
		var ye := mini(y + band - 1, y1)
		for dk in range(-ri, ri + 1):
			var w := int(floor(sqrt(maxf(r * r - float(dk * dk), 0.0))))
			fill(role, ci - w, y, ck + dk, ci + w, ye, ck + dk)
		y = ye + 1


## A ring wall (outer radius ro, inner ri voxels), stones by angle and course.
func ring(role: String, ci: int, ck: int, ro: float, ri_v: float, y0: int, y1: int, sides := 0) -> void:
	PoiRound.told(self, ci, ck, ro, ro, ri_v, y0, y1, sides)
	var ms: Dictionary = style.get("masonry", {})
	var ch := int(ms.get("course", 2))
	var rr := int(ceil(ro))
	var cols: Array = []
	for dk in range(-rr, rr + 1):
		for di in range(-rr, rr + 1):
			var d := _dist(di, dk, sides)
			if d <= ro and d > ri_v:
				cols.append(Vector2i(di, dk))
	var y := y0
	var row := 0
	while y <= y1:
		var ye := mini(y + ch - 1, y1)
		for c: Vector2i in cols:
			var ang := atan2(float(c.y), float(c.x))
			var bl := float(int(ms.get("block", 4)) + 3)
			var blk := int(floor(((ang + PI) * ro) / bl + (0.5 if (row & 1) == 1 else 0.0)))
			fill_id(shade(role, blk, row, 3) if not coursed or h(blk, row, 11) < 0.22 else shade(role, 7, row, 3), ci + c.x, y, ck + c.y, ci + c.x, ye, ck + c.y)
		y = ye + 1
		row += 1


## Distance of a column from a centre: round (sides 0), square (4) or octagon (8).
func _dist(di: int, dk: int, sides: int) -> float:
	var x := absf(float(di))
	var z := absf(float(dk))
	if sides == 4:
		return maxf(x, z)
	if sides == 8:
		return maxf(maxf(x, z), (x + z) * 0.7071)
	return sqrt(x * x + z * z)


## A cone or tapered drum, layer by layer (roofs, spires, mounds).
func cone(role: String, ci: int, ck: int, y0: int, hv: int, r0: float, r1: float, sides := 0) -> void:
	PoiRound.told(self, ci, ck, r0, r1, 0.0, y0, y0 + hv - 1, sides)
	for t in hv:
		var r := lerpf(r0, r1, float(t) / float(maxi(hv - 1, 1)))
		if r < 0.5:
			r = 0.5
		var ri := int(ceil(r))
		for dk in range(-ri, ri + 1):
			var run0 := 99999
			for di in range(-ri, ri + 1):
				if _dist(di, dk, sides) <= r:
					run0 = di
					break
			if run0 == 99999:
				continue
			fill(role, ci + run0, y0 + t, ck + dk, ci - run0, y0 + t, ck + dk)


func blob(role: String, c: Vector3, r: Vector3, rough := 0.3, only_air := false) -> void:
	if r.x <= 0.0 or r.y <= 0.0 or r.z <= 0.0:
		return
	vol.fill_blob(c, r, ids(role), rough, seed_v + int(c.x) * 3 + int(c.z), only_air)


func taper(role: String, a: Vector3, b: Vector3, ra: float, rb: float, only_air := false) -> void:
	vol.fill_taper(a, b, ra, rb, ids(role), seed_v, only_air)
	PoiGem.bough(self, role, ids(role), a, b, ra, rb)


## A straight beam of square section between two voxel points.
func beam(role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	var n := int(ceil(a.distance_to(b))) * 2 + 1
	var id_v := shade(role, int(a.x), int(a.y), int(a.z))
	for s in n + 1:
		var p := a.lerp(b, float(s) / float(n))
		var i := int(floor(p.x))
		var y := int(floor(p.y))
		var k := int(floor(p.z))
		fill_id(id_v, i, y, k, i + thick - 1, y + thick - 1, k + thick - 1)
	PoiGem.beam(self, role, id_v, a, b, thick)


## A post from `top` down to whatever solid is below (the ground at least): nothing hangs.
func post(role: String, i: int, k: int, top: int, thick := 2) -> void:
	var y := top
	while y > 1 and vol.get_voxel(i, y - 1, k) == 0:
		y -= 1
	fill(role, i, mini(y, gy - 2), k, i + thick - 1, top, k + thick - 1)


## Ground height (first free layer) under a column: the canvas ground, or a mound or outcrop drawn there.
func ground_at(i: int, k: int) -> int:
	if i < 0 or k < 0 or i >= sx or k >= sz:
		return gy
	return stand[i + k * sx]


## Records what rises above the ground at a column (mounds, outcrops, platforms) for whatever stands there later.
func raise(i: int, k: int, y: int) -> void:
	if i >= 0 and k >= 0 and i < sx and k < sz:
		stand[i + k * sx] = maxi(stand[i + k * sx], y)


## After a mound or outcrop: read the new ground over a rectangle from the volume.
func restand(i0: int, k0: int, i1: int, k1: int) -> void:
	for k in range(maxi(k0, 0), mini(k1, sz - 1) + 1):
		for i in range(maxi(i0, 0), mini(i1, sx - 1) + 1):
			var t := vol.get_column_top(i, k)
			if t >= gy:
				raise(i, k, t + 1)


## Ground under the middle of a footprint (metres, local): what a building stands on.
func ground_m(x: float, z: float) -> int:
	return ground_at(vi(x), vk(z))


func take(x: float, z: float, hx: float, hz: float) -> void:
	taken.append(Rect2(x - hx, z - hz, hx * 2.0, hz * 2.0))


func is_free(x: float, z: float, hx: float, hz: float) -> bool:
	var r := Rect2(x - hx, z - hz, hx * 2.0, hz * 2.0)
	if absf(x) + hx > half.x - 0.25 or absf(z) + hz > half.y - 0.25:
		return false
	for t: Rect2 in taken:
		if t.intersects(r):
			return false
	return true


## A structure the ruin cut and the drift pass may act on (voxel rect, base and top layer).
func add_struct(i0: int, k0: int, i1: int, k1: int, y0: int, y1: int, ruin := 1.0) -> void:
	structs.append({"i0": mini(i0, i1), "k0": mini(k0, k1), "i1": maxi(i0, i1), "k1": maxi(k0, k1), "y0": y0, "y1": y1, "ruin": ruin})


func light(p: Vector3, col: Color, energy := 1.4, rng := 7.0) -> void:
	lights.append({"pos": p, "color": col, "energy": energy, "range": rng})


## A light in the colour of a role that glows (lamp, ember, glow, crystal): the land's own palette says which, no colour in code.
func lamp_light(role: String, p: Vector3, energy := 1.4, rng := 7.0) -> void:
	light(p, pal.color_of(ids(role)[0]).lightened(0.25), energy, rng)


func flame(p: Vector3, size_v: float) -> void:
	flames.append({"pos": p, "size": size_v})


## `yaw`: which way somebody at it looks (0 = +Z, the front), radians.
func hook(kind: String, p: Vector3, yaw := 0.0) -> void:
	hooks.append({"kind": kind, "pos": p, "yaw": yaw})


# ------------------------------------------------------------------ passes

## The ruin cut: every structure loses its top along a jagged line (more on one side, as walls fall), the removed
## stone lies as rubble round its foot. `severity` 0..1.
func ruin_pass(severity: float) -> void:
	for st: Dictionary in structs:
		var y0: int = st["y0"]
		var y1: int = st["y1"]
		var hv := y1 - y0
		if hv < 4:
			continue
		var amount := severity * float(st["ruin"])
		if amount <= 0.0:
			continue
		var lean := Vector2(h(st["i0"], 41) - 0.5, h(st["k0"], 43) - 0.5).normalized()
		var i0: int = st["i0"]
		var k0: int = st["k0"]
		var i1: int = st["i1"]
		var k1: int = st["k1"]
		var wi := maxf(float(i1 - i0), 1.0)
		var wk := maxf(float(k1 - k0), 1.0)
		var lost := 0
		var k := k0
		while k <= k1:
			var i := i0
			while i <= i1:
				var u := (float(i - i0) / wi - 0.5) * lean.x + (float(k - k0) / wk - 0.5) * lean.y
				var n := VoxelVolume.value_noise(float(i) / 9.0, float(k) / 9.0, seed_v + 71) * 0.6 + h(i / 2, k / 2, 77) * 0.25
				var keep := clampf(1.0 - amount * (0.55 + u * 0.9 + n * 0.5), 0.08, 1.0)
				var cap := y0 + int(float(hv) * keep)
				if cap <= y1:
					lost += (y1 - cap)
					clear(i, cap, k, i + 1, y1 + 2, k + 1)
				i += 2
			k += 2
		# Rubble: heaps at the foot, more where more fell.
		var heaps := clampi(lost / 900 + 1, 1, 7)
		for q in heaps:
			var side := rint(0, 3)
			var t := r01()
			var pi: float = lerpf(float(i0), float(i1), t) if side < 2 else (float(i0) - 3.0 if side == 2 else float(i1) + 3.0)
			var pk: float = (float(k0) - 3.0 if side == 0 else float(k1) + 3.0) if side < 2 else lerpf(float(k0), float(k1), t)
			var rr := rrange(5.0, 9.0)
			blob("rubble", Vector3(pi, float(gy) - rr * 0.35, pk), Vector3(rr, rr * 0.7, rr * 0.8), 0.45, true)
			for s in rint(2, 4):
				var bi := pi + rrange(-8.0, 8.0)
				var bk := pk + rrange(-8.0, 8.0)
				blob("stone", Vector3(bi, float(gy) + 1.0, bk), Vector3(2.5, 2.0, 2.0), 0.2, true)


## Moss and weeds on what is up-facing (abandoned, ruined); `amount` 0..1 of the top voxels.
func moss_pass(amount: float) -> void:
	if amount <= 0.0:
		return
	var mid := ids("moss")
	for k in range(BORDER, sz - BORDER):
		for i in range(BORDER, sx - BORDER):
			var t := vol.get_column_top(i, k)
			if t < gy - 1 or t >= sy - 2:
				continue
			var top := vol.get_voxel(i, t, k)
			if top == 0 or pal.surface_of(top) != VoxelPalette.Surface.STONE and t < gy + 2:
				continue
			var n := VoxelVolume.value_noise(float(i) / 7.0, float(k) / 7.0, seed_v + 5)
			if n * 0.8 + h(i, k, 9) * 0.3 < 1.0 - amount * 0.75:
				continue
			vol.set_voxel(i, t + 1, k, mid[int(h(i, t, k) * mid.size()) % mid.size()])


## Snow lying on every top (cold lands): one voxel, two on wide flat tops.
func snow_pass(amount: float) -> void:
	if amount <= 0.0:
		return
	var sid := ids("snow")
	var hot := {}
	for r: String in ["ember", "lamp", "glow", "crystal", "water"]:
		for v: int in ids(r):
			hot[v] = true
	for k in range(BORDER, sz - BORDER):
		for i in range(BORDER, sx - BORDER):
			var t := vol.get_column_top(i, k)
			if t < gy or t >= sy - 3:
				continue
			if hot.has(vol.get_voxel(i, t, k)):
				continue
			if h(i / 3, k / 3, 19) > amount:                  # it lies and melts by the clod, not by the grain: a mesh of
				continue                                       # single voxels cost a wide roof fifty thousand triangles
			vol.set_voxel(i, t + 1, k, sid[int(h(i / 7, 3, k / 7) * sid.size()) % sid.size()])


## Sand (or ash) drifted against every structure: the dry lands half bury their ruins.
func drift_pass(amount: float) -> void:
	if amount < 0.2:
		return
	for st: Dictionary in structs:
		var y0: int = st["y0"]
		var hv := float(int(st["y1"]) - y0)
		if hv < 8.0:
			continue
		var dh := clampf(hv * 0.22 * amount, 2.0, 14.0)
		var i0: int = st["i0"]
		var k0: int = st["k0"]
		var i1: int = st["i1"]
		var k1: int = st["k1"]
		var n := int(float((i1 - i0) + (k1 - k0)) / 10.0) + 2
		for q in n:
			var side := q % 4
			var t := r01()
			var pi: float = lerpf(float(i0), float(i1), t) if side < 2 else (float(i0) if side == 2 else float(i1))
			var pk: float = (float(k0) if side == 0 else float(k1)) if side < 2 else lerpf(float(k0), float(k1), t)
			var rr := dh * rrange(1.6, 2.6)
			blob("sand", Vector3(pi, float(y0), pk), Vector3(rr, dh, rr), 0.25, true)


## Char on what burned: the top shades of structures turned dark in patches.
func char_pass(amount: float) -> void:
	if amount <= 0.0:
		return
	var cid := ids("char")
	for st: Dictionary in structs:
		for q in int(6.0 * amount) + 1:
			var i := rint(int(st["i0"]), int(st["i1"]))
			var k := rint(int(st["k0"]), int(st["k1"]))
			var t := vol.get_column_top(i, k)
			if t < gy:
				continue
			vol.fill_blob(Vector3(i, t, k), Vector3(4, 5, 4), cid, 0.4, seed_v + q, false)


## Footing: whatever touches the ground goes on down into it, so a step in the pad never shows a gap. `dug`: also what is
## set into the ground already, a post or a stake, but not as deep as that (it stood on air where a road's bank falls away).
func footing(dug := false) -> void:
	var lay := sx * sz
	var data := vol.get_data()
	var base := gy * lay
	for k in range(BORDER, sz - BORDER):
		var row := base + k * sx
		for i in range(BORDER, sx - BORDER):
			var v := data[row + i]
			if v != 0 and data[row + i - lay] == 0:
				vol.fill_column(i, k, maxi(gy - 6, 1), gy - 1, v)
			elif v != 0 and dug:
				var low := gy - 1
				while low > gy - 6 and data[(low - 1) * lay + k * sx + i] != 0:
					low -= 1
				if low > maxi(gy - 6, 1):
					vol.fill_column(i, k, maxi(gy - 6, 1), low - 1, data[low * lay + k * sx + i])


## Keeps only what is joined (6-neighbour) to the ground layer or the canvas floor: no voxel floats. Returns how
## many were dropped. Cost follows the solid voxels, not the canvas. `land`: the ground's own first free layer a column,
## where it is not flat (PoiBody): what stands on it there is on the ground too.
func sweep_floaters(land := PackedInt32Array()) -> int:
	var data := vol.get_data()
	var n := data.size()
	var lay := sx * sz
	var solid := n - data.count(0)
	var kept := PackedByteArray()
	kept.resize(n)
	var q := PackedInt32Array()
	q.resize(solid + 8)
	var tail := 0
	for y: int in [1, gy]:
		var base := y * lay
		for k in range(BORDER, sz - BORDER):
			var row := base + k * sx
			for i in range(BORDER, sx - BORDER):
				var at := row + i
				if data[at] != 0 and kept[at] == 0:
					kept[at] = data[at]
					q[tail] = at
					tail += 1
	if land.size() == lay:
		for col in lay:
			var at2 := land[col] * lay + col
			if land[col] > 1 and at2 < n and data[at2] != 0 and kept[at2] == 0:
				kept[at2] = data[at2]
				q[tail] = at2
				tail += 1
	var head := 0
	while head < tail:
		var c := q[head]
		head += 1
		var nb := c + 1
		if data[nb] != 0 and kept[nb] == 0:
			kept[nb] = data[nb]; q[tail] = nb; tail += 1
		nb = c - 1
		if data[nb] != 0 and kept[nb] == 0:
			kept[nb] = data[nb]; q[tail] = nb; tail += 1
		nb = c + sx
		if data[nb] != 0 and kept[nb] == 0:
			kept[nb] = data[nb]; q[tail] = nb; tail += 1
		nb = c - sx
		if data[nb] != 0 and kept[nb] == 0:
			kept[nb] = data[nb]; q[tail] = nb; tail += 1
		nb = c + lay
		if nb < n and data[nb] != 0 and kept[nb] == 0:
			kept[nb] = data[nb]; q[tail] = nb; tail += 1
		nb = c - lay
		if nb >= 0 and data[nb] != 0 and kept[nb] == 0:
			kept[nb] = data[nb]; q[tail] = nb; tail += 1
	removed_floaters = solid - tail
	if removed_floaters > 0:
		vol.set_data(kept)
	return removed_floaters


## Clears the border (the sweep reads neighbours without bounds checks) and the top layer.
func clear_border() -> void:
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(BORDER - 1, sy - 1, sz - 1), 0)
	vol.fill_box(Vector3i(sx - BORDER, 0, 0), Vector3i(sx - 1, sy - 1, sz - 1), 0)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sx - 1, sy - 1, BORDER - 1), 0)
	vol.fill_box(Vector3i(0, 0, sz - BORDER), Vector3i(sx - 1, sy - 1, sz - 1), 0)
	vol.fill_box(Vector3i(0, sy - 1, 0), Vector3i(sx - 1, sy - 1, sz - 1), 0)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sx - 1, 0, sz - 1), 0)


## Structure digest: which 0.5 m cells hold anything (colour-blind), SHA-256 prefix.
func structure_digest() -> String:
	var data := vol.get_data()
	var lay := sx * sz
	var cells := PackedByteArray()
	var cw := (sx + 3) / 4
	var cd := (sz + 3) / 4
	var ch := (sy + 3) / 4
	cells.resize(cw * cd * ch)
	for y in range(0, sy, 2):
		for k in range(0, sz, 2):
			var row := y * lay + k * sx
			for i in range(0, sx, 2):
				if data[row + i] != 0:
					cells[(i / 4) + cw * ((k / 4) + cd * (y / 4))] = 1
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(cells)
	return c.finish().hex_encode().substr(0, 16)


func voxel_digest() -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(vol.get_data())
	return c.finish().hex_encode().substr(0, 16)


## Distinct palette ids used by the volume.
func palette_used() -> int:
	var data := vol.get_data()
	var seen := {}
	var step := 1
	for v in range(1, pal._entries.size()):
		if data.has(v):
			seen[v] = true
	return seen.size() if step == 1 else 0
