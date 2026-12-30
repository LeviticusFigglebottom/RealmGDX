class_name WaterSurface
extends RefCounted
## The mesh of a stretch of water (voxel_water.gdshader), shared by Belorgard (VoxelOverworld) and the region's pages
## (RegionWater): the water itself on the 0.5 m lattice, and under it a soft shore. The ground is cut in 0.25 m cells; where
## it meets water it is not left a row of hard steps: a smooth skin of sand, mud and pebbles lies over them, from the turf's
## edge down into the water, its slope changing from place to place. The water reads its depth off that skin, so its edge is
## a line that winds and laps, not a staircase. Built walls (quays, kerbs, paving) and high cliffs keep their own hard face.
##   COLOR  water: r depth (-DRY_M..DEPTH_M over 0..1), g churn, b how much of the river's rise it takes (0..1), a 1; the
##          shore: r how much of a beach it is (WaterFlow.beach_at), b as the water's, a 0
##   UV     a flat quad: (metres to the bank up to SHORE_M, how far it is frozen: 0 open, 0.5 a thin shelf, 1 it bears a man); a falling face: (foot, lip); the shore: (metres over the water, cover)
##   UV2    the current (m/s, x and z), on the shore too; on a falling face (0, 0)
## Pure: any thread.

const DEPTH_M := 2.4
const DRY_M := 0.6                     # as deep under the bank as a river that rises is made (RISE_M and a little)
const RISE_M := 0.45                   # the most a river's water ever stands over its level as drawn
const SHORE_M := 3.5
const RUN := 4
const G := 12                          # the ring of neighbour cells `tops` carries: the bank's distance and the shore's slope
const RIM_UP := 1.35                   # the shore's skin ends by this far over the water
const WALL_UP := 1.3                   # ground this far over the water beside it is a cliff: no skin on it
const DROP := 1.0                       # dry ground this far under the water beside it is the edge of a fall: no skin runs out there
const STEEP_UP := 3.7                  # ... but a bank the caller calls steep is skinned up to this far over the water
const NEAR := 8.0                      # cells from the waterline that are looked at for the skin
const NONE := -1.0e6
const STEP_M := 0.2                    # of an evenly falling surface: neighbours farther apart than this are a fall
const CHUTE_M := 1.2                   # so much down over a metre and a half is a rapid still; more is a fall
const RIFFLE := Vector2(0.012, 0.055)  # the fall (m a metre) from which such a surface breaks, and where it breaks most
const BUILT: Array[int] = [VoxelTerrainField.Mat.FLAG, VoxelTerrainField.Mat.KERB, VoxelTerrainField.Mat.COBBLE, VoxelTerrainField.Mat.COBBLE_Z]


## Chamfer distance (in cells) to the nearest cell where `d` is 0, two passes in place; `carry` (a level a cell) goes along.
static func _chamfer(d: PackedFloat32Array, side: int, rows: int, carry: PackedFloat32Array) -> void:
	for j in rows:
		for i in side:
			var k := j * side + i
			var v := d[k]
			if v <= 0.0:
				continue
			var from := -1
			if i > 0 and d[k - 1] + 1.0 < v:
				v = d[k - 1] + 1.0; from = k - 1
			if j > 0:
				if d[k - side] + 1.0 < v:
					v = d[k - side] + 1.0; from = k - side
				if i > 0 and d[k - side - 1] + 1.4 < v:
					v = d[k - side - 1] + 1.4; from = k - side - 1
				if i < side - 1 and d[k - side + 1] + 1.4 < v:
					v = d[k - side + 1] + 1.4; from = k - side + 1
			if from >= 0:
				d[k] = v
				carry[k] = carry[from]
	for j in range(rows - 1, -1, -1):
		for i in range(side - 1, -1, -1):
			var k := j * side + i
			var v := d[k]
			if v <= 0.0:
				continue
			var from := -1
			if i < side - 1 and d[k + 1] + 1.0 < v:
				v = d[k + 1] + 1.0; from = k + 1
			if j < rows - 1:
				if d[k + side] + 1.0 < v:
					v = d[k + side] + 1.0; from = k + side
				if i < side - 1 and d[k + side + 1] + 1.4 < v:
					v = d[k + side + 1] + 1.4; from = k + side + 1
				if i > 0 and d[k + side - 1] + 1.4 < v:
					v = d[k + side - 1] + 1.4; from = k + side - 1
			if from >= 0:
				d[k] = v
				carry[k] = carry[from]


## Whether this piece of the lattice lies by the home valley's falls.
static func _by_cliff(f: VoxelTerrainField, li0: int, lj0: int, side: int, rows: int) -> bool:
	var at := Rect2(float(li0 - G) * 0.5 + f.x0, float(lj0 - G) * 0.5 + f.z0, float(side) * 0.5, float(rows) * 0.5)
	return at.intersects(Rect2(VoxelTerrainField.CLIFF_C - VoxelTerrainField.CLIFF_HALF, VoxelTerrainField.CLIFF_HALF * 2.0))


## The skin over the steps, at the lattice's corners ((side + 1) x (rows + 1), corner k is cell k's low corner):
## [height or NONE, cover 0..1, the water's level there]. Every corner is at or over the ground of the 16 cells round it; from
## each it falls away at a slope of its own, so a lip of turf runs out into the water as a bank.
static func _skin(f: VoxelTerrainField, tops: PackedFloat32Array, li0: int, lj0: int, side: int, rows: int, wet_d: PackedFloat32Array, dry_d: PackedFloat32Array,
		level: PackedFloat32Array, bare: Callable, steep: Callable) -> Array:
	var cw := side + 1
	var n := cw * (rows + 1)
	var h := PackedFloat32Array()
	h.resize(n)
	h.fill(NONE)
	var wl := PackedFloat32Array()
	wl.resize(n)
	wl.fill(NONE)
	var low := PackedFloat32Array()        # the lowest ground that touches the corner
	low.resize(n)
	low.fill(-NONE)
	var tall := PackedByteArray()          # corners of a bank that is skinned to its top
	tall.resize(n)
	var far := PackedFloat32Array()        # cells to the water
	far.resize(n)
	far.fill(99.0)
	var shut := PackedByteArray()          # corners a wall or a cliff stands at
	shut.resize(n)
	for j in rows:
		for i in side:
			var k := j * side + i
			if wet_d[k] > NEAR or dry_d[k] > NEAR or level[k] < -999.0:
				continue
			var li := li0 - G + i
			var lj := lj0 - G + j
			var top := -(1 << 30)
			var bot := 1 << 30
			for q in 4:
				var ch := f.cell_h(li * 2 + (q & 1), lj * 2 + (q >> 1))
				top = maxi(top, ch)
				bot = mini(bot, ch)
			var y := float(top) * 0.25
			var lv := level[k]
			var up := steep.is_valid() and bool(steep.call((float(li) + 0.5) * 0.5 + f.x0, (float(lj) + 0.5) * 0.5 + f.z0))
			var wall := y - lv > (STEEP_UP if up else WALL_UP) or (y > lv - 0.4 and f.cell_m(li * 2, lj * 2) >> 2 in BUILT)
			if not wall and bare.is_valid() and bool(bare.call((float(li) + 0.5) * 0.5 + f.x0, (float(lj) + 0.5) * 0.5 + f.z0)):
				wall = true
			if wet_d[k] > 0.0 and y < lv - DROP:      # no shore but the edge of a fall: turf hung out over the cliff there
				wall = true
			for q in 4:
				var c := (j + (q >> 1)) * cw + i + (q & 1)
				if wall:
					shut[c] = 1
				if up:
					tall[c] = 1
				h[c] = maxf(h[c], y)
				wl[c] = maxf(wl[c], lv)
				low[c] = minf(low[c], float(bot) * 0.25)
				far[c] = minf(far[c], wet_d[k])
	var s := h.duplicate()
	for c in n:
		if shut[c] == 1:
			s[c] = NONE
	for back in 2:
		for a in n:
			var c := a if back == 0 else n - 1 - a
			if s[c] < -999.0 and (h[c] < -999.0 or shut[c] == 1):
				continue
			var i := c % cw
			var j := c / cw
			var x := float(li0 - G + i) * 0.5 + f.x0
			var z := float(lj0 - G + j) * 0.5 + f.z0
			var fall := 0.15 + 0.22 * ValleyLandscapeBuilder._vnoise(x * 0.11 + 4.0, z * 0.11 - 7.0, 6151)      # a cell: 17 to 37 degrees
			if tall[c] == 1:
				fall = 0.46
			var sg := -1 if back == 0 else 1
			var v := s[c]
			var i1 := i + sg
			var j1 := j + sg
			if i1 >= 0 and i1 < cw:
				v = maxf(v, s[c + sg] - fall)
				if j1 >= 0 and j1 <= rows:
					v = maxf(v, s[c + sg * cw + sg] - fall * 1.41)
			if j1 >= 0 and j1 <= rows:
				v = maxf(v, s[c + sg * cw] - fall)
				var i2 := i - sg
				if i2 >= 0 and i2 < cw:
					v = maxf(v, s[c + sg * cw - sg] - fall * 1.41)
			s[c] = v
	for _p in 2:                           # the cones' ridges rubbed down, never under the ground
		var was := s.duplicate()
		for j in range(1, rows):
			for i in range(1, side):
				var c := j * cw + i
				if was[c] < -999.0:
					continue
				var sum := 0.0
				var m := 0
				for o: int in [-1, 1, -cw, cw]:
					if was[c + o] > -999.0:
						sum += was[c + o]
						m += 1
				if m > 0:
					s[c] = maxf(h[c], lerpf(was[c], sum / float(m), 0.6))
	# Beside the falls' rock the turf thins out in tongues: it ended everywhere so far from the stone, in one straight cut down the bank.
	var by_rock := PackedFloat32Array()    # metres to it
	if f.land_rev >= VoxelTerrainField.SPRAY_REV and VoxelTerrainField.grown_cliff and bare.is_valid() and _by_cliff(f, li0, lj0, side, rows):
		by_rock.resize(n)
		for c in n:
			by_rock[c] = 0.0 if shut[c] == 1 else 99.0
		for back in 2:
			for a in n:
				var c := a if back == 0 else n - 1 - a
				var i := c % cw
				var j := c / cw
				var sg := -1 if back == 0 else 1
				if i + sg >= 0 and i + sg < cw:
					by_rock[c] = minf(by_rock[c], by_rock[c + sg] + 0.5)
				if j + sg >= 0 and j + sg <= rows:
					by_rock[c] = minf(by_rock[c], by_rock[c + sg * cw] + 0.5)
	var cover := PackedFloat32Array()
	cover.resize(n)
	for c in n:
		if s[c] < -999.0 or shut[c] == 1:
			continue
		var over := s[c] - wl[c]
		if over > (STEEP_UP if tall[c] == 1 else RIM_UP):
			continue
		var ci := (li0 - G + c % cw) * 2
		var cj := (lj0 - G + c / cw) * 2
		for q in 4:                        # the cells that touch it, those too far from the water to have been read among them
			s[c] = maxf(s[c], float(f.cell_h(ci - (q & 1), cj - (q >> 1))) * 0.25)
		var x := float(li0 - G + c % cw) * 0.5 + f.x0
		var z := float(lj0 - G + c / cw) * 0.5 + f.z0
		var ragged := (ValleyLandscapeBuilder._vnoise(x * 0.45, z * 0.45, 6173) - 0.5) * 0.35
		if tall[c] == 1:                   # whole up to its last half metre
			cover[c] = (1.0 - smoothstep(STEEP_UP - 0.9, STEEP_UP - 0.4, over + ragged)) * smoothstep(-1.5, -0.7, over)
			continue
		# It ends where it lies flat on the turf; over a step by the water it is whole, or the step's dark face shows through.
		var hides := smoothstep(0.05, 0.2, s[c] - low[c]) * (1.0 - smoothstep(3.0, 5.0, far[c]))
		cover[c] = maxf(1.0 - smoothstep(0.28, 0.68, over + ragged), hides) * smoothstep(-1.5, -0.7, over)
		if not by_rock.is_empty() and by_rock[c] < 4.0:
			var tongue := 0.3 + 2.6 * ValleyLandscapeBuilder._vnoise(x * 0.8 + 5.0, z * 0.8 - 3.0, 6179)
			cover[c] *= smoothstep(tongue - 0.6, tongue + 0.6, by_rock[c])
	# A corner that is covered with bare rock on all sides but one drew a torn triangle of turf by itself on the edge of the stone.
	var laid := cover.duplicate()
	for j in range(1, rows):
		for i in range(1, side):
			var c := j * cw + i
			if laid[c] < 0.02:
				continue
			var by := 0
			for o: int in [-1, 1, -cw, cw]:
				by += 1 if laid[c + o] > 0.3 else 0
			if by < 2:
				cover[c] = 0.0
	return [s, cover, wl]


## `tops`: water top (m) per lattice cell, -1000 dry, (lw + 2G) x (lh + 2G) from cell (li0 - G, lj0 - G). `churn_at`:
## Callable(x, z, top) -> float of the caller's own broken water (falls), or an empty Callable. `skip`: Callable(z, top) ->
## bool, cells another mesh draws. `bare`: Callable(x, z) -> bool, ground that keeps its own hard edge (a mill's channel).
## `steep`: Callable(x, z) -> bool, a high bank the skin covers to its top. `worn`: Callable(x, z) -> float, 1 where feet have trodden
## the turf off the bank.
## `rises`: Callable(x, z) -> float, the share of the river's rise the water takes there; `brim`, laid out as `tops`: the level of the
## cells that are dry as drawn and stand in water when it is up. They are made too, inside the bank, where nobody sees them until
## the material's `rise` lifts the whole sheet out: the river rises without a new mesh and without a gap at its banks.
## `level_at`: Callable(x, z, top) -> float, the height of a surface that is no flat sheet a cell, near the cell's own top. Cells
## that meet at a corner share its height there, so nothing stands up between them unless one is STEP_M and more over the other.
static func mesh(f: VoxelTerrainField, tops: PackedFloat32Array, li0: int, lj0: int, lw: int, lh: int, flow: WaterFlow,
		churn_at := Callable(), skip := Callable(), bare := Callable(), steep := Callable(), worn := Callable(), bears := Callable(),
		rises := Callable(), brim := PackedFloat32Array(), level_at := Callable()) -> Array:
	var side := lw + G * 2
	var rows := lh + G * 2
	var cw := side + 1
	var shore := PackedFloat32Array()      # cells to the nearest dry one
	var wet_d := PackedFloat32Array()      # cells to the nearest wet one
	var level := tops.duplicate()          # the nearest water's level
	shore.resize(side * rows)
	wet_d.resize(side * rows)
	for k in side * rows:
		shore[k] = 0.0 if tops[k] < -999.0 else 99.0
		wet_d[k] = 99.0 if tops[k] < -999.0 else 0.0
	var idle := tops.duplicate()
	_chamfer(shore, side, rows, idle)
	_chamfer(wet_d, side, rows, level)
	var skin := _skin(f, tops, li0, lj0, side, rows, wet_d, shore, level, bare, steep)
	var sy: PackedFloat32Array = skin[0]
	var cover: PackedFloat32Array = skin[1]
	var wlv: PackedFloat32Array = skin[2]
	var flows := is_instance_valid(flow)
	var shares := {}
	var up_at := func(x: float, z: float) -> float:
		if not rises.is_valid():
			return 0.0
		var at := Vector2i(roundi(x * 2.0), roundi(z * 2.0))
		if not shares.has(at):                 # asked by every quad that meets there
			shares[at] = float(rises.call(x, z))
		return shares[at]
	var even := level_at.is_valid()
	var eps := STEP_M if even else 0.01
	var y_at := func(ci: int, cj: int, w: float) -> float:
		return level_at.call(float(li0 + ci) * 0.5 + f.x0, float(lj0 + cj) * 0.5 + f.z0, w) if even else w
	var whole_w := tops                    # the water as it stands when it is up
	if not brim.is_empty():
		whole_w = tops.duplicate()
		for k in side * rows:
			if tops[k] < -999.0:
				whole_w[k] = brim[k]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var quad := func(p: Array, nr: Array, cols: Array, uvs: Array, fls: Array) -> void:
		var b := v.size()
		for q in 4:
			v.append(p[q])
			n.append(nr[q])
			c.append(cols[q])
			uv.append(uvs[q])
			uv2.append(fls[q])
		ix.append(b); ix.append(b + 1); ix.append(b + 2); ix.append(b); ix.append(b + 2); ix.append(b + 3)
	var none := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	# The shore first: the water is drawn over it.
	for j in lh:
		for i in lw:
			var cs := [(j + G) * cw + i + G, (j + G) * cw + i + G + 1, (j + G + 1) * cw + i + G + 1, (j + G + 1) * cw + i + G]
			var most := 0.0
			var whole := true
			for k: int in cs:
				most = maxf(most, cover[k])
				whole = whole and sy[k] > -999.0
			if most < 0.02 or not whole:
				continue
			if skip.is_valid() and bool(skip.call(float(lj0 + j) * 0.5 + f.z0 + 0.25, wlv[cs[0]])):
				continue
			var ps: Array = []
			var ns: Array = []
			var uvs: Array = []
			var fls: Array = []
			var sand: Array = []
			for q in 4:
				var k: int = cs[q]
				var ci := i + (1 if q == 1 or q == 2 else 0)
				var cj := j + (1 if q >= 2 else 0)
				var x := float(li0 + ci) * 0.5 + f.x0
				var z := float(lj0 + cj) * 0.5 + f.z0
				var l := sy[k - 1] if sy[k - 1] > -999.0 else sy[k]
				var r := sy[k + 1] if sy[k + 1] > -999.0 else sy[k]
				var u := sy[k - cw] if sy[k - cw] > -999.0 else sy[k]
				var d := sy[k + cw] if sy[k + cw] > -999.0 else sy[k]
				ps.append(Vector3(x, sy[k] + 0.03, z))
				ns.append(Vector3(l - r, 1.0, u - d).normalized())
				uvs.append(Vector2(sy[k] - wlv[k], cover[k]))
				fls.append(flow.at(x, z) if flows else Vector2.ZERO)
				sand.append(Color(flow.beach_at(x, z) if flows else 1.0, float(worn.call(x, z)) if worn.is_valid() else 0.0, up_at.call(x, z), 0.0))
			quad.call(ps, ns, sand, uvs, fls)
	# Corner values, made when first asked: [depth, bank, flow x, flow z, wake, share of the rise, how it bears, height].
	var memo := {}
	var corner := func(ci: int, cj: int, w: float) -> Array:
		var key := ci + cj * 4096
		var hit: Variant = memo.get(key)
		if typeof(hit) != TYPE_NIL:
			return hit
		var dep := 0.0
		var under := 0.0
		var sh := 0.0
		var m := 0
		for q in 4:
			var k := (cj + G - 1 + (q >> 1)) * side + ci + G - 1 + (q & 1)
			sh += shore[k]
			if tops[k] > -999.0:
				dep += maxf(tops[k] - float(f.cell_h((li0 + ci - 1 + (q & 1)) * 2, (lj0 + cj - 1 + (q >> 1)) * 2)) * 0.25, 0.0)
				m += 1
			else:
				under += w - float(f.cell_h((li0 + ci - 1 + (q & 1)) * 2, (lj0 + cj - 1 + (q >> 1)) * 2)) * 0.25
		dep /= float(maxi(m, 1))
		if m == 0:                             # inside the bank: so far under it
			dep = minf(under * 0.25, 0.0)
		var kc := (cj + G) * cw + ci + G
		var y: float = y_at.call(ci, cj, w)
		if sy[kc] > -999.0 and cover[kc] >= 0.02:      # (where the skin is not drawn, by a cliff, the bed lay dry before the hero)
			dep = minf(dep, y - sy[kc] - 0.03)
		var x := float(li0 + ci) * 0.5 + f.x0
		var z := float(lj0 + cj) * 0.5 + f.z0
		var fl := flow.at(x, z) if flows else Vector2.ZERO
		var out := [clampf((dep + DRY_M) / (DEPTH_M + DRY_M), 0.0, 1.0), minf(sh * 0.125, SHORE_M), fl.x, fl.y, flow.wake_at(x, z, fl) if flows else 0.0, up_at.call(x, z),
				float(bears.call(x, z)) if bears.is_valid() else 0.0, y]
		if even:                               # it breaks where it is steep: read over two metres, as the ring lets every tile
			var gr := Vector2.ZERO
			for ax in 2:
				var o := 1 if ax == 0 else side
				var kq := (cj + G) * side + ci + G - (0 if ax == 0 else 1)
				var hi: float = whole_w[kq + o]
				var lo: float = whole_w[kq - o * 2]
				if hi > -999.0 and lo > -999.0 and absf(hi - lo) < CHUTE_M:
					gr[ax] = (hi - lo) / 1.5
			out[4] = maxf(float(out[4]), 0.62 * smoothstep(RIFFLE.x, RIFFLE.y, gr.length()))
		memo[key] = out
		return out
	var ups := [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	for j in lh:
		var z0 := float(lj0 + j) * 0.5 + f.z0
		var i := 0
		while i < lw:
			var k := (j + G) * side + i + G
			var hid := tops[k] < -999.0             # wet only when the river is up
			var w: float = whole_w[k]
			var x0 := float(li0 + i) * 0.5 + f.x0
			if w < -999.0:
				i += 1
				continue
			if skip.is_valid() and bool(skip.call(z0 + 0.25, w)):
				i += 1
				continue
			# Broken water for a couple of metres below a step; cells by a step stay single so each can drop.
			var near := false
			var step_churn := 0.0
			for d in range(1, 5):
				for o: int in [-d, d, -d * side, d * side]:
					var w2: float = whole_w[k + o]
					if w2 > w + eps:
						step_churn = maxf(step_churn, 0.62 - 0.12 * float(d))
					if w2 > -999.0 and absf(w2 - w) > eps:
						near = true
			var run := 1
			if not hid and not near and shore[k] > NEAR:       # by the bank every cell keeps its corners: the waterline is drawn off them
				while run < RUN and i + run < lw and (li0 + i + run) % RUN != 0:
					if absf(tops[k + run] - w) > 0.001 or shore[k + run] <= NEAR:
						break
					var stepped := false
					for d in range(1, 5):
						for o: int in [d, -d * side, d * side]:
							var w3: float = tops[k + run + o]
							if w3 > -999.0 and absf(w3 - w) > 0.01:
								stepped = true
					if stepped:
						break
					run += 1
			var x1 := x0 + 0.5 * float(run)
			var cols: Array = []
			var uvs: Array = []
			var fls: Array = []
			var ys: Array[float] = []
			var drowned := false
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + run, j), Vector2i(i + run, j + 1), Vector2i(i, j + 1)]:
				var a: Array = corner.call(q.x, q.y, w)
				var ch := maxf(step_churn, float(a[4]))
				if churn_at.is_valid():
					ch = maxf(ch, float(churn_at.call(float(li0 + q.x) * 0.5 + f.x0, float(lj0 + q.y) * 0.5 + f.z0, w)))
				cols.append(Color(a[0], minf(ch, 0.98), a[5], 1.0))
				uvs.append(Vector2(a[1], a[6]))
				fls.append(Vector2(a[2], a[3]))
				ys.append(y_at.call(q.x, q.y, w) if near else float(a[7]))      # by a fall a corner has two heights: this cell's own
				drowned = drowned or float(a[0]) > (DRY_M - 0.08 - (RISE_M * float(a[5]) if not brim.is_empty() else 0.0)) / (DEPTH_M + DRY_M)          # a lap runs a little up it
			if drowned:                        # else the shore's skin lies over all of it
				quad.call([Vector3(x0, ys[0], z0), Vector3(x1, ys[1], z0), Vector3(x1, ys[2], z0 + 0.5), Vector3(x0, ys[3], z0 + 0.5)], ups, cols, uvs, fls)
			if near:
				_faces(f, whole_w, k, side, li0 + i, lj0 + j, w, (cols[0] as Color).r, (cols[0] as Color).b, quad, none, eps, y_at if even else Callable(), Vector2i(i, j))
			i += run
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	return arr


## Faces down to lower water (a riffle's face), and to lower dry ground beside a step.
static func _faces(f: VoxelTerrainField, tops: PackedFloat32Array, k: int, side: int, li: int, lj: int, w: float, depth: float, rise: float, quad: Callable, none: Array, eps := 0.01, y_at := Callable(), at := Vector2i.ZERO) -> void:
	var x0 := float(li) * 0.5 + f.x0
	var z0 := float(lj) * 0.5 + f.z0
	var x1 := x0 + 0.5
	var z1 := z0 + 0.5
	var fc := Color(depth, 1.0, rise, 1.0)
	for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var nw: float = tops[k + d.y * side + d.x]
		if y_at.is_valid() and nw > -999.0:      # a rapid: both slope to the same corners, nothing stands between them
			var c0 := at + Vector2i(maxi(d.x, 0), maxi(d.y, 0))
			var c1 := c0 + Vector2i(absi(d.y), absi(d.x))
			if absf(float(y_at.call(c0.x, c0.y, w)) - float(y_at.call(c0.x, c0.y, nw))) < 0.01 and absf(float(y_at.call(c1.x, c1.y, w)) - float(y_at.call(c1.x, c1.y, nw))) < 0.01:
				continue
		if nw < -999.0:
			var gh := -(1 << 30)
			for q in 4:
				gh = maxi(gh, f.cell_h((li + d.x) * 2 + (q & 1), (lj + d.y) * 2 + (q >> 1)))
			nw = float(gh) * 0.25
			if y_at.is_valid():                  # over a bar in a riffle the sheet's own edge counts, not its cell's middle
				var e0 := at + Vector2i(maxi(d.x, 0), maxi(d.y, 0))
				if nw >= maxf(float(y_at.call(e0.x, e0.y, w)), float(y_at.call(e0.x + absi(d.y), e0.y + absi(d.x), w))) - eps * 0.95:
					continue
		if nw >= w - (eps * 0.95 if eps > 0.01 else 0.001):
			continue
		var p: Array
		if d.y == 1:
			p = [Vector3(x1, w, z1), Vector3(x0, w, z1), Vector3(x0, nw, z1), Vector3(x1, nw, z1)]
		elif d.y == -1:
			p = [Vector3(x0, w, z0), Vector3(x1, w, z0), Vector3(x1, nw, z0), Vector3(x0, nw, z0)]
		elif d.x == 1:
			p = [Vector3(x1, w, z0), Vector3(x1, w, z1), Vector3(x1, nw, z1), Vector3(x1, nw, z0)]
		else:
			p = [Vector3(x0, w, z1), Vector3(x0, w, z0), Vector3(x0, nw, z0), Vector3(x0, nw, z1)]
		var t := Vector2(nw, w)
		var nr := Vector3(d.x, 0, d.y)
		quad.call(p, [nr, nr, nr, nr], [fc, fc, fc, fc], [t, t, t, t], none)
