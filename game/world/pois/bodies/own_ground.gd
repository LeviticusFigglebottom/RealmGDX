class_name OwnGround
extends RefCounted
## A place's own ground is the country's surface, only shaped: what a body (PoiBody) lays of earth, and the bank round its level floor, is
## no heap of voxels but one smooth skin over the land, in the ground's own mesher format, so voxel_terrain.gdshader draws it like the turf
## it runs out into: its colours by land, its snow, its rain. The body keeps its voxels; its floor, doors and hooks stay at their heights.
##   take()   from the finished canvas: the earth goes out of it, heights and materials on a quarter-metre lattice come back. Any thread.
##   mesh()   the drawn skin; faces() what is walked on. Any thread.
##   y_at(), mat_at()   for whoever goes without physics, and for the grass (GroundCarpet). Any thread (`lay`, `lift` on the main one).
## A kind that truly stands on built ground (cut rock, a cairn, a quay) says "ground_steps": true in its row and keeps its steps.

const S := 0.125                         # PoiCanvas.S
const W := 2                             # columns a cell
const CELL := 0.25
const EARTH: Array[String] = ["ground", "soil", "path", "sand", "ash", "char", "snow", "moss", "stain", "accent"]      # PoiBody.EARTH
const SLOPE := 0.58                      # a bank falls so much a metre: a man walks up it (30 degrees)
static var unsure_m := 0.45                  # the land under a body is known at points metres apart (PoiBody.relief), between them it is a guess: so far under it the bank
                                         # still goes on. Ended where the guess said land, it left dark pits at the rim where the land lay lower
const DIVE_M := 0.10                     # its rim runs so deep into the turf: no line where it ends
const SHORE_RISE := 0.7                 # ... and by the water no steeper than this over the land
const FLAT_M := 0.03                     # trodden earth lies this much over the land
const THIN := 2                          # columns of earth so many voxels thick are trodden ground, no heap
const GONE := -1000.0
const SKIN_UV := 64                      # UV2.x of its mesh from here on: this and the material of its bare ground; UV2.y how much of it is bare (voxel_terrain.gdshader)

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const MAT := {"ground": -1, "moss": -1, "accent": -1, "snow": -1, "soil": F.Mat.SOIL, "stain": F.Mat.SOIL, "path": F.Mat.DIRT, "sand": F.Mat.SAND, "ash": F.Mat.DIRT, "char": F.Mat.SOIL, "water": F.Mat.WET}
const NONE := 255
const KEPT_M := 5.0                     # so far past a turned body its plot is kept free of trees (PlaceGround.KEEP_M, keep_of)
## The kinds whose own ground is a skin so far; `all` for the rest as well.
const KINDS: Array[String] = ["shepherd_hut", "waterhole", "windmill", "fishing_weir"]      # theme-lint: ok (kind ids)
## Whose steps are the form itself, cut by hand or standing rock (the lead with the bodies' lanes, 25 December): they stay.
const STEPS: Array[String] = ["tor", "natural_arch", "slot_canyon", "cliff_dwellings", "chalk_figure", "termite_cathedral", "peat_cuttings",      # theme-lint: ok (kind ids)
	"obsidian_quarry", "waterfall_grotto", "hot_spring", "plague_pit", "salt_pans", "bog_body_site"]
## Roles that also lie as marks on what is built (a hearth's ash on a floor, a stain on a scaffold, moss on a wall): there they are no ground.
const MARKS: Array[String] = ["ash", "char", "snow", "moss", "stain", "accent"]
static var all := false
static var off := false                  # tests only: as it was, in blocks

var nx := 0                              # cells
var nz := 0
var x0 := 0.0                            # its corner in the body's own metres
var z0 := 0.0
var h := PackedFloat32Array()            # (nx + 1) * (nz + 1) heights over the floor, GONE where it has none
var m := PackedByteArray()               # a cell's material, 254 the land's own, NONE no skin
var held := PackedByteArray()            # a cell: 1 where the body itself stands (nothing grows there)
var under := PackedFloat32Array()        # the land at the nodes
var hollow := PackedFloat32Array()       # a cell: the floor of what one walks in UNDER the skin there, GONE where it is earth; empty for none
var gap := PackedByteArray()             # a cell: how far (eighths of a metre) to the next thing that stands there or trodden way, 255 and more; empty for not asked
var land_mat := 0                        # the land's material there
var mid := Vector2.ZERO
var yaw := 0.0
var floor_y := 0.0
var area := 0.0                          # m2
var old_top := PackedFloat32Array()      # a cell: how high its voxels stood (the hooks', GONE where there were none)


static func of(kind: String) -> bool:
	return not off and (all or kind in KINDS) and kind not in STEPS and not bool(PoiBody.row(kind).get("ground_steps", false))


## Takes the earth out of a finished canvas. `land`: the land's top voxel a column. {} where there is none to take.
static func take(c: PoiCanvas, land: PackedInt32Array, spec: Dictionary, open: bool) -> OwnGround:
	var what := PackedByteArray()        # voxel id -> 1 + index into EARTH
	what.resize(256)
	for q in range(EARTH.size() - 1, -1, -1):
		for id_v: int in c.ids(EARTH[q]):
			if id_v < 256:
				what[id_v] = q + 1
	var mark := PackedByteArray()        # index into `what`: 1 for a mark
	mark.resize(EARTH.size() + 2)
	for q in EARTH.size():
		mark[q + 1] = 1 if EARTH[q] in MARKS else 0
	var wet_id := EARTH.size() + 1       # a hoof's print that holds water, one voxel deep on the floor: damp earth
	for id_w: int in c.ids("water"):
		if id_w < 256 and what[id_w] == 0:
			what[id_w] = wet_id
	var leafy := {}
	for id_l: int in c.ids("leaf"):
		leafy[id_l] = true
	var g := OwnGround.new()
	g.nx = c.sx / W
	g.nz = c.sz / W
	g.x0 = -float(c.cx) * S
	g.z0 = -float(c.cz) * S
	var cells := g.nx * g.nz
	g.m.resize(cells)
	g.m.fill(NONE)
	g.old_top.resize(cells)
	g.old_top.fill(GONE)
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var full := PackedByteArray()        # a cell the body itself stands in at its floor
	full.resize(cells)
	var level := PackedFloat32Array()    # a cell of earth: its height
	level.resize(cells)
	var gone := PackedInt32Array()       # voxels that leave: from, to (of one column)
	for kc in g.nz:
		for ic in g.nx:
			var sum := 0.0
			var tops := 0.0
			var earths := 0
			var stands := 0
			var roofed := 0
			var role := 0
			var cut := PackedInt32Array()
			for dk in W:
				for di in W:
					var at := (kc * W + dk) * c.sx + ic * W + di
					var l := int(land[at]) if not land.is_empty() else c.gy - 1
					var t := c.vol.get_column_top(ic * W + di, kc * W + dk)
					if t < 0:
						continue
					# The uppermost earth of the column that goes down to the land without a gap.
					var e := -1
					var y := t
					while y > 0:
						var w := what[data[y * lay + at]]
						if w == wet_id and y != c.gy:      # (a trough's, a pool's: not the ground's)
							break
						if w > 0 and (y == t or what[data[(y + 1) * lay + at]] == 0):
							var b := y
							var marks := mark[w] == 1
							while b > 1 and what[data[(b - 1) * lay + at]] > 0:
								b -= 1
								marks = marks and mark[what[data[b * lay + at]]] == 1
							if marks and data[(b - 1) * lay + at] != 0:      # it lies on what is built
								break
							if b <= maxi(l, c.gy - 1) + 1:
								e = y
								cut.append(b * lay + at)
								cut.append(e * lay + at)
								role = maxi(role, w) if role == 0 or w != 1 else role
							break
						y -= 1
					if e < 0:
						if data[(c.gy - 1) * lay + at] != 0 or (open and data[mini(l, c.sy - 1) * lay + at] != 0) or data[c.gy * lay + at] != 0:
							stands += 1
						continue
					if t > e + 14 and not leafy.has(data[t * lay + at]):
						roofed += 1
					var base := l if open else maxi(l, c.gy - 1)
					var top := float(e + 1 - c.gy) * S
					if e - base <= THIN and e >= base - 1:
						top = float(base + 1 - c.gy) * S + FLAT_M
						if base == l and not land.is_empty():      # worn into the land as it lies, and not up to a voxel over it
							top = PoiBody.land_at(spec, g.x0 + (float(ic) + 0.5) * CELL, g.z0 + (float(kc) + 0.5) * CELL) + FLAT_M
					sum += top
					tops += float(e + 1 - c.gy) * S
					earths += 1
			var k0 := kc * g.nx + ic
			if earths == 0 or roofed * 2 > W * W or stands * 2 > W * W:
				full[k0] = 1 if stands + roofed > 0 else 0
				continue
			level[k0] = sum / float(earths)
			g.old_top[k0] = tops / float(earths)
			var name_ := "ground" if role <= 0 else ("water" if role == wet_id else EARTH[role - 1])
			g.m[k0] = 254 if int(MAT[name_]) < 0 else int(MAT[name_])
			gone.append_array(cut)
	for q in range(0, gone.size(), 2):
		var v := gone[q]
		while v <= gone[q + 1]:
			data[v] = 0
			v += lay
	if not gone.is_empty():
		c.vol.set_data(data)
	g.held = full
	var ln := PackedFloat32Array()       # the land at the nodes
	ln.resize((g.nx + 1) * (g.nz + 1))
	if not land.is_empty():
		for j in g.nz + 1:
			for i in g.nx + 1:
				ln[j * (g.nx + 1) + i] = PoiBody.land_at(spec, g.x0 + float(i) * CELL, g.z0 + float(j) * CELL)
	g._shape(full, level, ln, c.seed_v, open, PackedByteArray(), float(spec.get("water", NAN)))
	return g if g.area > 0.0 else null


## Of a body whose earth is no skin: only where it stands and where nothing does, so that the meadow comes up to it (GroundCarpet). Any thread.
static func free_of(c: PoiCanvas, land: PackedInt32Array) -> OwnGround:
	var turf := PackedByteArray()
	turf.resize(256)
	for id: int in c.ids("ground"):
		if id < 256:
			turf[id] = 1
	var g := OwnGround.new()
	g.nx = c.sx / W
	g.nz = c.sz / W
	g.x0 = -float(c.cx) * S
	g.z0 = -float(c.cz) * S
	g.m.resize(g.nx * g.nz)
	g.m.fill(NONE)
	g.held.resize(g.m.size())
	for b in g.nz:
		for a in g.nx:
			for q in W * W:
				var i := a * W + q % W
				var k := b * W + q / W
				var t := c.vol.get_column_top(i, k)
				var l := int(land[i + k * c.sx]) if not land.is_empty() else c.gy - 1
				if t >= l and t >= 0 and (t > l + 1 or turf[c.vol.get_voxel(i, t, k) & 255] == 0):
					g.held[b * g.nx + a] = 1
					break
	for gem: Dictionary in c.get_meta(PoiGem.META, []):        # what waits for its finder is not lost in the grass
		if String(gem.get("what", "")) == "find":
			var at: Vector3 = (gem["xf"] as Transform3D).origin
			for b in range(maxi(int((at.z - g.z0) / CELL) - 2, 0), mini(int((at.z - g.z0) / CELL) + 3, g.nz)):
				for a in range(maxi(int((at.x - g.x0) / CELL) - 2, 0), mini(int((at.x - g.x0) / CELL) + 3, g.nx)):
					g.held[b * g.nx + a] = 1
	g.measure()
	return g


## How far every cell lies from what stands there and from the trodden ways: two sweeps.
func measure(things := held) -> void:
	gap.resize(nx * nz)
	for q in gap.size():
		gap[q] = 0 if things[q] == 1 or (m[q] != NONE and m[q] != 254) else 255
	for b in nz:
		for a in nx:
			var q := b * nx + a
			var d := int(gap[q])
			if a > 0:
				d = mini(d, gap[q - 1] + 2)
			if b > 0:
				d = mini(d, gap[q - nx] + 2)
			gap[q] = mini(d, 255)
	for b in range(nz - 1, -1, -1):
		for a in range(nx - 1, -1, -1):
			var q := b * nx + a
			var d := int(gap[q])
			if a < nx - 1:
				d = mini(d, gap[q + 1] + 2)
			if b < nz - 1:
				d = mini(d, gap[q + nx] + 2)
			gap[q] = mini(d, 255)


## The same skin for what is no PoiCanvas (a dungeon's mouth in its hill), or null where nothing lies over the land. Any thread. `o`:
##   nx, nz, x0, z0   the lattice: cells of CELL, its corner in the thing's own metres (the floor is y 0). Leave the bank its room:
##                    1.8 m of ground for each metre it has to fall; with less it stands steeper, at most 44 degrees
##   level, m         a cell: the height of its earth, and its material (VoxelTerrainField.Mat, 254 the land's own, NONE no earth)
##   shut             a cell: 1 where the skin may never lie, a building or a hole; no bank goes in there or through it to the other side.
##                    Earth against it ends at its own height: the wall has to stand as high
##   hollow           a cell, may be left out: the floor of a passage under the earth there, GONE where there is none. The skin lies over it;
##                    whoever is down there is under it and not buried in it (under_at)
##   land             Callable(x, z) -> the land's height there, in the thing's own metres
##   seed, land_mat
## Then the caller sets mid, yaw and floor_y, and lays it (lay, lift).
static func shaped(o: Dictionary) -> OwnGround:
	var g := OwnGround.new()
	g.nx = o["nx"]
	g.nz = o["nz"]
	g.x0 = o["x0"]
	g.z0 = o["z0"]
	g.m = (o["m"] as PackedByteArray).duplicate()
	g.land_mat = int(o.get("land_mat", 0))
	var level: PackedFloat32Array = o["level"]
	var shut: PackedByteArray = o["shut"]
	var cells := g.nx * g.nz
	if g.m.size() != cells or level.size() != cells or shut.size() != cells:
		push_error("OwnGround.shaped: %d cells, but m %d, level %d, shut %d" % [cells, g.m.size(), level.size(), shut.size()])
		return null
	g.old_top.resize(cells)
	for k in cells:
		if shut[k] == 1:
			g.m[k] = NONE
		g.old_top[k] = level[k] if g.m[k] != NONE else GONE
	var land: Callable = o["land"]
	var ln := PackedFloat32Array()
	ln.resize((g.nx + 1) * (g.nz + 1))
	for j in g.nz + 1:
		for i in g.nx + 1:
			ln[j * (g.nx + 1) + i] = land.call(g.x0 + float(i) * CELL, g.z0 + float(j) * CELL)
	g.held = shut.duplicate()
	g.hollow = (o.get("hollow", PackedFloat32Array()) as PackedFloat32Array).duplicate()
	g._shape(shut, level, ln, int(o.get("seed", 0)), true, shut)
	return g if g.area > 0.0 else null


## Heights at the lattice's nodes: the earth's own, and round it and round a level floor a bank down to the land.
func _shape(full: PackedByteArray, level: PackedFloat32Array, ln: PackedFloat32Array, sd: int, open: bool, shut := PackedByteArray(), water := NAN) -> void:
	var w := nx + 1
	var n := w * (nz + 1)
	h.resize(n)
	h.fill(GONE)
	var fixed := PackedByteArray()
	fixed.resize(n)
	var stop := PackedByteArray()        # a node with nothing but shut cells round it: no earth goes through
	stop.resize(n)
	for j in nz + 1:
		for i in w:
			var s := 0.0
			var k := 0
			var held := false
			var free := shut.is_empty()
			for dj in [-1, 0]:
				for di in [-1, 0]:
					var a := i + int(di)
					var b := j + int(dj)
					if a < 0 or b < 0 or a >= nx or b >= nz:
						continue
					free = free or shut[b * nx + a] == 0
					if m[b * nx + a] != NONE:
						s += level[b * nx + a]
						k += 1
					elif full[b * nx + a] == 1 and not open:
						held = true
			var at := j * w + i
			stop[at] = 0 if free else 1
			if k > 0:
				h[at] = s / float(k)
				fixed[at] = 1
			elif held:
				h[at] = -0.04                # under its floor's edge
				fixed[at] = 1
	# No heap of blocks but a mound: what stands high of its own is eased twice (a floor's edge and trodden ground stay).
	for turn_ in 2:
		var was := h.duplicate()
		for j in range(1, nz):
			for i in range(1, nx):
				var at := j * w + i
				if fixed[at] == 0 or was[at] < ln[at] + 0.2:
					continue
				var s2 := was[at] * 2.0
				var k2 := 2.0
				for q: int in [at - 1, at + 1, at - w, at + w]:
					if was[q] > GONE:
						s2 += was[q]
						k2 += 1.0
				h[at] = s2 / k2
	# The bank: from every edge down by SLOPE, here gentler and there steeper, till it is under the land; steeper where the land falls so
	# fast that it would not get there within the body's ground.
	var kept := h
	for more: float in [1.0, 1.35, 1.72]:
		h = kept.duplicate()
		_bank(fixed, SLOPE * more, sd, stop)
		var out := 0
		for i in w:
			out += int(h[i] > ln[i]) + int(h[nz * w + i] > ln[nz * w + i])
		for j in nz + 1:
			out += int(h[j * w] > ln[j * w]) + int(h[j * w + nx] > ln[j * w + nx])
		if out == 0:
			break
	if is_finite(water):
		_to_the_shore(fixed, ln, water)
	for i in w:                          # and where it still does not: it ends all the same in the turf, no edge in the air
		for e: int in [i, nz * w + i]:
			h[e] = minf(h[e], ln[e])
	for j in nz + 1:
		for e: int in [j * w, j * w + nx]:
			h[e] = minf(h[e], ln[e])
	# A cell is the skin's where it lies over the land; its last corners dive into the turf. Within the body's own floor there is none.
	for b in nz:
		for a in nx:
			var k3 := b * nx + a
			var at3 := b * w + a
			var over := maxf(maxf(h[at3] - ln[at3], h[at3 + 1] - ln[at3 + 1]), maxf(h[at3 + w] - ln[at3 + w], h[at3 + w + 1] - ln[at3 + w + 1]))
			if m[k3] == NONE:
				if over <= -unsure_m or (full[k3] == 1 and (not shut.is_empty() or _within(full, a, b))):
					continue
				m[k3] = 254
			area += CELL * CELL
	var used := PackedByteArray()
	used.resize(n)
	for b in nz:
		for a in nx:
			if m[b * nx + a] != NONE:
				for q2: int in [b * w + a, b * w + a + 1, (b + 1) * w + a, (b + 1) * w + a + 1]:
					used[q2] = 1
	under = ln
	for at4 in n:
		if used[at4] == 0:
			h[at4] = GONE
		elif h[at4] < ln[at4] + 0.005:
			h[at4] = minf(h[at4], ln[at4] - DIVE_M)


func _bank(fixed: PackedByteArray, steep: float, sd: int, stop: PackedByteArray) -> void:
	var w := nx + 1
	var fall := PackedFloat32Array()
	fall.resize(h.size())
	for j in nz + 1:
		for i in w:
			fall[j * w + i] = minf(steep * (0.82 + 0.36 * VoxelVolume.value_noise(float(i) / 11.0, float(j) / 11.0, sd + 401)), 0.98) * CELL
	for sweep in 2:
		for j in nz + 1:
			for i in w:
				var at := j * w + i
				if stop[at] == 1:
					continue
				if i > 0:
					h[at] = maxf(h[at], h[at - 1] - fall[at])
				if j > 0:
					h[at] = maxf(h[at], h[at - w] - fall[at])
					if i > 0:
						h[at] = maxf(h[at], h[at - w - 1] - fall[at] * 1.414)
					if i < nx:
						h[at] = maxf(h[at], h[at - w + 1] - fall[at] * 1.414)
		for j in range(nz, -1, -1):
			for i in range(nx, -1, -1):
				var at := j * w + i
				if stop[at] == 1:
					continue
				if i < nx:
					h[at] = maxf(h[at], h[at + 1] - fall[at])
				if j < nz:
					h[at] = maxf(h[at], h[at + w] - fall[at])
					if i > 0:
						h[at] = maxf(h[at], h[at + w - 1] - fall[at] * 1.414)
					if i < nx:
						h[at] = maxf(h[at], h[at + w + 1] - fall[at] * 1.414)
	# Round shoulder and round foot, away from what is fixed.
	for turn2 in 2:
		var was2 := h.duplicate()
		for j in range(1, nz):
			for i in range(1, nx):
				var at := j * w + i
				if fixed[at] == 0 and stop[at] == 0:
					var s3 := was2[at] * 2.0
					var k3 := 2.0
					for q: int in [at - 1, at + 1, at - w, at + w]:
						if stop[q] == 0:
							s3 += was2[q]
							k3 += 1.0
					h[at] = s3 / k3


## No earth is heaped into the water: a bank comes down to the shore and ends there. `water`: its level over the floor.
func _to_the_shore(fixed: PackedByteArray, ln: PackedFloat32Array, water: float) -> void:
	var w := nx + 1
	var over := PackedFloat32Array()     # how high earth may lie over the land: nothing in the water, and a pace from it little
	over.resize(h.size())
	for at in h.size():
		over[at] = -unsure_m - 0.1 if ln[at] < water else 1.0e6      # (under the land by more than it may be out: no skin there at all)
	for sweep in 2:
		for j in nz + 1:
			for i in w:
				var at := j * w + i
				if i > 0:
					over[at] = minf(over[at], over[at - 1] + CELL * SHORE_RISE)
				if j > 0:
					over[at] = minf(over[at], over[at - w] + CELL * SHORE_RISE)
		for j in range(nz, -1, -1):
			for i in range(nx, -1, -1):
				var at := j * w + i
				if i < nx:
					over[at] = minf(over[at], over[at + 1] + CELL * SHORE_RISE)
				if j < nz:
					over[at] = minf(over[at], over[at + w] + CELL * SHORE_RISE)
	for at in h.size():
		if fixed[at] == 0:
			h[at] = minf(h[at], ln[at] + over[at])


func _within(full: PackedByteArray, a: int, b: int) -> bool:
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var i := a + di
			var j := b + dj
			if i < 0 or j < 0 or i >= nx or j >= nz or full[j * nx + i] == 0:
				return false
	return true


func _normal(i: int, j: int) -> Vector3:
	var w := nx + 1
	var at := j * w + i
	if h[at] < under[at]:                # where it goes into the turf it has the turf's own light: no line there
		return Vector3(under[at - 1 if i > 0 else at] - under[at + 1 if i < nx else at], CELL * 2.0, under[at - w if j > 0 else at] - under[at + w if j < nz else at]).normalized()
	var l := h[at - 1] if i > 0 and h[at - 1] > GONE else h[at]
	var r := h[at + 1] if i < nx and h[at + 1] > GONE else h[at]
	var u := h[at - w] if j > 0 and h[at - w] > GONE else h[at]
	var d := h[at + w] if j < nz and h[at + w] > GONE else h[at]
	return Vector3(l - r, CELL * 2.0, u - d).normalized()


## The skin's mesh, in the body's own metres (its floor is y 0), as VoxelTerrainMesher lays the ground: COLOR.rgb the material's shade,
## UV = (material byte, surface kind).
func mesh() -> ArrayMesh:
	M.ensure_tables()
	var buf := M._Buf.new()
	var w := nx + 1
	var told := PackedVector2Array()                      # for the ground's shader, which reads what lies here from the country's page and cannot know of this
	var worn := PackedFloat32Array()                      # a node: how much of the four cells round it is bare, 0..1
	worn.resize(w * (nz + 1))
	for b in nz:
		for a in nx:
			if m[b * nx + a] < 254:
				for q: int in [b * w + a, b * w + a + 1, (b + 1) * w + a, (b + 1) * w + a + 1]:
					worn[q] += 0.25
	for b in nz:
		for a in nx:
			var mt := int(m[b * nx + a])
			if mt == NONE:
				continue
			var mb := (land_mat if mt == 254 else mt) * 4 + 1
			var at := b * w + a
			var xa := x0 + float(a) * CELL
			var za := z0 + float(b) * CELL
			var col := M.top_color(mb)
			buf.quad(Vector3(xa, h[at], za), Vector3(xa + CELL, h[at + 1], za), Vector3(xa + CELL, h[at + w + 1], za + CELL), Vector3(xa, h[at + w], za + CELL), Vector3.UP,
				col, col, col, col, M._kind[mb >> 2], absf(h[at] - h[at + w + 1]) > absf(h[at + 1] - h[at + w]), mb)
			var by := float(SKIN_UV + (mt if mt != 254 else (_worn_by(a, b) if worn[at] + worn[at + 1] + worn[at + w] + worn[at + w + 1] > 0.0 else F.Mat.DIRT)))
			told.append(Vector2(by, worn[at]))
			told.append(Vector2(by, worn[at + 1]))
			told.append(Vector2(by, worn[at + w + 1]))
			told.append(Vector2(by, worn[at + w]))
			var e := buf.n.size()
			buf.n[e - 4] = _normal(a, b)
			buf.n[e - 3] = _normal(a + 1, b)
			buf.n[e - 2] = _normal(a + 1, b + 1)
			buf.n[e - 1] = _normal(a, b + 1)
	if buf.v.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = buf.v
	arr[Mesh.ARRAY_NORMAL] = buf.n
	arr[Mesh.ARRAY_COLOR] = buf.c
	arr[Mesh.ARRAY_TEX_UV] = buf.uv
	arr[Mesh.ARRAY_TEX_UV2] = told
	arr[Mesh.ARRAY_INDEX] = buf.idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


func _is_worn(a: int, b: int) -> bool:
	return a >= 0 and b >= 0 and a < nx and b < nz and m[b * nx + a] != NONE and m[b * nx + a] != 254


## What lies bare at a cell, or next to it where turf grows in it: there the bare ground may reach over.
func _worn_by(a: int, b: int) -> int:
	for q: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		if _is_worn(a + q.x, b + q.y):
			return m[(b + q.y) * nx + a + q.x]
	return F.Mat.DIRT


## What feet, hooves, arrows and thrown things meet: the same surface; cells of a row that lie in one plane are one piece.
func faces() -> PackedVector3Array:
	var out := PackedVector3Array()
	var w := nx + 1
	for b in nz:
		var a := 0
		while a < nx:
			if m[b * nx + a] == NONE:
				a += 1
				continue
			var at := b * w + a
			var e := a + 1
			if h[at] == h[at + 1] and h[at + w] == h[at + w + 1]:
				while e < nx and m[b * nx + e] != NONE and h[b * w + e + 1] == h[at] and h[(b + 1) * w + e + 1] == h[at + w]:
					e += 1
			var xa := x0 + float(a) * CELL
			var xe := x0 + float(e) * CELL
			var za := z0 + float(b) * CELL
			var p0 := Vector3(xa, h[at], za)
			var p1 := Vector3(xe, h[b * w + e], za)
			var p2 := Vector3(xe, h[(b + 1) * w + e], za + CELL)
			var p3 := Vector3(xa, h[at + w], za + CELL)
			if absf(p0.y - p2.y) > absf(p1.y - p3.y):
				out.append_array(PackedVector3Array([p1, p2, p3, p1, p3, p0]))
			else:
				out.append_array(PackedVector3Array([p0, p1, p2, p0, p2, p3]))
			a = e
	return out


## Its height over the floor at a point of the body, GONE where it has none.
func local_y(x: float, z: float) -> float:
	var u := (x - x0) / CELL
	var v := (z - z0) / CELL
	var a := int(floor(u))
	var b := int(floor(v))
	if a < 0 or b < 0 or a >= nx or b >= nz or m[b * nx + a] == NONE:
		return GONE
	var at := b * (nx + 1) + a
	u -= a
	v -= b
	var p0 := h[at]
	var p1 := h[at + 1]
	var p2 := h[at + nx + 2]
	var p3 := h[at + nx + 1]
	if absf(p0 - p2) > absf(p1 - p3):    # (the triangles of faces())
		return p0 + (p1 - p0) * u + (p3 - p0) * v if u + v < 1.0 else p2 + (p3 - p2) * (1.0 - u) + (p1 - p2) * (1.0 - v)
	return p0 + (p1 - p0) * u + (p2 - p1) * v if u > v else p0 + (p2 - p3) * u + (p3 - p0) * v


## A hook that stood on earth stands on the skin; every other keeps its height.
func seat(hooks: Array) -> void:
	for k: Dictionary in hooks:
		var set_down: bool = k.has("at")                     # a plant (PoiGreen): its whole transform
		var p: Vector3 = (k["at"] as Transform3D).origin if set_down else k["pos"]
		var a := int(floor((p.x - x0) / CELL))
		var b := int(floor((p.z - z0) / CELL))
		if a < 0 or b < 0 or a >= nx or b >= nz or old_top[b * nx + a] <= GONE or absf(p.y - old_top[b * nx + a]) > 0.2:
			continue
		var y := local_y(p.x, p.z)
		if y > GONE:
			if set_down:
				k["at"] = Transform3D((k["at"] as Transform3D).basis, Vector3(p.x, y, p.z))
			else:
				k["pos"] = Vector3(p.x, y, p.z)


# ------------------------------------------------------------------ the skins that lie in the world

const SQUARE := 16.0
static var _lock := Mutex.new()
static var _laid := {}                   # id -> OwnGround
static var _by := {}                     # square of the world -> [OwnGround]
static var laid_n := 0                   # 0: nobody need ask
static var moved: Array[Rect2] = []      # where a skin came or went since the grass was told


## The rectangles since the last call, once.
static func take_moved() -> Array[Rect2]:
	_lock.lock()
	var out := moved
	moved = []
	_lock.unlock()
	return out


static func lay(id: String, g: OwnGround) -> void:
	lift(id)
	_lock.lock()
	_laid[id] = g
	for s: Vector2i in g._squares():
		if not _by.has(s):
			_by[s] = []
		(_by[s] as Array).append(g)
	laid_n = _laid.size()
	moved.append(g.rect())
	_lock.unlock()


static func lift(id: String) -> void:
	_lock.lock()
	var g: OwnGround = _laid.get(id)
	if g != null:
		_laid.erase(id)
		for s: Vector2i in g._squares():
			(_by[s] as Array).erase(g)
			if (_by[s] as Array).is_empty():
				_by.erase(s)
		laid_n = _laid.size()
		moved.append(g.rect())
	_lock.unlock()


func rect() -> Rect2:
	var hx := maxf(-x0, x0 + float(nx) * CELL)
	var hz := maxf(-z0, z0 + float(nz) * CELL)
	var r := Vector2(absf(cos(yaw)) * hx + absf(sin(yaw)) * hz, absf(sin(yaw)) * hx + absf(cos(yaw)) * hz)
	return Rect2(mid - r, r * 2.0)


func _squares() -> Array[Vector2i]:
	var r := rect()
	var out: Array[Vector2i] = []
	for j in range(floori(r.position.y / SQUARE), floori(r.end.y / SQUARE) + 1):
		for i in range(floori(r.position.x / SQUARE), floori(r.end.x / SQUARE) + 1):
			out.append(Vector2i(i, j))
	return out


## The skins that reach a rectangle of the world.
static func near(r: Rect2) -> Array[OwnGround]:
	var out: Array[OwnGround] = []
	if laid_n == 0:
		return out
	_lock.lock()
	for g: OwnGround in _laid.values():
		if g.rect().intersects(r):
			out.append(g)
	_lock.unlock()
	return out


## The height of a place's own ground at a world point, GONE where there is none.
static func y_at(x: float, z: float) -> float:
	if laid_n == 0:
		return GONE
	_lock.lock()
	var y := GONE
	for g: OwnGround in _by.get(Vector2i(floori(x / SQUARE), floori(z / SQUARE)), []):
		y = maxf(y, g.world_y(x, z))
	_lock.unlock()
	return y


func world_y(x: float, z: float) -> float:
	var q := PoiBody.turn(Vector2(x, z) - mid, -yaw)
	var y := local_y(q.x, q.y)
	return y + floor_y if y > GONE else GONE


## Is a point down in a passage under this skin?
func world_under(p: Vector3) -> bool:
	if hollow.is_empty():
		return false
	var q := PoiBody.turn(Vector2(p.x, p.z) - mid, -yaw)
	var a := int(floor((q.x - x0) / CELL))
	var b := int(floor((q.y - z0) / CELL))
	if a < 0 or b < 0 or a >= nx or b >= nz or hollow[b * nx + a] <= GONE:
		return false
	return p.y - floor_y > hollow[b * nx + a] - 0.6 and p.y < world_y(p.x, p.z) - 1.0


static func under_at(p: Vector3) -> bool:
	if laid_n == 0:
		return false
	_lock.lock()
	var out := false
	for g: OwnGround in _by.get(Vector2i(floori(p.x / SQUARE), floori(p.z / SQUARE)), []):
		out = out or g.world_under(p)
	_lock.unlock()
	return out


## Does the body itself stand there?
func world_held(x: float, z: float) -> bool:
	var q := PoiBody.turn(Vector2(x, z) - mid, -yaw)
	var a := int(floor((q.x - x0) / CELL))
	var b := int(floor((q.y - z0) / CELL))
	return a >= 0 and b >= 0 and a < nx and b < nz and held[b * nx + a] == 1


## Metres from a world point to the next thing of this place that stands there or is trodden (32 and more on the ground that is only kept for it, past
## its own), -1 off it or where nobody measured.
func world_gap(x: float, z: float) -> float:
	if gap.is_empty():
		return -1.0
	var q := PoiBody.turn(Vector2(x, z) - mid, -yaw)
	var a := int(floor((q.x - x0) / CELL))
	var b := int(floor((q.y - z0) / CELL))
	if a >= 0 and b >= 0 and a < nx and b < nz:
		return float(gap[b * nx + a]) * 0.125
	return 32.0 if rect().grow(KEPT_M).has_point(Vector2(x, z)) else -1.0


## Its material at a world point (VoxelTerrainField.Mat), -1 where there is none.
func world_mat(x: float, z: float) -> int:
	var q := PoiBody.turn(Vector2(x, z) - mid, -yaw)
	var a := int(floor((q.x - x0) / CELL))
	var b := int(floor((q.y - z0) / CELL))
	if a < 0 or b < 0 or a >= nx or b >= nz or m[b * nx + a] == NONE:
		return -1
	return land_mat if m[b * nx + a] == 254 else int(m[b * nx + a])


static func mat_at(x: float, z: float) -> int:
	if laid_n == 0:
		return -1
	_lock.lock()
	var out := -1
	for g: OwnGround in _by.get(Vector2i(floori(x / SQUARE), floori(z / SQUARE)), []):
		out = maxi(out, g.world_mat(x, z))
	_lock.unlock()
	return out
